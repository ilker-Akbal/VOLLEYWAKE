extends RefCounted

var strip_pos := Vector2.ZERO
var session_id := ""
var time_to_decide := 0.0
var lift_at := 0.0
var rest_until := 0.0
var last_enemy := -1
var presses := 0
var drags := 0
var lifts := 0
var switches := 0

func touch(r: RunSession, point: Vector2, down: bool, game: OrbitGame = null) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.pressed = down
	if game and down: strip_pos = (game.ui.hud.get_global_transform() * game.ui.hud.strip()).get_center()
	event.position = strip_pos if game else point
	if game: game._input(event)
	else: r.read_pointer(event, point)
	if down and r.station.holding: presses += 1
	if not down: lifts += 1

func drag(r: RunSession, point: Vector2, game: OrbitGame = null) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	if game:
		var bounds := game.ui.hud.get_global_transform()*game.ui.hud.strip()
		var dx := r.station.aim.angle_to(point)*bounds.size.x/(TAU*1.2)
		if not bounds.has_point(strip_pos+Vector2(dx,0)):
			touch(r,point,false,game)
			touch(r,point,true,game)
		strip_pos.x += dx
	event.position = strip_pos if game else point
	if game: game._input(event)
	else: r.read_pointer(event, point)
	if r.station.firing: drags += 1

func play(r: RunSession, strategy: String = "priority", game: OrbitGame = null) -> void:
	if session_id != r.run_id:
		session_id = r.run_id
		time_to_decide = 0
		rest_until = 0
		presses = 0
		drags = 0
		lifts = 0
		switches = 0
		last_enemy = -1
	if strategy == "idle": return
	if r.state == RunSession.State.CHOOSING:
		var preference := ["gatling","railgun","tesla","plasma","amplifier","barrier","repair","booster","chain","orbit_shield"]
		if strategy == "precision": preference = ["critical","beam","tesla","barrier","repair","cooling","amplifier","booster","orbit_shield","collector"]
		for recipe: String in r.choices:
			if r.station.has_method("evolved") and StationController.CATALOG.get("evolutions").has(recipe):
				r.select(r.choices.find(recipe))
				return
		for id: String in preference:
			var index := r.choices.find(id)
			if index >= 0:
				r.select(index)
				return
		r.select(0)
		return
	if not r.active() or r.settle > 0 or r.elapsed < time_to_decide: return
	time_to_decide = r.elapsed + 0.10
	if r.station.holding and r.elapsed >= lift_at:
		touch(r, r.station.contact, false, game)
		rest_until = r.elapsed + 0.18
		return
	if r.elapsed < rest_until: return
	var target: OrbitEnemy
	var best := -INF
	for e: OrbitEnemy in r.director.enemies:
		if e.health <= 0: continue
		var urgency := (500-e.radius)*0.015 + (3 if e.warning>0 else 0) + (2 if e.weak_left>0 else 0) + (1 if e.spec==WaveDirector.SNIPER else 0)
		if e.spec in [WaveDirector.BOMBER,WaveDirector.SUPPORT,WaveDirector.SUMMONER]: urgency += 1.5
		if e.id == last_enemy: urgency += 1.2
		if e.spec.boss and e.guarded(): urgency -= 10
		if urgency > best:
			best = urgency
			target = e
	if target == null:
		if r.station.holding: touch(r, r.station.contact, false, game)
		return
	if last_enemy >= 0 and last_enemy != target.id: switches += 1
	last_enemy = target.id
	var point := target.pos
	for bolt: EnergyBolt in r.field.hostile:
		if bolt.pos.length() < 216 and r.station.point_defense <= 0:
			point = bolt.pos
			break
	if r.station.holding:
		drag(r, point, game)
	else:
		touch(r, point, true, game)
		lift_at = r.elapsed + 1.6 + (presses % 4) * 0.24
