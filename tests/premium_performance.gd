extends "res://tests/fixed_load.gd"

const OUT := "res://build/phase-8a/qa"
const WINDOW := 360

func showcase() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	setup_fixed()
	var cases: Dictionary = {}
	for key: String in ["legacy","low","standard","high","mixed_high"]:
		var quality := "standard" if key=="legacy" else ("high" if key=="mixed_high" else key)
		var core_id := "core_arctic" if key=="legacy" else "core_obsidian"
		game.arena.look={"core":core_id,"shield":"shield_lattice","trail":"trail_ribbon" if key=="legacy" else "trail_line","equipment":"accumulator"}
		game.arena.quality=quality
		if key!="legacy":
			for event: StringName in PremiumArt.EVENTS:
				var index:int=PremiumArt.EVENTS[event]-2
				var row:=MetaCatalog.theme(["core_void","core_emperor","core_eclipse","core_obsidian"][index]) if key=="mixed_high" else MetaCatalog.theme(core_id)
				game.arena.fx.theme_event(row,event,Vector2.from_angle(index*1.4)*175,quality,true)
		cases[key]=await sample_case()
	var evidence: Dictionary={"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),"window":str(root.size),"frames_per_case":WINDOW,"seed":77,"cases":cases}
	var file:=FileAccess.open(OUT.path_join("premium-performance.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence,"  "))
	file.close()
	game.free()
	await process_frame
	await proof()
	var valid:=true
	for result: Dictionary in cases.values(): valid = valid and result.valid
	print("PREMIUM RENDER cases=%d valid=%s" % [cases.size(),valid])
	quit(0 if valid else 1)

func sample_case() -> Dictionary:
	var intervals: Array[float]=[]
	var calls: Array[int]=[]
	var previous:=Time.get_ticks_usec()
	for i: int in range(120+WINDOW):
		game.arena.clock=float(i)/120
		for j: int in range(88):
			game.arena.fx.active[j].left=1.0-fmod(float(i+j)/60,0.95)
		for j: int in range(4):
			if game.arena.fx.theme_count>0:
				game.arena.fx.theme_left[j]=game.arena.fx.theme_life[j]*(1.0-fmod(float(i+j*11)/45,0.9))
		game.arena.queue_redraw()
		await process_frame
		var now:=Time.get_ticks_usec()
		if i>=120:
			intervals.append((now-previous)*0.001)
			calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		previous=now
	var sum:=intervals.reduce(func(a: float,b: float) -> float: return a+b,0.0) as float
	intervals.sort()
	calls.sort()
	var run:=game.run
	var valid:=run.shield.ammo.units==14 and run.field.hostile.size()==48 and run.field.returned.size()==64 and game.arena.fx.active.size()==88
	return {"fps":1000*WINDOW/sum,"p50_ms":intervals[179],"p95_ms":intervals[341],"p99_ms":intervals[356],"max_ms":intervals[-1],"draws_p95":calls[341],"static_bytes":OS.get_static_memory_usage(),"hostile":48,"returned":64,"particles":88,"ammo_units":14,"theme_stamps":game.arena.fx.theme_count,"valid":valid}

func proof() -> void:
	var view:=SubViewport.new()
	view.size=Vector2i(1200,994)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var canvas:=ColorRect.new()
	canvas.color=Ink.SKY
	canvas.size=Vector2(view.size)
	view.add_child(canvas)
	UIKit.label(canvas,"VOLLEYWAKE",Rect2(25,10,660,58),Ink.DISPLAY,46,Ink.PAPER)
	UIKit.label(canvas,"PREMIUM COSTUMES",Rect2(725,19,445,44),Ink.MONO,23,Ink.TEAL,HORIZONTAL_ALIGNMENT_RIGHT)
	var i:=0
	for id: String in MetaCatalog.premium_ids():
		var x:=22+(i%3)*393
		var y:=75+floori(i/3.0)*226
		var preview:=CollectionPreview.new()
		preview.looks=MetaCatalog.DEFAULTS.duplicate()
		preview.looks.core=id
		preview.animated=false
		preview.t=0.35+i*0.13
		canvas.add_child(preview)
		preview.size=Vector2(848,330)
		preview.scale=Vector2.ONE*0.444
		preview.position=Vector2(x,y)
		UIKit.label(canvas,tr(id),Rect2(x,y+148,380,39),Ink.DISPLAY,32,Ink.PAPER)
		UIKit.label(canvas,"%s   ·   %d" % [tr("tier_"+MetaCatalog.rarity(id)),MetaCatalog.price(id)],Rect2(x,y+184,375,33),Ink.MONO,18,Ink.GOLD)
		i+=1
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=view.get_texture().get_image()
	pic.save_png(OUT.path_join("premium-collection.png"))
	view.free()
	game=MAIN.instantiate()
	game.profile=ProfileStore.new("")
	game.developer_preview=true
	root.add_child(game)
	game._command(&"hangar")
	game.ui.overlay.collection.preview_item("core_obsidian")
	await _wait(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join("premium-hangar.png"))
	game.free()
	await process_frame
