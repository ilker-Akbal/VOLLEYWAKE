extends SceneTree

const RULES := preload("res://resources/balance/arcade.tres")
var checked := 0
var errors := 0

class LocalIdentity extends RefCounted:
	func userId() -> String: return "qa-identity"
	func anonymous() -> bool: return false

class AdHandle extends RefCounted:
	func destroy(_token: int) -> void: pass

func check(condition: bool, label: String) -> void:
	checked += 1
	if not condition:
		errors += 1
		printerr("BUILD14 FAIL ",label)

func fresh() -> RunSession:
	var r := RunSession.new(RULES)
	r.start(4014,false)
	r.director.formation([],0,12,0,5,1,0)
	return r

func input_and_time() -> void:
	var r := fresh()
	var rect := Rect2(0,700,500,80)
	var down := InputEventScreenTouch.new()
	down.position = rect.get_center()
	down.pressed = true
	var old := r.station.barrel
	check(r.strip_pointer(down,rect,1,false) and r.station.firing and is_equal_approx(old,r.station.barrel),"first touch preserves aim")
	var second := InputEventScreenTouch.new()
	second.index=2
	second.position=down.position
	second.pressed=true
	r.strip_pointer(second,rect,1,false)
	check(r.pointer.owner==0,"second finger ignored")
	r.pause()
	var elapsed:=r.elapsed
	var delay:=r.director.delay
	var rng:=r.rng.state
	r.resume()
	for frame: int in 110: r.tick(1.0/60)
	check(r.state==RunSession.State.RESUMING and r.elapsed==elapsed and r.director.delay==delay and r.rng.state==rng and not r.station.firing,"clock AI and fire freeze during countdown")
	r.pause()
	for frame: int in 181: r.tick(1.0/60)
	check(r.state==RunSession.State.PAUSED and r.elapsed==elapsed,"interrupted countdown cannot resume")
	r.resume()
	for frame: int in 182: r.tick(1.0/60)
	check(r.active() and not r.station.firing,"fresh press required")
	r._offer()
	r.pause()
	r.resume()
	check(r.state==RunSession.State.CHOOSING,"interrupted draft restored")

func projectiles() -> void:
	for tier: int in range(1,5):
		var r:=fresh()
		var ends: Array[Vector2]=[]
		r.field.link.connect(func(_a: Vector2,b: Vector2)->void: ends.append(b))
		for i: int in 9:
			var e:=r.director.spawn(WaveDirector.HEAVY,Vector2(190+24*i,20))
			e.health=1000
		r.field.beam(Vector2.ZERO,r.director.enemies[0],r.director,12,false,true,100,true,"tesla",Vector2.INF,LoadoutStats.targets(tier))
		var hits:=0
		for e: OrbitEnemy in r.director.enemies:
			if e.health<1000: hits+=1; check(ends.count(e.pos)==1,"one link per damaged target")
		check(hits==[3,5,6,7][tier-1] and ends.size()==hits and r.field.direct_impacts==1,"Tesla unique targets and single direct charge")
		var dead:=r.director.enemies[0]
		dead.health=0
		r.field.beam(Vector2.ZERO,dead,r.director,10,false,true,0,false,"beam")
		check(r.field.direct_impacts==1 and r.field.impacts==1,"no phantom beam hit")
	var r:=fresh()
	r.field.launch(Vector2.ZERO,Vector2.RIGHT,LoadoutStats.CATALOG.weapons.missiles,"missiles",5,false,null,1,{})
	var bolt:=r.field.shots[0]
	r.field.step(0.01,r.station,r.director)
	check(bolt.target==null,"launch without lock")
	var a:=r.director.spawn(WaveDirector.HEAVY,Vector2(270,140))
	for i: int in 10: r.field.step(0.016,r.station,r.director)
	check(bolt.target==a and bolt.velocity.y>0,"late moving off-axis target acquired and curved toward")
	var b:=r.director.spawn(WaveDirector.HEAVY,Vector2(320,-20))
	a.pos=Vector2(1400,0)
	r.field.step(0.016,r.station,r.director)
	check(bolt.target==b,"out-of-range lock replaced")
	b.id+=100
	b.health=0
	r.field.step(0.016,r.station,r.director)
	check(bolt.target!=b and bolt.target_serial!=b.id,"reused birth id cannot retain dead lock")
	for id: String in LoadoutStats.CATALOG.weapons:
		for n: int in range(1,4):
			check(LoadoutStats.damage(id,n+1,0,{},{})>LoadoutStats.damage(id,n,0,{},{}) and LoadoutStats.interval(id,n+1,{},{})<LoadoutStats.interval(id,n,{},{}),id+" weapon rank "+str(n))
	for id: String in LoadoutStats.CATALOG.modules:
		for n: int in range(1,4): check(not is_equal_approx(LoadoutStats.module_value(id,n),LoadoutStats.module_value(id,n+1)),id+" module rank "+str(n))
	var director:=r.director
	director.pending_splits.append({"point":Vector2(340,0),"left":0.08})
	director.stop_reinforcements()
	check(not director.reinforcements and not director.completed() and director.quota==director.spawned,"finite cleanup keeps hatch obligation")

func wallet() -> void:
	var p:=ProfileStore.new("")
	p.data.crystals=60
	check(p.record_purchase("android","crystals_100","a".repeat(64),1,false),"signed-fact fixture")
	p.data.commerce.spent=50
	check(p.crystal_balance()==110 and p.buy("trail_dots")=="purchased" and p.crystal_balance()==10 and p.data.crystals==0,"spend 100 from 60+50")
	check(p.buy("trail_dots")=="owned_item" and p.crystal_balance()==10,"duplicate local spend")
	var state:={"revision":1,"stars":{},"grants":{},"paid":50,"earned":0}
	var mixed:=ProfileStore.new("")
	mixed.data.crystals=60
	check(mixed.cloud_snapshot("player",state) and mixed.queue_spend("player","trail_dots") and mixed.crystal_balance()==10,"legacy plus cloud reserve")
	var op: Dictionary=mixed.data.cloud.outbox.front()
	check(mixed.queue_spend("player","trail_dots") and mixed.data.cloud.outbox.size()==1,"duplicate queued item")
	check(mixed.drop_cloud_op("player",op.id) and mixed.crystal_balance()==110,"conflicting debit releases escrow")
	var wallet := ProfileStore.new("")
	wallet.data.crystals = 20
	var receipt_id := "ios:old".sha256_text()
	check(wallet.record_purchase("ios","crystals_100",receipt_id,1,false),"existing local crystals")
	var remote_wallet := {"revision":1,"paid":50,"grants":{"remove_ads":1},"owned":[]}
	check(wallet.store_snapshot("owner",remote_wallet) and wallet.paid_balance()==100 and wallet.cloud_funds()==50 and wallet.local_funds()==120,"store migration preserves local earned and legacy purchased balance")
	check(wallet.owns("remove_ads") and not wallet.store_snapshot("someone-else",remote_wallet),"account ownership")
	check(not wallet.queue_spend("owner","core_violet"),"client savings cannot discount an authoritative store purchase")
	check(wallet.queue_spend("owner","shield_brass") and wallet.local_funds()==120,"durable paid spend leaves local funds intact")
	var operation: String = wallet.data.cloud.outbox[0].id
	var committed := {"revision":2,"paid":20,"grants":{},"owned":["shield_brass"]}
	check(wallet.store_snapshot("owner",committed,operation) and wallet.cloud_funds()==20 and wallet.data.cloud.outbox.is_empty(),"confirmed spend and refunded right")
	check(wallet.store_snapshot("owner",remote_wallet) and not wallet.owns("remove_ads") and wallet.crystal_balance()==140,"late reply cannot regrant revoked purchase")
	check(wallet.detach_cloud() and wallet.local_funds()==120,"sign out preserves device wallet")
	for ios: bool in [false,true]:
		for closed_first: bool in [false,true]:
			var store:=ProfileStore.new("")
			var tx:="txn14"
			store.data.ad_transactions[tx]={"run":"run14","amount":4,"paid":false,"failed":false}
			var provider: RewardedProvider=IOSAdsProvider.new() if ios else AdMobRewardedProvider.new()
			if ios:
				var apple:=provider as IOSAdsProvider
				apple.present(7,tx,"run14")
				if closed_first: apple._event("reward_closed",7,0); apple._release_closed(7)
			else:
				var android:=provider as AdMobRewardedProvider
				android.rewarded=AdHandle.new()
				android.transactions[7]={"tx":tx,"run":"run14","closed":false,"earned":false}
				if closed_first: android._closed(7); android._release_closed(7)
			check(store.settle_ad(tx,provider)==0,"close without earn never pays")
			if ios: (provider as IOSAdsProvider)._event("reward_earned",7,0)
			else: (provider as AdMobRewardedProvider)._reward(7,{})
			check(store.settle_ad(tx,provider)==4 and store.settle_ad(tx,provider)==0,"native adapter callback pays once")
			if not ios: (provider as AdMobRewardedProvider).rewarded=null

func old_profile() -> void:
	var folder:=OS.get_temp_dir()+"/volley-v4-"+Crypto.new().generate_random_bytes(8).hex_encode()
	DirAccess.make_dir_recursive_absolute(folder)
	var path:=folder+"/profile.json"
	var old:=ProfileStore.INITIAL.duplicate(true)
	old.erase("cloud")
	old.version=4
	old.language="tr"
	old.crystals=60
	old.stars={"1":3}
	old.cleared=1
	old.owned.append("trail_twin")
	old.selected.trail="trail_twin"
	var book:=PurchaseLedger.EMPTY.duplicate(true)
	PurchaseLedger.record(book,"ios","remove_ads","b".repeat(64),1,false)
	old.erase("commerce")
	old.purchase_snapshot=JSON.stringify(book)
	old.purchase_checksum=String(old.purchase_snapshot).sha256_text()
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var original:=FileAccess.get_sha256(path)
	var store:=ProfileStore.new(path)
	check(store.save() and FileAccess.get_sha256(path+".v4-backup")==original,"exact schema 4 generation backed up")
	var reopened:=ProfileStore.new(path)
	check(reopened.data.language=="tr" and reopened.data.crystals==60 and reopened.data.selected.trail=="trail_twin" and int(reopened.data.stars["1"])==3 and reopened.owns("remove_ads"),"old rights appearance wallet and stars recovered")
	check(reopened.clear_device() and not FileAccess.file_exists(path+".v4-backup"),"explicit device clear also removes legacy recovery data")
	var backup:=reopened._read(path+".bak")
	check(int(backup.crystals)==0 and backup.stars.is_empty() and ProfileStore.new(path).owns("remove_ads"),"reset backup keeps only store transaction history")
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder+"/"+name)
	DirAccess.remove_absolute(folder)

class RestoreBridge extends RefCounted:
	signal billing_event(kind: String, payload: String)
	func canLaunch() -> bool: return false
	func canVerifyRestore() -> bool: return true
	func releaseStore() -> void: pass

func restore_with_checkout_closed() -> void:
	var service := BillingService.new()
	var simulator := RestoreBridge.new()
	service.profile = ProfileStore.new("")
	service.provider = NativeStoreProvider.new(simulator,"android")
	var row := {"product_id":"remove_ads","digest":"restore-permanent".sha256_text(),"quantity":1,
		"state":"purchased","verified":false,"evidence":"fixture","acknowledged":true}
	var response := {"code":0,"source":"restore","items":[row]}
	service._purchases(response)
	check(not service.profile.owns("remove_ads"),"unsigned restore cannot grant a right")
	row.verified=true
	service._purchases(response)
	service._purchases(response)
	check(service.profile.owns("remove_ads") and service.profile.data.commerce.entries.size()==1,"verified permanent restore is idempotent with checkout closed")
	row.state="revoked"
	service._purchases(response)
	check(not service.profile.owns("remove_ads"),"verified refund removes the restored right")
	row.state="purchased"
	row.product_id="crystals_100"
	row.digest="restore-consumable".sha256_text()
	service._purchases(response)
	check(service.profile.crystal_balance()==0 and not service.profile.data.commerce.entries.has(row.digest),"unreconciled consumable cannot grant currency from restore")
	service.provider.release()
	service.free()

func account_without_cloud() -> void:
	var account := CloudAccount.new()
	account.setup(ProfileStore.new(""),false)
	account.bridge = LocalIdentity.new()
	account._event("signed_in","qa-identity")
	account.schedule()
	account.sync()
	check(account.status=="account_local_save" and not account.needs_sync and account.pending.is_empty(),"identity-only build never claims a cloud save or sends to an undeployed service")
	account.action("save_progress")
	check(account.status=="account_local_save" and account.receipt_queue.is_empty(),"linked guest can save on device without a transaction server")
	check(not account.spend("trail_dots"),"local play does not reserve a server payment")
	account._event("signed_out","")
	check(account.uid.is_empty() and account.status=="device_saved","sign-out returns to the local guest")
	account.free()

func _initialize()->void:
	restore_with_checkout_closed()
	account_without_cloud()
	old_profile()
	input_and_time()
	projectiles()
	wallet()
	print("PRELAUNCH checks=",checked," failed=",errors)
	quit(int(errors>0))
