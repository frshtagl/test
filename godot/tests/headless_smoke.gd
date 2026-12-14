extends SceneTree

const MainScene: PackedScene = preload("res://scenes/main.tscn")
const WeaponSystemScript: Script = preload("res://scripts/weapon_system.gd")


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var weapons = WeaponSystemScript.new()
	assert(weapons.get_active_weapon_id() == "arc", "ARC Rifle should be the default weapon.")
	assert(weapons.get_current_magazine() == 30, "ARC magazine should start full.")
	assert(weapons.try_fire(), "The weapon should fire when ready.")
	assert(weapons.get_current_magazine() == 29, "Firing should consume one round.")
	assert(not weapons.try_fire(), "Fire cadence should prevent an immediate second shot.")

	weapons.tick(0.2)
	assert(weapons.begin_reload(), "Reload should start when the magazine is not full.")
	assert(not weapons.try_fire(), "Firing must be blocked during reload.")
	weapons.tick(2.0)
	assert(weapons.get_current_magazine() == 30, "Reload should restore the magazine.")

	assert(weapons.switch_weapon("breach"), "Switching to BREACH-7 should succeed.")
	assert(weapons.get_active_weapon_id() == "breach", "BREACH-7 should become active.")
	assert(weapons.get_current_magazine() == 7, "BREACH-7 should have its own magazine.")

	var game: Node = MainScene.instantiate()
	root.add_child(game)
	await process_frame

	assert(game.get_node_or_null("Arena") != null, "Arena node is missing.")
	assert(game.get_node_or_null("Player") != null, "Player node is missing.")
	assert(game.get_node_or_null("Player/Camera3D") != null, "First-person camera is missing.")
	assert(game.get_node_or_null("TrainingTarget") != null, "Training target is missing.")
	assert(game.get_node_or_null("HUD") != null, "HUD layer is missing.")
	assert(game.get_node_or_null("MobileHUD") != null, "Mobile HUD layer is missing.")
	assert(ResourceLoader.exists("res://assets/icons/arena_zero_icon.svg"), "Application icon asset is missing.")

	game.queue_free()
	await process_frame
	print("ARENA ZERO Godot headless smoke tests passed.")
	quit(0)
