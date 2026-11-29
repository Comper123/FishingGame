class_name LineData
extends EquipmentData


@export_category("Характеристики лески")

@export var length_m: float = 50.0
@export var breaking_strength_kg: float = 4.0

@export_range(0.0, 1.0, 0.01)
var elasticity: float = 0.15
