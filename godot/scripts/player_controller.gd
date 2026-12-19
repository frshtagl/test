extends CharacterBody3D
class_name ArenaZeroPlayerController

const WeaponSystemScript = preload("res://scripts/weapon_system.gd")
const CombatSystemScript = preload("res://scripts/combat_system.gd")
const FPSControllerScript = preload("res://scripts/fps_controller.gd")
const UpgradeSystemScript = preload("res://scripts/upgrade_system.gd")
const EncounterCuesScript = preload("res://scripts/encounter_cues.gd")

@export var walk_speed: float = 5.6
@export var sprint_speed: float = 8.6
@export var crouch_speed: float = 3.1
@export var ground_acceleration: float = 22.0
@export var jump_velocity: float = 8.25
@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.004
@export var movement_speed_multiplier: float = 1.0

@onready var camera: Camera3D = $Camera3D
@onready var weapon_pivot: Node3D = $Camera3D/WeaponPivot
@onready var muzzle_flash: MeshInstance3D = $Camera3D/WeaponPivot/MuzzleFlash
@onready var muzzle_light: OmniLight3D = $Camera3D/WeaponPivot/MuzzleLight
@onready var weapon_receiver: MeshInstance3D = $Camera3D/WeaponPivot/Receiver
@onready var weapon_barrel: MeshInstance3D = $Camera3D/WeaponPivot/Barrel
@onready var weapon_scope: MeshInstance3D = $Camera3D/WeaponPivot/Scope
@onready var weapon_energy_cell: MeshInstance3D = $Camera3D/WeaponPivot/EnergyCell

var health: float = 100.0
var max_health: float = 100.0
var _weapon_system = WeaponSystemScript.new()
var _shot_sequence: int = 0
var _action_audio: EncounterCuesScript
var _damage_multiplier: float = 1.0
var _fire_rate_multiplier: float = 1.0
var _reload_speed_multiplier: float = 1.0
var _magazine_multiplier: float = 1.0
var _movement_speed_multiplier: float = 1.0
var _owned_upgrades: Dictionary = {}
var _motion_state: Dictionary = FPSControllerScript.create_state()
var _mobile_slide_requested: bool = false
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _mobile_move_vector: Vector2 = Vector2.ZERO
var _mobile_fire_held: bool = false
var _mobile_sprint_held: bool = false
var _mobile_crouch_held: bool = false
var _mobile_jump_requested: bool = false
var _mobile_reload_requested: bool = false
var _weapon_recoil: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _invulnerability_remaining: float = 0.0
var _last_viewmodel_weapon_id: String = ""
var _viewmodel_dip: float = 0.0
var _viewmodel_base_position: Vector3 = Vector3(0.34, -0.27, -0.55)


func _ready() -> void:
	add_to_group("player")
	camera.current = true
	_action_audio = get_parent().get_node_or_null("EncounterCues") as EncounterCuesScript
	_update_weapon_viewmodel()

	if DisplayServer.get_name() != "headless" and not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	var mobile_controls: Node = get_tree().get_first_node_in_group("mobile_controls")
	if mobile_controls != null:
		mobile_controls.move_changed.connect(_on_mobile_move_changed)
		mobile_controls.look_changed.connect(_on_mobile_look_changed)
		mobile_controls.action_pressed.connect(_on_mobile_action_pressed)
		mobile_controls.action_released.connect(_on_mobile_action_released)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-82.0), deg_to_rad(82.0))
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if health <= 0.0:
		return
	_invulnerability_remaining = maxf(0.0, _invulnerability_remaining - delta)
	var previous_status: String = _weapon_system.status
	_weapon_system.tick(delta)
	if _action_audio != null and _weapon_system.status == WeaponSystemScript.STATUS_READY:
		if previous_status == WeaponSystemScript.STATUS_RELOADING:
			_action_audio.play_effect("reload")
		elif previous_status == WeaponSystemScript.STATUS_SWAPPING:
			_action_audio.play_effect("swap")
	_update_weapon_viewmodel()

	if Input.is_action_just_pressed("reload") or _mobile_reload_requested:
		_weapon_system.begin_reload(-1, _reload_speed_multiplier)
		_mobile_reload_requested = false

	if Input.is_action_just_pressed("weapon_1"):
		_weapon_system.request_weapon_swap("rifle")
	elif Input.is_action_just_pressed("weapon_2"):
		_weapon_system.request_weapon_swap("shotgun")
	elif Input.is_action_just_pressed("weapon_3"):
		_weapon_system.request_weapon_swap("precision")

	var movement_input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _mobile_move_vector.length() > 0.05:
		movement_input = _mobile_move_vector

	var sprinting: bool = Input.is_action_pressed("sprint") or _mobile_sprint_held
	var crouching: bool = Input.is_action_pressed("crouch") or _mobile_crouch_held
	var slide_pressed: bool = (Input.is_action_just_pressed("crouch") and sprinting) or _mobile_slide_requested
	var jump_pressed: bool = Input.is_action_just_pressed("jump") or _mobile_jump_requested
	var movement_input_data: Dictionary = {
		"yaw": rotation.y,
		"moveX": movement_input.x,
		"moveForward": -movement_input.y,
		"sprint": sprinting,
		"crouch": crouching,
		"slidePressed": slide_pressed,
		"jumpPressed": jump_pressed
	}
	var movement_result: Dictionary = FPSControllerScript.step(
		_motion_state,
		movement_input_data,
		delta,
		movement_speed_multiplier * _movement_speed_multiplier
	)

	_mobile_jump_requested = false
	_mobile_slide_requested = false
	velocity.x = float(_motion_state["velocityX"])
	velocity.y = float(_motion_state["verticalVelocity"])
	velocity.z = float(_motion_state["velocityZ"])
	move_and_slide()

	_motion_state["velocityX"] = velocity.x
	_motion_state["velocityZ"] = velocity.z
	if is_on_floor() and velocity.y <= 0.0:
		_motion_state["grounded"] = true
		_motion_state["height"] = 0.0
		_motion_state["verticalVelocity"] = 0.0
	else:
		_motion_state["grounded"] = false

	var desired_camera_height: float = lerpf(1.62, 1.16, float(movement_result["crouchBlend"]))
	var movement_bob: float = clampf(float(movement_result["speed"]) / maxf(1.0, sprint_speed), 0.0, 1.0)
	var bob_phase: float = float(movement_result["bobPhase"])
	camera.position.y = move_toward(
		camera.position.y,
		desired_camera_height + sin(bob_phase * 1.7) * 0.018 * movement_bob,
		delta * 10.0
	)
	camera.position.x = sin(bob_phase * 0.85) * 0.012 * movement_bob
	_weapon_recoil = move_toward(_weapon_recoil, 0.0, delta * 0.95)
	# Move the receiver and both gauntlets as one assembly during handling.
	var dip_target: float = 0.20 if _weapon_system.status == WeaponSystemScript.STATUS_RELOADING else 0.13 if _weapon_system.status == WeaponSystemScript.STATUS_SWAPPING else 0.0
	_viewmodel_dip = move_toward(_viewmodel_dip, dip_target, delta * 1.9)
	weapon_pivot.position = _viewmodel_base_position + Vector3(sin(bob_phase * 0.85) * 0.008 * movement_bob, -_viewmodel_dip, _weapon_recoil)
	weapon_pivot.rotation.x = _weapon_recoil * 0.48 - _viewmodel_dip * 0.55
	weapon_pivot.rotation.z = _viewmodel_dip * 0.38
	_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
	muzzle_flash.visible = _muzzle_flash_timer > 0.0
	muzzle_light.visible = _muzzle_flash_timer > 0.0

	if Input.is_action_pressed("fire") or _mobile_fire_held:
		if _weapon_system.try_fire(_fire_rate_multiplier):
			_fire_hitscan()


func _fire_hitscan() -> void:
	if _action_audio != null:
		_action_audio.play_effect(_weapon_system.get_active_weapon_id())
	var profile: Dictionary = _weapon_system.get_active_profile()
	_weapon_recoil = minf(0.19, _weapon_recoil + float(profile["recoil"]) * 2.2)
	_muzzle_flash_timer = 0.055
	muzzle_flash.visible = true
	muzzle_light.visible = true
	var ray_origin: Vector3 = camera.global_position
	var base_direction: Vector3 = -camera.global_transform.basis.z

	_shot_sequence = (_shot_sequence + 1) & 0xFFFFFFFF
	var seed: int = (0x0A2E2026 ^ int(_shot_sequence * 0x9e3779b9)) & 0xFFFFFFFF
	var pellet_directions: Array[Vector3] = CombatSystemScript.generate_pellet_directions(
		base_direction,
		int(profile["pellets"]),
		float(profile["spread_radians"]),
		seed
	)
	var obstacles: Array[Dictionary] = _collect_arena_obstacles()
	var targets: Array[Dictionary] = _collect_enemy_targets()

	for pellet_direction in pellet_directions:
		var hit: Dictionary = CombatSystemScript.resolve_hitscan(
			ray_origin,
			pellet_direction,
			float(profile["range"]),
			obstacles,
			targets
		)
		var hit_kind: String = str(hit.get("kind", "miss"))
		if hit_kind == "obstacle":
			var obstacle: Object = hit.get("obstacle")
			if obstacle != null and obstacle.has_method("take_cover_damage"):
				obstacle.call(
					"take_cover_damage",
					_weapon_system.get_active_weapon_id(),
					float(profile["damage"]),
					_damage_multiplier
				)
			continue
		if hit_kind != "enemy":
			continue

		var victim: Object = hit.get("target")
		if victim == null or not victim.has_method("take_damage"):
			continue

		victim.call(
			"take_damage",
			float(profile["damage"]) * _damage_multiplier,
			str(hit.get("zone", "torso")),
			float(hit.get("damageMultiplier", 1.0))
		)
		if float(victim.get("health")) <= 0.0:
			for target_index in range(targets.size()):
				if targets[target_index].get("target") == victim:
					targets.remove_at(target_index)
					break


func _collect_arena_obstacles() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for obstacle_node in get_tree().get_nodes_in_group("arena_obstacles"):
		var data: Variant = obstacle_node.get_meta("obstacle_data", {})
		if data is Dictionary and not data.is_empty():
			var obstacle_data: Dictionary = data.duplicate()
			obstacle_data["node"] = obstacle_node
			result.append(obstacle_data)
	return result


func _collect_enemy_targets() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("get_hit_target"):
			result.append(enemy.call("get_hit_target"))
	return result


func _update_weapon_viewmodel() -> void:
	var weapon_id: String = _weapon_system.get_active_weapon_id()
	if weapon_id == _last_viewmodel_weapon_id:
		return
	_last_viewmodel_weapon_id = weapon_id
	var receiver_mesh: BoxMesh = weapon_receiver.mesh as BoxMesh
	var barrel_mesh: CylinderMesh = weapon_barrel.mesh as CylinderMesh
	var energy_material: StandardMaterial3D = weapon_energy_cell.material_override as StandardMaterial3D
	match weapon_id:
		"shotgun":
			receiver_mesh.size = Vector3(0.31, 0.19, 0.5)
			barrel_mesh.top_radius = 0.072
			barrel_mesh.bottom_radius = 0.078
			barrel_mesh.height = 0.58
			weapon_scope.visible = false
			muzzle_flash.position.z = -0.94
			muzzle_light.position.z = -0.94
			weapon_energy_cell.position = Vector3(0.16, 0.02, -0.14)
			_viewmodel_base_position = Vector3(0.39, -0.31, -0.52)
			if energy_material != null:
				energy_material.emission = Color(1.0, 0.38, 0.12)
				energy_material.albedo_color = Color(0.72, 0.24, 0.08)
		"precision":
			receiver_mesh.size = Vector3(0.2, 0.16, 0.76)
			barrel_mesh.top_radius = 0.027
			barrel_mesh.bottom_radius = 0.034
			barrel_mesh.height = 1.02
			weapon_scope.visible = true
			weapon_scope.scale = Vector3(1.18, 1.22, 1.28)
			muzzle_flash.position.z = -1.17
			muzzle_light.position.z = -1.17
			weapon_energy_cell.position = Vector3(0.12, 0.015, -0.3)
			_viewmodel_base_position = Vector3(0.35, -0.25, -0.63)
			if energy_material != null:
				energy_material.emission = Color(0.58, 0.34, 1.0)
				energy_material.albedo_color = Color(0.42, 0.25, 0.82)
		_:
			receiver_mesh.size = Vector3(0.23, 0.16, 0.62)
			barrel_mesh.top_radius = 0.038
			barrel_mesh.bottom_radius = 0.045
			barrel_mesh.height = 0.72
			weapon_scope.visible = true
			weapon_scope.scale = Vector3.ONE
			muzzle_flash.position.z = -1.02
			muzzle_light.position.z = -1.02
			weapon_energy_cell.position = Vector3(0.122, 0.015, -0.18)
			_viewmodel_base_position = Vector3(0.34, -0.27, -0.55)
			if energy_material != null:
				energy_material.emission = Color(0.0, 0.55, 0.78)
				energy_material.albedo_color = Color(0.08, 0.58, 0.68)
	weapon_pivot.position = _viewmodel_base_position
	weapon_pivot.rotation = Vector3.ZERO


func get_viewmodel_weapon_id() -> String:
	return _last_viewmodel_weapon_id


func request_weapon_swap(weapon_id: String) -> bool:
	return _weapon_system.request_weapon_swap(weapon_id)


func apply_upgrade(upgrade_id: String) -> bool:
	var upgrade: Dictionary = UpgradeSystemScript.get_upgrade(upgrade_id)
	if upgrade.is_empty():
		return false
	var current_stacks: int = int(_owned_upgrades.get(upgrade_id, 0))
	if current_stacks >= int(upgrade["max_stacks"]):
		return false
	_owned_upgrades[upgrade_id] = current_stacks + 1
	match upgrade_id:
		"overcharge":
			_damage_multiplier *= 1.15
		"rapid_fire":
			_fire_rate_multiplier *= 1.12
		"fast_reload":
			_reload_speed_multiplier *= 1.18
		"reinforced_armor":
			max_health += 20.0
			health = minf(max_health, health + 20.0)
		"extended_mag":
			_magazine_multiplier += 0.15
			for weapon_id in _weapon_system.ids:
				var base_capacity: int = int(_weapon_system.definitions[weapon_id]["magazine_size"])
				var upgraded_capacity: int = maxi(base_capacity, roundi(float(base_capacity) * _magazine_multiplier))
				_weapon_system.set_weapon_capacity(weapon_id, upgraded_capacity, true)
		"combat_stims":
			_movement_speed_multiplier *= 1.08
	return true


func get_owned_upgrades() -> Dictionary:
	return _owned_upgrades.duplicate(true)


func get_upgrade_stacks(upgrade_id: String) -> int:
	return int(_owned_upgrades.get(upgrade_id, 0))


func get_damage_multiplier() -> float:
	return _damage_multiplier


func get_fire_rate_multiplier() -> float:
	return _fire_rate_multiplier


func get_reload_speed_multiplier() -> float:
	return _reload_speed_multiplier


func get_movement_speed_multiplier() -> float:
	return _movement_speed_multiplier


func get_max_health() -> float:
	return max_health


func apply_field_repair(amount: float) -> void:
	if health > 0.0 and is_finite(amount) and amount > 0.0:
		health = minf(max_health, health + amount)


func get_weapon_capacity(weapon_id: String) -> int:
	return int(_weapon_system.capacities.get(weapon_id, 0))


func get_stamina() -> int:
	return int(round(float(_motion_state["stamina"])))


func is_sliding() -> bool:
	return float(_motion_state["slideRemaining"]) > 0.0


func reset_movement() -> void:
	_motion_state = FPSControllerScript.create_state()
	velocity = Vector3.ZERO


func get_weapon_status() -> String:
	var profile: Dictionary = _weapon_system.get_active_profile()
	return "%s  %02d/%03d" % [
		str(profile["label"]),
		_weapon_system.get_current_magazine(),
		_weapon_system.get_current_reserve()
	]


func apply_damage(amount: float) -> void:
	if health <= 0.0 or _invulnerability_remaining > 0.0:
		return
	health = maxf(0.0, health - maxf(0.0, amount))


func respawn(spawn_position: Vector3) -> void:
	health = max_health
	global_position = spawn_position
	rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	_motion_state = FPSControllerScript.create_state()
	_weapon_system.reset()
	if _magazine_multiplier > 1.0:
		for weapon_id in _weapon_system.ids:
			var base_capacity: int = int(_weapon_system.definitions[weapon_id]["magazine_size"])
			var upgraded_capacity: int = maxi(base_capacity, roundi(float(base_capacity) * _magazine_multiplier))
			_weapon_system.set_weapon_capacity(weapon_id, upgraded_capacity, true)
	_weapon_recoil = 0.0
	_viewmodel_dip = 0.0
	_invulnerability_remaining = 2.5
	set_physics_process(true)


func is_invulnerable() -> bool:
	return _invulnerability_remaining > 0.0


func _on_mobile_move_changed(value: Vector2) -> void:
	_mobile_move_vector = value


func _on_mobile_look_changed(relative: Vector2) -> void:
	rotate_y(-relative.x * touch_sensitivity)
	camera.rotate_x(-relative.y * touch_sensitivity)
	camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-82.0), deg_to_rad(82.0))


func _on_mobile_action_pressed(action: String) -> void:
	match action:
		"fire":
			_mobile_fire_held = true
		"jump":
			_mobile_jump_requested = true
		"sprint":
			_mobile_sprint_held = true
		"crouch":
			_mobile_crouch_held = true
			_mobile_slide_requested = _mobile_sprint_held
		"reload":
			_mobile_reload_requested = true
		"weapon_next":
			_weapon_system.switch_next()


func _on_mobile_action_released(action: String) -> void:
	match action:
		"fire":
			_mobile_fire_held = false
		"sprint":
			_mobile_sprint_held = false
		"crouch":
			_mobile_crouch_held = false
