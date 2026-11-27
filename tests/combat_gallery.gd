extends SceneTree

const PILOT := preload("res://tests/station_pilot.gd")
var game: OrbitGame
var view: SubViewport
var output: String

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	output = OS.get_environment("VOLLEY_QA_OUT")
	if output.is_empty(): output = ProjectSettings.globalize_path("res://build/phase-10/0.10.1/qa/gallery")
	DirAccess.make_dir_recursive_absolute(output)
	view = SubViewport.new()
	view.size = Vector2i(1080,1920)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game = preload("res://scenes/game/main.tscn").instantiate()
	game.developer_preview = true
	game.profile = ProfileStore.new("")
	view.add_child(game)
	game.set_physics_process(false)
	game._command(&"play")
	var baseline: bool = ProjectSettings.get_setting("application/config/version")=="0.9.1"
	for n: int in [1,270]:
		var r := game.run
		r.course = Career.encounter(n)
		r.weapons.assign(["pulse"] if n==1 else ["pulse","plasma","railgun"])
		r.modules.assign([] if n==1 else ["orbit_shield","barrier"])
		r.start(49100+n,false)
		var pilot := PILOT.new()
		for i: int in 500:
			if r.state==RunSession.State.PAUSED: r.resume()
			pilot.play(r)
			r.tick(1.0/60)
			if i % 4==0: await process_frame
			if i>145 and not r.field.shots.is_empty() and r.station.firing and not r.director.enemies.is_empty():
				break
		await shot("level-%03d"%n)
		if n==270 and not baseline:
			for i: int in 2600:
				pilot.play(r)
				r.tick(1.0/60)
				if i%24==0: await process_frame
				if r.director.enemies.size()>=9: break
			await shot("crossfire")
			for style: int in 3:
				game.arena.set("art_direction",style)
				await shot("ordnance-study-%d"%style)
			game.arena.set("art_direction",0)
			game.profile.data.quality="low"
			game.profile.data.effects=false
			game._apply_settings()
			await shot("crossfire-low")
			game.profile.data.quality="standard"
			game.profile.data.effects=true
			game._apply_settings()
	if baseline:
		game.queue_free()
		await process_frame
		quit()
		return
	for id: String in StationController.CATALOG.weapons:
		var r := game.run
		r.course = Career.encounter(1)
		r.weapons = [id]
		r.modules = []
		r.start(61701,false)
		r.director.formation([],1,0,0,3,1,0)
		var ship := r.director.spawn(WaveDirector.HEAVY,Vector2(297,-181))
		ship.health=2000
		ship.max_health=2000
		r.director.spawn(WaveDirector.SHOOTER,Vector2(320,-219))
		var captured:=false
		for step: int in 210:
			if r.state==RunSession.State.PAUSED: r.resume()
			if not r.station.holding: r.handle(OrbitInput.Action.HOLD,ship.pos)
			r.tick(1.0/60)
			var live:=not r.field.shots.is_empty() or (id=="beam" and r.station.beam_target!=null) or (id=="tesla" and not game.arena.arcs.is_empty())
			if r.station.fired>0 and r.station.firing and live and await shot("weapon-"+id,true):
				captured=true
				break
		if not captured:
			printerr("No live firing frame for ",id)
			quit(1)
			return
	for locale: String in ["en","tr"]:
		game.profile.data.language=locale
		TranslationServer.set_locale(locale)
		game.run.return_to_menu()
		game.ui.overlay.career.gear_tab="modules"
		game.ui.overlay.career.gear_page=3
		game.ui.overlay.career.selected="interceptors"
		game.ui.overlay.render(&"arsenal",false)
		await shot("modules-"+locale)
		game._command(&"play")
		game.run.weapons=["pulse"]
		game.run.modules=["multi_shot"]
		game.run.tuning={"pulse":1}
		game.run.start(49101,false)
		game.run._offer()
		await shot("evolution-"+locale)
	game.queue_free()
	await process_frame
	print("SCENE captures complete")
	quit()

func shot(stem: String, require_fire: bool = false) -> bool:
	game.arena.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if require_fire and (not game.run.active() or not game.run.station.firing or game.ui.overlay.visible): return false
	var picture := view.get_texture().get_image()
	if picture.save_png(output+"/"+stem+".png")!=OK:
		quit(1)
		return false
	return true
