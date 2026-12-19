extends SceneTree

const MainScene: PackedScene = preload("res://scenes/main.tscn")


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	var game := MainScene.instantiate()
	root.add_child(game)
	var decoration := game.get_node_or_null("Arena/RelayDuskScenery")
	var world := game.find_children("*", "WorldEnvironment", true, false)
	var errors: PackedStringArray = []
	var pieces := 0
	var batch_count := 0
	if decoration == null:
		errors.append("Decorative scenery missing from game entrance.")
	else:
		var foundry := decoration.get_node_or_null("BlenderFoundryProps")
		if foundry == null or foundry.get_child_count() != 3:
			errors.append("Blender-authored foundry models were not instantiated.")
		else:
			if foundry.find_children("*", "CollisionObject3D", true, false).size() != 0:
				errors.append("Decorative foundry models must not add collision.")
			if foundry.find_children("*", "MeshInstance3D", true, false).size() != 21:
				errors.append("Blender-authored material-batched render meshes are incomplete.")
		for child in decoration.get_children():
			if child == foundry:
				continue
			var batch := child as MultiMeshInstance3D
			if batch == null or batch.multimesh == null:
				errors.append("Scenery child is not an instanced visual mesh.")
				continue
			batch_count += 1
			pieces += batch.multimesh.instance_count
			if batch.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or child.get_child_count() != 0:
				errors.append("Decorative batch adds shadow cost or non-mesh children.")
		if batch_count > 11 or pieces < 300 or pieces > 380:
			errors.append("Unexpected scenery budget.")
	if world.size() != 1 or world[0].environment.background_mode != Environment.BG_SKY:
		errors.append("Relay sunset missing from the world environment.")
	elif world[0].environment.fog_sky_affect > 0.2:
		errors.append("Fog must leave the dusk horizon visible.")
	for index in range(5):
		var truss := game.get_node_or_null("Arena/OverheadTruss_%02d" % index) as StaticBody3D
		if truss == null or truss.position.y < 5.2 or truss.get_child_count() != 1:
			errors.append("Decorative truss blocks the planned skyline or adds collision.")
	if get_nodes_in_group("arena_navigation_obstacles").size() != 11:
		errors.append("Gameplay navigation geometry unexpectedly changed.")
	game.free()
	if not errors.is_empty():
		for error in errors:
			push_error(error)
		quit(1)
		return
	print("Relay scenery smoke passed: ", batch_count, " mesh batches / ", pieces, " pieces; unchanged obstacle count.")
	quit(0)
