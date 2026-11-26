extends SceneTree

const Studio := preload("res://tests/studio.gd")
const CASES := ["normal", "dense", "boss", "multi", "chain", "stress", "replay"]
const SAMPLES := 960
const REPLAY_ROUNDS := 12
var studio := Studio.new()
var which := ""
var driving := false
var tick_id := 0
var rounds := 0
var simulated := 0.0
var outcomes := {"won": 0, "lost": 0}
var metrics: Array[Dictionary] = []
var reactions := 0
var jumps := 0
var hits := 0
var warm := true
var projectiles := 0
var effects := 0
var near_cap_frames := 0
var draws := PackedFloat64Array()
var frames := PackedFloat64Array()
var process_ms := PackedFloat64Array()
var physics_ms := PackedFloat64Array()
var bolts := PackedFloat64Array()
var particles := PackedFloat64Array()
var gpu_ms := PackedFloat64Array()
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	studio.mount(self)
	studio.game.run.feedback.connect(_event)
	physics_frame.connect(_drive)
	for mode: String in CASES:
		await _measure(mode)
	var folder := ProjectSettings.globalize_path("res://build/phase-6/qa")
	DirAccess.make_dir_recursive_absolute(folder)
	var output := {"engine": Engine.get_version_info().string, "cpu": OS.get_processor_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(), "viewport": str(root.size), "physics_hz": Engine.physics_ticks_per_second,
		"target_fps": Engine.max_fps, "scenarios": metrics}
	var file := FileAccess.open(folder.path_join("benchmark.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(output, "  "))
	file.close()
	studio.game.free()
	await process_frame
	print("BENCHMARK RESULT scenarios=%d failed=%d" % [metrics.size(), errors])
	quit(1 if errors else 0)

func _setup_case() -> void:
	match which:
		"normal", "replay": studio.setup("normal", 72 + rounds)
		"dense", "chain", "boss", "stress": studio.setup(which, 72 + rounds)
		"multi": studio.setup("large", 72, PackedStringArray(["split", "fusion", "ricochet", "echo"]))

func _event(key: StringName, _pos: Vector2, _amount: int) -> void:
	if not warm:
		reactions += int(key == &"reaction")
		jumps += int(key == &"jump")
		hits += int(key == &"return_hit")

func _drive() -> void:
	if not driving or (which == "replay" and rounds >= REPLAY_ROUNDS):
		return
	var g := studio.game
	var r := g.run
	if which == "replay":
		for i: int in range(29):
			if not _restart_if_needed():
				return
			studio.step()
	elif which == "stress":
		_refill_stress(r)
	elif which == "chain" and r.elapsed >= 81.5:
		rounds += 1
		_setup_case()
	if not _restart_if_needed():
		return
	studio.pilot()
	tick_id += 1

func _restart_if_needed() -> bool:
	var r := studio.game.run
	if r.state in [RunSession.State.WON, RunSession.State.LOST]:
		simulated += r.elapsed
		outcomes["won" if r.state == RunSession.State.WON else "lost"] += 1
		rounds += 1
		if which == "replay" and rounds >= REPLAY_ROUNDS:
			return false
		_setup_case()
	return true

# Synthetic render/physics ceiling only. Promo and release code do not call this.
func _refill_stress(r: RunSession) -> void:
	r.grace = 2.0
	while r.field.hostile.size() < r.balance.hostile_limit:
		var n := r.field.hostile.size() + tick_id
		r.field.incoming(Vector2.from_angle(n * 2.39996) * (385 + n % 60), n % 4)
	while r.field.returned.size() < r.balance.return_limit:
		var n := r.field.returned.size() + tick_id
		var axis := Vector2.from_angle(n * 2.39996)
		var p := r.field._take(axis * (130 + n % 190), axis.rotated(0.38) * r.balance.outbound_speed[n % 4], n % 4, 2)
		p.bounces = 1
		p.native_pulse = n % 4 == AmmoInventory.Energy.PULSE
		r.field._register(p, Loadout.Volley.new())
	while studio.game.arena.fx.active.size() < r.balance.effect_limit:
		var p := Vector2.from_angle((studio.game.arena.fx.active.size() + tick_id) * 1.78) * 310
		studio.game.arena.fx.burst(p, Ink.TEAL, 8, 36, true)

func _measure(mode: String) -> void:
	print("PROFILE_STAGE ", mode)
	which = mode
	driving = false
	warm = true
	rounds = 0
	tick_id = 0
	simulated = 0.0
	outcomes = {"won": 0, "lost": 0}
	_setup_case()
	driving = true
	for i: int in range(200):
		await process_frame
	if mode == "replay":
		while rounds < 1:
			await process_frame
	# Compare the same freshly initialized scenario at both memory checkpoints.
	driving = false
	studio.game.set_physics_process(false)
	rounds = 0
	_setup_case()
	for i: int in range(8):
		await process_frame
	_clear_samples()
	var before := _memory()
	outcomes = {"won": 0, "lost": 0}
	simulated = 0.0
	var milestones: Array[Dictionary] = []
	var sampled_round := -1
	reactions = 0
	jumps = 0
	hits = 0
	near_cap_frames = 0
	projectiles = 0
	effects = 0
	warm = false
	driving = true
	studio.game.set_physics_process(true)
	var last := Time.get_ticks_usec()
	while (which == "replay" and rounds < REPLAY_ROUNDS) or (which != "replay" and frames.size() < SAMPLES):
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) * 0.001)
		last = now
		process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
		physics_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var r := studio.game.run
		if mode == "replay" and sampled_round != rounds and r.active() and r.elapsed >= 0.5 and r.elapsed < 2.0:
			sampled_round = rounds
			milestones.append({"round": rounds + 1, "sim_s": r.elapsed, "memory": _memory()})
		var b := r.field.hostile.size() + r.field.returned.size()
		var f := studio.game.arena.fx.active.size()
		bolts.append(b)
		particles.append(f)
		projectiles = maxi(projectiles, b)
		effects = maxi(effects, f)
		near_cap_frames += int(b >= 105 and f >= 80)
	driving = false
	studio.game.set_physics_process(false)
	var result := {"case": mode, "frames": frames.size(), "fps_mean": 0.0,
		"frame_ms": _dist(frames), "process_ms": _dist(process_ms), "physics_ms": _dist(physics_ms), "draw_calls": _dist(draws),
		"live_projectiles": _dist(bolts), "live_fx": _dist(particles), "near_cap_frames": near_cap_frames,
		"return_hits": hits, "jump_hits": jumps, "chain_reactions": reactions, "memory_active": _memory(),
		"rounds_finished": int(outcomes.won) + int(outcomes.lost), "simulated_finished_seconds": simulated, "results": outcomes.duplicate()}
	result["gpu_ms"] = _dist(gpu_ms)
	var over8 := 0
	var over16 := 0
	var sum := 0.0
	for ms: float in frames:
		sum += ms
		over8 += int(ms > 1000.0/120)
		over16 += int(ms > 1000.0/60)
	result["over8_fraction"] = float(over8)/frames.size()
	result["over16_fraction"] = float(over16)/frames.size()
	result.fps_mean = 1000.0 * frames.size() / sum
	if mode == "replay":
		result["round_start_samples"] = milestones
	_clear_samples()
	warm = true
	rounds = 0
	_setup_case()
	for i: int in range(10):
		await process_frame
	var after := _memory()
	result["memory_before"] = before
	result["memory_after"] = after
	result["static_delta_bytes"] = after.static_bytes - before.static_bytes
	result["object_delta"] = after.objects - before.objects
	metrics.append(result)
	if (mode == "chain" and reactions == 0) or (mode == "stress" and near_cap_frames < SAMPLES / 2) or (mode == "replay" and result.rounds_finished != REPLAY_ROUNDS):
		errors += 1
	print("BENCH case=%s fps=%.2f p95=%.3f p99=%.3f bolts=%d fx=%d chain=%d rounds=%d" % [mode, result.fps_mean, result.frame_ms.p95, result.frame_ms.p99, projectiles, effects, reactions, result.rounds_finished])
	studio.game.set_physics_process(true)

func _clear_samples() -> void:
	frames.clear()
	gpu_ms.clear()
	draws.clear()
	physics_ms.clear()
	process_ms.clear()
	bolts.clear()
	particles.clear()

func _memory() -> Dictionary:
	return {"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "static_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT))}

func _dist(values: PackedFloat64Array) -> Dictionary:
	var sorted := values.duplicate()
	sorted.sort()
	var n := sorted.size()
	return {"p50": sorted[ceili(n * 0.50) - 1], "p95": sorted[ceili(n * 0.95) - 1],
		"p99": sorted[ceili(n * 0.99) - 1], "max": sorted[n - 1]}
