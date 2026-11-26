extends SceneTree

const RULES: GameBalance = preload("res://resources/balance/arcade.tres")
const Pilot := preload("res://tests/pilot.gd")

func _initialize() -> void:
	call_deferred("_run")

func _round(seed_value: int) -> int:
	var sim := RunSession.new(RULES)
	sim.start(seed_value, false)
	for i: int in range(8400):
		Pilot.play(sim)
		sim.tick(1.0 / 60)
		if sim.field.hostile.size() > RULES.hostile_limit or sim.field.returned.size() > RULES.return_limit:
			return -1
		if sim.state in [RunSession.State.WON, RunSession.State.LOST]:
			return roundi(sim.elapsed)
	return -1

func _run() -> void:
	_round(0)
	var initial_objects := Performance.get_monitor(Performance.OBJECT_COUNT)
	var initial_memory := Performance.get_monitor(Performance.MEMORY_STATIC)
	var seconds := 0
	var failed := false
	for i: int in range(1, 101):
		var duration := _round(i)
		if duration < 0:
			failed = true
			break
		seconds += duration
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT) - initial_objects)
	var growth := int(Performance.get_monitor(Performance.MEMORY_STATIC) - initial_memory)
	failed = failed or objects > 2 or growth > 262144
	print("SOAK rounds=100 sim_seconds=%d object_delta=%d static_bytes_delta=%d failed=%d" % [seconds, objects, growth, int(failed)])
	quit(1 if failed else 0)
