class_name EquipmentData
extends Resource


enum Category {
	ROD, LINE, BAIT, HOOK,
	FLOAT, REEL
}

@export_category("Основная информация")

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D

@export_category("Тип предмета")
@export var category: Category = Category.ROD
# Можно ли складывать несколько предметов в один экземпляр.
@export var stackable: bool = false
@export_range(1, 100000, 1, "or_greater") var max_stack_size: int = 1
# Есть ли у предмета изменяемая прочность.
@export var uses_durability: bool = true

@export_category("Магазин")

# Цена в сотых долях серебряной монеты:
# 350 означает 3.50 серебра.
@export_range(0, 100_000_000, 1, "or_greater")
var price: int = 0

@export_category("Прочность")
@export_range(1.0, 100_000.0, 1.0, "or_greater") var max_durability: float = 100.0


func get_formatted_price() -> String:
	return "%.2f" % (price / 100.0)


func can_stack() -> bool:
	return stackable and max_stack_size > 1


func get_initial_durability() -> float:
	if not uses_durability: return 0.0
	return max_durability


func get_category_name() -> String:
	match Category:
		Category.ROD: return "Удилище"
		Category.LINE: return "Леска"
		Category.BAIT: return "Наживка"
		Category.HOOK: return "Крючок"
		Category.FLOAT: return "Поплавок"
		Category.REEL: return "Катушка"
	return "Предмет"


func get_specs_text() -> String:
	return description
