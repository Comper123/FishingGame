class_name LocationCard
extends PanelContainer

signal location_selected(location: LocationData)

@onready var preview: TextureRect = $CardMargin/CardContent/Preview
@onready var location_name: Label = $CardMargin/CardContent/LocationName
@onready var location_type: Label = $CardMargin/CardContent/LocationType
@onready var location_description: Label = $CardMargin/CardContent/LocationDescription
@onready var select_button: Button = $CardMargin/CardContent/SelectButton


var location_data: LocationData


func _ready() -> void:
	select_button.pressed.connect(_on_select_button_pressed)


func setup(data: LocationData) -> void:
	location_data = data
	location_name.text = data.display_name
	location_type.text = "%s %s" % [data.water_type.to_upper(), data.difficulty.to_upper()]
	location_description.text = data.description
	preview.texture = data.preview
	select_button.disabled = not data.unlocked

	if data.unlocked:
		select_button.text = "Выбрать"
	else:
		select_button.text = "Недоступно"


func _on_select_button_pressed() -> void:
	if location_data == null:
		return
	if not location_data.unlocked:
		return
	location_selected.emit(location_data)
