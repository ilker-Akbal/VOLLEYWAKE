extends SceneTree

# The takes use ordinary campaign waves and the same hold/drag/release pilot as the balance suite.
const PILOT := preload("res://tests/station_pilot.gd")
const RULES := preload("res://resources/balance/arcade.tres")
const CATALOG := preload("res://resources/balance/arsenal.tres")
const TICKS := 300
var game: OrbitGame
var out := ""
var failed := false

func _initialize() -> void: call_deferred("exercise")

func setup(r: RunSession, gun: String, recipe: String, level: int, seed_value: int) -> void:
	r.course=Career.encounter(level)
	r.weapons=[gun]
	r.modules=[]
	r.tuning={gun:3 if recipe!="" else 0}
	r.permanent={"core_health":12}
	if recipe!="":
		r.modules=[CATALOG.evolutions[recipe].module]
		if recipe=="armada": r.weapons.append("pulse")
		if recipe=="hyper_rail": r.weapons.append("gatling")
	r.start(seed_value,false)
	if recipe!="":
		r._offer()
		var slot:=r.choices.find(recipe)
		if slot>=0: r.select(slot)
		else: failed=true

func tick(r: RunSession, pilot: RefCounted) -> void:
	choose(r)
	if r.active() and r.station.evolved("hyper_rail") and not r.director.enemies.is_empty():
		var target: OrbitEnemy
		var best := -INF
		for e: OrbitEnemy in r.director.enemies:
			if e.health<=0: continue
			var ray:=e.pos.normalized()
			var rear:=r.field.ray_target(e.pos+ray*2,ray,210,r.director,e)
			var score:=e.health*0.001+float(e.fracture)*2
			if rear: score+=8
			if e==r.station.target: score+=1.4
			if score>best:
				target=e
				best=score
		if target:
			if r.station.holding: pilot.drag(r,target.pos)
			else: pilot.touch(r,target.pos,true)
	else: pilot.play(r)
	r.tick(1.0/60)
	choose(r)

func choose(r: RunSession) -> void:
	if r.state==RunSession.State.CHOOSING:
		for id: String in r.choices:
			if CATALOG.modules.has(id) or r.station.weapons.has(id):
				r.select(r.choices.find(id))
				break
		if r.state==RunSession.State.CHOOSING: r.select(0)

func value(r: RunSession, recipe: String) -> int:
	return r.station.fired if recipe.is_empty() else int(r.station.systems.activations.get(recipe,0))

func find_take(gun: String, recipe: String) -> Dictionary:
	for level: int in [270,180,240,300,120,60]:
		for salt: int in [49100,55000,61700,30300]:
			var r:=RunSession.new(RULES)
			var pilot:=PILOT.new()
			setup(r,gun,recipe,level,salt+level)
			var start := -1
			var first := 0
			for i: int in 7000:
				var prior:=value(r,recipe)
				tick(r,pilot)
				if not r.active() and r.state!=RunSession.State.CHOOSING: break
				if start<0 and i>=175 and value(r,recipe)>prior and r.station.firing:
					first=i
					start=i-90
				if start>=0 and i==start+TICKS:
					return {"weapon":gun,"recipe":recipe,"level":level,"seed":salt+level,"start_tick":start,"witness_tick":first,"ticks":TICKS}
	return {}

func save_data(stem: String, data: Variant) -> void:
	var f:=FileAccess.open(out+"/"+stem+".json",FileAccess.WRITE)
	if f==null: failed=true;return
	f.store_string(JSON.stringify(data,"  "))
	f.close()

func exercise() -> void:
	out=OS.get_environment("VOLLEY_REEL_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	if "--plan" in OS.get_cmdline_user_args():
		var takes: Array[Dictionary]=[]
		for evolved: bool in [false,true]:
			for gun: String in ArsenalSpec.WEAPON_ORDER:
				var recipe: String=""
				if evolved:
					for id: String in CATALOG.evolutions:
						if CATALOG.evolutions[id].weapon==gun: recipe=id;break
				var take:=find_take(gun,recipe)
				if take.is_empty():
					printerr("NO TAKE ",gun," ",recipe)
					failed=true
				else:
					takes.append(take)
					print("PLANNED ",gun," ",recipe," ",take.witness_tick)
		save_data("takes",takes)
		quit(int(failed))
		return
	game=preload("res://scenes/game/main.tscn").instantiate()
	game.developer_preview=true
	game.profile=ProfileStore.new("")
	root.add_child(game)
	game.set_physics_process(false)
	game._command(&"play")
	# Offscreen evidence uses a fixed layout and scripted pointers. Desktop focus changes
	# from another application must not interrupt recording. Shipping lifecycle tests use the real window.
	game.initialized=false
	if "--boss" in OS.get_cmdline_user_args():
		await boss_stills()
	elif "--stills" in OS.get_cmdline_user_args():
		await campaign_stills()
	else:
		var plan:=FileAccess.open(out+"/takes.json",FileAccess.READ)
		if not plan: quit(1);return
		var takes: Array=JSON.parse_string(plan.get_as_text())
		var key:=OS.get_environment("VOLLEY_TAKE")
		var found:=false
		for take: Dictionary in takes:
			var id:=str(take.recipe) if take.recipe!="" else str(take.weapon)
			if id==key:
				found=true
				await film(take,id)
				break
		if not found: failed=true
	game.queue_free()
	await process_frame
	quit(int(failed))

func film(take: Dictionary, id: String) -> void:
	var r:=game.run
	var pilot:=PILOT.new()
	game.audio.audible=false
	setup(r,take.weapon,take.recipe,take.level,take.seed)
	for i: int in int(take.start_tick): tick(r,pilot)
	game.arena.fx.clear()
	game.arena.arcs.clear()
	game.arena.bursts.clear()
	game.audio.audible=true
	var initial:=value(r,take.recipe)
	var first_shots:=r.station.fired
	var active_frames:=0
	var max_beam:=0.0
	var first_frame:=Engine.get_frames_drawn()
	var snapshot:=false
	var wall_start:=Time.get_ticks_usec()
	for frame: int in TICKS/2:
		# Let the real audio mixer and SFX priority/cooldown clock advance in sync with the take.
		var until := wall_start+roundi(frame*1000000.0/30)-Time.get_ticks_usec()
		if until>1000: OS.delay_msec(until/1000)
		for substep: int in 2: tick(r,pilot)
		game.ui.hud.queue_redraw()
		game.arena.queue_redraw()
		await RenderingServer.frame_post_draw
		if not r.active() or game.ui.overlay.visible:
			printerr("Unrecordable overlay ",id," frame ",frame)
			failed=true;return
		if r.station.firing: active_frames+=1
		max_beam=maxf(max_beam,r.station.beam_end.distance_to(r.station.beam_origin) if r.station.beam_target else 0)
		var live:=r.station.beam_target!=null if take.weapon=="beam" else (not game.arena.arcs.is_empty() if take.weapon=="tesla" else false)
		for bolt: EnergyBolt in r.field.shots:
			if bolt.weapon==take.weapon and bolt.pos.length()>145 and bolt.pos.length()<440: live=true
		if take.recipe=="armada" and r.station.systems.squad_left>0: live=true
		if not snapshot and r.station.firing and live and value(r,take.recipe)>initial:
			snapshot=root.get_texture().get_image().save_png(out+"/"+id+".png")==OK
	var changes:=value(r,take.recipe)-initial
	failed=failed or not snapshot or changes<1 or active_frames<20 or r.station.fired<=first_shots or (take.weapon=="beam" and max_beam<30)
	save_data(id,{"take":take,"movie_start":first_frame,"frames":TICKS/2,"state":"playing","firing_frames":active_frames,"main_salvos":r.station.fired-first_shots,"activation_delta":changes,"max_contact_beam":max_beam,"passed":not failed})
	print("FILMED ",id," ",changes," ",active_frames," passed=",not failed)

func campaign_stills() -> void:
	var rows: Array[Dictionary]=[]
	for level: int in [1,120,270]:
		var r:=game.run
		var pilot:=PILOT.new()
		r.course=Career.encounter(level)
		r.weapons=["pulse"] if level==1 else ["pulse","railgun","plasma"]
		r.modules=[] if level==1 else ["orbit_shield","barrier"]
		r.tuning={}
		r.permanent={}
		r.start(49100+level,false)
		game.arena.fx.clear()
		game.arena.fx.rng.seed=49100+level
		var success:=false
		for i: int in 4200:
			tick(r,pilot)
			if i%2==1:
				await RenderingServer.frame_post_draw
			if i>(160 if level==1 else 500) and r.station.firing and r.field.shots.size()>0 and r.director.enemies.size()>=(1 if level==1 else 3):
				game.ui.hud.queue_redraw()
				game.arena.queue_redraw()
				await RenderingServer.frame_post_draw
				success=r.active() and not game.ui.overlay.visible and root.get_texture().get_image().save_png(out+"/level-%03d.png"%level)==OK
				rows.append({"level":level,"seed":49100+level,"tick":i,"health":r.health,"enemies":r.director.enemies.size(),"shots":r.field.shots.size(),"salvos":r.station.fired,"rng":str(r.rng.state)})
				break
		if not success: failed=true
	save_data("campaign-stills",rows)

func boss_setup(r: RunSession) -> void:
	r.course=Career.encounter(10)
	r.weapons=["pulse"]
	r.modules=[]
	r.tuning={}
	r.permanent={}
	r.start(49110,false)

func boss_stills() -> void:
	var scout:=RunSession.new(RULES)
	boss_setup(scout)
	var pilot:=PILOT.new()
	var end_tick:=0
	while scout.boss_count==0 and end_tick<7500:
		tick(scout,pilot)
		end_tick+=1
	if scout.boss_count!=1: failed=true;return
	var r:=game.run
	boss_setup(r)
	pilot=PILOT.new()
	game.audio.audible=false
	for i: int in end_tick-90: tick(r,pilot)
	game.audio.audible=true
	game.arena.fx.clear()
	var trace: Array[Dictionary]=[]
	var audible_frames:=0
	for frame: int in 69:
		tick(r,pilot)
		tick(r,pilot)
		game.arena.queue_redraw()
		await RenderingServer.frame_post_draw
		for voice: AudioStreamPlayer in game.audio.voices:
			if voice.playing and voice.stream==GameAudio.SOUNDS.get(&"commander_break"):
				audible_frames+=1
				break
		if frame in [40,45,50,54,58,66]:
			var name:="boss-%d.png"%frame
			if root.get_texture().get_image().save_png(out+"/"+name)!=OK: failed=true
			trace.append({"frame":frame,"bosses":r.boss_count,"wrecks":game.arena.get("wrecks").size(),"panel_alpha":game.ui.overlay.modulate.a,"state":r.state,"image":name})
	if audible_frames<1: failed=true
	if trace.size()!=6 or int(trace[1].bosses)!=1 or float(trace[1].panel_alpha)>0.05 or float(trace[-1].panel_alpha)<0.95: failed=true
	if r.boss_count!=1 or float(GameAudio.SOUNDS.get(&"commander_break").get_length())<0.5: failed=true
	save_data("boss",{"seed":49110,"level":10,"kill_tick":end_tick,"events":trace,"sound_playing_frames":audible_frames,"sound_duration":GameAudio.SOUNDS.get(&"commander_break").get_length()})
