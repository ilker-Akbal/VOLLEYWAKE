extends SceneTree

const RULES := preload("res://resources/balance/arcade.tres")
const PILOT := preload("res://tests/station_pilot.gd")
var pilot := PILOT.new()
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
	for i: int in 240: r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.target == null and r.station.fired == 0, "idle weapons ignore visible enemies")
	r.handle(OrbitInput.Action.HOLD,right.pos)
	for i: int in 90: r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.target == right and r.station.fired >= 3 and r.station.firing, "held starter sustains directional fire")
	r.handle(OrbitInput.Action.MOVE, left.pos)
	r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.target==left and is_equal_approx(r.station.barrel,left.pos.angle()), "drag changes barrel and aim immediately")
	var before := r.station.fired
	r.handle(OrbitInput.Action.RELEASE,left.pos)
	for i: int in 90: r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(not r.station.firing and r.station.fired==before and r.station.target==null,"release stops every new salvo")
	r.handle(OrbitInput.Action.MOVE, left.pos)
	check(not r.station.firing, "orphan motion cannot rearm fire")
	r.handle(OrbitInput.Action.HOLD,Vector2.UP*320)
	before = r.station.scan_count
	for i: int in 120: r.station.tick(1.0/60,r.director,r.field,r.rng)
	check(r.station.target==null and r.field.shots.back().velocity.normalized().dot(Vector2.UP)>0.999, "empty lane fires ahead without pulling toward a lateral enemy")
	check(r.station.scan_count-before<=18,"bounded target scanning including empty aim")
	r.pause()
	r.handle(OrbitInput.Action.HOLD,Vector2.UP*220)
	var elapsed:=r.elapsed
	r.tick(1)
	check(r.elapsed==elapsed and not r.station.firing,"pause cancels gesture and simulation")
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
		for i: int in 90: r.station.tick(1.0/60,r.director,r.field,r.rng)
		check(r.field.discharges == 0, "idle never fires " + weapon)
		r.handle(OrbitInput.Action.HOLD,victim.pos)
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
		var fired_before := r.field.discharges
		r.handle(OrbitInput.Action.RELEASE,victim.pos)
		for i: int in 90:
			r.station.tick(1.0/60,r.director,r.field,r.rng)
			r.field.step(1.0/60,r.station,r.director)
		check(r.field.discharges == fired_before, "every family stops on release " + weapon)
	check(by_weapon.gatling>=1.65*by_weapon.pulse and by_weapon.gatling<=2.7*by_weapon.pulse,"gatling cadence")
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
		r=fresh()
		var e:=r.director.spawn(WaveDirector.HEAVY,Vector2.RIGHT*180)
		s.tick(.1,r.director,r.field,r.rng)
		match module:
			"barrier": check(s.receive(10)==0 and s.receive(10)==10,"barrier recharge gate")
			"repair": check(s.repair_due==2,"repair tick")
			"blades": check(e.health<e.max_health,"blade inner orbit")
			"drone": check(s.passive_hits == 1 and r.field.discharges == 0,"limited drone pulse uses support charge")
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
	var current: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	current.erase("hold_trained")
	current.station_trained = true
	current.cleared = 10
	current.stars = {}
	for n: int in range(1,11): current.stars[str(n)] = 2
	current.credits = 192
	ADS.write_fixture(path, JSON.stringify(current))
	p = ProfileStore.new(path)
	check(not p.data.hold_trained and p.data.station_trained and p.data.cleared==10 and p.data.credits==192 and p.data.stars["10"]==2 and p.paid_balance()==550 and p.owns("remove_ads"), "existing 0.9.0 career and commerce survive new control tutorial")

func finger(game: OrbitGame, index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = down
	event.position = game.arena.to_global(point)
	game._input(event)

func motion(game: OrbitGame, index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = game.arena.to_global(point)
	game._input(event)

func controls() -> void:
	var game: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	game.profile = ProfileStore.new("")
	root.add_child(game)
	game.set_physics_process(false)
	game._command(&"play")
	var r := game.run
	finger(game,1,Vector2.ZERO,true)
	finger(game,2,Vector2(0,-770),true)
	check(r.pointer.owner == OrbitInput.FREE and not r.station.firing,"centre and HUD cannot steal the first valid contact")
	var center := game.arena.to_local((game.ui.hud.get_global_transform()*game.ui.hud.strip()).get_center())
	var shift := Vector2(game.ui.hud.strip().size.x/4.8,0)
	finger(game,3,center,true)
	finger(game,4,center+shift,true)
	motion(game,4,center-shift)
	finger(game,4,center,false)
	check(r.station.firing and r.pointer.owner==3 and r.station.aim==Vector2.UP,"first touch keeps aim and rejects the second finger")
	motion(game,3,Vector2.ZERO)
	check(not r.station.firing and r.pointer.owner == OrbitInput.FREE,"leaving the control strip cancels")
	finger(game,3,center,true)
	motion(game,3,center+shift)
	for i: int in 40: r.tick(1.0/60)
	check(r.station.fired>=2 and r.station.aim.distance_to(Vector2.RIGHT)<0.02,"relative swipe turns a quarter circle")
	var last_bolt: EnergyBolt = r.field.shots.back()
	var position := last_bolt.pos
	finger(game,3,center+shift,false)
	var previous := r.field.discharges
	for i: int in 25: r.tick(1.0/60)
	check(previous==r.field.discharges and position!=last_bolt.pos,"in-flight projectile continues beyond the release")
	for interruption: String in ["pause","focus","choice","ad","billing"]:
		finger(game,3,center,true)
		r.tick(1.0/60)
		match interruption:
			"pause":
				game._command(&"pause")
				game._command(&"resume")
			"focus":
				game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
				game._command(&"resume")
			"choice":
				r._offer()
				game._command(&"pick",0)
			"ad":
				game._ad_fullscreen(true)
				finger(game,5,Vector2.UP*210,true)
				game._ad_fullscreen(false)
			"billing":
				game.billing.flow_product = "crystals_100"
				game.billing.changed.emit()
				finger(game,5,Vector2.UP*210,true)
				game.billing.flow_product = ""
				game.billing.changed.emit()
		if r.state == RunSession.State.PAUSED: r.resume()
		for frame: int in 181: r.tick(1.0/60)
		previous = r.field.discharges
		motion(game,3,Vector2.UP*290)
		for i: int in 50: r.tick(1.0/60)
		check(not r.station.firing and r.pointer.owner==OrbitInput.FREE and previous==r.field.discharges,interruption+" clears ownership until a new press")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	var before_aim := r.station.aim
	mouse.position = game.arena.to_global(center)
	mouse.pressed = true
	game._input(mouse)
	var move := InputEventMouseMotion.new()
	move.position = game.arena.to_global(center+shift)
	game._input(move)
	check(r.station.firing and r.station.aim.distance_to(before_aim.rotated(PI/2))<0.02 and r.pointer.owner==OrbitInput.MOUSE,"left mouse drag steers like touch")
	mouse.pressed = false
	game._input(mouse)
	game._input(move)
	check(not r.station.firing and r.pointer.owner==OrbitInput.FREE,"mouse lift stops and hover never fires")
	game.queue_free()
	await process_frame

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
		pilot.play(game.run, "priority", game)
		game.run.tick(1.0/60)
		if game.run.state==RunSession.State.WON: break
	check(game.profile.data.hold_trained and game.profile.data.station_trained and game.profile.data.cleared==1 and game.run.reward.credits>=80,"real first battle tutorial XP, draft and credit settlement")
	game._command(&"guide_shield")
	check(game.ui.overlay.shown==&"arsenal" and game.ui.overlay.collection.hangar.item=="orbit_shield","first result guides shield unlock")
	var wallet := int(game.profile.data.credits)
	(game.ui.overlay.find_child("Acquire",true,false) as Button).pressed.emit()
	check(game.profile.data.credits==wallet-100 and not game.profile.data.modules.has("orbit_shield"),"workshop buys shield for the displayed price")
	(game.ui.overlay.find_child("Equip",true,false) as Button).pressed.emit()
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
	await controls()
	await interface()
	ADS.units(check,folder)
	await ADS.interface(check,self)
	for filename: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(filename))
	DirAccess.remove_absolute(folder)
	print("STATION TESTS checks=%d failed=%d"%[checks,failures])
	quit(1 if failures else 0)
