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
	pause_button.visible = run.active()
	pause_button.accessibility_name = tr(&"pause")
	hud.queue_redraw()
	if in_menu:
		_menu()
	if overlay.shown in [&"store", &"about", &"display_options", &"settings", &"hangar", &"modes", &"challenges", &"achievements", &"reward_details"]:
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
	var mark := TextureRect.new()
	mark.texture = preload("res://icon.svg")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.place(mark,menu,Rect2(56,52,78,78))
	UIKit.label(menu, tr(&"test_mode") if overlay.test_active else tr(&"genre"), Rect2(139, 62, 640, 58), Ink.MONO, 27, Ink.TEAL)
	var gear := UIKit.button(menu, "", Rect2(896, 36, 120, 118), send.bind(&"settings"))
	gear.size = pause_button.size
	gear.position.x = pause_button.position.x
	gear.name = "Settings"
	gear.accessibility_name = tr(&"settings")
	ArenaGlyph.put(gear, &"settings", Rect2(33, 32, 54, 54), Ink.PAPER)
	UIKit.line(menu, Rect2(64, 163, 952, 2))
	var size_px := 164
	var first_width := Ink.DISPLAY.get_string_size("VOLLEY", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	UIKit.label(menu, "VOLLEY", Rect2(58, 183, first_width, 211), Ink.DISPLAY, size_px, Ink.PAPER)
	UIKit.label(menu, "WAKE", Rect2(58 + first_width, 183, 655, 211), Ink.DISPLAY, size_px, Ink.TEAL)
	UIKit.label(menu, tr(&"subtitle"), Rect2(65, 389, 951, 69), Ink.BODY, 40, Ink.MUTED)
	var row_extra := maxf(0, overlay.min_target - 116)
	var y := design_height - 736 - row_extra*3
	_menu_stats(y)
	var store := UIKit.button(menu,tr(&"store"),Rect2(64,y-148-row_extra,952,116+row_extra),send.bind(&"store"),false,48)
	store.name = "Store"
	var pages := [&"hangar", &"modes", &"challenges", &"achievements"]
	for i: int in range(pages.size()):
		var key: StringName = pages[i]
		var b := UIKit.button(menu, tr(key), Rect2(64+(i%2)*484, y+155+floori(i/2.0)*(126+row_extra), 468,116+row_extra), send.bind(key), false, 43)
		b.name = String(key)
	var play := UIKit.button(menu, "", Rect2(64, design_height - 273 - row_extra, 952, maxf(132,overlay.min_target)), send.bind(&"play"), true)
	play.name = "Play"
	play.accessibility_name = tr(&"play")
	UIKit.label(play, tr(&"play"), Rect2(39, 11, 760, 107), Ink.DISPLAY, 66, Ink.SKY)
	ArenaGlyph.put(play, &"arrow", Rect2(856, 39, 54, 54), Ink.SKY)
	UIKit.label(menu, tr(&"guide"), Rect2(48, design_height - 112, 984, 71), Ink.BODY, 33, Ink.MUTED, HORIZONTAL_ALIGNMENT_CENTER)

func _menu_stats(y: float) -> void:
	UIKit.line(menu, Rect2(64, y, 952, 2))
	UIKit.label(menu, tr(&"best"), Rect2(64, y + 17, 490, 46), Ink.MONO, 25, Ink.MUTED)
	UIKit.label(menu, "%06d" % profile.data.best, Rect2(62, y + 56, 500, 87), Ink.DISPLAY, 67, Ink.PAPER)
	UIKit.label(menu, tr(&"crystals"), Rect2(588, y + 17, 428, 46), Ink.MONO, 25, Ink.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	UIKit.label(menu, str(profile.crystal_balance()), Rect2(588, y + 56, 428, 87), Ink.DISPLAY, 67, Ink.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
