class_name IOSAdsProvider
extends RewardedProvider

var native: Object
var permitted := false
var receipts: Dictionary = {}
var proofs: Dictionary = {}
var closed_receipts: Dictionary = {}

func _init() -> void:
	if Engine.has_singleton("VolleyIOSAds"):
		native = Engine.get_singleton("VolleyIOSAds")
		native.connect("ad_event", _event, CONNECT_DEFERRED)

func available() -> bool: return native != null and bool(native.call("supported"))
func allowed() -> bool: return available() and permitted
func commercial_available() -> bool: return available()
func send(action: String, token: int = 0, value: int = 0) -> void:
	if native != null: native.call("command",action,token,value)
func refresh_consent() -> void: send("consent")
func privacy_options() -> void: send("privacy")
func initialize_sdk() -> void: send("initialize")
func load_banner(token: int) -> void: send("banner",token)
func confirm_banner(token: int, pixels: int) -> void: send("confirm_banner",token,pixels)
func drop_banner() -> void: send("drop_banner")
func load_interstitial(token: int) -> void: send("load_inter",token)
func show_interstitial(token: int) -> void: send("show_inter",token)
func drop_interstitial(token: int) -> void: send("drop_inter",token)
func load_ad(token: int) -> void: send("load_reward",token)
func discard(token: int) -> void: send("drop_reward",token)
func present(token: int, tx: String, run_id: String) -> void:
	receipts[token] = {"tx":tx,"run":run_id,"closed":false,"earned":false}
	send("show_reward",token)

func _event(kind: String, token: int, value: int) -> void:
	match kind:
		"consent":
			permitted = bool(token & 1)
			consent.emit(permitted,bool(token & 2),value)
		"ready": initialized.emit()
		"banner": banner_space.emit(token,value)
		"inter_loaded": inter_loaded.emit(token)
		"inter_failed": inter_failed.emit(token)
		"inter_shown": inter_shown.emit(token)
		"inter_closed": inter_closed.emit(token)
		"reward_loaded": loaded.emit(token)
		"reward_failed": load_failed.emit(token,value)
		"reward_shown","reward_closed","reward_earned","reward_show_failed":
			var item: Dictionary = receipts.get(token,closed_receipts.get(token,{}))
			if item.is_empty(): return
			match kind:
				"reward_shown": showed.emit(item.tx)
				"reward_show_failed":
					receipts.erase(token)
					show_failed.emit(item.tx)
				"reward_earned":
					if item.earned: return
					item.earned = true
					closed_receipts.erase(token)
					proofs[item.tx] = item.run
					earned.emit(item.tx)
				"reward_closed":
					if item.closed: return
					item.closed = true
					dismissed.emit(item.tx)
					var tree := Engine.get_main_loop() as SceneTree
					tree.create_timer(30.0).timeout.connect(_release_closed.bind(token))
			if item.earned and item.closed: receipts.erase(token)

func _release_closed(token: int) -> void:
	var item: Dictionary = receipts.get(token,{})
	if item.is_empty(): return
	receipts.erase(token)
	if not item.earned:
		closed_receipts[token] = item
		if closed_receipts.size()>32: closed_receipts.erase(closed_receipts.keys()[0])

func accepts(tx: String, run_id: String) -> bool: return proofs.get(tx) == run_id
func acknowledged(tx: String) -> void: proofs.erase(tx)
func shutdown() -> void:
	if native != null:
		native.disconnect("ad_event",_event)
		send("stop")
	receipts.clear()
	closed_receipts.clear()
	proofs.clear()
