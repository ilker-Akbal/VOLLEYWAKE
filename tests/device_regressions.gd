extends SceneTree

const MAIN := preload("res://scenes/game/main.tscn")
var view := SubViewport.new()
var game: OrbitGame
var failures := 0
var checks := 0
var output := "res://build/release/1.0.0-ios18/qa/screens"

class Identity extends RefCounted:
	var uid := "qa-guest"
	var methods := ""
	var requested := ""
	func providers() -> String: return methods
	func userId() -> String: return uid
	func anonymous() -> bool: return methods.is_empty()
	func command(name_: String) -> void: requested = name_

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("DEVICE REGRESSION ",message)

func _initialize() -> void: exercise.call_deferred()

func touch(p: Vector2, index: int, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.index = index
	e.pressed = pressed
	view.push_input(e,true)

func drag(p: Vector2, index: int) -> void:
	var e := InputEventScreenDrag.new()
	e.position = p
	e.index = index
	view.push_input(e,true)

func weapons() -> void:
	var r := game.run
	var catalog := StationController.CATALOG
	for advanced: bool in [false,true]:
		for id: String in catalog.evolutions:
			var recipe: Dictionary = catalog.evolutions[id]
			var weapon := str(recipe.weapon)
			r.weapons = [weapon]
			if advanced and id=="armada": r.weapons.append("pulse")
			r.modules = [recipe.module]
			r.tuning = {weapon:3,recipe.module:3}
			r.start(4981,false)
			if advanced:
				r.station.install(id)
				check(r.station.evolved(id),"evolution equipped "+id)
			r.director.formation([],1,0,0,3,1,0)
			var enemy := r.director.spawn(WaveDirector.SHOOTER,Vector2(182,0))
			enemy.health = 100000
			enemy.max_health = enemy.health
			for position: Vector2 in [Vector2(248,0),Vector2(202,34)]:
				var wing := r.director.spawn(WaveDirector.SHOOTER,position)
				wing.health=100000
				wing.max_health=wing.health
			var point := game.arena.get_global_transform_with_canvas()*enemy.pos
			touch(point,2,true)
			check(r.station.firing and r.station.aim.dot(Vector2.RIGHT)>0.995,"arena press "+id)
			for i: int in 1000 if advanced else 130:
				r.station.tick(1.0/60,r.director,r.field,r.rng)
				r.field.step(1.0/60,r.station,r.director)
			check(r.station.fired>0 and enemy.health<enemy.max_health,"primary damaged enemy "+weapon)
			if advanced: check(r.station.systems.activations.get(id,0)>0,"evolution triggered "+id)
			touch(point,2,false)
			var fired := r.station.fired
			for i: int in 90: r.station.tick(1.0/60,r.director,r.field,r.rng)
			check(not r.station.firing and r.station.fired==fired,"release stops "+id)

func mode_inputs() -> void:
	var r := game.run
	var modes: Array = [Career.MODE]
	modes.append_array(MetaCatalog.MODES.values())
	for mode: GameModeSpec in modes:
		r.mode=mode
		r.weapons=["pulse"]
		r.modules=[]
		r.start(4981,mode==Career.MODE)
		var p := game.arena.get_global_transform_with_canvas()*Vector2(200,-85)
		if mode.family==&"boss_rush":
			touch(p,3,true)
			check(not r.station.firing and r.state==RunSession.State.CHOOSING,"Boss Rush waits for its draft")
			touch(p,3,false)
			r.select(0)
		check(r.active() and not r.station.firing,"fresh input required in "+str(mode.id))
		touch(p,3,true)
		check(r.station.firing,"hold starts "+str(mode.id))
		touch(p,3,false)
		check(not r.station.firing,"release stops "+str(mode.id))
	r.mode=Career.MODE
	r.start(4981,false)

func gestures() -> void:
	var r := game.run
	var point := game.arena.get_global_transform_with_canvas()*Vector2(200,-10)
	var strip := game.ui.hud.get_global_transform_with_canvas()*game.ui.hud.strip().get_center()
	var edge := Vector2(game.play_rect.position.x+1,point.y)
	touch(edge,1,true)
	check(r.station.firing,"leftmost arena pixel")
	touch(strip,3,true)
	drag(strip+Vector2(30,0),3)
	touch(strip,3,false)
	check(r.pointer.owner==1 and r.station.firing and r.station.aim.x < -0.98,"secondary touch preserves owner and heading")
	drag(point,1)
	check(r.station.aim.x>0.98,"primary drag rotates the weapon")
	touch(point,1,false)
	touch(strip,0,true)
	var previous := r.station.barrel
	drag(strip+Vector2(41,0),0)
	check(r.station.firing and absf(angle_difference(r.station.barrel,previous))>0.1,"relative thumb strip")
	var pause_at := game.ui.pause_button.get_global_rect().get_center()
	touch(pause_at,4,true)
	check(r.state==RunSession.State.PAUSED and not r.station.firing,"second finger pauses held weapon")
	touch(strip,0,false)
	touch(pause_at,4,false)
	r.resume()
	for i: int in 182: r.tick(1.0/60)
	check(r.active() and not r.station.firing,"resume requires a new press")
	touch(point,0,true)
	drag(Vector2(-1,point.y),0)
	check(not r.station.firing,"leaving the safe area cancels")
	touch(point,0,true)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(r.state==RunSession.State.PAUSED and not r.station.firing,"focus loss cancels")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	r.return_to_menu()

func hangar() -> void:
	game._command(&"hangar")
	var h := game.ui.overlay.collection.hangar
	h._look_filter("core")
	var ids := MetaCatalog.premium_ids()
	var book: Array = game.profile.data.owned.duplicate()
	for id: String in ids.slice(0,3):
		h._preview(id)
		check(game.audio.preview_id==id and game.audio.preview_player.stream.resource_path.ends_with(id+"_perfect_return.wav"),"real selected cue "+id)
		game.audio.preview_player.stop()
		game.ui.refresh(false)
		check(not game.audio.preview_player.playing,"refresh does not replay "+id)
	game.audio.set_gains(0,0)
	h._preview("core_cyan")
	check(not game.audio.preview_player.playing,"muted preview")
	game.audio.set_gains(0,0.8)
	h._category("equipment")
	check(game.audio.preview_id.is_empty() and game.profile.data.owned==book,"leaving costumes stops audio without unlocking")
	var metrics: Dictionary = {}
	for id: String in MetaCatalog.EQUIPMENT:
		h._select(id)
		var demo := h.body.get_node("ShieldDemo") as CollectionPreview
		var station := demo.defense
		var capacity := station.shield_durability()
		check(station.profile.id==id and station.segments()>0,"demo uses selected equipment "+id)
		check(not station.shield_contact(Vector2.from_angle(station.half_arc()+0.01)),"outside real arc "+id)
		for i: int in capacity: check(station.shield_contact(Vector2.RIGHT),"shield charge "+id)
		check(not station.shield_contact(Vector2.RIGHT),"exhausted "+id)
		station.advance_shield(station.shield_recharge()+0.01)
		check(station.shield_hp==capacity,"actual recharge "+id)
		metrics[id]=[capacity,station.half_arc(),station.shield_speed(),-station.shield_recharge()]
	for id: String in metrics:
		for other: String in metrics:
			if id==other: continue
			var advantage := false
			for i: int in 4: advantage = advantage or metrics[id][i]>metrics[other][i]
			check(advantage,id+" has an advantage over "+other)
	h._look_filter("core")
	h._preview(ids[0])
	game.ui.overlay.render(&"settings",false)
	check(game.audio.preview_id.is_empty() and not game.audio.preview_player.playing,"hangar exit stops cue")

func account_ui() -> void:
	var a := game.account
	var native := Identity.new()
	a.bridge = native
	a.backup_enabled = true
	a._event("signed_in","unconfirmed")
	check(a.uid.is_empty(),"unmatched UID ignored")
	a._event("signed_in",native.uid)
	check(a.waits_for_backup("apple") and not a.waits_for_backup("confirm_sign_out"),"provider action can wait for backup without abandoning a wallet")
	a.action("apple")
	a.action("google")
	check(a.queued_provider=="apple" and native.requested=="ticket","one provider queued behind the existing backup")
	a._failed(429)
	check(a.last_sync()==0,"failed sync has no timestamp")
	a._process(0)
	check(a.auth_action=="apple" and native.requested=="apple","queued provider launches once when backup yields")
	a._event("guest_ready",native.uid)
	check(a.auth_action=="apple" and a.busy,"an overlapping checkout guest cannot complete Apple login")
	a._event("auth_diagnostic","FIREBASE 17020")
	a._event("auth_diagnostic","unexpected sensitive payload")
	check(a.auth_diagnostic=="FIREBASE 17020","only a whitelisted domain and a numeric code reach diagnostics")
	a._event("error","account_cancelled")
	check(not a.linked("apple") and not a.busy,"native cancellation")
	native.methods="apple.com"
	a.action("apple")
	a._event("signed_in",native.uid)
	check(a.linked("apple") and a.uid==native.uid and a.backup_status=="backup_syncing","confirmed provider with backup pending")
	a._failed(429)
	game.ui.overlay.render(&"account_options",false)
	var names: Array = []
	for button: Node in game.ui.overlay.find_children("*","Button",true,false): names.append(str(button.name))
	check(not "apple" in names and not "save_progress" in names and "sync_now" in names,"connected controls")
	a.action("google")
	a._event("provider_conflict","google")
	check(a.confirm=="switch" and not a.linked("google") and a.uid==native.uid,"collision needs confirmation")
	a.action("cancel_account")
	native.methods="apple.com,google.com"
	a._event("identity_changed","")
	check(a.linked("google") and a.linked("apple"),"provider refresh")
	a.action("sign_out")
	a.action("confirm_sign_out")
	native.uid=""
	native.methods=""
	a._event("signed_out","")
	check(a.uid.is_empty() and a.providers.is_empty(),"sign-out removes linked state")
	a.bridge = null

func persisted_career() -> void:
	var path := OS.get_temp_dir().path_join("volley-switch-%d.json"%Time.get_ticks_usec())
	var local := ProfileStore.new(path)
	var snapshot := ProfileStore.CareerBackup.snapshot(local.data)
	snapshot.stars="32"
	check(local.merge_career_backup("old",ProfileStore.CareerBackup.fields(snapshot,1)),"bind original career")
	check(local.acknowledge_backup("old",1720000000),"persist sync acknowledgement")
	var reopened := ProfileStore.new(path)
	check(reopened.data.backup_owner=="old" and reopened.data.backup_sync_at==1720000000,"restart preserves acknowledged owner and time")
	check(reopened.store_snapshot("old",{"revision":1,"paid":100,"grants":{"remove_ads":1},"owned":[]} ),"verified old wallet fixture")
	check(reopened.suspend_wallet("old") and reopened.cloud_funds()==0,"previous remote balance is isolated")
	check(reopened.consent_career_merge("new","old"),"explicit consent changes only career owner")
	check(reopened.data.stars=={"1":3,"2":2} and reopened.data.backup_sync_at==0 and reopened.cloud_funds()==0 and not reopened.owns("remove_ads"),"new UID retains career, no funds, rights or timestamp")
	for suffix: String in ["",".bak",".new",".intent",".purchase-history"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)

func pictures() -> void:
	if "--images" not in OS.get_cmdline_user_args(): return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var native := Identity.new()
	game.account.bridge=native
	game.account.uid=native.uid
	native.methods="apple.com"
	game.account._read_providers()
	game.account.backup_status="backup_waiting"
	for dim: Vector2i in [Vector2i(375,667),Vector2i(390,844),Vector2i(430,932)]:
		view.size=dim
		await process_frame
		for lang: String in ["tr","en"]:
			TranslationServer.set_locale(lang)
			game.ui.overlay.render(&"hangar",false)
			var h := game.ui.overlay.collection.hangar
			h._category("equipment")
			for id: String in MetaCatalog.EQUIPMENT:
				h._select(id)
				await process_frame
				h.list.scroll_vertical = roundi(h.body.get_node("ShieldDemo").position.y)-20
				await save_screen("%s-%s-%d" % [lang,id,dim.x])
			h._look_filter("core")
			h._preview(MetaCatalog.premium_ids()[0])
			await save_screen("%s-costume-%d"%[lang,dim.x])
			game.ui.overlay.render(&"account_options",false)
			await save_screen("%s-account-%d"%[lang,dim.x])
	game.account.bridge=null

func save_screen(id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	check(view.get_texture().get_image().save_png(output+"/"+id+".png")==OK,"image "+id)

func exercise() -> void:
	view.size=Vector2i(390,844)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=MAIN.instantiate()
	game.developer_preview=true
	game.profile=ProfileStore.new("")
	view.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game._command(&"play")
	weapons()
	mode_inputs()
	gestures()
	hangar()
	account_ui()
	persisted_career()
	await pictures()
	check(checks>=140,"all input, weapon and account groups ran")
	print("DEVICE REGRESSIONS checks=",checks," failed=",failures)
	quit(int(failures>0))
