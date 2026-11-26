extends Node2D

var cover: bool = false

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 726184
	for i: int in range(100):
		var star := Vector2(rng.randf_range(-475, 475), rng.randf_range(-533, 533))
		draw_circle(star, rng.randf_range(0.9, 2.0), Color(Ink.MUTED, rng.randf_range(0.18, 0.55)), true, -1.0, true)
	for radius: float in [107.0, 156.0, 256.0, 346.0, 422.0]:
		Ink.circle(self, Vector2.ZERO, radius, Color("#193641"), 1.5)
	for i: int in range(96):
		var axis := Vector2.RIGHT.rotated(TAU * i / 96.0)
		var tick := 9.0 if i % 8 == 0 else 3.5
		draw_line(axis * 346.0, axis * (346.0 + tick), Color("#36515c"), 1.8, true)
	for i: int in range(8):
		var axis := Vector2.UP.rotated(TAU * i / 8.0)
		draw_dashed_line(axis * 198.0, axis * 407.0, Color("#193540"), 1.5, 6.0, true, true)
		var p := axis * 422.0
		draw_line(p - Vector2(5, 0), p + Vector2(5, 0), Color("#4c6570"), 1.8)
		draw_line(p - Vector2(0, 5), p + Vector2(0, 5), Color("#4c6570"), 1.8)
	if cover:
		for j: int in range(2):
			var points := PackedVector2Array()
			for i: int in range(161):
				var v := Vector2.from_angle(TAU * i / 160.0) * Vector2(446 - j * 13, 156 - j * 9)
				points.append(v.rotated(-0.46))
			draw_polyline(points, Color("#325762" if j == 0 else "#1c3c48"), 1.8, true)
		return
	var a := GameBalance.ARENA.position
	var b := GameBalance.ARENA.end
	var chamfer := 26.0
	var outline := PackedVector2Array([a + Vector2(chamfer, 0), Vector2(b.x - chamfer, a.y), Vector2(b.x, a.y + chamfer), b - Vector2(0, chamfer), b - Vector2(chamfer, 0), Vector2(a.x + chamfer, b.y), Vector2(a.x, b.y - chamfer), a + Vector2(0, chamfer), a + Vector2(chamfer, 0)])
	draw_polyline(outline, Color("#35515c"), 2.0, true)
	for sx: int in [-1, 1]:
		for sy: int in [-1, 1]:
			var corner := Vector2(sx * b.x, sy * b.y)
			draw_line(corner - Vector2(sx * 67, 0), corner - Vector2(sx * 29, 0), Color("#75959c"), 3.0)
			for j: int in range(3):
				var p := corner - Vector2(sx * (40 + j * 11), sy * 13)
				draw_line(p, p - Vector2(sx * 5, -sy * 5), Color("#36525f"), 2.0)
