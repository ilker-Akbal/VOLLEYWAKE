extends SceneTree

const RULES: GameBalance = preload("res://resources/balance/arcade.tres")
const MAIN: PackedScene = preload("res://scenes/game/main.tscn")
const Pilot := preload("res://tests/pilot.gd")
var checks := 0
var failures := 0
var test_dir: String
var suite := "all"

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--suite="):
			suite = arg.trim_prefix("--suite=")
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL  " + message)

func _run() -> void:
	test_dir = OS.get_temp_dir().path_join("gerigonder-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(test_dir) != OK:
		quit(1)
		return
	if suite not in ["all", "unit", "full", "smoke"]:
		printerr("Unknown suite: " + suite)
		quit(2)
		return
	if suite in ["all", "unit"]:
		_controls()
		_combat()
		_upgrades()
		_session()
		_persistence()
		preload("res://tests/phase_two.gd").units(check, test_dir)
		preload("res://tests/phase_three.gd").units(check, test_dir)
		preload("res://tests/phase_four.gd").units(check, test_dir)
		preload("res://tests/phase_five.gd").units(check, test_dir)
		preload("res://tests/phase_six.gd").units(check, test_dir)
	if suite in ["all", "full"]:
		var first := _full(4981)
		var repeat := _full(4981)
		check(first == repeat, "Seed reproduces enemies, offers, score and finish tick")
		preload("res://tests/phase_two.gd").routes(check)
		var other := _full(9821)
		check(other != first, "Distinct run seeds produce different encounters or choices")
	if suite in ["all", "smoke"]:
		await _smoke()
		await preload("res://tests/phase_four.gd").interface(check, self, click)
		await preload("res://tests/phase_five.gd").interface(check, self)
		await preload("res://tests/phase_six.gd").interface(check,self,test_dir)
	for file: String in DirAccess.get_files_at(test_dir):
		DirAccess.remove_absolute(test_dir.path_join(file))
	DirAccess.remove_absolute(test_dir)
	print("RESULT suite=%s checks=%d failed=%d" % [suite, checks, failures])
	quit(1 if failures else 0)

func fresh() -> RunSession:
	var run := RunSession.new(RULES)
	run.start(42, false)
	return run

func mouse(point: Vector2, down: bool, device: int = 0) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.device = device
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = point
	e.global_position = point
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	return e

func touch(index: int, point: Vector2, down: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = point
	e.pressed = down
	return e

func _controls() -> void:
	var run := fresh()
	var p := OrbitInput.new()
	var loc := Vector2(0, 230)
	check(p.read(touch(7, loc, true)) == OrbitInput.Action.HOLD, "First touch owns shield")
	run.handle(OrbitInput.Action.HOLD, loc)
	check(is_equal_approx(run.shield.angle, PI / 2.0), "Absolute pointer angle")
	run.handle(OrbitInput.Action.MOVE, Vector2(1, -1))
	run.shield.tick(0.1)
	check(is_equal_approx(run.shield.angle, PI / 2.0), "Dead zone preserves last bearing")
	check(p.read(touch(8, -loc, true)) == OrbitInput.Action.NONE and p.read(touch(8, -loc, false)) == OrbitInput.Action.NONE and p.owner == 7, "Second finger cannot aim or release")
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = Vector2.LEFT * 210
	check(p.read(drag) == OrbitInput.Action.MOVE, "Owned screen drag")
	check(p.read(mouse(loc, true, InputEvent.DEVICE_ID_EMULATION)) == OrbitInput.Action.NONE, "Synthetic mouse press ignored")
	check(p.read(touch(7, loc, false)) == OrbitInput.Action.RELEASE and p.read(touch(7, loc, false)) == OrbitInput.Action.NONE, "Touch release cannot double fire")
	check(p.read(mouse(loc, false, InputEvent.DEVICE_ID_EMULATION)) == OrbitInput.Action.NONE, "Emulated mouse release ignored")
	check(p.read(mouse(loc, true)) == OrbitInput.Action.HOLD and p.read(InputEventMouseMotion.new()) == OrbitInput.Action.MOVE, "Windows left mouse and motion")
	check(p.read(mouse(loc, false)) == OrbitInput.Action.RELEASE, "Windows release")
	p.read(touch(3, loc, true))
	var cancel := touch(3, loc, false)
	cancel.canceled = true
	check(p.read(cancel) == OrbitInput.Action.CANCEL and p.owner == OrbitInput.FREE, "OS cancellation clears ownership")
	run.shield.angle = PI - 0.03
	run.shield.aim(Vector2.from_angle(-PI + 0.03) * 200)
	run.shield.tick(0.01)
	check(absf(angle_difference(run.shield.angle, -PI + 0.03)) < 0.002, "Rotation takes the short arc across the seam")
	print("PASS GROUP  pointer ownership and shield geometry")

func _combat() -> void:
	var run := fresh()
	var origin := Vector2.UP * (RULES.shield_radius + 4)
	run.handle(OrbitInput.Action.HOLD, origin)
	run.handle(OrbitInput.Action.RELEASE, origin)
	check(run.field.returned.is_empty() and run.shield.cooldown == 0, "Empty release starts no shot or recovery")
	run.handle(OrbitInput.Action.HOLD, origin)
	run.field.incoming(origin, AmmoInventory.Energy.HEAVY)
	run.field.step_hostile(0.1, run.shield)
	check(run.shield.ammo.units == 2 and run.shield.ammo.contents == [1] and run.field.hostile.is_empty(), "Heavy costs two and is captured once")
	for i: int in range(6):
		check(run.shield.ammo.store(0), "Standard fits a single slot")
	check(not run.shield.ammo.store(0) and run.shield.ammo.units == 8, "Hard capacity ceiling")
	run.field.incoming(origin, 1)
	run.field.step_hostile(0.5, run.shield)
	check(run.health == RULES.health - 2 and run.shield.ammo.units == 8, "Full shield passes heavy through to core")
	run.handle(OrbitInput.Action.RELEASE, origin)
	check(run.field.returned.size() == 7 and run.shield.ammo.units == 0 and run.shield.cooldown > 0, "Release drains inventory and starts recovery")
	check(run.field.returned[0].velocity.normalized().is_equal_approx(Vector2.UP) and run.field.returned[0].damage == 5, "Visible bearing and heavy damage preserved")
	var shot_count := run.field.returned.size()
	run.handle(OrbitInput.Action.RELEASE, origin)
	run.handle(OrbitInput.Action.HOLD, origin)
	run.handle(OrbitInput.Action.RELEASE, origin)
	check(run.field.returned.size() == shot_count, "Empty and duplicate releases emit no volley")
	run.handle(OrbitInput.Action.HOLD, origin)
	run.field.incoming(origin, 0)
	run.field.step_hostile(0.05, run.shield)
	check(run.shield.ammo.units == 0 and run.field.hostile[0].passed_shield, "Recovery prevents an immediate recatch")
	run.field.clear_hostile()
	run.handle(OrbitInput.Action.CANCEL, origin)
	run.field.incoming(origin, 0)
	run.field.step_hostile(0.05, run.shield)
	check(run.shield.ammo.units == 0 and run.field.hostile[0].passed_shield, "Released shield is inactive")
	var rear := fresh()
	rear.handle(OrbitInput.Action.HOLD, -origin)
	rear.field.incoming(origin, 0)
	rear.field.step_hostile(0.5, rear.shield)
	check(rear.shield.ammo.units == 0 and rear.health == RULES.health - 1, "Rear arc remains exposed")
	for i: int in range(7):
		rear.shield.ammo.store(0)
	rear.handle(OrbitInput.Action.HOLD, origin)
	rear.field.incoming(origin, 1)
	rear.field.step_hostile(0.1, rear.shield)
	check(rear.shield.ammo.units == 7 and rear.field.hostile[0].passed_shield, "A heavy needs two free slots")
	print("PASS GROUP  capture, overflow, direction and health")

func equip(run: RunSession, index: int, rank: int = 1) -> void:
	for i: int in range(rank):
		run.loadout.install(Loadout.CATALOG[index])

func launch(run: RunSession, count: int) -> void:
	run.handle(OrbitInput.Action.HOLD, Vector2.RIGHT * 200)
	for i: int in range(count):
		run.shield.ammo.store(0)
	run.handle(OrbitInput.Action.RELEASE, Vector2.RIGHT * 200)

func _upgrades() -> void:
	var r := fresh()
	equip(r, 0)
	launch(r, 1)
	r.field.step_returned(0.45, r.director)
	check(r.field.returned.size() == 1 and r.field.returned[0].velocity.x < 0 and r.field.returned[0].bounces == 0, "Ricochet reflects once")
	r.field.step_returned(1.2, r.director)
	check(r.field.returned.is_empty(), "Spent ricochet exits the arena")
	r = fresh()
	equip(r, 1)
	var dummy := r.director.spawn(WaveDirector.HEAVY, Vector2(275, 0))
	launch(r, 1)
	r.field.step_returned(0.21, r.director)
	check(dummy.health == dummy.spec.health - 2 and r.field.returned.size() == 2, "Split produces two shards on first impact")
	for shard: EnergyBolt in r.field.returned:
		check(shard.shard and shard.split_pierces < 0 and shard.charge == null and dummy.id in shard.hit_ids, "Children cannot retrigger parent effects")
	r = fresh()
	equip(r, 2)
	launch(r, 4)
	check(r.field.returned.size() == 1 and r.field.returned[0].fused and r.field.returned[0].damage == 8 and r.field.returned[0].pierces == 1, "Fusion converts four units into one piercing lance")
	r = fresh()
	equip(r, 3)
	var direct := r.director.spawn(WaveDirector.HEAVY, Vector2(280, 0))
	var nearby := r.director.spawn(WaveDirector.HEAVY, Vector2(290, 104))
	r.field.incoming(Vector2(309, 45), 0)
	var events: Array[StringName] = []
	r.field.effect.connect(func(key: StringName, _point: Vector2, _amount: int) -> void: events.append(key))
	launch(r, 6)
	check(r.field.returned[0].charge.pulse > 0 and r.field.returned[0].charge == r.field.returned[1].charge, "Overcharge shares one first-impact effect at 75 percent")
	r.field.step_returned(0.2, r.director)
	check(nearby.health < nearby.spec.health and direct.health <= 0 and r.field.hostile.is_empty(), "Overcharge blast hits neighbors and clears local bolts")
	check(events.count(&"pulse") == 1, "One overcharged volley discharges exactly once")
	r = fresh()
	for i: int in range(4):
		equip(r, i, 2)
	r.director.spawn(WaveDirector.HEAVY, Vector2(282, 0))
	launch(r, 8)
	var peak := 1
	for i: int in range(320):
		r.field.step_returned(1.0 / 60.0, r.director)
		peak = maxi(peak, r.field.returned.size())
	check(peak == 3 and r.field.returned.is_empty(), "Four max-rank powers terminate with one lance and at most two children")
	for i: int in range(120):
		r.field.incoming(Vector2(380, 0), 0)
	check(r.field.hostile.size() == RULES.hostile_limit, "Hostile pool obeys its independent cap")
	print("PASS GROUP  individual powers and bounded combinations")

func _session() -> void:
	var run := fresh()
	run.tick(0.1)
	run.pause()
	var time := run.elapsed
	run.tick(3.0)
	check(run.state == RunSession.State.PAUSED and run.elapsed == time, "Pause freezes time and combat")
	run.resume()
	check(run.state == RunSession.State.PLAYING and run.settle > 0.0 and not run.shield.held, "Resume clears held input and provides time to aim")
	run.field.incoming(Vector2(0, -55), 1)
	var old_position := run.field.hostile[0].pos
	run.shield.cooldown = 0.2
	run.tick(0.3)
	check(run.field.hostile[0].pos == old_position and run.shield.cooldown == 0.2, "Resume freezes pending hazards and recovery together")
	run.tick(RULES.resume_grace)
	run.tick(0.1)
	check(run.health == RULES.health - 2, "A pre-pause breach cannot be erased by pausing")
	run = fresh()
	run.xp = RULES.xp_levels[0]
	run.tick(1.0 / 60)
	check(run.state == RunSession.State.CHOOSING and run.choices.size() == 3, "XP threshold offers three powers")
	time = run.elapsed
	run.tick(3.0)
	check(run.elapsed == time, "Draft freezes the run")
	run.pause()
	run.resume()
	check(run.state == RunSession.State.CHOOSING, "Focus loss during draft preserves offers")
	run.select(1)
	check(run.level == 1 and run.loadout.ranks.size() == 1 and run.state == RunSession.State.PLAYING, "Choice installs one power")
	run = fresh()
	for i: int in range(3):
		run.grace = 0.0
		run.field.incoming(Vector2(55, 0), 1)
		run.field.step_hostile(0.1, run.shield)
	check(run.state == RunSession.State.LOST and run.health == 0, "Core depletion ends run")
	run.start(43, false)
	check(run.health == RULES.health and run.score == 0 and run.field.hostile.is_empty() and run.level == 0, "Restart resets combat and progression")
	run.elapsed = RULES.duration - 0.001
	run.tick(0.02)
	check(run.state == RunSession.State.LOST, "Timeout requires a boss kill to win")
	print("PASS GROUP  progression, death, restart and lifecycle")

func _persistence() -> void:
	var path := test_dir.path_join("profile.json")
	var p := ProfileStore.new(path)
	p.data.best = 420
	p.data.language = "tr"
	p.data.trained = true
	check(p.save(), "First profile save")
	p.data.best = 630
	check(p.save(), "Transactional replacement")
	var loaded := ProfileStore.new(path)
	check(loaded.data.best == 630 and loaded.data.language == "tr" and loaded.data.trained, "Local settings and record round-trip")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ broken")
	file.close()
	loaded = ProfileStore.new(path)
	check(loaded.data.best == 420, "Corrupt primary recovers previous generation")
	loaded.data.best = 900
	check(loaded.save() and ProfileStore.new(path).data.best == 900, "Recovered profile can be saved again")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":1,"music":99,"sfx":-4,"trained":"yes","best":[],"language":"xx"}')
	file.close()
	loaded = ProfileStore.new(path)
	check(loaded.data.music == 1.0 and loaded.data.sfx == 0.0 and not loaded.data.trained and loaded.data.best == 0 and loaded.data.language == "en", "Malformed fields default or clamp")
	var empty := ProfileStore.new(test_dir.path_join("missing"))
	check(empty.data.runs == 0 and empty.data.language == "en", "Missing profile gets fresh English defaults")
	for suffix: String in ["", ".bak"]:
		file = FileAccess.open(path + suffix, FileAccess.WRITE)
		file.store_string("{")
		file.close()
	check(ProfileStore.new(path).data == ProfileStore.INITIAL, "Two damaged save generations recover to clean defaults")
	print("PASS GROUP  durable saves and corrupt-data recovery")

func _full(seed_value: int) -> Array:
	var sim := RunSession.new(RULES)
	sim.start(seed_value, false)
	var kinds: Array[int] = []
	var waves: Array[int] = []
	var offers: Array[String] = []
	var enemy_trace := PackedInt32Array()
	var last_id := 0
	var peak_bullets := 0
	var phases: Array[int] = []
	var tick := 0
	while tick < 8500 and sim.state not in [RunSession.State.WON, RunSession.State.LOST]:
		if sim.state == RunSession.State.CHOOSING:
			var hand := PackedStringArray()
			for option: UpgradeSpec in sim.choices:
				hand.append(option.key)
			offers.append(",".join(hand))
			check(hand.size() == 3, "Each draft has three choices")
		Pilot.play(sim)
		sim.tick(1.0 / 60.0)
		for enemy: OrbitEnemy in sim.director.enemies:
			if enemy.spec.kind not in kinds:
				kinds.append(enemy.spec.kind)
			if enemy.spec.boss and enemy.phase not in phases:
				phases.append(enemy.phase)
			if enemy.id > last_id:
				enemy_trace.append(roundi(enemy.pos.angle() * 1000) + enemy.spec.kind * 10000)
				last_id = enemy.id
		if sim.director.wave not in waves:
			waves.append(sim.director.wave)
		peak_bullets = maxi(peak_bullets, sim.field.hostile.size() + sim.field.returned.size())
		tick += 1
	check(sim.state == RunSession.State.WON, "Full run wins through boss damage")
	check([0, 1, 2, sim.director.boss_spec.kind, 4, 5, 6].all(func(kind: int) -> bool: return kind in kinds) and waves.size() == 5, "All enemies and wave phases occurred in real timeline")
	check(sim.level == 4 and sim.caught_count > 0 and sim.kills > 0 and phases.size() >= 2, "Combat pilot catches, kills, drafts and sees boss patterns")
	print("FULL seed=%d state=%s time=%.2f ticks=%d score=%d hp=%d caught=%d kills=%d drafts=%d boss_phases=%s peak_bolts=%d" % [seed_value, RunSession.State.keys()[sim.state], sim.elapsed, tick, sim.score, sim.health, sim.caught_count, sim.kills, sim.level, phases, peak_bullets])
	return [sim.score, tick, sim.health, offers, enemy_trace]

func click(node: Control) -> void:
	var point := node.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	root.push_input(mouse(point, true), true)
	root.push_input(mouse(point, false), true)

func _smoke() -> void:
	var game := MAIN.instantiate() as OrbitGame
	game.profile = ProfileStore.new(test_dir.path_join("smoke.json"))
	game.fixed_seed = 9821
	root.add_child(game)
	await process_frame
	check(game.run.state == RunSession.State.MENU and game.ui.menu.visible, "Main scene renders menu")
	check(AudioServer.get_bus_index(&"Music") >= 0 and AudioServer.get_bus_index(&"Effects") >= 0 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "Separate mix buses and master limiter loaded")
	check(TranslationServer.translate(&"play") == "Launch run", "English translations load")
	click(game.ui.menu.get_node("Settings"))
	check(game.ui.overlay.shown == &"settings", "Real settings button opens overlay")
	click(game.ui.overlay.card.get_node("language"))
	check(game.profile.data.language == "tr" and TranslationServer.translate(&"play") == "Turu başlat", "Language control switches live to Turkish")
	click(game.ui.overlay.card.get_node("musicDown"))
	click(game.ui.overlay.card.get_node("effects"))
	check(is_equal_approx(game.audio.music_gain, 0.45) and not game.arena.detail, "Settings reach audio and visual systems")
	click(game.ui.overlay.card.get_node("back"))
	click(game.ui.menu.get_node("Play"))
	check(game.run.state == RunSession.State.TRAINING, "Menu starts interactive tutorial")
	game.set_physics_process(false)
	var p := game.arena.to_global(Vector2(0, -395))
	root.push_input(touch(2, p, true), true)
	for i: int in range(200):
		game.run.tick(1.0 / 60)
		if game.run.shield.ammo.units > 0:
			break
	check(game.run.shield.ammo.units == 1, "Native touch event captures a real tutorial bolt")
	root.push_input(touch(6, p, true), true)
	root.push_input(touch(6, p, false), true)
	check(game.run.shield.held and game.run.field.returned.is_empty(), "Second touch cannot fire through the main scene")
	var target := game.arena.to_global(Vector2.from_angle(RULES.practice_target_angle) * 396.0)
	var slide := InputEventScreenDrag.new()
	slide.index = 2
	slide.position = target
	root.push_input(slide, true)
	for i: int in range(28):
		game.run.tick(1.0 / 60.0)
	check(absf(angle_difference(game.run.shield.angle, RULES.practice_target_angle)) < 0.002, "Owned finger aims at the relocated practice drone")
	root.push_input(touch(2, target, false), true)
	root.push_input(mouse(p, false, InputEvent.DEVICE_ID_EMULATION), true)
	check(game.run.field.returned.size() == 1, "Main input path fires exactly once")
	for i: int in range(60):
		game.run.tick(1.0 / 60)
	check(game.profile.data.trained and game.run.state == RunSession.State.PLAYING, "Tutorial requires a real counter-hit and saves completion")
	root.push_input(mouse(p, true), true)
	check(game.run.shield.held, "Desktop press reaches gameplay")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(game.run.state == RunSession.State.PAUSED and not game.run.shield.held and game.pointer.owner == OrbitInput.FREE, "Focus round-trip stays paused and cancels input")
	click(game.ui.overlay.card.get_node("resume"))
	var back_key := InputEventKey.new()
	back_key.keycode = KEY_ESCAPE
	back_key.pressed = true
	root.push_input(back_key, true)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.run.state == RunSession.State.PAUSED, "A paired system-back key and window request pause only once")
	click(game.ui.overlay.card.get_node("resume"))
	click(game.ui.pause_button)
	check(game.run.state == RunSession.State.PAUSED, "HUD pause control works")
	click(game.ui.overlay.card.get_node("end_run"))
	check(game.run.state == RunSession.State.LOST and game.ui.overlay.shown == &"result" and game.profile.data.runs == 1, "Results update profile once")
	click(game.ui.overlay.card.get_node("run_again"))
	check(game.run.state == RunSession.State.PLAYING and game.run.elapsed == 0, "One tap retries and skips completed training")
	var picks := 0
	for i: int in range(8500):
		if game.run.state == RunSession.State.CHOOSING:
			click(game.ui.overlay.card.get_node("Choice0"))
			picks += 1
		else:
			Pilot.play(game.run)
		game.run.tick(1.0 / 60.0)
		game.arena.fx.step(1.0 / 60.0)
		if game.run.state in [RunSession.State.WON, RunSession.State.LOST]:
			break
	check(picks == 4 and game.run.state == RunSession.State.WON and game.ui.overlay.shown == &"result", "Main scene reaches victory using real power-choice buttons")
	var result := ProfileStore.new(game.profile.path)
	check(result.data.wins == 1 and result.data.runs == 2 and result.data.best == game.run.score and result.data.caught == game.run.caught_count, "Victory persists score, runs, wins and catches")
	click(game.ui.overlay.card.get_node("run_again"))
	for i: int in range(3500):
		game.run.tick(1.0 / 60.0)
		if game.run.state == RunSession.State.LOST:
			break
	check(game.run.health == 0 and game.ui.overlay.shown == &"result", "An undefended core loses through normal enemy fire")
	click(game.ui.overlay.card.get_node("run_again"))
	check(game.run.state == RunSession.State.PLAYING and game.run.health == RULES.health and game.run.score == 0, "A single result-screen tap restarts a natural defeat")
	click(game.ui.pause_button)
	click(game.ui.overlay.card.get_node("end_run"))
	click(game.ui.overlay.card.get_node("menu"))
	var regular := game.profile
	var before_local := regular.data.duplicate()
	game.playtest_folder = test_dir
	game.playtest.origin = "qa"
	click(game.ui.menu.get_node("Settings"))
	click(game.ui.overlay.card.get_node("playtest"))
	check(game.playtest.enabled() and game.profile.path.is_empty() and game.ui.overlay.test_active, "Explicit menu opt-in starts an isolated test profile")
	click(game.ui.overlay.card.get_node("back"))
	click(game.ui.menu.get_node("Play"))
	for i: int in range(500):
		Pilot.play(game.run)
		game.run.tick(1.0 / 60.0)
		if game.run.state == RunSession.State.PLAYING:
			break
	check(game.run.state == RunSession.State.PLAYING and game.profile.data.trained, "Test participant can finish the real tutorial")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	click(game.ui.overlay.card.get_node("end_run"))
	click(game.ui.overlay.card.get_node("run_again"))
	click(game.ui.pause_button)
	click(game.ui.overlay.card.get_node("end_run"))
	click(game.ui.overlay.card.get_node("menu"))
	click(game.ui.menu.get_node("Settings"))
	var journal := game.playtest.path
	click(game.ui.overlay.card.get_node("playtest"))
	var csv := FileAccess.get_file_as_string(journal)
	check(not game.playtest.enabled() and game.profile == regular and regular.data == before_local and ProfileStore.new(regular.path).data == before_local, "Finishing a test restores the untouched personal profile")
	check(csv.count(",tutorial_start,") == 1 and csv.count(",tutorial_complete,") == 1 and csv.count(",first_return_hit,") == 1 and csv.count(",run_end,") == 2 and csv.count(",voluntary_retry,") == 1 and csv.contains(",session_end,"), "Real UI tutorial, hits, two runs and retry export to one CSV")
	check(game.audio.layers.stream_count == 2 and is_equal_approx(game.audio.layers.get_sync_stream(0).get_length(), game.audio.layers.get_sync_stream(1).get_length()), "Both original stems have identical loop lengths in the synchronized stream")
	game.developer_preview = true
	game.ui.overlay.shown = &""
	game.run.start(72, false)
	game.run.pause()
	game.run.end_early()
	for safe: Rect2 in [Rect2(0, 0, 390, 850), Rect2(12, 35, 426, 738), Rect2(0, 0, 690, 820)]:
		game.ui.arrange(safe, game.arena)
		var primary := (game.ui.overlay.card.get_node("run_again") as Button).get_global_rect()
		var secondary := (game.ui.overlay.card.get_node("menu") as Button).get_global_rect()
		check(safe.encloses(game.ui.overlay.card.get_global_rect()) and safe.encloses(primary) and safe.encloses(secondary) and primary.end.y <= secondary.position.y, "Results and distinct retry buttons fit safe area %s" % safe.size)
	game.free()
	await process_frame
	print("PASS GROUP  main scene, translated UI, tutorial, touch, mouse, pause and one-tap retry")
