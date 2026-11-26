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
var origin := "unclassified"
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
	event("session_start", {"schema": 3, "game_version": ProjectSettings.get_setting("application/config/version"), "source": origin, "session_key": Crypto.new().generate_random_bytes(16).hex_encode()})
	return true

func event(key: String, detail: Dictionary = {}) -> void:
	if enabled():
		file.store_csv_line(PackedStringArray([str(Time.get_ticks_msec() - start_ms), str(sequence), key, JSON.stringify(detail)]))
		file.flush()

func _foreground_clock() -> int:
	var now := Time.get_ticks_msec() if background_ms < 0 else background_ms
	return now - hidden_ms

func segment(tutorial: bool) -> void:
	if not enabled(): return
	sequence += 1
	segment_type="run"
	segment_ms=_foreground_clock()
	draft_ms=-1
	previous_frame_usec=-1
	frame_usec.clear()
	event("run_start",{"seed":run.seed_value,"mode":run.mode.family,"rules":run.mode.id,"tutorial":run.tutorial_active or tutorial,"level":run.course.number,"weapons":run.weapons,"modules":run.modules})

func _totals() -> Dictionary:
	return {"shots":run.field.discharges,"hits":run.field.impacts,"criticals":run.criticals,"kills":run.kills,"manual_hits":run.focused_hits,"interceptions":run.field.intercepts}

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
	if enabled(): event("station_tutorial",{"draft_selected":completed,"manual_priority":run.aimed})

func combat(key: StringName) -> void:
	if enabled() and key in [&"wave",&"victory",&"boss_phase"]: event(String(key),_totals())

func state_changed() -> void:
	if not enabled(): return
	previous_frame_usec=-1
	if run.state==RunSession.State.CHOOSING and draft_ms<0:
		draft_ms=_foreground_clock()
		event("power_offer",{"offered":run.choices.duplicate()})
	elif run.state in [RunSession.State.WON,RunSession.State.LOST] and segment_type=="run":
		_end_run("won" if run.state==RunSession.State.WON else "lost",run.end_reason)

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
	detail.merge({"result":result,"reason":reason,"wave":run.sector,"seconds":snappedf(run.elapsed,0.01),"score":run.score,"weapons":run.station.weapons,"powers":run.station.powers})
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
