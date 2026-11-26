class_name UpgradeSpec
extends Resource

@export var jump_range := PackedFloat32Array([0.0, 0.0])
@export var echo_delay := PackedFloat32Array([0.0, 0.0])
@export var echo_fraction := PackedFloat32Array([0.0, 0.0])
@export var nova_radius := PackedFloat32Array([0.0, 0.0])
@export var extra_slots := PackedInt32Array([0, 0])
@export var key: StringName
@export var bounces := PackedInt32Array([0, 0])
@export var split_pierces := PackedInt32Array([-1, -1])
@export var fusion_threshold := PackedInt32Array([0, 0])
@export var fusion_pierces := PackedInt32Array([0, 0])
@export var pulse_fraction := PackedFloat32Array([2.0, 2.0])
@export var pulse_radius := PackedFloat32Array([0.0, 0.0])
