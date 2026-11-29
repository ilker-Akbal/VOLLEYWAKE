class_name CollectionPreview
extends Control

var looks: Dictionary = MetaCatalog.DEFAULTS.duplicate()
var fitted: StationController
var shield_visible := true
var animated := true
var quality := "standard"
var t := 0.0
var repaint_left := 0.0
var defense: StationController
var bolt_phase := 0.0
var bolt_angle := 0.0
var bolt_index := 0
var intercepted := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if defense: _next_bolt()
	set_process(animated)

func _process(delta: float) -> void:
	t = fmod(t + delta, 60.0)
	if defense:
		defense.advance_shield(delta)
		var before := bolt_phase
		bolt_phase += delta
		if before < 0.45 and bolt_phase >= 0.45:
			intercepted = defense.shield_contact(Vector2.from_angle(bolt_angle)*148)
		if bolt_phase >= 0.77:
			bolt_index += 1
			_next_bolt()
	repaint_left -= delta
	if repaint_left <= 0.0:
		repaint_left = 1.0/(15 if quality == "low" else (60 if quality == "high" else 30))
		queue_redraw()

func _next_bolt() -> void:
	bolt_phase = 0.0
	intercepted = false
	# Approaches alternate between the center, the edge and an exposed flank.
	var offsets := [0.0,0.19,0.0,0.15,0.35]
	bolt_angle = defense.phase + 0.45*defense.shield_speed() + float(offsets[bolt_index % offsets.size()])

func _draw_defense(origin: Vector2) -> void:
	var center := Vector2.ZERO
	draw_set_transform(origin,0,Vector2.ONE*1.4)
	draw_arc(center,90,0,TAU,72,Ink.LINE,1.4,true)
	CollectionArt.core(self,center,51,looks.core,t,false)
	var tint := Ink.TEAL if defense.shield_wait <= 0 else Ink.LINE
	for i: int in defense.segments():
		var angle := defense.phase+TAU*i/defense.segments()
		draw_arc(center,90,angle-defense.half_arc(),angle+defense.half_arc(),25,tint,7,true)
		CollectionArt.shield(self,center,90,angle,defense.half_arc(),looks.shield,defense.profile.silhouette,tint)
	var ray := Vector2.from_angle(bolt_angle)
	if bolt_phase < 0.45 or not intercepted:
		var head := center+ray*maxf(48,90+(0.45-bolt_phase)*148)
		draw_line(head,head+ray*17,Ink.RED,5,true)
	elif bolt_phase < 0.66:
		var impact := center+ray*90
		draw_arc(impact,4+(bolt_phase-0.45)*70,0,TAU,20,Ink.GOLD,3,true)
	draw_set_transform(Vector2.ZERO)
	for i: int in defense.shield_durability():
		var w := 12
		draw_rect(Rect2(24+i*(w+5),size.y-27,w,7),Ink.TEAL if i<defense.shield_hp else Ink.LINE)

func _draw() -> void:
	var p := size * Vector2(0.5, 0.52)
	var eq: EquipmentSpec = MetaCatalog.EQUIPMENT[looks.equipment]
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b1c29"))
	if defense:
		_draw_defense(p)
		return
	for i: int in range(3):
		draw_arc(p, 70+i*46, -PI, PI, 80, Color("#234351"), 1, true)
	for i: int in range(24):
		var ray := Vector2.from_angle(TAU*i/24)
		draw_line(p+ray*147,p+ray*(154 if i%3==0 else 150),Ink.LINE,2,true)
	CollectionArt.core(self,p,74,looks.core,t,false)
	var aim := -0.65+t*0.75
	var half := fitted.half_arc() if fitted else 0.20*eq.arc_scale
	if shield_visible:
		draw_arc(p,128,aim-half,aim+half,42,Ink.LINE,14,true)
		draw_arc(p,133,aim-half,aim+half,42,Ink.TEAL,4,true)
		CollectionArt.shield(self,p,128,aim,half,looks.shield,eq.silhouette,Ink.TEAL)
		var row := MetaCatalog.theme(looks.core)
		if row >= 0:
			PremiumArt.guard(self,p,128,aim,half,row,t,quality)
			var part := fmod(t,6.0)/1.5
			var phase := fmod(part,1.0)
			if phase < 0.55:
				PremiumArt.stamp(self,row,2+floori(part),p-Vector2(143,0),Vector2.ONE*(52+60*phase),1-phase/0.55)
	if fitted:
		var direction := Vector2.from_angle(aim)
		for id: String in fitted.weapons:
			var mount := LoadoutStats.mount(id,direction,t,int(t*8))
			var tint: Color = OrdnanceArt.COLORS[ArsenalSpec.WEAPON_ORDER.find(id)]
			if id == "tesla" or id == "drone_gun":
				draw_circle(p+mount,11,tint)
				draw_arc(p+mount,16,aim,aim+4.6,16,Ink.PAPER,2,true)
			else:
				draw_line(p+mount-direction*23,p+mount,tint,9,true)
		if fitted.stacks("blades"):
			for i: int in 3:
				var at := p+Vector2.from_angle(t+i*TAU/3)*112
				draw_line(at,at+direction*18,Ink.GOLD,5,true)
	var u := Vector2.from_angle(aim)
	draw_set_transform(p+u*(162+fmod(t*46,110)),aim)
	var trail_row := MetaCatalog.trail_theme(looks)
	if trail_row >= 0: PremiumArt.trail(self,trail_row,85,quality)
	else: CollectionArt.trail(self,Vector2.ZERO,60,looks.trail,Ink.TEAL,t)
	draw_line(Vector2(-8,0),Vector2(5,0),Ink.PAPER,5,true)
	draw_set_transform(Vector2.ZERO)
