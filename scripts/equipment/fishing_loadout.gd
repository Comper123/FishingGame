class_name FishingLoadout
extends Node


signal equipment_changed
signal hands_state_changed(is_in_hands: bool)

# Комплектующие
var rod: RodData
var line: LineData
var bait: BaitData

var is_in_hands: bool = false


func equip_rod(new_rod: RodData) -> bool:
	if new_rod == null:
		return false
	rod = new_rod
	equipment_changed.emit()
	return true


func remove_rod() -> void:
	rod = null
	put_away()
	equipment_changed.emit()


func has_rod() -> bool:
	return rod != null


# Снаряжение лески
func equip_line(new_line: LineData) -> bool:
	if new_line == null:
		return false
	line = new_line
	equipment_changed.emit()
	return true


func remove_line() -> void:
	line = null
	equipment_changed.emit()
	

func has_line() -> bool:
	return line != null
	

func equip_bait(new_bait: BaitData) -> bool:
	if new_bait == null:
		return false
	bait = new_bait
	equipment_changed.emit()
	return true


func remove_bait() -> void:
	bait = null
	equipment_changed.emit()


func has_bait() -> bool:
	return bait != null


func can_take_in_hands() -> bool:
	return has_rod() and has_line()


func take_in_hands() -> bool:
	if not can_take_in_hands():
		return false
	if is_in_hands:
		return true
	is_in_hands = true
	hands_state_changed.emit(true)
	return true


func put_away() -> void:
	if not is_in_hands:
		return
	is_in_hands = false
	hands_state_changed.emit(false)
