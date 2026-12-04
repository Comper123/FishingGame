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
	if (offer == null or not offer.is_valid() or pack_count <= 0 or wallet == null or inventory == null):
		return Result.INVALID_OFFER
	if PlayerProgress.level < offer.required_level:
		return Result.LEVEL_TOO_LOW
	var total_price := offer.get_total_price(pack_count)
	var total_units := offer.get_total_units(pack_count)
	
	if not wallet.can_afford(total_price):
		return Result.NOT_ENOUGH_MONEY
	if not _definition_exists(offer):
		return Result.INVALID_OFFER
	var created_instances: Array[EquipmentInstance] = []
	
