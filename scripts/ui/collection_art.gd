class_name CollectionArt
extends RefCounted

static func _panel(c: CanvasItem, points: PackedVector2Array, fill: Color, edge: Color, width: float) -> void:
	c.draw_colored_polygon(points, fill)
	points.append(points[0])
	c.draw_polyline(points, edge, width, true)

static func core(c: CanvasItem, p: Vector2, r: float, id: String, time: float, hurt: bool) -> void:
	var spec: Dictionary = MetaCatalog.RULES.cosmetics[id]
	var tint := Color(spec.color)
	if hurt: tint = tint.lerp(Ink.RED, 0.65)
	if spec.has("theme"):
		var pulse := 1.0 + sin(time * (1.2 + int(spec.theme) % 5 * 0.3)) * 0.035
		PremiumArt.stamp(c,int(spec.theme),0,p,Vector2.ONE*r*1.72*pulse,1.0,Color(1,0.68,0.68) if hurt else Color.WHITE)
		return
	var dark := tint.darkened(0.62)
	var pulse := 0.5 + 0.5 * sin(time * 2.4)
	Ink.glow(c, p, r * (1.36 + 0.04 * pulse), Color(tint, 0.38))
	if id == "core_cyan":
		c.draw_texture_rect(Ink.GEM, Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2), false)
		return
	c.draw_circle(p,r*0.53,tint.darkened(0.85),true,-1,true)
	c.draw_arc(p,r*0.48,-PI,PI,40,tint.darkened(0.36),2.0,true)
	var sides: int = [6, 8, 3, 4, 5, 6][int(spec.variant)]
	for i: int in range(sides):
		var angle := -PI / 2 + i * TAU / sides
		var a := Vector2.from_angle(angle)
		var b := a.orthogonal()
		var tip := p + a * r * (0.94 if id != "core_emerald" else 0.82)
		match id:
			"core_solar":
				_panel(c, PackedVector2Array([tip, p + a*r*0.63+b*r*0.29, p+a*r*0.28+b*r*0.12, p+a*r*0.62-b*r*0.12]), dark, tint, 2.4)
				c.draw_colored_polygon(PackedVector2Array([tip,p+a*r*0.63+b*r*0.29,p+a*r*0.5+b*r*0.10]),tint.darkened(0.29))
			"core_violet":
				_panel(c, PackedVector2Array([tip, p+a*r*0.38+b*r*0.34, p+a*r*0.12, p+a*r*0.64-b*r*0.16]), tint.darkened(0.46), tint, 3.0)
			"core_emerald":
				var q := p + a*r*0.52
				_panel(c, PackedVector2Array([q+a*r*0.31, q+b*r*0.32, q-a*r*0.29, q-b*r*0.32]), dark, tint, 3)
				c.draw_line(q-a*r*0.12, q+a*r*0.14, Ink.PAPER, 3)
			"core_crimson":
				c.draw_arc(p, r*0.76, angle, angle+0.82, 14, dark, r*0.20, true)
				c.draw_arc(p, r*0.80, angle, angle+0.66, 14, tint, 3, true)
				Ink.diamond(c, p+a*r*0.52, Vector2.ONE*r*0.12, tint)
			"core_arctic":
				c.draw_line(p+a*r*0.22, tip, tint, 4, true)
				for side: float in [-1.0,1.0]:
					c.draw_line(p+a*r*0.52, p+a*r*0.73+b*r*0.17*side, Ink.PAPER, 2.5, true)
	Ink.diamond(c, p, Vector2(r*0.35,r*0.45), dark)
	Ink.diamond(c, p, Vector2(r*0.21,r*(0.29+0.025*pulse)), tint)
	Ink.diamond(c, p, Vector2(r*0.08,r*0.15), Ink.PAPER)

static func shield(c: CanvasItem, p: Vector2, r: float, angle: float, half: float, id: String, profile: int, state_tint: Color) -> void:
	var spec: Dictionary = MetaCatalog.RULES.cosmetics[id]
	var tint := Color(spec.color).lerp(state_tint, 0.23)
	var variant := int(spec.variant)
	var n := [4, 7, 4, 8, 3, 6][variant] as int
	for i: int in range(n):
		var a := angle - half + 2.0 * half * (i + 0.5) / n
		var u := Vector2.from_angle(a)
		var v := u.orthogonal()
		var q := p + u*(r+6)
		match variant:
			0: c.draw_line(q, q+u*4, tint, 2.3, true)
			1: c.draw_circle(q, 3.4, tint)
			2: _panel(c, PackedVector2Array([q+v*9, q+u*8, q-v*9, q-u*2]), tint.darkened(0.6), tint, 1.5)
			3: c.draw_line(q-v*5-u*4, q+v*5+u*5, tint, 2.5, true)
			4: c.draw_arc(p, r+11, a-half/n*0.8, a+half/n*0.8, 10, tint, 3.0, true)
			5: c.draw_line(q, q+u*10+v*4, tint, 3, true)
	# The four frames retain their silhouettes under any cosmetic finish.
	var forward := Vector2.from_angle(angle)
	var left := Vector2.from_angle(angle-half)
	var right := Vector2.from_angle(angle+half)
	match profile:
		0: c.draw_line(p+left*(r-5),p+right*(r-5),state_tint,4,true)
		1: _panel(c,PackedVector2Array([p+left*(r-6),p+left*(r+8),p+forward*(r+17),p+right*(r+8),p+right*(r-6)]),tint.darkened(0.55),state_tint,3)
		2:
			for u: Vector2 in [left,right]:
				c.draw_polyline(PackedVector2Array([p+u*(r-10),p+u*(r+10),p+forward*(r+18)]),state_tint,3,true)
		3:
			for k: int in 3:
				var spoke := Vector2.from_angle(angle+(k-1)*half*0.76)
				c.draw_line(p+spoke*(r-10),p+spoke*(r+13),state_tint,7,true)
	for side: float in [-1.0,1.0]:
		var u := Vector2.from_angle(angle+side*half)
		var q := p+u*r
		match profile:
			1: c.draw_line(q-u*10, q+u*12, state_tint, 7, true)
			2: c.draw_line(q, q+u.orthogonal()*side*14+u*6, state_tint, 2.5, true)
			3:
				for k: int in range(3): c.draw_circle(q+u*(k-1)*6, 2.8, state_tint)

static func trail(c: CanvasItem, p: Vector2, length: float, id: String, accent: Color, time: float) -> void:
	var tint := Color(MetaCatalog.RULES.cosmetics[id].color).lerp(accent, 0.45)
	match id:
		"trail_twin":
			for side: float in [-1.0,1.0]:
				c.draw_line(p+Vector2(-length*1.1,side*5),p+Vector2(-8,side*2),Color(tint,0.78),2,true)
		"trail_dots":
			for i: int in range(5): c.draw_circle(p+Vector2(-length*(0.35+i*0.17),sin(i*1.8)*3), 2.8-i*0.34, tint)
		"trail_ribbon":
			var rope := PackedVector2Array()
			for i: int in range(9): rope.append(p+Vector2(-length*(0.25+i*0.12),sin(i*0.7+time*4)*4))
			c.draw_polyline(rope,tint,2.6,true)
		_: c.draw_line(p+Vector2(-length,0), p+Vector2(-8,0), Color(tint,0.65),2,true)
