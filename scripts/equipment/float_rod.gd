extends Node3D


@export var stiffness: float = 65.0
@export var damping: float = 9.0
@export_range(0.0, 30.0) var max_bend_degrees: float = 15.0

@onready var tip_pivot: Node3D = $TipPivot

var previous_direction: Vector3
var bend := Vector2.ZERO
var bend_speed := Vector2.ZERO


func _ready() -> void:
	previous_direction = global_transform.basis.y.normalized()


func _physics_process(delta: float) -> void:
	var rod_basis := global_transform.basis.orthonormalized()
	
	# Куда смотрела удочка на прошлом шаге, относительно рукояти сейчас
	var old_local_direction := rod_basis.inverse() * previous_direction
	previous_direction = rod_basis.y
	
	# Ось Y идет вдоль стержня. Изгибаем его по двум другим осям
	bend += Vector2(old_local_direction.z, -old_local_direction.x)
	bend_speed += (-stiffness * bend - damping * bend_speed) * delta
	bend += bend_speed * delta
	bend = bend.limit_length(deg_to_rad(max_bend_degrees))
	
	tip_pivot.rotation = Vector3(bend.x, 0.0, bend.y)
