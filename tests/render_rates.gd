extends SceneTree

const Studio := preload("res://tests/studio.gd")
var studio := Studio.new()
var running := false
var ticks := 0
var frames := 0
var rows: Array[Dictionary]=[]

func _initialize() -> void: call_deferred("sweep")

func drive() -> void:
	if not running: return
	if ticks == 600:
		studio.game.set_physics_process(false)
		running=false
		return
	studio.pilot()
	ticks+=1

func sweep() -> void:
	studio.mount(self)
	physics_frame.connect(drive)
	var reference: Array=[]
	var failures:=0
	for rate: int in [30,60,120]:
		Engine.max_fps=rate
		studio.setup("chain",72)
		studio.game.set_physics_process(false)
		for i: int in range(12): await process_frame
		ticks=0
		frames=0
		running=true
		studio.game.set_physics_process(true)
		var start:=Time.get_ticks_usec()
		while running:
			await process_frame
			frames+=1
		var wall:float=(Time.get_ticks_usec()-start)/1000000.0
		var r:=studio.game.run
		var digest: Array=[r.score,r.health,r.kills,r.xp,r.caught_count,r.perfect_returns,r.perfect_catches,r.elapsed,r.rng.state,r.loadout.ranks.duplicate(),r.field.hostile.size(),r.field.returned.size()]
		if reference.is_empty(): reference=digest
		var equal:=reference==digest
		if not equal: failures+=1
		rows.append({"target":rate,"frames":frames,"ticks":ticks,"wall_s":wall,"fps":frames/wall,"state":digest,"same":equal})
	var f:=FileAccess.open("res://build/phase-6/qa/render-rates.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(rows,"  "))
	f.close()
	studio.game.free()
	await process_frame
	print("RENDER RATES failed=",failures)
	quit(1 if failures else 0)
