extends RefCounted
class_name ArenaZeroWeaponSystem

const STATUS_READY: String = "ready"
const STATUS_FIRING: String = "firing"
const STATUS_RELOADING: String = "reloading"
const STATUS_SWAPPING: String = "swapping"

const WEAPON_ORDER: Array[String] = ["rifle", "shotgun", "precision"]

const WEAPON_PROFILES: Dictionary = {
	"rifle": {
		"label": "ARC RIFLE",
		"short_label": "RIFLE",
		"damage": 29.0,
		"rate_ms": 145.0,
		"reload_ms": 1200.0,
		"magazine_size": 30,
		"pellets": 1,
		"spread_radians": 0.012,
		"range": 72.0,
		"projectile_speed": 64.0,
		"recoil": 0.014,
		"ads_fov": 58.0,
		"color": Color(0.31, 0.90, 0.95),
		"description": "CONTROLLED // FULL AUTO"
	},
	"shotgun": {
		"label": "BREACH-7",
		"short_label": "SHOTGUN",
		"damage": 13.0,
		"rate_ms": 650.0,
		"reload_ms": 1550.0,
		"magazine_size": 8,
		"pellets": 7,
		"spread_radians": 0.105,
		"range": 27.0,
		"projectile_speed": 48.0,
		"recoil": 0.052,
		"ads_fov": 62.0,
		"color": Color(1.0, 0.68, 0.38),
		"description": "7-PELLET // CLOSE RANGE"
	},
	"precision": {
		"label": "LONGSHOT",
		"short_label": "PRECISION",
		"damage": 105.0,
		"rate_ms": 850.0,
		"reload_ms": 1700.0,
		"magazine_size": 6,
		"pellets": 1,
		"spread_radians": 0.002,
		"range": 110.0,
		"projectile_speed": 95.0,
		"recoil": 0.038,
		"ads_fov": 43.0,
		"color": Color(0.73, 0.60, 1.0),
		"description": "HIGH IMPACT // SLOW FIRE"
	}
}

var definitions: Dictionary = WEAPON_PROFILES
var ids: Array[String] = WEAPON_ORDER.duplicate()
var active_id: String = "rifle"
var magazines: Dictionary = {}
var reserves: Dictionary = {}
var capacities: Dictionary = {}
var status: String = STATUS_READY
var cooldown_remaining: float = 0.0
var reload_remaining: float = 0.0
var swap_remaining: float = 0.0
var pending_weapon_id: String = ""
var last_shot_at: float = -INF


func _init(reserve_multiplier: float = 4.0) -> void:
	var multiplier: float = maxf(0.0, reserve_multiplier)
	for weapon_id in ids:
		var profile: Dictionary = definitions[weapon_id]
		var capacity: int = int(profile["magazine_size"])
		capacities[weapon_id] = capacity
		magazines[weapon_id] = capacity
		reserves[weapon_id] = int(floor(float(capacity) * multiplier))


func try_fire(fire_rate_multiplier: float = 1.0) -> bool:
	if status == STATUS_RELOADING or status == STATUS_SWAPPING:
		return false
	if cooldown_remaining > 0.0 or get_current_magazine() <= 0:
		return false

	var multiplier: float = maxf(0.05, fire_rate_multiplier)
	magazines[active_id] = get_current_magazine() - 1
	var profile: Dictionary = get_active_profile()
	cooldown_remaining = float(profile["rate_ms"]) / 1000.0 / multiplier
	status = STATUS_FIRING
	return true


func begin_reload(capacity: int = -1, reload_speed_multiplier: float = 1.0) -> bool:
	if status == STATUS_RELOADING or status == STATUS_SWAPPING:
		return false

	if capacity > 0:
		capacities[active_id] = maxi(1, capacity)

	if get_current_magazine() >= get_current_capacity() or get_current_reserve() <= 0:
		return false

	var multiplier: float = maxf(0.05, reload_speed_multiplier)
	var profile: Dictionary = get_active_profile()
	status = STATUS_RELOADING
	cooldown_remaining = 0.0
	reload_remaining = float(profile["reload_ms"]) / 1000.0 / multiplier
	return true


func cancel_reload() -> bool:
	if status != STATUS_RELOADING:
		return false
	status = STATUS_READY
	reload_remaining = 0.0
	return true


func request_weapon_swap(weapon_id: String) -> bool:
	if not ids.has(weapon_id) or weapon_id == active_id or status == STATUS_SWAPPING:
		return false

	status = STATUS_SWAPPING
	pending_weapon_id = weapon_id
	swap_remaining = 0.18
	reload_remaining = 0.0
	cooldown_remaining = 0.0
	return true


func switch_next() -> void:
	var current_index: int = ids.find(active_id)
	var next_index: int = (current_index + 1) % ids.size()
	request_weapon_swap(ids[next_index])


func tick(delta: float) -> Dictionary:
	var dt: float = minf(0.05, maxf(0.0, delta))
	cooldown_remaining = maxf(0.0, cooldown_remaining - dt)
	var reloaded: bool = false
	var swapped_to: String = ""

	if status == STATUS_FIRING and cooldown_remaining <= 0.0:
		status = STATUS_READY
	elif status == STATUS_RELOADING:
		reload_remaining = maxf(0.0, reload_remaining - dt)
		if reload_remaining <= 0.0:
			var missing: int = maxi(0, get_current_capacity() - get_current_magazine())
			var transfer: int = mini(missing, get_current_reserve())
			magazines[active_id] = get_current_magazine() + transfer
			reserves[active_id] = get_current_reserve() - transfer
			status = STATUS_READY
			reloaded = transfer > 0
	elif status == STATUS_SWAPPING:
		swap_remaining = maxf(0.0, swap_remaining - dt)
		if swap_remaining <= 0.0 and not pending_weapon_id.is_empty():
			active_id = pending_weapon_id
			pending_weapon_id = ""
			status = STATUS_READY
			last_shot_at = -INF
			swapped_to = active_id

	return {"reloaded": reloaded, "swapped_to": swapped_to}


func set_weapon_capacity(weapon_id: String, capacity: int, refill: bool = false) -> bool:
	if not ids.has(weapon_id):
		return false

	var new_capacity: int = maxi(1, capacity)
	capacities[weapon_id] = new_capacity
	if refill:
		var extra: int = maxi(0, new_capacity - int(magazines[weapon_id]))
		magazines[weapon_id] = new_capacity
		reserves[weapon_id] = int(reserves[weapon_id]) + extra
	else:
		magazines[weapon_id] = mini(int(magazines[weapon_id]), new_capacity)
	return true


func reset() -> void:
	for weapon_id in ids:
		var profile: Dictionary = definitions[weapon_id]
		var capacity: int = int(profile["magazine_size"])
		capacities[weapon_id] = capacity
		magazines[weapon_id] = capacity
		reserves[weapon_id] = capacity * 4

	active_id = ids[0]
	status = STATUS_READY
	cooldown_remaining = 0.0
	reload_remaining = 0.0
	swap_remaining = 0.0
	pending_weapon_id = ""
	last_shot_at = -INF


func get_active_profile() -> Dictionary:
	return definitions[active_id]


func get_current_magazine() -> int:
	return int(magazines.get(active_id, 0))


func get_current_reserve() -> int:
	return int(reserves.get(active_id, 0))


func get_current_capacity() -> int:
	return int(capacities.get(active_id, 0))


func get_active_weapon_id() -> String:
	return active_id
