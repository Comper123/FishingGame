extends CharacterBody3D

@export var speed: float = 5.0
@export var acceleration: float = 16.0
@export var jump_velocity: float = 5.0
@export var mouse_sensetivity: float = 0.002
@export var bobber_scene: PackedScene
@export var cast_force: float = 10.0
@export var cast_upward_force: float = 2.5
@export var reel_speed: float = 3.0
@export_range(0.2, 3.0, 0.1) var cast_charge_seconds := 1.0
@onready var cast_ring = $HUD/CastChargeRing

var is_charging_cast := false
var cast_charge := 0.0

@export var cast_line_length: float = 15.0                          # длина вымотанной лески
@export var starter_line: LineData                                  # леска
@onready var fishing_loadout: FishingLoadout = ($FishingLoadout)    # актуальный комплект для ловли в руках
@onready var equipment_inventory: EquipmentInventory = ($EquipmentInventory)

@onready var camera_pivot: Node3D = $CameraPivot
@onready var cast_origin: Marker3D = $CameraPivot/CastOrigin

@onready var rod_view: RodView = $CameraPivot/RodSocket/RodView
@onready var pole_tip: Marker3D = rod_view.get_line_anchor()

@onready var rod_socket: Node3D = $CameraPivot/RodSocket
@export_range(1.0, 6.0, 0.1) var landing_distance: float = 3.0      # задаёт, насколько близко рыба должна подойти к берегу.
@export_range(0.0, 80.0, 1.0) var rod_raise_angle: float = 42.0
@export_range(30.0, 360.0, 1.0) var rod_move_speed: float = 150.0
var rod_lowered_rotation_x: float
var is_rod_raised := false

@export_range(0.5, 12.0, 0.1) var pole_line_length: float = 4.8
@onready var catch_label: Label = $HUD/CatchLabel
@onready var message_timer: Timer = $HUD/MessageTimer
@onready var fishing_inventory: FishingInventory = $FishingInventory
@onready var inventory_ui: InventoryUI = ($HUD/InventoryPanel)
@onready var tension_bar: ProgressBar = ($HUD/TensionBar)
@onready var pause_menu: PauseMenu = $HUD/PauseMenu


var current_bobber: Bobber = null     # Текущий поплавок
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var is_gameplay_blocked: bool = false

var tension_fill_style: StyleBoxFlat
@onready var gear_panel: PanelContainer = $HUD/GearPanel
@onready var wallet: PlayerWallet = $Wallet
@onready var catalog = $HUD/GearPanel/Content/Catalog
var spare_lines := 0
var shopping := false


func _ready() -> void:
	catalog.purchase_requested.connect(_buy_line)
	catalog.setup(starter_line)
	$HUD/GearPanel/Content/Close.pressed.connect(_close_gear)
	pause_menu.keepnet_requested.connect(inventory_ui.open_inventory)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	rod_lowered_rotation_x = rod_socket.rotation.x
	fishing_loadout.setup(equipment_inventory)
	catch_label.hide()
	message_timer.timeout.connect(_on_message_timer_timeout)
	inventory_ui.inventory_opened.connect(_on_inventory_opened)
	inventory_ui.inventory_closed.connect(_on_inventory_closed)

	# Готовим прогресс бар нагрузки на леску
	var original_style := tension_bar.get_theme_stylebox("fill")
	if original_style is StyleBoxFlat:
		tension_fill_style = original_style.duplicate() as StyleBoxFlat
	else:
		tension_fill_style = StyleBoxFlat.new()
	tension_bar.add_theme_stylebox_override("fill", tension_fill_style)
	tension_bar.hide()

	fishing_loadout.hands_state_changed.connect(_on_hands_state_changed)
	rod_socket.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		if gear_panel.visible and not shopping:
			_close_gear()
		else:
			_open_gear(false)
	elif event.is_action_pressed("interact") and not inventory_ui.visible and _near_shop():
		if gear_panel.visible and shopping:
			_close_gear()
		else:
			_open_gear(true)
	elif event.is_action_pressed("ui_cancel") and gear_panel.visible:
		_close_gear()
	else:
		_handle_game_input(event)
		return
	get_viewport().set_input_as_handled()


func _near_shop() -> bool:
	var door := get_tree().get_first_node_in_group("shop_door") as Node3D
	return door != null and global_position.distance_to(door.global_position) <= 3.2


func _open_gear(as_shop: bool) -> void:
	if inventory_ui.visible:
		inventory_ui.close_inventory()
	shopping = as_shop
	gear_panel.anchor_left = 0.06 if shopping else 0.2
	gear_panel.anchor_right = 1.0 - gear_panel.anchor_left
	gear_panel.anchor_top = 0.08 if shopping else 0.22
	gear_panel.anchor_bottom = 1.0 - gear_panel.anchor_top
	catalog.clear_feedback()
	gear_panel.show()
	is_gameplay_blocked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_gear()


func _refresh_gear() -> void:
	$HUD/GearPanel/Content/Title.text = "Рыболовный магазин" if shopping else "Инвентарь"
	var equipped_line := (fishing_loadout.get_equipped_data(EquipmentData.Category.LINE) as LineData)
	var equipped_name := (equipped_line.display_name if equipped_line != null else "Нет лески")
	$HUD/GearPanel/Content/Details.text = "Оснащение: %s\nЗапасных лесок: %d\nСеребро: %s" % [equipped_name, spare_lines, wallet.get_formatted_balance()]
	catalog.visible = shopping
	if shopping:
		$HUD/GearPanel/Content/Details.text = "Баланс   %s серебра     ·     В запасе   %d" % [wallet.get_formatted_balance(), spare_lines]
		catalog.refresh(wallet.balance)


func _buy_line(quantity: int) -> void:
	if shopping and _near_shop() and starter_line != null and quantity in catalog.PACKS and wallet.try_spend(starter_line.price * quantity):
		spare_lines += quantity
		_refresh_gear()
		catalog.confirm_purchase(quantity)


func _close_gear() -> void:
	gear_panel.hide()
	shopping = false
	is_gameplay_blocked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _handle_game_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# InventoryUI handles Esc itself while the keepnet is open.
		if inventory_ui.visible:
			return
		if not pause_menu.visible:
			_cancel_cast_charge()
			pause_menu.open_menu()
			get_viewport().set_input_as_handled()
		return

	if is_gameplay_blocked:
		return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT):
		is_rod_raised = event.pressed
		get_viewport().set_input_as_handled()
	if (event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		rotate_y(-event.relative.x * mouse_sensetivity)
		camera_pivot.rotate_x(-event.relative.y * mouse_sensetivity)
		
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-60.0), deg_to_rad(45.0))
		
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# Заброс удилища
	if event.is_action_released("cast") and is_charging_cast:
		var power := lerpf(0.2, 1.0, cast_charge)
		_cancel_cast_charge()
		cast_bobber(power)
		return
	if event.is_action_pressed("cast") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Проверяем что удочка в руках
		if not fishing_loadout.is_in_hands:
			show_message("Сначала возьмите удочку в руки")
			return
		if current_bobber == null:
			if pole_tip != null:
				is_charging_cast = true
				cast_charge = 0.0
				cast_ring.show_charge(0.0)
			else:
				cast_bobber()
		elif current_bobber.try_hook():
			show_message("Рыба на крючке! Поднимайте удилище")
		elif not current_bobber.is_fish_hooked():
			retrieve_bobber()
			
			
func _physics_process(delta: float) -> void:
	if is_charging_cast:
		if is_gameplay_blocked or not Input.is_action_pressed("cast"):
			_cancel_cast_charge()
		else:
			cast_charge = minf(cast_charge + delta / cast_charge_seconds, 1.0)
			cast_ring.show_charge(cast_charge)
	$HUD/ShopHint.visible = not is_gameplay_blocked and _near_shop()
	update_rod_position(delta)
	update_rod_bend(delta)
	update_tension_ui()
	# Проверяем вываживание рыбы
	if is_instance_valid(current_bobber) and current_bobber.is_fish_hooked():
		var player_position_2d := Vector2(global_position.x, global_position.z)
		var fish_position_2d := Vector2(current_bobber.global_position.x, current_bobber.global_position.z)

		var distance_to_bank := player_position_2d.distance_to(fish_position_2d)

		if (not current_bobber.is_in_water and distance_to_bank <= landing_distance and is_rod_raised):
			catch_fish()
			return
	apply_gravity(delta)
	
	if is_gameplay_blocked:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		move_and_slide()
		return
	handle_jump()
	handle_movement(delta)
	if pole_tip == null:
		handle_reeling(delta)
	move_and_slide()


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta


func handle_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity


func handle_movement(delta: float) -> void:
	var input_direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
        "move_backward"
	)

	var direction := (transform.basis * Vector3(input_direction.x, 0.0, input_direction.y)).normalized()
	var target_velocity := direction * speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)


# Бросок поплавка
func cast_bobber(power: float = 1.0) -> void:
	if bobber_scene == null:
		push_warning("Bobber Scene не назначена")
		return
	
	var equipped_line := (fishing_loadout.get_equipped_data(EquipmentData.Category.LINE) as LineData)
	if equipped_line == null:
		show_message("Сначала установите леску")
		return
		
	current_bobber = bobber_scene.instantiate() as Bobber
	current_bobber.line_broken.connect(_on_line_broken)
	get_tree().current_scene.add_child(current_bobber)
	var anchor: Node3D = cast_origin
	var line_length := cast_line_length
	if pole_tip != null:
		anchor = pole_tip
		line_length = pole_line_length
	current_bobber.global_position = anchor.global_position
	current_bobber.setup_line(anchor, equipped_line, line_length)
	current_bobber.global_rotation = cast_origin.global_rotation
	var forward := -cast_origin.global_basis.z
	var impulse := forward * cast_force + Vector3.UP * cast_upward_force
	current_bobber.apply_central_impulse(impulse * power)


# Сматывание поплавка
func retrieve_bobber() -> void:
	if not is_instance_valid(current_bobber):
		current_bobber = null
		return
	
	current_bobber.queue_free()
	current_bobber = null


# Поимка рыбы
func catch_fish() -> void:
	if not is_instance_valid(current_bobber):
		return
	if current_bobber.hooked_fish == null:
		return
	
	var caught_fish := CaughtFish.new(current_bobber.hooked_fish, current_bobber.hooked_fish_weight)
	var was_added := fishing_inventory.add_fish(caught_fish)
	if was_added:
		show_catch_message(caught_fish.species_name, caught_fish.weight)
	else:
		show_message("Инвентарь заполнен")
	
	retrieve_bobber()


func show_catch_message(fish_name: String, fish_weight: float) -> void:
	var message := "Поймана рыба: %s - %.2f кг" % [fish_name, fish_weight]
	show_message(message)


func show_message(message: String) -> void:
	catch_label.text = message
	catch_label.show()
	message_timer.start(3.0)
	
	
func _on_message_timer_timeout() -> void:
	catch_label.hide()

func _on_inventory_opened() -> void:
	gear_panel.hide()
	shopping = false
	is_gameplay_blocked = true

func _on_inventory_closed() -> void:
	is_gameplay_blocked = false
	

func handle_reeling(delta: float) -> void:
	if not is_instance_valid(current_bobber):
		return
	if Input.is_action_pressed("reel_in"):
		current_bobber.reel_in(reel_speed * delta)


# Обновление индикатора натяжения лески
func update_tension_ui() -> void:
	if not is_instance_valid(current_bobber):
		tension_bar.value = 0.0
		tension_bar.hide()
		return
	var tension_ratio := clampf(current_bobber.get_tension_ratio(), 0.0, 1.0)
	tension_bar.value = tension_ratio * 100.0
	update_tension_color(tension_ratio)
	tension_bar.show()


# Функция смены цвета индикатора натяжения
func update_tension_color(tension_ratio: float) -> void:
	if tension_fill_style == null:
		return
	if tension_ratio < 0.5:
		tension_fill_style.bg_color = Color('#3FC56B')
	elif tension_ratio < 0.8:
		tension_fill_style.bg_color = Color('#F2C94C')
	else:
		tension_fill_style.bg_color = Color('#E5484D')
		

func _cancel_cast_charge() -> void:
	is_charging_cast = false
	cast_charge = 0.0
	cast_ring.hide()


func update_rod_position(delta: float) -> void:
	var target_rotation := rod_lowered_rotation_x
	if is_rod_raised:
		target_rotation += deg_to_rad(rod_raise_angle)
		
	rod_socket.rotation.x = move_toward(rod_socket.rotation.x, target_rotation, deg_to_rad(rod_move_speed) * delta)


# Обрыв лески
func _on_line_broken() -> void:
	show_message("Леска оборвалась! Рыба ушла")
	if is_instance_valid(current_bobber):
		current_bobber.queue_free()
	current_bobber = null


func update_rod_bend(delta: float) -> void:
	var target_postion := Vector3.ZERO
	var load_ratio := 0.0
	if is_instance_valid(current_bobber):
		target_postion = current_bobber.global_position
		var maximum_rod_force := maxf(rod_view.rod_data.maximum_load_kg * 9.81, 0.01)
		load_ratio = (current_bobber.get_tension_force() / maximum_rod_force)
	rod_view.update_bend(target_postion, load_ratio, delta)


# Обработчик смены удочки в руке
func _on_hands_state_changed(in_hands: bool) -> void:
	rod_socket.visible = in_hands
