extends Control
## Raíz de la app: monta pantallas y conecta UI <-> lógica vía EventBus/PuzzleEngine.
const SceneView := preload("res://scripts/ui/scene_view.gd")
const Router := preload("res://scripts/core/scene_router.gd")

var router: Node
var menu_screen: Control
var game_screen: Control
var scene_view: Control
var hud_objective: Label
var hud_drops: Label
var inventory_box: HBoxContainer
var dialogue_panel: PanelContainer
var dialogue_label: Label
var dialogue_lines: Array = []
var selected_item := ""
var overlay_layer: Control
var debug_label: Label
var _play_started := 0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_menu()
	_build_game()
	router = Router.new()
	add_child(router)
	router.setup(self)
	router.show_screen(menu_screen, false)
	AudioDirector.play_music("menu")
	EventBus.drops_changed.connect(func(_t: int) -> void: _refresh_hud())
	EventBus.objective_changed.connect(func(_s: int) -> void: _refresh_hud())
	_play_started = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args:
		_run_smoke()
	else:
		for a in args:
			if a.begins_with("--shot="):
				_run_shot(args)

# ---------------- Menú ----------------
func _build_menu() -> void:
	menu_screen = Control.new()
	menu_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu_screen)
	var bg := SceneView.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_screen.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.12, 0.10, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_screen.add_child(shade)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	v.position = Vector2(-300, -640)
	v.size = Vector2(600, 600)
	v.add_theme_constant_override("separation", 18)
	menu_screen.add_child(v)
	var title := UiFactory.label("Acequia", 92, Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := UiFactory.label("el valle dormido", 44, Color("#ffe9b0"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var tag := UiFactory.label("Una aventura cozy para que el agua vuelva a la huerta.", 27, Color.WHITE)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)
	var has_progress: bool = GameState.flag("gate_examined") or not GameState.data.completed_chapters.is_empty()
	var play := UiFactory.button("Continuar" if has_progress else "Jugar · Capítulo 1", true)
	play.pressed.connect(_start_chapter)
	v.add_child(play)
	var settings := UiFactory.button("Ajustes")
	settings.pressed.connect(func() -> void: _show_settings(menu_screen))
	v.add_child(settings)
	var extra := UiFactory.button("Capítulos extra (próximamente)")
	extra.pressed.connect(func() -> void:
		BillingService.purchase("capitulos_extra", func(_ok: bool) -> void:
			_toast("Los capítulos extra llegarán tras el vertical slice.")))
	v.add_child(extra)
	var note := UiFactory.label("Sin conexión necesaria · Sin temporizadores · A tu ritmo", 22, Color(1, 1, 1, 0.85))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)

func _start_chapter() -> void:
	AudioDirector.play_sfx("tap")
	HapticsService.tap()
	router.show_screen(game_screen)
	AudioDirector.play_music("agua" if GameState.flag("cap01_done") else "valle")
	_refresh_hud()
	_refresh_inventory()
	if not GameState.flag("intro_seen"):
		GameState.set_flag("intro_seen")
		_show_dialogue(ChapterData.dialogue("intro"))

# ---------------- Juego ----------------
func _build_game() -> void:
	game_screen = Control.new()
	game_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_screen.visible = false
	add_child(game_screen)
	scene_view = SceneView.new()
	scene_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	scene_view.hotspot_tapped.connect(_on_hotspot)
	game_screen.add_child(scene_view)
	# HUD superior con Safe Area aproximada (margen generoso).
	var hud := PanelContainer.new()
	hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.offset_left = 18
	hud.offset_right = -18
	hud.offset_top = 42
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiFactory.PAPER, 0.92)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	hud.add_theme_stylebox_override("panel", sb)
	game_screen.add_child(hud)
	var hv := UiFactory.vbox(6)
	hud.add_child(hv)
	var row := HBoxContainer.new()
	hv.add_child(row)
	var title := UiFactory.label("Cap. 1 · La compuerta", 27)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	hud_drops = UiFactory.label("💧 0", 28, UiFactory.ACCENT)
	hud_drops.custom_minimum_size = Vector2(110, 0)
	row.add_child(hud_drops)
	var pause := UiFactory.button("⏸")
	pause.custom_minimum_size = Vector2(64, 56)
	pause.pressed.connect(_show_pause)
	row.add_child(pause)
	hud_objective = UiFactory.label("", 25)
	hv.add_child(hud_objective)
	# Barra inferior: inventario + diario + pista.
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 18
	bottom.offset_right = -18
	bottom.offset_bottom = -36
	bottom.offset_top = -248
	bottom.add_theme_stylebox_override("panel", sb.duplicate())
	game_screen.add_child(bottom)
	var bv := UiFactory.vbox(10)
	bottom.add_child(bv)
	bv.add_child(UiFactory.label("Mochila (toca un objeto y luego dónde usarlo)", 22))
	inventory_box = HBoxContainer.new()
	inventory_box.add_theme_constant_override("separation", 12)
	bv.add_child(inventory_box)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	bv.add_child(actions)
	var journal := UiFactory.button("📓 Diario")
	journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal.pressed.connect(_show_journal)
	actions.add_child(journal)
	var hint := UiFactory.button("💡 Pista")
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.pressed.connect(_show_hint)
	actions.add_child(hint)
	# Diálogo.
	dialogue_panel = UiFactory.panel()
	dialogue_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue_panel.offset_left = 24
	dialogue_panel.offset_right = -24
	dialogue_panel.offset_top = -470
	dialogue_panel.offset_bottom = -220
	dialogue_panel.visible = false
	game_screen.add_child(dialogue_panel)
	var dv := UiFactory.vbox(10)
	dialogue_panel.add_child(dv)
	dv.add_child(UiFactory.label("La guarda", 24, UiFactory.ACCENT))
	dialogue_label = UiFactory.label("", 31)
	dialogue_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(dialogue_label)
	var next := UiFactory.button("Seguir ▸", true)
	next.pressed.connect(_next_dialogue)
	dv.add_child(next)
	overlay_layer = Control.new()
	overlay_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay_layer)
	debug_label = UiFactory.label("", 20, Color.YELLOW)
	debug_label.position = Vector2(16, 1180)
	debug_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	debug_label.visible = OS.is_debug_build()
	add_child(debug_label)

func _refresh_hud() -> void:
	if hud_objective:
		hud_objective.text = "🎯 " + ChapterData.objective(PuzzleEngine.stage())
		hud_drops.text = "💧 %d" % int(GameState.data.drops)

func _refresh_inventory() -> void:
	for c in inventory_box.get_children():
		c.queue_free()
	if GameState.data.inventory.is_empty():
		inventory_box.add_child(UiFactory.label("Vacía por ahora.", 24))
	for id in GameState.data.inventory:
		var b := UiFactory.button("%s %s" % [ChapterData.item_icon(id), ChapterData.item_name(id)], id == selected_item)
		b.custom_minimum_size = Vector2(0, 64)
		b.pressed.connect(func() -> void:
			selected_item = "" if selected_item == id else id
			AudioDirector.play_sfx("tap")
			_refresh_inventory())
		inventory_box.add_child(b)

func _on_hotspot(id: String) -> void:
	if dialogue_panel.visible:
		return
	AudioDirector.play_sfx("tap")
	HapticsService.tap()
	var result := PuzzleEngine.interact(id, selected_item)
	selected_item = ""
	_refresh_inventory()
	_refresh_hud()
	if int(result.drops) > 0:
		AudioDirector.play_sfx("solve")
		HapticsService.success()
		scene_view.burst(Vector2(360, 560), Color("#ffd76a"), 26)
		_toast("+%d gotas 💧" % int(result.drops))
	elif result.dialogue in ["caseta_gancho", "higuera_aceitera", "manivela_encontrada"]:
		AudioDirector.play_sfx("pickup")
	_show_dialogue(ChapterData.dialogue(str(result.dialogue)))
	if GameState.flag("cap01_done") and str(result.dialogue) == "final":
		AudioDirector.play_music("agua")
		AudioDirector.play_sfx("splash")

func _show_dialogue(lines: Array) -> void:
	dialogue_lines = lines.duplicate()
	_next_dialogue(true)

func _next_dialogue(first: bool = false) -> void:
	if dialogue_lines.is_empty():
		dialogue_panel.visible = false
		if GameState.flag("cap01_done") and not GameState.flag("summary_seen"):
			GameState.set_flag("summary_seen")
			_show_summary()
		return
	if not first:
		AudioDirector.play_sfx("dialogue")
	dialogue_label.text = str(dialogue_lines.pop_front())
	dialogue_panel.visible = true

# ---------------- Overlays ----------------
func _open_overlay() -> VBoxContainer:
	for c in overlay_layer.get_children():
		c.queue_free()
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := UiFactory.overlay()
	overlay_layer.add_child(dim)
	return UiFactory.center_panel(overlay_layer)

func _close_overlay() -> void:
	for c in overlay_layer.get_children():
		c.queue_free()
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _toast(text: String) -> void:
	var l := UiFactory.label(text, 30, Color.WHITE)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.position = Vector2(-260, 210)
	l.size = Vector2(520, 60)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", 180.0, 1.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.4)
	tw.tween_callback(l.queue_free)

func _show_pause() -> void:
	var v := _open_overlay()
	v.add_child(UiFactory.label("Pausa", 44))
	var resume := UiFactory.button("Seguir jugando", true)
	resume.pressed.connect(_close_overlay)
	v.add_child(resume)
	var settings := UiFactory.button("Ajustes")
	settings.pressed.connect(func() -> void: _show_settings(game_screen))
	v.add_child(settings)
	var shop := UiFactory.button("Cosméticos (gotas 💧)")
	shop.pressed.connect(_show_cosmetics)
	v.add_child(shop)
	var menu := UiFactory.button("Volver al menú")
	menu.pressed.connect(func() -> void:
		_close_overlay()
		AudioDirector.play_music("menu")
		router.show_screen(menu_screen))
	v.add_child(menu)

func _show_journal() -> void:
	var v := _open_overlay()
	v.add_child(UiFactory.label("📓 Diario de la guarda", 38))
	v.add_child(UiFactory.label(ChapterData.objective(PuzzleEngine.stage()), 30))
	v.add_child(UiFactory.label("Tramos restaurados: %d / 1 en este slice.\nGotas: %d 💧\nCapítulos completados: %s" % [
		1 if GameState.flag("cap01_done") else 0, int(GameState.data.drops),
		", ".join(GameState.data.completed_chapters) if not GameState.data.completed_chapters.is_empty() else "ninguno aún"], 27))
	var close := UiFactory.button("Cerrar", true)
	close.pressed.connect(_close_overlay)
	v.add_child(close)

func _show_hint() -> void:
	var v := _open_overlay()
	v.add_child(UiFactory.label("💡 Pista", 40))
	v.add_child(UiFactory.label("Puedes verla gratis viendo un anuncio voluntario, o pagar 5 gotas. Sin prisa: también puedes seguir explorando.", 28))
	var ad := UiFactory.button("Ver anuncio (simulado) y ver pista", true)
	ad.pressed.connect(func() -> void:
		AdsService.show_rewarded(func() -> void: _reveal_hint()))
	v.add_child(ad)
	var pay := UiFactory.button("Pagar 5 gotas 💧")
	pay.disabled = int(GameState.data.drops) < 5
	pay.pressed.connect(func() -> void:
		GameState.add_drops(-5)
		_reveal_hint())
	v.add_child(pay)
	var close := UiFactory.button("Seguir sin pista")
	close.pressed.connect(_close_overlay)
	v.add_child(close)

func _reveal_hint() -> void:
	GameState.data.stats.hints_used = int(GameState.data.stats.hints_used) + 1
	GameState.persist()
	var v := _open_overlay()
	v.add_child(UiFactory.label("💡 Pista", 40))
	v.add_child(UiFactory.label(ChapterData.hint(PuzzleEngine.stage()), 31))
	var close := UiFactory.button("¡Gracias!", true)
	close.pressed.connect(_close_overlay)
	v.add_child(close)

func _show_cosmetics() -> void:
	var v := _open_overlay()
	v.add_child(UiFactory.label("Pañuelos de la guarda", 38))
	v.add_child(UiFactory.label("Gotas: %d 💧" % int(GameState.data.drops), 28, UiFactory.ACCENT))
	for item in [["panuelo_rojo", "Pañuelo rojo", 0], ["panuelo_azul", "Pañuelo azul", 15], ["panuelo_dorado", "Pañuelo dorado", 30]]:
		var owned: bool = item[0] in GameState.data.cosmetics
		var equipped: bool = str(GameState.data.equipped_cosmetic) == item[0]
		var b := UiFactory.button(("%s · equipado" if equipped else "%s · usar" if owned else "%s · %d 💧") % [item[1], item[2]], equipped)
		b.disabled = not owned and int(GameState.data.drops) < int(item[2])
		b.pressed.connect(func() -> void:
			if item[0] not in GameState.data.cosmetics:
				GameState.add_drops(-int(item[2]))
				GameState.data.cosmetics.append(item[0])
			GameState.data.equipped_cosmetic = item[0]
			GameState.persist()
			_show_cosmetics())
		v.add_child(b)
	var close := UiFactory.button("Cerrar", true)
	close.pressed.connect(_close_overlay)
	v.add_child(close)

func _show_summary() -> void:
	var v := _open_overlay()
	v.add_child(UiFactory.label("🌊 ¡El agua vuelve!", 44))
	v.add_child(UiFactory.label("Capítulo 1 completado: la compuerta está abierta y la huerta bebe de nuevo.\n\nGotas ganadas en el valle: %d 💧\nPistas usadas: %d\n\nEl siguiente tramo —el molino— llegará en el capítulo 2." % [
		int(GameState.data.drops), int(GameState.data.stats.hints_used)], 30))
	var keep := UiFactory.button("Seguir en el valle", true)
	keep.pressed.connect(_close_overlay)
	v.add_child(keep)
	var menu := UiFactory.button("Volver al menú")
	menu.pressed.connect(func() -> void:
		_close_overlay()
		AudioDirector.play_music("menu")
		router.show_screen(menu_screen))
	v.add_child(menu)

func _show_settings(_from: Control) -> void:
	var v := _open_overlay()
	v.add_child(UiFactory.label("Ajustes", 44))
	v.add_child(UiFactory.label("Música", 27))
	var music := HSlider.new()
	music.min_value = 0.0
	music.max_value = 1.0
	music.step = 0.05
	music.value = float(GameState.setting("music"))
	music.custom_minimum_size = Vector2(0, 56)
	music.value_changed.connect(func(val: float) -> void: GameState.set_setting("music", val))
	v.add_child(music)
	v.add_child(UiFactory.label("Efectos", 27))
	var sfx := HSlider.new()
	sfx.min_value = 0.0
	sfx.max_value = 1.0
	sfx.step = 0.05
	sfx.value = float(GameState.setting("sfx"))
	sfx.custom_minimum_size = Vector2(0, 56)
	sfx.value_changed.connect(func(val: float) -> void: GameState.set_setting("sfx", val))
	v.add_child(sfx)
	var haptics := CheckBox.new()
	haptics.text = "Vibración"
	haptics.button_pressed = bool(GameState.setting("haptics"))
	haptics.add_theme_font_size_override("font_size", 28)
	haptics.toggled.connect(func(on: bool) -> void: GameState.set_setting("haptics", on))
	v.add_child(haptics)
	var motion := CheckBox.new()
	motion.text = "Reducir movimiento"
	motion.button_pressed = bool(GameState.setting("reduce_motion"))
	motion.add_theme_font_size_override("font_size", 28)
	motion.toggled.connect(func(on: bool) -> void: GameState.set_setting("reduce_motion", on))
	v.add_child(motion)
	v.add_child(UiFactory.label("Calidad gráfica", 27))
	var quality := OptionButton.new()
	for q in ["Baja (ahorro)", "Media", "Alta"]:
		quality.add_item(q)
	quality.selected = int(GameState.setting("quality"))
	quality.custom_minimum_size = Vector2(0, 64)
	quality.add_theme_font_size_override("font_size", 28)
	quality.item_selected.connect(func(idx: int) -> void: GameState.set_setting("quality", idx))
	v.add_child(quality)
	var close := UiFactory.button("Cerrar", true)
	close.pressed.connect(_close_overlay)
	v.add_child(close)

func _process(_delta: float) -> void:
	if debug_label and debug_label.visible:
		debug_label.text = "FPS %d · stage %d · inv %s" % [Engine.get_frames_per_second(), PuzzleEngine.stage(), str(GameState.data.inventory)]

# ---------------- Tests / capturas ----------------
func _run_smoke() -> void:
	GameState.reset_progress()
	var seq := ["compuerta", "caseta", "compuerta", "higuera", "rueda", "piedras", "rueda", "rueda"]
	for h in seq:
		PuzzleEngine.interact(h)
	assert(GameState.flag("cap01_done"), "capítulo no completado")
	# Guardado corrupto -> recuperación desde backup.
	var path := "user://smoke_save.json"
	SaveSystem.save_game(GameState.data, path)
	SaveSystem.save_game(GameState.data, path)  # crea .bak
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{corrupto!!!")
	f.close()
	var recovered := SaveSystem.load_game(path)
	assert(bool(recovered.flags.get("cap01_done", false)), "backup no recuperado")
	print("SMOKE_OK stage=%d drops=%d inventory=%s" % [PuzzleEngine.stage(), int(GameState.data.drops), str(GameState.data.inventory)])
	get_tree().quit()

func _run_shot(args: PackedStringArray) -> void:
	var mode := "menu"
	for a in args:
		if a.begins_with("--shot="):
			mode = a.trim_prefix("--shot=")
	if mode != "menu":
		GameState.reset_progress()
		PuzzleEngine.interact("compuerta")
		PuzzleEngine.interact("caseta")
		_start_chapter()
		dialogue_panel.visible = false
		if mode == "dialogue":
			_show_dialogue(ChapterData.dialogue("compuerta_inicio"))
		elif mode == "final":
			for h in ["compuerta", "higuera", "rueda", "piedras", "rueda", "rueda"]:
				PuzzleEngine.interact(h)
			_refresh_hud()
			_refresh_inventory()
	await get_tree().create_timer(0.8).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://assets/store/screenshot-%s.png" % mode)
	print("SHOT_OK ", mode)
	get_tree().quit()
