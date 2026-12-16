extends RefCounted
## A single local best-wave integer, not a checkpoint or a leaderboard.

const DEFAULT_PATH: String = "user://arena-zero-best-wave.dat"
const VERSION: String = "AZ1"
const MAX_WAVE: int = 999999

var best_wave: int = 0
var saved_wave: int = 0
var _file_path: String


func _init(file_path: String = DEFAULT_PATH) -> void:
	_file_path = file_path
	if _file_path.is_empty():
		return
	var file := FileAccess.open(_file_path, FileAccess.READ)
	# Reject oversized, partial, and unsupported records without blocking launch.
	if file == null or file.get_length() > 11:
		return
	var text: String = file.get_as_text()
	var parts: PackedStringArray = text.split("\n")
	if parts.size() != 3 or parts[0] != VERSION or not parts[1].is_valid_int() or not parts[2].is_empty():
		return
	var wave: int = parts[1].to_int()
	if wave > 0 and wave <= MAX_WAVE and parts[1] == str(wave):
		best_wave = wave
		saved_wave = wave


func record_clear(wave: int) -> bool:
	if wave < 1 or wave > MAX_WAVE:
		return false
	var improved: bool = wave > best_wave
	best_wave = maxi(best_wave, wave)
	if best_wave > saved_wave and _save_best():
		saved_wave = best_wave
	return improved


func _save_best() -> bool:
	if _file_path.is_empty():
		return false
	var temporary: String = _file_path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("%s\n%d\n" % [VERSION, best_wave])
	file.flush()
	var error := file.get_error()
	file.close()
	var temporary_absolute: String = ProjectSettings.globalize_path(temporary)
	if error == OK and DirAccess.rename_absolute(temporary_absolute, ProjectSettings.globalize_path(_file_path)) == OK:
		return true
	DirAccess.remove_absolute(temporary_absolute)
	return false
