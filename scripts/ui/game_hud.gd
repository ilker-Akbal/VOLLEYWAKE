class_name GameHUD
extends Control

var run: RunSession
var overflow_time := 0.0
var refresh := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not visible or run == null or not run.active():
		return
	overflow_time = maxf(0.0, overflow_time - delta)
	refresh -= delta
	if refresh <= 0.0:
		refresh = 1.0 / 20.0
		queue_redraw()

func _text(value: String, at: Vector2, font: Font, points: int, tint: Color, width: float = -1, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, at, value, align, width, points, tint)

func _draw() -> void:
	if run == null or run.shield == null:
		return
	var training := run.state == RunSession.State.TRAINING or (run.state == RunSession.State.PAUSED and run.before_pause == RunSession.State.TRAINING)
	var index := run.director.wave
	var phase_name := tr(&"training") if training else tr("wave_%d" % index)
	if not training and run.mode.family != &"classic":
		phase_name = tr(run.mode.id)
	if index == 4 and run.director.boss_spec == WaveDirector.ARCHITECT:
		phase_name = tr(&"architect")
	var caption := tr(&"practice") if training else "%s  %02d / %02d" % [tr(&"wave"), index + 1, run.balance.wave_starts.size()]
	if not training and run.mode.family != &"classic":
		caption = "%s  %02d" % [tr(&"wave"), run.stage_number()]
		if run.mode.family == &"challenges":
			caption = "%s   %d / %d" % [tr(&"objective_label"), run.challenge_progress(), run.mode.target]
	Ink.diamond(self, Vector2(74, 72), Vector2(9, 11), Ink.TEAL)
	_text(caption, Vector2(102, 82), Ink.MONO, 24, Ink.TEAL)
	_text(phase_name, Vector2(64, 149), Ink.DISPLAY, 62, Ink.PAPER)
	draw_line(Vector2(64, 177), Vector2(1016, 177), Ink.LINE, 2)
	_text(tr(&"score"), Vector2(64, 223), Ink.MONO, 25, Ink.MUTED)
	_text(tr(&"survival_clock" if run.mode.family == &"endless" else &"clock"), Vector2(622, 223), Ink.MONO, 25, Ink.MUTED, 394, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("%06d" % run.score, Vector2(62, 302), Ink.DISPLAY, 82, Ink.PAPER)
	var timer := UIKit.clock_text(run.clock_value())
	_text(timer, Vector2(622, 302), Ink.DISPLAY, 82, Ink.RED if index == 4 else Ink.PAPER, 394, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(tr(&"health"), Vector2(64, 363), Ink.MONO, 23, Ink.MUTED)
	var cell_width := 420.0 / run.balance.health
	for i: int in range(run.balance.health):
		var rect := Rect2(1016 - 420 + cell_width * i, 342, cell_width - 7, 17)
		draw_rect(rect, Ink.TEAL if i < run.health else Ink.LINE)
	var top := size.y * 0.5 - 542.0
	if index == run.balance.wave_starts.size() - 1 and not run.director.enemies.is_empty():
		var boss := run.director.enemies[0]
		var rect := Rect2(112, top + 23, 856, 7)
		draw_rect(rect, Ink.LINE)
		rect.size.x *= float(boss.health) / boss.spec.health
		draw_rect(rect, Ink.RED)
		_text("%s  /  %s" % [tr(&"architect" if boss.spec == WaveDirector.ARCHITECT else &"boss"), ["I", "II", "III"][boss.phase]], Vector2(112, top + 61), Ink.MONO, 22, Ink.RED)
	var hint := ""
	if training:
		hint = tr(&"training_release") if run.shield.ammo.units > 0 else tr(&"training_hold")
	elif overflow_time > 0.0:
		hint = tr(&"overflow")
	elif run.shield.ammo.units == run.shield.ammo.capacity:
		hint = tr(&"full")
	elif run.settle > 0.0:
		hint = tr(&"resume_hint")
	elif run.elapsed < 4.0:
		hint = tr(&"guide")
	elif run.elapsed < 12.0 and run.shield.ammo.units > 0 and run.perfect_returns == 0:
		hint = tr(&"quick_return")
	if not hint.is_empty():
		_text(hint, Vector2(60, size.y * 0.5 + 596), Ink.BODY, 34, Ink.GOLD if run.shield.ammo.units > 0 or overflow_time > 0.0 else Ink.TEAL, 960, HORIZONTAL_ALIGNMENT_CENTER)
	_reservoir()

func _reservoir() -> void:
	var y := size.y - 306.0
	var ammo := run.shield.ammo
	_text(tr(&"reservoir"), Vector2(64, y + 28), Ink.MONO, 27, Ink.MUTED)
	_text("%02d / %02d" % [ammo.units, run.shield.ammo.capacity], Vector2(720, y + 31), Ink.MONO, 34, Ink.GOLD if ammo.units > 0 else Ink.PAPER, 296, HORIZONTAL_ALIGNMENT_RIGHT)
	var slot_width := 952.0 / run.shield.ammo.capacity
	var slot := 0
	for i: int in range(run.shield.ammo.capacity):
		draw_rect(Rect2(64 + i * slot_width, y + 58, slot_width - 6, 24), Color("#213b48"))
	for kind: int in ammo.contents:
		var cost := run.balance.costs[kind]
		var rect := Rect2(64 + slot * slot_width, y + 58, slot_width * cost - 6, 24)
		draw_rect(rect, Ink.GOLD if kind <= 1 else Ink.energy_color(kind))
		if kind == AmmoInventory.Energy.PRISM:
			draw_polyline(PackedVector2Array([rect.get_center() + Vector2(-8, 5), rect.get_center() + Vector2(0, -5), rect.get_center() + Vector2(8, 5)]), Ink.PANEL, 3, true)
		elif kind == AmmoInventory.Energy.PULSE:
			draw_arc(rect.get_center(), 7, 0, TAU, 16, Ink.PANEL, 3, true)
		elif kind == AmmoInventory.Energy.HEAVY:
			Ink.diamond(self, rect.get_center(), Vector2(7, 8), Ink.PANEL)
		slot += cost
	var lower := y + 145
	_text(tr(&"powers"), Vector2(64, lower), Ink.MONO, 24, Ink.MUTED)
	if run.combo >= 2:
		_text("%s  %02d   ×%d" % [tr(&"combo"), run.combo, run.multiplier()], Vector2(490, lower), Ink.MONO, 26, Ink.GOLD, 526, HORIZONTAL_ALIGNMENT_RIGHT)
	var powers := UIKit.power_list(run)
	if Ink.BODY.get_string_size(powers,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x > 950:
		powers = tr(&"arsenal_summary") % [run.loadout.ranks.size(),run.level]
	_text(powers, Vector2(64, lower + 42), Ink.BODY, 35, Ink.PAPER)
	var progress := 1.0
	var title := tr(&"maxed")
	if run.mode.family == &"endless":
		if run.level < 16:
			var next := run.endless_threshold(run.level)
			var prior := run.endless_threshold(run.level-1) if run.level>0 else 0
			progress = clampf(float(run.xp-prior)/(next-prior),0,1)
			title = "%s   %d / %d" % [tr(&"xp"),run.xp,next]
		else:
			title = tr(&"full_arsenal") % run.mode.full_draft_sector_score
	elif run.mode.family == &"challenges":
		title = "%s   %d / %d" % [tr(&"objective_label"),run.challenge_progress(),run.mode.target]
		progress = clampf(float(run.challenge_progress())/run.mode.target,0,1)
	elif run.mode.family == &"boss_rush":
		title = "%s   %d / 2" % [tr(&"boss_rush"),run.boss_count]
		progress = float(run.boss_count)/2
	elif run.level < run.balance.xp_levels.size():
		var threshold := run.balance.xp_levels[run.level]
		var previous := 0 if run.level == 0 else run.balance.xp_levels[run.level - 1]
		progress = clampf(float(run.xp - previous) / (threshold - previous), 0, 1)
		title = "%s   %d / %d" % [tr(&"xp"), run.xp, threshold]
	_text(title, Vector2(64, size.y - 59), Ink.MONO, 22, Ink.MUTED)
	draw_rect(Rect2(64, size.y - 38, 952, 5), Ink.LINE)
	if progress > 0:
		draw_rect(Rect2(64, size.y - 38, 952 * progress, 5), Ink.TEAL)
