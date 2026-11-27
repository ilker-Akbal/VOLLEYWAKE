extends SceneTree

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var game: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	game.developer_preview = true
	root.add_child(game)
	var probe := preload("res://scripts/qa/crowd_probe.gd").new()
	game.add_child(probe)
	var output := "res://build/phase-10/0.10.1/qa/enemy-crowd-desktop.json"
	var study := OS.get_environment("VOLLEY_ART_STUDY")
	if study in ["0","1","2"]:
		game.arena.art_direction = int(study)
		output = "res://build/phase-10/0.10.1/qa/art-performance-%s.json"%study
	probe.begin(game,output)
	var ok: bool = await probe.completed
	print("ENEMY CROWD cases=4 failed=",int(not ok))
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)
