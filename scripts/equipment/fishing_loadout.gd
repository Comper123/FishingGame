class_name FishingLoadout
extends Node


signal equipment_changed
signal hands_state_changed(is_in_hands: bool)

# Комплектующие
var inventory: EquipmentInventory
var equipped: Dictionary = {}

var is_in_hands: bool = false


func setup(new_inventory: EquipmentInventory) -> void:
	inventory = new_inventory
	var saved_loadout: Dictionary = (SaveManager.current_data.get("loadout", {}))
	load_from_save(saved_loadout)
	

# Загрузка выбранных предметов
func load_from_save(data: Dictionary) -> void:
	equipped.clear()
	is_in_hands = false
	if inventory == null: return
	var saved_equipped: Dictionary = data.get("equipped", {})
	for saved_category in saved_equipped:
		var instance_id := str(saved_equipped[saved_category])
		var instance := inventory.get_instance(instance_id)
		if instance == null: continue
		var item_data := EquipmentCatalog.get_item(instance.definition_id)
		if item_data == null: continue
		var category := int(saved_category)
		if item_data.category != category: continue
		if (item_data.uses_durability and instance.is_broken()): continue
		equipped[category] = instance_id
	equipment_changed.emit()
	hands_state_changed.emit(false)
	

# Универсальная установка предмета
func equip_instance(instance_id: String) -> bool:
	if inventory == null: return false
	var instance := inventory.get_instance(instance_id)
	if instance == null: return false
	var item_data := EquipmentCatalog.get_item(instance.definition_id)
	if item_data == null: return false
	if (item_data.uses_durability and instance.is_broken()): return false
	equipped[item_data.category] = instance_id
	# При смене основных частей оснастку убираем из рук.
	if item_data.category in [EquipmentData.Category.ROD, EquipmentData.Category.LINE]:
		put_away()
	equipment_changed.emit()
	return true
	

# Снятие предмета
func unequip_category(category: EquipmentData.Category) -> void:
	if not equipped.has(category): return
	equipped.erase(category)
	if category in [EquipmentData.Category.ROD, EquipmentData.Category.LINE]:
		put_away()
	equipment_changed.emit()
	

# Получение экземпляра и его описания
func get_equipped_instance(category: EquipmentData.Category) -> EquipmentInstance:
	if inventory == null: return null
	var instance_id := str(equipped.get(category, ""))
	if instance_id.is_empty(): return null
	return inventory.get_instance(instance_id)
	

func get_equipped_data(category: EquipmentData.Category) -> EquipmentData:
	var instance := get_equipped_instance(category)
	if instance == null: return null
	return EquipmentCatalog.get_item(instance.definition_id)
	

func has_equipped(category: EquipmentData.Category) -> bool:
	return get_equipped_instance(category) != null
	

# Удочка в руках
func can_take_in_hands() -> bool:
	return (has_equipped(EquipmentData.Category.ROD) and has_equipped(EquipmentData.Category.LINE))


func take_in_hands() -> bool:
	if not can_take_in_hands(): return false
	if is_in_hands: return true
	is_in_hands = true
	hands_state_changed.emit(true)
	return true


func put_away() -> void:
	if not is_in_hands: return
	is_in_hands = false
	hands_state_changed.emit(false)


# Сохранение оснастки
func to_save_data() -> Dictionary:
	var saved_equipped: Dictionary = {}
	for category in equipped:
		saved_equipped[str(category)] = str(equipped[category])
	return {"equipped": saved_equipped}


func update_save_data() -> void:
	SaveManager.current_data["loadout"] = to_save_data()
