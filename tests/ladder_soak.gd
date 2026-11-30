extends SceneTree
const PILOT:=preload("res://tests/station_pilot.gd")
var pilot := PILOT.new()
const RULES:=preload("res://resources/balance/arcade.tres")
var failed := false

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var result: Array[Dictionary]=[]
	for id: String in ["campaign","endless","boss_rush"]:
		var ticks:=0
		var total:=0.0
		var attempts:=0
		var longest:=0.0
		var enemies := 0
		var pool := 0
		var patches := 0
		var bolts := 0
		var peak:=0
		var bosses:=0
		var deaths:=0
		var data:=ProfileStore.new("")
		while total<3600:
			var r:=RunSession.new(RULES)
			r.mode=Career.MODE if id=="campaign" else MetaCatalog.MODES[id]
			r.course=Career.encounter(Career.next_level(data.data))
			r.weapons=["pulse","railgun"]
			r.modules=["orbit_shield","repair"]
			r.permanent={"core_health":8,"fire_rate":8,"weapon_damage":8}
			r.start(8700+attempts,false)
			data.register_run(r.run_id)
			var target:=3600.0-total
			while r.elapsed<target and r.state not in [RunSession.State.WON,RunSession.State.LOST]:
				pilot.play(r)
				r.tick(1.0/60)
				ticks+=1
				enemies=maxi(enemies,r.director.enemies.size())
				pool=maxi(pool,r.director.allocations)
				patches=maxi(patches,r.station.systems.areas.size())
				bolts=maxi(bolts,r.field.pool.size()+r.field.hostile.size()+r.field.shots.size())
				peak=maxi(peak,r.field.shots.size()+r.field.hostile.size())
			if r.state==RunSession.State.CHOOSING: r.select(0)
			if r.active():
				r.pause()
				r.end_early()
			failed=failed or data.record(r).is_empty() or r.elapsed<0.01
			deaths+=int(r.end_reason==&"breach")
			attempts+=1
			total+=r.elapsed
			longest=maxf(longest,r.elapsed)
			bosses+=r.boss_count
			if failed: break
		failed=failed or peak>RULES.hostile_limit+RULES.shot_limit or bosses==0 or pool>RULES.enemy_limit or patches>CombatSystems.LIMIT or bolts>RULES.hostile_limit+RULES.shot_limit
		result.append({"max_enemies":enemies,"allocated_enemies":pool,"allocated_bolts":bolts,"max_areas":patches,"mode":id,"active_seconds":total,"ticks":ticks,"attempts":attempts,"longest_run":longest,"bosses":bosses,"peak_projectiles":peak,"deaths":deaths,"credits":data.data.credits})
	var f:=FileAccess.open("res://build/release/1.0.0-build14/qa/ladder-soak.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"  "))
	f.close()
	print("LADDER SOAK scenarios=3 failed=",int(failed))
	quit(1 if failed else 0)
