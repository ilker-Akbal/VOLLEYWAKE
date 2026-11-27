extends SceneTree

const PILOT := preload("res://tests/station_pilot.gd")
var pilot := PILOT.new()
var game: OrbitGame
var reference := ""
var samples: Array[Dictionary]=[]
var failed := false
var ticking := false
var fixed_steps := 0

func _initialize() -> void: call_deferred("exercise")

func _physics_process(delta: float) -> bool:
	if ticking and fixed_steps<420:
		pilot.play(game.run, "priority", game)
		game.run.tick(delta)
		fixed_steps+=1
	return false

func exercise() -> void:
	game=preload("res://scenes/game/main.tscn").instantiate()
	game.developer_preview=true
	game.profile=ProfileStore.new("")
	root.add_child(game)
	game.set_physics_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	game._command(&"play")
	for quality: String in ["low","standard","high"]:
		for hz: int in [30,60,120]:
			game.desktop_cap=hz
			game.profile.data.quality=quality
			game._apply_settings()
			Engine.max_fps=hz
			game.run.course=Career.encounter(278)
			game.run.weapons=["pulse","railgun","gatling"]
			game.run.modules=["orbit_shield","drone"]
			game.run.start(77271,false)
			fixed_steps=0
			ticking=true
			var restarts := 0
			var times: Array[float]=[]
			var last:=Time.get_ticks_usec()
			while fixed_steps<420:
				await process_frame
				var now:=Time.get_ticks_usec()
				if game.run.state==RunSession.State.PAUSED or Engine.max_fps!=hz:
					restarts+=1
					if restarts>3:
						failed=true
						break
					# Discard the interrupted interval and repeat this case from its original seed.
					game.run.start(77271,false)
					Engine.max_fps=hz
					fixed_steps=0
					times.clear()
					last=now
					continue
				if fixed_steps>=60: times.append((now-last)*0.001)
				last=now
			ticking=false
			times.sort()
			var r:=game.run
			var digest:=var_to_str([r.health,r.kills,r.rng.state,r.station.fired,r.field.impacts,r.criticals,r.station.weapons,r.field.shots.size(),r.sector,r.elapsed]).sha256_text()
			if reference.is_empty(): reference=digest
			failed=failed or reference!=digest or times.is_empty() or pilot.presses<2 or pilot.lifts<1 or pilot.drags<1 or r.field.discharges<1
			if not times.is_empty():
				var expected := 1000.0/hz
				failed = failed or absf(times[times.size()/2]-expected)>expected*0.18 or Engine.max_fps!=hz
			if not times.is_empty(): samples.append({"interrupted_windows":restarts,"quality":quality,"cap":hz,"frames":times.size(),"state":r.state,"elapsed":r.elapsed,"observed_cap":Engine.max_fps,"p50_ms":times[floori(times.size()*0.5)],"p95_ms":times[floori(times.size()*0.95)],"salvos":r.station.fired,"presses":pilot.presses,"drags":pilot.drags,"releases":pilot.lifts,"digest":digest})
	var f:=FileAccess.open("res://build/phase-10/0.10.1/qa/render-matrix.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"device":RenderingServer.get_video_adapter_name(),"window":str(root.size),"physics_steps":420,"rows":samples},"  "))
	f.close()
	game.queue_free()
	await process_frame
	print("RENDER MATRIX cases=%d failed=%d"%[samples.size(),int(failed)])
	quit(1 if failed else 0)
