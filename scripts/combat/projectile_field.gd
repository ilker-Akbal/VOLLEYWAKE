class_name ProjectileField
extends RefCounted

signal breach(damage: float)
signal primary_contact(enemy: OrbitEnemy, weapon: String, critical: bool)
var station_systems: CombatSystems
signal effect(key: StringName, at: Vector2, amount: int)
signal link(start: Vector2, finish: Vector2)
var hostile: Array[EnergyBolt] = []
var shots: Array[EnergyBolt] = []
var pool: Array[EnergyBolt] = []
var sweep: Array[OrbitEnemy] = []
var area_hits: Array[OrbitEnemy] = []
var arcs: Array[OrbitEnemy] = []
var balance: GameBalance
var direct_impacts := 0
var impacts := 0
var discharges := 0
var intercepts := 0

func _init(rules: GameBalance) -> void:
	balance = rules

func _take(origin: Vector2, velocity: Vector2, damage: float, life: float) -> EnergyBolt:
	var bolt := EnergyBolt.new() if pool.is_empty() else pool.pop_back() as EnergyBolt
	bolt.reset(origin, velocity, damage, life)
	return bolt

func clear_encounter() -> void:
	pool.append_array(hostile)
	pool.append_array(shots)
	hostile.clear()
	shots.clear()
	arcs.clear()
	sweep.clear()
	area_hits.clear()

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

func launch(origin: Vector2, aim: Vector2, spec: Dictionary, id: String, power: float, crit: bool, target: OrbitEnemy, rank: int, powers: Dictionary, secondary: bool = false, evolution: String = "") -> void:
	if shots.size() >= balance.shot_limit: return
	var speed := float(spec.speed)
	var b := _take(origin, aim * speed, power, (float(spec.range) + 35) / speed)
	b.secondary = secondary
	b.evolved = evolution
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

func acquire(origin: Vector2, heading: Vector2, reach: float, cone: float, director: WaveDirector) -> OrbitEnemy:
	var best: OrbitEnemy
	var score := INF
	for e: OrbitEnemy in director.enemies:
		if e.health <= 0: continue
		var delta := e.pos-origin
		var angle := absf(heading.angle_to(delta))
		if angle > cone or delta.length_squared() > reach*reach: continue
		var weight := delta.length() + angle*105.0
		if weight < score:
			best = e
			score = weight
	return best

func ray_target(origin: Vector2, direction: Vector2, reach: float, director: WaveDirector, ignore: OrbitEnemy = null) -> OrbitEnemy:
	var nearest := reach
	var first: OrbitEnemy
	for enemy: OrbitEnemy in director.enemies:
		if enemy==ignore or enemy.health <= 0: continue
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

func ray_end(origin: Vector2, direction: Vector2, reach: float, e: OrbitEnemy) -> Vector2:
	if e==null: return origin+direction*reach
	var offset := e.pos-origin
	var radius := e.spec.hit_radius+6
	var lateral := offset.cross(direction)
	var depth := maxf(0,offset.dot(direction)-sqrt(maxf(0.0,radius*radius-lateral*lateral)))
	return origin+direction*minf(depth,reach)

# The synchronous link signal keeps its two-point API for existing observers.
var link_ink: StringName = &"healing"

func paint_link(a: Vector2, b: Vector2, ink: StringName) -> void:
	link_ink=ink
	link.emit(a,b)
	link_ink=&"healing"

func vortex(source: OrbitEnemy,director: WaveDirector,power: float) -> void:
	var previous := source
	var visited: Array[int] = [source.id]
	for i: int in 2:
		director.grid.around(previous.pos,150,arcs)
		var next: OrbitEnemy
		var nearest := 150.0**2
		for e: OrbitEnemy in arcs:
			var distance := e.pos.distance_squared_to(previous.pos)
			if e.health>0 and e.id not in visited and distance<nearest:
				next=e
				nearest=distance
		if next==null: break
		visited.append(next.id)
		paint_link(previous.pos,next.pos,&"vortex")
		if station_systems: station_systems.proc("thunder_vortex")
		director.strike(next,power,false,false)
		previous=next

func beam(origin: Vector2, e: OrbitEnemy, director: WaveDirector, power: float, crit: bool, focus: bool, reach: float, draw_arc: bool = true, weapon: String = "tesla", contact_point: Vector2 = Vector2.INF, target_limit: int = 2, vortex_active: bool = false) -> void:
	discharges += 1
	if e == null or e.health <= 0 or e.state == OrbitEnemy.State.DEAD: return
	var dealt := director.strike(e, power, crit, focus,false,weapon)
	if dealt <= 0.0: return
	impacts += 1
	if draw_arc: paint_link(origin,e.pos,&"tesla")
	direct_impacts += 1
	primary_contact.emit(e,weapon,crit)
	effect.emit(&"ordnance_hit",e.pos if contact_point==Vector2.INF else contact_point,ArsenalSpec.WEAPON_ORDER.find(weapon))
	if reach <= 0: return
	var visited: Array[int] = [e.id]
	var from := e
	for hop: int in range(1,target_limit):
		var next := next_link(from,director,reach,visited)
		if not next: break
		visited.append(next.id)
		var extra := power * (0.65 if hop == 1 else (0.54 if vortex_active else 0.39))
		if director.strike(next,extra,false,false) > 0:
			paint_link(from.pos,next.pos,&"vortex" if vortex_active else &"chain")
			effect.emit(&"reaction",next.pos,1)
			if vortex_active and station_systems: station_systems.proc("thunder_vortex")
		from = next

func next_link(source: OrbitEnemy, director: WaveDirector, reach: float, visited: Array[int]) -> OrbitEnemy:
	var next: OrbitEnemy
	var nearest := reach * reach
	director.grid.around(source.pos,reach,arcs)
	for e: OrbitEnemy in arcs:
		var distance := e.pos.distance_squared_to(source.pos)
		if e.id not in visited and e.health > 0 and distance < nearest:
			nearest = distance
			next = e
	return next

func chain(source: OrbitEnemy, director: WaveDirector, reach: float, power: float, focused: bool) -> bool:
	var next := next_link(source,director,reach,[source.id])
	if next:
		paint_link(source.pos,next.pos,&"chain")
		director.strike(next, power, false, focused)
		effect.emit(&"reaction", next.pos, 1)
	return next != null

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
		if b.behavior == "seek":
			var lock_rank := station.stacks("targeting")
			var reach := 580.0 + 35 * lock_rank
			if b.target != null and (b.target.id != b.target_serial or b.target.health <= 0 or b.pos.distance_squared_to(b.target.pos) > reach*reach):
				b.target = null
				b.seek_clock = 0
			b.seek_clock -= dt
			if b.target == null and b.seek_clock <= 0:
				b.target = acquire(b.pos,b.velocity,reach,1.7+0.15*lock_rank,director)
				b.target_serial = b.target.id if b.target else -1
				b.seek_clock = 0.12
		if b.target != null and b.target.id == b.target_serial and b.target.health > 0:
			var turn := rotate_toward(b.velocity.angle(), b.pos.angle_to_point(b.target.pos), dt * (4.6+station.stacks("targeting")*0.45))
			b.velocity = Vector2.from_angle(turn) * b.speed
		if b.behavior=="seek":
			b.trail_clock -= dt
			if b.trail_clock<=0:
				b.trail_clock=0.045
				b.trail.append(b.pos)
				if b.trail.size()>6: b.trail.remove_at(0)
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
			if not b.secondary and b.hit_ids.size()==1:
				direct_impacts += 1
				primary_contact.emit(e,b.weapon,b.crit)
			director.strike(e,b.damage,b.crit,focus,b.behavior=="line" or b.pierces>0,b.weapon)
			effect.emit(&"ordnance_hit",closest,ArsenalSpec.WEAPON_ORDER.find(b.weapon))
			if b.evolved=="hyper_rail" and b.hit_ids.size()==1 and e.fracture>0:
				var direction:=b.velocity.normalized()
				var second:=ray_target(e.pos,direction,210,director,e)
				if second:
					if station_systems: station_systems.proc("hyper_rail")
					director.strike(second,b.damage*0.62,false,false,true)
					paint_link(e.pos,ray_end(e.pos,direction,210,second),&"rail")
			if b.evolved=="shrapnel_storm" and b.hit_ids.size()==1:
				if chain(e,director,75,b.damage*0.48,false) and station_systems: station_systems.proc("shrapnel_storm")
			if b.behavior == "slow": e.slow_left = 2.0
			if b.radius > 0:
				director.grid.around(e.pos,b.radius,area_hits)
				for nearby: OrbitEnemy in area_hits:
					if nearby != e and nearby.health > 0 and e.pos.distance_squared_to(nearby.pos) <= b.radius * b.radius:
						director.strike(nearby, b.damage * 0.65, false, false)
				effect.emit(&"blast", e.pos, roundi(b.radius))
				if b.evolved=="cluster_nova" and station_systems:
					station_systems.proc("cluster_nova")
					for side: int in [-1,1]:
						station_systems.area("cluster",e.pos+b.velocity.normalized().rotated(side*0.9)*51,56,0.23+0.05*side,b.damage*0.39,4)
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
