class_name ProjectileField
extends RefCounted

signal breach(damage: float)
signal effect(key: StringName, at: Vector2, amount: int)
signal link(start: Vector2, finish: Vector2)
var hostile: Array[EnergyBolt] = []
var shots: Array[EnergyBolt] = []
var pool: Array[EnergyBolt] = []
var sweep: Array[OrbitEnemy] = []
var area_hits: Array[OrbitEnemy] = []
var arcs: Array[OrbitEnemy] = []
var balance: GameBalance
var impacts := 0
var discharges := 0
var intercepts := 0

func _init(rules: GameBalance) -> void:
	balance = rules

func _take(origin: Vector2, velocity: Vector2, damage: float, life: float) -> EnergyBolt:
	var bolt := EnergyBolt.new() if pool.is_empty() else pool.pop_back() as EnergyBolt
	bolt.reset(origin, velocity, damage, life)
	return bolt

func incoming(origin: Vector2, kind: int, speed: float, damage: float) -> void:
	if hostile.size() >= balance.hostile_limit: return
	var b := _take(origin, -origin.normalized() * speed, damage, 4)
	b.kind = kind
	hostile.append(b)

func incoming_shell(origin: Vector2, mark: Vector2, damage: float) -> void:
	if hostile.size() >= balance.hostile_limit: return
	var b := _take(origin,origin.direction_to(mark)*178,damage,4.5)
	b.kind = 3
	b.behavior = "shell"
	b.mark = mark
	b.radius = 78
	hostile.append(b)

func launch(origin: Vector2, aim: Vector2, spec: Dictionary, id: String, power: float, crit: bool, target: OrbitEnemy, rank: int, powers: Dictionary) -> void:
	if shots.size() >= balance.shot_limit: return
	var speed := float(spec.speed)
	var b := _take(origin, aim * speed, power, (float(spec.range) + 35) / speed)
	b.weapon = id
	b.behavior = str(spec.behavior)
	b.kind = int(spec.get("tile", 0))
	b.crit = crit
	b.target = target if b.behavior == "seek" else null
	b.target_serial = target.id if target else -1
	b.pierces = int(spec.pierce) + int(powers.get("fusion", 0))
	b.bounces = int(powers.get("ricochet", 0))
	b.chain_range = 78.0 * int(powers.get("chain", 0))
	b.radius = float(spec.area) + (16 * rank if b.behavior == "splash" else 0)
	shots.append(b)
	discharges += 1

func ray_target(origin: Vector2, direction: Vector2, reach: float, director: WaveDirector) -> OrbitEnemy:
	var nearest := reach
	var first: OrbitEnemy
	for enemy: OrbitEnemy in director.enemies:
		if enemy.health <= 0: continue
		var offset := enemy.pos - origin
		var radius := enemy.spec.hit_radius + 6.0
		var depth := offset.dot(direction)
		var lateral := absf(offset.cross(direction))
		if depth < 0 or lateral > radius: continue
		var entry := maxf(0, depth - sqrt(radius * radius - lateral * lateral))
		if entry < nearest:
			first = enemy
			nearest = entry
	return first

func beam(origin: Vector2, e: OrbitEnemy, director: WaveDirector, power: float, crit: bool, focus: bool, reach: float, draw_arc: bool = true) -> void:
	discharges += 1
	impacts += 1
	if draw_arc: link.emit(origin, e.pos)
	director.strike(e, power, crit, focus)
	if reach > 0: chain(e, director, reach, power * 0.65, focus)

func chain(source: OrbitEnemy, director: WaveDirector, reach: float, power: float, focused: bool) -> void:
	var next: OrbitEnemy
	var nearest := reach * reach
	director.grid.around(source.pos,reach,arcs)
	for e: OrbitEnemy in arcs:
		var distance := e.pos.distance_squared_to(source.pos)
		if e != source and e.health > 0 and distance < nearest:
			nearest = distance
			next = e
	if next:
		link.emit(source.pos, next.pos)
		director.strike(next, power, false, focused)
		effect.emit(&"reaction", next.pos, 1)

func step(dt: float, station: StationController, director: WaveDirector) -> void:
	for i: int in range(hostile.size() - 1, -1, -1):
		var b := hostile[i]
		b.previous = b.pos
		b.pos += b.velocity * dt
		b.life -= dt
		var radius := b.pos.length()
		var stopped := false
		if radius <= 168 and radius >= 94 and station.intercept(b.pos):
			intercepts += 1
			effect.emit(&"shield_contact", b.pos, b.kind)
			stopped = true
		elif b.behavior == "shell":
			if (b.pos-b.mark).dot(b.velocity) >= 0:
				if b.mark.length() <= b.radius+14: breach.emit(b.damage)
				effect.emit(&"blast",b.mark,roundi(b.radius))
				stopped = true
		elif radius <= 48:
			breach.emit(b.damage)
			stopped = true
		if stopped or b.life <= 0:
			pool.append(b)
			hostile.remove_at(i)
	for i: int in range(shots.size() - 1, -1, -1):
		var b := shots[i]
		b.previous = b.pos
		if b.target != null and b.target.id == b.target_serial and b.target.health > 0:
			var turn := rotate_toward(b.velocity.angle(), b.pos.angle_to_point(b.target.pos), dt * 5.7)
			b.velocity = Vector2.from_angle(turn) * b.speed
		var end := b.pos + b.velocity * dt
		b.life -= dt
		if b.bounces > 0 and (absf(end.x) >= 465 or absf(end.y) >= 507):
			if absf(end.x) >= 465: b.velocity.x *= -1
			if absf(end.y) >= 507: b.velocity.y *= -1
			b.bounces -= 1
			b.life += 0.8
			end = b.pos + b.velocity * dt
		director.grid.around((b.pos+end)*0.5,72.0+b.pos.distance_to(end)*0.5,sweep)
		for e: OrbitEnemy in sweep:
			if e.health <= 0 or e.id in b.hit_ids: continue
			var closest := Geometry2D.get_closest_point_to_segment(e.pos, b.pos, end)
			if closest.distance_squared_to(e.pos) > pow(e.spec.hit_radius + 6.0, 2): continue
			b.hit_ids.append(e.id)
			if b.hit_ids.size() == 1: impacts += 1
			var focus := b.target_serial == e.id
			director.strike(e, b.damage, b.crit, focus, b.behavior == "line" or b.pierces > 0)
			if b.behavior == "slow": e.slow_left = 2.0
			if b.radius > 0:
				director.grid.around(e.pos,b.radius,area_hits)
				for nearby: OrbitEnemy in area_hits:
					if nearby != e and nearby.health > 0 and e.pos.distance_squared_to(nearby.pos) <= b.radius * b.radius:
						director.strike(nearby, b.damage * 0.65, false, false)
				effect.emit(&"blast", e.pos, roundi(b.radius))
			if b.chain_range > 0: chain(e, director, b.chain_range, b.damage * 0.5, focus)
			if b.pierces <= 0:
				b.life = 0
				break
			b.pierces -= 1
		b.pos = end
		if b.life <= 0:
			b.target = null
			pool.append(b)
			shots.remove_at(i)
