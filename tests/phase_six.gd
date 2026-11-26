extends RefCounted

const MAIN := preload("res://scenes/game/main.tscn")
const P4 := preload("res://tests/phase_four.gd")
const P5 := preload("res://tests/phase_five.gd")
const Pilot := preload("res://tests/pilot.gd")

class NativeAdStub extends RefCounted:
	var destroyed: Array[int] = []
	func destroy(id: int) -> void: destroyed.append(id)

static func units(check: Callable, dir: String) -> void:
	var path := dir.path_join("display.json")
	var profile := ProfileStore.new(path)
	profile.data.quality = "low"
	profile.data.frame_rate = "30"
	check.call(profile.save() and ProfileStore.new(path).data.quality=="low" and ProfileStore.new(path).data.frame_rate=="30","Quality and frame cap survive a fresh reader")
	P4._write(path,'{"version":2,"runs":9,"crystals":11,"shake":false}')
	var legacy := ProfileStore.new(path)
	check.call(legacy.data.quality=="standard" and legacy.data.frame_rate=="default" and not legacy.data.shake and legacy.data.crystals==11,"Phase 4/5 saves retain preferences and wallet")
	check.call(DisplaySettings.target("default","high",-1,true,0)==60 and DisplaySettings.target("default","standard",144,false,120)==120,"First mobile launch uses 60 and desktop retains its cap")
	check.call("120" not in DisplaySettings.rates(-1) and "120" not in DisplaySettings.rates(90) and "120" in DisplaySettings.rates(119.88),"Unknown or lower refresh cannot advertise 120")
	check.call(DisplaySettings.target("auto","high",120,true,0)==120 and DisplaySettings.target("120","high",90,true,0)==60 and DisplaySettings.target("auto","low",120,true,0)==60,"Auto and explicit cap fall back on lower refresh")
	var store := P5.InterruptedStore.new(dir.path_join("purchase-io.json"))
	store.data.trained = true
	store.save()
	for i: int in range(6): store.record(P4.sample(store,"classic",24,true))
	var balance: int=store.data.crystals
	store.fail_once=true
	check.call(store.buy("core_solar")=="save_error" and store.data.crystals==balance and "core_solar" not in store.data.owned,"Unwritable purchase leaves both wallet and inventory intact")
	check.call(store.buy("core_solar")=="purchased" and ProfileStore.new(store.path).data.owned.has("core_solar"),"Purchase can be retried after disk recovery")
	var fake := P5.Fake.new()
	var ads := RewardedAdService.new()
	ads.setup(store,false,fake)
	for i: int in range(60): fake.permit()
	check.call(fake.starts==0 and fake.requests.is_empty(),"Consent alone never initializes ads, including prolonged menu use")
	for i: int in range(20):
		if i==0:
			var result:=P5.settle(store)
			ads.result(result.run_id)
			check.call(fake.starts==1,"First eligible result starts SDK exactly once")
			fake.initialized.emit()
		else:
			var result:=P5.settle(store)
			ads.result(result.run_id)
		fake.loaded.emit(ads.token)
		ads.leave(false)
	check.call(fake.discarded.size()==20 and fake.shows==0 and fake.starts==1,"Twenty rejected ready offers drop their objects without showing or reinitializing")
	ads.free()
	var native:=AdMobRewardedProvider.new()
	var stub:=NativeAdStub.new()
	native.rewarded=stub
	native.transactions[7]={"tx":"proof-late","run":"round-1","earned":false,"closed":true}
	native._release_closed(7)
	native._reward(7,{})
	check.call(stub.destroyed==[7] and native.transactions.is_empty() and native.accepts("proof-late","round-1"),"Late native proof survives disposal of its Java object")
	native.acknowledged("proof-late")
	native._reward(7,{})
	check.call(not native.accepts("proof-late","round-1") and native.closed_receipts.is_empty(),"Late duplicate native callback cannot recreate a consumed proof")
	native.transactions[8]={"tx":"proof-first","run":"round-2","earned":true,"closed":false}
	native._closed(8)
	check.call(stub.destroyed==[7,8] and native.transactions.is_empty(),"Earned then dismissed releases native content immediately")

static func digest(game: OrbitGame, rate: int) -> Array:
	var r:=game.run
	r.start(72,false)
	# Fixed tick timestamps, sampled in batches matching the requested presentation rate.
	var credit:=0
	for frame: int in range(rate*155):
		credit+=60
		while credit>=rate:
			credit-=rate
			Pilot.play(r)
			r.tick(1.0/60)
		if r.state in [RunSession.State.WON,RunSession.State.LOST]: break
	return [r.score,r.kills,r.health,r.xp,r.elapsed,r.perfect_returns,r.perfect_catches,r.caught_count,r.loadout.ranks.duplicate(),r.state]

static func touch(index: int, down: bool, pos: Vector2, cancel: bool=false) -> InputEventScreenTouch:
	var event:=InputEventScreenTouch.new()
	event.index=index
	event.pressed=down
	event.canceled=cancel
	event.position=pos
	return event

static func interface(check: Callable, tree: SceneTree, dir: String) -> void:
	var game: OrbitGame=MAIN.instantiate()
	var store:=P5.InterruptedStore.new(dir.path_join("real-entry.json"))
	game.profile=store
	tree.root.add_child(game)
	game.set_physics_process(false)
	var original:=Engine.max_fps
	var reference: Array=[]
	for quality: String in ["low","standard","high"]:
		for rate: int in [30,60,120]:
			store.data.quality=quality
			store.data.frame_rate=str(rate)
			game._apply_settings()
			var sample:=digest(game,rate)
			if reference.is_empty(): reference=sample
			check.call(sample==reference and sample[0]>0 and Engine.physics_ticks_per_second==60 and game.arena.quality==quality,"Seed 72 outcomes, timing and health at %s/%d"%[quality,rate])
	game.run.start(81,false)
	var pt:=game.arena.global_position+Vector2.UP*100
	game._input(touch(0,true,pt))
	game._input(touch(1,true,pt+Vector2.RIGHT*21))
	game._input(touch(2,true,pt+Vector2.LEFT*20))
	game._input(touch(1,false,pt,true))
	check.call(game.pointer.owner==0 and game.run.shield.held,"Second and third contacts cannot release the first")
	var drag:=InputEventScreenDrag.new()
	drag.index=0
	for i: int in range(24):
		drag.position=game.arena.global_position+Vector2.from_angle(TAU*i/24)*120
		game._input(drag)
	game._input(touch(0,false,pt,true))
	check.call(game.pointer.owner==OrbitInput.FREE and not game.run.shield.held and game.run.field.returned.is_empty(),"Circle ending in OS cancellation does not fire")
	game._input(touch(2,true,pt))
	game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check.call(game.pointer.owner==OrbitInput.FREE and game.run.state==RunSession.State.PAUSED,"Incoming-call style focus loss releases ownership and requires explicit resume")
	game.run.resume()
	game.run.pause()
	game.run.end_early()
	game._command(&"menu")
	var rows: Array[Dictionary]=[]
	for spec: Array in [[720,1280,320,0,48],[720,1440,320,32,16],[1080,2340,440,85,30],[1080,2400,420,95,96],[1440,3360,560,105,46],[1600,2560,240,32,72],[720,1600,360,80,98]]:
		var safe:=Rect2(0,spec[3],spec[0],spec[1]-spec[3]-spec[4])
		var dp:=160.0/float(spec[2])
		game.ui.arrange(safe,game.arena,dp)
		for lang: String in ["en","tr"]:
			TranslationServer.set_locale(lang)
			for page: StringName in [&"menu",&"settings",&"display_options",&"hangar",&"challenges",&"achievements",&"result",&"choose",&"pause"]:
				var group:Control=game.ui.menu
				if page==&"menu":
					game.ui.overlay.shown=&""
					game.ui.refresh(false)
				else:
					game.ui.overlay.collection.open(page,store)
					if page==&"choose": game.run.choices=game.run.loadout.options(game.run.rng)
					game.ui.overlay.render(page,false)
					group=game.ui.overlay.card
				var buttons:=group.find_children("*","Button",false,false)
				var minimum:=INF
				var valid:=not buttons.is_empty()
				for b: Button in buttons:
					var rect:=b.get_global_rect()
					minimum=minf(minimum,minf(rect.size.x,rect.size.y)*dp)
					for other: Button in buttons:
						if b!=other and b.get_rect().intersects(other.get_rect()): valid=false
					if b.position.x < -1 or b.get_rect().end.x>group.size.x+1 or b.get_rect().end.y>group.size.y+1: valid=false
				check.call(valid and minimum>=47.9,"Reachable nonoverlapping 48dp buttons %s %s %s"%[str(spec),lang,page])
				rows.append({"viewport":spec.slice(0,2),"dpi":spec[2],"top":spec[3],"bottom":spec[4],"language":lang,"page":page,"min_dp":minimum,"scroll":is_instance_valid(game.ui.overlay.scroll),"valid":valid})
	game.ui.overlay.shown=&""
	game.ui.refresh(false)
	store.data.trained=true
	store.save()
	game._command(&"play")
	game.run.pause()
	store.fail_once=true
	game.run.end_early()
	check.call(game.run.reward.is_empty() and game.ui.overlay.card.has_node("leave_unsaved"),"Failed run settlement shows explicit recovery and exit")
	game._command(&"menu")
	check.call(game.run.state==RunSession.State.MENU and not ProfileStore.new(store.path).data.receipt.is_empty(),"Retry settles the run before leaving")
	var file:=FileAccess.open("res://build/phase-8a/qa/layout-matrix.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(rows))
	file.close()
	game.free()
	Engine.max_fps=original
	await tree.process_frame
