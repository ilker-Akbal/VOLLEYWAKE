class_name RewardedAdService
extends Node

signal changed
signal fullscreen(active: bool)
signal banner_space_changed(bottom_pixels: int)
enum State { UNSUPPORTED, DISABLED, CONSENT_REQUIRED, INITIALIZING, LOADING, READY, SHOWING, REWARD_EARNED, CLOSED, FAILED }
const RULES: AdPolicy = preload("res://resources/ads/policy.tres")
var state := State.DISABLED
var provider: RewardedProvider
var placements: CommercialPlacements
var profile: ProfileStore
var logbook := AdUXLog.new()
var native_test := false
var options_required := false
var privacy_open := false
var consent_pending := false
var payment_open := false
var permitted := false
var initialized := false
var initializing := false
var suspended := false
var visible_ad := false
var shown_native := false
var candidate := ""
var token := 0
var current_tx := ""
var message := ""
var amount := 0
var credited := 0
var loads := 0
var remaining := 0.0
var retry_in := 0.0
var waiting_rewards: Dictionary = {}
var replay_ad := false
var wall_start := int(Time.get_unix_time_from_system())
var ticks_start := Time.get_ticks_msec()

func _ready() -> void: set_process(false)

func setup(store: ProfileStore, skip: bool, test_double: RewardedProvider = null) -> void:
	profile = store
	provider = RewardedProvider.new()
	state = State.UNSUPPORTED if OS.get_name() not in ["Android","iOS"] else State.DISABLED
	if skip: return
	if test_double != null:
		if not OS.has_feature("editor") or not "--script" in OS.get_cmdline_args(): return
		if not store.path.is_empty() and not store.path.replace("\\","/").begins_with(OS.get_temp_dir().replace("\\","/")+"/"): return
		provider = test_double
	elif AdPolicy.native_build():
		provider = IOSAdsProvider.new() if OS.get_name() == "iOS" else AdMobRewardedProvider.new()
	if not provider.available(): return
	native_test = true
	provider.consent.connect(_consent)
	provider.initialized.connect(_initialized)
	provider.loaded.connect(_loaded)
	provider.load_failed.connect(_load_failed)
	provider.showed.connect(_shown)
	provider.dismissed.connect(_closed)
	provider.show_failed.connect(_show_failed)
	provider.earned.connect(_earned)
	trace_event("placements_supported",int(provider.commercial_available()))
	if provider.commercial_available():
		placements = CommercialPlacements.new()
		add_child(placements)
		placements.setup(provider,profile,now)
		placements.banner_space_changed.connect(func(pixels: int) -> void: banner_space_changed.emit(pixels))
		placements.fullscreen.connect(func(active: bool) -> void: fullscreen.emit(active))
		placements.diagnostic.connect(trace_event)
	refresh_consent()

func surface(page: StringName, remove_ads: bool, combat_opt_in: bool = false) -> void:
	if placements == null: return
	placements.screen(page,remove_ads,combat_opt_in and AdPolicy.developer_ads())
	_maybe_initialize()

func natural_result(run_id: String, elapsed: float, family: StringName, trained: bool) -> void:
	if placements != null: placements.natural_result(run_id,elapsed,family,trained)

func confirm_banner_space(bottom_pixels: int) -> void:
	if placements != null: placements.confirm_space(bottom_pixels)

func can_open_payment() -> bool:
	return not visible_ad and not consent_pending and not privacy_open and (placements == null or placements.inter != CommercialPlacements.Inter.SHOWING)

func set_payment_open(value: bool) -> void:
	if payment_open == value: return
	payment_open = value
	_access()

func _access() -> void:
	if placements != null: placements.access(permitted,initialized,suspended or payment_open)

func _maybe_initialize() -> void:
	if initialized or initializing or suspended or not permitted or not provider.allowed(): return
	if candidate.is_empty() and (placements == null or not placements.needs_sdk()): return
	initializing = true
	trace_event("sdk_initializing")
	remaining = RULES.load_timeout
	_state(State.INITIALIZING)
	provider.initialize_sdk()

func now() -> int:
	return mini(int(Time.get_unix_time_from_system()),wall_start+floori((Time.get_ticks_msec()-ticks_start)/1000.0))

func _state(value: State) -> void:
	state = value
	set_process(state in [State.LOADING,State.READY,State.INITIALIZING] or (state == State.SHOWING and not shown_native) or retry_in > 0 or not waiting_rewards.is_empty())
	changed.emit()

func refresh_consent() -> void:
	if not native_test or suspended or payment_open: return
	consent_pending = true
	permitted = false
	_access()
	_state(State.CONSENT_REQUIRED)
	provider.refresh_consent()

func privacy() -> void:
	if payment_open or consent_pending or not options_required or visible_ad or suspended or privacy_open or (placements != null and placements.inter == CommercialPlacements.Inter.SHOWING): return
	_cancel_load()
	permitted = false
	privacy_open = true
	if placements != null: placements.cover(true)
	_access()
	fullscreen.emit(true)
	_state(State.CONSENT_REQUIRED)
	provider.privacy_options()

func _consent(ok: bool, options: bool, code: int) -> void:
	trace_event("consent_can_request", int(ok and provider.allowed()))
	consent_pending = false
	options_required = options
	if privacy_open:
		privacy_open = false
		fullscreen.emit(false)
		if placements != null: placements.cover(false)
	permitted = ok and provider.allowed() and not suspended
	_access()
	if not permitted:
		_cancel_load()
		_state(State.CONSENT_REQUIRED)
		if code != 0: trace_event("consent_error",code)
		return
	if code != 0: trace_event("consent_error",code)
	if state not in [State.LOADING,State.READY,State.INITIALIZING,State.SHOWING,State.REWARD_EARNED]:
		_state(State.CLOSED)
	_try_load()
	_maybe_initialize()

func _initialized() -> void:
	if initialized or not provider.available(): return
	initialized = true
	trace_event("sdk_initialized")
	initializing = false
	_access()
	if permitted and not suspended:
		_state(State.CLOSED)
		_try_load()

func result(run_id: String) -> void:
	if candidate == run_id: return
	leave(false)
	if not native_test or suspended or (placements != null and placements.inter_run == run_id) or not RULES.eligible(profile.data,run_id,now()): return
	candidate = run_id
	amount = RULES.bonus(profile.data.receipt.base)
	_try_load()

func _try_load() -> void:
	if candidate.is_empty() or suspended or not permitted or not provider.allowed(): return
	if state in [State.LOADING,State.READY] or visible_ad or loads >= RULES.max_loads: return
	if not RULES.eligible(profile.data,candidate,now()): return
	if not initialized:
		_maybe_initialize()
		return
	token += 1
	loads += 1
	message = "ad_loading"
	remaining = RULES.load_timeout
	retry_in = 0
	_state(State.LOADING)
	trace_event("ad_load_started")
	provider.load_ad(token)

func _loaded(id: int) -> void:
	if id != token or state != State.LOADING or candidate.is_empty() or suspended: return
	if not permitted or not provider.allowed():
		_cancel_load()
		_state(State.CONSENT_REQUIRED)
		return
	remaining = 3300.0
	message = ""
	trace_event("reward_offer_available")
	_state(State.READY)

func _load_failed(id: int, code: int) -> void:
	if id != token or state != State.LOADING: return
	provider.discard(token)
	message = "ad_unavailable"
	if provider is IOSAdsProvider:
		match code:
			1: message = "ad_no_fill"
			-2,2,5: message = "ad_network_unavailable"
	trace_event("ad_load_failed",code)
	if loads < RULES.max_loads: retry_in = RULES.retry_seconds * pow(2.0, loads-1)
	_state(State.FAILED)

func offer_status() -> String:
	if not message.is_empty(): return message
	if state==State.CONSENT_REQUIRED or not permitted: return "ad_consent_waiting"
	if state in [State.INITIALIZING,State.LOADING]: return "ad_loading"
	return "ad_unavailable"

func ready_for(run_id: String) -> bool:
	return not payment_open and state == State.READY and candidate == run_id and not suspended and permitted and provider.allowed() and (placements == null or placements.inter != CommercialPlacements.Inter.SHOWING) and RULES.eligible(profile.data,run_id,now())

func select(run_id: String) -> bool:
	if not ready_for(run_id): return false
	var tx := profile.reserve_ad(run_id,now(),RULES)
	if tx.is_empty():
		_cancel_load()
		_state(State.FAILED)
		return false
	current_tx = tx
	shown_native = false
	visible_ad = true
	if placements != null: placements.cover(true)
	remaining = RULES.show_start_timeout
	trace_event("reward_offer_selected")
	fullscreen.emit(true)
	_state(State.SHOWING)
	provider.present(token,tx,run_id)
	return true

func _shown(tx: String) -> void:
	if tx == current_tx and visible_ad and not shown_native:
		shown_native = true
		profile.mark_ad_shown(tx,now())
		set_process(not waiting_rewards.is_empty())
		trace_event("ad_shown")

func _show_failed(tx: String) -> void:
	if tx != current_tx or not visible_ad: return
	if not shown_native: profile.failed_ad(tx)
	message = "ad_unavailable"
	trace_event("ad_show_failed")
	_finish_screen(State.FAILED)

func _closed(tx: String) -> void:
	if tx != current_tx or not visible_ad: return
	profile.mark_ad_shown(tx,now())
	trace_event("ad_closed")
	replay_ad = true
	_finish_screen(State.CLOSED)

func _finish_screen(next: State) -> void:
	visible_ad = false
	if placements != null: placements.cover(false)
	fullscreen.emit(false)
	_state(next)

func _earned(tx: String) -> void:
	var row: Dictionary = profile.data.ad_transactions.get(tx,{})
	if row.is_empty() or not provider.accepts(tx,row.run): return
	trace_event("reward_earned")
	var award := profile.settle_ad(tx,provider)
	if award > 0:
		waiting_rewards.erase(tx)
		provider.acknowledged(tx)
		trace_event("reward_committed",award)
		if row.run == candidate:
			credited = award
			message = "ad_credited"
		if visible_ad and tx == current_tx: _state(State.REWARD_EARNED)
		else: changed.emit()
	elif profile.last_error != OK:
		waiting_rewards[tx] = 2.0
		set_process(true)
	else:
		waiting_rewards.erase(tx)
		provider.acknowledged(tx)
		trace_event("duplicate_reward_rejected")

func _cancel_load() -> void:
	if provider != null and state in [State.LOADING,State.READY]: provider.discard(token)
	token += 1
	retry_in = 0

func leave(retry: bool) -> void:
	if visible_ad: return
	if retry and replay_ad: trace_event("replay_after_ad")
	replay_ad = false
	_cancel_load()
	candidate = ""
	message = ""
	amount = 0
	credited = 0
	current_tx = ""
	loads = 0
	if native_test and initialized: _state(State.CLOSED if permitted else State.CONSENT_REQUIRED)

func suspend(value: bool) -> void:
	suspended = value
	_access()
	leave(false)
	if value:
		permitted = false
		logbook.close()
		if native_test: _state(State.DISABLED)
	elif native_test:
		refresh_consent()

func trace_event(event: String, value: int = 0) -> void:
	if AdPolicy.developer_ads() or OS.has_feature("editor"): logbook.event(event,value)
	if native_test and AdPolicy.developer_ads(): print("GERI_ADTEST ",event," ",value)

func _process(delta: float) -> void:
	for tx: String in waiting_rewards.keys():
		waiting_rewards[tx] -= delta
		if waiting_rewards[tx] <= 0: _earned(tx)
	if state == State.LOADING or state == State.READY or state == State.INITIALIZING:
		remaining -= delta
		if remaining <= 0:
			if state == State.LOADING: _load_failed(token,-2)
			elif state == State.READY:
				_cancel_load()
				_state(State.CLOSED)
			else:
				initializing = false
				message = "ad_network_unavailable"
				_state(State.FAILED)
	elif state == State.SHOWING and not shown_native:
		if DisplayServer.get_name() == "headless" or DisplayServer.window_is_focused():
			remaining -= delta
			if remaining <= 0:
				# An unknown presentation still consumes the conservative frequency slot.
				message = "ad_unavailable"
				trace_event("ad_start_timeout")
				_finish_screen(State.FAILED)
	elif retry_in > 0:
		retry_in -= delta
		if retry_in <= 0: _try_load()
	else: set_process(not waiting_rewards.is_empty())

func _exit_tree() -> void:
	_cancel_load()
	if provider != null: provider.shutdown()
	logbook.close()
