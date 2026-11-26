class_name Ink
extends RefCounted

const SKY := Color("#091622")
const PANEL := Color("#102432")
const LINE := Color("#32505e")
const PAPER := Color("#edf7ef")
const MUTED := Color("#a1b8c0")
const TEAL := Color("#84f6d7")
const AQUA := Color("#2ab5bd")
const GOLD := Color("#ffcd7c")
const RED := Color("#ff827e")
const VIOLET := Color("#b8abfb")
const RETURN_COLORS: Array[Color] = [TEAL, Color("#c1f3cb"), Color("#b9c7ff"), Color("#9bf3f2")]
const DISPLAY: Font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const BODY: Font = preload("res://assets/fonts/Barlow-Regular.ttf")
const MONO: Font = preload("res://assets/fonts/SpaceMono-Regular.ttf")
const BLOOM: Texture2D = preload("res://assets/art/bloom.svg")
const GEM: Texture2D = preload("res://assets/art/core.svg")
const SHIPS: Array[Texture2D] = [preload("res://assets/art/shooter.svg"), preload("res://assets/art/burst.svg"), preload("res://assets/art/heavy.svg"), preload("res://assets/art/boss.svg"),
	preload("res://assets/art/sniper.svg"), preload("res://assets/art/prism.svg"), preload("res://assets/art/pulse.svg"), preload("res://assets/art/architect.svg")]

static func energy_color(kind: int) -> Color:
	return [RED, GOLD, VIOLET, Color("#92d9f0")][kind]

static func glow(canvas: CanvasItem, point: Vector2, radius: float, color: Color) -> void:
	canvas.draw_texture_rect(BLOOM, Rect2(point - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)

static func diamond(canvas: CanvasItem, point: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([point + Vector2(0, -size.y), point + Vector2(size.x, 0), point + Vector2(0, size.y), point + Vector2(-size.x, 0)]), color)

static func circle(canvas: CanvasItem, point: Vector2, radius: float, color: Color, width: float = 1.8) -> void:
	canvas.draw_arc(point, radius, 0, TAU, 96, color, width, true)
