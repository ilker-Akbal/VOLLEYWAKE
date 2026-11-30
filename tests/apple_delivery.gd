extends SceneTree

const StoreFixture := preload("res://tests/store_flow.gd")

class Bridge extends StoreFixture.NativeFixture:
	var last_command := ""
	func userId() -> String: return "qa-delivery"
	func anonymous() -> bool: return true
	func command(name_: String) -> void: last_command = name_

var failures := 0
var checks := 0

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("DELIVERY: ",label)

func _initialize() -> void: exercise.call_deferred()

func exercise() -> void:
	var scratch := OS.get_environment("VOLLEY_WALLET_TEST_ROOT").replace("\\","/").simplify_path()
	if scratch.is_empty() or not scratch.begins_with(OS.get_temp_dir().replace("\\","/").simplify_path()+"/") or not OS.get_user_data_dir().simplify_path().begins_with(scratch+"/"):
		quit(2)
		return
	var bridge := Bridge.new()
	var account := CloudAccount.new()
	account.bridge = bridge
	account.uid = bridge.userId()
	account.server_enabled = true
	var path := ProfileStore.apple_path("sandbox")
	account.profile = ProfileStore.new(path)
	var store := AppleStoreAccount.new()
	account.store_service = store
	account.add_child(store)
	store.setup(account)
	var billing := BillingService.new()
	billing.account = account
	root.add_child(billing)
	billing.setup(account.profile,false,NativeStoreProvider.new(bridge,"ios"))
	await process_frame
	var key := "ios:sandbox:73018".sha256_text()
	var row := {"product_id":"crystals_100","digest":key,"quantity":1,"state":"purchased","environment":"sandbox","account_bound":true,"verified":true,"needs_finish":true,"evidence":"fixture-jws"}
	var delivery := JSON.stringify({"code":0,"source":"update","items":[row,row]})
	bridge.billing_event.emit("purchases",delivery)
	await process_frame
	check(store.receipts.size()==1 and billing.waiting.has(key),"duplicate StoreKit updates queue once")
	account._change_login("switch_apple")
	check(account.status=="settle_before_switch" and bridge.last_command!="switch_apple","unfinished purchase prevents switching UID")
	for fault: Array in [
		[HTTPRequest.RESULT_SUCCESS,503,"<html>1102 Worker exceeded resource limits</html>"],
		[HTTPRequest.RESULT_SUCCESS,429,"quota exceeded"],
		[HTTPRequest.RESULT_CANT_CONNECT,0,""],
		[HTTPRequest.RESULT_CONNECTION_ERROR,0,""]
	]:
		store._process(301.0)
		check(store.pending.get("digest","")==key,"same purchase requested on retry")
		store._reply(fault[0],fault[1],[],str(fault[2]).to_utf8_buffer())
		check(store.receipts.size()==1 and store.delay>0 and billing.waiting.has(key),"transient failure retains purchase and backoff")
		check(bridge.finalized=="" and ProfileStore.new(path).crystal_balance()==0,"no finish or credit before confirmation")
	# Relaunch drops volatile requests. StoreKit re-delivers the un-finished ID.
	store.reset()
	billing.waiting.clear()
	bridge.billing_event.emit("purchases",delivery)
	await process_frame
	store._process(301.0)
	check(store.pending.get("digest","")==key,"unfinished transaction restored after restart")
	var state := {"revision":1,"paid":100,"grants":{},"owned":[]}
	var ack := JSON.stringify({"state":state,"lane":"sandbox","appAccountToken":"12345678-1234-8234-9234-123456789012","checkoutAllowed":true,"product":"crystals_100","digest":key,"qty":1}).to_utf8_buffer()
	store._reply(HTTPRequest.RESULT_SUCCESS,200,[],ack)
	check(store.receipts.is_empty() and bridge.finalized==key+"/finish","finish follows the persisted wallet")
	check(ProfileStore.new(path).crystal_balance()==100,"100 crystals on disk after lost original acknowledgement")
	bridge.billing_event.emit("final",JSON.stringify({"digest":key,"code":0}))
	await process_frame
	bridge.billing_event.emit("purchases",delivery)
	await process_frame
	store._process(301.0)
	store._reply(HTTPRequest.RESULT_SUCCESS,200,[],ack)
	var reopened := ProfileStore.new(path)
	check(reopened.crystal_balance()==100 and reopened.data.commerce.entries.size()==1,"redelivery after finish remains exactly once")
	# A fresh sync authorizes only its own environment while the checkout is pending.
	var approvals: Array[String] = []
	store.checkout_ready.connect(func(owner: String, _token: String) -> void: approvals.append(owner))
	var sync_reply := {"state":{"revision":0,"paid":0,"grants":{},"owned":[]},"lane":"production",
		"appAccountToken":"12345678-1234-8234-9234-123456789012","checkoutAllowed":true}
	store.checkout()
	store.pending = {"kind":"sync","lane":"production","owner":account.uid}
	store._reply(HTTPRequest.RESULT_SUCCESS,200,[],JSON.stringify(sync_reply).to_utf8_buffer())
	check(approvals == [""] and store.checkout_until == 0,"late approval for another environment cancels checkout")
	sync_reply.lane = "sandbox"
	sync_reply.state = state
	store.checkout()
	store.pending = {"kind":"sync","lane":"sandbox","owner":account.uid}
	store._reply(HTTPRequest.RESULT_SUCCESS,200,[],JSON.stringify(sync_reply).to_utf8_buffer())
	check(approvals == ["",account.uid],"current environment accepts a fresh server authorization")
	account._change_login("switch_google")
	account._reply(HTTPRequest.RESULT_SUCCESS,200,[],JSON.stringify({"lane":"sandbox","state":state}).to_utf8_buffer())
	check(account.status=="link_guest_wallet" and account.uid==bridge.userId() and bridge.last_command!="switch_google","guest with purchased crystals keeps its UID")
	var empty_state := {"revision":0,"grants":{},"paid":0,"owned":[]}
	account._change_login("sign_out")
	account._reply(HTTPRequest.RESULT_SUCCESS,200,[],JSON.stringify({"lane":"sandbox","state":empty_state}).to_utf8_buffer())
	check(account.pending.get("lane")=="production","both wallets must authorize a guest switch")
	account._reply(HTTPRequest.RESULT_CANT_CONNECT,0,[],PackedByteArray())
	check(account.status=="wallet_check_failed" and bridge.last_command!="sign_out" and ProfileStore.new(path).cloud_funds()==100,"offline ownership check keeps the verified server balance and session")
	billing.free()
	account.http.free()
	account.free()
	print("APPLE DELIVERY checks=",checks," failed=",failures)
	quit(1 if failures else 0)
