class_name ShopOffer
extends Resource


@export var id: StringName
@export var definition_id: StringName

@export_group("Продажа")
# Цена одной упаковки в сотых долях серебра.
@export_range(0, 100_000_000, 1, "or_greater") var price: int = 0
# Сколько предметов игрок получает из одной упаковки.
@export_range(1, 10_000, 1, "or_greater") var units_per_pack: int = 1
# Требуемый уровень
@export_range(1, 1000, 1, "or_greater") var required_level: int = 1

@export_group("Количество")
# Сколько упаковок можно выбрать одной покупкой
@export var pack_options: Array[int] = [1]
@export var bulk_discounts: Array[BulkDiscountTier] = []


# базовая цена без скидки
func get_base_price(pack_count: int) -> int:
	if pack_count <= 0:
		return 0
	return price * pack_count
	

# поиск подходящей скидки
func get_discount_percent(pack_count: int) -> int:
	var selected_minimum := 0
	var selected_discount := 0

	for tier in bulk_discounts:
		if tier == null or not tier.is_valid():
			continue

		if pack_count < tier.minimum_pack_count:
			continue

		# Выбираем ближайший применимый уровень.
		if tier.minimum_pack_count > selected_minimum:
			selected_minimum = tier.minimum_pack_count
			selected_discount = tier.discount_percent

	return selected_discount
	
	
func get_total_price(pack_count: int) -> int:
	var base_price := get_base_price(pack_count)
	var discount := get_discount_percent(pack_count)
	if base_price <= 0 or discount <= 0: return base_price
	return roundi(base_price * (100.0 - discount) / 100.0)


# расчёт экономии
func get_savings(pack_count: int) -> int:
	return (get_base_price(pack_count) - get_total_price(pack_count))


func get_total_units(pack_count: int) -> int:
	if pack_count <= 0:
		return 0
	return units_per_pack * pack_count


func is_valid() -> bool:
	if (
		id.is_empty() 
		or definition_id.is_empty() 
		or price < 0 
		or units_per_pack <= 0 
		or required_level <= 0
		or pack_options.is_empty()
	): return false
	for pack_count in pack_options:
		if pack_count <= 0:
			return false
	for tier in bulk_discounts:
		if tier == null or not tier.is_valid():
			return false
	return true 
