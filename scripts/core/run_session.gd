class_name RunSession
extends RefCounted

enum State { MENU, PLAYING, PAUSED, CHOOSING, WON, LOST, RESUMING }
signal state_changed
signal feedback(key: StringName, at: Vector2, amount: int)
signal segment_started(tutorial: bool)
signal trained
signal arc_link(from: Vector2, to: Vector2)
signal power_picked(key: StringName, rank: int)

var base_balance: GameBalance
var balance: GameBalance
var mode: GameModeSpec = Career.MODE
var equipment: EquipmentSpec = MetaCatalog.EQUIPMENT.sentinel
var selected_looks: Dictionary = MetaCatalog.DEFAULTS.duplicate()
var permanent: Dictionary = {}
var weapons: Array = ["pulse"]
var modules: Array = []
var tuning: Dictionary = {}
var course := Career.encounter(1)
var station: StationController
var director: WaveDirector
var field: ProjectileField
var rng := RandomNumberGenerator.new()
var state := State.MENU
var before_pause := State.MENU
var choices: Array[String] = []
var boss_kinds: Array[String] = []
var run_id := ""
var seed_value := 0
var sector := 1
var elapsed := 0.0
var sector_started := 0.0
var health := 100
var score := 0
var kills := 0
var elite_count := 0
var boss_count := 0
var criticals := 0
var reactions := 0
var focused_hits := 0
var spent_bombers := 0
var armored_kills := 0
var damage_taken := 0
var xp := 0
var level := 0
var combo := 0
var peak_combo := 0
var combo_left := 0.0
var settle := 0.0
var reward: Dictionary = {}
var end_reason: StringName
var tutorial_active := false
var pointer := OrbitInput.new()
var aimed := false
var dragged := false
var released := false
var tutorial_reported := false
var press_angle := 0.0
var fire_marks := 0
var last_mark := -10.0
var champion_stage := false
var resume_left := 0.0
var strip_x := 0.0
var using_strip := false
var clearing := false
var cleanup_end := 0.0

func _init(rules: GameBalance) -> void:
	base_balance = rules
	balance = rules

func start(run_seed: int, tutorial: bool) -> void:
	balance = base_balance.duplicate()
	balance.health += roundi(Career.contribution("core_health",int(permanent.get("core_health",0))))
	for id: String in modules: balance.health += 2*int(tuning.get(id,0))
	balance.duration = course.deadline if mode.family == &"campaign" else mode.duration
	health = balance.health
	run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	seed_value = run_seed
	rng.seed = run_seed
	station = StationController.new(permanent,weapons,modules,tuning,equipment)
	director = WaveDirector.new(balance,rng)
	field = ProjectileField.new(balance)
	field.station_systems = station.systems
	field.primary_contact.connect(_primary_contact)
	director.spawn_bolt.connect(field.incoming)
	director.shell_fired.connect(field.incoming_shell)
	director.melee_attack.connect(_melee_attack)
	director.support_link.connect(_arc)
	director.spent.connect(_bomber_spent)
	director.cue.connect(_feedback)
	director.hit.connect(_hit)
	director.destroyed.connect(_destroyed)
	field.breach.connect(_damage)
	field.effect.connect(_feedback)
	field.link.connect(_arc)
	sector = 1
	sector_started = 0
	elapsed = 0
	score = 0
	kills = 0
	boss_count = 0
	elite_count = 0
	criticals = 0
	reactions = 0
	focused_hits = 0
	spent_bombers = 0
	armored_kills = 0
	damage_taken = 0
	xp = 0
	level = 0
	combo = 0
	peak_combo = 0
	combo_left = 0
	settle = 0
	resume_left = 0
	clearing = false
	cleanup_end = 0
	tutorial_active = tutorial
	aimed = false
	dragged = false
	released = false
	tutorial_reported = false
	fire_marks = 0
	last_mark = -10.0
	champion_stage = false
	choices.clear()
	boss_kinds.clear()
	reward = {}
	end_reason = &""
	_formation()
	_change(State.PLAYING)
	segment_started.emit(false)
	if mode.family == &"boss_rush": _offer()

func stage_number() -> int:
	return sector

func clock_value() -> float:
	if clearing: return maxf(0,cleanup_end-elapsed)
	return elapsed if mode.family in [&"endless",&"boss_rush"] else maxf(0,balance.duration-elapsed)

func active() -> bool:
	return state == State.PLAYING

func _change(next: State) -> void:
	state = next
	cancel_fire()
	state_changed.emit()

func cancel_fire() -> void:
	using_strip = false
	pointer.reset()
	if station: station.input(OrbitInput.Action.CANCEL, Vector2.ZERO)

func read_pointer(event: InputEvent, local: Vector2, can_begin: bool = true) -> bool:
	if not active(): return false
	var owned := pointer.owner != OrbitInput.FREE
	if not owned and (not can_begin or local.length_squared() <= StationController.DEAD_ZONE ** 2):
		return false
	var action := pointer.read(event)
	if action == OrbitInput.Action.NONE: return owned
	handle(action, local)
	return true

func strip_pointer(event: InputEvent, bounds: Rect2, sensitivity: int, left_hand: bool) -> bool:
	if not active() or bounds.size.x <= 0: return false
	var pos := OrbitInput.point(event)
	if pointer.owner == OrbitInput.FREE and not bounds.has_point(pos): return false
	var action := pointer.read(event)
	if action == OrbitInput.Action.NONE: return false
	if action == OrbitInput.Action.MOVE and not bounds.has_point(pos):
		cancel_fire()
		return true
	var heading := station.aim
	if action == OrbitInput.Action.MOVE:
		var gain: float = [0.82, 1.2, 1.7][clampi(sensitivity, 0, 2)]
		heading = heading.rotated((pos.x-strip_x)/bounds.size.x * TAU * gain * (-1 if left_hand else 1))
	strip_x = pos.x
	handle(action, heading * 440.0)
	return true

func handle(action: OrbitInput.Action, point: Vector2) -> void:
	if not active(): return
	if action == OrbitInput.Action.HOLD: press_angle = point.angle()
	if action == OrbitInput.Action.MOVE and station.holding and point.length_squared() > StationController.DEAD_ZONE ** 2:
		dragged = dragged or absf(angle_difference(press_angle, point.angle())) > 0.12
	if action == OrbitInput.Action.RELEASE and station.holding:
		released = true
	station.input(action, point)
	aimed = aimed or station.firing
	_check_training()

func _check_training() -> void:
	if tutorial_active and not tutorial_reported and dragged and released and level > 0 and field.impacts > 0:
		tutorial_reported = true
		trained.emit()

func pause() -> void:
	if active() or state in [State.CHOOSING, State.RESUMING]:
		if state != State.RESUMING: before_pause = state
		resume_left = 0.0
		_change(State.PAUSED)

func resume() -> void:
	if state == State.PAUSED:
		if before_pause == State.CHOOSING:
			_change(State.CHOOSING)
		else:
			resume_left = 3.0
			_change(State.RESUMING)

func end_early() -> void:
	if state == State.PAUSED: _finish(false,&"abandoned")

func return_to_menu() -> void:
	_change(State.MENU)

func threshold() -> int:
	return 3 + level * 5 + level * level * 2

func _offer() -> void:
	var preferred := ""
	if tutorial_active and level == 0: preferred = "gatling"
	elif mode.family == &"campaign" and level == 0:
		preferred = str(StationController.CATALOG.weapons.keys()[course.draft_power])
	choices = station.draft(rng,preferred)
	if not choices.is_empty(): _change(State.CHOOSING)

func select(index: int) -> void:
	if state != State.CHOOSING or index < 0 or index >= choices.size(): return
	var key := choices[index]
	station.install(key)
	level += 1
	power_picked.emit(key,station.rank(key))
	_check_training()
	choices.clear()
	settle = 0.32
	_change(State.PLAYING)
	_feedback(&"upgrade",Vector2.ZERO,level)

func _formation() -> void:
	champion_stage = false
	sector_started = elapsed
	if mode.family == &"campaign":
		director.campaign_boss_scale = 1.0 + maxf(0.0, course.pressure-2.0)*0.36
		var roster: Array = course.roster.duplicate()
		if course.objective == "mixed": roster.append(5 if course.number > 30 else 1)
		if sector % 2 == 0: roster.reverse()
		var spacing := course.spacing
		if course.objective=="survive" and course.pressure>=3:
			spacing *= 1.32
		director.formation(roster,course.quota,course.crowd,course.pressure,spacing,course.speed,int(course.world.style)+sector+course.slot%3)
		director.swarm_wave = course.number >= 16 and course.objective in ["waves","mixed"] and sector%2 == 0
		if director.swarm_wave:
			director.quota += 2
			director.cadence *= 0.90
		if course.objective=="survive" or (course.objective=="hits" and sector>=course.groups): director.quota = 1000000
		if course.objective in ["elite","boss","final"] and sector == course.groups+1:
			champion_stage = true
			director.style = course.boss_style
			var is_elite := course.objective == "elite"
			var spec := WaveDirector.FLEET[int(course.roster[(course.world_index+sector)%course.roster.size()])] if is_elite else (WaveDirector.ARCHITECT if (course.world_index+course.slot+1)%3==0 else WaveDirector.BOSS)
			director.champion(spec,is_elite)
			if course.objective=="final": director.spawn(WaveDirector.PRISM,Vector2.from_angle(director.lane+0.9)*405)
	elif mode.family == &"boss_rush":
		var difficulty := mini(14,2+floori(sector/2.0))
		director.formation([],0,1,difficulty,3.0,1.0+0.012*difficulty,0 if sector<=2 else (sector-2)%5)
		director.champion(WaveDirector.ARCHITECT if sector%2==0 else WaveDirector.BOSS,sector%5==0)
		if sector%3==0: director.spawn(WaveDirector.PULSE,Vector2.from_angle(director.lane+0.7)*401,true)
		elif sector>=4 and sector%2==0: director.spawn(WaveDirector.SUPPORT if sector%4==0 else WaveDirector.SNIPER,Vector2.from_angle(director.lane-1.25)*412)
	elif mode.family == &"endless":
		var band := mini(13,1+floori(sector/3.0))
		var deck: Array = Career.RULES.worlds[(sector-1)%Career.RULES.worlds.size()].deck
		director.formation(deck,8+mini(5,band),mini(24,4+band),band,maxf(1.4,2.7-band*0.09),1+band*0.012,sector%5)
		if sector%5==0: director.champion(WaveDirector.BOSS if sector%10==5 else WaveDirector.ARCHITECT,false)
		elif sector%3==0: director.champion(WaveDirector.HEAVY,true)
	else:
		var deck: Array = [8,1,9,0,2,8,10,4]
		match mode.id:
			&"heavy_rain": deck = [2,2,0]
			&"prism_storm": deck = [5,1,5]
			&"chain_master": deck = [1,1,0]
		director.formation(deck,8,3,1,2.4,1.0,3 if mode.id==&"chain_master" else sector%5)
		if mode.id == &"architect_protocol" or (mode.id == &"classic" and sector==4):
			director.champion(WaveDirector.ARCHITECT if mode.id==&"architect_protocol" else WaveDirector.BOSS,false)
		if mode.id == &"chain_master" and sector==1:
			station.install("tesla")
			director.spawn(WaveDirector.BURST,Vector2(-92,-370))
			director.spawn(WaveDirector.BURST,Vector2(22,-374))
		if mode.id == &"fusion_lab" and sector==1: station.install("railgun")

func objective_progress() -> int:
	if mode.family == &"campaign":
		match course.objective:
			"survive": return floori(elapsed)
			"hits": return field.impacts
			"elite": return elite_count
			"boss","final": return boss_count
			"waves": return sector-1
			_: return course.target if director.completed() and sector >= course.groups else mini(course.target-1,kills+spent_bombers)
	match mode.id:
		&"heavy_rain": return armored_kills
		&"small_pocket": return kills
		&"precision_trial": return focused_hits
		&"prism_storm": return kills
		&"chain_master": return reactions
		&"last_stand": return floori(elapsed)
		&"fusion_lab": return field.impacts
		_: return boss_count

func mastered() -> bool:
	return state == State.WON and mode.family == &"challenges" and (elapsed <= mode.mastery_seconds if mode.mastery_seconds > 0 else damage_taken == 0)

func tick(dt: float) -> void:
	if state == State.RESUMING:
		resume_left = maxf(0, resume_left - dt)
		if resume_left <= 0.00001: _change(State.PLAYING)
		return
	if not active(): return
	if settle > 0:
		settle -= dt
		return
	elapsed += dt
	combo_left -= dt
	if combo_left <= 0: combo = 0
	var previous_hits := field.impacts
	director.tick(dt)
	if not active(): return
	station.tick(dt,director,field,rng)
	if station.repair_due:
		health = mini(balance.health,health+station.repair_due)
		station.repair_due = 0
	field.step(dt,station,director)
	if field.impacts > previous_hits and elapsed - last_mark >= 1.5:
		fire_marks += 1
		last_mark = elapsed
	if not active(): return
	var finite := mode.family not in [&"endless",&"boss_rush"]
	var reached := false
	if mode.family == &"campaign":
		if not clearing and course.objective == "waves" and director.completed() and sector == course.groups:
			sector += 1
		reached = objective_progress() >= course.target and (course.objective != "hits" or sector >= course.groups) and (course.objective != "survive" or fire_marks >= course.survival_volleys())
	elif finite:
		reached = objective_progress() >= mode.target
	if finite and not clearing and field.impacts > 0 and reached:
		clearing = true
		director.stop_reinforcements()
		cleanup_end = maxf(balance.duration,elapsed + 18.0 + 2.5*(director.enemies.size()+2*director.pending_splits.size()))
	if clearing:
		if director.completed():
			_finish(true,&"objective")
			return
		if elapsed >= cleanup_end: _finish(false,&"timeout")
		if active() and xp >= threshold(): _offer()
		return
	if finite and elapsed >= balance.duration:
		_finish(false,&"timeout")
		return
	var rush_clear := mode.family == &"boss_rush" and boss_count >= sector
	if rush_clear: director.stop_reinforcements()
	if director.completed() and (mode.family != &"boss_rush" or rush_clear):
		if rush_clear:
			field.clear_encounter()
			station.systems.reset_encounter()
			station.end_channel()
			station.target = null
		sector += 1
		_formation()
		_feedback(&"wave",Vector2.ZERO,sector)
		if mode.family in [&"boss_rush",&"endless"]:
			health = mini(balance.health,health + (6 if mode.family==&"boss_rush" else 4))
			if mode.family==&"boss_rush": _offer()
	if active() and field.impacts > 0 and xp >= threshold(): _offer()

func _finish(won: bool, why: StringName) -> void:
	if not active() and state != State.PAUSED: return
	end_reason = why
	if won: _feedback(&"level_clear",Vector2.ZERO,sector)
	_change(State.WON if won else State.LOST)

func _bomber_spent() -> void:
	spent_bombers += 1

func _melee_attack(enemy: OrbitEnemy) -> void:
	if not active(): return
	_feedback(&"melee_strike",enemy.pos,enemy.spec.kind)
	if station.shield_contact(enemy.pos):
		_feedback(&"shield_contact",Vector2.from_angle(enemy.angle)*146,1)
		director.knock_back(enemy)
	else:
		_damage(enemy.spec.impact_damage*(0.55 if enemy.miniature else (1.35 if enemy.elite else 1.0)))

func _damage(raw: float) -> void:
	if not active(): return
	var loss := station.receive(raw)
	if loss == 0:
		_feedback(&"shield_contact",Vector2.ZERO,1)
		return
	damage_taken += mini(health,loss)
	health = maxi(0,health-loss)
	_feedback(&"hurt",Vector2.ZERO,loss)
	if health == 0: _finish(false,&"breach")

func _primary_contact(enemy: OrbitEnemy, weapon: String, crit: bool) -> void:
	station.systems.contact(station,enemy,weapon,crit,director,field)

func _hit(e: OrbitEnemy, damage: float, crit: bool) -> void:
	if not active(): return
	if station.firing and station.target == e:
		focused_hits += 1
		if e.spec.boss and e.weak_left>0 and elapsed>=station.systems.ready_at.get("weak_feedback",0.0):
			station.systems.ready_at["weak_feedback"] = elapsed+0.38
			_feedback(&"weak_contact",e.pos,roundi(damage))
	if crit: criticals += 1
	_feedback(&"critical_hit" if crit else &"hit", e.pos, roundi(damage))

func _destroyed(e: OrbitEnemy) -> void:
	if not active(): return
	kills += 1
	combo += 1
	peak_combo = maxi(peak_combo,combo)
	combo_left = 5
	elite_count += int(e.elite)
	armored_kills += int(e.spec == WaveDirector.HEAVY)
	xp += 4 if e.elite or e.spec.boss else maxi(1,e.spec.xp)
	score += e.spec.points * mini(4,1+floori(combo/5.0))
	_feedback(&"destroy",e.pos,e.spec.kind)
	if e.spec.boss:
		boss_count += 1
		var id := "architect" if e.spec == WaveDirector.ARCHITECT else "warden"
		if not id in boss_kinds: boss_kinds.append(id)
		_feedback(&"victory",e.pos,boss_count)

func _arc(a: Vector2,b: Vector2) -> void:
	arc_link.emit(a,b)

func _feedback(key: StringName, at: Vector2, amount: int) -> void:
	if key == &"reaction": reactions += 1
	feedback.emit(key,at,amount)
