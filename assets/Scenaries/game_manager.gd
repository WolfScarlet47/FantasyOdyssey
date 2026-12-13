extends Node

const UPGRADE_DATA: Array[Dictionary] = [
	{"id":"health", "title":"Vida", "description":"+100 de vida máxima", "icon":"res://assets/img/skills/health.png"},
	{"id":"damage", "title":"Daño", "description":"+25 de daño por ataque", "icon":"res://assets/img/skills/damage.png"},
	{"id":"speed", "title":"Velocidad", "description":"+25 de velocidad", "icon":"res://assets/img/skills/speed.png"},
	{"id":"haste", "title":"Velocidad de ataque", "description":"-0,2 s entre ataques", "icon":"res://assets/img/skills/haste.png"},
	{"id":"range", "title":"Rango", "description":"+50 de alcance", "icon":"res://assets/img/skills/range.png"},
	{"id":"vampirism", "title":"Vampirismo", "description":"+5% de robo de vida", "icon":"res://assets/img/skills/vapirism.png"}
]

var player: Node
var wave_manager: Node
var overlay: ColorRect
var menu_state: String = "start"
var rng := RandomNumberGenerator.new()
var music_player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	music_player = AudioStreamPlayer.new()
	music_player.name = "BackgroundMusic"
	music_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	var music_stream := load("res://assets/music/beastForest.mp3") as AudioStreamMP3
	if music_stream != null:
		music_stream.loop = true
		music_player.stream = music_stream
		add_child(music_player)
	else:
		push_warning("GameManager: no se pudo cargar la música de fondo.")
	player = get_node("../Character")
	wave_manager = get_node("../WaveManager")
	player.connect("died", _on_player_died)
	wave_manager.connect("upgrade_selection_requested", _show_upgrade_menu)
	wave_manager.connect("boss_defeated", _on_victory)
	get_tree().paused = true
	_show_start_menu()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if menu_state == "playing":
			_show_pause_menu()
			get_viewport().set_input_as_handled()
		elif menu_state == "paused":
			_resume_game()
			get_viewport().set_input_as_handled()

func _create_overlay(title: String, subtitle: String = "", panel_size: Vector2 = Vector2(620, 360)) -> VBoxContainer:
	if is_instance_valid(overlay):
		_clear_overlay()
	overlay = ColorRect.new()
	overlay.color = Color(0.025, 0.035, 0.045, 0.88)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	var canvas := CanvasLayer.new()
	canvas.name = "MenuLayer"
	canvas.layer = 20
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(canvas)
	canvas.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = panel_size
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 36)
	column.add_child(heading)
	if not subtitle.is_empty():
		var detail := Label.new()
		detail.text = subtitle
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(detail)
	return column

func _add_text_button(parent: Control, label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(260, 54)
	button.pressed.connect(action)
	parent.add_child(button)

func _add_image_button(parent: Control, image_path: String, fallback_text: String, action: Callable) -> void:
	var texture := load(image_path) as Texture2D
	if texture == null:
		_add_text_button(parent, fallback_text, action)
		return
	var button := TextureButton.new()
	button.texture_normal = texture
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = Vector2(360, 120)
	button.pressed.connect(action)
	parent.add_child(button)

func _show_start_menu() -> void:
	menu_state = "start"
	var column := _create_overlay("FANTASY ODYSSEY", "Sobrevive a las diez oleadas y derrota al ogro.")
	_add_image_button(column, "res://assets/img/menu/startButton.png", "JUGAR", _start_game)
	_add_image_button(column, "res://assets/img/menu/exitButton.png", "Salir", _quit_game)

func _start_game() -> void:
	_clear_overlay()
	menu_state = "playing"
	get_tree().paused = false
	if is_instance_valid(music_player) and music_player.stream != null and not music_player.playing:
		music_player.play()

func _show_pause_menu() -> void:
	menu_state = "paused"
	get_tree().paused = true
	var column := _create_overlay("PAUSA", "La partida está detenida.")
	_add_image_button(column, "res://assets/img/menu/continueButton.png", "Continuar", _resume_game)
	_add_image_button(column, "res://assets/img/menu/restartButton.png", "Reiniciar", _restart_game)
	_add_image_button(column, "res://assets/img/menu/exitButton.png", "Salir", _quit_game)

func _resume_game() -> void:
	_clear_overlay()
	menu_state = "playing"
	get_tree().paused = false

func _show_upgrade_menu(wave_number: int) -> void:
	menu_state = "upgrade"
	get_tree().paused = true
	var column := _create_overlay(
		"OLEADA %d COMPLETADA" % wave_number,
		"Escoge una mejora para continuar.",
		Vector2(820, 650)
	)
	var choices := UPGRADE_DATA.duplicate(true)
	choices.shuffle()
	for i in range(3):
		var upgrade: Dictionary = choices[i]
		var option := Button.new()
		option.custom_minimum_size = Vector2(700, 112)
		option.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		option.pressed.connect(_choose_upgrade.bind(str(upgrade["id"])))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		option.add_child(row)

		var icon := TextureRect.new()
		icon.texture = load(str(upgrade["icon"])) as Texture2D
		icon.custom_minimum_size = Vector2(92, 92)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)

		var text_column := VBoxContainer.new()
		text_column.alignment = BoxContainer.ALIGNMENT_CENTER
		text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(text_column)

		var title := Label.new()
		title.text = str(upgrade["title"])
		title.add_theme_font_size_override("font_size", 23)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_column.add_child(title)

		var description := Label.new()
		description.text = str(upgrade["description"])
		description.add_theme_font_size_override("font_size", 18)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_column.add_child(description)

		column.add_child(option)

func _choose_upgrade(upgrade_id: String) -> void:
	player.call("apply_upgrade", upgrade_id)
	_clear_overlay()
	menu_state = "playing"
	get_tree().paused = false
	wave_manager.call("continue_after_upgrade")

func _on_player_died() -> void:
	menu_state = "game_over"
	get_tree().paused = true
	var column := _create_overlay("HAS MUERTO", "Las sombras han vencido esta vez.")
	_add_image_button(column, "res://assets/img/menu/restartButton.png", "Reintentar", _restart_game)
	_add_image_button(column, "res://assets/img/menu/exitButton.png", "Salir", _quit_game)

func _on_victory() -> void:
	if menu_state == "victory_pending" or menu_state == "victory":
		return
	menu_state = "victory_pending"
	get_tree().paused = true
	await get_tree().create_timer(1.0, true).timeout
	menu_state = "victory"
	var column := _create_overlay("¡VICTORIA!", "Has derrotado al ogro y completado Fantasy Odyssey.")
	_add_image_button(column, "res://assets/img/menu/restartButton.png", "Jugar de nuevo", _restart_game)
	_add_image_button(column, "res://assets/img/menu/exitButton.png", "Salir", _quit_game)

func _clear_overlay() -> void:
	if is_instance_valid(overlay):
		var canvas := overlay.get_parent()
		if is_instance_valid(canvas):
			canvas.queue_free()
		overlay = null

func _restart_game() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _quit_game() -> void:
	get_tree().quit()
