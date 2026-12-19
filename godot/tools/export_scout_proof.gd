extends SceneTree
## Exports the live Scout's static visual subtree for offline art review.
## Usage: godot --headless --path godot --script res://tools/export_scout_proof.gd -- /tmp/scout.glb idle|stride

const Arena: PackedScene = preload("res://scenes/main.tscn")


func _initialize() -> void:
	_export.call_deferred()


func _export() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0].get_extension() != "glb" or args[1] not in ["idle", "stride"]:
		push_error("Provide a .glb output path and idle or stride.")
		quit(1)
		return
	var game := Arena.instantiate()
	root.add_child(game)
	var visual := game.get_node_or_null("SCOUT_W01_01/VisualRoot") as Node3D
	var rig := game.get_node_or_null("SCOUT_W01_01/VisualRoot/ScoutArticulated") as Node3D
	if visual == null or rig == null:
		push_error("The live wave-one Scout is missing its art.")
		game.free()
		quit(1)
		return
	if args[1] == "stride":
		for i in 5:
			rig.call("animate_motion", 0.05, Vector2(0.0, -4.7))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var error := doc.append_from_scene(visual, state)
	if error == OK:
		error = doc.write_to_filesystem(state, args[0])
	game.free()
	await create_timer(0.45).timeout
	if error != OK:
		push_error("Scout proof GLB export failed: " + error_string(error))
		quit(1)
		return
	print("Scout visual subtree exported: ", args[1], " | ", args[0])
	quit(0)
