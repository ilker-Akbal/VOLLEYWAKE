extends SceneTree

# Three identical synthetic players run against the actual monotonic clock and normal 60 Hz physics.
const PILOT := preload("res://tests/station_pilot.gd")
const RULES := preload("res://resources/balance/arcade.tres")
const WINDOW := 180.0
var lanes: Array[Dictionary]=[]
var started: int

func _initialize() -> void:
	for id: String in ["campaign","endless","boss_rush"]:
		var profile:=ProfileStore.new("")
		for n: int in range(1,61): profile.data.stars[str(n)]=2
		profile.data.cleared=60
		lanes.append({"id":id,"pilot":PILOT.new(),"p":profile,"r":RunSession.new(RULES),"bosses":0,"kills":0,"elites":0,"credits":0,"active":0.0,"delay":0.0,"attempts":0,"drafts":0,"losses":0})
		start(lanes.back())
	started=Time.get_ticks_usec()

func start(lane: Dictionary) -> void:
	var r: RunSession=lane.r
	var p: ProfileStore=lane.p
	r.mode=Career.MODE if lane.id=="campaign" else MetaCatalog.MODES[lane.id]
	r.course=Career.encounter(Career.next_level(p.data))
	r.permanent={"core_health":6,"weapon_damage":8,"fire_rate":5}
	r.weapons=["pulse","gatling"]
	r.modules=["orbit_shield"]
	r.start(1514+int(lane.attempts),false)
	p.register_run(r.run_id)
	lane.attempts+=1

func bank(lane: Dictionary) -> void:
	var r: RunSession=lane.r
	if r.state==RunSession.State.CHOOSING: r.select(0)
	if r.active():
		r.pause()
		r.end_early()
	var p: ProfileStore=lane.p
	var result:=p.record(r)
	if not result.is_empty():
		lane.bosses += r.boss_count
		lane.kills += r.kills
		lane.elites += r.elite_count
		lane.credits+=int(result.credits)
		lane.active+=r.elapsed
		lane.losses+=int(r.end_reason==&"breach")

func _physics_process(dt: float) -> bool:
	if Time.get_ticks_usec()-started >= int(WINDOW*1000000):
		var result: Array[Dictionary]=[]
		var seconds:=(Time.get_ticks_usec()-started)/1000000.0
		for lane: Dictionary in lanes:
			bank(lane)
			var row:=lane.duplicate()
			row.erase("p")
			row.erase("pilot")
			row.erase("r")
			row.erase("delay")
			row.wall=seconds
			row.active_cpm=60.0*float(row.credits)/float(row.active)
			row.wall_cpm=60.0*float(row.credits)/seconds
			result.append(row)
		var file:=FileAccess.open("res://build/phase-10/0.10.1/qa/credit-clock.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(result,"  "))
		file.close()
		print("CREDIT CLOCK ",JSON.stringify(result))
		quit()
		return false
	for lane: Dictionary in lanes:
		var r: RunSession=lane.r
		if lane.delay>0:
			lane.delay-=dt
			if lane.delay<=0:
				if r.state==RunSession.State.CHOOSING: lane.pilot.play(r)
				else: start(lane)
			continue
		lane.pilot.play(r)
		r.tick(dt)
		if r.state==RunSession.State.CHOOSING:
			lane.drafts+=1
			lane.delay=1.8
		elif r.state in [RunSession.State.WON,RunSession.State.LOST]:
			bank(lane)
			lane.delay=3.0
	return false
