extends "res://assets/Scenaries/enemy_base.gd"

@export var stop_distance: float = 22.0


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target) or not target.visible:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var distance := global_position.distance_to(target.global_position)
	if distance <= stop_distance:
		velocity = Vector2.ZERO
		try_melee_attack(true)
	else:
		velocity = _get_target_direction() * movement_speed

	move_and_slide()
	_keep_inside_map()
