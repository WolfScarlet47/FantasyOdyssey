extends Node

signal upgrade_selection_requested(wave_number: int)
signal boss_fight_ready
signal boss_defeated

const TOTAL_WAVES: int = 10
const MAX_ENEMIES_ON_SCREEN: int = 25
const MAP_SIZE: Vector2 = Vector2(2160.0, 1440.0)
const EDGE_MARGIN: float = 32.0
const SPAWN_DISTANCE_MIN: float = 500.0
const SPAWN_DISTANCE_MAX: float = 750.0
const MIN_ENEMY_SEPARATION: float = 64.0

@export var spawn_interval: float = 0.8
@export var player_path: NodePath = NodePath("../Character")
@export var counter_path: NodePath = NodePath("../HealthHUD/WaveCounter")

const ENEMY_SCENES: Dictionary = {
	"goblin": preload("res://assets/Scenaries/enemy_goblin.tscn"),
	"goblinDagger": preload("res://assets/Scenaries/enemy_goblin_dagger.tscn"),
	"slime": preload("res://assets/Scenaries/enemy_slime.tscn"),
	"goblinChaman": preload("res://assets/Scenaries/enemy_goblin_chaman.tscn"),
	"orc": preload("res://assets/Scenaries/enemy_orc.tscn")
}
const BOSS_SCENE: PackedScene = preload("res://assets/Scenaries/enemy_ogre.tscn")

const WAVE_COMPOSITIONS: Array[Dictionary] = [
	{"goblin": 10},
	{"goblin": 14, "goblinDagger": 6},
	{"goblin": 10, "goblinDagger": 8, "slime": 12},
	{"goblin": 10, "goblinDagger": 8, "slime": 12, "goblinChaman": 10},
	{"goblin": 10, "goblinDagger": 8, "slime": 12, "goblinChaman": 10, "orc": 10},
	{"goblin": 10, "goblinDagger": 10, "slime": 14, "goblinChaman": 12, "orc": 14},
	{"goblin": 12, "goblinDagger": 12, "slime": 14, "goblinChaman": 14, "orc": 18},
	{"goblin": 14, "goblinDagger": 14, "slime": 16, "goblinChaman": 16, "orc": 20},
	{"goblin": 16, "goblinDagger": 16, "slime": 18, "goblinChaman": 16, "orc": 24},
	{"goblin": 18, "goblinDagger": 18, "slime": 20, "goblinChaman": 18, "orc": 26}
]

var player: Node2D
var counter: Label
var spawn_timer: Timer
var random_generator := RandomNumberGenerator.new()
var spawn_queue: Array[String] = []
var current_wave: int = 1
var enemies_in_wave: int = 10
var enemies_spawned: int = 0
var waiting_for_upgrade: bool = false
var boss_phase_started: bool = false

func _ready() -> void:
	player = get_node_or_null(player_path) as Node2D
	counter = get_node_or_null(counter_path) as Label
	random_generator.randomize()
	if player == null or counter == null:
		push_error("WaveManager: faltan referencias al jugador o al contador.")
		return
	_prepare_wave()
	spawn_timer = Timer.new()
	spawn_timer.wait_time = _get_spawn_interval()
	spawn_timer.timeout.connect(_spawn_next_enemy)
	add_child(spawn_timer)
	spawn_timer.start()
	_update_counter()

func _process(_delta: float) -> void:
	if boss_phase_started or waiting_for_upgrade or player == null:
		return
	var active_enemies := get_tree().get_nodes_in_group("enemies").size()
	_update_counter()
	if enemies_spawned >= enemies_in_wave and active_enemies == 0:
		_complete_wave()

func _get_spawn_interval() -> float:
	if current_wave < 6:
		return spawn_interval
	return maxf(0.35, spawn_interval - float(current_wave - 5) * 0.08)

func _prepare_wave() -> void:
	spawn_queue.clear()
	var composition: Dictionary = WAVE_COMPOSITIONS[current_wave - 1]
	for enemy_id in composition.keys():
		for _i in range(int(composition[enemy_id])):
			spawn_queue.append(str(enemy_id))
	spawn_queue.shuffle()
	enemies_in_wave = spawn_queue.size()
	enemies_spawned = 0

func _spawn_next_enemy() -> void:
	if boss_phase_started or waiting_for_upgrade or player == null or spawn_queue.is_empty():
		return
	if get_tree().get_nodes_in_group("enemies").size() >= MAX_ENEMIES_ON_SCREEN:
		return
	var position_to_spawn := _find_spawn_position()
	if position_to_spawn == Vector2(-1.0, -1.0):
		return
	var enemy_id: String = spawn_queue.pop_front()
	var enemy_scene: PackedScene = ENEMY_SCENES[enemy_id]
	var enemy := enemy_scene.instantiate() as Node2D
	get_parent().add_child(enemy)
	enemy.global_position = position_to_spawn
	enemies_spawned += 1
	_update_counter()

func _find_spawn_position() -> Vector2:
	for _attempt in range(40):
		var angle := random_generator.randf_range(0.0, TAU)
		var distance := random_generator.randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
		var spawn_position := player.global_position + Vector2.RIGHT.rotated(angle) * distance
		if spawn_position.x < EDGE_MARGIN or spawn_position.x > MAP_SIZE.x - EDGE_MARGIN:
			continue
		if spawn_position.y < EDGE_MARGIN or spawn_position.y > MAP_SIZE.y - EDGE_MARGIN:
			continue
		var crowded := false
		for node in get_tree().get_nodes_in_group("enemies"):
			var enemy := node as Node2D
			if is_instance_valid(enemy) and enemy.global_position.distance_to(spawn_position) < MIN_ENEMY_SEPARATION:
				crowded = true
				break
		if not crowded:
			return spawn_position
	return Vector2(-1.0, -1.0)

func _complete_wave() -> void:
	if waiting_for_upgrade:
		return
	waiting_for_upgrade = true
	spawn_timer.stop()
	counter.text = "Oleada %d completada" % current_wave
	upgrade_selection_requested.emit(current_wave)

func continue_after_upgrade() -> void:
	if not waiting_for_upgrade:
		return
	waiting_for_upgrade = false
	if current_wave >= TOTAL_WAVES:
		_start_boss()
		return
	current_wave += 1
	_prepare_wave()
	spawn_timer.wait_time = _get_spawn_interval()
	spawn_timer.start()
	_update_counter()

func _start_boss() -> void:
	boss_phase_started = true
	counter.text = "Jefe final: Ogro"
	var boss := BOSS_SCENE.instantiate() as Node2D
	get_parent().add_child(boss)
	boss.global_position = _find_spawn_position()
	if boss.global_position == Vector2(-1.0, -1.0):
		boss.global_position = player.global_position + Vector2(600.0, 0.0)
	boss.tree_exited.connect(_on_boss_defeated)
	boss_fight_ready.emit()

func _on_boss_defeated() -> void:
	if is_instance_valid(counter):
		counter.text = "Jefe derrotado"
	boss_defeated.emit()

func _update_counter() -> void:
	if not is_instance_valid(counter):
		return
	var remaining := enemies_in_wave - enemies_spawned + get_tree().get_nodes_in_group("enemies").size()
	counter.text = "Oleada %d\nEnemigos restantes %d" % [current_wave, maxi(0, remaining)]
