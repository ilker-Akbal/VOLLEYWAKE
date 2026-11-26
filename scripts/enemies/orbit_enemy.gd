class_name OrbitEnemy
extends RefCounted

var spec: EnemySpec
var id: int
var pos: Vector2
var health: int
var entry: float
var rest: float
var warning: float = 0.0
var next_bolt: float = 0.0
var remaining: int = 0
var pattern_kind: int
var pattern_count: int
var phase: int = 0
var attacks: int = 0
var transit: float = 0.0
var transit_duration: float = 0.0
var orbit_radius: float = 0.0
var departure: float = 0.0
var destination: float = 0.0
var flash: float = 0.0

func _init(definition: EnemySpec, serial: int, location: Vector2, arrival: float) -> void:
	spec = definition
	id = serial
	pos = location
	health = spec.health
	entry = arrival
	rest = arrival + 0.12
	pattern_kind = spec.energy
	pattern_count = spec.burst_count
