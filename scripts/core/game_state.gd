extends Node
## Única fuente de verdad del estado de partida y ajustes.
var data: Dictionary = {}

func _ready() -> void:
	data = SaveSystem.load_game()

func flag(id: String) -> bool:
	return bool(data.flags.get(id, false))

func set_flag(id: String, value: bool = true) -> void:
	data.flags[id] = value
	persist()

func has_item(id: String) -> bool:
	return id in data.inventory

func add_item(id: String) -> void:
	if not has_item(id):
		data.inventory.append(id)
		EventBus.item_picked.emit(id)
		persist()

func remove_item(id: String) -> void:
	data.inventory.erase(id)
	persist()

func add_drops(amount: int) -> void:
	data.drops = maxi(0, int(data.drops) + amount)
	EventBus.drops_changed.emit(int(data.drops))
	persist()

func setting(key: String) -> Variant:
	return data.settings.get(key)

func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	EventBus.settings_changed.emit()
	persist()

func persist() -> void:
	SaveSystem.save_game(data)

func reset_progress() -> void:
	var settings: Dictionary = data.settings
	data = SaveSystem.default_data()
	data.settings = settings
	persist()
