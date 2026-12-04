class_name BulkDiscountTier
extends Resource


@export_range(2, 1000, 1, "or_greater") var minimum_pack_count: int = 2
@export_range(1, 95, 1) var discount_percent: int = 5


func is_valid() -> bool:
	return (minimum_pack_count >= 2 and discount_percent > 0 and discount_percent < 100)
