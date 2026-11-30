extends SceneTree

const Fixtures := preload("res://tests/phase_five.gd")
const RULES := RewardedAdService.RULES

class Demo extends RewardedProvider:
	var gate := true
	var starts := 0
	var banners: Array[int] = []
	var confirmations: Array[int] = []
	var inter_requests: Array[int] = []
	var shows: Array[int] = []
	var discarded: Array[int] = []
	var banner_drops := 0
	func available() -> bool: return true
	func allowed() -> bool: return gate
	func commercial_available() -> bool: return true
	func initialize_sdk() -> void: starts += 1
	func load_banner(request: int) -> void: banners.append(request)
	func confirm_banner(_request: int, px: int) -> void: confirmations.append(px)
	func drop_banner() -> void: banner_drops += 1
	func load_interstitial(request: int) -> void: inter_requests.append(request)
	func show_interstitial(request: int) -> void: shows.append(request)
	func drop_interstitial(request: int) -> void: discarded.append(request)

var passed := 0
var failed := 0
var time := 5000
var clock := func() -> int: return time

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, note: String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		printerr("AD_PLACEMENT FAIL ",note)

func finish(p: ProfileStore, placement: CommercialPlacements, seconds: float = 20.0, family: StringName = &"classic", trained: bool = true, reason: StringName = &"breach") -> String:
	var r: RunSession = Fixtures.settle(p,12,reason)
	placement.natural_result(r.run_id,seconds,family,trained)
	return r.run_id

func _run() -> void:
	for base: int in [1,2,3,4,9]:
		check(RULES.bonus(base,"iOS")==4 and RULES.bonus(base,"Android")==mini(base,4),"new iOS reward amount at base "+str(base))
	check(RULES.bonus(0,"iOS")==0,"a zero-payout run remains ineligible")
	var ios := RewardedAdService.new()
	ios.provider = IOSAdsProvider.new()
	ios.permitted = true
	for code: int in [1,2,5,0,3,-3]:
		ios.state = RewardedAdService.State.LOADING
		ios._load_failed(ios.token,code)
		var expected := "ad_no_fill" if code==1 else ("ad_network_unavailable" if code in [2,5] else "ad_unavailable")
		check(ios.offer_status()==expected,"iOS error "+str(code)+" has its own load outcome")
	ios.free()
	var folder := OS.get_temp_dir().path_join("volleywake-commercial-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(folder)
	var file := folder.path_join("profile.json")
	var p := ProfileStore.new(file)
	var fake := Demo.new()
	var ads := RewardedAdService.new()
	root.add_child(ads)
	ads.setup(p,false,fake)
	var units := ads.placements
	units.clock = clock
	ads.surface(&"menu",false)
	check(fake.starts == 0 and fake.banners.is_empty(),"no request until authoritative consent")
	fake.consent.emit(true,true,0)
	check(fake.starts == 1 and fake.banners.is_empty(),"menu consent initializes once")
	fake.initialized.emit()
	check(fake.banners.size() == 1 and units.reserved == 0,"loading occupies zero layout")
	var banner := fake.banners.back() as int
	fake.banner_space.emit(banner,128)
	ads.confirm_banner_space(39)
	check(fake.confirmations.is_empty(),"unmeasured reserve cannot reveal banner")
	ads.confirm_banner_space(128)
	check(fake.confirmations == [128] and units.confirmed,"ready banner waits for exact space acknowledgment")
	ads.surface(&"combat",false,true)
	check(units.reserved == 0,"ordinary builds cannot opt into combat banners")
	fake.banner_space.emit(banner,128)
	check(units.reserved == 0,"stale banner cannot cover next fight")
	ads.surface(&"result",false)
	finish(p,units,2,&"challenges")
	finish(p,units,20,&"classic",false)
	finish(p,units,50,&"classic",true,&"abandoned")
	check(p.data.interstitial_count == 0,"short challenges, tutorial and voluntary exits excluded")
	var one := finish(p,units,20,&"endless")
	units.natural_result(one,20,&"endless",true)
	finish(p,units,20,&"boss_rush")
	check(p.data.interstitial_count == 2 and fake.inter_requests.size() == 1 and fake.shows.is_empty(),"prior two natural results and duplicate produce one preload and no shows")
	var ticket: int = fake.inter_requests.back()
	fake.inter_loaded.emit(ticket)
	var third := Fixtures.settle(p)
	var balance := int(p.data.crystals)
	units.natural_result(third.run_id,30,&"campaign",true)
	check(fake.shows == [ticket] and p.data.interstitial_count == 3 and p.data.interstitial_time == time,"third prepared result atomically reserves before show")
	fake.inter_shown.emit(ticket)
	ads.result(third.run_id)
	check(ads.candidate.is_empty() and not ads.select(third.run_id),"rewarded cannot chain on same result")
	time += 145
	fake.inter_closed.emit(ticket)
	check(p.data.interstitial_time == time,"long open fullscreen restarts global cooldown from native close")
	fake.inter_closed.emit(ticket)
	check(fake.discarded == [ticket] and p.data.crystals == balance,"duplicate close destroys once with zero crystal grant")
	var reopened := ProfileStore.new(file)
	check(reopened.data.interstitial_time == time and reopened.data.interstitial_count == 3,"frequency survives process restart")
	time += 119
	var next := finish(p,units)
	check(not RULES.eligible(p.data,next,time) and RULES.eligible(p.data,next,time+1),"shared rewarded gap opens only at 120s")
	finish(p,units)
	ticket = fake.inter_requests.back()
	fake.inter_loaded.emit(ticket)
	finish(p,units)
	check(fake.shows.size() == 1,"third natural slot inside shared gap is skipped")
	time += 1
	finish(p,units)
	finish(p,units)
	ticket = fake.inter_requests.back()
	finish(p,units)
	ads.surface(&"combat",false)
	fake.inter_loaded.emit(ticket)
	check(fake.shows.size() == 1,"missed slot and late load never appear during combat")
	ads.surface(&"store",false)
	banner = fake.banners.back()
	fake.banner_space.emit(banner,131)
	ads.confirm_banner_space(131)
	ads.surface(&"store",true)
	check(units.reserved == 0 and not units.banner_requested,"remove_ads reclaims entire space and cancels objects")
	ads.surface(&"result",true)
	var voluntary := finish(p,units)
	ads.result(voluntary)
	fake.loaded.emit(ads.token)
	check(ads.ready_for(voluntary) and not units.banner_requested,"Remove Ads retains a voluntary rewarded offer at an eligible result")
	check(p.data.interstitial_count == 9 and fake.shows.size() == 1,"remove_ads suspends automatic frequency")
	ads.set_payment_open(true)
	ads.surface(&"menu",false)
	check(not units.banner_requested and not ads.ready_for("test"),"checkout excludes banner and rewarded screens")
	ads.options_required = true
	ads.privacy()
	check(not ads.privacy_open,"checkout excludes privacy screen")
	ads.set_payment_open(false)
	ads.privacy_open = true
	check(not ads.can_open_payment(),"privacy owns fullscreen")
	ads.privacy_open = false
	ads.suspend(true)
	ads.surface(&"menu",false)
	var tries := fake.banners.size()
	fake.consent.emit(true,false,0)
	check(fake.banners.size() == tries and not units.banner_requested,"research suspension prevents all automatic loads")
	ads.free()
	for item: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(item))
	DirAccess.remove_absolute(folder)
	print("AD_PLACEMENT checks=",passed+failed," failed=",failed)
	quit(1 if failed else 0)
