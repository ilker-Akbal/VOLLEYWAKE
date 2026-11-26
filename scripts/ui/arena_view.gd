class_name ArenaView
extends Node2D

var run: RunSession
const PLAY_GRID: Texture2D = preload("res://assets/art/arena_grid.png")
const COVER_GRID: Texture2D = preload("res://assets/art/cover_grid.png")
const BOLTS: Texture2D = preload("res://assets/art/projectiles.png")
const STAMP := Vector2(234,90)
const STAMP_RECT := Rect2(-123,-30,156,60)
var quality := "standard"
var cover_elapsed := 0.0
var board := Sprite2D.new()
var fx := ArenaFX.new()
var theme_row := -1
var trail_row := -1
var look: Dictionary = MetaCatalog.DEFAULTS.duplicate():
	set(value):
		look = value
		theme_row = MetaCatalog.theme(value.get("core","core_cyan"))
		trail_row = MetaCatalog.trail_theme(value)
var cover: bool = true
var detail: bool = true
var shake_enabled: bool = true
var clock: float = 0.0
var shake: float = 0.0
var accent_time := 0.0
var caption_left := 0.0
var caption: StringName
var caption_amount := 0
var catch_point := Vector2.ZERO
var catch_left := 0.0
var muzzle_left := 0.0
var muzzle_angle := 0.0
var muzzle_units := 0
var link_start := Vector2.ZERO
var link_end := Vector2.ZERO
var link_left := 0.0
var trailing_angle := -PI / 2.0
var deny_flash: float = 0.0
var offset := Vector2.ZERO

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	board.show_behind_parent = true
	board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(board)
	set_cover(true)

func set_cover(on: bool) -> void:
	cover = on
	board.texture = COVER_GRID if on else PLAY_GRID
	shake = 0.0
	offset = Vector2.ZERO
	trailing_angle = -PI / 2
	deny_flash = 0.0
	fx.clear()
	caption_left = 0
	link_left = 0
	accent_time = 0
	catch_left = 0
	muzzle_left = 0
	queue_redraw()

func _process(delta: float) -> void:
	if not cover and (run == null or not run.active()):
		if run == null or run.state not in [RunSession.State.WON, RunSession.State.LOST] or (fx.active.is_empty() and not fx.has_theme_effect()):
			return
	if cover and (quality == "low" or not detail):
		cover_elapsed += delta
		if cover_elapsed < 1.0/15: return
		delta = cover_elapsed
		cover_elapsed = 0
	clock = fmod(clock + minf(delta, 0.065), 3600.0)
	fx.step(delta)
	caption_left = maxf(0.0, caption_left - delta)
	accent_time = maxf(0.0, accent_time - delta)
	catch_left = maxf(0.0, catch_left - delta)
	muzzle_left = maxf(0.0, muzzle_left - delta)
	link_left = maxf(0.0, link_left - delta)
	if not cover and run.shield != null:
		trailing_angle = lerp_angle(trailing_angle, run.shield.angle, minf(1.0, delta * 12))
	deny_flash = maxf(0.0, deny_flash - delta)
	shake = maxf(0.0, shake - delta * 42.0) if shake_enabled else 0.0
	offset = Vector2(sin(clock * 134.0), cos(clock * 151.0)) * shake
	queue_redraw()

func feedback(key: StringName, at: Vector2, amount: int) -> void:
	if theme_row >= 0 and PremiumArt.EVENTS.has(key):
		fx.theme_event(theme_row,key,at,quality,detail)
	match key:
		&"catch", &"heavy_catch", &"prism_catch", &"pulse_catch", &"full":
			catch_point = at
			catch_left = 0.19
			var material := Ink.VIOLET if key == &"prism_catch" else (Ink.energy_color(3) if key == &"pulse_catch" else Ink.GOLD)
			fx.burst(at, material, 7, 27.0 + amount * 1.5, detail)
		&"fire", &"fusion_fire", &"prism_fire", &"pulse_fire", &"echo_fire":
			muzzle_angle = at.angle()
			muzzle_left = 0.17
			muzzle_units = amount
			fx.burst(at, Ink.TEAL, 5 + amount, 31.0 + amount * 3.0, detail)
			shake = maxf(shake, minf(3.8, 1.0 + amount * 0.45))
		&"multi_hit":
			fx.burst(at, Ink.VIOLET, 4, 56, detail)
			fx.burst(at, Ink.PAPER, 0, 34, false)
		&"hit":
			fx.burst(at, Ink.PAPER, 4, 30.0, detail)
			shake = maxf(shake, 1.7)
		&"destroy", &"victory":
			fx.burst(at, Ink.RED if key == &"destroy" else Ink.GOLD, 19, 74.0, detail)
			shake = maxf(shake, 4.6)
		&"hurt":
			fx.burst(at, Ink.RED, 15, 100.0, detail)
			shake = 5.2
		&"overflow":
			fx.burst(at, Ink.RED, 3, 25.0, detail)
			deny_flash = 0.45
		&"bounce", &"split":
			fx.burst(at, Ink.VIOLET, 5, 24.0, detail)
		&"perfect_catch", &"perfect_return", &"reaction", &"boss_entry", &"boss_phase":
			# Keep a multi-kill or boss entrance visible through follow-up impacts.
			if caption_left < 0.37 or caption not in [&"reaction", &"boss_entry", &"boss_phase"] or key == &"reaction":
				caption = key
				caption_amount = amount
				caption_left = 1.10 if key in [&"reaction", &"boss_entry", &"boss_phase"] else 0.67
			accent_time = 0.34
			var color := Ink.VIOLET if key == &"reaction" else Ink.TEAL
			fx.burst(at, color, 8, 65, detail)
		&"combo":
			if caption_left <= 0:
				caption = key
				caption_amount = amount
				caption_left = 0.55
		&"pulse", &"pulse_impact", &"nova":
			fx.burst(at, Ink.energy_color(3) if key == &"pulse_impact" else (Ink.TEAL if key == &"nova" else Ink.GOLD), 14, amount, detail)
			shake = 4.4
	queue_redraw()

func draw_link(from: Vector2, to: Vector2) -> void:
	link_start = from
	link_end = to
	link_left = 0.19

func _draw() -> void:
	if cover or run == null or run.shield == null:
		_cover_art()
		return
	_reset_transform()
	var shield := run.shield
	var full := shield.ammo.units == shield.ammo.capacity
	if detail and accent_time > 0:
		draw_arc(Vector2.ZERO, 210 + (0.34 - accent_time) * 330, 0, TAU, 84, Color(Ink.AQUA, accent_time * 0.5), 3, true)
	_core(1.0, run.grace > 0.0 and run.health < run.balance.health)
	for enemy: OrbitEnemy in run.director.enemies:
		if enemy.health > 0:
			_enemy(enemy)
	var fraction := Engine.get_physics_interpolation_fraction()
	for bolt: EnergyBolt in run.field.hostile:
		_bolt(bolt.previous.lerp(bolt.pos, fraction), bolt.velocity.angle(), bolt.kind, false, false, false)
	for bolt: EnergyBolt in run.field.returned:
		if bolt.delay > 0:
			continue
		_bolt(bolt.previous.lerp(bolt.pos, fraction), bolt.velocity.angle(), bolt.kind, true, bolt.fused, bolt.shard)
	_shield(shield.angle, run.balance.shield_radius, run.balance.shield_half_angle, shield.held and shield.cooldown <= 0.0, shield.ammo.contents, run.balance.costs, shield.ammo.capacity, full)
	_reset_transform()
	fx.paint(self)
	if link_left > 0:
		var axis := link_end - link_start
		var normal := axis.normalized().orthogonal()
		var nodes := PackedVector2Array([link_start, link_start + axis * 0.34 + normal * 8, link_start + axis * 0.66 - normal * 7, link_end])
		draw_polyline(nodes, Color(Ink.VIOLET, link_left / 0.19), 5.5, true)
	if muzzle_left > 0 and detail:
		var aim := Vector2.from_angle(muzzle_angle)
		var start := aim * run.balance.shield_radius
		var end := start + aim * (40 + muzzle_units * 7)
		draw_line(start, end, Color(Ink.TEAL, muzzle_left / 0.17), 4.2, true)
	if caption_left > 0:
		_caption()

func _caption() -> void:
	var word := String(tr(caption))
	if caption == &"boss_entry":
		word = tr(&"architect" if caption_amount == 7 else &"boss")
	elif caption in [&"boss_phase", &"combo"]:
		word += "  " + str(caption_amount)
	var tint := Ink.VIOLET if caption == &"reaction" else (Ink.GOLD if caption in [&"perfect_return", &"combo"] else Ink.TEAL)
	var width := Ink.DISPLAY.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x + 60.0
	var alpha := clampf(caption_left * 8, 0, 1)
	var box := Rect2(-width / 2, 420, width, 61)
	draw_rect(box, Color(Ink.SKY, alpha * 0.94))
	draw_line(box.position + Vector2(0, 8), box.position + Vector2(0, 53), Color(tint, alpha), 3)
	draw_string(Ink.DISPLAY, Vector2(-width / 2, 465), word, HORIZONTAL_ALIGNMENT_CENTER, width, 44, Color(tint, alpha))

func _reset_transform() -> void:
	draw_set_transform(Vector2.ZERO if cover else offset)

func _core(scale_factor: float, hurt: bool = false) -> void:
	var s := scale_factor
	var accent := Ink.RED if hurt and sin(clock * 30.0) > 0.0 else Ink.TEAL
	if not cover and run.shield != null:
		if run.health <= 2:
			accent = Ink.RED
		var fill := float(run.shield.ammo.units) / run.shield.ammo.capacity
		for i: int in range(run.balance.health):
			var start := -PI / 2 + TAU * i / run.balance.health
			draw_arc(Vector2.ZERO, 58, start + 0.07, start + TAU / run.balance.health - 0.07, 13, Color(accent, 0.76) if i < run.health else Ink.LINE, 3.1, true)
		if fill > 0:
			draw_arc(Vector2.ZERO, 93, -PI / 2, -PI / 2 + TAU * fill, 48, Ink.GOLD, 3.2, true)
	Ink.glow(self, Vector2.ZERO, (121.0 + sin(clock * 2.1) * 5.0) * s, Color(accent, 0.23))
	Ink.circle(self, Vector2.ZERO, 72 * s, Color("#345564"), 3.0 * s)
	for i: int in range(6):
		var angle := i * TAU / 6.0 + clock * 0.105
		draw_arc(Vector2.ZERO, 77 * s, angle + 0.06, angle + 0.63, 16, Color("#65949c"), 3.2 * s, true)
		var p := Vector2.from_angle(angle) * 87.0 * s
		draw_line(p, p * 1.055, accent, 2.3 * s, true)
	for i: int in range(3):
		var angle := -clock * 0.18 + i * TAU / 3.0
		draw_arc(Vector2.ZERO, 65 * s, angle, angle + 0.72, 16, Color(accent, 0.64), 2.0 * s, true)
	var extent := Vector2.ONE * (72.0 + 1.0 * sin(clock * 2.4)) * s
	CollectionArt.core(self, Vector2.ZERO, extent.x, look.core, clock if detail else 0.0, hurt)

func _shield(angle: float, radius: float, half: float, active: bool, ammo: Array[int], costs: PackedInt32Array, capacity: int, full: bool) -> void:
	_reset_transform()
	var accent := Ink.GOLD if full else Ink.TEAL
	if deny_flash > 0.0:
		accent = Ink.RED
	var tint := accent if active else Color("#638f96")
	var start := angle - half
	var end := angle + half
	if active:
		draw_arc(Vector2.ZERO, radius, start, end, 41, Color(tint, 0.11), 28.0, true)
	draw_arc(Vector2.ZERO, radius, start, end, 41, Color("#173c48"), 17.0, true)
	draw_arc(Vector2.ZERO, radius + 4.8, start, end, 41, tint, 5.5 if active else 3.0, true)
	draw_arc(Vector2.ZERO, radius - 5.7, start + 0.016, end - 0.016, 41, Color(tint, 0.69), 2.5, true)
	for a: float in [start, end]:
		var axis := Vector2.from_angle(a)
		draw_line(axis * (radius - 10.0), axis * (radius + 11.0), tint, 4.0, true)
	if not cover and detail and shake_enabled:
		var lag := clampf(angle_difference(angle, trailing_angle), -0.5, 0.5)
		if absf(lag) > 0.03:
			draw_arc(Vector2.ZERO, radius - 12, start + lag, end + lag, 28, Color(tint, 0.28), 4, true)
	var aim := Vector2.from_angle(angle)
	draw_line(aim * (radius + 11.0), aim * (radius + 27.0), tint, 3.5, true)
	CollectionArt.shield(self, Vector2.ZERO, radius, angle, half, look.shield, int(MetaCatalog.EQUIPMENT[look.equipment].silhouette), tint)
	if theme_row >= 0:
		PremiumArt.guard(self,Vector2.ZERO if cover else offset,radius,angle,half,theme_row,clock if detail else 0.0,quality)
		_reset_transform()
	var slot := 0
	for energy: int in ammo:
		var cost := costs[energy]
		var t := (slot + cost * 0.5) / float(capacity)
		var pos := Vector2.from_angle(lerpf(start + 0.10, end - 0.10, t)) * (radius - 21.0)
		if not cover and detail and slot + cost == run.shield.ammo.units and catch_left > 0:
			pos = pos.lerp(catch_point, pow(catch_left / 0.19, 2))
		if energy == AmmoInventory.Energy.PRISM:
			Ink.diamond(self, pos, Vector2(9, 6), Ink.VIOLET)
		elif energy == AmmoInventory.Energy.PULSE:
			draw_arc(pos, 8, 0, TAU, 14, Ink.energy_color(energy), 3.5, true)
		elif energy == AmmoInventory.Energy.HEAVY:
			Ink.diamond(self, pos, Vector2(11, 11), Ink.GOLD)
			Ink.diamond(self, pos, Vector2(3, 3), Ink.SKY)
		else:
			draw_circle(pos, 7.0, Ink.GOLD, true, -1, true)
		slot += cost

func _enemy(enemy: OrbitEnemy) -> void:
	_reset_transform()
	var angle := (-enemy.pos).angle()
	var kind := enemy.spec.kind
	var accent := Ink.energy_color(enemy.pattern_kind)
	if enemy.transit > 0:
		var dest := Vector2.from_angle(enemy.destination) * enemy.pos.length()
		draw_dashed_line(enemy.pos, dest, Color(Ink.RED, 0.42), 2.2, 10.0, true, true)
		Ink.circle(self, dest, 30.0, Color(Ink.RED, 0.65), 2.5)
	elif run.state == RunSession.State.TRAINING and run.shield.ammo.units > 0:
		for i: int in range(4):
			var a := TAU * i / 4.0 + clock * 0.60
			draw_arc(enemy.pos, 55, a, a + 0.55, 12, Ink.GOLD, 3.2, true)
	if enemy.remaining > 0 and enemy.warning > 0.0:
		var strength := 1.0 - enemy.warning / enemy.spec.warning
		var ports := enemy.pattern_count if enemy.spec in [WaveDirector.ARCHITECT, WaveDirector.PRISM] else 1
		for port: int in range(ports):
			var origin := run.director.shot_origin(enemy, port)
			var axis := origin.normalized()
			if ports > 1:
				draw_line(enemy.pos, origin, Color(accent, 0.60), 2.8, true)
				Ink.diamond(self, origin, Vector2(9, 12), accent)
			draw_dashed_line(origin - axis * (10 if ports > 1 else enemy.spec.hit_radius), axis * (run.balance.shield_radius + 14), Color(accent, 0.34 + strength * 0.35), 3.2 if enemy.spec == WaveDirector.SNIPER else 2.6, 10.0, true, true)
		draw_arc(enemy.pos, enemy.spec.hit_radius + 12.0, -PI / 2, -PI / 2 + TAU * maxf(0.02, strength), 50, accent, 3.2, true)
		for i: int in range(enemy.pattern_count):
			Ink.diamond(self, enemy.pos + Vector2((i - (enemy.pattern_count - 1) * 0.5) * 11.0, -enemy.spec.hit_radius - 23.0), Vector2(3, 4), accent)
	if enemy.health < enemy.spec.health and not enemy.spec.boss:
		var p := enemy.pos + Vector2(-21, enemy.spec.hit_radius + 12)
		draw_line(p, p + Vector2(42, 0), Ink.LINE, 3.8)
		draw_line(p, p + Vector2(42.0 * enemy.health / enemy.spec.health, 0), accent, 3.8)
	var appear := 1.0 - enemy.entry / run.balance.entry_time
	_ship(enemy.pos, angle, kind, lerpf(0.65, 1.0, appear), enemy.flash)

func _ship(point: Vector2, angle: float, kind: int, size_factor: float, flash: float) -> void:
	var origin := point + (Vector2.ZERO if cover else offset)
	draw_set_transform(origin, angle, Vector2.ONE * size_factor)
	var extent: float = [53.0, 57.0, 61.0, 92.0, 58.0, 59.0, 59.0, 96.0][kind]
	if flash > 0.0:
		Ink.glow(self, Vector2.ZERO, extent * 1.4, Color(Ink.PAPER, flash * 6.0))
	var tint := Color(1.0 + flash * 4.0, 1.0 + flash * 5.0, 1.0 + flash * 5.0)
	draw_texture_rect(Ink.SHIPS[kind], Rect2(-Vector2.ONE * extent, Vector2.ONE * extent * 2.0), false, tint)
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
	if energy == AmmoInventory.Energy.PULSE and not fused and rich:
		var phase := floori(clock * 14 / TAU * 8) % 8
		if phase: slot = 12 + group*7 + phase-1
	_stamp(slot if rich else slot+26)
	_reset_transform()

func _cover_art() -> void:
	_reset_transform()
	var direction := Vector2.from_angle(-2.37)
	var cycle := fmod(clock, 4.3) / 4.3
	var charge: Array[int] = [0, 1, 0]
	if cycle > 0.70:
		charge.clear()
	_core(1.85)
	_shield(direction.angle() + 0.045 * sin(clock * 0.9), 204.0, 0.77, true, charge, PackedInt32Array([1, 2]), 8, false)
	_ship(direction * 412.0, (-direction).angle(), 1, 1.22, 0.0)
	_ship(Vector2(330, 182), Vector2(-330, -182).angle(), 2, 0.93, 0.0)
	if cycle < 0.70:
		var range_left := lerpf(385.0, 205.0, cycle / 0.70)
		_bolt(direction * range_left, (-direction).angle(), 0, false, false, false)
		if range_left < 345:
			_bolt(direction * (range_left + 42.0), (-direction).angle(), 0, false, false, false)
	else:
		_bolt(direction * lerpf(208.0, 410.0, (cycle - 0.70) / 0.30), direction.angle(), 1, true, true, false)
	_reset_transform()
