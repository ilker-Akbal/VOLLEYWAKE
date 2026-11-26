extends SceneTree

const PILOT := preload("res://tests/station_pilot.gd")
const RULES := preload("res://resources/balance/arcade.tres")
const OUT := "res://build/phase-9/0.9.1/qa/"
var rows: Array[Dictionary]=[]
var failures := 0
var checks := 0

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, what: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func drive(r: RunSession, strategy: String, max_seconds: float) -> Dictionary:
	var pilot := PILOT.new()
	var ticks := 0
	var decisions := 0
	var peak := 0
	while ticks < ceili(max_seconds*65)+1200:
		if r.state==RunSession.State.CHOOSING: decisions+=1
		pilot.play(r,strategy)
		r.tick(1.0/60)
		ticks+=1
		peak=maxi(peak,r.field.hostile.size()+r.field.shots.size())
		if r.state in [RunSession.State.WON,RunSession.State.LOST] or r.elapsed>=max_seconds: break
	return {"presses":pilot.presses,"drags":pilot.drags,"releases":pilot.lifts,"target_switches":pilot.switches,"held_seconds":snappedf(r.station.active_seconds,.01),"active":snappedf(r.elapsed,.01),"wall_ticks":ticks,"drafts":decisions,"peak":peak,"kills":r.kills,"health":r.health,"bosses":r.boss_count,"elites":r.elite_count,"shots":r.field.discharges,"hits":r.field.impacts,"damage":r.damage_taken,"sectors":r.sector,"focused":r.focused_hits,"melee_births":r.director.natural_melee,"ranged_births":r.director.natural_ranged,"won":r.state==RunSession.State.WON}

func prove_mastery(profile: ProfileStore) -> Array[Dictionary]:
	var replays: Array[Dictionary] = []
	# Fund the precision loadout using the same unlocked Endless mode and settlement as the game.
	var fund_attempts := 0
	while profile.data.credits < 1700 and fund_attempts < 12:
		var farm := RunSession.new(RULES)
		farm.mode = MetaCatalog.MODES.endless
		farm.permanent = profile.data.upgrades.duplicate()
		farm.start(8800 + fund_attempts, false)
		profile.register_run(farm.run_id)
		drive(farm, "priority", 180)
		if farm.state == RunSession.State.CHOOSING: farm.select(0)
		if farm.active():
			farm.pause()
			farm.end_early()
		profile.record(farm)
		fund_attempts += 1
	for id: String in ["tesla", "beam", "critical"]:
		var slot := "modules" if id == "critical" else "weapons"
		check(profile.gear_action(id, "buy", 0) == "saved", "earned mastery equipment " + id)
		check(profile.gear_action(id, "equip", profile.data[slot].duplicate()) == "saved", "equipped mastery gear " + id)
	check(profile.gear_action("pulse", "remove", profile.data.weapons.duplicate()) == "saved", "independent beam and arc loadout")
	check(profile.gear_action("critical", "tune", 0) == "saved", "earned critical module tuning")
	for n: int in range(1, Career.count() + 1):
		if int(profile.data.stars.get(str(n), 0)) not in [1,2]: continue
		var prior := int(profile.data.stars[str(n)])
		var attempt := 0
		while profile.data.stars[str(n)] < 3 and attempt < 16:
			var battle := RunSession.new(RULES)
			battle.course = Career.encounter(n)
			battle.permanent = profile.data.upgrades.duplicate()
			battle.weapons = profile.data.weapons.duplicate()
			battle.modules = profile.data.modules.duplicate()
			battle.tuning = profile.data.tuning.duplicate()
			battle.start(910000 + n*17 + attempt, false)
			profile.register_run(battle.run_id)
			drive(battle, "precision", battle.course.deadline + 1)
			var award := profile.record(battle)
			check(award.get("first_credits", -1) == 0, "mastery replay cannot repeat first-clear bonus")
			attempt += 1
		replays.append({"level": n, "prior": prior, "best": profile.data.stars[str(n)], "attempts": attempt})
		check(profile.data.stars[str(n)] == 3, "mastery route for level %d" % n)
	return replays

func idle_loadouts() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var max_ranks: Dictionary = {}
	for id: String in Career.RULES.upgrades: max_ranks[id] = Career.RULES.upgrades[id].cap
	for level: int in [1,3,30,123,240,298,300]:
		for combination: Array in [["drone","blades","repair"],["drone","barrier","orbit_shield"],["blades","repair","orbit_shield"],["repair","barrier","orbit_shield"]]:
			var r := RunSession.new(RULES)
			r.course = Career.encounter(level)
			r.permanent = max_ranks
			r.weapons = ["drone_gun","beam","missiles"]
			r.modules = combination
			for id: String in r.weapons + r.modules: r.tuning[id] = 3
			r.start(49100+level,false)
			var bank := ProfileStore.new("")
			bank.data.cleared = level-1
			for n: int in range(1,level): bank.data.stars[str(n)] = 1
			bank.register_run(r.run_id)
			var row := drive(r, "idle", r.course.deadline+1)
			var award := bank.record(r)
			check(r.state == RunSession.State.LOST and r.station.fired==0 and r.station.passive_hits<=StationController.SUPPORT_CAPACITY and r.field.impacts==0, "maxed idle combat %d %s"%[level,combination])
			check(not award.is_empty() and award.credits==0 and award.total==0 and award.stars==0 and bank.data.stars.size()==level-1 and bank.data.cleared==level-1, "idle reward remains zero")
			results.append({"level":level,"modules":combination,"salvos":r.station.fired,"support_hits":r.station.passive_hits,"enemy_damage":r.damage_taken,"elapsed":row.active,"end":r.end_reason,"credits":award.get("credits",-1),"stars":award.get("stars",-1)})
	return results

func exercise() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var p := ProfileStore.new("")
	var accomplished := 0
	var first_upgrade := 0
	for n: int in range(1,Career.count()+1):
		var r := RunSession.new(RULES)
		r.course=Career.encounter(n)
		r.permanent=p.data.upgrades.duplicate()
		r.weapons=p.data.weapons.duplicate()
		r.modules=p.data.modules.duplicate()
		r.equipment=MetaCatalog.EQUIPMENT[MetaCatalog.EQUIPMENT.keys()[(n-1)%4]]
		r.start(49100+n,false)
		p.register_run(r.run_id)
		var row := drive(r,"priority",r.course.deadline+1)
		row.level=n
		row.goal=r.course.objective
		row.equipment=r.equipment.id
		var award := p.record(r)
		row.credits=award.get("credits",0)
		row.stars=award.get("stars",0)
		check(row.won,"career level %d [%s] %.1fs HP %d, kills %d, goal %d/%d" % [n,r.course.objective,r.elapsed,r.health,r.kills,r.objective_progress(),r.course.target])
		check(row.presses > 0 and row.drags > 0 and row.releases > 0 and row.target_switches > 0, "touch input on level %d" % n)
		if row.won: accomplished+=1
		if award.get("first_credits",0)>0:
			check(p.record(r).is_empty(),"one result payment %d"%n)
		if n in [9,10,29,30]: check((p.data.cleared>=Career.gate("endless"))==(n>=10) and (p.data.cleared>=Career.gate("boss_rush"))==(n>=30),"gates %d"%n)
		var price := Career.next_price(p.data)
		for id: String in ["weapon_damage","fire_rate","core_health","critical_power","crystal_gain"]:
			var rank := Career.rank(p.data,id)
			if Career.cost(id,rank)<=p.data.credits and p.buy_rank(id,rank)=="purchased":
				if first_upgrade==0: first_upgrade=n
				break
		row.next_price=price
		rows.append(row)
	var extra: Array[Dictionary]=[]
	for mode: String in MetaCatalog.MODES:
		var r := RunSession.new(RULES)
		r.mode=MetaCatalog.MODES[mode]
		r.permanent=p.data.upgrades.duplicate()
		r.start(5700,false)
		var limit := 1800.0 if mode in ["endless","boss_rush"] else 150.0
		var row := drive(r,"priority",limit)
		if r.active():
			r.pause()
			r.end_early()
		var wallet:=ProfileStore.new("")
		wallet.register_run(r.run_id)
		var reward:=wallet.record(r)
		row.credits=reward.get("credits",0)
		row.mode=mode
		if mode in ["endless","boss_rush"]:
			check(row.active>=60 and row.bosses>=2 and row.credits>0,"ladder "+mode+" "+str(row))
		else: check(row.won,"mission "+mode)
		extra.append(row)
	for n: int in [1,10,30,60,120,180,240,300]:
		for strategy: String in ["idle","priority"]:
			var r:=RunSession.new(RULES)
			r.course=Career.encounter(n)
			r.start(49100+n,false)
			var row:=drive(r,strategy,r.course.deadline+1)
			row.mode="base_"+strategy
			row.level=n
			extra.append(row)
	var price_table: Dictionary={}
	for id: String in Career.RULES.upgrades:
		var spec: Dictionary=Career.RULES.upgrades[id]
		var costs: Array[int]=[]
		for tier: int in int(spec.cap): costs.append(Career.cost(id,tier))
		price_table[id]={"costs":costs,"gate":spec.gate,"maximum":Career.effect_text(id,spec.cap)}
	var mastery := prove_mastery(p)
	var total_stars := 0
	for star: int in p.data.stars.values(): total_stars += star
	check(total_stars == Career.count()*3, "all 900 stars earned through actual battles")
	var out:=FileAccess.open(OUT+"campaign-routes.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"career":rows,"comparison":extra,"first_upgrade":first_upgrade,"won":accomplished,"prices":price_table,"reward_rules":Career.RULES.rewards,"mastery_replays":mastery,"total_stars":total_stars,"maxed_idle":idle_loadouts()},"  "))
	out.close()
	print("CAMPAIGN ROUTES won=%d/%d checks=%d failed=%d first_upgrade=%d stars=%d"%[accomplished,Career.count(),checks,failures,first_upgrade,total_stars])
	quit(1 if failures else 0)
