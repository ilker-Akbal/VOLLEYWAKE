extends SceneTree

const FIXTURE := preload("res://tests/store_flow.gd")
class ReceiptService extends CloudAccount:
	func verify_purchase(_platform: String,_row: Dictionary) -> void: pass
var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void: call_deferred("exercise")

func balance(lane: String) -> int:
	return ProfileStore.new(ProfileStore.apple_path(lane)).paid_balance()

func exercise() -> void:
	var scratch := OS.get_environment("VOLLEY_WALLET_TEST_ROOT").replace("\\","/").simplify_path()
	if scratch.is_empty() or not scratch.begins_with(OS.get_temp_dir().replace("\\","/").simplify_path()+"/") or not OS.get_user_data_dir().simplify_path().begins_with(scratch+"/"):
		printerr("Isolated OS application data is required")
		quit(2)
		return
	var production := ProfileStore.new(ProfileStore.apple_path("production"))
	var bridge := FIXTURE.NativeFixture.new()
	var service := BillingService.new()
	var verifier := ReceiptService.new()
	verifier.bridge = bridge
	verifier.server_enabled = true
	service.account = verifier
	root.add_child(service)
	service.setup(production,false,NativeStoreProvider.new(bridge,"ios"))
	await process_frame
	check(service.active and service.connected,"native callback boundary")
	for lane: String in ["sandbox","xcode","production"]:
		var key := ("ios:"+("" if lane=="production" else lane+":")+"42").sha256_text()
		var row := {"product_id":"crystals_100","digest":key,"environment":lane,"state":"purchased","quantity":1,"verified":true,"evidence":"fixture-jws","needs_finish":true}
		bridge.billing_event.emit("purchases",JSON.stringify({"source":"update","code":0,"items":[row,row]}))
		await process_frame
		check(service.waiting.has(key) and balance(lane)==0,"unconfirmed store event holds delivery in "+lane)
		verifier.purchase_checked.emit(key,true,false)
		check(balance(lane)==100,"one grant in "+lane)
		if lane!="production": check(balance("production")==0,"production isolation")
		check(bridge.finalized==key+"/finish","finish follows durable delivery")
		service.profile=ProfileStore.new(ProfileStore.apple_path("xcode" if lane=="production" else "production"))
		bridge.billing_event.emit("final",JSON.stringify({"digest":key,"code":0}))
		await process_frame
		check(ProfileStore.new(ProfileStore.apple_path(lane)).data.commerce.entries[key].final=="done","finish in original wallet")
		service.profile=ProfileStore.new(ProfileStore.apple_path("production"))
	verifier.server_enabled = false
	var permanent := {"product_id":"remove_ads","digest":"ios:sandbox:77".sha256_text(),"environment":"sandbox","state":"purchased","quantity":1,"verified":true,"evidence":"fixture-jws","needs_finish":false}
	service.restore()
	bridge.billing_event.emit("purchases",JSON.stringify({"source":"restore","code":0,"requested":true,"complete":true,"items":[permanent]}))
	await process_frame
	check(service.state=="Restored" and ProfileStore.new(ProfileStore.apple_path("sandbox")).owns("remove_ads") and not production.owns("remove_ads"),"restore in verified wallet")
	permanent.state="revoked"
	bridge.billing_event.emit("purchases",JSON.stringify({"source":"update","code":0,"items":[permanent]}))
	await process_frame
	check(not ProfileStore.new(ProfileStore.apple_path("sandbox")).owns("remove_ads"),"signed test-lane revoke")
	permanent.environment="unexpected"
	permanent.state="purchased"
	bridge.billing_event.emit("purchases",JSON.stringify({"source":"update","code":0,"items":[permanent]}))
	await process_frame
	check(not ProfileStore.new(ProfileStore.apple_path("production")).owns("remove_ads"),"unknown lane rejected")
	service.free()
	verifier.free()
	print("APPLE WALLET FIXTURE checks=",checks," failed=",failures)
	quit(1 if failures else 0)
