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
const SCATTER_STEP := 0.09
var fan_direction := Vector2.ZERO
var fan_half_angle := 0.0
var fan_left := 0.0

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
var draft_cursor := 0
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
var systems := CombatSystems.new()
var evolutions: Dictionary[String,bool] = {}
var sustained := 0.0
var beam_focus := 0.0
var beam_id := -1
var beam_end := Vector2.ZERO
var beam_target: OrbitEnemy
var muzzle_left := 0.0
var beam_origin := Vector2.ZERO
var beam_direction := Vector2.UP
var calibration: Dictionary
var volleys: Dictionary = {}
var muzzle_origin := Vector2.ZERO
var last_source := "pulse"

func _init(ranks: Dictionary, items: Array, mods: Array, tuning: Dictionary, shield_profile: EquipmentSpec) -> void:
	permanent = ranks.duplicate()
	profile = shield_profile
	calibration = tuning.duplicate()
	for id: String in items:
		weapons[id] = LoadoutStats.initial(int(tuning.get(id,0)))
		clocks[id] = LoadoutStats.WARMUP[id]
	if weapons.is_empty(): weapons.pulse = 1
	for id: String in mods: modules[id] = LoadoutStats.initial(int(tuning.get(id,0)))
	shield_hp = shield_durability()

func stacks(id: String) -> int:
	return int(modules.get(id, 0))

func segments() -> int:
	if not modules.has("orbit_shield"): return 0
	return mini(6, 1 + floori(int(permanent.get("shield_array", 0))/3.0) + floori(stacks("orbit_shield")/2.0) + int(powers.get("capacitor",0)))

func shield_durability() -> int:
	return int(LoadoutStats.module_value("orbit_shield",stacks("orbit_shield"))) + floori(int(permanent.get("shield_array", 0))/2.0) + int(profile.id == &"titan") + 2 * int(profile.id == &"accumulator")

func half_arc() -> float:
	return minf(0.28, (0.18 + 0.006 * stacks("orbit_shield") + Career.shield_half_arc_bonus(int(permanent.get("shield_array",0)))) * profile.arc_scale)

func shield_recharge() -> float:
	return maxf(1.8, (4.8 - Career.shield_recharge_bonus(int(permanent.get("shield_drive",0))) - 0.15 * stacks("cooling")) * profile.recovery_scale)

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
		barrier_wait = LoadoutStats.module_value("barrier",stacks("barrier"))
		return 0
	if stacks("reactive_armor") and damage>=float(CATALOG.modules.reactive_armor.threshold) and systems.time>=systems.ready_at.get("reactive_armor",0.0):
		systems.ready_at["reactive_armor"] = systems.time+float(CATALOG.modules.reactive_armor.cooldown)
		systems.proc("reactive_armor")
		damage *= 1.0 - LoadoutStats.module_value("reactive_armor",stacks("reactive_armor"))/100.0
	return maxi(1, roundi(damage))

func evolved(id: String) -> bool:
	return evolutions.has(id)

func qualifies(id: String) -> bool:
	if not CATALOG.evolutions.has(id) or evolved(id): return false
	var recipe: Dictionary = CATALOG.evolutions[id]
	return rank(recipe.weapon)>=int(recipe.weapon_rank) and stacks(recipe.module)>=int(recipe.module_rank)

func end_channel() -> void:
	sustained = 0.0
	beam_focus = 0.0
	beam_id = -1
	beam_target = null
	fan_left = 0.0
	beam_end = Vector2.ZERO
	muzzle_left = 0.0

func input(action: OrbitInput.Action, point: Vector2) -> void:
	match action:
		OrbitInput.Action.CANCEL, OrbitInput.Action.RELEASE:
			end_channel()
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
		end_channel()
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
		if enemy.health <= 0: continue
		if forward and aim.dot(enemy.pos.normalized()) < 0.88: continue
		var distance := origin.distance_squared_to(enemy.pos)
		if distance < closest:
			closest = distance
			best = enemy
	return best

func rank(id: String) -> int:
	return 1 if evolved(id) else int(weapons.get(id, modules.get(id, powers.get(id, 0))))

func draft(rng: RandomNumberGenerator, preferred: String) -> Array[String]:
	var pool: Array[String] = []
	for id: String in CATALOG.weapons:
		if rank(id) < 4 and (weapons.has(id) or weapons.size() < 3): pool.append(id)
	for id: String in CATALOG.modules:
		if rank(id) < 4 and (modules.has(id) or modules.size() < 3): pool.append(id)
	for id: String in CATALOG.powers:
		if rank(id) < 2: pool.append(id)
	var result: Array[String] = []
	var eligible: Array[String] = []
	for id: String in CATALOG.evolutions:
		if qualifies(id): eligible.append(id)
	for index: int in mini(2,eligible.size()):
		result.append(eligible[(draft_cursor+index)%eligible.size()])
	if eligible.size()>2: draft_cursor = (draft_cursor+2)%eligible.size()
	if preferred in pool and result.size()<3:
		result.append(preferred)
		pool.erase(preferred)
	while not pool.is_empty() and result.size() < 3:
		var index := rng.randi_range(0, pool.size()-1)
		result.append(pool.pop_at(index))
	return result

func install(id: String) -> void:
	if CATALOG.evolutions.has(id):
		if qualifies(id): evolutions[id] = true
	elif CATALOG.weapons.has(id): weapons[id] = mini(4,rank(id)+1)
	elif CATALOG.modules.has(id):
		modules[id] = mini(4,rank(id)+1)
		if id == "orbit_shield": shield_hp = shield_durability()
	elif id in CATALOG.powers: powers[id] = mini(2,rank(id)+1)

func shield_speed() -> float:
	return 0.94 + Career.shield_rotation_bonus(int(permanent.get("shield_drive",0))) + (0.22 if profile.id == &"phantom" else 0.0)

func advance_shield(dt: float) -> void:
	phase = fmod(phase + dt * shield_speed(), TAU)
	if shield_wait > 0:
		shield_wait -= dt
		if shield_wait <= 0: shield_hp = shield_durability()

func tick(dt: float, director: WaveDirector, field: ProjectileField, rng: RandomNumberGenerator) -> void:
	advance_shield(dt)
	retarget -= dt
	point_defense -= dt
	barrier_wait -= dt
	repair_wait -= dt
	blade_wait -= dt
	nova_wait -= dt
	if stacks("repair") and repair_wait <= 0:
		repair_due += int(LoadoutStats.module_value("repair",stacks("repair")))
		repair_wait = 7.0
	heat = maxf(0, heat - dt * maxf(0.8,LoadoutStats.module_value("cooling",stacks("cooling"))))
	if field.direct_impacts > previous_impacts:
		support_charge = mini(SUPPORT_CAPACITY, support_charge + field.direct_impacts - previous_impacts)
		previous_impacts = field.direct_impacts
	systems.tick(dt,self,director,field)
	repair_due += systems.repair
	systems.repair = 0
	muzzle_left = maxf(0.0,muzzle_left-dt)
	fan_left = maxf(0.0,fan_left-dt)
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
		sustained += dt
		if weapons.has("beam"):
			beam_origin = LoadoutStats.mount("beam",aim,phase,0)
			beam_direction = aim
			if target and target.pos.distance_squared_to(beam_origin)>1.0:
				beam_direction = Vector2.from_angle(rotate_toward(barrel,beam_origin.angle_to_point(target.pos),ASSIST_PULL))
			var reach := float(CATALOG.weapons.beam.range)
			beam_target = field.ray_target(beam_origin,beam_direction,reach,director)
			beam_end = field.ray_end(beam_origin,beam_direction,reach,beam_target)
			if beam_target and beam_id==beam_target.id: beam_focus += dt
			else: beam_focus = 0.0
			beam_id = beam_target.id if beam_target else -1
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
			director.strike(enemy, LoadoutStats.module_value("blades",stacks("blades")), false, false, true)
			field.effect.emit(&"blade_hit", enemy.pos, 1)
			passive_hits += 1
			support_charge -= 1
	if stacks("drone") and support_wait <= 0 and support_charge > 0:
		support_wait = 1.25
		var origin := Vector2.from_angle(-phase * 1.3) * 115.0
		var enemy := _nearby_enemy(director, origin, 245.0, false)
		if enemy:
			var damage := LoadoutStats.module_value("drone",stacks("drone")) * (1.0 + int(permanent.get("drone_power",0)) * 0.035)
			director.strike(enemy, damage, false, false)
			field.paint_link(origin,enemy.pos,&"escort")
			passive_hits += 1
			support_charge -= 1

func _cycle(id: String, tier: int, director: WaveDirector, field: ProjectileField, rng: RandomNumberGenerator) -> void:
	var spec: Dictionary = CATALOG.weapons[id]
	var behavior := str(spec.behavior)
	var drone := behavior == "independent"
	var volley := int(volleys.get(id,0))
	var origin := LoadoutStats.mount(id,aim,phase,volley)
	var reach := float(spec.range)
	var e := target
	var direction := aim
	if drone:
		e = _nearby_enemy(director, origin, reach, false)
		if e: direction = origin.direction_to(e.pos)
	elif behavior == "seek":
		e = field.acquire(origin, aim, reach, 1.65 + 0.12*stacks("targeting"), director)
	elif e != null:
		if origin.distance_squared_to(e.pos) > reach * reach or origin.direction_to(e.pos).dot(aim) <= 0:
			e = null
		else:
			direction = Vector2.from_angle(rotate_toward(barrel, origin.angle_to_point(e.pos), ASSIST_PULL))
	if behavior=="seek" and systems.lock_target():
		var mark := systems.lock_target()
		if aim.dot(mark.pos.normalized())>0.84 and origin.distance_to(mark.pos)<=reach: e=mark
	if behavior == "beam":
		e = beam_target
		direction = beam_direction
	var damage := LoadoutStats.damage(id,tier,int(calibration.get(id,0)),permanent,modules)
	if id=="beam" and evolved("solar_lance") and beam_focus>=0.68: damage *= 1.45
	if e != null and not drone: damage *= 1.18
	var crit := rng.randf() < float(spec.crit) + LoadoutStats.module_value("critical",stacks("critical"))/100.0
	if crit: damage *= 1.6 + Career.contribution("critical_power",int(permanent.get("critical_power",0)))/100.0
	if fired % 5 == 4: damage *= 1.0 + int(powers.get("overcharge",0))*0.45
	var interval := LoadoutStats.interval(id,tier,permanent,modules)
	if id == "gatling" and volley%6 == 5: interval *= 1.8
	if id == "beam" and volley%15 == 14: interval += 0.38
	volleys[id] = volley+1
	muzzle_origin = origin
	if systems.reactor_ready and not drone:
		damage *= 1.38
		systems.reactor_ready = false
		field.effect.emit(&"reactor",origin,1)
	clocks[id] = interval * (1.22 if heat > 3.8 else 1.0)
	heat = minf(5, heat + 0.36)
	fired += 1
	last_source = id
	muzzle_left = 0.085
	if behavior in ["arc","beam"]:
		if e:
			field.beam(origin,e,director,damage,crit,true,float(spec.area)+int(powers.get("chain",0))*70,behavior=="arc",id,beam_end if behavior=="beam" else e.pos,LoadoutStats.targets(tier) if behavior=="arc" else 2,evolved("thunder_vortex") and systems.in_well(e.pos))
			if id=="beam" and evolved("solar_lance") and beam_focus>=0.68:
				var behind := field.ray_target(beam_end+direction*2,direction,155,director,e)
				if behind:
					systems.proc("solar_lance")
					director.strike(behind,damage*0.7,false,false,true)
					field.paint_link(beam_end,field.ray_end(beam_end,direction,155,behind),&"lance")
		else: field.discharges += 1
	else:
		var fan := behavior=="fan"
		var pellets := (5 if fan else 1) + int(powers.get("split",0))
		if fan:
			fan_direction = direction
			fan_half_angle = (pellets-1)*0.5*SCATTER_STEP
			fan_left = 0.12
		var evolution := ""
		for key: String in evolutions:
			if CATALOG.evolutions[key].weapon==id: evolution=key
		for i: int in pellets:
			var offset := (i-(pellets-1)*0.5)*(SCATTER_STEP if fan else 0.065)
			field.launch(origin,direction.rotated(offset),spec,id,damage,crit,e,tier,powers,drone,evolution)
		var spread := 0.0
		var fraction := 0.42
		if evolution=="tri_pulse":
			spread=0.15
			fraction=0.62
		elif evolution=="vulcan_storm" and sustained>=0.75 and systems.time>=systems.ready_at.get("vulcan",0.0):
			spread=0.045
			systems.ready_at["vulcan"]=systems.time+0.7
		elif evolution=="hellstorm" and e!=null and e==systems.lock_target():
			spread=0.32
			fraction=0.60
		elif not drone and stacks("multi_shot") and systems.time>=systems.ready_at.get("multi_shot",0.0):
			spread=0.12
			systems.ready_at["multi_shot"]=systems.time+LoadoutStats.module_value("multi_shot",stacks("multi_shot"))
			systems.proc("multi_shot")
		if spread>0:
			if evolution in ["tri_pulse","vulcan_storm","hellstorm"]: systems.proc(evolution)
			for side: int in [-1,1]:
				field.launch(origin,direction.rotated(side*spread),spec,id,damage*fraction,false,e,tier,{},true)
		if int(powers.get("echo",0)) > 0 and fired % (4-int(powers.echo))==0:
			field.launch(origin,direction,spec,id,damage*0.62,false,e,tier,powers,true)
	field.effect.emit(&"fire",origin,ArsenalSpec.WEAPON_ORDER.find(id))
