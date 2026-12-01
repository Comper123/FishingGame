class_name RodView
extends Node3D

@export var rod_data: RodData
@onready var model_root: Node3D = $ModelRoot

var model_instance: Node3D
var rod_tip: Marker3D

var rod_mesh: MeshInstance3D
var bend_material: ShaderMaterial

var bend_offset := Vector2.ZERO
var bend_velocity := Vector2.ZERO


func _ready() -> void:
	load_rod(rod_data)
	

func load_rod(data: RodData) -> void:
	if data == null:
		push_error("RodData не назначен")
		return
	if data.model_scene == null:
		push_error("В RodData не назначена Model Scene")
		return
	rod_data = data
	if is_instance_valid(model_instance):
		model_instance.queue_free()
		
	model_instance = data.model_scene.instantiate() as Node3D
	model_root.add_child(model_instance)
	model_instance.position = data.grip_offset
	
	rod_tip = model_instance.find_child("RodTip", true, false) as Marker3D
	if rod_tip == null:
		push_error("В модели %s отсутствует RodTip" % data.display_name)
		
	var mesh_nodes := model_instance.find_children("*", "MeshInstance3D", true, false)
	if mesh_nodes.is_empty():
		push_error("В модели удочки отсутствует MeshInstance3D")
		return
	rod_mesh = mesh_nodes[0] as MeshInstance3D
	var source_material := rod_mesh.material_override as ShaderMaterial
	if source_material == null:
		push_error("На модели удочки отсутствует ShaderMaterial")
		return
	# Каждая удочка получает собственный экземпляр материала.
	bend_material = source_material.duplicate() as ShaderMaterial
	rod_mesh.material_override = bend_material
	
	bend_offset = Vector2.ZERO
	bend_velocity = Vector2.ZERO
	
	bend_material.set_shader_parameter("rod_length", rod_data.length_m)
	rod_tip.position = Vector3(0.0, rod_data.length_m, 0.0)
		
	
func get_line_anchor() -> Marker3D:
	return rod_tip


func update_bend(target_world_position: Vector3, load_ratio: float, delta: float) -> void:
	if (rod_data == null or model_instance == null or rod_tip == null or bend_material == null):
		return
	var target_bend := Vector2.ZERO
	if load_ratio > 0.001:
		var target_local := model_instance.to_local(target_world_position)
		var straight_tip := Vector3(0.0, rod_data.length_m, 0.0)
		var pull_vector := target_local - straight_tip
		var pull_direction := Vector2(pull_vector.x, pull_vector.z)
		if pull_direction.length_squared() > 0.0001:
			var maximum_offset := (tan(deg_to_rad(rod_data.maximum_bend_degrees)) * rod_data.length_m * 0.5)
			target_bend = (pull_direction.normalized() * maximum_offset * clampf(load_ratio, 0.0, 1.0))
		bend_velocity += (target_bend - bend_offset) * rod_data.stiffness * delta
		bend_velocity *= exp(-rod_data.damping * delta)
		bend_offset += bend_velocity * delta
		bend_material.set_shader_parameter("bend_offset", bend_offset)
		
		# Маркер лески повторяет положение вершины в шейдере.
		rod_tip.position = Vector3(bend_offset.x, rod_data.length_m, bend_offset.y)
