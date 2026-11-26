class_name GameOverlay
extends Control

signal command(name: StringName, value: Variant)
var run: RunSession
var profile: ProfileStore
var ads: RewardedAdService
var collection := CollectionMenu.new()
var store := StorePage.new()
var billing: BillingService
var combat_ads := false
var card: Panel
var shown: StringName
var motion: Tween
var new_record: bool = false
var test_active := false
var test_error := false
var abandoned: bool = false
var min_target := 0.0
var refresh_hz := -1.0
var settings_failed := false
var scroll: ScrollContainer

func render(which: StringName, animate: bool = true) -> void:
	var previous_scroll := scroll.scroll_vertical if is_instance_valid(scroll) and which == shown else 0
	scroll = null
	shown = which
	visible = not which.is_empty()
	if motion != null and motion.is_valid():
		motion.kill()
	for node: Node in get_children():
		remove_child(node)
		node.queue_free()
	if not visible:
		return
	mouse_filter = Control.MOUSE_FILTER_STOP
	if which == &"store":
		store.render(self)
		return
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.031, 0.056, 0.85)
	UIKit.place(dim, self, Rect2(-4000, -4000, 9080, size.y + 8000))
	var height: float = {&"pause": 630.0, &"settings": 1610.0, &"about": 850.0, &"display_options": 720.0, &"choose": 1044.0, &"result": 1334.0}.get(which, 1650.0)
	if which == &"settings" and run.state == RunSession.State.MENU: height = 2060.0 if _ad_settings() else 1750.0
	if which == &"result" and run.reward.is_empty() and profile.last_error != OK: height += 140
	if which == &"result" and _ad_result(): height += 150.0
	card = Panel.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", UIKit.box(Color("#102431"), Color("#436170"), 12))
	UIKit.place(card, self, Rect2(68, (size.y - height) * 0.5, 944, height))
	UIKit.line(card, Rect2(56, 0, 110, 5), Ink.TEAL)
	match which:
		&"about": _about()
		&"pause": _pause()
		&"settings": _settings()
		&"display_options": _display_options()
		&"choose": _choices()
		&"result": _result()
		_: collection.render(self)
	var spacing := maxf(1.0, min_target / 110.0)
	if spacing > 1.0:
		for child: Control in card.get_children():
			child.position.y *= spacing
			if child is Button:
				var extra := maxf(0, min_target-child.size.x)
				child.position.x -= extra/2
				child.size.x += extra
				child.size.y = maxf(min_target,child.size.y)
		height = ceilf(height*spacing)
		card.size.y = height
		card.position.y = (size.y-height)/2
	if height > size.y-16:
		scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		UIKit.place(scroll,self,Rect2(68,8,944,size.y-16))
		card.reparent(scroll,false)
		card.custom_minimum_size = Vector2(944,height)
		scroll.set_deferred("scroll_vertical", previous_scroll)
	elif animate:
		card.modulate.a = 0.28
		card.position.y += 15.0
		motion = create_tween().set_parallel(true)
		motion.tween_property(card, "modulate:a", 1.0, 0.13)
		motion.tween_property(card, "position:y", (size.y - height) * 0.5, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _heading(kicker: String, title: String) -> void:
	UIKit.label(card, kicker, Rect2(56, 44, 830, 43), Ink.MONO, 25, Ink.TEAL)
	UIKit.label(card, title, Rect2(54, 92, 844, 104), Ink.DISPLAY, 85, Ink.PAPER)

func _button(key: StringName, y: float, primary: bool = false) -> Button:
	var b := UIKit.button(card, tr(key), Rect2(56, y, 832, 116), send.bind(key), primary)
	b.name = String(key)
	return b

func send(key: StringName, value: Variant = null) -> void:
	command.emit(key, value)

func _pause() -> void:
	_heading("%s %02d   /   %s" % [tr(&"wave"), run.stage_number(), UIKit.clock_text(run.clock_value())], tr(&"paused"))
	_button(&"resume", 218, true)
	_button(&"settings", 347)
	_button(&"end_run", 476)

func _ad_settings() -> bool:
	return ads != null and ads.native_test and not test_active and run.state == RunSession.State.MENU

func _ad_result() -> bool:
	return ads != null and not ads.candidate.is_empty() and ads.candidate == run.run_id

func _settings() -> void:
	_heading("VOLLEYWAKE", tr(&"settings"))
	_volume(&"music", 218)
	_volume(&"sfx", 356)
	var y := 505
	for key: StringName in [&"shake", &"haptics", &"effects", &"language"]:
		UIKit.label(card, tr(key), Rect2(56, y, 500, 116), Ink.BODY, 42, Ink.PAPER)
		var val := ("English" if profile.data.language == "en" else "Türkçe") if key == &"language" else tr(&"on" if bool(profile.data[key]) else &"off")
		var b := UIKit.button(card, val, Rect2(603, y, 285, 116), send.bind(key), false, 38)
		b.name = String(key)
		y += 132
	if settings_failed:
		UIKit.label(card,tr(&"save_error"),Rect2(56,166,832,48),Ink.BODY,28,Ink.RED)
	if run.state == RunSession.State.MENU:
		_button(&"replay", 1040)
		var y_back := 1168
		if AdPolicy.research_build():
			var test_button := _button(&"playtest", y_back)
			test_button.text = tr(&"test_error" if test_error else (&"stop_test" if test_active else &"playtest"))
			y_back += 142
		if _ad_settings():
			if AdPolicy.developer_ads():
				var ux := _button(&"ad_ux", y_back)
				ux.text = tr(&"stop_ad_ux" if ads.logbook.file != null else &"ad_ux")
				y_back += 130
			if ads.options_required:
				_button(&"ad_privacy",y_back)
				y_back += 130
		if AdPolicy.developer_ads() and not test_active:
			var battle := _button(&"combat_ads", y_back)
			battle.text = tr(&"combat_ads") + "  ·  " + tr(&"on" if combat_ads else &"off")
			y_back += 130
		_button(&"display_options",y_back)
		_button(&"about", y_back+130)
		_button(&"back", y_back+260, true)
	else:
		_button(&"display_options",1040)
		_button(&"back", 1170, true)

func _display_options() -> void:
	_heading(tr(&"settings"),tr(&"display_options"))
	var quality := _button(&"quality",228)
	quality.text = "%s  ·  %s" % [tr(&"quality"), tr("quality_"+String(profile.data.quality))]
	var rate := String(profile.data.frame_rate)
	if rate == "default": rate = "60" if OS.has_feature("mobile") else "auto"
	if rate == "120" and refresh_hz < 119.0: rate = "60"
	var fps := _button(&"frame_rate",358)
	fps.text = "%s  ·  %s" % [tr(&"frame_rate"),tr(&"fps_auto") if rate == "auto" else rate]
	if settings_failed: UIKit.label(card,tr(&"save_error"),Rect2(56,478,832,54),Ink.BODY,28,Ink.RED)
	_button(&"back",552,true)

func _volume(key: StringName, y: float) -> void:
	UIKit.label(card, tr(key), Rect2(56, y, 385, 116), Ink.BODY, 42, Ink.PAPER)
	var amount := roundi(float(profile.data[key]) * 100)
	UIKit.label(card, "%d%%" % amount, Rect2(603, y, 158, 116), Ink.MONO, 34, Ink.TEAL, HORIZONTAL_ALIGNMENT_CENTER)
	var minus := UIKit.button(card, "−", Rect2(477, y, 118, 116), send.bind(key, -0.1), false)
	var plus := UIKit.button(card, "+", Rect2(770, y, 118, 116), send.bind(key, 0.1), false)
	minus.name = String(key) + "Down"
	plus.name = String(key) + "Up"

func _choices() -> void:
	_heading("%s  %02d" % [tr(&"rank"), run.level + 1], tr(&"power"))
	var instruction := String(tr(&"power_hint"))
	if run.mode.family == &"boss_rush":
		instruction = tr(&"rush_prepare") % tr(&"architect" if run.director.boss_spec == WaveDirector.ARCHITECT else &"boss")
	UIKit.label(card, instruction, Rect2(56, 200, 832, 52), Ink.BODY, 35, Ink.MUTED)
	var colors: Array[Color] = [Ink.TEAL, Ink.GOLD, Ink.VIOLET]
	for i: int in range(run.choices.size()):
		var spec := run.choices[i]
		var rank := run.loadout.rank_of(spec.key) + 1
		var button := UIKit.button(card, "", Rect2(56, 286 + i * 244, 832, 219), send.bind(&"pick", i))
		button.name = "Choice%d" % i
		button.accessibility_name = "%s %d. %s" % [tr(spec.key), rank, tr("%s_%d" % [spec.key, rank])]
		var tint := colors[i]
		ArenaGlyph.put(button, spec.key, Rect2(26, 60, 92, 92), tint)
		UIKit.label(button, "%s %s" % [tr(spec.key), "I" if rank == 1 else "II"], Rect2(146, 18, 648, 72), Ink.DISPLAY, 57, Ink.PAPER)
		UIKit.label(button, tr("%s_%d" % [spec.key, rank]), Rect2(148, 94, 636, 99), Ink.BODY, 34, Ink.MUTED,HORIZONTAL_ALIGNMENT_LEFT,true)

func _result() -> void:
	var title := tr(&"won")
	if run.state == RunSession.State.LOST:
		title = tr(&"ended") if abandoned else (tr(&"timeout") if run.end_reason == &"timeout" else tr(&"lost"))
	_heading(tr(&"new_best") if new_record else tr(&"result"), title)
	UIKit.label(card, tr(&"score"), Rect2(56, 223, 360, 44), Ink.MONO, 27, Ink.MUTED)
	UIKit.label(card, "%06d" % run.score, Rect2(52, 263, 832, 133), Ink.DISPLAY, 119, Ink.GOLD)
	if profile.last_error != OK:
		UIKit.label(card, tr(&"save_error"), Rect2(56, 387, 832, 34), Ink.BODY, 26, Ink.RED)
	UIKit.line(card, Rect2(56, 419, 832, 2))
	var keys: Array[StringName] = [&"best_result", &"captured", &"destroyed", &"precision", &"progress_result"]
	var vals: Array[String] = [str(profile.data.records.get(String(run.mode.id), {}).get("score", 0)), str(run.caught_count), str(run.kills),
		"%d / %d" % [run.perfect_catches, run.perfect_returns], "%02d / %s" % [run.stage_number(), UIKit.clock_text(run.elapsed)]]
	for i: int in range(keys.size()):
		UIKit.label(card, tr(keys[i]), Rect2(56, 441 + i * 65, 582, 61), Ink.BODY, 38, Ink.MUTED)
		UIKit.label(card, str(vals[i]), Rect2(644, 441 + i * 65, 243, 61), Ink.MONO, 36, Ink.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	if not run.reward.is_empty() or profile.last_error == OK:
		UIKit.label(card, "+%d   %s" % [run.reward.get("total", 0), tr(&"crystals")], Rect2(56, 780, 640, 65), Ink.DISPLAY, 54, Ink.GOLD)
	var details := UIKit.button(card, tr(&"details"), Rect2(675, 775, 213, 112), send.bind(&"reward_details"), false, 34)
	details.name = "Details"
	if not run.reward.is_empty() or profile.last_error == OK:
		UIKit.label(card, tr(&"reward_split") % [run.reward.get("base", 0), int(run.reward.get("total", 0))-int(run.reward.get("base", 0))], Rect2(56, 853, 650, 61), Ink.BODY, 36, Ink.PAPER)
	var hint := &"hint_catch"
	if run.end_reason == &"timeout":
		hint = &"hint_time"
	elif run.missed_returns > run.perfect_returns:
		hint = &"hint_aim"
	elif run.perfect_catches > 0:
		hint = &"hint_store"
	UIKit.line(card, Rect2(56, 921, 832, 2))
	var message := String(tr(hint))
	if not run.reward.get("opened", []).is_empty():
		message = "%s  ·  %s" % [tr(&"unlocked"), tr(run.reward.opened[0])]
	elif not run.reward.get("achievements", []).is_empty():
		message = "%s  ·  %s" % [tr(&"achievement"), tr("a_" + String(run.reward.achievements[0]))]
	else:
		var next := CollectionMenu.next_goal(profile)
		if not next.is_empty(): message = next
	UIKit.label(card, message, Rect2(56, 936, 832, 92), Ink.BODY, 33, Ink.TEAL,HORIZONTAL_ALIGNMENT_LEFT,true)
	var offset := 0
	if _ad_result():
		if ads.ready_for(run.run_id):
			var offer := _button(&"watch_reward",1050)
			offer.text = tr(&"watch_live" if OS.has_feature("production_ads") else &"watch_reward") % ads.amount
		elif ads.message == "ad_credited":
			UIKit.label(card,tr(&"ad_credited") % [ads.credited,profile.data.crystals],Rect2(56,1050,832,112),Ink.BODY,40,Ink.TEAL,HORIZONTAL_ALIGNMENT_LEFT,true)
		elif ads.message == "ad_unavailable":
			UIKit.label(card,tr(&"ad_unavailable"),Rect2(56,1050,832,112),Ink.BODY,40,Ink.MUTED,HORIZONTAL_ALIGNMENT_LEFT,true)
		else:
			UIKit.label(card,tr(&"ad_banked") % profile.data.crystals,Rect2(56,1050,832,112),Ink.BODY,40,Ink.MUTED,HORIZONTAL_ALIGNMENT_LEFT,true)
		offset = 140
	_button(&"run_again", 1054+offset, true)
	_button(&"menu", 1183+offset)
	if run.reward.is_empty() and profile.last_error != OK: _button(&"leave_unsaved",1312+offset)

func _about() -> void:
	_heading("VOLLEYWAKE  ·  0.8.0", tr(&"about"))
	UIKit.label(card,tr(&"about_text"),Rect2(56,231,832,330),Ink.BODY,39,Ink.PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
	_button(&"back",650,true)
