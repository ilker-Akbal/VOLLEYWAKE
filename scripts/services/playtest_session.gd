class_name PlaytestSession
extends RefCounted

# One opt-in session per file. The normal profile and promo tools never open a journal.
var observed_run: WeakRef
var run: RunSession:
	get:
		return observed_run.get_ref() as RunSession if observed_run != null else null
	set(value):
		observed_run = weakref(value) if value != null else null
var file: FileAccess
var path := ""
var start_ms := 0
var segment_ms := 0
var draft_ms := -1
var background_ms := -1
var hidden_ms := 0
var sequence := 0
var segment_type := ""
var caught := false
var returned := false
var origin := "unclassified"
var salvos := 0
var hit_salvos := 0
var missed_before_hit := 0
var overflows := 0
var core_hits := 0
var overflow_hits := 0
var previous_health := 0
var core_damage := 0
var overflow_damage := 0
var first_volley: Loadout.Volley
var first_outcome := "unobserved"
var previous_frame_usec := -1
var frame_usec: Array[int] = []

func enabled() -> bool:
	return file != null

func open_session(folder: String = "user://playtests") -> bool:
	if enabled():
		return true
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var number := 1
	while true:
		path = folder.path_join("session-%04d.csv" % number)
		if not FileAccess.file_exists(path):
			var lock_status := DirAccess.make_dir_absolute(path + ".lock")
			if lock_status == OK:
				if not FileAccess.file_exists(path):
					break
				DirAccess.remove_absolute(path + ".lock")
			elif not DirAccess.dir_exists_absolute(path + ".lock"):
				return false
		number += 1
	file = FileAccess.open(path, FileAccess.WRITE)
	DirAccess.remove_absolute(path + ".lock")
	if file == null:
		return false
	start_ms = Time.get_ticks_msec()
	sequence = 0
	draft_ms = -1
	background_ms = -1
	hidden_ms = 0
	segment_type = ""
	file.store_csv_line(PackedStringArray(["elapsed_ms", "attempt", "event", "detail_json"]))
	event("session_start", {"schema": 2, "game_version": ProjectSettings.get_setting("application/config/version"), "source": origin, "session_key": Crypto.new().generate_random_bytes(16).hex_encode()})
	return true

func event(key: String, detail: Dictionary = {}) -> void:
	if enabled():
		file.store_csv_line(PackedStringArray([str(Time.get_ticks_msec() - start_ms), str(sequence), key, JSON.stringify(detail)]))
		file.flush()

func _foreground_clock() -> int:
	var now := Time.get_ticks_msec() if background_ms < 0 else background_ms
	return now - hidden_ms

func segment(tutorial: bool) -> void:
	if not enabled():
		return
	if not tutorial:
		sequence += 1
	segment_type = "tutorial" if tutorial else "run"
	segment_ms = _foreground_clock()
	draft_ms = -1
	caught = false
	returned = false
	salvos = 0
	hit_salvos = 0
	missed_before_hit = 0
	overflows = 0
	core_hits = 0
	overflow_hits = 0
	previous_health = run.health
	core_damage = 0
	overflow_damage = 0
	first_volley = null
	first_outcome = "unobserved"
	previous_frame_usec = -1
	frame_usec.clear()
	event(segment_type + "_start", {"seed": run.seed_value, "mode": run.mode.family, "rules": run.mode.id,
		"equipment": run.equipment.id, "core": run.selected_looks.core, "shield": run.selected_looks.shield, "trail": run.selected_looks.trail})
	if not tutorial and run.mode.family == &"challenges":
		event("challenge_start", {"id": run.mode.id})
	if not tutorial:
		var opening := _totals()
		opening.wave = run.stage_number()
		if run.mode.family == &"boss_rush" or run.mode.pattern == &"architect":
			opening.boss = "architect" if run.mode.pattern == &"architect" else "warden"
		event("wave_start", opening)

func _totals() -> Dictionary:
	return {"catches": run.caught_count, "salvos": salvos, "hit_salvos": hit_salvos, "perfect_catches": run.perfect_catches,
		"perfect_returns": run.perfect_returns, "chains": run.reactions, "overflows": overflows,
		"core_hits": core_hits, "overflow_hits": overflow_hits, "core_damage": core_damage, "overflow_damage": overflow_damage}

func frame(now_usec: int) -> void:
	if not enabled() or segment_type != "run" or run.state != RunSession.State.PLAYING or background_ms >= 0:
		previous_frame_usec = -1
		return
	if previous_frame_usec >= 0 and now_usec > previous_frame_usec:
		frame_usec.append(now_usec - previous_frame_usec)
	previous_frame_usec = now_usec
	if frame_usec.size() >= 600:
		_flush_frames()

func _flush_frames() -> void:
	if frame_usec.is_empty():
		return
	frame_usec.sort()
	var n := frame_usec.size()
	var total := 0
	for duration: int in frame_usec:
		total += duration
	event("engine_frames", {"count": n, "sum_us": total, "p50_us": frame_usec[ceili(n * 0.50) - 1],
		"p95_us": frame_usec[ceili(n * 0.95) - 1], "p99_us": frame_usec[ceili(n * 0.99) - 1], "max_us": frame_usec[-1]})
	frame_usec.clear()

func tutorial_finish(completed: bool) -> void:
	if enabled() and segment_type == "tutorial":
		event("tutorial_complete" if completed else "tutorial_end", {"completed": completed, "salvos": salvos,
			"missed_before_hit": missed_before_hit, "first_salvo": first_outcome})
		first_volley = null
		segment_type = ""

func combat(key: StringName) -> void:
	if not enabled() or segment_type.is_empty():
		return
	match key:
		&"fire", &"fusion_fire", &"prism_fire", &"pulse_fire":
			salvos += 1
			if segment_type == "tutorial" and salvos == 1 and not run.field.returned.is_empty():
				first_volley = run.field.returned.back().volley
				first_outcome = "pending"
				event("first_salvo", {})
		&"return_hit": hit_salvos += 1
		&"missed_return":
			if not returned:
				missed_before_hit += 1
		&"overflow": overflows += 1
		&"hurt":
			core_hits += 1
			var damage := maxi(0, previous_health - run.health)
			previous_health = run.health
			core_damage += damage
			if run.field.breach_from_overflow:
				overflow_hits += 1
				overflow_damage += damage
		&"wave":
			previous_health = run.health
			var detail := _totals()
			detail.wave = run.stage_number()
			if run.director.wave == 4:
				detail.boss = "architect" if run.director.boss_spec == WaveDirector.ARCHITECT else "warden"
			event("wave_start", detail)
	if first_volley != null and (first_volley.hits > 0 or first_volley.live == 0):
		first_outcome = "hit" if first_volley.hits > 0 else "miss"
		event("first_salvo_result", {"outcome": first_outcome})
		first_volley = null
	if not caught and key in [&"catch", &"heavy_catch", &"prism_catch", &"pulse_catch"]:
		caught = true
		event("first_catch", {"segment": segment_type, "after_ms": _foreground_clock() - segment_ms})
	if not returned and key == &"return_hit":
		returned = true
		event("first_return_hit", {"segment": segment_type, "after_ms": _foreground_clock() - segment_ms})

func state_changed() -> void:
	if not enabled():
		return
	previous_frame_usec = -1
	if run.state == RunSession.State.CHOOSING and draft_ms < 0:
		var offered := PackedStringArray()
		for power: UpgradeSpec in run.choices:
			offered.append("%s_%d" % [power.key, run.loadout.rank_of(power.key) + 1])
		draft_ms = _foreground_clock()
		event("power_offer", {"offered": offered})
	elif run.state in [RunSession.State.WON, RunSession.State.LOST] and segment_type == "run":
		_end_run("won" if run.state == RunSession.State.WON else "lost", run.end_reason)
	elif run.state == RunSession.State.MENU and segment_type == "tutorial":
		tutorial_finish(false)

func picked(key: StringName, rank: int) -> void:
	if enabled() and draft_ms >= 0:
		event("power_pick", {"key": key, "rank": rank, "dwell_ms": _foreground_clock() - draft_ms})
		draft_ms = -1

func focus(visible: bool) -> void:
	if not enabled() or visible == (background_ms < 0):
		return
	previous_frame_usec = -1
	if visible:
		hidden_ms += Time.get_ticks_msec() - background_ms
		background_ms = -1
	else:
		background_ms = Time.get_ticks_msec()
	event("foreground" if visible else "background")

func _end_run(result: String, reason: StringName) -> void:
	_flush_frames()
	var detail := _totals()
	var owned: Dictionary = {}
	for spec: UpgradeSpec in Loadout.CATALOG:
		var rank := run.loadout.rank_of(spec.key)
		if rank > 0:
			owned[String(spec.key)] = rank
	detail["powers"] = owned
	detail.merge({"result": result, "reason": reason, "wave": run.stage_number(), "seconds": snappedf(run.elapsed, 0.01),
		"score": run.score, "missed_returns": run.missed_returns + (run.field.unfinished_misses() if result == "interrupted" else 0)})
	if run.director.wave == 4:
		detail.boss = "architect" if run.director.boss_spec == WaveDirector.ARCHITECT else "warden"
	detail["mode"] = run.mode.family
	detail["rules"] = run.mode.id
	detail["boss_kills"] = run.boss_kinds.duplicate()
	detail["boss_count"] = run.boss_count
	if not run.reward.is_empty():
		detail["crystals"] = run.reward.total
		detail["achievements"] = run.reward.get("achievements", [])
		detail["opened"] = run.reward.get("opened", [])
		for id: String in run.reward.get("achievements", []): event("achievement", {"id": id})
		for id: String in run.reward.get("opened", []): event("content_unlock", {"item": id})
	if run.mode.family == &"challenges":
		event("challenge_end", {"id": run.mode.id, "cleared": result=="won", "mastery": run.mastered()})
	event("run_end", detail)
	segment_type = ""

func close() -> void:
	if not enabled():
		return
	if segment_type == "run":
		_end_run("interrupted", &"session_closed")
	elif segment_type == "tutorial":
		tutorial_finish(false)
	event("session_end")
	file.close()
	file = null
