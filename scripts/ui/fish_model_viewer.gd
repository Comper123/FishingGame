class_name FishModelViewer
extends Node3D


@export_range(0.0, 2.0, 0.01) var auto_rotation_speed: float = 0.28
@export_range(0.001, 0.03, 0.001) var drag_sensitivity: float = 0.009
@export_range(0.2, 2.0, 0.01) var minimum_zoom: float = 0.42
@export_range(0.2, 3.0, 0.01) var maximum_zoom: float = 1.25

@onready var fish_pivot: Node3D = $FishPivot
@onready var preview_camera: Camera3D = $PreviewCamera

var is_dragging: bool = false
var auto_rotation_enabled: bool = true
var target_rotation: Vector2 = Vector2(-0.08, -0.25)
var current_rotation: Vector2 = target_rotation
var zoom_distance: float = 0.72


func _ready() -> void:
	_update_model_rotation()
	_update_camera_zoom()


func _process(delta: float) -> void:
	if auto_rotation_enabled and not is_dragging:
		target_rotation.y += auto_rotation_speed * delta

	current_rotation.x = lerp_angle(current_rotation.x, target_rotation.x, 12.0 * delta)
	current_rotation.y = lerp_angle(current_rotation.y, target_rotation.y, 12.0 * delta)
	_update_model_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			is_dragging = mouse_event.pressed
			get_viewport().set_input_as_handled()
		elif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_distance = clampf(zoom_distance - 0.06, minimum_zoom, maximum_zoom)
			_update_camera_zoom()
			get_viewport().set_input_as_handled()
		elif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_distance = clampf(zoom_distance + 0.06, minimum_zoom, maximum_zoom)
			_update_camera_zoom()
			get_viewport().set_input_as_handled()
		elif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			reset_view()
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and is_dragging:
		var motion_event := event as InputEventMouseMotion
		target_rotation.y -= motion_event.relative.x * drag_sensitivity
		target_rotation.x -= motion_event.relative.y * drag_sensitivity
		target_rotation.x = clampf(target_rotation.x, -1.1, 1.1)
		get_viewport().set_input_as_handled()

	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_SPACE:
			auto_rotation_enabled = not auto_rotation_enabled
			get_viewport().set_input_as_handled()


func reset_view() -> void:
	target_rotation = Vector2(-0.08, -0.25)
	zoom_distance = 0.72
	_update_camera_zoom()


func set_fish_model(model_scene: PackedScene) -> void:
	if model_scene == null:
		return

	for child in fish_pivot.get_children():
		child.queue_free()

	var model_instance := model_scene.instantiate()
	fish_pivot.add_child(model_instance)
	reset_view()


func _update_model_rotation() -> void:
	fish_pivot.rotation = Vector3(current_rotation.x, current_rotation.y, 0.0)


func _update_camera_zoom() -> void:
	preview_camera.position.z = zoom_distance
