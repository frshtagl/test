extends Node3D
## Imported gauntlets are first-person only: do not let them cast onto the world.


func _ready() -> void:
	for part_node in find_children("*", "MeshInstance3D", true, false):
		var part := part_node as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
