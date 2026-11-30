extends Control


var charge := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -24
	offset_right = 24
	offset_top = -108
	offset_bottom = -60
	hide()
	
	
func show_charge(value: float) -> void:
	charge = clampf(value, 0.0, 1.0)
	show()
	queue_redraw()
	

func _draw() -> void:
	var center := size * 0.5
	var start := -PI * 0.5
	draw_arc(center, 18, start, start + TAU, 64, Color("#374143"), 4, true)
	if charge > 0.0:
		draw_arc(center, 18, start, start + TAU * charge, 64, Color("#a7dfca"), 4, true)
