extends RefCounted

const P2 := preload("res://tests/phase_two.gd")

static func _rows(path: String, key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	while file.get_position() < file.get_length():
		var line := file.get_csv_line()
		if line.size() == 4 and line[2] == key:
			result.append(JSON.parse_string(line[3]))
	return result

static func units(check: Callable, folder: String) -> void:
	var r := P2.fresh()
	var book := PlaytestSession.new()
	book.run = r
	book.origin = "qa"
	book.open_session(folder)
	r.segment_started.connect(book.segment)
	r.state_changed.connect(book.state_changed)
	r.feedback.connect(func(key: StringName, _at: Vector2, _amount: int) -> void: book.combat(key))
	r.start(41, true)
	P2.fire(r, [0], Vector2.RIGHT * 300)
	P2.drain(r)
	r.shield.cooldown = 0.0
	P2.fire(r, [0], Vector2.UP * 300)
	P2.drain(r)
	book.tutorial_finish(true)
	var results := _rows(book.path, "first_salvo_result")
	check.call(results.size() == 1 and results[0].outcome == "miss", "The tutorial keeps the first missed volley when a later volley hits")
	var tutorial := _rows(book.path, "tutorial_complete")[0]
	check.call(tutorial.salvos == 2 and tutorial.missed_before_hit == 1 and _rows(book.path, "first_return_hit").size() == 1, "Tutorial misses come from resolved volleys")
	r.start(42, true)
	P2.fire(r, [0], Vector2.UP * 300)
	P2.drain(r)
	book.tutorial_finish(true)
	check.call(_rows(book.path, "tutorial_complete")[1].first_salvo == "hit", "A real first shot on target is recorded as a hit")
	r.start(42, false)
	var opening := _rows(book.path, "wave_start")[0]
	check.call(opening.wave == 1 and opening.salvos == 0, "Each run opens its own wave counter series")
	r.handle(OrbitInput.Action.HOLD, P2.AXIS)
	for i: int in range(r.shield.ammo.capacity):
		r.shield.ammo.store(0)
	P2.capture(r, AmmoInventory.Energy.HEAVY)
	for i: int in range(60):
		r.field.step_hostile(1.0 / 60, r.shield)
	check.call(book.overflows == 1 and book.overflow_hits == 1 and book.overflow_damage == 2, "A capacity-rejected heavy bolt is linked to actual health lost")
	r.field.incoming(Vector2.RIGHT, 0)
	r.field.step_hostile(1.0 / 60, r.shield)
	check.call(book.core_hits == 1 and book.core_damage == 2, "Grace prevents a second hit from inflating the damage denominator")
	r.grace = 0.0
	r.field.incoming(Vector2.RIGHT, 0)
	r.field.step_hostile(1.0 / 60, r.shield)
	check.call(book.core_hits == 2 and book.overflow_hits == 1 and book.core_damage == 3, "Recycled projectiles do not inherit rejection metadata")
	for i: int in range(601):
		book.frame(10000 + 16000 * i)
	book.focus(false)
	book.frame(80000000)
	book.focus(true)
	book.frame(90000000)
	book.frame(90018000)
	r.loadout.install(Loadout.CATALOG[0])
	book.close()
	var frames := _rows(book.path, "engine_frames")
	check.call(frames.size() == 2 and frames[0].count == 600 and frames[0].p95_us == 16000 and frames[0].sum_us == 9600000, "Foreground intervals report a bounded block with correct quantiles")
	check.call(frames[-1].count == 1 and frames[-1].max_us == 18000, "Closing flushes the last block and excludes the background gap")
	var outcome := _rows(book.path, "run_end")[0]
	check.call(outcome.result == "interrupted" and outcome.powers.size() == 1 and outcome.core_damage == 3, "An interrupted run retains its final measured loadout and denominators")
	var start := _rows(book.path, "session_start")[0]
	var prior_path := book.path
	book.open_session(folder)
	book.close()
	var next := _rows(book.path, "session_start")[0]
	check.call(prior_path != book.path and start.session_key.length() == 32 and start.session_key != next.session_key and start.source == "qa" and start.schema == 2, "Session keys change between opt-ins and automatic provenance is explicit")
