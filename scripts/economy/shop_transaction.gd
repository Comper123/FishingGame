class_name ShopTransaction
extends RefCounted


enum Result {
	SUCCESS,
	INVALID_OFFER,
	LEVEL_TOO_LOW,
	NOT_ENOUGH_MONEY,
	INVENTORY_ERROR,
	SAVE_ERROR
}


static func try_purchase(
	offer: ShopOffer,
	pack_count: int,
	wallet: PlayerWallet,
	inventory: EquipmentInventory
) -> Result:
	if (offer == null or not offer.is_valid() or pack_count <= 0 or wallet == null or inventory == null): return Result.INVALID_OFFER
	if PlayerProgress.level < offer.required_level: 
		return Result.LEVEL_TOO_LOW
	var item_data := EquipmentCatalog.get_item(offer.definition_id)
	if item_data == null: 
		return Result.INVALID_OFFER
	var total_price := offer.get_total_price(pack_count)
	var total_amount := offer.get_total_units(pack_count)
	
	if not wallet.can_afford(total_price):
		return Result.NOT_ENOUGH_MONEY
	if not inventory.can_add_item(item_data, total_amount):
		return Result.INVENTORY_ERROR
	# Снимок для отката операции.
	var previous_save := (SaveManager.current_data.duplicate(true))
	var previous_balance := wallet.balance
	if not wallet.try_spend(total_price):
		return Result.NOT_ENOUGH_MONEY
	if not inventory.add_item(item_data, total_amount):
		wallet.set_balance(previous_balance)
		return Result.INVENTORY_ERROR
	wallet.update_save_data()
	inventory.update_save_data()
	if not SaveManager.save_current():
		_rollback(previous_save, previous_balance, wallet, inventory)
		return Result.SAVE_ERROR
	return Result.SUCCESS


# Откат неудачной операции
static func _rollback(
	previous_save: Dictionary, 
	previous_balance: int,
	wallet: PlayerWallet,
	inventory: EquipmentInventory
) -> void:
	SaveManager.current_data = previous_save
	wallet.set_balance(previous_balance)
	var previous_inventory: Dictionary = (previous_save.get("inventory", {"items": []}))
	inventory.load_from_save(previous_inventory)
	

# Текст результата
static func get_result_message(result: Result) -> String:
	match result:
		Result.SUCCESS: return "Покупка выполнена"
		Result.INVALID_OFFER: return "Товар недоступен"
		Result.LEVEL_TOO_LOW: return "Недостаточный уровень"
		Result.NOT_ENOUGH_MONEY: return "Недостаточно серебра"
		Result.INVENTORY_ERROR: return "Не удалось добавить предмет"
		Result.SAVE_ERROR: return "Не удалось сохранить покупку"
	return "Неизвестная ошибка"
