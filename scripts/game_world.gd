extends Node3D


@export var default_location: LocationData


@onready var map_root: Node3D = $MapRoot
@onready var player: CharacterBody3D = $Player


func _ready() -> void:
	var location := GameState.selected_location

	if location == null:
		location = default_location
	if location == null:
		push_error("Локация не выбрана")
		return
	if location.location_scene == null:
		push_error("У локации не назначена сцена")
		return
	var map := location.location_scene.instantiate()
	map_root.add_child(map)

	var spawn := map.get_node_or_null("PlayerSpawn") as Marker3D
	if spawn != null:
		player.global_transform = spawn.global_transform
	else:
		push_warning("На карте отсутствует PlayerSpawn")
