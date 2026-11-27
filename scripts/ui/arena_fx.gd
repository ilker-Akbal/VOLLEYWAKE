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

# One presentation stamp per event kind, independent of projectile, hit and score state.
var theme_left := PackedFloat32Array([0,0,0,0])
var theme_life := PackedFloat32Array([0,0,0,0])
var theme_at := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
var theme_rows := PackedInt32Array([-1,-1,-1,-1])
var theme_sizes := PackedFloat32Array([0,0,0,0])
var theme_count := 0
var active: Array[Particle] = []
var spare: Array[Particle] = []
var rng := RandomNumberGenerator.new()
var batch := AtlasQuads.new()
var load_fraction := 1.0
var cap: int = 88
var decorative_fraction := 1.0

func burst(point: Vector2, tint: Color, count: int, radius: float, detail: bool) -> void:
	_emit(point, Vector2.ZERO, tint, 0.26, radius, true)
	if detail:
		for i: int in range(roundi(count * decorative_fraction * load_fraction)):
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

func theme_event(row: int, key: StringName, point: Vector2, quality: String, motion: bool) -> void:
	var slot: int = PremiumArt.EVENTS[key] - 2
	if theme_left[slot] <= 0.0: theme_count += 1
	theme_at[slot] = point
	theme_rows[slot] = row
	theme_life[slot] = (0.85 if slot == 3 else 0.33) if motion else 0.15
	theme_left[slot] = theme_life[slot]
	var extent := 100.0 if slot == 3 else 72.0
	theme_sizes[slot] = extent * (0.7 if quality == "low" or not motion else (1.15 if quality == "high" else 1.0))

func has_theme_effect() -> bool:
	return theme_count > 0

func step(delta: float) -> void:
	if theme_count:
		for i: int in range(4):
			if theme_left[i] <= 0.0: continue
			theme_left[i] = maxf(0.0,theme_left[i]-delta)
			if theme_left[i] <= 0.0: theme_count -= 1
	for i: int in range(active.size() - 1, -1, -1):
		var p := active[i]
		p.left -= delta
		p.pos += p.speed * delta
		if p.left <= 0.0:
			spare.append(p)
			active.remove_at(i)

func clear() -> void:
	theme_left.fill(0.0)
	theme_count = 0
	spare.append_array(active)
	active.clear()

func paint(canvas: Node2D) -> void:
	if theme_count:
		for i: int in range(4):
			if theme_left[i] <= 0.0: continue
			var strength := theme_left[i]/theme_life[i]
			PremiumArt.stamp(canvas,theme_rows[i],i+2,theme_at[i],Vector2.ONE*theme_sizes[i]*(1.5-0.55*strength),minf(1,strength*3.0)*0.9)
	batch.begin(active.size())
	for p: Particle in active:
		var strength := p.left/p.life
		var tint := Color(p.color,strength)
		var phase := clampi(int((1.0-strength)*8),0,7)
		var cell := Rect2(phase/8.0,0,1.0/8,1.0/7)
		if p.ring:
			var r := maxf(3,p.size*(1-strength))*1.17
			batch.add(p.pos,Vector2(r,0),Vector2(0,r),cell,tint)
		else:
			cell.position.y=1.0/7
			var streak:=p.speed*0.032
			batch.add(p.pos-streak*0.5,streak,p.speed.orthogonal().normalized()*maxf(2,p.size*strength)*2.4,cell,tint)
	batch.paint(canvas,OrdnanceArt.IMPACTS)
