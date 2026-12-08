extends Area2D

@export var speed: float = 300.0
@export var damage: float = 10.0
@export var max_distance: float = 900.0

var direction: Vector2 = Vector2.ZERO
var distance_travelled: float = 0.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func launch(flight_direction: Vector2) -> void:
	direction = flight_direction.normalized()


func _process(delta: float) -> void:
	if direction.is_zero_approx():
		return

	var movement := direction * speed * delta
	global_position += movement
	distance_travelled += movement.length()

	if distance_travelled >= max_distance:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_hitbox"):
		return

	var character := area.get_parent()
	if is_instance_valid(character) and character.has_method("take_damage"):
		character.call("take_damage", damage)
	queue_free()
