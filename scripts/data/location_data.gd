class_name LocationData
extends Resource


@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var water_type: String = ""

@export_enum("Новичок", "Средняя", "Сложная")
var difficulty: String = "Новичок"

@export var preview: Texture2D
@export var location_scene: PackedScene
@export var fishery: FisheryProfile
@export var unlocked: bool = true
