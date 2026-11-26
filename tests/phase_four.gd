extends RefCounted

const P2 := preload("res://tests/phase_two.gd")
const RULES: GameBalance = preload("res://resources/balance/arcade.tres")
const MAIN := preload("res://scenes/game/main.tscn")

class VerifiedTestBonus extends RewardVerifier:
	func accepts(transaction: String, id: String) -> bool:
		return transaction.begins_with("test-") and not id.is_empty()

static func _write(path: String, content: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(content)
	file.close()

static func sample(profile: ProfileStore, mode: String = "classic", catches: int = 12, won: bool = false) -> RunSession:
	var r := RunSession.new(RULES)
	r.mode = MetaCatalog.MODES[mode]
	r.start(77,false)
	profile.register_run(r.run_id)
	r.caught_count = catches
	r.return_hits = floori(catches/2.0)
	r.elapsed = 25.0
	r.score = catches*30
	r.state = RunSession.State.WON if won else RunSession.State.LOST
	r.end_reason = &"objective" if won else &"standard"
	return r

static func _equipped_payload(eq: EquipmentSpec, spec: UpgradeSpec, rank: int, energy: int) -> bool:
	var r := RunSession.new(RULES)
	r.equipment = eq
	r.start(24, false)
	for i: int in range(rank):
		r.loadout.install(spec)
	var capacity := r.capacity_with_power()
	r.shield.ammo.capacity = capacity
	r.handle(OrbitInput.Action.HOLD, P2.AXIS)
	# Catch a real, centered bolt of the payload type, then fill to capacity.
	P2.capture(r, energy)
	if r.caught_count != 1 or (spec.key == &"nova" and r.nova_left <= 0): return false
	while r.shield.ammo.units < capacity:
		if not r.shield.ammo.store(energy): return false
	r.handle(OrbitInput.Action.RELEASE, P2.AXIS)
	if r.field.returned.is_empty() or not is_equal_approx(r.shield.cooldown, r.balance.recovery): return false
	var bolt := r.field.returned[0]
	var k := rank - 1
	if (energy == AmmoInventory.Energy.PULSE) != bolt.native_pulse: return false
	if energy == AmmoInventory.Energy.PRISM and r.field.returned.size() < 3: return false
	match spec.key:
		&"ricochet": return bolt.bounces == spec.bounces[k]
		&"split": return bolt.split_pierces == spec.split_pierces[k]
		&"fusion": return bolt.fused and bolt.pierces == spec.fusion_pierces[k]
		&"overcharge": return bolt.charge != null and is_equal_approx(bolt.charge.pulse, spec.pulse_radius[k])
		&"chain": return is_equal_approx(bolt.volley.jump_range, spec.jump_range[k])
		&"echo": return r.field.returned.any(func(b: EnergyBolt) -> bool: return is_equal_approx(b.delay, spec.echo_delay[k]))
		&"nova": return is_equal_approx(r.loadout.nova_range(), spec.nova_radius[k])
		&"capacitor": return capacity == eq.capacity + spec.extra_slots[k] and r.shield.ammo.units == r.balance.costs[energy]
	return false

static func units(check: Callable, dir: String) -> void:
	var rules := MetaCatalog.RULES
	check.call(rules.achievements.size()>=20 and MetaCatalog.MODES.size()==11 and MetaCatalog.EQUIPMENT.size()==4 and rules.cosmetics.size()==30,"Complete equipment, challenge, achievement and cosmetic catalogs")
	var eqs := MetaCatalog.EQUIPMENT
	check.call(eqs.titan.arc_scale>1 and eqs.titan.recovery_scale>1 and eqs.phantom.arc_scale<1 and eqs.phantom.recovery_scale<1 and eqs.accumulator.capacity==10 and eqs.accumulator.arc_scale<1,"Equipment has explicit mechanical trade-offs")
	for id: String in eqs:
		var r := RunSession.new(RULES)
		r.equipment=eqs[id]
		r.start(72,false)
		check.call(is_equal_approx(r.balance.shield_half_angle,RULES.shield_half_angle*eqs[id].arc_scale) and is_equal_approx(r.balance.recovery,RULES.recovery*eqs[id].recovery_scale),"Applied arc and recovery "+id)
		r.handle(OrbitInput.Action.HOLD, P2.AXIS)
		P2.capture(r, 0, r.balance.shield_half_angle - 0.01)
		P2.capture(r, 0, r.balance.shield_half_angle + 0.01)
		check.call(r.caught_count == 1, "Arc edge accepts inside and rejects outside " + id)
		r.shield.ammo.clear()
		for spec: UpgradeSpec in Loadout.CATALOG:
			for rank: int in [1, 2]:
				var compatible := true
				for energy: int in range(4):
					compatible = _equipped_payload(eqs[id], spec, rank, energy) and compatible
				check.call(compatible, "Isolated ranked effect on all four payloads: %s / %s %d" % [id, spec.key, rank])
			r.loadout.install(spec)
			r.loadout.install(spec)
			r.shield.ammo.capacity=r.capacity_with_power()
			var ok := true
			for energy: int in range(4):
				r.shield.cooldown=0.0
				P2.fire(r,[energy])
				ok = ok and not r.field.returned.is_empty() and r.shield.cooldown==r.balance.recovery
				P2.drain(r)
			check.call(ok and r.shield.ammo.capacity<=rules.capacity_cap,"Four payloads and two ranks: %s / %s" % [id,spec.key])
		check.call(r.shield.ammo.capacity==mini(rules.capacity_cap,eqs[id].capacity+4),"Capacitor II adds four without exceeding the ceiling "+id)
	var path := dir.path_join("progress.json")
	_write(path,'{"version":1,"best":800,"runs":8,"wins":2,"caught":30,"best_combo":10,"music":0.3,"sfx":0.2,"trained":true,"effects":false,"language":"tr","haptics":false,"shake":false}')
	var profile := ProfileStore.new(path)
	check.call(profile.data.records.classic.score==800 and profile.data.runs==8 and profile.data.caught==30 and profile.data.trained and profile.data.language=="tr" and not profile.data.haptics and not profile.data.effects and not profile.data.shake,"Legacy scores, statistics, preferences and tutorial migrate")
	check.call("first_boss" in profile.data.achieved and "titan" in profile.data.owned and profile.data.crystals==0,"Migration retro-unlocks known accomplishments exactly once without historical currency")
	profile.save()
	profile=ProfileStore.new(path)
	check.call(profile.data.crystals==0 and profile.data.achieved.count("first_boss")==1,"Repeated migration and restore do not pay again")
	var idle := sample(profile,"classic",0)
	check.call(profile.record(idle).total==0,"Idle loss produces no crystals")
	var loss := sample(profile)
	var prior := FileAccess.get_file_as_string(path)
	var receipt := profile.record(loss)
	var paid := FileAccess.get_file_as_string(path)
	var wallet := int(profile.data.crystals)
	check.call(receipt.base==7 and wallet>=7,"Meaningful failed runs earn a catch-based base reward")
	check.call(profile.record(loss).is_empty() and not profile.register_run(loss.run_id) and profile.data.crystals==wallet,"Repeated result or repeated registration cannot double settle a ticket")
	_write(path,prior)
	_write(path+".intent",paid)
	_write(path+".new","{")
	var recovered := ProfileStore.new(path)
	check.call(recovered.data.crystals==wallet and recovered.record(loss).is_empty(),"A committed intent recovers a torn replacement exactly once")
	recovered.save()
	check.call(ProfileStore.new(path).data.crystals==wallet and not FileAccess.file_exists(path+".intent"),"A replayed generation can be saved cleanly")
	var a := ProfileStore.new(path)
	var b := ProfileStore.new(path)
	var trial := sample(a,"heavy_rain",8,true)
	var paid_trial := a.record(trial)
	check.call(paid_trial.first==8 and a.data.challenges.has("heavy_rain"),"First challenge clear pays its configured bonus")
	var other := sample(b,"heavy_rain",8,true)
	check.call(b.record(other).first==0 and b.data.records.heavy_rain.wins==2,"A later instance sees prior clear before paying")
	var balance_after_trials := int(b.data.crystals)
	check.call(a.record(loss).is_empty() and a.data.crystals == balance_after_trials, "Late delivery of an older run cannot settle after unrelated results")
	var before := int(b.data.crystals)
	check.call(b.buy("shield_brass")=="purchased" and a.buy("shield_brass")=="owned_item" and a.data.crystals==before-MetaCatalog.price("shield_brass"),"Duplicate purchase from a stale profile instance is idempotent")
	check.call(not b.equip("core_arctic") and not b.equip("unknown") and b.buy("unknown")=="unknown_item","Locked and unknown items cannot be equipped or bought")
	check.call(b.buy("trail_ribbon")=="need_crystals" and b.data.crystals>=0,"Unaffordable cosmetics leave the wallet intact")
	check.call(b.equip("shield_brass") and b.data.selected.equipment=="sentinel" and b.data.selected.shield=="shield_brass","Cosmetic selection is independent from the equipped profile")
	var valid := VerifiedTestBonus.new()
	var before_bonus := int(b.data.crystals)
	check.call(not b.redeem_bonus("test-1",other.run_id,RewardVerifier.new()) and b.data.crystals==before_bonus,"Absent provider cannot grant a production bonus")
	check.call(b.redeem_bonus("test-1",other.run_id,valid) and not a.redeem_bonus("test-1",other.run_id,valid) and a.data.crystals==before_bonus+4,"Optional verified bonus is capped and idempotent across instances")
	var next := sample(b)
	b.record(next)
	check.call(not b.redeem_bonus("test-1",next.run_id,valid),"A redeemed provider transaction cannot be replayed on a later run")
	_write(path,'{"version":2,"crystals":-15,"owned":["bogus"],"selected":{"equipment":"titan"},"records":{"classic":{"wave":-7}}}')
	var bad := ProfileStore.new(path)
	check.call(bad.data.crystals==0 and bad.data.selected.equipment=="sentinel" and bad.data.records.classic.wave==0,"Damaged values and unknown or locked loadout IDs normalize")
	var small := RunSession.new(RULES)
	small.mode=MetaCatalog.MODES.small_pocket
	small.equipment=eqs.accumulator
	small.start(2,false)
	small.loadout.install(Loadout.CATALOG[7])
	check.call(small.capacity_with_power()==3,"Small Pocket overrides equipment and power expansion")
	var empty := ProfileStore.new("")
	var r := sample(empty,"classic",3)
	r.perfect_catches=9
	empty.record(r)
	check.call(not "sharp_eye" in empty.data.achieved and not "phantom" in empty.data.owned,"An almost-met badge does not open equipment")
	r=sample(empty,"classic",12)
	r.perfect_catches=10
	empty.record(r)
	check.call("sharp_eye" in empty.data.achieved and "phantom" in empty.data.owned,"Actual threshold unlocks Phantom")
	print("PASS GROUP  meta transactions, migration, all profiles and payloads")

static func interface(check: Callable, tree: SceneTree, click: Callable) -> void:
	var game := MAIN.instantiate() as OrbitGame
	game.profile=ProfileStore.new("")
	tree.root.add_child(game)
	await tree.process_frame
	game.set_physics_process(false)
	for lang: String in ["en","tr"]:
		game.profile.data.language=lang
		TranslationServer.set_locale(lang)
		game.ui.refresh(false)
		click.call(game.ui.menu.get_node("hangar"))
		click.call(game.ui.overlay.card.get_node("Tab_core"))
		click.call(game.ui.overlay.card.get_node("Item_core_solar"))
		check.call(game.ui.overlay.card.get_node("Apply").disabled and game.profile.data.selected.core=="core_cyan","Locked live preview leaves active core alone "+lang)
		game.profile.data.crystals=MetaCatalog.price("core_solar")+6
		game.ui.refresh(false)
		click.call(game.ui.overlay.card.get_node("Apply"))
		click.call(game.ui.overlay.card.get_node("Apply"))
		check.call(game.profile.data.selected.core=="core_solar" and game.profile.data.crystals==6,"Live hangar purchase and equip "+lang)
		for page: String in ["hangar","modes","challenges","achievements"]:
			game._command(&"back")
			click.call(game.ui.menu.get_node(page))
			for rect: Rect2 in [Rect2(0,0,390,844),Rect2(12,40,330,640),Rect2(0,20,690,820)]:
				game.ui.arrange(rect,game.arena)
				check.call(rect.encloses(game.ui.overlay.card.get_global_rect()),"Safe-area panel %s / %s" % [lang,page])
				var labels_fit := true
				var buttons_fit := true
				for child: Node in game.ui.overlay.card.get_children():
					if child is Button:
						var target := (child as Button).get_global_rect()
						buttons_fit = buttons_fit and rect.encloses(target) and minf(target.size.x, target.size.y) >= 32.0
					if child is Label:
						var label := child as Label
						labels_fit = labels_fit and label.position.x+label.size.x<=game.ui.overlay.card.size.x+1
				check.call(labels_fit,"Panel labels stay within right margin "+String(page))
				check.call(buttons_fit, "Touch targets remain inside the safe region at a minimum of 32 viewport pixels " + String(page))
			game._layout()
		game._command(&"back")
		for id: String in MetaCatalog.MODES.keys()+MetaCatalog.EQUIPMENT.keys()+MetaCatalog.RULES.cosmetics.keys():
			check.call(String(TranslationServer.translate(id))!=id,"Localized content title %s %s" % [lang,id])
		game.profile=ProfileStore.new("")
		game.regular_profile=game.profile
		game.ui.profile=game.profile
		game.ui.overlay.profile=game.profile
	game.profile.data.trained=true
	click.call(game.ui.menu.get_node("modes"))
	click.call(game.ui.overlay.card.get_node("Mode_boss_rush"))
	click.call(game.ui.overlay.card.get_node("StartMode"))
	check.call(game.run.mode.id==&"boss_rush" and game.run.state==RunSession.State.CHOOSING,"Mode selection enters real opening boss draft")
	game.run.select(0)
	game.run.pause()
	game.run.end_early()
	click.call(game.ui.overlay.card.get_node("Details"))
	check.call(game.ui.overlay.shown==&"reward_details","Result reward breakdown opens")
	game._command(&"back")
	click.call(game.ui.overlay.card.get_node("menu"))
	var normal := game.profile.data.duplicate(true)
	game.playtest_folder=OS.get_temp_dir().path_join("geri-qa4-%d" % Time.get_ticks_usec())
	game.playtest.origin="qa"
	game._toggle_playtest()
	game.profile.data.crystals=40
	game.profile.buy("core_solar")
	game.profile.equip("core_solar")
	game._toggle_playtest()
	check.call(game.profile.data==normal,"Opt-in crystals, purchases and cosmetics stay in the temporary profile")
	var jpath := game.playtest.path
	DirAccess.remove_absolute(jpath)
	DirAccess.remove_absolute(game.playtest_folder)
	game.developer_preview=true
	game.run.start(7,false)
	game.run.caught_count=25
	game.run.pause()
	game.run.end_early()
	check.call(game.profile.data==normal,"Developer preview cannot commit a run")
	tree.root.remove_child(game)
	game.free()
	TranslationServer.set_locale("en")
