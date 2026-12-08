extends "res://assets/Scenaries/enemy_base.gd"

const FIREBALL_SCENE: PackedScene = preload("res://assets/Scenaries/fireball.tscn")

@export var preferred_distance: float = 360.0
@export var minimum_distance: float = 230.0
@export var fire_interval: float = 2.2

var fire_timer: Timer


func _ready() -> void:
	super._ready()
	fire_timer = Timer.new()
	fire_timer.wait_time = fire_interval
	fire_timer.timeout.connect(_launch_fireball)
	add_child(fire_timer)
	fire_timer.start()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.visible:
		return

	var distance := global_position.distance_to(target.global_position)
	var direction := _get_target_direction()

	if distance > preferred_distance:
		global_position += direction * movement_speed * delta
	elif distance < minimum_distance:
		global_position -= direction * movement_speed * delta

	_keep_inside_map()


func _launch_fireball() -> void:
	if not is_instance_valid(target) or not target.visible:
		return

	var fireball := FIREBALL_SCENE.instantiate() as Area2D
	get_parent().add_child(fireball)
	fireball.global_position = global_position
	fireball.launch(global_position.direction_to(target.global_position))
