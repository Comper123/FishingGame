class_name EquipmentInventory
extends Node


signal inventory_changed


var rods: Array[EquipmentInstance] = []
var lines: Array[EquipmentInstance] = []
var baits: Dictionary = {}


func _ready() -> void:
	var inventory_data: Dictionary = (SaveManager.current_data.get("inventory", {}))
	load_from_save(inventory_data)


func load_from_save(data: Dictionary) -> void:
	rods.clear()
	lines.clear()
	baits.clear()

	var saved_rods: Array = data.get("rods", [])
	var saved_lines: Array = data.get("lines", [])
	var saved_baits: Dictionary = data.get("baits", {})

	for item_data in saved_rods:
		if not item_data is Dictionary: continue
		var instance := EquipmentInstance.from_save_data(item_data)
		if instance == null: continue
		var definition := EquipmentCatalog.get_rod(instance.definition_id)
		if definition == null: continue
		instance.durability = clampf(instance.durability, 0.0, definition.max_durability)
		rods.append(instance)

	for item_data in saved_lines:
		if not item_data is Dictionary: continue
		var instance := EquipmentInstance.from_save_data(item_data)
		if instance == null: continue
		var definition := EquipmentCatalog.get_line(instance.definition_id)
		if definition == null: continue
		instance.durability = clampf(instance.durability, 0.0, definition.max_durability)
		lines.append(instance)

	for saved_id in saved_baits:
		var bait_id := StringName(saved_id)
		var amount := int(saved_baits[saved_id])
		if (EquipmentCatalog.has_bait(bait_id) and amount > 0):
			baits[bait_id] = amount
	inventory_changed.emit()


func to_save_data() -> Dictionary:
	var saved_rods: Array[Dictionary] = []
	var saved_lines: Array[Dictionary] = []
	var saved_baits: Dictionary = {}

	for instance in rods:
		saved_rods.append(instance.to_save_data())

	for instance in lines:
		saved_lines.append(instance.to_save_data())

	for bait_id in baits:
		saved_baits[String(bait_id)] = int(baits[bait_id])

	return {
		"rods": saved_rods,
		"lines": saved_lines,
		"baits": saved_baits
	}


# Запись состояния в SaveManager
func update_save_data() -> void:
	SaveManager.current_data["inventory"] = to_save_data()


func add_rod(instance: EquipmentInstance) -> bool:
	if instance == null: return false
	if EquipmentCatalog.get_rod(instance.definition_id) == null: return false
	if has_instance(instance.instance_id): return false

	rods.append(instance)
	inventory_changed.emit()
	return true


func add_line(instance: EquipmentInstance) -> bool:
	if instance == null: return false
	if EquipmentCatalog.get_line(instance.definition_id) == null: return false
	if has_instance(instance.instance_id): return false

	lines.append(instance)
	inventory_changed.emit()
	return true


func add_bait(bait_id: StringName, amount: int) -> bool:
	if not EquipmentCatalog.has_bait(bait_id): return false
	if amount <= 0: return false

	baits[bait_id] = int(baits.get(bait_id, 0)) + amount
	inventory_changed.emit()
	return true


# Проверка уникальности
func has_instance(instance_id: String) -> bool:
	for instance in rods:
		if instance.instance_id == instance_id:
			return true

	for instance in lines:
		if instance.instance_id == instance_id:
			return true

	return false
