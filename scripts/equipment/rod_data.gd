class_name RodData
extends EquipmentData


@export_category("Модель")
@export var model_scene: PackedScene
@export var length_m: float = 4.5
@export var grip_offset: Vector3 = Vector3.ZERO

@export_category("Поведение")
@export_range(1.0, 200.0, 1.0) var stiffness: float = 65.0
@export_range(1.0, 30.0, 0.5) var damping: float = 9.0
@export_range(0.0, 45.0, 0.5) var maximum_bend_degrees: float = 15.0

@export_category("Прочность")
@export_range(0.1, 100.0, 0.1) var maximum_load_kg: float = 3.0
