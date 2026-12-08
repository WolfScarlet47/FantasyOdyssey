extends AnimatedSprite2D

const RAPIDEZ: float = 200.0
const TAMANO_MAPA: Vector2 = Vector2(2160.0, 1440.0)
const MARGEN_LIMITE: float = 32.0
const VIDA_MAXIMA: float = 100.0
const DANIO_POR_SEGUNDO: float = 5.0
const ALCANCE_DISPARO: float = 250.0

const ESCENA_PROYECTIL: PackedScene = preload("res://assets/Scenaries/projectile.tscn")

var vida: float = VIDA_MAXIMA
var enemigos_en_contacto: Array[Area2D] = []
var barra_vida: TextureProgressBar


func _ready() -> void:
	barra_vida = get_node("../HealthHUD/HealthBar") as TextureProgressBar
	$DamageArea.collision_layer = 1
	$DamageArea.add_to_group("player_hitbox")
	$DamageArea.area_entered.connect(_on_damage_area_entered)
	$DamageArea.area_exited.connect(_on_damage_area_exited)
	_actualizar_barra_vida()

	_crear_temporizador(0.5, _disparo)


func _process(delta: float) -> void:
	if vida <= 0.0:
		return

	var x: float = Input.get_axis("ui_left", "ui_right")
	var y: float = Input.get_axis("ui_up", "ui_down")
	var direccion: Vector2 = Vector2(x, y).normalized()
	position += direccion * RAPIDEZ * delta

	position.x = clampf(position.x, MARGEN_LIMITE, TAMANO_MAPA.x - MARGEN_LIMITE)
	position.y = clampf(position.y, MARGEN_LIMITE, TAMANO_MAPA.y - MARGEN_LIMITE)

	if not enemigos_en_contacto.is_empty():
		vida = maxf(0.0, vida - DANIO_POR_SEGUNDO * delta)
		_actualizar_barra_vida()
		if vida <= 0.0:
			_morir()


func take_damage(amount: float) -> void:
	if vida <= 0.0:
		return
	vida = maxf(0.0, vida - amount)
	_actualizar_barra_vida()
	if vida <= 0.0:
		_morir()


func _morir() -> void:
	visible = false
	$DamageArea.set_deferred("monitoring", false)
	$DamageArea.set_deferred("monitorable", false)


func _crear_temporizador(intervalo: float, accion: Callable) -> void:
	var temporizador := Timer.new()
	temporizador.wait_time = intervalo
	temporizador.timeout.connect(accion)
	add_child(temporizador)
	temporizador.start()


func _disparo() -> void:
	if vida <= 0.0 or not visible:
		return

	var enemigo_cercano: Area2D
	var distancia_menor: float = ALCANCE_DISPARO

	for nodo in get_tree().get_nodes_in_group("enemies"):
		var enemigo := nodo as Area2D
		if not is_instance_valid(enemigo):
			continue

		var distancia := global_position.distance_to(enemigo.global_position)
		if distancia <= distancia_menor:
			distancia_menor = distancia
			enemigo_cercano = enemigo

	if not is_instance_valid(enemigo_cercano):
		return

	var proyectil := ESCENA_PROYECTIL.instantiate() as Area2D
	get_parent().add_child(proyectil)
	proyectil.global_position = global_position
	proyectil.launch(global_position.direction_to(enemigo_cercano.global_position))


func _on_damage_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemies") and not enemigos_en_contacto.has(area):
		enemigos_en_contacto.append(area)


func _on_damage_area_exited(area: Area2D) -> void:
	enemigos_en_contacto.erase(area)


func _actualizar_barra_vida() -> void:
	if is_instance_valid(barra_vida):
		barra_vida.value = vida
