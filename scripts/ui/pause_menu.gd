class_name PauseMenu
extends Control

signal menu_opened
signal menu_closed

@onready var pages: TabContainer = $SafeArea/MainLayout/MenuPanel/ContentMargin/Pages
@onready var main_page: VBoxContainer = pages.get_node("MainPage")
@onready var settings_page: VBoxContainer = pages.get_node("SettingsPage")
@onready var continue_button: Button = main_page.get_node("ContinueButton")
@onready var settings_button: Button = main_page.get_node("SettingsButton")
@onready var back_button: Button = settings_page.get_node("BackButton")
@onready var volume_slider: HSlider = settings_page.get_node("VolumeRow/VolumeSlider")
@onready var fullscreen_check: CheckButton = settings_page.get_node("FullscreenCheck")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	continue_button.pressed.connect(close_menu)
	settings_button.pressed.connect(_open_settings)
	back_button.pressed.connect(_open_main_page)

	var master_bus := AudioServer.get_bus_index("Master")
	var master_linear := db_to_linear(AudioServer.get_bus_volume_db(master_bus))
	volume_slider.value = master_linear * 100.0
	volume_slider.value_changed.connect(_on_volume_changed)

	fullscreen_check.button_pressed = (
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)

	_open_main_page()
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()


func open_menu() -> void:
	if visible:
		return

	_open_main_page()
	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	continue_button.grab_focus()
	menu_opened.emit()


func close_menu() -> void:
	if not visible:
		return

	get_tree().paused = false
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu_closed.emit()


func _open_main_page() -> void:
	pages.current_tab = main_page.get_index()


func _open_settings() -> void:
	pages.current_tab = settings_page.get_index()
	back_button.grab_focus()


func _on_volume_changed(value: float) -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if value <= 0.0:
		AudioServer.set_bus_volume_db(master_bus, -80.0)
	else:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(value / 100.0))


func _on_fullscreen_toggled(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
