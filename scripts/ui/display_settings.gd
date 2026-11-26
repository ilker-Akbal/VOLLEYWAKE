class_name DisplaySettings
extends RefCounted

static func rates(refresh: float) -> Array[String]:
	var choices: Array[String] = ["auto", "30", "60"]
	if refresh >= 119.0: choices.append("120")
	return choices

static func target(preference: String, quality: String, hz: float, mobile: bool, desktop_cap: int) -> int:
	if preference == "default": return 60 if mobile else desktop_cap
	if preference == "30": return 30
	if hz >= 119.0 and (preference == "120" or (preference == "auto" and quality == "high")): return 120
	return 60

static func next(value: String, choices: Array) -> String:
	return choices[(choices.find(value) + 1) % choices.size()]
