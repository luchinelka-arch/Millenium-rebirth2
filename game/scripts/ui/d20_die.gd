extends Control
## V86: детализированный кубик d20 для окна событий.
## Рисуется кодом: шестиугольный силуэт икосаэдра, 10 видимых граней с разной освещённостью,
## золотые рёбра, блики на гранях, мягкая тень и свечение. Число лежит на центральной грани.
## Управление: set_rim(цвет, толщина) — рамка при крите, set_glow(0..1) — свечение, set_value(текст).

var rim_color := Color("e0bd79")
var rim_width := 3.0
var glow := 0.25
var base_color := Color("3a2468")
var value_text := "?"

var _label: Label = null
var _time := 0.0
var _tex: Texture2D = null

## V87: готовая картинка кубика (аметист и золото, пустая грань под число).
const FACE_PATH := "res://assets/ui/d20/d20_face.png"
## Центр пустой грани в долях картинки (x, y) — сюда ставится число.
const FACE_CENTER := Vector2(0.502, 0.545)

func _load_face() -> Texture2D:
	if ResourceLoader.exists(FACE_PATH):
		var res: Resource = load(FACE_PATH)
		if res is Texture2D:
			return res as Texture2D
	# Запуск из папки проекта без импорта: читаем файл напрямую.
	var img: Image = Image.new()
	if img.load(FACE_PATH) == OK:
		return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.size = size
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 46)
	_label.add_theme_color_override("font_color", Color("fff1c9"))
	_label.add_theme_color_override("font_outline_color", Color("1a0d33"))
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text = value_text
	add_child(_label)
	_tex = _load_face()
	if _tex != null:
		_place_label_on_face()
	set_process(true)

## Рамка картинки внутри контрола (картинка вписана по центру с сохранением пропорций).
func _tex_rect() -> Rect2:
	if _tex == null:
		return Rect2(Vector2.ZERO, size)
	var k: float = minf(size.x / float(_tex.get_width()), size.y / float(_tex.get_height()))
	var sz: Vector2 = Vector2(float(_tex.get_width()), float(_tex.get_height())) * k
	return Rect2((size - sz) * 0.5, sz)

func _place_label_on_face() -> void:
	var r: Rect2 = _tex_rect()
	var center: Vector2 = r.position + Vector2(r.size.x * FACE_CENTER.x, r.size.y * FACE_CENTER.y)
	_label.size = Vector2(120.0, 60.0)
	_label.position = center - _label.size * 0.5
	_label.pivot_offset = _label.size * 0.5

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func set_value(text: String) -> void:
	value_text = text
	if _label != null:
		_label.text = text

func set_rim(c: Color, w: float) -> void:
	rim_color = c
	rim_width = w
	queue_redraw()

func set_glow(g: float) -> void:
	glow = clampf(g, 0.0, 1.0)
	queue_redraw()

func _hex_point(center: Vector2, radius: float, angle_deg: float) -> Vector2:
	var a := deg_to_rad(angle_deg)
	return center + Vector2(cos(a), sin(a)) * radius

func _draw() -> void:
	if _tex != null:
		_draw_textured()
		return
	_draw_vector()

func _draw_textured() -> void:
	var r: Rect2 = _tex_rect()
	var c: Vector2 = r.position + r.size * 0.5
	var pulse: float = 0.6 + 0.4 * sin(_time * 2.4)
	# Мягкая тень под кубиком.
	for i in range(5):
		var k: float = float(i) / 4.0
		draw_colored_polygon(_ellipse(Vector2(c.x, r.end.y + 4.0), r.size.x * (0.40 - 0.05 * k), 9.0 - 1.4 * k), Color(0, 0, 0, 0.12))
	# Свечение вокруг (цвет рамки: золото / крит-успех / крит-провал).
	for i in range(6):
		var rad: float = r.size.x * (0.50 + 0.035 * float(i))
		draw_colored_polygon(_hexagon(c, rad), Color(rim_color.r, rim_color.g, rim_color.b, glow * 0.06 * pulse * float(6 - i) / 6.0))
	draw_texture_rect(_tex, r, false)
	# Живой блик, скользящий по кубику.
	var sh: float = fmod(_time * 0.35, 1.6) - 0.3
	if sh > 0.0 and sh < 1.0:
		var bx: float = r.position.x + r.size.x * sh
		draw_line(Vector2(bx, r.position.y + r.size.y * 0.12), Vector2(bx - r.size.x * 0.12, r.position.y + r.size.y * 0.55), Color(1, 1, 1, 0.16), 5.0, true)
	# Яркая кромка при критическом броске.
	if rim_width > 4.0:
		draw_polyline(_close(_hexagon(c, r.size.x * 0.50)), rim_color, rim_width * 0.5, true)

func _close(poly: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = poly.duplicate()
	if poly.size() > 0:
		out.append(poly[0])
	return out

func _draw_vector() -> void:
	var c := size * 0.5
	var R := minf(size.x, size.y) * 0.46
	# Тень под кубиком.
	draw_circle(c + Vector2(0, R * 0.92), R * 0.62, Color(0, 0, 0, 0.0))
	for i in range(6):
		var k := float(i) / 5.0
		draw_colored_polygon(_ellipse(c + Vector2(0, R * 0.98), R * (0.95 - 0.08 * k), R * (0.17 - 0.02 * k)), Color(0, 0, 0, 0.10))
	# Свечение вокруг (пульсирует).
	var pulse := 0.6 + 0.4 * sin(_time * 2.4)
	for i in range(5):
		var gr := R * (1.10 + 0.05 * float(i))
		draw_colored_polygon(_hexagon(c, gr), Color(rim_color.r, rim_color.g, rim_color.b, glow * 0.07 * pulse * (5 - i) / 5.0))
	# Вершины внешнего шестиугольника (острый угол вверху) и внутреннего треугольника.
	var H: Array[Vector2] = []
	for k in range(6):
		H.append(_hex_point(c, R, -90.0 + 60.0 * float(k)))
	var rt := R * 0.50
	var T: Array[Vector2] = [_hex_point(c, rt, -90.0), _hex_point(c, rt, 30.0), _hex_point(c, rt, 150.0)]
	var faces: Array = [
		[T[0], T[1], T[2]],
		[T[0], T[1], H[1]], [T[1], T[2], H[3]], [T[2], T[0], H[5]],
		[T[0], H[0], H[1]], [T[0], H[0], H[5]],
		[T[1], H[2], H[1]], [T[1], H[2], H[3]],
		[T[2], H[4], H[3]], [T[2], H[4], H[5]],
	]
	var light := Vector2(-0.55, -0.83).normalized()
	for idx in range(faces.size()):
		var f: Array = faces[idx]
		var centroid: Vector2 = ((f[0] as Vector2) + (f[1] as Vector2) + (f[2] as Vector2)) / 3.0
		var dir := (centroid - c)
		var lit := 0.5
		if dir.length() > 0.01:
			lit = 0.5 + 0.5 * dir.normalized().dot(light)
		var shade := 0.55 + 0.75 * lit
		if idx == 0:
			shade = 1.05 + 0.1 * sin(_time * 2.4)
		var col := Color(base_color.r * shade, base_color.g * shade, base_color.b * shade * 1.05, 1.0)
		draw_colored_polygon(PackedVector2Array([f[0], f[1], f[2]]), col)
	# Блики: светлая вуаль на верхне-левых гранях.
	for idx in [4, 6, 1]:
		var fl: Array = faces[idx]
		draw_colored_polygon(PackedVector2Array([fl[0], fl[1], fl[2]]), Color(1, 1, 1, 0.07 + 0.03 * sin(_time * 2.0 + float(idx))))
	# Рёбра.
	var edge_col := Color(rim_color.r * 0.85, rim_color.g * 0.85, rim_color.b * 0.85, 0.85)
	for f2 in faces:
		draw_polyline(PackedVector2Array([f2[0], f2[1], f2[2], f2[0]]), edge_col, 1.5, true)
	# Внешний контур.
	var outline := PackedVector2Array(H)
	outline.append(H[0])
	draw_polyline(outline, rim_color, rim_width, true)
	# Угловые «драгоценные» точки на вершинах.
	for p in H:
		draw_circle(p, 3.2, rim_color.lightened(0.35))
	# Тонкий блик по верхней кромке.
	draw_line(H[5].lerp(H[0], 0.12), H[0].lerp(H[1], 0.45), Color(1, 1, 1, 0.35), 2.0, true)

func _hexagon(center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(6):
		pts.append(_hex_point(center, radius, -90.0 + 60.0 * float(k)))
	return pts

func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(24):
		var a := TAU * float(k) / 24.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
