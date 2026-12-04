extends Node


const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 2

var current_data: Dictionary = {}


func _ready() -> void:
	current_data = load_game()


func save_current() -> bool:
	return save_game(current_data)


func create_default_save() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"profile": {
			"money": 2500,
			"level": 1,
			"current_xp": 0
		},
		"inventory": {
			"items": []
		},
		"loadout": {
			"rod_instance_id": "",
			"line_instance_id": "",
			"bait_id": ""
		}
	}


func save_game(data: Dictionary) -> bool:
	var save_data := data.duplicate(true)
	save_data["version"] = SAVE_VERSION
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Не удалось открыть файл сохранения: %s" % FileAccess.get_open_error())
		return false
	var json_text := JSON.stringify(save_data, "\t")
	file.store_string(json_text)
	file.close()
	return true


func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		var default_data := create_default_save()
		save_game(default_data)
		return default_data
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Не удалось открыть сохранение")
		return create_default_save()
	var json_text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_result := json.parse(json_text)
	if parse_result != OK:
		push_error("Ошибка JSON: %s, строка %d" % [json.get_error_message(), json.get_error_line()])
		return create_default_save()
	if not json.data is Dictionary:
		push_error("Сохранение имеет неверный формат")
		return create_default_save()
	var loaded_data := json.data as Dictionary
	var loaded_version := int(loaded_data.get("version", 0))
	if loaded_version != SAVE_VERSION:
		var default_data := create_default_save()
		save_game(default_data)
		return default_data
	return loaded_data
