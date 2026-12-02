class_name EquipmentCatalog
extends RefCounted


const RODS: Dictionary = {
	&"starter_float_rod": preload("res://data/equipment/rods/starter_float_rod.tres")
}

const LINES: Dictionary = {
	&"starter_mono_line": preload("res://data/equipment/lines/starter_mono_line.tres")
}

const BAITS: Dictionary = {
	&"worm": preload("res://data/baits/worm.tres")
}


static func get_rod(item_id: StringName) -> RodData:
	return RODS.get(item_id) as RodData


static func get_line(item_id: StringName) -> LineData:
	return LINES.get(item_id) as LineData


static func get_bait(item_id: StringName) -> BaitData:
	return BAITS.get(item_id) as BaitData


static func has_rod(item_id: StringName) -> bool:
	return RODS.has(item_id)


static func has_line(item_id: StringName) -> bool:
	return LINES.has(item_id)


static func has_bait(item_id: StringName) -> bool:
	return BAITS.has(item_id)
