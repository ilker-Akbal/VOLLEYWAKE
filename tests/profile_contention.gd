extends SceneTree

const RULES := preload("res://resources/balance/arcade.tres")
const TEST_SCRIPT := "res://tests/profile_contention.gd"

func _initialize() -> void:
	call_deferred("run_case")

func marker(path: String, content: String = "") -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func wait_for(paths: Array[String]) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		if paths.all(func(path: String) -> bool: return FileAccess.file_exists(path)):
			return true
		await create_timer(0.02).timeout
	return false

func worker(folder: String, ticket: String, name: String) -> void:
	var store := ProfileStore.new(folder.path_join("profile.json"))
	var result := RunSession.new(RULES)
	result.start(72, false)
	result.run_id = ticket
	result.elapsed = 5
	result.field.impacts = 40
	result.state = RunSession.State.LOST
	marker(folder.path_join(name + ".ready"))
	if not await wait_for([folder.path_join("release")]):
		quit(1)
		return
	var settled := not store.record(result).is_empty()
	var settle_error := store.last_error
	var rank_purchase := store.buy_rank("core_health",0)
	var purchase := store.buy("core_solar")
	var purchase_error := store.last_error
	var parallel := ProfileStore.new(folder.path_join("parallel.json"))
	result.start(75, false)
	if not parallel.register_run(result.run_id):
		quit(1)
		return
	marker(folder.path_join(name + ".active"))
	if not await wait_for([folder.path_join("left.active"), folder.path_join("right.active")]):
		quit(1)
		return
	result.elapsed = 5
	result.field.impacts = 1
	result.state = RunSession.State.LOST
	var separate_result := parallel.record(result)
	if name == "left":
		# Exit while holding the test-only lock; the coordinator must recover it.
		var abandoned := ProfileStore.new(folder.path_join("abandoned.json"))
		if not abandoned._begin():
			quit(1)
			return
	marker(folder.path_join(name + ".done"), JSON.stringify({"rank_purchase":rank_purchase,"settled": settled, "purchase": purchase, "settle_error": settle_error, "purchase_error": purchase_error, "separate_reward":separate_result.get("base", 0)}))
	quit()

func run_case() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3:
		await worker(args[0], args[1], args[2])
		return
	var folder := OS.get_temp_dir().path_join("geri-race-" + Crypto.new().generate_random_bytes(8).hex_encode())
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	# Seed only the price difference in the isolated test fixture.
	marker(folder.path_join("profile.json"), JSON.stringify({"version":2,"crystals":MetaCatalog.price("core_solar")-12}))
	var store := ProfileStore.new(folder.path_join("profile.json"))
	store.data.credits=220
	store._commit()
	var ticket := Crypto.new().generate_random_bytes(16).hex_encode()
	if not store.register_run(ticket):
		quit(1)
		return
	var ready: Array[String] = []
	var done: Array[String] = []
	var workers: Array[int] = []
	for name: String in ["left", "right"]:
		var arguments := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", folder.path_join(name + ".log"), "--script", TEST_SCRIPT, "--", folder, ticket, name]
		var pid := OS.create_process(OS.get_executable_path(), arguments, false)
		if pid < 0:
			quit(1)
			return
		workers.append(pid)
		ready.append(folder.path_join(name + ".ready"))
		done.append(folder.path_join(name + ".done"))
	if not await wait_for(ready):
		quit(1)
		return
	marker(folder.path_join("release"))
	if not await wait_for(done):
		quit(1)
		return
	var shutdown_deadline := Time.get_ticks_msec() + 5000
	while workers.any(func(pid: int) -> bool: return OS.is_process_running(pid)):
		if Time.get_ticks_msec() > shutdown_deadline:
			quit(1)
			return
		await create_timer(0.03).timeout
	var payouts := 0
	var purchases := 0
	var separate_total := 0
	var rank_count := 0
	for path: String in done:
		var status: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		payouts += int(status.settled)
		rank_count += int(status.rank_purchase=="purchased")
		purchases += int(status.purchase == "purchased")
		separate_total += int(status.separate_reward)
	store = ProfileStore.new(folder.path_join("profile.json"))
	var passed: bool = payouts == 1 and purchases == 1 and store.data.runs == 1 and store.data.crystals == 2+int(MetaCatalog.RULES.achievements.first_return.reward) and store.data.owned.count("core_solar") == 1
	var parallel := ProfileStore.new(folder.path_join("parallel.json"))
	var abandoned := ProfileStore.new(folder.path_join("abandoned.json"))
	var recovered := abandoned.save() and not DirAccess.dir_exists_absolute(abandoned.path + ".lock")
	passed = passed and rank_count==1 and store.data.upgrades.core_health==1 and store.data.credits==110 and parallel.data.runs == 2 and parallel.data.crystals == 8+int(MetaCatalog.RULES.achievements.first_return.reward) and separate_total == 8 and recovered
	print("PROFILE CONTENTION payouts=%d purchases=%d runs=%d wallet=%d separate_runs=%d recovered=%s passed=%s" % [payouts, purchases, store.data.runs, store.data.crystals, parallel.data.runs, recovered, passed])
	if not passed:
		for path: String in done: print(FileAccess.get_file_as_string(path))
		print("Temporary evidence: ", folder)
		quit(1)
		return
	# The folder is private to this case and contains only files generated above.
	for name: String in ["left.log","right.log","left.ready","right.ready","left.done","right.done","left.active","right.active","release","profile.json","profile.json.bak","parallel.json","parallel.json.bak","abandoned.json"]:
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	quit(0 if passed else 1)
