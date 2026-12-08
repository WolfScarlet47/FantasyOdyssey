extends Area2D

@export var enemy_id: String = "goblin"
@export var target_path: NodePath = NodePath("../Character")
@export var max_health: float = 100.0
@export var movement_speed: float = 200.0

const MAP_SIZE: Vector2 = Vector2(2160.0, 1440.0)
const EDGE_MARGIN: float = 32.0
const ENEMY_DATA = preload("res://assets/Scenaries/enemy_data.gd")

var health: float
var target: Node2D


func _ready() -> void:
	add_to_group("enemies")
	target = get_node_or_null(target_path) as Node2D

	var stats: Dictionary = ENEMY_DATA.get_enemy_data(enemy_id)
	max_health = float(stats.get("health", max_health))
	movement_speed = float(stats.get("speed", movement_speed))
	health = max_health

	if target == null:
		push_warning("EnemyBase: no se encontró el objetivo en target_path.")

	var animated_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if animated_sprite != null:
		animated_sprite.play("default")


func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		queue_free()


func _get_target_direction() -> Vector2:
	if not is_instance_valid(target) or not target.visible:
		return Vector2.ZERO
	return global_position.direction_to(target.global_position)


func _keep_inside_map() -> void:
	global_position.x = clampf(global_position.x, EDGE_MARGIN, MAP_SIZE.x - EDGE_MARGIN)
	global_position.y = clampf(global_position.y, EDGE_MARGIN, MAP_SIZE.y - EDGE_MARGIN)
