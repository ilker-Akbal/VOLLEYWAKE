class_name CombatSystems
extends RefCounted

# Only first, player-directed projectile/beam contacts call contact().
# Area, chain, fragments, drones and support damage bypass it.
const CATALOG: ArsenalSpec = preload("res://resources/balance/arsenal.tres")
const LIMIT := 12
class Area:
	var kind: String
	var pos: Vector2
	var left: float
	var radius: float
	var power: float
	var age := 0.0
	var cadence := 0.0

var areas: Array[Area] = []
var nearby: Array[OrbitEnemy] = []
var charges: Dictionary[String,int] = {}
var ready_at: Dictionary[String,float] = {}
var activations: Dictionary[String,int] = {}
var time := 0.0
var repair := 0
var consecutive := 0
var last_victim := -1
var marked: OrbitEnemy
var marked_id := -1
var squad_left := 0.0
var sorties := 0
var reactor_ready := false

func proc(id: String) -> void:
	activations[id] = activations.get(id,0) + 1

func charge(id: String, rank: int) -> bool:
	if rank <= 0 or time < ready_at.get(id,0.0): return false
	var spec: Dictionary = CATALOG.modules[id]
	var goal := LoadoutStats.goal(id,rank)
	charges[id] = charges.get(id,0) + 1
	if charges[id] < goal: return false
	charges[id] = 0
	ready_at[id] = time + (LoadoutStats.module_value(id,rank) if id == "critical_reactor" else float(spec.get("cooldown",0.0)))
	proc(id)
	return true

func area(kind: String, at: Vector2, radius: float, life: float, power: float, cap: int) -> void:
	var same := 0
	var oldest: Area
	for patch: Area in areas:
		if patch.kind == kind:
			same += 1
			if oldest == null: oldest = patch
	if same >= cap: areas.erase(oldest)
	if areas.size() >= LIMIT: return
	var patch := Area.new()
	patch.kind = kind
	patch.pos = at
	patch.radius = radius
	patch.left = life
	patch.power = power
	areas.append(patch)

func contact(station: StationController, e: OrbitEnemy, weapon: String, critical: bool, director: WaveDirector, field: ProjectileField) -> void:
	if e.health <= 0: return
	consecutive = consecutive + 1 if last_victim == e.id else 1
	last_victim = e.id
	if station.stacks("armor_breaker") and consecutive % 3 == 0:
		var fresh := e.fracture == 0
		e.fracture = mini(2,e.fracture + 1)
		e.fracture_left = LoadoutStats.module_value("armor_breaker",station.stacks("armor_breaker"))
		if fresh: field.effect.emit(&"armor_break",e.pos,1)
		proc("armor_breaker")
	if station.stacks("targeting") and station.firing and station.aim.dot(e.pos.normalized()) >= cos(StationController.ASSIST_ANGLE):
		marked = e
		marked_id = e.id
		e.marked = LoadoutStats.module_value("targeting",station.stacks("targeting"))
		proc("targeting")
	if e.adaptive and e.adaptation <= 0.0:
		e.adapted_weapon = weapon
		e.adaptation = 1.5
	if charge("gravity_well",station.stacks("gravity_well")):
		var spec: Dictionary = CATALOG.modules.gravity_well
		area("gravity",e.pos,float(spec.radius),float(spec.seconds),26.0,1)
	if charge("minefield",station.stacks("minefield")):
		var spec: Dictionary = CATALOG.modules.minefield
		area("mine",e.pos.normalized()*175,float(spec.radius),float(spec.seconds),13.0+2*station.stacks("minefield"),int(spec.cap))
	if charge("emp",station.stacks("emp")):
		director.grid.around(e.pos,120,nearby)
		for other: OrbitEnemy in nearby:
			if other.pos.distance_squared_to(e.pos) <= 14400 and other.state==OrbitEnemy.State.WINDUP:
				if other.spec.boss:
					other.warning = minf(other.warning_length,other.warning+0.18)
				else:
					stun(other,0.35 if other.spec==WaveDirector.HEAVY or other.elite else 1.1)
		field.effect.emit(&"emp_wave",e.pos,120)
	if charge("interceptors",station.stacks("interceptors")):
		squad_left = 2.4
		sorties = 3 if station.evolved("armada") else 2
		if station.evolved("armada"): proc("armada")
	if charge("nanobots",station.stacks("nanobots")):
		repair += 2 + station.stacks("nanobots")
	if critical and station.stacks("critical_reactor") and not reactor_ready and time >= ready_at.get("crit_input",0.0):
		ready_at["crit_input"] = time + LoadoutStats.module_value("critical_reactor",station.stacks("critical_reactor"))
		if charge("critical_reactor",station.stacks("critical_reactor")): reactor_ready = true
	if weapon=="frost" and station.evolved("absolute_zero"):
		area("cold",e.pos,76,1.25,0,2)
		e.chilled += 1
		if e.chilled >= 3 and not e.elite and not e.spec.boss:
			stun(e,0.65)
			proc("absolute_zero")
			e.chilled = 0

func stun(e: OrbitEnemy, duration: float) -> void:
	e.warning = 0
	e.state = OrbitEnemy.State.STUNNED
	e.stagger = maxf(e.stagger,duration)
	e.rest = maxf(e.rest,0.6)

func lock_target() -> OrbitEnemy:
	if marked != null and marked.id==marked_id and marked.health>0 and marked.marked>0: return marked
	return null

func in_well(point: Vector2) -> bool:
	for patch: Area in areas:
		if patch.kind=="gravity" and point.distance_squared_to(patch.pos)<=patch.radius**2: return true
	return false

func tick(dt: float, station: StationController, director: WaveDirector, field: ProjectileField) -> void:
	time += dt
	for i: int in range(areas.size()-1,-1,-1):
		var patch := areas[i]
		patch.left -= dt
		patch.age += dt
		patch.cadence -= dt
		if patch.left<=0:
			if patch.kind=="cluster": blast(patch,director,field)
			areas.remove_at(i)
			continue
		if patch.kind=="cluster" or patch.cadence>0: continue
		patch.cadence = 0.12
		director.grid.around(patch.pos,patch.radius,nearby)
		for e: OrbitEnemy in nearby:
			if e.health<=0 or e.pos.distance_squared_to(patch.pos)>patch.radius**2: continue
			match patch.kind:
				"gravity":
					var strength := 0.14 if e.spec.boss else (0.38 if e.elite or e.spec==WaveDirector.HEAVY else 1.0)
					e.pos = e.pos.move_toward(patch.pos,patch.power*0.12*strength)
					e.radius = e.pos.length()
					e.angle = e.pos.angle()
					director.grid.move(e)
				"cold": e.slow_left = maxf(e.slow_left,0.4)
				"mine":
					blast(patch,director,field)
					areas.remove_at(i)
					break
	squad_left = maxf(0,squad_left-dt)
	if squad_left>0 and sorties>0 and time>=ready_at.get("intercept_pass",0.0):
		var nearest := -1
		var distance := 310.0**2
		for i: int in field.hostile.size():
			var bolt := field.hostile[i]
			if bolt.behavior!="shell" and bolt.pos.length_squared()<distance:
				distance = bolt.pos.length_squared()
				nearest = i
		if nearest>=0:
			var bolt := field.hostile[nearest]
			field.paint_link(Vector2.from_angle(station.phase)*108,bolt.pos,&"escort")
			field.pool.append(bolt)
			field.hostile.remove_at(nearest)
			field.intercepts += 1
		else:
			var victim := lock_target()
			if victim==null: victim = station.target
			if victim==null or victim.health<=0: return
			field.paint_link(Vector2.from_angle(station.phase)*108,victim.pos,&"escort")
			director.strike(victim,8.0 if station.evolved("armada") else 4.0,false,false)
		ready_at["intercept_pass"] = time+0.36
		sorties -= 1

func blast(patch: Area, director: WaveDirector, field: ProjectileField) -> void:
	var victims: Array[OrbitEnemy] = []
	director.grid.around(patch.pos,patch.radius,victims)
	for victim: OrbitEnemy in victims:
		if victim.health>0 and victim.pos.distance_squared_to(patch.pos)<=patch.radius**2:
			director.strike(victim,patch.power,false,false)
	field.effect.emit(&"blast",patch.pos,roundi(patch.radius))

func reset_encounter() -> void:
	areas.clear()
	marked = null
	last_victim = -1
	consecutive = 0
	squad_left = 0
	sorties = 0
	reactor_ready = false
	charges.clear()
	ready_at.clear()
	repair = 0
