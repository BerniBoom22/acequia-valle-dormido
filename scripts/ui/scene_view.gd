extends Control
## Escenario del capítulo 1 dibujado por código (placeholder vectorial pulido):
## capas parallax, agua animada, partículas con pooling y hotspots >=64px.
signal hotspot_tapped(id: String)

const HOTSPOTS := {
	"compuerta": Rect2(250, 430, 220, 240),
	"rueda": Rect2(470, 400, 150, 150),
	"caseta": Rect2(40, 470, 170, 210),
	"higuera": Rect2(500, 560, 190, 230),
	"piedras": Rect2(60, 760, 200, 130),
}
var _time := 0.0
var _parallax := Vector2.ZERO
var _particles: Array[Dictionary] = []
var _quality := 1

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_quality = int(GameState.setting("quality"))
	for id in HOTSPOTS:
		var b := Button.new()
		b.position = HOTSPOTS[id].position
		b.size = HOTSPOTS[id].size
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: hotspot_tapped.emit(id))
		add_child(b)
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	# Parallax suave siguiendo el puntero/dedo (desactivable).
	if not bool(GameState.setting("reduce_motion")):
		var target := (get_global_mouse_position() / Vector2(720, 1280) - Vector2(0.5, 0.5)) * 14.0
		_parallax = _parallax.lerp(target, delta * 2.0)
	_update_particles(delta)
	queue_redraw()

func burst(pos: Vector2, color: Color, count: int = 18) -> void:
	if _quality == 0:
		count = count / 3
	for i in count:
		if _particles.size() > 220:
			break
		_particles.append({"pos": pos, "vel": Vector2(randf_range(-90, 90), randf_range(-160, -30)),
			"life": randf_range(0.6, 1.2), "color": color})

func _update_particles(delta: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var p := _particles[i]
		p.life -= delta
		p.vel.y += 260.0 * delta
		p.pos += p.vel * delta
		if p.life <= 0.0:
			_particles.remove_at(i)
		else:
			_particles[i] = p

func _draw() -> void:
	var w := size.x
	var h := size.y
	var done := GameState.flag("cap01_done")
	# Cielo al atardecer en bandas.
	var sky := [Color("#2e5f7a"), Color("#4a86a0"), Color("#8fc1c9"), Color("#f2d492"), Color("#f7e3b0")]
	for i in sky.size():
		draw_rect(Rect2(0, h * 0.16 * i, w, h * 0.17), sky[i])
	draw_circle(Vector2(w * 0.78, h * 0.16) + _parallax * 0.3, 46, Color("#fff3c4"))
	draw_circle(Vector2(w * 0.78, h * 0.16) + _parallax * 0.3, 62, Color(1, 0.95, 0.7, 0.25))
	# Montañas (2 capas parallax).
	_mountain(h * 0.42, Color("#5d7f76"), 0.4, 90.0)
	_mountain(h * 0.50, Color("#44685c"), 0.7, 130.0)
	# Suelo y huerta.
	draw_rect(Rect2(0, h * 0.52, w, h * 0.48), Color("#7a9a52") if done else Color("#9a9a62"))
	for row in 6:
		var y := h * 0.80 + row * 34.0
		draw_line(Vector2(30, y), Vector2(w - 30, y - 18), Color("#5d7f3e") if done else Color("#7d7d4e"), 7)
		if done:
			for x in range(60, int(w) - 40, 64):
				draw_circle(Vector2(x, y - 8), 9, Color("#4e8f3a"))
				draw_circle(Vector2(x + 8, y - 16), 7, Color("#67b34d"))
	# Acequia: canal diagonal con agua animada.
	var canal := PackedVector2Array([Vector2(w * 0.30, h * 0.50), Vector2(w * 0.46, h * 0.50),
		Vector2(w * 0.62, h), Vector2(w * 0.30, h)])
	draw_colored_polygon(canal, Color("#8a7a5c"))
	var agua := PackedVector2Array([Vector2(w * 0.335, h * 0.50), Vector2(w * 0.43, h * 0.50),
		Vector2(w * 0.565, h), Vector2(w * 0.345, h)])
	draw_colored_polygon(agua, Color("#3f8fae") if done else Color("#6d8a8a"))
	if done or true:
		var speed := 140.0 if done else 26.0
		for i in 14:
			var t := fmod(_time * speed + i * 97.0, h * 0.5)
			var y := h * 0.52 + t
			var cx := lerpf(w * 0.38, w * 0.455, t / (h * 0.5))
			var half := lerpf(16.0, 52.0, t / (h * 0.5))
			draw_line(Vector2(cx - half, y), Vector2(cx + half, y), Color(1, 1, 1, 0.35 if done else 0.15), 3)
	_draw_shed()
	_draw_gate(done)
	_draw_wheel()
	_draw_fig_tree()
	_draw_stones()
	_draw_keeper()
	# Marcadores de hotspot (pulso suave).
	var pulse := 0.65 + 0.35 * sin(_time * 2.6)
	for id in HOTSPOTS:
		var c: Vector2 = HOTSPOTS[id].get_center()
		draw_circle(c, 13 * pulse, Color(1, 1, 1, 0.28))
		draw_circle(c, 6, Color("#fff7d6"))
	for p in _particles:
		draw_circle(p.pos, 5, Color(p.color, clampf(p.life, 0.0, 1.0)))

func _mountain(base_y: float, color: Color, depth: float, amp: float) -> void:
	var pts := PackedVector2Array()
	var off := _parallax.x * depth
	for i in 9:
		var x := size.x * i / 8.0 + off
		pts.append(Vector2(x, base_y - (amp if i % 2 == 0 else amp * 0.35)))
	pts.append(Vector2(size.x + 40, base_y + 60))
	pts.append(Vector2(-40, base_y + 60))
	draw_colored_polygon(pts, color)

func _draw_shed() -> void:
	var r := Rect2(55, 520, 140, 150)
	draw_rect(r, Color("#b08a5e"))
	draw_colored_polygon(PackedVector2Array([Vector2(40, 525), Vector2(125, 465), Vector2(210, 525)]), Color("#8a4f3a"))
	draw_rect(Rect2(100, 575, 52, 95), Color("#6d4a2f"))
	draw_circle(Vector2(142, 625), 5, Color("#e8c87a"))

func _draw_gate(done: bool) -> void:
	var r := Rect2(275, 470, 170, 200)
	for i in 5:
		draw_rect(Rect2(r.position.x + i * 34, r.position.y, 30, r.size.y), Color("#7d5a38") if i % 2 == 0 else Color("#8f6a42"))
	draw_rect(Rect2(r.position.x - 8, r.position.y + 26, r.size.x + 16, 18), Color("#5d4128"))
	draw_rect(Rect2(r.position.x - 8, r.position.y + 150, r.size.x + 16, 18), Color("#5d4128"))
	if not GameState.flag("branch_removed"):
		draw_line(Vector2(255, 610), Vector2(470, 500), Color("#4e3a22"), 17)
		draw_line(Vector2(360, 555), Vector2(420, 470), Color("#4e3a22"), 11)
		for i in 7:
			draw_circle(Vector2(400 + i * 13, 480 - i * 4), 15, Color("#5d7f3e"))
	if done:
		for i in 5:
			var x := 300.0 + i * 32.0
			draw_line(Vector2(x, 675), Vector2(x - 6, 760), Color(0.75, 0.95, 1, 0.75), 7)

func _draw_wheel() -> void:
	var c := Vector2(545, 475)
	var angle := _time * 1.4 if GameState.flag("cap01_done") else 0.4
	draw_circle(c, 58, Color("#6d4a2f"))
	draw_circle(c, 46, Color("#8f6a42"))
	for i in 6:
		var a := angle + i * TAU / 6.0
		draw_line(c, c + Vector2(cos(a), sin(a)) * 54, Color("#5d4128"), 10)
	draw_circle(c, 13, Color("#4a4a4a"))
	if GameState.flag("crank_fitted") or GameState.flag("cap01_done"):
		var tip := c + Vector2(cos(angle), sin(angle)) * 74
		draw_line(c, tip, Color("#3a3a3a"), 9)
		draw_circle(tip, 11, Color("#c94f3d"))

func _draw_fig_tree() -> void:
	draw_line(Vector2(600, 790), Vector2(590, 640), Color("#5d4128"), 24)
	draw_line(Vector2(592, 680), Vector2(520, 600), Color("#5d4128"), 14)
	draw_line(Vector2(594, 660), Vector2(665, 585), Color("#5d4128"), 14)
	for pos in [Vector2(545, 585), Vector2(615, 555), Vector2(670, 600), Vector2(580, 620)]:
		draw_circle(pos, 52, Color("#4e7a3a"))
		draw_circle(pos + Vector2(-16, -14), 36, Color("#67a34d"))

func _draw_stones() -> void:
	for data in [[110.0, 845.0, 52.0], [180.0, 860.0, 42.0], [145.0, 810.0, 38.0]]:
		draw_circle(Vector2(data[0], data[1]), data[2], Color("#8d8d84"))
		draw_circle(Vector2(data[0] - 12, data[1] - 14), data[2] * 0.55, Color("#a8a89c"))

func _draw_keeper() -> void:
	# La guarda: figura simple con pañuelo (cosmético equipable).
	var base := Vector2(585, 1040)
	var bob := sin(_time * 2.0) * 3.0 if not bool(GameState.setting("reduce_motion")) else 0.0
	draw_circle(base + Vector2(0, -118 + bob), 27, Color("#e8b48c"))
	var scarf := Color("#c94f3d")
	if str(GameState.data.equipped_cosmetic) == "panuelo_azul":
		scarf = Color("#3d6fc9")
	elif str(GameState.data.equipped_cosmetic) == "panuelo_dorado":
		scarf = Color("#e8b53a")
	draw_arc(base + Vector2(0, -122 + bob), 28, PI, TAU, 20, scarf, 15)
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-30, 0), base + Vector2(-20, -88 + bob),
		base + Vector2(20, -88 + bob), base + Vector2(30, 0)]), Color("#3f6d5a"))
	draw_line(base + Vector2(18, -78 + bob), base + Vector2(52, -34 + bob), Color("#e8b48c"), 13)
