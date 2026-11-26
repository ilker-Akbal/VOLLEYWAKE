class_name EnergyBolt
extends RefCounted

var pos: Vector2
var previous: Vector2
var velocity: Vector2
var kind: int
var life: float
var damage: int
var bounces: int
var pierces: int
var split_pierces: int
var charge: Loadout.Volley
var volley: Loadout.Volley
var fan_origin := Vector2.ZERO
var fan_axis := Vector2.ZERO
var native_pulse := false
var primary := true
var delay := 0.0
var shared_targets: Array[int] = []
var fused: bool
var shard: bool
var passed_shield: bool
var storage_rejected := false
var hit_ids: Array[int] = []

func reset(origin: Vector2, speed: Vector2, energy: int, power: int, lifetime: float) -> void:
	pos = origin
	previous = origin
	velocity = speed
	kind = energy
	damage = power
	life = lifetime
	bounces = 0
	pierces = 0
	split_pierces = -1
	charge = null
	volley = null
	fan_origin = origin
	fan_axis = Vector2.ZERO
	native_pulse = false
	primary = true
	delay = 0.0
	shared_targets = []
	fused = false
	shard = false
	passed_shield = false
	storage_rejected = false
	hit_ids.clear()
