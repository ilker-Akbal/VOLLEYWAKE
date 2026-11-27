class_name CommercialPlacements
extends Node

signal banner_space_changed(pixels: int)
signal fullscreen(active: bool)
signal diagnostic(event: String, value: int)

enum Inter { EMPTY, LOADING, READY, SHOWING }
const PAGES := [&"menu", &"hangar", &"store", &"result"]
const FAMILIES := [&"campaign", &"classic", &"endless", &"boss_rush", &"challenges"]
const MIN_SECONDS := 12.0
const LOAD_LIMIT := 18.0
const READY_LIMIT := 3300.0
const BANNER_RETRY_GAP := 60

var provider: RewardedProvider
var profile: ProfileStore
var clock: Callable
var page := &""
var removed := false
var blocked := false
var suspended := false
var authorized := false
var sdk_ready := false
var fight_banner := false
var reserved := 0
var confirmed := false
var banner_token := 0
var banner_requested := false
var banner_timeout := 0.0
var banner_after := 0
var inter := Inter.EMPTY
var inter_token := 0
var inter_slot := -1
var inter_time := 0.0
var inter_run := ""
var displayed := false

func setup(source: RewardedProvider, store: ProfileStore, time_source: Callable) -> void:
	provider = source
	profile = store
	clock = time_source
	provider.banner_space.connect(_banner_answer)
	provider.inter_loaded.connect(_inter_loaded)
	provider.inter_failed.connect(_inter_failed)
	provider.inter_shown.connect(_inter_shown)
	provider.inter_closed.connect(_inter_closed)
	set_process(false)

func screen(next: StringName, no_ads: bool, allow_fight: bool) -> void:
	var retain := next == &"combat" and allow_fight and confirmed and not no_ads
	if next == page and removed == no_ads and retain == fight_banner: return
	page = next
	removed = no_ads
	fight_banner = retain
	_drive()

func access(consent: bool, initialized: bool, pause_requests: bool) -> void:
	authorized = consent
	sdk_ready = initialized
	suspended = pause_requests
	_drive()

func cover(value: bool) -> void:
	blocked = value
	_drive()

func needs_sdk() -> bool:
	return not suspended and not removed and not blocked and page in PAGES

func _request_allowed() -> bool:
	return not removed and not suspended and authorized and sdk_ready and provider.allowed()

func _drive() -> void:
	if not _request_allowed():
		_drop_banner()
		if inter != Inter.SHOWING: _drop_inter()
		return
	var resting := page in PAGES
	if blocked or inter == Inter.SHOWING or not (resting or fight_banner):
		_drop_banner()
	elif resting and not banner_requested and int(clock.call()) >= banner_after:
		banner_token += 1
		banner_requested = true
		banner_timeout = LOAD_LIMIT
		diagnostic.emit("banner_load",banner_token)
		set_process(true)
		provider.load_banner(banner_token)
	var count := int(profile.data.get("interstitial_count",0))
	if inter == Inter.SHOWING: return
	if count % 3 != 2:
		_drop_inter()
	elif resting and not blocked and inter == Inter.EMPTY and inter_slot != count + 1:
		inter_slot = count + 1
		inter_token += 1
		inter = Inter.LOADING
		inter_time = LOAD_LIMIT
		set_process(true)
		diagnostic.emit("interstitial_preload",inter_slot)
		provider.load_interstitial(inter_token)

func _banner_answer(request: int, pixels: int) -> void:
	if not banner_requested or request != banner_token: return
	banner_timeout = 0
	if pixels <= 0 or blocked or not _request_allowed() or not (page in PAGES or fight_banner):
		banner_after = int(clock.call()) + BANNER_RETRY_GAP
		_drop_banner()
		diagnostic.emit("banner_unavailable",0)
		return
	reserved = pixels
	diagnostic.emit("banner_space",pixels)
	banner_space_changed.emit(pixels)

func confirm_space(pixels: int) -> void:
	if pixels <= 0 or pixels != reserved or not banner_requested or blocked or not _request_allowed(): return
	confirmed = true
	provider.confirm_banner(banner_token,pixels)

func _drop_banner() -> void:
	if banner_requested:
		banner_requested = false
		banner_token += 1
		provider.drop_banner()
	banner_timeout = 0
	confirmed = false
	fight_banner = false
	if reserved != 0:
		reserved = 0
		banner_space_changed.emit(0)

func natural_result(id: String, seconds: float, family: StringName, trained: bool) -> void:
	if page != &"result" or removed or suspended or not trained or seconds < MIN_SECONDS or family not in FAMILIES: return
	var ready := inter == Inter.READY and not blocked and _request_allowed() and inter_time > 0
	if profile.observe_interstitial(id,int(clock.call()),ready):
		inter_run = id
		inter = Inter.SHOWING
		displayed = false
		inter_time = 12.0
		_drop_banner()
		fullscreen.emit(true)
		set_process(true)
		diagnostic.emit("interstitial_reserved",int(profile.data.interstitial_count))
		provider.show_interstitial(inter_token)
	else:
		_drive()

func _inter_loaded(request: int) -> void:
	if request != inter_token or inter != Inter.LOADING: return
	if not _request_allowed():
		_drop_inter()
		return
	inter = Inter.READY
	inter_time = READY_LIMIT
	diagnostic.emit("interstitial_ready",inter_slot)

func _inter_shown(request: int) -> void:
	if request == inter_token and inter == Inter.SHOWING and not displayed:
		displayed = true
		profile.mark_interstitial(inter_run,int(clock.call()))
		diagnostic.emit("interstitial_shown",inter_slot)

func _inter_failed(request: int) -> void:
	if request != inter_token or inter == Inter.EMPTY: return
	diagnostic.emit("interstitial_unavailable",inter_slot)
	_finish_inter()

func _inter_closed(request: int) -> void:
	if request == inter_token and inter == Inter.SHOWING:
		profile.mark_interstitial(inter_run,int(clock.call()))
		diagnostic.emit("interstitial_closed",inter_slot)
		_finish_inter()

func _finish_inter() -> void:
	var had_screen := inter == Inter.SHOWING
	_drop_inter()
	if had_screen:
		fullscreen.emit(false)
		_drive()

func _drop_inter() -> void:
	if inter == Inter.EMPTY: return
	inter = Inter.EMPTY
	provider.drop_interstitial(inter_token)
	inter_token += 1
	inter_time = 0.0
	displayed = false

func _process(delta: float) -> void:
	if banner_requested and banner_timeout > 0:
		banner_timeout -= delta
		if banner_timeout <= 0: _banner_answer(banner_token,0)
	if inter in [Inter.LOADING,Inter.READY] or (inter == Inter.SHOWING and not displayed and DisplayServer.window_is_focused()):
		inter_time -= delta
		if inter_time <= 0:
			if inter == Inter.READY: _drop_inter()
			else: _inter_failed(inter_token)
	set_process(banner_timeout > 0 or inter in [Inter.READY,Inter.LOADING] or (inter == Inter.SHOWING and not displayed))

func _exit_tree() -> void:
	_drop_banner()
	_drop_inter()
