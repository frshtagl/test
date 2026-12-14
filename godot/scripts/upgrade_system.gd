extends RefCounted
class_name ArenaZeroUpgradeSystem

const CATALOG: Array[Dictionary] = [
	{
		"id": "overcharge",
		"title": "OVERCHARGE CELLS",
		"description": "+15% damage for every weapon.",
		"max_stacks": 4
	},
	{
		"id": "rapid_fire",
		"title": "TRIGGER LINK",
		"description": "+12% weapon fire rate.",
		"max_stacks": 4
	},
	{
		"id": "fast_reload",
		"title": "QUICK-CHANGE MAG",
		"description": "+18% reload speed.",
		"max_stacks": 4
	},
	{
		"id": "reinforced_armor",
		"title": "REINFORCED ARMOUR",
		"description": "+20 maximum health and restore 20 health.",
		"max_stacks": 5
	},
	{
		"id": "extended_mag",
		"title": "EXTENDED MAGAZINES",
		"description": "+15% magazine capacity for all weapons.",
		"max_stacks": 4
	},
	{
		"id": "combat_stims",
		"title": "COMBAT STIMULANTS",
		"description": "+8% movement speed.",
		"max_stacks": 4
	}
]


static func get_upgrade(upgrade_id: String) -> Dictionary:
	for upgrade in CATALOG:
		if str(upgrade["id"]) == upgrade_id:
			return upgrade.duplicate(true)
	return {}


static func generate_choices(wave: int, seed: int, owned: Dictionary, choice_count: int = 3) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	for upgrade in CATALOG:
		var upgrade_id: String = str(upgrade["id"])
		if int(owned.get(upgrade_id, 0)) < int(upgrade["max_stacks"]):
			candidates.append(upgrade.duplicate(true))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed) ^ (wave * 0x45D9F3B)
	var result: Array[Dictionary] = []
	var count: int = mini(maxi(0, choice_count), candidates.size())
	for _index in range(count):
		var selected_index: int = rng.randi_range(0, candidates.size() - 1)
		result.append(candidates.pop_at(selected_index))
	return result
