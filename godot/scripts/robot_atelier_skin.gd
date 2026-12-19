extends RefCounted
## Baked Blender details follow existing visual-only joints; no generated colliders.

const SCOUT_MOUNTS := {
	"Core": "Chassis", "Head": "Chassis/SensorHead",
	"ArmL": "Chassis/ShoulderL", "ArmR": "Chassis/ShoulderR",
	"LegL": "HipL/Knee", "LegR": "HipR/Knee",
}
const ARMOURED_MOUNTS := {"Core": ".", "Head": ".", "LegL": "LeftHipServo", "LegR": "RightHipServo"}


static func mount(art: Node3D, skin: PackedScene, scout: bool) -> Array[StandardMaterial3D]:
	var imported := skin.instantiate() as Node3D
	var core_paints: Array[StandardMaterial3D] = []
	var mounts: Dictionary = SCOUT_MOUNTS if scout else ARMOURED_MOUNTS
	for child in imported.get_children():
		var mesh_part := child as MeshInstance3D
		if mesh_part == null:
			continue
		var module: String = String(mesh_part.name).trim_prefix("AZK_")
		if not mounts.has(module):
			continue
		var parent := art.get_node_or_null(mounts[module]) as Node3D
		if parent == null:
			continue
		mesh_part.owner = null
		imported.remove_child(mesh_part)
		parent.add_child(mesh_part)
		mesh_part.name = "Atelier" + module
		mesh_part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if module == "Core":
			# Preserve the original per-robot hit tint on the visible armor skin.
			for surface in mesh_part.mesh.get_surface_count():
				var base := mesh_part.mesh.surface_get_material(surface) as StandardMaterial3D
				if base == null or not base.resource_name.ends_with("ceramic mantle"):
					continue
				var paint := base.duplicate() as StandardMaterial3D
				paint.set_meta("atelier_base_color", base.albedo_color)
				mesh_part.set_surface_override_material(surface, paint)
				core_paints.append(paint)
	imported.free()
	return core_paints
