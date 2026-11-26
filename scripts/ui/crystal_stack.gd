class_name CrystalStack
extends Control

var level := 1
var tint := Ink.TEAL

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var middle := size * 0.5
	for i: int in range(clampi(level, 1, 6)):
		var ring := maxi(0, i - 1)
		var offset := Vector2.ZERO if i == 0 else Vector2.from_angle(-1.2 + ring * 1.28) * size.y * 0.25
		var radius := size.y * (0.31 if i == 0 else 0.20)
		var pos := middle + offset
		var a := pos + Vector2(0, -radius)
		var b := pos + Vector2(radius * 0.64, 0)
		var c := pos + Vector2(0, radius)
		var d := pos - Vector2(radius * 0.64, 0)
		draw_colored_polygon(PackedVector2Array([a,b,c]), tint)
		draw_colored_polygon(PackedVector2Array([a,c,d]), tint.darkened(0.38))
		draw_polyline(PackedVector2Array([a,b,c,d,a]), tint.lightened(0.2), 2, true)

