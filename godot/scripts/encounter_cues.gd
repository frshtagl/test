extends AudioStreamPlayer
## Original two-note UI sounds synthesized once per scene. Never gates gameplay.

const SAMPLE_RATE: int = 24000

var muted: bool = false
var has_focus: bool = true
var _last_event: int = 0
var _wave_sound: AudioStreamWAV
var _upgrade_sound: AudioStreamWAV


func _ready() -> void:
	volume_db = -12.0
	_wave_sound = build_sound(false)
	_upgrade_sound = build_sound(true)


func _exit_tree() -> void:
	stop()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		stop()


func set_focused(value: bool) -> void:
	has_focus = value
	if not has_focus:
		stop()


func play_event(wave: int, is_upgrade: bool) -> bool:
	if wave < 1:
		return false
	var event_id: int = wave * 2 + int(is_upgrade)
	if event_id <= _last_event:
		return false
	_last_event = event_id
	if muted or not has_focus:
		return false
	# Retire the previous short cue before replacing its stream.
	if playing:
		stop()
	stream = _upgrade_sound if is_upgrade else _wave_sound
	play()
	return true


static func build_sound(is_upgrade: bool) -> AudioStreamWAV:
	var frequencies: Vector2 = Vector2(392.0, 587.33) if is_upgrade else Vector2(246.94, 329.63)
	var duration: float = 0.31 if is_upgrade else 0.26
	var note_length: float = 0.125 if is_upgrade else 0.105
	var second_start: float = 0.153 if is_upgrade else 0.124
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
