extends SceneTree

# Remove one presentation layer at a time from the same frozen 30-ship encounter.
# This diagnostic never runs inside a player's game.
class TestFX extends ArenaFX:
	var omit := false
	func paint(canvas: Node2D) -> void:
		if not omit: super.paint(canvas)

class TestArena extends ArenaView:
	var omit_world := false
	var omit_ships := false
	var canvas_usec := 0
	func _draw() -> void:
		var begin := Time.get_ticks_usec()
		super._draw()
		canvas_usec = Time.get_ticks_usec()-begin
	func _world(world: Dictionary, center: Vector2, radius: float) -> void:
		if not omit_world: super._world(world,center,radius)
	func _ship(point: Vector2, angle: float, kind: int, factor: float, flash: float) -> void:
		if not omit_ships: super._ship(point,angle,kind,factor,flash)

func _initialize() -> void: call_deferred("measure")

func med(values: Array[float]) -> float:
	values.sort()
	return snappedf(values[values.size()/2],0.001)

func measure() -> void:
	var game: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	var original := game.get_node("Arena") as ArenaView
	original.board.free()
	original.set_script(TestArena)
	game.developer_preview = true
	game.profile = ProfileStore.new("")
	root.add_child(game)
	var arena := game.arena as TestArena
	var particles := TestFX.new()
	arena.fx = particles
	var probe := preload("res://scripts/qa/crowd_probe.gd").new()
	game.add_child(probe)
	probe.begin(game,"user://unused-profile.json")
	probe.set_physics_process(false)
	probe.set_process(false)
	for i: int in 95: probe._physics_process(1.0/60)
	arena.set_process(false)
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var rows: Array[Dictionary] = []
	for layer: String in ["all","no_sky","no_environment","no_ship_sprites","no_particles","all_repeat"]:
		game.get_node("Sky").visible = layer!="no_sky"
		arena.omit_world = layer=="no_environment"
		arena.board.visible = not arena.omit_world
		arena.omit_ships = layer=="no_ship_sprites"
		particles.omit = layer=="no_particles"
		var cpu: Array[float] = []
		var gpu: Array[float] = []
		var draw: Array[float] = []
		var calls: Array[float] = []
		var primitives: Array[float] = []
		var frame: Array[float] = []
		var last := Time.get_ticks_usec()
		for i: int in 142:
			arena.queue_redraw()
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if i>=22:
				frame.append((now-last)*0.001)
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				primitives.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
				draw.append(arena.canvas_usec*0.001)
			last=now
		rows.append({"layer":layer,"samples":120,"arena_draw_ms":med(draw),"render_cpu_ms":med(cpu),"gpu_ms":med(gpu),"frame_ms":med(frame),"draw_calls":med(calls),"primitives":med(primitives)})
	var path := OS.get_environment("VOLLEY_LAYER_OUT")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if not file: quit(1);return
	file.store_string(JSON.stringify({"hardware":RenderingServer.get_video_adapter_name(),"version":ProjectSettings.get_setting("application/config/version"),"size":str(root.size),"enemies":game.run.director.enemies.size(),"particles":particles.active.size(),"rows":rows},"  "))
	file.close()
	print("LAYER PROFILE ",rows)
	game.queue_free()
	await process_frame
	quit()
