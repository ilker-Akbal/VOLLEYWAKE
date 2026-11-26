class_name AdMobRewardedProvider
extends RewardedProvider

var mobile: Object
var rewarded: Object
var ump: Object
var interstitial: Object
var inter_token := -1
var inter_uid := -1
var requests: Dictionary = {}
var transactions: Dictionary = {}
var proofs: Dictionary = {}
# A late queued earned event needs its receipt, never its fullscreen Java object.
var closed_receipts: Dictionary = {}

func _init() -> void:
	if not AdPolicy.native_build(): return
	for key: String in ["PoingGodotAdMob","PoingGodotAdMobRewardedAd","GeriConsent"]:
		if not Engine.has_singleton(key): return
	mobile = Engine.get_singleton("PoingGodotAdMob")
	rewarded = Engine.get_singleton("PoingGodotAdMobRewardedAd")
	ump = Engine.get_singleton("GeriConsent")
	ump.connect("consent_updated", _consent, CONNECT_DEFERRED)
	mobile.connect("on_initialization_complete", _initialized, CONNECT_DEFERRED)
	rewarded.connect("on_rewarded_ad_loaded", _loaded, CONNECT_DEFERRED)
	rewarded.connect("on_rewarded_ad_failed_to_load", _load_failed, CONNECT_DEFERRED)
	rewarded.connect("on_rewarded_ad_showed_full_screen_content", _shown, CONNECT_DEFERRED)
	rewarded.connect("on_rewarded_ad_failed_to_show_full_screen_content", _show_failed, CONNECT_DEFERRED)
	rewarded.connect("on_rewarded_ad_dismissed_full_screen_content", _closed, CONNECT_DEFERRED)
	rewarded.connect("on_rewarded_ad_user_earned_reward", _reward, CONNECT_DEFERRED)
	if (AdPolicy.developer_ads() or OS.has_feature("release_verify")) and Engine.has_singleton("PoingGodotAdMobInterstitialAd"):
		interstitial = Engine.get_singleton("PoingGodotAdMobInterstitialAd")
		ump.connect("banner_space", _banner_size, CONNECT_DEFERRED)
		interstitial.connect("on_interstitial_ad_loaded", _inter_load, CONNECT_DEFERRED)
		interstitial.connect("on_interstitial_ad_failed_to_load", _inter_error, CONNECT_DEFERRED)
		interstitial.connect("on_interstitial_ad_showed_full_screen_content", _inter_show, CONNECT_DEFERRED)
		interstitial.connect("on_interstitial_ad_failed_to_show_full_screen_content", _inter_error, CONNECT_DEFERRED)
		interstitial.connect("on_interstitial_ad_dismissed_full_screen_content", _inter_close, CONNECT_DEFERRED)

func available() -> bool: return ump != null
func allowed() -> bool: return available() and bool(ump.call("allowed"))
func refresh_consent() -> void: ump.call("refreshConsent")
func privacy_options() -> void: ump.call("privacyOptions")
func initialize_sdk() -> void: mobile.call("initialize")

func commercial_available() -> bool:
	return interstitial != null and not String(ump.call("bannerUnit")).is_empty() and not String(ump.call("interstitialUnit")).is_empty()

func load_banner(request: int) -> void:
	if allowed(): ump.call("loadBanner",request)
	else: banner_space.emit(request,0)

func confirm_banner(request: int, pixels: int) -> void:
	if allowed(): ump.call("confirmBanner",request,pixels)

func drop_banner() -> void:
	if interstitial != null: ump.call("clearBanner")

func _banner_size(request: int, pixels: int) -> void: banner_space.emit(request,pixels)

func load_interstitial(request: int) -> void:
	if not allowed():
		inter_failed.emit(request)
		return
	inter_token = request
	inter_uid = int(interstitial.call("create"))
	interstitial.call("load", String(ump.call("interstitialUnit")), {"mediation_extras":{},"extras":{},"google_request_agent":"Godot-PoingStudios-5.1.0"}, PackedStringArray(), inter_uid)

func show_interstitial(request: int) -> void:
	if request == inter_token and allowed(): interstitial.call("show",inter_uid)
	else: inter_failed.emit(request)

func drop_interstitial(request: int) -> void:
	if request != inter_token or inter_uid < 0: return
	interstitial.call("destroy",inter_uid)
	inter_token = -1
	inter_uid = -1

func _inter_load(uid: int) -> void:
	if uid == inter_uid: inter_loaded.emit(inter_token)
	else: interstitial.call("destroy",uid)

func _inter_error(uid: int, _error: Dictionary) -> void:
	if uid == inter_uid: inter_failed.emit(inter_token)

func _inter_show(uid: int) -> void:
	if uid == inter_uid: inter_shown.emit(inter_token)

func _inter_close(uid: int) -> void:
	if uid == inter_uid: inter_closed.emit(inter_token)

func load_ad(token: int) -> void:
	var unit := String(ump.call("rewardedUnit"))
	if not allowed() or unit.is_empty():
		load_failed.emit(token, -1)
		return
	var uid := int(rewarded.call("create"))
	closed_receipts.erase(uid)
	requests[token] = uid
	rewarded.call("load", unit, {"mediation_extras":{}, "extras":{}, "google_request_agent":"Godot-PoingStudios-5.1.0"}, PackedStringArray(), uid)

func discard(token: int) -> void:
	if requests.has(token):
		rewarded.call("destroy", requests[token])
		requests.erase(token)

func present(token: int, tx: String, run_id: String) -> void:
	if not allowed() or not requests.has(token):
		show_failed.emit(tx)
		return
	var uid: int = requests[token]
	requests.erase(token)
	transactions[uid] = {"tx":tx, "run":run_id, "closed":false, "earned":false}
	rewarded.call("show", uid)

func _consent(ok: bool, options: bool, error: int) -> void: consent.emit(ok,options,error)
func _initialized(_status: Dictionary) -> void: initialized.emit()
func _loaded(uid: int) -> void:
	var token: Variant = requests.find_key(uid)
	if token != null: loaded.emit(token)

func _load_failed(uid: int, error: Dictionary) -> void:
	var token: Variant = requests.find_key(uid)
	if token != null: load_failed.emit(token, int(error.get("code",-1)))

func _shown(uid: int) -> void:
	if transactions.has(uid): showed.emit(transactions[uid].tx)

func _show_failed(uid: int, _error: Dictionary) -> void:
	if transactions.has(uid):
		var tx: String = transactions[uid].tx
		transactions.erase(uid)
		rewarded.call("destroy", uid)
		show_failed.emit(tx)

func _closed(uid: int) -> void:
	if not transactions.has(uid): return
	var current: Dictionary = transactions[uid]
	if current.closed: return
	current.closed = true
	dismissed.emit(current.tx)
	# Native callbacks may still be queued when dismissal arrives first.
	if current.earned:
		_release_closed(uid)
		return
	var tree := Engine.get_main_loop() as SceneTree
	tree.create_timer(30.0).timeout.connect(_release_closed.bind(uid))

func _release_closed(uid: int) -> void:
	if transactions.has(uid) and transactions[uid].closed:
		var item: Dictionary = transactions[uid]
		rewarded.call("destroy", uid)
		transactions.erase(uid)
		if AdPolicy.developer_ads(): print("GERI_ADTEST ad_object_released 0")
		if not item.earned:
			closed_receipts[uid] = item
			if closed_receipts.size() > 32: closed_receipts.erase(closed_receipts.keys()[0])

func _reward(uid: int, _item: Dictionary) -> void:
	var item: Dictionary = transactions.get(uid,closed_receipts.get(uid,{}))
	if item.is_empty(): return
	closed_receipts.erase(uid)
	if item.earned: return
	item.earned = true
	proofs[item.tx] = item.run
	earned.emit(item.tx)
	if item.closed: _release_closed(uid)

func shutdown() -> void:
	drop_banner()
	drop_interstitial(inter_token)
	for native: Object in [ump,mobile,rewarded,interstitial]:
		if native == null: continue
		for info: Dictionary in native.get_signal_list():
			for link: Dictionary in native.get_signal_connection_list(info.name):
				var callback: Callable = link.callable
				if callback.get_object() == self: native.disconnect(info.name,callback)
	for uid: int in requests.values(): rewarded.call("destroy",uid)
	for uid: int in transactions: rewarded.call("destroy",uid)
	requests.clear()
	transactions.clear()
	closed_receipts.clear()
	proofs.clear()

func accepts(tx: String, run_id: String) -> bool: return proofs.get(tx) == run_id
func acknowledged(tx: String) -> void: proofs.erase(tx)
