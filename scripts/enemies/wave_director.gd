class_name WaveDirector
extends RefCounted

signal spawn_bolt(origin: Vector2, kind: int, speed_scale: float)
signal cue(key: StringName, at: Vector2, amount: int)
signal hit(enemy: OrbitEnemy, damage: int)
signal destroyed(enemy: OrbitEnemy)

const SHOOTER: EnemySpec = preload("res://resources/enemies/shooter.tres")
const BURST: EnemySpec = preload("res://resources/enemies/burst.tres")
const HEAVY: EnemySpec = preload("res://resources/enemies/heavy.tres")
const BOSS: EnemySpec = preload("res://resources/enemies/boss.tres")
const SNIPER: EnemySpec = preload("res://resources/enemies/sniper.tres")
const PRISM: EnemySpec = preload("res://resources/enemies/prism.tres")
const PULSE: EnemySpec = preload("res://resources/enemies/pulse.tres")
const ARCHITECT: EnemySpec = preload("res://resources/enemies/architect.tres")
const ENCOUNTERS := [[SHOOTER], [BURST, SHOOTER, SNIPER, SHOOTER],
	[HEAVY, PRISM, SHOOTER, SNIPER, BURST], [PULSE, PRISM, HEAVY, SNIPER, SHOOTER, BURST]]
const LANES := 12
var deck: Array[EnemySpec] = []
var boss_spec: EnemySpec = BOSS
var enemies: Array[OrbitEnemy] = []
var balance: GameBalance
var rng: RandomNumberGenerator
var pressure := 0
var pattern: StringName
var wave: int = 0
var next_spawn: float = 0.0
var reserved: float = 0.0
var serial: int = 0
var wave_spawns: int = 0

func _init(rules: GameBalance, random: RandomNumberGenerator) -> void:
	balance = rules
	rng = random
	boss_spec = ARCHITECT if posmod(rng.seed, 2) == 0 else BOSS

func spawn(spec: EnemySpec, point: Vector2) -> OrbitEnemy:
	serial += 1
	var enemy := OrbitEnemy.new(spec, serial, point, balance.entry_time)
	enemies.append(enemy)
	return enemy

func set_wave(index: int) -> void:
	deck.clear()
	wave = index
	wave_spawns = 0
	next_spawn = 0.0
	if wave == balance.wave_starts.size() - 1:
		enemies.clear()
		reserved = 0.0
		spawn(boss_spec, Vector2.from_angle(balance.boss_bearings[0]) * 398.0)
		cue.emit(&"boss_entry", enemies[0].pos, boss_spec.kind)

func relocate(enemy: OrbitEnemy, angle: float, duration: float) -> void:
	enemy.departure = enemy.pos.angle()
	enemy.destination = angle
	enemy.orbit_radius = enemy.pos.length()
	enemy.transit_duration = duration
	enemy.transit = duration
	enemy.remaining = 0
	enemy.warning = 0.0
	enemy.rest = duration + 0.10
	reserved = maxf(reserved, enemy.rest)

func tick(delta: float, training: bool, allow_attack: bool = true) -> void:
	next_spawn -= delta
	reserved = maxf(0.0, reserved - delta)
	if not training and wave < balance.crowd_limits.size() and next_spawn <= 0.0 and enemies.size() < balance.crowd_limits[wave]:
		_spawn_regular()
	for enemy: OrbitEnemy in enemies:
		if enemy.health <= 0:
			continue
		enemy.entry = maxf(0.0, enemy.entry - delta)
		enemy.flash = maxf(0.0, enemy.flash - delta)
		enemy.rest -= delta
		if enemy.transit > 0.0:
			enemy.transit = maxf(0.0, enemy.transit - delta)
			var t := smoothstep(0.0, 1.0, 1.0 - enemy.transit / enemy.transit_duration)
			enemy.pos = Vector2.from_angle(lerp_angle(enemy.departure, enemy.destination, t)) * enemy.orbit_radius
		if enemy.remaining > 0:
			enemy.warning = maxf(0.0, enemy.warning - delta)
			enemy.next_bolt -= delta
			if enemy.next_bolt <= 0.0:
				spawn_bolt.emit(shot_origin(enemy, enemy.pattern_count - enemy.remaining), enemy.pattern_kind, enemy.spec.speed_scale)
				enemy.remaining -= 1
				enemy.next_bolt += enemy.spec.burst_gap
				if enemy.remaining == 0:
					enemy.rest = enemy.spec.cooldown
					if enemy.spec == PULSE:
						# The ring carrier moves after firing. Lead the return or target its escort.
						relocate(enemy, enemy.pos.angle() + (0.34 if enemy.attacks % 2 else -0.34), 0.46)
						enemy.rest += enemy.spec.cooldown
	for i: int in range(enemies.size() - 1, -1, -1):
		if enemies[i].health <= 0:
			enemies.remove_at(i)
	if reserved <= 0.0 and allow_attack:
		var next: OrbitEnemy = null
		for enemy: OrbitEnemy in enemies:
			if enemy.entry <= 0.0 and enemy.rest <= 0.0 and enemy.remaining == 0 and (next == null or enemy.rest < next.rest):
				next = enemy
		if next != null:
			_prepare(next)

func _spawn_regular() -> void:
	var available := balance.wave_budgets[wave] + mini(3, pressure) - used_budget()
	if pattern == &"pair":
		if enemies.is_empty():
			var axis := Vector2.UP.rotated(rng.randf_range(-PI, PI))
			spawn(SHOOTER, axis * 360).health = 1
			spawn(SHOOTER, axis.rotated(0.22) * 370).health = 1
		next_spawn = 0.9
		return
	if available <= 0:
		next_spawn = 0.18
		return
	if deck.is_empty():
		match pattern:
			&"heavy", &"fusion": deck.assign([HEAVY, HEAVY, SHOOTER])
			&"prism": deck.assign([PRISM, PRISM, SHOOTER])
			&"precision": deck.assign([SNIPER, SHOOTER])
			_:
				deck.assign(ENCOUNTERS[wave])
				if pressure > 0 and wave >= 2:
					var specialists := [PRISM, PULSE, SNIPER, HEAVY]
					deck.append(specialists[pressure % specialists.size()])
		for i: int in range(deck.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swapped := deck[j]
			deck[j] = deck[i]
			deck[i] = swapped
	var spec := SHOOTER
	for i: int in range(deck.size()):
		if deck[i].threat_cost <= available:
			spec = deck[i]
			deck.remove_at(i)
			break
	var lane := rng.randi_range(0, LANES - 1) if serial > 0 else 0
	var location := Vector2.ZERO
	for attempt: int in range(LANES):
		var direction := Vector2.UP.rotated(TAU * float((lane + attempt) % LANES) / LANES)
		location = direction * Vector2(395, 434)
		var free := true
		for enemy: OrbitEnemy in enemies:
			if enemy.pos.distance_squared_to(location) < 115.0 * 115.0:
				free = false
				break
		if free:
			break
	spawn(spec, location)
	wave_spawns += 1
	next_spawn = balance.spawn_delays[wave] / (1.0 + 0.6 * pressure / (pressure + 5.0)) * rng.randf_range(1.0 - balance.rhythm_variation, 1.0 + balance.rhythm_variation)

func used_budget() -> int:
	var total := 0
	for enemy: OrbitEnemy in enemies:
		if enemy.health > 0:
			total += enemy.spec.threat_cost
	return total

func shot_origin(enemy: OrbitEnemy, index: int) -> Vector2:
	if enemy.spec == ARCHITECT:
		var offset := [-1.0, 1.0, 0.0]
		return enemy.pos.rotated(float(offset[index % 3]) * balance.architect_port_angle)
	if enemy.spec == PRISM:
		return enemy.pos.rotated(0.14 if index % 2 else -0.14)
	return enemy.pos

func _prepare(enemy: OrbitEnemy) -> void:
	var count := enemy.spec.burst_count
	var kind: int = enemy.spec.energy
	if enemy.spec.boss:
		var fraction := float(enemy.health) / enemy.spec.health
		var phase := int(fraction <= balance.boss_phase_health[0]) + int(fraction <= balance.boss_phase_health[1])
		if phase > enemy.phase:
			enemy.phase = phase
			var bearings := balance.architect_bearings if enemy.spec == ARCHITECT else balance.boss_bearings
			relocate(enemy, bearings[phase], balance.boss_transit)
			cue.emit(&"boss_phase", enemy.pos, phase + 1)
			return
		var heavy_pattern := enemy.attacks % 2 == 1
		kind = AmmoInventory.Energy.HEAVY if heavy_pattern else AmmoInventory.Energy.STANDARD
		count = balance.boss_heavy_salvos[enemy.phase] if heavy_pattern else balance.boss_standard_salvos[enemy.phase]
		if enemy.spec == ARCHITECT:
			var material := [AmmoInventory.Energy.PRISM, AmmoInventory.Energy.PULSE, AmmoInventory.Energy.HEAVY]
			kind = material[(enemy.attacks + enemy.phase) % material.size()]
			count = 3 if enemy.phase >= 1 else 2
	enemy.pattern_kind = kind
	enemy.pattern_count = count
	enemy.remaining = count
	enemy.warning = enemy.spec.warning
	enemy.next_bolt = enemy.warning
	enemy.attacks += 1
	if enemy.spec == SNIPER or enemy.spec.boss or enemy.spec == PULSE:
		cue.emit(&"warning", shot_origin(enemy, 0), enemy.spec.kind)
	# Reserve the arrival lane through the last bolt. A slower heavy cannot hide a second volley.
	reserved = enemy.warning + (count - 1) * enemy.spec.burst_gap + (enemy.pos.length() - balance.shield_radius) / (balance.inbound_speed[kind] * enemy.spec.speed_scale) + balance.shot_spacing[wave] / (1.0 + 0.9 * pressure / (pressure + 5.0))

func strike(enemy: OrbitEnemy, damage: int) -> void:
	if enemy.health <= 0:
		return
	enemy.health = maxi(0, enemy.health - damage)
	enemy.flash = 0.12
	hit.emit(enemy, damage)
	if enemy.health == 0:
		destroyed.emit(enemy)
