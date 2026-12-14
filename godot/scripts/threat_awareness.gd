extends RefCounted
class_name ArenaZeroThreatAwareness

const SECTORS: Array[String] = [
	"FRONT", "FRONT-RIGHT", "RIGHT", "REAR-RIGHT",
	"REAR", "REAR-LEFT", "LEFT", "FRONT-LEFT"
]


static func _normalize_angle(angle: float) -> float:
	return fposmod(angle + PI, TAU) - PI


static func get_threat_direction(player: Vector2, yaw: float, source: Vector2) -> Dictionary:
	var offset: Vector2 = source - player
	var distance: float = offset.length()
	if distance < 0.000001:
		return {}
	var angle: float = _normalize_angle(atan2(offset.x, -offset.y) + yaw)
	var sector_index: int = posmod(roundi(angle / (PI / 4.0)) + 8, 8)
	return {
		"angle": angle,
		"angle_degrees": rad_to_deg(angle),
		"sector": SECTORS[sector_index],
		"sector_index": sector_index,
		"distance": distance
	}


static func select_primary_threat(player: Vector2, yaw: float, threats: Array, max_distance: float = 22.0) -> Dictionary:
	if max_distance <= 0.0:
		return {}
	var selected: Dictionary = {}
	var best_score: float = -1.0
	for threat_value in threats:
		var threat: Dictionary = threat_value
		var position: Vector2 = threat.get("position", Vector2.ZERO)
		var direction: Dictionary = get_threat_direction(player, yaw, position)
		if direction.is_empty() or float(direction["distance"]) > max_distance:
			continue
		var severity: float = float(threat.get("severity", 1.0))
		if severity <= 0.0:
			continue
		var eta: float = float(threat.get("time_to_impact", -1.0))
		var urgency: float = 1.0 / (0.45 + maxf(0.0, eta)) if eta >= 0.0 else 1.0
		var score: float = severity * urgency / (float(direction["distance"]) + 2.0)
		if score <= best_score:
			continue
		best_score = score
		selected = direction.duplicate()
		selected["kind"] = str(threat.get("kind", "THREAT")).to_upper()
		selected["score"] = score
		selected["time_to_impact"] = maxf(0.0, eta) if eta >= 0.0 else -1.0
	return selected
