class_name UIKit
extends RefCounted

static var text_scale := 1.0

static func read_text_scale() -> void:
	if Engine.has_singleton("VolleyAccount"):
		var bridge := Engine.get_singleton("VolleyAccount")
		if bridge.has_method("textScale"): text_scale=clampf(float(bridge.call("textScale")),1.0,1.8)

static func font_points(value: String, font: Font, base: int, rect: Rect2, wrap: bool = false) -> int:
	var points := roundi(base*text_scale)
	if points<=base or not rect.has_area() or value.is_empty(): return points
	while points>base:
		var extent := font.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-4 if wrap else -1,points)
		if extent.x<=rect.size.x-2 and extent.y<=rect.size.y: break
		points -= 1
	return points

static func place(control: Control, parent: Control, rect: Rect2) -> void:
	parent.add_child(control)
	control.position = rect.position
	control.size = rect.size

static func box(fill: Color, border: Color, radius: int = 8, edge: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(edge)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style

static func label(parent: Control, value: String, rect: Rect2, font: Font, points: int, tint: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var item := Label.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.clip_text = true
	item.text = value
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.horizontal_alignment = alignment
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", font_points(value,font,points,rect,wrap))
	item.add_theme_color_override("font_color", tint)
	place(item, parent, rect)
	if wrap and text_scale>1.0:
		var actual := item.get_theme_font_size("font_size")
		while actual>points and item.get_line_count()>item.get_visible_line_count():
			actual-=1
			item.add_theme_font_size_override("font_size",actual)
	return item

static func button(parent: Control, value: String, rect: Rect2, callback: Callable, primary: bool = false, points: int = 45) -> Button:
	var item := Button.new()
	item.text = value
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_override("font", Ink.DISPLAY)
	item.add_theme_font_size_override("font_size", font_points(value,Ink.DISPLAY,points,rect))
	var fill := Ink.TEAL if primary else Color("#152b3a")
	var edge := Color("#a5ffe0") if primary else Color("#3b5966")
	var text_color := Ink.SKY if primary else Ink.PAPER
	for state_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		item.add_theme_color_override(state_name, text_color)
	item.add_theme_stylebox_override("normal", box(fill, edge))
	item.add_theme_stylebox_override("hover", box(fill.lightened(0.09), Ink.TEAL))
	item.add_theme_stylebox_override("pressed", box(fill.darkened(0.14), Ink.PAPER))
	var focus := box(Color.TRANSPARENT, Ink.GOLD, 8, 3)
	focus.draw_center = false
	item.add_theme_stylebox_override("focus", focus)
	item.pressed.connect(callback)
	place(item, parent, rect)
	return item

static func line(parent: Control, rect: Rect2, color: Color = Ink.LINE) -> void:
	var bar := ColorRect.new()
	bar.color = color
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(bar, parent, rect)

static func clock_text(seconds: float) -> String:
	var time := maxi(0, ceili(seconds))
	return "%02d:%02d" % [floori(time / 60.0), time % 60]
