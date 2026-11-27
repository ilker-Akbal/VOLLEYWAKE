extends SceneTree

const MAIN := preload("res://scenes/game/main.tscn")
const MEDIA := "res://build/phase-10/0.10.1/qa/store-visual/"
var game: OrbitGame
var view: SubViewport

func _initialize() -> void: call_deferred("_capture")

func _capture() -> void:
	var target := ProjectSettings.globalize_path(MEDIA)
	DirAccess.make_dir_recursive_absolute(target)
	view = SubViewport.new()
	view.size = Vector2i(1080,1920)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game = MAIN.instantiate()
	game.developer_preview = true
	game.profile = ProfileStore.new("")
	view.add_child(game)
	game.audio.audible = false
	game.audio.music.stop()
	Engine.max_fps = 120
	for lang: String in ["en","tr"]:
		game.profile.data.language = lang
		TranslationServer.set_locale(lang)
		game._command(&"store")
		await shot("store-" + lang)
		game.ui.overlay.store._select("remove_ads")
		await shot("remove-ads-" + lang)
		game.ui.overlay.store._back()
		game.ui.overlay.store._tab("purchases")
		await shot("restore-" + lang)
		game.ui.overlay.store._tab("premium")
		await shot("costumes-" + lang)
		game._command(&"preview_store_item","core_void")
		await shot("hangar-void-" + lang)
		game._command(&"back")
	game._command(&"store")
	game.ui.overlay.store._select("starter_pack")
	var report: Array = []
	for quality: String in ["low","standard","high"]:
		game.profile.data.quality = quality
		game._apply_settings()
		game.ui.overlay.render(&"store",false)
		for i: int in 20: await process_frame
		var times: Array[float] = []
		var start := Time.get_ticks_usec()
		for i: int in 120:
			await process_frame
			var now := Time.get_ticks_usec()
			times.append((now-start)*0.001)
			start = now
		times.sort()
		report.append({"quality":quality,"frames":times.size(),"median_ms":times[60],"p95_ms":times[113],"godot_static_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC))})
	var handle := FileAccess.open(MEDIA+"store-desktop.json",FileAccess.WRITE)
	handle.store_string(JSON.stringify({"date":"2026-11-26","mode":"Windows OpenGL 1080x1920 SubViewport, 120 FPS cap, starter preview. Desktop process measurement.","device":RenderingServer.get_video_adapter_name(),"samples":report},"\t")+"\n")
	handle.close()
	print("STORE CAPTURE frames=360 screenshots=10")
	quit()

func shot(name: String) -> void:
	for i: int in 5: await process_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	if img == null or img.save_png(MEDIA + name + ".png") != OK:
		printerr("Screenshot failed: ",name)
		quit(1)

