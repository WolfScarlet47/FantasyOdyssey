extends "res://assets/Scenaries/enemy_base.gd"

@export var stop_distance: float = 22.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.visible:
		return

	var distance := global_position.distance_to(target.global_position)
	if distance <= stop_distance:
		return

	var direction := _get_target_direction()
	global_position += direction * movement_speed * delta
	_keep_inside_map()
