class_name EquipmentInstance
extends RefCounted


var instance_id: String = ""
var definition_id: StringName = &""
var durability: float = 0.0
var quantity: int = 1


func _init(
	new_instance_id: String = "", 
	new_definition_id: StringName = &"", 
	new_durability: float = 0.0,
	new_quantity: int = 1
) -> void:
	instance_id = new_instance_id
	definition_id = new_definition_id
	durability = maxf(new_durability, 0.0)
	quantity = maxi(new_quantity, 0)

func is_valid() -> bool:
	return (not instance_id.is_empty() and not definition_id.is_empty() and quantity > 0)


func take_damage(amount: float) -> void:
	durability = maxf(durability - maxf(amount, 0.0), 0.0)


func repair(amount: float, maximum: float) -> void:
	durability = minf(durability + maxf(amount, 0.0), maximum)


func is_broken() -> bool:
	return durability <= 0.0


func to_save_data() -> Dictionary:
	return {
		"instance_id": instance_id,
		"definition_id": String(definition_id),
		"durability": durability,
		"quantity": quantity
	}


static func from_save_data(data: Dictionary) -> EquipmentInstance:
	var loaded_instance := EquipmentInstance.new(
		str(data.get("instance_id", "")),
		StringName(data.get("definition_id", "")),
		maxf(float(data.get("durability", 0.0)), 0.0),
		maxi(int(data.get("quantity", 1)), 0)
	)
	if not loaded_instance.is_valid():
		return null
	return loaded_instance


static func create_new(
	new_definition_id: StringName, 
	maximum_durability: float, 
	id_prefix: String = "item",
	new_quantity: int = 1
) -> EquipmentInstance:
	var crypto := Crypto.new()
	var random_bytes := crypto.generate_random_bytes(16)
	var unique_part := random_bytes.hex_encode()
	return EquipmentInstance.new("%s_%s" % [id_prefix, unique_part], new_definition_id, maximum_durability, new_quantity)


static func create_from_data(item_data: EquipmentData, amount: int = 1) -> EquipmentInstance:
	if item_data == null or amount <= 0:
		return null
	var prefix := "stack" if item_data.can_stack() else "item"
	return create_new(item_data.id, item_data.get_initial_durability(), prefix, amount)


func add_quantity(amount: int, maximum: int) -> int:
	if amount <= 0: return 0
	var free_space := maxi(maximum - quantity, 0)
	var added := mini(amount, free_space)
	quantity += added
	# Возвращаем кол-во которое не поместилось
	return amount - added
	

func remove_quantity(amount: int) -> bool:
	if amount <= 0 or quantity < amount:
		return false
	quantity -= amount
	return true


func is_empty() -> bool:
	return quantity <= 0
