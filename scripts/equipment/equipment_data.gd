class_name EquipmentData
extends Resource


@export_category("Основная информация")

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D

@export_category("Магазин")

# Цена в сотых долях серебряной монеты:
# 350 означает 3.50 серебра.
@export_range(0, 100_000_000, 1, "or_greater")
var price: int = 0

@export_category("Прочность")
@export_range(1.0, 100_000.0, 1.0, "or_greater") var max_durability: float = 100.0


func get_formatted_price() -> String:
	return "%.2f" % (price / 100.0)
