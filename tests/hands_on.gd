extends SceneTree

# Standalone local QA driver. Supply an earned route snapshot and use the normal game UI.
var game: OrbitGame
var output: String
var journal: Array[Dictionary]=[]
var seconds := 0.0
var label := "hands-on"

func _initialize() -> void: call_deferred("setup")

func setup() -> void:
	output=OS.get_environment("VOLLEY_QA_OUT")
	var source:=FileAccess.open(output+"/earned-profiles.json",FileAccess.READ)
	if not source:
		printerr("Missing earned career route")
		quit(2)
		return
	var earned: Dictionary=JSON.parse_string(source.get_as_text())
	game=preload("res://scenes/game/main.tscn").instantiate()
	game.developer_preview=true
	root.add_child(game)
	game.profile.data=earned["300"].duplicate(true)
	game.profile.data.language="en"
	game.profile.data.hold_trained=true
	game.fixed_seed=49400
	game._apply_settings()
	game._command(&"play")
	if "--boss-handoff" in OS.get_cmdline_user_args():
		var pilot:=preload("res://tests/station_pilot.gd").new()
		while not game.run.champion_stage and game.run.state not in [RunSession.State.WON,RunSession.State.LOST]:
			pilot.play(game.run)
			game.run.tick(1.0/60)
		label="boss-handoff"
	game.run.pause()
	root.title="VOLLEYWAKE — Boss 300" if label=="boss-handoff" else "VOLLEYWAKE — Level 300"
	game.run.state_changed.connect(record)
	record()

func _process(dt: float) -> bool:
	seconds+=dt
	if seconds>=1.0 and game:
		seconds=0.0
		record()
	return false

func record() -> void:
	var r:=game.run
	journal.append({"state":r.state,"level":r.course.number,"seconds":snappedf(r.elapsed,0.01),"hull":r.health,"shots":r.station.fired,"hits":r.field.impacts,"boss":r.champion_stage,"kills":r.kills,"reason":r.end_reason})
	var file:=FileAccess.open(output+"/"+label+".json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(journal))
	if r.state in [RunSession.State.WON,RunSession.State.LOST]: quit()
