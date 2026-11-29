extends SceneTree

class LocalAccount extends CloudAccount:
	func _firestore_origin() -> String: return "http://127.0.0.1:8185/v1/"

class EmulatorIdentity extends RefCounted:
	var owner: String
	var token: String
	var account: CloudAccount
	func projectId() -> String: return "demo-volleywake"
	func userId() -> String: return owner
	func anonymous() -> bool: return true
	func command(action: String) -> void:
		if action=="ticket": account._event.call_deferred("ticket",token)

var failures := 0
func check_ok(value: bool, message: String) -> void:
	if not value:
		failures += 1
		printerr(message)

func _initialize() -> void: run.call_deferred()

func settle(account: CloudAccount) -> void:
	var limit := Time.get_ticks_msec()+10000
	while account.busy and Time.get_ticks_msec()<limit: await process_frame
	check_ok(not account.busy and account.status=="career_backed_up","Career backup did not receive a Firestore acknowledgement")

func run() -> void:
	var auth := HTTPRequest.new()
	root.add_child(auth)
	auth.timeout=6
	var code := auth.request("http://127.0.0.1:9195/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator",
		["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"returnSecureToken":true}))
	if code!=OK: quit(1); return
	var result: Array = await auth.request_completed
	if result[1]!=200: printerr("Start local Auth and Firestore emulators first"); quit(1); return
	var credentials: Dictionary = JSON.parse_string(result[3].get_string_from_utf8())
	var native := EmulatorIdentity.new()
	native.owner = credentials.localId
	native.token = credentials.idToken
	var source := ProfileStore.new("")
	source.data.stars={"1":3,"2":1}
	source.data.cleared=2
	source.data.gear.append("tesla")
	source.data.tuning.tesla=2
	source.data.upgrades.core_health=4
	source.data.crystals=38
	source.previous=source.data.duplicate(true)
	var account := LocalAccount.new()
	root.add_child(account)
	account.setup(source,false)
	account.bridge=native
	native.account=account
	account.backup_enabled=true
	account._event("signed_in",native.owner)
	await settle(account)
	check_ok(account.last_sync()>0,"Firestore acknowledgement did not set the per-user timestamp")
	check_ok(source.data.backup_owner==native.owner and source.data.crystals==38,"Binding the guest changed the wallet")
	# Enabling commerce must leave the independent Spark sync path usable.
	account.server_enabled=true
	var other_device := ProfileStore.new("")
	other_device.data.stars={"1":1,"2":3,"3":2}
	other_device.data.cleared=3
	other_device.data.crystals=7
	other_device.previous=other_device.data.duplicate(true)
	account.profile=other_device
	account.action("save_progress")
	await settle(account)
	check_ok(other_device.data.stars=={"1":3,"2":3,"3":2} and other_device.data.tuning.get("tesla")==2 and other_device.data.upgrades.core_health==4,"Second device did not merge the career")
	check_ok(other_device.data.crystals==7 and not other_device.owns("remove_ads") and other_device.data.cloud.owner=="","Career data changed economic state")
	account.profile=source
	account.sync()
	await settle(account)
	check_ok(source.data.stars==other_device.data.stars and source.data.crystals==38,"First device lost progress or received someone else's balance")
	var acknowledged := account.last_sync()
	account.pending={"kind":"backup_get"}
	account._failed(429)
	check_ok(account.last_sync()==acknowledged,"Quota error changed the acknowledged timestamp")
	check_ok(account.status=="backup_waiting" and account.wait_time>=3600 and source.save(),"Quota failure blocked the local save")
	account.uid="other-account"
	check_ok(account.last_sync()==0,"Timestamp exposed across accounts")
	account.sync()
	check_ok(account.status=="account_conflict" and not account.busy,"Another account accepted this player's local backup")
	account.bridge=null
	native.account=null
	account.queue_free()
	auth.queue_free()
	print("Spark Godot two-device career, separate wallets, quota and ownership failures=",failures)
	quit(int(failures>0))
