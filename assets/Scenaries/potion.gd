extends Area2D

@export var heal_amount: float = 25.0

func _ready() -> void:
	add_to_group("healing_potions")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _try_collect(node: Node) -> void:
	if not node.is_in_group("player") or not node.has_method("heal"):
		return
	node.call("heal", heal_amount)
	queue_free()

func _on_body_entered(body: Node2D) -> void:
	_try_collect(body)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hitbox"):
		_try_collect(area.get_parent())
