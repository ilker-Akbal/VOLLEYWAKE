class_name GooglePlayBillingProvider
extends BillingProvider

var bridge: Object

func _init(native: Object) -> void:
	bridge = native
	bridge.connect("billing_event", _event)

func _event(kind: String, raw: String) -> void:
	var data: Variant = JSON.parse_string(raw)
	if data is Dictionary: event.emit(kind, data)

func connect_store() -> void: bridge.call("connectStore")
func query(ids: Array) -> void: bridge.call("queryProducts", JSON.stringify(ids))
func restore() -> void: bridge.call("restorePurchases")
func can_launch() -> bool: return bridge.call("canLaunch") == true
func launch(product: String, owner: String, quote: String) -> void: bridge.call("launchPurchase", product, owner, quote)
func read_session() -> String: return str(bridge.call("readStoreSession"))
func save_session(value: String) -> bool: return bridge.call("saveStoreSession", value) == true
func release() -> void:
	if bridge.is_connected("billing_event", _event): bridge.disconnect("billing_event", _event)
	bridge.call("releaseStore")

