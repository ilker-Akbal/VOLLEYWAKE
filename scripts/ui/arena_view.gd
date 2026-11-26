class_name ArenaView
extends Node2D

const FLEET_ATLAS: Texture2D = preload("res://assets/art/enemy_fleet.svg")

const PLAY_GRID: Texture2D = preload("res://assets/art/arena_grid.png")
const COVER_GRID: Texture2D = preload("res://assets/art/cover_grid.png")
const BOLTS: Texture2D = preload("res://assets/art/projectiles.png")
const STAMP := Vector2(234,90)
const STAMP_RECT := Rect2(-123,-30,156,60)
var run: RunSession
var quality := "standard"
var cover := true
var detail := true
var shake_enabled := true
var cover_world := 0
var home_shield := false
var board := Sprite2D.new()
var fx := ArenaFX.new()
var clock := 0.0
var cover_elapsed := 0.0
var offset := Vector2.ZERO
var shake := 0.0
var link_left := 0.0
var link_start := Vector2.ZERO
var link_end := Vector2.ZERO
var theme_row := -1
var trail_row := -1
var look: Dictionary = MetaCatalog.DEFAULTS.duplicate():
	set(value):
		look = value
		theme_row = MetaCatalog.theme(value.get("core","core_cyan"))
		trail_row = MetaCatalog.trail_theme(value)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	board.show_behind_parent = true
	add_child(board)
	set_cover(true)

func set_cover(on: bool) -> void:
	cover = on
	board.texture = COVER_GRID if on else PLAY_GRID
	fx.clear()
	offset = Vector2.ZERO
	shake = 0
	queue_redraw()

func _process(dt: float) -> void:
	if cover and (not detail or quality=="low"):
		cover_elapsed += dt
		if cover_elapsed < 0.067: return
		dt = cover_elapsed
		cover_elapsed = 0
	if not cover and run != null and not run.active() and fx.active.is_empty() and not fx.has_theme_effect(): return
	clock = fmod(clock+minf(0.07,dt),3600)
	fx.step(dt)
	link_left -= dt
	shake = maxf(0,shake-dt*38)
	offset = Vector2(sin(clock*126),cos(clock*111))*shake if shake_enabled else Vector2.ZERO
	queue_redraw()

func feedback(key: StringName, at: Vector2, amount: int) -> void:
	if theme_row >= 0 and PremiumArt.EVENTS.has(key): fx.theme_event(theme_row,key,at,quality,detail)
	match key:
		&"melee_strike": fx.burst(at*0.7,Ink.RED,5,45,detail)
		&"support",&"summon": fx.burst(at,Ink.TEAL,5,38,detail)
		&"fire": fx.burst(at,Ink.TEAL,1,10,detail)
		&"critical_hit",&"shield_contact": fx.burst(at,Ink.GOLD,5,48,detail)
		&"destroy",&"reaction": fx.burst(at,Ink.VIOLET,7,54,detail)
		&"hurt":
			shake = 5 if detail else 0
			fx.burst(at,Ink.RED,5,80,detail)
		&"blast",&"blade_hit": fx.burst(at,Ink.AQUA,3,clampf(amount,42,220),detail)
		&"victory",&"level_clear": fx.burst(at,Ink.GOLD,14,155,detail)

func draw_link(a: Vector2,b: Vector2) -> void:
	link_start = a
	link_end = b
	link_left = 0.16

func _world(world: Dictionary, center: Vector2, radius: float) -> void:
	var tint := Color(str(world.color))
	var motif := int(world.motif)
	var sides := 3 + motif % 6
	var count := 1 if quality=="low" or not detail else (3 if quality=="high" else 2)
	draw_rect(Rect2(center-Vector2(476,532),Vector2(952,1064)),Color(tint,0.035+0.003*motif))
	for ring: int in range(count):
		var points := PackedVector2Array()
		for i: int in range(sides+1):
			var a := TAU*i/sides + motif*0.37 + (clock*0.022 if detail else 0.0)*(1 if motif%2 else -1)
			points.append(center+Vector2.from_angle(a)*(radius-ring*37))
		draw_polyline(points,Color(tint,0.15-0.025*ring),2,true)
	for i: int in range(8+motif):
		var t := TAU*i/(8+motif)+motif*0.44
		var p := center+Vector2.from_angle(t)*(radius-6)
		match motif%4:
			0: draw_line(p,p+Vector2.from_angle(t)*15,Color(tint,0.38),3)
			1: draw_arc(p,12,t,t+2.2,8,Color(tint,0.35),3)
			2: Ink.diamond(self,p,Vector2(4,9),Color(tint,0.32))
			3: draw_line(p,p+Vector2.from_angle(t+0.8)*25,Color(tint,0.34),2)

func _turret(at: Vector2, angle: float, s: float) -> void:
	Ink.glow(self,at,102*s,Color(Ink.TEAL,0.21))
	for i: int in range(4):
		var start := i*TAU/4 + clock*0.17
		draw_arc(at,63*s,start,start+1.06,20,Ink.LINE,3*s,true)
	var tip := at+Vector2.from_angle(angle)*91*s
	draw_line(at,tip,Ink.SKY,17*s,true)
	draw_line(at,tip,Ink.TEAL,6*s,true)
	CollectionArt.core(self,at,51*s,look.core,clock if detail else 0.0,false)

func _draw() -> void:
	_reset_transform()
	if cover or run == null or run.station == null:
		var center := Vector2(0,-173)
		var world: Dictionary = Career.RULES.worlds[cover_world]
		_world(world,center,233)
		_turret(center,-0.62+sin(clock*0.65)*0.24,2.1)
		if home_shield:
			var angle := clock*0.62
			CollectionArt.shield(self,center,172,angle,0.31,look.shield,MetaCatalog.EQUIPMENT[look.equipment].silhouette,Ink.TEAL)
		return
	var world: Dictionary = run.course.world if run.mode.family == &"campaign" else Career.RULES.worlds[(run.sector-1)%Career.RULES.worlds.size()]
	_world(world,Vector2.ZERO,438)
	var station := run.station
	if station.firing:
		var tip := station.aim * clampf(station.contact.length(), 142.0, 447.0)
		draw_line(station.aim * 94, tip, Color(Ink.TEAL, 0.4), 2.0, true)
		draw_arc(tip, 13, 0, TAU, 16, Ink.TEAL, 2, true)
		draw_line(tip-station.aim*7, tip+station.aim*7, Ink.PAPER, 2)
		if station.weapons.has("beam"):
			var end := station.aim * (56 + float(StationController.CATALOG.weapons.beam.range))
			if station.target and station.target.health > 0 and station.target.radius <= end.length() and absf(station.aim.angle_to(station.target.pos)) <= StationController.ASSIST_PULL:
				end = station.target.pos
			draw_line(station.aim * 58, end, Color(Ink.AQUA, 0.45), 7, true)
			draw_line(station.aim * 58, end, Ink.PAPER, 2, true)
	_turret(Vector2.ZERO,station.barrel,1.0)
	if station.segments()>0 and station.shield_wait<=0:
		for i: int in range(station.segments()):
			var a := station.phase+TAU*i/station.segments()
			draw_arc(Vector2.ZERO,148,a-station.half_arc(),a+station.half_arc(),20,Ink.TEAL,6,true)
			CollectionArt.shield(self,Vector2.ZERO,148,a,station.half_arc(),look.shield,run.equipment.silhouette,Ink.TEAL)
			if theme_row>=0: PremiumArt.guard(self,Vector2.ZERO,148,a,station.half_arc(),theme_row,clock,quality)
	if station.stacks("barrier") and station.barrier_wait<=0: draw_arc(Vector2.ZERO,76,0,TAU,48,Color(Ink.VIOLET,0.7),3,true)
	if station.stacks("blades"):
		for i: int in 3:
			var blade := Vector2.from_angle(station.phase*2+i*TAU/3)*210
			Ink.diamond(self,blade,Vector2(6,17),Ink.GOLD)
	if station.stacks("drone") or station.weapons.has("drone_gun"):
		var drone := Vector2.from_angle(-station.phase*1.3)*115
		Ink.diamond(self,drone,Vector2(13,18),Ink.TEAL)
	for e: OrbitEnemy in run.director.enemies:
		if e.health<=0: continue
		_enemy(e,station.target==e,station.firing)
	var f := Engine.get_physics_interpolation_fraction()
	for b: EnergyBolt in run.field.hostile:
		if b.behavior=="shell": draw_arc(b.mark,b.radius,0,TAU,24,Color(Ink.RED,0.65),2,true)
		_bolt(b.previous.lerp(b.pos,f),b.velocity.angle(),b.kind,false,false,false)
	for b: EnergyBolt in run.field.shots: _bolt(b.previous.lerp(b.pos,f),b.velocity.angle(),b.kind,true,b.weapon in ["railgun","missiles"],b.weapon=="gatling")
	if link_left>0:
		draw_line(link_start,link_end,Color(Ink.VIOLET,minf(1,link_left*8)),5,true)
		draw_line(link_start,link_end,Ink.PAPER,1.5,true)
	fx.paint(self)

func _enemy(e: OrbitEnemy, selected: bool, manual: bool) -> void:
	var tint := Ink.GOLD if e.elite else Ink.energy_color(e.pattern_kind)
	var radius := e.spec.hit_radius+17.0
	if e.guarded():
		draw_dashed_line(e.pos,e.guard.pos,Color(Ink.VIOLET,0.72),3,13,true,true)
	if e.warning>0:
		var origin := e.pos.rotated(e.port)
		if e.spec == WaveDirector.ARTILLERY or (e.spec == WaveDirector.ARCHITECT and e.phase == 2 and not e.swing_melee):
			draw_arc(e.ground_mark,78,0,TAU,24,Color(Ink.RED,0.62),3,true)
		elif e.swing_melee:
			draw_arc(Vector2.ZERO,71,e.angle-0.23,e.angle+0.23,10,Ink.RED,5,true)
		else:
			draw_dashed_line(origin,origin.normalized()*73,Color(Ink.RED,0.65),3,11,true,true)
		draw_arc(e.pos,radius+7,-PI/2,-PI/2+TAU*(1-e.warning/e.warning_length),32,Ink.RED,4,true)
	if selected:
		for i: int in 4:
			var a := PI/4+i*PI/2
			draw_arc(e.pos,radius+12,a,a+0.39,7,Ink.GOLD if manual else Ink.TEAL,3,true)
	if e.elite or e.weak_left>0 or e.slow_left>0: draw_arc(e.pos,radius,0,TAU,30,Ink.AQUA if e.slow_left>0 else tint,2,true)
	var body := e.pos
	if e.state==OrbitEnemy.State.ATTACK and e.swing_melee:
		body -= e.pos.normalized()*sin(PI*clampf(e.attack_left/0.23,0,1))*28
	if e.buff>0: draw_arc(e.pos,radius+3,0,TAU,14,Ink.TEAL,2)
	_ship(body,(-e.pos).angle(),e.spec.kind,1.22 if e.elite else 1.0,e.flash)
	if e.health < e.max_health:
		var p := e.pos-Vector2(23,-radius-4)
		draw_line(p,p+Vector2(46,0),Ink.LINE,4)
		draw_line(p,p+Vector2(46*e.health/e.max_health,0),tint,4)

func _reset_transform() -> void:
	draw_set_transform(Vector2.ZERO if cover else offset)

func _ship(point: Vector2, angle: float, kind: int, size_factor: float, flash: float) -> void:
	var origin := point + (Vector2.ZERO if cover else offset)
	draw_set_transform(origin, angle, Vector2.ONE * size_factor)
	var extent: float = [42.0,32.0,53.0,87.0,44.0,42.0,39.0,88.0,33.0,22.0,34.0,45.0,42.0,37.0][kind]
	if flash > 0.0:
		Ink.glow(self, Vector2.ZERO, extent * 1.4, Color(Ink.PAPER, flash * 6.0))
	var tint := Color(1.0 + flash * 4.0, 1.0 + flash * 5.0, 1.0 + flash * 5.0)
	var cell := Rect2((kind%7)*96, floori(kind/7.0)*192+48, 96, 96)
	draw_texture_rect_region(FLEET_ATLAS, Rect2(-Vector2.ONE*extent,Vector2.ONE*extent*2),cell,tint)
	_reset_transform()

func _stamp(slot: int, tint: Color = Color.WHITE) -> void:
	var origin := Vector2(slot % 8, floori(slot/8.0)) * STAMP
	draw_texture_rect_region(BOLTS, STAMP_RECT, Rect2(origin,STAMP), tint)

func _bolt(point: Vector2, angle: float, energy: int, friendly: bool, fused: bool, shard: bool) -> void:
	draw_set_transform(point + (Vector2.ZERO if cover else offset), angle, Vector2.ONE * (0.7 if shard else 1.0))
	var group := 2 if fused else int(friendly)
	var rich := detail and quality != "low"
	if friendly and trail_row >= 0:
		PremiumArt.trail(self,trail_row,105.0 if fused else 67.0,quality if detail else "low",BOLTS)
	elif friendly and look.trail != "trail_line" and rich:
		var trail := 0
		if look.trail == "trail_dots": trail = 1
		elif look.trail == "trail_ribbon": trail = 2 + floori(clock * 4 / TAU * 8) % 8
		var accent := Ink.GOLD if fused else Ink.RETURN_COLORS[energy]
		var tint := Color(MetaCatalog.RULES.cosmetics[look.trail].color).lerp(accent,0.45)
		_stamp(52 + 10*int(fused) + trail,tint)
	var slot := group*4 + energy
	if energy == 3 and not fused and rich:
		var phase := floori(clock * 14 / TAU * 8) % 8
		if phase: slot = 12 + group*7 + phase-1
	_stamp(slot if rich else slot+26)
	_reset_transform()
