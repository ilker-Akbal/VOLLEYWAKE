class_name ArenaFX
extends RefCounted

class Particle:
	var pos: Vector2
	var speed: Vector2
	var color: Color
	var left: float
	var life: float
	var size: float
	var ring: bool

var active: Array[Particle] = []
var spare: Array[Particle] = []
var rng := RandomNumberGenerator.new()
var cap: int = 88
var decorative_fraction := 1.0

func burst(point: Vector2, tint: Color, count: int, radius: float, detail: bool) -> void:
	_emit(point, Vector2.ZERO, tint, 0.26, radius, true)
	if detail:
		for i: int in range(roundi(count * decorative_fraction)):
			var speed := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(36.0, 230.0)
			_emit(point, speed, tint.lerp(Ink.PAPER, rng.randf() * 0.45), rng.randf_range(0.16, 0.39), rng.randf_range(2.0, 5.5), false)

func _emit(point: Vector2, velocity: Vector2, tint: Color, life: float, size: float, ring: bool) -> void:
	if active.size() >= cap:
		return
	var item := Particle.new() if spare.is_empty() else spare.pop_back() as Particle
	item.pos = point
	item.speed = velocity
	item.color = tint
	item.left = life
	item.life = life
	item.size = size
	item.ring = ring
	active.append(item)

func step(delta: float) -> void:
	for i: int in range(active.size() - 1, -1, -1):
		var p := active[i]
		p.left -= delta
		p.pos += p.speed * delta
		if p.left <= 0.0:
			spare.append(p)
			active.remove_at(i)

func clear() -> void:
	spare.append_array(active)
	active.clear()

func paint(canvas: Node2D) -> void:
	for p: Particle in active:
		var strength := p.left / p.life
		var tint := Color(p.color, strength)
		if p.ring:
			Ink.circle(canvas, p.pos, maxf(2.0, p.size * (1.0 - strength)), tint, 1.5 + strength * 3.0)
		else:
			canvas.draw_line(p.pos, p.pos - p.speed * 0.042, tint, maxf(1.0, p.size * strength), true)
