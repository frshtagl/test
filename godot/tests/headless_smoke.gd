extends SceneTree

const ArenaRecordScript: Script = preload("res://scripts/arena_record.gd")
const MainScene: PackedScene = preload("res://scenes/main.tscn")
const WeaponSystemScript: Script = preload("res://scripts/weapon_system.gd")
const CombatSystemScript: Script = preload("res://scripts/combat_system.gd")
const FPSControllerScript: Script = preload("res://scripts/fps_controller.gd")
const TacticalAIScript: Script = preload("res://scripts/tactical_ai.gd")
const SquadTacticsScript: Script = preload("res://scripts/squad_tactics.gd")
const CoverSystemScript: Script = preload("res://scripts/cover_system.gd")
const ThreatAwarenessScript: Script = preload("res://scripts/threat_awareness.gd")
const UpgradeSystemScript: Script = preload("res://scripts/upgrade_system.gd")
const WaveReadoutScript: Script = preload("res://scripts/wave_readout.gd")
const EncounterCuesScript: Script = preload("res://scripts/encounter_cues.gd")
const RelayLinkScript: Script = preload("res://scripts/relay_link.gd")


func _initialize() -> void:
	call_deferred("_run_tests")
	call_deferred("_watchdog")


func _watchdog() -> void:
	await create_timer(25.0).timeout
	push_error("ARENA ZERO smoke test watchdog: test execution did not finish within 25 seconds.")
	quit(2)


func _check(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false


func _run_tests() -> void:
	var link = RelayLinkScript.new()
	if not _check(not link.step(5.0, true, Vector3.ZERO) and is_equal_approx(link.charge, 0.25), "A long frame must not finish the relay charge."):
		return
	if not _check(not link.step(0.25, true, Vector3(0.0, 0.7, 0.0)) and link.charge == 0.0, "Leaving the relay vertically resets progress."):
		return
	link.step(0.25, true, Vector3.ZERO)
	if not _check(not link.step(0.25, true, Vector3(1.51, 0.0, 0.0)) and link.charge == 0.0, "Moving outside the marked radius resets progress."):
		return
	link.step(0.25, true, Vector3.ZERO)
	if not _check(not link.step(0.0, false, Vector3.ZERO) and link.charge == 0.0, "Losing eligibility resets charge without a reward."):
		return
	for i in 9:
		if not _check(not link.step(0.25, true, Vector3.ZERO), "Relay charge must not award before its full duration."):
			return
	if not _check(link.step(0.25, true, Vector3.ZERO) and link.percent() == 100 and not link.step(0.25, true, Vector3.ZERO), "Relay charge should finish and emit one reward only."):
		return

	var incoming_sound: AudioStreamWAV = EncounterCuesScript.build_sound(false)
	var upgrade_sound: AudioStreamWAV = EncounterCuesScript.build_sound(true)
	if not _check(incoming_sound.format == AudioStreamWAV.FORMAT_16_BITS and incoming_sound.mix_rate == 24000 and not incoming_sound.stereo, "Encounter cues should use compact mono PCM."):
		return
	if not _check(is_equal_approx(incoming_sound.get_length(), 0.26) and is_equal_approx(upgrade_sound.get_length(), 0.31), "Cue durations should be short and fixed."):
		return
	if not _check(incoming_sound.data.decode_s16(0) == 0 and incoming_sound.data.decode_s16(incoming_sound.data.size() - 2) == 0 and incoming_sound.data.decode_s16(998) != 0, "A cue should contain signal and begin and end at silence."):
		return
	var isolated_cues: AudioStreamPlayer = EncounterCuesScript.new()
	root.add_child(isolated_cues)
	if not _check(bool(isolated_cues.call("play_event", 1, false)) and not bool(isolated_cues.call("play_event", 1, false)), "A wave cue should play only once per event."):
		return
	isolated_cues.call("set_muted", true)
	if not _check(not isolated_cues.playing and not bool(isolated_cues.call("play_event", 1, true)), "Mute should stop the current cue and suppress the next one."):
		return
	isolated_cues.call("set_muted", false)
	isolated_cues.call("set_focused", false)
	if not _check(not bool(isolated_cues.call("play_event", 2, false)), "Backgrounded game should suppress cues without queueing them."):
		return
	isolated_cues.call("set_focused", true)
	if not _check(not bool(isolated_cues.call("play_event", 2, false)) and bool(isolated_cues.call("play_event", 2, true)), "Regaining focus should not replay a stale sound."):
		return
	var reserve_sound: AudioStreamWAV = EncounterCuesScript.build_reserve_sound()
	if not _check(is_equal_approx(reserve_sound.get_length(), 0.39) and reserve_sound.data.decode_s16(0) == 0 and reserve_sound.data.decode_s16(reserve_sound.data.size() - 2) == 0, "Reserve chime should have a short defined duration and silent endpoints."):
		return
	if not _check(bool(isolated_cues.call("play_event", 3, false)) and bool(isolated_cues.call("play_reserve_alert", 3)) and not bool(isolated_cues.call("play_reserve_alert", 3)) and bool(isolated_cues.call("play_event", 3, true)), "The same wave can play arrival, one reserve alert, then one upgrade cue in order."):
		return
	isolated_cues.call("set_muted", true)
	if not _check(not bool(isolated_cues.call("play_reserve_alert", 4)), "Mute must suppress the reserve alert."):
		return
	isolated_cues.call("set_muted", false)
	if not _check(not bool(isolated_cues.call("play_reserve_alert", 4)), "Unmuting must not replay the missed warning."):
		return
	isolated_cues.call("set_muted", false)
	var action_clip: AudioStreamWAV = EncounterCuesScript.build_effect("rifle")
	var heavy_clip: AudioStreamWAV = EncounterCuesScript.build_effect("shotgun")
	if not _check(is_equal_approx(action_clip.get_length(), 0.14) and action_clip.data != heavy_clip.data and action_clip.data.decode_s16(0) == 0 and action_clip.data.decode_s16(action_clip.data.size() - 2) == 0, "Action feedback should have distinct short synthesized sounds with silent endpoints."):
		return
	if not _check(isolated_cues.call("play_effect", "rifle") and not isolated_cues.call("play_effect", "invalid"), "Only known action cues should play."):
		return
	isolated_cues.call("set_muted", true)
	if not _check(not isolated_cues.call("play_effect", "shotgun") and not isolated_cues.get_node("ActionFeedback").playing, "Mute must stop current and block subsequent action cues."):
		return
	isolated_cues.queue_free()

	var weapons = WeaponSystemScript.new()
	if not _check(weapons.get_active_weapon_id() == "rifle", "ARC Rifle should be the default weapon."):
		return
	if not _check(weapons.get_current_reserve() == 120, "Rifle reserve should use the four-magazine economy."):
		return
	if not _check(weapons.get_current_magazine() == 30, "ARC magazine should start full."):
		return
	if not _check(weapons.try_fire(), "The weapon should fire when ready."):
		return
	if not _check(weapons.get_current_magazine() == 29, "Firing should consume one round."):
		return
	if not _check(not weapons.try_fire(), "Fire cadence should prevent an immediate second shot."):
		return

	for _i in range(3):
		weapons.tick(0.05)
	if not _check(weapons.status == "ready", "Rifle should return to ready after its fire interval."):
		return

	if not _check(weapons.begin_reload(), "Reload should start when the magazine is not full."):
		return
	if not _check(not weapons.try_fire(), "Firing must be blocked during reload."):
		return
	for _i in range(23):
		weapons.tick(0.05)
	if not _check(weapons.get_current_magazine() == 29, "A reload must not complete before its full duration."):
		return
	weapons.tick(0.05)
	if not _check(weapons.get_current_magazine() == 30, "Reload should restore the magazine."):
		return
	if not _check(weapons.get_current_reserve() == 119, "Reload should transfer only the missing round."):
		return

	if not _check(weapons.try_fire(), "The weapon should fire after reloading."):
		return
	if not _check(not weapons.cancel_reload(), "Cancelling a non-active reload should fail."):
		return
	if not _check(weapons.begin_reload(), "A second reload should start."):
		return
	if not _check(weapons.cancel_reload(), "Reload should be cancellable."):
		return
	if not _check(weapons.get_current_magazine() == 29, "Cancelling reload must preserve the partial magazine."):
		return
	if not _check(weapons.get_current_reserve() == 119, "Cancelling reload must not consume reserve ammunition."):
		return

	if not _check(weapons.request_weapon_swap("shotgun"), "Switch request should start."):
		return
	for _i in range(3):
		weapons.tick(0.05)
	if not _check(weapons.get_active_weapon_id() == "rifle", "Weapon swap must respect its lockout."):
		return
	weapons.tick(0.05)
	if not _check(weapons.get_active_weapon_id() == "shotgun", "Weapon swap should complete after its lockout."):
		return
	if not _check(weapons.get_current_magazine() == 8, "BREACH-7 should use its original eight-round magazine."):
		return
	if not _check(weapons.get_current_reserve() == 32, "BREACH-7 should have an independent reserve."):
		return

	if not _check(weapons.set_weapon_capacity("rifle", 35, true), "Magazine capacity upgrade should apply."):
		return
	if not _check(weapons.magazines["rifle"] == 35, "Refill upgrade should fill the enlarged magazine."):
		return
	if not _check(weapons.reserves["rifle"] >= 124, "Capacity upgrade should add reserve ammunition."):
		return
	weapons.reset()
	if not _check(weapons.get_active_weapon_id() == "rifle", "Reset should restore the default weapon."):
		return
	if not _check(weapons.magazines["rifle"] == 30, "Reset should restore base magazine capacity."):
		return
	if not _check(weapons.reserves["rifle"] == 120, "Reset should restore the base reserve."):
		return

	weapons.switch_next()
	for _i in range(4):
		weapons.tick(0.05)
	if not _check(weapons.get_active_weapon_id() == "shotgun", "Weapon cycle should request and complete the next weapon."):
		return



	var movement_state: Dictionary = FPSControllerScript.create_state()
	var forward_result: Dictionary = FPSControllerScript.step(movement_state, {"yaw": 0.0, "moveForward": 1.0}, 0.05)
	if not _check(float(forward_result["dz"]) < 0.0, "Forward movement should follow camera -Z at zero yaw."):
		return

	var diagonal_state: Dictionary = FPSControllerScript.create_state()
	FPSControllerScript.step(diagonal_state, {"yaw": 0.0, "moveForward": 1.0, "moveX": 1.0}, 0.05)
	if not _check(Vector2(float(diagonal_state["velocityX"]), float(diagonal_state["velocityZ"])).length() <= 5.601, "Diagonal movement speed must be normalized."):
		return

	var sprint_state: Dictionary = FPSControllerScript.create_state()
	var sprint_result: Dictionary = FPSControllerScript.step(sprint_state, {"yaw": 0.0, "moveForward": 1.0, "sprint": true}, 0.05)
	if not _check(bool(sprint_result["sprinting"]) and float(sprint_state["stamina"]) < 100.0, "Sprinting should drain stamina."):
		return
	var drained_stamina: float = float(sprint_state["stamina"])
	for _i in range(30):
		FPSControllerScript.step(sprint_state, {"yaw": 0.0}, 0.05)
	if not _check(float(sprint_state["stamina"]) >= drained_stamina, "Stamina should regenerate after its delay."):
		return

	var walk_state: Dictionary = FPSControllerScript.create_state()
	var crouch_state: Dictionary = FPSControllerScript.create_state()
	for _i in range(30):
		FPSControllerScript.step(walk_state, {"yaw": 0.0, "moveForward": 1.0}, 0.05)
		FPSControllerScript.step(crouch_state, {"yaw": 0.0, "moveForward": 1.0, "crouch": true}, 0.05)
	if not _check(
		Vector2(float(crouch_state["velocityX"]), float(crouch_state["velocityZ"])).length()
		< Vector2(float(walk_state["velocityX"]), float(walk_state["velocityZ"])).length(),
		"Crouch movement should be slower than walking."
	):
		return

	var slide_state: Dictionary = FPSControllerScript.create_state()
	for _i in range(10):
		FPSControllerScript.step(slide_state, {"yaw": 0.0, "moveForward": 1.0, "sprint": true}, 0.05)
	var slide_result: Dictionary = FPSControllerScript.step(
		slide_state,
		{"yaw": 0.0, "moveForward": 1.0, "sprint": true, "crouch": true, "slidePressed": true},
		0.05
	)
	if not _check(bool(slide_result["sliding"]), "Sprint plus crouch should start a slide."):
		return

	var jump_state: Dictionary = FPSControllerScript.create_state()
	var jump_result: Dictionary = FPSControllerScript.step(jump_state, {"yaw": 0.0, "jumpPressed": true}, 0.05)
	if not _check(float(jump_result["height"]) > 0.0, "Jump should raise the player."):
		return
	for _i in range(100):
		jump_result = FPSControllerScript.step(jump_state, {}, 0.05)
	if not _check(float(jump_state["height"]) == 0.0 and bool(jump_state["grounded"]), "Player should land and return to the grounded state."):
		return

	var clamped_state: Dictionary = FPSControllerScript.create_state()
	var clamped_result: Dictionary = FPSControllerScript.step(clamped_state, {"yaw": 0.0, "moveForward": 1.0}, 5.0)
	if not _check(float(clamped_result["dz"]) > -0.3, "Large frame deltas must be clamped."):
		return
	FPSControllerScript.restore_movement_state(clamped_state)
	if not _check(float(clamped_state["stamina"]) == 100.0 and float(clamped_state["height"]) == 0.0, "Movement reset should restore stamina and height."):
		return

	var base_direction := Vector3(0.0, 0.0, -1.0)
	var pellets_a: Array[Vector3] = CombatSystemScript.generate_pellet_directions(base_direction, 7, 0.105, 0x0A2E2026)
	var pellets_b: Array[Vector3] = CombatSystemScript.generate_pellet_directions(base_direction, 7, 0.105, 0x0A2E2026)
	if not _check(pellets_a == pellets_b, "Shotgun pellet spread must be deterministic for a fixed seed."):
		return
	if not _check(pellets_a.size() == 7, "BREACH-7 must produce seven pellet rays."):
		return
	for pellet in pellets_a:
		if not _check(absf(pellet.length() - 1.0) < 0.000001, "Pellet directions must be normalized."):
			return
		if not _check(pellet.z < 0.0, "Pellet directions must remain in the forward hemisphere."):
			return

	var sphere_hit: Dictionary = CombatSystemScript.ray_sphere(
		Vector3(0.0, 0.0, 5.0), base_direction, Vector3.ZERO, 1.0, 20.0
	)
	if not _check(not sphere_hit.is_empty(), "Ray/sphere intersection should be detected."):
		return
	if not _check(absf(float(sphere_hit["distance"]) - 4.0) < 0.000001, "Ray/sphere distance should be correct."):
		return

	var pillar: Dictionary = {
		"id": "pillar",
		"x": 0.0,
		"z": 2.0,
		"halfX": 1.0,
		"halfZ": 1.0,
		"centerY": 1.5,
		"halfY": 1.5,
		"material": "concrete"
	}
	var enemy_target: Dictionary = {
		"id": "training-target",
		"target": null,
		"zones": [
			{"zone": "head", "center": Vector3(0.0, 1.55, 0.0), "radius": 0.3, "damageMultiplier": 2.0},
			{"zone": "torso", "center": Vector3(0.0, 0.9, 0.0), "radius": 0.39, "damageMultiplier": 1.0}
		]
	}
	var head_hit: Dictionary = CombatSystemScript.resolve_hitscan(
		Vector3(0.0, 1.55, 5.0), base_direction, 50.0, [], [enemy_target]
	)
	if not _check(head_hit.get("kind") == "enemy" and head_hit.get("zone") == "head", "Head hit zone should be resolved."):
		return
	if not _check(float(head_hit.get("damageMultiplier", 0.0)) == 2.0, "Head hits should apply the two-times damage multiplier."):
		return

	var blocked_hit: Dictionary = CombatSystemScript.resolve_hitscan(
		Vector3(0.0, 1.55, 5.0), base_direction, 50.0, [pillar], [enemy_target]
	)
	if not _check(blocked_hit.get("kind") == "obstacle", "Cover geometry must stop hitscan before an enemy."):
		return
	if not _check(blocked_hit.get("material") == "concrete", "Obstacle surface type should be preserved in hit results."):
		return


	var navigation_obstacles: Array[Dictionary] = [
		{"id": "barricade", "x": 0.0, "z": 0.0, "halfX": 1.5, "halfZ": 6.0, "cover": true}
	]
	var navigation_grid: Dictionary = TacticalAIScript.create_navigation_grid(navigation_obstacles, -10.0, 10.0, 1.0, 0.4)
	var navigation_path: Array[Vector2] = TacticalAIScript.find_navigation_path(
		navigation_grid, Vector2(-8.0, 0.0), Vector2(8.0, 0.0)
	)
	if not _check(navigation_path.size() > 1, "A* navigation must route around an obstructing barricade."):
		return
	var previous_point := Vector2(-8.0, 0.0)
	for waypoint in navigation_path:
		if not _check(TacticalAIScript.is_walkable_position(navigation_grid, waypoint), "A* waypoint must be walkable."):
			return
		if not _check(TacticalAIScript.is_segment_clear_2d(previous_point, waypoint, navigation_obstacles, 0.36), "Smoothed A* path must not cross cover."):
			return
		previous_point = waypoint
	if not _check(previous_point.distance_to(Vector2(8.0, 0.0)) < 1.1, "A* path must reach the requested destination."):
		return
	if not _check(
		TacticalAIScript.find_navigation_path(navigation_grid, Vector2(-8.0, 0.0), Vector2(8.0, 0.0)) == navigation_path,
		"A* path must be deterministic for the same world state."
	):
		return

	var flank_obstacles: Array[Dictionary] = [
		{"id": "test-barricade", "x": 0.0, "z": 0.0, "halfX": 1.5, "halfZ": 6.0, "cover": true}
	]
	var flank_grid: Dictionary = TacticalAIScript.create_navigation_grid(flank_obstacles, -12.0, 12.0, 1.0, 0.4)
	var gunner_goal: Vector2 = TacticalAIScript.choose_tactical_goal(
		"gunner", Vector2(8.0, 0.0), Vector2(-8.0, 0.0), flank_grid, flank_obstacles
	)
	if not _check(TacticalAIScript.has_line_of_sight_2d(gunner_goal, Vector2(-8.0, 0.0), flank_obstacles, 0.06), "Gunner should find a clear firing lane around cover."):
		return
	if not _check(gunner_goal.x > 0.0 and absf(gunner_goal.y) > 6.4, "Gunner should peek around the nearest barricade edge."):
		return

	var formation_grid: Dictionary = TacticalAIScript.create_navigation_grid([], -20.0, 20.0, 1.0, 0.0)
	var left_goal: Vector2 = TacticalAIScript.choose_tactical_goal(
		"scout", Vector2(0.0, 16.0), Vector2.ZERO, formation_grid, [], 1.0, "flank-left"
	)
	var right_goal: Vector2 = TacticalAIScript.choose_tactical_goal(
		"scout", Vector2(0.0, 16.0), Vector2.ZERO, formation_grid, [], 1.0, "flank-right"
	)
	if not _check(left_goal.x > 0.0 and right_goal.x < 0.0, "Scout squad roles should choose opposite flank lanes."):
		return

	var brain: Dictionary = TacticalAIScript.create_tactical_brain("heavy", Vector2.ZERO, 123)
	brain["attack_cooldown"] = 0.0
	var brain_step: Dictionary = TacticalAIScript.step_tactical_brain(brain, 0.1, "heavy", true, true, 1.3)
	if not _check(brain_step["state"] == "windup" and bool(brain_step["telegraph"]), "Heavy attacks must telegraph before dealing damage."):
		return
	brain_step = TacticalAIScript.step_tactical_brain(brain, 0.4, "heavy", true, true, 1.3)
	if not _check(not bool(brain_step["attack"]), "Heavy windup must not finish prematurely."):
		return
	brain_step = TacticalAIScript.step_tactical_brain(brain, 0.5, "heavy", true, true, 1.3)
	if not _check(bool(brain_step["attack"]) and brain_step["state"] == "recover", "Heavy attack should resolve into recovery after its telegraph."):
		return

	var left_assignment: Dictionary = SquadTacticsScript.create_squad_assignment("scout", 1, 3, 4)
	var right_assignment: Dictionary = SquadTacticsScript.create_squad_assignment("scout", 2, 3, 4)
	var support_assignment: Dictionary = SquadTacticsScript.create_squad_assignment("gunner", 3, 3, 4)
	var anchor_assignment: Dictionary = SquadTacticsScript.create_squad_assignment("heavy", 4, 3, 4)
	if not _check(left_assignment["squad_id"] == "wave-3-squad-1", "Squad assignment should retain the wave and squad identity."):
		return
	if not _check(left_assignment["role"] == "flank-left" and right_assignment["role"] == "flank-right", "Scouts should be assigned opposing flank roles."):
		return
	if not _check(support_assignment["role"] == "support-left" and anchor_assignment["role"] == "anchor", "Gunners and heavies should receive support and anchor roles."):
		return


	var front_threat: Dictionary = ThreatAwarenessScript.get_threat_direction(Vector2.ZERO, 0.0, Vector2(0.0, -5.0))
	var right_threat: Dictionary = ThreatAwarenessScript.get_threat_direction(Vector2.ZERO, 0.0, Vector2(5.0, 0.0))
	if not _check(front_threat.get("sector") == "FRONT", "Threat compass should identify a frontal threat."):
		return
	if not _check(right_threat.get("sector") == "RIGHT", "Threat compass should identify a right-side threat."):
		return
	var threat_list: Array[Dictionary] = [
		{"position": Vector2(0.0, -18.0), "severity": 1.0, "time_to_impact": 10.0, "kind": "SCOUT"},
		{"position": Vector2(-5.0, 0.0), "severity": 3.0, "time_to_impact": 0.2, "kind": "HEAVY"}
	]
	var primary_threat: Dictionary = ThreatAwarenessScript.select_primary_threat(Vector2.ZERO, 0.0, threat_list, 22.0)
	if not _check(primary_threat.get("kind") == "HEAVY" and primary_threat.get("sector") == "LEFT", "Threat priority should favour the nearest urgent heavy attacker."):
		return


	var upgrade_choices_a: Array[Dictionary] = UpgradeSystemScript.generate_choices(4, 12345, {}, 3)
	var upgrade_choices_b: Array[Dictionary] = UpgradeSystemScript.generate_choices(4, 12345, {}, 3)
	if not _check(upgrade_choices_a.size() == 3 and upgrade_choices_a == upgrade_choices_b, "Upgrade selection should return three deterministic choices for a fixed seed."):
		return
	var unique_upgrade_ids: Dictionary = {}
	for upgrade in upgrade_choices_a:
		var upgrade_id: String = str(upgrade["id"])
		if not _check(not unique_upgrade_ids.has(upgrade_id), "Upgrade choices must not contain duplicate cards."):
			return
		unique_upgrade_ids[upgrade_id] = true
	var maxed_choices: Array[Dictionary] = UpgradeSystemScript.generate_choices(1, 42, {"overcharge": 4}, 6)
	for upgrade in maxed_choices:
		if not _check(str(upgrade["id"]) != "overcharge", "Maxed upgrades must not be offered again."):
			return

	var cover: StaticBody3D = CoverSystemScript.new()
	cover.call("configure", "test-cover", 180.0)
	var cover_hit: Dictionary = cover.call("take_cover_damage", "rifle", 29.0)
	if not _check(absf(float(cover_hit["health"]) - 158.25) < 0.00001, "Rifle cover damage should use its reduced cover multiplier."):
		return
	cover_hit = cover.call("take_cover_damage", "shotgun", 13.0)
	if not _check(absf(float(cover_hit["health"]) - 150.71) < 0.001, "Shotgun cover damage should use its pellet-cover multiplier."):
		return
	cover_hit = cover.call("take_cover_damage", "precision", 105.0)
	if not _check(bool(cover_hit["destroyed"]) and float(cover_hit["health"]) == 0.0, "A precision round should destroy cover after sufficient prior damage."):
		return
	cover_hit = cover.call("take_cover_damage", "rifle", 100.0)
	if not _check(not bool(cover_hit["applied"]), "Destroyed cover must not receive additional damage."):
		return
	cover.free()

	var stage_cover: StaticBody3D = CoverSystemScript.new()
	stage_cover.call("configure", "stage-cover", 180.0)
	for _i in range(3):
		cover_hit = stage_cover.call("take_cover_damage", "rifle", 29.0)
	if not _check(cover_hit["stage"] == "damaged", "Cover should enter the damaged visual state at 65 percent health."):
		return
	for _i in range(4):
		cover_hit = stage_cover.call("take_cover_damage", "rifle", 29.0)
	if not _check(cover_hit["stage"] == "critical", "Cover should enter its critical state below 20 percent health."):
		return
	for _i in range(2):
		cover_hit = stage_cover.call("take_cover_damage", "rifle", 29.0)
	if not _check(bool(cover_hit["destroyed"]) and float(cover_hit["health"]) == 0.0, "Repeated rifle impacts should eventually destroy the barricade."):
		return
	stage_cover.free()

	var test_record_path: String = "user://arena-zero-smoke-%d-%d.dat" % [OS.get_process_id(), Time.get_ticks_usec()]
	var test_record = ArenaRecordScript.new(test_record_path)
	if not _check(test_record.best_wave == 0 and not test_record.record_clear(0), "A missing record should start empty and reject invalid clears."):
		return
	var invalid_record_path: String = test_record_path + ".invalid"
	var invalid_record_file := FileAccess.open(invalid_record_path, FileAccess.WRITE)
	invalid_record_file.store_string("AZ1\n31")
	invalid_record_file.close()
	var invalid_record = ArenaRecordScript.new(invalid_record_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(invalid_record_path))
	if not _check(invalid_record.best_wave == 0, "A torn record must not be mistaken for a valid wave."):
		return
	var unwritable_record = ArenaRecordScript.new(test_record_path + "/missing-parent.dat")
	if not _check(unwritable_record.record_clear(2) and unwritable_record.best_wave == 2 and unwritable_record.saved_wave == 0, "A failed write should preserve the live best without calling it saved."):
		return
	var game: Node = MainScene.instantiate()
	game.set("_arena_record", test_record)
	root.add_child(game)
	await process_frame

	var wave_status: Label = game.get_node("HUD/WaveStatus")
	var relay_marker: Node3D = game.get_node("Arena/RelayLinkMarker")
	if not _check(not relay_marker.visible and relay_marker.find_children("*", "CollisionObject3D", true, false).is_empty(), "Wave one must leave the relay hidden and non-colliding."):
		return
	if not _check(wave_status.text == "RELAY 01  //  HOLD THE BAY" and wave_status.mouse_filter == Control.MOUSE_FILTER_IGNORE, "The arrival cue must be visible without intercepting touch or mouse input."):
		return
	game.call("_process", 3.3)
	if not _check(wave_status.text == "RELAY 01  //  WAVE 01", "The arrival cue must clear without delaying the live wave."):
		return
	if not _check(WaveReadoutScript.format_line(3, 1.0, false, -1.0, 1.2) == "REDEPLOY  //  02s", "Respawn needs priority over an incoming-wave cue."):
		return

	if not _check(game.get_node_or_null("Arena") != null, "Arena node is missing."):
		return
	var relay_landmark := game.get_node_or_null("Arena/RelayBayLandmark") as Node3D
	if not _check(relay_landmark != null and relay_landmark.get_node_or_null("Title") is Label3D, "Relay Bay's wall landmark and label should load in the arena."):
		return
	if not _check(relay_landmark.find_children("*", "CollisionObject3D", true, false).is_empty() and not relay_landmark.is_in_group("arena_navigation_obstacles"), "Relay Bay's landmark must be visual-only."):
		return
	var coolant := game.get_node_or_null("Arena/WestCoolantManifold") as Node3D
	if not _check(coolant != null and coolant.get_node("BayTitle").text.contains("COOLANT") and coolant.find_children("*", "CollisionObject3D", true, false).is_empty(), "The west wall should load a labelled visual-only coolant bay."):
		return
	var coolant_meshes := coolant.find_children("*", "MeshInstance3D", true, false)
	if not _check(coolant_meshes.size() == 11 and coolant.global_transform.basis.z.is_equal_approx(Vector3.RIGHT), "The compact west assembly should face the playable room."):
		return
	for mesh_node: MeshInstance3D in coolant_meshes:
		var world_bounds: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		if not _check(world_bounds.end.x <= -15.95 and world_bounds.position.y > 0.0 and mesh_node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Coolant parts must stay against the wall, above the floor and outside the play corridor."):
			return
	var side_lane_grid: Dictionary = game.get("_navigation_grid")
	for point: Vector2 in [Vector2(-14.0, 5.0), Vector2(-14.0, 6.25), Vector2(-14.0, 7.5)]:
		if not _check(TacticalAIScript.is_walkable_position(side_lane_grid, point), "The west pass-by lane must stay walkable."):
			return

	var signal_rack := game.get_node_or_null("Arena/EastSignalRack") as Node3D
	if not _check(signal_rack != null and signal_rack.get_node_or_null("RackTitle") is Label3D, "The east signal rack and its label should load."):
		return
	if not _check(signal_rack.find_children("*", "CollisionObject3D", true, false).is_empty() and signal_rack.find_children("*", "Light3D", true, false).is_empty() and not signal_rack.is_in_group("arena_navigation_obstacles"), "The signal rack must be decorative and have no lights or navigation blockers."):
		return
	var signal_meshes := signal_rack.find_children("*", "MeshInstance3D", true, false)
	if not _check(signal_meshes.size() == 14 and signal_rack.global_transform.basis.z.is_equal_approx(Vector3.LEFT), "The east rack should face the arena with a fixed mesh budget."):
		return
	for mesh_node: MeshInstance3D in signal_meshes:
		var world_bounds: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		if not _check(world_bounds.position.x >= 16.04 and world_bounds.position.y > 0.0 and world_bounds.end.y < 4.0 and mesh_node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "East rack geometry must be shallow, wall-height and shadow-free."):
			return
	for point: Vector2 in [Vector2(14.0, 4.5), Vector2(14.0, 6.25), Vector2(14.0, 8.0)]:
		if not _check(TacticalAIScript.is_walkable_position(side_lane_grid, point), "The east pass-by lane must stay walkable."):
			return
	var relay_console := game.get_node_or_null("Arena/NorthRelayConsole") as Node3D
	if not _check(relay_console != null and relay_console.get_node_or_null("StatusText") is Label3D, "Relay Bay should have the console and a readable world-space label node."):
		return
	var console_art := relay_console.get_node_or_null("BlenderShell")
	var console_art_meshes := console_art.find_children("*", "MeshInstance3D", true, false) if console_art != null else []
	if not _check(console_art_meshes.size() >= 7 and console_art_meshes.size() <= 9, "The Blender relay console must load in a small material-batched mesh set."):
		return
	var console_status := relay_console.get_node("StatusText") as Label3D
	var console_fill := relay_console.get_node("ChargeFill") as MeshInstance3D
	if not _check(console_status.text.contains("WAVE 02") and not console_fill.visible, "The fresh console must show its wave gate without a progress fill."):
		return
	if not _check(is_equal_approx(relay_landmark.position.x, relay_console.position.x) and relay_console.position.y < relay_landmark.position.y, "The console must sit under the Relay 01 landmark."):
		return
	if not _check(relay_console.find_children("*", "CollisionObject3D", true, false).is_empty() and not relay_console.is_in_group("arena_navigation_obstacles"), "The console must not introduce collision or navigation blockers."):
		return
	var service_gate := game.get_node_or_null("Arena/SouthServiceGate") as Node3D
	if not _check(service_gate != null and service_gate.get_node_or_null("GateLabel") is Label3D, "South service gate should load its label and visual shell."):
		return
	if not _check(service_gate.find_children("*", "CollisionObject3D", true, false).is_empty() and not service_gate.is_in_group("arena_navigation_obstacles"), "The gate must leave collision to the existing wall."):
		return
	if not _check(game.get_node("Arena/SouthWall").is_in_group("arena_navigation_obstacles") and game.get_node_or_null("Arena/SouthWallPanel_03") == null, "Retain the south wall collider and skip the visual panel behind the gate."):
		return
	var arrival_grid: Dictionary = game.get("_navigation_grid")
	for lane_z in [8.0, 10.5, 12.5, 14.5]:
		if not _check(TacticalAIScript.is_walkable_position(arrival_grid, Vector2(0.0, lane_z)), "The arrival lane between the spawn and the gate must stay walkable."):
			return
	if not _check(game.get_node_or_null("Player") != null, "Player node is missing."):
		return
	if not _check(game.get_node_or_null("Player/Camera3D") != null, "First-person camera is missing."):
		return
	if not _check(game.get_node_or_null("Player/Camera3D/WeaponPivot/Barrel") != null, "Detailed first-person weapon barrel is missing."):
		return
	if not _check(game.get_node_or_null("Player/Camera3D/WeaponPivot/MuzzleFlash") != null, "Weapon muzzle flash mesh is missing."):
		return
	if not _check(game.get_node_or_null("Player/Camera3D/WeaponPivot/MuzzleLight") != null, "Weapon muzzle light is missing."):
		return
	if not _check(game.get_node_or_null("TrainingTarget") != null, "Training target is missing."):
		return
	if not _check(game.get_tree().get_nodes_in_group("hostile_enemies").size() == 4, "The first combat wave should spawn two Scouts, one Gunner and one Heavy."):
		return
	if not _check(game.get_tree().get_nodes_in_group("arena_navigation_obstacles").size() >= 10, "The arena should register navigation-blocking geometry and cover."):
		return
	var hostile_list: Array = game.get_tree().get_nodes_in_group("hostile_enemies")
	var spawned_enemy: Node = hostile_list[0]
	if not _check(spawned_enemy.has_method("get_ai_state") and spawned_enemy.has_method("get_hit_target"), "Spawned enemies must expose AI and combat hit-zone interfaces."):
		return
	if not _check(spawned_enemy.has_method("get_threat_snapshot") and not spawned_enemy.call("get_threat_snapshot").is_empty(), "Enemies must publish threat data to the tactical HUD."):
		return
	var archetype_counts: Dictionary = {}
	for hostile in hostile_list:
		var label: String = str(hostile.call("get_archetype_label"))
		var pack := hostile.get_node_or_null("VisualRoot/RolePack") as Node3D
		var distinctive_parts: Dictionary = {"SCOUT": "RaisedFin", "GUNNER": "RightCassette", "HEAVY": "UpperBar"}
		if not _check(pack != null and pack.has_node(distinctive_parts.get(label, "Unknown")) and pack.get_child_count() <= 5 and not hostile.has_node("VisualRoot/PowerPack"), "Live robots should mount the distinct role asset instead of the old box."):
			return
		for part in pack.get_children():
			if not _check(part is MeshInstance3D and part.mesh != null and part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Role packs should contain only visual meshes with no shadow passes."):
				return
		archetype_counts[label] = int(archetype_counts.get(label, 0)) + 1
	if not _check(int(archetype_counts.get("SCOUT", 0)) == 2 and int(archetype_counts.get("GUNNER", 0)) == 1 and int(archetype_counts.get("HEAVY", 0)) == 1, "Wave one should contain the designed Scout/Gunner/Heavy composition."):
		return
	var scout_a := game.get_node("SCOUT_W01_01") as Node3D
	var scout_b := game.get_node("SCOUT_W01_02") as Node3D
	var rig_a := scout_a.get_node_or_null("VisualRoot/ScoutArticulated") as Node3D
	var rig_b := scout_b.get_node_or_null("VisualRoot/ScoutArticulated") as Node3D
	if not _check(rig_a != null and rig_b != null and not scout_a.has_node("VisualRoot/ArmouredTorso"), "Scouts should keep articulation and not regress to the old blockout."):
		return

	var gunner := game.get_node("GUNNER_W01_03") as Node3D
	var gunner_art := gunner.get_node_or_null("VisualRoot/GunnerArmour") as Node3D
	if not _check(gunner_art != null and not gunner.has_node("VisualRoot/ArmouredTorso") and gunner_art.find_children("*", "CollisionObject3D", true, false).is_empty() and gunner_art.find_children("*", "Light3D", true, false).is_empty(), "Gunner should mount the original visual-only shell instead of the blockout."):
		return
	var gunner_zones: Array = gunner.call("get_hit_target")["zones"]
	var helmet := gunner_art.get_node("WedgeHelmet") as MeshInstance3D
	var lens_l := gunner_art.get_node("LeftOptic") as MeshInstance3D
	var lens_r := gunner_art.get_node("RightOptic") as MeshInstance3D
	var gunner_capsule := (gunner.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	if not _check(gunner_art.find_children("*", "MeshInstance3D", true, false).size() == 36 and gunner_art.has_node("LeftHeatSink1") and gunner_art.has_node("LeftHipServo/AtelierLegL") and lens_l.mesh == lens_r.mesh and lens_l.position.x < 0.0 and lens_r.position.x > 0.0, "Gunner should have a matched pair of front optics within the fixed body-node budget."):
		return
	if not _check(helmet.global_position.is_equal_approx(gunner_zones[0]["center"]) and is_equal_approx(gunner_capsule.radius, 0.39) and is_equal_approx(gunner_capsule.height, 1.8), "Gunner helmet must align to the existing head center without changing its movement capsule."):
		return

	var heavy := game.get_node("HEAVY_W01_04") as Node3D
	var heavy_art := heavy.get_node_or_null("VisualRoot/HeavyArmour") as Node3D
	if not _check(heavy_art != null and heavy_art.find_children("*", "MeshInstance3D", true, false).size() == 43 and heavy_art.has_node("LeftWarningBar1") and heavy_art.has_node("RightHipServo/AtelierLegR") and not heavy.has_node("VisualRoot/ArmouredTorso") and heavy_art.find_children("*", "CollisionObject3D", true, false).is_empty() and heavy_art.find_children("*", "Light3D", true, false).is_empty(), "Heavy must mount its own visual-only plated shell with hazard markers."):
		return
	var heavy_head := heavy_art.get_node("ShieldHelmet") as MeshInstance3D
	var heavy_optic := heavy_art.get_node("VerticalOptic") as MeshInstance3D
	var optic_bounds: AABB = heavy_optic.transform * heavy_optic.get_aabb()
	var helmet_bounds: AABB = heavy_head.transform * heavy_head.get_aabb()
	var heavy_zones: Array = heavy.call("get_hit_target")["zones"]
	var heavy_capsule := (heavy.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	if not _check(optic_bounds.end.z < helmet_bounds.position.z and heavy_head.global_position.is_equal_approx(heavy_zones[0]["center"]), "Heavy optic must clear the helmet and the helmet must align with the existing hit centre."):
		return
	if not _check(is_equal_approx(heavy_capsule.radius, 0.52) and is_equal_approx(heavy_capsule.height, 2.05) and (heavy_optic.material_override as StandardMaterial3D).emission_enabled, "Heavy retains its capsule and uses a visible emissive face cue."):
		return
	# Pose the production rigs without moving the authoritative combat bodies.
	for actor: Node3D in [gunner, heavy]:
		var chassis := actor.get_node("VisualRoot").get_child(0) as Node3D
		var articulation := actor.get_node_or_null("VisualRoot/ArmourArticulation")
		var left := chassis.get_node_or_null("LeftHipServo") as Node3D
		var right := chassis.get_node_or_null("RightHipServo") as Node3D
		var barrel := actor.get_node("VisualRoot/WeaponBarrel") as Node3D
		var rest_z := barrel.position.z
		var zones_before: Dictionary = actor.call("get_hit_target")
		if not _check(articulation != null and left != null and right != null, "Gunner and Heavy should mount independent leg servos."):
			return
		articulation.call("animate_pose", 0.05, Vector2(0, -3), 3.0, true, true)
		if not _check(left.rotation.x > 0.001 and is_equal_approx(left.rotation.x, -right.rotation.x) and barrel.rotation.x < 0.0 and barrel.position.z > rest_z, "Legs should counterstep, weapon should brace, and barrel should recoil."):
			return
		for _i in range(20):
			articulation.call("animate_pose", 0.05, Vector2.ZERO, 3.0, false, false)
		if not _check(left.rotation.is_zero_approx() and is_equal_approx(barrel.position.z, rest_z) and barrel.rotation.is_zero_approx() and actor.call("get_hit_target") == zones_before, "Robot motion should settle without shifting any gameplay hit zones."):
			return
	var scout_material_a := (rig_a.get_node("Chassis/ChestArmour") as MeshInstance3D).material_override
	var scout_material_b := (rig_b.get_node("Chassis/ChestArmour") as MeshInstance3D).material_override
	if not _check(rig_a.find_children("*", "MeshInstance3D", true, false).size() == 37 and rig_a.has_node("Chassis/SensorHead/AtelierHead") and rig_a.has_node("HipL/Knee/AtelierLegL") and rig_a.has_node("Chassis/SensorHead/BeaconFin") and rig_a.find_children("*", "CollisionObject3D", true, false).is_empty() and scout_material_a != scout_material_b, "Scout visuals must be collision-free with independent combat tint material."):
		return
	var scout_paint: Array = scout_a.get("_atelier_paints")
	var other_scout_paint: Array = scout_b.get("_atelier_paints")
	if not _check(scout_paint.size() == 1 and other_scout_paint.size() == 1 and scout_paint[0] != other_scout_paint[0], "Blender hull paint should preserve independent hit tint."):
		return
	var collar := rig_a.get_node("Chassis/NeckBearing") as MeshInstance3D
	var scout_head := rig_a.get_node("Chassis/SensorHead/Helmet") as MeshInstance3D
	var scout_chest := rig_a.get_node("Chassis/ChestArmour") as MeshInstance3D
	var collar_box: AABB = collar.global_transform * collar.get_aabb()
	if not _check(collar_box.position.y < (scout_chest.global_transform * scout_chest.get_aabb()).end.y and collar_box.end.y > (scout_head.global_transform * scout_head.get_aabb()).position.y, "The neck bearing must bridge both the helmet and chassis in the live rig."):
		return
	var shoulder_mesh: Mesh = rig_a.get_node("Chassis/ShoulderL/ShoulderGuard").mesh
	var foot_mesh: Mesh = rig_a.get_node("HipR/Knee/Foot").mesh
	if not _check(shoulder_mesh == foot_mesh and foot_mesh.get_faces().size() == 44 * 3, "Shoulder and boot should share the original 44-triangle chamfer resource."):
		return
	var hit_zones_before: Dictionary = scout_a.call("get_hit_target")
	var hip_l := rig_a.get_node("HipL") as Node3D
	var hip_r := rig_a.get_node("HipR") as Node3D
	var other_hip := rig_b.get_node("HipL") as Node3D
	var other_before: Vector3 = other_hip.rotation
	for i in 20:
		rig_a.call("animate_motion", 0.05, Vector2.ZERO)
	if not _check(absf(rig_a.get_node("Chassis").position.y) > 0.0 and hip_l.rotation.is_zero_approx(), "At rest the Scout should breathe mechanically without stepping."):
		return
	for i in 8:
		rig_a.call("animate_motion", 0.05, Vector2(0.0, -4.7))
	if not _check(absf(hip_l.rotation.x) > 0.02 and is_equal_approx(hip_l.rotation.x, -hip_r.rotation.x), "The moving legs should step in opposite phase."):
		return
	for i in 20:
		rig_a.call("animate_motion", 0.05, Vector2.ZERO)
	if not _check(hip_l.rotation.is_zero_approx() and other_hip.rotation.is_equal_approx(other_before) and scout_a.call("get_hit_target") == hit_zones_before, "Gait must settle and leave other Scouts and hit zones untouched."):
		return
	var mobile_controls: Node = game.get_node("MobileHUD/TouchControls")
	var mobile_buttons: Dictionary = mobile_controls.call("_get_button_rects")
	var cue_audio := game.get_node("EncounterCues") as AudioStreamPlayer
	if not _check(cue_audio.stream != null and mobile_buttons.has("audio_cues"), "Wave startup and the mobile cue toggle should be wired."):
		return
	var audio_rect: Rect2 = mobile_buttons["audio_cues"]
	mobile_controls.call("_start_touch", 97, audio_rect.get_center())
	mobile_controls.call("_start_touch", 98, audio_rect.get_center())
	if not _check(bool(cue_audio.get("muted")), "Two touches on the mute control must not toggle it back on."):
		return
	mobile_controls.call("_end_touch", 98)
	mobile_controls.call("_end_touch", 97)
	var mute_key := InputEventKey.new()
	mute_key.physical_keycode = KEY_M
	mute_key.pressed = true
	game.call("_unhandled_key_input", mute_key)
	if not _check(not bool(cue_audio.get("muted")), "The desktop M key should toggle cues."):
		return
	mute_key.echo = true
	game.call("_unhandled_key_input", mute_key)
	if not _check(not bool(cue_audio.get("muted")), "Held mute key repeats should not toggle cues again."):
		return
	if not _check(mobile_buttons.has("fire") and mobile_buttons.has("weapon_next") and mobile_buttons.has("sprint"), "Mobile HUD should expose fire, weapon swap and sprint actions."):
		return
	var player_node: Node = game.get_node("Player")
	if not _check(str(player_node.call("get_viewmodel_weapon_id")) == "rifle", "ARC Rifle should be the initial first-person weapon model."):
		return
	if not _check(bool(player_node.call("request_weapon_swap", "shotgun")), "Player should accept a BREACH-7 weapon swap."):
		return
	for _i in range(14):
		await physics_frame
	if not _check(str(player_node.call("get_viewmodel_weapon_id")) == "shotgun", "BREACH-7 swap should update the first-person weapon model."):
		return
	if not _check(bool(player_node.call("request_weapon_swap", "precision")), "Player should accept a LONGSHOT weapon swap."):
		return
	for _i in range(14):
		await physics_frame
	if not _check(str(player_node.call("get_viewmodel_weapon_id")) == "precision", "LONGSHOT swap should update the first-person weapon model."):
		return
	if not _check(bool(player_node.call("apply_upgrade", "overcharge")), "Overcharge upgrade should be accepted."):
		return
	if not _check(float(player_node.call("get_damage_multiplier")) > 1.14, "Overcharge should increase weapon damage."):
		return
	if not _check(bool(player_node.call("apply_upgrade", "rapid_fire")) and float(player_node.call("get_fire_rate_multiplier")) > 1.11, "Trigger-link upgrade should increase fire rate."):
		return
	if not _check(bool(player_node.call("apply_upgrade", "fast_reload")) and float(player_node.call("get_reload_speed_multiplier")) > 1.17, "Quick-change upgrade should improve reload speed."):
		return
	if not _check(bool(player_node.call("apply_upgrade", "reinforced_armor")) and float(player_node.call("get_max_health")) == 120.0, "Reinforced armour should increase maximum health."):
		return
	if not _check(bool(player_node.call("apply_upgrade", "extended_mag")) and int(player_node.call("get_weapon_capacity", "rifle")) == 35, "Extended magazines should increase all weapon capacities."):
		return
	if not _check(bool(player_node.call("apply_upgrade", "combat_stims")) and float(player_node.call("get_movement_speed_multiplier")) > 1.07, "Combat stimulants should improve movement speed."):
		return
	player_node.call("apply_damage", 150.0)
	if not _check(float(player_node.get("health")) == 0.0, "Hostile attacks should be able to down the player."):
		return
	player_node.call("respawn", Vector3(0.0, 0.0, 8.0))
	if not _check(float(player_node.get("health")) == 120.0, "Player respawn should restore upgraded maximum health."):
		return
	if not _check(int(player_node.call("get_weapon_capacity", "rifle")) == 35, "Magazine capacity upgrades should persist through respawn."):
		return
	if not _check(bool(player_node.call("is_invulnerable")), "Respawn should grant temporary spawn protection."):
		return
	player_node.call("apply_damage", 50.0)
	if not _check(float(player_node.get("health")) == 120.0, "Spawn protection should prevent immediate repeat damage."):
		return
	for barricade_name: String in ["CoverLeft", "CoverRight", "CoverNorthWest", "CoverNorthEast"]:
		var barricade := game.get_node("Arena/" + barricade_name) as StaticBody3D
		var hull := barricade.get_child(0) as MeshInstance3D
		var trim := hull.get_node_or_null("SegmentedCoverTrim") as Node3D
		var shape := (barricade.get_child(1) as CollisionShape3D).shape as BoxShape3D
		var physics_bounds := AABB(-shape.size * 0.5, shape.size).grow(0.001)
		if not _check(trim != null and trim.get_child_count() == 5 and trim.find_children("*", "CollisionObject3D", true, false).is_empty(), "Every barricade must use the same five-part visual kit without colliders."):
			return
		for panel: MeshInstance3D in trim.get_children():
			var scaled_bounds: AABB = trim.transform * panel.transform * panel.get_aabb()
			if not _check(physics_bounds.encloses(scaled_bounds) and panel.is_visible_in_tree(), "Intact trim should be visible and fit entirely within the original collider."):
				return
	var cover_node: Node = game.get_node("Arena/CoverLeft")
	var cover_trim := cover_node.get_child(0).get_node("SegmentedCoverTrim") as Node3D
	var navigation_count_before: int = game.get_tree().get_nodes_in_group("arena_navigation_obstacles").size()
	cover_node.call("take_cover_damage", "precision", 105.0)
	if not _check(cover_node.get("stage") == "critical" and cover_trim.is_visible_in_tree(), "The trim should persist while its frame displays critical damage."):
		return
	cover_node.call("take_cover_damage", "precision", 105.0)
	if not _check(not cover_trim.is_visible_in_tree(), "The trim must disappear along with the destroyed frame."):
		return
	if not _check(bool(cover_node.get("destroyed")), "Precision impacts should destroy a live arena barricade."):
		return
	if not _check(not cover_node.is_in_group("arena_navigation_obstacles"), "Destroyed cover must be removed from navigation blockers."):
		return
	if not _check(game.get_tree().get_nodes_in_group("arena_navigation_obstacles").size() == navigation_count_before - 1, "Destroying cover should rebuild the live navigation grid."):
		return

	var held_fire_rect: Rect2 = mobile_buttons["fire"]
	mobile_controls.call("_start_touch", 99, held_fire_rect.get_center())
	if not _check(bool(player_node.get("_mobile_fire_held")), "Touch fire test must start with a held action."):
		return
	for hostile in hostile_list:
		hostile.call("take_damage", 1000.0, "torso", 1.0)
	game.call("_process", 0.0)
	if not _check(wave_status.text == "WAVE 01  //  UPGRADE READY", "The HUD must announce the upgrade phase after clearing a wave."):
		return
	var upgrade_overlay: ColorRect = game.get_node("HUD/UpgradeOverlay")
	if not _check(upgrade_overlay.visible, "Clearing a wave should open the upgrade selection overlay."):
		return
	if not _check(not bool(player_node.get("_mobile_fire_held")) and not mobile_controls.is_processing_input(), "The upgrade menu should release held touch actions and block gameplay input."):
		return
	var upgrade_container: HBoxContainer = game.get_node("HUD/UpgradeOverlay/UpgradePanel/UpgradeLayout/UpgradeChoices")
	if not _check(upgrade_container.get_child_count() == 3, "Wave clear should present three upgrade cards."):
		return
	var selected_button: Button = upgrade_container.get_child(0)
	var selected_upgrade_id: String = str(selected_button.name).trim_prefix("Upgrade_")
	var previous_upgrade_stacks: int = int(player_node.call("get_upgrade_stacks", selected_upgrade_id))
	var record_label := upgrade_container.get_parent().get_node("ArenaRecord") as Label
	if not _check(record_label.text.contains("BEST WAVE: 01 CLEARED") and record_label.text.contains("NEW RECORD") and test_record.saved_wave == 1, "The first completed wave should show and persist a new record."):
		return
	var restart_open: Button = upgrade_container.get_parent().get_node("RestartRun")
	var restart_confirmation: HBoxContainer = upgrade_container.get_parent().get_node("RestartConfirmation")
	restart_open.pressed.emit()
	game.call("_on_upgrade_selected", selected_upgrade_id)
	if not _check(restart_confirmation.visible and not upgrade_container.visible and int(player_node.call("get_upgrade_stacks", selected_upgrade_id)) == previous_upgrade_stacks, "Restart confirmation must block upgrade selection and preserve run state."):
		return
	restart_confirmation.get_node("KeepRun").pressed.emit()
	if not _check(not restart_confirmation.visible and upgrade_container.visible and not bool(game.get("_restart_queued")), "Cancelling restart must restore the same upgrade choices."):
		return
	game.call("_on_upgrade_selected", selected_upgrade_id)
	if not _check(not upgrade_overlay.visible, "Selecting an upgrade should close the upgrade overlay."):
		return
	if not _check(int(player_node.call("get_upgrade_stacks", selected_upgrade_id)) == previous_upgrade_stacks + 1, "Selecting an upgrade should apply and stack its effect."):
		return
	game.call("_process", 0.0)
	if not _check(wave_status.text == "WAVE 02  //  IN 03s", "Selecting an upgrade must start the next-wave countdown."):
		return
	game.call("_process", 3.0)
	if not _check(wave_status.text == "WAVE 02  //  INCOMING", "The second wave must run its own incoming cue."):
		return
	game.call("_process", 1.9)
	if not _check(wave_status.text == "RELAY 01  //  WAVE 02", "Later incoming cues must expire into the live wave caption."):
		return
	var relay_grid: Dictionary = game.get("_navigation_grid")
	var relay_position: Vector3 = relay_marker.global_position
	if not _check(relay_marker.visible and TacticalAIScript.is_walkable_position(relay_grid, Vector2(relay_position.x, relay_position.z)), "Wave two must expose a reachable relay."):
		return
	var max_hp: float = float(player_node.call("get_max_health"))
	player_node.set("health", max_hp)
	player_node.set("global_position", relay_position)
	for i in 11:
		game.call("_process", 0.25)
	var relay_status := game.get_node("HUD/Status") as Label
	if not _check(not bool(game.get("_relay_link").completed) and float(game.get("_relay_link").charge) == 0.0 and relay_status.text.contains("READY WHEN DAMAGED"), "Standing inside the ring at full health should not spend the repair."):
		return
	player_node.set("health", max_hp - 12.0)
	if not _check(console_status.text.contains("STANDBY") and not console_fill.visible, "The console should show standby at full health."):
		return
	for i in 5:
		game.call("_process", 0.25)
	if not _check(console_status.text.contains("50%") and console_fill.visible and is_equal_approx(console_fill.scale.x, 0.5), "The console mesh fill should mirror live charge."):
		return
	player_node.set("global_position", relay_position + Vector3(0.0, 0.0, 2.0))
	game.call("_process", 0.25)
	if not _check(console_status.text.contains("REPAIR READY") and not console_fill.visible, "Leaving the ring must clear the console fill with no stale sync state."):
		return
	player_node.set("global_position", relay_position)
	for i in 10:
		game.call("_process", 0.25)
	if not _check(float(player_node.get("health")) == max_hp and relay_marker.get_node("ChargeText").text == "LINK ONLINE" and relay_status.text.contains("+12 HP RESTORED"), "The relay should report actual received HP, not the maximum repair."):
		return
	if not _check(console_status.text.contains("REPAIR USED") and console_fill.visible and is_equal_approx(console_fill.scale.x, 1.0), "The completed relay should retain the full bar, even at full player health."):
		return
	player_node.set("health", max_hp - 40.0)
	game.call("_process", 2.5)
	if not _check(float(player_node.get("health")) == max_hp - 40.0 and relay_status.text.contains("RELAY 01   ONLINE") and not relay_status.text.contains("RESTORED"), "The completion notice should expire without granting a second repair."):
		return
	player_node.call("apply_field_repair", 1000.0)
	if not _check(float(player_node.get("health")) == max_hp, "Field repair must never exceed maximum health."):
		return
	if not _check(game.get_node_or_null("HUD") != null, "HUD layer is missing."):
		return
	if not _check(game.get_node_or_null("MobileHUD") != null, "Mobile HUD layer is missing."):
		return
	if not _check(ResourceLoader.exists("res://assets/icons/arena_zero_icon.svg"), "Application icon asset is missing."):
		return

	var wave_two: Array = game.get("_alive_enemies").duplicate()
	for hostile in wave_two:
		hostile.call("take_damage", 1000.0, "torso", 1.0)
	await process_frame
	var next_upgrade: Button = upgrade_container.get_child(0)
	next_upgrade.pressed.emit()
	game.call("_process", 3.2)
	var wave_three: Array = game.get("_alive_enemies").duplicate()
	if not _check(game.get("_wave_number") == 3 and wave_three.size() == 5 and game.get("_reserve_types").size() == 2, "Wave three should stage its seven existing enemies in two groups."):
		return
	var north_alarm := game.get_node("Arena/NorthReserveAlarm") as Node3D
	var south_alarm := game.get_node("Arena/SouthReserveAlarm") as Node3D
	if not _check(north_alarm.find_children("*", "CollisionObject3D", true, false).is_empty() and south_alarm.find_children("*", "Light3D", true, false).is_empty() and not north_alarm.get_node("Signal").visible and not south_alarm.get_node("Signal").visible, "Reserve alarm props should be initially idle, visual-only and unlit."):
		return
	game.call("_set_cues_muted", true)
	for i in range(2):
		wave_three[i].call("take_damage", 1000.0, "torso", 1.0)
	if not _check(float(game.get("_reserve_remaining")) < 0.0, "The reserve countdown should not start while three opening robots remain."):
		return
	wave_three[2].call("take_damage", 1000.0, "torso", 1.0)
	if not _check(is_equal_approx(float(game.get("_reserve_remaining")), 2.0) and north_alarm.get_node("Signal").visible and south_alarm.get_node("Signal").visible, "Two robots left should arm the countdown and both steady alarms, even when muted."):
		return
	for i in range(3, 5):
		wave_three[i].call("take_damage", 1000.0, "torso", 1.0)
	game.call("_process", 0.0)
	if not _check(not upgrade_overlay.visible and wave_status.text.contains("REINFORCEMENTS IN 02s") and test_record.saved_wave == 2, "Defeating the first group must not finish a wave with reserves pending."):
		return
	game.call("_process", 1.0)
	if not _check(game.get("_alive_enemies").is_empty(), "Reserves should wait out the countdown."):
		return
	player_node.set("global_position", Vector3(8.0, 0.0, -13.0))
	game.call("_process", 1.0)
	var reserve_enemies: Array = game.get("_alive_enemies").duplicate()
	if not _check(reserve_enemies.size() == 2 and wave_status.text.contains("REINFORCEMENTS ARRIVED") and not north_alarm.get_node("Signal").visible and not south_alarm.get_node("Signal").visible, "Exactly two reserves should arrive and clear both alarms."):
		return
	for hostile in reserve_enemies:
		var position: Vector3 = hostile.global_position
		if not _check(position.distance_to(player_node.global_position) >= 4.0 and TacticalAIScript.is_walkable_position(relay_grid, Vector2(position.x, position.z)), "A reinforcement must use a walkable point clear of the player's position when available."):
			return
	game.call("_process", 2.0)
	if not _check(game.get("_alive_enemies").size() == 2 and not wave_status.text.contains("REINFORCEMENTS"), "The reserve group must not spawn twice and its notice should expire."):
		return
	for hostile in reserve_enemies:
		hostile.call("take_damage", 1000.0, "torso", 1.0)
	if not _check(upgrade_overlay.visible, "Defeating both groups must open the usual upgrade menu."):
		return
	var persisted_record = ArenaRecordScript.new(test_record_path)
	var lower_wave_improved: bool = persisted_record.record_clear(1)
	var fresh_record = ArenaRecordScript.new(test_record_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_record_path))
	if not _check(fresh_record.best_wave == 3 and fresh_record.saved_wave == 3 and not lower_wave_improved and record_label.text.contains("BEST WAVE: 03 CLEARED"), "The completed wave must survive reload and a lower run must not replace it."):
		return
	current_scene = game
	game.call("_set_cues_muted", true)
	restart_confirmation.get_node("ConfirmRestart").pressed.emit()
	if not _check(not bool(game.get("_restart_queued")), "Restart must refuse unarmed confirmation."):
		return
	restart_open.pressed.emit()
	restart_confirmation.get_node("ConfirmRestart").pressed.emit()
	if not _check(bool(game.get("_restart_queued")), "A deliberate restart should queue a scene reload."):
		return
	await scene_changed
	var redeploy: Node = current_scene
	if not _check(is_instance_valid(redeploy) and not is_instance_valid(game) and redeploy.get("_wave_number") == 1 and redeploy.get("_eliminations") == 0 and int(redeploy.get_node("Player").call("get_upgrade_stacks", selected_upgrade_id)) == 0, "Restart must replace the old scene and reset wave, eliminations, and upgrades."):
		return
	if not _check(bool(redeploy.get_node("EncounterCues").get("muted")) and get_nodes_in_group("hostile_enemies").size() == 4, "Restart should preserve audio choice and spawn only the new first wave."):
		return
	var redeploy_wave_status: Label = redeploy.get_node("HUD/WaveStatus")
	if not _check(not redeploy.get_node("Arena/RelayLinkMarker").visible and not bool(redeploy.get("_relay_link").completed), "A fresh scene must restore the uncharged relay state."):
		return
	if not _check(redeploy_wave_status.text == "RELAY 01  //  HOLD THE BAY", "A fresh scene must show the opening cue again."):
		return
	redeploy.queue_free()
	# Let the audio driver retire stopped streams before shutting down the test process.
	await create_timer(0.45).timeout
	print("ARENA ZERO Godot headless smoke tests passed.")
	quit(0)
