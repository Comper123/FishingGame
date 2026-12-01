@tool
extends Node3D

## Generates a wide valley with a winding river and matching collision.

@export var terrain_size := Vector2(160.0, 120.0)
@export_range(16, 160, 1) var resolution_x: int = 80
@export_range(16, 120, 1) var resolution_z: int = 60
@export_range(4.0, 20.0, 0.5) var river_half_width: float = 9.0
@export_range(1.0, 8.0, 0.1) var river_depth: float = 3.0
@export var terrain_material: Material
@export var water_material: Material

@onready var terrain_mesh: MeshInstance3D = $TerrainMesh
@onready var terrain_collision: CollisionShape3D = $TerrainBody/CollisionShape3D
@onready var water_mesh: MeshInstance3D = $WaterMesh


func _ready() -> void:
	_build_terrain()
	_build_water()


func _build_terrain() -> void:
	var noise := _create_noise()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if terrain_material != null:
		surface.set_material(terrain_material)

	for z_index in range(resolution_z):
		for x_index in range(resolution_x):
			var p00 := _terrain_point(x_index, z_index, noise)
			var p10 := _terrain_point(x_index + 1, z_index, noise)
			var p01 := _terrain_point(x_index, z_index + 1, noise)
			var p11 := _terrain_point(x_index + 1, z_index + 1, noise)

			_add_terrain_vertex(surface, p00)
			_add_terrain_vertex(surface, p11)
			_add_terrain_vertex(surface, p01)
			_add_terrain_vertex(surface, p00)
			_add_terrain_vertex(surface, p10)
			_add_terrain_vertex(surface, p11)

	surface.generate_normals()
	surface.index()
	var mesh := surface.commit()
	terrain_mesh.mesh = mesh
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	terrain_collision.shape = shape


func _build_water() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if water_material != null:
		surface.set_material(water_material)

	var segments := 72
	for index in range(segments):
		var z0 := lerpf(-terrain_size.y * 0.5, terrain_size.y * 0.5, float(index) / segments)
		var z1 := lerpf(-terrain_size.y * 0.5, terrain_size.y * 0.5, float(index + 1) / segments)
		# Extend the surface into the sloped banks so the terrain clips its edge.
		var half_width_0 := _river_width_at(z0) + 5.5
		var half_width_1 := _river_width_at(z1) + 5.5
		var center_0 := _river_center_at(z0)
		var center_1 := _river_center_at(z1)
		var left_0 := Vector3(center_0 - half_width_0, 0.08, z0)
		var right_0 := Vector3(center_0 + half_width_0, 0.08, z0)
		var left_1 := Vector3(center_1 - half_width_1, 0.08, z1)
		var right_1 := Vector3(center_1 + half_width_1, 0.08, z1)

		_add_water_vertex(surface, left_0, Vector2(0.0, float(index) / segments))
		_add_water_vertex(surface, right_1, Vector2(1.0, float(index + 1) / segments))
		_add_water_vertex(surface, left_1, Vector2(0.0, float(index + 1) / segments))
		_add_water_vertex(surface, left_0, Vector2(0.0, float(index) / segments))
		_add_water_vertex(surface, right_0, Vector2(1.0, float(index) / segments))
		_add_water_vertex(surface, right_1, Vector2(1.0, float(index + 1) / segments))

	surface.generate_normals()
	water_mesh.mesh = surface.commit()


func _terrain_point(x_index: int, z_index: int, noise: FastNoiseLite) -> Vector3:
	var x := lerpf(-terrain_size.x * 0.5, terrain_size.x * 0.5, float(x_index) / resolution_x)
	var z := lerpf(-terrain_size.y * 0.5, terrain_size.y * 0.5, float(z_index) / resolution_z)
	var distance_to_river := absf(x - _river_center_at(z))
	var width := _river_width_at(z)
	var height: float

	if distance_to_river < width * 0.7:
		height = -river_depth + noise.get_noise_2d(x * 2.0, z * 2.0) * 0.12
	elif distance_to_river < width + 5.0:
		var bank_blend := smoothstep(width * 0.7, width + 5.0, distance_to_river)
		height = lerpf(-river_depth, 0.25, bank_blend)
	else:
		var rolling_ground := noise.get_noise_2d(x, z) * 0.85
		var valley_rise := clampf((distance_to_river - width - 5.0) * 0.012, 0.0, 0.75)
		height = 0.25 + rolling_ground + valley_rise

	return Vector3(x, height, z)


func _river_center_at(z: float) -> float:
	return sin(z * 0.045) * 14.0 + sin(z * 0.015) * 5.0


func _river_width_at(z: float) -> float:
	return river_half_width + sin(z * 0.08) * 1.4


func _create_noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 7319
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.028
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.46
	return noise


func _add_terrain_vertex(surface: SurfaceTool, vertex: Vector3) -> void:
	surface.set_uv(Vector2(vertex.x / terrain_size.x + 0.5, vertex.z / terrain_size.y + 0.5) * 12.0)
	surface.add_vertex(vertex)


func _add_water_vertex(surface: SurfaceTool, vertex: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv * Vector2(2.0, 12.0))
	surface.add_vertex(vertex)
