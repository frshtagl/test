extends SceneTree
## Run: godot --headless --path godot --script res://tests/operator_kit_check.gd
const PLAYER: PackedScene = preload("res://scenes/player.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var player := PLAYER.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var camera := player.get_node("Camera3D") as Camera3D
	var pivot := camera.get_node("WeaponPivot") as Node3D
	var kit := pivot.get_node("OperatorKit") as Node3D
	var support := kit.get_node("SupportArm") as Node3D
	var trigger := kit.get_node("TriggerArm") as Node3D
	var mesh_parts := kit.find_children("*", "MeshInstance3D", true, false)
	if mesh_parts.size() != 2 or not kit.find_children("*", "CollisionObject3D", true, false).is_empty():
		_fail("The kit must preserve layered detail and remain visual-only.")
		return
	var triangles := 0
	for part_node in mesh_parts:
		var part := part_node as MeshInstance3D
		if part.mesh == null or part.mesh.get_surface_count() < 5 or part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			_fail("Missing material/geometry or shadow still enabled: " + str(part.name))
			return
		for surface in range(part.mesh.get_surface_count()):
			if part.mesh.surface_get_material(surface) == null:
				_fail("An imported gauntlet surface lost its Blender material.")
				return
			var arrays := part.mesh.surface_get_arrays(surface)
			triangles += arrays[Mesh.ARRAY_INDEX].size() / 3
	if triangles < 1000 or triangles > 18000:
		_fail("Unexpected gauntlet triangle count: " + str(triangles))
		return
	var support_palm := support.get_node("SupportPalm") as Node3D
	var trigger_palm := trigger.get_node("TriggerPalm") as Node3D
	for weapon: String in ["rifle", "shotgun", "precision"]:
		if weapon != "rifle":
			if not player.call("request_weapon_swap", weapon):
				_fail("Could not switch to " + weapon)
				return
			var weapon_system = player.get("_weapon_system")
			for i in range(12):
				weapon_system.tick(0.02)
			player.call("_update_weapon_viewmodel")
		if player.call("get_viewmodel_weapon_id") != weapon:
			_fail("Incorrect weapon pose for " + weapon)
			return
		var support_local := camera.to_local(support_palm.global_position)
		var trigger_local := camera.to_local(trigger_palm.global_position)
		if support_local.z >= -camera.near or trigger_local.z >= -camera.near:
			_fail("Palm at or behind the near clip plane for " + weapon)
			return
		if support_local.y > -0.2 or trigger_local.y > -0.2:
			_fail("Hands would intrude into the centre aim line for " + weapon)
			return
	print("Operator kit OK: ", mesh_parts.size(), " hand draw meshes, ", triangles, " triangles, rifle/shotgun/precision poses.")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
