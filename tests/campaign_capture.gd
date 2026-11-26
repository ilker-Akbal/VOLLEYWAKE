extends SceneTree

const PILOT := preload("res://tests/station_pilot.gd")
const OUT := "res://build/phase-9/qa/capture/"
var view: SubViewport
var game: OrbitGame
var index: Array[Dictionary] = []
var failed := false

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	view = SubViewport.new()
	view.size = Vector2i(1080,1920)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=preload("res://scenes/game/main.tscn").instantiate()
	game.profile=ProfileStore.new("")
	view.add_child(game)
	game.set_physics_process(false)
	game.audio.audible=false
	game.audio.music.stop()
	Engine.max_fps=120
	game.fixed_seed=49201
	await both("home")
	game._command(&"map")
	await both("map")
	game._command(&"back")
	game._command(&"play")
	var gun_bought := false
	var contact_shot := false
	var siege_shot := false
	for n: int in range(1,272):
		var r:=game.run
		var pictured:=false
		var boss_shot:=false
		for tick: int in range(11600):
			if r.state==RunSession.State.PAUSED: r.resume()
			if n==1 and r.state==RunSession.State.CHOOSING and r.level==0:
				await both("draft")
			if not pictured and n in [1,91,181,271] and r.active() and r.elapsed>9 and not r.field.shots.is_empty():
				await both("world-%02d"%(r.course.world_index+1))
				pictured=true
			if not boss_shot and n==30 and r.champion_stage and r.active() and r.director.enemies.size()>0 and r.director.enemies[0].warning>0:
				await both("boss")
				boss_shot=true
			if r.active() and (not contact_shot or not siege_shot):
				for enemy: OrbitEnemy in r.director.enemies:
					if not contact_shot and enemy.swing_melee and enemy.radius<125 and enemy.state==OrbitEnemy.State.WINDUP and enemy.warning<0.45:
						await both("melee-contact")
						contact_shot=true
					if not siege_shot and enemy.spec==WaveDirector.ARTILLERY and enemy.state==OrbitEnemy.State.WINDUP:
						await both("artillery")
						siege_shot=true
			PILOT.play(r)
			r.tick(1.0/60)
			if r.state in [RunSession.State.WON,RunSession.State.LOST]: break
		if r.state!=RunSession.State.WON or game.profile.data.cleared!=n:
			push_error("Capture progression stopped at %d elapsed %.2f health %d"%[n,r.elapsed,r.health])
			quit(1)
			return
		if n in [10,30]: await both("unlock-%d"%n)
		if n==1:
			game._command(&"upgrades")
			await both("upgrades")
			game._command(&"back")
			game._command(&"hangar")
			game._command(&"arsenal")
			game.ui.overlay.career.tab("modules")
			await both("arsenal")
			game._command(&"gear",["orbit_shield","buy",0])
			game._command(&"gear",["orbit_shield","equip",[]])
			game._command(&"menu")
		else: game._command(&"menu")
		if n==10:
			game._command(&"map")
			await both("map-progress")
			game._command(&"back")
		if n>=10 and not gun_bought and game.profile.data.credits>=310:
			if game.profile.gear_action("railgun","buy",0)=="saved":
				game.profile.gear_action("railgun","equip",game.profile.data.weapons.duplicate())
				gun_bought=true
		if n>=10 and gun_bought:
			for upgrade: String in ["weapon_damage","core_health","fire_rate"]:
				if game.profile.buy_rank(upgrade,Career.rank(game.profile.data,upgrade))=="purchased": break
		if n<271:
			game.fixed_seed=49201+n
			game._command(&"play")
		if n%5==0: await process_frame
	for lang: String in ["en","tr"]:
		language(lang)
		game.fixed_seed=88009
		game._command(&"level",270)
		await film(lang)
		game.run.pause()
		game._command(&"end_run")
		game._command(&"menu")
	var f:=FileAccess.open(OUT+"capture-index.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(index,"  "))
	f.close()
	print("CAMPAIGN CAPTURE images=%d clips=2 frames=720 failed=%d"%[index.size(),int(failed)])
	quit(1 if failed else 0)

func language(lang: String) -> void:
	game.profile.data.language=lang
	TranslationServer.set_locale(lang)
	game.ui.refresh(false)

func both(stem: String) -> void:
	for lang: String in ["en","tr"]:
		language(lang)
		await process_frame
		await RenderingServer.frame_post_draw
		var image:=view.get_texture().get_image()
		var name:=stem+"-"+lang+".png"
		if image==null or image.save_png(OUT+name)!=OK: failed=true
		index.append({"file":name,"seed":game.run.seed_value,"level":game.run.course.number,"elapsed":game.run.elapsed,"page":game.ui.overlay.shown,"cleared":game.profile.data.cleared})
	language("en")

func film(lang: String) -> void:
	var dir:=OUT+"frames/"+lang+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var r:=game.run
	# Enter the commander encounter via normal campaign combat.
	for t: int in 9000:
		if r.state==RunSession.State.PAUSED: r.resume()
		PILOT.play(r)
		r.tick(1.0/60)
		if r.champion_stage or r.state in [RunSession.State.LOST,RunSession.State.WON]: break
	if not r.active():
		push_error("Film failed to enter commander fight")
		failed=true
		return
	for i: int in 360:
		for t: int in 2:
			if r.state==RunSession.State.PAUSED: r.resume()
			PILOT.play(r)
			r.tick(1.0/60)
		game.ui.hud.queue_redraw()
		game.arena.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var image:=view.get_texture().get_image()
		image.resize(540,960,Image.INTERPOLATE_LANCZOS)
		if image.save_jpg(dir+"%04d.jpg"%i,0.94)!=OK: failed=true
