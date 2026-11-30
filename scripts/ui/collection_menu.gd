class_name CollectionMenu
extends RefCounted

var hangar := HangarPage.new()
var host: GameOverlay
var slot := "equipment"
var selected := "sentinel"
var mode_id := "classic"
var page := 0
var notice := ""

func open(which: StringName, profile: ProfileStore) -> void:
	page = 0
	notice = ""
	if which == &"hangar":
		hangar.section = "loadout"
		hangar.category = "weapons"
		hangar.item = "pulse"
		hangar.offset = 0
		selected = profile.data.selected[slot]
		page = maxi(0,_ids().find(selected))/6
	elif which == &"challenges":
		mode_id = "heavy_rain"
	elif which == &"modes":
		mode_id = "classic"

func render(overlay: GameOverlay) -> void:
	host = overlay
	var title := host.tr(host.shown)
	if host.shown == &"reward_details": title = host.tr(&"reward_title")
	text(title, Rect2(48,34,850,110),67,Ink.PAPER,true)
	UIKit.line(host.card,Rect2(48,157,848,2))
	match host.shown:
		&"hangar": _hangar()
		&"modes", &"challenges": _modes()
		&"achievements": _achievements()
		&"reward_details": _reward()
	button("Back",host.tr(&"back"),Rect2(48,1504,848,112),host.send.bind(&"back"))

func text(value: String, rect: Rect2, points: int, color: Color, display: bool = false) -> Label:
	return UIKit.label(host.card,value,rect,Ink.DISPLAY if display else Ink.BODY,points,color,HORIZONTAL_ALIGNMENT_LEFT,true)

func button(id: String, label: String, rect: Rect2, action: Callable, primary: bool = false, points: int = 40) -> Button:
	var b := UIKit.button(host.card,label,rect,action,primary,points)
	b.name = id
	return b

func _refresh() -> void:
	host.render(host.shown,false)

func _ids() -> Array:
	return MetaCatalog.EQUIPMENT.keys() if slot == "equipment" else MetaCatalog.RULES.cosmetics.keys().filter(func(id: String) -> bool: return MetaCatalog.slot_of(id) == slot)

func preview_item(id: String) -> void:
	var item_slot := MetaCatalog.slot_of(id)
	if item_slot.is_empty(): return
	hangar.section = "appearance"
	hangar.owned_only = false
	hangar.offset = 0
	slot = item_slot
	selected = id
	page = maxi(0,_ids().find(id))/6
	notice = ""
	if host != null and host.shown == &"hangar": _refresh()

func _look_page(index: int) -> void:
	var ids := _ids()
	page = clampi(index,0,ceili(ids.size()/6.0)-1)
	_select(ids[page*6])

func _tab(id: String) -> void:
	slot = id
	selected = host.profile.data.selected[slot]
	page = maxi(0,_ids().find(selected))/6
	notice = ""
	_refresh()

func _select(id: String) -> void:
	selected = id
	page = maxi(0,_ids().find(id))/6
	notice = ""
	_refresh()

func _hangar() -> void:
	hangar.render(host)

func _choose_mode(id: String) -> void:
	mode_id = id
	_refresh()

func _modes() -> void:
	var trial := host.shown == &"challenges"
	var ids: Array = MetaCatalog.MODES.keys().filter(func(id: String) -> bool: return (MetaCatalog.MODES[id].family==&"challenges")==trial)
	var spec: GameModeSpec = MetaCatalog.MODES[mode_id]
	for i: int in range(ids.size()):
		var id: String = ids[i]
		var completed: bool = host.profile.data.challenges.has(id)
		var label := String(host.tr(id)) + ("  ✓" if completed else "")
		button("Mode_"+id,label,Rect2(48+(i%2)*430,192+floori(i/2.0)*126,418,116),_choose_mode.bind(id),id==mode_id,38)
	var y := 718.0 if trial else 540.0
	text(host.tr(mode_id),Rect2(48,y,848,84),62,Ink.PAPER,true)
	text(host.tr(mode_id+"_desc"),Rect2(48,y+95,848,116),39,Ink.MUTED)
	if trial:
		var mastery := host.tr(&"master_no_hit") if spec.mastery_seconds==0 else host.tr(&"master_time") % spec.mastery_seconds
		text(mastery+"   ·   "+host.tr(&"first_bonus") % spec.first_reward,Rect2(48,y+220,848,108),32,Ink.TEAL)
	if not trial: _mode_course()
	var rec: Dictionary = host.profile.data.records.get(mode_id,{})
	var record_text := String(host.tr(&"no_record"))
	if not rec.is_empty():
		record_text = host.tr(&"mode_record") % [rec.get("score",0),rec.get("wave",0),UIKit.clock_text(rec.get("seconds",0))]
		if int(rec.get("best_ms",0))>0: record_text += "   ·   "+host.tr(&"fastest") % (float(rec.best_ms)/1000.0)
	text(record_text,Rect2(48,1110,848,148),36,Ink.GOLD)
	var locked: bool = mode_id=="boss_rush" and not host.profile.data.trained
	var play := button("StartMode",host.tr(&"finish_tutorial" if locked else &"play"),Rect2(48,1324,848,130),host.send.bind(&"start_mode",mode_id),not locked)
	play.disabled = locked

func _mode_course() -> void:
	var ids: Array = [0,1,2,5,3] if mode_id!="boss_rush" else [3,7]
	var steps: Array = ["00:00","00:15","00:40","01:10","01:40"] if mode_id=="classic" else ["1","2","3","4","5+"]
	if mode_id=="boss_rush":
		steps=[host.tr(&"boss"),host.tr(&"architect")]
	var width := 828.0/ids.size()
	UIKit.line(host.card,Rect2(70,927,803,2))
	for i: int in range(ids.size()):
		var center := 58+width*(i+0.5)
		var tile:=TextureRect.new()
		tile.texture=Ink.SHIPS[ids[i]]
		tile.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UIKit.place(tile,host.card,Rect2(center-64,854,128,128))
		UIKit.label(host.card,steps[i],Rect2(center-width/2,990,width,54),Ink.MONO,26,Ink.TEAL,HORIZONTAL_ALIGNMENT_CENTER)

func _turn(n: int) -> void:
	page += n
	_refresh()

func _achievements() -> void:
	var ids := MetaCatalog.RULES.achievements.keys()
	var pages := ceili(ids.size()/5.0)
	text("%d / %d" % [host.profile.data.achieved.size(),ids.size()],Rect2(48,170,848,73),45,Ink.GOLD,true)
	for i: int in range(page*5,mini(page*5+5,ids.size())):
		var id: String = ids[i]
		var spec: Dictionary = MetaCatalog.RULES.achievements[id]
		var done: bool = id in host.profile.data.achieved
		var y := 254.0 + (i%5)*210
		text(host.tr("a_"+id),Rect2(48,y,620,62),48,Ink.PAPER,true)
		var progress := mini(spec.goal,ProfileStore.progress(host.profile.data,id))
		text("%d / %d" % [progress,spec.goal],Rect2(697,y,200,62),35,Ink.TEAL)
		text(host.tr("a_"+id+"_desc"),Rect2(48,y+64,848,88),33,Ink.MUTED)
		UIKit.line(host.card,Rect2(48,y+170,848,5))
		if progress>0: UIKit.line(host.card,Rect2(48,y+170,848.0*progress/int(spec.goal),5),Ink.GOLD if done else Ink.TEAL)
	button("Prev","‹",Rect2(48,1344,188,112),_turn.bind(-1)).disabled = page==0
	text("%d / %d" % [page+1,pages],Rect2(398,1344,220,112),40,Ink.PAPER)
	button("Next","›",Rect2(708,1344,188,112),_turn.bind(1)).disabled = page==pages-1

static func next_goal(profile: ProfileStore) -> String:
	for id: String in MetaCatalog.RULES.achievements:
		if not id in profile.data.achieved:
			var goal: int = MetaCatalog.RULES.achievements[id].goal
			return "%s  ·  %s  %d/%d" % [TranslationServer.translate(&"next_goal"),TranslationServer.translate("a_"+id),ProfileStore.progress(profile.data,id),goal]
	return ""

func _reward() -> void:
	var reward := host.run.reward
	text("+%d  %s" % [reward.get("total",0),host.tr(&"crystals")],Rect2(48,192,848,115),68,Ink.GOLD,true)
	text(host.tr(&"reward_split") % [reward.get("base",0),int(reward.get("total",0))-int(reward.get("base",0))],Rect2(48,316,848,78),39,Ink.MUTED)
	var rows := PackedStringArray()
	for id: String in reward.get("achievements",[]): rows.append(host.tr("a_"+id))
	for id: String in reward.get("opened",[]): rows.append(host.tr(&"unlocked")+"  ·  "+host.tr(id))
	if int(reward.get("first",0))>0: rows.append(host.tr(&"first_bonus") % reward.first)
	text("\n".join(rows),Rect2(48,424,848,805),35,Ink.PAPER)
	text(next_goal(host.profile),Rect2(48,1270,848,150),38,Ink.TEAL)
