extends RigidBody3D
class_name Bobber

signal bite_started    # событие, о котором позже сможет узнать игрок
signal line_broken     # обрыв лески

# Состояния рыбалки
enum FishingState {
	FLYING,     # поплавок летит или находится вне воды
	WAITING,    # находится в воде и ждёт рыбу
	BITE,       # рыба клюнула
	HOOKED     # рыба поймана
}


@export var buoyancy_strength: float = 18.0   # сила выталкивающая поплывок вверх
@export var submerged_depth: float = 0.25     # глубина, на которой сила достигает максимума
@export var water_linear_damp: float = 4.0    # сопротивление воды движению
@export var water_angular_damp: float = 3.0   # сопротивление вращению
# Настройки рыбалки
@export var min_bite_delay: float = 2.0
@export var max_bite_delay: float = 6.0
@export var bite_pull_speed: float = 2.5
@export var bite_window_duration: float = 1.5   # Длительность поклевки
# Леска
@export var line_stiffness: float = 20.0       # насколько сильно леска возвращает поплавок
@export var line_damping: float = 10.0          # гашение колебаний
@export var minimum_line_length: float = 1.5
@export var end_cushion_distance: float = 0.55
@export var fish_force_per_kg: float = 2.2
@export var maximum_fish_force: float = 32.0
@export var line_break_delay: float = 0.35

@onready var bite_timer: Timer = $BiteTimer
@onready var line_visual: MeshInstance3D = $LineVisual


var line_anchor: Node3D                 # точка, к которой привязана леска
var line_data: LineData                 # экипированный вид лески
var released_line_length: float = 0.0   # выпущенная длина
var current_tension: float = 0.0        # текущее натяжение

var is_in_water: bool = false
var water_surface_y: float = 0.0	

var default_linear_damp: float
var defaul_angular_damp: float 

var fishing_state: FishingState = FishingState.FLYING

var line_mesh: ImmediateMesh
var line_material: StandardMaterial3D

var hooked_fish: FishData = null
var hooked_fish_weight: float = 0.0

var overload_time: float = 0.0
var fight_time: float = 0.0


func _ready() -> void:
	default_linear_damp = linear_damp
	defaul_angular_damp = angular_damp
	bite_timer.timeout.connect(_on_bite_timer_timeout)
	setup_line_visual()


func _process(delta: float) -> void:
	update_line_visual()


func _physics_process(delta: float) -> void:
	apply_buoyancy()
	if is_fish_hooked():
		apply_fish_resistance(delta)
	apply_line_tension(delta)
	
	
func enter_water(surface_y: float) -> void:
	is_in_water = true
	water_surface_y = surface_y
	
	linear_damp = water_linear_damp
	angular_damp = water_angular_damp
	
	# Управляем рыбалкой
	fishing_state = FishingState.WAITING
	var bite_delay = randf_range(min_bite_delay, max_bite_delay)
	bite_timer.start(bite_delay)
	

func exit_water() -> void:
	is_in_water = false
	
	linear_damp = default_linear_damp
	angular_damp = defaul_angular_damp
	
	# Выключаем рыбалку
	bite_timer.stop()
	if fishing_state != FishingState.HOOKED:
		fishing_state = FishingState.FLYING
	
	
# Обработчик таймера
func _on_bite_timer_timeout() -> void:
	match fishing_state:
		FishingState.WAITING:
			start_bite()
		FishingState.BITE:
			miss_bite()


# Функция поклевки
func start_bite() -> void:
	if not is_in_water:
		return
	hooked_fish = FishCatalog.get_random_fish()
	hooked_fish_weight = randf_range(hooked_fish.min_weight_kg, hooked_fish.max_weight_kg)
	
	fishing_state = FishingState.BITE
	sleeping = false
	apply_central_impulse(Vector3.DOWN * bite_pull_speed)
	
	bite_started.emit()
	print("Поклевка: %s — %.2f кг" % [hooked_fish.display_name, hooked_fish_weight])
	bite_timer.start(bite_window_duration)


# Функция неудачной подсечки рыбы
func miss_bite() -> void:
	print("Рыба сорвалась!")
	fishing_state = FishingState.WAITING
	hooked_fish = null
	hooked_fish_weight = 0.0
	var next_bite_delay := randf_range(min_bite_delay, max_bite_delay)
	bite_timer.start(next_bite_delay)
	

# Проверка - клюет ли рыба прямо сейчас
func try_hook() -> bool:
	if fishing_state != FishingState.BITE:
		return false
	bite_timer.stop()
	fishing_state = FishingState.HOOKED
	sleeping = false
	print("Успешная подсечка")
	return true


func is_fish_hooked() -> bool:
	return fishing_state == FishingState.HOOKED


# Установка лески
func setup_line(anchor: Node3D, equipped_line: LineData, requested_length: float) -> void:
	line_anchor = anchor
	line_data = equipped_line
	released_line_length = minf(requested_length, equipped_line.length_m)
	

# Функция плавучести
func apply_buoyancy() -> void:
	if not is_in_water:
		return
	var depth := water_surface_y - global_position.y
	if depth <= 0.0:
		return
	var submerged_amount := clampf(depth / submerged_depth, 0.0, 1.0)
	apply_central_force(Vector3.UP * buoyancy_strength * submerged_amount)


# Функция натяжения нити
func apply_line_tension(delta: float) -> void:
	if line_anchor == null or line_data == null:
		current_tension = 0.0
		overload_time = 0.0
		return
		
	var distance := global_position.distance_to(line_anchor.global_position)

	var pull_direction := global_position.direction_to(line_anchor.global_position)
	
	var breaking_force := line_data.breaking_strength_kg * 9.81
	
	# Леска начинает плавно гасить скорость незадолго до конца.
	var cushion_start := maxf(released_line_length - end_cushion_distance, 0.0)
	var cushion := smoothstep(cushion_start, released_line_length, distance)
	var outward_speed := maxf(-linear_velocity.dot(pull_direction), 0.0)
	
	# Ограничиваем торможение, чтобы конец заброса не создавал мгновенный огромный скачок нагрузки.
	var damping_tension := minf(outward_speed * line_damping * cushion, breaking_force * 0.65)
	var stretch := maxf(distance - released_line_length, 0.0)
	var maximum_stretch := maxf(released_line_length * line_data.elasticity, 0.05)
	var elastic_stiffness := maxf(line_stiffness, breaking_force / maximum_stretch)
	var spring_tension := stretch * elastic_stiffness
	current_tension = spring_tension + damping_tension
	apply_central_force(pull_direction * current_tension)
	
	if current_tension > breaking_force:
		var overload_ratio := current_tension / breaking_force
		overload_time += delta * line_break_delay
		
		if overload_time >= line_break_delay:
			break_line()
	else:
		overload_time = maxf(overload_time - delta * 2.0, 0.0)


func reel_in(amount: float) -> void:
	released_line_length = maxf(minimum_line_length, released_line_length - amount)


# Функция обрыва лески
func break_line() -> void:
	line_anchor = null
	current_tension = 0.0
	overload_time = 0.0
	bite_timer.stop()
	fishing_state = FishingState.FLYING
	line_visual.hide()
	line_broken.emit()

# Отображение лески
func setup_line_visual() -> void:
	line_mesh = ImmediateMesh.new()
	line_visual.mesh = line_mesh
	
	line_material = StandardMaterial3D.new()
	line_material.shading_mode = (BaseMaterial3D.SHADING_MODE_UNSHADED)
	line_material.albedo_color = Color(0.85, 0.9, 0.85, 1.0)
	line_visual.hide()


# Обновление лески
func update_line_visual() -> void:
	if line_anchor == null:
		line_visual.hide()
		return
	
	var tip := line_anchor.global_position
	var bobber := global_position
	var distance := tip.distance_to(bobber)
	var slack := maxf(released_line_length - distance, 0.0)
	var sag := minf(slack * 0.4, 0.20)
	
	line_visual.show()
	line_mesh.clear_surfaces()
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, line_material)

	var segments := 16
	for i in range(segments + 1):
		var t := float(i) / segments
		var point := tip.lerp(bobber, t)
		point.y -= sag * 4.0 * t * (1.0 - t)
		line_mesh.surface_add_vertex(line_visual.to_local(point))
	line_mesh.surface_end()


# Расчет нагрузки на леску
func get_tension_ratio() -> float:
	if line_data == null:
		return 0.0
	var breaking_force := (line_data.breaking_strength_kg * 9.81)
	if breaking_force <= 0.0:
		return 0.0
	return current_tension / breaking_force

# Функция сопротивления рыбы
func apply_fish_resistance(delta: float) -> void:
	if not is_in_water or line_anchor == null:
		return
	fight_time += delta
	var away_from_player := global_position - line_anchor.global_position
	away_from_player.y = 0.0
	if away_from_player.length_squared() < 0.001:
		return
	away_from_player = away_from_player.normalized()
	
	var sideways := Vector3(-away_from_player.z, 0.0, away_from_player.x)
	var movement := sin(fight_time * 2.0)
	var direction := (away_from_player + sideways * movement * 0.55 + Vector3.DOWN * 0.15).normalized()
	var resistance := minf(hooked_fish_weight * fish_force_per_kg, maximum_fish_force)
	apply_central_force(direction * resistance)


func get_tension_force() -> float:
	return current_tension
