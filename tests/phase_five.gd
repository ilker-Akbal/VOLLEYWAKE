extends RefCounted

const BALANCE := preload("res://resources/balance/arcade.tres")
const MAIN := preload("res://scenes/game/main.tscn")
const S := RewardedAdService.State
const RULES := RewardedAdService.RULES

class Fake extends RewardedProvider:
	var gate := false
	var refreshes := 0
	var starts := 0
	var requests: Array[int] = []
	var discarded: Array[int] = []
	var shows := 0
	var proofs := {}
	func available() -> bool: return true
	func allowed() -> bool: return gate
	func refresh_consent() -> void: refreshes += 1
	func initialize_sdk() -> void: starts += 1
	func load_ad(token: int) -> void: requests.append(token)
	func discard(token: int) -> void: discarded.append(token)
	func present(_id: int, _tx: String, _run: String) -> void: shows += 1
	func permit() -> void:
		gate = true
		consent.emit(true,true,0)
	func verify(tx: String, id: String) -> void:
		proofs[tx] = id
		earned.emit(tx)
	func accepts(tx: String, id: String) -> bool: return proofs.get(tx) == id
	func acknowledged(tx: String) -> void: proofs.erase(tx)

class InterruptedStore extends ProfileStore:
	var fail_once := false
	func _write_snapshot(target: String, payload: String) -> Error:
		if fail_once:
			fail_once = false
			return ERR_FILE_CANT_WRITE
		return super._write_snapshot(target,payload)

static func write_fixture(path: String, content: String) -> void:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(content)
	file.close()

static func settle(p: ProfileStore, hits: int=12, reason: StringName=&"breach") -> RunSession:
	var r:=RunSession.new(BALANCE)
	r.mode=MetaCatalog.MODES.classic
	r.start(77,false)
	p.register_run(r.run_id)
	r.field.impacts=hits
	r.elapsed=25.0
	r.state=RunSession.State.LOST
	r.end_reason=reason
	p.record(r)
	return r

static func units(check: Callable, dir: String) -> void:
	var isolated := ProfileStore.new(dir.path_join("ad-profile.json"))
	var fake := Fake.new()
	var ads := RewardedAdService.new()
	ads.setup(isolated,false)
	check.call(not ads.native_test and ads.state==S.UNSUPPORTED,"Desktop uses the null provider")
	ads.free()
	ads = RewardedAdService.new()
	ads.setup(isolated,true,fake)
	check.call(fake.refreshes==0 and not ads.native_test,"Skipping ads isolates developer and player tests")
	ads.free()
	ads = RewardedAdService.new()
	var personal := ProfileStore.new("")
	personal.path = "user://profile.json"
	ads.setup(personal,false,fake)
	check.call(not ads.native_test and fake.refreshes==0,"Mock may never attach to a personal save")
	ads.free()
	ads = RewardedAdService.new()
	ads.setup(isolated,false,fake)
	check.call(ads.state==S.CONSENT_REQUIRED and fake.refreshes==1 and fake.starts==0,"Consent refresh at start precedes SDK initialization")
	var first := settle(isolated)
	ads.result(first.run_id)
	check.call(ads.candidate.is_empty(),"First-ever natural result suppresses offers")
	var idle := settle(isolated,0)
	ads.result(idle.run_id)
	check.call(ads.candidate.is_empty(),"No participation produces no offer")
	var quit := settle(isolated,1,&"abandoned")
	ads.result(quit.run_id)
	check.call(ads.candidate.is_empty() and isolated.data.receipt.base>0,"Early voluntary exit retains its base and has no ad")
	var r := settle(isolated)
	ads.result(r.run_id)
	fake.consent.emit(false,true,1)
	check.call(not ads.select(r.run_id) and fake.requests.is_empty(),"No consent means no load or presentation")
	fake.permit()
	fake.permit()
	check.call(ads.state==S.INITIALIZING and fake.starts==1,"Duplicate consent cannot initialize twice")
	fake.initialized.emit()
	fake.initialized.emit()
	check.call(ads.state==S.LOADING and fake.requests.size()==1,"Only one load in flight")
	fake.load_failed.emit(ads.token,3)
	check.call(ads.state==S.FAILED and not ads.ready_for(r.run_id),"No-fill hides offer and preserves navigation")
	ads._process(RULES.retry_seconds+0.01)
	check.call(fake.requests.size()==2 and ads.state==S.LOADING,"Retry uses finite backoff")
	ads._process(RULES.load_timeout+0.01)
	ads._process(90)
	check.call(fake.requests.size()==2 and ads.state==S.FAILED,"Load timeout exhausts retry budget")
	ads.leave(true)
	var stale := ads.token
	r = settle(isolated)
	ads.result(r.run_id)
	fake.loaded.emit(stale)
	check.call(not ads.ready_for(r.run_id),"Callback from abandoned load cannot reopen a result")
	fake.loaded.emit(ads.token)
	check.call(ads.ready_for(r.run_id) and fake.shows==0,"Loading never presents automatically")
	fake.gate = false
	fake.consent.emit(false,true,0)
	check.call(ads.state==S.CONSENT_REQUIRED and not ads.select(r.run_id),"Revocation discards a ready ad")
	fake.permit()
	fake.loaded.emit(ads.token)
	var base := int(isolated.data.crystals)
	check.call(ads.select(r.run_id) and fake.shows==1,"Explicit selection reserves before showing")
	var tx := ads.current_tx
	check.call(tx.length()==32 and isolated.data.ad_transactions[tx].run==r.run_id and isolated.data.ad_transactions[tx].amount==4,"Durable random token binds a run to its promised base-only amount")
	check.call(not ads.select(r.run_id) and isolated.data.crystals==base,"Second press cannot show twice; normal reward already banked")
	fake.show_failed.emit(tx)
	check.call(not ads.visible_ad and ads.state==S.FAILED and isolated.data.crystals==base,"Show failure releases input with no credit")
	fake.verify(tx,r.run_id)
	check.call(isolated.data.crystals==base and not ads.ready_for(r.run_id),"Failed transaction refuses late proof or another offer")
	r = settle(isolated)
	ads.result(r.run_id)
	fake.loaded.emit(ads.token)
	ads.select(r.run_id)
	tx = ads.current_tx
	base = isolated.data.crystals
	fake.showed.emit(tx)
	fake.dismissed.emit(tx)
	check.call(not ads.visible_ad and ads.state==S.CLOSED and isolated.data.crystals==base,"Dismiss/early close with no callback never pays")
	check.call(not RULES.eligible(isolated.data,r.run_id,ads.now()+3600),"Same run cannot present a second time")
	var later := settle(isolated)
	ads.result(later.run_id)
	check.call(ads.candidate.is_empty(),"Next run respects the 120-second gap")
	fake.verify("stale",r.run_id)
	fake.verify(tx,later.run_id)
	var balance := int(isolated.data.crystals)
	check.call(not isolated.data.ad_transactions[tx].paid,"Unknown token or proof bound to another run is rejected")
	var before := FileAccess.get_file_as_string(isolated.path)
	fake.verify(tx,r.run_id)
	var after := FileAccess.get_file_as_string(isolated.path)
	check.call(isolated.data.crystals==balance+4 and isolated.data.receipt.id==later.run_id and isolated.data.receipt.bonus=="","Late proof pays the original run after the next result")
	fake.verify(tx,r.run_id)
	check.call(isolated.data.crystals==balance+4,"Duplicate earned callback is idempotent")
	write_fixture(isolated.path,before)
	write_fixture(isolated.path+".intent",after)
	write_fixture(isolated.path+".new","{")
	var recovered := ProfileStore.new(isolated.path)
	check.call(recovered.data.crystals==balance+4 and recovered.data.ad_transactions[tx].paid,"Interrupted atomic write recovers wallet and paid flag together")
	var anchor := int(recovered.data.ad_clock)
	check.call(not RULES.eligible(recovered.data,later.run_id,anchor-30) and not RULES.eligible(recovered.data,later.run_id,anchor+119),"Restart and clock rollback preserve limits")
	check.call(RULES.eligible(recovered.data,later.run_id,anchor+120),"Exact 120-second boundary admits next eligible result")
	var second := recovered.reserve_ad(later.run_id,anchor+120,RULES)
	var third_run := settle(recovered)
	var third := recovered.reserve_ad(third_run.run_id,anchor+240,RULES)
	var fourth := settle(recovered)
	check.call(not second.is_empty() and not third.is_empty() and not RULES.eligible(recovered.data,fourth.run_id,anchor+1799),"Three presentations exhaust rolling 30-minute allowance")
	check.call(RULES.eligible(recovered.data,fourth.run_id,anchor+1800),"Oldest impression expires at rolling boundary")
	check.call(not recovered.data.ad_transactions[second].paid,"Restart with no native proof cannot create reward")
	for n: int in [0,2,4,18,36]:
		check.call(RULES.bonus(n)==mini(n,4),"Base-only bonus for %d crystals"%n)
	ads.free()
	_retries(check,dir)

static func _retries(check: Callable, dir: String) -> void:
	var p := InterruptedStore.new(dir.path_join("ad-io.json"))
	var fake := Fake.new()
	var ads := RewardedAdService.new()
	ads.setup(p,false,fake)
	fake.permit()
	settle(p)
	var r := settle(p)
	ads.result(r.run_id)
	fake.initialized.emit()
	fake.loaded.emit(ads.token)
	ads.select(r.run_id)
	var tx := ads.current_tx
	var wallet := int(p.data.crystals)
	ads._process(RULES.show_start_timeout+1)
	check.call(not ads.visible_ad and ads.state==S.FAILED and p.data.crystals==wallet,"Missing native show callback frees result controls without paying")
	fake.verify(tx,r.run_id+"wrong")
	p.fail_once = true
	fake.verify(tx,r.run_id)
	check.call(not p.data.ad_transactions[tx].paid and p.data.crystals==wallet and ads.waiting_rewards.has(tx),"Disk failure retains native proof and avoids partial wallet changes")
	ads._process(2.1)
	var reopened := ProfileStore.new(p.path)
	check.call(reopened.data.ad_transactions[tx].paid and reopened.data.crystals==wallet+4 and ads.waiting_rewards.is_empty(),"Retry writes exactly once and survives reopening")
	ads.free()

static func interface(check: Callable, tree: SceneTree) -> void:
	var p := ProfileStore.new("")
	settle(p)
	var g: OrbitGame = MAIN.instantiate()
	g.profile = p
	tree.root.add_child(g)
	await tree.process_frame
	var fake := Fake.new()
	g.ads.setup(p,false,fake)
	fake.permit()
	g.run.start(123,false)
	p.register_run(g.run.run_id)
	g.run.elapsed = 12
	g.run.field.impacts = 2
	g.run.end_reason = &"breach"
	g.run.state = RunSession.State.LOST
	g._state_changed()
	fake.initialized.emit()
	await tree.process_frame
	check.call(g.ui.overlay.card.has_node("run_again") and g.ui.overlay.card.has_node("menu") and not g.ui.overlay.card.has_node("watch_reward"),"Result remains actionable during load")
	fake.loaded.emit(g.ads.token)
	await tree.process_frame
	check.call(g.ui.overlay.card.has_node("watch_reward"),"Ready result exposes explicit localized offer")
	var prior_mute := AudioServer.is_bus_mute(0)
	var wallet := int(p.data.crystals)
	g._command(&"watch_reward")
	var tx := g.ads.current_tx
	fake.showed.emit(tx)
	g._back()
	g._command(&"run_again")
	g._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check.call(g.ad_overlay_active and AudioServer.is_bus_mute(0) and g.run.state==RunSession.State.LOST and p.data.crystals==wallet,"Fullscreen blocks back/replay, mutes audio and ignores focus as reward")
	fake.verify(tx,g.run.run_id)
	fake.verify(tx,g.run.run_id)
	check.call(p.data.crystals==wallet+4 and g.ads.state==S.REWARD_EARNED,"Earned-before-dismiss commits once while native screen owns input")
	fake.dismissed.emit(tx)
	await tree.process_frame
	check.call(not g.ad_overlay_active and AudioServer.is_bus_mute(0)==prior_mute and not g.ui.overlay.card.has_node("watch_reward") and g.ads.message=="ad_credited","Dismiss restores previous audio and result with balance feedback")
	g._command(&"run_again")
	check.call(g.run.active() and g.ads.candidate.is_empty(),"Replay after ad requires player action")
	g.queue_free()
	await tree.process_frame
