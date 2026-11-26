class_name BillingService
extends Node

signal changed
const PRODUCTS: JSON = preload("res://resources/store/products.json")
var provider: BillingProvider = BillingProvider.new()
var verifier := PurchaseVerificationClient.new()
var products: Dictionary = {}
var state := "Unavailable"
var connected := false
var active := false
var verified_session := false
var asking := false
var flow_product := ""
var flow_started := 0
var presentation_allowed: Callable
var expiry_poll := 0.0
var recovery_code := ""
var queue: Array[Dictionary] = []
var draining := false

func setup(enabled: bool) -> void:
	set_process(false)
	add_child(verifier)
	if not enabled: return
	if OS.get_name() != "Android" or not Engine.has_singleton("VolleyPlayBilling"): return
	active = true
	set_process(true)
	verifier.configure()
	provider = GooglePlayBillingProvider.new(Engine.get_singleton("VolleyPlayBilling"))
	provider.event.connect(_event)
	verifier.bearer = provider.read_session()
	_status("Connecting")
	provider.connect_store()
	if not verifier.bearer.is_empty(): refresh()

func _process(delta: float) -> void:
	if not active: return
	expiry_poll += delta
	if expiry_poll < 1.0: return
	expiry_poll = 0.0
	if verifier.expired():
		verified_session = false
		verifier.clear_wallet()
		changed.emit()
	if not flow_product.is_empty() and Time.get_ticks_msec()-flow_started > 90000 and get_window().has_focus():
		flow_product = ""
		_status("Retry")
		provider.restore()

func _status(next: String) -> void:
	state = next
	changed.emit()

func _event(kind: String, data: Dictionary) -> void:
	match kind:
		"connection":
			connected = data.get("state") == "ready"
			products.clear()
			if connected:
				_status("Loading products")
				provider.query(PRODUCTS.data.keys())
				provider.restore()
			else:
				_status("Unavailable")
		"products":
			products.clear()
			if data.get("code") == 0:
				for row: Dictionary in data.get("items", []):
					if PRODUCTS.data.has(row.get("id")) and not str(row.get("price","")).is_empty() and int(row.get("price_micros",0)) > 0 and str(row.get("currency","")).length() == 3 and not str(row.get("quote","")).is_empty():
						products[row.id] = row
			_status("Ready" if not products.is_empty() else "Unavailable")
		"flow":
			if data.get("code") == 7:
				flow_product = ""
				_status("Retry")
				provider.restore()
				return
			match data.get("state"):
				"cancelled":
					flow_product = ""
					_status("Cancelled")
				"failed", "unavailable":
					flow_product = ""
					_status("Failed")
		"purchases":
			var update: bool = data.get("source","update") == "update"
			if data.get("code") != 0:
				if not update and not flow_product.is_empty(): return
				flow_product = ""
				_status("Cancelled" if data.get("code") == 1 else "Failed")
				return
			for row: Dictionary in data.get("items", []):
				if not PRODUCTS.data.has(row.get("product_id")): continue
				if row.get("state") == "pending":
					if update and flow_product == row.product_id: flow_product = ""
					_status("Pending")
				elif row.get("state") == "purchased":
					if update and flow_product == row.product_id: flow_product = ""
					if not queue.has(row): queue.append(row)
					_status("Purchased")
			_drain()

func refresh() -> void:
	if not active or verifier.bearer.is_empty(): return
	var credential := verifier.bearer
	var result := await verifier.post("wallet", {})
	if credential != verifier.bearer: return
	if result.has("wallet") and verifier.accept(result.wallet):
		verified_session = true
		verifier.account_id = str(verifier.wallet.owner)
		changed.emit()
		_drain()
	elif result.get("error") == "unauthorized":
		verified_session = false
		verifier.bearer = ""
		provider.save_session("")
		verifier.clear_wallet()
		_status("Unavailable")
	else:
		verified_session = false
		changed.emit()

func restore() -> void:
	if not active: return
	if connected:
		provider.restore()
		provider.query(PRODUCTS.data.keys())
	else:
		_status("Connecting")
		provider.connect_store()
	refresh()

func identify(recovery: String, create: bool) -> void:
	if asking or not verifier.configured or not OS.has_feature("billing_license"): return
	asking = true
	var args := {"device":verifier.device,"public":verifier.public_device}
	if not create: args.recovery = recovery.strip_edges()
	var result := await verifier.post("create" if create else "recover", args)
	asking = false
	if not result.has("session"):
		_status("Failed")
		return
	verified_session = false
	verifier.clear_wallet()
	verifier.bearer = str(result.session)
	verifier.account_id = str(result.owner)
	provider.save_session(verifier.bearer)
	recovery_code = str(result.get("recovery",""))
	await refresh()
	if connected: provider.restore()

func confirm_backup() -> void:
	if asking or recovery_code.is_empty(): return
	asking = true
	var result := await verifier.post("confirm-backup", {"recovery":recovery_code})
	asking = false
	if result.has("wallet") and verifier.accept(result.wallet):
		recovery_code = ""
		changed.emit()
	else: _status("Retry")

func can_pay(id: String) -> bool:
	return (not presentation_allowed.is_valid() or presentation_allowed.call()) and connected and products.has(id) and provider.can_launch() and OS.has_feature("billing_license") and verified_session and verifier.wallet.get("recoverable", false) and recovery_code.is_empty() and flow_product.is_empty() and not asking and not draining and not id in verifier.wallet.get("entitlements", [])

func purchase(id: String) -> void:
	if not can_pay(id): return
	flow_product = id
	flow_started = Time.get_ticks_msec()
	var owner := verifier.account_id
	var quote: Dictionary = products[id].duplicate()
	_status("Purchasing")
	var result := await verifier.post("checkout",{"product":id,"currency":quote.currency,"micros":int(quote.price_micros)})
	if flow_product != id: return
	if result.get("state") != "Authorized" or owner != verifier.account_id or not connected or (presentation_allowed.is_valid() and not presentation_allowed.call()) or not verifier.accept(result.get("wallet",{})):
		flow_product = ""
		_status("Failed")
		return
	provider.launch(id, owner, str(quote.quote))

func _drain() -> void:
	if draining or not verified_session or queue.is_empty(): return
	draining = true
	while not queue.is_empty():
		var row: Dictionary = queue.pop_front()
		if row.get("account_id") != verifier.account_id: continue
		_status("Verifying")
		var result := await verifier.post("verify", {"product":row.product_id,"token":row.token})
		if result.has("wallet") and verifier.accept(result.wallet):
			_status(str(result.state))
		else:
			_status("Retry")
			# Play retains unfinished orders. Restore/resume re-queries them.
	draining = false
	changed.emit()

func spend(id: String) -> void:
	if not verified_session or asking or flow_product != "": return
	asking = true
	_status("Verifying")
	var result := await verifier.post("spend", {"item":id,"expected_cost":MetaCatalog.price(id),"request":Crypto.new().generate_random_bytes(16).hex_encode()})
	asking = false
	if result.has("wallet") and verifier.accept(result.wallet): _status("Granted")
	else: _status("Retry")

func rotate_recovery(previous: String, replacement: String) -> void:
	if asking or not verified_session: return
	asking = true
	var result := await verifier.post("rotate-recovery",{"recovery":previous,"replacement":replacement})
	asking = false
	if result.get("state") == "Rotated":
		verified_session = false
		verifier.clear_wallet()
		verifier.bearer = ""
		provider.save_session("")
		await identify(replacement,false)
	else: _status("Retry")

func _exit_tree() -> void:
	if active: provider.release()

