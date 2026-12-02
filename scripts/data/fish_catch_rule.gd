class_name FishCatchRule
extends Resource


@export var fish: FishData                                                              # какая рыба описывается правилом

@export_group("Вероятность")
@export_range(0.0, 1000.0, 0.1, "or_greater") var base_weight: float = 100.0            # базовая частота появления этой рыбы

@export_group("Наживка")
@export var preferred_bait_tags: Array[StringName] = []                                  # подходящие теги наживки
@export_range(0.0, 20.0, 0.05, "or_greater") var preferred_bait_multiplier: float = 2.0  # усиление при подходящей наживке
@export_range(0.0, 20.0, 0.05, "or_greater") var other_bait_multiplier: float = 0.25     # шанс на неподходящей наживке



# Фукнция для расчета множителя наживки
func get_bait_multiplier(bait: BaitData) -> float:
	if preferred_bait_tags.is_empty():
		return 1.0
	if bait == null:
		return other_bait_multiplier
	for bait_tag in bait.tags:
		if bait_tag in preferred_bait_tags:
			return preferred_bait_multiplier
	return other_bait_multiplier
