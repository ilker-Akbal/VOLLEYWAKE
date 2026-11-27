class_name ProfileStore
extends RefCounted

const VERSION := 4
const INITIAL := {
	"cleared": 0, "stars": {}, "credits": 0, "crystal_fraction": 0, "upgrades": {}, "gear": ["pulse"], "weapons": ["pulse"], "modules": [], "tuning": {}, "legacy": {}, "station_trained": false, "hold_trained": false,
	"commerce": PurchaseLedger.EMPTY, "version": VERSION, "revision": 0, "best": 0, "runs": 0, "wins": 0, "caught": 0, "kills": 0,
	"best_combo": 0, "music": 0.55, "sfx": 0.8, "shake": true, "haptics": true,
	"reduced_motion": false, "damage_numbers": false, "quality": "standard", "frame_rate": "default", "effects": true, "language": "en", "trained": false, "crystals": 0,
	"owned": ["sentinel", "core_cyan", "shield_arc", "trail_line"], "selected": MetaCatalog.DEFAULTS,
	"achieved": [], "challenges": {}, "records": {}, "stats": {}, "boss_types": [],
	"short_run_credit_ms": 12000, "pending": {}, "receipt": {}, "bonus_used": {}, "ad_clock": 0, "ad_transactions": {},
	"interstitial_count": 0, "interstitial_time": 0, "interstitial_last_run": ""
}
var path: String
var data: Dictionary = INITIAL.duplicate(true)
var previous: Dictionary
var last_error: Error = OK
var lock_owner := ""
func _init(location: String = "user://profile.json") -> void:
	path = location
	data.language = initial_language(OS.get_locale_language())
	if not path.is_empty():
		data = _latest()
	previous = data.duplicate(true)

static func apple_path(lane: String) -> String:
	match lane:
		"sandbox": return "user://storekit-sandbox.json"
		"xcode": return "user://storekit-xcode.json"
	return "user://profile.json"

static func player_path() -> String:
	if OS.get_name() == "iOS" and Engine.has_singleton("VolleyStoreKit"):
		var lane := int(Engine.get_singleton("VolleyStoreKit").call("profileLane"))
		return apple_path("sandbox" if lane == 1 else ("xcode" if lane == 2 else "production"))
	return "user://profile.json"

static func initial_language(locale: String) -> String:
	return "tr" if locale.to_lower().replace("-","_").get_slice("_",0) == "tr" else "en"

static func _count(value: Variant, maximum: int = 2000000000) -> int:
	return clampi(int(value), 0, maximum) if typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) else 0

func _read(source: String) -> Dictionary:
	if not FileAccess.file_exists(source):
		return {}
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null or file.get_length() > 67108864:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	var raw: Dictionary = parser.data
	var v: Variant = raw.get("version")
	if not typeof(v) in [TYPE_INT, TYPE_FLOAT] or float(v) not in [1.0, 2.0, 3.0, float(VERSION)]:
		return {}
	if int(v) >= 3:
		var encoded: Variant = raw.get("purchase_snapshot")
		if not encoded is String or encoded.sha256_text() != raw.get("purchase_checksum"): return {}
		var book: Variant = JSON.parse_string(encoded)
		if not book is Dictionary or not PurchaseLedger.valid(book): return {}
		raw.commerce = book
	else:
		raw.erase("commerce")
	return raw

func _latest() -> Dictionary:
	var saved := _read(path)
	var backup := _read(path + ".bak")
	if saved.is_empty() or (not backup.get("commerce",{}).get("entries",{}).is_empty() and _count(backup.get("revision")) > _count(saved.get("revision"))):
		saved = backup
	for suffix: String in [".intent", ".new"]:
		var candidate := _read(path + suffix)
		if not candidate.is_empty() and (saved.is_empty() or _count(candidate.get("revision")) > _count(saved.get("revision"))):
			saved = candidate
	if saved.is_empty() and FileAccess.file_exists(path + ".purchase-history"):
		# All purchase snapshots disappeared on this installation. Keep offline play available.
		saved.commerce = PurchaseLedger.EMPTY.duplicate(true)
		saved.commerce.hold = true
	return _normalize(saved)

func _normalize(raw: Dictionary) -> Dictionary:
	var out := INITIAL.duplicate(true)
	out.language = initial_language(OS.get_locale_language())
	for key: String in INITIAL:
		if not raw.has(key):
			continue
		var value: Variant = raw[key]
		match typeof(INITIAL[key]):
			TYPE_INT: out[key] = _count(value)
			TYPE_FLOAT:
				if typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)):
					out[key] = clampf(value, 0.0, 1.0)
			TYPE_BOOL:
				if value is bool: out[key] = value
			TYPE_STRING:
				if key == "language" and value in ["en", "tr"]: out[key] = value
				elif key == "quality" and value in ["low","standard","high"]: out[key] = value
				elif key == "frame_rate" and value in ["default","auto","30","60","120"]: out[key] = value
	out.version = VERSION
	out.commerce = raw.get("commerce", PurchaseLedger.EMPTY).duplicate(true)
	for key: String in ["achieved", "boss_types", "owned"]:
		if not raw.get(key) is Array: continue
		for id: Variant in raw[key]:
			if not id is String or id in out[key]: continue
			if (key == "achieved" and MetaCatalog.RULES.achievements.has(id)) or (key == "boss_types" and id in ["warden","architect"]) or (key == "owned" and not MetaCatalog.slot_of(id).is_empty() and MetaCatalog.condition(id) != "starter_pack"):
				out[key].append(id)
	if raw.get("selected") is Dictionary:
		for slot: String in MetaCatalog.DEFAULTS:
			var id: Variant = raw.selected.get(slot)
			if id is String and (id in out.owned or PurchaseLedger.owns(out.commerce, id)) and MetaCatalog.slot_of(id) == slot:
				out.selected[slot] = id
	for key: String in ["records", "challenges"]:
		if not raw.get(key) is Dictionary: continue
		for id: String in MetaCatalog.MODES.keys()+["campaign"]:
			var v: Variant = raw[key].get(id)
			if key == "records" and v is Dictionary:
				out.records[id] = {}
				for k: String in ["score","wave","seconds","best_ms","wins"]:
					out.records[id][k] = _count(v.get(k))
			elif key == "challenges" and v is bool and MetaCatalog.MODES[id].family == &"challenges":
				out.challenges[id] = v
	if raw.get("stats") is Dictionary:
		for key: String in raw.stats:
			out.stats[key] = _count(raw.stats[key])
	if raw.get("pending") is Dictionary:
		for id: String in raw.pending:
			if id.length() == 32 and id.is_valid_hex_number():
				out.pending[id] = _count(raw.pending[id])
	if raw.get("bonus_used") is Dictionary:
		for id: String in raw.bonus_used:
			if id.length() == 64 and id.is_valid_hex_number() and raw.bonus_used[id] == true: out.bonus_used[id] = true
	if raw.get("receipt") is Dictionary:
		var receipt: Dictionary = raw.receipt
		if receipt.get("id") is String and String(receipt.id).length() == 32 and String(receipt.id).is_valid_hex_number():
			var bonus: Variant = receipt.get("bonus", "")
			out.receipt = {"id": receipt.id, "base": _count(receipt.get("base")), "total": _count(receipt.get("total")), "bonus": bonus if bonus is String else "invalid", "natural": receipt.get("natural") == true}
	if raw.get("ad_transactions") is Dictionary:
		for tx: String in raw.ad_transactions:
			var row: Variant = raw.ad_transactions[tx]
			if tx.length() != 32 or not tx.is_valid_hex_number() or not row is Dictionary: continue
			var id: Variant = row.get("run")
			if not id is String or id.length() != 32 or not id.is_valid_hex_number(): continue
			out.ad_transactions[tx] = {"run":id, "amount":_count(row.get("amount"),MetaCatalog.RULES.future_bonus_cap), "time":_unix(row.get("time")), "paid":row.get("paid")==true, "failed":row.get("failed")==true}
	if not out.receipt.is_empty() and raw.receipt.get("summary") is Dictionary:
		var summary: Dictionary = raw.receipt.summary
		var clean := {"achievements":[],"opened":[],"best":summary.get("best")==true,"unlocked":""}
		for field: String in ["base","total","credits","first","first_credits","stars","new_stars"]:
			clean[field] = _count(summary.get(field))
		if summary.get("unlocked") in ["endless","boss_rush","career_mastery"]: clean.unlocked=summary.unlocked
		for field: String in ["achievements","opened"]:
			if summary.get(field) is Array:
				for id: Variant in summary[field]:
					if id is String and (id in out.achieved if field=="achievements" else id in out.owned): clean[field].append(id)
		out.receipt.summary=clean
	out.ad_clock = _unix(raw.get("ad_clock"))
	out.interstitial_time = _unix(raw.get("interstitial_time"))
	var last: Variant = raw.get("interstitial_last_run", "")
	if last is String and last.length() == 32 and last.is_valid_hex_number():
		out.interstitial_last_run = last
	if out.best > 0 and not out.records.has("classic"):
		out.records.classic = {"score": out.best, "wave": 0, "seconds": 0, "best_ms": 0, "wins": out.wins}
	if raw.get("version") == 1:
		out.stats.bosses = out.wins
		_award_achievements(out, false)
	if raw.get("version",VERSION) < VERSION:
		for key: String in ["best","runs","wins","caught","kills","best_combo","records","challenges","stats","boss_types"]:
			out.legacy[key] = out[key]
			out[key] = INITIAL[key].duplicate(true) if INITIAL[key] is Dictionary or INITIAL[key] is Array else INITIAL[key]
	elif raw.get("legacy") is Dictionary:
		out.legacy = raw.legacy.duplicate(true)
	if raw.get("stars") is Dictionary:
		for n: int in range(1,Career.count()+1):
			var earned := _count(raw.stars.get(str(n)),3)
			if earned == 0: break
			out.stars[str(n)] = earned
	out.cleared = out.stars.size()
	for id: String in Career.RULES.upgrades:
		if raw.get("upgrades") is Dictionary and raw.upgrades.has(id):
			out.upgrades[id] = _count(raw.upgrades[id],Career.RULES.upgrades[id].cap)
	var arsenal := StationController.CATALOG
	for id: String in arsenal.weapons.keys()+arsenal.modules.keys():
		if raw.get("gear") is Array and id in raw.gear and id not in out.gear: out.gear.append(id)
		if raw.get("tuning") is Dictionary and raw.tuning.has(id) and id in out.gear:
			out.tuning[id] = _count(raw.tuning[id],3)
	for slot: String in ["weapons","modules"]:
		if not raw.get(slot) is Array: continue
		var allowed := arsenal.weapons if slot=="weapons" else arsenal.modules
		var limit := Career.weapon_slots(out.cleared) if slot=="weapons" else Career.module_slots(out.cleared)
		out[slot] = []
		for id: Variant in raw[slot]:
			if id is String and id in out.gear and allowed.has(id) and id not in out[slot] and out[slot].size()<limit: out[slot].append(id)
	if out.weapons.is_empty(): out.weapons = ["pulse"]
	return out

static func _process_alive(pid: int) -> bool:
	if pid == OS.get_process_id() or OS.is_process_running(pid):
		return true
	# Windows' Godot process table knows children of this process. Two independently
	# launched copies must check the system process table before recovering a lock.
	if OS.get_name() == "Windows":
		var rows: Array = []
		var tasklist := OS.get_environment("SystemRoot").path_join("System32/tasklist.exe")
		if OS.execute(tasklist, ["/FI", "PID eq %d" % pid, "/FO", "CSV", "/NH"], rows) != 0:
			return true
		return ('"%d"' % pid) in "".join(rows)
	if OS.get_name() in ["Android", "Linux", "FreeBSD", "NetBSD", "OpenBSD"] and DirAccess.dir_exists_absolute("/proc/self"):
		return DirAccess.dir_exists_absolute("/proc/%d" % pid)
	if OS.get_name() == "iOS":
		return false  # A new game process owns this private app container.
	var status := OS.execute("/bin/ps", ["-p", str(pid), "-o", "pid="])
	return status != 1  # Preserve the lock if the system cannot answer.

func _reap_lock(directory: String) -> void:
	var folder := DirAccess.open(directory)
	if folder == null: return
	var files := folder.get_files()
	if files.is_empty():
		DirAccess.remove_absolute(directory)
		return
	var owner := files[0]
	var parts := owner.split("-")
	if parts.size() != 3 or parts[0] != "owner" or not parts[1].is_valid_int():
		return
	if _process_alive(int(parts[1])):
		return
	# Only the process that removes this exact owner's unique marker can reap it.
	if DirAccess.remove_absolute(directory.path_join(owner)) == OK:
		DirAccess.remove_absolute(directory)

func _lock() -> bool:
	if path.is_empty(): return true
	var directory := path + ".lock"
	var nonce := Crypto.new().generate_random_bytes(8).hex_encode()
	var staging := path + ".claim-" + nonce
	var owner := "owner-%d-%s" % [OS.get_process_id(), nonce]
	last_error = DirAccess.make_dir_absolute(staging)
	if last_error != OK: return false
	var marker := FileAccess.open(staging.path_join(owner), FileAccess.WRITE)
	if marker == null:
		last_error = FileAccess.get_open_error()
		DirAccess.remove_absolute(staging)
		return false
	marker.close()
	# Publish a nonempty directory in one rename. A live lock is never replaced.
	for attempt: int in range(80):
		if DirAccess.rename_absolute(staging, directory) == OK:
			lock_owner = owner
			return true
		if attempt == 12 or attempt == 48:
			_reap_lock(directory)
		OS.delay_msec(2)
	DirAccess.remove_absolute(staging.path_join(owner))
	DirAccess.remove_absolute(staging)
	last_error = ERR_BUSY
	return false

func _unlock() -> void:
	if not path.is_empty() and not lock_owner.is_empty():
		var directory := path + ".lock"
		if DirAccess.remove_absolute(directory.path_join(lock_owner)) == OK:
			DirAccess.remove_absolute(directory)
		lock_owner = ""

func _begin() -> bool:
	if not _lock(): return false
	if not path.is_empty(): data = _latest()
	last_error = OK
	return true

func _write_snapshot(target: String, payload: String) -> Error:
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(payload)
	file.flush()
	var status := file.get_error()
	file.close()
	return ERR_FILE_CANT_WRITE if status == OK and _read(target).is_empty() else status

func _commit() -> bool:
	data.revision = int(data.revision) + 1
	if not path.is_empty():
		# Publish the complete intent before replacing generations. Recovery may roll
		# it forward even if the primary rename or the second write was interrupted.
		var temp := path + ".new"
		var intent := path + ".intent"
		var snapshot := data.duplicate()
		snapshot.erase("commerce")
		snapshot.purchase_snapshot = JSON.stringify(data.commerce)
		snapshot.purchase_checksum = String(snapshot.purchase_snapshot).sha256_text()
		var payload := JSON.stringify(snapshot)
		var published := false
		var generation := _count(_read(path).get("revision"))
		for candidate: String in [intent, temp]:
			var prior := _count(_read(candidate).get("revision"))
			if prior > generation:
				last_error = DirAccess.rename_absolute(candidate, path)
				if last_error != OK: break
				generation = prior
		if last_error == OK:
			last_error = _write_snapshot(intent + ".new", payload)
		if last_error == OK:
			last_error = DirAccess.rename_absolute(intent + ".new", intent)
			published = last_error == OK
		if last_error == OK:
			last_error = _write_snapshot(temp, payload)
		if last_error == OK and not _read(path).is_empty():
			last_error = DirAccess.rename_absolute(path, path + ".bak")
		if last_error == OK:
			last_error = DirAccess.rename_absolute(temp, path)
		if last_error == OK:
			DirAccess.remove_absolute(intent)
		else:
			data = _latest()
			if published: last_error = OK  # The validated intent already committed the award.
		# Mirror transactions and subsequent spending before reporting durable delivery.
		if last_error == OK and not data.commerce.entries.is_empty():
			var mirror := path + ".bak.new"
			last_error = _write_snapshot(mirror, payload)
			if last_error == OK: last_error = DirAccess.rename_absolute(mirror, path + ".bak")
	previous = data.duplicate(true)
	_unlock()
	return last_error == OK

func save() -> bool:
	var draft := data.duplicate(true)
	if not _begin():
		data = previous.duplicate(true)
		return false
	for key: String in ["best","music","sfx","language","trained","station_trained","hold_trained","reduced_motion","damage_numbers","effects","shake","haptics","quality","frame_rate"]:
		if draft[key] != previous[key]:
			data[key] = draft[key]
	_award_achievements(data, true)
	return _commit()

func register_run(id: String) -> bool:
	if not _begin(): return false
	if data.pending.has(id) or data.receipt.get("id") == id:
		var active: bool = data.pending.has(id)
		_unlock()
		return active
	# A process runs one foreground game. Abandoned tickets cannot settle a later run.
	for active: String in data.pending.keys():
		var pid := int(data.pending[active])
		if pid == OS.get_process_id() or not _process_alive(pid):
			data.pending.erase(active)
	data.pending[id] = OS.get_process_id()
	return _commit()

static func progress(store: Dictionary, id: String) -> int:
	var key: String = MetaCatalog.RULES.achievements[id].stat
	match key:
		"trained": return int(store.station_trained)
		"caught","kills","wins","best_combo": return store[key]
		"boss_types": return store.boss_types.size()
		"trial_count": return store.challenges.size()
		"masteries": return store.challenges.values().count(true)
		_: return store.stats.get(key, 0)

static func _award_achievements(store: Dictionary, pay: bool) -> Array[String]:
	var earned: Array[String] = []
	for id: String in MetaCatalog.RULES.achievements:
		var spec: Dictionary = MetaCatalog.RULES.achievements[id]
		if not id in store.achieved and progress(store, id) >= int(spec.goal):
			store.achieved.append(id)
			earned.append(id)
			if pay: store.crystals += int(spec.reward)
	for id: String in MetaCatalog.EQUIPMENT.keys() + MetaCatalog.RULES.cosmetics.keys():
		if not id in store.owned and MetaCatalog.condition(id) in store.achieved:
			store.owned.append(id)
	return earned

static func _add(stats: Dictionary, key: String, amount: int) -> void:
	stats[key] = int(stats.get(key, 0)) + amount

func record(run: RunSession) -> Dictionary:
	if not run.state in [RunSession.State.WON, RunSession.State.LOST] or not _begin(): return {}
	if not data.pending.has(run.run_id):
		_unlock()
		return {}
	data.pending.erase(run.run_id)
	if run.field.impacts == 0:
		var empty_result := {"total":0, "base":0, "first":0, "achievements":[], "opened":[], "best":false, "credits":0, "first_credits":0, "stars":0, "new_stars":0, "unlocked":""}
		data.receipt = {"id":run.run_id, "base":0, "total":0, "bonus":"", "natural":false, "summary":empty_result.duplicate(true)}
		return empty_result if _commit() else {}
	var won := run.state == RunSession.State.WON
	var id := String(run.mode.id)
	var record_data: Dictionary = data.records.get(id, {})
	var new_best := run.score > int(record_data.get("score", 0))
	record_data.score = maxi(run.score, record_data.get("score", 0))
	record_data.wave = maxi(run.stage_number(), record_data.get("wave", 0))
	record_data.seconds = maxi(floori(run.elapsed), record_data.get("seconds", 0))
	record_data.wins = int(record_data.get("wins", 0)) + int(won)
	if won:
		var ms := maxi(1, roundi(run.elapsed * 1000))
		var old := int(record_data.get("best_ms", 0))
		record_data.best_ms = mini(old, ms) if old > 0 else ms
	data.records[id] = record_data
	if id == "classic": data.best = maxi(data.best, run.score)
	data.runs += 1
	data.wins += int(won)
	data.best_combo = maxi(data.best_combo,run.peak_combo)
	var completed_objective := won and run.mode.family == &"challenges"
	var quote := MetaCatalog.quote(run.field.impacts,run.elapsed,run.stage_number()-1,run.boss_count,run.mode,completed_objective)
	var before := int(data.crystals)
	var owned_before: Array = data.owned.duplicate()
	var unit_ms := MetaCatalog.RULES.short_run_ms_per_crystal
	var budget := MetaCatalog.RULES.participation_reward * unit_ms
	data.short_run_credit_ms = mini(budget,int(data.short_run_credit_ms)+roundi(run.elapsed*1000))
	if quote.engaged and (run.end_reason == &"abandoned" or (completed_objective and data.challenges.has(id))):
		var participation := mini(int(quote.base),MetaCatalog.RULES.participation_reward)
		var allowed := mini(participation,floori(float(data.short_run_credit_ms)/unit_ms))
		quote.base -= participation-allowed
		data.short_run_credit_ms -= allowed*unit_ms
	var hundredths := int(data.crystal_fraction) % 100 + int(quote.base)*3*int(run.permanent.get("crystal_gain",0))
	quote.base += floori(hundredths/100.0)
	data.crystal_fraction = hundredths%100
	data.crystals += int(quote.base)
	var first := 0
	if completed_objective:
		if not data.challenges.has(id):
			first = run.mode.first_reward
			data.crystals += first
		data.challenges[id] = data.challenges.get(id,false) or run.mastered()
	for boss: String in run.boss_kinds:
		if not boss in data.boss_types: data.boss_types.append(boss)
	var stats: Dictionary = data.stats
	_add(stats,"meaningful",int(quote.engaged))
	_add(stats,"hits",run.field.impacts)
	_add(stats,"heavy",run.armored_kills)
	_add(stats,"prism",run.field.intercepts)
	_add(stats,"chains",run.reactions)
	_add(stats,"bosses",run.boss_count)
	_add(stats,"full_runs",int(run.station.weapons.size()>=3))
	_add(stats,"rush_wins",int(id=="boss_rush" and run.boss_count>=2))
	_add(stats,"clean_win",int(won and run.boss_count>0 and run.damage_taken==0))
	_add(stats,"fusion_win",int(won and run.station.rank("fusion")>0 and run.station.rank("capacitor")>0))
	data.kills += run.kills
	stats.best_perfect = maxi(stats.get("best_perfect",0),run.criticals)
	stats.best_returns = maxi(stats.get("best_returns",0),run.focused_hits)
	if id=="endless" and quote.engaged: stats.endless_seconds = maxi(stats.get("endless_seconds",0),floori(run.elapsed))
	var career_reward := Career.settle(data,run)
	var earned := _award_achievements(data, true)
	var opened: Array = data.owned.filter(func(item: String) -> bool: return not item in owned_before)
	var natural := won or run.end_reason in [&"breach",&"timeout"]
	var receipt := {"id": run.run_id, "base": quote.base, "total": int(data.crystals) - before, "bonus": "", "natural":natural and quote.engaged}
	data.receipt = receipt
	var result := {"total": receipt.total, "base": quote.base, "first": first, "achievements": earned, "opened": opened, "best": new_best}
	result.merge(career_reward)
	data.receipt.summary=result.duplicate(true)
	return result if _commit() else {}

func settled_result(id: String) -> Dictionary:
	if not _begin(): return {}
	var summary: Dictionary = data.receipt.get("summary",{}).duplicate(true) if data.receipt.get("id")==id else {}
	_unlock()
	return summary

func buy_rank(id: String, expected: int) -> String:
	if not Career.RULES.upgrades.has(id) or not _begin(): return "save_error"
	var rank := Career.rank(data,id)
	var family: Dictionary = Career.RULES.upgrades[id]
	var price := Career.cost(id,rank)
	if rank != expected or rank >= int(family.cap) or data.cleared < int(family.gate) or data.credits < price:
		_unlock()
		return "unavailable"
	data.credits -= price
	data.upgrades[id] = rank+1
	return "purchased" if _commit() else "save_error"

func gear_action(id: String, action: String, expected: Variant) -> String:
	var arsenal := StationController.CATALOG
	var weapon := arsenal.weapons.has(id)
	if not (weapon or arsenal.modules.has(id)) or not _begin(): return "save_error"
	var spec: Dictionary = arsenal.weapons[id] if weapon else arsenal.modules[id]
	var equipped: Array = data.weapons if weapon else data.modules
	var limit := Career.weapon_slots(data.cleared) if weapon else Career.module_slots(data.cleared)
	var tier := int(data.tuning.get(id,0))
	match action:
		"buy":
			if id in data.gear or data.cleared < int(spec.gate) or data.credits < int(spec.price):
				_unlock()
				return "unavailable"
			data.credits -= int(spec.price)
			data.gear.append(id)
		"tune":
			var price := gear_tune_price(spec,tier)
			if id not in data.gear or expected != tier or tier >= int(spec.tiers) or data.credits < price:
				_unlock()
				return "unavailable"
			data.credits -= price
			data.tuning[id] = tier+1
		"equip","remove":
			if id not in data.gear or equipped != expected:
				_unlock()
				return "unavailable"
			if action == "remove" and id in equipped and (not weapon or equipped.size()>1): equipped.erase(id)
			elif action == "equip" and id not in equipped:
				if equipped.size() >= limit: equipped.pop_back()
				equipped.append(id)
			else:
				_unlock()
				return "unavailable"
		_:
			_unlock()
			return "unavailable"
	return "saved" if _commit() else "save_error"

static func gear_tune_price(spec: Dictionary, tier: int) -> int:
	return (maxi(100,int(spec.price))+50)*(tier+1)*(tier+1)

func buy(id: String) -> String:
	if not _begin(): return "save_error"
	var cost := MetaCatalog.price(id)
	var error := ""
	if MetaCatalog.slot_of(id).is_empty(): error = "unknown_item"
	elif owns(id): error = "owned_item"
	elif cost <= 0 or not MetaCatalog.condition(id).is_empty(): error = "locked_item"
	elif not can_afford(id): error = "need_crystals"
	if not error.is_empty():
		_unlock()
		return error
	if int(data.crystals) >= cost: data.crystals -= cost
	else: data.commerce.spent = int(data.commerce.spent) + cost
	data.owned.append(id)
	_add(data.stats, "purchases", 1)
	_award_achievements(data, true)
	return "purchased" if _commit() else "save_error"

func equip(id: String) -> bool:
	if not _begin(): return false
	var slot := MetaCatalog.slot_of(id)
	if slot.is_empty() or not owns(id):
		_unlock()
		return false
	data.selected[slot] = id
	return _commit()

func redeem_bonus(transaction: String, id: String, verifier: RewardVerifier) -> bool:
	# Compatibility test port from 0.4. Exported games settle only a prior reservation.
	if not OS.has_feature("editor") or not "--script" in OS.get_cmdline_args(): return false
	if not path.is_empty() and not path.replace("\\","/").begins_with(OS.get_temp_dir().replace("\\","/")+"/"): return false
	if transaction.is_empty() or transaction.length() > 256 or verifier == null or not verifier.accepts(transaction, id) or not _begin():
		return false
	var receipt: Dictionary = data.receipt
	if data.bonus_used.has(transaction.sha256_text()) or receipt.get("id") != id or not String(receipt.get("bonus", "")).is_empty() or int(receipt.get("base", 0)) <= 0:
		_unlock()
		return false
	data.bonus_used[transaction.sha256_text()] = true
	receipt.bonus = transaction.sha256_text()
	data.crystals += mini(int(receipt.base), MetaCatalog.RULES.future_bonus_cap)
	return _commit()

static func _unix(value: Variant) -> int:
	return clampi(int(value), 0, 253402300799) if typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) else 0

func reserve_ad(run_id: String, now: int, policy: AdPolicy) -> String:
	if not _begin(): return ""
	if not policy.eligible(data, run_id, now):
		_unlock()
		return ""
	for old: String in data.ad_transactions.keys():
		if now - int(data.ad_transactions[old].time) > 172800: data.ad_transactions.erase(old)
	var tx := Crypto.new().generate_random_bytes(16).hex_encode()
	data.ad_clock = now
	data.ad_transactions[tx] = {"run":run_id,"amount":policy.bonus(data.receipt.base),"time":now,"paid":false,"failed":false}
	return tx if _commit() else ""

func mark_ad_shown(tx: String, now: int) -> void:
	if not _begin(): return
	var row: Dictionary = data.ad_transactions.get(tx,{})
	if row.is_empty() or row.failed or now <= int(row.time):
		_unlock()
		return
	row.time = now
	data.ad_clock = maxi(int(data.ad_clock),now)
	_commit()

func failed_ad(tx: String) -> void:
	if not _begin(): return
	if not data.ad_transactions.has(tx) or data.ad_transactions[tx].paid:
		_unlock()
		return
	data.ad_transactions[tx].failed = true
	_commit()

func settle_ad(tx: String, verifier: RewardVerifier) -> int:
	var isolated := path.is_empty() or path.replace("\\","/").begins_with(OS.get_temp_dir().replace("\\","/")+"/")
	var fixture := isolated and OS.has_feature("editor") and "--script" in OS.get_cmdline_args()
	var native := verifier is AdMobRewardedProvider and AdPolicy.native_build()
	if verifier == null or not (fixture or native) or not _begin(): return 0
	var row: Dictionary = data.ad_transactions.get(tx,{})
	if row.is_empty() or row.paid or row.failed or not verifier.accepts(tx,row.run):
		_unlock()
		return 0
	var amount: int = row.amount
	row.paid = true
	data.crystals += amount
	if data.receipt.get("id") == row.run: data.receipt.bonus = tx.sha256_text()
	return amount if _commit() else 0

func owns(id: String) -> bool:
	return PurchaseLedger.owns(data.commerce,id) or (id in data.owned and MetaCatalog.condition(id) != "starter_pack")

func paid_balance() -> int:
	return PurchaseLedger.balance(data.commerce)

func crystal_balance() -> int:
	return int(data.crystals) + paid_balance()

func can_afford(id: String) -> bool:
	var cost := MetaCatalog.price(id)
	return cost > 0 and (int(data.crystals) >= cost or (not data.commerce.hold and paid_balance() >= cost))

func record_purchase(platform: String, id: String, digest: String, quantity: int, revoked: bool) -> bool:
	if not _begin(): return false
	var before: Dictionary = data.commerce.entries.get(digest, {}).duplicate(true)
	if not PurchaseLedger.record(data.commerce,platform,id,digest,quantity,revoked):
		_unlock()
		return false
	if not path.is_empty() and not FileAccess.file_exists(path + ".purchase-history"):
		var marker := FileAccess.open(path + ".purchase-history",FileAccess.WRITE)
		if marker == null:
			data = _latest()
			_unlock()
			return false
		marker.store_8(1)
		marker.flush()
		var durable := marker.get_error() == OK
		marker.close()
		if not durable:
			data = _latest()
			_unlock()
			return false
	if revoked:
		for slot: String in data.selected:
			if not owns(data.selected[slot]): data.selected[slot] = MetaCatalog.DEFAULTS[slot]
	if before == data.commerce.entries[digest] and _purchase_mirrored(digest):
		_unlock()
		return true
	return _commit()

func _purchase_mirrored(digest: String) -> bool:
	if path.is_empty(): return true
	for suffix: String in ["", ".bak"]:
		if _read(path+suffix).get("commerce",{}).get("entries",{}).get(digest) != data.commerce.entries[digest]: return false
	return true

func observe_play_ownership(seen: Dictionary, priced: Dictionary, now: int) -> bool:
	if now <= 0 or not _begin(): return false
	var dirty := false
	for key: String in data.commerce.entries:
		var row: Dictionary = data.commerce.entries[key]
		if row.platform != "android" or row.action != "acknowledge" or row.grant != "granted" or not priced.has(row.product) or seen.has(key): continue
		var previous_absence := _unix(row.get("absent_since"))
		if previous_absence == 0:
			row.absent_since = now
			dirty = true
		elif now - previous_absence >= 86400 and row.get("listed",true):
			# Repeat online evidence changes local availability. A signed re-delivery restores it.
			row.listed = false
			dirty = true
	if not dirty:
		_unlock()
		return true
	for slot: String in data.selected:
		if not owns(data.selected[slot]): data.selected[slot] = MetaCatalog.DEFAULTS[slot]
	return _commit()

func purchase_final(digest: String, status: String) -> bool:
	if status not in ["done", "unobserved"] or not _begin(): return false
	var row: Dictionary = data.commerce.entries.get(digest, {})
	if row.is_empty():
		_unlock()
		return false
	if row.final == status or row.final == "done":
		_unlock()
		return true
	row.final = status
	return _commit()

func observe_interstitial(run_id: String, now: int, ready: bool) -> bool:
	if not _begin(): return false
	var receipt: Dictionary = data.receipt
	if receipt.get("id") != run_id or not receipt.get("natural", false) or data.interstitial_last_run == run_id:
		_unlock()
		return false
	data.interstitial_last_run = run_id
	data.interstitial_count = _count(int(data.interstitial_count) + 1)
	var latest := maxi(int(data.ad_clock), int(data.interstitial_time))
	for tx: Dictionary in data.ad_transactions.values():
		if not tx.get("failed", false): latest = maxi(latest, int(tx.time))
	var due: bool = data.interstitial_count % 3 == 0 and ready and now > 0 and (latest == 0 or now - latest >= 120)
	if due:
		data.interstitial_time = now
		data.ad_clock = maxi(now, int(data.ad_clock))
	return _commit() and due

func mark_interstitial(run_id: String, now: int) -> void:
	if not _begin(): return
	if data.interstitial_last_run != run_id or data.interstitial_time <= 0 or now <= data.interstitial_time:
		_unlock()
		return
	data.interstitial_time = _unix(now)
	data.ad_clock = maxi(int(data.ad_clock),int(data.interstitial_time))
	_commit()
