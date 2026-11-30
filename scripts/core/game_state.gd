extends Node


var selected_location: LocationData
var open_locations_on_menu: bool = false


func select_location(location: LocationData) -> void:
	selected_location = location
