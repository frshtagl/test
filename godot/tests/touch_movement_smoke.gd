extends SceneTree
## Uses the real Relay 01 scene, player physics and screen-input event handlers.

const MobileControlScript = preload("res://scripts/mobile_controls.gd")
const MainScene = preload("res://scenes/main.tscn")
const CONTACT := 7
const ORIGIN := Vector2(80, 315)

var _arena: Node
var _player: CharacterBody3D
var _touch: Control
var _move := Vector2.ZERO
var _aim := Vector2.ZERO
var _pressed: Dictionary = {}
var _released: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> bool:
	if not ok:
		push_error("TOUCH MOVEMENT: " + message)
		quit(1)
	return ok


func _contact(index: int, at: Vector2, down: bool, cancelled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	event.canceled = cancelled
	root.push_input(event, true)


func _drag(index: int, offset: Vector2, origin: Vector2 = ORIGIN) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = origin + offset
	event.relative = offset
	root.push_input(event, true)


func _settle(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check_walk(label: String, delta: Vector2, orientation: float, expected: Vector3) -> bool:
	_player.call("respawn", Vector3(0.0, 0.1, 8.0))
	_player.rotation.y = orientation
	await _settle(18)
	var start := _player.global_position
	_contact(CONTACT, ORIGIN, true)
	_drag(CONTACT, delta)
	await _settle(26)
	var distance := (_player.global_position - start).dot(expected)
	_contact(CONTACT, ORIGIN + delta, false)
	print("%s: displacement along expected axis %.3f m" % [label, distance])
	return _check(distance > 0.35 and _move.is_zero_approx(), label + " should move in the intended direction and clear on release.")


func _check_layout() -> bool:
	for resolution: Vector2 in [Vector2(1600, 900), Vector2(1280, 720), Vector2(1024, 480), Vector2(740, 360), Vector2(480, 320), Vector2(360, 640)]:
		var rects := MobileControlScript.button_rects_for(resolution)
		var bounds := Rect2(Vector2.ZERO, resolution)
		for action: String in rects:
			var rect: Rect2 = rects[action]
			if not _check(bounds.encloses(rect) and minf(rect.size.x, rect.size.y) >= 28.0, "%s must remain on screen at %s." % [action, resolution]):
				return false
			for other: String in rects:
				if action != other and not _check(not rect.intersects(rects[other]), "%s and %s must not share hit area at %s." % [action, other, resolution]):
					return false
	return true


func _run() -> void:
	if not _check_layout():
		return
	root.size = Vector2i(1280, 720)
	_arena = MainScene.instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_player = _arena.get_node("Player")
	_touch = _arena.get_node("MobileHUD/TouchControls")
	# The normal project hides the HUD on non-mobile platforms.
	_touch.show()
	_touch.set_process_input(true)
	_touch.move_changed.connect(func(v: Vector2) -> void: _move = v)
	_touch.look_changed.connect(func(v: Vector2) -> void: _aim = v)
	_touch.action_pressed.connect(func(action: String) -> void: _pressed[action] = int(_pressed.get(action, 0)) + 1)
	_touch.action_released.connect(func(action: String) -> void: _released[action] = int(_released.get(action, 0)) + 1)

	if not await _check_walk("stick up", Vector2(0, -80), 0.0, Vector3.FORWARD):
		return
	if not await _check_walk("stick down", Vector2(0, 80), 0.0, Vector3.BACK):
		return
	if not await _check_walk("stick right", Vector2(80, 0), 0.0, Vector3.RIGHT):
		return
	if not await _check_walk("stick left", Vector2(-80, 0), 0.0, Vector3.LEFT):
		return
	if not await _check_walk("stick up after turning 90 degrees", Vector2(0, -80), PI / 2.0, Vector3.LEFT):
		return

	_contact(CONTACT, ORIGIN, true)
	_drag(CONTACT, Vector2(0, -82))
	_contact(8, ORIGIN + Vector2(30, 0), true)
	_drag(8, Vector2(35, 0), ORIGIN + Vector2(30, 0))
	_contact(8, ORIGIN + Vector2(65, 0), false)
	if not _check(_move.y < -0.9 and _aim.is_zero_approx(), "A second finger on the stick side must not steal aim or movement."):
		return
	_contact(CONTACT, ORIGIN, false, true)
	if not _check(_move.is_zero_approx(), "A canceled touch must clear the active stick."):
		return

	_contact(CONTACT, ORIGIN, true)
	_drag(CONTACT, Vector2(0, -82))
	_touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not _check(_move.is_zero_approx(), "Focus loss must clear the active stick."):
		return

	# Hold move, aim and fire at the same time with real viewport events.
	var button_rects := MobileControlScript.button_rects_for(root.get_visible_rect().size)
	var fire: Vector2 = button_rects["fire"].get_center()
	var aim_origin := root.get_visible_rect().size * Vector2(0.76, 0.26)
	var look_delta := Vector2(12.0, -9.0)
	_contact(CONTACT, ORIGIN, true)
	_drag(CONTACT, Vector2(0, -82))
	_contact(8, aim_origin, true)
	_drag(8, look_delta, aim_origin)
	_contact(9, fire, true)
	_contact(10, fire, true)
	_contact(10, fire, false)
	if not _check(_move.y < -0.9 and _aim == look_delta and _pressed.get("fire", 0) == 1 and _released.get("fire", 0) == 0, "Move, look and fire must coexist; duplicate fire contact cannot release the owning finger."):
		return
	_touch.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if not _check(_move.is_zero_approx() and _released.get("fire", 0) == 1, "Application pause must release both movement and held fire."):
		return

	var half := await _stick_speed(Vector2(0.0, -38.0))
	var full := await _stick_speed(Vector2(0.0, -80.0))
	print("half vs full stick: %.2f / %.2f m/s" % [half, full])
	if not _check(full > 1.0 and half / full > 0.35 and half / full < 0.70, "Partial deflection should produce partial walking speed."):
		return

	_player.call("respawn", Vector3(0.0, 0.1, 8.0))
	await _settle(18)
	var start := _player.global_position
	Input.action_press("move_forward")
	await _settle(26)
	Input.action_release("move_forward")
	if not _check(start.z - _player.global_position.z > 0.35, "Desktop forward must also stay forward."):
		return
	var pivot := _player.get_node("Camera3D/WeaponPivot") as Node3D
	var ready_y := pivot.position.y
	if not _check(_player.request_weapon_swap("precision"), "Precision swap must be available."):
		return
	await _settle(5)
	if not _check(pivot.position.y < ready_y - 0.04, "The viewmodel should dip while switching."):
		return
	await _settle(30)
	if not _check(_player.get_viewmodel_weapon_id() == "precision" and is_equal_approx(pivot.position.y, -0.25), "The new loadout and hands should return to ready height."):
		return
	print("ARENA ZERO touch movement and viewmodel smoke passed.")
	quit()

func _stick_speed(offset: Vector2) -> float:
	_player.call("respawn", Vector3(0.0, 0.10, 8.0))
	await _settle(22)
	_contact(CONTACT, ORIGIN, true)
	_drag(CONTACT, offset)
	await _settle(64)
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	_contact(CONTACT, ORIGIN + offset, false)
	return speed
