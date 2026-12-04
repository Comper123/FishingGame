class_name EquipmentCatalog
extends RefCounted


const ITEMS: Dictionary = {
	# RODS
	&"starter_float_rod": preload("res://data/equipment/rods/starter_float_rod.tres"),
	# LINES
	&"starter_mono_line": preload("res://data/equipment/lines/starter_mono_line.tres"),
	# BAITS
	&"worm": preload("res://data/baits/worm.tres"),
	# HOOKS
	#&"starter_hook": preload("res://data/equipment/hooks/starter_hook.tres")
}


static func get_item(item_id: StringName) -> EquipmentData:
	return ITEMS.get(item_id) as EquipmentData


static func has_item(item_id: StringName) -> bool:
	return ITEMS.has(item_id)
	
	
static func get_items_by_category(category: EquipmentData.Category) -> Array[EquipmentData]:
	var result: Array[EquipmentData] = []
	for value in ITEMS.values():
		var item := value as EquipmentData
		if item != null and item.category == category:
			result.append(item)
	return result
	

static func get_rod(
	item_id: StringName
) -> RodData:
	return get_item(item_id) as RodData


static func get_line(
	item_id: StringName
) -> LineData:
	return get_item(item_id) as LineData


static func get_bait(
	item_id: StringName
) -> BaitData:
	return get_item(item_id) as BaitData


static func has_rod(item_id: StringName) -> bool:
	return get_rod(item_id) != null


static func has_line(item_id: StringName) -> bool:
	return get_line(item_id) != null


static func has_bait(item_id: StringName) -> bool:
	return get_bait(item_id) != null
