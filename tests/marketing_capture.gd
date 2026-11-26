extends SceneTree

const MAIN := preload("res://scenes/game/main.tscn")
const Pilot := preload("res://tests/pilot.gd")
const STEP := 1.0 / 60.0
const RECIPES := "res://tools/marketing/shots.json"
var args: Dictionary = {}
var book: Dictionary
var recipe: Dictionary
var game: OrbitGame
var tick := 0
var jpeg_stream: FileAccess
var rendered_frames := 0
var events: Array[Dictionary] = []
var picks: Array[Dictionary] = []
var out: String
var viewport: Viewport
var frame := 0

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		args[pair[0]] = pair[1] if pair.size() == 2 else "true"
	call_deferred("_begin")

func _begin() -> void:
	book = JSON.parse_string(FileAccess.get_file_as_string(RECIPES))
	out = ProjectSettings.globalize_path("res://build/phase-7").path_join(args.get("folder", "capture"))
	DirAccess.make_dir_recursive_absolute(out)
	viewport = root
	if not args.has("scan"):
		var target := SubViewport.new()
		target.size = Vector2i(int(args.get("width", 1080)), int(args.get("height", 1920)))
		target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(target)
		viewport = target
	if args.has("scan") or args.has("stills"):
		var keys: Array = [args.shot] if args.has("shot") else book.keys()
		for key: String in keys:
			if not _mount(key):
				quit(2)
				return
			var limit := int(args.get("until", 10600)) if args.has("scan") else int(recipe.get("still", 0))
			while tick < limit and (game.run.active() or game.run.state == RunSession.State.CHOOSING):
				_step()
			if args.has("stills"):
				game.ui.refresh(false)
				game.arena.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var still := viewport.get_texture().get_image()
				if still == null or still.save_png(out.path_join(key+".png")) != OK:
					quit(3)
					return
			_evidence(key)
			game.free()
			await process_frame
		quit()
		return
	var key := String(args.get("shot", "their-ammo"))
	if not _mount(key):
		quit(2)
		return
	while tick < int(recipe.start):
		if not game.run.active() and game.run.state != RunSession.State.CHOOSING:
			printerr("Route ended before edit point: ", key)
			quit(4)
			return
		_step()
	events.clear()
	var fps := int(args.get("fps",30))
	if fps not in [30,60] or float(recipe.seconds) <= 0:
		quit(2)
		return
	jpeg_stream = FileAccess.open(out.path_join(key+".mjpg"),FileAccess.WRITE)
	if jpeg_stream == null:
		quit(3)
		return
	RenderingServer.frame_post_draw.connect(_record_frame)
	game.audio.audible = true
	game.audio.music.stream_paused = false
	game.audio.music.play(fmod(tick*STEP, GameAudio.TRACK.get_length()))
	game.ui.refresh(false)
	# The recording viewport has no OS focus. Gate live window input and lifecycle
	# callbacks between our fixed steps, while using the real game physics method.
	game.initialized = false
	process_frame.connect(_film)

func _mount(key: String) -> bool:
	if not book.has(key):
		printerr("Unknown shot ", key)
		return false
	recipe = book[key].duplicate(true)
	for field: String in ["mode","seed","start","still","seconds","bank"]:
		if args.has(field): recipe[field] = args[field]
	if args.has("powers"): recipe.powers = Array(String(args.powers).split(",",false))
	if args.has("looks"): recipe.looks = Array(String(args.looks).split(",",false))
	tick = 0
	events.clear()
	picks.clear()
	game = MAIN.instantiate() as OrbitGame
	game.developer_preview = true
	game.profile = ProfileStore.new("")
	game.profile.data.trained = true
	game.profile.data.language = args.get("lang","en")
	if not game.profile.data.language in ["en","tr"]: return false
	for item: String in recipe.get("looks", []):
		var slot := MetaCatalog.slot_of(item)
		if slot.is_empty(): return false
		game.profile.data.selected[slot] = item
	for id: String in recipe.get("powers", []):
		if not Loadout.CATALOG.any(func(spec: UpgradeSpec) -> bool: return spec.key == StringName(id)):
			return false
	game.fixed_seed = int(recipe.get("seed",72))
	viewport.add_child(game)
	game.set_physics_process(false)
	game.arena.set_process(false)
	game.audio.audible = false
	game.audio.music.stop()
	game.arena.fx.rng.seed = game.fixed_seed
	game.run.feedback.connect(_event)
	if recipe.has("menu"):
		game._command(StringName(recipe.menu))
		if recipe.menu == "hangar":
			game.ui.overlay.collection._tab("core")
			game.ui.overlay.collection._select("core_solar")
		else:
			game.ui.overlay.collection._choose_mode("boss_rush")
	else:
		if not MetaCatalog.MODES.has(recipe.mode): return false
		game._command(&"start_mode", String(recipe.mode))
		if args.has("hide-hud"):
			game.ui.hud.modulate.a = 0
			game.ui.pause_button.modulate.a = 0
	return true

func _event(key: StringName, _pos: Vector2, amount: int) -> void:
	if key in [&"catch",&"heavy_catch",&"prism_catch",&"pulse_catch",&"fire",&"perfect_catch",&"perfect_return",&"fusion_fire",&"echo_fire",&"split",&"reaction",&"destroy",&"boss_entry",&"boss_phase",&"jump",&"hit"]:
		events.append({"tick":tick,"event":String(key),"amount":amount})

func _step() -> void:
	tick += 1
	var run := game.run
	if run.state == RunSession.State.PAUSED: run.resume()
	if run.state == RunSession.State.CHOOSING:
		var index := 0
		var best := 999
		for i: int in range(run.choices.size()):
			var priority: int = recipe.get("powers",[]).find(String(run.choices[i].key))
			if priority >= 0 and priority < best:
				best = priority
				index = i
		picks.append({"tick":tick,"power":String(run.choices[index].key)})
		run.select(index)
	else:
		Pilot.play(run,int(recipe.get("bank",1)))
	game._physics_process(STEP)
	game.arena._process(STEP)
	if args.has("hide-hud"): game.arena.caption_left = 0

func _film() -> void:
	var fps := int(args.get("fps",30))
	if frame >= roundi(float(recipe.seconds)*fps):
		process_frame.disconnect(_film)
		RenderingServer.frame_post_draw.disconnect(_record_frame)
		jpeg_stream.close()
		_evidence(String(args.get("shot","their-ammo")))
		game.free()
		quit(0 if rendered_frames == frame else 5)
		return
	game.initialized = true
	for i: int in range(60 / fps): _step()
	game.initialized = false
	frame += 1

func _record_frame() -> void:
	if rendered_frames < frame:
		var image := viewport.get_texture().get_image()
		jpeg_stream.store_buffer(image.save_jpg_to_buffer(0.97))
		rendered_frames += 1

func _evidence(key: String) -> void:
	var file := FileAccess.open(out.path_join(key+".json"), FileAccess.WRITE)
	var record := {"shot":key,"recipe":recipe,"language":game.profile.data.language,"tick":tick,"frames":frame,"image_frames":rendered_frames,"picks":picks,"events":events,"elapsed":game.run.elapsed,"powers":{},"profile_storage":game.profile.path,"capture_only":game.developer_preview,"hud":not args.has("hide-hud"),"viewport":[viewport.get_visible_rect().size.x,viewport.get_visible_rect().size.y]}
	if game.run.loadout != null:
		record.powers = game.run.loadout.ranks
	file.store_string(JSON.stringify(record))
	file.close()
	print("CAPTURE7 ",key," tick=",tick," frames=",frame," events=",events.size())
