extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var error := doc.append_from_file(arg, state)
		if error != OK:
			push_error("Unable to read " + arg + ": " + error_string(error))
			quit(1)
			return
		var imported := doc.generate_scene(state)
		var scene := PackedScene.new()
		error = scene.pack(imported)
		if error == OK:
			error = ResourceSaver.save(scene, arg.get_basename() + ".scn", ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_BUNDLE_RESOURCES)
		imported.free()
		if error != OK:
			push_error("Unable to pack " + arg + ": " + error_string(error))
			quit(1)
			return
		print("Packed ", arg.get_basename(), ".scn")
	quit()
