class_name GameOverlay
extends Control

signal command(name: StringName, value: Variant)
var run: RunSession
var profile: ProfileStore
var ads: RewardedAdService
var career := CampaignPages.new()
var collection := CollectionMenu.new()
var store := StorePage.new()
var account: CloudAccount
var billing: BillingService
var combat_ads := false
var card: Panel
var shown: StringName
var motion: Tween
var commander_reveal: Tween
var new_record: bool = false
var test_active := false
var test_error := false
var abandoned: bool = false
var min_target := 0.0
var refresh_hz := -1.0
var settings_failed := false
var audio: GameAudio
var scroll: ScrollContainer

func render(which: StringName, animate: bool = true) -> void:
	if which!=&"result" and commander_reveal!=null:
		commander_reveal.kill()
		commander_reveal=null
		modulate.a=1.0
	if audio and (which not in [&"hangar",&"arsenal",&"upgrades"] or collection.hangar.section != "appearance" or collection.slot != "core"):
		audio.stop_preview()
	if shown == &"store": store.remember()
	if shown in [&"hangar",&"arsenal",&"upgrades"]: collection.hangar.remember()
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
		for item: Node in find_children("*","Button",true,false):
			var button := item as Button
			button.custom_minimum_size = Vector2.ONE * min_target
			button.mouse_filter = Control.MOUSE_FILTER_PASS
		return
	if which in [&"hangar",&"arsenal",&"upgrades"]:
		collection.host = self
		collection._hangar()
		return
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.031, 0.056, 0.85)
	UIKit.place(dim, self, Rect2(-4000, -4000, 9080, size.y + 8000))
	var height: float = {&"pause": 630.0, &"settings": 1250.0, &"audio_options":780.0, &"control_options":1400.0, &"language_options":660.0, &"account_options":1570.0, &"about": 850.0, &"display_options": 1000.0, &"choose": 1044.0, &"result": 1480.0, &"map": 1710.0, &"upgrades": 1630.0, &"arsenal": 1730.0}.get(which, 1650.0)
	if which == &"about":
		if _ad_settings() and ads.options_required: height += 132
		for action: String in ["privacy_link","support_link"]:
			if not publisher_link(action).is_empty(): height += 132.0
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
		&"audio_options", &"control_options", &"language_options", &"account_options": _section(which)
		&"display_options": _display_options()
		&"choose": _choices()
		&"result": _result()
		&"map",&"upgrades",&"arsenal",&"missions",&"history": career.render(self)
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

func reveal_after_commander() -> void:
	if shown!=&"result": return
	if commander_reveal!=null: commander_reveal.kill()
	modulate.a=0.0
	commander_reveal=create_tween()
	commander_reveal.tween_interval(0.23)
	commander_reveal.tween_property(self,"modulate:a",1.0,0.19)

func _ad_result() -> bool:
	return ads != null and not ads.candidate.is_empty() and ads.candidate == run.run_id

func _settings() -> void:
	_heading("VOLLEYWAKE",tr("settings"))
	var y := 220
	for id: StringName in [&"audio_options",&"display_options",&"control_options",&"language_options",&"account_options",&"about"]:
		_button(id,y)
		y += 132
	_button(&"back",y,true)

func _section(section: StringName) -> void:
	_heading(tr("settings"),tr(section))
	var y := 225
	match section:
		&"audio_options":
			_volume(&"music",y)
			_volume(&"sfx",y+135)
			y += 290
		&"control_options":
			for key: StringName in [&"sensitivity",&"left_hand",&"haptics",&"shake",&"reduced_motion"]:
				var value := tr(&"on" if bool(profile.data[key]) else &"off")
				if key == &"sensitivity": value = tr(["quality_low","quality_standard","quality_high"][profile.data.sensitivity])
				_button(key,y).text = tr(key) + "  ·  " + value
				y += 134
			if run.state == RunSession.State.MENU:
				_button(&"replay",y)
				y += 134
		&"language_options":
			_button(&"language",y).text = "Türkçe" if profile.data.language == "tr" else "English"
			y += 135
		&"account_options":
			y = _account_section(y)
	if settings_failed: UIKit.label(card,tr("save_error"),Rect2(56,y,832,52),Ink.BODY,28,Ink.RED)
	_button(&"back",y+64,true)

func _account_section(y: int) -> int:
	var connected := account != null and not account.uid.is_empty()
	var identity := tr("account_on_device")
	if connected:
		var names := PackedStringArray()
		if account.linked("apple"): names.append(tr("apple_linked"))
		if account.linked("google"): names.append(tr("google_linked"))
		identity = tr("guest_linked") if names.is_empty() else " · ".join(names)
	UIKit.label(card,identity,Rect2(56,y,832,74),Ink.BODY,40,Ink.PAPER)
	y += 86
	if connected and account.backup_enabled:
		UIKit.label(card,tr(account.backup_status),Rect2(56,y,832,84),Ink.BODY,33,Ink.TEAL,HORIZONTAL_ALIGNMENT_LEFT,true)
		y += 93
		var stamp := account.last_sync()
		var previous := Time.get_datetime_string_from_unix_time(stamp,true).left(16)+" UTC" if stamp>0 else tr("sync_never")
		UIKit.label(card,tr("last_sync")%previous,Rect2(56,y,832,64),Ink.BODY,30,Ink.MUTED)
		y += 77
	if account and account.status in ["account_unavailable","account_cancelled","account_conflict","signout_first","save_error","backup_delete_retry","settle_before_switch","wallet_check_failed","link_guest_wallet"]:
		var feedback := tr(account.status)
		if account.status in ["account_unavailable","account_conflict","account_cancelled"] and not account.auth_diagnostic.is_empty():
			feedback += " · " + account.auth_diagnostic
		UIKit.label(card,feedback,Rect2(56,y,832,115),Ink.BODY,31,Ink.GOLD,HORIZONTAL_ALIGNMENT_LEFT,true)
		y += 122
	if account and account.confirm in ["clear_device","sign_out","delete_account","switch","merge"]:
		var explanation := "explain_"+account.confirm
		if account.store_service and account.confirm=="delete_account": explanation = "explain_delete_store"
		elif account.backup_enabled and account.confirm=="delete_account": explanation = "explain_delete_backup"
		elif not account.server_enabled and account.confirm in ["sign_out","delete_account"]: explanation += "_local"
		UIKit.label(card,tr(explanation),Rect2(56,y,832,145),Ink.BODY,34,Ink.PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
		y += 155
		_button(StringName("confirm_"+account.confirm),y,true)
		_button(&"cancel_account",y+130)
		return y+260
	var actions: Array[StringName] = []
	if account and account.bridge:
		if account.backup_enabled and connected: actions.append(&"sync_now")
		if not connected:
			UIKit.label(card,tr("guest_backup_hint"),Rect2(56,y,832,145),Ink.BODY,32,Ink.MUTED,HORIZONTAL_ALIGNMENT_LEFT,true)
			y += 151
			if account.backup_enabled: actions.append(&"guest_backup")
		if not account.linked("google"): actions.append(&"google")
		if not account.linked("apple"): actions.append(&"apple")
		if connected: actions.append_array([&"sign_out",&"delete_account"])
	else:
		UIKit.label(card,tr("account_local_save"),Rect2(56,y,832,96),Ink.BODY,32,Ink.TEAL,HORIZONTAL_ALIGNMENT_LEFT,true)
		y += 108
	if not connected: actions.append(&"clear_device")
	for action: StringName in actions:
		_button(action,y,action==&"sync_now").disabled = account != null and account.busy and not account.waits_for_backup(String(action))
		y += 130
	return y

func _display_options() -> void:
	_heading(tr(&"settings"),tr(&"display_options"))
	var quality := _button(&"quality",228)
	quality.text = "%s  ·  %s" % [tr(&"quality"), tr("quality_"+String(profile.data.quality))]
	var rate := String(profile.data.frame_rate)
	if rate == "default": rate = "60" if OS.has_feature("mobile") else "auto"
	if rate == "120" and refresh_hz < 119.0: rate = "60"
	var fps := _button(&"frame_rate",358)
	fps.text = "%s  ·  %s" % [tr(&"frame_rate"),tr(&"fps_auto") if rate == "auto" else rate]
	var hits := _button(&"damage_numbers",488)
	hits.text = tr(&"damage_numbers")+"  ·  "+tr(&"on" if profile.data.damage_numbers else &"off")
	var fx := _button(&"effects",618)
	fx.text = tr("effects")+"  ·  "+tr(&"on" if profile.data.effects else &"off")
	if settings_failed: UIKit.label(card,tr(&"save_error"),Rect2(56,747,832,50),Ink.BODY,28,Ink.RED)
	_button(&"back",805,true)

func _volume(key: StringName, y: float) -> void:
	UIKit.label(card, tr(key), Rect2(56, y, 385, 116), Ink.BODY, 42, Ink.PAPER)
	var amount := roundi(float(profile.data[key]) * 100)
	UIKit.label(card, "%d%%" % amount, Rect2(603, y, 158, 116), Ink.MONO, 34, Ink.TEAL, HORIZONTAL_ALIGNMENT_CENTER)
	var minus := UIKit.button(card, "−", Rect2(477, y, 118, 116), send.bind(key, -0.1), false)
	var plus := UIKit.button(card, "+", Rect2(770, y, 118, 116), send.bind(key, 0.1), false)
	minus.name = String(key) + "Down"
	plus.name = String(key) + "Up"

func _choices() -> void:
	_heading(tr("draft_kicker") % (run.level+1),tr("draft_title"))
	UIKit.label(card,tr("draft_hint"),Rect2(56,202,830,60),Ink.BODY,34,Ink.MUTED)
	for i: int in range(run.choices.size()):
		var id := run.choices[i]
		var button := UIKit.button(card,"",Rect2(56,286+i*244,832,218),send.bind(&"pick",i))
		button.name = "Choice%d" % i
		var tint: Color = [Ink.TEAL,Ink.GOLD,Ink.VIOLET][i]
		UIKit.line(button,Rect2(0,15,5,188),tint)
		UIKit.label(button,tr("item_"+id),Rect2(33,12,630,77),Ink.DISPLAY,54,Ink.PAPER)
		var recipe: Dictionary = StationController.CATALOG.evolutions.get(id,{})
		UIKit.label(button,"✦" if not recipe.is_empty() else "+%d" % (run.station.rank(id)+1),Rect2(680,12,118,77),Ink.MONO,32,tint,HORIZONTAL_ALIGNMENT_RIGHT)
		var desc := tr("desc_"+id)
		if not recipe.is_empty():
			desc = tr("recipe_pair")%[tr("item_"+recipe.weapon),tr("item_"+recipe.module)] + "  ·  " + desc
		elif run.station.systems.charges.has(id):
			var goal := maxi(2,int(StationController.CATALOG.modules[id].hits)-run.station.stacks(id)+1)
			desc += "  ·  "+tr("charge_status")%[run.station.systems.charges[id],goal]
		if recipe.is_empty():
			var matches := PackedStringArray()
			for key: String in StationController.CATALOG.evolutions:
				var pair: Dictionary=StationController.CATALOG.evolutions[key]
				if id==pair.weapon or id==pair.module: matches.append(tr("item_"+key))
			if not matches.is_empty(): desc+="  →  "+" / ".join(matches)
		UIKit.label(button,desc,Rect2(36,86,760,125),Ink.BODY,29,Ink.MUTED,HORIZONTAL_ALIGNMENT_LEFT,true)
		button.accessibility_name = tr("item_"+id)+" · "+tr("desc_"+id)

func _result() -> void:
	career.result(self)

func _about() -> void:
	_heading("VOLLEYWAKE  ·  %s (%d)" % [ProjectSettings.get_setting("application/config/version"),ProjectSettings.get_setting("application/config/build_number")], tr(&"about"))
	UIKit.label(card,tr(&"about_text"),Rect2(56,231,832,330),Ink.BODY,39,Ink.PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
	var y := 610
	if _ad_settings() and ads.options_required:
		_button(&"ad_privacy",y)
		y += 132
	for action: String in ["privacy_link","support_link"]:
		if not publisher_link(action).is_empty():
			_button(StringName(action),y)
			y += 132
	_button(&"back",y,true)

static func publisher_link(action: String) -> String:
	var values: JSON = preload("res://resources/store/publisher_links.json")
	var key := "privacy" if action == "privacy_link" else "support"
	var link := str(values.data.get(key,"")).strip_edges()
	if link.begins_with("https://") or (key == "support" and link.begins_with("mailto:")): return link
	return ""
