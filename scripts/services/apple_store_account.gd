class_name AppleStoreAccount
extends Node

signal checkout_ready(owner: String, token: String)
signal deleted
signal more_changed
const ENDPOINT := "https://volleywake-store.ilkerakbal2.workers.dev/v1/store"
var account: CloudAccount
var http := HTTPRequest.new()
var pending: Dictionary = {}
var receipts: Array[Dictionary] = []
var checkout_owner := ""
var checkout_until := 0
var delete_owner := ""
var delay := 0.0
var retry := 5.0
var checkout_known := false
var checkout_allowed := false

func setup(parent_account: CloudAccount) -> void:
	account = parent_account
	add_child(http)
	http.timeout = 22
	http.max_redirects = 0
	http.body_size_limit = 65536
	http.request_completed.connect(_reply)

func reset() -> void:
	http.cancel_request()
	pending.clear()
	receipts.clear()
	delete_owner = ""
	checkout_known = false
	checkout_allowed = false
	delay = 0.0
	retry = 5.0
	cancel_checkout()

func cancel_checkout() -> void:
	if checkout_until > 0:
		checkout_until = 0
		checkout_owner = ""
		checkout_ready.emit("","")

func checkout() -> void:
	checkout_until = Time.get_ticks_msec()+25000
	checkout_owner = account.uid
	if account.uid.is_empty():
		account.bridge.call("command","guest")
	delay = 0.0

func reconcile(row: Dictionary) -> void:
	for request: Dictionary in receipts:
		if request.digest == row.digest: return
	receipts.append({"kind":"purchase","platform":"ios","receipt":row.evidence,"product":row.product_id,"quantity":int(row.quantity),"digest":row.digest,"lane":row.environment})
	# StoreKit will redeliver unfinished transactions after signing back in.
	delay = 0.0

func erase(owner: String) -> void:
	cancel_checkout()
	delete_owner = owner
	delay = 0.0

func _process(delta: float) -> void:
	if checkout_until > 0 and Time.get_ticks_msec() >= checkout_until: cancel_checkout()
	if account == null or account.uid.is_empty() or not pending.is_empty(): return
	delay -= delta
	if delay > 0: return
	var uid := account.uid
	if str(account.bridge.call("userId")) != uid: return
	var op := {"kind":"sync","lane":account.lane()}
	if delete_owner == uid:
		op.kind = "delete"
	elif account.profile.data.backup_owner not in ["",uid] or account.profile.data.cloud.owner not in ["",uid]:
		cancel_checkout()
		delay = 60.0
		return
	elif checkout_until > 0:
		if checkout_owner not in ["",uid]: cancel_checkout(); return
		checkout_owner = uid
	elif not receipts.is_empty(): op = receipts[0].duplicate()
	elif not account.profile.data.cloud.outbox.is_empty():
		var item: Dictionary = account.profile.data.cloud.outbox[0]
		if item.kind=="spend" and int(item.get("local",0))==0:
			op = {"kind":"spend","id":item.id,"item":item.item,"lane":account.lane()}
	pending = op
	pending["owner"] = uid
	account.bridge.call("command","store_ticket")

func ticket(value: String) -> void:
	if pending.is_empty(): return
	if value.is_empty() or str(account.bridge.call("userId")) != pending.owner: _failed(); return
	var body := pending.duplicate()
	body.erase("owner")
	if http.request(ENDPOINT,["Content-Type: application/json","Authorization: Bearer "+value],HTTPClient.METHOD_POST,JSON.stringify(body))!=OK: _failed()

func _failed() -> void:
	var deleting: bool = pending.get("kind") == "delete"
	pending.clear()
	cancel_checkout()
	delay = retry
	retry = minf(300.0,retry*2.0)
	if deleting:
		delete_owner = ""
		account.busy = false
		account._status("backup_delete_retry")
	more_changed.emit()

func _reply(result: int,code: int,_headers: PackedStringArray,bytes: PackedByteArray) -> void:
	if pending.is_empty(): return
	if pending.owner != account.uid or account.uid != str(account.bridge.call("userId")): _failed(); return
	if result != HTTPRequest.RESULT_SUCCESS or code not in [200,409]:
		_failed()
		return
	var obj: Variant = JSON.parse_string(bytes.get_string_from_utf8()) if not bytes.is_empty() else null
	if not obj is Dictionary: _failed(); return
	if code==409 and obj.get("error") in ["insufficient","different-account","operation-conflict","account-deleted"]:
		if pending.kind=="spend": account.profile.drop_cloud_op(account.uid,pending.id)
		if pending.kind=="purchase":
			receipts.pop_front()
			account.purchase_checked.emit(pending.digest,false,false)
		_failed()
		return
	if code!=200: _failed(); return
	if pending.kind=="delete" and obj.get("deleted")==true:
		delete_owner = ""
		pending.clear()
		delay = 300.0
		deleted.emit()
		return
	var token := str(obj.get("appAccountToken",""))
	if obj.get("lane") != pending.lane or token.length()!=36 or not obj.get("state") is Dictionary: _failed(); return
	var target := account.profile
	if pending.lane != account.lane():
		target = ProfileStore.new(ProfileStore.apple_path(pending.lane))
	var verified := {}
	if pending.kind=="purchase":
		if obj.get("digest")!=pending.digest or obj.get("product")!=pending.product or not obj.has("qty"): _failed(); return
		verified = {"platform":"ios","product":pending.product,"digest":pending.digest,"quantity":pending.quantity,"revoked":int(obj.qty)==0}
	if not target.store_snapshot(account.uid,obj.state,pending.get("id",""),verified): _failed(); return
	if pending.lane==account.lane():
		checkout_known = true
		checkout_allowed = obj.get("checkoutAllowed")==true
	var was_sync: bool = pending.kind=="sync"
	if pending.kind=="purchase":
		receipts.pop_front()
		account.purchase_checked.emit(pending.digest,true,verified.revoked)
	pending.clear()
	retry = 5.0
	delay = 180.0 if receipts.is_empty() and account.profile.data.cloud.outbox.is_empty() else 0.0
	if checkout_until>0:
		if was_sync and (obj.get("lane") != account.lane() or obj.get("checkoutAllowed") != true):
			cancel_checkout()
		elif was_sync and checkout_owner==account.uid and Time.get_ticks_msec()<checkout_until:
			checkout_until = 0
			checkout_owner = ""
			checkout_ready.emit(account.uid,token)
		else: delay = 0.0
	more_changed.emit()
