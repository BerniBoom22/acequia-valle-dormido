class_name PuzzleEngine
extends RefCounted
## Lógica pura del capítulo 1: sin nodos ni UI. Testeable en headless.
## Devuelve diccionarios {ok, dialogue, drops, stage} para que la UI reaccione.

static func stage() -> int:
	if GameState.flag("cap01_done"):
		return 4
	if GameState.flag("wheel_oiled") and GameState.flag("crank_fitted"):
		return 3
	if GameState.flag("branch_removed"):
		return 2
	if GameState.flag("gate_examined"):
		return 1
	return 0

static func interact(hotspot: String, selected_item: String = "") -> Dictionary:
	match hotspot:
		"compuerta":
			if GameState.flag("cap01_done"):
				return _r(true, "final")
			if not GameState.flag("gate_examined"):
				GameState.set_flag("gate_examined")
				EventBus.objective_changed.emit(stage())
				return _r(true, "compuerta_inicio")
			if not GameState.flag("branch_removed"):
				if selected_item == "gancho" or GameState.has_item("gancho"):
					GameState.set_flag("branch_removed")
					GameState.add_item("rama")
					EventBus.puzzle_solved.emit("rama")
					EventBus.objective_changed.emit(stage())
					return _r(true, "rama_retirada", 10)
				return _r(false, "compuerta_sin_gancho")
			return _r(true, "compuerta_inicio")
		"caseta":
			if not GameState.has_item("gancho") and not GameState.flag("branch_removed"):
				GameState.add_item("gancho")
				return _r(true, "caseta_gancho")
			return _r(true, "caseta_vacia")
		"rueda":
			if GameState.flag("cap01_done"):
				return _r(true, "final")
			if not GameState.flag("wheel_oiled"):
				if selected_item == "aceitera" or GameState.has_item("aceitera"):
					GameState.set_flag("wheel_oiled")
					GameState.remove_item("aceitera")
					EventBus.puzzle_solved.emit("aceite")
					EventBus.objective_changed.emit(stage())
					return _r(true, "rueda_aceitada", 10)
				return _r(false, "rueda_oxidada")
			if not GameState.flag("crank_fitted"):
				if selected_item == "manivela" or GameState.has_item("manivela"):
					GameState.set_flag("crank_fitted")
					GameState.remove_item("manivela")
					EventBus.objective_changed.emit(stage())
					return _r(true, "manivela_colocada")
				return _r(false, "falta_algo")
			# Todo listo: girar la rueda completa el capítulo.
			GameState.set_flag("cap01_done")
			if "cap01_compuerta" not in GameState.data.completed_chapters:
				GameState.data.completed_chapters.append("cap01_compuerta")
			GameState.persist()
			EventBus.puzzle_solved.emit("compuerta")
			EventBus.chapter_completed.emit("cap01_compuerta")
			EventBus.objective_changed.emit(stage())
			return _r(true, "final", 25)
		"higuera":
			if not GameState.has_item("aceitera") and not GameState.flag("wheel_oiled"):
				GameState.add_item("aceitera")
				return _r(true, "higuera_aceitera")
			return _r(true, "higuera_vacia")
		"piedras":
			if GameState.flag("crank_found"):
				return _r(true, "higuera_vacia")
			if selected_item == "rama" or GameState.has_item("rama"):
				GameState.set_flag("crank_found")
				GameState.add_item("manivela")
				EventBus.puzzle_solved.emit("manivela")
				return _r(true, "manivela_encontrada", 10)
			return _r(false, "piedra_sin_palanca")
	return _r(false, "compuerta_inicio")

static func _r(ok: bool, dialogue: String, drops: int = 0) -> Dictionary:
	if drops > 0:
		GameState.add_drops(drops)
	return {"ok": ok, "dialogue": dialogue, "drops": drops, "stage": stage()}
