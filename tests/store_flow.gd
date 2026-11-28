extends SceneTree

class Fake extends BillingProvider:
	var queried: Array = []
	var launches := 0
	var restores := 0
	var finals: Array[String] = []
	var enabled := true
	func _init(store_platform: String) -> void: platform = store_platform
	func connect_store() -> void: event.emit("connection",{"state":"ready","code":0})
	func query(ids: Array) -> void: queried = ids
	func restore(_explicit: bool) -> void: restores += 1
	func can_launch() -> bool: return enabled
	func launch(_id: String,_quote: String) -> void: launches += 1
	func finalize(key: String,action: String) -> void: finals.append(key + "/" + action)
	func observe(id: String, key: String, state: String = "purchased", verified: bool = true, quantity: int = 1, source: String = "update") -> void:
		event.emit("purchases",{"source":source,"code":0,"items":[{"product_id":id,"digest":key,"state":state,"verified":verified,"quantity":quantity}]})

class NativeFixture extends RefCounted:
	signal billing_event(kind: String, raw: String)
	var ids: Array = []
	var restored := false
	var finalized := ""
	func connectStore() -> void: billing_event.emit("connection",'{"state":"ready","code":0}')
	func queryProducts(raw: String) -> void: ids = JSON.parse_string(raw)
	func restorePurchases(_user_requested: bool) -> void: restored = true
	func canLaunch() -> bool: return true
	func canVerifyRestore() -> bool: return true
	func launchPurchase(_id: String,_quote: String) -> void: pass
	func finalizePurchase(key: String, action: String) -> void: finalized = key + "/" + action
	func releaseStore() -> void: pass

var checks := 0
var failed := 0

func _initialize() -> void: call_deferred("_run")

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		printerr("FAIL ", label)
		failed += 1

func _run() -> void:
	var game: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	game.developer_preview = true
	game.profile = ProfileStore.new("")
	root.add_child(game)
	var billing := game.billing
	var tall := Rect2(0,0,1080,2352)
	game.ui.arrange(tall,game.arena,0.5,tall)
	var play_before := (game.ui.menu.get_node("Play") as Button).get_global_rect()
	var world_before := game.arena.get_global_transform()
	game.ui.arrange(Rect2(0,0,1080,2166),game.arena,0.5,tall)
	check((game.ui.menu.get_node("Play") as Button).get_global_rect()==play_before,"tall-screen banner fill keeps Play fixed")
	check(game.arena.get_global_transform()==world_before,"banner fill keeps arena fixed")
	game.ui.arrange(Rect2(0,0,1080,1530),game.arena,0.5,tall)
	check(game.ui.safe_scroll.size.y == 1530 and game.ui.scroll_content.custom_minimum_size.y > 1530,"short screen can scroll without overlapping ad")
	game.ui.arrange(tall,game.arena,0.5,tall)
	check(game.ui.safe_scroll.size==tall.size,"no-fill reclaims full menu surface")
	game._layout()
	game._command(&"store")
	game.ui.overlay.store._select("crystals_100")
	check(game.ui.overlay.find_child("StorePurchase",true,false).disabled, "Null checkout is disabled")
	check(game.get_window().title == "VOLLEYWAKE", "public window title")
	check(ProjectSettings.get_setting("application/config/name") == "GeriGonder","original user directory identity")
	check(game.regular_profile.path == "" and ProfileStore.new("").path == "", "isolated memory profile")
	game.ui.overlay.store._back()
	game.ui.overlay.store._tab("premium")
	game._command(&"preview_store_item","core_void")
	check(game.ui.overlay.shown == &"hangar" and game.ui.overlay.collection.selected == "core_void","Store to Hangar preview")
	var fake := Fake.new("android")
	billing.setup(game.profile,false,fake)
	game._command(&"back")
	game._command(&"store")
	check(fake.queried.size()==8 and fake.restores==1,"connect queries catalog and owned purchases")
	fake.event.emit("products",{"code":0,"items":[{"id":"crystals_100","price":"R$ 4,99","currency":"BRL","price_micros":4990000,"quote":"brl-499"},{"id":"unknown","price":"£1"}]})
	check(billing.products.size()==1 and billing.products.crystals_100.price=="R$ 4,99","display native localized offer only")
	fake.enabled = false
	billing.purchase("crystals_100")
	var key := "order".sha256_text()
	fake.observe("crystals_100",key)
	check(fake.launches==0 and game.profile.paid_balance()==0,"closed checkout cannot mint")
	fake.enabled = true
	billing.purchase("crystals_100")
	check(fake.launches==1 and game.ads.payment_open,"checkout excludes ads")
	fake.event.emit("purchases",{"source":"restore","code":-1})
	check(billing.presenting(),"failed automatic restore preserves checkout")
	fake.observe("crystals_100",key,"pending")
	check(not billing.presenting() and billing.state=="Pending" and game.profile.paid_balance()==0,"pending does not settle")
	fake.event.emit("flow",{"state":"cancelled","code":1})
	check(billing.state=="Cancelled" and fake.finals.is_empty(),"cancellation grants nothing")
	fake.observe("crystals_100",key,"purchased",false)
	fake.observe("crystals_100","invalid digest")
	fake.observe("crystals_100",key,"purchased",true,0)
	check(game.profile.paid_balance()==0 and fake.finals.is_empty(),"invalid rows fail closed")
	fake.observe("crystals_100",key,"purchased",true,2)
	check(game.profile.paid_balance()==200 and game.profile.data.crystals==0 and fake.finals.size()==1,"verified quantity credited before consume")
	fake.observe("crystals_100",key,"purchased",true,2)
	check(game.profile.paid_balance()==200 and fake.finals.size()==1,"in-flight duplicate")
	fake.event.emit("final",{"code":0,"digest":key})
	fake.observe("crystals_100",key,"purchased",true,2)
	check(fake.finals.size()==1 and game.profile.data.commerce.entries[key].final=="done","duplicate after finalization")
	fake.observe("remove_ads","ads".sha256_text())
	check(game._ads_removed(),"local entitlement suppresses automatic ads")
	fake.event.emit("purchases",{"source":"restore","code":0,"items":[],"complete":true})
	check(game._ads_removed(),"empty ownership response keeps permanent rights")
	var ad_key := "ads".sha256_text()
	var priced := {"remove_ads":true}
	game.profile.observe_play_ownership({},priced,100)
	game.profile.observe_play_ownership({},priced,101)
	check(game._ads_removed(),"closely repeated online responses preserve ownership")
	game.profile.observe_play_ownership({},priced,86501)
	check(not game._ads_removed(),"two independently corroborated missing listings suspend the right")
	fake.observe("remove_ads",ad_key)
	check(game._ads_removed(),"verified permanent ownership restores after account switch")
	_disk_checks()
	await _bridge_checks()
	game._command(&"back")
	game.profile.data.trained = true
	game._command(&"play")
	var combat_transform := game.arena.get_global_transform()
	game._banner_space(maxi(1,game.get_window().size.y/8))
	var band := Vector2(game.play_rect.get_center().x,game.play_rect.end.y+1)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = band
	game._input(touch)
	check(game.pointer.owner==OrbitInput.FREE and not game.run.station.firing,"ad touch cannot prioritize a threat")
	touch.position = (game.ui.hud.get_global_transform()*game.ui.hud.strip()).get_center()
	game._input(touch)
	check(game.pointer.owner==0 and game.run.station.firing,"combat touch inside playfield prioritizes a threat")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = band
	game._input(drag)
	check(game.pointer.owner==OrbitInput.FREE and not game.run.station.firing,"crossing into ad buffer cancels without release")
	var aim := game.run.station.aim
	game._banner_space(0)
	check(game.arena.get_global_transform()==combat_transform and game.run.station.aim==aim,"fight matrix and aim stay fixed on ad collapse")
	game.queue_free()
	await process_frame
	print("STORE FLOW failed=",failed," checks=",checks," fixture=temporary")
	quit(1 if failed else 0)


func _disk_checks() -> void:
	var folder := OS.get_temp_dir().path_join("volley-purchase-"+Crypto.new().generate_random_bytes(8).hex_encode())
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("profile.json")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string('{"version":2,"trained":true,"crystals":8,"runs":12,"language":"tr","owned":["core_solar"]}')
	file.close()
	var p := ProfileStore.new(path)
	check(p.data.trained and p.data.crystals==8 and p.owns("core_solar") and p.data.legacy.runs==12 and p.paid_balance()==0,"pre-commerce profile migration")
	var id := "purchased offline".sha256_text()
	var service := BillingService.new()
	var fake := Fake.new("android")
	root.add_child(service)
	service.setup(p,false,fake)
	# Process dies after checkout, before its callback. Play returns ownership at launch.
	fake.event.emit("products",{"code":0,"items":[{"id":"crystals_550","price":"€4","currency":"EUR","price_micros":4000000,"quote":"eur"}]})
	service.purchase("crystals_550")
	check(service.presenting() and p.paid_balance()==0,"terminated checkout has no speculative grant")
	service.free()
	service = BillingService.new()
	fake = Fake.new("android")
	root.add_child(service)
	service.setup(ProfileStore.new(path),false,fake)
	DirAccess.make_dir_absolute(path+".bak.new")
	fake.observe("crystals_550",id,"purchased",true,1,"restore")
	check(fake.finals.is_empty(),"failed backup blocks consume even if primary was written")
	DirAccess.remove_absolute(path+".bak.new")
	fake.observe("crystals_550",id,"purchased",true,1,"restore")
	var loaded := ProfileStore.new(path)
	check(loaded.paid_balance()==550 and loaded.data.commerce.entries[id].final=="pending" and fake.finals==[id+"/consume"],"grant and digest survive a kill before consume")
	service.free()
	service = BillingService.new()
	fake = Fake.new("android")
	root.add_child(service)
	service.setup(loaded,false,fake)
	fake.observe("crystals_550",id,"purchased",true,1,"restore")
	check(fake.finals==[id+"/consume"] and loaded.paid_balance()==550,"resume retries interrupted consume without minting")
	fake.event.emit("final",{"digest":id,"code":-1})
	fake.event.emit("purchases",{"source":"restore","code":0,"items":[],"complete":true})
	check(loaded.data.commerce.entries[id].final=="unobserved" and loaded.paid_balance()==550,"lost final reply keeps balance and records uncertainty")
	fake.observe("crystals_550",id)
	fake.event.emit("final",{"digest":id,"code":0})
	var pack := "pack".sha256_text()
	fake.observe("starter_pack",pack)
	fake.event.emit("final",{"digest":pack,"code":-1})
	fake.observe("starter_pack",pack)
	check(fake.finals.count(pack+"/acknowledge")==2 and loaded.paid_balance()==550,"non-consumable ack retry without starter currency")
	fake.event.emit("final",{"digest":pack,"code":0})
	check(loaded.equip("core_starter") and ProfileStore.new(path).data.selected.core=="core_starter","permanent selection survives restart")
	var cost := MetaCatalog.price("trail_twin")
	var earned_before := int(loaded.data.crystals)
	var player: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	player.profile = loaded
	root.add_child(player)
	player._command(&"hangar")
	player._command(&"buy","trail_twin")
	check(cost > earned_before and loaded.owns("trail_twin") and loaded.paid_balance()==550-cost+earned_before and loaded.data.crystals < earned_before,"cosmetic purchase debits earned first and only the remainder from paid")
	player._command(&"equip_item","trail_twin")
	player._command(&"back")
	player._command(&"play")
	check(player.run.state != RunSession.State.MENU and player.run.selected_looks.trail=="trail_twin" and player.arena.look.trail=="trail_twin","purchased and equipped trail reaches the actual battle renderer")
	player.free()
	var relaunched: OrbitGame = preload("res://scenes/game/main.tscn").instantiate()
	relaunched.profile = ProfileStore.new(path)
	root.add_child(relaunched)
	check(relaunched.profile.owns("trail_twin") and relaunched.arena.look.trail=="trail_twin" and relaunched.profile.paid_balance()==loaded.paid_balance(),"new app instance restores purchased trail and the charged balance")
	relaunched.free()
	var snapshot := loaded.paid_balance()
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string('{"version":3,"purchase_snapshot":"{}","purchase_checksum":"wrong"}')
	file.close()
	var recovered := ProfileStore.new(path)
	check(recovered.paid_balance()==snapshot and recovered.owns("trail_twin") and recovered.owns("core_starter"),"corrupt primary recovers complete latest backup")
	var fresh := ProfileStore.new(folder.path_join("reinstalled.json"))
	service.free()
	service = BillingService.new()
	fake = Fake.new("ios")
	root.add_child(service)
	service.setup(fresh,false,fake)
	fake.observe("starter_pack",pack,"purchased",true,1,"restore")
	fake.observe("starter_pack",pack,"purchased",true,1,"restore")
	check(fresh.owns("core_starter") and fresh.owns("trail_starter") and fresh.paid_balance()==0 and fake.finals==[pack+"/finish"],"fresh store restore grants cosmetics only")
	fake.event.emit("final",{"digest":pack,"code":0})
	fake.observe("starter_pack",pack,"revoked")
	fake.observe("starter_pack",pack)
	check(not fresh.owns("core_starter") and fresh.paid_balance()==0,"verified revocation survives stale re-delivery")
	service.free()
	file = FileAccess.open(path+".bak",FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var broken := ProfileStore.new(path)
	check(broken.data.commerce.hold and not broken.record_purchase("android","crystals_550",id,1,false),"unrecoverable history blocks repeat grants")
	check(broken.record_purchase("android","remove_ads","owned".sha256_text(),1,false) and broken.owns("remove_ads"),"damaged paid history still restores permanent rights")
	var denied := BillingService.new()
	root.add_child(denied)
	denied.setup(ProfileStore.new("user://unused-fixture-path.json"),false,Fake.new("android"))
	check(not denied.active,"mock cannot touch a personal profile")
	denied.free()
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)


func _bridge_checks() -> void:
	var bridge := NativeFixture.new()
	var service := BillingService.new()
	var p := ProfileStore.new("")
	root.add_child(service)
	service.setup(p,false,NativeStoreProvider.new(bridge,"android"))
	await process_frame
	check(bridge.ids.size()==8 and bridge.restored,"native deferred JSON connection queries prices and ownership")
	var key := "native-fixture".sha256_text()
	bridge.billing_event.emit("products",'{"code":0,"items":[{"id":"crystals_100","price":"€0,99","currency":"EUR","price_micros":990000,"quote":"euro"}]}')
	var row := {"product_id":"crystals_100","digest":key,"quantity":1,"verified":true,"state":"purchased"}
	bridge.billing_event.emit("purchases",JSON.stringify({"source":"update","code":0,"items":[row]}))
	await process_frame
	check(service.products.crystals_100.price=="€0,99" and p.paid_balance()==0 and bridge.finalized=="","an unconfirmed native consumable does not grant or consume")
	check(p.record_purchase("android","crystals_100",key,1,false),"recover the existing durable purchase delivered by the previous release")
	bridge.billing_event.emit("purchases",JSON.stringify({"source":"update","code":0,"items":[row]}))
	await process_frame
	check(service.products.crystals_100.price=="€0,99" and p.paid_balance()==100 and bridge.finalized==key+"/consume","native callback decodes localized price and verified receipt")
	bridge.billing_event.emit("final",JSON.stringify({"digest":key,"code":0}))
	await process_frame
	check(p.data.commerce.entries[key].final=="done","native settlement completes durable row")
	service.restore()
	check(service.presenting() and not service.can_pay("crystals_100"),"manual Play restore reserves presentation")
	bridge.billing_event.emit("purchases",JSON.stringify({"source":"restore","requested":true,"code":0,"items":[],"complete":true}))
	await process_frame
	check(service.state=="No restorable" and not service.presenting() and p.paid_balance()==100,"empty explicit restore preserves paid balance")
	service.restore()
	var permanent := "existing-store-order".sha256_text()
	row = {"product_id":"remove_ads","digest":permanent,"evidence":"fixture-store-evidence","quantity":1,"verified":true,"state":"purchased","acknowledged":true}
	bridge.billing_event.emit("purchases",JSON.stringify({"source":"restore","requested":true,"complete":true,"code":0,"items":[row]}))
	await process_frame
	check(service.state=="Restored" and p.owns("remove_ads") and p.data.commerce.entries[permanent].final=="done" and bridge.finalized==key+"/consume","already-acknowledged permanent restore needs no new ack")
	service.free()
	var apple := Fake.new("ios")
	service = BillingService.new()
	root.add_child(service)
	service.setup(ProfileStore.new(""),false,apple)
	service.restore()
	check(service.presenting() and not service.can_restore(),"interactive App Store sync reserves presentation")
	apple.event.emit("sync_end",{"code":0})
	check(not service.presenting(),"restore completion releases presentation")
	service.free()
