class_name StationController
extends RefCounted

const CATALOG: ArsenalSpec = preload("res://resources/balance/arsenal.tres")
var weapons: Dictionary = {}
var modules: Dictionary = {}
var powers: Dictionary = {}
var clocks: Dictionary = {}
var permanent: Dictionary
var profile: EquipmentSpec
var target_serial := -1
var target: OrbitEnemy
const DEAD_ZONE := 44.0
const ASSIST_ANGLE := PI / 24.0
const ASSIST_PULL := PI / 48.0
const SUPPORT_CAPACITY := 3

var holding := false
var firing := false
var contact := Vector2.ZERO
var support_charge := SUPPORT_CAPACITY
var previous_impacts := 0
var support_wait := 0.0
var passive_hits := 0
var active_seconds := 0.0
var nearby: Array[OrbitEnemy] = []
var aim := Vector2.UP
var barrel := -PI / 2
var retarget := 0.0
var scan_count := 0
var phase := 0.0
var shield_hp := 0
var shield_wait := 0.0
var point_defense := 0.0
var barrier_wait := 0.0
var repair_wait := 0.0
var blade_wait := 0.0
var nova_wait := 0.0
var heat := 0.0
var fired := 0
var repair_due := 0
var last_source := "pulse"

func _init(ranks: Dictionary, items: Array, mods: Array, tuning: Dictionary, shield_profile: EquipmentSpec) -> void:
	permanent = ranks.duplicate()
	profile = shield_profile
	for id: String in items: weapons[id] = 1 + int(tuning.get(id, 0))
	if weapons.is_empty(): weapons.pulse = 1
	for id: String in mods: modules[id] = 1 + int(tuning.get(id, 0))
	shield_hp = shield_durability()

func stacks(id: String) -> int:
	return int(modules.get(id, 0))

func segments() -> int:
	if not modules.has("orbit_shield"): return 0
	return mini(6, 1 + floori(int(permanent.get("shield_array", 0))/3.0) + floori(stacks("orbit_shield")/2.0) + int(powers.get("capacitor",0)))

func shield_durability() -> int:
	return 1 + stacks("orbit_shield") + floori(int(permanent.get("shield_array", 0))/2.0) + int(profile.id == &"titan") + 2 * int(profile.id == &"accumulator")

func half_arc() -> float:
	return minf(0.28, (0.18 + 0.006 * stacks("orbit_shield") + 0.002 * int(permanent.get("shield_array",0))) * profile.arc_scale)

func shield_recharge() -> float:
	return maxf(1.8, (4.8 - 0.07 * int(permanent.get("shield_drive",0)) - 0.15 * stacks("cooling")) * profile.recovery_scale)

func intercept(at: Vector2) -> bool:
	if firing and point_defense <= 0 and absf(angle_difference(aim.angle(), at.angle())) < 0.29:
		point_defense = 0.86
		return true
	return shield_contact(at)

func shield_contact(at: Vector2) -> bool:
	if shield_hp <= 0 or shield_wait > 0 or segments() == 0: return false
	var separation := TAU / segments()
	if absf(wrapf(at.angle() - phase + separation*0.5,0,separation)-separation*0.5) > half_arc(): return false
	shield_hp -= 1
	if shield_hp == 0: shield_wait = shield_recharge()
	return true

func receive(damage: float) -> int:
	if stacks("barrier") > 0 and barrier_wait <= 0:
		barrier_wait = maxf(4, 12 - stacks("barrier") * 1.5)
		return 0
	return maxi(1, roundi(damage))

func input(action: OrbitInput.Action, point: Vector2) -> void:
	match action:
		OrbitInput.Action.CANCEL, OrbitInput.Action.RELEASE:
			holding = false
			firing = false
			target = null
			target_serial = -1
			retarget = 0.0
			return
		OrbitInput.Action.HOLD:
			if point.length_squared() <= DEAD_ZONE * DEAD_ZONE: return
			holding = true
		OrbitInput.Action.MOVE:
			if not holding: return
		_:
			return
	contact = point
	firing = contact.length_squared() > DEAD_ZONE * DEAD_ZONE
	if not firing:
		target = null
		target_serial = -1
		retarget = 0.0
		return
	var direction := contact.normalized()
	if aim.dot(direction) < 0.998: retarget = 0.0
	aim = direction
	barrel = aim.angle()

func _in_cone(enemy: OrbitEnemy) -> bool:
	return enemy.health > 0 and absf(aim.angle_to(enemy.pos)) <= ASSIST_ANGLE

func _aim_target(enemies: Array[OrbitEnemy]) -> OrbitEnemy:
	scan_count += 1
	var best: OrbitEnemy
	var least := INF
	for enemy: OrbitEnemy in enemies:
		if not _in_cone(enemy): continue
		var difference := absf(aim.angle_to(enemy.pos))
		var priority := difference * 2400.0 + enemy.radius * 0.25
		if enemy == target and enemy.id == target_serial: priority -= 14.0
		if priority < least:
			least = priority
			best = enemy
	return best

func _nearby_enemy(director: WaveDirector, origin: Vector2, reach: float, forward: bool) -> OrbitEnemy:
	director.grid.around(origin, reach, nearby)
	var best: OrbitEnemy
	var closest := reach * reach
	for enemy: OrbitEnemy in nearby:
		if forward and aim.dot(enemy.pos.normalized()) < 0.88: continue
		var distance := origin.distance_squared_to(enemy.pos)
		if distance < closest:
			closest = distance
			best = enemy
	return best

func rank(id: String) -> int:
	return int(weapons.get(id, modules.get(id, powers.get(id, 0))))

func draft(rng: RandomNumberGenerator, preferred: String) -> Array[String]:
	var pool: Array[String] = []
	for id: String in CATALOG.weapons:
		if id != "drone_gun" and rank(id) < 4 and (weapons.has(id) or weapons.size() < 3): pool.append(id)
	for id: String in CATALOG.modules:
		if rank(id) < 4 and (modules.has(id) or modules.size() < 3): pool.append(id)
	for id: String in CATALOG.powers:
		if rank(id) < 2: pool.append(id)
	var result: Array[String] = []
	if preferred in pool:
		result.append(preferred)
		pool.erase(preferred)
	while not pool.is_empty() and result.size() < 3:
		var index := rng.randi_range(0, pool.size()-1)
		result.append(pool.pop_at(index))
	return result

func install(id: String) -> void:
	if CATALOG.weapons.has(id): weapons[id] = mini(4,rank(id)+1)
	elif CATALOG.modules.has(id):
		modules[id] = mini(4,rank(id)+1)
		if id == "orbit_shield": shield_hp = shield_durability()
	else: powers[id] = mini(2,rank(id)+1)

func tick(dt: float, director: WaveDirector, field: ProjectileField, rng: RandomNumberGenerator) -> void:
	phase = fmod(phase + dt * (0.94 + 0.034 * int(permanent.get("shield_drive",0)) + (0.22 if profile.id == &"phantom" else 0.0)), TAU)
	retarget -= dt
	point_defense -= dt
	barrier_wait -= dt
	repair_wait -= dt
	blade_wait -= dt
	nova_wait -= dt
	if shield_wait > 0:
		shield_wait -= dt
		if shield_wait <= 0: shield_hp = shield_durability()
	if stacks("repair") and repair_wait <= 0:
		repair_due += stacks("repair") + 1
		repair_wait = 7.0
	heat = maxf(0, heat - dt * (0.8 + stacks("cooling") * 0.24))
	if field.impacts > previous_impacts:
		support_charge = mini(SUPPORT_CAPACITY, support_charge + field.impacts - previous_impacts)
		previous_impacts = field.impacts
	_support(dt, director, field)
	if firing:
		active_seconds += dt
		if target != null and (target.id != target_serial or not _in_cone(target)):
			target = null
			retarget = 0.0
		if retarget <= 0.0:
			target = _aim_target(director.enemies)
			target_serial = target.id if target else -1
			retarget = 0.12
	for id: String in weapons:
		clocks[id] = maxf(0.0, float(clocks.get(id, 0.0)) - dt)
		if firing and float(clocks[id]) <= 0.0:
			_cycle(id, int(weapons[id]), director, field, rng)
	if firing and int(powers.get("nova",0)) > 0 and nova_wait <= 0 and not director.enemies.is_empty():
		director.grid.around(Vector2.ZERO,310,nearby)
		for enemy: OrbitEnemy in nearby:
			if enemy.radius < 310: director.strike(enemy, 7 * int(powers.nova), false, false)
		nova_wait = 5
		field.effect.emit(&"blast", Vector2.ZERO, 245)

func _support(dt: float, director: WaveDirector, field: ProjectileField) -> void:
	support_wait -= dt
	if support_charge <= 0: return
	if stacks("blades") and blade_wait <= 0:
		blade_wait = 0.72
		var enemy := _nearby_enemy(director, Vector2.ZERO, 220.0, false)
		if enemy:
			director.strike(enemy, 5 + 2 * stacks("blades"), false, false, true)
			field.effect.emit(&"blade_hit", enemy.pos, 1)
			passive_hits += 1
			support_charge -= 1
	if stacks("drone") and support_wait <= 0 and support_charge > 0:
		support_wait = 1.25
		var origin := Vector2.from_angle(-phase * 1.3) * 115.0
		var enemy := _nearby_enemy(director, origin, 245.0, false)
		if enemy:
			var damage := (2 + stacks("drone")) * (1.0 + int(permanent.get("drone_power",0)) * 0.035)
			director.strike(enemy, damage, false, false)
			field.link.emit(origin, enemy.pos)
			passive_hits += 1
			support_charge -= 1

func _cycle(id: String, tier: int, director: WaveDirector, field: ProjectileField, rng: RandomNumberGenerator) -> void:
	var spec: Dictionary = CATALOG.weapons[id]
	var behavior := str(spec.behavior)
	var drone := behavior == "independent"
	var origin := Vector2.from_angle(-phase*1.3) * 115 if drone else aim * 56
	var reach := float(spec.range)
	var e := target
	var direction := aim
	if drone:
		e = _nearby_enemy(director, origin, reach, true)
		if e: direction = origin.direction_to(e.pos)
	elif e != null:
		if origin.distance_squared_to(e.pos) > reach * reach or origin.direction_to(e.pos).dot(aim) <= 0:
			e = null
		else:
			direction = Vector2.from_angle(rotate_toward(barrel, origin.angle_to_point(e.pos), ASSIST_PULL))
	if behavior == "beam": e = field.ray_target(origin, direction, reach, director)
	var damage := float(spec.damage) * (1.0 + (tier-1)*0.20 + int(permanent.get("weapon_damage",0))*0.015 + stacks("amplifier")*0.10)
	if drone: damage *= 1.0 + int(permanent.get("drone_power",0))*0.035 + (0.10*stacks("drone") if weapons.has(id) else 0.0)
	if e != null and not drone: damage *= 1.18
	var crit := rng.randf() < float(spec.crit) + stacks("critical")*0.045
	if crit: damage *= 1.6 + int(permanent.get("critical_power",0))*0.035
	if fired % 5 == 4: damage *= 1.0 + int(powers.get("overcharge",0))*0.45
	var interval := float(spec.interval) / (1.0 + int(permanent.get("fire_rate",0))*0.016 + stacks("booster")*0.09 + (tier-1)*0.035)
	clocks[id] = interval * (1.22 if heat > 3.8 else 1.0)
	heat = minf(5, heat + 0.36)
	fired += 1
	last_source = id
	if behavior in ["arc","beam"]:
		if e:
			field.beam(origin,e,director,damage,crit,true,float(spec.area) + int(powers.get("chain",0))*70, behavior == "arc")
		else:
			field.discharges += 1
	else:
		var pellets := (5 if behavior == "fan" else 1) + int(powers.get("split",0))
		for i: int in range(pellets):
			var offset := (i - (pellets-1)*0.5) * (0.09 if behavior == "fan" else 0.065)
			field.launch(origin,direction.rotated(offset),spec,id,damage,crit,e,tier,powers)
		if int(powers.get("echo",0)) > 0 and fired % (4-int(powers.echo)) == 0:
			field.launch(origin,direction,spec,id,damage*0.62,false,e,tier,powers)
	field.effect.emit(&"fire",origin,1)
