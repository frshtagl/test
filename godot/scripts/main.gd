extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const MOBILE_HUD_SCENE: PackedScene = preload("res://scenes/mobile_hud.tscn")
const TARGET_SCRIPT: Script = preload("res://scripts/training_target.gd")

var _player: CharacterBody3D
var _target: StaticBody3D
var _status_label: Label


func _ready() -> void:
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
		DisplayServer.screen_set_keep_on(true)

	_build_world()
	_build_arena()

	var mobile_hud: Node = MOBILE_HUD_SCENE.instantiate()
	mobile_hud.name = "MobileHUD"
	add_child(mobile_hud)

	_player = PLAYER_SCENE.instantiate()
	_player.name = "Player"
	_player.position = Vector3(0.0, 0.0, 8.0)
	add_child(_player)

	_target = _create_target()
	_build_hud()


func _process(_delta: float) -> void:
	if _status_label == null or _player == null or _target == null:
		return

	var player_health: int = int(_player.get("health"))
	var target_health: int = int(_target.get("health"))
	var weapon_status: String = str(_player.call("get_weapon_status"))
	var stamina: int = int(_player.call("get_stamina"))
	var movement_status: String = "SLIDE" if bool(_player.call("is_sliding")) else "FIELD READY"
	_status_label.text = "ARENA ZERO  //  ANDROID VERTICAL SLICE\nHP %03d  |  STA %03d  |  %s\n%s\nTARGET %03d\nWASD MOVE  •  MOUSE LOOK  •  LMB FIRE  •  R RELOAD" % [
		player_health,
		stamina,
		movement_status,
		weapon_status,
		target_health
	]


func _build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.018, 0.03, 1.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.30, 0.42, 0.54, 1.0)
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	var key_light := DirectionalLight3D.new()
	key_light.name = "ArenaKeyLight"
	key_light.rotation_degrees = Vector3(-52.0, -32.0, 0.0)
	key_light.light_energy = 1.25
	key_light.shadow_enabled = true
	add_child(key_light)


func _build_arena() -> void:
	var arena := Node3D.new()
	arena.name = "Arena"
	add_child(arena)

	var floor_material := _make_material(Color(0.075, 0.095, 0.12), 0.68, 0.48)
	var wall_material := _make_material(Color(0.11, 0.15, 0.19), 0.72, 0.38)
	var cover_material := _make_material(Color(0.18, 0.23, 0.27), 0.55, 0.52)
	var accent_material := _make_material(Color(0.02, 0.26, 0.32), 0.45, 0.3, Color(0.0, 0.38, 0.52))

	_add_box(arena, "Floor", Vector3(0.0, -0.5, 0.0), Vector3(34.0, 1.0, 34.0), floor_material)
	_add_box(arena, "NorthWall", Vector3(0.0, 2.0, -17.0), Vector3(34.0, 4.0, 1.0), wall_material)
	_add_box(arena, "SouthWall", Vector3(0.0, 2.0, 17.0), Vector3(34.0, 4.0, 1.0), wall_material)
	_add_box(arena, "WestWall", Vector3(-17.0, 2.0, 0.0), Vector3(1.0, 4.0, 34.0), wall_material)
	_add_box(arena, "EastWall", Vector3(17.0, 2.0, 0.0), Vector3(1.0, 4.0, 34.0), wall_material)

	_add_box(arena, "CoverLeft", Vector3(-4.2, 0.7, 0.2), Vector3(2.5, 1.4, 1.25), cover_material, true, "composite", true)
	_add_box(arena, "CoverRight", Vector3(4.2, 0.7, -2.8), Vector3(2.5, 1.4, 1.25), cover_material, true, "composite", true)
	_add_box(arena, "CentrePillar", Vector3(0.0, 1.6, -3.8), Vector3(1.0, 3.2, 1.0), wall_material)

	_add_box(arena, "NorthAccent", Vector3(0.0, 3.35, -16.42), Vector3(10.0, 0.08, 0.05), accent_material, false)
	_add_box(arena, "SouthAccent", Vector3(0.0, 3.35, 16.42), Vector3(10.0, 0.08, 0.05), accent_material, false)


func _create_target() -> StaticBody3D:
	var target := StaticBody3D.new()
	target.name = "TrainingTarget"
	target.set_script(TARGET_SCRIPT)
	target.position = Vector3(0.0, 0.9, -9.0)

	var target_material := _make_material(Color(0.48, 0.12, 0.09), 0.52, 0.35, Color(0.42, 0.045, 0.02))
	var target_mesh := MeshInstance3D.new()
	target_mesh.name = "MeshInstance3D"
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(1.0, 1.8, 0.9)
	target_mesh.mesh = box_mesh
	target_mesh.material_override = target_material
	target.add_child(target_mesh)

	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.0, 1.8, 0.9)
	collision.shape = box_shape
	target.add_child(collision)

	add_child(target)
	return target


func _build_hud() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)

	_status_label = Label.new()
	_status_label.name = "Status"
	_status_label.position = Vector2(24.0, 20.0)
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.add_theme_color_override("font_color", Color(0.78, 0.93, 1.0, 0.96))
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(_status_label)

	var crosshair := Label.new()
	crosshair.name = "Crosshair"
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8.0, -15.0)
	crosshair.add_theme_font_size_override("font_size", 28)
	crosshair.add_theme_color_override("font_color", Color(0.72, 0.96, 1.0, 0.92))
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(crosshair)


func _add_box(parent: Node3D, object_name: String, position: Vector3, dimensions: Vector3, material: Material, with_collision: bool = true, surface: String = "concrete", is_cover: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = object_name
	body.position = position

	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = dimensions
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

	if with_collision:
		var collision := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = dimensions
		collision.shape = box_shape
		body.add_child(collision)
		body.add_to_group("arena_obstacles")
		body.set_meta("obstacle_data", {
			"id": object_name,
			"x": position.x,
			"z": position.z,
			"halfX": dimensions.x * 0.5,
			"halfZ": dimensions.z * 0.5,
			"centerY": position.y,
			"halfY": dimensions.y * 0.5,
			"material": surface,
			"cover": is_cover
		})

	parent.add_child(body)
	return body


func _make_material(color: Color, metallic: float, roughness: float, glow: Color = Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
		material.emission_energy_multiplier = 0.55
	return material
