extends CharacterBody3D
class_name ArenaZeroPlayerController

const WeaponSystemScript = preload("res://scripts/weapon_system.gd")

@export var walk_speed: float = 5.6
@export var sprint_speed: float = 8.6
@export var crouch_speed: float = 3.1
@export var ground_acceleration: float = 22.0
@export var jump_velocity: float = 8.25
@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.004

@onready var camera: Camera3D = $Camera3D

var health: float = 100.0
var _weapon_system = WeaponSystemScript.new()
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _mobile_move_vector: Vector2 = Vector2.ZERO
var _mobile_fire_held: bool = false
var _mobile_sprint_held: bool = false
var _mobile_crouch_held: bool = false
var _mobile_jump_requested: bool = false
var _mobile_reload_requested: bool = false


func _ready() -> void:
	add_to_group("player")
	camera.current = true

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
	_weapon_system.tick(delta)

	if Input.is_action_just_pressed("reload") or _mobile_reload_requested:
		_weapon_system.begin_reload()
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

	var direction: Vector3 = (transform.basis * Vector3(movement_input.x, 0.0, movement_input.y)).normalized()
	var sprinting: bool = Input.is_action_pressed("sprint") or _mobile_sprint_held
	var crouching: bool = Input.is_action_pressed("crouch") or _mobile_crouch_held
	var target_speed: float = walk_speed

	if sprinting and not crouching:
		target_speed = sprint_speed
	elif crouching:
		target_speed = crouch_speed

	var horizontal_velocity: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var target_velocity: Vector3 = direction * target_speed
	horizontal_velocity = horizontal_velocity.move_toward(target_velocity, ground_acceleration * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump") or _mobile_jump_requested:
		velocity.y = jump_velocity

	_mobile_jump_requested = false
	move_and_slide()

	var desired_camera_height: float = 1.16 if crouching else 1.62
	camera.position.y = move_toward(camera.position.y, desired_camera_height, delta * 6.0)

	if Input.is_action_pressed("fire") or _mobile_fire_held:
		if _weapon_system.try_fire():
			_fire_hitscan()


func _fire_hitscan() -> void:
	var profile: Dictionary = _weapon_system.get_active_profile()
	var ray_origin: Vector3 = camera.global_position
	var ray_direction: Vector3 = -camera.global_transform.basis.z
	var ray_end: Vector3 = ray_origin + ray_direction * float(profile["range"])
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [get_rid()]

	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return

	var collider: Object = hit.get("collider")
	if collider != null and collider.has_method("take_damage"):
		collider.call("take_damage", float(profile["damage"]))


func get_weapon_status() -> String:
	var profile: Dictionary = _weapon_system.get_active_profile()
	return "%s  %02d/%03d" % [
		str(profile["label"]),
		_weapon_system.get_current_magazine(),
		_weapon_system.get_current_reserve()
	]


func apply_damage(amount: float) -> void:
	health = maxf(0.0, health - maxf(0.0, amount))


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
