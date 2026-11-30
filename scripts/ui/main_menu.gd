extends Control


const LOCATION_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/location_card.tscn")

@export var locations: Array[LocationData]

@onready var play_button: Button = ($SafeArea/MainLayout/Navigation/PlayButton)
@onready var settings_button: Button = ($SafeArea/MainLayout/Navigation/SettingsButton)
@onready var exit_button: Button = ($SafeArea/MainLayout/Navigation/ExitButton)

@onready var pages: TabContainer = ($SafeArea/MainLayout/ContentPanel/ContentMargin/Pages)
@onready var home_page: Control = pages.get_node("HomePage")
@onready var locations_page: Control = pages.get_node("LocationsPage")
@onready var settings_page: Control = pages.get_node("SettingsPage")
@onready var locations_grid: GridContainer = (locations_page.get_node("LocationsGrid"))


func _ready() -> void:
	play_button.pressed.connect(_on_play_button_pressed)
	settings_button.pressed.connect(_on_settings_button_pressed)
	exit_button.pressed.connect(_on_exit_button_pressed)

	_create_locations_cards()
	if GameState.open_locations_on_menu:
		GameState.open_locations_on_menu = false
		_show_page(locations_page)
	else:
		_show_page(home_page)


func _create_locations_cards() -> void:
	for location in locations:
		if location == null:
			continue
		var card := LOCATION_CARD_SCENE.instantiate() as LocationCard
		locations_grid.add_child(card)

		card.setup(location)
		card.location_selected.connect(_on_location_selected)


func _show_page(page: Control) -> void:
	pages.current_tab = page.get_index()


func _on_play_button_pressed() -> void:
	_show_page(locations_page)


func _on_settings_button_pressed() -> void:
	_show_page(settings_page)


func _on_exit_button_pressed() -> void:
	get_tree().quit()


func _on_location_selected(location: LocationData) -> void:
	GameState.select_location(location)
	print("Выбрана локация: ", location.display_name)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
