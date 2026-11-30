class_name CampaignPages
extends RefCounted

var world := 0
var map_level := 0
var upgrade_page := 0
var gear_page := 0
var gear_tab := "weapons"
var selected := "pulse"
var notice := ""
var host: GameOverlay

func render(view: GameOverlay) -> void:
	host = view
	match host.shown:
		&"map": _map()
		&"upgrades": _upgrades()
		&"arsenal": _arsenal()
		&"missions": _missions()
		&"history":
			host._heading("0.8.0",host.tr("legacy_records"))
			var y := 220
			for id: String in MetaCatalog.MODES:
				var row: Dictionary = host.profile.data.legacy.get("records",{}).get(id,{})
				label(host.tr(id)+"    "+str(row.get("score",0))+"    /    "+UIKit.clock_text(row.get("seconds",0)),55,y,832,78,37,Ink.MUTED)
				y+=91
			button("Back",host.tr("back"),Rect2(55,1480,832,116),host.send.bind(&"back"))

func label(value: String, x: float, y: float, w: float, h: float, points: int, tint: Color, display: bool=false) -> Label:
	return UIKit.label(host.card,value,Rect2(x,y,w,h),Ink.DISPLAY if display else Ink.BODY,points,tint,HORIZONTAL_ALIGNMENT_LEFT,true)

func button(id: String, value: String, rect: Rect2, action: Callable, primary: bool=false, pts: int=38) -> Button:
	var b := UIKit.button(host.card,value,rect,action,primary,pts)
	b.name=id
	return b

func turn(offset: int) -> void:
	match host.shown:
		&"map":
			world+=offset
			map_level=0
		&"upgrades": upgrade_page+=offset
		&"arsenal":
			gear_page+=offset
			selected=str(_catalog().keys()[gear_page*4])
	notice=""
	host.render(host.shown,false)

func pager(y: float, page: int, pages: int) -> void:
	button("Prev","‹",Rect2(54,y,145,112),turn.bind(-1)).disabled=page==0
	label("%d / %d" % [page+1,pages],410,y,204,112,40,Ink.TEAL,true)
	button("Next","›",Rect2(741,y,145,112),turn.bind(1)).disabled=page>=pages-1
	button("Back",host.tr("back"),Rect2(54,y+128,832,112),host.send.bind(&"back"))

func _map() -> void:
	var data := host.profile.data
	var spec: Dictionary = Career.RULES.worlds[world]
	host._heading(host.tr("world_n")%(world+1),host.tr("world_"+str(spec.id)))
	if map_level>0:
		var course:=Career.encounter(map_level)
		label(host.tr("lvl")%map_level+" · "+host.tr("obj_"+course.objective),54,201,592,72,34,Ink.PAPER)
		button("LaunchLevel",host.tr("battle"),Rect2(670,186,216,108),host.send.bind(&"level",map_level),true,34)
	else: label(host.tr("map_hint"),56,207,832,82,32,Ink.MUTED)
	var size := Career.RULES.itinerary.size()
	for i: int in size:
		var n := world*size+i+1
		var stars := int(data.stars.get(str(n),0))
		var locked := n>Career.next_level(data)
		var b := button("Level%d"%n,"",Rect2(53+i%5*168,310+floori(i/5.0)*159,158,145),preview_level.bind(n),n==Career.next_level(data))
		b.disabled=locked
		var color := Ink.SKY if n==Career.next_level(data) else (Ink.MUTED if locked else Ink.PAPER)
		UIKit.label(b,"%02d"%n,Rect2(7,9,145,74),Ink.DISPLAY,55,color,HORIZONTAL_ALIGNMENT_CENTER)
		var marker := ("★".repeat(stars)+"·".repeat(3-stars)) if stars else (host.tr("locked_short") if locked else host.tr("next_short"))
		UIKit.label(b,marker,Rect2(5,83,148,48),Ink.BODY,27,Ink.GOLD if stars else color,HORIZONTAL_ALIGNMENT_CENTER)
		b.accessibility_name=host.tr("lvl")%n+" · "+marker
	if map_level>0: label(Career.encounter(map_level).mastery_text(),54,1285,832,96,29,Ink.MUTED)
	pager(1393,world,Career.RULES.worlds.size())

func preview_level(n: int) -> void:
	map_level=n
	host.render(&"map",false)

func _upgrades() -> void:
	var data := host.profile.data
	host._heading(host.tr("permanent"),host.tr("upgrades"))
	label("%d  %s"%[host.profile.credits_available(),host.tr("credits")],55,190,628,67,46,Ink.GOLD,true)
	var ids := Career.RULES.upgrades.keys()
	for i: int in range(upgrade_page*4,mini(ids.size(),upgrade_page*4+4)):
		var id := str(ids[i])
		var spec: Dictionary=Career.RULES.upgrades[id]
		var rank := Career.rank(data,id)
		var y := 297+(i%4)*240
		var cap := int(spec.cap)
		var price := Career.cost(id,rank)
		UIKit.line(host.card,Rect2(55,y,832,2))
		label(host.tr("up_"+id),55,y+12,590,65,47,Ink.PAPER,true)
		label("%d / %d"%[rank,cap],699,y+16,185,58,33,Ink.TEAL,true)
		label(host.tr("up_"+id+"_desc"),55,y+74,820,61,32,Ink.MUTED)
		label(Career.effect_text(id,rank)+"  →  "+Career.effect_text(id,mini(rank+1,cap)),55,y+143,477,64,36,Ink.PAPER)
		var lock_level := int(spec.gate)
		var wording := host.tr("clear_to_unlock")%lock_level if data.cleared<lock_level else ("%d  %s"%[price,host.tr("credits")] if rank<cap else host.tr("cap"))
		var b := button("Buy_"+id,wording,Rect2(530,y+128,358,106),host.send.bind(&"buy_rank",[id,rank]),host.profile.credits_available()>=price and data.cleared>=lock_level and rank<cap,34)
		b.disabled=host.profile.credits_available()<price or data.cleared<lock_level or rank>=cap
	label(host.tr(notice) if notice else host.tr("upgrade_tip"),55,1237,832,108,30,Ink.MUTED)
	pager(1350,upgrade_page,ceili(ids.size()/4.0))

func _catalog() -> Dictionary:
	return StationController.CATALOG.weapons if gear_tab=="weapons" else StationController.CATALOG.modules

func choose(id: String) -> void:
	selected=id
	notice=""
	host.render(&"arsenal",false)

func tab(id: String) -> void:
	gear_tab=id
	gear_page=0
	choose(str(_catalog().keys()[0]))

func _arsenal() -> void:
	var data := host.profile.data
	host._heading(host.tr("station_loadout"),host.tr("arsenal"))
	var slots := Career.weapon_slots(data.cleared) if gear_tab=="weapons" else Career.module_slots(data.cleared)
	var slots_used: Array = data[gear_tab]
	label("%d %s   ·   %s %d/%d"%[host.profile.credits_available(),host.tr("credits"),host.tr("slots"),slots_used.size(),slots],55,191,832,68,37,Ink.GOLD,true)
	for i: int in 2:
		var id := "weapons" if i==0 else "modules"
		button(id,host.tr(id),Rect2(55+i*422,276,411,110),tab.bind(id),gear_tab==id)
	var ids := _catalog().keys()
	for i: int in range(gear_page*4,mini(ids.size(),gear_page*4+4)):
		var id := str(ids[i])
		button("Item_"+id,host.tr("item_"+id)+("  ✓" if id in slots_used else ""),Rect2(55+(i%2)*422,412+floori((i%4)/2.0)*124,411,112),choose.bind(id),selected==id,37)
	var spec: Dictionary = _catalog()[selected]
	label(host.tr("item_"+selected),55,682,832,82,65,Ink.PAPER,true)
	label(host.tr("desc_"+selected),55,772,832,122,31,Ink.MUTED)
	var owned: bool = selected in data.gear
	var tier := int(data.tuning.get(selected,0))
	var status := host.tr("tuning")%[tier,int(spec.tiers)]
	if not notice.is_empty(): status=host.tr(notice)
	label(status,55,892,832,64,34,Ink.TEAL)
	if owned:
		var remove := selected in slots_used
		var wording := host.tr("remove_gear" if remove else "equip_action")
		if not remove and slots_used.size()>=slots: wording=host.tr("replace_item")%host.tr("item_"+str(slots_used.back()))
		button("Equip",wording,Rect2(55,979,832,121),host.send.bind(&"gear",[selected,"remove" if remove else "equip",slots_used.duplicate()]),true).disabled=remove and gear_tab=="weapons" and slots_used.size()==1
		var price := ProfileStore.gear_tune_price(spec,tier)
		var tune := button("Tune",host.tr("tune_cost")%price if tier<int(spec.tiers) else host.tr("cap"),Rect2(55,1121,832,115),host.send.bind(&"gear",[selected,"tune",tier]))
		tune.disabled=tier>=int(spec.tiers) or host.profile.credits_available()<price
	else:
		var gate := int(spec.gate)
		var wording := host.tr("clear_to_unlock")%gate if data.cleared<gate else host.tr("unlock_cost")%int(spec.price)
		button("Acquire",wording,Rect2(55,979,832,121),host.send.bind(&"gear",[selected,"buy",0]),true).disabled=host.profile.credits_available()<int(spec.price) or data.cleared<gate
	var recipes := PackedStringArray()
	for id: String in StationController.CATALOG.evolutions:
		var pair: Dictionary = StationController.CATALOG.evolutions[id]
		if selected==pair.weapon or selected==pair.module:
			recipes.append(host.tr("item_"+id)+"  ·  "+host.tr("recipe_pair")%[host.tr("item_"+pair.weapon),host.tr("item_"+pair.module)])
	label("\n".join(recipes) if not recipes.is_empty() else host.tr("slots_hint"),55,1244,832,145,29,Ink.MUTED)
	pager(1420,gear_page,ceili(ids.size()/4.0))

func _missions() -> void:
	host._heading("VOLLEYWAKE",host.tr("missions"))
	for i: int in 3:
		var id: String = ["classic","challenges","achievements"][i]
		var action := host.send.bind(&"start_mode","classic") if i==0 else host.send.bind(StringName(id))
		button(id,host.tr(id),Rect2(55,236+i*136,832,116),action,i==0)
	label(host.tr("records_title"),55,679,832,85,58,Ink.PAPER,true)
	var y := 790
	for id: String in ["campaign","endless","boss_rush","classic"]:
		var record: Dictionary=host.profile.data.records.get(id,{})
		label(host.tr(id)+"   ·   "+str(record.get("score",0))+"    /    "+host.tr("sector_n")%int(record.get("wave",0)),55,y,832,80,37,Ink.MUTED)
		y+=86
	label(host.tr("legacy_best")%int(host.profile.data.legacy.get("best",0)),55,1186,832,94,35,Ink.GOLD)
	button("History",host.tr("legacy_records"),Rect2(55,1310,832,116),host.send.bind(&"history"))
	button("Back",host.tr("back"),Rect2(55,1480,832,116),host.send.bind(&"back"))

func result(view: GameOverlay) -> void:
	host=view
	var run := host.run
	var reward := run.reward
	var career := run.mode.family==&"campaign"
	var won := run.state==RunSession.State.WON
	host._heading(host.tr("lvl")%run.course.number if career else host.tr(run.mode.id),host.tr("level_complete" if won else "defeat"))
	var stars := int(reward.get("stars",0))
	label(("★".repeat(stars)+"☆".repeat(3-stars)) if career else "%06d"%run.score,55,203,832,108,77,Ink.GOLD,true)
	label("+%d  %s"%[reward.get("credits",0),host.tr("credits")],55,344,430,95,59,Ink.PAPER,true)
	label("+%d  %s"%[reward.get("total",0),host.tr("crystals")],504,344,376,95,52,Ink.TEAL,true)
	UIKit.line(host.card,Rect2(55,466,832,2))
	var detail := host.tr("first_payout")%int(reward.get("first_credits",0)) if career else host.tr("battle_totals")%[run.kills,run.boss_count]
	label(detail,55,492,830,72,36,Ink.MUTED)
	var opened := str(reward.get("unlocked",""))
	var hint := host.tr("unlocked_feature")%host.tr(opened) if opened else (run.course.mastery_text() if career else host.tr("mission_loadout_tip"))
	var toast := label(hint,55,575,832,116,44,Ink.GOLD if opened else Ink.PAPER,not opened.is_empty())
	if opened and host.profile.data.effects:
		var tween := toast.create_tween()
		toast.scale = Vector2(0.94,0.94)
		tween.tween_property(toast,"scale",Vector2.ONE,0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var price := Career.next_price(host.profile.data)
	label(host.tr("next_price")%[host.profile.credits_available(),price] if price>0 else host.tr("cap"),55,718,832,73,37,Ink.TEAL)
	var y := 815
	if host._ad_result():
		if host.ads.ready_for(run.run_id):
			button("watch_reward",host.tr(&"watch_reward")%host.ads.amount,Rect2(55,y,832,115),host.send.bind(&"watch_reward"))
		else: label(host.tr("ad_credited")%[host.ads.credited,host.profile.data.crystals] if host.ads.message=="ad_credited" else host.tr(host.ads.offer_status()),55,y,832,115,34,Ink.MUTED)
		y+=140
	if career: button("NextBattle",host.tr("next_battle") if host.profile.data.cleared<Career.count() else host.tr("map"),Rect2(55,y,832,125),host.send.bind(&"next_battle"),true)
	else: button("run_again",host.tr("run_again"),Rect2(55,y,832,125),host.send.bind(&"run_again"),true)
	if career: button("run_again",host.tr("retry"),Rect2(55,y+145,403,116),host.send.bind(&"run_again"))
	button("Upgrades",host.tr("upgrades"),Rect2(483 if career else 55,y+145,403 if career else 832,116),host.send.bind(&"upgrades"))
	var guide := career and run.tutorial_active and won
	button("menu",host.tr("home"),Rect2(55,y+290,403 if guide else 832,116),host.send.bind(&"menu"))
	if guide: button("GuideShield",host.tr("guide_shield"),Rect2(483,y+290,403,116),host.send.bind(&"guide_shield"),false,34)
	if reward.is_empty() and host.profile.last_error!=OK:
		label(host.tr("save_error"),55,y+417,832,55,33,Ink.RED)
		button("Leave",host.tr("leave_unsaved"),Rect2(55,y+474,832,112),host.send.bind(&"leave_unsaved"))
