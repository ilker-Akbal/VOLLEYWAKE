class_name WaveDirector
extends RefCounted

signal spawn_bolt(origin: Vector2, kind: int, speed: float, damage: float)
signal cue(key: StringName, at: Vector2, amount: int)
signal hit(enemy: OrbitEnemy, damage: float, critical: bool)
signal destroyed(enemy: OrbitEnemy)
signal melee_attack(enemy: OrbitEnemy)
signal shell_fired(origin: Vector2, mark: Vector2, damage: float)
signal support_link(start: Vector2, end: Vector2)
signal spent

const SHOOTER: EnemySpec = preload("res://resources/enemies/shooter.tres")
const BURST: EnemySpec = preload("res://resources/enemies/burst.tres")
const HEAVY: EnemySpec = preload("res://resources/enemies/heavy.tres")
const BOSS: EnemySpec = preload("res://resources/enemies/boss.tres")
const SNIPER: EnemySpec = preload("res://resources/enemies/sniper.tres")
const PRISM: EnemySpec = preload("res://resources/enemies/prism.tres")
const PULSE: EnemySpec = preload("res://resources/enemies/pulse.tres")
const ARCHITECT: EnemySpec = preload("res://resources/enemies/architect.tres")
const GRUNT: EnemySpec = preload("res://resources/enemies/grunt.tres")
const SWARM: EnemySpec = preload("res://resources/enemies/swarm.tres")
const BOMBER: EnemySpec = preload("res://resources/enemies/bomber.tres")
const ARTILLERY: EnemySpec = preload("res://resources/enemies/artillery.tres")
const SUMMONER: EnemySpec = preload("res://resources/enemies/summoner.tres")
const SUPPORT: EnemySpec = preload("res://resources/enemies/support.tres")
const FLEET: Array[EnemySpec] = [SHOOTER,BURST,HEAVY,BOSS,SNIPER,PRISM,PULSE,ARCHITECT,GRUNT,SWARM,BOMBER,ARTILLERY,SUMMONER,SUPPORT]
const LANES := 12
var enemies: Array[OrbitEnemy] = []
var pool: Array[OrbitEnemy] = []
var grid := EnemyGrid.new()
var neighbors: Array[OrbitEnemy] = []
var occupied := PackedByteArray()
var rng: RandomNumberGenerator
var limit: int
var wave := 0
var pressure := 0
var campaign_boss_scale := 1.0
var boss_spec: EnemySpec = BOSS
var style := 0
var crowd := 3
var quota := 0
var spawned := 0
var serial := 0
var delay := 0.0
var cadence := 2.8
var speed := 1.0
var deck: Array = [8,1,8,0]
var lane := 0.0
var elite_group := false
var reserved := 0.0
var frame := 0
var pending_splits: Array[Dictionary] = []
var heavy_warnings := 0
var reinforcements := true
var swarm_wave := false
var summons_in_wave := 0
var natural_melee := 0
var natural_ranged := 0
var allocations := 0

func _init(balance: GameBalance, random: RandomNumberGenerator) -> void:
	rng = random
	limit = balance.enemy_limit
	occupied.resize(limit + LANES)

func formation(roster: Array, count: int, capacity: int, difficulty: int, spacing: float, velocity: float, variant: int) -> void:
	reinforcements = true
	swarm_wave = false
	deck = roster
	quota = count
	crowd = mini(capacity, limit)
	pressure = difficulty
	cadence = spacing
	speed = velocity
	style = posmod(variant, 5)
	spawned = 0
	delay = 0
	elite_group = false
	wave = 0
	summons_in_wave = 0
	lane = rng.randf_range(-PI, PI)

func _place(enemy: OrbitEnemy) -> void:
	var pref := posmod(roundi(enemy.angle * LANES / TAU), LANES)
	var rings := ceili(float(occupied.size()) / LANES) if enemy.slot < 0 else floori(float(enemy.slot)/LANES)
	for ring: int in rings:
		for i: int in LANES:
			var offset := ceili(i / 2.0) * (1 if i % 2 else -1)
			var index := ring * LANES + posmod(pref + offset, LANES)
			if index >= occupied.size() or occupied[index]: continue
			occupied[index] = 1
			if enemy.slot >= 0: occupied[enemy.slot] = 0
			enemy.slot = index
			enemy.goal_angle = (index % LANES + 0.5 * (ring % 2)) * TAU / LANES
			return

func spawn(spec: EnemySpec, point: Vector2, elite: bool = false) -> OrbitEnemy:
	if enemies.size() >= limit: return null
	serial += 1
	var e: OrbitEnemy
	if pool.is_empty():
		e = OrbitEnemy.new()
		allocations += 1
	else: e = pool.pop_back()
	e.reset(spec, serial, point, 0.35)
	e.elite = elite
	var hull_scale := 1.0 + minf(2.2, pressure * 0.24)
	if spec.boss: hull_scale = (1.40 + minf(12.0,pressure * 1.48)) * campaign_boss_scale
	e.max_health = spec.health * hull_scale * (1.42 if elite and spec.boss else (2.05 if elite else 1.0))
	e.plated = spec==HEAVY and pressure>=2
	if e.plated: e.armor = 10.0 + pressure*4.5
	e.splitter = spec==SWARM and pressure>=3 and serial%3==0
	e.command_aura = (elite or spec==PULSE and serial%3==0) and pressure>=4
	e.adaptive = spec==PRISM and pressure>=4
	e.health = e.max_health
	e.rest = rng.randf_range(0.2,0.65)
	if spec.melee: _place(e)
	enemies.append(e)
	grid.move(e)
	return e

func champion(spec: EnemySpec, elite: bool) -> void:
	quota = 0
	wave = 3 if elite else 4
	boss_spec = spec
	var champion_ship := spawn(spec, Vector2.from_angle(lane) * 418, elite)
	if champion_ship: cue.emit(&"boss_entry", champion_ship.pos, spec.kind)

func stop_reinforcements() -> void:
	reinforcements = false
	quota = spawned
	# Even a formation with a single main slot can have a promised pair of hatches.
	if not pending_splits.is_empty(): crowd = mini(limit,maxi(crowd,2))

func completed() -> bool:
	return spawned >= quota and enemies.is_empty() and pending_splits.is_empty()

func _next_group() -> void:
	if spawned >= quota or enemies.size() >= crowd or delay > 0 or deck.is_empty(): return
	var first := FLEET[int(deck[spawned % deck.size()])]
	var space := crowd-enemies.size()-mini(2,pending_splits.size()*2)
	if space<=0: return
	var count := 1
	if pressure>=2: count = 2 + int(pressure>=5 and spawned%3==0)
	elif first==SWARM: count = 2
	if swarm_wave: count = 4 if spawned%8 < 4 else 3
	count = mini(count,mini(space,quota-spawned))
	var angle := lane + spawned*(0.55 if style in [1,3] else 2.40)
	for i: int in count:
		var spec := FLEET[int(deck[spawned%deck.size()])]
		var flank := (0.38 if swarm_wave else 0.20)*i if spec.melee==first.melee else (1.15+0.22*style)*i
		var bearing := angle+flank+rng.randf_range(-0.12,0.12)
		var e := spawn(spec,Vector2.from_angle(bearing)*(435+14*(spawned%3)))
		if e==null: break
		spawned += 1
		if spec.melee: natural_melee += 1
		else: natural_ranged += 1
	delay = cadence*(1.0+0.26*(count-1))
	if swarm_wave: delay *= 1.7 if spawned%8 < 4 else 0.65

func clear_encounter() -> void:
	for i: int in range(enemies.size()-1,-1,-1): _retire(i,enemies[i])
	pending_splits.clear()
	neighbors.clear()
	reserved = 0

func _split_pairs(dt: float) -> void:
	for index: int in range(pending_splits.size()-1,-1,-1):
		var hatch := pending_splits[index]
		hatch.left = float(hatch.left)-dt
		if hatch.left>0 or enemies.size()+2>crowd: continue
		var point: Vector2 = hatch.point
		for side: int in [-1,1]:
			var child := spawn(SWARM,point.rotated(side*0.10))
			if child:
				child.miniature = true
				child.splitter = false
				child.max_health *= 0.38
				child.health = child.max_health
		pending_splits.remove_at(index)


func _retire(index: int, e: OrbitEnemy) -> void:
	grid.erase(e)
	if e.slot >= 0: occupied[e.slot] = 0
	e.guard = null
	e.state = OrbitEnemy.State.DEAD
	enemies.remove_at(index)
	pool.append(e)

func tick(dt: float) -> void:
	frame += 1
	delay -= dt
	reserved = maxf(0,reserved-dt)
	_split_pairs(dt)
	_next_group()
	heavy_warnings = 0
	for ship: OrbitEnemy in enemies:
		if ship.state==OrbitEnemy.State.WINDUP and ship.spec.threat_cost>=3: heavy_warnings += 1
	for i: int in range(enemies.size()-1,-1,-1):
		var e := enemies[i]
		if e.health <= 0:
			_retire(i,e)
			continue
		e.split_warning = maxf(0,e.split_warning-dt)
		if e.command_aura and (frame+e.id)%24==0:
			grid.around(e.pos,108,neighbors)
			for ally: OrbitEnemy in neighbors:
				if ally!=e and ally.health>0 and e.pos.distance_squared_to(ally.pos)<=108*108:
					ally.buff = maxf(ally.buff,0.55)
		e.marked = maxf(0,e.marked-dt)
		e.adaptation = maxf(0,e.adaptation-dt)
		e.fracture_left = maxf(0,e.fracture_left-dt)
		if e.fracture_left<=0: e.fracture=0
		e.flash = maxf(0,e.flash-dt)
		e.weak_left = maxf(0,e.weak_left-dt)
		e.slow_left = maxf(0,e.slow_left-dt)
		e.shove_cooldown = maxf(0,e.shove_cooldown-dt)
		e.buff = maxf(0,e.buff-dt)
		var step := dt * (0.48 if e.slow_left>0 else 1.0) * (1.13 if e.buff>0 else 1.0)
		match e.state:
			OrbitEnemy.State.SPAWN:
				e.entry -= dt
				if e.entry <= 0: e.state = OrbitEnemy.State.APPROACH
			OrbitEnemy.State.STUNNED:
				e.stagger -= dt
				if e.stagger <= 0: e.state = OrbitEnemy.State.APPROACH
			OrbitEnemy.State.WINDUP:
				e.warning -= step
				if e.warning <= 0: _attack(e)
			OrbitEnemy.State.ATTACK:
				e.attack_left -= dt
				if e.attack_left <= 0: e.state = OrbitEnemy.State.RECOVERY
			_:
				_move_or_prepare(e,step)
		grid.move(e)

func _separate(e: OrbitEnemy) -> void:
	grid.around(e.pos,52,neighbors)
	var turn := 0.0
	for other: OrbitEnemy in neighbors:
		if other == e or e.pos.distance_squared_to(other.pos)>46*46: continue
		var gap := angle_difference(other.angle,e.angle)
		turn += signf(gap) if absf(gap)>0.001 else (1 if e.id>other.id else -1)
	e.separation = clampf(turn,-1,1)*0.5

func _move_or_prepare(e: OrbitEnemy, dt: float) -> void:
	var melee := e.melee()
	if e.slot>=LANES and (frame+e.id)%24==0: _place(e)
	var ring := maxi(0, floori(float(e.slot)/LANES))
	var reach := (110.0 if e.spec.boss else e.spec.reach) if melee else e.spec.reach
	var destination := reach + ring*60.0 if melee else reach
	var queued := melee and ring>0
	var moving := absf(e.radius-destination)>1.0
	var rage := 1.65 if e.spec==PULSE and e.health<e.max_health*0.55 else 1.0
	if (frame+e.id)%10==0: _separate(e)
	if moving:
		e.radius = move_toward(e.radius,destination,dt*e.spec.advance*speed*rage)
	var angle_step := dt*(0.95 if melee else 0.45)
	if e.slot>=0 or e.state==OrbitEnemy.State.REPOSITION:
		e.angle = rotate_toward(e.angle,e.goal_angle,angle_step)
	if moving or not melee: e.angle += dt*e.separation
	e.pos = Vector2.from_angle(e.angle)*e.radius
	e.rest = maxf(0,e.rest-dt*rage)
	if e.state == OrbitEnemy.State.REPOSITION and absf(angle_difference(e.angle,e.goal_angle))>0.04: return
	if moving or queued:
		e.state = OrbitEnemy.State.APPROACH
		return
	e.state = OrbitEnemy.State.RECOVERY
	if e.rest>0 or reserved>0: return
	if e.spec.threat_cost>=3:
		if heavy_warnings>=2: return
		heavy_warnings += 1
	e.swing_melee = melee
	e.warning_length = maxf(0.57,e.spec.warning-e.phase*0.055)
	e.warning = e.warning_length
	e.port = 0.20 if (e.spec==ARCHITECT or e.elite) and e.attacks%2 else 0.0
	e.pattern_kind = (style+e.phase+e.attacks)%4 if e.spec.boss else e.spec.energy
	e.ground_mark = Vector2.from_angle(e.angle+0.45*(e.attacks%3-1))*(26 if e.attacks%3!=2 else 100)
	e.state = OrbitEnemy.State.WINDUP
	reserved = 0.12 if melee else minf(0.65,e.warning*0.47)
	cue.emit(&"warning",e.pos,e.spec.kind)

func knock_back(e: OrbitEnemy) -> void:
	if e.health<=0 or e.shove_cooldown>0: return
	e.shove_cooldown = 2.6
	e.stagger = 0.3 if not e.spec.boss else 0.12
	e.radius += 36 if not e.spec.boss else 12
	e.pos = Vector2.from_angle(e.angle)*e.radius
	e.warning = 0
	e.rest = maxf(e.rest,0.75)
	e.state = OrbitEnemy.State.STUNNED
	grid.move(e)

func _support(e: OrbitEnemy) -> void:
	grid.around(e.pos,e.spec.support_radius,neighbors)
	var ally: OrbitEnemy
	var lowest := INF
	for other: OrbitEnemy in neighbors:
		if other==e or other.health<=0 or other.spec.boss or other.pos.distance_squared_to(e.pos)>e.spec.support_radius*e.spec.support_radius: continue
		var ratio := other.health/other.max_health + (0.5 if other.buff>0 else 0.0)
		if ratio<lowest:
			ally = other
			lowest = ratio
	if ally:
		var transfer := minf(e.heal_budget,minf(5.0,ally.max_health-ally.health))
		ally.health += transfer
		e.heal_budget -= transfer
		support_link.emit(e.pos,ally.pos)
		ally.buff = 3.4
		cue.emit(&"support",ally.pos,1)
	else: spawn_bolt.emit(e.pos,2,235*speed,e.spec.impact_damage)

func _attack(e: OrbitEnemy) -> void:
	e.warning = 0.0
	e.state = OrbitEnemy.State.ATTACK
	e.attack_left = 0.23
	e.rest = maxf(0.95,e.spec.cooldown/(1.0+0.055*pressure+0.10*e.phase))
	e.weak_left = 1.65 if e.spec.boss else 0.95
	if e.swing_melee:
		melee_attack.emit(e)
		if e.spec == BOMBER and not e.elite:
			cue.emit(&"blast",e.pos,88)
			e.health = 0
			e.state = OrbitEnemy.State.DEAD
			spent.emit()
	elif e.spec==SUPPORT:
		_support(e)
	elif reinforcements and e.spec==SUMMONER and e.summons<e.spec.summon_limit and summons_in_wave<5 and enemies.size()<mini(crowd,limit):
		var minion := spawn(SWARM,Vector2.from_angle(e.angle + 0.2*(1 if e.attacks%2 else -1))*(e.radius+38))
		if minion:
			e.summons += 1
			summons_in_wave += 1
			cue.emit(&"summon",minion.pos,1)
	elif e.spec==ARTILLERY or (e.spec==ARCHITECT and e.phase==2):
		shell_fired.emit(e.pos,e.ground_mark,e.spec.impact_damage)
	else:
		var count := (2+int(e.phase==2) if style in [1,2] or e.spec==ARCHITECT else 1+int(e.phase>0)) if e.spec.boss else (2 if e.elite else 1)
		for i: int in count:
			var bearing := e.angle+e.port+(i-(count-1)*0.5)*(0.32 if style==2 else 0.14)
			spawn_bolt.emit(Vector2.from_angle(bearing)*e.radius,e.pattern_kind,(245+16*e.pattern_kind+(100 if e.spec==SNIPER else 0))*speed,e.spec.impact_damage)
	e.attacks += 1
	if not e.spec.melee and not e.spec.boss and e.attacks%2==0:
		e.goal_angle = e.angle+(0.42 if e.id%2 else -0.42)
		e.state = OrbitEnemy.State.REPOSITION

func strike(e: OrbitEnemy, raw: float, critical: bool, focused: bool, piercing: bool = false, family: String = "") -> float:
	if e == null or e.health <= 0: return 0.0
	var multiplier := 1.0
	if e.spec == HEAVY and not piercing: multiplier = 0.72
	if e.spec == PRISM or e.spec.boss:
		multiplier = (1.55 if focused else 1.15) if e.weak_left > 0 else (0.8 if piercing or focused else 0.58)
	if e.spec.boss and e.guarded(): multiplier *= 0.12
	if e.fracture>0: multiplier *= 1.0+(0.10 if e.spec.boss else 0.16)*e.fracture
	if e.spec.boss and campaign_boss_scale>1 and e.weak_left<=0 and family=="plasma": multiplier *= 0.86
	if e.adaptive and family!="" and family==e.adapted_weapon and e.adaptation>0: multiplier *= 0.82
	if e.armor>0:
		e.armor = maxf(0.0,e.armor-raw*(1.5 if piercing or e.fracture else 0.55))
		if e.armor>0: multiplier *= 0.83 if piercing else 0.65
		else: cue.emit(&"armor_break",e.pos,1)
	var damage := raw * multiplier
	if e.spec.boss:
		# The next phase requires its telegraphed exposure. Escorts can be targeted during the wind-up.
		var boundary := [0.66,0.32,0.0]
		var floor_hp := e.max_health*float(boundary[e.phase])
		if e.guarded():
			damage=minf(damage,maxf(0,e.health-floor_hp-0.1))
		elif e.phase<2:
			damage=minf(damage,maxf(0,e.health-floor_hp+0.1))
	if damage<=0.0001: return 0.0
	e.health = maxf(0, e.health - damage)
	if e.splitter and e.health <= e.max_health*0.60:
		e.splitter = false
		e.split_warning = 0.65
		if pending_splits.size()<3:
			pending_splits.append({"point":e.pos,"left":e.split_warning})
			cue.emit(&"split_warning",e.pos,2)
	e.flash = 0.12
	hit.emit(e, damage, critical)
	if e.health <= 0:
		e.state = OrbitEnemy.State.DEAD
		destroyed.emit(e)
	elif e.spec.boss:
		var phase := int(e.health < e.max_health * 0.66) + int(e.health < e.max_health * 0.32)
		if phase > e.phase:
			e.phase = phase
			e.weak_left = 0.0
			e.rest = 0.65
			e.warning = 0.0
			var type := PRISM if e.spec==ARCHITECT else (BURST if style%2==0 else SNIPER)
			e.guard = spawn(type,Vector2.from_angle(e.angle+1.88*(1 if phase==1 else -1))*333)
			if e.guard != null:
				e.guard_id = e.guard.id
				e.guard.rest = 0.4
			e.state = OrbitEnemy.State.APPROACH
			e.angle += (0.5 if e.spec == BOSS else -0.75)
			cue.emit(&"boss_phase", e.pos, phase + 1)
	return damage
