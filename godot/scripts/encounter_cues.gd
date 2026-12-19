extends AudioStreamPlayer
## Original two-note UI sounds synthesized once per scene. Never gates gameplay.

const SAMPLE_RATE: int = 24000

var muted: bool = false
var has_focus: bool = true
var _last_event: int = 0
var _wave_sound: AudioStreamWAV
var _upgrade_sound: AudioStreamWAV
var _reserve_sound: AudioStreamWAV
var _effects_player: AudioStreamPlayer
var _effects: Dictionary = {}


func _ready() -> void:
	volume_db = -12.0
	_wave_sound = build_sound(false)
	_upgrade_sound = build_sound(true)
	_reserve_sound = build_reserve_sound()
	_effects_player = AudioStreamPlayer.new()
	_effects_player.name = "ActionFeedback"
	_effects_player.volume_db = -13.5
	add_child(_effects_player)
	for effect in ["rifle", "shotgun", "precision", "reload", "swap"]:
		_effects[effect] = build_effect(effect)


func _exit_tree() -> void:
	stop()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		_stop_all()


func set_focused(value: bool) -> void:
	has_focus = value
	if not has_focus:
		_stop_all()


func _stop_all() -> void:
	stop()
	if is_instance_valid(_effects_player):
		_effects_player.stop()


func play_effect(effect: String) -> bool:
	if muted or not has_focus or not _effects.has(effect):
		return false
	# One action voice keeps successive shots from stacking under wave cues.
	_effects_player.stop()
	_effects_player.stream = _effects[effect]
	_effects_player.play()
	return true


func play_event(wave: int, is_upgrade: bool) -> bool:
	return _play_once(wave, 2 if is_upgrade else 0, _upgrade_sound if is_upgrade else _wave_sound)


func play_reserve_alert(wave: int) -> bool:
	return _play_once(wave, 1, _reserve_sound)


func _play_once(wave: int, phase: int, cue: AudioStreamWAV) -> bool:
	if wave < 1 or cue == null:
		return false
	var event_id: int = wave * 3 + phase
	if event_id <= _last_event:
		return false
	_last_event = event_id
	if muted or not has_focus:
		return false
	# Retire the previous short cue before replacing its stream.
	if playing:
		stop()
	stream = cue
	play()
	return true


static func build_sound(is_upgrade: bool) -> AudioStreamWAV:
	var frequencies: Vector2 = Vector2(392.0, 587.33) if is_upgrade else Vector2(246.94, 329.63)
	var duration: float = 0.31 if is_upgrade else 0.26
	var note_length: float = 0.125 if is_upgrade else 0.105
	var second_start: float = 0.153 if is_upgrade else 0.124
	return _build_pair(frequencies, duration, note_length, second_start)


static func build_reserve_sound() -> AudioStreamWAV:
	return _build_pair(Vector2(293.66, 196.0), 0.39, 0.147, 0.176)


static func _build_pair(frequencies: Vector2, duration: float, note_length: float, second_start: float) -> AudioStreamWAV:
	var samples: int = roundi(duration * SAMPLE_RATE)
	var bytes := PackedByteArray()
	bytes.resize(samples * 2)
	for index in samples:
		var time: float = float(index) / SAMPLE_RATE
		var value := _tone(time, frequencies.x, note_length) + _tone(time - second_start, frequencies.y, note_length)
		bytes.encode_s16(index * 2, roundi(value * 12000.0))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = SAMPLE_RATE
	sample.data = bytes
	return sample


static func _tone(time: float, frequency: float, duration: float) -> float:
	if time < 0.0 or time >= duration:
		return 0.0
	var envelope: float = smoothstep(0.0, 0.012, time) * (1.0 - smoothstep(duration * 0.36, duration, time))
	var phase: float = TAU * frequency * time
	return envelope * (0.72 * sin(phase) + 0.13 * sin(phase * 2.0))


static func build_effect(effect: String) -> AudioStreamWAV:
	# Original arcade sounds. Harmonics above 250 Hz stay audible on phone speakers.
	var length: float = 0.10 if effect in ["swap", "reload"] else 0.14
	var start_hz: float = float({"rifle": 730.0, "shotgun": 460.0, "precision": 1190.0, "reload": 920.0, "swap": 1320.0}.get(effect, 600.0))
	var finish_hz: float = 250.0 if effect == "shotgun" else start_hz * 0.54
	var n: int = roundi(length * SAMPLE_RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 79213
	var phase: float = 0.0
	var prior_noise: float = 0.0
	for i in n:
		var t: float = float(i) / SAMPLE_RATE
		var u: float = t / length
		var hz: float = lerpf(start_hz, finish_hz, ease(u, 0.6))
		phase += TAU * hz / SAMPLE_RATE
		var noise: float = rng.randf_range(-1.0, 1.0)
		var edge: float = noise - prior_noise
		prior_noise = noise
		var amp: float = smoothstep(0.0, 0.004, t) * (1.0 - smoothstep(0.37, 0.93, u))
		var transient: float = edge * exp(-u * 15.0) * (0.34 if effect == "shotgun" else 0.19)
		var voice: float = sin(phase) * 0.49 + sin(phase * 1.51) * 0.19
		if effect in ["swap", "reload"]:
			voice *= maxf(exp(-u * 18.0), exp(-absf(u - 0.42) * 25.0))
		bytes.encode_s16(i * 2, roundi(clampf((voice + transient) * amp, -1.0, 1.0) * 15000.0))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = SAMPLE_RATE
	sample.data = bytes
	return sample
