class_name UiFactory
extends RefCounted
## Estilos y controles reutilizables. Sin lógica de juego.
const INK := Color("#22352c")
const PAPER := Color("#f7efdc")
const ACCENT := Color("#2e7d6b")
const ACCENT2 := Color("#c94f3d")

static func label(text: String, size_px: int = 30, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func button(text: String, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 72)
	b.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = ACCENT if primary else PAPER
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	sb.border_color = ACCENT
	sb.set_border_width_all(3)
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	b.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = ACCENT.lightened(0.15) if primary else PAPER.darkened(0.06)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_color_override("font_color", Color.WHITE if primary else INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE if primary else INK)
	return b

static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER, 0.97)
	sb.corner_radius_top_left = 26
	sb.corner_radius_top_right = 26
	sb.corner_radius_bottom_left = 26
	sb.corner_radius_bottom_right = 26
	sb.border_color = ACCENT
	sb.set_border_width_all(3)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 26
	sb.content_margin_bottom = 26
	p.add_theme_stylebox_override("panel", sb)
	return p

static func vbox(sep: int = 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func overlay() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.08, 0.14, 0.12, 0.72)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r

static func center_panel(parent: Control, width: float = 620.0) -> VBoxContainer:
	var p := panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.position = Vector2(-width / 2, -330)
	p.size = Vector2(width, 660)
	parent.add_child(p)
	var v := vbox()
	p.add_child(v)
	return v
