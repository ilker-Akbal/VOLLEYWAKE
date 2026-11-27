class_name OrdnanceArt
extends RefCounted

const SHOTS: Texture2D = preload("res://assets/art/ordnance.svg")
const HARDWARE: Texture2D = preload("res://assets/art/station_hardware.svg")
const COLORS := [Color("#57f6d8"),Color("#ffcf73"),Color("#aabaff"),Color("#ffaf66"),Color("#c79fff"),Color("#ff75bb"),Color("#90e2ff"),Color("#ffdf8c"),Color("#ffecad"),Color("#8ff1ae")]
const WIDTHS := [93,82,146,84,70,87,76,55,134,65]
const HEIGHTS := [32,17,29,35,24,45,36,23,26,30]

static func round_at(canvas: Node2D, b: EnergyBolt, point: Vector2, style: int, rich: bool, clock: float, offset: Vector2) -> void:
	var slot := ArsenalSpec.WEAPON_ORDER.find(b.weapon)
	if slot<0: return
	if rich and b.behavior=="seek" and b.trail.size()>1:
		for i: int in range(1,b.trail.size()):
			canvas.draw_line(b.trail[i-1],b.trail[i],Color(COLORS[slot],0.10+0.06*i),2+i,true)
	canvas.draw_set_transform(point+offset,b.velocity.angle())
	var width: float = WIDTHS[slot]
	var height: float = HEIGHTS[slot]
	canvas.draw_texture_rect_region(SHOTS,Rect2(-width*0.84,-height*0.5,width,height),Rect2(slot*160,style*64,160,64))
	if b.behavior=="splash" and rich:
		var phase := clock*9.0
		canvas.draw_arc(Vector2(-8,0),12,phase,phase+2.5,9,COLORS[slot],2,true)
	canvas.draw_set_transform(offset)

static func hardware(canvas: Node2D, point: Vector2, angle: float, scale_factor: float, recoil: float, style: int, offset: Vector2) -> void:
	canvas.draw_texture_rect_region(HARDWARE,Rect2(point-Vector2.ONE*88*scale_factor,Vector2.ONE*176*scale_factor),Rect2(style*256,0,256,256))
	canvas.draw_set_transform(point+offset,angle,Vector2.ONE*scale_factor)
	canvas.draw_texture_rect_region(HARDWARE,Rect2(5-recoil,-16,54,32),Rect2(0,256,160,72))
	canvas.draw_set_transform(offset)

static func drone(canvas: Node2D, pos: Vector2, aim: Vector2, clock: float, offset: Vector2) -> void:
	canvas.draw_set_transform(pos+offset,aim.angle())
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-19,-4),Vector2(-31-3*sin(clock*15),0),Vector2(-19,4)]),COLORS[9])
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(23,0),Vector2(1,-9),Vector2(-16,-17),Vector2(-12,-4),Vector2(-18,0),Vector2(-12,4),Vector2(-16,17),Vector2(1,9)]),Color("#96b8bb"))
	canvas.draw_line(Vector2(-9,0),Vector2(14,0),Color("#193a46"),5)
	canvas.draw_circle(Vector2(3,0),3,COLORS[9])
	canvas.draw_set_transform(offset)
