class_name ArenaGlyph
extends Control

var key: StringName
var tint: Color

static func put(parent: Control, symbol: StringName, rect: Rect2, color: Color) -> void:
	var glyph := ArenaGlyph.new()
	glyph.key = symbol
	glyph.tint = color
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.place(glyph, parent, rect)

func _draw() -> void:
	var s := minf(size.x, size.y) / 48.0
	draw_set_transform(size * 0.5, 0, Vector2.ONE * s)
	match key:
		&"mark":
			Ink.diamond(self, Vector2.ZERO, Vector2(13, 18), tint)
			draw_arc(Vector2.ZERO, 22, PI * 0.72, PI * 1.75, 24, tint, 3, true)
		&"pause":
			draw_rect(Rect2(-12, -15, 7, 30), tint)
			draw_rect(Rect2(5, -15, 7, 30), tint)
		&"settings":
			Ink.circle(self, Vector2.ZERO, 13, tint, 3.0)
			Ink.circle(self, Vector2.ZERO, 4.5, tint, 3.0)
			for i: int in range(8):
				var d := Vector2.from_angle(TAU * i / 8.0)
				draw_line(d * 14, d * 19, tint, 4, true)
		&"arrow":
			draw_line(Vector2(-17, 0), Vector2(15, 0), tint, 3.5, true)
			draw_polyline(PackedVector2Array([Vector2(3, -12), Vector2(16, 0), Vector2(3, 12)]), tint, 3.5, true)
		&"ricochet":
			draw_polyline(PackedVector2Array([Vector2(-18, 14), Vector2(-3, -14), Vector2(17, 9)]), tint, 3.6, true)
			draw_line(Vector2(-11, -18), Vector2(9, -18), tint, 3, true)
		&"split":
			draw_polyline(PackedVector2Array([Vector2(-16, 16), Vector2(-1, 0), Vector2(18, -3)]), tint, 3.6, true)
			draw_line(Vector2(-1, 0), Vector2(3, -19), tint, 3.6, true)
		&"fusion":
			Ink.diamond(self, Vector2.ZERO, Vector2(12, 21), tint)
			Ink.diamond(self, Vector2.ZERO, Vector2(5, 11), Ink.PANEL)
		&"chain":
			draw_polyline(PackedVector2Array([Vector2(-17, 10), Vector2(-4, -9), Vector2(15, 2)]), tint, 3, true)
			for p: Vector2 in [Vector2(-17, 10), Vector2(-4, -9), Vector2(15, 2)]:
				Ink.diamond(self, p, Vector2(5, 6), tint)
		&"echo":
			for x: int in [-12, 1, 14]:
				draw_arc(Vector2(x - 5, 0), 12, -1.1, 1.1, 14, tint, 3.2, true)
		&"nova":
			Ink.diamond(self, Vector2.ZERO, Vector2(7, 10), tint)
			for i: int in range(8):
				var axis := Vector2.from_angle(TAU * i / 8)
				draw_line(axis * 13, axis * 20, tint, 2.8, true)
		&"capacitor":
			for y: int in [-13, -3, 7]:
				draw_rect(Rect2(-15, y, 30, 6), tint)
		&"overcharge":
			draw_colored_polygon(PackedVector2Array([Vector2(3, -22), Vector2(-14, 3), Vector2(-2, 3), Vector2(-5, 22), Vector2(15, -4), Vector2(3, -4)]), tint)
