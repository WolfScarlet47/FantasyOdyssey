extends RefCounted

const DATA_PATH: String = "res://enemys.json"
static var _cache: Dictionary = {}


static func get_enemy_data(enemy_id: String) -> Dictionary:
	if _cache.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		if file == null:
			push_error("EnemyData: no se pudo abrir enemys.json.")
			return {}

		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if not parsed is Dictionary:
			push_error("EnemyData: enemys.json no contiene un objeto JSON válido.")
			return {}

		_cache = parsed.get("enemigos", {})

	var stats: Variant = _cache.get(enemy_id, {})
	if stats is Dictionary:
		return stats.duplicate(true)
	return {}
