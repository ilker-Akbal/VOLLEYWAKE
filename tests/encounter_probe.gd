extends SceneTree

const PILOT := preload("res://tests/station_pilot.gd")
const RULES := preload("res://resources/balance/arcade.tres")
const LEVELS := [1, 10, 30, 60, 120, 180, 240, 270, 300]

func _initialize() -> void:
	call_deferred("sample")

func sample() -> void:
	var output := OS.get_environment("VOLLEY_QA_OUT")
	if output.is_empty(): output = ProjectSettings.globalize_path("res://build/phase-10/0.10.1/qa")
	DirAccess.make_dir_recursive_absolute(output)
	var rows: Array[Dictionary] = []
	var samples := FileAccess.open(output+"/earned-profiles.json",FileAccess.READ)
	var earned: Dictionary = JSON.parse_string(samples.get_as_text()) if samples else {}
	for level: int in LEVELS:
		for base: int in [49100,55000,61700]:
			var stock := RunSession.new(RULES)
			stock.course = Career.encounter(level)
			stock.start(base+level,false)
			rows.append(measure(stock,"stock"))
			if earned.is_empty(): continue
			for label: String in ["career","endgame","control","piercing","defense"]:
				if label in ["control","piercing","defense"] and level<180: continue
				var p := ProfileStore.new("")
				p.data = earned["300" if label=="endgame" else str(level)].duplicate(true)
				var alternatives := {
					"control":["tesla","beam","railgun","gravity_well","critical_reactor","nanobots"],
					"piercing":["railgun","gatling","beam","armor_breaker","critical_reactor","critical"],
					"defense":["plasma","pulse","tesla","orbit_shield","barrier","nanobots"]}
				if alternatives.has(label):
					var kit: Array = alternatives[label]
					for slot: String in ["weapons","modules"]:
						for old: String in p.data[slot].duplicate():
							if old not in kit and (slot=="modules" or p.data[slot].size()>1):
								p.gear_action(old,"remove",p.data[slot].duplicate())
					for id: String in kit:
						var slot := "weapons" if StationController.CATALOG.weapons.has(id) else "modules"
						if id in p.data.gear and id not in p.data[slot]:
							p.gear_action(id,"equip",p.data[slot].duplicate())
				var equipped := RunSession.new(RULES)
				equipped.course = stock.course
				equipped.permanent = p.data.upgrades.duplicate()
				equipped.weapons = p.data.weapons.duplicate()
				equipped.modules = p.data.modules.duplicate()
				equipped.tuning = p.data.tuning.duplicate()
				equipped.start(base+level,false)
				rows.append(measure(equipped,label))
	if not earned.is_empty():
		for n: int in range(2,10):
			for base: int in [49100,55000,61700]:
				var new_player:=RunSession.new(RULES)
				new_player.course=Career.encounter(n)
				new_player.start(base+n,false)
				rows.append(measure(new_player,"intro"))
	var out := FileAccess.open(output+("/stock.json" if earned.is_empty() else "/milestones.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(rows,"  "))
	print("STOCK samples=",rows.size()," failed=0")
	quit()

func measure(r: RunSession,label: String) -> Dictionary:
	var pilot := PILOT.new()
	var peak := 0
	var bolts := 0
	var first_boss := -1.0
	while r.state not in [RunSession.State.WON, RunSession.State.LOST]:
		pilot.play(r)
		r.tick(1.0 / 60.0)
		peak = maxi(peak, r.director.enemies.size())
		bolts = maxi(bolts, r.field.shots.size() + r.field.hostile.size())
		if first_boss < 0.0 and r.champion_stage: first_boss = r.elapsed
	var evolved: Variant = r.station.get("evolutions")
	return {"level":r.course.number,"seed":r.seed_value,"profile":label,"weapons":r.weapons,"modules":r.modules,"tuning":r.tuning,"won":r.state==RunSession.State.WON,"end":r.end_reason,"seconds":snappedf(r.elapsed,0.01),"boss_seconds":snappedf(r.elapsed-first_boss,0.01) if first_boss>=0 else 0.0,"hull":r.health,"enemy_peak":peak,"bolt_peak":bolts,"crowd_cap":r.course.crowd,"aimed_hits":r.focused_hits,"evolutions":evolved.keys() if evolved is Dictionary else []}
