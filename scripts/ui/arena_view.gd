class_name ArenaView
extends Node2D

const FLEET_ATLAS: Texture2D = preload("res://assets/art/enemy_fleet.svg")

const COVER_GRID: Texture2D = preload("res://assets/art/cover_grid.png")
const BOLTS: Texture2D = preload("res://assets/art/projectiles.png")
const STAMP := Vector2(234,90)
const STAMP_RECT := Rect2(-123,-30,156,60)
const WORLDS: Texture2D = preload("res://assets/art/combat_worlds.webp")
const FLEET_EXTENT := [46.0,36.0,56.0,90.0,48.0,46.0,43.0,91.0,37.0,26.0,38.0,49.0,46.0,41.0]
const RECIPES := {"pulse":"tri_pulse","gatling":"vulcan_storm","railgun":"hyper_rail","missiles":"hellstorm","tesla":"thunder_vortex","plasma":"cluster_nova","frost":"absolute_zero","scatter":"shrapnel_storm","beam":"solar_lance","drone_gun":"armada"}
var fleet := AtlasQuads.new()
var wrecks: Array[Dictionary] = []
var board_motif := -1
var art_direction := 0
var damage_numbers := false
var reduced_motion := false
var numbers: Array[Dictionary] = []
var arcs: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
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
	board.texture = COVER_GRID if on else WORLDS
	board_motif = -1
	board.region_enabled = not on
	board.scale = Vector2.ONE if on else Vector2(2,2)
	wrecks.clear()
	fx.clear()
	arcs.clear()
	bursts.clear()
	numbers.clear()
	offset = Vector2.ZERO
	shake = 0
	queue_redraw()

func _process(dt: float) -> void:
	if cover and (not detail or quality=="low"):
		cover_elapsed += dt
		if cover_elapsed < 0.067: return
		dt = cover_elapsed
		cover_elapsed = 0
	if not cover and run != null and not run.active() and fx.active.is_empty() and not fx.has_theme_effect() and bursts.is_empty() and wrecks.is_empty() and arcs.is_empty() and numbers.is_empty(): return
	if not reduced_motion: clock = fmod(clock+minf(0.07,dt),3600)
	if not cover and run!=null and run.director!=null:
		var actors := run.director.enemies.size()
		fx.load_fraction = 0.34 if actors>=24 else (0.65 if actors>=14 else 1.0)
	fx.step(dt)
	for list: Array in [arcs,bursts,numbers,wrecks]:
		for i: int in range(list.size()-1,-1,-1):
			list[i].left -= dt
			if list[i].left<=0: list.remove_at(i)
	link_left -= dt
	shake = maxf(0,shake-dt*38)
	offset = Vector2(sin(clock*126),cos(clock*111))*shake if shake_enabled else Vector2.ZERO
	queue_redraw()

func feedback(key: StringName, at: Vector2, amount: int) -> void:
	if theme_row >= 0 and PremiumArt.EVENTS.has(key): fx.theme_event(theme_row,key,at,quality,detail)
	if key in [&"hit",&"critical_hit"] and damage_numbers and numbers.size()<9:
		numbers.append({"pos":at,"amount":amount,"left":0.42,"critical":key==&"critical_hit"})
	match key:
		&"armor_break",&"weak_contact",&"reactor":
			fx.burst(at,Ink.GOLD,7,54,detail)
			if detail and key==&"armor_break": shake=maxf(shake,2.3)
		&"split_warning":
			if bursts.size()<10: bursts.append({"pos":at,"radius":36.0,"left":0.65,"emp":true})
		&"blast",&"emp_wave":
			if bursts.size()<10: bursts.append({"pos":at,"radius":float(amount),"left":0.28,"emp":key==&"emp_wave"})
			fx.burst(at,Ink.VIOLET if key==&"blast" else Ink.AQUA,5,float(amount),detail)
		&"ordnance_hit":
			if amount==2 and bursts.size()<10:
				bursts.append({"pos":at,"radius":28.0,"left":0.21,"emp":false,"rail":true})
			var tint: Color = OrdnanceArt.COLORS[clampi(amount,0,9)]
			fx.burst(at,tint,2 if amount in [1,8] else 4,19 if amount in [1,8] else 34,detail)
		&"melee_strike": fx.burst(at*0.7,Ink.RED,5,45,detail)
		&"support",&"summon": fx.burst(at,Ink.TEAL,5,38,detail)
		&"fire": fx.burst(at,OrdnanceArt.COLORS[clampi(amount,0,9)],1,15,detail)
		&"critical_hit",&"shield_contact": fx.burst(at,Ink.GOLD,5,48,detail)
		&"destroy":
			var boss := amount==WaveDirector.BOSS.kind or amount==WaveDirector.ARCHITECT.kind
			if wrecks.size()>=8: wrecks.pop_front()
			var duration := 0.56 if boss else 0.29
			wrecks.append({"pos":at,"kind":amount,"boss":boss,"life":duration,"left":duration})
			if boss and detail: shake=maxf(shake,3.8)
		&"reaction": fx.burst(at,Ink.VIOLET,3,32,detail)
		&"hurt":
			shake = 5 if detail else 0
			fx.burst(at,Ink.RED,5,80,detail)
		&"blade_hit": fx.burst(at,Ink.AQUA,3,clampf(amount,42,220),detail)
		&"victory",&"level_clear": fx.burst(at,Ink.GOLD,14,155,detail)

func draw_link(a: Vector2,b: Vector2) -> void:
	if arcs.size()>=10: arcs.pop_front()
	var source := run.field.link_ink if run!=null and run.field!=null else &"tesla"
	var electric := source in [&"tesla",&"chain",&"vortex"]
	var vortex := source==&"vortex" or (electric and run!=null and run.station!=null and run.station.evolved("thunder_vortex"))
	var step := (b-a)/6.0
	var side := step.orthogonal().normalized()
	var points := PackedVector2Array([a])
	for i: int in range(1,6):
		var shift := sin(i*12.6+i*i*2.1+a.x)*minf(17,step.length()*0.60) if electric else 0.0
		points.append(a+step*i+side*shift)
	points.append(b)
	var color := Ink.VIOLET if electric else Ink.TEAL
	if vortex: color=Color("#79edff")
	elif source==&"rail": color=OrdnanceArt.COLORS[2]
	elif source==&"lance": color=Ink.GOLD
	arcs.append({"points":points,"left":0.16,"color":color,"vortex":vortex,"electric":electric})
	link_start = a
	link_end = b
	link_left = 0.16

func _world(world: Dictionary, center: Vector2, radius: float) -> void:
	var tint := Color(str(world.color))
	var motif := int(world.motif)
	if not cover:
		if board_motif!=motif:
			board_motif=motif
			board.region_rect=Rect2((motif%5)*500,floori(motif/5.0)*560,500,560)
		return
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
	var kick := 0.0 if cover or run==null or run.station==null or not detail else (run.station.muzzle_left/0.085)*(14.0 if run.station.last_source=="railgun" else 9.5)
	var evolution_slot:=-1
	if not cover and run!=null and run.station!=null:
		var source:=run.station.last_source
		if run.station.evolved(RECIPES.get(source,"")):
			evolution_slot=ArsenalSpec.WEAPON_ORDER.find(source)
	OrdnanceArt.hardware(self,at,angle,s,kick,art_direction,Vector2.ZERO if cover else offset,evolution_slot)
	CollectionArt.core(self,at,29*s,look.core,clock if detail else 0.0,false)
	if not cover and run.station.firing and run.station.muzzle_left>0:
		var slot := ArsenalSpec.WEAPON_ORDER.find(run.station.last_source)
		var dir := Vector2.from_angle(angle)
		if slot>=0 and run.station.last_source!="drone_gun":
			var base := at+run.station.muzzle_origin-dir*kick*s
			OrdnanceArt.muzzle(self,base,dir,slot,clampf(run.station.muzzle_left/0.085,0,1),run.station.evolved(RECIPES[run.station.last_source]),offset)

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
		if station.fan_left>0:
			var muzzle := LoadoutStats.mount("scatter",station.aim,station.phase,0)
			for side: int in [-1,1]:
				var edge:=station.fan_direction.rotated(side*station.fan_half_angle)
				draw_line(muzzle+edge*16,muzzle+edge*134,Color(OrdnanceArt.COLORS[7],0.48),2.0,true)
		if station.weapons.has("beam") and station.beam_end!=Vector2.ZERO:
			var end := station.beam_end
			var solar := station.evolved("solar_lance")
			var tint := Color("#ffba5c") if solar else Color("#75deff")
			var start := station.beam_origin
			var focus := clampf(station.beam_focus/0.68,0,1) if solar else 0.0
			var side := (end-start).orthogonal().normalized()
			draw_line(start,end,Color(tint,0.46),17 if solar else 12)
			draw_line(start,end,tint,9 if solar else 6)
			draw_line(start,end,Ink.PAPER,3.4)
			if solar:
				for signum: int in [-1,1]:
					draw_line(start+side*signum*11,end+side*signum*(3.0-2.0*focus),Ink.GOLD,2.8)
			if station.beam_target:
				OrdnanceArt.impact(self,end,47+12*focus,6,fmod(clock*7,1.0))
	_patches(station)
	_turret(Vector2.ZERO,station.barrel,1.0)
	for weapon: String in station.weapons:
		if weapon == "drone_gun": continue
		var firing_cycle := int(station.volleys.get(weapon,0))
		var at := LoadoutStats.mount(weapon,station.aim,station.phase,firing_cycle)
		var tangent := station.aim.orthogonal()
		var tone: Color = OrdnanceArt.COLORS[ArsenalSpec.WEAPON_ORDER.find(weapon)]
		match weapon:
			"tesla":
				draw_arc(Vector2.ZERO,88,station.phase*1.7-0.84,station.phase*1.7,18,Color(tone,0.55),3,true)
				draw_circle(at,12,tone)
				draw_arc(at,17,clock*4,clock*4+4.8,14,Ink.PAPER,2,true)
			"missiles":
				for side: int in [-1,1]:
					var tube := station.aim*20+tangent*49*side
					draw_line(tube-station.aim*27,tube,Ink.LINE,17,true)
					draw_line(tube-station.aim*15,tube,tone,6,true)
			"railgun":
				for side: int in [-1,1]:
					draw_line(at-station.aim*41+tangent*8*side,at+tangent*8*side,tone,4,true)
				if station.firing and float(station.clocks.get(weapon,0)) < 0.34: draw_circle(at,8,Ink.PAPER)
			"gatling":
				for i: int in 3:
					var tube := at+tangent*(i-1)*6
					draw_line(tube-station.aim*19,tube,tone if i==firing_cycle%3 else Ink.LINE,4,true)
			"frost","plasma","scatter","beam":
				draw_line(at-station.aim*19,at,tone,8,true)
	if station.weapons.has("missiles"):
		for shot: EnergyBolt in run.field.shots:
			if shot.behavior == "seek" and shot.target and shot.target.health > 0 and shot.target.id == shot.target_serial:
				draw_arc(shot.target.pos,shot.target.spec.hit_radius+10,-0.65,0.65,9,Ink.GOLD,2,true)
				break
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
		OrdnanceArt.drone(self,drone,station.aim,clock,offset,station.evolved("armada"))
	fleet.begin(run.director.enemies.size()+wrecks.size()*2)
	for e: OrbitEnemy in run.director.enemies:
		if e.health>0: _enemy_body(e)
	for wreck: Dictionary in wrecks: _wreck(wreck)
	fleet.paint(self,FLEET_ATLAS)
	for e: OrbitEnemy in run.director.enemies:
		if e.health<=0: continue
		_enemy(e,station.target==e,station.firing)
	var f := Engine.get_physics_interpolation_fraction()
	for b: EnergyBolt in run.field.hostile:
		if b.behavior=="shell": draw_arc(b.mark,b.radius,0,TAU,24,Color(Ink.RED,0.65),2,true)
		_bolt(b.previous.lerp(b.pos,f),b.velocity.angle(),b.kind,false,false,false)
	for b: EnergyBolt in run.field.shots:
		var pos := b.previous.lerp(b.pos,f)
		if trail_row>=0 or look.trail!="trail_line":
			draw_set_transform(pos+offset,b.velocity.angle())
			if trail_row>=0: PremiumArt.trail(self,trail_row,68,quality if detail else "low",BOLTS)
			elif detail: _stamp(53,Color(MetaCatalog.RULES.cosmetics[look.trail].color))
			_reset_transform()
		OrdnanceArt.round_at(self,b,pos,art_direction,detail and quality!="low",clock,offset,station.evolved(RECIPES.get(b.weapon,"")))
	for arc: Dictionary in arcs:
		var points: PackedVector2Array = arc.points
		var strength := clampf(float(arc.left)*9,0,1)
		var color: Color = arc.color
		draw_polyline(points,Color(color,strength),8 if arc.vortex else (6 if arc.electric else 4))
		draw_polyline(points,Color(Ink.PAPER,strength),2)
		if arc.vortex:
			draw_line(points[2],points[3]+(points[4]-points[3]).orthogonal().normalized()*14,color,2.8)
	fx.paint(self)
	for burst: Dictionary in bursts:
		var rail: bool = burst.get("rail",false)
		var color: Color = OrdnanceArt.COLORS[2] if rail else (Ink.AQUA if burst.emp else OrdnanceArt.COLORS[5])
		var radius: float = burst.radius*(1.0-float(burst.left)*2.3) if rail else burst.radius
		draw_arc(burst.pos,radius,0,TAU,20 if rail else 32,Color(color,minf(0.8,burst.left*3)),2,true)
		if not burst.emp:
			var age := clampf(1.0-float(burst.left)/(0.21 if rail else 0.28),0,1)
			OrdnanceArt.impact(self,burst.pos,float(burst.radius)*(1.75 if rail else 1.65),5 if rail else 2,age,1-age*0.48)
	for wreck: Dictionary in wrecks:
		var age := 1.0-float(wreck.left)/float(wreck.life)
		OrdnanceArt.impact(self,wreck.pos,224 if wreck.boss else 79,4 if wreck.boss else 3,age,1-age*0.6)
	for number: Dictionary in numbers:
		var point: Vector2 = number.pos
		if detail: point.y -= (0.42-float(number.left))*40
		draw_string(Ink.MONO,point+Vector2(10,-10),str(number.amount),HORIZONTAL_ALIGNMENT_LEFT,-1,23,Ink.GOLD if number.critical else Ink.PAPER)

func _patches(station: StationController) -> void:
	for patch: CombatSystems.Area in station.systems.areas:
		var tint := Ink.VIOLET if patch.kind=="gravity" else (Ink.GOLD if patch.kind=="mine" else Ink.AQUA)
		draw_arc(patch.pos,patch.radius,0,TAU,30,Color(tint,0.58),2,true)
		if patch.kind=="mine":
			Ink.diamond(self,patch.pos,Vector2(12,12),tint)
		elif detail: draw_arc(patch.pos,patch.radius*0.65,clock*2,clock*2+3.6,17,tint,2,true)
	if station.systems.squad_left>0:
		for i: int in 2:
			var pos:=Vector2.from_angle(station.phase*2+i*PI)*128
			OrdnanceArt.drone(self,pos,station.aim,clock,offset,station.evolved("armada"))

func _enemy(e: OrbitEnemy, selected: bool, manual: bool) -> void:
	var tint := Ink.GOLD if e.elite else Ink.energy_color(e.pattern_kind)
	var radius := e.spec.hit_radius+17.0
	if e.weak_left>0 and (e.spec==WaveDirector.PRISM or e.spec.boss):
		var port := e.pos-e.pos.normalized()*(e.spec.hit_radius+3)
		Ink.diamond(self,port,Vector2(8,12),Ink.GOLD)
	if e.flash>0.065:
		OrdnanceArt.impact(self,e.pos,float(FLEET_EXTENT[e.spec.kind])*0.92,6,1.0-e.flash/0.12,e.flash*6.0)
	if e.armor>0: draw_arc(e.pos,radius+3,e.angle-1.5,e.angle+1.5,16,Ink.GOLD,4,true)
	if e.fracture>0: draw_line(e.pos+Vector2(-12,-13),e.pos+Vector2(9,10),Ink.GOLD,3)
	if e.marked>0: Ink.diamond(self,e.pos+Vector2(0,-radius-8),Vector2(5,7),Ink.GOLD)
	if e.state==OrbitEnemy.State.STUNNED or e.slow_left>0:
		for i: int in 3:
			var arm := Vector2.from_angle(i*PI/3)*8
			draw_line(e.pos+Vector2(radius,0)-arm,e.pos+Vector2(radius,0)+arm,Ink.AQUA,2)
	if e.adaptation>0: draw_dashed_line(e.pos-Vector2(16,radius),e.pos+Vector2(16,-radius),Ink.VIOLET,3,5)
	if e.splitter:
		draw_arc(e.pos,radius+5,0,TAU,14,Ink.GOLD,2)
		Ink.diamond(self,e.pos+Vector2(-radius,0),Vector2(4,5),Ink.GOLD)
		Ink.diamond(self,e.pos+Vector2(radius,0),Vector2(4,5),Ink.GOLD)
	if e.split_warning>0:
		for side: int in [-1,1]:
			var tip := e.pos+Vector2(side*33,-25)
			draw_line(e.pos+Vector2(0,-14),tip,Ink.GOLD,3)
			draw_circle(tip,4,Ink.GOLD)
	if e.command_aura: draw_arc(e.pos,109,0,TAU,26,Color(Ink.GOLD,0.5),2)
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
	if e.miniature: radius *= 0.65
	if e.elite or e.weak_left>0 or e.slow_left>0: draw_arc(e.pos,radius,0,TAU,30,Ink.AQUA if e.slow_left>0 else tint,2,true)
	if e.buff>0: draw_arc(e.pos,radius+3,0,TAU,14,Ink.TEAL,2)
	if e.health < e.max_health:
		var p := e.pos-Vector2(23,-radius-4)
		draw_line(p,p+Vector2(46,0),Ink.LINE,4)
		draw_line(p,p+Vector2(46*e.health/e.max_health,0),tint,4)

func _reset_transform() -> void:
	draw_set_transform(Vector2.ZERO if cover else offset)

func _enemy_body(e: OrbitEnemy) -> void:
	var forward := (-e.pos).normalized()
	var body := e.pos
	if detail:
		if e.state==OrbitEnemy.State.ATTACK and e.swing_melee:
			body += forward*sin(PI*clampf(e.attack_left/0.23,0,1))*28
		if e.flash>0: body -= forward*clampf(e.flash/0.12,0,1)*4.5
	var scale_factor := 1.22 if e.elite else (0.65 if e.miniature else 1.0)
	_ship(body,forward.angle(),e.spec.kind,scale_factor,e.flash)

func _fleet_cell(kind: int) -> Rect2:
	return Rect2((kind%7)/7.0,floori(kind/7.0)*0.5+0.125,1.0/7.0,0.25)

func _ship(point: Vector2, angle: float, kind: int, size_factor: float, flash: float) -> void:
	var axis:=Vector2.from_angle(angle)*float(FLEET_EXTENT[kind])*size_factor
	fleet.add(point,axis,axis.orthogonal(),_fleet_cell(kind),Color.WHITE)

func _wreck(wreck: Dictionary) -> void:
	var age:=1.0-float(wreck.left)/float(wreck.life)
	var pos: Vector2=wreck.pos
	var axis:=(-pos).normalized()*float(FLEET_EXTENT[wreck.kind])
	var side:=axis.orthogonal()
	var cell:=_fleet_cell(wreck.kind)
	cell.size.y*=0.5
	for half: int in [-1,1]:
		var part:=cell
		if half>0: part.position.y+=part.size.y
		var spread:=age*(0.65 if detail else 0.06)
		var tilt:=half*spread*0.32
		fleet.add(pos+side*half*(0.5+spread),axis.rotated(tilt),side.rotated(tilt)*0.5,part,Color(1,1,1,1-age))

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
