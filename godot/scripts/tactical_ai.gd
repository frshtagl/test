extends RefCounted
class_name ArenaZeroTacticalAI

const EPSILON: float = 0.00000001
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)
]
const DIAGONAL_COST: float = 1.41421356237


static func _distance(a: Vector2, b: Vector2) -> float:
	return a.distance_to(b)


static func _angle_delta(a: float, b: float) -> float:
	return absf(atan2(sin(a - b), cos(a - b)))


static func is_segment_clear_2d(start: Vector2, finish: Vector2, obstacles: Array, clearance: float = 0.0) -> bool:
	for obstacle_value in obstacles:
		var obstacle: Dictionary = obstacle_value
		var min_x: float = float(obstacle.get("x", 0.0)) - float(obstacle.get("halfX", 0.0)) - clearance
		var max_x: float = float(obstacle.get("x", 0.0)) + float(obstacle.get("halfX", 0.0)) + clearance
		var min_z: float = float(obstacle.get("z", 0.0)) - float(obstacle.get("halfZ", 0.0)) - clearance
		var max_z: float = float(obstacle.get("z", 0.0)) + float(obstacle.get("halfZ", 0.0)) + clearance
		var near_t: float = 0.0
		var far_t: float = 1.0
		for axis in range(2):
			var start_component: float = start.x if axis == 0 else start.y
			var delta: float = finish.x - start.x if axis == 0 else finish.y - start.y
			var lower: float = min_x if axis == 0 else min_z
			var upper: float = max_x if axis == 0 else max_z
			if absf(delta) < EPSILON:
				if start_component < lower or start_component > upper:
					near_t = 2.0
					break
				continue
			var first: float = (lower - start_component) / delta
			var second: float = (upper - start_component) / delta
			if first > second:
				var temporary: float = first
				first = second
				second = temporary
			near_t = maxf(near_t, first)
			far_t = minf(far_t, second)
			if near_t > far_t:
				break
		if near_t <= far_t and far_t >= 0.0 and near_t <= 1.0:
			return false
	return true


static func has_line_of_sight_2d(start: Vector2, finish: Vector2, obstacles: Array, clearance: float = 0.05) -> bool:
	return is_segment_clear_2d(start, finish, obstacles, clearance)


static func create_navigation_grid(obstacles: Array, minimum: float = -15.5, maximum: float = 15.5, cell_size: float = 1.25, clearance: float = 0.8) -> Dictionary:
	var safe_cell: float = clampf(cell_size, 0.5, 3.0)
	var safe_clearance: float = clampf(clearance, 0.0, 2.0)
	var cols: int = floori((maximum - minimum) / safe_cell) + 1
	var copied: Array[Dictionary] = []
	for value in obstacles:
		var obstacle: Dictionary = value
		copied.append({
			"id": obstacle.get("id", ""),
			"x": float(obstacle.get("x", 0.0)),
			"z": float(obstacle.get("z", 0.0)),
			"halfX": maxf(0.0, float(obstacle.get("halfX", 0.0))),
			"halfZ": maxf(0.0, float(obstacle.get("halfZ", 0.0))),
			"cover": bool(obstacle.get("cover", false))
		})
	var blocked := PackedByteArray()
	blocked.resize(cols * cols)
	blocked.fill(0)
	for z in range(cols):
		for x in range(cols):
			var point := Vector2(minimum + float(x) * safe_cell, minimum + float(z) * safe_cell)
			for obstacle in copied:
				if point.x >= float(obstacle["x"]) - float(obstacle["halfX"]) - safe_clearance \
				and point.x <= float(obstacle["x"]) + float(obstacle["halfX"]) + safe_clearance \
				and point.y >= float(obstacle["z"]) - float(obstacle["halfZ"]) - safe_clearance \
				and point.y <= float(obstacle["z"]) + float(obstacle["halfZ"]) + safe_clearance:
					blocked[z * cols + x] = 1
					break
	return {
		"min": minimum,
		"max": maximum,
		"cell_size": safe_cell,
		"cols": cols,
		"rows": cols,
		"blocked": blocked,
		"obstacles": copied,
		"clearance": safe_clearance
	}


static func _cell_index(grid: Dictionary, point: Vector2) -> int:
	var cols: int = int(grid["cols"])
	var rows: int = int(grid["rows"])
	var minimum: float = float(grid["min"])
	var cell_size: float = float(grid["cell_size"])
	var ix: int = roundi((point.x - minimum) / cell_size)
	var iz: int = roundi((point.y - minimum) / cell_size)
	if ix < 0 or ix >= cols or iz < 0 or iz >= rows:
		return -1
	return iz * cols + ix


static func _cell_point(grid: Dictionary, index: int) -> Vector2:
	var cols: int = int(grid["cols"])
	var minimum: float = float(grid["min"])
	var cell_size: float = float(grid["cell_size"])
	return Vector2(minimum + float(index % cols) * cell_size, minimum + float(index / cols) * cell_size)


static func _nearest_walkable(grid: Dictionary, index: int, max_radius: int = 8) -> int:
	if index < 0:
		return -1
	var blocked: PackedByteArray = grid["blocked"]
	if blocked[index] == 0:
		return index
	var cols: int = int(grid["cols"])
	var rows: int = int(grid["rows"])
	var sx: int = index % cols
	var sz: int = floori(float(index) / float(cols))
	for radius in range(1, max_radius + 1):
		var best: int = -1
		var best_distance: int = 2147483647
		for z in range(maxi(0, sz - radius), mini(rows - 1, sz + radius) + 1):
			for x in range(maxi(0, sx - radius), mini(cols - 1, sx + radius) + 1):
				if maxi(absi(x - sx), absi(z - sz)) != radius:
					continue
				var candidate: int = z * cols + x
				if blocked[candidate] != 0:
					continue
				var distance_squared: int = (x - sx) * (x - sx) + (z - sz) * (z - sz)
				if distance_squared < best_distance:
					best = candidate
					best_distance = distance_squared
		if best >= 0:
			return best
	return -1


static func is_walkable_position(grid: Dictionary, point: Vector2) -> bool:
	var index: int = _cell_index(grid, point)
	if index < 0:
		return false
	var blocked: PackedByteArray = grid["blocked"]
	if blocked[index] != 0:
		return false
	var clearance: float = float(grid["clearance"])
	for obstacle in grid["obstacles"]:
		if point.x >= float(obstacle["x"]) - float(obstacle["halfX"]) - clearance \
		and point.x <= float(obstacle["x"]) + float(obstacle["halfX"]) + clearance \
		and point.y >= float(obstacle["z"]) - float(obstacle["halfZ"]) - clearance \
		and point.y <= float(obstacle["z"]) + float(obstacle["halfZ"]) + clearance:
			return false
	return true


static func _octile(a: Vector2, b: Vector2) -> float:
	var dx: float = absf(a.x - b.x)
	var dz: float = absf(a.y - b.y)
	return maxf(dx, dz) + (DIAGONAL_COST - 1.0) * minf(dx, dz)


static func find_navigation_path(grid: Dictionary, start: Vector2, goal: Vector2) -> Array[Vector2]:
	var start_index: int = _nearest_walkable(grid, _cell_index(grid, start))
	var goal_index: int = _nearest_walkable(grid, _cell_index(grid, goal))
	if start_index < 0 or goal_index < 0 or start_index == goal_index:
		return []
	var count: int = int(grid["cols"]) * int(grid["rows"])
	var g_score := PackedFloat64Array()
	g_score.resize(count)
	g_score.fill(1.0e20)
	var parent := PackedInt32Array()
	parent.resize(count)
	parent.fill(-1)
	var goal_point: Vector2 = _cell_point(grid, goal_index)
	g_score[start_index] = 0.0
	var open: Array[Dictionary] = [{
		"index": start_index,
		"g": 0.0,
		"f": _octile(_cell_point(grid, start_index), goal_point)
	}]
	var blocked: PackedByteArray = grid["blocked"]
	var cols: int = int(grid["cols"])
	var rows: int = int(grid["rows"])
	var visited: int = 0
	var found: bool = false

	while not open.is_empty() and visited < count * 4:
		var best_open: int = 0
		for i in range(1, open.size()):
			if float(open[i]["f"]) < float(open[best_open]["f"]) - EPSILON:
				best_open = i
		var current: Dictionary = open.pop_at(best_open)
		var current_index: int = int(current["index"])
		var current_g: float = float(current["g"])
		if current_g > g_score[current_index] + EPSILON:
			continue
		if current_index == goal_index:
			found = true
			break
		visited += 1
		var cx: int = current_index % cols
		var cz: int = floori(float(current_index) / float(cols))
		for direction in DIRECTIONS:
			var nx: int = cx + direction.x
			var nz: int = cz + direction.y
			if nx < 0 or nx >= cols or nz < 0 or nz >= rows:
				continue
			var next_index: int = nz * cols + nx
			if blocked[next_index] != 0:
				continue
			if direction.x != 0 and direction.y != 0:
				if blocked[cz * cols + nx] != 0 or blocked[nz * cols + cx] != 0:
					continue
			var step_cost: float = DIAGONAL_COST if direction.x != 0 and direction.y != 0 else 1.0
			var next_g: float = current_g + step_cost
			if next_g >= g_score[next_index] - EPSILON:
				continue
			g_score[next_index] = next_g
			parent[next_index] = current_index
			var next_point: Vector2 = _cell_point(grid, next_index)
			open.append({
				"index": next_index,
				"g": next_g,
				"f": next_g + _octile(next_point, goal_point)
			})

	if not found:
		return []
	var raw: Array[Vector2] = []
	var at: int = goal_index
	var reconstruction_steps: int = 0
	while at != start_index and at >= 0 and reconstruction_steps <= count:
		raw.append(_cell_point(grid, at))
		at = parent[at]
		reconstruction_steps += 1
	if at != start_index:
		push_warning("A* path reconstruction detected a broken parent chain; returning no path.")
		return []
	raw.reverse()
	if raw.is_empty():
		return []
	var smooth: Array[Vector2] = []
	var anchor: Vector2 = start
	var index: int = 0
	while index < raw.size():
		var chosen: int = index
		for candidate_index in range(raw.size() - 1, index - 1, -1):
			if is_segment_clear_2d(anchor, raw[candidate_index], grid["obstacles"], float(grid["clearance"]) * 0.92):
				chosen = candidate_index
				break
		smooth.append(raw[chosen])
		anchor = raw[chosen]
		index = chosen + 1
	return smooth


static func _role_angle(role: String) -> float:
	match role:
		"flank-left":
			return -1.05
		"support-left":
			return -0.42
		"flank-right":
			return 1.05
		"support-right":
			return 0.42
		"anchor":
			return 0.0
	return 999.0


static func _ring_goal(archetype: String, position: Vector2, target: Vector2, grid: Dictionary, obstacles: Array, strafe_sign: float, squad_role: String) -> Vector2:
	var offset: Vector2 = position - target
	var current_angle: float = atan2(offset.y, offset.x)
	var radius: float = 2.25 if archetype == "scout" else 3.05 if archetype == "heavy" else 12.4
	var role_offset: float = _role_angle(squad_role)
	var role_bias: float
	if role_offset == 999.0:
		role_bias = strafe_sign * 0.95 if archetype == "scout" else strafe_sign * 0.38 if archetype == "gunner" else 0.0
	else:
		role_bias = role_offset + strafe_sign * (0.16 if archetype == "scout" else 0.12 if archetype == "gunner" else 0.06)
	var preferred: float = current_angle + role_bias
	var best: Vector2 = Vector2(target.x + cos(preferred) * radius, target.y + sin(preferred) * radius)
	var best_score: float = 1.0e20
	var samples: int = 24 if archetype == "gunner" else 16
	for i in range(samples):
		var angle: float = preferred + float(i) * TAU / float(samples)
		var candidate := Vector2(
			clampf(target.x + cos(angle) * radius, float(grid["min"]), float(grid["max"])),
			clampf(target.y + sin(angle) * radius, float(grid["min"]), float(grid["max"]))
		)
		if not is_walkable_position(grid, candidate):
			continue
		var visible: bool = has_line_of_sight_2d(candidate, target, obstacles, 0.06)
		var visibility_penalty: float = 80.0 if archetype == "gunner" else 22.0 if archetype == "scout" else 14.0
		var score: float = _distance(position, candidate) + _angle_delta(angle, preferred) * (3.2 if archetype == "scout" else 1.5 if archetype == "heavy" else 1.25) + (0.0 if visible else visibility_penalty)
		if score < best_score:
			best_score = score
			best = candidate
	return best


static func _gunner_peek_goal(position: Vector2, target: Vector2, grid: Dictionary, obstacles: Array, squad_role: String, strafe_sign: float) -> Variant:
	if has_line_of_sight_2d(position, target, obstacles, 0.06):
		return null
	var role_offset: float = _role_angle(squad_role)
	var preferred_angle: float = atan2(position.y - target.y, position.x - target.x) + (strafe_sign * 0.38 if role_offset == 999.0 else role_offset + strafe_sign * 0.12)
	var best: Variant = null
	var best_score: float = 1.0e20
	for obstacle in obstacles:
		if not bool(obstacle.get("cover", false)):
			continue
		var side_x: float = signf(position.x - float(obstacle["x"]))
		var side_z: float = signf(position.y - float(obstacle["z"]))
		if is_zero_approx(side_x):
			side_x = 1.0
		if is_zero_approx(side_z):
			side_z = 1.0
		for margin in [0.8, 1.4, 2.0, 2.8, 3.6, 4.4, 5.2]:
			var candidates: Array[Vector2] = [
				Vector2(float(obstacle["x"]) + side_x * (float(obstacle["halfX"]) + 0.9), float(obstacle["z"]) + float(obstacle["halfZ"]) + margin),
				Vector2(float(obstacle["x"]) + side_x * (float(obstacle["halfX"]) + 0.9), float(obstacle["z"]) - float(obstacle["halfZ"]) - margin),
				Vector2(float(obstacle["x"]) + float(obstacle["halfX"]) + margin, float(obstacle["z"]) + side_z * (float(obstacle["halfZ"]) + 0.9)),
				Vector2(float(obstacle["x"]) - float(obstacle["halfX"]) - margin, float(obstacle["z"]) + side_z * (float(obstacle["halfZ"]) + 0.9))
			]
			for candidate in candidates:
				if not is_walkable_position(grid, candidate) or not has_line_of_sight_2d(candidate, target, obstacles, 0.06):
					continue
				var target_distance: float = _distance(candidate, target)
				if target_distance < 7.0 or target_distance > 16.0:
					continue
				var candidate_angle: float = atan2(candidate.y - target.y, candidate.x - target.x)
				var score: float = _distance(position, candidate) + absf(target_distance - 12.4) * 1.3 + float(margin) * 0.12 + _angle_delta(candidate_angle, preferred_angle) * 1.1
				if score < best_score:
					best_score = score
					best = candidate
	return best


static func choose_tactical_goal(archetype: String, position: Vector2, target: Vector2, grid: Dictionary, obstacles: Array, strafe_sign: float = 1.0, squad_role: String = "") -> Vector2:
	if archetype == "gunner":
		var peek: Variant = _gunner_peek_goal(position, target, grid, obstacles, squad_role, strafe_sign)
		if peek != null:
			return peek
	if archetype == "scout" or archetype == "heavy" or archetype == "gunner":
		return _ring_goal(archetype, position, target, grid, obstacles, strafe_sign, squad_role)
	return target


static func create_tactical_brain(archetype: String, initial_target: Vector2, seed: int = 1) -> Dictionary:
	var value: int = seed & 0xFFFFFFFF
	return {
		"type": archetype,
		"state": "approach",
		"state_time": 0.0,
		"attack_cooldown": float((value >> 1) % 350) / 1000.0,
		"windup_duration": 0.0,
		"repath_timer": 0.0,
		"path": [],
		"path_index": 0,
		"goal": Vector2.ZERO,
		"last_known": initial_target,
		"lost_sight_time": 0.0,
		"strafe_sign": 1.0 if (value & 1) != 0 else -1.0,
		"stuck_time": 0.0,
		"last_position": Vector2.ZERO
	}


static func step_tactical_brain(brain: Dictionary, delta: float, archetype: String, can_attack: bool, has_line_of_sight: bool, attack_rate: float) -> Dictionary:
	var dt: float = maxf(0.0, delta)
	brain["attack_cooldown"] = maxf(0.0, float(brain["attack_cooldown"]) - dt)
	var state: String = str(brain["state"])
	if state == "windup":
		if not has_line_of_sight or not can_attack:
			state = "hold" if has_line_of_sight and archetype == "gunner" else "approach" if has_line_of_sight else "search"
			brain["state"] = state
			brain["state_time"] = 0.0
			return {"attack": false, "telegraph": false, "state": state}
		brain["state_time"] = float(brain["state_time"]) - dt
		if float(brain["state_time"]) <= 0.0:
			state = "recover"
			brain["state"] = state
			brain["state_time"] = 0.58 if archetype == "heavy" else 0.28 if archetype == "scout" else 0.24
			brain["attack_cooldown"] = attack_rate
			return {"attack": true, "telegraph": false, "state": state}
		return {"attack": false, "telegraph": true, "state": state}
	if state == "recover":
		brain["state_time"] = float(brain["state_time"]) - dt
		if float(brain["state_time"]) <= 0.0:
			state = "flank" if archetype == "scout" else "hold" if archetype == "gunner" else "approach"
			brain["state"] = state
		return {"attack": false, "telegraph": false, "state": state}
	if can_attack and has_line_of_sight and float(brain["attack_cooldown"]) <= 0.0:
		state = "windup"
		brain["state"] = state
		brain["windup_duration"] = 0.88 if archetype == "heavy" else 0.38 if archetype == "scout" else 0.52
		brain["state_time"] = brain["windup_duration"]
		return {"attack": false, "telegraph": true, "state": state}
	state = "search" if not has_line_of_sight else "flank" if archetype == "scout" else "hold" if archetype == "gunner" else "approach"
	brain["state"] = state
	return {"attack": false, "telegraph": false, "state": state}


static func update_tactical_path(brain: Dictionary, position: Vector2, target: Vector2, grid: Dictionary, obstacles: Array, delta: float, archetype: String, squad_role: String = "") -> Variant:
	brain["repath_timer"] = maxf(0.0, float(brain["repath_timer"]) - clampf(delta, 0.0, 0.05))
	if float(brain["repath_timer"]) <= 0.0:
		var goal: Vector2 = choose_tactical_goal(archetype, position, target, grid, obstacles, float(brain["strafe_sign"]), squad_role)
		brain["goal"] = goal
		brain["path"] = find_navigation_path(grid, position, goal)
		brain["path_index"] = 0
		brain["repath_timer"] = 0.58 if archetype == "scout" else 0.82 if archetype == "gunner" else 1.05
	var path: Array = brain["path"]
	var path_index: int = int(brain["path_index"])
	while path_index < path.size() and _distance(position, path[path_index]) < 0.58:
		path_index += 1
	brain["path_index"] = path_index
	return path[path_index] if path_index < path.size() else null
