extends SceneTree

const MainScene: PackedScene = preload("res://scenes/main.tscn")
const WeaponSystemScript: Script = preload("res://scripts/weapon_system.gd")


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var weapons = WeaponSystemScript.new()
	assert(weapons.get_active_weapon_id() == "rifle", "ARC Rifle should be the default weapon.")
	assert(weapons.get_current_reserve() == 120, "Rifle reserve should use the four-magazine economy.")
	assert(weapons.get_current_magazine() == 30, "ARC magazine should start full.")
	assert(weapons.try_fire(), "The weapon should fire when ready.")
	assert(weapons.get_current_magazine() == 29, "Firing should consume one round.")
	assert(not weapons.try_fire(), "Fire cadence should prevent an immediate second shot.")

	weapons.tick(0.05)
	weapons.tick(0.05)
	assert(weapons.status == "ready", "Rifle should return to ready after its fire interval.")

	assert(weapons.begin_reload(), "Reload should start when the magazine is not full.")
	assert(not weapons.try_fire(), "Firing must be blocked during reload.")
	for _i in range(23):
		weapons.tick(0.05)
	assert(weapons.get_current_magazine() == 29, "A reload must not complete before its full duration.")
	weapons.tick(0.05)
	assert(weapons.get_current_magazine() == 30, "Reload should restore the magazine.")
	assert(weapons.get_current_reserve() == 119, "Reload should transfer only the missing round.")

	assert(weapons.try_fire(), "The weapon should fire after reloading.")
	assert(weapons.cancel_reload() == false, "Cancelling a non-active reload should fail.")
	assert(weapons.begin_reload(), "A second reload should start.")
	assert(weapons.cancel_reload(), "Reload should be cancellable.")
	assert(weapons.get_current_magazine() == 29, "Cancelling reload must preserve the partial magazine.")
	assert(weapons.get_current_reserve() == 119, "Cancelling reload must not consume reserve ammunition.")

	assert(weapons.request_weapon_swap("shotgun"), "Switch request should start.")
	weapons.tick(0.05)
	weapons.tick(0.05)
	weapons.tick(0.05)
	assert(weapons.get_active_weapon_id() == "rifle", "Weapon swap must respect its lockout.")
	weapons.tick(0.05)
	assert(weapons.get_active_weapon_id() == "shotgun", "Weapon swap should complete after its lockout.")
	assert(weapons.get_current_magazine() == 8, "BREACH-7 should use its original eight-round magazine.")
	assert(weapons.get_current_reserve() == 32, "BREACH-7 should have an independent reserve.")

	assert(weapons.set_weapon_capacity("rifle", 35, true), "Magazine capacity upgrade should apply.")
	assert(weapons.magazines["rifle"] == 35, "Refill upgrade should fill the enlarged magazine.")
	assert(weapons.reserves["rifle"] >= 124, "Capacity upgrade should add reserve ammunition.")
	weapons.reset()
	assert(weapons.get_active_weapon_id() == "rifle", "Reset should restore the default weapon.")
	assert(weapons.magazines["rifle"] == 30, "Reset should restore base magazine capacity.")
	assert(weapons.reserves["rifle"] == 120, "Reset should restore the base reserve.")

	assert(weapons.switch_next() == null, "Weapon cycle should not return a value.")
	weapons.tick(0.2)
	assert(weapons.get_active_weapon_id() == "shotgun", "Weapon cycle should request the next weapon.")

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
