extends "res://tests/phase_four_visual.gd"

# Deterministic render ceiling. Every submitted frame has 48 + 64 bolts and 88 effects.
func setup_fixed() -> void:
	game=MAIN.instantiate()
	game.profile=ProfileStore.new("")
	game.developer_preview=true
	root.add_child(game)
	game.set_physics_process(false)
	game.arena.set_process(false)
	game.arena.set_cover(false)
	game.run.mode=MetaCatalog.MODES.endless
	game.run.equipment=MetaCatalog.EQUIPMENT.accumulator
	game.run.start(77,false)
	for spec: UpgradeSpec in Loadout.CATALOG:
		game.run.loadout.install(spec)
		game.run.loadout.install(spec)
	game.run.shield.ammo.capacity=game.run.capacity_with_power()
	game.arena.look={"core":"core_arctic","shield":"shield_lattice","trail":"trail_ribbon","equipment":"accumulator"}
	for i: int in range(48):
		game.run.field.incoming(Vector2.from_angle(TAU*i/48)*(200+i*3),i%4)
	for i: int in range(64):
		var bolt:=EnergyBolt.new()
		var axis:=Vector2.from_angle(TAU*i/64)
		bolt.reset(axis*(120+i*4),axis*350,i%4,2,4)
		game.run.field.returned.append(bolt)
	for i: int in range(game.run.shield.ammo.capacity): game.run.shield.ammo.store(0)
	for i: int in range(88):
		var axis:=Vector2.from_angle(i*2.399963)
		game.arena.fx._emit(axis*(60+i*3),axis*85,Ink.AQUA,1.0,32 if i%11==0 else 4,i%11==0)

func showcase() -> void:
	setup_fixed()
	var intervals: Array[float]=[]
	var draws: Array[float]=[]
	var engine_time: Array[float]=[]
	var physics: Array[float]=[]
	var last:=Time.get_ticks_usec()
	print("PROFILE_STAGE locked_48_64_88_14")
	for i: int in range(900):
		game.arena.clock=float(i)/120
		for j: int in range(88):
			var particle:=game.arena.fx.active[j]
			particle.left=1.0-fmod(float(i+j)/60,0.95)
		game.arena.queue_redraw()
		await process_frame
		var now:=Time.get_ticks_usec()
		if i>=300:
			intervals.append((now-last)*0.001)
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			engine_time.append(1000*Performance.get_monitor(Performance.TIME_PROCESS))
			physics.append(1000*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
		last=now
	var total:=0.0
	var over8:=0
	var over16:=0
	for ms: float in intervals:
		total+=ms
		over8+=int(ms>1000.0/120)
		over16+=int(ms>1000.0/60)
	intervals.sort()
	draws.sort()
	engine_time.sort()
	physics.sort()
	var r:=game.run
	var valid:=r.shield.ammo.units==14 and r.field.hostile.size()==48 and r.field.returned.size()==64 and game.arena.fx.active.size()==88
	var result:Dictionary={"frames":intervals.size(),"fps":1000.0*intervals.size()/total,"p50":intervals[299],"p95":intervals[569],"p99":intervals[593],"max":intervals[-1],"over8_fraction":float(over8)/600,"over16_fraction":float(over16)/600,"draws_p95":draws[569],"process_p95":engine_time[569],"physics_p95":physics[569],"hostile":r.field.hostile.size(),"returned":r.field.returned.size(),"fx":game.arena.fx.active.size(),"ammo":r.shield.ammo.units,"valid":valid}
	var file:=FileAccess.open("res://build/phase-6/qa/fixed-load.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"  "))
	file.close()
	game.free()
	await process_frame
	print("FIXED LOAD ",JSON.stringify(result))
	quit(0 if valid else 1)
