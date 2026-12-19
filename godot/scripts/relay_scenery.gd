extends Node3D
## Static background and architectural kit. No bodies, navigation or gameplay logic.
## Box pieces share one instanced draw group per material.

const NEXUS_COUPLER: PackedScene = preload("res://assets/environment/foundry/nexus_coupler.scn")
const HELIX_CASSETTE: PackedScene = preload("res://assets/environment/foundry/helix_service_cassette.scn")

var _batches: Dictionary = {}
var _materials: Dictionary = {}


func _ready() -> void:
	_make_palette()
	_build_apron()
	_build_wall_cladding()
	_build_transit_city()
	_emit_meshes()
	var hero_props := Node3D.new()
	hero_props.name = "BlenderFoundryProps"
	add_child(hero_props)
	_place_foundry_prop(hero_props, NEXUS_COUPLER, "NexusCoupler", Vector3(-8.65, 0.6, -24.3))
	_place_foundry_prop(hero_props, HELIX_CASSETTE, "NorthHelixCassette", Vector3(-8.0, 2.08, -16.414))
	_place_foundry_prop(hero_props, HELIX_CASSETTE, "SouthHelixCassette", Vector3(8.0, 2.08, 16.414), PI)


func _place_foundry_prop(parent: Node3D, asset: PackedScene, label: String, at: Vector3, yaw: float = 0.0) -> void:
	var prop := asset.instantiate() as Node3D
	prop.name = label
	prop.position = at
	prop.rotation.y = yaw
	# These use visual meshes only and add no real-time shadow caster work.
	for mesh in prop.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(prop)


func _make_palette() -> void:
	_paint("seam", Color("#1a2636"), 0.12)
	_paint("paint", Color("#416178"), 0.06)
	_paint("trim", Color("#263d50"), 0.30)
	_paint("frame", Color("#142230"), 0.24)
	_paint("cladding", Color("#395064"), 0.33)
	_paint("brass", Color("#7d533a"), 0.24)
	_paint("city", Color("#233349"), 0.12, Color("#1a293e"))
	_paint("city_far", Color("#42516b"), 0.0, Color("#344361"))
	_paint("glazing", Color("#193145"), 0.0, Color("#285475"))
	_paint("ice", Color("#5293a9"), 0.0, Color("#4589a0"))
	_paint("amber", Color("#bd7850"), 0.0, Color("#ce7044"))


func _paint(key: String, pigment: Color, metal: float, glow: Color = Color.BLACK) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = pigment
	material.metallic = metal
	material.roughness = 0.74
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
		material.emission_energy_multiplier = 0.52
	_materials[key] = material
	_batches[key] = []


func _piece(key: String, origin: Vector3, dimensions: Vector3, yaw: float = 0.0) -> void:
	var orientation := Basis(Vector3.UP, yaw)
	_batches[key].append(Transform3D(orientation.scaled_local(dimensions), origin))


func _in_wall(key: String, side: int, at: float, elevation: float, face: float, size: Vector3) -> void:
	var heading: float = float(side) * PI * 0.5
	var orientation := Basis(Vector3.UP, heading)
	_piece(key, orientation * Vector3(at, elevation, -16.5 + face), size, heading)


func _build_apron() -> void:
	# Flat inlays sit only millimetres above the floor, never create collision.
	for step in range(-3, 4):
		var p := float(step) * 4.0 + 0.35
		_piece("seam", Vector3(p, 0.003, 0.0), Vector3(0.026, 0.003, 32.6))
		_piece("seam", Vector3(0.0, 0.005, p), Vector3(32.6, 0.003, 0.026))
	for side in [-1.0, 1.0]:
		for step in range(-3, 4):
			var start := float(step) * 4.2
			for offset in [-0.45, 0.45]:
				_piece("paint", Vector3(14.25 * side, 0.008, start + offset), Vector3(0.9, 0.004, 0.055))
			_piece("paint", Vector3(14.7 * side, 0.008, start), Vector3(0.055, 0.004, 0.9))
	# Low-contrast apron paint at spawn; not a navigation or objective signal.
	for side in [-1.0, 1.0]:
		for index in range(5):
			_piece("brass", Vector3(side * (2.9 + index * 0.58), 0.009, 11.3), Vector3(0.28, 0.004, 1.0), side * 0.42)


func _build_wall_cladding() -> void:
	for side in range(4):
		_in_wall("frame", side, 0, 3.97, -0.17, Vector3(32.8, 0.3, 0.42))
		_in_wall("cladding", side, 0, 3.85, 0.033, Vector3(32.75, 0.075, 0.07))
		_in_wall("trim", side, 0, 0.24, 0.025, Vector3(32.7, 0.33, 0.04))
		for index in range(4):
			var at := -11.1 + index * 7.4
			# Structural pilasters are flush with the inner boundary and extend
			# upwards outside the playable arena. Existing landmarks stay clear.
			_in_wall("frame", side, at, 2.2, 0.033, Vector3(0.32, 4.4, 0.065))
			_in_wall("cladding", side, at, 3.72, 0.071, Vector3(0.47, 0.22, 0.075))
			if side % 2 == 0:
				continue
			var panel := at - 1.85
			if absf(panel - 6.25) < 3.25 or absf(panel + 6.25) < 3.25:
				continue
			_in_wall("frame", side, panel, 2.1, 0.016, Vector3(2.1, 2.45, 0.04))
			_in_wall("trim", side, panel, 2.1, 0.047, Vector3(1.88, 2.16, 0.031))
			for fin in range(6):
				_in_wall("cladding", side, panel, 1.37 + fin * 0.16, 0.073, Vector3(1.52, 0.045, 0.025))
			_in_wall("ice", side, panel, 2.83, 0.078, Vector3(1.46, 0.035, 0.02))
	# High signal-cable trays follow overhead trusses with no additional lights.
	for edge in [-1.0, 1.0]:
		_piece("frame", Vector3(edge * 12.9, 5.56, 0), Vector3(0.25, 0.12, 26.3))
		_piece("trim", Vector3(edge * 13.15, 5.56, 0), Vector3(0.11, 0.095, 26.3))
		for segment in range(5):
			var cross_z := -12.0 + float(segment) * 6.0
			var side_code := 1 if edge < 0.0 else 3
			var local_at: float = cross_z * -edge
			_in_wall("frame", side_code, local_at, 4.55, -0.145, Vector3(0.23, 1.83, 0.27))
			_piece("cladding", Vector3(edge * 15.95, 5.29, cross_z), Vector3(1.58, 0.32, 0.51))
			_piece("trim", Vector3(edge * 15.82, 5.08, cross_z), Vector3(1.35, 0.096, 0.31))


func _build_transit_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41071
	# Two rings of stepped utility towers make the same skyline read from
	# either spawn side, without covering the courtyard or closing off the sky.
	for ring in range(2):
		var count := 12 if ring == 0 else 19
		for i in range(count):
			var angle := (float(i) + 0.23) * TAU / float(count)
			var outward := Vector3(sin(angle), 0.0, -cos(angle))
			var distance := rng.randf_range(32.0, 46.0) if ring == 0 else rng.randf_range(64.0, 91.0)
			var at := outward * distance
			var width := rng.randf_range(2.4, 5.3) if ring == 0 else rng.randf_range(4.0, 8.3)
			var depth := width * rng.randf_range(0.6, 0.85)
			var height := rng.randf_range(8.0, 15.0) if ring == 0 else rng.randf_range(13.0, 26.0)
			var yaw := -angle
			var key := "city" if ring == 0 else "city_far"
			_piece(key, at + Vector3.UP * (height * 0.48 - 0.8), Vector3(width, height, depth), yaw)
			_piece(key, at + Vector3.UP * (height + 0.45), Vector3(width * 0.63, 3.0, depth * 0.68), yaw)
			if ring == 1:
				if i % 3 == 0:
					_piece("city_far", at + Vector3.UP * (height + 2.90), Vector3(width * 0.19, 2.0, depth * 0.37), yaw)
				continue
			var inward := -outward * (depth * 0.5 + 0.05)
			var sideways := Vector3(cos(angle), 0.0, sin(angle))
			_piece("trim", at + inward + sideways * (width * 0.43) + Vector3.UP * (height * 0.56),
					Vector3(width * 0.078, height * 0.81, 0.13), yaw)
			_piece("trim", at + inward - sideways * (width * 0.43) + Vector3.UP * (height * 0.56),
					Vector3(width * 0.078, height * 0.81, 0.13), yaw)
			if i % 3 == 0:
				_piece("city", at + sideways * (width * 0.38) + Vector3.UP * (height * 0.49),
						Vector3(width * 0.31, height * 1.08, depth * 1.23), yaw)
			for level in range(3):
				var y := height * 0.59 + float(level) * 1.15
				_piece("glazing", at + inward + Vector3.UP * y, Vector3(width * 0.77, 0.30, 0.09), yaw)
				if level == 2:
					_piece("ice", at + inward * 1.02 + Vector3.UP * y, Vector3(width * 0.47, 0.07, 0.08), yaw)
			if i % 3 == 1:
				_piece("city", at + Vector3.UP * (height + 3.0), Vector3(0.11, 3.0, 0.11), yaw)
				_piece("amber", at + Vector3.UP * (height + 4.6), Vector3(0.18, 0.18, 0.18), yaw)

	# North relay mast, visible from the opening pose and distinguishable from
	# nearby roofs. Masts are distant decoration, not interactive objectives.
	var mast := Vector3(-12.0, 0.0, -49.0)
	_piece("city", mast + Vector3.UP * 8.0, Vector3(5.2, 18.0, 4.1))
	_piece("trim", mast + Vector3.UP * 17.5, Vector3(2.7, 3.0, 2.7))
	_piece("city", mast + Vector3.UP * 20.0, Vector3(0.7, 6.0, 0.67))
	for i in range(4):
		var altitude := 19.0 + float(i) * 1.16
		_piece("trim", mast + Vector3.UP * altitude, Vector3(3.5 - float(i) * 0.47, 0.19, 0.68))
		_piece("ice", mast + Vector3(0, altitude, 0.37), Vector3(2.0 - float(i) * 0.29, 0.04, 0.07))
	_piece("amber", mast + Vector3.UP * 23.12, Vector3(0.25, 0.25, 0.25))


func _emit_meshes() -> void:
	for key in _batches:
		var transforms: Array = _batches[key]
		if transforms.is_empty():
			continue
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = _materials[key]
		var instances := MultiMesh.new()
		instances.mesh = mesh
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.instance_count = transforms.size()
		for i in range(transforms.size()):
			instances.set_instance_transform(i, transforms[i])
		var renderer := MultiMeshInstance3D.new()
		renderer.name = key.capitalize().replace(" ", "")
		renderer.multimesh = instances
		renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(renderer)
