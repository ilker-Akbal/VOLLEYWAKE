class_name EnemySpec
extends Resource

@export_enum("Shooter", "Burst", "Heavy", "Warden", "Sniper", "Prism", "Pulse", "Architect") var kind: int = 0
@export var boss := false
@export var threat_cost := 1
@export var speed_scale := 1.0
@export var health: int = 2
@export var hit_radius: float = 32.0
@export var cooldown: float = 1.45
@export var warning: float = 0.62
@export var burst_count: int = 1
@export var burst_gap: float = 0.20
@export var energy: AmmoInventory.Energy = AmmoInventory.Energy.STANDARD
@export var points: int = 90
@export var xp: int = 2
