class_name ShopOffer
extends Resource


enum ItemKind {
	ROD,
	LINE,
	BAIT
}

@export var id: StringName
@export var item_kind: ItemKind
@export var definition_id: StringName

@export_group("Продажа")
# Цена одной упаковки в сотых долях серебра.
@export_range(0, 100_000_000, 1, "or_greater") var price: int = 0
# Сколько предметов игрок получает из одной упаковки.
@export_range(1, 10_000, 1, "or_greater") var units_per_pack: int = 1
# Требуемый уровень
@export_range(1, 1000, 1, "or_greater") var required_level: int = 1


func get_total_price(pack_count: int) -> int:
	if pack_count <= 0:
		return 0
	return price * pack_count


func get_total_units(pack_count: int) -> int:
	if pack_count <= 0:
		return 0
	return units_per_pack * pack_count


func is_valid() -> bool:
	return (not id.is_empty() and not definition_id.is_empty() and price >= 0 and units_per_pack > 0 and required_level > 0)
