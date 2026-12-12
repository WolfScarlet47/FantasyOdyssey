extends "res://assets/Scenaries/enemy_melee.gd"

@export var charge_speed: float = 850.0
@export var charge_duration: float = 0.7
@export var charge_cooldown: float = 4.5
@export var telegraph_duration: float = 1.0
@export var telegraph_distance: float = 560.0
@export var charge_hit_radius: float = 48.0

var boss_state: String = "chase"
var state_time: float = 0.0
var charge_direction: Vector2 = Vector2.ZERO
var charge_line: Line2D
var has_hit_player: bool = false

func _ready() -> void:
	super._ready()
	charge_line = Line2D.new()
	charge_line.width = 5.0
	charge_line.default_color = Color(1.0, 0.18, 0.08, 0.8)
	charge_line.z_index = 20
	charge_line.visible = false
	add_child(charge_line)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.visible:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	match boss_state:
		"chase":
			var distance := global_position.distance_to(target.global_position)
			if distance <= 430.0 and state_time <= 0.0:
				_begin_telegraph()
			else:
				velocity = _get_target_direction() * movement_speed
				move_and_slide()
				_keep_inside_map()
				state_time = maxf(0.0, state_time - delta)
		"telegraph":
			velocity = Vector2.ZERO
			move_and_slide()
			state_time -= delta
			if state_time <= 0.0:
				_begin_charge()
		"charge":
			velocity = charge_direction * charge_speed
			move_and_slide()
			_keep_inside_map()
			_check_charge_hit()
			state_time -= delta
			if state_time <= 0.0:
				velocity = Vector2.ZERO
				charge_line.visible = false
				boss_state = "recovery"
				state_time = 0.45
		"recovery":
			velocity = Vector2.ZERO
			move_and_slide()
			state_time -= delta
			if state_time <= 0.0:
				boss_state = "chase"
				state_time = charge_cooldown

func _begin_telegraph() -> void:
	boss_state = "telegraph"
	state_time = telegraph_duration
	charge_direction = _get_target_direction()
	if charge_direction.is_zero_approx():
		charge_direction = Vector2.RIGHT
	charge_line.points = PackedVector2Array([Vector2.ZERO, charge_direction * telegraph_distance])
	charge_line.visible = true
	has_hit_player = false

func _begin_charge() -> void:
	boss_state = "charge"
	state_time = charge_duration

func _check_charge_hit() -> void:
	if has_hit_player or not is_instance_valid(target):
		return
	if global_position.distance_to(target.global_position) <= charge_hit_radius:
		if target.has_method("take_damage"):
			target.call("take_damage", attack_damage)
		has_hit_player = true
