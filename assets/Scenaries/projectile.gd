extends Area2D

@export var speed: float = 500.0
@export var damage: float = 50.0
@export var max_distance: float = 250.0
var lifesteal_percent: float = 0.0
var direction: Vector2 = Vector2.ZERO
var distance_travelled: float = 0.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	var points := PackedVector2Array()
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		points.append(Vector2(cos(angle), sin(angle)) * 6.0)
	$Visual.polygon = points

func _process(delta: float) -> void:
	if direction.is_zero_approx():
		return
	var movement := direction * speed * delta
	global_position += movement
	distance_travelled += movement.length()
	if distance_travelled >= max_distance:
		queue_free()

func launch(flight_direction: Vector2) -> void:
	direction = flight_direction.normalized()

func _on_area_entered(area: Area2D) -> void:
	var enemy := area.get_parent()
	if is_instance_valid(enemy) and enemy.is_in_group("enemies") and enemy.has_method("take_damage"):
		enemy.call("take_damage", damage)
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty() and lifesteal_percent > 0.0:
			players[0].call("heal", damage * lifesteal_percent)
		queue_free()
