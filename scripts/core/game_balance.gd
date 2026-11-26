class_name GameBalance
extends Resource

const ARENA := Rect2(-480, -542, 960, 1084)

@export_group("Core and shield")
@export var health: int = 6
@export var core_radius: float = 49.0
@export var shield_radius: float = 153.0
@export var shield_half_angle: float = 0.83
@export var turn_speed: float = 35.0
@export var dead_zone: float = 44.0
@export var capacity: int = 8
@export var recovery: float = 0.25
@export var damage_grace: float = 0.46
@export var resume_grace: float = 0.75

@export_group("Energy: standard, heavy, prism, pulse")
@export var costs := PackedInt32Array([1, 2, 2, 2])
@export var return_damage := PackedInt32Array([2, 5, 2, 3])
@export var core_damage := PackedInt32Array([1, 2, 1, 1])
@export var inbound_speed := PackedFloat32Array([395.0, 295.0, 370.0, 320.0])
@export var outbound_speed := PackedFloat32Array([950.0, 795.0, 930.0, 855.0])
@export var spread_step: float = 0.012
@export var projectile_life: float = 3.4
@export var hostile_limit: int = 48
@export var return_limit: int = 64
@export var effect_limit: int = 88

@export_group("Precision and area effects")
@export var perfect_angle := 0.17
@export var perfect_window := 0.22
@export var precision_turn := 0.22
@export var return_window := 0.46
@export var perfect_catch_points := 22
@export var perfect_return_points := 38
@export var reaction_points := 85
@export var impact_slow_time := 0.055
@export var impact_gap := 0.20
@export var impact_freeze := 0.030
@export var prism_angle := 0.24
@export var pulse_radius := 128.0
@export var nova_recharge := 2.4

@export_group("Wave director")
@export var wave_budgets := PackedInt32Array([1, 4, 6, 8])
@export var rhythm_variation := 0.12
@export var architect_bearings := PackedFloat32Array([-1.57, -0.52, -2.62])
@export var architect_port_angle := 0.40

@export var duration: float = 120.0
@export var wave_starts := PackedFloat32Array([0.0, 15.0, 40.0, 70.0, 100.0])
@export var crowd_limits := PackedInt32Array([1, 2, 3, 4])
@export var spawn_delays := PackedFloat32Array([2.0, 3.4, 2.55, 2.1])
@export var shot_spacing := PackedFloat32Array([0.52, 0.36, 0.24, 0.16, 0.20])
@export var boss_phase_health := PackedFloat32Array([0.64, 0.30])
@export var boss_bearings := PackedFloat32Array([-1.5708, -0.67, -2.49])
@export var boss_transit: float = 0.78
@export var boss_standard_salvos := PackedInt32Array([2, 3, 4])
@export var boss_heavy_salvos := PackedInt32Array([1, 2, 2])
@export var entry_time: float = 0.48
@export var xp_levels := PackedInt32Array([5, 15, 32, 55])
@export var combo_window: float = 4.5
@export var points_per_catch: int = 12

@export_group("Practice")
@export var practice_target_angle: float = -0.79
@export var practice_transit: float = 0.38
