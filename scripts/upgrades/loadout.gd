class_name Loadout
extends RefCounted

const CATALOG: Array[UpgradeSpec] = [
	preload("res://resources/upgrades/ricochet.tres"), preload("res://resources/upgrades/split.tres"),
	preload("res://resources/upgrades/fusion.tres"), preload("res://resources/upgrades/overcharge.tres"),
	preload("res://resources/upgrades/chain.tres"), preload("res://resources/upgrades/echo.tres"),
	preload("res://resources/upgrades/nova.tres"), preload("res://resources/upgrades/capacitor.tres")
]
const RANK_LIMIT := 2
var ranks: Dictionary[StringName, int] = {}

class Volley:
	var bounces: int = 0
	var split_pierces: int = -1
	var fuse_at: int = 0
	var pierces: int = 0
	var pulse: float = 0.0
	var jump_range := 0.0
	var echo_delay := 0.0
	var echo_fraction := 0.0
	var timely := false
	var hits := 0
	var first_target := -1
	var multi_hit := false
	var deaths := 0
	var live := 0
	var awarded := false

func options(rng: RandomNumberGenerator) -> Array[UpgradeSpec]:
	var pool: Array[UpgradeSpec] = []
	for spec: UpgradeSpec in CATALOG:
		if rank_of(spec.key) < RANK_LIMIT:
			pool.append(spec)
	var result: Array[UpgradeSpec] = []
	while not pool.is_empty() and result.size() < 3:
		var index := rng.randi_range(0, pool.size() - 1)
		result.append(pool[index])
		pool.remove_at(index)
	return result

func rank_of(key: StringName) -> int:
	return ranks.get(key, 0)

func install(spec: UpgradeSpec) -> void:
	ranks[spec.key] = mini(RANK_LIMIT, rank_of(spec.key) + 1)

func configure(fill: float) -> Volley:
	var volley := Volley.new()
	for spec: UpgradeSpec in CATALOG:
		var rank := rank_of(spec.key) - 1
		if rank < 0:
			continue
		volley.jump_range = maxf(volley.jump_range, spec.jump_range[rank])
		volley.echo_delay = maxf(volley.echo_delay, spec.echo_delay[rank])
		volley.echo_fraction = maxf(volley.echo_fraction, spec.echo_fraction[rank])
		volley.bounces = maxi(volley.bounces, spec.bounces[rank])
		volley.split_pierces = maxi(volley.split_pierces, spec.split_pierces[rank])
		if spec.fusion_threshold[rank] > 0:
			volley.fuse_at = spec.fusion_threshold[rank]
			volley.pierces = spec.fusion_pierces[rank]
		if fill >= spec.pulse_fraction[rank]:
			volley.pulse = maxf(volley.pulse, spec.pulse_radius[rank])
	return volley

func extra_capacity() -> int:
	var rank := rank_of(&"capacitor")
	return CATALOG[7].extra_slots[rank - 1] if rank else 0

func nova_range() -> float:
	var rank := rank_of(&"nova")
	return CATALOG[6].nova_radius[rank - 1] if rank else 0.0
