extends SceneTree

const MAIN: PackedScene = preload("res://scenes/game/main.tscn")
const Pilot := preload("res://tests/pilot.gd")
var game: OrbitGame
var out_dir: String
var profile_path: String
var errors: int = 0

func _initialize() -> void:
	call_deferred("_probe")

func _probe() -> void:
	out_dir = ProjectSettings.globalize_path("res://build/phase-6/qa")
	DirAccess.make_dir_recursive_absolute(out_dir)
	profile_path = OS.get_temp_dir().path_join("geri-render-%d.json" % OS.get_process_id())
	game = MAIN.instantiate() as OrbitGame
	game.profile = ProfileStore.new(profile_path)
	game.fixed_seed = 9821
	root.add_child(game)
	game.set_physics_process(false)
	await _frames(14)
	await _snap("01-menu")
	game.ui.send(&"settings")
	game.ui.send(&"language")
	await _frames(18)
	await _snap("02-settings-tr")
	game.ui.send(&"language")
	game.ui.send(&"back")
	game.ui.send(&"play")
	game.run.handle(OrbitInput.Action.HOLD, Vector2.UP * 300)
	for i: int in range(160):
		game.run.tick(1.0 / 60.0)
		if game.run.shield.ammo.units > 0:
			break
	for i: int in range(28):
		game.run.tick(1.0 / 60.0)
	game.run.handle(OrbitInput.Action.MOVE, game.run.director.enemies[0].pos)
	for i: int in range(5):
		game.run.tick(1.0 / 60.0)
	await _snap("03-tutorial")
	game.run.handle(OrbitInput.Action.RELEASE, Vector2.UP * 300)
	for i: int in range(1800):
		if game.run.state == RunSession.State.CHOOSING:
			break
		_fast_step()
	await _frames(20)
	await _snap("04-power")
	for i: int in range(6500):
		if game.run.elapsed >= 71.0:
			break
		_fast_step()
	if game.run.elapsed < 70:
		errors += 1
		printerr("Late-wave render fixture did not reach wave four.")
	await _frames(8)
	await _snap("05-arena")
	root.size = Vector2i(390, 850)
	await _frames(9)
	await _snap("06-tall")
	root.size = Vector2i(690, 820)
	await _frames(9)
	await _snap("07-tablet")
	root.size = Vector2i(450, 800)
	game.run.pause()
	await _frames(16)
	await _snap("08-pause")
	game.run.resume()
	await _frames(8)
	await _measure()
	game.set_physics_process(false)
	for i: int in range(8200):
		if game.run.director.wave == 4 and not game.run.field.hostile.is_empty():
			break
		_fast_step()
	await _snap("09-boss")
	for i: int in range(2500):
		if game.run.state in [RunSession.State.WON, RunSession.State.LOST]:
			break
		_fast_step()
	await _frames(18)
	await _snap("10-result")
	if game.run.state != RunSession.State.WON:
		errors += 1
	game.free()
	for ext: String in ["", ".bak", ".new"]:
		if FileAccess.file_exists(profile_path + ext):
			DirAccess.remove_absolute(profile_path + ext)
	await _frames(12)
	print("RENDER RESULT failed=%d" % errors)
	quit(1 if errors else 0)

func _frames(number: int) -> void:
	for i: int in range(number):
		await process_frame

func _snap(filename: String) -> void:
	game.ui.hud.queue_redraw()
	game.arena.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(out_dir.path_join(filename + ".png")) != OK:
		printerr("Capture failed: " + filename)
		errors += 1

func _fast_step() -> void:
	if game.run.state == RunSession.State.PAUSED:
		game.run.resume()
	Pilot.play(game.run)
	game.run.tick(1.0 / 60.0)
	game.arena.fx.step(1.0 / 60.0)

func _measure() -> void:
	game.set_physics_process(true)
	var times: Array[float] = []
	var process_ms: Array[float] = []
	var physics_ms: Array[float] = []
	var calls: Array[float] = []
	var peak := 0
	var particles := 0
	var last := Time.get_ticks_usec()
	var start_time := game.run.elapsed
	for i: int in range(900):
		if game.run.state == RunSession.State.PAUSED:
			game.run.resume()
		Pilot.play(game.run)
		await process_frame
		var now := Time.get_ticks_usec()
		if i >= 300:
			times.append((now - last) / 1000.0)
			process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
			physics_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
			calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			peak = maxi(peak, game.run.field.hostile.size() + game.run.field.returned.size())
			particles = maxi(particles, game.arena.fx.active.size())
		last = now
	var total := 0.0
	for interval: float in times:
		total += interval
	var result := {
		"adapter": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
		"cpu": OS.get_processor_name(), "viewport_px": str(root.size), "frames": times.size(),
		"wave": game.run.director.wave + 1, "game_seconds": [start_time, game.run.elapsed],
		"fps_mean": 1000.0 * times.size() / total, "frame_ms_p50": percentile(times, 0.5),
		"frame_ms_p95": percentile(times, 0.95), "frame_ms_max": times.max(),
		"process_ms_p95": percentile(process_ms, 0.95), "physics_ms_p95": percentile(physics_ms, 0.95),
		"draw_calls_p50": percentile(calls, 0.5), "draw_calls_p95": percentile(calls, 0.95),
		"peak_bolts": peak, "peak_fx": particles, "memory_static_bytes": Performance.get_monitor(Performance.MEMORY_STATIC)
	}
	var file := FileAccess.open(out_dir.path_join("desktop-profile.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	print("NATIVE PROFILE " + JSON.stringify(result))

func percentile(samples: Array[float], fraction: float) -> float:
	samples.sort()
	return samples[clampi(ceili(samples.size() * fraction) - 1, 0, samples.size() - 1)]
