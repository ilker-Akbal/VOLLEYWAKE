class_name HangarPage
extends RefCounted

var section := "loadout"
var category := "weapons"
var item := "pulse"
var owned_only := false
var offset := 0
var list: ScrollContainer
var displayed := ""
var built := false
var host: GameOverlay
var collection: CollectionMenu:
	get: return host.collection if is_instance_valid(host) else null
var body: VBoxContainer
var fitted: StationController

func remember() -> void:
	if built and is_instance_valid(list) and list.is_inside_tree() and displayed == _key(): offset = list.scroll_vertical

func _key() -> String:
	return section+"/"+category+"/"+(collection.slot if collection else "")

func switch(next: String) -> void:
	section = next
	offset = 0
	built = false

func _tab(next: String) -> void:
	switch(next)
	collection.notice = ""
	host.career.notice = ""
	host.render(host.shown,false)

func _category(value: String) -> void:
	category = value
	item = "pulse" if value == "weapons" else (str(host.profile.data.selected.equipment) if value == "equipment" else "orbit_shield")
	_tab("loadout")

func _select(id: String) -> void:
	item = id
	collection.notice = ""
	host.career.notice = ""
	offset = 0
	built = false
	host.render(host.shown,false)

func _look_filter(slot: String) -> void:
	collection.slot = slot
	collection.selected = host.profile.data.selected[slot]
	_tab("appearance")

func _owned() -> void:
	owned_only = not owned_only
	_look_filter(collection.slot)

func _preview(id: String) -> void:
	collection.selected = id
	offset = 0
	built = false
	host.render(host.shown,false)

func _row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	parent.add_child(row)
	return row

func _text(parent: Container, value: String, points: int, tint: Color = Ink.PAPER) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_OFF if parent is GridContainer else TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",Ink.DISPLAY if points >= 45 else Ink.BODY)
	label.add_theme_font_size_override("font_size",roundi(points*UIKit.text_scale))
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)

func _button(parent: Container, id: String, value: String, action: Callable, selected: bool=false) -> Button:
	var b := UIKit.button(parent,value,Rect2(),action,selected,34)
	b.name = id
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0,maxf(118,host.min_target))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b

func render(view: GameOverlay) -> void:
	host = view
	var data := host.profile.data
	fitted = StationController.new(data.upgrades,data.weapons,data.modules,data.tuning,MetaCatalog.EQUIPMENT[data.selected.equipment])
	var background := ColorRect.new()
	background.color = Ink.SKY
	host.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pane := VBoxContainer.new()
	host.add_child(pane)
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pane.offset_left = 48
	pane.offset_right = -48
	pane.offset_top = 30
	pane.offset_bottom = -30
	pane.add_theme_constant_override("separation",20)
	var header := _row(pane)
	var title := Label.new()
	title.text = host.tr("hangar")
	title.add_theme_font_override("font",Ink.DISPLAY)
	title.add_theme_font_size_override("font_size",78)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := _button(header,"Back",host.tr("back"),host.send.bind(&"back"))
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.custom_minimum_size.x = maxf(180,host.min_target)
	var tabs := _row(pane)
	for key: String in ["loadout","upgrades","appearance"]:
		_button(tabs,"Tab_"+key,host.tr("hangar_upgrades" if key=="upgrades" else key),_tab.bind(key),section==key)
	list = ScrollContainer.new()
	list.name = "HangarScroll"
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pane.add_child(list)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",18)
	list.add_child(body)
	match section:
		"appearance": _looks()
		"upgrades": _upgrades()
		_: _loadout()
	built = false
	displayed = _key()
	_restore.call_deferred(list,offset)

func _restore(target: ScrollContainer, top: int) -> void:
	if not is_instance_valid(target) or target != list or not target.is_inside_tree(): return
	target.scroll_vertical = top
	built = true

func _station(looks: Dictionary, appearance: bool = false) -> void:
	var preview := CollectionPreview.new()
	preview.name = "StationPreview"
	preview.looks = looks.duplicate()
	preview.fitted = fitted
	preview.shield_visible = fitted.segments() > 0 or (appearance and collection.slot == "shield")
	preview.animated = host.profile.data.effects and not host.profile.data.reduced_motion
	preview.quality = host.profile.data.quality
	preview.custom_minimum_size.y = 300
	body.add_child(preview)

func _loadout() -> void:
	var data := host.profile.data
	if category != "equipment": _station(data.selected)
	var equipment := PackedStringArray()
	for slot: String in ["weapons","modules"]:
		var names := PackedStringArray()
		for id: String in data[slot]: names.append(host.tr("item_"+id))
		var limit := Career.weapon_slots(data.cleared) if slot=="weapons" else Career.module_slots(data.cleared)
		equipment.append("%s  %d/%d   %s" % [host.tr(slot),names.size(),limit," · ".join(names)])
	_text(body,"\n".join(equipment),32,Ink.TEAL)
	_text(body,host.tr("slot_gates"),27,Ink.MUTED)
	var tabs := _row(body)
	for slot: String in ["weapons","modules","equipment"]:
		_button(tabs,slot,host.tr("slot_equipment" if slot=="equipment" else slot),_category.bind(slot),category==slot)
	if category == "equipment":
		_defense()
		return
	var catalog := LoadoutStats.CATALOG.weapons if category == "weapons" else LoadoutStats.CATALOG.modules
	if not catalog.has(item): item = str(catalog.keys()[0])
	var spec: Dictionary = catalog[item]
	var tier := int(data.tuning.get(item,0))
	var owned: bool = item in data.gear
	var equipped: Array = data[category]
	var rank := LoadoutStats.initial(tier)
	_text(body,host.tr("item_"+item),53)
	_text(body,host.tr("desc_"+item),32,Ink.MUTED)
	_text(body,host.tr("entry_stats")%[rank,tier,int(spec.tiers)],31,Ink.TEAL)
	_text(body,_stats(item,rank,tier),37)
	_text(body,host.tr("rank_four")+"  "+_stats(item,4,tier),29,Ink.MUTED)
	if not host.career.notice.is_empty(): _text(body,host.tr(host.career.notice),31,Ink.GOLD)
	if not owned:
		var acquire := _button(body,"Acquire",host.tr("unlock_cost")%int(spec.price),host.send.bind(&"gear",[item,"buy",0]),true)
		acquire.disabled = host.profile.credits_available() < int(spec.price) or data.cleared < int(spec.gate)
	else:
		var cap := Career.weapon_slots(data.cleared) if category=="weapons" else Career.module_slots(data.cleared)
		if item not in equipped and equipped.size() >= cap:
			_text(body,host.tr("choose_slot"),32,Ink.GOLD)
			for old: String in equipped:
				_button(body,"Replace_"+old,host.tr("replace_item")%host.tr("item_"+old),host.send.bind(&"gear",[item,"replace",[equipped.duplicate(),old]]))
		else:
			var remove := item in equipped
			_button(body,"Equip",host.tr("remove_gear" if remove else "equip_action"),host.send.bind(&"gear",[item,"remove" if remove else "equip",equipped.duplicate()]),not remove).disabled = remove and category=="weapons" and equipped.size()==1
		var price := ProfileStore.gear_tune_price(spec,tier)
		_button(body,"Tune",host.tr("tune_cost")%price if tier < spec.tiers else host.tr("cap"),host.send.bind(&"gear",[item,"tune",tier])).disabled = tier >= spec.tiers or host.profile.credits_available() < price
		_text(body,host.tr("tune_weapon_note" if category=="weapons" else "tune_module_note"),27,Ink.MUTED)
	_text(body,"%d  %s" % [host.profile.credits_available(),host.tr("credits")],32,Ink.GOLD)
	for id: String in LoadoutStats.CATALOG.evolutions:
		var pair: Dictionary = LoadoutStats.CATALOG.evolutions[id]
		if item != pair.weapon and item != pair.module: continue
		_text(body,"%s   ·   %s %d/%d   +   %s %d/%d" % [host.tr("item_"+id),host.tr("item_"+pair.weapon),fitted.rank(pair.weapon),pair.weapon_rank,host.tr("item_"+pair.module),fitted.rank(pair.module),pair.module_rank],30,Ink.TEAL)
	for id: String in catalog:
		var row: Dictionary = catalog[id]
		var state := host.tr("equipped_item") if id in equipped else host.tr("owned_item")
		if id not in data.gear:
			state = host.tr("unlock_cost")%int(row.price)
			if data.cleared < row.gate: state += "  ·  "+host.tr("clear_to_unlock")%int(row.gate)
		_button(body,"Item_"+id,host.tr("item_"+id)+"   ·   "+state,_select.bind(id),id==item)

func _stats(id: String, rank: int, tune: int) -> String:
	if category == "modules": return host.tr(LoadoutStats.unit(id))+"  "+String.num(LoadoutStats.module_value(id,rank),2)
	var spec: Dictionary = LoadoutStats.CATALOG.weapons[id]
	var data := host.profile.data
	var core := "%s %.1f  ·  %.2f s  ·  %s %d" % [host.tr("stat_damage"),LoadoutStats.damage(id,rank,tune,data.upgrades,fitted.modules),LoadoutStats.interval(id,rank,data.upgrades,fitted.modules),host.tr("stat_range"),spec.range]
	if id=="tesla": core += "  ·  "+host.tr("stat_targets")%LoadoutStats.targets(rank)
	if spec.area > 0: core += "  ·  "+host.tr("stat_area")%int(spec.area+(16*rank if id=="plasma" else 0))
	if spec.pierce > 0: core += "  ·  "+host.tr("stat_pierce")%int(spec.pierce)
	return core

func _defense() -> void:
	var data := host.profile.data
	if item not in MetaCatalog.EQUIPMENT: item = data.selected.equipment
	var choices := GridContainer.new()
	choices.columns = 2
	body.add_child(choices)
	for id: String in MetaCatalog.EQUIPMENT:
		_button(choices,"Item_"+id,host.tr(id),_select.bind(id),id==item)
	var mods: Array = data.modules.duplicate()
	if "orbit_shield" not in mods:
		mods.append("orbit_shield")
		_text(body,host.tr("shield_needed"),30,Ink.GOLD)
	var selected := StationController.new(data.upgrades,data.weapons,mods,data.tuning,MetaCatalog.EQUIPMENT[item])
	var equipped := StationController.new(data.upgrades,data.weapons,mods,data.tuning,MetaCatalog.EQUIPMENT[data.selected.equipment])
	var preview := CollectionPreview.new()
	preview.name = "ShieldDemo"
	preview.looks = data.selected.duplicate()
	preview.looks.equipment = item
	preview.defense = selected
	preview.quality = data.quality
	preview.animated = not data.reduced_motion
	preview.custom_minimum_size.y = 390
	body.add_child(preview)
	_text(body,host.tr(item),52)
	_text(body,host.tr(item+"_style"),34,Ink.PAPER)
	_text(body,host.tr("shield_compare") % [host.tr(item),host.tr(data.selected.equipment)],30,Ink.TEAL)
	var stats := GridContainer.new()
	stats.columns = 3
	stats.add_theme_constant_override("h_separation",28)
	body.add_child(stats)
	for row: Array in [
		["shield_coverage","%.1f°"%rad_to_deg(2*selected.half_arc()),"%.1f°"%rad_to_deg(2*equipped.half_arc())],
		["shield_hits",str(selected.shield_durability()),str(equipped.shield_durability())],
		["shield_spin","%.0f°/s"%rad_to_deg(selected.shield_speed()),"%.0f°/s"%rad_to_deg(equipped.shield_speed())],
		["shield_recovery","%.1f s"%selected.shield_recharge(),"%.1f s"%equipped.shield_recharge()]]:
		_text(stats,host.tr(row[0]),36)
		_text(stats,row[1],36,Ink.TEAL)
		_text(stats,row[2],36,Ink.MUTED)
	_apply(item)

func _upgrades() -> void:
	var data := host.profile.data
	_text(body,"%d  %s"%[host.profile.credits_available(),host.tr("credits")],40,Ink.GOLD)
	var groups := {"offense_group":["weapon_damage","fire_rate","critical_power","drone_power"],"defense_group":["core_health","shield_array","shield_drive"],"economy_group":["crystal_gain"]}
	for group: String in groups:
		_text(body,host.tr(group),51,Ink.TEAL)
		for id: String in groups[group]:
			var rank := Career.rank(data,id)
			var spec: Dictionary = Career.RULES.upgrades[id]
			var cost := Career.cost(id,rank)
			_text(body,host.tr("up_"+id)+"  ·  %d/%d"%[rank,spec.cap],42)
			_text(body,host.tr("up_"+id+"_desc")+"   "+Career.effect_text(id,rank)+"  →  "+Career.effect_text(id,mini(spec.cap,rank+1)),32,Ink.MUTED)
			var txt := host.tr("cap") if rank==spec.cap else "%d  %s"%[cost,host.tr("credits")]
			if data.cleared < spec.gate: txt = host.tr("clear_to_unlock")%int(spec.gate)
			_button(body,"Buy_"+id,txt,host.send.bind(&"buy_rank",[id,rank])).disabled = rank==spec.cap or host.profile.credits_available()<cost or data.cleared<spec.gate
	if host.career.notice: _text(body,host.tr(host.career.notice),30,Ink.GOLD)

func _apply(id: String) -> void:
	var slot := MetaCatalog.slot_of(id)
	var equipped: bool = host.profile.data.selected[slot] == id
	var owned := host.profile.owns(id)
	var cost := MetaCatalog.price(id)
	var label := host.tr("equipped_item" if equipped else "equip_action") if owned else host.tr("buy_for")%cost
	if not owned and cost <= 0: label = host.tr("locked_item")
	_button(body,"Apply_"+id,label,host.send.bind(&"equip_item" if owned else &"buy",id),not equipped).disabled = equipped or (not owned and not host.profile.can_afford(id))
	if not owned and cost <= 0:
		var condition := MetaCatalog.condition(id)
		_text(body,host.tr("starter_unlock_hint" if condition=="starter_pack" else "a_"+condition+"_desc"),30,Ink.MUTED)

func _looks() -> void:
	if collection.slot not in ["core","shield","trail"]:
		collection.slot = "core"
		collection.selected = host.profile.data.selected.core
	var tabs := _row(body)
	for slot: String in ["core","shield","trail"]:
		_button(tabs,"Tab_"+slot,host.tr("slot_"+slot),_look_filter.bind(slot),collection.slot==slot)
	_button(body,"OwnedFilter",host.tr("owned_only" if owned_only else "all_looks"),_owned,owned_only)
	var id := collection.selected
	var looks: Dictionary = host.profile.data.selected.duplicate()
	looks[collection.slot] = id
	_station(looks,true)
	_text(body,host.tr(id),52)
	_text(body,host.tr("look_"+collection.slot)+"  ·  "+host.tr("tier_"+MetaCatalog.rarity(id)),32,Ink.MUTED)
	if collection.slot == "core" and host.audio:
		host.audio.preview_costume(id)
	_text(body,"%d ◇" % host.profile.crystal_balance(),37,Ink.GOLD)
	_apply(id)
	if collection.notice: _text(body,host.tr(collection.notice),32,Ink.GOLD)
	for look: String in collection._ids():
		if owned_only and not host.profile.owns(look): continue
		_button(body,"Item_"+look,host.tr("preview_look")+"  ·  "+host.tr(look),_preview.bind(look),look==id)
