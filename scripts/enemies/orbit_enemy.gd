class_name OrbitEnemy
extends RefCounted

enum State { SPAWN, APPROACH, REPOSITION, WINDUP, ATTACK, RECOVERY, STUNNED, DEAD }

var spec: EnemySpec
var id: int
var pos := Vector2.ZERO
var fracture := 0
var fracture_left := 0.0
var plated := false
var armor := 0.0
var chilled := 0
var marked := 0.0
var adaptive := false
var adapted_weapon := ""
var adaptation := 0.0
var splitter := false
var split_warning := 0.0
var miniature := false
var command_aura := false
var heal_budget := 15.0
var health := 0.0
var max_health := 0.0
var guard: OrbitEnemy
var guard_id := -1
var elite := false
var phase := 0
var attacks := 0
var angle := 0.0
var radius := 0.0
var entry := 0.0
var rest := 0.0
var warning := 0.0
var warning_length := 0.0
var weak_left := 0.0
var slow_left := 0.0
var flash := 0.0
var pattern_kind := 0
var port := 0.0
var state := State.SPAWN
var slot := -1
var cell := -1
var goal_angle := 0.0
var swing_melee := false
var attack_left := 0.0
var stagger := 0.0
var shove_cooldown := 0.0
var block_ready := true
var summons := 0
var buff := 0.0
var separation := 0.0
var ground_mark := Vector2.ZERO

func reset(definition: EnemySpec, serial: int, location: Vector2, arrival: float) -> void:
	fracture = 0
	fracture_left = 0.0
	armor = 0.0
	plated = false
	chilled = 0
	marked = 0.0
	adaptive = false
	adapted_weapon = ""
	adaptation = 0.0
	splitter = false
	split_warning = 0.0
	miniature = false
	command_aura = false
	heal_budget = 15.0
	spec = definition
	id = serial
	pos = location
	angle = location.angle()
	radius = location.length()
	goal_angle = angle
	entry = arrival
	max_health = definition.health
	health = max_health
	guard = null
	guard_id = -1
	elite = false
	phase = 0
	attacks = 0
	rest = 0
	warning = 0
	warning_length = 0
	weak_left = 0
	slow_left = 0
	flash = 0
	pattern_kind = definition.energy
	port = 0
	state = State.SPAWN
	slot = -1
	cell = -1
	swing_melee = false
	attack_left = 0
	stagger = 0
	shove_cooldown = 0
	block_ready = true
	summons = 0
	buff = 0
	separation = 0
	ground_mark = Vector2.ZERO

func guarded() -> bool:
	return guard != null and guard.id == guard_id and guard.health > 0

func melee() -> bool:
	if spec.boss: return not guarded() and (phase == 1 or (phase == 2 and attacks % 2 == 0))
	return spec.melee

func urgency() -> float:
	var risk := spec.threat_priority
	if state == State.WINDUP:
		risk += 105.0 * (1.0 - warning / maxf(0.01, warning_length))
	if melee() and radius < 180: risk += 48
	if state == State.STUNNED: risk -= 42
	return risk
