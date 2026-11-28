class_name CloudAccount
extends Node

signal changed
signal purchase_checked(digest: String, accepted: bool, revoked: bool)
var profile: ProfileStore
var bridge: Object
var server_enabled := false
var http := HTTPRequest.new()
var status := "device_saved"
var busy := false
var confirm := ""
var uid := ""
var pending: Dictionary = {}
var receipt_queue: Array[Dictionary] = []
var needs_sync := false
var wait_time := 0.0

func setup(store: ProfileStore, allow_native: bool) -> void:
	profile = store
	add_child(http)
	http.timeout = 18
	http.max_redirects = 0
	http.body_size_limit = 131072
	http.request_completed.connect(_reply)
	if allow_native and Engine.has_singleton("VolleyAccount"):
		bridge = Engine.get_singleton("VolleyAccount")
		if not bridge.call("configured"): bridge = null
	if bridge:
		server_enabled = bool(bridge.call("cloudEnabled"))
		bridge.connect("account_event",_event,CONNECT_DEFERRED)
		uid = str(bridge.call("userId"))
		if not uid.is_empty():
			if server_enabled: schedule()
			else: status = "account_local_save"

func progress() -> Dictionary:
	return {"stars":profile.data.stars,"gear":profile.data.gear,"upgrades":profile.data.upgrades,"tuning":profile.data.tuning,"badges":profile.data.achieved}

func lane() -> String:
	if profile.path == ProfileStore.apple_path("sandbox") or OS.has_feature("billing_license"): return "sandbox"
	return "production"

func schedule() -> void:
	if not server_enabled: return
	needs_sync = true
	wait_time = 0.5

func _process(delta: float) -> void:
	if busy or bridge == null or uid.is_empty() or not needs_sync: return
	wait_time -= delta
	if wait_time <= 0: sync()

func _status(value: String) -> void:
	status = value
	changed.emit()

func action(key: String) -> void:
	if busy: return
	confirm = ""
	if key == "cancel_account": changed.emit(); return
	if key == "confirm_sign_out" and server_enabled and not profile.data.cloud.outbox.is_empty(): schedule(); _status("sync_pending"); return
	if key == "save_progress":
		if not profile.save(): _status("save_error"); return
		if uid.is_empty() or (bridge and bridge.call("anonymous")):
			confirm = "link"
			_status("device_saved")
		elif server_enabled: sync()
		else: _status("account_local_save")
		return
	if key in ["delete_account","clear_device","sign_out"]:
		confirm = key
		changed.emit()
		return
	if key == "confirm_clear_device":
		if not uid.is_empty(): _status("signout_first"); return
		if profile.clear_device(): _status("device_saved")
		else: _status("save_error")
		return
	if bridge == null: _status("account_unavailable"); return
	if key in ["google","apple","confirm_delete_account","confirm_sign_out"]:
		busy = true
		bridge.call("command",{"confirm_delete_account":"delete","confirm_sign_out":"sign_out"}.get(key,key))
		changed.emit()

func sync() -> void:
	if not server_enabled or bridge == null or busy or uid.is_empty(): return
	if profile.data.cloud.owner not in ["",uid]:
		needs_sync = false
		_status("account_conflict")
		return
	needs_sync = false
	var op := {"kind":"sync","progress":progress().duplicate(true),"lane":lane()}
	op["layout"] = profile.equipment_snapshot()
	op["layout_revision"] = int(profile.data.cloud.state.get("layoutRevision",0))
	if not receipt_queue.is_empty(): op = receipt_queue[0].duplicate()
	elif not profile.data.cloud.outbox.is_empty(): op = profile.data.cloud.outbox[0].duplicate()
	op["lane"] = op.get("lane",lane())
	op.erase("earned_reserved")
	op.erase("paid_reserved")
	_request(op)

func _request(op: Dictionary) -> void:
	busy = true
	pending = op
	pending["owner"] = uid
	_status("sync_pending")
	bridge.call("command","ticket")

func spend(item: String) -> bool:
	if not server_enabled or bridge == null or uid.is_empty() or not profile.queue_spend(uid,item): return false
	schedule()
	_status("sync_pending")
	return true

func verify_purchase(platform: String,row: Dictionary) -> void:
	if not server_enabled: return
	for txn: Dictionary in receipt_queue:
		if txn.digest == row.digest:
			if uid.is_empty() and not busy: busy = true; bridge.call("command","guest")
			return
	receipt_queue.append({"kind":"purchase","platform":platform,"receipt":row.evidence,"product":row.product_id,"quantity":int(row.quantity),"digest":row.digest,"lane":row.get("environment",lane())})
	if uid.is_empty():
		if not busy:
			busy = true
			bridge.call("command","guest")
	else: schedule()

func _event(kind: String,value: String) -> void:
	match kind:
		"ticket":
			if pending.is_empty() or pending.owner != str(bridge.call("userId")) or value.is_empty(): _failed(); return
			var url := "https://europe-west1-%s.cloudfunctions.net/volleyAccount" % str(bridge.call("projectId"))
			if http.request(url,["Content-Type: application/json","Authorization: Bearer "+value],HTTPClient.METHOD_POST,JSON.stringify(pending))!=OK: _failed()
		"signed_in":
			uid = value
			busy = false
			if server_enabled: sync()
			else: _status("account_local_save")
		"signed_out":
			uid = ""
			receipt_queue.clear()
			pending.clear()
			busy = false
			needs_sync = false
			_status("device_saved" if profile.detach_cloud() else "save_error")
		"delete_ready":
			uid = value
			_request({"kind":"delete","lane":lane()})
		"error":
			busy = false
			pending.clear()
			_status(value if value in ["account_cancelled","account_conflict"] else "account_unavailable")

func _failed() -> void:
	busy = false
	pending.clear()
	needs_sync = true
	wait_time = 45
	_status("sync_pending")

func _reply(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray) -> void:
	if pending.is_empty() or pending.owner != uid or str(bridge.call("userId")) != uid: _failed(); return
	var obj: Variant = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not obj is Dictionary:
		if code==409 and obj is Dictionary and obj.get("error") in ["insufficient","stale-upgrade","different-account","account-deleted","operation-conflict"]:
			if pending.has("id"): profile.drop_cloud_op(uid,pending.id)
			if pending.has("digest"):
				receipt_queue.pop_front()
				purchase_checked.emit(str(pending.digest),false,false)
			busy = false
			needs_sync = false
			pending.clear()
			schedule()
			_status("account_conflict")
		else: _failed()
		return
	if pending.kind=="delete" and obj.get("deleted")==true:
		bridge.call("command","sign_out")
		return
	var matching_lane: bool = obj.get("lane")==lane()
	var destination := profile
	if not matching_lane:
		if pending.kind!="purchase" or obj.get("lane")!="sandbox": _failed(); return
		destination = ProfileStore.new(ProfileStore.apple_path("sandbox") if OS.get_name()=="iOS" else "user://play-test-wallet.json")
	var verified := {} if pending.kind!="purchase" else {"platform":pending.platform,"product":pending.product,"digest":pending.digest,"quantity":pending.quantity,"revoked":int(obj.get("qty",0))==0}
	if obj.get("deviceOnly")==true and pending.kind=="purchase" and PurchaseLedger.PRODUCTS.data.get(pending.product,{}).get("kind")=="permanent" and obj.get("product")==pending.product:
		if not destination.record_purchase(verified.platform,verified.product,verified.digest,verified.quantity,verified.revoked,true): _failed(); return
	elif not obj.get("state") is Dictionary or not destination.cloud_snapshot(uid,obj.state,pending.get("id",""),verified,pending.get("layout",{})): _failed(); return
	if pending.kind=="purchase":
		receipt_queue.pop_front()
		purchase_checked.emit(pending.digest,true,int(obj.get("qty",0))==0)
	var again: bool = needs_sync or pending.kind!="sync" or not receipt_queue.is_empty() or not profile.data.cloud.outbox.is_empty()
	if pending.kind=="sync": again = again or pending.progress != progress()
	pending.clear()
	busy = false
	_status("device_saved" if obj.get("deviceOnly")==true else "cloud_saved")
	if again: schedule()
