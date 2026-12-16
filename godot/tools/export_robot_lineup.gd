extends SceneTree
## Export wave-one visuals in a fixed arrangement for a static art comparison.

const Arena: PackedScene = preload("res://scenes/main.tscn")
const ROBOTS := ["SCOUT_W01_01", "GUNNER_W01_03", "HEAVY_W01_04"]


func _initialize() -> void:
	_export.call_deferred()


func _export() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0].get_extension() != "glb":
		push_error("Provide one .glb output path.")
		quit(1)
		return

	var game := Arena.instantiate()
	root.add_child(game)
	var lineup := Node3D.new()
	lineup.name = "WaveOneRoleLineup"
	root.add_child(lineup)
	for index in ROBOTS.size():
		var visual := game.get_node_or_null(ROBOTS[index] + "/VisualRoot") as Node3D
		if visual == null:
			lineup.free()
			game.free()
			await create_timer(0.45).timeout
			push_error("Missing live robot: " + ROBOTS[index])
			quit(1)
			return
		# Reparent only in this temporary scene; keep each actor's runtime scale and height.
		visual.reparent(lineup, false)
		visual.name = ROBOTS[index]
		visual.position = Vector3(1.9 * (1 - index), visual.position.y, 0.0)

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var error := doc.append_from_scene(lineup, state)
	if error == OK:
		error = doc.write_to_filesystem(state, args[0])
	lineup.free()
	game.free()
	await create_timer(0.45).timeout
	if error != OK:
		push_error("Robot lineup export failed: " + error_string(error))
		quit(1)
		return
	print("Three live robot visual trees exported: ", args[0])
	quit(0)
