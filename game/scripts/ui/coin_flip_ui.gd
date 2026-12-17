class_name CoinFlipUI
extends CanvasLayer
## Монета судьбы для кооператива: игроки выбрали разные пути — каждый берёт сторону (орёл / решка),
## монета подбрасывается у обоих экранов одинаково, побеждает путь того, чья сторона выпала.
## Рисуется кодом в стиле костей игры: золото + аметист, кувырок вокруг горизонтальной оси,
## подскок, тень, искры при приземлении. Картинки сторон: assets/ui/coin/coin_heads.png и coin_tails.png.
##
## API:
##   open(my_title, partner_title, partner_name)  — показать окно выбора стороны
##   set_sides(my_side, partner_side)             — отметить занятые стороны ("heads" / "tails" / "")
##   flip(result, duration)                       — запустить бросок; сигнал finished(result) в конце
##   close()                                      — убрать окно

signal side_picked(side: String)
signal finished(result: String)

const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
const HEADS_PATH := "res://assets/ui/coin/coin_heads.png"
const TAILS_PATH := "res://assets/ui/coin/coin_tails.png"

var _heads_tex: Texture2D = null
var _tails_tex: Texture2D = null
var _root: Control = null
var _coin: Control = null
var _status: Label = null
var _btn_heads: Button = null
var _btn_tails: Button = null
var _my_side := ""
var _partner_side := ""
var _flipping := false
var _t := 0.0
var _dur := 2.4
var _result := "heads"
var _start_face := "heads"
var _turns := 0
var _burst := 9.0
var _sparks: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 190
	_rng.randomize()
	if ResourceLoader.exists(HEADS_PATH):
		_heads_tex = load(HEADS_PATH)
	if ResourceLoader.exists(TAILS_PATH):
		_tails_tex = load(TAILS_PATH)


func open(my_title: String, partner_title: String, partner_name: String) -> void:
	_build(my_title, partner_title, partner_name)


func _build(my_title: String, partner_title: String, partner_name: String) -> void:
	if _root != null:
		_root.queue_free()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_root = Control.new()
	_root.size = vp
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.size = vp
	dim.color = Color(0.01, 0.005, 0.03, 0.78)
	_root.add_child(dim)

	var pw := 860.0
	var ph := 620.0
	var pos := Vector2((vp.x - pw) * 0.5, (vp.y - ph) * 0.5)
	var win: Panel = Kit.make_window(_root, pos, Vector2(pw, ph), "gold")
	Kit.ribbon(win, "МОНЕТА СУДЬБЫ", pw * 0.5, -19.0, 320.0, Kit.GOLD_LIGHT, 18)
	win.add_child(Kit.label("Ваши пути разошлись", Vector2(40, 34), Vector2(pw - 80.0, 40), 30, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	win.add_child(Kit.label("Ты: %s\n%s: %s" % [my_title, partner_name, partner_title], Vector2(60, 84), Vector2(pw - 120.0, 70), 20, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	Kit.divider(win, 166.0, 600.0, "gold")

	_coin = Control.new()
	_coin.position = Vector2(pw * 0.5 - 130.0, 176.0)
	_coin.size = Vector2(260, 260)
	_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin.draw.connect(_draw_coin)
	win.add_child(_coin)

	_status = Kit.label("Выбери сторону монеты — чья выпадет, того путь и выбран.", Vector2(40, 446), Vector2(pw - 80.0, 56), 20, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	win.add_child(_status)

	var g: Variant = get_node_or_null("/root/NetSession")
	var main: Variant = g._main() if g != null else null
	_btn_heads = _make_btn("ОРЁЛ", Vector2(pw * 0.5 - 330.0, 508.0), main, Color("e0bd79"))
	_btn_tails = _make_btn("РЕШКА", Vector2(pw * 0.5 + 30.0, 508.0), main, Color("b79bff"))
	win.add_child(_btn_heads)
	win.add_child(_btn_tails)
	_btn_heads.pressed.connect(_pick.bind("heads"))
	_btn_tails.pressed.connect(_pick.bind("tails"))
	_my_side = ""
	_partner_side = ""
	_flipping = false
	_start_face = "heads"
	_coin.queue_redraw()


func _make_btn(text: String, pos: Vector2, main: Variant, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(300, 64)
	b.add_theme_font_size_override("font_size", 26)
	if main != null and main.has_method("_style_clean_gothic_button"):
		main._style_clean_gothic_button(b, col)
	return b


func _pick(side: String) -> void:
	if _flipping or _my_side != "":
		return
	if side == _partner_side:
		return
	side_picked.emit(side)


func set_sides(my_side: String, partner_side: String) -> void:
	_my_side = my_side
	_partner_side = partner_side
	if _root == null:
		return
	var taken_me := my_side != ""
	_btn_heads.disabled = taken_me or partner_side == "heads"
	_btn_tails.disabled = taken_me or partner_side == "tails"
	if taken_me:
		var word := "орёл" if my_side == "heads" else "решка"
		_status.text = "Ты выбрал: %s. Ждём напарника…" % word
	elif partner_side != "":
		var pw := "орёл" if partner_side == "heads" else "решка"
		_status.text = "Напарник взял %s — тебе остаётся другая сторона." % pw
	if my_side != "":
		_start_face = my_side


func flip(result: String, duration: float = 2.4) -> void:
	if _root == null:
		return
	_result = result
	_dur = duration
	_t = 0.0
	_flipping = true
	_burst = 9.0
	_sparks.clear()
	_btn_heads.disabled = true
	_btn_tails.disabled = true
	# Чётное число полуоборотов — начальная сторона; нечётное — обратная.
	var start := _start_face
	var need_flip: bool = (start != result)
	_turns = 6 + (1 if need_flip else 0)
	_status.text = "Монета в воздухе…"


func close() -> void:
	_flipping = false
	if _root != null:
		_root.queue_free()
		_root = null
	queue_free()


func _process(delta: float) -> void:
	_burst += delta
	if _flipping:
		_t += delta
		if _t >= _dur:
			_t = _dur
			_flipping = false
			_start_face = _result
			_burst = 0.0
			for i in 18:
				var a := _rng.randf() * TAU
				_sparks.append([Vector2(130, 160), Vector2(cos(a), sin(a) * 0.6) * _rng.randf_range(80.0, 230.0), 1.0])
			var word := "ОРЁЛ" if _result == "heads" else "РЕШКА"
			if _status != null:
				_status.text = "Выпал %s!" % word
			finished.emit(_result)
	for sp in _sparks:
		sp[0] += sp[1] * delta
		sp[2] -= delta * 1.6
	_sparks = _sparks.filter(func(s): return s[2] > 0.0)
	if _coin != null and (_flipping or _burst < 1.0 or not _sparks.is_empty()):
		_coin.queue_redraw()


func _draw_coin() -> void:
	var c: Control = _coin
	var center := Vector2(130, 130)
	var r := 108.0
	var lift := 0.0
	var angle := 0.0
	if _flipping:
		var u: float = clampf(_t / _dur, 0.0, 1.0)
		# Плавное замедление к концу, подскок параболой.
		var e: float = 1.0 - pow(1.0 - u, 2.2)
		angle = e * float(_turns) * PI
		lift = sin(u * PI) * 96.0 * (1.0 - u * 0.15)
	var cs: float = cos(angle)
	var face: String = _start_face
	var flips: int = int(floor(absf(angle) / PI + 0.5))
	if _flipping and flips % 2 == 1:
		face = "tails" if _start_face == "heads" else "heads"
	elif not _flipping:
		face = _start_face
	var tex: Texture2D = _heads_tex if face == "heads" else _tails_tex
	var squash: float = maxf(0.06, absf(cs))
	var cy := center.y - lift
	# Тень на столе: уменьшается, пока монета в воздухе.
	var sh: float = 1.0 - lift / 160.0
	c.draw_set_transform(Vector2(center.x, 236.0), 0.0, Vector2(1.0, 0.22))
	c.draw_circle(Vector2.ZERO, r * 0.92 * sh, Color(0, 0, 0, 0.42 * sh))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Свечение приземления.
	if _burst < 0.8:
		var k := 1.0 - _burst / 0.8
		c.draw_circle(Vector2(center.x, cy), r * (1.1 + 0.5 * (1.0 - k)), Color(1.0, 0.8, 0.35, 0.22 * k))
	# Ребро монеты: золотая полоска при вращении.
	var h: float = r * 2.0 * squash
	if squash < 0.995:
		var edge_h: float = r * 2.0 * 0.07 * (1.0 - squash)
		c.draw_rect(Rect2(center.x - r * 0.98, cy - h * 0.5 - edge_h * 0.0, r * 1.96, h + edge_h), Color("a47d2e"), true)
	if tex != null:
		c.draw_texture_rect(tex, Rect2(center.x - r, cy - h * 0.5, r * 2.0, h), false)
	else:
		c.draw_circle(Vector2(center.x, cy), r, Color("e0bd79"))
	for sp in _sparks:
		var a: float = clampf(sp[2], 0.0, 1.0)
		c.draw_circle(sp[0], 3.0, Color(1.0, 0.86, 0.45, a))
