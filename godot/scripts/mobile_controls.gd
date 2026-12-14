extends Control
class_name ArenaZeroMobileControls

signal move_changed(value: Vector2)
signal look_changed(relative: Vector2)
signal action_pressed(action: String)
signal action_released(action: String)

const JOYSTICK_RADIUS: float = 76.0

var _touch_roles: Dictionary = {}
var _active_actions: Dictionary = {}
var _move_touch_index: int = -1
var _look_touch_index: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _move_vector: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("mobile_controls")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = OS.has_feature("mobile")
	set_process_input(visible)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			_start_touch(event.index, event.position)
		else:
			_end_touch(event.index)
	elif event is InputEventScreenDrag:
		_update_touch(event.index, event.position, event.relative)


func _start_touch(index: int, position: Vector2) -> void:
	var buttons: Dictionary = _get_button_rects()
	for action in buttons.keys():
		var button_rect: Rect2 = buttons[action]
		if button_rect.has_point(position):
			_touch_roles[index] = str(action)
			_active_actions[str(action)] = true
			action_pressed.emit(str(action))
			queue_redraw()
			return

	var viewport_size: Vector2 = get_viewport_rect().size
	if position.x <= viewport_size.x * 0.42 and position.y >= viewport_size.y * 0.35 and _move_touch_index == -1:
		_touch_roles[index] = "move"
		_move_touch_index = index
		_move_origin = position
		_move_vector = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
	else:
		_touch_roles[index] = "look"
		_look_touch_index = index
	queue_redraw()


func _update_touch(index: int, position: Vector2, relative: Vector2) -> void:
	var role: String = str(_touch_roles.get(index, ""))
	if role == "move":
		var offset: Vector2 = position - _move_origin
		_move_vector = offset.limit_length(JOYSTICK_RADIUS) / JOYSTICK_RADIUS
		move_changed.emit(Vector2(_move_vector.x, -_move_vector.y))
	elif role == "look":
		look_changed.emit(relative)


func _end_touch(index: int) -> void:
	var role: String = str(_touch_roles.get(index, ""))
	if role == "move":
		_move_touch_index = -1
		_move_vector = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
	elif role == "look":
		_look_touch_index = -1
	elif not role.is_empty():
		_active_actions.erase(role)
		action_released.emit(role)

	_touch_roles.erase(index)
	queue_redraw()


func _get_button_rects() -> Dictionary:
	var viewport_size: Vector2 = get_viewport_rect().size
	return {
		"fire": Rect2(viewport_size - Vector2(142.0, 174.0), Vector2(112.0, 112.0)),
		"jump": Rect2(viewport_size - Vector2(262.0, 274.0), Vector2(82.0, 82.0)),
		"reload": Rect2(viewport_size - Vector2(260.0, 160.0), Vector2(72.0, 72.0)),
		"crouch": Rect2(viewport_size - Vector2(358.0, 160.0), Vector2(72.0, 72.0)),
		"sprint": Rect2(Vector2(24.0, viewport_size.y - 252.0), Vector2(82.0, 58.0))
	}


func _draw() -> void:
	if not visible:
		return

	var viewport_size: Vector2 = get_viewport_rect().size
	var joystick_center: Vector2 = _move_origin if _move_touch_index != -1 else Vector2(132.0, viewport_size.y - 132.0)
	draw_circle(joystick_center, JOYSTICK_RADIUS, Color(0.12, 0.68, 0.82, 0.16))
	draw_arc(joystick_center, JOYSTICK_RADIUS, 0.0, TAU, 48, Color(0.35, 0.86, 0.96, 0.55), 2.0)
	draw_circle(joystick_center + _move_vector * 48.0, 28.0, Color(0.36, 0.83, 0.94, 0.42))

	var font: Font = get_theme_default_font()
	if font == null:
		return

	var buttons: Dictionary = _get_button_rects()
	for action in buttons.keys():
		var rect: Rect2 = buttons[action]
		var center: Vector2 = rect.get_center()
		var active: bool = _active_actions.has(action)
		var radius: float = minf(rect.size.x, rect.size.y) * 0.5
		var fill: Color = Color(0.08, 0.62, 0.78, 0.30) if active else Color(0.06, 0.15, 0.22, 0.48)
		var outline: Color = Color(0.35, 0.88, 0.98, 0.9) if active else Color(0.45, 0.72, 0.82, 0.58)
		draw_circle(center, radius, fill)
		draw_arc(center, radius, 0.0, TAU, 36, outline, 2.0)
		draw_string(font, Vector2(rect.position.x, center.y + 5.0), str(action).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, Color(0.88, 0.97, 1.0, 0.95))
