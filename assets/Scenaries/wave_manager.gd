extends Node

signal boss_fight_ready

const TOTAL_WAVES: int = 10
const MAX_ENEMIES_ON_SCREEN: int = 25
const MAP_SIZE: Vector2 = Vector2(2160.0, 1440.0)
const EDGE_MARGIN: float = 32.0
const SPAWN_DISTANCE_MIN: float = 500.0
const SPAWN_DISTANCE_MAX: float = 750.0
const MIN_ENEMY_SEPARATION: float = 64.0
const INTERMISSION_SECONDS: float = 3.0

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

# Cada diccionario contiene el número exacto de enemigos de esa oleada.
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
var enemies_defeated: int = 0
var waiting_for_next_wave: bool = false
var boss_phase_started: bool = false


func _ready() -> void:
	player = get_node_or_null(player_path) as Node2D
	counter = get_node_or_null(counter_path) as Label
	random_generator.randomize()

	if player == null:
		push_error("WaveManager: no se encontró el personaje.")
		return
	if counter == null:
		push_error("WaveManager: no se encontró el contador de oleadas.")
		return

	_preparar_oleada()
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(_spawn_next_enemy)
	add_child(spawn_timer)
	spawn_timer.start()
	_actualizar_contador()


func _process(_delta: float) -> void:
	if boss_phase_started or player == null:
		return

	var enemigos_activos := get_tree().get_nodes_in_group("enemies").size()
	enemies_defeated = enemies_spawned - enemigos_activos
	_actualizar_contador()

	if enemies_spawned >= enemies_in_wave and enemigos_activos == 0 and not waiting_for_next_wave:
		_completar_oleada()


# Construye la lista de enemigos y mezcla su orden para esta partida.
func _preparar_oleada() -> void:
	spawn_queue.clear()
	var composicion: Dictionary = WAVE_COMPOSITIONS[current_wave - 1]

	for enemy_id in composicion.keys():
		for _i in range(int(composicion[enemy_id])):
			spawn_queue.append(str(enemy_id))

	spawn_queue.shuffle()
	enemies_in_wave = spawn_queue.size()
	enemies_spawned = 0
	enemies_defeated = 0


func _spawn_next_enemy() -> void:
	if boss_phase_started or waiting_for_next_wave or player == null:
		return
	if spawn_queue.is_empty():
		return

	var enemigos_activos := get_tree().get_nodes_in_group("enemies").size()
	if enemigos_activos >= MAX_ENEMIES_ON_SCREEN:
		return

	var posicion := _buscar_posicion_de_aparicion()
	if posicion == Vector2(-1.0, -1.0):
		return

	var enemy_id: String = spawn_queue.pop_front()
	var escena: PackedScene = ENEMY_SCENES[enemy_id]
	var enemigo := escena.instantiate() as Node2D
	get_parent().add_child(enemigo)
	enemigo.global_position = posicion
	enemies_spawned += 1
	_actualizar_contador()


# Evita los bordes del mapa y procura que no aparezcan todos amontonados.
func _buscar_posicion_de_aparicion() -> Vector2:
	for _intento in range(40):
		var angulo := random_generator.randf_range(0.0, TAU)
		var distancia := random_generator.randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
		var posicion := player.global_position + Vector2.RIGHT.rotated(angulo) * distancia

		if posicion.x < EDGE_MARGIN or posicion.x > MAP_SIZE.x - EDGE_MARGIN:
			continue
		if posicion.y < EDGE_MARGIN or posicion.y > MAP_SIZE.y - EDGE_MARGIN:
			continue

		var demasiado_cerca := false
		for nodo in get_tree().get_nodes_in_group("enemies"):
			var enemigo := nodo as Node2D
			if is_instance_valid(enemigo) and enemigo.global_position.distance_to(posicion) < MIN_ENEMY_SEPARATION:
				demasiado_cerca = true
				break
		if demasiado_cerca:
			continue

		return posicion

	return Vector2(-1.0, -1.0)


func _completar_oleada() -> void:
	waiting_for_next_wave = true
	spawn_timer.stop()

	if current_wave >= TOTAL_WAVES:
		_iniciar_jefe()
		return

	counter.text = "OLEADA %d COMPLETADA" % current_wave
	await get_tree().create_timer(INTERMISSION_SECONDS).timeout

	current_wave += 1
	_preparar_oleada()
	waiting_for_next_wave = false
	spawn_timer.start()
	_actualizar_contador()


func _iniciar_jefe() -> void:
	boss_phase_started = true
	counter.text = "JEFE FINAL: OGRO"
	var boss := BOSS_SCENE.instantiate() as Node2D
	get_parent().add_child(boss)
	boss.global_position = _buscar_posicion_de_aparicion()
	if boss.global_position == Vector2(-1.0, -1.0):
		boss.global_position = player.global_position + Vector2(600.0, 0.0)
	boss.tree_exited.connect(_al_derrotar_jefe)
	boss_fight_ready.emit()


func _al_derrotar_jefe() -> void:
	if is_instance_valid(counter):
		counter.text = "JEFE DERROTADO"


func _actualizar_contador() -> void:
	if not is_instance_valid(counter):
		return

	var restantes := enemies_in_wave - enemies_defeated
	counter.text = "OLEADA %d/%d     ENEMIGOS RESTANTES: %d" % [
		current_wave,
		TOTAL_WAVES,
		maxi(0, restantes)
	]
