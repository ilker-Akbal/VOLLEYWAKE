extends Node2D

const SCALE := 1.5
const CELL := Vector2(156,60)
const PIVOT := Vector2(123,30)
const SIZE := Vector2i(1872,810)

func _draw() -> void:
	for slot: int in range(72):
		var cell := Vector2(slot % 8, floori(slot / 8.0))
		draw_set_transform((cell * CELL + PIVOT) * SCALE,0,Vector2.ONE*SCALE)
		if slot >= 52:
			var trail := (slot-52) % 10
			var length := 95.0 if slot >= 62 else 56.0
			if trail == 0:
				for side: float in [-1.0,1.0]:
					draw_line(Vector2(-length*1.1,side*5),Vector2(-8,side*2),Color(Color.WHITE,0.78),2,true)
			elif trail == 1:
				for i: int in range(5): draw_circle(Vector2(-length*(0.35+i*0.17),sin(i*1.8)*3),2.8-i*0.34,Color.WHITE)
			else:
				var rope := PackedVector2Array()
				for i: int in range(9): rope.append(Vector2(-length*(0.25+i*0.12),sin(i*0.7+(trail-2)*TAU/8)*4))
				draw_polyline(rope,Color.WHITE,2.6,true)
			continue
		var shape := slot % 26
		var group := floori(shape/4.0) if shape < 12 else floori((shape-12)/7.0)
		var energy := shape%4 if shape<12 else 3
		var phase := 0 if shape < 12 else 1+(shape-12)%7
		head(energy, group>0, group==2, slot<26, phase*TAU/8/14)

func head(energy: int, friendly: bool, fused: bool, rich: bool, clock: float) -> void:
	var heavy := energy == AmmoInventory.Energy.HEAVY
	var accent := Ink.energy_color(energy)
	if friendly:
		accent = Ink.GOLD if fused else Ink.RETURN_COLORS[energy]
	var length := (95.0 if fused else 56.0) if friendly else 35.0
	if not rich: length *= 0.68
	var width := 8.0 if heavy else 5.0
	draw_colored_polygon(PackedVector2Array([Vector2(-length, 0), Vector2(-2, -width), Vector2(3, 0), Vector2(-2, width)]), Color(accent, 0.35))
	if rich:
		Ink.glow(self, Vector2.ZERO, 26.0 if heavy else 19.0, Color(accent, 0.45))
	if friendly and energy >= AmmoInventory.Energy.PRISM and not fused:
		draw_line(Vector2(-length * 0.72, 0), Vector2(-18, 0), Color(Ink.TEAL, 0.82), 2.6, true)
	if fused:
		draw_colored_polygon(PackedVector2Array([Vector2(-72, 0), Vector2(-6, -8), Vector2(21, 0), Vector2(-6, 8)]), accent)
		draw_line(Vector2(-41, 0), Vector2(15, 0), Ink.PAPER, 4.0, true)
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(-41, side * 9), Vector2(-14, side * 7), Color(accent, 0.72), 2.8, true)
	elif energy == AmmoInventory.Energy.PRISM:
		for n: int in range(2):
			var tip := Vector2(-n * 13.0, 0)
			draw_polyline(PackedVector2Array([tip + Vector2(-9, -7), tip + Vector2(3, 0), tip + Vector2(-9, 7)]), accent, 3.0, true)
	elif energy == AmmoInventory.Energy.PULSE and not fused:
		draw_arc(Vector2.ZERO, 9 + sin(clock * 14) * 1.5, 0, TAU, 16, accent, 3.6, true)
		draw_arc(Vector2(-15, 0), 6, PI / 2, PI * 1.5, 8, Color(accent, 0.7), 2.6, true)
	elif heavy:
		Ink.diamond(self, Vector2.ZERO, Vector2(11, 9), accent)
		Ink.diamond(self, Vector2.ZERO, Vector2(5.5, 3.5), Ink.SKY)
	else:
		draw_line(Vector2(-7, 0), Vector2(4, 0), accent, 8.5, true)
		draw_circle(Vector2(3, 0), 3, Ink.PAPER, true, -1, true)
