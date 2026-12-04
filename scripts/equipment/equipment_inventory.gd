class_name EquipmentInventory
extends Node


signal inventory_changed


var items: Array[EquipmentInstance] = []


func _ready() -> void:
	var inventory_data: Dictionary = (SaveManager.current_data.get("inventory", {}))
	load_from_save(inventory_data)


func load_from_save(data: Dictionary) -> void:
	items.clear()
	var saved_items: Array = data.get("items", [])
	for saved_item in saved_items:
		if not saved_item is Dictionary: continue
		var instance := EquipmentInstance.from_save_data(saved_item)
		if instance == null: continue
		var item_data := EquipmentCatalog.get_item(instance.definition_id)
		if item_data == null: continue
		if has_instance(instance.instance_id): continue
		if item_data.can_stack():
			instance.quantity = clampi(instance.quantity, 1, item_data.max_stack_size)
			instance.durability = 0.0
		else:
			instance.quantity = 1
			if item_data.uses_durability:
				instance.durability = clampf(instance.durability, 0.0, item_data.max_durability)
			else:
				instance.durability = 0.0
		items.append(instance)
	inventory_changed.emit()


func can_add_item(item_data: EquipmentData, amount: int = 1) -> bool:
	if item_data == null or amount <= 0:
		return false
	return EquipmentCatalog.has_item(item_data.id)
	

func add_item(item_data: EquipmentData, amount: int = 1) -> bool:
	if not can_add_item(item_data, amount):
		return false
	if item_data.can_stack():
		_add_stackable(item_data, amount)
	else:
		for index in range(amount):
			var instance := EquipmentInstance.create_from_data(item_data)
			if instance == null: return false
			items.append(instance)
		
	inventory_changed.emit()
	return true
	

func _add_stackable(item_data: EquipmentData, amount: int) -> void:
	var remaining := amount
	#  Сначала заполняем существующие стопки
	for instance in items:
		if remaining <= 0: break
		if instance.definition_id != item_data.id: continue
		remaining = instance.add_quantity(remaining, item_data.max_stack_size)
	# Затем создаем новые стаки
	while remaining > 0:
		var stack_amount := mini(remaining, item_data.max_stack_size)
		var instance := EquipmentInstance.create_from_data(item_data, stack_amount)
		if instance == null: return
		items.append(instance)
		remaining -= stack_amount
			
			
func to_save_data() -> Dictionary:
	var saved_items: Array[Dictionary] = []
	for instance in items:
		saved_items.append(instance.to_save_data())
	return {"items": saved_items}


# Запись состояния в SaveManager
func update_save_data() -> void:
	SaveManager.current_data["inventory"] = to_save_data()


func get_instance(instance_id: String) -> EquipmentInstance:
	for instance in items:
		if instance.instance_id == instance_id:
			return instance
	return null
	

func has_instance(instance_id: String) -> bool:
	return get_instance(instance_id) != null


func remove_item(instance_id: String, amount: int = 1) -> bool:
	var instance := get_instance(instance_id)
	if instance == null: return false
	if not instance.remove_quantity(amount): return false
	if instance.is_empty():
		items.erase(instance)
	inventory_changed.emit()
	return true


func get_items_by_category(category: EquipmentData.Category) -> Array[EquipmentInstance]:
	var result: Array[EquipmentInstance] = []
	for instance in items:
		var item_data := EquipmentCatalog.get_item(instance.definition_id)
		if item_data != null and item_data.category == category:
			result.append(instance)
	return result


func get_total_quantity(definition_id: StringName) -> int:
	var total := 0
	for instance in items:
		if instance.definition_id == definition_id:
			total += instance.quantity
	return total
