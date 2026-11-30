class_name CloudAccount
extends Node

signal changed
signal purchase_checked(digest: String, accepted: bool, revoked: bool)
var profile: ProfileStore
var bridge: Object
var store_service: AppleStoreAccount
var server_enabled := false
var backup_enabled := false
var backup_delay := 60.0
var last_backup: Dictionary = {}
var backup_conflicts := 0
var http := HTTPRequest.new()
var status := "device_saved"
var busy := false
var confirm := ""
var providers := PackedStringArray()
var auth_action := ""
var auth_diagnostic := ""
var queued_provider := ""
var queued_owner := ""
var conflict_provider := ""
var prior_owner := ""
var backup_status := "backup_waiting"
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
		backup_enabled = OS.get_name()=="iOS" or not server_enabled
		if OS.get_name()=="iOS" and server_enabled:
			store_service = AppleStoreAccount.new()
			add_child(store_service)
			store_service.setup(self)
			store_service.deleted.connect(func() -> void: _request({"kind":"backup_delete_get"}))
			store_service.more_changed.connect(func() -> void: changed.emit())
		bridge.connect("account_event",_event,CONNECT_DEFERRED)
		uid = str(bridge.call("userId"))
		if store_service and profile.data.cloud.owner not in ["",uid]:
			profile.suspend_wallet(str(profile.data.cloud.owner))
		_read_providers()
		bridge.call("command","observe")
		if not uid.is_empty():
			if server_enabled or backup_enabled:
				schedule()
				wait_time = 0.0
			else: status = "account_local_save"

func progress() -> Dictionary:
	return {"stars":profile.data.stars,"gear":profile.data.gear,"upgrades":profile.data.upgrades,"tuning":profile.data.tuning,"badges":profile.data.achieved}

func lane() -> String:
	if profile.path == ProfileStore.apple_path("sandbox") or OS.has_feature("billing_license"): return "sandbox"
	return "production"

func schedule() -> void:
	if not server_enabled and not backup_enabled: return
	if backup_enabled and (uid.is_empty() or needs_sync): return
	needs_sync = true
	wait_time = 60.0 if backup_enabled else 0.5

func _process(delta: float) -> void:
	if not busy and not queued_provider.is_empty():
		var next := queued_provider
		queued_provider = ""
		if bridge and queued_owner == uid and uid == str(bridge.call("userId")): action(next)
		return
	if busy or bridge == null or uid.is_empty() or not needs_sync: return
	wait_time -= delta
	if wait_time <= 0:
		if backup_enabled and not last_backup.is_empty() and last_backup==ProfileStore.CareerBackup.snapshot(profile.data):
			needs_sync = false
		else: sync()

func _status(value: String) -> void:
	status = value
	changed.emit()

func _read_providers() -> void:
	providers.clear()
	if bridge and bridge.has_method("providers") and not uid.is_empty():
		var ids := str(bridge.call("providers")).split(",",false)
		for id: String in ["apple.com","google.com"]:
			if id in ids: providers.append(id)

func linked(provider: String) -> bool:
	return (provider+".com") in providers

func last_sync() -> int:
	return int(profile.data.backup_sync_at) if profile and profile.data.backup_owner==uid and not uid.is_empty() else 0

func _native(action_name: String) -> void:
	auth_action = action_name
	auth_diagnostic = ""
	busy = true
	bridge.call("command",action_name)
	changed.emit()

func _change_login(next: String) -> void:
	if not profile.data.cloud.outbox.is_empty() or (store_service and (not store_service.receipts.is_empty() or store_service.checkout_until>0)):
		_status("settle_before_switch")
		return
	if store_service and not uid.is_empty() and bridge.call("anonymous"):
		_request({"kind":"guard_wallet","lane":"sandbox","next":next})
	else: _native(next)

func _identity_changed() -> void:
	if not auth_action.is_empty(): return
	var live := str(bridge.call("userId"))
	if uid == live:
		_read_providers()
		changed.emit()
		return
	http.cancel_request()
	pending.clear()
	busy = false
	if live.is_empty(): _event("signed_out","")
	else: _event("signed_in",live)

func waits_for_backup(key: String) -> bool:
	return busy and queued_provider.is_empty() and key in ["apple","google","guest_backup"] and pending.get("kind") in ["backup_get","backup_put"]

func action(key: String) -> void:
	if busy:
		if waits_for_backup(key):
			queued_provider = key
			queued_owner = uid
			changed.emit()
		return
	confirm = ""
	if key == "cancel_account":
		conflict_provider = ""
		prior_owner = ""
		changed.emit()
		return
	if key == "sync_now": sync(); return
	if key == "confirm_switch" and conflict_provider in ["apple","google"]:
		prior_owner = uid
		_change_login("switch_"+conflict_provider)
		return
	if key == "confirm_merge" and not uid.is_empty():
		var old := str(profile.data.backup_owner)
		if old.is_empty(): old = str(profile.data.cloud.owner)
		if not profile.consent_career_merge(uid,old): _status("settle_before_switch"); return
		last_backup.clear()
		sync()
		return
	if key == "confirm_sign_out" and server_enabled and not profile.data.cloud.outbox.is_empty(): schedule(); _status("sync_pending"); return
	if key == "save_progress":
		if not profile.save(): _status("save_error"); return
		if uid.is_empty() or (not backup_enabled and bridge and bridge.call("anonymous")):
			confirm = "link"
			_status("device_saved")
		elif server_enabled or backup_enabled: sync()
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
	if key in ["google","apple","guest_backup","confirm_delete_account","confirm_sign_out"]:
		if key == "confirm_sign_out":
			_change_login("sign_out")
		elif not linked(key):
			_native({"guest_backup":"guest","confirm_delete_account":"delete"}.get(key,key))

func sync() -> void:
	if (not server_enabled and not backup_enabled) or bridge == null or busy or uid.is_empty(): return
	if profile.data.cloud.owner not in ["",uid] or (backup_enabled and profile.data.backup_owner not in ["",uid]):
		needs_sync = false
		confirm = "merge"
		backup_status = "backup_other_owner"
		_status("account_conflict")
		return
	needs_sync = false
	if backup_enabled:
		backup_conflicts = 0
		_request({"kind":"backup_get"})
		return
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
	if str(op.kind).begins_with("backup_"): backup_status = "backup_syncing"
	_status("backup_waiting" if str(op.kind).begins_with("backup_") else "sync_pending")
	bridge.call("command","ticket")

func spend(item: String) -> bool:
	if not server_enabled or bridge == null or uid.is_empty() or not profile.queue_spend(uid,item): return false
	if store_service:
		store_service.delay = 0.0
		_status("sync_pending")
		return true
	schedule()
	_status("sync_pending")
	return true

func verify_purchase(platform: String,row: Dictionary) -> void:
	if not server_enabled: return
	if store_service:
		store_service.reconcile(row)
		return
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
		"identity_changed": _identity_changed()
		"guest_ready":
			# A checkout can request a guest while a provider is being linked.
			# Only the provider's verified completion can finish that login.
			if auth_action in ["","guest"]: _event("signed_in",value)
		"guest_error":
			if store_service: store_service.cancel_checkout()
			if auth_action=="guest": _event("error","account_unavailable")
		"auth_diagnostic":
			var fields := value.split(" ",false)
			if fields.size()==2 and fields[0] in ["FIREBASE","GOOGLE","APPLE","NETWORK","NATIVE","CONFIG","CREDENTIAL","PRESENTER","IDENTITY"] and fields[1].length()<=10 and fields[1].is_valid_int():
				if not auth_action.is_empty(): auth_diagnostic = value
		"provider_conflict":
			busy = false
			auth_action = ""
			if value in ["apple","google"]:
				conflict_provider = value
				confirm = "switch"
			_status("account_conflict")
		"store_ticket":
			if store_service: store_service.ticket(value)
		"store_error":
			if store_service: store_service.ticket("")
		"ticket":
			if pending.is_empty() or pending.owner != str(bridge.call("userId")) or value.is_empty(): _failed(); return
			if pending.kind=="guard_wallet":
				var body := JSON.stringify({"kind":"sync","lane":pending.lane})
				if http.request(AppleStoreAccount.ENDPOINT,["Content-Type: application/json","Authorization: Bearer "+value],HTTPClient.METHOD_POST,body)!=OK: _failed()
				return
			if str(pending.kind).begins_with("backup_"):
				_backup_request(value)
				return
			if OS.get_name()=="iOS": _failed(); return
			var url := "https://europe-west1-%s.cloudfunctions.net/volleyAccount" % str(bridge.call("projectId"))
			if http.request(url,["Content-Type: application/json","Authorization: Bearer "+value],HTTPClient.METHOD_POST,JSON.stringify(pending))!=OK: _failed()
		"signed_in":
			if bridge == null or value.is_empty() or value!=str(bridge.call("userId")): return
			var action_name := auth_action
			if uid==value and busy and not pending.is_empty() and action_name.is_empty():
				_read_providers()
				changed.emit()
				return
			auth_action = ""
			if store_service:
				if uid not in ["",value]: store_service.reset()
				if profile.data.cloud.owner not in ["",value]:
					profile.suspend_wallet(str(profile.data.cloud.owner))
				store_service.delay = 0.0
			uid = value
			_read_providers()
			busy = false
			if action_name.trim_prefix("switch_") in ["apple","google"] and not linked(action_name.trim_prefix("switch_")):
				_status("account_unavailable")
				return
			if action_name.begins_with("switch_") and prior_owner!=uid:
				if not profile.consent_career_merge(uid,prior_owner):
					confirm = "merge"
					_status("account_conflict")
					return
			prior_owner = ""
			conflict_provider = ""
			last_backup.clear()
			changed.emit()
			if server_enabled or backup_enabled: sync()
			else: _status("account_local_save")
		"deleted","signed_out":
			auth_action = ""
			auth_diagnostic = ""
			queued_provider = ""
			providers.clear()
			backup_status = "backup_waiting"
			if store_service:
				store_service.reset()
				for store_lane: String in ["sandbox","production"]:
					var location := ProfileStore.apple_path(store_lane)
					if location!=profile.path and FileAccess.file_exists(location):
						var other := ProfileStore.new(location)
						if other.data.cloud.owner==uid: other.suspend_wallet(uid)
						if kind=="deleted" and other.data.backup_owner==uid: other.release_backup_owner(uid)
			var detached := kind!="deleted" or profile.release_backup_owner(uid)
			if server_enabled: detached = profile.suspend_wallet(uid) and detached
			uid = ""
			receipt_queue.clear()
			pending.clear()
			busy = false
			needs_sync = false
			last_backup.clear()
			_status("device_saved" if detached else "save_error")
		"delete_ready":
			if not bridge or value.is_empty() or value!=uid or value!=str(bridge.call("userId")):
				busy = false
				auth_action = ""
				_status("account_conflict")
				return
			if store_service:
				store_service.erase(uid)
				return
			_request({"kind":"backup_delete_get"} if backup_enabled else {"kind":"delete","lane":lane()})
		"error":
			auth_action = ""
			if not pending.is_empty(): _failed(); return
			busy = false
			pending.clear()
			_status(value if value in ["account_cancelled","account_conflict"] else "account_unavailable")

func _failed(code: int = 0) -> void:
	var kind := str(pending.get("kind",""))
	busy = false
	pending.clear()
	if kind=="guard_wallet":
		_status("wallet_check_failed")
		return
	if kind.begins_with("backup_delete"):
		needs_sync = false
		_status("backup_delete_retry")
		return
	if backup_enabled:
		backup_status = "backup_waiting"
		needs_sync = code not in [400,403]
		wait_time = 3600.0 if code==429 else backup_delay
		backup_delay = minf(3600.0,backup_delay*2)
		_status("backup_waiting")
		return
	needs_sync = true
	wait_time = 45
	_status("sync_pending")

func _reply(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray) -> void:
	if pending.is_empty() or pending.owner != uid or str(bridge.call("userId")) != uid: _failed(); return
	var obj: Variant = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if pending.kind=="guard_wallet":
		if result!=HTTPRequest.RESULT_SUCCESS or code!=200 or not obj is Dictionary or obj.get("lane")!=pending.lane or not obj.get("state") is Dictionary or not obj.state.has("revision"): _failed(); return
		if int(obj.state.revision)>0 or int(obj.state.get("paid",0))!=0 or not obj.state.get("grants",{}).is_empty() or not obj.state.get("owned",[]).is_empty():
			pending.clear()
			busy = false
			_status("link_guest_wallet")
		elif pending.lane=="sandbox":
			_request({"kind":"guard_wallet","lane":"production","next":pending.next})
		else:
			var next := str(pending.next)
			pending.clear()
			_native(next)
		return
	if str(pending.kind).begins_with("backup_"):
		if result!=HTTPRequest.RESULT_SUCCESS: _failed(); return
		_backup_reply(code,obj if obj is Dictionary else {})
		return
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

func _firestore_origin() -> String:
	return "https://firestore.googleapis.com/v1/"

func _backup_request(ticket: String) -> void:
	var name := "projects/%s/databases/(default)/documents/sparkProgress/%s" % [str(bridge.call("projectId")).uri_encode(),uid.uri_encode()]
	var url := _firestore_origin()+name
	var method := HTTPClient.METHOD_GET
	var body := ""
	if pending.kind=="backup_put":
		method = HTTPClient.METHOD_POST
		url = url.get_slice("/documents/",0)+"/documents:commit"
		var precondition := {"exists":false} if pending.stamp=="" else {"updateTime":pending.stamp}
		body = JSON.stringify({"writes":[{"update":{"name":name,"fields":ProfileStore.CareerBackup.fields(pending.state,pending.revision)},
			"currentDocument":precondition}]})
	elif pending.kind=="backup_delete":
		method = HTTPClient.METHOD_POST
		url = url.get_slice("/documents/",0)+"/documents:commit"
		body = JSON.stringify({"writes":[{"update":{"name":name,"fields":{"closed":{"booleanValue":true}}},
			"updateTransforms":[{"fieldPath":"deletedAt","setToServerValue":"REQUEST_TIME"}]}]})
	if http.request(url,["Content-Type: application/json","Authorization: Bearer "+ticket],method,body)!=OK: _failed()

func _backup_reply(code: int, doc: Dictionary) -> void:
	var kind: String = pending.kind
	if kind=="backup_delete" and code==200 and doc.has("commitTime"):
		pending.clear()
		bridge.call("command","delete_auth")
		return
	if kind in ["backup_get","backup_delete_get"] and code in [200,404]:
		var fields: Dictionary = doc.get("fields",{})
		if fields.get("closed")=={"booleanValue":true}:
			needs_sync = false
			pending.clear()
			if kind=="backup_delete_get": bridge.call("command","delete_auth")
			else:
				busy = false
				backup_status = "backup_deleted"
				_status("backup_deleted")
			return
		if kind=="backup_delete_get":
			_request({"kind":"backup_delete"})
			return
		var remote := {}
		var revision := 0
		var stamp := ""
		if code==200:
			remote = ProfileStore.CareerBackup.decode(fields)
			stamp = str(doc.get("updateTime",""))
			if remote.is_empty() or stamp.is_empty() or not profile.merge_career_backup(uid,fields): _failed(); return
			revision = int(fields.revision.integerValue)
		var state := ProfileStore.CareerBackup.snapshot(profile.data)
		if remote==state: _backup_finished(state); return
		_request({"kind":"backup_put","state":state,"revision":revision+1,"stamp":stamp})
		return
	if kind=="backup_put" and code==200 and doc.get("writeResults",[]).size()==1 and doc.has("commitTime"):
		var sent: Dictionary = pending.state
		if not profile.merge_career_backup(uid,ProfileStore.CareerBackup.fields(sent,pending.revision)): _failed(); return
		_backup_finished(sent)
		return
	if kind=="backup_put" and code in [400,403,404,409,412] and backup_conflicts<2:
		backup_conflicts += 1
		_request({"kind":"backup_get"})
		return
	_failed(code)

func _backup_finished(state: Dictionary) -> void:
	if not profile.acknowledge_backup(uid,int(Time.get_unix_time_from_system())): _failed(); return
	backup_status = "career_backed_up"
	last_backup = state.duplicate(true)
	backup_delay = 60.0
	pending.clear()
	busy = false
	needs_sync = false
	_status("career_backed_up")
	if state!=ProfileStore.CareerBackup.snapshot(profile.data): schedule()
