class_name OrdnanceArt
extends RefCounted

const SHOTS: Texture2D = preload("res://assets/art/ordnance.svg")
const HARDWARE: Texture2D = preload("res://assets/art/station_hardware.svg")
const COLORS := [Color("#57f6d8"),Color("#ffcf73"),Color("#aabaff"),Color("#ffaf66"),Color("#c79fff"),Color("#ff75bb"),Color("#90e2ff"),Color("#ffdf8c"),Color("#ffecad"),Color("#8ff1ae")]
const IMPACTS: Texture2D = preload("res://assets/art/combat_impacts.png")
const WIDTHS := [118,112,191,108,86,114,99,76,145,87]
const HEIGHTS := [44,28,34,48,32,65,48,33,32,37]

static func round_at(canvas: Node2D, b: EnergyBolt, point: Vector2, style: int, rich: bool, clock: float, offset: Vector2, evolved: bool = false) -> void:
	var slot := ArsenalSpec.WEAPON_ORDER.find(b.weapon)
	if slot<0: return
	if rich and b.behavior=="seek" and b.trail.size()>1:
		canvas.draw_polyline(b.trail,Color(COLORS[slot],0.55),5.0,true)
	canvas.draw_set_transform(point+offset,b.velocity.angle())
	var width: float = WIDTHS[slot]
	var height: float = HEIGHTS[slot]
	canvas.draw_texture_rect_region(SHOTS,Rect2(-width*0.84,-height*0.5,width,height),Rect2(slot*160,(3 if evolved or not b.evolved.is_empty() else style)*64,160,64))
	if b.behavior=="splash" and rich:
		var phase := clock*9.0
		canvas.draw_arc(Vector2(-8,0),12,phase,phase+2.5,9,COLORS[slot],2,true)
	canvas.draw_set_transform(offset)

static func hardware(canvas: Node2D, point: Vector2, angle: float, scale_factor: float, recoil: float, style: int, offset: Vector2, evolution_slot: int = -1) -> void:
	canvas.draw_texture_rect_region(HARDWARE,Rect2(point-Vector2.ONE*97*scale_factor,Vector2.ONE*194*scale_factor),Rect2(style*256,0,256,256))
	canvas.draw_set_transform(point+offset,angle,Vector2.ONE*scale_factor)
	var source:=Rect2(0,256,160,72)
	var muzzle:=Rect2(5-recoil,-18,67,36)
	if evolution_slot>=0:
		source.position=Vector2((evolution_slot%4)*160,328+floori(evolution_slot/4.0)*72)
		muzzle=Rect2(-3-recoil,-26,78,52)
	canvas.draw_texture_rect_region(HARDWARE,muzzle,source)
	canvas.draw_set_transform(offset)

static func impact(canvas: Node2D, point: Vector2, diameter: float, row: int, age: float, opacity: float = 1.0) -> void:
	var frame := clampi(int(age*8),0,7)
	canvas.draw_texture_rect_region(IMPACTS,Rect2(point-Vector2.ONE*diameter*0.5,Vector2.ONE*diameter),Rect2(frame*128,row*128,128,128),Color(1,1,1,opacity))

static func muzzle(canvas: Node2D, base: Vector2, direction: Vector2, slot: int, strength: float, evolved: bool, offset: Vector2) -> void:
	var length: float = [35,49,91,35,29,48,30,49,26,26][slot]
	var width: float = [10,9,13,12,10,18,13,19,11,9][slot]
	length *= (0.36+0.64*strength)
	var broad := width*(0.5+0.5*strength)
	canvas.draw_set_transform(base+offset,direction.angle())
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0,-broad*0.48),Vector2(9,-broad),Vector2(length*0.55,-broad*0.42),Vector2(length,0),Vector2(length*0.53,broad*0.4),Vector2(9,broad),Vector2(0,broad*0.48)]),COLORS[slot])
	canvas.draw_line(Vector2.ZERO,Vector2(length*0.83,0),Ink.PAPER,maxf(2,broad*0.44))
	if evolved or slot==1 or slot==2:
		for side: int in [-1,1]:
			var tail:=Vector2(5,side*broad*0.55)
			canvas.draw_line(tail,Vector2(length*(0.54 if evolved else 0.32),side*broad*1.7),COLORS[slot],3.0)
	canvas.draw_set_transform(offset)

static func drone(canvas: Node2D, pos: Vector2, aim: Vector2, clock: float, offset: Vector2, armada: bool = false) -> void:
	canvas.draw_set_transform(pos+offset,aim.angle())
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-19,-4),Vector2(-31-3*sin(clock*15),0),Vector2(-19,4)]),COLORS[9])
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(23,0),Vector2(1,-9),Vector2(-16,-17),Vector2(-12,-4),Vector2(-18,0),Vector2(-12,4),Vector2(-16,17),Vector2(1,9)]),Color("#96b8bb"))
	if armada:
		for side: int in [-1,1]:
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-19,side*15),Vector2(-6,side*26),Vector2(14,side*18),Vector2(1,side*14)]),COLORS[9])
	canvas.draw_line(Vector2(-9,0),Vector2(14,0),Color("#193a46"),5)
	canvas.draw_circle(Vector2(3,0),3,COLORS[9])
	canvas.draw_set_transform(offset)
