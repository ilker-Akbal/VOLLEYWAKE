class_name StorePage
extends RefCounted

var host: GameOverlay
var section := "crystals"
var detail := ""
var scroll_at := 0
var list: ScrollContainer
var body: Control
const SYMBOL: Texture2D = preload("res://icon.svg")

func open() -> void:
	section = "crystals"
	detail = ""
	scroll_at = 0

func text(parent: Control, label: String, rect: Rect2, points: int, color: Color, font: Font = Ink.BODY, wrap: bool = false) -> Label:
	return UIKit.label(parent,label,rect,font,points,color,HORIZONTAL_ALIGNMENT_LEFT,wrap)

func name_for(id: String) -> String:
	var data: Dictionary = BillingService.PRODUCTS.data.get(id, {})
	if data.get("kind") == "consumable":
		return host.tr(&"store_gems") % int(data.crystals)
	return host.tr(id)

func description(id: String) -> String:
	var data: Dictionary = BillingService.PRODUCTS.data[id]
	if data.kind == "consumable": return host.tr(&"store_crystal_desc") % int(data.crystals)
	return host.tr(id + "_detail")

func render(overlay: GameOverlay) -> void:
	host = overlay
	var billing := host.billing
	var screen := host.size
	var bg := ColorRect.new()
	bg.color = Ink.SKY
	UIKit.place(bg,host,Rect2(Vector2.ZERO,screen))
	var title := host.tr(&"store")
	text(host,"VOLLEYWAKE",Rect2(62,54,630,48),30,Ink.TEAL,Ink.MONO)
	text(host,title,Rect2(56,103,754,119),100,Ink.PAPER,Ink.DISPLAY)
	var back := UIKit.button(host,host.tr(&"back"),Rect2(783,54,231,116),_back,false,41)
	back.name = "StoreBack"
	UIKit.line(host,Rect2(62,249,956,2))
	text(host,host.tr(&"store_wallet") % [host.profile.data.crystals,host.profile.paid_balance()],Rect2(62,266,956,70),39,Ink.GOLD,Ink.DISPLAY)
	var status := "Unavailable" if billing == null else billing.state
	text(host,host.tr("billing_" + status.to_lower().replace(" ","_")),Rect2(62,343,956,72),33,Ink.MUTED,Ink.BODY,true)
	if detail.is_empty():
		for i: int in range(3):
			var tab: String = ["crystals","premium","purchases"][i]
			UIKit.button(host,host.tr("tab_" + tab),Rect2(62+i*323,445,308,116),_tab.bind(tab),section==tab,39).name = "StoreTab_" + tab
	else:
		text(host,host.tr(&"store_details"),Rect2(62,445,956,110),43,Ink.TEAL,Ink.DISPLAY)
	list = ScrollContainer.new()
	list.name = "StoreScroll"
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	UIKit.place(list,host,Rect2(62,592,956,screen.y-654))
	body = Control.new()
	body.custom_minimum_size = Vector2(956,800)
	list.add_child(body)
	if not detail.is_empty(): _details()
	elif section == "crystals": _packages()
	elif section == "premium": _premium()
	else: _purchases()
	list.set_deferred("scroll_vertical",scroll_at)

func _back() -> void:
	if detail.is_empty(): host.send(&"back")
	else:
		detail = ""
		host.render(&"store",false)

func _tab(value: String) -> void:
	section = value
	detail = ""
	scroll_at = 0
	host.render(&"store",false)

func _select(id: String) -> void:
	scroll_at = list.scroll_vertical
	detail = id
	host.render(&"store",false)
	list.set_deferred("scroll_vertical",0)

func _preview(parent: Control, id: String, rect: Rect2, moving: bool) -> void:
	var preview := CollectionPreview.new()
	preview.looks = host.profile.data.selected.duplicate()
	preview.looks.core = id
	preview.animated = moving and host.profile.data.effects
	preview.set("quality", host.profile.data.quality)
	var clip := Control.new()
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	UIKit.place(clip,parent,rect)
	var factor := rect.size.y / 330.0
	preview.scale = Vector2.ONE * factor
	UIKit.place(preview,clip,Rect2(Vector2.ZERO,rect.size / factor))

func _packages() -> void:
	var hero := UIKit.button(body,"",Rect2(0,0,952,268),_select.bind("starter_pack"))
	hero.name = "Product_starter_pack"
	hero.accessibility_name = name_for("starter_pack")
	text(hero,host.tr(&"starter_pack"),Rect2(32,24,615,90),63,Ink.PAPER,Ink.DISPLAY)
	text(hero,host.tr(&"store_starter_contents"),Rect2(34,118,616,119),36,Ink.GOLD,Ink.BODY,true)
	_preview(hero,"core_starter",Rect2(673,14,258,237),false)
	var i := 0
	for id: String in BillingService.PRODUCTS.data:
		if BillingService.PRODUCTS.data[id].kind != "consumable": continue
		var card := UIKit.button(body,"",Rect2((i%2)*487,295+floori(i/2.0)*209,465,190),_select.bind(id))
		card.name = "Product_" + id
		card.accessibility_name = name_for(id)
		var gem := CrystalStack.new()
		gem.level = i+1
		UIKit.place(gem,card,Rect2(10,18,100,103))
		text(card,str(int(BillingService.PRODUCTS.data[id].crystals)),Rect2(123,16,320,93),73,Ink.PAPER,Ink.DISPLAY)
		text(card,_price(id),Rect2(24,115,415,60),30,Ink.MUTED)
		i += 1
	var ads := UIKit.button(body,host.tr(&"remove_ads"),Rect2(0,951,952,132),_select.bind("remove_ads"),false,47)
	ads.name = "Product_remove_ads"
	body.custom_minimum_size.y = 1100

func _price(id: String) -> String:
	if host.billing != null and host.billing.products.has(id): return str(host.billing.products[id].price)
	return host.tr(&"store_no_price")

func _premium() -> void:
	var i := 0
	for id: String in MetaCatalog.premium_ids():
		var card := UIKit.button(body,"",Rect2((i%2)*487,floori(i/2.0)*302,465,283),host.send.bind(&"preview_store_item",id))
		card.name = "Preview_" + id
		card.accessibility_name = host.tr(id)
		_preview(card,id,Rect2(7,7,451,158),false)
		text(card,host.tr(id),Rect2(19,165,432,60),43,Ink.PAPER,Ink.DISPLAY)
		text(card,host.tr("tier_" + MetaCatalog.rarity(id)) + "  ·  " + str(MetaCatalog.price(id)) + " ◇",Rect2(21,224,425,45),28,Ink.GOLD)
		i += 1
	body.custom_minimum_size.y = ceilf(i/2.0)*302

func _details() -> void:
	var spec: Dictionary = BillingService.PRODUCTS.data[detail]
	if detail == "starter_pack":
		_preview(body,"core_starter",Rect2(0,0,952,303),true)
	elif detail == "remove_ads":
		var image := TextureRect.new()
		image.texture = SYMBOL
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		UIKit.place(image,body,Rect2(335,18,280,265))
	else:
		var gems := CrystalStack.new()
		gems.level = 1 + BillingService.PRODUCTS.data.keys().find(detail)
		UIKit.place(gems,body,Rect2(313,10,324,273))
	text(body,name_for(detail),Rect2(10,337,931,108),78,Ink.PAPER,Ink.DISPLAY)
	text(body,description(detail),Rect2(12,477,927,190),42,Ink.MUTED,Ink.BODY,true)
	var owned: bool = host.billing != null and detail in host.billing.verifier.wallet.get("entitlements",[])
	text(body,host.tr(&"store_permanent" if spec.kind == "permanent" else &"store_consumable"),Rect2(12,690,927,67),32,Ink.GOLD,Ink.MONO)
	var value := host.tr(&"owned_item") if owned else _price(detail)
	var buy := UIKit.button(body,value,Rect2(0,799,952,142),host.send.bind(&"buy_product",detail),true,49)
	buy.name = "StorePurchase"
	buy.disabled = host.billing == null or not host.billing.can_pay(detail)
	text(body,host.tr(&"store_checkout" if host.billing != null and host.billing.products.has(detail) else &"store_unpriced_hint"),Rect2(12,968,927,155),35,Ink.MUTED,Ink.BODY,true)
	body.custom_minimum_size.y = 1140

func _purchases() -> void:
	var billing := host.billing
	var entitlements: Array = billing.verifier.wallet.get("entitlements",[]) if billing != null else []
	for i: int in range(2):
		var id: String = ["remove_ads","starter_pack"][i]
		UIKit.button(body,name_for(id),Rect2(0,i*211,952,120),_select.bind(id),false,45)
		text(body,host.tr(&"owned_item" if id in entitlements else &"store_unowned"),Rect2(12,124+i*211,928,61),34,Ink.MUTED)
	var restore := UIKit.button(body,host.tr(&"store_restore"),Rect2(0,483,952,135),host.send.bind(&"restore_store"),true,46)
	restore.name = "Restore"
	restore.disabled = billing == null or not billing.active
	text(body,host.tr(&"store_restore_hint"),Rect2(12,641,927,190),36,Ink.MUTED,Ink.BODY,true)
	if billing != null and billing.verifier.configured and OS.has_feature("billing_license"):
		UIKit.button(body,host.tr(&"store_recover"),Rect2(0,850,952,125),host.send.bind(&"store_identity"))
	body.custom_minimum_size.y = 1010

