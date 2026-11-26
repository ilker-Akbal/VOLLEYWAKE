extends SceneTree

const PILOT := preload("res://tests/station_pilot.gd")
const RULES := preload("res://resources/balance/arcade.tres")
const OUT := "res://build/phase-9/qa/"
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
	var ticks := 0
	var decisions := 0
	var peak := 0
	while ticks < ceili(max_seconds*65)+1200:
		if r.state==RunSession.State.CHOOSING: decisions+=1
		PILOT.play(r,strategy)
		r.tick(1.0/60)
		ticks+=1
		peak=maxi(peak,r.field.hostile.size()+r.field.shots.size())
		if r.state in [RunSession.State.WON,RunSession.State.LOST] or r.elapsed>=max_seconds: break
	return {"active":snappedf(r.elapsed,.01),"wall_ticks":ticks,"drafts":decisions,"peak":peak,"kills":r.kills,"health":r.health,"bosses":r.boss_count,"elites":r.elite_count,"shots":r.field.discharges,"hits":r.field.impacts,"damage":r.damage_taken,"sectors":r.sector,"focused":r.focused_hits,"won":r.state==RunSession.State.WON}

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
	var out:=FileAccess.open(OUT+"campaign-routes.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"career":rows,"comparison":extra,"first_upgrade":first_upgrade,"won":accomplished,"prices":price_table,"reward_rules":Career.RULES.rewards},"  "))
	out.close()
	print("CAMPAIGN ROUTES won=%d/%d checks=%d failed=%d first_upgrade=%d"%[accomplished,Career.count(),checks,failures,first_upgrade])
	quit(1 if failures else 0)
