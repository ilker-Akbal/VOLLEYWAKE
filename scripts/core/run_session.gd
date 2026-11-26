class_name RunSession
extends RefCounted

enum State { MENU, TRAINING, PLAYING, PAUSED, CHOOSING, WON, LOST }
signal state_changed
signal feedback(key: StringName, at: Vector2, amount: int)
signal segment_started(tutorial: bool)
signal trained
signal arc_link(from: Vector2, to: Vector2)
signal power_picked(key: StringName, rank: int)
var perfect_catches := 0
var perfect_returns := 0
var reactions := 0
var missed_returns := 0
var end_reason: StringName = &""
var nova_left := 0.0
var boss_defeated := false
var first_warden := false

var base_balance: GameBalance
var equipment: EquipmentSpec = MetaCatalog.EQUIPMENT["sentinel"]
var mode: GameModeSpec = MetaCatalog.MODES["classic"]
var run_id := ""
var sector := 1
var sector_started := 0.0
var boss_kinds: Array[String] = []
var boss_count := 0
var return_hits := 0
var fused_hits := 0
var heavy_catches := 0
var prism_catches := 0
var filled := false
var damage_taken := 0
var reward: Dictionary = {}
var selected_looks: Dictionary = MetaCatalog.DEFAULTS.duplicate()
var balance: GameBalance
var shield: ShieldController
var field: ProjectileField
var director: WaveDirector
var loadout: Loadout
var rng := RandomNumberGenerator.new()
var state: State = State.MENU
var before_pause: State = State.MENU
var health: int
var score: int
var caught_count: int
var kills: int
var combo: int
var peak_combo: int
var combo_left: float
var xp: int
var level: int
var elapsed: float
var grace: float
var settle: float
var impact_lock := 0.0
var freeze_left := 0.0
var critical_left: float
var intense: bool = true
var choices: Array[UpgradeSpec] = []
var training_returned: bool = false
var training_moved: bool = false
var seed_value: int

func _init(rules: GameBalance) -> void:
	base_balance = rules
	balance = rules

func start(run_seed: int, tutorial: bool) -> void:
	balance = base_balance.duplicate()
	balance.capacity = equipment.capacity if mode.capacity_limit == 0 else mini(equipment.capacity, mode.capacity_limit)
	balance.shield_half_angle *= equipment.arc_scale
	balance.recovery *= equipment.recovery_scale
	if mode.duration > 0.0:
		balance.duration = mode.duration
	if mode.pattern == &"survive":
		balance.health = 2
	seed_value = run_seed
	run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	sector = 1
	sector_started = 0.0
	boss_kinds.clear()
	boss_count = 0
	return_hits = 0
	fused_hits = 0
	heavy_catches = 0
	prism_catches = 0
	filled = false
	damage_taken = 0
	reward = {}
	rng.seed = run_seed
	shield = ShieldController.new(balance)
	field = ProjectileField.new(balance)
	director = WaveDirector.new(balance, rng)
	if first_warden:
		director.boss_spec = WaveDirector.BOSS
	director.cue.connect(_feedback)
	field.link.connect(_arc)
	loadout = Loadout.new()
	perfect_catches = 0
	perfect_returns = 0
	reactions = 0
	missed_returns = 0
	nova_left = 0.0
	boss_defeated = false
	end_reason = &""
	field.caught.connect(_caught)
	field.breach.connect(_damage)
	field.effect.connect(_feedback)
	director.spawn_bolt.connect(field.incoming)
	director.hit.connect(_hit)
	director.destroyed.connect(_destroyed)
	health = balance.health
	score = 0
	caught_count = 0
	kills = 0
	combo = 0
	peak_combo = 0
	combo_left = 0.0
	xp = 0
	level = 0
	elapsed = 0.0
	grace = 0.0
	settle = 0.0
	critical_left = 0.0
	impact_lock = 0.0
	freeze_left = 0.0
	training_returned = false
	training_moved = false
	choices.clear()
	if tutorial:
		director.spawn(WaveDirector.SHOOTER, Vector2(0, -396))
	_change(State.TRAINING if tutorial else State.PLAYING)
	segment_started.emit(tutorial)
	if not tutorial and mode.family != &"classic":
		_begin_alternative()

func stage_number() -> int:
	return director.wave + 1 if mode.family == &"classic" else sector

func clock_value() -> float:
	return elapsed if mode.family == &"endless" else balance.duration - elapsed

func capacity_with_power() -> int:
	var cap := mode.capacity_limit if mode.capacity_limit > 0 else MetaCatalog.RULES.capacity_cap
	return mini(cap, balance.capacity + loadout.extra_capacity())

func _begin_alternative() -> void:
	director.pattern = mode.pattern
	if mode.family == &"boss_rush" or mode.pattern == &"architect":
		director.boss_spec = WaveDirector.BOSS if mode.family == &"boss_rush" else WaveDirector.ARCHITECT
	director.set_wave(mode.formation)
	if mode.pattern == &"fusion":
		loadout.install(Loadout.CATALOG[2])
	elif mode.pattern == &"pair":
		loadout.install(Loadout.CATALOG[4])
		loadout.install(Loadout.CATALOG[4])
	if mode.family == &"boss_rush":
		_offer()

func _offer() -> void:
	choices = loadout.options(rng)
	if not choices.is_empty():
		_change(State.CHOOSING)

func challenge_progress() -> int:
	match mode.objective:
		&"heavy": return heavy_catches
		&"hits": return return_hits
		&"perfect_returns": return perfect_returns
		&"prism": return prism_catches
		&"chains": return reactions
		&"survive": return floori(elapsed) if caught_count >= 2 else 0
		&"fused_hits": return fused_hits
		_: return boss_count

func mastered() -> bool:
	return state == State.WON and mode.family == &"challenges" and (elapsed <= mode.mastery_seconds if mode.mastery_seconds > 0 else damage_taken == 0)

func _advance_sector() -> void:
	sector += 1
	sector_started = elapsed
	boss_defeated = false
	field.clear_hostile()
	# Carry over stored energy, while resolving projectiles belonging to the previous sector.
	missed_returns += field.unfinished_misses()
	field.recycled.append_array(field.returned)
	field.returned.clear()
	director.enemies.clear()
	if mode.family == &"boss_rush":
		health = mini(balance.health, health + 1)
		director.boss_spec = WaveDirector.ARCHITECT
		director.set_wave(4)
		_offer()
	else:
		if level >= Loadout.CATALOG.size() * Loadout.RANK_LIMIT:
			score += mode.full_draft_sector_score
		var band := floori((sector - 1) / 5.0)
		director.pressure = band
		if sector % 5 == 0:
			director.boss_spec = WaveDirector.BOSS if sector % 10 == 5 else WaveDirector.ARCHITECT
			director.set_wave(4)
		else:
			director.set_wave(mini(3, (sector - 1) % 5 + mini(2, band)))
	feedback.emit(&"wave", Vector2.ZERO, sector - 1)

func endless_threshold(rank_index: int) -> int:
	return 5 + rank_index * 9 + rank_index * rank_index

func _alternative_result() -> void:
	if mode.family == &"endless":
		if (director.wave == 4 and boss_defeated) or (director.wave < 4 and elapsed - sector_started >= mode.sector_seconds):
			_advance_sector()
		if level < Loadout.CATALOG.size() * Loadout.RANK_LIMIT and xp >= endless_threshold(level):
			_offer()
	elif challenge_progress() >= mode.target:
		end_reason = &"boss_destroyed" if mode.objective == &"bosses" else &"objective"
		_change(State.WON)
	elif elapsed >= balance.duration:
		end_reason = &"timeout"
		_change(State.LOST)
	elif mode.family == &"boss_rush" and boss_defeated:
		_advance_sector()

func _arc(from: Vector2, to: Vector2) -> void:
	arc_link.emit(from, to)

func active() -> bool:
	return state == State.PLAYING or state == State.TRAINING

func _change(next: State) -> void:
	if next in [State.WON, State.LOST]:
		missed_returns += field.unfinished_misses()
	state = next
	if shield != null:
		shield.held = false
	state_changed.emit()

func handle(action: OrbitInput.Action, point: Vector2) -> void:
	if not active():
		return
	match action:
		OrbitInput.Action.HOLD:
			shield.aim(point, true)
		OrbitInput.Action.MOVE:
			if shield.held:
				shield.aim(point)
		OrbitInput.Action.RELEASE:
			if shield.held:
				shield.held = false
				field.fire(shield, loadout)
		OrbitInput.Action.CANCEL:
			shield.held = false

func pause() -> void:
	if active() or state == State.CHOOSING:
		before_pause = state
		_change(State.PAUSED)

func resume() -> void:
	if state == State.PAUSED:
		_safe_return(before_pause)

func end_early() -> void:
	if state == State.PAUSED:
		end_reason = &"abandoned"
		_change(State.MENU if before_pause == State.TRAINING else State.LOST)

func return_to_menu() -> void:
	_change(State.MENU)

func select(index: int) -> void:
	if state != State.CHOOSING or index < 0 or index >= choices.size():
		return
	loadout.install(choices[index])
	shield.ammo.capacity = capacity_with_power()
	power_picked.emit(choices[index].key, loadout.rank_of(choices[index].key))
	choices.clear()
	level += 1
	feedback.emit(&"upgrade", Vector2.ZERO, level)
	_safe_return(State.PLAYING)

func _safe_return(next: State) -> void:
	settle = balance.resume_grace
	_change(next)

func tick(delta: float) -> void:
	if not active():
		return
	shield.tick(delta, settle <= 0.0)
	if settle > 0.0:
		settle = maxf(0.0, settle - delta)
		return
	impact_lock = maxf(0, impact_lock - delta)
	var dt := delta
	if critical_left > 0.0 and intense:
		var accent := minf(delta, critical_left)
		var freeze := minf(accent, freeze_left)
		critical_left -= accent
		freeze_left -= freeze
		dt = delta - accent + (accent - freeze) * 0.45
		if dt <= 0.000001:
			return
	nova_left = maxf(0.0, nova_left - dt)
	grace = maxf(0.0, grace - dt)
	combo_left = maxf(0.0, combo_left - dt)
	if combo_left <= 0.0:
		combo = 0
	if state == State.PLAYING:
		elapsed = elapsed + dt if mode.family == &"endless" else minf(balance.duration, elapsed + dt)
		var next_wave := director.wave + 1
		if mode.family == &"classic" and next_wave < balance.wave_starts.size() and elapsed >= balance.wave_starts[next_wave]:
			director.set_wave(next_wave)
			if next_wave == balance.wave_starts.size() - 1:
				field.clear_hostile()
			feedback.emit(&"wave", Vector2.ZERO, next_wave)
	var training := state == State.TRAINING
	director.tick(dt, training, not training or shield.ammo.units == 0)
	field.step_hostile(dt, shield)
	if not active():
		return
	field.step_returned(dt, director)
	if state == State.TRAINING and training_returned:
		trained.emit()
		start(seed_value, false)
	elif state == State.PLAYING:
		if mode.family != &"classic":
			_alternative_result()
		elif boss_defeated:
			end_reason = &"boss_destroyed"
			_change(State.WON)
		elif elapsed >= balance.duration:
			end_reason = &"timeout"
			_change(State.LOST)
		elif level < balance.xp_levels.size() and xp >= balance.xp_levels[level]:
			choices = loadout.options(rng)
			_change(State.CHOOSING)

func _caught(at: Vector2, kind: int) -> void:
	if state == State.TRAINING and not training_moved:
		training_moved = true
		director.relocate(director.enemies[0], balance.practice_target_angle, balance.practice_transit)
	if state == State.PLAYING:
		caught_count += 1
		heavy_catches += int(kind == AmmoInventory.Energy.HEAVY)
		prism_catches += int(kind == AmmoInventory.Energy.PRISM)
		filled = filled or shield.ammo.units == shield.ammo.capacity
		xp += 1
		_chain()
		score += balance.points_per_catch * balance.costs[kind] * multiplier()
	var perfect := shield.take_precision(at) and state == State.PLAYING
	if perfect:
		perfect_catches += 1
		score += balance.perfect_catch_points
		if nova_left <= 0 and loadout.nova_range() > 0:
			field.pending_nova = loadout.nova_range()
			nova_left = balance.nova_recharge
			feedback.emit(&"nova", Vector2.ZERO, roundi(field.pending_nova))
	var catch_key: StringName = [&"catch", &"heavy_catch", &"prism_catch", &"pulse_catch"][kind]
	feedback.emit(catch_key, at, shield.ammo.units)
	if perfect:
		feedback.emit(&"perfect_catch", at, shield.ammo.units)
	if shield.ammo.units == shield.ammo.capacity:
		feedback.emit(&"full", at, shield.ammo.units)

func _damage(kind: int) -> void:
	if state != State.PLAYING or grace > 0.0:
		return
	damage_taken += mini(health, balance.core_damage[kind])
	health = maxi(0, health - balance.core_damage[kind])
	grace = balance.damage_grace
	combo = 0
	combo_left = 0.0
	feedback.emit(&"hurt", Vector2.ZERO, balance.core_damage[kind])
	if health == 0:
		end_reason = [&"standard", &"heavy", &"prism", &"pulse"][kind]
		_change(State.LOST)

func _hit(enemy: OrbitEnemy, damage: int) -> void:
	feedback.emit(&"hit", enemy.pos, damage)
	if damage >= 5:
		_impact(0.066)

func _destroyed(enemy: OrbitEnemy) -> void:
	feedback.emit(&"destroy", enemy.pos, enemy.spec.kind)
	if state == State.TRAINING:
		training_returned = true
	elif state == State.PLAYING:
		kills += 1
		xp += enemy.spec.xp
		_chain()
		score += enemy.spec.points * multiplier()
		if enemy.spec.boss:
			feedback.emit(&"victory", enemy.pos, 1)
			boss_defeated = true
			boss_count += 1
			var boss_id := "architect" if enemy.spec == WaveDirector.ARCHITECT else "warden"
			if not boss_id in boss_kinds:
				boss_kinds.append(boss_id)

func _feedback(key: StringName, at: Vector2, amount: int) -> void:
	if state == State.PLAYING:
		match key:
			&"perfect_return":
				perfect_returns += 1
				score += balance.perfect_return_points
			&"reaction":
				reactions += 1
				score += balance.reaction_points
			&"missed_return": missed_returns += 1
			&"return_hit": return_hits += 1
			&"fused_hit": fused_hits += 1
	if key in [&"perfect_return", &"reaction", &"pulse_impact"]:
		_impact(balance.impact_slow_time)
	if key == &"pulse":
		_impact(0.085)
	feedback.emit(key, at, amount)

func _impact(duration: float) -> void:
	if intense and impact_lock <= 0.0:
		critical_left = duration
		freeze_left = minf(duration, balance.impact_freeze)
		impact_lock = balance.impact_gap

func _chain() -> void:
	combo += 1
	peak_combo = maxi(peak_combo, combo)
	combo_left = balance.combo_window
	if combo % 5 == 0:
		feedback.emit(&"combo", Vector2.ZERO, combo)

func multiplier() -> int:
	return 1 + mini(3, floori(combo / 5.0))
