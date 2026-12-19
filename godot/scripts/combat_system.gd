extends RefCounted
class_name ArenaZeroCombatSystem

const EPSILON: float = 0.00000001
const UINT32_MASK: int = 0xFFFFFFFF


static func normalize_vector(value: Vector3) -> Vector3:
	if value.length_squared() <= EPSILON:
		return Vector3(0.0, 0.0, -1.0)
	return value.normalized()


static func _next_seeded_random(state: Array[int]) -> float:
	state[0] = (state[0] + 0x6D2B79F5) & UINT32_MASK
	var value: int = state[0]
	value = int((value ^ (value >> 15)) * (value | 1)) & UINT32_MASK
	var mixed: int = int((value ^ (value >> 7)) * (value | 61)) & UINT32_MASK
	value = (value ^ ((value + mixed) & UINT32_MASK)) & UINT32_MASK
	var result: int = (value ^ (value >> 14)) & UINT32_MASK
	return float(result) / 4294967296.0


static func generate_pellet_directions(base_direction: Vector3, pellet_count: int, spread_radians: float, seed: int = 1) -> Array[Vector3]:
	var base: Vector3 = normalize_vector(base_direction)
	var count: int = clampi(pellet_count, 1, 128)
	var spread: float = clampf(spread_radians, 0.0, PI * 0.49)
	var up_reference: Vector3 = Vector3.UP if absf(base.y) < 0.92 else Vector3.RIGHT
	var right: Vector3 = normalize_vector(base.cross(up_reference))
	var up: Vector3 = normalize_vector(right.cross(base))
	var random_state: Array[int] = [seed & UINT32_MASK]
	var cosine_limit: float = cos(spread)
	var directions: Array[Vector3] = []

	for _index in range(count):
		var cosine_theta: float = 1.0 - _next_seeded_random(random_state) * (1.0 - cosine_limit)
		var sine_theta: float = sqrt(maxf(0.0, 1.0 - cosine_theta * cosine_theta))
		var phi: float = _next_seeded_random(random_state) * TAU
		var tangent: Vector3 = right * cos(phi) + up * sin(phi)
		directions.append(normalize_vector(base * cosine_theta + tangent * sine_theta))

	return directions


static func ray_sphere(origin: Vector3, direction_value: Vector3, center: Vector3, radius: float, max_distance: float = INF) -> Dictionary:
	var direction: Vector3 = normalize_vector(direction_value)
	var safe_radius: float = maxf(0.0, radius)
	if safe_radius <= 0.0:
		return {}

	var offset: Vector3 = origin - center
	var b: float = offset.dot(direction)
	var c: float = offset.length_squared() - safe_radius * safe_radius
	var discriminant: float = b * b - c
	if discriminant < 0.0:
		return {}

	var root: float = sqrt(discriminant)
	var distance: float = -b - root
	if distance < 0.0:
		distance = -b + root
	if distance < 0.0 or distance > max_distance:
		return {}

	var point: Vector3 = origin + direction * distance
	return {
		"distance": distance,
		"point": point,
		"normal": normalize_vector(point - center)
	}


static func ray_aabb(origin: Vector3, direction_value: Vector3, obstacle: Dictionary, max_distance: float = INF) -> Dictionary:
	var direction: Vector3 = normalize_vector(direction_value)
	var center_x: float = float(obstacle.get("x", 0.0))
	var center_y: float = float(obstacle.get("centerY", 0.0))
	var center_z: float = float(obstacle.get("z", 0.0))
	var half_x: float = maxf(0.0, float(obstacle.get("halfX", 0.0)))
	var half_y: float = maxf(0.0, float(obstacle.get("halfY", 0.0)))
	var half_z: float = maxf(0.0, float(obstacle.get("halfZ", 0.0)))
	var minimum: Vector3 = Vector3(center_x - half_x, center_y - half_y, center_z - half_z)
	var maximum: Vector3 = Vector3(center_x + half_x, center_y + half_y, center_z + half_z)

	var near_distance: float = -INF
	var far_distance: float = INF
	var near_normal: Vector3 = Vector3.ZERO
	var far_normal: Vector3 = Vector3.ZERO

	for axis in range(3):
		var origin_component: float = origin[axis]
		var direction_component: float = direction[axis]
		var minimum_component: float = minimum[axis]
		var maximum_component: float = maximum[axis]

		if absf(direction_component) < EPSILON:
			if origin_component < minimum_component or origin_component > maximum_component:
				return {}
			continue

		var first: float = (minimum_component - origin_component) / direction_component
		var second: float = (maximum_component - origin_component) / direction_component
		var first_sign: float = -1.0
		var second_sign: float = 1.0
		if first > second:
			var temporary: float = first
			first = second
			second = temporary
			first_sign = 1.0
			second_sign = -1.0

		if first > near_distance:
			near_distance = first
			near_normal = Vector3.ZERO
			near_normal[axis] = first_sign
		if second < far_distance:
			far_distance = second
			far_normal = Vector3.ZERO
			far_normal[axis] = second_sign
		if near_distance > far_distance:
			return {}

	if far_distance < 0.0:
		return {}

	var started_inside: bool = near_distance < 0.0
	var distance: float = far_distance if started_inside else near_distance
	var normal: Vector3 = far_normal if started_inside else near_normal
	if distance < 0.0 or distance > max_distance:
		return {}

	return {
		"distance": distance,
		"point": origin + direction * distance,
		"normal": normal,
		"startedInside": started_inside
	}


static func resolve_hitscan(origin: Vector3, direction_value: Vector3, max_distance: float = 80.0, obstacles: Array = [], targets: Array = []) -> Dictionary:
	var direction: Vector3 = normalize_vector(direction_value)
	var limit: float = maxf(0.0, max_distance)
	var nearest: Dictionary = {}

	for index in range(obstacles.size()):
		var obstacle: Dictionary = obstacles[index]
		var hit: Dictionary = ray_aabb(origin, direction, obstacle, limit)
		if hit.is_empty():
			continue

		var hit_distance: float = float(hit["distance"])
		var is_closer: bool = nearest.is_empty() or hit_distance < float(nearest["distance"]) - 0.0000001
		var wins_tie: bool = not nearest.is_empty() and absf(hit_distance - float(nearest["distance"])) <= 0.0000001 and str(nearest["kind"]) != "obstacle"
		if is_closer or wins_tie:
			nearest = {
				"kind": "obstacle",
				"distance": hit_distance,
				"point": hit["point"],
				"normal": hit["normal"],
				"material": str(obstacle.get("material", "concrete")),
				"obstacleId": obstacle.get("id", index),
				"obstacle": obstacle.get("node"),
				"cover": bool(obstacle.get("cover", false))
			}

	for target_data in targets:
		var zones: Array = target_data.get("zones", [])
		for zone_data in zones:
			var hit: Dictionary = ray_sphere(
				origin,
				direction,
				zone_data["center"],
				float(zone_data["radius"]),
				limit
			)
			if hit.is_empty():
				continue

			var hit_distance: float = float(hit["distance"])
			if not nearest.is_empty() and hit_distance >= float(nearest["distance"]) - 0.0000001:
				continue

			nearest = {
				"kind": "enemy",
				"distance": hit_distance,
				"point": hit["point"],
				"normal": hit["normal"],
				"target": target_data.get("target"),
				"targetId": target_data.get("id", ""),
				"zone": str(zone_data.get("zone", "torso")),
				"damageMultiplier": maxf(0.0, float(zone_data.get("damageMultiplier", 1.0)))
			}

	if not nearest.is_empty():
		return nearest

	return {
		"kind": "miss",
		"distance": limit,
		"point": origin + direction * limit,
		"normal": Vector3.ZERO
	}
