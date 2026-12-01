extends Node


signal progress_changed(level: int, current_xp: int, required_xp: int)
signal level_increased(new_level: int)

var level: int = 1
var current_xp: int = 0


func get_required_xp(for_level: int = -1) -> int:
	var target_level := level if for_level < 1 else for_level
	return 1000 * target_level * (2 * target_level + 1)
	

func get_progress_ratio() -> float:
	var required_xp := get_required_xp()
	if required_xp <= 0:
		return 0.0
	return clampf(float(current_xp) / float(required_xp), 0.0, 1.0)


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	current_xp += amount
	while current_xp >= get_required_xp():
		current_xp -= get_required_xp()
		level += 1
		level_increased.emit(level)
	emit_progress_changed()


func emit_progress_changed() -> void:
	progress_changed.emit(level, current_xp, get_required_xp())


func set_progress(new_level: int, new_xp: int) -> void:
	level = maxi(new_level, 1)
	current_xp = maxi(new_xp, 0)
	
	while current_xp >= get_required_xp():
		current_xp -= get_required_xp()
		level += 1
	emit_progress_changed()
