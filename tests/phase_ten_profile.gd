extends SceneTree

# Run the writer with the 0.9.1 executable/source and the reader with the 0.10.0 project.
const RULES := preload("res://resources/balance/arcade.tres")
const PILOT := preload("res://tests/station_pilot.gd")
var failures := 0

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL profile ",label)

func battle(p: ProfileStore,n: int) -> void:
	var r:=RunSession.new(RULES)
	r.course=Career.encounter(n)
	r.weapons=p.data.weapons.duplicate()
	r.modules=p.data.modules.duplicate()
	r.permanent=p.data.upgrades.duplicate()
	r.tuning=p.data.tuning.duplicate()
	r.start(49100+n,false)
	p.register_run(r.run_id)
	var pilot:=PILOT.new()
	while r.state not in [RunSession.State.WON,RunSession.State.LOST]:
		pilot.play(r)
		r.tick(1.0/60)
	check(r.state==RunSession.State.WON and not p.record(r).is_empty(),"played and settled "+str(n))

func exercise() -> void:
	var destination:=OS.get_environment("VOLLEY_FIXTURE_OUT")
	if destination=="":
		destination=ProjectSettings.globalize_path("res://build/phase-10/0.10.1/qa")
	DirAccess.make_dir_recursive_absolute(destination)
	if "--earned-writer" in OS.get_cmdline_user_args():
		var input:=FileAccess.open(destination+"/earned-profiles.json",FileAccess.READ)
		var earned: Dictionary=JSON.parse_string(input.get_as_text())
		var level:=OS.get_environment("VOLLEY_QA_LEVEL")
		if level.is_empty(): level="300"
		var record:=ProfileStore.new(destination+"/equipped-"+level+".json")
		if not record._begin():
			quit(3)
			return
		record.data=earned[level].duplicate(true)
		record.data.language="en"
		record.data.hold_trained=true
		check(record._commit(),"serialized earned equipment")
		if "--tri-pulse" in OS.get_cmdline_user_args():
			check(record.gear_action("multi_shot","equip",record.data.modules.duplicate())=="saved","equip earned module")
			if int(record.data.tuning.get("pulse",0))==0:
				check(record.gear_action("pulse","tune",0)=="saved","tune pulse with earned credits")
		check(ProfileStore.new(record.path).data.cleared==int(level)-1,"ready for next course")
	elif "--legacy-writer" in OS.get_cmdline_user_args():
		var p:=ProfileStore.new(destination+"/legacy-written.json")
		check(p.data.cleared==0,"fresh source profile file")
		for n: int in range(1,13): battle(p,n)
		p.gear_action("orbit_shield","buy",0)
		p.gear_action("orbit_shield","equip",[])
		p.buy_rank("core_health",0)
		p.record_purchase("android","remove_ads","phase-ten-qa-entitlement".sha256_text(),1,false)
		p.record_purchase("android","crystals_550","phase-ten-qa-wallet".sha256_text(),1,false)
		p.data.language="tr"
		p.data.effects=false
		p.save()
		check(p.data.cleared==12 and p.data.modules.has("orbit_shield"),"source ladder and gear")
	else:
		var source:=OS.get_environment("VOLLEY_FIXTURE_IN")
		if source=="": source="res://tests/fixtures/career-091.json"
		var work:=destination+"/migration-"+str(Time.get_ticks_usec())+".json"
		check(DirAccess.copy_absolute(ProjectSettings.globalize_path(source),work)==OK,"copy 0.9.1 record")
		var profile:=ProfileStore.new(work)
		var before:=profile.data.duplicate(true)
		battle(profile,13)
		profile=ProfileStore.new(work)
		check(profile.data.cleared==13 and profile.data.stars.size()==13 and profile.data.credits>before.credits,"new battle progress persists")
		var stable:=profile.data.duplicate(true)
		for key: String in ["gear","tuning","upgrades","modules","weapons","commerce","owned","selected","effects","language"]:
			check(profile.data[key]==before[key],"legacy "+key)
		for n: int in range(1,13): check(profile.data.stars[str(n)]==before.stars[str(n)],"historical stars")
		check(profile.data.crystals>=before.crystals,"crystals retained")
		check(ProfileStore.new(work).data==stable,"second open idempotent")
		var fresh_path:=destination+"/clean-"+str(Time.get_ticks_usec())+".json"
		var fresh:=ProfileStore.new(fresh_path)
		battle(fresh,1)
		check(ProfileStore.new(fresh_path).data.cleared==1,"fresh reopen")
	print("PROFILE ROUNDTRIP failed=",failures)
	quit(1 if failures else 0)
