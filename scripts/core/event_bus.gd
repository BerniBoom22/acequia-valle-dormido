extends Node
## Bus central de eventos. La UI escucha; nunca decide lógica de juego.
signal item_picked(item_id: String)
signal item_used(item_id: String, hotspot_id: String)
signal puzzle_solved(puzzle_id: String)
signal objective_changed(stage: int)
signal chapter_completed(chapter_id: String)
signal drops_changed(total: int)
signal dialogue_requested(lines: Array)
signal settings_changed
signal game_saved
