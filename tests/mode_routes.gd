extends SceneTree

const RULES: GameBalance = preload("res://resources/balance/arcade.tres")
const Pilot := preload("res://tests/pilot.gd")
var failed := 0
var results: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("sweep")

func sweep() -> void:
	for eq: String in MetaCatalog.EQUIPMENT:
		for seed_value: int in [24, 73]:
			route(eq,"classic",seed_value,150)
	for id: String in MetaCatalog.MODES:
		if id != "classic":
			route("sentinel",id,72,3650 if id=="endless" else 155)
	var out := FileAccess.open("res://build/phase-8b/qa/mode-routes.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(results,"  "))
	out.close()
	print("MODE ROUTES routes=%d failed=%d" % [results.size(),failed])
	quit(1 if failed else 0)

func route(eq: String, id: String, seed_value: int, seconds: int) -> void:
	var r := RunSession.new(RULES)
	r.mode = MetaCatalog.MODES[id]
	r.equipment = MetaCatalog.EQUIPMENT[eq]
	r.start(seed_value,false)
	var peak_hostile := 0
	var peak_return := 0
	var peak_enemies := 0
	var before := Time.get_ticks_usec()
	var ticks := 0
	for tick: int in range(seconds*80):
		Pilot.play(r,4 if id=="fusion_lab" else 1)
		r.tick(1.0/60)
		ticks += 1
		peak_hostile = maxi(peak_hostile,r.field.hostile.size())
		peak_return = maxi(peak_return,r.field.returned.size())
		peak_enemies = maxi(peak_enemies,r.director.enemies.size())
		if r.state in [RunSession.State.WON,RunSession.State.LOST] or (id=="endless" and r.elapsed>=3600): break
	var passed := r.state==RunSession.State.WON if id!="endless" else r.elapsed>=3600 and r.boss_count>=10 and r.level==16
	passed = passed and peak_hostile<=RULES.hostile_limit and peak_return<=RULES.return_limit and peak_enemies<=4
	if r.mode.family == &"challenges":
		var wallet := ProfileStore.new("")
		wallet.register_run(r.run_id)
		var grant := wallet.record(r)
		passed = passed and int(grant.get("base", 0)) > 0 and grant.get("first") == r.mode.first_reward
	var sim_usec := Time.get_ticks_usec()-before
	var row := {"mode":id,"equipment":eq,"seed":seed_value,"seconds":snappedf(r.elapsed,0.01),"health":r.health,"score":r.score,"wave":r.stage_number(),"bosses":r.boss_count,"rank":r.level,"goal":r.challenge_progress(),"catches":r.caught_count,"hostile":peak_hostile,"returned":peak_return,"enemies":peak_enemies,"ticks":ticks,"sim_usec":sim_usec,"passed":passed}
	results.append(row)
	print("ROUTE4 ",JSON.stringify(row))
	if not passed: failed+=1
