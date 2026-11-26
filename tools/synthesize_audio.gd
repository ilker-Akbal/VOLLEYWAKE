extends SceneTree

# Offline asset authoring. The game streams the resulting WAVs.
const RATE := 24000
const BEAT := 0.48
const EVENTS := {
	"catch": [740, 1480, 0.14], "full": [660, 1320, 0.36], "fire": [760, 94, 0.26],
	"hit": [290, 95, 0.11], "destroy": [170, 43, 0.36], "hurt": [215, 64, 0.32],
	"upgrade": [440, 1320, 0.48], "combo": [554, 1109, 0.33], "victory": [392, 1568, 1.05],
	"perfect_catch": [932, 1864, 0.19], "perfect_return": [622, 1244, 0.28], "reaction": [392, 1047, 0.37],
	"prism_fire": [1080, 230, 0.23], "pulse_fire": [252, 74, 0.28], "heavy_catch": [390, 740, 0.15],
	"prism_catch": [790, 1568, 0.15], "pulse_catch": [310, 620, 0.20], "warning": [720, 510, 0.16],
	"boss_entry": [131, 262, 0.55], "boss_phase": [196, 523, 0.43], "nova": [510, 122, 0.29],
	"menu": [590, 810, 0.082], "wave": [174, 349, 0.45]
}
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed = 19481
	var folder := ProjectSettings.globalize_path("res://assets/audio")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	for key: String in EVENTS:
		if not _effect(folder, key, EVENTS[key]):
			quit(1)
			return
	quit(0 if _music(folder) else 1)

func _effect(folder: String, key: String, params: Array) -> bool:
	var duration: float = params[2]
	var samples := PackedByteArray()
	var count := roundi(duration * RATE)
	samples.resize(count * 2)
	var phase := 0.0
	var noise := 0.0
	for i: int in range(count):
		var t := float(i) / RATE
		var x := t / duration
		var freq := lerpf(params[0], params[1], x)
		var volume := exp(-3.3 * x)
		var grain := 0.02
		match key:
			"full", "upgrade", "combo", "victory", "perfect_catch", "perfect_return", "reaction", "boss_phase", "boss_entry":
				var notes := [0, 4, 7, 12]
				var step := mini(3, floori(x * 4.0))
				freq = float(params[0]) * pow(2.0, float(notes[step]) / 12.0)
				volume *= 0.72 + 0.28 * exp(-fmod(x * 4.0, 1.0) * 5.0)
			"prism_fire", "prism_catch":
				freq *= 1.0 + 0.08 * sin(t * 92)
			"pulse_fire", "pulse_catch", "warning", "nova":
				volume *= 0.55 + 0.45 * cos(TAU * x * 2.0)
			"fire", "destroy", "hit", "hurt":
				freq = lerpf(params[1], params[0], exp(-x * 6.0))
				grain = 0.43 if key in ["fire", "destroy"] else 0.24
		phase += TAU * freq / RATE
		noise = lerpf(noise, rng.randf_range(-1.0, 1.0), 0.33)
		var tone := sin(phase) * 0.71 + sin(phase * 2.002) * 0.20 + sin(phase * 3.01) * 0.09
		var env := minf(1.0, t / 0.004) * minf(1.0, (duration - t) / 0.022) * volume
		samples.encode_s16(i * 2, roundi((tone * (1.0 - grain) + noise * grain) * env * 20500.0))
	return _write(folder.path_join(key), samples)

func _music(folder: String) -> bool:
	var samples := PackedByteArray()
	var count := roundi(BEAT * 32 * RATE)
	samples.resize(count * 2)
	var stem := PackedByteArray()
	stem.resize(count * 2)
	var roots := [45, 41, 48, 43]
	var steps := [0, 7, 12, 3, 7, 15, 10, 7]
	var noise := 0.0
	for i: int in range(count):
		var t := float(i) / RATE
		var beat := t / BEAT
		var bar := floori(beat / 8.0)
		var root_note: int = roots[bar]
		var hz := 440.0 * pow(2.0, (root_note - 69) / 12.0)
		var local := fmod(t, BEAT * 8.0)
		var pad_env := minf(1.0, local * 3.0) * minf(1.0, (BEAT * 8.0 - local) * 2.0)
		var pad := (sin(TAU * hz * local) + 0.43 * sin(TAU * hz * 1.498 * local + 0.14 * sin(local * 2.0))) * 0.18 * pad_env
		var note := floori(beat * 2.0)
		var flash_time := fmod(t, BEAT / 2.0)
		var arp_hz := hz * 2.0 * pow(2.0, float(steps[note % 8]) / 12.0)
		var arp := sin(TAU * arp_hz * flash_time + 0.52 * sin(TAU * arp_hz * 2.0 * flash_time))
		arp *= 0.15 * exp(-flash_time * 18.0) * minf(1.0, flash_time * 180.0)
		var kick_time := fmod(t, BEAT * 2.0)
		var kick := 0.23 * exp(-kick_time * 12.0) * sin(TAU * (47.0 * kick_time + 2.0 * (1.0 - exp(-kick_time * 25.0))))
		var hat_time := fmod(t + BEAT * 0.5, BEAT)
		var next_noise := rng.randf_range(-1.0, 1.0)
		var hat := (next_noise - noise) * exp(-hat_time * 70.0) * 0.033
		noise = next_noise
		var seam := minf(1.0, minf(t, float(count - i) / RATE) * 80.0)
		samples.encode_s16(i * 2, roundi((pad + arp + kick + hat) * seam * 26500.0))
		var offbeat := fmod(t, BEAT * 0.5)
		var sub := sin(TAU * hz * local) * exp(-offbeat * 19.0)
		var click := sin(TAU * arp_hz * offbeat) * exp(-offbeat * 32.0)
		stem.encode_s16(i * 2, roundi((sub * 0.43 + click * 0.13) * minf(1, offbeat * 170) * seam * 21500))
	return _write(folder.path_join("orbit"), samples) and _write(folder.path_join("orbit_drive"), stem)

func _write(path: String, samples: PackedByteArray) -> bool:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = samples
	return stream.save_to_wav(path + ".wav") == OK
