extends SceneTree

const Studio := preload("res://tests/studio.gd")
var studio := Studio.new()
var options: Dictionary = {}
var folder := ProjectSettings.globalize_path("res://build/phase-6/captures")
var live := false
var surface: Viewport
var entries: Array[Dictionary] = []

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1] if pair.size() == 2 else "true"
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	live = options.has("live")
	surface = root
	if not live:
		var offscreen := SubViewport.new()
		offscreen.size = Vector2i(1080, 1920)
		offscreen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(offscreen)
		surface = offscreen
	studio.mount(self, surface)
	var game := studio.game
	game.profile.data.language = options.get("lang", "tr")
	TranslationServer.set_locale(game.profile.data.language)
	var selected: Array = Studio.SCENES if options.get("scene", "all") == "all" else [options.scene]
	var powers := String(options.get("powers", "")).split(",", false)
	if not live:
		game.audio.audible = false
		game.audio.music.stop()
	game.set_physics_process(live)
	game.arena.set_process(live)
	for which: String in selected:
		if which not in Studio.SCENES or not studio.setup(which, int(options.get("seed", 72)), powers, options.get("boss", "seed")):
			printerr("Invalid scenario or loadout")
			quit(2)
			return
		if options.has("hide-hud"):
			game.ui.hud.modulate.a = 0.0
			game.ui.pause_button.modulate.a = 0.0
			game.ui.pause_button.disabled = true
		if live:
			print("LIVE scene=%s seed=%d; F12 saves a portrait frame." % [which, studio.seed_value])
			root.window_input.connect(_live_input)
			return
		var found := false
		for tick: int in range(7200):
			studio.step()
			if studio.ready_to_capture():
				found = true
				break
			if not game.run.active() and game.run.state != RunSession.State.CHOOSING:
				break
		if not found:
			printerr("No authentic event for scene=%s events=%s" % [which, studio.counts])
			quit(3)
			return
		if which in ["large", "dense", "synergy", "chain"]:
			for n: int in range(8 if which in ["large", "dense"] else 3):
				studio.step()
		if not await _save(which):
			quit(4)
			return
	var manifest := "manifest.json" if selected.size() > 1 else "manifest-%s-%d.json" % [studio.scene, studio.seed_value]
	var out := FileAccess.open(folder.path_join(manifest), FileAccess.WRITE)
	out.store_string(JSON.stringify(entries, "  "))
	out.close()
	game.free()
	surface.queue_free()
	surface = null
	for i: int in range(12):
		await process_frame
	print("CAPTURE RESULT frames=%d" % entries.size())
	quit()

func _live_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F12:
		await _save("%s-live-%d" % [studio.scene, Time.get_ticks_msec()])

func _save(which: String) -> bool:
	var game := studio.game
	if not live:
		# Choose the recorded physics pose rather than the wall clock's interpolation fraction.
		for bolt: EnergyBolt in game.run.field.hostile:
			bolt.previous = bolt.pos
		for bolt: EnergyBolt in game.run.field.returned:
			bolt.previous = bolt.pos
	game.arena.queue_redraw()
	game.ui.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var shot := surface.get_texture().get_image()
	var name := "%s-%d%s.png" % [which, studio.seed_value, "-no-hud" if options.has("hide-hud") else ""]
	if shot == null or shot.save_png(folder.path_join(name)) != OK:
		return false
	var r := game.run
	entries.append({"file": name, "hud": not options.has("hide-hud"), "seed": studio.seed_value, "seconds": r.elapsed, "wave": r.director.wave + 1,
		"powers": r.loadout.ranks.duplicate(), "boss": r.director.boss_spec.kind, "captures": r.caught_count,
		"perfect_catches": r.perfect_catches, "perfect_returns": r.perfect_returns, "reactions": r.reactions,
		"events": studio.counts.duplicate(), "projectiles": r.field.hostile.size() + r.field.returned.size()})
	print("FRAME ", name, " at ", snappedf(r.elapsed, 0.01))
	return true
