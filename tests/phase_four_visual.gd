extends SceneTree

const MAIN := preload("res://scenes/game/main.tscn")
const Pilot := preload("res://tests/pilot.gd")
const MEDIA := "res://build/phase-6/screens"
const QA := "res://build/phase-6/qa"
var game: OrbitGame
var metrics: Array[Dictionary] = []
var failures := 0

func _initialize() -> void:
	call_deferred("showcase")

func _wait(n: int) -> void:
	for i: int in range(n): await process_frame

func snap(id: String) -> void:
	game.arena.queue_redraw()
	game.ui.hud.queue_redraw()
	await _wait(22)
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if pic.is_empty() or pic.save_png(MEDIA.path_join(id+".png"))!=OK: failures+=1

func step() -> void:
	if game.run.state==RunSession.State.PAUSED: game.run.resume()
	Pilot.play(game.run)
	game.run.tick(1.0/60)
	game.arena.fx.step(1.0/60)

func play_until(seconds: float, limit: int=12000) -> void:
	for i: int in range(limit):
		if game.run.state in [RunSession.State.WON,RunSession.State.LOST] or game.run.elapsed>=seconds: return
		step()

func measure(label: String, hangar: bool=false, stress: bool=false) -> void:
	print("PROFILE_STAGE ", label)
	var cpu: Array[float]=[]
	var physics: Array[float]=[]
	var gpu: Array[float]=[]
	var over8 := 0
	var over16 := 0
	var times: Array[float]=[]
	var calls: Array[int]=[]
	var peak_bolts := 0
	var peak_fx := 0
	var obj_before := Performance.get_monitor(Performance.OBJECT_COUNT)
	var memory_before := Performance.get_monitor(Performance.MEMORY_STATIC)
	var last := Time.get_ticks_usec()
	for i: int in range(335):
		if hangar:
			if i%4==0:
				game._command(&"hangar")
				game.ui.overlay.collection._tab("core")
				game.ui.overlay.collection._select(["core_solar","core_arctic","core_crimson"][floori(i/4.0)%3])
			elif i%4==2: game._command(&"back")
		elif stress:
			game.arena.fx.burst(Vector2.ZERO,Ink.AQUA,36,80,true)
			game.arena.queue_redraw()
		elif game.run.state != RunSession.State.MENU:
			step()
		await process_frame
		var now := Time.get_ticks_usec()
		if i>=35:
			times.append((now-last)/1000.0)
			over8 += int(times[-1] > 1000.0/120)
			over16 += int(times[-1] > 1000.0/60)
			cpu.append(1000*Performance.get_monitor(Performance.TIME_PROCESS))
			physics.append(1000*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			if game.run.field!=null: peak_bolts=maxi(peak_bolts,game.run.field.hostile.size()+game.run.field.returned.size())
			peak_fx=maxi(peak_fx,game.arena.fx.active.size())
		last=now
	if hangar:
		game._command(&"back")
		await _wait(4)
	var total:=0.0
	for t: float in times: total+=t
	times.sort()
	calls.sort()
	cpu.sort()
	physics.sort()
	gpu.sort()
	metrics.append({"label":label,"frames":times.size(),"mean_fps":1000*times.size()/total,"p50_ms":times[149],"p95_ms":times[284],"max_ms":times[-1],"p99_ms":times[296],"over8_fraction":float(over8)/times.size(),"over16_fraction":float(over16)/times.size(),"process_p95_ms":cpu[284],"physics_p95_ms":physics[284],"gpu_p95_ms":gpu[284],"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"p95_draws":calls[284],"peak_bolts":peak_bolts,"peak_fx":peak_fx,"object_delta":Performance.get_monitor(Performance.OBJECT_COUNT)-obj_before,"static_byte_delta":Performance.get_monitor(Performance.MEMORY_STATIC)-memory_before})
	if peak_fx>game.run.base_balance.effect_limit or peak_bolts>112: failures+=1

func showcase() -> void:
	DirAccess.make_dir_recursive_absolute(MEDIA)
	DirAccess.make_dir_recursive_absolute(QA)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	game=MAIN.instantiate() as OrbitGame
	game.profile=ProfileStore.new("")
	game.fixed_seed=72
	game.playtest_folder=ProjectSettings.globalize_path("res://build/phase-6/qa-data/qa")
	game.playtest.origin="qa"
	root.add_child(game)
	game.set_physics_process(false)
	game.arena.fx.rng.seed=72
	await snap("home-en")
	await measure("home_menu")
	game.profile.data.language="tr"
	game._toggle_playtest()
	game._command(&"play")
	play_until(150)
	if game.run.state!=RunSession.State.WON or game.profile.data.crystals<MetaCatalog.price("core_solar"): failures+=1
	await snap("classic-result-tr")
	game._command(&"menu")
	await measure("hangar_open_preview_close",true)
	game._command(&"hangar")
	game.ui.overlay.collection._tab("core")
	game.ui.overlay.collection._select("core_solar")
	game._command(&"buy","core_solar")
	game._command(&"equip_item","core_solar")
	await snap("hangar-solar-tr")
	game.ui.overlay.collection._tab("equipment")
	game.ui.overlay.collection._select("phantom")
	await snap("equipment-tr")
	game._command(&"back")
	game._command(&"achievements")
	await snap("achievements-tr")
	game._command(&"back")
	game._command(&"challenges")
	game.ui.overlay.collection._choose_mode("fusion_lab")
	await snap("challenges-tr")
	game._command(&"start_mode","prism_storm")
	play_until(7)
	await measure("prism_storm")
	game.run.pause()
	game.run.end_early()
	game._command(&"menu")
	game._command(&"start_mode","heavy_rain")
	play_until(70)
	game._command(&"menu")
	game._command(&"modes")
	game.ui.overlay.collection._choose_mode("boss_rush")
	await snap("modes-tr")
	game._command(&"start_mode","boss_rush")
	game.run.select(0)
	await measure("boss_rush_warden")
	for i: int in range(11000):
		if game.run.sector>=2 or game.run.state==RunSession.State.LOST: break
		step()
	if game.run.state==RunSession.State.CHOOSING: game.run.select(0)
	await measure("boss_rush_architect")
	await snap("boss-rush-tr")
	play_until(120)
	game._command(&"menu")
	game._command(&"start_mode","endless")
	play_until(260,25000)
	await measure("endless_advanced")
	await snap("endless-tr")
	game.run.pause()
	game.run.end_early()
	game._command(&"menu")
	game._toggle_playtest()
	# An isolated display fixture combines the exact production limits in one frame.
	game.developer_preview=true
	game.run.mode=MetaCatalog.MODES.endless
	game.run.equipment=MetaCatalog.EQUIPMENT.accumulator
	game.run.start(77,false)
	for spec: UpgradeSpec in Loadout.CATALOG:
		game.run.loadout.install(spec)
		game.run.loadout.install(spec)
	game.run.shield.ammo.capacity=game.run.capacity_with_power()
	game.arena.look={"core":"core_arctic","shield":"shield_lattice","trail":"trail_ribbon","equipment":"accumulator"}
	for i: int in range(48):
		game.run.field.incoming(Vector2.from_angle(TAU*i/48)*(200+i*3),i%4)
	for i: int in range(64):
		var bolt:=EnergyBolt.new()
		var axis:=Vector2.from_angle(TAU*i/64)
		bolt.reset(axis*(120+i*4),axis*350,i%4,2,4)
		game.run.field.returned.append(bolt)
	for i: int in range(game.run.shield.ammo.capacity): game.run.shield.ammo.store(0)
	await measure("capacity14_112_bolts_cosmetics",false,true)
	var file:=FileAccess.open(QA.path_join("phase4-render.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"adapter":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"viewport":str(root.size),"samples":metrics},"  "))
	file.close()
	game.free()
	await _wait(5)
	print("PHASE4 RENDER scenarios=%d failed=%d" % [metrics.size(),failures])
	quit(1 if failures else 0)
