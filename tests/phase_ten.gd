extends SceneTree

const RULES := preload("res://resources/balance/arcade.tres")
const CATALOG := preload("res://resources/balance/arsenal.tres")
const PILOT := preload("res://tests/station_pilot.gd")
var checks := 0
var failures := 0
var measured: Dictionary = {}

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL Phase 10 ",description)

func range_run(guns: Array, mods: Array) -> RunSession:
	var r := RunSession.new(RULES)
	r.weapons = guns
	r.modules = mods
	for id: String in guns: r.tuning[id] = 3
	r.start(49101,false)
	r.level = 100
	r.director.formation([],1,0,0,3,1,0)
	return r

func target(r: RunSession, at: Vector2, spec: EnemySpec = WaveDirector.SHOOTER) -> OrbitEnemy:
	var ship := r.director.spawn(spec,at)
	ship.health=100000
	ship.max_health=ship.health
	return ship

func step_range(r: RunSession, frames: int) -> void:
	for i: int in frames:
		r.station.tick(1.0/60,r.director,r.field,r.rng)
		r.field.step(1.0/60,r.station,r.director)

func evolution(id: String) -> void:
	var recipe: Dictionary = CATALOG.evolutions[id]
	var guns: Array = [recipe.weapon]
	if id=="armada": guns.append("pulse")
	var r := range_run(guns,[recipe.module])
	var ship := target(r,Vector2(182,0))
	var rear := target(r,Vector2(248,0))
	var wing := target(r,Vector2(202,34))
	r._offer()
	check(r.choices.has(id),id+" offered from actual equipment")
	if not r.choices.has(id): return
	r.select(r.choices.find(id))
	check(r.station.evolved(id),id+" picked through normal choice")
	var press := InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	r.read_pointer(press,ship.pos)
	step_range(r,1000)
	var sys := r.station.systems
	check(sys.activations.get(id,0)>0,id+" changed its combat behavior")
	check(ship.health<ship.max_health,id+" dealt damage")
	if id in ["hyper_rail","solar_lance","shrapnel_storm","cluster_nova","thunder_vortex"]:
		check(rear.health<rear.max_health or wing.health<wing.max_health,id+" reached another real target")
	if id=="solar_lance":
		check(r.station.beam_end.x>100 and r.station.beam_end.x<ship.pos.x and r.station.beam_focus>1,"continuous beam ends on near hull")
	var count := r.station.fired
	press.pressed=false
	r.read_pointer(press,ship.pos)
	var previous := ship.health
	step_range(r,90)
	check(r.station.fired==count and r.station.beam_end==Vector2.ZERO and r.station.sustained==0,id+" no salvos after mouse up")
	if id=="solar_lance": check(is_equal_approx(previous,ship.health),"released beam deals no further damage")
	check(sys.areas.size()<=CombatSystems.LIMIT,id+" live area limit")
	measured[id]={"activations":sys.activations.duplicate(),"shots":count,"primary_hits":r.field.direct_impacts,"after_release":r.station.fired-count}

func modules() -> void:
	var catalog := ProfileStore.new("")
	catalog.data.cleared=300
	catalog.data.credits=20000
	for id: String in CATALOG.modules:
		check(catalog.gear_action(id,"buy",0)=="saved","buy "+id)
		var slots: Array = catalog.data.modules.duplicate()
		if slots.size() == 3:
			check(catalog.gear_action(id,"equip",slots)=="choose_slot" and slots==catalog.data.modules,"full slots require a choice")
			check(catalog.gear_action(id,"replace",[slots,slots[1]])=="saved","replace chosen support "+id)
		else: check(catalog.gear_action(id,"equip",slots)=="saved","equip "+id)
		check(id in catalog.data.modules and catalog.data.modules.size()<=3,"slot bound "+id)
	var r := range_run(["pulse"],["nanobots","emp","reactive_armor"])
	var ship := target(r,Vector2(170,0))
	var heavy := target(r,Vector2(178,18),WaveDirector.HEAVY)
	var boss := target(r,Vector2(155,0),WaveDirector.BOSS)
	for actor: OrbitEnemy in [ship,heavy,boss]:
		actor.state=OrbitEnemy.State.WINDUP
		actor.warning_length=1.0
		actor.warning=0.6
	for i: int in 8: r.station.systems.contact(r.station,ship,"pulse",false,r.director,r.field)
	check(r.station.systems.repair==3,"eight direct hits repair three hull")
	check(ship.stagger==1.1 and heavy.stagger==0.35 and is_equal_approx(boss.warning,0.78),"EMP resistance and cap")
	check(r.station.receive(3)==3 and r.station.receive(12)<12 and r.station.receive(12)==12,"heavy-hit reactive armor re-arm")
	for i: int in 30: r.station.systems.contact(r.station,ship,"pulse",false,r.director,r.field)
	check(r.station.systems.repair==3,"repair lockout")
	r=range_run(["gatling"],["critical_reactor","targeting","minefield"])
	ship=target(r,Vector2(175,0))
	r.handle(OrbitInput.Action.HOLD,ship.pos)
	for i: int in 20: r.station.systems.contact(r.station,ship,"gatling",true,r.director,r.field)
	check(r.station.systems.charges.get("critical_reactor",0)==1,"critical rate limit")
	for i: int in 2:
		r.station.systems.time+=0.5
		r.station.systems.contact(r.station,ship,"gatling",true,r.director,r.field)
	check(r.station.systems.reactor_ready and r.station.systems.lock_target()==ship,"critical bank and marked generation")
	var before := ship.health
	step_range(r,8)
	check(not r.station.systems.reactor_ready and ship.health<before,"reactor consumed and mine detonated")
	var activations := r.station.systems.activations.duplicate()
	r.handle(OrbitInput.Action.RELEASE,ship.pos)
	r.field.clear_encounter()
	r.station.systems.area("mine",ship.pos,72,1,20,3)
	step_range(r,75)
	check(r.station.systems.activations==activations,"secondary blasts never charge other modules")
	for i: int in 20: r.station.systems.area("mine",Vector2(320,0),72,5,20,3)
	check(r.station.systems.areas.size()==3,"mine capacity")
	step_range(r,320)
	check(r.station.systems.areas.is_empty(),"expired mine pool")
	r=range_run(["pulse"],["interceptors","gravity_well","multi_shot"])
	ship=target(r,Vector2(230,0))
	for i: int in 7: r.station.systems.contact(r.station,ship,"pulse",false,r.director,r.field)
	r.field.incoming(Vector2(190,0),0,80,3)
	r.field.incoming_shell(Vector2(190,0),Vector2.ZERO,4)
	step_range(r,1)
	check(r.field.hostile.size()==1 and r.field.hostile[0].behavior=="shell","interceptor chooses a removable bolt")
	check(r.station.systems.in_well(ship.pos),"gravity patch active")
	r.handle(OrbitInput.Action.HOLD,ship.pos)
	step_range(r,6)
	check(r.field.shots.size()==3 and r.station.systems.activations.get("multi_shot",0)==1,"multishot one pair with a cooldown")
	r=range_run(["pulse","scatter","railgun"],["multi_shot","armor_breaker"])
	var seen: Dictionary={}
	for i: int in 3:
		for key: String in r.station.draft(r.rng,""): seen[key]=true
	check(seen.has_all(["tri_pulse","shrapnel_storm","hyper_rail"]),"every eligible recipe rotates into view")

func enemy_roles() -> void:
	var r:=range_run(["pulse"],[])
	var d:=r.director
	d.formation([],1,6,6,2,1.1,3)
	var tank:=d.spawn(WaveDirector.HEAVY,Vector2(180,0))
	check(tank.armor>0,"armored hull has separate plate integrity")
	d.strike(tank,30,false,true,true)
	check(tank.armor==0,"piercing breaks plating")
	var parent:=d.spawn(WaveDirector.SWARM,Vector2(315,0))
	parent.splitter=true
	d.strike(parent,1000,false,true)
	check(d.pending_splits.size()==1,"split telegraph survives parent destruction")
	for i: int in 42: d.tick(1.0/60)
	var small:=0
	for e: OrbitEnemy in d.enemies: small+=int(e.miniature)
	check(small==2 and d.enemies.size()<=d.crowd,"two counted miniature ships")
	r.mode=MetaCatalog.MODES.boss_rush
	r.start(8728,false)
	r.select(0)
	r.field.incoming(Vector2(220,0),0,90,2)
	r.station.systems.area("gravity",Vector2(140,0),115,3,20,1)
	for actor: OrbitEnemy in r.director.enemies.duplicate():
		if actor.spec.boss:
			for phase: int in 3:
				if actor.guarded(): r.director.strike(actor.guard,100000,false,true,true)
				actor.weak_left=1
				r.director.strike(actor,100000,false,true,true)
	r.settle=0
	r.tick(1.0/60)
	check(r.sector==2 and r.field.hostile.is_empty() and r.station.systems.areas.is_empty(),"rush transition clears ordnance and fields")

func exercise() -> void:
	check(CATALOG.weapons.size()==10 and CATALOG.modules.size()==20 and CATALOG.evolutions.size()==10,"catalog totals")
	for lang: String in ["en","tr"]:
		var words: Translation=load("res://resources/i18n/"+lang+".tres")
		for id: String in CATALOG.evolutions:
			check(not words.get_message("item_"+id).is_empty() and not words.get_message("desc_"+id).is_empty(),lang+" recipe "+id)
	for id: String in CATALOG.evolutions: evolution(id)
	modules()
	enemy_roles()
	var app: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	app.developer_preview=true
	root.add_child(app)
	app.profile.data.reduced_motion=true
	app.profile.data.damage_numbers=true
	app._apply_settings()
	var stamp:=app.arena.clock
	app.arena._process(0.2)
	check(app.arena.clock==stamp and not app.arena.shake_enabled and app.arena.damage_numbers,"reduced motion preserves impact labels")
	app.queue_free()
	await process_frame
	var out:=FileAccess.open("res://build/release/1.0.0-build14/qa/evolutions.json",FileAccess.WRITE)
	if out: out.store_string(JSON.stringify(measured,"  "))
	print("PHASE TEN checks=%d failed=%d"%[checks,failures])
	quit(1 if failures else 0)
