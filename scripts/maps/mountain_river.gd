@tool
extends Node3D
## Builds the island, both channels and their matching water volumes.

const HALF_LENGTH := 210
const HALF_WIDTH := 180
const PIT_GRID_EDGE := 42
const BANK_GRID_EDGE := 96
const ISLAND_GRID_END := 99
const WATER_SEGMENT_LENGTH := 3
const ISLAND_TIP := 88.0
const PIT_RIM_WIDTH := 1.75
# Cliff-side pools: center z, half length, half width, depth in meters.
const PITS := [
	Vector4(-65.0, 9.0, 4.4, 5.2),
	Vector4(-36.0, 10.0, 5.2, 6.1),
	Vector4(2.0, 17.0, 6.3, 8.0),
	Vector4(38.0, 10.5, 5.3, 6.6),
	Vector4(66.0, 8.0, 4.2, 5.6),
]
const TREE_SCENE := preload("res://scenes/environment/tree.tscn")
const ROCK_SCENE := preload("res://scenes/environment/rock.tscn")

@export var land_material: Material
@export var water_material: Material

@onready var terrain: MeshInstance3D = $Terrain
@onready var terrain_collision: CollisionShape3D = $TerrainBody/CollisionShape3D
@onready var water: MeshInstance3D = $Water
@onready var water_area: Area3D = $WaterArea

var relief := FastNoiseLite.new()


func _ready() -> void:
	relief.seed = 6347
	relief.frequency = 0.075
	relief.fractal_octaves = 4
	_build_land()
	_build_water()
	_place_scenery()
	var spawn := $PlayerSpawn as Marker3D
	var z := spawn.position.z
	var edges := _channel_edges(z)
	var x := lerpf(edges.y, edges.z, 0.44)
	spawn.position = Vector3(x, _height_at(x, z) + 1.1, z)


func _channel_edges(z: float) -> Vector4:
	# One broad bend sets the course, with smaller variations along each bank.
	var bend := 59.0 * exp(-pow((z + 16.0) / 108.0, 2.0))
	var center := bend - 29.0 + z * 0.058
	var taper := maxf(0.0, 1.0 - pow(z / ISLAND_TIP, 2.0))
	var island_center := center + taper * (2.5 * sin(z * 0.034) - 2.0)
	var island_width := taper * (13.5 + 2.2 * sin(z * 0.047 + 0.7))
	var cliff_edge := island_center - island_width
	var marsh_edge := island_center + island_width * 0.82
	var deep_width := 42.0 + 4.0 * sin(z * 0.044) + 1.2 * sin(z * 0.14)
	var shallow_width := 40.0 + 5.0 * sin(z * 0.039 + 0.45) + 1.4 * sin(z * 0.12 + 0.3)
	return Vector4(cliff_edge - deep_width, cliff_edge, marsh_edge, marsh_edge + shallow_width)


func _height_at(x: float, z: float) -> float:
	var edge := _channel_edges(z)
	var noise := relief.get_noise_2d(x, z)
	if x < edge.x:
		var distance := edge.x - x
		var cliff := smoothstep(0.0, 5.5, distance) * (8.5 + 2.3 * sin(z * 0.17))
		var ridge := smoothstep(2.0, 68.0, distance) * (43.0 + 14.0 * sin(z * 0.037 + 0.8))
		var crest := 17.0 * exp(-pow((z + 83.0) / 37.0, 2.0)) + 11.0 * exp(-pow((z - 65.0) / 25.0, 2.0))
		return cliff + ridge + (noise * 2.4 + crest) * smoothstep(1.0, 19.0, distance)
	if x > edge.w:
		var distance := x - edge.w
		var marsh := 0.23 + noise * 0.16
		var pools := smoothstep(0.29, 0.60, relief.get_noise_2d(x + 76.0, z - 11.0)) * (1.0 - smoothstep(13.0, 29.0, distance))
		var field := smoothstep(13.0, 48.0, distance)
		return smoothstep(0.0, 2.0, distance) * lerpf(marsh - pools * 0.65, 1.8 + noise * 0.55 + 1.2 * sin(z * 0.036) * sin(distance * 0.036), field)
	if edge.z > edge.y and x >= edge.y and x <= edge.z:
		var distance := minf(x - edge.y, edge.z - x)
		return smoothstep(0.0, 3.8, distance) * (1.05 + noise * 0.45)

	var from_island := x - (edge.y if x < edge.y else edge.z)
	var from_outer_bank := minf(x - edge.x, edge.w - x)
	var joined := smoothstep(ISLAND_TIP, ISLAND_TIP + 24.0, absf(z))
	var inner_distance := absf(from_island)
	var depth: float
	if from_island < 0.0:
		depth = _cliff_channel_depth(inner_distance, x - edge.x, z)
	else:
		depth = 1.0 + 0.5 * sin(z * 0.25 + x * 0.33)

	# The inner banks disappear at the tips. The joined channel has a central bed.
	var island_bank := smoothstep(0.0, 2.0, inner_distance)
	var divided_depth := depth * island_bank
	var joined_depth := lerpf(4.0, 3.0, smoothstep(-34.0, 34.0, z))
	joined_depth *= lerpf(0.76, 1.0, smoothstep(4.0, 24.0, from_outer_bank))
	return -lerpf(divided_depth, joined_depth, joined) * smoothstep(0.0, 2.0, from_outer_bank)


func _cliff_channel_depth(from_island: float, from_cliff: float, z: float) -> float:
	var shelf_depth := 2.0 + 0.5 * smoothstep(-18.0, 47.0, z)
	var shelf_edge := 9.0 + 1.8 * sin(z * 0.072 + 0.4)
	var depth := lerpf(shelf_depth, 3.5, smoothstep(shelf_edge, shelf_edge + 2.1, from_island))

	# Follow the foot of the cliff with a trough that is deepest at the main bend.
	var trough := smoothstep(0.0, 3.0, from_cliff) * (1.0 - smoothstep(13.5, 16.0, from_cliff))
	var bend := 1.0 - smoothstep(24.0, 42.0, absf(z - 2.0))
	depth = lerpf(depth, 4.1 + 1.7 * bend, trough)
	var pool_center := 8.0 + 1.3 * sin(z * 0.052)
	for pit: Vector4 in PITS:
		var axes := Vector2(pit.y, pit.z)
		var offset := Vector2(z - pit.x, from_cliff - pool_center)
		var radial := (offset / axes).length()
		var inner_radial := (offset / (axes - Vector2.ONE * PIT_RIM_WIDTH)).length()
		var cut := (1.0 - radial) / maxf(inner_radial - radial, 0.001)
		depth = maxf(depth, lerpf(depth, pit.w, smoothstep(0.0, 1.0, cut)))
	return depth


func _build_land() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(land_material)
	var x_samples := PackedFloat32Array()
	x_samples.append_array(PackedFloat32Array(range(-HALF_WIDTH, -BANK_GRID_EDGE, 6)))
	x_samples.append_array(PackedFloat32Array(range(-BANK_GRID_EDGE, -PIT_GRID_EDGE, 2)))
	x_samples.append_array(PackedFloat32Array(range(-PIT_GRID_EDGE, PIT_GRID_EDGE)))
	x_samples.append_array(PackedFloat32Array(range(PIT_GRID_EDGE, BANK_GRID_EDGE, 2)))
	x_samples.append_array(PackedFloat32Array(range(BANK_GRID_EDGE, HALF_WIDTH + 1, 6)))
	var z_samples := PackedFloat32Array(range(-HALF_LENGTH, -ISLAND_GRID_END, 3))
	z_samples.append_array(PackedFloat32Array(range(-ISLAND_GRID_END, ISLAND_GRID_END)))
	z_samples.append_array(PackedFloat32Array(range(ISLAND_GRID_END, HALF_LENGTH + 1, 3)))

	# Keep meter spacing around the island and pits, with wider cells in the distance.
	var stride := x_samples.size()
	for z in z_samples:
		for x in x_samples:
			surface.add_vertex(Vector3(x, _height_at(x, z), z))
	for row in range(z_samples.size() - 1):
		for column in range(stride - 1):
			var a := row * stride + column
			var b := a + stride
			surface.add_index(a)
			surface.add_index(a + 1)
			surface.add_index(b + 1)
			surface.add_index(a)
			surface.add_index(b + 1)
			surface.add_index(b)
	surface.generate_normals()
	terrain.mesh = surface.commit()
	terrain_collision.shape = terrain.mesh.create_trimesh_shape()


func _build_water() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(water_material)
	for side in range(2):
		for segment_start in range(-HALF_LENGTH, HALF_LENGTH, WATER_SEGMENT_LENGTH):
			var z0 := float(segment_start)
			var z1 := minf(z0 + WATER_SEGMENT_LENGTH, HALF_LENGTH)
			var edge0 := _channel_edges(z0)
			var edge1 := _channel_edges(z1)
			var start := Vector2(edge0.x, edge1.x) if side == 0 else Vector2(edge0.z, edge1.z)
			var end := Vector2(edge0.y, edge1.y) if side == 0 else Vector2(edge0.w, edge1.w)
			var visible_start := start - Vector2.ONE * 0.65 if side == 0 else start
			var visible_end := end if side == 0 else end + Vector2.ONE * 0.65
			_add_water_strip(surface, visible_start, visible_end, z0, z1)
			_add_water_volume(start, end, z0, z1, 8.2 if side == 0 else 4.2)
	surface.generate_normals()
	water.mesh = surface.commit()


func _add_water_strip(surface: SurfaceTool, start: Vector2, end: Vector2, z0: float, z1: float) -> void:
	const SLICES := 28
	for column in range(SLICES):
		var left := float(column) / SLICES
		var right := float(column + 1) / SLICES
		var a := Vector3(lerpf(start.x, end.x, left), 0.0, z0)
		var b := Vector3(lerpf(start.x, end.x, right), 0.0, z0)
		var c := Vector3(lerpf(start.y, end.y, right), 0.0, z1)
		var d := Vector3(lerpf(start.y, end.y, left), 0.0, z1)
		for point: Vector3 in [a, b, c, a, c, d]:
			var depth := clampf(-_height_at(point.x, point.z) / 8.0, 0.0, 1.0)
			surface.set_color(Color(depth, 0.0, 0.0))
			surface.add_vertex(point)


func _add_water_volume(start: Vector2, end: Vector2, z0: float, z1: float, depth: float) -> void:
	var points := PackedVector3Array()
	for y: float in [0.0, -depth]:
		points.append(Vector3(start.x, y, z0))
		points.append(Vector3(end.x, y, z0))
		points.append(Vector3(start.y, y, z1))
		points.append(Vector3(end.y, y, z1))
	var prism := ConvexPolygonShape3D.new()
	prism.points = points
	var first_shape := $WaterArea/CollisionShape3D as CollisionShape3D
	if first_shape.shape == null:
		first_shape.shape = prism
	else:
		var collision := CollisionShape3D.new()
		collision.shape = prism
		water_area.add_child(collision)


func _place_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 993
	for i in range(30):
		var z := rng.randf_range(-HALF_LENGTH + 4, HALF_LENGTH - 4)
		var edge := _channel_edges(z)
		var x := edge.x - rng.randf_range(3.0, 15.0)
		_place_prop(TREE_SCENE, x, z, rng.randf_range(0.65, 1.15), rng.randf() * TAU)
	for i in range(18):
		var z := rng.randf_range(-HALF_LENGTH + 4, HALF_LENGTH - 4)
		var edge := _channel_edges(z)
		var x := edge.x - rng.randf_range(0.6, 8.0)
		_place_prop(ROCK_SCENE, x, z, rng.randf_range(1.0, 2.7), rng.randf() * TAU)
	for z in [-68.0, -49.0, -38.0, -21.0, -8.0, 14.0, 22.0, 48.0, 55.0, 70.0]:
		var edge := _channel_edges(z)
		var x := lerpf(edge.y, edge.z, rng.randf_range(0.29, 0.71))
		_place_prop(TREE_SCENE, x, z, rng.randf_range(0.72, 1.07), rng.randf() * TAU)
	_build_reeds(rng)


func _place_prop(scene: PackedScene, x: float, z: float, size: float, angle: float) -> void:
	var prop := scene.instantiate() as Node3D
	prop.position = Vector3(x, _height_at(x, z) - 0.13, z)
	prop.scale = Vector3.ONE * size
	prop.rotation.y = angle
	$Scenery.add_child(prop)


func _build_reeds(rng: RandomNumberGenerator) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.47, 0.48, 0.24)
	var spear := PrismMesh.new()
	spear.size = Vector3(0.13, 1.0, 0.035)
	spear.material = material
	var reeds := MultiMesh.new()
	reeds.transform_format = MultiMesh.TRANSFORM_3D
	reeds.mesh = spear
	const CLUMPS := 94
	const STEMS := 8
	reeds.instance_count = CLUMPS * STEMS
	for clump in range(CLUMPS):
		var z := rng.randf_range(-HALF_LENGTH + 4, HALF_LENGTH - 4)
		var x := _channel_edges(z).w + rng.randf_range(0.1, 11.0)
		for stem in range(STEMS):
			var position_x := x + rng.randf_range(-0.65, 0.65)
			var position_z := z + rng.randf_range(-0.65, 0.65)
			var height := rng.randf_range(0.48, 1.18)
			var ground := _height_at(position_x, position_z)
			var basis := Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.28, 0.28)))
			basis = basis.scaled_local(Vector3(1.0, height, 1.0))
			var origin := Vector3(position_x, maxf(ground, -0.22) + height * 0.43, position_z)
			reeds.set_instance_transform(clump * STEMS + stem, Transform3D(basis, origin))
	$Scenery/Reeds.multimesh = reeds
