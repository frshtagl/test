extends StaticBody3D
class_name ArenaZeroDestructibleCover

signal cover_destroyed(cover: Node)

const WEAPON_MULTIPLIERS: Dictionary = {
	"rifle": 0.75,
	"shotgun": 0.58,
	"precision": 1.5,
	"hostile": 1.05
}

@export var cover_id: String = "cover"
@export var max_health: float = 180.0

var health: float = 180.0
var ratio: float = 1.0
var stage: String = "intact"
var destroyed: bool = false
var _mesh: MeshInstance3D
var _base_material: StandardMaterial3D


func _ready() -> void:
	health = max_health
	_mesh = _find_mesh(self)
	if _mesh != null and _mesh.material_override is StandardMaterial3D:
		_base_material = (_mesh.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	_refresh_visual()


func configure(identifier: String, health_value: float = 180.0) -> void:
	cover_id = identifier
	max_health = maxf(1.0, health_value)
	health = max_health
	ratio = 1.0
	stage = "intact"
	destroyed = false


func _find_mesh(parent: Node) -> MeshInstance3D:
	for child in parent.get_children():
		if child is MeshInstance3D:
			return child as MeshInstance3D
	return null


func get_cover_status() -> Dictionary:
	return {
		"id": cover_id,
		"health": health,
		"max_health": max_health,
		"ratio": ratio,
		"stage": stage,
		"destroyed": destroyed
	}


func take_cover_damage(weapon_id: String, base_damage: float, run_modifier: float = 1.0) -> Dictionary:
	var multiplier: float = float(WEAPON_MULTIPLIERS.get(weapon_id, 0.0))
	if destroyed or base_damage <= 0.0 or run_modifier <= 0.0 or multiplier <= 0.0:
		return {"applied": false, "damage": 0.0, "health": health, "stage": stage, "destroyed": destroyed}
	var applied_damage: float = base_damage * multiplier * run_modifier
	var previous_stage: String = stage
	var previous_health: float = health
	health = clampf(health - applied_damage, 0.0, max_health)
	ratio = health / max_health
	destroyed = health <= 0.0
	stage = "destroyed" if destroyed else "critical" if ratio <= 0.2 else "damaged" if ratio <= 0.65 else "intact"
	_refresh_visual()
	if destroyed:
		for child in get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).set_deferred("disabled", true)
		remove_from_group("arena_obstacles")
		remove_from_group("arena_navigation_obstacles")
		cover_destroyed.emit(self)
	return {
		"applied": true,
		"damage": previous_health - health,
		"health": health,
		"ratio": ratio,
		"stage": stage,
		"previous_stage": previous_stage,
		"destroyed": destroyed
	}


func _refresh_visual() -> void:
	if _mesh == null:
		_mesh = _find_mesh(self)
	if _mesh == null:
		return
	if destroyed:
		_mesh.visible = false
		return
	if _base_material == null:
		if _mesh.material_override is StandardMaterial3D:
			_base_material = (_mesh.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		else:
			return
	var material: StandardMaterial3D = _base_material.duplicate() as StandardMaterial3D
	match stage:
		"damaged":
			material.albedo_color = Color(0.36, 0.23, 0.16, 1.0)
			material.emission_enabled = true
			material.emission = Color(0.34, 0.09, 0.025, 1.0)
			material.emission_energy_multiplier = 0.18
		"critical":
			material.albedo_color = Color(0.42, 0.15, 0.09, 1.0)
			material.emission_enabled = true
			material.emission = Color(1.0, 0.12, 0.025, 1.0)
			material.emission_energy_multiplier = 0.65
		_:
			material.emission_enabled = true
			material.emission = Color(0.02, 0.24, 0.31, 1.0)
			material.emission_energy_multiplier = 0.12
	_mesh.material_override = material
	_mesh.visible = true
