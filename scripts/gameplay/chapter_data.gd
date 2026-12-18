class_name ChapterData
extends RefCounted
## Carga de datos de capítulo desde data/*.json (nada hardcodeado en la UI).
static var _cache: Dictionary = {}

static func load_chapter(path: String = "res://data/chapter1.json") -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	var data: Dictionary = {}
	if f:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			data = parsed
	_cache[path] = data
	return data

static func dialogue(id: String) -> Array:
	var data := load_chapter()
	var lang := str(GameState.setting("language"))
	var table: Dictionary = data.get("dialogues_" + lang, data.get("dialogues_es", {}))
	return table.get(id, ["…"])

static func objective(stage: int) -> String:
	var data := load_chapter()
	var lang := str(GameState.setting("language"))
	var list: Array = data.get("objectives_" + lang, data.get("objectives_es", []))
	return str(list[clampi(stage, 0, list.size() - 1)]) if not list.is_empty() else ""

static func hint(stage: int) -> String:
	var data := load_chapter()
	var list: Array = data.get("hints_es", [])
	return str(list[clampi(stage, 0, list.size() - 1)]) if not list.is_empty() else ""

static func item_name(id: String) -> String:
	var items: Dictionary = load_chapter().get("items", {})
	var lang := str(GameState.setting("language"))
	return str(items.get(id, {}).get("name_" + lang, id))

static func item_icon(id: String) -> String:
	var items: Dictionary = load_chapter().get("items", {})
	return str(items.get(id, {}).get("icon", "•"))
