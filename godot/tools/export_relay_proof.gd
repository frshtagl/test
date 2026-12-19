extends SceneTree
## Exports the live arena geometry and four review cameras, not a playable build.

const Arena: PackedScene = preload("res://scenes/main.tscn")


func _initialize() -> void:
	_export.call_deferred()


func _review_camera(arena: Node3D, camera_name: String, eye: Vector3, target: Vector3, overhead: bool) -> void:
	var camera := Camera3D.new()
	camera.name = camera_name
	arena.add_child(camera)
	camera.position = eye
	camera.look_at(target, Vector3.UP)
	camera.far = 160.0
	if overhead:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 43.0
		camera.keep_aspect = Camera3D.KEEP_WIDTH
	else:
		camera.fov = 61.0


func _discard_hidden_review_nodes(parent: Node) -> void:
	# Export what is visible in this static view. Blender 4.3 cannot import
	# Godot's KHR_node_visibility extension for inactive lamps and fill meshes.
	for child in parent.get_children():
		if child is Node3D and not child.visible:
			child.free()
		else:
			_discard_hidden_review_nodes(child)


func _export() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0].get_extension() != "glb":
		push_error("Provide one .glb output path.")
		quit(1)
		return
	var game := Arena.instantiate()
	root.add_child(game)
	var arena := game.get_node("Arena") as Node3D
	# Show the wave-two ring. The existing gameplay presentation owns its state.
	game.set("_wave_number", 2)
	game.call("_update_relay_link", 0.0)
	_review_camera(arena, "HallSightline", Vector3(6.8, 1.64, 3.2), Vector3(3, 1.95, -15.5), false)
	_review_camera(arena, "LayoutOverview", Vector3(17, 53, 24), Vector3(0, 0, 0), true)
	_review_camera(arena, "EastServiceView", Vector3(9.5, 1.64, 9.2), Vector3(16.4, 1.6, 5.5), false)
	_review_camera(arena, "CoverApproach", Vector3(-2.35, 1.66, 4.6), Vector3(-4.0, 1.07, 0.2), false)
	_discard_hidden_review_nodes(arena)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var error := doc.append_from_scene(arena, state)
	if error == OK:
		error = doc.write_to_filesystem(state, args[0])
	game.free()
	await create_timer(0.45).timeout
	if error != OK:
		push_error("Arena proof export failed: " + error_string(error))
		quit(1)
		return
	print("Relay 01 geometry and cameras exported: ", args[0])
	quit(0)
