extends AnimatedSprite2D

signal died

const MAP_SIZE: Vector2 = Vector2(2160.0, 1440.0)
const EDGE_MARGIN: float = 32.0
const PROJECTILE_SCENE: PackedScene = preload("res://assets/Scenaries/projectile.tscn")

var max_health: float = 1000.0
var health: float = 1000.0
var movement_speed: float = 250.0
var attack_damage: float = 50.0
var attack_interval: float = 0.5
var attack_range: float = 250.0
var lifesteal_percent: float = 0.0
var health_bar: TextureProgressBar
var attack_timer: Timer
var is_dead: bool = false

func _ready() -> void:
	add_to_group("player")
	health_bar = get_node("../HealthHUD/HealthBar") as TextureProgressBar
	health_bar.max_value = max_health
	$DamageArea.collision_layer = 1
	$DamageArea.add_to_group("player_hitbox")
	_update_health_bar()
	attack_timer = Timer.new()
	attack_timer.wait_time = attack_interval
	attack_timer.timeout.connect(_shoot)
	add_child(attack_timer)
	attack_timer.start()

func _process(delta: float) -> void:
	if is_dead:
		return
	var direction := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	).normalized()
	position += direction * movement_speed * delta
	position.x = clampf(position.x, EDGE_MARGIN, MAP_SIZE.x - EDGE_MARGIN)
	position.y = clampf(position.y, EDGE_MARGIN, MAP_SIZE.y - EDGE_MARGIN)

func take_damage(amount: float) -> void:
	if is_dead:
		return
	health = maxf(0.0, health - amount)
	_update_health_bar()
	if health <= 0.0:
		is_dead = true
		visible = false
		$DamageArea.set_deferred("monitoring", false)
		$DamageArea.set_deferred("monitorable", false)
		attack_timer.stop()
		died.emit()

func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	health = minf(max_health, health + amount)
	_update_health_bar()

func apply_upgrade(upgrade_id: String) -> void:
	match upgrade_id:
		"health":
			max_health += 100.0
			health += 100.0
		"damage":
			attack_damage += 25.0
		"speed":
			movement_speed += 25.0
		"haste":
			attack_interval = maxf(0.1, attack_interval - 0.5)
			attack_timer.wait_time = attack_interval
			attack_timer.start()
		"range":
			attack_range += 50.0
		"vampirism":
			lifesteal_percent += 0.05
	_update_health_bar()

func _shoot() -> void:
	if is_dead or not visible:
		return
	var nearest_enemy: Node2D
	var nearest_distance := attack_range
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not is_instance_valid(enemy):
			continue
		var distance := global_position.distance_to(enemy.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy
	if not is_instance_valid(nearest_enemy):
		return
	var projectile := PROJECTILE_SCENE.instantiate() as Area2D
	projectile.set("damage", attack_damage)
	projectile.set("lifesteal_percent", lifesteal_percent)
	projectile.set("max_distance", attack_range + 50.0)
	get_parent().add_child(projectile)
	projectile.global_position = global_position
	projectile.call("launch", global_position.direction_to(nearest_enemy.global_position))

func _update_health_bar() -> void:
	if is_instance_valid(health_bar):
		health_bar.max_value = max_health
		health_bar.value = health
