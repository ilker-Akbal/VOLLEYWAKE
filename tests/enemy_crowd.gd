extends SceneTree

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var game: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	game.developer_preview = true
	root.add_child(game)
	var probe := preload("res://scripts/qa/crowd_probe.gd").new()
	game.add_child(probe)
	probe.begin(game,"res://build/phase-9/0.9.1/qa/enemy-crowd-desktop.json")
	var ok: bool = await probe.completed
	print("ENEMY CROWD cases=4 failed=",int(not ok))
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)
