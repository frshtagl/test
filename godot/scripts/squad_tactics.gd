extends RefCounted
class_name ArenaZeroSquadTactics


static func create_squad_assignment(archetype: String, sequence: int, wave: int = 1, group_size: int = 4) -> Dictionary:
	if not ["scout", "gunner", "heavy"].has(archetype):
		push_error("Unknown squad member type: " + archetype)
		return {}
	if sequence < 1 or wave < 1 or group_size < 2 or group_size > 8:
		push_error("Squad sequence, wave and group size are invalid.")
		return {}
	var slot: int = (sequence - 1) % group_size
	var squad_index: int = floori(float(sequence - 1) / float(group_size))
	var role: String = "anchor" if archetype == "heavy" else (
		"support-right" if slot % 2 == 1 else "support-left"
	) if archetype == "gunner" else (
		"flank-right" if slot % 2 == 1 else "flank-left"
	)
	var strafe_sign: float = -1.0 if role.ends_with("left") else 1.0 if role.ends_with("right") else (-1.0 if slot % 2 == 1 else 1.0)
	return {
		"squad_id": "wave-%d-squad-%d" % [wave, squad_index + 1],
		"squad_index": squad_index,
		"slot": slot,
		"role": role,
		"strafe_sign": strafe_sign
	}


static func calculate_squad_separation(position: Vector3, allies: Array, squad_id: String, self_node: Node = null, minimum_distance: float = 2.35) -> Vector2:
	if squad_id.is_empty() or minimum_distance <= 0.0:
		return Vector2.ZERO
	var result := Vector2.ZERO
	for ally in allies:
		if ally == self_node or not is_instance_valid(ally):
			continue
		if not ally.has_method("get_squad_id") or str(ally.call("get_squad_id")) != squad_id:
			continue
		var ally_position: Vector3 = ally.global_position
		var offset := Vector2(position.x - ally_position.x, position.z - ally_position.z)
		var distance: float = offset.length()
		if distance >= minimum_distance:
			continue
		if distance < 0.000001:
			var self_slot: int = int(self_node.call("get_squad_slot")) if self_node != null and self_node.has_method("get_squad_slot") else 0
			var ally_slot: int = int(ally.call("get_squad_slot")) if ally.has_method("get_squad_slot") else 1
			var angle: float = float((self_slot - ally_slot + 8) % 8) * PI / 4.0
			offset = Vector2(cos(angle), sin(angle))
			distance = 1.0
		var weight: float = (minimum_distance - distance) / minimum_distance
		result += offset / distance * weight
	if result.length() > 1.0:
		result = result.normalized()
	return result


static func relay_squad_contact(source: Node, members: Array, target: Vector2) -> int:
	if source == null or not is_instance_valid(source) or not source.has_method("get_squad_id"):
		return 0
	var squad_id: String = str(source.call("get_squad_id"))
	if squad_id.is_empty():
		return 0
	var updated: int = 0
	for member in members:
		if member == source or not is_instance_valid(member):
			continue
		if not member.has_method("get_squad_id") or str(member.call("get_squad_id")) != squad_id:
			continue
		if not member.has_method("receive_squad_contact"):
			continue
		if bool(member.call("receive_squad_contact", target)):
			updated += 1
	return updated
