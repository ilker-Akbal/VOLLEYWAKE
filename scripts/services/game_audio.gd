class_name GameAudio
extends Node

const SOUNDS := {
	&"commander_break": preload("res://assets/audio/combat/commander_break.wav"),
	&"pulse": preload("res://assets/audio/combat/pulse.wav"),
	&"gatling": preload("res://assets/audio/combat/gatling.wav"),
	&"railgun": preload("res://assets/audio/combat/railgun.wav"),
	&"missiles": preload("res://assets/audio/combat/missiles.wav"),
	&"tesla": preload("res://assets/audio/combat/tesla.wav"),
	&"plasma": preload("res://assets/audio/combat/plasma.wav"),
	&"frost": preload("res://assets/audio/combat/frost.wav"),
	&"scatter": preload("res://assets/audio/combat/scatter.wav"),
	&"beam": preload("res://assets/audio/combat/beam.wav"),
	&"drone_gun": preload("res://assets/audio/combat/drone_gun.wav"),
	&"contact_light": preload("res://assets/audio/combat/contact_light.wav"),
	&"contact_heavy": preload("res://assets/audio/combat/contact_heavy.wav"),
	&"armor_crack": preload("res://assets/audio/combat/armor_crack.wav"),
	&"weak_contact": preload("res://assets/audio/combat/weak_contact.wav"),
	&"perfect_catch": preload("res://assets/audio/perfect_catch.wav"),
	&"perfect_return": preload("res://assets/audio/perfect_return.wav"),
	&"reaction": preload("res://assets/audio/reaction.wav"),
	&"heavy_catch": preload("res://assets/audio/heavy_catch.wav"),
	&"prism_catch": preload("res://assets/audio/prism_catch.wav"),
	&"pulse_catch": preload("res://assets/audio/pulse_catch.wav"),
	&"prism_fire": preload("res://assets/audio/prism_fire.wav"),
	&"pulse_fire": preload("res://assets/audio/pulse_fire.wav"),
	&"warning": preload("res://assets/audio/warning.wav"),
	&"boss_entry": preload("res://assets/audio/boss_entry.wav"),
	&"boss_phase": preload("res://assets/audio/boss_phase.wav"),
	&"nova": preload("res://assets/audio/nova.wav"),
	&"catch": preload("res://assets/audio/catch.wav"), &"full": preload("res://assets/audio/full.wav"),
	&"fire": preload("res://assets/audio/fire.wav"), &"hit": preload("res://assets/audio/hit.wav"),
	&"destroy": preload("res://assets/audio/destroy.wav"), &"hurt": preload("res://assets/audio/hurt.wav"),
	&"upgrade": preload("res://assets/audio/upgrade.wav"), &"combo": preload("res://assets/audio/combo.wav"),
	&"victory": preload("res://assets/audio/victory.wav"), &"menu": preload("res://assets/audio/menu.wav"),
	&"wave": preload("res://assets/audio/wave.wav")
}
const TRACK: AudioStreamWAV = preload("res://assets/audio/orbit.wav")
const DRIVE: AudioStreamWAV = preload("res://assets/audio/orbit_drive.wav")
var preview_player := AudioStreamPlayer.new()
var preview_id := ""

func preview_costume(id: String) -> void:
	if id == preview_id: return
	stop_preview()
	preview_id = id
	if id.is_empty() or sfx_gain <= 0 or AudioServer.is_bus_mute(0) or AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")): return
	preview_player.stream = load("res://assets/audio/themes/%s_perfect_return.wav" % id) if MetaCatalog.theme(id)>=0 else SOUNDS[&"perfect_return"]
	preview_player.play()

func stop_preview() -> void:
	preview_player.stop()
	preview_player.stream = null
	preview_id = ""

var costume_core := ""
var costume_sounds: Dictionary = {}

func set_theme(core_id: String) -> void:
	if core_id == costume_core: return
	costume_core = core_id
	costume_sounds.clear()
	if MetaCatalog.theme(core_id) < 0: return
	for key: StringName in PremiumArt.EVENTS:
		var path := "res://assets/audio/themes/%s_%s.wav" % [core_id,PremiumArt.SOUND_ASSETS[key]]
		costume_sounds[key] = load(path) as AudioStreamWAV

var layers := AudioStreamSynchronized.new()
var world_drive := 0.2

func set_world(world: Dictionary) -> void:
	music.pitch_scale = float(world.pitch)
	world_drive = float(world.drive)

var intensity := 0.0
var drive_gain := 0.0
var warning_duck := 0.0
var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var priorities: Array[int] = []
var last_played: Dictionary[StringName, int] = {}
var sfx_gain: float = 0.8
var music_gain: float = 0.55
var audible: bool = false

func _ready() -> void:
	preview_player.bus = &"Effects"
	add_child(preview_player)
	layers.stream_count = 2
	var tracks: Array[AudioStreamWAV] = [TRACK, DRIVE]
	for i: int in range(tracks.size()):
		var loop := tracks[i].duplicate() as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		layers.set_sync_stream(i, loop)
	layers.set_sync_stream_volume(1, -72.0)
	music.stream = layers
	music.bus = &"Music"
	add_child(music)
	for i: int in range(8):
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Effects"
		voices.append(voice)
		priorities.append(0)
		add_child(voice)
	set_gains(music_gain, sfx_gain)
	audible = DisplayServer.get_name() != "headless"
	if audible:
		music.play()

func _process(delta: float) -> void:
	if not audible or music.stream_paused:
		return
	warning_duck = maxf(0, warning_duck - delta)
	var target := (world_drive + intensity * 0.6) * (0.15 if warning_duck > 0 else 0.66)
	drive_gain = move_toward(drive_gain, target, delta * (3.5 if warning_duck > 0 else 0.9))
	layers.set_sync_stream_volume(1, linear_to_db(maxf(0.00025, drive_gain)))

func _exit_tree() -> void:
	stop_preview()
	music.stop()
	music.stream = null
	for voice: AudioStreamPlayer in voices:
		voice.stop()
		voice.stream = null

func set_gains(track: float, sounds: float) -> void:
	music_gain = track
	sfx_gain = sounds
	if sounds <= 0: preview_player.stop()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), linear_to_db(maxf(0.0001, track * 0.64)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Effects"), linear_to_db(maxf(0.0001, sounds * 0.47)))

func play_event(event: StringName, amount: int = 0) -> void:
	var key: StringName = {&"melee_strike":&"heavy_catch",&"support":&"prism_fire",&"summon":&"pulse_fire",&"critical_hit":&"perfect_return",&"shield_contact":&"perfect_catch",&"level_clear":&"victory",&"blast":&"nova"}.get(event,event)
	if event==&"fire": key = StringName(ArsenalSpec.WEAPON_ORDER[clampi(amount,0,9)])
	elif event==&"destroy" and amount in [WaveDirector.BOSS.kind,WaveDirector.ARCHITECT.kind]: key = &"commander_break"
	elif event==&"hit": key = &"contact_heavy" if amount>=11 else &"contact_light"
	elif event==&"armor_break": key = &"armor_crack"
	if not audible or sfx_gain <= 0.0 or not SOUNDS.has(key):
		return
	if key == &"warning":
		warning_duck = 0.28
	var now := Time.get_ticks_msec()
	if now - last_played.get(key, -1000) < (85 if key in [&"contact_light",&"contact_heavy"] else 42):
		return
	var priority := 4 if key==&"commander_break" else 3 if key in [&"victory", &"hurt", &"upgrade", &"full", &"warning", &"reaction", &"perfect_catch", &"perfect_return", &"boss_entry", &"boss_phase"] else (1 if key in [&"contact_light",&"contact_heavy"] else 2)
	var slot := -1
	for i: int in range(voices.size()):
		if not voices[i].playing:
			slot = i
			break
		if priorities[i] < priority and (slot < 0 or priorities[i] < priorities[slot]):
			slot = i
	if slot < 0:
		return
	last_played[key] = now
	priorities[slot] = priority
	var voice := voices[slot]
	voice.stream = SOUNDS[key] if event==&"fire" or key==&"commander_break" else costume_sounds.get(event,SOUNDS[key])
	voice.pitch_scale = 0.94 + minf(0.38, amount * 0.048) if key == &"catch" else (0.78 if event == &"fusion_fire" else 1.0)
	if key == &"combo":
		voice.pitch_scale = 1.0 + mini(5, floori(amount / 5.0)) * 0.06
	elif key == &"warning" and amount == WaveDirector.SNIPER.kind:
		voice.pitch_scale = 1.38
	voice.play()
