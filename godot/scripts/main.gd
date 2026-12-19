extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const MOBILE_HUD_SCENE: PackedScene = preload("res://scenes/mobile_hud.tscn")
const RELAY_BAY_SIGN: PackedScene = preload("res://assets/environment/relay_bay_sign.tscn")
const SERVICE_GATE: PackedScene = preload("res://assets/environment/service_gate.tscn")
const RelayConsoleDisplayScript = preload("res://scripts/relay_console_display.gd")
const RELAY_CONSOLE: PackedScene = preload("res://assets/environment/relay_console.tscn")
const TARGET_SCRIPT: Script = preload("res://scripts/training_target.gd")
const ENEMY_SCRIPT: Script = preload("res://scripts/enemy_controller.gd")
const SEGMENTED_COVER_TRIM: PackedScene = preload("res://assets/environment/segmented_cover_trim.tscn")
const COVER_SCRIPT: Script = preload("res://scripts/cover_system.gd")
const TacticalAIScript = preload("res://scripts/tactical_ai.gd")
const SquadTacticsScript = preload("res://scripts/squad_tactics.gd")
const ThreatAwarenessScript = preload("res://scripts/threat_awareness.gd")
const UpgradeSystemScript = preload("res://scripts/upgrade_system.gd")
const WaveReadoutScript = preload("res://scripts/wave_readout.gd")
const EncounterCuesScript = preload("res://scripts/encounter_cues.gd")
const RelayLinkScript = preload("res://scripts/relay_link.gd")
const RELAY_LINK_MARKER: PackedScene = preload("res://assets/environment/relay_link_marker.tscn")

const RelaySceneryScript = preload("res://scripts/relay_scenery.gd")
const RelayDuskShader = preload("res://assets/environment/relay_dusk.gdshader")
const ArenaRecordScript = preload("res://scripts/arena_record.gd")
const EAST_SIGNAL_RACK: PackedScene = preload("res://assets/environment/east_signal_rack.tscn")
const COOLANT_MANIFOLD: PackedScene = preload("res://assets/environment/coolant_manifold.tscn")
const RESERVE_ALARM: PackedScene = preload("res://assets/environment/reserve_alarm.tscn")
const SPLIT_WAVE: int = 3
const RELAY_RESERVE_COUNT: int = 2
const RESERVE_ARRIVAL_SECONDS: float = 2.0
const WAVE_SPAWN_POINTS: Array[Vector3] = [
	Vector3(-13.0, 0.0, -12.0),
	Vector3(13.0, 0.0, -12.0),
	Vector3(-13.0, 0.0, 1.0),
	Vector3(13.0, 0.0, 1.0),
	Vector3(-8.0, 0.0, -13.0),
	Vector3(8.0, 0.0, -13.0),
	Vector3(-13.0, 0.0, -7.0),
	Vector3(13.0, 0.0, -7.0),
	Vector3(-5.0, 0.0, 13.0),
	Vector3(5.0, 0.0, 13.0)
]

const ARRIVAL_CUE_SECONDS: float = 3.2
const WAVE_CUE_SECONDS: float = 1.8
const RELAY_RESULT_SECONDS: float = 2.4

var _player: CharacterBody3D
var _target: StaticBody3D
var _status_label: Label
var _wave_label: Label
var _encounter_cues: EncounterCuesScript
var _mobile_controls: ArenaZeroMobileControls
var _cue_label: Label
var _has_game_focus: bool = true
var _relay_link := RelayLinkScript.new()
var _relay_result_remaining: float = 0.0
var _relay_restored_hp: int = 0
var _relay_console: RelayConsoleDisplayScript
var _relay_zone: Node3D
var _relay_zone_label: Label3D
var _navigation_grid: Dictionary = {}
var _alive_enemies: Array[Node] = []
var _wave_number: int = 1
var _eliminations: int = 0
var _intermission_remaining: float = -1.0
var _reserve_alarm_signals: Array[Node3D] = []
var _reserve_types: Array[String] = []
var _reserve_first_index: int = 0
var _reserve_remaining: float = -1.0
var _reserve_notice_remaining: float = 0.0
var _wave_cue_remaining: float = 0.0
var _respawn_remaining: float = -1.0
var _upgrade_selection_active: bool = false
var _upgrade_overlay: ColorRect
var _upgrade_heading: Label
var _upgrade_record_label: Label
var _arena_record := ArenaRecordScript.new()
var _new_wave_record: bool = false
var _upgrade_choice_container: HBoxContainer
var _restart_open: Button
var _restart_row: HBoxContainer
var _restart_armed: bool = false
var _restart_queued: bool = false
var _pre_upgrade_mouse_mode: Input.MouseMode
const RESTART_MUTE_META: StringName = &"arena_zero_restart_mute"


func _ready() -> void:
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
		DisplayServer.screen_set_keep_on(true)

	_build_world()
	_build_arena()
	_rebuild_navigation_grid()

	var mobile_hud: Node = MOBILE_HUD_SCENE.instantiate()
	mobile_hud.name = "MobileHUD"
	add_child(mobile_hud)

	_encounter_cues = EncounterCuesScript.new()
	_encounter_cues.name = "EncounterCues"
	add_child(_encounter_cues)
	_mobile_controls = mobile_hud.get_node("TouchControls") as ArenaZeroMobileControls
	_mobile_controls.action_pressed.connect(_on_misc_mobile_action)

	_player = PLAYER_SCENE.instantiate()
	_player.name = "Player"
	_player.position = Vector3(0.0, 0.0, 8.0)
	add_child(_player)

	_target = _create_target()
	_build_hud()
	var tree := get_tree()
	if tree.has_meta(RESTART_MUTE_META):
		_set_cues_muted(bool(tree.get_meta(RESTART_MUTE_META)))
		tree.remove_meta(RESTART_MUTE_META)
	_spawn_wave()


func _notification(what: int) -> void:
	if _encounter_cues == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_has_game_focus = false
		_relay_result_remaining = 0.0
		if _restart_armed and not _restart_queued:
			_set_restart_confirmation(false)
		_encounter_cues.set_focused(false)
		if _player != null and _relay_zone != null:
			_update_relay_link(0.0)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_has_game_focus = true
		_encounter_cues.set_focused(true)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_M or event.keycode == KEY_M):
		_toggle_cues()
		get_viewport().set_input_as_handled()


func _on_misc_mobile_action(action: String) -> void:
	if action == "audio_cues":
		_toggle_cues()


func _toggle_cues() -> void:
	_set_cues_muted(not _encounter_cues.muted)


func _set_cues_muted(value: bool) -> void:
	_encounter_cues.set_muted(value)
	_mobile_controls.set_cues_muted(value)
	if _cue_label != null:
		_cue_label.text = "M  //  CUES OFF" if _encounter_cues.muted else "M  //  CUES ON"

func _process(delta: float) -> void:
	if _status_label == null or _player == null:
		return

	_wave_cue_remaining = maxf(0.0, _wave_cue_remaining - delta)
	_tick_wave_reserve(delta)

	if not _upgrade_selection_active and _alive_enemies.is_empty() and _intermission_remaining >= 0.0:
		_intermission_remaining = maxf(0.0, _intermission_remaining - delta)
		if _intermission_remaining <= 0.0:
			_wave_number += 1
			_spawn_wave()

	if float(_player.get("health")) <= 0.0 and _respawn_remaining < 0.0:
		_respawn_remaining = 3.0
		_player.set_physics_process(false)
	if _respawn_remaining >= 0.0:
		_respawn_remaining = maxf(0.0, _respawn_remaining - delta)
		if _respawn_remaining <= 0.0:
			_player.call("respawn", Vector3(0.0, 0.0, 8.0))
			if _upgrade_selection_active:
				_player.set_physics_process(false)
			_respawn_remaining = -1.0

	_relay_result_remaining = maxf(0.0, _relay_result_remaining - delta)
	_update_relay_link(delta)

	var player_health: int = int(_player.get("health"))
	var stamina: int = int(_player.call("get_stamina"))
	var weapon_status: String = str(_player.call("get_weapon_status"))
	var movement_status: String = "DOWNED // RESPAWN %02d" % ceili(_respawn_remaining) if _respawn_remaining >= 0.0 else "SLIDE" if bool(_player.call("is_sliding")) else "COMBAT READY"
	var target_health: int = int(_target.get("health")) if _target != null and is_instance_valid(_target) else 0
	var threats: Array[Dictionary] = []
	for enemy in get_tree().get_nodes_in_group("hostile_enemies"):
		if is_instance_valid(enemy) and enemy.has_method("get_threat_snapshot"):
			var threat: Dictionary = enemy.call("get_threat_snapshot")
			if not threat.is_empty():
				threats.append(threat)
	var primary_threat: Dictionary = ThreatAwarenessScript.select_primary_threat(
		Vector2(_player.global_position.x, _player.global_position.z),
		_player.rotation.y,
		threats,
		22.0
	)
	var threat_text: String = "CLEAR // NO CONTACT"
	if not primary_threat.is_empty():
		threat_text = "%s // %s // %04.1f M" % [
			str(primary_threat["sector"]),
			str(primary_threat["kind"]),
			float(primary_threat["distance"])
		]
	var status_text: String = "VITALS   %03d HP     %03d STA\nMODE   %s\n%s\nTHREAT   %s\nHOSTILES   %02d     ELIMINATED   %03d\nTRAINING DRONE   %03d HP" % [
		player_health,
		stamina,
		movement_status,
		weapon_status,
		threat_text,
		_alive_enemies.size(),
		_eliminations,
		target_health
	]
	if _wave_number >= 2:
		var objective_line: String = "NORTH RING // UP TO +25 HP"
		if _relay_link.completed:
			objective_line = "+%d HP RESTORED" % _relay_restored_hp if _relay_result_remaining > 0.0 else "ONLINE"
		elif _relay_link.charge > 0.0:
			objective_line = "SYNC %02d%%" % _relay_link.percent()
		elif float(_player.get("health")) >= float(_player.call("get_max_health")):
			objective_line = "READY WHEN DAMAGED"
		status_text += "\nRELAY 01   " + objective_line
	if status_text != _status_label.text:
		_status_label.text = status_text
	_refresh_wave_hud()


func _update_relay_link(delta: float) -> void:
	var health_before: float = float(_player.get("health"))
	var full_health: bool = health_before >= float(_player.call("get_max_health"))
	var eligible: bool = _has_game_focus and _wave_number >= 2 and not _upgrade_selection_active and _intermission_remaining < 0.0 and not _alive_enemies.is_empty() and health_before > 0.0 and not full_health
	_relay_zone.visible = _wave_number >= 2
	var offset: Vector3 = _player.global_position - _relay_zone.global_position
	if _relay_link.step(delta, eligible, offset):
		_player.call("apply_field_repair", RelayLinkScript.REPAIR_HP)
		# Match the integer VITALS readout rather than claim a flat 25 HP.
		_relay_restored_hp = int(float(_player.get("health"))) - int(health_before)
		_relay_result_remaining = RELAY_RESULT_SECONDS
	var mark: String = "RELAY LINK  //  STANDBY" if full_health else "RELAY LINK  //  HOLD"
	if _relay_link.completed:
		mark = "LINK ONLINE"
	elif _relay_link.charge > 0.0:
		mark = "SYNC  %02d%%" % _relay_link.percent()
	if mark != _relay_zone_label.text:
		_relay_zone_label.text = mark
	_relay_console.present(_wave_number >= 2, eligible, _relay_link.completed, _relay_link.percent())


func _refresh_wave_hud() -> void:
	if _wave_label == null:
		return
	var caption := WaveReadoutScript.format_line(
		_wave_number,
		_wave_cue_remaining,
		_upgrade_selection_active,
		_intermission_remaining if _alive_enemies.is_empty() else -1.0,
		_respawn_remaining,
		_reserve_remaining,
		_reserve_notice_remaining
	)
	if caption != _wave_label.text:
		_wave_label.text = caption


func _build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	var backdrop_material := ShaderMaterial.new()
	backdrop_material.shader = RelayDuskShader
	var sky := Sky.new()
	sky.sky_material = backdrop_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.36, 0.44, 0.54, 1.0)
	environment.ambient_light_energy = 0.75
	environment.ambient_light_sky_contribution = 0.18
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.25, 0.31, 0.43, 1.0)
	environment.fog_density = 0.0037
	environment.fog_sky_affect = 0.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.28
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	world_environment.environment = environment
	add_child(world_environment)

	var key_light := DirectionalLight3D.new()
	key_light.name = "ArenaKeyLight"
	key_light.rotation_degrees = Vector3(-52.0, -32.0, 0.0)
	key_light.light_energy = 1.31
	key_light.light_color = Color(1.0, 0.80, 0.67)
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 32.0
	add_child(key_light)

	var fill_light := OmniLight3D.new()
	fill_light.name = "CoreFillLight"
	fill_light.position = Vector3(0.0, 5.0, -2.0)
	fill_light.light_color = Color(0.12, 0.58, 0.72)
	fill_light.light_energy = 1.4
	fill_light.omni_range = 13.0
	fill_light.shadow_enabled = false
	add_child(fill_light)


func _set_reserve_alarm(active: bool) -> void:
	for signal_display in _reserve_alarm_signals:
		signal_display.visible = active


func _mount_reserve_alarm(arena: Node3D, alarm_name: String, placement: Vector3, rotation_y: float) -> void:
	var alarm := RESERVE_ALARM.instantiate() as Node3D
	alarm.name = alarm_name
	alarm.position = placement
	alarm.rotation.y = rotation_y
	arena.add_child(alarm)
	_reserve_alarm_signals.append(alarm.get_node("Signal") as Node3D)


func _build_arena() -> void:
	var arena := Node3D.new()
	arena.name = "Arena"
	add_child(arena)
	var scenery := RelaySceneryScript.new()
	scenery.name = "RelayDuskScenery"
	arena.add_child(scenery)
	_mount_reserve_alarm(arena, "NorthReserveAlarm", Vector3(-4.0, 2.65, -16.36), 0.0)
	_mount_reserve_alarm(arena, "SouthReserveAlarm", Vector3(-4.0, 2.65, 16.36), PI)

	# Decorative west-side landmark stays behind the playable navigation boundary.
	var coolant := COOLANT_MANIFOLD.instantiate() as Node3D
	coolant.name = "WestCoolantManifold"
	coolant.position = Vector3(-16.47, 1.46, 6.25)
	coolant.rotation.y = PI / 2.0
	arena.add_child(coolant)

	# An amber service rack balances the coolant bay without implying an objective.
	var signal_rack := EAST_SIGNAL_RACK.instantiate() as Node3D
	signal_rack.position = Vector3(16.47, 1.60, 6.25)
	signal_rack.rotation.y = -PI / 2.0
	arena.add_child(signal_rack)

	# Mount onto the north wall; keep the sightline marker out of collision and pathfinding.
	var relay_bay_sign: Node3D = RELAY_BAY_SIGN.instantiate()
	relay_bay_sign.name = "RelayBayLandmark"
	relay_bay_sign.position = Vector3(4.0, 2.64, -16.37)
	arena.add_child(relay_bay_sign)

	# A wall console marks the command bay without creating a new interaction.
	_relay_console = RELAY_CONSOLE.instantiate() as RelayConsoleDisplayScript
	_relay_console.name = "NorthRelayConsole"
	_relay_console.position = Vector3(4.0, 1.27, -16.34)
	arena.add_child(_relay_console)

	_relay_zone = RELAY_LINK_MARKER.instantiate()
	_relay_zone.name = "RelayLinkMarker"
	_relay_zone.position = Vector3(4.0, 0.0, -13.0)
	arena.add_child(_relay_zone)
	_relay_zone_label = _relay_zone.get_node("ChargeText") as Label3D

	# The gate is a sealed facade; the existing SouthWall owns all collision.
	var service_gate: Node3D = SERVICE_GATE.instantiate()
	service_gate.name = "SouthServiceGate"
	service_gate.position = Vector3(0.0, 0.0, 16.43)
	service_gate.rotation.y = PI
	arena.add_child(service_gate)

	var floor_material := _make_material(Color(0.055, 0.075, 0.095), 0.76, 0.42)
	var wall_material := _make_material(Color(0.085, 0.12, 0.16), 0.78, 0.34)
	var cover_material := _make_material(Color(0.14, 0.19, 0.23), 0.68, 0.4)
	var accent_material := _make_material(Color(0.02, 0.26, 0.32), 0.45, 0.3, Color(0.0, 0.38, 0.52))
	var warning_material := _make_material(Color(0.35, 0.15, 0.055), 0.35, 0.48, Color(0.8, 0.18, 0.025))
	var panel_material := _make_material(Color(0.035, 0.07, 0.09), 0.82, 0.34)
	var light_strip_material := _make_material(Color(0.025, 0.22, 0.28), 0.35, 0.24, Color(0.0, 0.48, 0.72))

	_add_box(arena, "Floor", Vector3(0.0, -0.5, 0.0), Vector3(34.0, 1.0, 34.0), floor_material, true, "concrete", false, false)
	_add_box(arena, "NorthWall", Vector3(0.0, 2.0, -17.0), Vector3(34.0, 4.0, 1.0), wall_material)
	_add_box(arena, "SouthWall", Vector3(0.0, 2.0, 17.0), Vector3(34.0, 4.0, 1.0), wall_material)
	_add_box(arena, "WestWall", Vector3(-17.0, 2.0, 0.0), Vector3(1.0, 4.0, 34.0), wall_material)
	_add_box(arena, "EastWall", Vector3(17.0, 2.0, 0.0), Vector3(1.0, 4.0, 34.0), wall_material)

	_add_box(arena, "CoverLeft", Vector3(-4.2, 0.7, 0.2), Vector3(2.5, 1.4, 1.25), cover_material, true, "composite", true)
	_add_box(arena, "CoverRight", Vector3(4.2, 0.7, -2.8), Vector3(2.5, 1.4, 1.25), cover_material, true, "composite", true)
	_add_box(arena, "CoverNorthWest", Vector3(-8.0, 0.62, -8.2), Vector3(2.2, 1.24, 1.0), cover_material, true, "composite", true)
	_add_box(arena, "CoverNorthEast", Vector3(8.0, 0.62, -8.2), Vector3(2.2, 1.24, 1.0), cover_material, true, "composite", true)
	_add_box(arena, "CentrePillar", Vector3(0.0, 1.6, -3.8), Vector3(1.0, 3.2, 1.0), wall_material)
	_add_box(arena, "WestPillar", Vector3(-12.0, 1.5, 0.0), Vector3(0.8, 3.0, 0.8), wall_material)
	_add_box(arena, "EastPillar", Vector3(12.0, 1.5, 0.0), Vector3(0.8, 3.0, 0.8), wall_material)

	_add_box(arena, "NorthAccent", Vector3(0.0, 3.35, -16.42), Vector3(10.0, 0.08, 0.05), accent_material, false, "concrete", false, false)
	_add_box(arena, "SouthAccent", Vector3(0.0, 3.35, 16.42), Vector3(10.0, 0.08, 0.05), accent_material, false, "concrete", false, false)
	_add_box(arena, "LaneMarkLeft", Vector3(-7.2, 0.012, 0.0), Vector3(0.08, 0.02, 25.0), accent_material, false, "concrete", false, false)
	_add_box(arena, "LaneMarkRight", Vector3(7.2, 0.012, 0.0), Vector3(0.08, 0.02, 25.0), accent_material, false, "concrete", false, false)
	_add_box(arena, "HazardStripNorth", Vector3(0.0, 0.015, -14.5), Vector3(12.0, 0.025, 0.12), warning_material, false, "concrete", false, false)
	_add_box(arena, "HazardStripSouth", Vector3(0.0, 0.015, 14.5), Vector3(12.0, 0.025, 0.12), warning_material, false, "concrete", false, false)

	for panel_index in range(7):
		var panel_x: float = -12.0 + float(panel_index) * 4.0
		_add_box(arena, "NorthWallPanel_%02d" % panel_index, Vector3(panel_x, 2.0, -16.43), Vector3(2.9, 2.5, 0.055), panel_material, false, "concrete", false, false)
		if panel_index != 3: # Centre panel replaced by the sealed service gate.
			_add_box(arena, "SouthWallPanel_%02d" % panel_index, Vector3(panel_x, 2.0, 16.43), Vector3(2.9, 2.5, 0.055), panel_material, false, "concrete", false, false)
		_add_box(arena, "NorthWallLight_%02d" % panel_index, Vector3(panel_x, 3.55, -16.37), Vector3(1.2, 0.055, 0.025), light_strip_material, false, "concrete", false, false)
		_add_box(arena, "SouthWallLight_%02d" % panel_index, Vector3(panel_x, 3.55, 16.37), Vector3(1.2, 0.055, 0.025), light_strip_material, false, "concrete", false, false)

	for beam_index in range(5):
		var beam_z: float = -12.0 + float(beam_index) * 6.0
		_add_box(arena, "OverheadTruss_%02d" % beam_index, Vector3(0.0, 5.43, beam_z), Vector3(31.0, 0.19, 0.29), wall_material, false, "concrete", false, false)
		_add_box(arena, "TrussLight_%02d" % beam_index, Vector3(0.0, 5.31, beam_z), Vector3(8.0, 0.036, 0.072), light_strip_material, false, "concrete", false, false)

	for light_index in range(4):
		var light_x: float = -11.5 if light_index % 2 == 0 else 11.5
		var light_z: float = -11.5 if light_index < 2 else 11.5
		var arena_light := OmniLight3D.new()
		arena_light.name = "ArenaAccentLight_%02d" % light_index
		arena_light.position = Vector3(light_x, 3.15, light_z)
		arena_light.light_color = Color(0.12, 0.58, 0.78) if light_index % 2 == 0 else Color(0.92, 0.34, 0.12)
		arena_light.light_energy = 0.9
		arena_light.omni_range = 7.5
		arena_light.shadow_enabled = false
		arena.add_child(arena_light)


func _create_target() -> StaticBody3D:
	var target := StaticBody3D.new()
	target.name = "TrainingTarget"
	target.set_script(TARGET_SCRIPT)
	target.position = Vector3(-8.0, 0.9, -11.0)

	var target_material := _make_material(Color(0.34, 0.11, 0.09), 0.52, 0.35, Color(0.42, 0.045, 0.02))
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


func _spawn_wave() -> void:
	_intermission_remaining = -1.0
	_alive_enemies.clear()
	var enemy_types: Array[String] = ["scout", "scout", "gunner", "heavy"]
	var extra_scouts: int = mini(3, maxi(0, _wave_number - 1))
	var extra_gunners: int = mini(2, floori(float(_wave_number - 1) / 2.0))
	var extra_heavies: int = mini(2, floori(float(_wave_number - 1) / 3.0))
	for _i in range(extra_scouts):
		enemy_types.append("scout")
	for _i in range(extra_gunners):
		enemy_types.append("gunner")
	for _i in range(extra_heavies):
		enemy_types.append("heavy")


	_reserve_types.clear()
	_reserve_remaining = -1.0
	_reserve_notice_remaining = 0.0
	_set_reserve_alarm(false)
	_reserve_first_index = enemy_types.size()
	if _wave_number == SPLIT_WAVE:
		_reserve_first_index -= RELAY_RESERVE_COUNT
		_reserve_types = enemy_types.slice(_reserve_first_index)
	for index in range(_reserve_first_index):
		_deploy_wave_enemy(enemy_types[index], index)
	_wave_cue_remaining = ARRIVAL_CUE_SECONDS if _wave_number == 1 else WAVE_CUE_SECONDS
	_refresh_wave_hud()
	_encounter_cues.play_event(_wave_number, false)


func _deploy_wave_enemy(enemy_type: String, index: int, is_reserve: bool = false) -> void:
	var sequence: int = index + 1
	var assignment: Dictionary = SquadTacticsScript.create_squad_assignment(enemy_type, sequence, _wave_number, 4)
	var spawn_position: Vector3 = WAVE_SPAWN_POINTS[index % WAVE_SPAWN_POINTS.size()]
	if is_reserve:
		spawn_position = _reserve_spawn_position(index)
	_create_enemy(enemy_type, spawn_position, assignment, sequence)


func _reserve_spawn_position(index: int) -> Vector3:
	var fallback: Vector3 = WAVE_SPAWN_POINTS[index % WAVE_SPAWN_POINTS.size()]
	for offset in range(WAVE_SPAWN_POINTS.size()):
		var candidate: Vector3 = WAVE_SPAWN_POINTS[(index + offset) % WAVE_SPAWN_POINTS.size()]
		var flat_candidate := Vector2(candidate.x, candidate.z)
		if not TacticalAIScript.is_walkable_position(_navigation_grid, flat_candidate):
			continue
		var player_position: Vector3 = _player.global_position
		if flat_candidate.distance_squared_to(Vector2(player_position.x, player_position.z)) < 16.0:
			continue
		var clear: bool = true
		for enemy in _alive_enemies:
			var enemy_position: Vector3 = enemy.global_position
			if flat_candidate.distance_squared_to(Vector2(enemy_position.x, enemy_position.z)) < 4.0:
				clear = false
				break
		if clear:
			return candidate
	return fallback


func _tick_wave_reserve(delta: float) -> void:
	_reserve_notice_remaining = maxf(0.0, _reserve_notice_remaining - delta)
	if _reserve_remaining < 0.0:
		return
	_reserve_remaining = maxf(0.0, _reserve_remaining - delta)
	if _reserve_remaining > 0.0:
		return
	_reserve_remaining = -1.0
	_set_reserve_alarm(false)
	for i in range(_reserve_types.size()):
		_deploy_wave_enemy(_reserve_types[i], _reserve_first_index + i, true)
	_reserve_types.clear()
	_reserve_notice_remaining = 1.6


func _create_enemy(enemy_type: String, spawn_position: Vector3, assignment: Dictionary, sequence: int) -> void:
	var enemy := CharacterBody3D.new()
	enemy.name = "%s_W%02d_%02d" % [enemy_type.to_upper(), _wave_number, sequence]
	enemy.position = spawn_position
	enemy.set_script(ENEMY_SCRIPT)
	enemy.call(
		"configure",
		enemy_type,
		_player,
		_navigation_grid,
		assignment,
		_wave_number,
		sequence * 113 + _wave_number * 701
	)
	enemy.connect("died", Callable(self, "_on_enemy_died"))
	add_child(enemy)
	_alive_enemies.append(enemy)


func _on_enemy_died(enemy: Node) -> void:
	if not _alive_enemies.has(enemy):
		return
	_eliminations += 1
	_alive_enemies.erase(enemy)
	if not _reserve_types.is_empty():
		if _reserve_remaining < 0.0 and _alive_enemies.size() <= 2:
			_reserve_remaining = RESERVE_ARRIVAL_SECONDS
			_set_reserve_alarm(true)
			_encounter_cues.play_reserve_alert(_wave_number)
		return
	if _alive_enemies.is_empty():
		_new_wave_record = _arena_record.record_clear(_wave_number)
		_show_upgrade_selection()


func _rebuild_navigation_grid() -> void:
	var obstacles: Array[Dictionary] = []
	for obstacle_node in get_tree().get_nodes_in_group("arena_navigation_obstacles"):
		if not is_instance_valid(obstacle_node):
			continue
		var data: Variant = obstacle_node.get_meta("obstacle_data", {})
		if data is Dictionary and not data.is_empty():
			obstacles.append(data)
	_navigation_grid = TacticalAIScript.create_navigation_grid(obstacles, -15.5, 15.5, 1.25, 0.8)
	for enemy in get_tree().get_nodes_in_group("hostile_enemies"):
		if is_instance_valid(enemy) and enemy.has_method("set_navigation_grid"):
			enemy.call("set_navigation_grid", _navigation_grid)


func _on_cover_destroyed(_cover: Node) -> void:
	_rebuild_navigation_grid()


func _build_upgrade_overlay(hud_layer: CanvasLayer) -> void:
	_upgrade_overlay = ColorRect.new()
	_upgrade_overlay.name = "UpgradeOverlay"
	_upgrade_overlay.color = Color(0.008, 0.018, 0.03, 0.86)
	_upgrade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upgrade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_upgrade_overlay.visible = false
	hud_layer.add_child(_upgrade_overlay)

	var panel := PanelContainer.new()
	panel.name = "UpgradePanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -500.0
	panel.offset_right = 500.0
	panel.offset_top = -205.0
	panel.offset_bottom = 205.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.065, 0.09, 0.98)
	panel_style.border_color = Color(0.12, 0.62, 0.76, 0.92)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", panel_style)
	_upgrade_overlay.add_child(panel)

	var layout := VBoxContainer.new()
	layout.name = "UpgradeLayout"
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)

	_upgrade_heading = Label.new()
	_upgrade_heading.text = "AREA SECURED"
	_upgrade_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_heading.add_theme_font_size_override("font_size", 25)
	_upgrade_heading.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
	layout.add_child(_upgrade_heading)

	_upgrade_record_label = Label.new()
	_upgrade_record_label.name = "ArenaRecord"
	_upgrade_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_record_label.add_theme_font_size_override("font_size", 15)
	_upgrade_record_label.add_theme_color_override("font_color", Color(0.66, 0.84, 0.90))
	layout.add_child(_upgrade_record_label)

	_upgrade_choice_container = HBoxContainer.new()
	_upgrade_choice_container.name = "UpgradeChoices"
	_upgrade_choice_container.add_theme_constant_override("separation", 12)
	_upgrade_choice_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(_upgrade_choice_container)

	_restart_open = _add_restart_button(layout, "RestartRun", "RESTART RUN", _request_restart)
	_restart_row = HBoxContainer.new()
	_restart_row.name = "RestartConfirmation"
	_restart_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_restart_row.add_theme_constant_override("separation", 24)
	layout.add_child(_restart_row)
	_add_restart_button(_restart_row, "KeepRun", "KEEP RUN", _set_restart_confirmation.bind(false))
	_add_restart_button(_restart_row, "ConfirmRestart", "START AGAIN", _confirm_restart)
	_restart_row.hide()


func _add_restart_button(parent: Control, node_name: String, label_text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = label_text
	button.custom_minimum_size = Vector2(190.0, 52.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _set_restart_confirmation(armed: bool) -> void:
	_restart_armed = armed
	_upgrade_choice_container.visible = not armed
	_restart_open.visible = not armed
	_restart_row.visible = armed
	_upgrade_heading.text = "RESTART? CURRENT RUN WILL BE LOST" if armed else "WAVE %02d CLEARED // SELECT ONE UPGRADE" % _wave_number
	if _arena_record.best_wave <= 0:
		_upgrade_record_label.text = ""
	elif _arena_record.saved_wave < _arena_record.best_wave:
		_upgrade_record_label.text = "BEST WAVE: %02d CLEARED  //  NOT SAVED" % _arena_record.best_wave
	else:
		_upgrade_record_label.text = "BEST WAVE: %02d CLEARED%s" % [_arena_record.best_wave, "  //  NEW RECORD" if _new_wave_record else ""]


func _request_restart() -> void:
	if _upgrade_selection_active and not _restart_queued and _has_game_focus:
		_set_restart_confirmation(true)


func _confirm_restart() -> void:
	if not _upgrade_selection_active or not _restart_armed or _restart_queued or not _has_game_focus:
		return
	_restart_queued = true
	_reload_run.call_deferred()


func _reload_run() -> void:
	var tree := get_tree()
	if tree.current_scene != self:
		_restart_queued = false
		_set_restart_confirmation(false)
		return
	tree.set_meta(RESTART_MUTE_META, _encounter_cues.muted)
	var error := tree.reload_current_scene()
	if error != OK:
		tree.remove_meta(RESTART_MUTE_META)
		_restart_queued = false
		_set_restart_confirmation(false)
		_upgrade_heading.text = "RESTART UNAVAILABLE // SELECT ONE UPGRADE"


func _set_upgrade_input(active: bool) -> void:
	_mobile_controls.set_gameplay_enabled(not active)
	_player.set_process_unhandled_input(not active)
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return
	if active:
		_pre_upgrade_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _pre_upgrade_mouse_mode


func _show_upgrade_selection() -> void:
	if _upgrade_selection_active or _player == null:
		return
	_upgrade_selection_active = true
	_intermission_remaining = -1.0
	_player.set_physics_process(false)
	_upgrade_overlay.visible = true
	_set_restart_confirmation(false)
	_set_upgrade_input(true)
	for child in _upgrade_choice_container.get_children():
		child.queue_free()
	var owned: Dictionary = _player.call("get_owned_upgrades")
	var choices: Array[Dictionary] = UpgradeSystemScript.generate_choices(
		_wave_number,
		_wave_number * 7919 + _eliminations * 104729,
		owned,
		3
	)
	if choices.is_empty():
		_upgrade_overlay.visible = false
		_upgrade_selection_active = false
		_set_upgrade_input(false)
		_intermission_remaining = 3.0
		if float(_player.get("health")) > 0.0:
			_player.set_physics_process(true)
		return
	_encounter_cues.play_event(_wave_number, true)
	for choice in choices:
		var upgrade_id: String = str(choice["id"])
		var button := Button.new()
		button.name = "Upgrade_" + upgrade_id
		button.text = "%s\n\n%s\n\nSELECT" % [str(choice["title"]), str(choice["description"])]
		button.custom_minimum_size = Vector2(290.0, 185.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_color_override("font_color", Color(0.88, 0.97, 1.0))
		button.add_theme_color_override("font_hover_color", Color(0.5, 0.96, 1.0))
		var button_style := StyleBoxFlat.new()
		button_style.bg_color = Color(0.035, 0.11, 0.15, 0.98)
		button_style.border_color = Color(0.15, 0.47, 0.58, 0.9)
		button_style.set_border_width_all(1)
		button_style.set_corner_radius_all(5)
		button.add_theme_stylebox_override("normal", button_style)
		var hover_style: StyleBoxFlat = button_style.duplicate() as StyleBoxFlat
		hover_style.bg_color = Color(0.055, 0.2, 0.25, 1.0)
		hover_style.border_color = Color(0.35, 0.86, 0.96, 1.0)
		button.add_theme_stylebox_override("hover", hover_style)
		button.pressed.connect(Callable(self, "_on_upgrade_selected").bind(upgrade_id))
		_upgrade_choice_container.add_child(button)


func _on_upgrade_selected(upgrade_id: String) -> void:
	if not _upgrade_selection_active or _player == null or _restart_armed or _restart_queued:
		return
	if not bool(_player.call("apply_upgrade", upgrade_id)):
		return
	_upgrade_overlay.visible = false
	_upgrade_selection_active = false
	_set_upgrade_input(false)
	_intermission_remaining = 3.0
	if float(_player.get("health")) > 0.0:
		_player.set_physics_process(true)


func _build_hud() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)

	_status_label = Label.new()
	_status_label.name = "Status"
	_status_label.position = Vector2(24.0, 20.0)
	_status_label.add_theme_font_size_override("font_size", 17)
	_status_label.add_theme_color_override("font_color", Color(0.78, 0.93, 1.0, 0.96))
	_status_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_status_label.add_theme_constant_override("shadow_offset_x", 2)
	_status_label.add_theme_constant_override("shadow_offset_y", 2)
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(_status_label)

	_wave_label = Label.new()
	_wave_label.name = "WaveStatus"
	_wave_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_wave_label.offset_top = 22.0
	_wave_label.offset_bottom = 54.0
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.add_theme_font_size_override("font_size", 19)
	_wave_label.add_theme_color_override("font_color", Color(0.42, 0.9, 1.0, 0.96))
	_wave_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_wave_label.add_theme_constant_override("shadow_offset_x", 2)
	_wave_label.add_theme_constant_override("shadow_offset_y", 2)
	_wave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(_wave_label)

	if not OS.has_feature("mobile"):
		_cue_label = Label.new()
		_cue_label.name = "CueToggleHint"
		_cue_label.text = "M  //  CUES ON"
		_cue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_cue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud_layer.add_child(_cue_label)
		_cue_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_cue_label.offset_left = -164.0
		_cue_label.offset_right = -24.0
		_cue_label.offset_top = 22.0

	var crosshair := Label.new()
	crosshair.name = "Crosshair"
	crosshair.text = "⊕"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-10.0, -16.0)
	crosshair.add_theme_font_size_override("font_size", 26)
	crosshair.add_theme_color_override("font_color", Color(0.72, 0.96, 1.0, 0.92))
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(crosshair)

	_build_upgrade_overlay(hud_layer)


func _add_box(parent: Node3D, object_name: String, box_position: Vector3, dimensions: Vector3, material: Material, with_collision: bool = true, surface: String = "concrete", is_cover: bool = false, navigation_blocking: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = object_name
	body.position = box_position

	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = dimensions
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

	if is_cover:
		# Keep the frame and its damage tint; sink the shell slightly into the trim.
		# The trim inherits the shell's visibility and never changes physics bounds.
		box_mesh.size = dimensions * Vector3(1.0, 0.96, 0.90)
		var trim := SEGMENTED_COVER_TRIM.instantiate() as Node3D
		trim.scale = dimensions
		mesh_instance.add_child(trim)

	if with_collision:
		var collision := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = dimensions
		collision.shape = box_shape
		body.add_child(collision)
		body.add_to_group("arena_obstacles")
		if navigation_blocking:
			body.add_to_group("arena_navigation_obstacles")
		body.set_meta("obstacle_data", {
			"id": object_name,
			"x": box_position.x,
			"z": box_position.z,
			"halfX": dimensions.x * 0.5,
			"halfZ": dimensions.z * 0.5,
			"centerY": box_position.y,
			"halfY": dimensions.y * 0.5,
			"material": surface,
			"cover": is_cover,
			"node": body
		})

	if is_cover:
		body.set_script(COVER_SCRIPT)
		body.call("configure", object_name, 180.0)
		body.connect("cover_destroyed", Callable(self, "_on_cover_destroyed"))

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
