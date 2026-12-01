class_name PauseMenu
extends Control

signal menu_opened
signal menu_closed
signal keepnet_requested

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var pages: TabContainer = $Center/MenuRoot/Pages
@onready var dashboard: HBoxContainer = pages.get_node("Dashboard")
@onready var settings_page: PanelContainer = pages.get_node("Settings")
@onready var tiles: GridContainer = dashboard.get_node("Tiles")
@onready var continue_button: Button = tiles.get_node("ContinueButton")
@onready var keepnet_button: Button = tiles.get_node("KeepnetButton")
@onready var location_button: Button = tiles.get_node("LocationButton")
@onready var settings_button: Button = tiles.get_node("SettingsButton")
@onready var main_menu_button: Button = dashboard.get_node("Side/Bottom/MainMenuButton")
@onready var exit_button: Button = dashboard.get_node("Side/Bottom/ExitButton")
@onready var back_button: Button = settings_page.get_node("Margin/Content/BackButton")
@onready var volume_slider: HSlider = settings_page.get_node("Margin/Content/VolumeRow/Slider")
@onready var fullscreen_check: CheckButton = settings_page.get_node("Margin/Content/FullscreenCheck")
@onready var location_name: Label = dashboard.get_node("Side/LocationCard/LocationName")
@onready var session_info: Label = dashboard.get_node("Side/Bottom/Clock/SessionInfo")
@onready var location_preview: TextureRect = dashboard.get_node("Side/LocationCard/LocationPreview")
@onready var level_label: Label = $Center/MenuRoot/Header/Margin/Row/Profile/Level
@onready var balance_label: Label = $Center/MenuRoot/Header/Margin/Row/Currency/Balance

var _clock_timer: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	continue_button.pressed.connect(close_menu)
	keepnet_button.pressed.connect(_open_keepnet)
	location_button.pressed.connect(_open_locations)
	settings_button.pressed.connect(_open_settings)
	main_menu_button.pressed.connect(_return_to_main_menu)
	exit_button.pressed.connect(_quit_game)
	back_button.pressed.connect(_open_dashboard)

	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		var master_linear := db_to_linear(AudioServer.get_bus_volume_db(master_bus))
		volume_slider.value = master_linear * 100.0
	volume_slider.value_changed.connect(_on_volume_changed)

	fullscreen_check.button_pressed = (
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)

	_clock_timer = Timer.new()
	_clock_timer.wait_time = 1.0
	_clock_timer.process_callback = Timer.TIMER_PROCESS_IDLE
	_clock_timer.timeout.connect(_refresh_clock)
	add_child(_clock_timer)
	_clock_timer.start()

	_open_dashboard()
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	if pages.current_tab == settings_page.get_index():
		_open_dashboard()
	else:
		close_menu()
	get_viewport().set_input_as_handled()


func open_menu() -> void:
	if visible:
		return

	_open_dashboard()
	_refresh_summary()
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


func _open_dashboard() -> void:
	pages.current_tab = dashboard.get_index()
	if visible:
		continue_button.grab_focus()


func _open_settings() -> void:
	pages.current_tab = settings_page.get_index()
	back_button.grab_focus()


func _open_keepnet() -> void:
	close_menu()
	keepnet_requested.emit()


func _open_locations() -> void:
	GameState.open_locations_on_menu = true
	_change_to_main_menu()


func _return_to_main_menu() -> void:
	GameState.open_locations_on_menu = false
	_change_to_main_menu()


func _change_to_main_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()


func _refresh_summary() -> void:
	level_label.text = "Уровень %d" % PlayerProgress.level
	var location: LocationData = GameState.selected_location
	if location != null:
		location_name.text = location.display_name
		location_preview.texture = location.preview
	else:
		location_name.text = "Неизвестный водоём"
		location_preview.texture = null

	var wallet := get_node_or_null("../../Wallet") as PlayerWallet
	if wallet != null:
		balance_label.text = wallet.get_formatted_balance().replace(".", ",")
	_refresh_clock()


func _refresh_clock() -> void:
	var clock := Time.get_time_dict_from_system()
	session_info.text = "%02d:%02d\nПауза" % [clock.hour, clock.minute]


func _on_volume_changed(value: float) -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus < 0:
		return
	if value <= 0.0:
		AudioServer.set_bus_volume_db(master_bus, -80.0)
	else:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(value / 100.0))


func _on_fullscreen_toggled(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
