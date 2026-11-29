class_name CaughtFish
extends RefCounted


var fish_data: FishData
var weight: float

# Идентификатор для файла сохранения.
var species_id: StringName:
	get:
		if fish_data == null:
			return &""
		return fish_data.id

# Название берём из ресурса рыбы.
var species_name: String:
	get:
		if fish_data == null:
			return "Неизвестная рыба"
		return fish_data.display_name

# Изображение берем из ресурсов
var icon: Texture2D:
	get:
		if fish_data == null:
			return null
		return fish_data.icon


func _init(new_fish_data: FishData, new_weight: float) -> void:
	fish_data = new_fish_data
	weight = new_weight


func get_display_text() -> String:
	return "%s - %.2f кг" % [species_name, weight]
