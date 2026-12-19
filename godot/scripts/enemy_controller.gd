extends CharacterBody3D
class_name ArenaZeroEnemyController

signal died(enemy: Node)

const TacticalAIScript = preload("res://scripts/tactical_ai.gd")
const SquadTacticsScript = preload("res://scripts/squad_tactics.gd")

const RobotAtelierScript = preload("res://scripts/robot_atelier_skin.gd")
const ATELIER_SKINS := {
	"scout": preload("res://assets/robots/atelier/scout_atelier.scn"),
	"gunner": preload("res://assets/robots/atelier/gunner_atelier.scn"),
	"heavy": preload("res://assets/robots/atelier/heavy_atelier.scn"),
}
const ArmourArticulationScript = preload("res://scripts/armour_articulation.gd")
const ScoutArticulationScript = preload("res://scripts/scout_articulation.gd")
const HEAVY_ART: PackedScene = preload("res://assets/robots/heavy_armour.tscn")
const GUNNER_ART: PackedScene = preload("res://assets/robots/gunner_armour.tscn")
const SCOUT_ART: PackedScene = preload("res://assets/robots/scout_articulated.tscn")

const ROLE_PACKS: Dictionary = {
	"scout": preload("res://assets/robots/scout_relay_pack.tscn"),
	"gunner": preload("res://assets/robots/gunner_relay_pack.tscn"),
	"heavy": preload("res://assets/robots/heavy_relay_pack.tscn"),
}

const ARCHETYPES: Dictionary = {
	"scout": {
		"label": "SCOUT",
		"health": 78.0,
		"speed": 4.7,
		"damage": 12.0,
		"attack_rate": 0.92,
		"attack_range": 2.65,
		"attack_cooldown": 0.9,
		"body": Color(0.12, 0.30, 0.36, 1.0),
		"accent": Color(0.12, 0.88, 0.96, 1.0),
		"metallic": 0.58,
		"roughness": 0.34
	},
	"gunner": {
		"label": "GUNNER",
		"health": 118.0,
		"speed": 3.35,
		"damage": 8.0,
		"attack_rate": 1.12,
		"attack_range": 16.0,
		"attack_cooldown": 1.12,
		"body": Color(0.26, 0.24, 0.18, 1.0),
		"accent": Color(1.0, 0.56, 0.16, 1.0),
		"metallic": 0.72,
		"roughness": 0.42
	},
	"heavy": {
		"label": "HEAVY",
		"health": 245.0,
		"speed": 2.45,
		"damage": 23.0,
		"attack_rate": 1.38,
		"attack_range": 3.45,
		"attack_cooldown": 1.38,
		"body": Color(0.25, 0.15, 0.16, 1.0),
		"accent": Color(1.0, 0.19, 0.12, 1.0),
		"metallic": 0.82,
		"roughness": 0.3
	}
}

@export var archetype: String = "scout"
var health: float = 78.0
var max_health: float = 78.0
var squad_id: String = ""
var squad_role: String = ""
var squad_slot: int = 0
var strafe_sign: float = 1.0
var wave_number: int = 1
var target_node: Node3D
var _navigation_grid: Dictionary = {}
var _brain: Dictionary = {}
var _body_material: StandardMaterial3D
var _accent_material: StandardMaterial3D
var _telegraph_indicator: MeshInstance3D
var _collision: CollisionShape3D
var _visual_root: Node3D
var _scout_art: ScoutArticulationScript
var _armour_articulation: ArmourArticulationScript
var _atelier_paints: Array[StandardMaterial3D] = []
var _gravity: float = 22.0
var _is_dead: bool = false
var _is_telegraphing: bool = false
var _contact_relay_timer: float = 0.0
var _damage_flash_timer: float = 0.0
var _seed: int = 1


func configure(enemy_type: String, target: Node3D, navigation_grid: Dictionary, assignment: Dictionary, wave: int = 1, seed: int = 1) -> void:
	archetype = enemy_type if ARCHETYPES.has(enemy_type) else "scout"
	target_node = target
	_navigation_grid = navigation_grid
	squad_id = str(assignment.get("squad_id", ""))
	squad_role = str(assignment.get("role", ""))
	squad_slot = int(assignment.get("slot", 0))
	strafe_sign = float(assignment.get("strafe_sign", 1.0))
	wave_number = maxi(1, wave)
	_seed = seed & 0x7FFFFFFF
	var profile: Dictionary = ARCHETYPES[archetype]
	max_health = float(profile["health"]) * (1.0 + float(wave_number - 1) * 0.075)
	health = max_health
	_brain = TacticalAIScript.create_tactical_brain(archetype, _target_point(), _seed)
	_brain["strafe_sign"] = strafe_sign
	_brain["last_position"] = Vector2(position.x, position.z)


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("hostile_enemies")
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	_build_character()
	_update_health_tint()


func _physics_process(delta: float) -> void:
	if _is_dead or target_node == null or not is_instance_valid(target_node):
		return
	var dt: float = minf(delta, 0.05)
	_contact_relay_timer = maxf(0.0, _contact_relay_timer - dt)
	_damage_flash_timer = maxf(0.0, _damage_flash_timer - dt)

	var position_2d := Vector2(global_position.x, global_position.z)
	var target_position: Vector2 = _target_point()
	var obstacles: Array = _navigation_grid.get("obstacles", [])
	var has_sight: bool = TacticalAIScript.has_line_of_sight_2d(position_2d, target_position, obstacles, 0.06)
	var distance_to_target: float = position_2d.distance_to(target_position)
	if has_sight:
		_brain["last_known"] = target_position
		_brain["lost_sight_time"] = 0.0
		if _contact_relay_timer <= 0.0:
			SquadTacticsScript.relay_squad_contact(self, get_tree().get_nodes_in_group("hostile_enemies"), target_position)
			_contact_relay_timer = 0.72
	else:
		_brain["lost_sight_time"] = float(_brain["lost_sight_time"]) + dt

	var can_attack: bool = _can_attack(distance_to_target, has_sight)
	var attack_result: Dictionary = TacticalAIScript.step_tactical_brain(
		_brain,
		dt,
		archetype,
		can_attack,
		has_sight,
		float(ARCHETYPES[archetype]["attack_rate"])
	)
	_set_telegraph(bool(attack_result["telegraph"]))
	if bool(attack_result["attack"]):
		_execute_attack(distance_to_target, has_sight)

	var last_known: Vector2 = _brain["last_known"]
	var waypoint: Variant = TacticalAIScript.update_tactical_path(
		_brain,
		position_2d,
		last_known,
		_navigation_grid,
		obstacles,
		dt,
		archetype,
		squad_role
	)
	var should_hold: bool = archetype == "gunner" and has_sight and distance_to_target >= 7.0 and distance_to_target <= 16.0
	if str(_brain["state"]) == "windup" or str(_brain["state"]) == "recover":
		should_hold = true
	var desired_direction := Vector2.ZERO
	if not should_hold and waypoint is Vector2:
		desired_direction = (waypoint as Vector2 - position_2d).normalized()
	elif not should_hold and waypoint == null and position_2d.distance_to(Vector2(_brain["goal"])) > 0.8:
		if TacticalAIScript.is_segment_clear_2d(position_2d, Vector2(_brain["goal"]), obstacles, float(_navigation_grid.get("clearance", 0.8)) * 0.85):
			desired_direction = (Vector2(_brain["goal"]) - position_2d).normalized()

	var allies: Array = get_tree().get_nodes_in_group("hostile_enemies")
	var separation: Vector2 = SquadTacticsScript.calculate_squad_separation(global_position, allies, squad_id, self, 2.35)
	desired_direction += separation * 0.85
	if desired_direction.length_squared() > 1.0:
		desired_direction = desired_direction.normalized()

	var speed: float = float(ARCHETYPES[archetype]["speed"])
	var acceleration: float = 13.0 if is_on_floor() else 4.0
	velocity.x = move_toward(velocity.x, desired_direction.x * speed, acceleration * dt)
	velocity.z = move_toward(velocity.z, desired_direction.y * speed, acceleration * dt)
	if not is_on_floor():
		velocity.y -= _gravity * dt
	else:
		velocity.y = -0.15
	move_and_slide()
	var actual_position := Vector2(global_position.x, global_position.z)
	var previous_position: Vector2 = _brain.get("last_position", actual_position)
	if actual_position.distance_to(previous_position) < 0.025 and desired_direction.length() > 0.3:
		_brain["stuck_time"] = float(_brain["stuck_time"]) + dt
		if float(_brain["stuck_time"]) >= 0.8:
			strafe_sign *= -1.0
			_brain["strafe_sign"] = strafe_sign
			_brain["repath_timer"] = 0.0
			_brain["stuck_time"] = 0.0
	else:
		_brain["stuck_time"] = 0.0
	_brain["last_position"] = actual_position
	_face_target_or_velocity(desired_direction)
	if dt > 0.0:
		var actual_delta: Vector2 = actual_position - position_2d
		var local_motion: Vector3 = global_transform.basis.orthonormalized().inverse() * Vector3(actual_delta.x, 0.0, actual_delta.y) / dt
		var gait := Vector2(local_motion.x, local_motion.z)
		if _scout_art != null:
			_scout_art.animate_motion(dt, gait)
		elif _armour_articulation != null:
			_armour_articulation.animate_pose(dt, gait, speed, _is_telegraphing, bool(attack_result["attack"]))


func _target_point() -> Vector2:
	if target_node == null or not is_instance_valid(target_node):
		return Vector2.ZERO
	return Vector2(target_node.global_position.x, target_node.global_position.z)


func _can_attack(distance_to_target: float, has_sight: bool) -> bool:
	if not has_sight:
		return false
	if archetype == "gunner":
		return distance_to_target >= 6.5 and distance_to_target <= 16.5
	return distance_to_target <= float(ARCHETYPES[archetype]["attack_range"])


func _execute_attack(distance_to_target: float, has_sight: bool) -> void:
	if target_node == null or not is_instance_valid(target_node) or not target_node.has_method("apply_damage"):
		return
	if archetype == "gunner":
		if has_sight and distance_to_target <= 17.5:
			target_node.call("apply_damage", float(ARCHETYPES[archetype]["damage"]))
	else:
		var maximum_range: float = float(ARCHETYPES[archetype]["attack_range"]) + 0.45
		if has_sight and distance_to_target <= maximum_range:
			target_node.call("apply_damage", float(ARCHETYPES[archetype]["damage"]))


func _face_target_or_velocity(direction: Vector2) -> void:
	var look_direction: Vector2 = direction
	if target_node != null and is_instance_valid(target_node):
		look_direction = Vector2(target_node.global_position.x - global_position.x, target_node.global_position.z - global_position.z)
	if look_direction.length_squared() > 0.0001:
		rotation.y = atan2(-look_direction.x, -look_direction.y)


func _build_character() -> void:
	_collision = CollisionShape3D.new()
	_collision.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.39 if archetype != "heavy" else 0.52
	capsule.height = 1.8 if archetype != "heavy" else 2.05
	_collision.shape = capsule
	_collision.position.y = capsule.height * 0.5
	add_child(_collision)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	_visual_root.position.y = 0.9 if archetype != "heavy" else 1.02
	_visual_root.scale = Vector3.ONE * (0.9 if archetype == "scout" else 1.0 if archetype == "gunner" else 1.16)
	add_child(_visual_root)

	var profile: Dictionary = ARCHETYPES[archetype]
	_body_material = _make_material(profile["body"], profile["metallic"], profile["roughness"], Color(0.015, 0.035, 0.045))
	_accent_material = _make_material(profile["accent"], 0.45, 0.28, profile["accent"])
	var dark_material := _make_material(Color(0.025, 0.045, 0.06), 0.82, 0.3, Color(0.0, 0.08, 0.1))

	var role_armour: Node3D
	if archetype == "scout":
		_scout_art = SCOUT_ART.instantiate() as ScoutArticulationScript
		_visual_root.add_child(_scout_art)
		var armour := _scout_art.get_node("Chassis/ChestArmour") as MeshInstance3D
		armour.material_override = _body_material
	elif archetype == "gunner":
		var gunner_art := GUNNER_ART.instantiate() as Node3D
		_visual_root.add_child(gunner_art)
		role_armour = gunner_art
		var shell := gunner_art.get_node("TorsoShell") as MeshInstance3D
		shell.material_override = _body_material
	else:
		var heavy_art := HEAVY_ART.instantiate() as Node3D
		_visual_root.add_child(heavy_art)
		role_armour = heavy_art
		var shell := heavy_art.get_node("TorsoShell") as MeshInstance3D
		shell.material_override = _body_material
		var heavy_optic := heavy_art.get_node("VerticalOptic") as MeshInstance3D
		heavy_optic.material_override = _accent_material

	var pack_scene: PackedScene = ROLE_PACKS[archetype]
	var pack := pack_scene.instantiate() as Node3D
	pack.name = "RolePack"
	_visual_root.add_child(pack)

	if archetype != "scout":
		var barrel := BoxMesh.new()
		barrel.size = Vector3(0.14, 0.14, 0.82) if archetype == "gunner" else Vector3(0.25, 0.22, 0.68)
		var barrel_view := _add_mesh(_visual_root, "WeaponBarrel", barrel, dark_material, Vector3(0.43, 0.12, -0.42))
		var muzzle := SphereMesh.new()
		muzzle.radius = 0.085
		muzzle.height = 0.17
		var muzzle_view := _add_mesh(_visual_root, "MuzzleCell", muzzle, _accent_material, Vector3(0.43, 0.12, -0.84))
		_armour_articulation = ArmourArticulationScript.new() as ArmourArticulationScript
		_armour_articulation.name = "ArmourArticulation"
		_visual_root.add_child(_armour_articulation)
		_armour_articulation.bind(role_armour, archetype == "heavy", barrel_view, muzzle_view)

	var atelier_rig: Node3D = _scout_art if archetype == "scout" else role_armour
	_atelier_paints = RobotAtelierScript.mount(atelier_rig, ATELIER_SKINS[archetype], archetype == "scout")

	_telegraph_indicator = MeshInstance3D.new()
	_telegraph_indicator.name = "AttackTelegraph"
	var indicator_mesh := SphereMesh.new()
	indicator_mesh.radius = 0.11
	indicator_mesh.height = 0.22
	_telegraph_indicator.mesh = indicator_mesh
	_telegraph_indicator.position = Vector3(0.0, 1.15, 0.0)
	_telegraph_indicator.material_override = _make_material(Color(1.0, 0.2, 0.08), 0.1, 0.25, Color(1.0, 0.08, 0.015))
	_telegraph_indicator.visible = false
	add_child(_telegraph_indicator)


func _add_mesh(parent: Node3D, mesh_name: String, mesh: Mesh, material: Material, mesh_position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = mesh_position
	parent.add_child(instance)
	return instance


func _make_material(color: Color, metallic: float, roughness: float, glow: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	material.emission_enabled = true
	material.emission = glow
	material.emission_energy_multiplier = 0.42
	return material


func _set_telegraph(enabled: bool) -> void:
	if _is_telegraphing == enabled:
		return
	_is_telegraphing = enabled
	if _telegraph_indicator != null:
		_telegraph_indicator.visible = enabled
	if _body_material != null:
		_body_material.emission = Color(1.0, 0.07, 0.015) if enabled else Color(0.015, 0.035, 0.045)
		_body_material.emission_energy_multiplier = 1.15 if enabled else 0.42


func _update_health_tint() -> void:
	if _body_material != null and _damage_flash_timer > 0.0:
		_body_material.albedo_color = Color(0.95, 0.24, 0.18)
	elif _body_material != null:
		_body_material.albedo_color = ARCHETYPES[archetype]["body"]
	for paint in _atelier_paints:
		var base_color: Color = paint.get_meta("atelier_base_color")
		paint.albedo_color = base_color.lerp(Color(1.0, 0.14, 0.065), 0.72) if _damage_flash_timer > 0.0 else base_color


func _process(_delta: float) -> void:
	_update_health_tint()


func set_navigation_grid(value: Dictionary) -> void:
	_navigation_grid = value
	_brain["repath_timer"] = 0.0


func get_hit_target() -> Dictionary:
	return {
		"id": name,
		"target": self,
		"zones": [
			{
				"zone": "head",
				"center": global_position + Vector3(0.0, 1.55 if archetype != "heavy" else 1.75, 0.0),
				"radius": 0.3 if archetype != "heavy" else 0.36,
				"damageMultiplier": 2.0
			},
			{
				"zone": "torso",
				"center": global_position + Vector3(0.0, 0.94 if archetype != "heavy" else 1.05, 0.0),
				"radius": 0.48 if archetype != "heavy" else 0.61,
				"damageMultiplier": 1.0
			}
		]
	}


func take_damage(amount: float, zone: String = "torso", damage_multiplier: float = 1.0) -> void:
	if _is_dead:
		return
	health = maxf(0.0, health - maxf(0.0, amount) * maxf(0.0, damage_multiplier))
	_damage_flash_timer = 0.12
	_update_health_tint()
	if health <= 0.0:
		_die()


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	_set_telegraph(false)
	collision_layer = 0
	collision_mask = 0
	if _collision != null:
		_collision.set_deferred("disabled", true)
	if _visual_root != null:
		_visual_root.visible = false
	died.emit(self)
	_remove_after_death()


func _remove_after_death() -> void:
	await get_tree().create_timer(0.65).timeout
	if is_instance_valid(self):
		queue_free()


func receive_squad_contact(contact: Vector2) -> bool:
	var previous: Vector2 = _brain.get("last_known", Vector2.ZERO)
	if previous.distance_to(contact) <= 1.25 and float(_brain.get("lost_sight_time", 0.0)) <= 0.35:
		return false
	_brain["last_known"] = contact
	_brain["lost_sight_time"] = 0.0
	_brain["repath_timer"] = 0.0
	return true


func get_squad_id() -> String:
	return squad_id


func get_squad_slot() -> int:
	return squad_slot


func get_archetype_label() -> String:
	return str(ARCHETYPES[archetype]["label"])


func get_ai_state() -> String:
	return str(_brain.get("state", "approach"))


func get_threat_snapshot() -> Dictionary:
	if _is_dead:
		return {}
	var distance_to_player: float = global_position.distance_to(target_node.global_position) if target_node != null and is_instance_valid(target_node) else 99.0
	var speed: float = float(ARCHETYPES[archetype]["speed"])
	var time_to_impact: float
	if str(_brain.get("state", "")) == "windup":
		time_to_impact = maxf(0.0, float(_brain.get("state_time", 0.0)))
	else:
		time_to_impact = distance_to_player / maxf(0.5, speed) + float(_brain.get("attack_cooldown", 0.0))
	var severity: float = 3.0 if archetype == "heavy" else 2.1 if archetype == "gunner" else 1.0
	return {
		"position": Vector2(global_position.x, global_position.z),
		"severity": severity,
		"time_to_impact": time_to_impact,
		"kind": str(ARCHETYPES[archetype]["label"]),
		"enemy": self
	}


func get_health_ratio() -> float:
	return health / maxf(1.0, max_health)
