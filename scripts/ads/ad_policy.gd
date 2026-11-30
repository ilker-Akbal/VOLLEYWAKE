class_name AdPolicy
extends Resource

@export var gap_seconds := 120
@export var window_seconds := 1800
@export var window_limit := 3
@export var load_timeout := 18.0
@export var max_loads := 2
@export var retry_seconds := 4.0
@export var show_start_timeout := 12.0

static func developer_ads() -> bool:
	return OS.is_debug_build() and OS.has_feature("ad_test")

static func native_build() -> bool:
	if OS.get_name() == "iOS": return Engine.has_singleton("VolleyIOSAds") and bool(Engine.get_singleton("VolleyIOSAds").call("supported"))
	if OS.get_name() != "Android": return false
	if OS.has_feature("production_ads"): return not OS.is_debug_build() and Engine.has_singleton("GeriConsent")
	return developer_ads() or (not OS.is_debug_build() and OS.has_feature("release_verify"))

static func research_build() -> bool:
	return OS.has_feature("editor") or OS.has_feature("research")

func eligible(data: Dictionary, run_id: String, now: int) -> bool:
	var last_interstitial := int(data.get("interstitial_time",0))
	if last_interstitial > 0 and now < last_interstitial + gap_seconds: return false
	var r: Dictionary = data.receipt
	if data.runs < 2 or r.get("id") != run_id or not r.get("natural", false) or int(r.get("base",0)) < 1:
		return false
	if not String(r.get("bonus","")).is_empty() or now < int(data.ad_clock):
		return false
	var count := 0
	for tx: Dictionary in data.ad_transactions.values():
		if tx.run == run_id: return false
		var age := now - int(tx.time)
		if tx.get("failed", false): continue
		if age < gap_seconds: return false
		if age < window_seconds: count += 1
	return count < window_limit

func bonus(base: int, platform: String = OS.get_name()) -> int:
	if platform == "iOS" and base > 0: return MetaCatalog.RULES.future_bonus_cap
	return clampi(base, 0, MetaCatalog.RULES.future_bonus_cap)
