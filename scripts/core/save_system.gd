extends Node
## Guardado JSON versionado con escritura atómica, backup y recuperación.
const SAVE_PATH := "user://save.json"
const CURRENT_VERSION := 1

func default_data() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"chapter": 1,
		"flags": {},
		"inventory": [],
		"drops": 0,
		"cosmetics": ["panuelo_rojo"],
		"equipped_cosmetic": "panuelo_rojo",
		"completed_chapters": [],
		"settings": {"music": 0.7, "sfx": 0.9, "haptics": true, "quality": 1, "reduce_motion": false, "language": "es"},
		"stats": {"hints_used": 0, "play_seconds": 0},
	}

func save_game(data: Dictionary, path: String = SAVE_PATH) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveSystem: no se pudo abrir " + tmp)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("SaveSystem: rename falló %d" % err)
		return false
	EventBus.game_saved.emit()
	return true

func load_game(path: String = SAVE_PATH) -> Dictionary:
	var data := _read(path)
	if data.is_empty():
		data = _read(path + ".bak")
		if not data.is_empty():
			push_warning("SaveSystem: guardado principal corrupto, recuperado del backup")
	if data.is_empty():
		return default_data()
	return _migrate(data)

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

func _migrate(data: Dictionary) -> Dictionary:
	var base := default_data()
	for key in base:
		if not data.has(key):
			data[key] = base[key]
	# Migraciones futuras: if int(data.version) < 2: ...
	data["version"] = CURRENT_VERSION
	return data
