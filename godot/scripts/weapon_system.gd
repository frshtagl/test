extends RefCounted
class_name ArenaZeroWeaponSystem

const WEAPON_PROFILES: Dictionary = {
	"arc": {
		"label": "ARC RIFLE",
		"damage": 29.0,
		"fire_interval": 0.145,
		"range": 72.0,
		"magazine_size": 30,
		"reserve_size": 120,
		"reload_duration": 1.55
	},
	"breach": {
		"label": "BREACH-7",
		"damage": 13.0,
		"fire_interval": 0.65,
		"range": 27.0,
		"magazine_size": 7,
		"reserve_size": 28,
		"reload_duration": 2.05
	},
	"longshot": {
		"label": "LONGSHOT",
		"damage": 105.0,
		"fire_interval": 0.85,
		"range": 110.0,
		"magazine_size": 5,
		"reserve_size": 20,
		"reload_duration": 2.35
	}
}

var active_weapon_id: String = "arc"
var magazines: Dictionary = {}
var reserves: Dictionary = {}
var cooldown_remaining: float = 0.0
var reload_remaining: float = 0.0


func _init() -> void:
	for weapon_id in WEAPON_PROFILES.keys():
		var profile: Dictionary = WEAPON_PROFILES[weapon_id]
		magazines[weapon_id] = int(profile["magazine_size"])
		reserves[weapon_id] = int(profile["reserve_size"])


func tick(delta: float) -> void:
	var safe_delta: float = maxf(0.0, delta)
	cooldown_remaining = maxf(0.0, cooldown_remaining - safe_delta)

	if reload_remaining > 0.0:
		reload_remaining = maxf(0.0, reload_remaining - safe_delta)
		if is_zero_approx(reload_remaining):
			_finish_reload()


func try_fire() -> bool:
	if reload_remaining > 0.0 or cooldown_remaining > 0.0:
		return false

	var current_ammo: int = int(magazines.get(active_weapon_id, 0))
	if current_ammo <= 0:
		return false

	magazines[active_weapon_id] = current_ammo - 1
	var profile: Dictionary = get_active_profile()
	cooldown_remaining = float(profile["fire_interval"])
	return true


func begin_reload() -> bool:
	if reload_remaining > 0.0:
		return false

	var profile: Dictionary = get_active_profile()
	var missing: int = int(profile["magazine_size"]) - get_current_magazine()
	if missing <= 0 or get_current_reserve() <= 0:
		return false

	reload_remaining = float(profile["reload_duration"])
	return true


func switch_weapon(weapon_id: String) -> bool:
	if not WEAPON_PROFILES.has(weapon_id) or weapon_id == active_weapon_id:
		return false

	active_weapon_id = weapon_id
	cooldown_remaining = 0.0
	reload_remaining = 0.0
	return true


func switch_next() -> void:
	var ids: Array = WEAPON_PROFILES.keys()
	var current_index: int = ids.find(active_weapon_id)
	var next_index: int = (current_index + 1) % ids.size()
	switch_weapon(str(ids[next_index]))


func get_active_profile() -> Dictionary:
	return WEAPON_PROFILES[active_weapon_id]


func get_current_magazine() -> int:
	return int(magazines.get(active_weapon_id, 0))


func get_current_reserve() -> int:
	return int(reserves.get(active_weapon_id, 0))


func get_active_weapon_id() -> String:
	return active_weapon_id


func reset() -> void:
	active_weapon_id = "arc"
	cooldown_remaining = 0.0
	reload_remaining = 0.0
	for weapon_id in WEAPON_PROFILES.keys():
		var profile: Dictionary = WEAPON_PROFILES[weapon_id]
		magazines[weapon_id] = int(profile["magazine_size"])
		reserves[weapon_id] = int(profile["reserve_size"])


func _finish_reload() -> void:
	var profile: Dictionary = get_active_profile()
	var missing: int = int(profile["magazine_size"]) - get_current_magazine()
	var transfer: int = mini(missing, get_current_reserve())
	magazines[active_weapon_id] = get_current_magazine() + transfer
	reserves[active_weapon_id] = get_current_reserve() - transfer
	reload_remaining = 0.0
