class_name OrbitGame
extends Control

const RULES: GameBalance = preload("res://resources/balance/arcade.tres")
const LANGUAGES: Array[Translation] = [preload("res://resources/i18n/en.tres"), preload("res://resources/i18n/tr.tres")]
@onready var arena: ArenaView = $Arena
@onready var ui: GameUI = $UI
@onready var audio: GameAudio = $Audio
var run := RunSession.new(RULES)
var pointer := OrbitInput.new()
var ads := RewardedAdService.new()
var billing := BillingService.new()
var banner_pixels := 0
var combat_band := 0
var battle_layout_locked := false
var play_rect := Rect2()
var app_focused := true
var identity_dialog: AcceptDialog
var ad_overlay_active := false
var previous_mute := false
var profile: ProfileStore
var developer_preview := false
var regular_profile: ProfileStore
var playtest := PlaytestSession.new()
var playtest_folder := "user://playtests"
var seed_rng := RandomNumberGenerator.new()
var fixed_seed: int = -1
var desktop_cap := Engine.max_fps
var ticket_failed := false
var initialized: bool = false
var last_back_request_ms: int = -1000

func _ready() -> void:
	if developer_preview and (profile == null or not profile.path.is_empty()):
		profile = ProfileStore.new("")
	elif profile == null:
		profile = ProfileStore.new()
	for catalog: Translation in LANGUAGES:
		TranslationServer.add_translation(catalog)
	TranslationServer.set_locale(profile.data.language)
	get_window().title = "VOLLEYWAKE"
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	Input.use_accumulated_input = false
	seed_rng.randomize()
	for arg: String in OS.get_cmdline_user_args():
		if not AdPolicy.research_build(): break
		if arg == "--qa-playtest":
			playtest.origin = "qa"
		if arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int():
			fixed_seed = arg.trim_prefix("--seed=").to_int()
	arena.run = run
	arena.fx.cap = RULES.effect_limit
	regular_profile = profile
	add_child(ads)
	ui.overlay.ads = ads
	ui.overlay.billing = billing
	add_child(billing)
	ui.setup(run, profile)
	ui.command.connect(_command)
	run.state_changed.connect(_state_changed)
	run.feedback.connect(_feedback)
	run.trained.connect(_trained)
	run.arc_link.connect(arena.draw_link)
	run.segment_started.connect(_segment_started)
	run.power_picked.connect(playtest.picked)
	playtest.run = run
	if AdPolicy.research_build() and not developer_preview and ("--playtest" in OS.get_cmdline_user_args() or "--qa-playtest" in OS.get_cmdline_user_args()):
		_toggle_playtest()
	ads.changed.connect(_ad_changed)
	ads.fullscreen.connect(_ad_fullscreen)
	ads.banner_space_changed.connect(_banner_space)
	billing.presentation_allowed = func() -> bool: return app_focused and ui.overlay.shown == &"store" and not ad_overlay_active and ads.can_open_payment()
	billing.changed.connect(_wallet_changed)
	billing.setup(not developer_preview and not playtest.enabled() and not AdPolicy.research_build())
	ads.setup(regular_profile,developer_preview or playtest.enabled())
	set_process(playtest.enabled())
	resized.connect(_layout)
	_apply_settings()
	initialized = true
	_wallet_changed()
	_ad_surface()
	_layout()

func _process(_delta: float) -> void:
	playtest.frame(Time.get_ticks_usec())

func _layout() -> void:
	if not initialized:
		return
	var safe := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var pixels := Rect2(DisplayServer.get_display_safe_area())
		var window_size := Vector2(get_window().size)
		if pixels.has_area() and window_size.x > 0 and window_size.y > 0:
			var ratio := size / window_size
			var local := pixels.position - Vector2(get_window().position)
			var clipped := safe.intersection(Rect2(local * ratio, pixels.size * ratio))
			if clipped.has_area():
				safe = clipped
	var dp_per_unit := 0.0
	if OS.has_feature("mobile") and size.x > 0:
		var dpi := DisplayServer.screen_get_dpi()
		if dpi > 0: dp_per_unit = get_window().size.x / size.x * 160.0 / dpi
	var available := safe
	var sy := size.y / maxf(1.0, get_window().size.y)
	if banner_pixels > 0:
		available.size.y = maxf(1, minf(safe.end.y, size.y - banner_pixels * sy) - safe.position.y)
	play_rect = available
	var resting := run.state in [RunSession.State.MENU, RunSession.State.WON, RunSession.State.LOST]
	var anchor := ads.native_test and not developer_preview and not playtest.enabled() and resting
	ui.arrange(available, arena, dp_per_unit, safe if anchor else Rect2())
	if battle_layout_locked:
		var fixed := safe
		fixed.size.y = maxf(1, minf(safe.end.y, size.y - combat_band * sy) - safe.position.y)
		arena.position = fixed.get_center()
		arena.scale = Vector2.ONE * minf(fixed.size.x / 1080.0, fixed.size.y / 1920.0)
	ads.confirm_banner_space(banner_pixels)

func _physics_process(delta: float) -> void:
	if initialized:
		run.tick(delta)
		audio.intensity = clampf(run.director.wave * 0.17 + minf(0.30, run.combo * 0.012), 0, 1) if run.state == RunSession.State.PLAYING else 0.0

func _input(event: InputEvent) -> void:
	if ad_overlay_active:
		get_viewport().set_input_as_handled()
		return
	if not initialized:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode in [KEY_ESCAPE, KEY_BACK]:
			_back()
			get_viewport().set_input_as_handled()
		return
	if not run.active() or ui.overlay.visible:
		return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var pos := OrbitInput.point(event)
	if not play_rect.has_point(pos):
		if pointer.owner != OrbitInput.FREE and pointer.read(event) != OrbitInput.Action.NONE:
			pointer.reset()
			run.handle(OrbitInput.Action.CANCEL,Vector2.ZERO)
		get_viewport().set_input_as_handled()
		return
	if pointer.owner == OrbitInput.FREE and ui.pause_button.get_global_rect().has_point(pos):
		return
	var was_owned := pointer.owner != OrbitInput.FREE
	var action := pointer.read(event)
	if action != OrbitInput.Action.NONE:
		run.handle(action, arena.get_global_transform_with_canvas().affine_inverse() * pos)
		get_viewport().set_input_as_handled()
	elif was_owned:
		get_viewport().set_input_as_handled()

func _command(key: StringName, value: Variant = null) -> void:
	if ad_overlay_active: return
	if key != &"pick":
		audio.play_event(&"menu")
	match key:
		&"store":
			if run.state == RunSession.State.MENU:
				ui.overlay.store.open()
				ui.overlay.render(&"store",false)
		&"restore_store":
			if ui.overlay.shown == &"store": billing.restore()
		&"buy_product":
			if ui.overlay.shown == &"store": billing.purchase(str(value))
		&"store_identity":
			if ui.overlay.shown == &"store": _identity()
		&"preview_store_item":
			if ui.overlay.shown == &"store" and str(value) in MetaCatalog.premium_ids():
				ui.overlay.collection.open(&"hangar",profile)
				ui.overlay.collection.preview_item(str(value))
				ui.overlay.render(&"hangar",false)
		&"about": ui.overlay.render(&"about",false)
		&"combat_ads":
			if AdPolicy.developer_ads() and not playtest.enabled():
				ui.overlay.combat_ads = not ui.overlay.combat_ads
				ui.overlay.render(&"settings",false)
		&"watch_reward":
			if run.state in [RunSession.State.WON,RunSession.State.LOST] and not developer_preview and not playtest.enabled(): ads.select(run.run_id)
		&"ad_privacy": ads.privacy()
		&"ad_ux":
			if AdPolicy.developer_ads() and ads.native_test and not playtest.enabled() and run.state == RunSession.State.MENU:
				if ads.logbook.file != null: ads.logbook.close()
				else: ads.logbook.open()
				ui.refresh(false)
		&"hangar", &"modes", &"challenges", &"achievements", &"reward_details":
			if key == &"reward_details" or run.state == RunSession.State.MENU:
				ui.overlay.collection.open(key, profile)
				ui.overlay.render(key, bool(profile.data.effects))
		&"buy", &"equip_item":
			if run.state != RunSession.State.MENU or ui.overlay.shown != &"hangar": return
			var id := String(value)
			var was_owned: Array = profile.data.owned.duplicate()
			var earned_before: Array = profile.data.achieved.duplicate()
			if key == &"buy":
				if profile.data.crystals < MetaCatalog.price(id) and not profile.owns(id) and profile.can_afford(id):
					billing.spend(id)
					return
				var status := profile.buy(id)
				ui.overlay.collection.notice = status
				if status == "purchased":
					var purchase_bonus := 0
					for badge: String in profile.data.achieved:
						if not badge in earned_before: purchase_bonus += int(MetaCatalog.RULES.achievements[badge].reward)
					playtest.event("crystal_spend", {"item": id, "amount": MetaCatalog.price(id), "achievement_crystals": purchase_bonus})
					for item: String in profile.data.owned:
						if not item in was_owned: playtest.event("content_unlock", {"item": item})
					for badge: String in profile.data.achieved:
						if not badge in earned_before: playtest.event("achievement", {"id": badge})
			elif profile.equip(id):
				ui.overlay.collection.notice = "equipped_item"
			elif profile.last_error != OK:
				ui.overlay.collection.notice = "save_error"
			_apply_settings()
			ui.refresh(false)
		&"play", &"run_again", &"replay", &"start_mode":
			if key == &"run_again" and not developer_preview and run.reward.is_empty() and profile.last_error != OK:
				run.reward = _record_result()
				if run.reward.is_empty() and profile.last_error != OK:
					ui.refresh(false)
					return
			if key == &"run_again" and not run.state in [RunSession.State.WON, RunSession.State.LOST]: return
			if key != &"run_again" and run.state != RunSession.State.MENU: return
			if key == &"start_mode":
				if not MetaCatalog.MODES.has(String(value)) or (value == "boss_rush" and not profile.data.trained): return
				run.mode = MetaCatalog.MODES[String(value)]
			elif key != &"run_again":
				run.mode = MetaCatalog.MODES["classic"]
			ads.leave(key == &"run_again")
			run.equipment = MetaCatalog.EQUIPMENT[profile.data.selected.equipment]
			run.selected_looks = profile.data.selected.duplicate()
			ui.overlay.shown = &""
			ui.overlay.abandoned = false
			ui.hud.overflow_time = 0.0
			arena.set_cover(false)
			if key == &"run_again":
				playtest.event("voluntary_retry")
			run.first_warden = profile.data.runs == 0
			run.start(fixed_seed if fixed_seed >= 0 else seed_rng.randi(), run.mode.family == &"classic" and (key == &"replay" or not profile.data.trained))
		&"pause": run.pause()
		&"resume": run.resume()
		&"pick": run.select(int(value))
		&"end_run":
			ui.overlay.abandoned = true
			run.end_early()
		&"menu":
			if not developer_preview and run.reward.is_empty() and profile.last_error != OK and run.state in [RunSession.State.WON,RunSession.State.LOST]:
				run.reward = _record_result()
				if run.reward.is_empty() and profile.last_error != OK: return
			ui.overlay.shown = &""
			ads.leave(false)
			run.return_to_menu()
		&"leave_unsaved":
			if run.state in [RunSession.State.WON,RunSession.State.LOST] and run.reward.is_empty() and profile.last_error != OK:
				ads.leave(false)
				ui.overlay.shown = &""
				run.return_to_menu()
		&"playtest": _toggle_playtest()
		&"display_options": ui.overlay.render(&"display_options", false)
		&"quality":
			profile.data.quality = DisplaySettings.next(profile.data.quality, ["low","standard","high"])
			_save_settings()
		&"frame_rate":
			var current := String(profile.data.frame_rate)
			if current == "default": current = "60" if OS.has_feature("mobile") else "auto"
			profile.data.frame_rate = DisplaySettings.next(current, DisplaySettings.rates(ui.overlay.refresh_hz))
			_save_settings()
		&"settings":
			ui.overlay.render(&"settings", bool(profile.data.effects) and bool(profile.data.shake))
		&"back":
			if ui.overlay.shown in [&"display_options", &"about"]:
				ui.overlay.render(&"settings",false)
				return
			ui.overlay.shown = &""
			ui.refresh()
		&"music", &"sfx":
			profile.data[key] = clampf(snappedf(float(profile.data[key]) + float(value), 0.05), 0.0, 1.0)
			_save_settings()
		&"language":
			profile.data.language = "tr" if profile.data.language == "en" else "en"
			TranslationServer.set_locale(profile.data.language)
			_save_settings()
		&"shake", &"haptics", &"effects":
			profile.data[key] = not bool(profile.data[key])
			_save_settings()

	_ad_surface()
	if ads.native_test and key in [&"store", &"back", &"hangar", &"menu", &"preview_store_item"]: _layout()

func _toggle_playtest() -> void:
	if not AdPolicy.research_build(): return
	if run.state != RunSession.State.MENU:
		return
	if playtest.enabled():
		playtest.close()
		profile = regular_profile
		ui.overlay.new_record = false
	else:
		if not playtest.open_session(playtest_folder):
			ui.overlay.test_error = true
			ui.refresh(false)
			return
		profile = ProfileStore.new("")
		for k: String in ["language", "music", "sfx", "shake", "effects", "haptics", "quality", "frame_rate"]:
			profile.data[k] = regular_profile.data[k]
	ads.suspend(playtest.enabled())
	set_process(playtest.enabled())
	ui.profile = profile
	ui.overlay.profile = profile
	ui.overlay.test_active = playtest.enabled()
	ui.overlay.test_error = false
	TranslationServer.set_locale(profile.data.language)
	_apply_settings()
	ui.refresh(false)

func _save_settings() -> void:
	ui.overlay.settings_failed = not profile.save()
	TranslationServer.set_locale(profile.data.language)
	_apply_settings()
	ui.refresh(false)

func _apply_settings() -> void:
	audio.set_gains(profile.data.music, profile.data.sfx)
	audio.set_theme(str(profile.data.selected.core))
	arena.look = profile.data.selected.duplicate()
	arena.quality = profile.data.quality
	arena.fx.decorative_fraction = {"low": 0.35, "standard": 0.8, "high": 1.0}[arena.quality]
	arena.fx.cap = 40 if arena.quality == "low" else RULES.effect_limit
	ui.overlay.refresh_hz = DisplayServer.screen_get_refresh_rate() if DisplayServer.get_name() != "headless" else -1.0
	Engine.max_fps = DisplaySettings.target(profile.data.frame_rate, arena.quality, ui.overlay.refresh_hz, OS.has_feature("mobile"), desktop_cap)
	arena.detail = profile.data.effects
	arena.shake_enabled = profile.data.shake
	run.intense = profile.data.effects

func _segment_started(tutorial: bool) -> void:
	if not tutorial and not developer_preview:
		ticket_failed = not profile.register_run(run.run_id)
	playtest.segment(tutorial)

func _record_result() -> Dictionary:
	if ticket_failed:
		ticket_failed = not profile.register_run(run.run_id)
		if ticket_failed: return {}
	return profile.record(run)

func _trained() -> void:
	playtest.tutorial_finish(true)
	var newly_trained: bool = not "learned" in profile.data.achieved
	profile.data.trained = true
	if profile.save() and newly_trained and "learned" in profile.data.achieved:
		playtest.event("achievement", {"id": "learned"})
	audio.play_event(&"upgrade")

func _state_changed() -> void:
	pointer.reset()
	var menu_open := run.state == RunSession.State.MENU
	if arena.cover != menu_open:
		arena.set_cover(menu_open)
	else:
		arena.queue_redraw()
	if run.state in [RunSession.State.WON, RunSession.State.LOST]:
		if not developer_preview and run.reward.is_empty():
			run.reward = _record_result()
		ui.overlay.new_record = run.reward.get("best", false)
		if not developer_preview and not playtest.enabled() and not run.reward.is_empty():
			ads.surface(&"result",_ads_removed())
			ads.natural_result(run.run_id,run.elapsed,run.mode.family,profile.data.trained and not ui.overlay.abandoned)
			ads.result(run.run_id)
	playtest.state_changed()
	ui.refresh()
	_ad_surface()
	if run.active() and not battle_layout_locked:
		combat_band = banner_pixels
		battle_layout_locked = true
	elif run.state in [RunSession.State.MENU, RunSession.State.WON, RunSession.State.LOST]:
		battle_layout_locked = false
	_layout()

func _feedback(key: StringName, point: Vector2, amount: int) -> void:
	playtest.combat(key)
	arena.feedback(key, point, amount)
	audio.play_event(key, amount)
	if key == &"overflow":
		ui.hud.overflow_time = 0.85
	if OS.has_feature("mobile") and profile.data.haptics:
		match key:
			&"full", &"hurt": Input.vibrate_handheld(32, 0.42)
			&"fire", &"fusion_fire", &"prism_fire", &"pulse_fire": Input.vibrate_handheld(13, 0.28)

func _ad_changed() -> void:
	if initialized and (run.state in [RunSession.State.WON,RunSession.State.LOST] or ui.overlay.shown == &"settings"):
		ui.refresh(false)

func _ad_fullscreen(active: bool) -> void:
	if ad_overlay_active == active: return
	ad_overlay_active = active
	pointer.reset()
	if active:
		previous_mute = AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0,true)
	else:
		AudioServer.set_bus_mute(0,previous_mute)
		_layout()

func _back() -> void:
	if ad_overlay_active: return
	# Android may forward a single system gesture as both a key and a window request.
	var now := Time.get_ticks_msec()
	if now - last_back_request_ms < 160:
		return
	last_back_request_ms = now
	if ui.overlay.shown == &"store" and not ui.overlay.store.detail.is_empty():
		ui.overlay.store._back()
	elif ui.overlay.shown in [&"store", &"about", &"display_options", &"settings", &"hangar", &"modes", &"challenges", &"achievements", &"reward_details"]:
		_command(&"back")
	elif run.active():
		run.pause()
	elif run.state == RunSession.State.PAUSED:
		run.resume()
	elif run.state in [RunSession.State.WON, RunSession.State.LOST]:
		_command(&"menu")
	elif run.state == RunSession.State.MENU:
		get_tree().quit()

func _notification(what: int) -> void:
	if not initialized:
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			app_focused = false
			_ad_surface()
			playtest.focus(false)
			pointer.reset()
			run.pause()
			audio.music.stream_paused = true
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			app_focused = true
			_ad_surface()
			if billing.active and not billing.asking: billing.restore()
			playtest.focus(true)
			_apply_settings()
			audio.music.stream_paused = false
			_layout()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			get_tree().quit()

func _exit_tree() -> void:
	if ad_overlay_active: AudioServer.set_bus_mute(0,previous_mute)
	playtest.close()


func _ads_removed() -> bool:
	return "remove_ads" in billing.verifier.wallet.get("entitlements", [])

func _ad_surface() -> void:
	if not initialized: return
	var page: StringName = &"blocked"
	if app_focused and not developer_preview and not playtest.enabled():
		if run.state == RunSession.State.MENU:
			page = &"menu" if ui.overlay.shown.is_empty() else ui.overlay.shown
		elif run.state in [RunSession.State.WON, RunSession.State.LOST] and ui.overlay.shown == &"result":
			page = &"result"
		elif run.active() and not ui.overlay.visible:
			page = &"combat"
	ads.surface(page, _ads_removed(), ui.overlay.combat_ads)

func _banner_space(pixels: int) -> void:
	banner_pixels = maxi(0,pixels)
	_layout()

func _wallet_changed() -> void:
	ads.set_payment_open(not billing.flow_product.is_empty())
	if profile == null or developer_preview or playtest.enabled(): return
	profile.apply_wallet(billing.verifier.wallet,billing.verified_session)
	if not initialized: return
	_ad_surface()
	if run.state == RunSession.State.MENU:
		_apply_settings()
		ui.refresh(false)
	if not billing.recovery_code.is_empty() and not is_instance_valid(identity_dialog):
		_identity()

func _identity() -> void:
	if not billing.verifier.configured or not OS.has_feature("billing_license") or is_instance_valid(identity_dialog): return
	var dialog := ConfirmationDialog.new()
	identity_dialog = dialog
	dialog.title = tr(&"store_recover")
	dialog.exclusive = true
	dialog.unresizable = true
	add_child(dialog)
	var entry := LineEdit.new()
	entry.secret = true
	entry.placeholder_text = tr(&"store_code")
	dialog.register_text_enter(entry)
	if not billing.recovery_code.is_empty():
		dialog.dialog_text = tr(&"store_save_code") + "\n\n" + billing.recovery_code
		dialog.get_cancel_button().hide()
		dialog.confirmed.connect(billing.confirm_backup)
	else:
		dialog.dialog_text = tr(&"store_identity_hint")
		dialog.add_child(entry)
		entry.position = Vector2(18,95)
		entry.size = Vector2(415,52)
		dialog.add_button(tr(&"store_create"),true,"create")
		if billing.verified_session: dialog.add_button(tr(&"store_rotate"),true,"rotate")
		dialog.custom_action.connect(func(action: StringName) -> void:
			if action == &"create":
				dialog.hide()
				billing.identify("",true)
			elif action == &"rotate" and not entry.text.is_empty():
				var previous := entry.text
				dialog.hide()
				_rotate_dialog(previous))
		dialog.confirmed.connect(func() -> void: billing.identify(entry.text,false))
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			identity_dialog = null
			dialog.queue_free())
	dialog.popup_centered(Vector2i(465,235))


func _rotate_dialog(previous: String) -> void:
	var replacement := Crypto.new().generate_random_bytes(32).hex_encode()
	var dialog := ConfirmationDialog.new()
	identity_dialog = dialog
	dialog.title = tr(&"store_rotate")
	dialog.dialog_text = tr(&"store_rotate_hint") + "\n\n" + replacement
	dialog.exclusive = true
	add_child(dialog)
	dialog.confirmed.connect(func() -> void: billing.rotate_recovery(previous,replacement))
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			identity_dialog = null
			dialog.queue_free())
	dialog.popup_centered(Vector2i(520,260))
