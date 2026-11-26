extends RefCounted

const RULES: GameBalance = preload("res://resources/balance/arcade.tres")
const Pilot := preload("res://tests/pilot.gd")
const E := AmmoInventory.Energy
const A := OrbitInput.Action
const AXIS := Vector2.RIGHT * 300.0

static func fresh() -> RunSession:
	var r := RunSession.new(RULES)
	r.start(24, false)
	return r

static func equip(r: RunSession, key: int, rank: int = 1) -> void:
	for n: int in range(rank):
		r.loadout.install(Loadout.CATALOG[key])
	r.shield.ammo.capacity = RULES.capacity + r.loadout.extra_capacity()

static func events(r: RunSession) -> Array[StringName]:
	var keys: Array[StringName] = []
	r.feedback.connect(func(key: StringName, _pos: Vector2, _amount: int) -> void: keys.append(key))
	return keys

static func fire(r: RunSession, energy: Array, direction: Vector2 = AXIS) -> void:
	for kind: int in energy:
		r.shield.ammo.store(kind)
	r.handle(A.HOLD, direction)
	r.handle(A.RELEASE, direction)

static func capture(r: RunSession, kind: int = E.STANDARD, bearing: float = 0.0) -> void:
	r.field.incoming(Vector2.from_angle(bearing) * (RULES.shield_radius + 1), kind)
	r.field.step_hostile(1.0 / 60, r.shield)

static func drain(r: RunSession) -> void:
	for i: int in range(270):
		r.field.step_returned(1.0 / 60, r.director)

static func units(check: Callable, folder: String) -> void:
	_precision(check)
	_energy(check)
	_synergies(check)
	_director(check)
	_limits(check)
	_measurement(check, folder)
	print("PASS GROUP  precision, payloads, synergies, director, ceilings and local journal")

static func _precision(check: Callable) -> void:
	for age: float in [RULES.perfect_window - 0.001, RULES.perfect_window + 0.001]:
		for angle: float in [RULES.perfect_angle - 0.001, RULES.perfect_angle + 0.001]:
			var r := fresh()
			r.handle(A.HOLD, AXIS)
			r.shield.tick(age)
			capture(r, E.STANDARD, angle)
			check.call(r.caught_count == 1 and r.perfect_catches == int(age <= RULES.perfect_window and angle <= RULES.perfect_angle), "Center and gesture time gate only the bonus")
	var r := fresh()
	r.handle(A.HOLD, AXIS)
	capture(r)
	capture(r)
	r.handle(A.MOVE, AXIS.rotated(0.02))
	capture(r)
	check.call(r.perfect_catches == 1 and r.caught_count == 3 and r.combo == 3, "A static hold and jitter cannot renew a spent timing token")
	r.handle(A.MOVE, AXIS.rotated(0.4))
	r.shield.tick(0.02)
	capture(r, E.STANDARD, 0.4)
	check.call(r.perfect_catches == 2, "A meaningful turn rearms a centered catch")
	r = fresh()
	r._feedback(&"perfect_return", AXIS, 1)
	r.tick(1.0 / 60)
	check.call(r.elapsed == 0 and r.freeze_left > 0, "Precision impact freezes the simulation while input remains available")
	r.handle(A.HOLD, AXIS)
	r.tick(0.09)
	var before := r.elapsed
	r._feedback(&"perfect_return", AXIS, 1)
	r.tick(1.0 / 60)
	check.call(r.shield.held and r.elapsed > before and r.freeze_left <= 0.00001, "A second impact during cooldown cannot extend hit-stop")
	for delay: float in [RULES.return_window - 0.002, RULES.return_window + 0.002]:
		r = fresh()
		r.handle(A.HOLD, AXIS)
		capture(r)
		r.field.last_catch_age = delay
		var target := r.director.spawn(WaveDirector.HEAVY, AXIS)
		fire(r, [0, 0])
		drain(r)
		check.call(target.health == target.spec.health - 6 and r.perfect_returns == int(delay < RULES.return_window), "A timely release needs a real hit and can award once")
	r = fresh()
	r.handle(A.HOLD, AXIS)
	capture(r)
	equip(r, 5)
	fire(r, [])
	drain(r)
	check.call(r.missed_returns == 1 and r.perfect_returns == 0, "Empty-space volley plus delayed echo is one failed return")
	r = fresh()
	equip(r, 5)
	r.handle(A.HOLD, AXIS)
	capture(r)
	fire(r, [])
	r.field.step_returned(0.41, r.director)
	var echo_target := r.director.spawn(WaveDirector.SHOOTER, AXIS)
	drain(r)
	check.call(echo_target.health < echo_target.spec.health and r.perfect_returns == 0 and r.missed_returns == 0, "A timely release whose echo alone hits is successful without a precision award")
	r = fresh()
	r.handle(A.HOLD, AXIS)
	r.shield.tick(RULES.perfect_window + 1)
	capture(r)
	r.director.spawn(WaveDirector.SHOOTER, AXIS)
	fire(r, [])
	drain(r)
	check.call(r.perfect_catches == 0 and r.perfect_returns == 1, "A normal catch can power a perfect return")

static func _energy(check: Callable) -> void:
	var r := fresh()
	for n: int in range(6):
		r.shield.ammo.store(E.STANDARD)
	check.call(r.shield.ammo.store(E.PRISM) and not r.shield.ammo.store(E.PULSE), "Prism fills two slots and overflow rejects pulse")
	r.shield.ammo.clear()
	r.shield.ammo.store(E.PULSE)
	check.call(r.shield.ammo.units == RULES.costs[E.PULSE], "Pulse uses its resource cost")
	r = fresh()
	var center := r.director.spawn(WaveDirector.BOSS, AXIS)
	var side := r.director.spawn(WaveDirector.SHOOTER, Vector2(362, 64))
	var keys := events(r)
	fire(r, [E.PRISM])
	check.call(r.field.returned.size() == 3 and r.field.returned[1].velocity.angle() < 0 and r.field.returned[2].velocity.angle() > 0, "Prism makes one center and two bounded fan lanes")
	drain(r)
	check.call(center.health == center.spec.health - 2 and side.health < side.spec.health and &"prism_fire" in keys, "Fan covers a side target without stacking damage on a large target")
	r = fresh()
	var direct := r.director.spawn(WaveDirector.HEAVY, AXIS)
	var near := r.director.spawn(WaveDirector.HEAVY, AXIS + Vector2(-20, 72))
	var far := r.director.spawn(WaveDirector.SHOOTER, -AXIS)
	r.field.incoming(AXIS + Vector2(0, 55), 0)
	r.field.incoming(-AXIS, 0)
	keys = events(r)
	fire(r, [E.PULSE])
	drain(r)
	check.call(direct.health == direct.spec.health - 3 and near.health == near.spec.health - 2 and far.health == far.spec.health and r.field.hostile.size() == 1 and keys.count(&"pulse_impact") == 1, "Native pulse damages and clears only its impact neighborhood")

static func _synergies(check: Callable) -> void:
	var r := fresh()
	equip(r, 0, 2)
	equip(r, 1, 2)
	r.director.spawn(WaveDirector.HEAVY, AXIS)
	fire(r, [0])
	r.field.step_returned(0.22, r.director)
	check.call(r.field.returned.size() == 2 and r.field.returned.all(func(b: EnergyBolt) -> bool: return b.shard and b.bounces == 2 and b.split_pierces == -1), "Split children inherit remaining ricochets and never split again")
	r = fresh()
	equip(r, 2)
	equip(r, 4)
	var keys := events(r)
	r.director.spawn(WaveDirector.SHOOTER, AXIS)
	r.director.spawn(WaveDirector.SHOOTER, AXIS + Vector2(0, 80))
	r.director.spawn(WaveDirector.SHOOTER, AXIS + Vector2(100, 0))
	fire(r, [0, 0, 0, 0])
	drain(r)
	check.call(r.kills == 3 and r.reactions == 1 and keys.count(&"jump") == 1 and keys.count(&"reaction") == 1 and keys.count(&"multi_hit") == 1, "Piercing fusion and one jump kill three with one chain-reaction award")
	r = fresh()
	equip(r, 3)
	equip(r, 6)
	keys = events(r)
	r.handle(A.HOLD, AXIS)
	r.field.incoming(Vector2.UP * 208, 0)
	capture(r)
	check.call(r.field.hostile.is_empty() and keys.count(&"nova") == 1 and r.shield.ammo.units == 1, "Nova clears a threat without converting it to ammunition")
	r.handle(A.HOLD, AXIS)
	capture(r)
	r.director.spawn(WaveDirector.HEAVY, AXIS)
	fire(r, [0, 0, 0, 0])
	drain(r)
	check.call(keys.count(&"nova") == 1 and keys.count(&"pulse") == 1, "Nova recharge and the overcharge impact have independent triggers")
	r = fresh()
	equip(r, 5)
	equip(r, 0)
	keys = events(r)
	fire(r, [1])
	var echo := r.field.returned[1]
	check.call(echo.delay > 0 and echo.damage < r.field.returned[0].damage and echo.bounces == 1 and not echo.primary, "Echo is delayed, weaker and inherits ricochet")
	var origin := echo.pos
	r.field.step_returned(0.1, r.director)
	check.call(echo.pos == origin and not (&"echo_fire" in keys), "Pending echo cannot move or damage")
	drain(r)
	check.call(keys.count(&"echo_fire") == 1 and r.field.returned.is_empty(), "Echo terminates after its bounded reflection")
	r = fresh()
	equip(r, 2)
	equip(r, 7)
	fire(r, [1, 0, 0, 0, 0, 0, 0, 0, 0])
	check.call(r.shield.ammo.capacity == 10 and r.shield.ammo.contents == [1] and r.field.returned[0].fused and r.field.returned[0].damage == 16, "Full capacitor reserves its actual oldest item and excludes it from fusion")
	r.shield.tick(0.4)
	fire(r, [])
	check.call(r.shield.ammo.units == 0 and r.field.returned.back().damage == 5, "The reserved energy is consumed on the next release")
	for kind: int in [E.PRISM, E.PULSE]:
		for key: int in range(Loadout.CATALOG.size()):
			for rank: int in [1, 2]:
				r = fresh()
				equip(r, key, rank)
				keys = events(r)
				r.director.spawn(WaveDirector.BOSS, AXIS)
				r.director.spawn(WaveDirector.HEAVY, AXIS + Vector2(0, 65))
				r.handle(A.HOLD, AXIS)
				capture(r, kind)
				fire(r, [kind, kind])
				var reflected := r.field.returned.all(func(b: EnergyBolt) -> bool: return b.bounces == rank)
				drain(r)
				var signature := true
				match key:
					0: signature = reflected
					1: signature = &"split" in keys
					2: signature = &"fusion_fire" in keys
					3: signature = &"pulse" in keys
					4: signature = &"jump" in keys
					5: signature = &"echo_fire" in keys
					6: signature = &"nova" in keys
					7: signature = r.shield.ammo.capacity == RULES.capacity + 2 * rank
				check.call(signature and r.field.returned.is_empty() and r.director.enemies[0].health < WaveDirector.BOSS.health and r.perfect_returns <= 1, "Energy %d with %s rank %d terminates with the expected effect" % [kind, Loadout.CATALOG[key].key, rank])

static func _director(check: Callable) -> void:
	var r := fresh()
	var sniper := r.director.spawn(WaveDirector.SNIPER, AXIS)
	r.director._prepare(sniper)
	check.call(sniper.warning > WaveDirector.SHOOTER.warning and r.field.hostile.is_empty(), "Sniper first telegraphs a longer warning")
	r.director.tick(sniper.warning - 0.01, true)
	check.call(r.field.hostile.is_empty(), "No sniper bolt before its warning expires")
	r.director.tick(0.02, true)
	check.call(r.field.hostile.size() == 1 and r.field.hostile[0].velocity.length() > RULES.inbound_speed[0] * 1.5, "Sniper releases a fast aimed bolt")
	for spec: EnemySpec in [WaveDirector.PRISM, WaveDirector.PULSE, WaveDirector.ARCHITECT]:
		r = fresh()
		var enemy := r.director.spawn(spec, AXIS)
		r.director._prepare(enemy)
		var initial := r.director.shot_origin(enemy, 0)
		for i: int in range(113):
			r.director.tick(1.0 / 60, true, false)
		if spec == WaveDirector.PRISM:
			check.call(r.field.hostile.size() == 2 and r.field.hostile[0].kind == E.PRISM and initial != r.director.shot_origin(enemy, 1), "Prism carrier fires two telegraphed ports")
		elif spec == WaveDirector.PULSE:
			check.call(r.field.hostile.size() == 1 and r.field.hostile[0].kind == E.PULSE and enemy.pos != AXIS, "Pulse carrier relocates after releasing its ring")
		else:
			check.call(r.field.hostile.size() == 2 and initial != enemy.pos and r.director.shot_origin(enemy, 1) != initial, "Architect brackets the core from separate ports")
			enemy.health = 8
			r.director._prepare(enemy)
			check.call(enemy.phase == 2 and enemy.transit > 0, "Architect telegraphs its final relocation")
			r.director.tick(1.0, true, false)
			r.director._prepare(enemy)
			check.call(enemy.pattern_count == 3 and enemy.pos.distance_to(AXIS) > 100, "Architect changes position and switches to a triangular salvo")

static func _limits(check: Callable) -> void:
	var r := fresh()
	for key: int in range(8):
		equip(r, key, 2)
	for i: int in range(128):
		r.field.incoming(AXIS, i % 4)
		r.shield.cooldown = 0
		fire(r, [E.PRISM])
	check.call(r.field.returned.size() <= RULES.return_limit and r.field.hostile.size() == RULES.hostile_limit and r.shield.ammo.units > 0, "All powers share hard limits and a refused launch preserves inventory")
	var fx := ArenaFX.new()
	fx.cap = RULES.effect_limit
	for i: int in range(20):
		fx.burst(AXIS, Color.WHITE, 20, 40, true)
	check.call(fx.active.size() == RULES.effect_limit, "Effects obey the quality ceiling")
	drain(r)
	check.call(r.field.returned.is_empty() and r.field.unfinished_misses() == 0, "Exhausted families leave no pending echo or unresolved miss")
	r = fresh()
	r.handle(A.HOLD, AXIS)
	r.pause()
	r.resume()
	r.tick(0.3)
	check.call(not r.shield.held and r.elapsed == 0 and r.field.last_catch_age == INF, "Resume grace freezes mastery clocks and clears pointer ownership")

static func _measurement(check: Callable, folder: String) -> void:
	var r := fresh()
	var logbook := PlaytestSession.new()
	logbook.run = r
	logbook.origin = "qa"
	var output := folder.path_join("session-0001.csv")
	logbook.event("ignored")
	check.call(not logbook.enabled() and not FileAccess.file_exists(output), "No journal before explicit opt-in")
	check.call(logbook.open_session(folder), "Opt-in opens a local CSV")
	r.state_changed.connect(logbook.state_changed)
	r.segment_started.connect(logbook.segment)
	r.power_picked.connect(logbook.picked)
	r.start(731, false)
	logbook.combat(&"catch")
	logbook.combat(&"catch")
	logbook.combat(&"return_hit")
	r.xp = 5
	r.tick(1.0 / 60)
	logbook.focus(false)
	logbook.focus(false)
	r.pause()
	logbook.focus(true)
	r.resume()
	r.select(0)
	r.pause()
	r.end_early()
	logbook.event("voluntary_retry")
	logbook.close()
	var content := FileAccess.get_file_as_string(output)
	check.call(content.count(",first_catch,") == 1 and content.count(",first_return_hit,") == 1 and content.contains("after_ms"), "Time to both first actions is written once")
	check.call(content.count(",power_offer,") == 1 and content.contains("dwell_ms") and content.contains("power_pick"), "Draft offers and choice dwell survive focus changes")
	check.call(content.count(",background,") == 1 and content.count(",foreground,") == 1 and content.contains("abandoned") and content.contains("missed_returns") and content.contains("session_end") and content.contains("voluntary_retry"), "Lifecycle, run ending and voluntary retry are local events")

static func routes(check: Callable) -> void:
	for seed_value: int in [24, 38, 51, 73]:
		var r := RunSession.new(RULES)
		r.start(seed_value, false)
		var budget_ok := true
		var seen := PackedInt32Array()
		for i: int in range(8550):
			Pilot.play(r)
			r.tick(1.0 / 60)
			if r.director.wave < 4:
				budget_ok = budget_ok and r.director.used_budget() <= RULES.wave_budgets[r.director.wave]
			elif not r.director.enemies.is_empty():
				var phase := r.director.enemies[0].phase
				if phase not in seen:
					seen.append(phase)
			if not r.active() and r.state != RunSession.State.CHOOSING:
				break
		check.call(r.state == RunSession.State.WON and seen.size() >= 2 and r.perfect_catches > 0 and r.perfect_returns > 0, "Seed %d wins using real mastery and alternate boss phases" % seed_value)
		check.call(budget_ok and (r.director.boss_spec == WaveDirector.ARCHITECT) == (seed_value % 2 == 0), "Seed %d obeys budget across all five stages" % seed_value)
		print("ROUTE seed=%d boss=%d phases=%s result=%s elapsed=%.2f perfect=%d/%d reaction=%d" % [seed_value, r.director.boss_spec.kind, str(seen), RunSession.State.keys()[r.state], r.elapsed, r.perfect_catches, r.perfect_returns, r.reactions])
