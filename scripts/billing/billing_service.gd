class_name BillingService
extends Node

signal changed
signal store_profile_changed
const PRODUCTS: JSON = PurchaseLedger.PRODUCTS
var account: CloudAccount
var waiting: Dictionary = {}
var provider: BillingProvider
var profile: ProfileStore
var products: Dictionary = {}
var state := "Unavailable"
var connected := false
var active := false
var flow_product := ""
var sync_open := false
var manual_restore := false
var restore_wait := 0.0
var restore_notice := ""
var presentation_allowed: Callable
var retry_in := 0.0
var retry_delay := 3.0
var inflight: Dictionary = {}
var flow_foreground := 0.0
var inventory_seen: Dictionary = {}
var inventory_time := -1
var price_time := -1

func setup(store: ProfileStore, enabled: bool, fixture: BillingProvider = null) -> void:
	set_process(false)
	profile = store
	if fixture != null:
		var isolated := store.path.is_empty() or ProjectSettings.globalize_path(store.path).simplify_path().replace("\\","/").begins_with(OS.get_temp_dir().simplify_path().replace("\\","/") + "/")
		if not isolated or not OS.has_feature("editor") or "--script" not in OS.get_cmdline_args(): return
		provider = fixture
	elif enabled:
		var platform := OS.get_name()
		var singleton := "VolleyPlayBilling" if platform == "Android" else "VolleyStoreKit"
		if platform not in ["Android","iOS"] or not Engine.has_singleton(singleton): return
		provider = NativeStoreProvider.new(Engine.get_singleton(singleton),platform.to_lower())
	else: return
	if account and account.bridge and provider is NativeStoreProvider:
		account.purchase_checked.connect(_server_checked)
		if account.store_service: account.store_service.checkout_ready.connect(_checkout_ready)
	active = true
	set_process(true)
	provider.event.connect(_event)
	_status("Connecting")
	provider.connect_store()

func presenting() -> bool:
	return not flow_product.is_empty() or sync_open

func _status(next: String) -> void:
	state = next
	changed.emit()

func _retry() -> void:
	if retry_in <= 0:
		retry_in = retry_delay
		retry_delay = minf(120.0,retry_delay * 2.0)

func _process(delta: float) -> void:
	if not get_window().has_focus(): return
	if sync_open and provider.platform == "android":
		restore_wait += delta
		if restore_wait > 45.0:
			manual_restore = false
			sync_open = false
			_status("Retry")
	if not flow_product.is_empty():
		flow_foreground += delta
		if flow_foreground > 120.0:
			flow_product = ""
			_status("Retry")
			refresh()
	for key: String in inflight.keys():
		if Time.get_ticks_msec() - int(inflight[key].started) > 45000:
			inflight.erase(key)
			_retry()
	if retry_in <= 0 or presenting(): return
	retry_in -= delta
	if retry_in <= 0: refresh()

func refresh() -> void:
	if not active: return
	if connected:
		inventory_time = -1
		price_time = -1
		provider.query(PRODUCTS.data.keys())
		provider.restore(false)
	else: provider.connect_store()

func can_restore() -> bool:
	return active and not presenting() and (not presentation_allowed.is_valid() or presentation_allowed.call())

func restore() -> void:
	if not can_restore(): return
	if not connected:
		_status("Unavailable")
		refresh()
		return
	inventory_time = -1
	price_time = -1
	manual_restore = true
	restore_wait = 0.0
	restore_notice = ""
	sync_open = true
	_status("Verifying")
	provider.restore(true)
	provider.query(PRODUCTS.data.keys())

func can_pay(id: String) -> bool:
	if provider is NativeStoreProvider and account and account.bridge and not account.server_enabled: return false
	if account and account.store_service and account.store_service.checkout_known and not account.store_service.checkout_allowed: return false
	return can_restore() and connected and products.has(id) and provider.can_launch() and not profile.data.commerce.hold and not profile.owns(id)

func purchase(id: String) -> void:
	if not can_pay(id): return
	restore_notice = ""
	flow_product = id
	flow_foreground = 0.0
	_status("Purchasing")
	if provider is NativeStoreProvider and provider.platform=="ios" and account and account.store_service:
		account.store_service.checkout()
	else: provider.launch(id,str(products[id].quote))

func _checkout_ready(owner: String, token: String) -> void:
	var id := flow_product
	if id.is_empty(): return
	if owner.is_empty() or account.uid!=owner or str(account.bridge.call("userId"))!=owner or not products.has(id) or not get_window().has_focus():
		flow_product = ""
		_status("Retry")
		return
	var native := provider as NativeStoreProvider
	native.bridge.call("launchBoundPurchase",id,str(products[id].quote),owner,token,account.lane())

func _event(kind: String, data: Dictionary) -> void:
	match kind:
		"profile_changed":
			if provider is NativeStoreProvider and provider.platform == "ios": store_profile_changed.emit()
		"connection":
			connected = data.get("state") == "ready"
			products.clear()
			if connected:
				_status("Loading products")
				refresh()
			else:
				_status("Unavailable")
				_retry()
		"products":
			products.clear()
			if data.get("code") == 0:
				for row: Dictionary in data.get("items", []):
					if PRODUCTS.data.has(row.get("id")) and not str(row.get("price","")).is_empty() and int(row.get("price_micros",0)) > 0 and str(row.get("currency","")).length() == 3 and not str(row.get("quote","")).is_empty():
						products[row.id] = row
			price_time = Time.get_ticks_msec()
			_reconcile_play()
			if presenting() or not restore_notice.is_empty(): return
			_status("Ready" if not products.is_empty() else "Unavailable")
		"flow":
			if data.get("state") == "launched": return
			flow_product = ""
			_status("Cancelled" if data.get("state") == "cancelled" else "Failed")
			if data.get("code") == 7: refresh()
		"purchases":
			_purchases(data)
		"final":
			var digest := str(data.get("digest",""))
			if not inflight.has(digest): return
			var action := str(inflight[digest].action)
			var target: ProfileStore = inflight[digest].ledger
			inflight.erase(digest)
			if data.get("code") == 0 and target.purchase_final(digest,"done"):
				retry_delay = 3.0
				_status(restore_notice if not restore_notice.is_empty() else ("Consumed" if action == "consume" else "Acknowledged"))
			else:
				_status("Retry")
				_retry()
		"sync_end":
			sync_open = false
			if data.get("code") != 0: _status("Failed")
			elif state == "Verifying": _status("Unavailable" if products.is_empty() else "Ready")
			else: changed.emit()

func _server_checked(digest: String, accepted: bool, revoked: bool) -> void:
	var row: Dictionary = waiting.get(digest,{})
	waiting.erase(digest)
	if not accepted or row.is_empty(): _status("Retry"); return
	if revoked: row.state = "revoked"
	if PRODUCTS.data.get(row.product_id,{}).get("kind") == "permanent": restore_notice = "Restored"
	_purchases({"code":0,"source":"verified","items":[row]},digest)

func _purchases(data: Dictionary, checked_digest: String = "") -> void:
	var update: bool = data.get("source") == "update"
	var requested: bool = data.get("requested",false)
	if data.get("code") != 0:
		if requested and manual_restore:
			manual_restore = false
			sync_open = false
		if update: flow_product = ""
		if not presenting(): _status("Cancelled" if data.get("code") == 1 else "Retry")
		_retry()
		return
	var seen: Dictionary = {}
	var restored := false
	var bad_row := false
	for row: Dictionary in data.get("items", []):
		var id := str(row.get("product_id",""))
		var digest := str(row.get("digest",""))
		if update and flow_product == id: flow_product = ""
		if not PRODUCTS.data.has(id): continue
		seen[digest] = true
		if row.get("state") == "pending":
			_status("Pending")
			continue
		if not provider.can_verify_restore() or row.get("verified") != true or row.get("state") not in ["purchased","revoked"]:
			bad_row = true
			_status("Failed")
			continue
		if not PurchaseLedger.whole(row.get("quantity"),2147483647): continue
		var revoked: bool = row.state == "revoked"
		var ledger := profile
		if provider is NativeStoreProvider and provider.platform == "ios":
			var lane := str(row.get("environment",""))
			if lane not in ["production","sandbox","xcode"]: continue
			var destination := ProfileStore.apple_path(lane)
			if destination != profile.path: ledger = ProfileStore.new(destination)
		var old: Dictionary = ledger.data.commerce.entries.get(digest,{})
		var legacy_consumable: bool = not old.is_empty() and not old.get("cloud_managed",false) and PRODUCTS.data[id].kind=="consumable"
		var native_restore: bool = provider is NativeStoreProvider and PRODUCTS.data[id].kind=="permanent" and not str(row.get("evidence","")).is_empty() and ((provider.platform=="ios" and not row.get("account_bound",false)) or (provider.platform!="ios" and (account==null or not account.server_enabled)))
		if provider is NativeStoreProvider and not provider.can_launch() and not (native_restore or legacy_consumable or (account and account.store_service)):
			bad_row = true
			_status("Retry")
			continue
		if provider is NativeStoreProvider and not native_restore and not legacy_consumable and digest != checked_digest:
			if account==null or account.bridge==null or not account.server_enabled:
				bad_row = true
				_status("Retry")
				continue
			if str(row.get("evidence","")).is_empty(): bad_row=true; _status("Retry"); continue
			waiting[digest]=row.duplicate()
			account.verify_purchase(provider.platform,row)
			_status("Verifying")
			continue
		if digest==checked_digest and provider.platform=="android" and not ledger.data.commerce.entries.has(digest):
			var sandbox := ProfileStore.new("user://play-test-wallet.json")
			if sandbox.data.commerce.entries.has(digest): ledger = sandbox
		if not ledger.record_purchase(provider.platform,id,digest,int(row.quantity),revoked,native_restore):
			bad_row = true
			_status("Retry")
			_retry()
			continue
		if not revoked and PRODUCTS.data[id].kind == "permanent" and (ledger == profile or requested): restored = true
		var entry: Dictionary = ledger.data.commerce.entries[digest]
		if row.get("acknowledged") == true and entry.action == "acknowledge":
			if not ledger.purchase_final(digest,"done"): _retry()
		elif (entry.final != "done" or (provider.platform == "ios" and row.has("environment"))) and row.get("needs_finish",true) and not inflight.has(digest):
			# A verified re-delivery can also follow a revoked or previously finished transaction.
			inflight[digest] = {"action":entry.action, "started":Time.get_ticks_msec(), "ledger":ledger}
			provider.finalize(digest,entry.action)
		_status("Revoked" if revoked else "Granted")
	# Disappearance after a possibly successful consume/finish is informational.
	# An empty or failed ownership response never removes a balance or permanent right.
	if data.get("complete") == true and not update and provider.can_verify_restore():
		if provider.platform == "android" and data.get("online") == true:
			inventory_seen = seen
			inventory_time = Time.get_ticks_msec()
			_reconcile_play()
		for key: String in profile.data.commerce.entries.keys():
			var entry: Dictionary = profile.data.commerce.entries[key]
			if entry.platform == provider.platform and entry.final == "pending" and entry.action in ["consume","finish"] and not seen.has(key) and not inflight.has(key):
				profile.purchase_final(key,"unobserved")
	if manual_restore and requested:
		manual_restore = false
		if provider.platform == "android": sync_open = false
		restore_notice = "Verifying" if not waiting.is_empty() else ("Retry" if bad_row or not data.get("complete",false) else ("Restored" if restored else "No restorable"))
		_status(restore_notice)
	changed.emit()

func _reconcile_play() -> void:
	if inventory_time < 0 or price_time < 0 or absi(price_time-inventory_time) > 30000 or products.is_empty(): return
	inventory_time = -1
	profile.observe_play_ownership(inventory_seen,products,int(Time.get_unix_time_from_system()))

func _exit_tree() -> void:
	if active: provider.release()
