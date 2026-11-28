class_name GameUI
extends Control

signal command(key: StringName, value: Variant)
var frame := Control.new()
var safe_scroll := ScrollContainer.new()
var scroll_content := Control.new()
var menu := Control.new()
var hud := GameHUD.new()
var pause_button: Button
var overlay := GameOverlay.new()
var run: RunSession
var profile: ProfileStore
var design_height: float = 1920.0

func setup(session: RunSession, local: ProfileStore) -> void:
	run = session
	profile = local
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe_scroll)
	safe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	safe_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	safe_scroll.follow_focus = true
	safe_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	safe_scroll.add_child(scroll_content)
	safe_scroll.hide()
	add_child(frame)
	frame.add_child(menu)
	frame.add_child(hud)
	hud.run = run
	pause_button = UIKit.button(frame, "", Rect2(896, 42, 120, 118), send.bind(&"pause"))
	pause_button.name = "Pause"
	ArenaGlyph.put(pause_button, &"pause", Rect2(36, 35, 48, 48), Ink.PAPER)
	frame.add_child(overlay)
	overlay.run = run
	overlay.profile = profile
	overlay.command.connect(send)
	overlay.hide()

func send(key: StringName, value: Variant = null) -> void:
	command.emit(key, value)

func arrange(safe: Rect2, field_view: ArenaView, dp_per_canvas_unit: float = 0.0, full_safe: Rect2 = Rect2()) -> void:
	var anchored := full_safe.has_area()
	var reference := full_safe if anchored else safe
	var factor := minf(reference.size.x / 1080.0, reference.size.y / 1920.0)
	if factor <= 0.0:
		return
	design_height = minf(2160.0, reference.size.y / factor)
	if anchored:
		# Controls keep their physical position as the native banner fills or collapses.
		# On a short display only the clipped content's scroll range changes.
		if frame.get_parent() != scroll_content:
			frame.reparent(scroll_content,false)
			safe_scroll.scroll_vertical = 0
		safe_scroll.position = safe.position
		safe_scroll.size = safe.size
		safe_scroll.show()
		if overlay.shown == &"store": design_height = safe.size.y / factor
		scroll_content.custom_minimum_size = Vector2(0,design_height*factor)
	elif frame.get_parent() != self:
		frame.reparent(self,false)
		safe_scroll.hide()
	frame.size = Vector2(1080, design_height)
	frame.scale = Vector2.ONE * factor
	frame.position = Vector2((safe.size.x-frame.size.x*factor)*0.5,0) if anchored else safe.get_center() - frame.size * factor * 0.5
	overlay.min_target = 48.0 / (factor * dp_per_canvas_unit) if dp_per_canvas_unit > 0 else 0.0
	var hit := maxf(120.0, overlay.min_target)
	pause_button.size = Vector2(hit,maxf(118,overlay.min_target))
	pause_button.position.x = 1016-hit
	menu.size = frame.size
	hud.size = frame.size
	overlay.size = frame.size
	field_view.position = reference.get_center()
	field_view.scale = Vector2.ONE * factor
	refresh(false)

func refresh(animate: bool = true) -> void:
	var in_menu := run.state == RunSession.State.MENU
	menu.visible = in_menu
	hud.visible = not in_menu
	pause_button.visible = run.active() or run.state == RunSession.State.RESUMING
	pause_button.accessibility_name = tr(&"pause")
	hud.queue_redraw()
	if in_menu:
		_menu()
	if overlay.shown in [&"audio_options",&"control_options",&"language_options",&"account_options",&"history",&"map",&"upgrades",&"arsenal",&"missions",&"store", &"about", &"display_options", &"settings", &"hangar", &"modes", &"challenges", &"achievements", &"reward_details"]:
		overlay.render(overlay.shown, false)
		return
	var page: StringName = &""
	match run.state:
		RunSession.State.PAUSED: page = &"pause"
		RunSession.State.CHOOSING: page = &"choose"
		RunSession.State.WON, RunSession.State.LOST: page = &"result"
	overlay.render(page, animate and bool(profile.data.effects) and bool(profile.data.shake))

func _menu() -> void:
	for child: Node in menu.get_children():
		menu.remove_child(child)
		child.queue_free()
	var cleared := int(profile.data.cleared)
	var course := Career.encounter(Career.next_level(profile.data))
	var world_size := Career.RULES.itinerary.size()
	var local_cleared := clampi(cleared-course.world_index*world_size,0,world_size)
	var accent := Color(str(course.world.color))
	UIKit.label(menu,"VOLLEYWAKE",Rect2(60,35,413,104),Ink.DISPLAY,74,Ink.PAPER)
	UIKit.label(menu,tr("credits"),Rect2(488,40,190,36),Ink.MONO,23,Ink.GOLD)
	UIKit.label(menu,str(profile.credits_available()),Rect2(487,78,188,65),Ink.DISPLAY,48,Ink.PAPER)
	UIKit.label(menu,tr("crystals"),Rect2(686,40,190,36),Ink.MONO,23,Ink.TEAL)
	UIKit.label(menu,str(profile.crystal_balance()),Rect2(685,78,187,65),Ink.DISPLAY,48,Ink.PAPER)
	var gear := UIKit.button(menu,"",Rect2(896,36,120,118),send.bind(&"settings"))
	gear.name = "Settings"
	gear.accessibility_name = tr("settings")
	ArenaGlyph.put(gear,&"settings",Rect2(33,32,54,54),Ink.PAPER)
	UIKit.line(menu,Rect2(64,164,952,2))
	var nameplate := tr("world_n") % (course.world_index+1)
	if overlay.test_active: nameplate += "   /   "+tr("test_mode")
	UIKit.label(menu,nameplate.to_upper(),Rect2(64,207,660,54),Ink.MONO,29,accent)
	UIKit.label(menu,tr("world_"+str(course.world.id)),Rect2(60,266,965,116),Ink.DISPLAY,92,Ink.PAPER)
	UIKit.label(menu,tr("last_level")%cleared,Rect2(64,392,612,61),Ink.BODY,36,Ink.MUTED)
	var map := UIKit.button(menu,tr("map"),Rect2(712,390,304,116),send.bind(&"map"),false,37)
	map.name = "Map"
	var y := design_height-795
	UIKit.label(menu,tr("sector_progress")%[local_cleared,world_size],Rect2(64,y-83,952,62),Ink.MONO,26,accent)
	UIKit.line(menu,Rect2(64,y-12,952,7))
	if local_cleared>0: UIKit.line(menu,Rect2(64,y-12,952.0*local_cleared/world_size,7),accent)
	UIKit.label(menu,tr("lvl")%course.number+"   /   "+tr("obj_"+course.objective),Rect2(64,y+13,952,65),Ink.BODY,39,Ink.PAPER)
	var star_text := UIKit.label(menu,course.mastery_text(),Rect2(64,y-154,950,66),Ink.BODY,26,Ink.MUTED)
	star_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if overlay.account and overlay.account.uid.is_empty() and int(profile.data.stats.get("meaningful",0)) >= 3 and Time.get_unix_time_from_system() >= int(profile.data.remind_after):
		UIKit.button(menu,tr("save_progress"),Rect2(64,536,650,110),send.bind(&"account_options"))
		UIKit.button(menu,tr("dismiss_save"),Rect2(730,536,286,110),send.bind(&"dismiss_save"))
	var battle := UIKit.button(menu,tr("battle"),Rect2(64,y+92,952,138),send.bind(&"play"),true,70)
	battle.name = "Play"
	for i: int in 2:
		var id := "endless" if i==0 else "boss_rush"
		var lock_level := Career.gate(id)
		var locked := cleared<lock_level
		var card := UIKit.button(menu,"",Rect2(64+484*i,y+251,468,141),send.bind(&"start_mode",id))
		card.name = id
		UIKit.label(card,tr(id),Rect2(25,7,423,66),Ink.DISPLAY,48,Ink.PAPER)
		UIKit.label(card,tr("clear_to_unlock")%lock_level if locked else tr("available"),Rect2(27,76,415,50),Ink.BODY,28,Ink.MUTED if locked else accent)
		card.disabled = locked
		card.accessibility_name = tr(id)+" · "+(tr("clear_to_unlock")%lock_level if locked else tr("available"))
	var milestone := tr("milestone") % [10,tr("endless")] if cleared<10 else (tr("milestone") % [30,tr("boss_rush")] if cleared<30 else tr("mastery_goal"))
	UIKit.label(menu,milestone,Rect2(64,y+411,952,65),Ink.BODY,32,Ink.MUTED)
	UIKit.line(menu,Rect2(64,y+503,952,2))
	var pages := ["upgrades","hangar","store","missions"]
	for i: int in pages.size():
		var id: String = pages[i]
		var b := UIKit.button(menu,tr("records_nav") if id=="missions" else tr(id),Rect2(64+i*240,y+530,230,130),send.bind(StringName(id)),false,36)
		b.name = "Store" if id=="store" else id
