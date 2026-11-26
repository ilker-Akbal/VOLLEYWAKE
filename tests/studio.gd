extends RefCounted

const MAIN := preload("res://scenes/game/main.tscn")
const Pilot := preload("res://tests/pilot.gd")
const STEP := 1.0 / 60.0
const SCENES := ["perfect", "large", "chain", "synergy", "boss", "dense"]
const START_POWERS := {"perfect": [], "large": ["fusion", "split", "overcharge", "ricochet"],
	"chain": ["fusion", "chain", "chain", "ricochet"], "synergy": ["fusion", "echo", "split", "ricochet"],
	"boss": ["echo", "ricochet", "split", "nova"], "dense": ["split", "ricochet", "echo", "chain"]}

var game: OrbitGame
var bank := 1
var seed_value := 0
var scene := ""
var counts: Dictionary = {}
var last_event: StringName
var last_amount := 0

func mount(tree: SceneTree, surface: Viewport = null) -> void:
	game = MAIN.instantiate() as OrbitGame
	game.profile = ProfileStore.new("")
	game.profile.data.trained = true
	game.developer_preview = true
	if surface == null:
		surface = tree.root
	surface.add_child(game)
	game.run.feedback.connect(_on_event)

func _on_event(key: StringName, _pos: Vector2, amount: int) -> void:
	counts[key] = int(counts.get(key, 0)) + 1
	if key in [&"perfect_catch", &"fusion_fire", &"jump", &"reaction"]:
		last_event = key
		last_amount = amount

func setup(which: String, seed_arg: int, powers: PackedStringArray = [], boss: String = "seed") -> bool:
	scene = which
	seed_value = seed_arg
	var requested := powers.duplicate()
	if requested.is_empty():
		requested = PackedStringArray(START_POWERS.get(which, []))
	if requested.size() > game.RULES.xp_levels.size():
		return false
	game.arena.set_cover(false)
	game.pointer.reset()
	game.arena.fx.rng.seed = seed_value
	game.arena.clock = 0
	game.run.first_warden = false
	game.run.start(seed_value, false)
	var run := game.run
	for key: String in requested:
		var found := false
		for power: UpgradeSpec in Loadout.CATALOG:
			if power.key == key and run.loadout.rank_of(power.key) < Loadout.RANK_LIMIT:
				run.loadout.install(power)
				found = true
				break
		if not found:
			return false
	run.shield.ammo.capacity = run.balance.capacity + run.loadout.extra_capacity()
	run.level = requested.size()
	run.xp = run.balance.xp_levels[run.level - 1] if run.level else 0
	counts.clear()
	last_event = &""
	last_amount = 0
	bank = 6 if which in ["large", "chain", "synergy", "dense"] else 1
	if which == "boss":
		run.elapsed = run.balance.wave_starts[4]
		if boss != "seed":
			run.director.boss_spec = WaveDirector.ARCHITECT if boss == "architect" else WaveDirector.BOSS
		run.director.set_wave(4)
	elif which in ["large", "chain", "synergy", "dense", "stress"]:
		run.elapsed = run.balance.wave_starts[3]
		run.director.set_wave(3)
		# A legal wave-four formation, at the director's real spawn radii and lane spacing.
		var specs: Array[EnemySpec] = [WaveDirector.PRISM, WaveDirector.SHOOTER, WaveDirector.BURST, WaveDirector.SHOOTER]
		var base := posmod(seed_value, 12)
		var lanes := [0, 1, -1, 4]
		for i: int in range(specs.size()):
			var pos := Vector2.UP.rotated((base + int(lanes[i])) * TAU / WaveDirector.LANES) * Vector2(395, 434)
			run.director.spawn(specs[i], pos)
	game.ui.refresh(false)
	return true

func pilot() -> void:
	if game.run.state == RunSession.State.PAUSED:
		game.run.resume()
	Pilot.play(game.run, bank)

func step() -> void:
	pilot()
	game.run.tick(STEP)
	game.arena._process(STEP)

func ready_to_capture() -> bool:
	var r := game.run
	match scene:
		"perfect": return r.perfect_catches > 0 and game.arena.caption == &"perfect_catch"
		"large": return last_event == &"fusion_fire" and last_amount >= 6 and r.field.returned.size() >= 1
		"chain": return r.reactions > 0 and game.arena.caption == &"reaction"
		"synergy": return counts.get(&"split", 0) > 0 and counts.get(&"fusion_fire", 0) > 0 and counts.get(&"echo_fire", 0) > 0 and not r.field.returned.is_empty()
		"boss": return r.director.enemies[0].remaining > 0 and r.director.enemies[0].warning > 0.02 and r.director.enemies[0].phase >= 1 if not r.director.enemies.is_empty() else false
		"dense": return r.director.enemies.size() >= 3 and r.field.returned.size() + r.field.hostile.size() >= 5
	return false
