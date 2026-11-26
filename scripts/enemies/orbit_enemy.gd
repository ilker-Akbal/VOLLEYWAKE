class_name OrbitEnemy
extends RefCounted

var spec: EnemySpec
var id: int
var pos: Vector2
var health: float
var max_health: float
var guard: OrbitEnemy
var elite := false
var phase := 0
var attacks := 0
var angle: float
var radius: float
var entry := 0.48
var rest := 1.0
var warning := 0.0
var warning_length := 0.8
var weak_left := 0.0
var slow_left := 0.0
var flash := 0.0
var pattern_kind := 0
var port := 0.0

func _init(definition: EnemySpec, serial: int, location: Vector2, arrival: float) -> void:
	spec = definition
	id = serial
	pos = location
	angle = location.angle()
	radius = location.length()
	entry = arrival
	max_health = definition.health
	health = max_health
