extends SceneTree

const RULES := preload("res://resources/balance/arcade.tres")
const PILOT := preload("res://tests/station_pilot.gd")
var failed := false

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var rows: Array[Dictionary] = []
	for id: String in ["endless","boss_rush"]:
		var pilot := PILOT.new()
		var r := RunSession.new(RULES)
		r.mode=MetaCatalog.MODES[id]
		r.weapons=["pulse","railgun","plasma"]
		r.modules=["armor_breaker","minefield","gravity_well"]
		r.tuning={"pulse":2,"railgun":2,"plasma":2}
		r.start(8700,false)
		# This is a retention probe. Keep the same simulation instance alive for the entire hour.
		r.balance.health=10000000
		r.health=r.balance.health
		var memory: Array[Dictionary]=[]
		var deadline:=300
		var peak_enemies:=0
		var peak_bolts:=0
		var peak_patches:=0
		while r.elapsed<3600 and r.state not in [RunSession.State.WON,RunSession.State.LOST]:
			pilot.play(r)
			r.tick(1.0/60)
			peak_enemies=maxi(peak_enemies,r.director.allocations)
			peak_bolts=maxi(peak_bolts,r.field.pool.size()+r.field.shots.size()+r.field.hostile.size())
			peak_patches=maxi(peak_patches,r.station.systems.areas.size())
			if r.elapsed>=deadline:
				memory.append({"seconds":deadline,"bytes":OS.get_static_memory_usage(),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),
					"enemies":r.director.enemies.size(),"shots":r.field.shots.size(),"hostile":r.field.hostile.size(),"patches":r.station.systems.areas.size()})
				deadline+=300
		var drift:=int(memory.back().bytes)-int(memory.front().bytes) if not memory.is_empty() else 0
		failed=failed or r.elapsed<3600 or peak_enemies>RULES.enemy_limit or peak_bolts>RULES.hostile_limit+RULES.shot_limit or peak_patches>CombatSystems.LIMIT or memory.size()!=12 or absi(drift)>8388608
		rows.append({"mode":id,"seconds":r.elapsed,"sector":r.sector,"bosses":r.boss_count,"alloc_enemies":peak_enemies,"alloc_bolts":peak_bolts,"peak_areas":peak_patches,"samples":memory,"bytes_change_after_300s":drift})
	var out:=FileAccess.open("res://build/release/1.0.0-build14/qa/combat-memory.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(rows,"  "))
	print("COMBAT MEMORY scenarios=2 failed=",int(failed))
	quit(1 if failed else 0)
