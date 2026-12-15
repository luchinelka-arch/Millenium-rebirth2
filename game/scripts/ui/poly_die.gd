class_name PolyDie
extends Control
## Кубик d20 / d100 для карт «Азарта»: нарисованная картинка кубика, число на грани,
## кувырок с подскоком при броске, вспышка при остановке и искры.
## API такое же, как у d6_die.gd: roll_to(value, duration), set_value(value), set_rim(цвет, толщина), set_glow(0..1).
## Грани задаются свойством sides (20 или 100).

signal rolled(value: int)

const FACES := {
	20: "res://assets/ui/d20/d20_face_v2.png",
	100: "res://assets/ui/d100/d100_face.png",
}
## Центр пустой грани в долях картинки.
const FACE_CENTER := {20: Vector2(0.501, 0.47), 100: Vector2(0.502, 0.465)}

var sides: int = 20
var rim_color := Color("e0bd79")
var rim_width := 3.0
var glow := 0.25
var value := 1

var _tex: Texture2D = null
var _label: Label = null
var _time := 0.0
var _rolling := false
var _roll_t := 0.0
var _roll_dur := 0.8
var _roll_target := 1
var _tick := 0.0
var _burst_t := 9.0
var _sparks: Array = []
var _rng := RandomNumberGenerator.new()

func _load_face() -> Texture2D:
	var path: String = str(FACES.get(sides, FACES[20]))
	if not ResourceLoader.exists(path):
		path = str(FACES[20])
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return res as Texture2D
	var img := Image.new()
	if img.load(path) == OK:
		return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_tex = _load_face()
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 40 if sides <= 20 else 34)
	_label.add_theme_color_override("font_color", Color("fff1c9"))
	_label.add_theme_color_override("font_outline_color", Color("1a0d33"))
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text = str(value)
	add_child(_label)
	_place_label()
	resized.connect(_place_label)
	pivot_offset = size * 0.5
	set_process(true)

func _tex_rect() -> Rect2:
	if _tex == null:
		return Rect2(Vector2.ZERO, size)
	var k: float = minf(size.x / float(_tex.get_width()), size.y / float(_tex.get_height()))
	var sz := Vector2(float(_tex.get_width()), float(_tex.get_height())) * k
	return Rect2((size - sz) * 0.5, sz)

func _place_label() -> void:
	if _label == null:
		return
	var r: Rect2 = _tex_rect()
	var fc: Vector2 = FACE_CENTER.get(sides, FACE_CENTER[20])
	var center: Vector2 = r.position + Vector2(r.size.x * fc.x, r.size.y * fc.y)
	_label.size = Vector2(120.0, 60.0)
	_label.position = center - _label.size * 0.5
	_label.pivot_offset = _label.size * 0.5
	pivot_offset = size * 0.5

func set_value(v: int) -> void:
	value = v
	if _label != null:
		_label.text = str(v)

func set_rim(c: Color, w: float) -> void:
	rim_color = c
	rim_width = w
	queue_redraw()

func set_glow(g: float) -> void:
	glow = clampf(g, 0.0, 1.0)
	queue_redraw()

func is_rolling() -> bool:
	return _rolling

func roll_to(v: int, duration: float = 0.8) -> void:
	_roll_target = clampi(v, 1, sides)
	_roll_dur = maxf(0.05, duration)
	_roll_t = 0.0
	_rolling = true
	_tick = 0.0
	set_rim(Color("e0bd79"), 3.0)
	set_glow(0.25)

func _process(delta: float) -> void:
	_time += delta
	_burst_t += delta
	if _rolling:
		_roll_t += delta
		_tick -= delta
		var k: float = clampf(_roll_t / _roll_dur, 0.0, 1.0)
		if _tick <= 0.0:
			# Числа мелькают всё медленнее — как у настоящего кубика.
			_tick = lerpf(0.04, 0.16, k)
			set_value(_rng.randi_range(1, sides))
		rotation = sin(k * PI * 5.0) * (1.0 - k) * 0.9 + k * TAU * 2.0 * (1.0 - k)
		scale = Vector2.ONE * (1.0 + 0.22 * sin(k * PI))
		if k >= 1.0:
			_rolling = false
			rotation = 0.0
			scale = Vector2.ONE
			set_value(_roll_target)
			_burst_t = 0.0
			_spawn_sparks()
			set_glow(0.8)
			rolled.emit(_roll_target)
	else:
		glow = lerpf(glow, 0.25, minf(1.0, delta * 1.5))
	for sp in _sparks:
		sp[0] += sp[1] * delta
		sp[2] -= delta
	_sparks = _sparks.filter(func(s): return s[2] > 0.0)
	queue_redraw()

func _spawn_sparks() -> void:
	var c: Vector2 = size * 0.5
	for i in 14:
		var a: float = _rng.randf() * TAU
		_sparks.append([c, Vector2.from_angle(a) * _rng.randf_range(60.0, 200.0), _rng.randf_range(0.3, 0.7)])

func _draw() -> void:
	var r: Rect2 = _tex_rect()
	var c: Vector2 = r.position + r.size * 0.5
	var pulse: float = 0.6 + 0.4 * sin(_time * 2.4)
	for i in range(6):
		var rad: float = r.size.x * (0.46 + 0.04 * float(i))
		draw_circle(c, rad, Color(rim_color.r, rim_color.g, rim_color.b, glow * 0.05 * pulse * float(6 - i) / 6.0))
	if _tex != null:
		draw_texture_rect(_tex, r, false)
	else:
		draw_circle(c, r.size.x * 0.42, Color("3a2468"))
		draw_arc(c, r.size.x * 0.42, 0.0, TAU, 48, rim_color, 3.0, true)
	if rim_width > 4.0:
		draw_arc(c, r.size.x * 0.48, 0.0, TAU, 64, rim_color, rim_width * 0.5, true)
	if _burst_t < 0.45:
		var a: float = 1.0 - _burst_t / 0.45
		draw_arc(c, r.size.x * (0.4 + _burst_t * 0.9), 0.0, TAU, 48, Color(1.0, 0.95, 0.7, a * 0.7), 4.0, true)
	for sp in _sparks:
		var al: float = clampf(float(sp[2]) * 2.0, 0.0, 1.0)
		draw_circle(sp[0], 3.0, Color(1.0, 0.9, 0.55, al))
