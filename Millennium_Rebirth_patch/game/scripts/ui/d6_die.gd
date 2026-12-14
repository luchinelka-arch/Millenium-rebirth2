class_name D6Die
extends Control
## Процедурный кубик d6 в том же стиле, что и d20_die.gd (аметист + золото), но целиком рисуется кодом.
## Видны три грани куба в изометрии: сверху выпавшее число, по бокам — «соседние» (сумма противоположных = 7).
## API:
##   roll_to(value, duration)  — анимация броска (кувырок + подскок), в конце сигнал rolled(value)
##   set_value(value)          — показать число сразу, без анимации
##   set_rim(цвет, толщина)    — рамка (золото — обычный бросок, яркая — «звёздная» шестёрка)
##   set_glow(0..1)            — свечение
## Размер задаётся size у контрола: куб вписывается по центру.

signal rolled(value: int)

var rim_color := Color("e0bd79")
var rim_width := 3.0
var glow := 0.25
var base_color := Color("3a2468")
var pip_color := Color("fff1c9")
var pip_outline := Color("1a0d33")

var value := 1
var _shown := 1
var _time := 0.0
var _rolling := false
var _roll_t := 0.0
var _roll_dur := 0.8
var _roll_target := 1
var _tick := 0.0
var _rng := RandomNumberGenerator.new()

## (верх) -> [левая грань, правая грань]. Построено вращениями куба из (1; 2, 3): пары не противоположны и не равны.
const SIDES := {
	1: [2, 3],
	2: [6, 3],
	3: [2, 6],
	4: [2, 1],
	5: [1, 3],
	6: [5, 3],
}

const PIP_CELLS := {
	1: [Vector2(0.5, 0.5)],
	2: [Vector2(0.27, 0.27), Vector2(0.73, 0.73)],
	3: [Vector2(0.27, 0.27), Vector2(0.5, 0.5), Vector2(0.73, 0.73)],
	4: [Vector2(0.27, 0.27), Vector2(0.73, 0.27), Vector2(0.27, 0.73), Vector2(0.73, 0.73)],
	5: [Vector2(0.27, 0.27), Vector2(0.73, 0.27), Vector2(0.5, 0.5), Vector2(0.27, 0.73), Vector2(0.73, 0.73)],
	6: [Vector2(0.27, 0.2), Vector2(0.27, 0.5), Vector2(0.27, 0.8), Vector2(0.73, 0.2), Vector2(0.73, 0.5), Vector2(0.73, 0.8)],
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	if _rolling:
		_roll_t += delta
		_tick -= delta
		if _tick <= 0.0:
			# Пока кубик кувыркается, грани мелькают; к концу мелькание замедляется.
			var p: float = clampf(_roll_t / _roll_dur, 0.0, 1.0)
			_tick = lerpf(0.05, 0.16, p)
			_shown = _rng.randi_range(1, 6)
		if _roll_t >= _roll_dur:
			_rolling = false
			_shown = _roll_target
			value = _roll_target
			rolled.emit(value)
	queue_redraw()


func set_value(v: int) -> void:
	value = clampi(v, 1, 6)
	_shown = value
	_rolling = false
	queue_redraw()


func roll_to(v: int, duration: float = 0.8) -> void:
	_roll_target = clampi(v, 1, 6)
	_roll_dur = maxf(0.05, duration)
	_roll_t = 0.0
	_tick = 0.0
	_rolling = true


func is_rolling() -> bool:
	return _rolling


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


func _shade(shade: float) -> Color:
	return Color(minf(base_color.r * shade, 1.0), minf(base_color.g * shade, 1.0), minf(base_color.b * shade * 1.05, 1.0), 1.0)


## Точка грани по её координатам (x, y) в единичном квадрате: origin + u*x + v*y.
func _map(origin: Vector2, u: Vector2, v: Vector2, p: Vector2) -> Vector2:
	return origin + u * p.x + v * p.y


func _draw_pips(origin: Vector2, u: Vector2, v: Vector2, n: int, radius: float) -> void:
	var cells: Array = PIP_CELLS.get(n, [])
	for cell in cells:
		var cp: Vector2 = cell
		# Круг в координатах грани превращается в эллипс на скошенной плоскости куба.
		var ring := PackedVector2Array()
		var ring2 := PackedVector2Array()
		for k in range(14):
			var a := TAU * float(k) / 14.0
			ring.append(_map(origin, u, v, cp + Vector2(cos(a), sin(a)) * radius * 1.35))
			ring2.append(_map(origin, u, v, cp + Vector2(cos(a), sin(a)) * radius))
		draw_colored_polygon(ring, pip_outline)
		draw_colored_polygon(ring2, pip_color)
		# Крошечный блик на точке.
		var hl: Vector2 = _map(origin, u, v, cp + Vector2(-0.025, -0.03))
		draw_circle(hl, 1.4, Color(1, 1, 1, 0.55))


func _draw() -> void:
	var shown: int = _shown
	var r_box: float = minf(size.x, size.y)
	if r_box <= 1.0:
		return
	var R: float = r_box * 0.44
	var base_c: Vector2 = size * 0.5
	var p: float = 1.0
	var off := Vector2.ZERO
	var rot := 0.0
	if _rolling:
		p = clampf(_roll_t / _roll_dur, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - p, 3.0)
		rot = (1.0 - e) * TAU * 1.25
		off = Vector2(0.0, -absf(sin(p * PI * 3.0)) * (1.0 - p) * R * 0.55)
	# Тень остаётся на месте (кубик «подпрыгивает» над ней).
	var lift: float = absf(off.y) / maxf(R, 1.0)
	for i in range(5):
		var k: float = float(i) / 4.0
		draw_colored_polygon(_ellipse(base_c + Vector2(0, R * 0.98), R * (0.92 - 0.10 * k - lift * 0.2), R * (0.17 - 0.02 * k)), Color(0, 0, 0, 0.12 * (1.0 - lift)))
	# Свечение (пульсирует).
	var pulse: float = 0.6 + 0.4 * sin(_time * 2.4)
	for i in range(5):
		var gr: float = R * (1.12 + 0.06 * float(i))
		draw_colored_polygon(_hexagon(base_c + off, gr), Color(rim_color.r, rim_color.g, rim_color.b, glow * 0.07 * pulse * float(5 - i) / 5.0))
	draw_set_transform(base_c + off, rot, Vector2.ONE)
	var c := Vector2.ZERO
	var H: Array[Vector2] = []
	for k in range(6):
		H.append(_hex_point(c, R, -90.0 + 60.0 * float(k)))
	# Три видимые грани куба.
	var top_poly := PackedVector2Array([H[5], H[0], H[1], c])
	var left_poly := PackedVector2Array([H[5], c, H[3], H[4]])
	var right_poly := PackedVector2Array([c, H[1], H[2], H[3]])
	var lit_top: float = 1.22 + 0.06 * sin(_time * 2.4)
	draw_colored_polygon(top_poly, _shade(lit_top))
	draw_colored_polygon(left_poly, _shade(0.92))
	draw_colored_polygon(right_poly, _shade(0.58))
	# Светлая вуаль (блик) на верхней грани и грани слева.
	draw_colored_polygon(top_poly, Color(1, 1, 1, 0.06 + 0.03 * sin(_time * 2.0)))
	draw_colored_polygon(left_poly, Color(1, 1, 1, 0.03))
	# Точки на гранях: сверху выпавшее число.
	var sides: Array = SIDES.get(shown, [2, 3])
	_draw_pips(H[5], H[0] - H[5], c - H[5], shown, 0.085)
	_draw_pips(H[5], c - H[5], H[4] - H[5], int(sides[0]), 0.085)
	_draw_pips(c, H[1] - c, H[3] - c, int(sides[1]), 0.085)
	# Рёбра и контур.
	var edge_col := Color(rim_color.r * 0.85, rim_color.g * 0.85, rim_color.b * 0.85, 0.9)
	draw_polyline(PackedVector2Array([H[5], c, H[1]]), edge_col, 1.6, true)
	draw_polyline(PackedVector2Array([c, H[3]]), edge_col, 1.6, true)
	var outline := PackedVector2Array(H)
	outline.append(H[0])
	draw_polyline(outline, rim_color, rim_width, true)
	for pt in H:
		draw_circle(pt, 2.8, rim_color.lightened(0.35))
	# Тонкий блик по верхней кромке.
	draw_line(H[5].lerp(H[0], 0.12), H[0].lerp(H[1], 0.45), Color(1, 1, 1, 0.38), 2.0, true)
	# Яркая кромка у «звёздного» броска.
	if rim_width > 4.0:
		draw_polyline(outline, rim_color, rim_width * 0.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Живой блик, скользящий по кубику (только в покое).
	if not _rolling:
		var sh: float = fmod(_time * 0.35, 1.6) - 0.3
		if sh > 0.0 and sh < 1.0:
			var bx: float = base_c.x - R + 2.0 * R * sh
			draw_line(Vector2(bx, base_c.y - R * 0.7), Vector2(bx - R * 0.25, base_c.y - R * 0.1), Color(1, 1, 1, 0.14), 4.0, true)
