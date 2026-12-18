extends Node
## Transiciones entre pantallas con fundido. Las pantallas son Controls hijos del App.
var _host: Control
var _current: Control
var _fade: ColorRect

func setup(host: Control) -> void:
	_host = host
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.09, 0.08, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 100
	_host.add_child(_fade)

func show_screen(screen: Control, animate: bool = true) -> void:
	if _current == screen:
		return
	var previous := _current
	_current = screen
	screen.visible = true
	screen.modulate.a = 0.0 if animate and not bool(GameState.setting("reduce_motion")) else 1.0
	if screen.modulate.a < 1.0:
		var tw := create_tween()
		tw.tween_property(screen, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	if previous:
		previous.visible = false
