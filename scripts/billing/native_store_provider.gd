class_name NativeStoreProvider
extends BillingProvider

var bridge: Object

func _init(native: Object, store_platform: String) -> void:
	platform = store_platform
	bridge = native
	bridge.connect("billing_event", _event, CONNECT_DEFERRED)

func _event(kind: String, raw: String) -> void:
	var data: Variant = JSON.parse_string(raw)
	if data is Dictionary: event.emit(kind, data)

func connect_store() -> void: bridge.call("connectStore")
func query(ids: Array) -> void: bridge.call("queryProducts", JSON.stringify(ids))
func restore(user_requested: bool) -> void: bridge.call("restorePurchases",user_requested)
func can_launch() -> bool: return bridge.call("canLaunch") == true
func can_verify_restore() -> bool: return platform=="ios" or bridge.call("canVerifyRestore")==true
func launch(product: String, quote: String) -> void: bridge.call("launchPurchase",product,quote)
func finalize(digest: String, action: String) -> void: bridge.call("finalizePurchase",digest,action)
func release() -> void:
	bridge.disconnect("billing_event",_event)
	bridge.call("releaseStore")
