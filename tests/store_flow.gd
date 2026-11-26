extends SceneTree

class FakeBridge extends RefCounted:
	signal billing_event(kind: String, data: String)
	var queried: Array = []
	var launches := 0
	var restores := 0
	func connectStore() -> void: billing_event.emit("connection",JSON.stringify({"state":"ready","code":0}))
	func queryProducts(ids: String) -> void: queried = JSON.parse_string(ids)
	func restorePurchases() -> void: restores += 1
	func canLaunch() -> bool: return true
	func launchPurchase(_id: String, _account: String, _quote: String) -> void: launches += 1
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
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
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
	var mock := FakeBridge.new()
	billing.provider = GooglePlayBillingProvider.new(mock)
	billing.provider.event.connect(billing._event)
	billing.provider.connect_store()
	check(mock.queried.size()==8 and mock.restores==1,"queries and restore on connection")
	mock.billing_event.emit("products",JSON.stringify({"code":0,"items":[{"id":"crystals_100","price":"R$ 4,99","currency":"BRL","price_micros":4990000,"quote":"brl-499"},{"id":"unknown","price":"£1"}],"unfetched":["starter_pack"]}))
	check(billing.products.size()==1 and billing.products.crystals_100.price=="R$ 4,99","only real product metadata display passed through")
	check(not billing.can_pay("crystals_100"),"QA metadata cannot activate checkout")
	billing.flow_product = "crystals_100"
	mock.billing_event.emit("purchases",JSON.stringify({"source":"restore","code":-1,"items":[]}))
	check(billing.flow_product == "crystals_100","restore failure cannot release an active checkout screen")
	billing.flow_product = ""
	billing.purchase("crystals_100")
	check(mock.launches==0,"production gate survives provider capability")
	mock.billing_event.emit("purchases",JSON.stringify({"source":"update","code":0,"items":[{"product_id":"crystals_100","state":"pending"}]}))
	check(billing.state=="Pending" and game.profile.crystal_balance()==0,"pending cannot grant")
	mock.billing_event.emit("flow",JSON.stringify({"state":"cancelled","code":1}))
	check(billing.state=="Cancelled","cancelled checkout")
	mock.billing_event.emit("flow",JSON.stringify({"state":"failed","code":7}))
	check(mock.restores==2,"owned recovery queries ledger")
	var client := billing.verifier
	client.configured = true
	client.origin = fixture.origin
	client.device = fixture.device
	client.account_id = fixture.account
	client.bearer = fixture.session
	check(client.key.load_from_string(fixture.public,true)==OK,"Python public key accepted in Godot")
	check(not client.accept(fixture.expired,false),"expired signed wallet cannot revive rights")
	client.realm = "license"
	check(not client.accept(fixture.initial,false),"different realm cannot import a signed wallet")
	client.realm = "mock"
	check(client.accept(fixture.initial,false),"Godot verifies server-signed RSA snapshot")
	var modified: Dictionary = fixture.initial.duplicate(true)
	modified.payload = str(modified.payload).replace('"paid":0','"paid":500')
	check(not client.accept(modified,false),"tampered snapshot rejected")
	var result := await client.post("verify",{"product":"starter_pack","token":fixture.reference})
	check(result.get("state")=="Acknowledged" and client.accept(result.wallet,false),"authenticated verification over HTTP")
	check(client.wallet.paid == 250 and client.wallet.items.has("trail_starter") and client.wallet.entitlements.has("starter_pack"),"atomic starter")
	game.profile.apply_wallet(client.wallet,true)
	check(game.profile.owns("core_starter") and game.profile.data.crystals==0 and game.profile.paid_balance()==250,"paid cache is separate from earned balance")
	var replay := await client.post("verify",{"product":"starter_pack","token":fixture.reference})
	check(client.accept(replay.wallet,false) and client.wallet.paid==250,"callback replay does not grant")
	check(not client.accept(fixture.initial,false),"rollback rejected")
	client.device = "another"
	check(not client.accept(result.wallet,false),"copied cache rejected")
	client.device = fixture.device
	var lost := await client.post("verify",{"product":"starter_pack","token":"invalid"})
	check(lost.has("error") and client.wallet.entitlements.has("starter_pack"),"platform failure keeps last verified rights")
	var bad := await client.post("spend",{"item":"core_starter","request":"a".repeat(32)})
	check(bad.has("error"),"exclusive items cannot be acquired by direct spend")
	game.profile.apply_wallet(client.wallet,false)
	check(not game.profile.can_afford("core_solar") and game.profile.owns("core_starter"),"offline paid spending denied; existing rights retained")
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
	check(game.pointer.owner==OrbitInput.FREE and not game.run.shield.held,"ad touch cannot take the shield")
	touch.position = game.play_rect.get_center()+Vector2(100,0)
	game._input(touch)
	check(game.pointer.owner==0 and game.run.shield.held,"combat touch inside playfield takes the shield")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = band
	game._input(drag)
	check(game.pointer.owner==OrbitInput.FREE and not game.run.shield.held,"crossing into ad buffer cancels without release")
	var aim := game.run.shield.target
	game._banner_space(0)
	check(game.arena.get_global_transform()==combat_transform and game.run.shield.target==aim,"fight matrix and aim stay fixed on ad collapse")
	game.queue_free()
	await process_frame
	print("STORE FLOW failed=",failed," checks=",checks," fixture=temporary")
	quit(1 if failed else 0)
