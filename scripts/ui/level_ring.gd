extends Control


var progress: float = 0.0

@onready var level_label: Label = $Center/LevelLabel
@onready var expirience_label: Label = $Center/ExperienceLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PlayerProgress.progress_changed.connect(_on_progress_changed)
	_on_progress_changed(PlayerProgress.level, PlayerProgress.current_xp, PlayerProgress.get_required_xp())


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 8.0
	
	# Темная подложка кружка
	draw_circle(center, radius - 5.0, Color(0.08, 0.10, 0.11, 0.82))
	
	# Не заполненная часть кольца
	draw_arc(center, radius, 0.0, TAU, 64, Color(0.30, 0.34, 0.35, 0.9), 7.0, true)
	
	# Прогресс начинающийся сверху
	var start_angle := -PI / 2.0
	var end_angle := start_angle + TAU * progress / 100.0
	draw_arc(center, radius, start_angle, end_angle, 64, Color(0.55, 0.82, 0.25, 1.0), 7.0, true)


func _on_progress_changed(level: int, current_xp: int, required_xp: int) -> void:
	level_label.text = str(level)
	expirience_label.text = "%s/%s" % [format_xp(current_xp), format_xp(required_xp)]
	if required_xp > 0:
		progress = clampf(float(current_xp) / float(required_xp), 0.0, 1.0)
	else:
		progress = 0.0
	queue_redraw()


func format_xp(value: int) -> String:
	if value >= 1_000_000:
		return "%.1fм" % (value / 1_000_000.0)
	if value >= 1_000:
		return "%dк" % roundi(value / 1_000.0)
	return str(value)
