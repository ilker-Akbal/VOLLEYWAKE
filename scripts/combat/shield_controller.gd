class_name ShieldController
extends RefCounted

var angle: float = -PI / 2.0
var target: float = angle
var held: bool = false
var cooldown: float = 0.0
var precision_age := INF
var gesture_anchor := angle
var balance: GameBalance
var ammo: AmmoInventory

func _init(rules: GameBalance) -> void:
	balance = rules
	ammo = AmmoInventory.new(rules)

func aim(point: Vector2, first: bool = false) -> void:
	if point.length_squared() >= balance.dead_zone * balance.dead_zone:
		target = point.angle()
		if first or absf(angle_difference(gesture_anchor, target)) >= balance.precision_turn:
			precision_age = 0.0
			gesture_anchor = target
	if first:
		held = true
		angle = target

func tick(delta: float, advance_recovery: bool = true) -> void:
	if advance_recovery:
		precision_age += delta
		cooldown = maxf(0.0, cooldown - delta)
	angle = rotate_toward(angle, target, balance.turn_speed * delta)

func take_precision(point: Vector2) -> bool:
	if precision_age > balance.perfect_window or absf(angle_difference(angle, point.angle())) > balance.perfect_angle:
		return false
	precision_age = INF
	return true

func covers(point: Vector2) -> bool:
	return held and cooldown <= 0.0 and absf(angle_difference(angle, point.angle())) <= balance.shield_half_angle
