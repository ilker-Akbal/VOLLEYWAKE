class_name EnergyBolt
extends RefCounted

var pos := Vector2.ZERO
var previous := Vector2.ZERO
var velocity := Vector2.ZERO
var kind := 0
var weapon := ""
var behavior := ""
var speed := 0.0
var life := 0.0
var damage := 0.0
var radius := 0.0
var secondary := false
var evolved := ""
var trail: PackedVector2Array = PackedVector2Array()
var seek_clock := 0.0
var trail_clock := 0.0
var crit := false
var pierces := 0
var bounces := 0
var chain_range := 0.0
var target_serial := -1
var mark := Vector2.ZERO
var target: OrbitEnemy
var hit_ids: Array[int] = []

func reset(origin: Vector2, motion: Vector2, power: float, seconds: float) -> void:
	pos = origin
	previous = origin
	velocity = motion
	speed = motion.length()
	damage = power
	life = seconds
	kind = 0
	weapon = ""
	behavior = ""
	radius = 0
	secondary = false
	evolved = ""
	trail.clear()
	seek_clock = 0.0
	trail_clock = 0.0
	crit = false
	pierces = 0
	bounces = 0
	chain_range = 0
	target = null
	target_serial = -1
	mark = Vector2.ZERO
	hit_ids.clear()
