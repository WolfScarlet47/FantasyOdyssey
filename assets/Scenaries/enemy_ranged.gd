extends "res://assets/Scenaries/enemy_base.gd"

const FIREBALL_SCENE: PackedScene = preload("res://assets/Scenaries/fireball.tscn")

@export var preferred_distance: float = 220.0
@export var attack_range: float = 360.0
@export var fire_interval: float = 2.2

var fire_cooldown_remaining: float = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	fire_cooldown_remaining = maxf(0.0, fire_cooldown_remaining - delta)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target) or not target.visible:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var distance := global_position.distance_to(target.global_position)

	# El chamán solo avanza; nunca retrocede cuando el jugador se acerca.
	if distance > preferred_distance:
		velocity = _get_target_direction() * movement_speed
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	_keep_inside_map()

	# Dispara inmediatamente al entrar en rango y después respeta el cooldown.
	if distance <= attack_range and fire_cooldown_remaining <= 0.0:
		_launch_fireball()
		fire_cooldown_remaining = fire_interval


func _launch_fireball() -> void:
	if not is_instance_valid(target) or not target.visible:
		return

	var fireball := FIREBALL_SCENE.instantiate() as Area2D
	fireball.set("damage", attack_damage)
	get_parent().add_child(fireball)
	fireball.global_position = global_position
	fireball.call("launch", global_position.direction_to(target.global_position))
