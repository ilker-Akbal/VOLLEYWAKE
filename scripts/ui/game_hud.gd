class_name GameHUD
extends Control

var run: RunSession
var refresh := 0.0

func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	if not visible or run==null or (not run.active() and run.state != RunSession.State.RESUMING): return
	refresh -= dt
	if refresh<=0:
		refresh = 0.05
		queue_redraw()

func line(value: String, at: Vector2, font: Font, points: int, tint: Color, width: float = 940, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font,at,value,align,width,points,tint)

func strip() -> Rect2:
	return Rect2(40, size.y-330, size.x-80, 284)

func _draw() -> void:
	if run==null or run.station==null: return
	var career := run.mode.family==&"campaign"
	var title := tr("world_"+str(run.course.world.id)) if career else tr(run.mode.id)
	line((tr("lvl") % run.course.number if career else tr("sector_n") % run.sector).to_upper(),Vector2(64,85),Ink.MONO,30,Ink.TEAL)
	line(title,Vector2(60,166),Ink.DISPLAY,70,Ink.PAPER,807)
	draw_line(Vector2(64,200),Vector2(1016,200),Ink.LINE,2)
	var obj := tr("obj_"+run.course.objective) if career else tr(str(run.mode.id)+"_short")
	var progress := "%d / %d" % [mini(run.objective_progress(),run.course.target),run.course.target] if career else ("%d" % run.boss_count if run.mode.family==&"boss_rush" else str(run.kills))
	line(tr("clean_up") if run.clearing else obj,Vector2(64,267),Ink.BODY,38,Ink.PAPER,725)
	line(progress,Vector2(780,267),Ink.MONO,29,Ink.GOLD,236,HORIZONTAL_ALIGNMENT_RIGHT)
	line("%s  %d / %d" % [tr("hull"),run.health,run.balance.health],Vector2(64,333),Ink.MONO,27,Ink.TEAL)
	line(UIKit.clock_text(run.clock_value()),Vector2(694,337),Ink.DISPLAY,49,Ink.PAPER,322,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(64,353,620,9),Ink.LINE)
	draw_rect(Rect2(64,353,620.0*run.health/run.balance.health,9),Ink.TEAL)
	if run.director.wave>=3 and not run.director.enemies.is_empty():
		var foe:=run.director.enemies[0]
		if foe.spec.boss:
			var y:=size.y*0.5-487
			line(tr("architect" if foe.spec==WaveDirector.ARCHITECT else "boss")+"   /   "+["I","II","III"][foe.phase],Vector2(92,y),Ink.MONO,25,Ink.GOLD)
			draw_rect(Rect2(92,y+16,890,6),Ink.LINE)
			draw_rect(Rect2(92,y+16,890*foe.health/foe.max_health,6),Ink.GOLD)
	var pad := strip()
	draw_style_box(UIKit.box(Color("#0d2634"),Ink.LINE,18,2), pad)
	var bottom := size.y-280
	var guidance := tr("firing_on" if run.station.firing else "strip_control")
	var target := run.station.target
	if target != null and target.health>0 and target.id==run.station.target_serial and not run.tutorial_active:
		var tracking := tr("foe_"+str(target.spec.family))
		if target.elite: tracking = tr("foe_elite")+" "+tracking
		if target.state==OrbitEnemy.State.WINDUP:
			tracking += "  ·  "+tr("foe_windup")
		line(tracking.to_upper(),Vector2(64,bottom-51),Ink.MONO,26,Ink.RED if target.warning>0 else Ink.MUTED)
	if run.tutorial_active:
		if not run.aimed: guidance = tr("hold_to_fire")
		elif not run.dragged: guidance = tr("teach_aim")
		elif not run.released: guidance = tr("teach_lift")
		elif run.level == 0: guidance = tr("teach_kills")
		else: guidance = tr("teach_credits")
	if career and run.course.objective == "survive":
		line(tr("survive_volleys") % [mini(run.fire_marks, run.course.survival_volleys()),run.course.survival_volleys()],Vector2(64,397),Ink.MONO,24,Ink.MUTED)
	line(guidance,Vector2(64,bottom),Ink.BODY,36,Ink.GOLD)
	line(tr("armament").to_upper(),Vector2(64,bottom+77),Ink.MONO,25,Ink.MUTED)
	var names := PackedStringArray()
	for id: String in run.station.weapons: names.append(tr("item_"+id))
	line("  /  ".join(names),Vector2(64,bottom+135),Ink.DISPLAY,46,Ink.PAPER)
	line("XP  %d / %d" % [run.xp,run.threshold()],Vector2(64,bottom+220),Ink.MONO,28,Ink.TEAL)
	line("%06d" % run.score,Vector2(690,bottom+222),Ink.MONO,31,Ink.PAPER,326,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(64,bottom+247,952,6),Ink.LINE)
	draw_rect(Rect2(64,bottom+247,952*minf(1,float(run.xp)/run.threshold()),6),Ink.TEAL)

	if run.state == RunSession.State.RESUMING:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0.02,0.04,0.07,0.78))
		line(tr("resume_in"),Vector2(0,size.y*0.46),Ink.BODY,48,Ink.PAPER,size.x,HORIZONTAL_ALIGNMENT_CENTER)
		line(str(maxi(1,ceili(run.resume_left))),Vector2(0,size.y*0.56),Ink.DISPLAY,160,Ink.TEAL,size.x,HORIZONTAL_ALIGNMENT_CENTER)
