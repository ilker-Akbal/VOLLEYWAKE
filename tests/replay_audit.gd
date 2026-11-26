extends SceneTree

const Studio := preload("res://tests/studio.gd")
var studio := Studio.new()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	studio.mount(self)
	studio.game.set_physics_process(false)
	var rows: Array[Dictionary] = []
	var errors := 0
	for cycle: int in range(49):
		studio.setup("normal", 72 + cycle if cycle <= 36 else 72)
		for tick: int in range(9000):
			studio.step()
			if tick % 150 == 0:
				await process_frame
			if studio.game.run.state in [RunSession.State.WON, RunSession.State.LOST]:
				break
		if studio.game.run.state not in [RunSession.State.WON, RunSession.State.LOST]:
			errors += 1
		studio.setup("normal", 72)
		for i: int in range(12):
			await process_frame
		rows.append({"round": cycle + 1, "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "static_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC))})
	for row: Dictionary in rows:
		if row.orphan_nodes > 0 or row.nodes != rows[0].nodes:
			errors += 1
	studio.game.free()
	await process_frame
	var f := FileAccess.open("res://build/phase-6/qa/replay-audit.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  "))
	f.close()
	print("REPLAY AUDIT ", rows[0], " -> ", rows[36], " -> ", rows.back(), " failed=", errors)
	quit(1 if errors else 0)
