class_name CatchResolver
extends RefCounted


var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func build_table(fishery: FisheryProfile, bait: BaitData) -> Array[Dictionary]:
	var table: Array[Dictionary] = []
	if fishery == null:
		return table
	for rule in fishery.fish_rules:
		if rule == null or rule.fish == null:
			continue
		var final_weight := rule.base_weight
		final_weight *= rule.get_bait_multiplier(bait)
		if final_weight > 0.0:
			table.append({
				"fish": rule.fish,
				"weight": final_weight
			})
	return table


func roll_fish(fishery: FisheryProfile, bait: BaitData) -> FishData:
	var table := build_table(fishery, bait)
	if table.is_empty():
		return null
	var total_weight := 0.0
	for entry in table:
		total_weight += float(entry["weight"])

	var roll := rng.randf_range(0.0, total_weight)
	var accumulated_weight := 0.0

	for entry in table:
		accumulated_weight += float(entry["weight"])
		if roll <= accumulated_weight:
			return entry["fish"] as FishData
	return table.back()["fish"] as FishData
