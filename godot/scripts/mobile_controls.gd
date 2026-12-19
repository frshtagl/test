extends Control
class_name ArenaZeroMobileControls

# Match Input.get_vector: left/up are negative, right/down are positive.
signal move_changed(value: Vector2)
signal look_changed(relative: Vector2)
signal action_pressed(action: String)
signal action_released(action: String)

const JOYSTICK_RADIUS: float = 76.0
# Preserve the existing layout at typical landscape sizes; keep controls out of each
# other's hit areas on short windows and narrow/split-screen viewport sizes.
const LAYOUT_REFERENCE_SIZE := Vector2(820.0, 540.0)

var _touch_roles: Dictionary = {}
var _active_actions: Dictionary = {}
var _move_touch_index: int = -1
var _look_touch_index: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _move_vector: Vector2 = Vector2.ZERO
var _cues_muted: bool = false


func set_cues_muted(value: bool) -> void:
	_cues_muted = value
	queue_redraw()


func set_gameplay_enabled(enabled: bool) -> void:
	if not enabled:
		_reset_touches()
	visible = enabled and OS.has_feature("mobile")
	set_process_input(visible)
	queue_redraw()


func _ready() -> void:
	add_to_group("mobile_controls")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = OS.has_feature("mobile")
	set_process_input(visible)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_reset_touches()
	elif what == NOTIFICATION_RESIZED:
		_reset_touches()
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_start_touch(event.index, event.position)
		else:
			_end_touch(event.index)
	elif event is InputEventScreenDrag:
		_update_touch(event.index, event.position, event.relative)


func _start_touch(index: int, position: Vector2) -> void:
	if _touch_roles.has(index):
		return
	var buttons: Dictionary = _get_button_rects()
	for action in buttons.keys():
		var button_rect: Rect2 = buttons[action]
		if button_rect.has_point(position):
			if _active_actions.has(action):
				return
			_touch_roles[index] = str(action)
			_active_actions[str(action)] = true
			action_pressed.emit(str(action))
			queue_redraw()
			return

	var viewport_size: Vector2 = get_viewport_rect().size
	if position.x <= viewport_size.x * 0.42 and position.y >= viewport_size.y * 0.35:
		if _move_touch_index != -1:
			return
		_touch_roles[index] = "move"
		_move_touch_index = index
		_move_origin = position
		_move_vector = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
	elif _look_touch_index == -1:
		_touch_roles[index] = "look"
		_look_touch_index = index
	queue_redraw()


func _update_touch(index: int, position: Vector2, relative: Vector2) -> void:
	var role: String = str(_touch_roles.get(index, ""))
	if role == "move":
		var offset: Vector2 = position - _move_origin
		var radius := JOYSTICK_RADIUS * layout_scale(get_viewport_rect().size)
		_move_vector = offset.limit_length(radius) / radius
		queue_redraw()
		move_changed.emit(_move_vector)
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


func _reset_touches() -> void:
	# keys() is a snapshot, so ending a touch can erase its dictionary entry.
	for index in _touch_roles.keys():
		_end_touch(index)


static func layout_scale(viewport_size: Vector2) -> float:
	return clampf(minf(viewport_size.x / LAYOUT_REFERENCE_SIZE.x, viewport_size.y / LAYOUT_REFERENCE_SIZE.y), 0.1, 1.0)


static func button_rects_for(viewport_size: Vector2) -> Dictionary:
	var scale_factor := layout_scale(viewport_size)
	return {
		"fire": Rect2(viewport_size - Vector2(154.0, 188.0) * scale_factor, Vector2(122.0, 122.0) * scale_factor),
		"jump": Rect2(viewport_size - Vector2(286.0, 288.0) * scale_factor, Vector2(86.0, 86.0) * scale_factor),
		"reload": Rect2(viewport_size - Vector2(278.0, 184.0) * scale_factor, Vector2(78.0, 78.0) * scale_factor),
		"crouch": Rect2(viewport_size - Vector2(372.0, 184.0) * scale_factor, Vector2(78.0, 78.0) * scale_factor),
		"weapon_next": Rect2(viewport_size - Vector2(278.0, 382.0) * scale_factor, Vector2(78.0, 66.0) * scale_factor),
		"sprint": Rect2(Vector2(228.0 * scale_factor, viewport_size.y - 244.0 * scale_factor), Vector2(104.0, 66.0) * scale_factor),
		"audio_cues": Rect2(Vector2(viewport_size.x - 176.0 * scale_factor, 24.0 * scale_factor), Vector2(144.0, 64.0) * scale_factor)
	}


func _get_button_rects() -> Dictionary:
	return button_rects_for(get_viewport_rect().size)


func _draw() -> void:
	if not visible:
		return

	var viewport_size: Vector2 = get_viewport_rect().size
	var scale_factor := layout_scale(viewport_size)
	var joystick_radius := JOYSTICK_RADIUS * scale_factor
	var joystick_center: Vector2 = _move_origin if _move_touch_index != -1 else Vector2(138.0 * scale_factor, viewport_size.y - 138.0 * scale_factor)
	draw_circle(joystick_center, joystick_radius + 9.0 * scale_factor, Color(0.015, 0.04, 0.065, 0.42))
	draw_circle(joystick_center, joystick_radius, Color(0.08, 0.34, 0.44, 0.20))
	draw_arc(joystick_center, joystick_radius, 0.0, TAU, 56, Color(0.35, 0.86, 0.96, 0.62), 2.5 * scale_factor)
	for tick in range(8):
		var angle: float = float(tick) * TAU / 8.0
		var inner: Vector2 = joystick_center + Vector2(cos(angle), sin(angle)) * (joystick_radius - 8.0 * scale_factor)
		var outer: Vector2 = joystick_center + Vector2(cos(angle), sin(angle)) * (joystick_radius + scale_factor)
		draw_line(inner, outer, Color(0.55, 0.9, 0.98, 0.58), 2.0 * scale_factor)
	draw_circle(joystick_center + _move_vector * (49.0 * scale_factor), 30.0 * scale_factor, Color(0.18, 0.72, 0.86, 0.48))
	draw_arc(joystick_center + _move_vector * (49.0 * scale_factor), 30.0 * scale_factor, 0.0, TAU, 36, Color(0.72, 0.96, 1.0, 0.82), 2.0 * scale_factor)

	var font: Font = get_theme_default_font()
	if font == null:
		return
	var labels: Dictionary = {
		"fire": "FIRE",
		"jump": "JUMP",
		"reload": "RELOAD",
		"crouch": "SLIDE" if _active_actions.has("sprint") else "CROUCH",
		"weapon_next": "SWAP",
		"sprint": "SPRINT",
		"audio_cues": "CUES OFF" if _cues_muted else "CUES ON"
	}
	var buttons: Dictionary = _get_button_rects()
	for action in buttons.keys():
		var rect: Rect2 = buttons[action]
		var active: bool = _active_actions.has(action)
		var is_primary: bool = action == "fire"
		var fill: Color = Color(0.02, 0.47, 0.59, 0.52) if active else Color(0.025, 0.075, 0.11, 0.66)
		var outline: Color = Color(0.45, 0.94, 1.0, 0.98) if active else Color(0.34, 0.73, 0.84, 0.72)
		draw_rect(rect, fill, true)
		draw_rect(rect, outline, false, 2.0 * scale_factor)
		draw_rect(Rect2(rect.position + Vector2(7.0, 7.0) * scale_factor, Vector2(rect.size.x - 14.0 * scale_factor, 3.0 * scale_factor)), outline, true)
		var center_y: float = rect.position.y + rect.size.y * 0.5 + 6.0 * scale_factor
		var font_size := maxi(6, roundi((17.0 if is_primary else 14.0) * scale_factor))
		draw_string(
			font,
			Vector2(rect.position.x, center_y),
			str(labels[action]),
			HORIZONTAL_ALIGNMENT_CENTER,
			rect.size.x,
			font_size,
			Color(0.91, 0.98, 1.0, 0.98)
		)
