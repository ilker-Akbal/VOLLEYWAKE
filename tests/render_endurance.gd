extends SceneTree

const MAIN := preload("res://scenes/game/main.tscn")
const Pilot := preload("res://tests/pilot.gd")
var samples: Array[Dictionary] = []
var counters := {"rounds":0,"picks":0,"hangar":0,"equip":0,"achievements":0,"pauses":0}
var frames: Array[float] = []

func _initialize() -> void: call_deferred("exercise")

func snapshot(elapsed: float) -> void:
	frames.sort()
	samples.append({"elapsed":elapsed,"p50_ms":frames[ceili(frames.size()*0.5)-1],"p95_ms":frames[ceili(frames.size()*0.95)-1],"p99_ms":frames[ceili(frames.size()*0.99)-1],"max_ms":frames[-1],"frames":frames.size(),"static":Performance.get_monitor(Performance.MEMORY_STATIC),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)})
	frames.clear()

func exercise() -> void:
	var game: OrbitGame = MAIN.instantiate()
	var path := OS.get_temp_dir().path_join("geri-render-%d.json"%OS.get_process_id())
	game.profile = ProfileStore.new(path)
	game.profile.data.trained = true
	game.profile.save()
	game.fixed_seed = 72
	root.add_child(game)
	game.set_physics_process(false)
	var start := Time.get_ticks_usec()
	var last := start
	var next_window := 30.0
	var elapsed := 0.0
	print("PROFILE_STAGE rendered_game_audio_ui")
	while elapsed < 300:
		var run := game.run
		if run.state == RunSession.State.MENU:
			game._command(&"hangar")
			counters.hangar += 1
			game.ui.overlay.collection._tab("core")
			var look := "core_solar" if counters.hangar%2 == 0 else "core_cyan"
			game.ui.overlay.collection._select(look)
			if look not in game.profile.data.owned: game._command(&"buy",look)
			game._command(&"equip_item",look)
			counters.equip += int(game.profile.data.selected.core == look)
			await process_frame
			game._command(&"back")
			game._command(&"achievements")
			counters.achievements += 1
			await process_frame
			game._command(&"back")
			game._command(&"play")
			game._command(&"pause")
			counters.pauses += 1
			await process_frame
			game._command(&"resume")
		elif run.state in [RunSession.State.WON,RunSession.State.LOST]:
			counters.rounds += 1
			game._command(&"menu")
		else:
			for step: int in range(12):
				if run.state == RunSession.State.CHOOSING:
					counters.picks += 1
					break
				if not run.active(): break
				Pilot.play(run)
				run.tick(1.0/60)
			if run.state == RunSession.State.CHOOSING:
				await process_frame
				game._command(&"pick",0)
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now-last)/1000.0)
		last=now
		elapsed=(now-start)/1000000.0
		if elapsed >= next_window:
			snapshot(elapsed)
			next_window+=30
	var persisted := ProfileStore.new(path)
	var passed: bool = counters.rounds >= 4 and counters.picks > 4 and persisted.data.runs >= counters.rounds
	var file:=FileAccess.open("res://build/phase-6/qa/render-endurance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"wall_seconds":elapsed,"counters":counters,"samples":samples,"passed":passed},"  "))
	file.close()
	game.free()
	for suffix: String in ["",".bak",".new",".intent"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("RENDER ENDURANCE ",JSON.stringify(counters)," passed=",passed)
	quit(0 if passed else 1)
