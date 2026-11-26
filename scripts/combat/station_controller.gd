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
var manual := false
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
	if manual and point_defense <= 0 and absf(angle_difference(aim.angle(), at.angle())) < 0.29:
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
	if action in [OrbitInput.Action.CANCEL,OrbitInput.Action.RELEASE]:
		manual = false
		retarget = 0
	elif action in [OrbitInput.Action.HOLD,OrbitInput.Action.MOVE] and point.length_squared() > 44*44:
		if not manual or absf(angle_difference(aim.angle(),point.angle())) > 0.13: retarget = 0
		manual = true
		aim = point.normalized()

func _target(enemies: Array[OrbitEnemy], origin: Vector2, independent: bool = false, reach: float = 730.0) -> OrbitEnemy:
	scan_count += 1
	var best: OrbitEnemy
	var least := INF
	for e: OrbitEnemy in enemies:
		if e.health <= 0: continue
		var distance := origin.distance_to(e.pos)
		if distance > reach: continue
		var priority := distance - e.urgency()
		if manual and not independent: priority += 700 * absf(angle_difference(aim.angle(), e.angle))
		if e.spec.boss and e.guarded() and not manual: priority += 410
		if e == target and e.id == target_serial and not independent: priority -= 58
		if priority < least:
			best = e
			least = priority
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
	if retarget <= 0 or (target == null and not director.enemies.is_empty()) or (target != null and (target.health <= 0 or target.id != target_serial)):
		target = _target(director.enemies, Vector2.ZERO)
		target_serial = target.id if target else -1
		retarget = 0.18 if manual else 0.32
	if target == null: return
	barrel = rotate_toward(barrel, target.angle, dt * 11)
	for id: String in weapons:
		_cycle(id, int(weapons[id]), dt, director, field, rng)
	if stacks("drone") and not weapons.has("drone_gun"): _cycle("drone_gun", stacks("drone"), dt, director, field, rng)
	if stacks("blades") and blade_wait <= 0:
		for e: OrbitEnemy in director.enemies:
			if e.health > 0 and e.radius <= 235:
				director.strike(e, 5 + 3 * stacks("blades"), false, false, true)
				field.effect.emit(&"blade_hit", e.pos, 1)
		blade_wait = 0.72
	if int(powers.get("nova",0)) > 0 and nova_wait <= 0:
		for e: OrbitEnemy in director.enemies:
			if e.radius < 310: director.strike(e, 7 * int(powers.nova), false, false)
		nova_wait = 5
		field.effect.emit(&"blast", Vector2.ZERO, 245)

func _cycle(id: String, tier: int, dt: float, director: WaveDirector, field: ProjectileField, rng: RandomNumberGenerator) -> void:
	var due := float(clocks.get(id,0)) - dt
	clocks[id] = due
	if due > 0: return
	var spec: Dictionary = CATALOG.weapons[id]
	var behavior := str(spec.behavior)
	var drone := behavior == "independent"
	var origin := Vector2.from_angle(-phase*1.3) * 115 if drone else Vector2.from_angle(barrel) * 56
	var reach := float(spec.range)
	var e := target
	if drone or e == null or origin.distance_squared_to(e.pos)>reach*reach:
		e = _target(director.enemies,origin,drone,reach)
	if e == null or e.health <= 0:
		clocks[id] = 0.18
		return
	var damage := float(spec.damage) * (1.0 + (tier-1)*0.20 + int(permanent.get("weapon_damage",0))*0.015 + stacks("amplifier")*0.10)
	if drone: damage *= 1.0 + int(permanent.get("drone_power",0))*0.035 + (0.10*stacks("drone") if weapons.has(id) else 0.0)
	if manual and e == target and absf(angle_difference(aim.angle(),e.angle)) < 0.32: damage *= 1.24
	var crit := rng.randf() < float(spec.crit) + stacks("critical")*0.045
	if crit: damage *= 1.6 + int(permanent.get("critical_power",0))*0.035
	if fired % 5 == 4: damage *= 1.0 + int(powers.get("overcharge",0))*0.45
	var interval := float(spec.interval) / (1.0 + int(permanent.get("fire_rate",0))*0.016 + stacks("booster")*0.09 + (tier-1)*0.035)
	clocks[id] = interval * (1.22 if heat > 3.8 else 1.0)
	heat = minf(5, heat + 0.36)
	fired += 1
	last_source = id
	if behavior in ["arc","beam"]:
		field.beam(origin,e,director,damage,crit,manual and e == target,float(spec.area) + int(powers.get("chain",0))*70)
	else:
		var direction := origin.direction_to(e.pos)
		var pellets := (5 if behavior == "fan" else 1) + int(powers.get("split",0))
		for i: int in range(pellets):
			var offset := (i - (pellets-1)*0.5) * (0.09 if behavior == "fan" else 0.065)
			field.launch(origin,direction.rotated(offset),spec,id,damage,crit,e,tier,powers)
		if int(powers.get("echo",0)) > 0 and fired % (4-int(powers.echo)) == 0:
			field.launch(origin,direction,spec,id,damage*0.62,false,e,tier,powers)
	field.effect.emit(&"fire",origin,1)
