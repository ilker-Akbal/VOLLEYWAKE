extends Node

signal completed(ok: bool)

const COUNTS: Array[int] = [30,60,100,150]
const DECK: Array[int] = [8,1,2,0,9,6,10,4,5,8,9,11,8,1,12,13]
const WARMUP := 60
const MEASURE := 360
var game: OrbitGame
var output_path := ""
var rows: Array[Dictionary] = []
var ticks := 0
var index := 0
var serial := 0
var last_frame := 0
var clock_start := 0
var cpu: Array[float] = []
var frames: Array[float] = []
var enabled_sample := false
var minimum := 0
var peak_projectiles := 0
var sample_x := 0.0
var sample_contact := InputEventScreenTouch.new()
var sample_drag := InputEventScreenDrag.new()

func begin(host: OrbitGame, destination: String) -> void:
	game = host
	output_path = destination
	game.set_physics_process(false)
	game.profile.data.quality = "standard"
	game._apply_settings()
	Engine.max_fps = 60
	game._command(&"play")
	prepare()

func prepare() -> void:
	var r := game.run
	r.mode = MetaCatalog.MODES.endless
	r.weapons = ["pulse","gatling","tesla"]
	r.modules = ["orbit_shield","drone","blades"]
	r.start(32101,false)
	r.level = 100
	r.balance.health = 100000
	r.health = r.balance.health
	r.director.limit = COUNTS[index]
	r.director.occupied.resize(COUNTS[index]+WaveDirector.LANES)
	r.director.formation([],1,0,5,2,1.05,2)
	serial = 0
	replenish()
	ticks = 0
	minimum = COUNTS[index]
	peak_projectiles = 0
	cpu.clear()
	frames.clear()
	last_frame = Time.get_ticks_usec()
	enabled_sample = true

func replenish() -> void:
	var director := game.run.director
	for i: int in range(director.enemies.size()-1,-1,-1):
		if director.enemies[i].health<=0: director._retire(i,director.enemies[i])
	while director.enemies.size() < COUNTS[index]:
		var angle := serial*2.399963
		var radius := 172 + (serial*71)%259
		director.spawn(WaveDirector.FLEET[DECK[serial%DECK.size()]],Vector2.from_angle(angle)*radius)
		serial += 1

func _physics_process(dt: float) -> void:
	if not enabled_sample: return
	var start := Time.get_ticks_usec()
	if ticks % 10 == 0:
		var strip := game.ui.hud.get_global_transform_with_canvas()*game.ui.hud.strip()
		if game.run.pointer.owner == OrbitInput.FREE or ticks % 120 == 110:
			sample_contact.pressed = game.run.pointer.owner == OrbitInput.FREE
			if sample_contact.pressed: sample_x = strip.get_center().x
			sample_contact.position = Vector2(sample_x,strip.get_center().y)
			game._input(sample_contact)
		else:
			sample_x += strip.size.x*0.018
			sample_drag.position = Vector2(sample_x,strip.get_center().y)
			game._input(sample_drag)
	game.run.tick(dt)
	replenish()
	ticks += 1
	if ticks == WARMUP: clock_start = Time.get_ticks_usec()
	if ticks > WARMUP:
		cpu.append((Time.get_ticks_usec()-start)*0.001)
		minimum = mini(minimum,game.run.director.enemies.size())
		peak_projectiles = maxi(peak_projectiles,game.run.field.shots.size()+game.run.field.hostile.size())
	if ticks >= WARMUP + MEASURE:
		enabled_sample = false
		call_deferred("finish_case")

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if enabled_sample and ticks > WARMUP and last_frame:
		frames.append((now-last_frame)*0.001)
	last_frame = now

func finish_case() -> void:
	var wall := (Time.get_ticks_usec()-clock_start)*0.000001
	cpu.sort()
	frames.sort()
	if frames.is_empty(): frames.append(0.0)
	rows.append({"enemies":COUNTS[index],"minimum_roster":minimum,"created_objects":game.run.director.allocations,
		"births":serial,"peak_bolts":peak_projectiles,"physics_steps":cpu.size(),"active_salvos":game.run.station.fired,"frames":frames.size(),
		"wall_seconds":wall,"fps":frames.size()/maxf(0.001,wall),"physics_p95_ms":cpu[floori(cpu.size()*0.95)],
		"frame_p50_ms":frames[floori(frames.size()*0.5)],"frame_p95_ms":frames[floori(frames.size()*0.95)]})
	index += 1
	if index < COUNTS.size():
		prepare()
		return
	var data := {"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"platform":OS.get_name(),"viewport":str(game.get_viewport_rect().size),"screen":str(DisplayServer.screen_get_size()),
		"quality":"standard","target_fps":60,"warmup_steps":WARMUP,"rows":rows}
	var file := FileAccess.open(output_path,FileAccess.WRITE)
	var ok := file != null
	if file:
		file.store_string(JSON.stringify(data,"  "))
		file.close()
	for row: Dictionary in rows:
		ok = ok and row.minimum_roster==row.enemies and row.physics_steps==MEASURE and row.active_salvos>0 and row.frames>1 and row.created_objects<=row.enemies
	completed.emit(ok)
