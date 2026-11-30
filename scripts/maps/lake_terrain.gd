@tool
extends Node3D

## Builds a deterministic low-poly terrain with a shallow, sloped lake bed.
## The generated mesh and its collision always share the same geometry.

@export var terrain_size := Vector2(90.0, 70.0)
@export_range(8, 128, 1) var resolution: int = 48
@export var lake_radius := Vector2(25.0, 17.0)
@export_range(0.5, 8.0, 0.1) var lake_depth: float = 3.2
@export var terrain_material: Material

@onready var terrain_mesh: MeshInstance3D = $TerrainMesh
@onready var terrain_collision: CollisionShape3D = $TerrainBody/CollisionShape3D


func _ready() -> void:
	_build_terrain()


func _build_terrain() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 1847
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.45

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if terrain_material != null:
		surface.set_material(terrain_material)

	for z_index in range(resolution):
		for x_index in range(resolution):
			var p00 := _terrain_point(x_index, z_index, noise)
			var p10 := _terrain_point(x_index + 1, z_index, noise)
			var p01 := _terrain_point(x_index, z_index + 1, noise)
			var p11 := _terrain_point(x_index + 1, z_index + 1, noise)

			_add_vertex(surface, p00)
			_add_vertex(surface, p01)
			_add_vertex(surface, p11)

			_add_vertex(surface, p00)
			_add_vertex(surface, p11)
			_add_vertex(surface, p10)

	surface.generate_normals()
	surface.index()
	var mesh := surface.commit()
	terrain_mesh.mesh = mesh
	var collision_shape := mesh.create_trimesh_shape()
	# Concave terrain faces can otherwise reject collisions from one winding side.
	# Back-face collision keeps the generated ground reliable for the player.
	collision_shape.backface_collision = true
	terrain_collision.shape = collision_shape


func _terrain_point(x_index: int, z_index: int, noise: FastNoiseLite) -> Vector3:
	var x_ratio := float(x_index) / float(resolution)
	var z_ratio := float(z_index) / float(resolution)
	var x := lerpf(-terrain_size.x * 0.5, terrain_size.x * 0.5, x_ratio)
	var z := lerpf(-terrain_size.y * 0.5, terrain_size.y * 0.5, z_ratio)

	# Slightly distort the ellipse so the shoreline does not look geometric.
	var shoreline_noise := noise.get_noise_2d(x * 1.7, z * 1.7) * 0.06
	var lake_distance := sqrt(
		pow(x / lake_radius.x, 2.0) + pow(z / lake_radius.y, 2.0)
	) + shoreline_noise

	var height: float
	if lake_distance < 0.68:
		height = -lake_depth
	elif lake_distance < 1.0:
		var bank_blend := smoothstep(0.68, 1.0, lake_distance)
		height = lerpf(-lake_depth, 0.12, bank_blend)
	else:
		var rolling_ground := noise.get_noise_2d(x, z) * 0.75
		var raised_edge := clampf((lake_distance - 1.0) * 0.22, 0.0, 1.1)
		height = 0.12 + rolling_ground + raised_edge

	return Vector3(x, height, z)


func _add_vertex(surface: SurfaceTool, vertex: Vector3) -> void:
	var uv := Vector2(
		(vertex.x / terrain_size.x) + 0.5,
		(vertex.z / terrain_size.y) + 0.5
	) * 8.0
	surface.set_uv(uv)
	surface.add_vertex(vertex)
