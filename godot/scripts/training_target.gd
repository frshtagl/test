extends StaticBody3D
class_name ArenaZeroTrainingTarget

@export var max_health: float = 100.0
var health: float = 100.0


func _ready() -> void:
	health = max_health
	add_to_group("enemies")


func take_damage(amount: float) -> void:
	if health <= 0.0:
		return

	health = maxf(0.0, health - maxf(0.0, amount))
	if health <= 0.0:
		visible = false
		for child in get_children():
			if child is CollisionShape3D:
				child.set_deferred("disabled", true)


func reset_target() -> void:
	health = max_health
	visible = true
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", false)
