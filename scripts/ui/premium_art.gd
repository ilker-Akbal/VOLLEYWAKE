class_name PremiumArt
extends RefCounted

const SHEET: Texture2D = preload("res://assets/art/premium_themes.png")
const CELL := Vector2(128,128)
const EVENTS := {&"fire":2,&"shield_contact":2,&"critical_hit":3,&"destroy":4,&"reaction":4,&"victory":5,&"level_clear":5}
const SOUND_ASSETS := {&"fire":"perfect_return",&"shield_contact":"perfect_catch",&"critical_hit":"perfect_return",&"destroy":"reaction",&"reaction":"reaction",&"victory":"victory",&"level_clear":"victory"}

static func stamp(c: CanvasItem, row: int, tile: int, center: Vector2, extent: Vector2, opacity: float = 1.0, tint: Color = Color.WHITE) -> void:
	c.draw_texture_rect_region(SHEET,Rect2(center-extent*0.5,extent),Rect2(Vector2(tile,row)*CELL,CELL),Color(tint,opacity))

static func guard(c: CanvasItem, center: Vector2, radius: float, angle: float, half: float, row: int, time: float, quality: String) -> void:
	var count := 3 if quality == "high" else (1 if quality == "low" else 2)
	for i: int in range(count):
		var lane := ((i+0.5)/count*2.0-1.0)*0.68
		var phase := time*(0.85+(row%4)*0.25)+(i+row)*1.7
		var a := angle+half*(lane+sin(phase)*0.07)
		c.draw_set_transform(center+Vector2.from_angle(a)*(radius-8.0),a+PI/2)
		stamp(c,row,6,Vector2.ZERO,Vector2(34,30),0.70+0.16*cos(phase))
	c.draw_set_transform(Vector2.ZERO)

static func trail(c: CanvasItem, row: int, length_px: float, quality: String, projectile_atlas: Texture2D = null) -> void:
	var length := length_px * (0.58 if quality == "low" else 1.0)
	var extent := Vector2(length,32 if quality == "low" else 52)
	var center := Vector2(-length*0.52,0)
	if projectile_atlas == null:
		stamp(c,row,1,center,extent,0.83)
	else:
		c.draw_texture_rect_region(projectile_atlas,Rect2(center-extent*0.5,extent),Rect2(row*128,810,128,128),Color(1,1,1,0.83))

