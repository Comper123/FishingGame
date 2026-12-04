class_name ShopCatalogData
extends Resource


@export var id: StringName
@export var offers: Array[ShopOffer] = []


func get_offer(offer_id: StringName) -> ShopOffer:
	for offer in offers:
		if offer != null and offer.id == offer_id:
			return offer
	return null


func get_available_offers(player_level: int) -> Array[ShopOffer]:
	var result: Array[ShopOffer] = []
	for offer in offers:
		if offer == null: continue
		if not offer.is_valid(): continue
		if player_level < offer.required_level: continue
		if not is_definition_available(offer): continue
		result.append(offer)
	return result


func is_definition_available(offer: ShopOffer) -> bool:
	if offer == null: return false
	return EquipmentCatalog.has_item(offer.definition_id)
