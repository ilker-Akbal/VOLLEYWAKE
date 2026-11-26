extends SceneTree

const RULES := preload("res://resources/balance/arcade.tres")
const PILOT := preload("res://tests/station_pilot.gd")
const ADS := preload("res://tests/phase_five.gd")
var checks := 0
var failures := 0
var folder := ""

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, name: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("STATION FAIL ",name)

func fresh() -> RunSession:
	var run:=RunSession.new(RULES)
	run.start(34,false)
	run.director.formation([],0,4,0,5,1,0)
	return run

func systems() -> void:
	var r:=fresh()
	for i: int in 90: r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.fired==0,"empty field conserves fire")
	var left:=r.director.spawn(WaveDirector.HEAVY,Vector2(-300,0))
	var right:=r.director.spawn(WaveDirector.HEAVY,Vector2(340,0))
	r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.target==left and r.station.fired==1 and r.field.hostile.is_empty(),"starter fires its own ammunition")
	r.handle(OrbitInput.Action.HOLD,right.pos)
	r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.target==right and r.station.manual,"manual priority overrides nearest")
	var before:=r.station.fired
	r.handle(OrbitInput.Action.RELEASE,right.pos)
	check(not r.station.manual and r.station.fired==before,"release changes targeting without firing")
	right.health=0
	r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.target==left,"immediate replacement of dead target")
	before=r.station.scan_count
	for i: int in 60: r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.scan_count-before<8,"cached target avoids per-frame scans")
	r.pause()
	r.handle(OrbitInput.Action.HOLD,Vector2.UP*220)
	var elapsed:=r.elapsed
	r.tick(1)
	check(r.elapsed==elapsed and not r.station.manual,"pause cancels gesture and simulation")
	r.resume()
	var pointer:=OrbitInput.new()
	var touch:=InputEventScreenTouch.new()
	touch.index=2
	touch.pressed=true
	check(pointer.read(touch)==OrbitInput.Action.HOLD,"first finger owns input")
	touch.index=3
	check(pointer.read(touch)==OrbitInput.Action.NONE,"second contact ignored")
	pointer.reset()
	var by_weapon: Dictionary={}
	for weapon: String in StationController.CATALOG.weapons:
		r=fresh()
		r.station=StationController.new({},[weapon],[],{},r.equipment)
		var victim:=r.director.spawn(WaveDirector.SHOOTER,Vector2(250,0))
		var second:=r.director.spawn(WaveDirector.SHOOTER,Vector2(300,16))
		victim.health=2000
		second.health=2000
		var peak:=0
		for i: int in 150:
			r.station.tick(1.0/60,r.director,r.field,r.rng)
			r.field.step(1.0/60,r.station,r.director)
			peak=maxi(peak,r.field.shots.size())
		by_weapon[weapon]=r.field.discharges
		check(r.field.impacts>0 and victim.health+second.health<4000,"weapon inflicts damage "+weapon)
		match weapon:
			"railgun","tesla","plasma": check(victim.health<2000 and second.health<2000,"piercing, chaining or blast hits both "+weapon)
			"frost": check(victim.slow_left>0,"frost slow")
			"scatter": check(peak>=4,"scatter launches a fan")
			"beam": check(peak==0 and r.field.impacts>=10,"continuous instant beam")
			"missiles":
				r.station.clocks.clear()
				r.station.tick(1.0/60,r.director,r.field,r.rng)
				var b:=r.field.shots.back() as EnergyBolt
				var initial:=b.velocity
				victim.pos=Vector2(260,160)
				r.field.step(.1,r.station,r.director)
				check(b.target==victim and initial.angle_to(b.velocity)>0.1,"missile steers after launch")
	check(by_weapon.gatling>by_weapon.pulse*2,"gatling cadence")
	for equipment: String in MetaCatalog.EQUIPMENT:
		var s:=StationController.new({"shield_array":10,"shield_drive":20},["pulse"],["orbit_shield"],{"orbit_shield":3},MetaCatalog.EQUIPMENT[equipment])
		s.install("capacitor")
		s.install("capacitor")
		check(s.segments()<=6 and s.half_arc()*s.segments()*2<TAU*0.6,"coverage cap "+equipment)
		check(not s.intercept(Vector2.from_angle(PI/s.segments())*145),"gaps stay vulnerable "+equipment)
		for i: int in s.shield_durability(): check(s.intercept(Vector2.RIGHT*145),"automatic segment blocks "+equipment)
		check(s.shield_wait>1 and not s.intercept(Vector2.RIGHT*145),"shield depletes "+equipment)
		s.tick(s.shield_recharge()+.1,r.director,r.field,r.rng)
		check(s.shield_hp==s.shield_durability(),"shield replenishes "+equipment)
	for module: String in StationController.CATALOG.modules:
		var s:=StationController.new({},["pulse"],[module],{},r.equipment)
		var e:=r.director.spawn(WaveDirector.HEAVY,Vector2.RIGHT*180)
		s.tick(.1,r.director,r.field,r.rng)
		match module:
			"barrier": check(s.receive(10)==0 and s.receive(10)==10,"barrier recharge gate")
			"repair": check(s.repair_due==2,"repair tick")
			"blades": check(e.health<e.max_health,"blade inner orbit")
			"drone": check(s.clocks.has("drone_gun"),"independent support gun")
			"cooling":
				s.heat=4.0
				s.clocks.pulse=10.0
				s.tick(1,r.director,r.field,r.rng)
				check(s.heat<3,"cooling dissipates heat")
			"amplifier","booster","critical","collector","orbit_shield": check(s.stacks(module)==1,"module acquisition "+module)
	for id: String in StationController.CATALOG.powers:
		var s:=StationController.new({},["pulse"],["orbit_shield"],{},r.equipment)
		s.install(id)
		s.install(id)
		s.install(id)
		check(s.rank(id)==2,"temporary power cap "+id)
	var reset:=RunSession.new(RULES)
	reset.permanent={"core_health":4}
	reset.start(9,false)
	reset.station.install("echo")
	reset.start(9,false)
	check(reset.health==112 and reset.station.rank("echo")==0,"restart resets temporary powers only")

func finances() -> void:
	var p:=ProfileStore.new("")
	var caps:=0
	for id: String in Career.RULES.upgrades:
		var max_rank:=int(Career.RULES.upgrades[id].cap)
		var prior:=0
		for i: int in max_rank:
			var price:=Career.cost(id,i)
			check(price>prior,"monotonic "+id+" "+str(i))
			prior=price
		caps+=max_rank
	check(caps==160,"permanent progression depth")
	check(p.buy_rank("core_health",0)=="unavailable","insufficient credits")
	p.data.credits=1500000
	p.data.cleared=300
	for id: String in Career.RULES.upgrades:
		for i: int in int(Career.RULES.upgrades[id].cap):
			check(p.buy_rank(id,i)=="purchased","buy valid rank "+id)
		var before:=int(p.data.credits)
		check(p.buy_rank(id,100)=="unavailable" and p.data.credits==before,"rank cap "+id)
	p=ProfileStore.new("")
	p.data.credits=1000
	check(p.gear_action("railgun","buy",0)=="unavailable","career acquisition gate")
	check(p.gear_action("orbit_shield","buy",0)=="saved" and p.data.credits==900,"shield permanently bought")
	check(p.gear_action("orbit_shield","buy",0)=="unavailable" and p.data.credits==900,"gear cannot double-charge")
	check(p.data.modules.is_empty() and p.gear_action("orbit_shield","equip",[])=="saved","optional shield explicitly equipped")
	check(p.gear_action("orbit_shield","remove",[])=="unavailable","stale equipment change")
	check(p.gear_action("pulse","remove",["pulse"])=="unavailable","starter always available")
	check(p.gear_action("pulse","tune",0)=="saved" and p.gear_action("pulse","tune",0)=="unavailable","tune CAS")
	p=ProfileStore.new("")
	var r:=fresh()
	p.register_run(r.run_id)
	r.state=RunSession.State.LOST
	r.elapsed=3
	r.field.impacts=9
	check(p.record(r).credits==0,"short-round credit farm")
	r=fresh()
	p.register_run(r.run_id)
	r.field.impacts=25
	r.kills=8
	r.elapsed=33
	r.state=RunSession.State.LOST
	r.end_reason=&"breach"
	check(p.record(r).credits>0 and p.data.cleared==0,"meaningful defeat keeps credits without advancing")
	for attempt: int in 3:
		r=fresh()
		p.register_run(r.run_id)
		r.elapsed=64 if attempt!=1 else 30
		r.damage_taken=8 if attempt!=1 else 0
		r.field.impacts=25
		r.state=RunSession.State.WON
		var grant:=p.record(r)
		check(int(grant.first_credits)>0 if attempt==0 else grant.first_credits==0,"one first-clear payout")
		check(grant.new_stars==[1,2,0][attempt] and p.data.stars["1"]==[1,3,3][attempt],"persistent best stars")
		check(p.record(r).is_empty(),"identical ticket rejected")
		check(p.settled_result(r.run_id)==grant,"durable result can reopen without reminting")
	var path:=folder.path_join("legacy.json")
	p=ProfileStore.new(path)
	var digest:="v3-google-token".sha256_text()
	p.record_purchase("android","crystals_550",digest,1,false)
	p.record_purchase("android","remove_ads","v3-entitled".sha256_text(),1,false)
	var old: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	old.version=3
	old.crystals=82
	old.trained=true
	old.owned=["sentinel","core_cyan","core_solar"]
	old.best=54321
	old.runs=84
	old.records={"classic":{"score":54321,"seconds":106,"wins":2}}
	old.achieved=["learned"]
	ADS.write_fixture(path,JSON.stringify(old))
	p=ProfileStore.new(path)
	check(p.paid_balance()==550 and p.owns("remove_ads") and p.owns("core_solar") and p.data.achieved.has("learned") and p.data.crystals==82,"v3 ledger, ownership, badges and both wallets")
	check(not p.data.station_trained and p.data.trained and p.data.legacy.best==54321 and p.data.legacy.runs==84 and p.data.best==0 and p.data.records.is_empty() and p.data.cleared==0,"archive distinct from new records")
	p.save()
	p=ProfileStore.new(path)
	check(p.data.legacy.records.classic.score==54321 and p.data.credits==0 and p.data.commerce.entries.has(digest),"migration durable")

func interface() -> void:
	var game: OrbitGame=preload("res://scenes/game/main.tscn").instantiate()
	game.profile=ProfileStore.new("")
	root.add_child(game)
	game.set_physics_process(false)
	for lang: String in ["en","tr"]:
		TranslationServer.set_locale(lang)
		game.ui.refresh(false)
		for id: String in StationController.CATALOG.weapons.keys()+StationController.CATALOG.modules.keys():
			check(tr("item_"+id)!="item_"+id and tr("desc_"+id)!="desc_"+id,"localized item "+lang+" "+id)
		for rect: Rect2 in [Rect2(12,40,330,640),Rect2(0,0,390,844),Rect2(0,30,690,820)]:
			game.ui.arrange(rect,game.arena)
			for child: Control in game.ui.menu.get_children():
				if child is Button: check(rect.grow(1).encloses(child.get_global_rect()),"home safe "+child.name)
		game._command(&"start_mode","endless")
		check(game.run.state==RunSession.State.MENU,"locked endless launch rejected")
		game._command(&"map")
		check(game.ui.overlay.card.get_node("Level2").disabled and game.ui.overlay.card.get_child_count()<50,"paged locked map")
		game._command(&"back")
	game._command(&"play")
	check(game.run.course.number==1 and game.run.tutorial_active,"direct battle enters new tutorial")
	for i: int in 3800:
		PILOT.play(game.run)
		game.run.tick(1.0/60)
		if game.run.state==RunSession.State.WON: break
	check(game.profile.data.station_trained and game.profile.data.cleared==1 and game.run.reward.credits>=80,"real first battle tutorial XP, draft and credit settlement")
	game._command(&"guide_shield")
	check(game.ui.overlay.shown==&"arsenal" and game.ui.overlay.career.selected=="orbit_shield","first result guides shield unlock")
	var wallet := int(game.profile.data.credits)
	game.ui.overlay.card.get_node("Acquire").pressed.emit()
	check(game.profile.data.credits==wallet-100 and not game.profile.data.modules.has("orbit_shield"),"workshop buys shield for the displayed price")
	game.ui.overlay.card.get_node("Equip").pressed.emit()
	game._command(&"menu")
	game._command(&"play")
	check(game.run.course.number==2 and not game.run.tutorial_active,"next career level")
	check(game.run.station.segments()==1 and game.run.station.shield_hp>0,"equipped workshop shield starts in orbit")
	var survival := Career.encounter(3)
	game.run.state=RunSession.State.WON
	game.run.kills=survival.survival_mastery_kills()-1
	check(survival.fresh_stars(game.run)==2,"survival bonus requires the displayed kill goal")
	game.run.kills+=1
	check(survival.fresh_stars(game.run)==3,"survival mastery at the exact preview threshold")
	for lang: String in ["en","tr"]:
		TranslationServer.set_locale(lang)
		check(survival.mastery_text()==tr("stars_survive") % game.run.kills,"localized survival preview "+lang)
	game.queue_free()
	await process_frame

func exercise() -> void:
	folder=OS.get_temp_dir().path_join("volleywake-station-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(folder)
	systems()
	finances()
	await interface()
	ADS.units(check,folder)
	await ADS.interface(check,self)
	for filename: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(filename))
	DirAccess.remove_absolute(folder)
	print("STATION TESTS checks=%d failed=%d"%[checks,failures])
	quit(1 if failures else 0)
