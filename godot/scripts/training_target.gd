extends StaticBody3D
class_name ArenaZeroTrainingTarget

@export var max_health: float = 100.0
var health: float = 100.0
var last_hit_zone: String = ""
var last_damage: float = 0.0


func _ready() -> void:
	health = max_health
	add_to_group("enemies")


func get_hit_target() -> Dictionary:
	return {
		"id": name,
		"target": self,
		"zones": [
			{
				"zone": "head",
				"center": global_position + Vector3(0.0, 0.65, 0.0),
				"radius": 0.29,
				"damageMultiplier": 2.0
			},
			{
				"zone": "torso",
				"center": global_position,
				"radius": 0.39,
				"damageMultiplier": 1.0
			}
		]
	}


func take_damage(amount: float, zone: String = "torso", damage_multiplier: float = 1.0) -> void:
	if health <= 0.0:
		return

	last_hit_zone = zone
	last_damage = maxf(0.0, amount) * maxf(0.0, damage_multiplier)
	health = maxf(0.0, health - last_damage)
	if health <= 0.0:
		visible = false
		for child in get_children():
			if child is CollisionShape3D:
				child.set_deferred("disabled", true)


func reset_target() -> void:
	health = max_health
	last_hit_zone = ""
	last_damage = 0.0
	visible = true
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", false)
