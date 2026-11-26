class_name WaveDirector
extends RefCounted

signal spawn_bolt(origin: Vector2, kind: int, speed: float, damage: float)
signal cue(key: StringName, at: Vector2, amount: int)
signal hit(enemy: OrbitEnemy, damage: float, critical: bool)
signal destroyed(enemy: OrbitEnemy)

const SHOOTER: EnemySpec = preload("res://resources/enemies/shooter.tres")
const BURST: EnemySpec = preload("res://resources/enemies/burst.tres")
const HEAVY: EnemySpec = preload("res://resources/enemies/heavy.tres")
const BOSS: EnemySpec = preload("res://resources/enemies/boss.tres")
const SNIPER: EnemySpec = preload("res://resources/enemies/sniper.tres")
const PRISM: EnemySpec = preload("res://resources/enemies/prism.tres")
const PULSE: EnemySpec = preload("res://resources/enemies/pulse.tres")
const ARCHITECT: EnemySpec = preload("res://resources/enemies/architect.tres")
const FLEET: Array[EnemySpec] = [SHOOTER,BURST,HEAVY,BOSS,SNIPER,PRISM,PULSE,ARCHITECT]
var enemies: Array[OrbitEnemy] = []
var rng: RandomNumberGenerator
var wave := 0
var pressure := 0
var boss_spec: EnemySpec = BOSS
var style := 0
var crowd := 3
var quota := 0
var spawned := 0
var serial := 0
var delay := 0.0
var cadence := 2.8
var speed := 1.0
var deck: Array = [0,1,4]
var lane := 0.0
var elite_group := false
var reserved := 0.0

func _init(_balance: GameBalance, random: RandomNumberGenerator) -> void:
	rng = random

func formation(roster: Array, count: int, limit: int, difficulty: int, spacing: float, velocity: float, variant: int) -> void:
	deck = roster
	quota = count
	crowd = limit
	pressure = difficulty
	cadence = spacing
	speed = velocity
	style = posmod(variant, 5)
	spawned = 0
	delay = 0
	elite_group = false
	wave = 0
	lane = rng.randf_range(-PI, PI)

func spawn(spec: EnemySpec, point: Vector2, elite: bool = false) -> OrbitEnemy:
	serial += 1
	var e := OrbitEnemy.new(spec, serial, point, 0.35)
	e.elite = elite
	e.max_health = spec.health * (1.0 + minf(0.85, pressure * 0.095)) * (2.4 if elite else 1.0)
	e.health = e.max_health
	e.rest = maxf(0.8, spec.cooldown * (1.0 - minf(0.32, pressure * 0.035))) + rng.randf_range(0.1, 0.8)
	enemies.append(e)
	return e

func champion(spec: EnemySpec, elite: bool) -> void:
	quota = 0
	wave = 3 if elite else 4
	boss_spec = spec
	spawn(spec, Vector2.from_angle(lane) * 380, elite)
	cue.emit(&"boss_entry", enemies.back().pos, spec.kind)

func completed() -> bool:
	return spawned >= quota and enemies.is_empty()

func tick(dt: float) -> void:
	delay -= dt
	reserved = maxf(0, reserved - dt)
	if spawned < quota and enemies.size() < crowd and delay <= 0:
		var idx := int(deck[spawned % deck.size()])
		var angle := lane + (spawned * (0.44 if style in [1,3] else 2.39996)) + rng.randf_range(-0.12, 0.12)
		spawn(FLEET[idx], Vector2.from_angle(angle) * (425 + spawned % 3 * 12))
		spawned += 1
		delay = cadence * (0.58 if style == 3 and spawned % 3 else 1.0)
	for i: int in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if e.health <= 0:
			enemies.remove_at(i)
			continue
		e.flash = maxf(0, e.flash - dt)
		e.weak_left = maxf(0, e.weak_left - dt)
		e.slow_left = maxf(0, e.slow_left - dt)
		e.entry = maxf(0, e.entry - dt)
		if e.entry > 0: continue
		var step := dt * (0.48 if e.slow_left > 0 else 1.0)
		var kind := e.spec.kind
		var travel := 3.0 if e.spec.boss else e.spec.advance
		if e.warning <= 0.0:
			e.radius = maxf(150 if not e.spec.boss else 305, e.radius - travel * step)
			e.angle += (1 if e.id % 2 else -1) * e.spec.orbit_speed * step * (1.0 + 0.22 * e.phase)
			e.pos = Vector2.from_angle(e.angle) * e.radius
		if e.warning > 0:
			e.warning -= step
			if e.warning <= 0: _attack(e)
		elif e.rest > 0:
			e.rest -= step
		elif reserved <= 0:
			e.warning_length = maxf(0.65, e.spec.warning - e.phase * 0.06)
			e.warning = e.warning_length
			e.port = 0.24 if (e.spec == ARCHITECT or e.elite) and (e.attacks % 2) else 0.0
			e.pattern_kind = e.spec.energy if not e.spec.boss else (style + e.phase + e.attacks) % 4
			reserved = e.warning_length + maxf(0.32, 0.80 - pressure * 0.055)
			cue.emit(&"warning", e.pos, kind)

func _attack(e: OrbitEnemy) -> void:
	var kind := e.pattern_kind
	var count := 1
	if e.spec.boss:
		count = 2 + int(e.phase == 2) if style in [1,2] or e.spec == ARCHITECT else 1 + int(e.phase > 0)
	elif e.elite or e.spec == BURST:
		count = 2
	for i: int in range(count):
		var angle := e.angle + e.port + (i - (count - 1) * 0.5) * (0.32 if style == 2 else 0.14)
		var origin := Vector2.from_angle(angle) * e.radius
		spawn_bolt.emit(origin, kind, (235.0 + 16.0 * kind + (85.0 if e.spec == SNIPER else 0.0)) * speed, e.spec.impact_damage)
	e.attacks += 1
	e.weak_left = 1.65 if e.spec.boss else 0.95
	if e.spec.boss and style in [3,4]: e.angle += (0.32 if style == 3 else -0.48)
	e.rest = maxf(0.95, e.spec.cooldown / (1.0 + 0.065 * pressure + 0.14 * e.phase))

func strike(e: OrbitEnemy, raw: float, critical: bool, focused: bool, piercing: bool = false) -> void:
	if e == null or e.health <= 0: return
	var multiplier := 1.0
	if e.spec == HEAVY and not piercing: multiplier = 0.72
	if e.spec == PRISM or e.spec.boss:
		multiplier = (1.55 if focused else 1.15) if e.weak_left > 0 else (0.8 if piercing or focused else 0.58)
	if e.spec.boss and e.guard!=null and e.guard.health>0: multiplier *= 0.12
	var damage := raw * multiplier
	if e.spec.boss:
		# The next phase requires its telegraphed exposure. Escorts can be targeted during the wind-up.
		var boundary := [0.66,0.32,0.0]
		var floor_hp := e.max_health*float(boundary[e.phase])
		if e.weak_left<=0.0 or (e.guard!=null and e.guard.health>0):
			damage=minf(damage,maxf(0,e.health-floor_hp-0.1))
		elif e.phase<2:
			damage=minf(damage,maxf(0,e.health-floor_hp+0.1))
	if damage<=0.0001: return
	e.health = maxf(0, e.health - damage)
	e.flash = 0.12
	hit.emit(e, damage, critical)
	if e.health <= 0:
		destroyed.emit(e)
	elif e.spec.boss:
		var phase := int(e.health < e.max_health * 0.66) + int(e.health < e.max_health * 0.32)
		if phase > e.phase:
			e.phase = phase
			e.weak_left = 0.0
			e.rest = 0.65
			e.warning = 0.0
			var type := PRISM if e.spec==ARCHITECT else (BURST if style%2==0 else SNIPER)
			e.guard = spawn(type,Vector2.from_angle(e.angle+0.62*(1 if phase==1 else -1))*333)
			e.guard.rest = 0.4
			e.angle += (0.5 if e.spec == BOSS else -0.75)
			cue.emit(&"boss_phase", e.pos, phase + 1)
