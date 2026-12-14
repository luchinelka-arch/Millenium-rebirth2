extends "res://scripts/core/game_module_base.gd"

## Экран «Зал предков»: дерево по пяти ветвям, обеты, испытания и Архив.
## Плюс окна старта забега: выбор одного из нескольких даров и результат «Колеса предков».
## Открывается из главного меню. Расчёты и сохранение — в systems/meta_hall_service.gd.

const Content = preload("res://scripts/data/meta_content_data.gd")

const GOLD := Color("f0cf8e")
const GREEN := Color("9df2c0")
const RED := Color("f08a95")
const CELL := Vector2(236.0, 150.0)
const NODE_SZ := Vector2(204.0, 112.0)
const TREE_POS := Vector2(60.0, 190.0)
const DETAIL_POS := Vector2(1330.0, 190.0)
const DETAIL_SZ := Vector2(530.0, 760.0)

signal picked(result: Dictionary)

var _overlay: Control = null
var _canvas: Control = null
var _body: Control = null
var _tabs_box: Control = null
var _head_echo: Label = null
var _head_sub: Label = null
var _tab: int = 0            # 0..4 — ветви, 5 — обеты, 6 — испытания и Архив
var _selected: String = ""
var _message: String = ""
var _message_ok: bool = false
var _pick_layer: Control = null

func _hall() -> Variant:
	return _game._architecture_modules["hall"]

func _hs() -> Variant:
	return _game._architecture_modules["heritage"]

func is_open() -> bool:
	return _overlay != null and is_instance_valid(_overlay)

# ------------------------------------------------------------------ вход и выход

func show_hall() -> void:
	if is_open():
		return
	if _game.settings_panel != null and is_instance_valid(_game.settings_panel):
		return
	_tab = 0
	_selected = ""
	_message = ""
	var vp: Vector2 = _game.get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1920.0, 1080.0)
	var ov := ColorRect.new()
	ov.name = "HallModal"
	ov.color = Color(0.015, 0.01, 0.04, 1.0)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.z_index = 1000
	ov.z_as_relative = false
	ov.size = vp
	_game.add_child(ov)
	_game.settings_panel = ov
	ov.set_meta("escape_closable", true)
	ov.set_meta("escape_action", Callable(self, "close"))
	ov.tree_exited.connect(_on_gone.bind(ov))
	_overlay = ov
	var canvas := Control.new()
	canvas.size = Vector2(1920.0, 1080.0)
	var k: float = minf(vp.x / 1920.0, vp.y / 1080.0)
	canvas.scale = Vector2.ONE * k
	canvas.position = Vector2((vp.x - 1920.0 * k) * 0.5, (vp.y - 1080.0 * k) * 0.5)
	ov.add_child(canvas)
	_canvas = canvas
	_build_frame()
	_hall().evaluate_challenges()
	_show_notices()
	_rebuild()

func _on_gone(ov: Control) -> void:
	if _overlay == ov:
		_overlay = null
		_canvas = null
		_body = null

func close() -> void:
	if not is_open():
		return
	var ov: Control = _overlay
	_overlay = null
	_game.settings_panel = null
	ov.queue_free()

# ------------------------------------------------------------------ помощники отрисовки

func _label(text: String, size: int, color: Color, rect: Rect2, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("080914"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _button(text: String, color: Color, rect: Rect2, size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", size)
	_game.style_button(b, color)
	return b

func _panel(rect: Rect2, color: Color, border: Color) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _branch_color(i: int) -> Color:
	return Color(str(Content.BRANCHES[clampi(i, 0, Content.BRANCHES.size() - 1)]["color"]))

func _build_frame() -> void:
	_canvas.add_child(_label("ЗАЛ ПРЕДКОВ", 52, Color("f3e6c4"), Rect2(0, 14, 1920, 64), HORIZONTAL_ALIGNMENT_CENTER))
	_head_sub = _label("", 22, Color("d9c8f0"), Rect2(0, 76, 1920, 30), HORIZONTAL_ALIGNMENT_CENTER)
	_canvas.add_child(_head_sub)
	_head_echo = _label("", 30, GOLD, Rect2(60, 26, 700, 44))
	_canvas.add_child(_head_echo)
	var back := _button("НАЗАД", Color("b3a6c6"), Rect2(1700, 24, 160, 48), 22)
	back.pressed.connect(close)
	_canvas.add_child(back)
	_tabs_box = Control.new()
	_tabs_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_tabs_box)

func _rebuild() -> void:
	if not is_open():
		return
	var echo: int = int(_hs().state().get("echo", 0))
	_head_echo.text = "Эхо предков: %d" % echo
	_head_sub.text = "Изучено узлов: %d из %d   ·   Тяжесть: %d из %d   ·   Множитель Эха ×%.2f" % [
		_hall().owned_count(), Content.NODES.size(), _hall().heat(), _hall().heat_cap(), _hall().echo_mult_for(_hall().heat())]
	for c in _tabs_box.get_children():
		c.queue_free()
	var names: Array = []
	for b in Content.BRANCHES:
		names.append(str(b["name"]))
	names.append("Обеты")
	names.append("Испытания")
	var w: float = 1800.0 / float(names.size())
	for i in names.size():
		var col: Color = _branch_color(i) if i < Content.BRANCHES.size() else Color("d9c8f0")
		var btn := _button(str(names[i]).to_upper(), col if i == _tab else col.darkened(0.45), Rect2(60.0 + w * float(i), 118.0, w - 8.0, 52.0), 20)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_tab = idx
			_selected = ""
			_message = ""
			_rebuild())
		_tabs_box.add_child(btn)
	if _body != null and is_instance_valid(_body):
		_body.queue_free()
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_body)
	if _tab < Content.BRANCHES.size():
		_build_tree()
	elif _tab == Content.BRANCHES.size():
		_build_vows()
	else:
		_build_challenges()

# ------------------------------------------------------------------ дерево

func _nodes_of(branch: int) -> Array:
	var out: Array = []
	for n in Content.NODES:
		if int(n["br"]) == branch:
			out.append(n)
	return out

func _node_center(n: Dictionary) -> Vector2:
	return TREE_POS + Vector2(float(n["gx"]) * CELL.x, float(n["gy"]) * CELL.y) + NODE_SZ * 0.5

func _build_tree() -> void:
	var col: Color = _branch_color(_tab)
	var br: Dictionary = Content.BRANCHES[_tab]
	_body.add_child(_label(str(br["sub"]), 22, col.lightened(0.3), Rect2(60, 176, 1200, 30)))
	var nodes: Array = _nodes_of(_tab)
	var by_id: Dictionary = {}
	for n in nodes:
		by_id[str(n["id"])] = n
	# связи
	for n2 in nodes:
		var links: Array = []
		links.append_array(n2["req"])
		links.append_array(n2["req_any"])
		for r in links:
			if not by_id.has(str(r)):
				continue
			var line := Line2D.new()
			line.width = 5.0
			line.default_color = col if _hall().owned(str(r)) else Color(0.4, 0.38, 0.5, 0.5)
			line.add_point(_node_center(by_id[str(r)]))
			line.add_point(_node_center(n2))
			_body.add_child(line)
	for n3 in nodes:
		_body.add_child(_make_node_button(n3, col))
	_build_detail()

## Эмблема ветви (assets/ui/hall/hall_*.png); если файла нет, значок просто не рисуется.
func _emblem(branch: int) -> Texture2D:
	if branch < 0 or branch >= Content.BRANCHES.size():
		return null
	var path: String = "res://assets/ui/hall/%s.png" % str(Content.BRANCHES[branch].get("emblem", ""))
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

func _make_node_button(n: Dictionary, col: Color) -> Button:
	var st: String = str(_hall().node_state(n))
	var b := Button.new()
	b.position = TREE_POS + Vector2(float(n["gx"]) * CELL.x, float(n["gy"]) * CELL.y)
	b.size = NODE_SZ
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 18)
	var mark: String = ""
	var c: Color = col
	match st:
		"owned": mark = "✔ "; c = col
		"available": c = col.lightened(0.15)
		"gated": mark = "⚑ "; c = Color("8a7cb0")
		_: mark = "🔒 "; c = Color("5a5470")
	var cost_txt: String = "изучено" if st == "owned" else ("%d Эха" % int(n["cost"]))
	b.text = "%s%s\n%s" % [mark, str(n["n"]), cost_txt]
	_game.style_button(b, c)
	var emblem: Texture2D = _emblem(int(n["br"]))
	if emblem != null:
		b.icon = emblem
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 40)
	if str(n["id"]) == _selected:
		b.modulate = Color(1.25, 1.2, 1.1)
	var nid: String = str(n["id"])
	b.pressed.connect(func() -> void:
		_selected = nid
		_message = ""
		_rebuild())
	return b

func _build_detail() -> void:
	_body.add_child(_panel(Rect2(DETAIL_POS, DETAIL_SZ), Color(0.04, 0.03, 0.09, 0.92), _branch_color(_tab)))
	if _selected == "" or _hall().node_def(_selected).is_empty():
		_body.add_child(_label("Выбери узел, чтобы увидеть описание.\n\n✔ изучено\n⚑ нужно испытание\n🔒 сначала изучи соседний узел", 22, Color("cfc8df"), Rect2(DETAIL_POS + Vector2(24, 24), DETAIL_SZ - Vector2(48, 48)), HORIZONTAL_ALIGNMENT_LEFT, true))
		return
	var n: Dictionary = _hall().node_def(_selected)
	var st: String = str(_hall().node_state(n))
	var big: Texture2D = _emblem(int(n["br"]))
	if big != null:
		var pic := TextureRect.new()
		pic.texture = big
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = DETAIL_POS + Vector2(DETAIL_SZ.x - 112.0, 14.0)
		pic.size = Vector2(88, 88)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(pic)
	_body.add_child(_label(str(n["n"]), 32, Color("f3e6c4"), Rect2(DETAIL_POS + Vector2(24, 20), Vector2(DETAIL_SZ.x - 150.0, 80)), HORIZONTAL_ALIGNMENT_LEFT, true))
	_body.add_child(_label(str(n["d"]), 21, Color("e4e0ef"), Rect2(DETAIL_POS + Vector2(24, 110), Vector2(DETAIL_SZ.x - 48.0, 260)), HORIZONTAL_ALIGNMENT_LEFT, true))
	var info: String = ""
	match st:
		"owned": info = "Изучено."
		"locked": info = "Сначала изучи соседний узел."
		"gated":
			var ch: Dictionary = _hall().challenge_def(str(n["gate"]))
			info = "Нужно испытание «%s».\n%s" % [str(ch.get("name", "?")), str(ch.get("desc", ""))]
		_: info = "Стоимость: %d Эха предков." % int(n["cost"])
	_body.add_child(_label(info, 20, GOLD, Rect2(DETAIL_POS + Vector2(24, 400), Vector2(DETAIL_SZ.x - 48.0, 150)), HORIZONTAL_ALIGNMENT_LEFT, true))
	if _message != "":
		_body.add_child(_label(_message, 20, GREEN if _message_ok else RED, Rect2(DETAIL_POS + Vector2(24, 560), Vector2(DETAIL_SZ.x - 48.0, 90)), HORIZONTAL_ALIGNMENT_LEFT, true))
	if st == "available":
		var buy := _button("ИЗУЧИТЬ — %d" % int(n["cost"]), GREEN, Rect2(DETAIL_POS + Vector2(24, DETAIL_SZ.y - 80.0), Vector2(DETAIL_SZ.x - 48.0, 56)), 24)
		var nid: String = str(n["id"])
		buy.pressed.connect(func() -> void:
			var err: String = str(_hall().buy_node(nid))
			_message = err if err != "" else "Узел изучен."
			_message_ok = err == ""
			_rebuild())
		_body.add_child(buy)

# ------------------------------------------------------------------ обеты

func _build_vows() -> void:
	var rows: Array = []
	for vid in Content.VOWS.keys():
		rows.append(str(vid))
	var in_run: bool = str(_game.player_race) != "" and not _hs().run_is_over()
	_body.add_child(_label("Обеты — добровольные усложнения следующего забега. Каждый ранг даёт тяжесть, а тяжесть — прибавку к Эху предков (+%d%% за единицу)." % int(round(float(Content.ECHO_PER_HEAT) * 100.0)), 21, Color("d9c8f0"), Rect2(60, 178, 1800, 56), HORIZONTAL_ALIGNMENT_LEFT, true))
	if in_run:
		_body.add_child(_label("Идёт забег: обеты можно менять только из главного меню.", 20, RED, Rect2(60, 232, 1800, 28)))
	var col_w: float = 890.0
	for i in rows.size():
		var vid2: String = str(rows[i])
		var v: Dictionary = Content.VOWS[vid2]
		var x: float = 60.0 + float(i % 2) * (col_w + 20.0)
		var y: float = 266.0 + float(i / 2) * 98.0
		var open: bool = _hall().vow_available(vid2)
		var rank: int = _hall().vow_rank(vid2)
		_body.add_child(_panel(Rect2(x, y, col_w, 88), Color(0.05, 0.035, 0.1, 0.9), Color("f2c53d") if rank > 0 else Color(0.35, 0.3, 0.5)))
		var desc: String = str(v["desc"])
		if desc.contains("%d"):
			desc = desc % int(v["per"])
		var title: String = "%s   [%d/%d]   тяжесть %d" % [str(v["name"]), rank, int(v["max"]), int(v["heat"])]
		_body.add_child(_label(title if open else "🔒 " + str(v["name"]) + " — откроется в Зале предков", 22, Color("f3e6c4") if open else Color("7a7290"), Rect2(x + 16, y + 6, col_w - 220, 30)))
		_body.add_child(_label(desc, 18, Color("cfc8df") if open else Color("6a6480"), Rect2(x + 16, y + 40, col_w - 220, 44), HORIZONTAL_ALIGNMENT_LEFT, true))
		if open and not in_run:
			var minus := _button("−", Color("b3a6c6"), Rect2(x + col_w - 190, y + 18, 56, 52), 28)
			var plus := _button("+", Color("f2c53d"), Rect2(x + col_w - 124, y + 18, 56, 52), 28)
			minus.pressed.connect(func() -> void:
				_message = str(_hall().set_vow(vid2, _hall().vow_rank(vid2) - 1))
				_message_ok = false
				_rebuild())
			plus.pressed.connect(func() -> void:
				_message = str(_hall().set_vow(vid2, _hall().vow_rank(vid2) + 1))
				_message_ok = false
				_rebuild())
			_body.add_child(minus)
			_body.add_child(plus)
	var clear := _button("СНЯТЬ ВСЕ ОБЕТЫ", Color("b3a6c6"), Rect2(60, 990, 320, 50), 20)
	clear.pressed.connect(func() -> void:
		_hall().clear_vows()
		_message = ""
		_rebuild())
	_body.add_child(clear)
	if _message != "":
		_body.add_child(_label(_message, 20, RED, Rect2(400, 1000, 1400, 30)))
	_body.add_child(_label("Рекорд тяжести: %d" % int(_hall().state().get("heat_best", 0)), 20, GOLD, Rect2(1500, 1000, 360, 30), HORIZONTAL_ALIGNMENT_RIGHT))

# ------------------------------------------------------------------ испытания и Архив

func _reward_text(r: Dictionary) -> String:
	var parts: Array = []
	if int(r.get("echo", 0)) > 0:
		parts.append("+%d Эха" % int(r["echo"]))
	for x in r.get("relics", []):
		parts.append("реликвия «%s»" % str(x))
	for x2 in r.get("archetypes", []):
		parts.append("архетип «%s»" % str(Content.ARCHETYPES.get(str(x2), {}).get("title", x2)))
	for x3 in r.get("cards", []):
		parts.append("карта «%s»" % str(x3))
	return ", ".join(parts)

func _build_challenges() -> void:
	_body.add_child(_label("ИСПЫТАНИЯ", 26, GOLD, Rect2(60, 178, 900, 34)))
	for i in Content.CHALLENGES.size():
		var c: Dictionary = Content.CHALLENGES[i]
		var done: bool = _hall().challenge_done(str(c["id"]))
		var y: float = 218.0 + float(i) * 52.0
		var head: String = ("✔ " if done else "○ ") + str(c["name"]) + " — " + str(c["desc"])
		_body.add_child(_label(head, 19, GREEN if done else Color("e4e0ef"), Rect2(60, y, 900, 24)))
		_body.add_child(_label("Награда: " + _reward_text(c["reward"]) + ("   ·   " + str(c["opens"]) if str(c.get("opens", "")) != "" else ""), 16, Color("a99cc4"), Rect2(78, y + 24, 880, 22)))
	_body.add_child(_label("АРХИВ — НАГРАДЫ ЗА ОТКРЫТИЯ", 26, GOLD, Rect2(1000, 178, 860, 34)))
	for j in Content.ARCHIVE.size():
		var a: Dictionary = Content.ARCHIVE[j]
		var got: bool = str(a["id"]) in _hall().state()["archive"]
		var have: int = int(_hall().archive_count(str(a["src"])))
		var src_name: String = {"cards": "карт", "relics": "реликвий", "enemies": "врагов"}.get(str(a["src"]), str(a["src"]))
		var yy: float = 218.0 + float(j) * 52.0
		_body.add_child(_label(("✔ " if got else "○ ") + "Открыть %d %s   (сейчас %d)" % [int(a["count"]), src_name, mini(have, int(a["count"]))], 19, GREEN if got else Color("e4e0ef"), Rect2(1000, yy, 860, 24)))
		_body.add_child(_label("Награда: " + _reward_text(a["reward"]), 16, Color("a99cc4"), Rect2(1018, yy + 24, 840, 22)))

# ------------------------------------------------------------------ сообщения о наградах

func _show_notices() -> void:
	var notes: Array = _hall().state()["notices"]
	if notes.is_empty():
		return
	var text: String = "\n".join(notes.slice(0, 6))
	if notes.size() > 6:
		text += "\n… и ещё %d." % (notes.size() - 6)
	notes.clear()
	_canvas.add_child(_panel(Rect2(460, 930, 1000, 120), Color(0.05, 0.035, 0.1, 0.95), GOLD))
	var lab := _label(text, 18, GOLD, Rect2(480, 936, 960, 110), HORIZONTAL_ALIGNMENT_CENTER, true)
	_canvas.add_child(lab)
	var t: SceneTreeTimer = _game.get_tree().create_timer(7.0)
	t.timeout.connect(func() -> void:
		if is_instance_valid(lab):
			lab.queue_free())
	_game.save_meta()

# ------------------------------------------------------------------ окна старта забега

func _open_pick_layer(title: String, sub: String) -> Control:
	if _pick_layer != null and is_instance_valid(_pick_layer):
		_pick_layer.queue_free()
	var layer := ColorRect.new()
	layer.color = Color(0.01, 0.005, 0.03, 0.9)
	layer.size = Vector2(_game.VW, _game.VH)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.z_index = 1200
	layer.z_as_relative = false
	_game.add_child(layer)
	_pick_layer = layer
	layer.add_child(_label(title, 40, Color("f3e6c4"), Rect2(0, 110, _game.VW, 56), HORIZONTAL_ALIGNMENT_CENTER))
	layer.add_child(_label(sub, 20, Color("d9c8f0"), Rect2(0, 170, _game.VW, 30), HORIZONTAL_ALIGNMENT_CENTER))
	return layer

func _close_pick_layer() -> void:
	if _pick_layer != null and is_instance_valid(_pick_layer):
		_pick_layer.queue_free()
	_pick_layer = null

func _option_card(layer: Control, opt: Dictionary, rect: Rect2) -> Button:
	var rarity: String = str(opt.get("rarity", "common"))
	var col: Color = _game.RARITY_COLORS.get(rarity, Color("b45adf"))
	layer.add_child(_panel(rect, Color(0.05, 0.035, 0.1, 0.95), col))
	layer.add_child(_label(str(opt["name"]), 26, Color("f3e6c4"), Rect2(rect.position + Vector2(16, 14), Vector2(rect.size.x - 32.0, 70)), HORIZONTAL_ALIGNMENT_CENTER, true))
	layer.add_child(_label(str(opt["desc"]), 19, Color("e4e0ef"), Rect2(rect.position + Vector2(16, 96), Vector2(rect.size.x - 32.0, rect.size.y - 170.0)), HORIZONTAL_ALIGNMENT_CENTER, true))
	var b := _button("ВЫБРАТЬ", col, Rect2(rect.position + Vector2(24, rect.size.y - 66.0), Vector2(rect.size.x - 48.0, 48)), 20)
	layer.add_child(b)
	return b

## Выбор одного из вариантов. Возвращает номер выбранного.
func pick_one(title: String, sub: String, options: Array, can_reroll: bool) -> int:
	var res: Dictionary = await pick_one_ex(title, sub, options, can_reroll)
	return int(res.get("index", 0))

## То же, но может вернуть {"reroll": true} — игрок попросил перебросить расклад.
func pick_one_ex(title: String, sub: String, options: Array, can_reroll: bool) -> Dictionary:
	var layer: Control = _open_pick_layer(title, sub)
	var n: int = options.size()
	var w := 360.0
	var gap := 40.0
	var x0: float = (_game.VW - (float(n) * w + float(n - 1) * gap)) * 0.5
	for i in n:
		var b: Button = _option_card(layer, options[i], Rect2(x0 + float(i) * (w + gap), 260.0, w, 440.0))
		var idx: int = i
		b.pressed.connect(func() -> void: picked.emit({"index": idx, "reroll": false}))
	if can_reroll:
		var rr := _button("ПЕРЕБРОСИТЬ РАСКЛАД (1 раз)", Color("b57cff"), Rect2((_game.VW - 520.0) * 0.5, 740.0, 520.0, 56), 22)
		rr.pressed.connect(func() -> void: picked.emit({"index": 0, "reroll": true}))
		layer.add_child(rr)
	var res: Dictionary = await picked
	_close_pick_layer()
	return res

## «Колесо»: короткая прокрутка названий, затем показ результата. Возвращает {"reroll": bool}.
func show_wheel_result(title: String, options: Array, can_reroll: bool) -> Dictionary:
	var layer: Control = _open_pick_layer(title, "Колесо крутится…")
	var spin := _label("", 34, GOLD, Rect2(0, 330, _game.VW, 50), HORIZONTAL_ALIGNMENT_CENTER)
	layer.add_child(spin)
	var all_names: Array = []
	for b in Content.BOONS:
		all_names.append(str(b["name"]))
	var steps := 14
	for s in steps:
		spin.text = str(all_names[randi() % all_names.size()])
		await _game.get_tree().create_timer(0.05 + 0.012 * float(s)).timeout
	spin.queue_free()
	var n: int = options.size()
	var w := 360.0
	var gap := 40.0
	var x0: float = (_game.VW - (float(n) * w + float(n - 1) * gap)) * 0.5
	for i in n:
		var opt: Dictionary = options[i]
		var rarity: String = str(opt.get("rarity", "common"))
		var col: Color = _game.RARITY_COLORS.get(rarity, Color("b45adf"))
		var rect := Rect2(x0 + float(i) * (w + gap), 260.0, w, 360.0)
		layer.add_child(_panel(rect, Color(0.05, 0.035, 0.1, 0.95), col))
		layer.add_child(_label(str(opt["name"]), 26, Color("f3e6c4"), Rect2(rect.position + Vector2(16, 14), Vector2(w - 32.0, 70)), HORIZONTAL_ALIGNMENT_CENTER, true))
		layer.add_child(_label(str(opt["desc"]), 19, Color("e4e0ef"), Rect2(rect.position + Vector2(16, 100), Vector2(w - 32.0, 240)), HORIZONTAL_ALIGNMENT_CENTER, true))
	var ok := _button("ПРИНЯТЬ", GREEN, Rect2((_game.VW - 360.0) * 0.5 - (280.0 if can_reroll else 0.0), 680.0, 360.0, 60), 24)
	ok.pressed.connect(func() -> void: picked.emit({"reroll": false}))
	layer.add_child(ok)
	if can_reroll:
		var rr := _button("ПЕРЕКРУТИТЬ (1 раз)", Color("b57cff"), Rect2((_game.VW - 360.0) * 0.5 + 280.0, 680.0, 360.0, 60), 22)
		rr.pressed.connect(func() -> void: picked.emit({"reroll": true}))
		layer.add_child(rr)
	var res: Dictionary = await picked
	_close_pick_layer()
	return res
