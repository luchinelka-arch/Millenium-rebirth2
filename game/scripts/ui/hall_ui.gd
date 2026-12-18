extends "res://scripts/core/game_module_base.gd"

## Экран «Зал предков»: панорама дерева по ветвям (как «Древо наследий»), обеты,
## «Свершения» (бывшие испытания) и «Испытания» (бесплатные забеги).
## Окна старта забега (pick_one, pick_one_ex, show_wheel_result) сохранены, перекрашены в ornate.
## Расчёты и сохранение — в systems/meta_hall_service.gd.

const Content = preload("res://scripts/data/meta_content_data.gd")

const GOLD := Color("f0cf8e")
const GREEN := Color("9df2c0")
const RED := Color("f08a95")
const INK := Color("f3e6c4")
const TEXT := Color("e4e0ef")
const MUTED := Color("a99cc4")
const VIOLET := Color("b57cff")
const AMBER := Color("f2c53d")
const NODE_SIZE := 84.0
const KEY_SIZE := 108.0
const GRID := 230.0
const VP_POS := Vector2(60.0, 241.0)
const VP_SIZE := Vector2(1230.0, 809.0)
const MIN_ZOOM := 0.5
const MAX_ZOOM := 1.6
const DETAIL_POS := Vector2(1330.0, 241.0)
const DETAIL_SZ := Vector2(530.0, 809.0)
const TAB_Y := 118.0
const TAB_H := 52.0
const SCROLL_STEP := 60.0
const KEY_KINDS := ["heritage", "archetype", "heat_cap", "wheel_pick"]

signal picked(result: Dictionary)

var _overlay: Control = null
var _canvas: Control = null
var _body: Control = null
var _tabs_box: Control = null
var _head_echo: Label = null
var _head_sub: Label = null
var _tab: int = 0            # 0..4 — ветви, 5 — свершения (обеты — в окне перед стартом забега)
var _trials_mode: bool = false  # V90: испытания открываются отдельным экраном из главного меню
var _selected: String = ""
var _trial_sel: String = ""
var _message: String = ""
var _message_ok: bool = false
var _pick_layer: Control = null
var _world: Control = null
var _zoom: float = 1.0
var _pan: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _view_reset: bool = true
var _last_click_id: String = ""
var _last_click_ms: int = 0
var _art_cache: Dictionary = {}

func _hall() -> Variant:
	return _game._architecture_modules["hall"]

func _hs() -> Variant:
	return _game._architecture_modules["heritage"]

func _o() -> Variant:
	return _game._architecture_modules["ornate"]

func is_open() -> bool:
	return _overlay != null and is_instance_valid(_overlay)

# ------------------------------------------------------------------ вход и выход

func show_hall() -> void:
	_open(false)

## V90: «Испытания» — отдельный экран (кнопка под «Новой игрой» в главном меню).
func show_trials() -> void:
	_open(true)

func _open(trials_mode: bool) -> void:
	if is_open():
		return
	if _game.settings_panel != null and is_instance_valid(_game.settings_panel):
		return
	_trials_mode = trials_mode
	_tab = 0
	_selected = ""
	_trial_sel = ""
	_message = ""
	_view_reset = true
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
	canvas.name = "HallDesignCanvas"
	canvas.size = Vector2(1920.0, 1080.0)
	var k: float = minf(vp.x / 1920.0, vp.y / 1080.0)
	canvas.scale = Vector2.ONE * k
	canvas.position = Vector2((vp.x - 1920.0 * k) * 0.5, (vp.y - 1080.0 * k) * 0.5)
	ov.add_child(canvas)
	_canvas = canvas
	_build_frame()
	_hall().evaluate_challenges()
	if not _hall().has_method("pop_unlocks"):
		_show_notices()
	_rebuild()
	var uu: Variant = _game._architecture_modules.get("unlock_ui")
	if uu != null and uu.has_method("show_pending"):
		uu.show_pending()

func _on_gone(ov: Control) -> void:
	if _overlay == ov:
		_overlay = null
		_canvas = null
		_body = null
		_world = null

func close() -> void:
	if not is_open():
		return
	var ov: Control = _overlay
	_overlay = null
	_game.settings_panel = null
	ov.queue_free()

# ------------------------------------------------------------------ помощники отрисовки

func _label(text: String, size: int, color: Color, rect: Rect2, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	return _o().make_text(text, size, color, rect, align, wrap)

func _title(text: String, size: int, color: Color, rect: Rect2, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return _o().make_title(text, size, color, rect, align)

func _button(text: String, color: Color, rect: Rect2, size: int = 20) -> Button:
	return _o().make_button(text, rect, color, size)

func _panel(rect: Rect2, border: Color, fill: Color = Color(0.04, 0.03, 0.09, 0.92)) -> Panel:
	var p: Panel = _o().make_panel(rect, border, fill)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _branch_color(i: int) -> Color:
	return Color(str(Content.BRANCHES[clampi(i, 0, Content.BRANCHES.size() - 1)]["color"]))

func _tab_color(i: int) -> Color:
	if i < Content.BRANCHES.size():
		return _branch_color(i)
	return GOLD

func _build_frame() -> void:
	var fresco := TextureRect.new()
	fresco.texture = preload("res://assets/ember/hall.webp")
	fresco.size = Vector2(1920,1080)
	fresco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fresco.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fresco.modulate = Color(0.66,0.61,0.77,0.86)
	fresco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(fresco)
	# V90: живой фон — светлячки, руны, туман и лучи (самым нижним слоем, под всем интерфейсом).
	var amb_hall = _game._architecture_modules.get("ambient_fx")
	if amb_hall != null:
		amb_hall.decorate_screen(_canvas, "trials" if _trials_mode else "hall", -1)
	_build_header_art()
	_canvas.add_child(_title("ИСПЫТАНИЯ" if _trials_mode else "ЗАЛ ПРЕДКОВ", 52, INK, Rect2(560, 14, 800, 64)))
	_head_sub = _label("", 22, Color("d9c8f0"), Rect2(0, 76, 1920, 30), HORIZONTAL_ALIGNMENT_CENTER)
	_canvas.add_child(_head_sub)
	_head_echo = _label("", 30, GOLD, Rect2(60, 26, 480, 44))
	_canvas.add_child(_head_echo)
	var back := _button("НАЗАД", MUTED, Rect2(1700, 24, 160, 48), 22)
	back.pressed.connect(close)
	_canvas.add_child(back)
	_tabs_box = Control.new()
	_tabs_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_tabs_box)

## V91: спокойная «обложка» шапки — тёмная полоса, тонкая золотая кромка с ромбом
## и мягкое свечение за заголовком (вместо прежних лучей сверху).
func _build_header_art() -> void:
	var band := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.015, 0.01, 0.035, 0.96), Color(0.03, 0.02, 0.06, 0.85), Color(0.03, 0.02, 0.06, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	band.texture = gt
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.position = Vector2(0, 0)
	band.size = Vector2(1920, TAB_Y + TAB_H + 26.0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(band)
	var halo := TextureRect.new()
	var ht := GradientTexture2D.new()
	var hg := Gradient.new()
	hg.colors = PackedColorArray([Color(GOLD.r, GOLD.g, GOLD.b, 0.20), Color(GOLD.r, GOLD.g, GOLD.b, 0.0)])
	ht.gradient = hg
	ht.fill = GradientTexture2D.FILL_RADIAL
	ht.fill_from = Vector2(0.5, 0.5)
	ht.fill_to = Vector2(1.0, 0.5)
	ht.width = 128
	ht.height = 64
	halo.texture = ht
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	halo.position = Vector2(560, -20)
	halo.size = Vector2(800, 150)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(halo)
	var tw: Tween = halo.create_tween().set_loops()
	tw.tween_property(halo, "modulate:a", 0.65, 3.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(halo, "modulate:a", 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	# Золотая кромка под вкладками: линия, затухающая к краям, и ромб по центру.
	var ly: float = TAB_Y + TAB_H + 12.0
	for k in 2:
		var line := TextureRect.new()
		var lt := GradientTexture2D.new()
		var lg := Gradient.new()
		lg.colors = PackedColorArray([Color(GOLD.r, GOLD.g, GOLD.b, 0.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.65)]) if k == 0 else PackedColorArray([Color(GOLD.r, GOLD.g, GOLD.b, 0.65), Color(GOLD.r, GOLD.g, GOLD.b, 0.0)])
		lt.gradient = lg
		lt.width = 64
		lt.height = 1
		line.texture = lt
		line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		line.stretch_mode = TextureRect.STRETCH_SCALE
		line.position = Vector2(60.0 if k == 0 else 972.0, ly)
		line.size = Vector2(888.0, 1.5)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(line)
	var gem := ColorRect.new()
	gem.color = GOLD
	gem.size = Vector2(10, 10)
	gem.pivot_offset = Vector2(5, 5)
	gem.rotation = PI * 0.25
	gem.position = Vector2(960.0 - 5.0, ly - 4.0)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(gem)

func _rebuild() -> void:
	if not is_open():
		return
	_head_echo.text = "Эхо предков: %d" % int(_hs().echo())
	for c in _tabs_box.get_children():
		c.queue_free()
	if _body != null and is_instance_valid(_body):
		_body.queue_free()
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_body)
	if _trials_mode:
		var won: int = 0
		for t0 in Content.TRIALS:
			if _hall().has_method("trial_done") and _hall().trial_done(str(t0["id"])):
				won += 1
		_head_sub.text = "Бесплатные забеги с особыми правилами   ·   Пройдено: %d из %d" % [won, Content.TRIALS.size()]
		_build_trials()
		return
	_head_sub.text = "Изучено узлов: %d из %d   ·   Множитель Эха ×%.2f" % [
		_hall().owned_count(), Content.NODES.size(), _hall().echo_mult_for(_hall().heat())]
	var names: Array = []
	for b in Content.BRANCHES:
		names.append(str(b["name"]))
	names.append("Короны рас")
	names.append("Свершения")
	var deep: bool = _tab >= 5 and _tab < Content.BRANCHES.size()
	var tabs: Array = range(5,Content.BRANCHES.size()) if deep else [0,1,2,3,4,Content.BRANCHES.size(),Content.BRANCHES.size()+1]
	var change := _button("‹ ОСНОВНЫЕ" if deep else "СЕМЬ ПУТЕЙ ›", GOLD, Rect2(1420,24,252,48),19)
	change.pressed.connect(_on_tab.bind(0 if deep else 5))
	_tabs_box.add_child(change)
	var w: float = 1800.0 / float(tabs.size())
	for j in tabs.size():
		var i := int(tabs[j])
		var col: Color = _tab_color(i)
		var btn := _button(str(names[i]).to_upper(), col if i == _tab else col.darkened(0.5), Rect2(60.0 + w * float(j), TAB_Y, w - 8.0, TAB_H), 17 if deep else 18)
		btn.pressed.connect(_on_tab.bind(i))
		_tabs_box.add_child(btn)
	if _tab < Content.BRANCHES.size():
		_build_tree()
	elif _tab == Content.BRANCHES.size():
		_build_crowns()
	else:
		_build_feats()

func _on_tab(i: int) -> void:
	_tab = i
	_selected = ""
	_trial_sel = ""
	_message = ""
	_view_reset = true
	_rebuild()

# ------------------------------------------------------------------ дерево ветвей (панорама)

func _nodes_of(branch: int) -> Array:
	var out: Array = []
	for n in Content.NODES:
		if int(n["br"]) == branch:
			out.append(n)
	return out

## Центр узла в координатах мира: позиция сетки gx*230, gy*230 с отступом под квадрат 84.
func _node_center(n: Dictionary) -> Vector2:
	return Vector2(float(n["gx"]) * GRID, float(n["gy"]) * GRID) + Vector2(NODE_SIZE, NODE_SIZE) * 0.5

func _node_radius(n: Dictionary) -> float:
	return (KEY_SIZE if KEY_KINDS.has(str(n.get("kind", ""))) else NODE_SIZE) * 0.5 + 4.0

func _links_of(n: Dictionary) -> Array:
	var out: Array = []
	out.append_array(n["req"])
	out.append_array(n["req_any"])
	return out

## Плавная кривая из 16 точек (кубический Безье, S-образная связь).
func _bezier(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	# V91: плавная ветвь с лёгким изгибом — не проходит через соседние узлы, как прежняя S-кривая.
	var dv: Vector2 = b - a
	var nrm := Vector2(-dv.y, dv.x).normalized() * dv.length() * 0.08
	var c1: Vector2 = a + dv * 0.33 + nrm
	var c2: Vector2 = a + dv * 0.66 + nrm
	for i in 16:
		var t: float = float(i) / 15.0
		var u: float = 1.0 - t
		pts.append(a * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + b * (t * t * t))
	return pts

## Сброс вида: масштаб и сдвиг так, чтобы вся ветка помещалась в окно.
func _reset_view(nodes: Array) -> void:
	_view_reset = false
	if nodes.is_empty():
		_zoom = 1.0
		_pan = VP_SIZE * 0.5
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for n in nodes:
		var c: Vector2 = _node_center(n)
		lo = Vector2(minf(lo.x, c.x), minf(lo.y, c.y))
		hi = Vector2(maxf(hi.x, c.x), maxf(hi.y, c.y))
	var span: Vector2 = (hi - lo) + Vector2(KEY_SIZE + 240.0, KEY_SIZE + 140.0)
	_zoom = clampf(minf(VP_SIZE.x / span.x, VP_SIZE.y / span.y), MIN_ZOOM, MAX_ZOOM)
	_pan = VP_SIZE * 0.5 - (lo + hi) * 0.5 * _zoom

func _zoom_at(p: Vector2, f: float) -> void:
	var nz: float = clampf(_zoom * f, MIN_ZOOM, MAX_ZOOM)
	var ratio: float = nz / _zoom
	_pan = p - (p - _pan) * ratio
	_zoom = nz
	_apply_view()

func _apply_view() -> void:
	if _world == null or not is_instance_valid(_world):
		return
	_world.position = _pan
	_world.scale = Vector2.ONE * _zoom

func _tree_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				_zoom_at(mb.position, 1.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
	elif ev is InputEventMouseMotion and _dragging:
		var mm := ev as InputEventMouseMotion
		_pan += mm.relative
		_apply_view()

func _build_tree() -> void:
	var col: Color = _branch_color(_tab)
	var br: Dictionary = Content.BRANCHES[_tab]
	var hint := str(br["sub"])
	if br["key"] == "pact":
		var chosen: Dictionary = _hall().node_def(str(_hall().state().get("next_pact","")))
		hint = "Договор на следующие забеги: " + str(chosen.get("n","не выбран")) + "   ·   активен только один"
	if br["key"] == "hunt": hint += "   ·   Виды: %d" % int(_hall().field_notes())
	_body.add_child(_label(hint, 21, col.lightened(0.3), Rect2(72, 202, 1180, 35)))
	var nodes: Array = _nodes_of(_tab)
	if _view_reset:
		_reset_view(nodes)
	var clip := Control.new()
	clip.name = "HallTreeViewport"
	clip.position = VP_POS
	clip.size = VP_SIZE
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_STOP
	clip.gui_input.connect(_tree_input)
	_body.add_child(_panel(Rect2(VP_POS, VP_SIZE), col, Color(0.02, 0.015, 0.05, 0.64)))
	_body.add_child(clip)
	_world = Control.new()
	_world.name = "HallTreeWorld"
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_world)
	_apply_view()
	var by_id: Dictionary = {}
	for n in nodes:
		by_id[str(n["id"])] = n
	_build_links(nodes, by_id, col)
	for n3 in nodes:
		_world.add_child(_make_node(n3, col))
	_build_detail()

## Линии связей рисуются одним Control через draw_polyline; активные (оба конца изучены) ярче и толще.
func _build_links(nodes: Array, by_id: Dictionary, col: Color) -> void:
	var holder := Control.new()
	holder.name = "HallLinks"
	holder.position = Vector2.ZERO
	holder.size = Vector2(4000.0, 4000.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var links: Array = []
	for n2 in nodes:
		for r in _links_of(n2):
			var rid: String = str(r)
			if not by_id.has(rid):
				continue
			var on: bool = _hall().owned(rid) and _hall().owned(str(n2["id"]))
			# V91: линия начинается и кончается у края медальона, а не в центре иконки.
			var ca: Vector2 = _node_center(by_id[rid])
			var cb: Vector2 = _node_center(n2)
			var d: Vector2 = (cb - ca).normalized()
			var ra: float = _node_radius(by_id[rid]) + 8.0
			var rb: float = _node_radius(n2) + 8.0
			if ca.distance_to(cb) > ra + rb + 6.0:
				links.append({"a": ca + d * ra, "b": cb - d * rb, "on": on})
	holder.draw.connect(func() -> void:
		for L in links:
			var on_link: bool = bool(L["on"])
			var pts: PackedVector2Array = _bezier(L["a"], L["b"])
			holder.draw_polyline(pts, Color(0, 0, 0, 0.55), 9.0 if on_link else 6.0, true)
			if on_link:
				holder.draw_polyline(pts, Color(col.r, col.g, col.b, 0.28), 14.0, true)
			holder.draw_polyline(pts, col.lightened(0.15) if on_link else Color(0.42, 0.38, 0.55, 0.65), 4.0 if on_link else 2.5, true)
			holder.draw_circle(L["a"], 4.0 if on_link else 3.0, GOLD if on_link else Color(0.42, 0.38, 0.55, 0.8))
			holder.draw_circle(L["b"], 4.0 if on_link else 3.0, GOLD if on_link else Color(0.42, 0.38, 0.55, 0.8)))
	_world.add_child(holder)

## Эмблема ветви (assets/ui/hall/<emblem>.png); если файла нет, значок не рисуется.
func _emblem(branch: int) -> Texture2D:
	if branch < 0 or branch >= Content.BRANCHES.size():
		return null
	var path: String = "res://assets/ui/hall/%s.png" % str(Content.BRANCHES[branch].get("emblem", ""))
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

## Иконка узла: рисованный медальон assets/ui/hall_nodes/<id>.png (V90);
## если файла нет — запасной процедурный медальон в цвете ветви.
func _node_icon(n: Dictionary, col: Color) -> Texture2D:
	if n.get("kind") == "seven": return _emblem(int(n["br"]))
	if n.get("kind") == "watch": return load("res://assets/ember/%s.png" % ["steal","buckler","buff"][int(n["gx"])]) as Texture2D
	var nid: String = str(n["id"])
	if not _art_cache.has(nid):
		var pic: Texture2D = _picture("res://assets/ui/hall_nodes/%s.png" % nid)
		if pic == null:
			pic = _game.make_game_icon_art(str(n["n"]), "talent", col, nid)
		_art_cache[nid] = pic
	return _art_cache[nid] as Texture2D

## Картинка по пути или null, если файла нет.
func _picture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

## Иконка свершения: assets/ui/feats/<id>.png, иначе процедурный медальон.
func _feat_icon(c: Dictionary, done: bool) -> Texture2D:
	var pic: Texture2D = _picture("res://assets/ui/feats/%s.png" % str(c["id"]))
	if pic != null:
		return pic
	return _game.make_game_icon_art(str(c["name"]), "talent", GOLD if done else Color(0.5, 0.45, 0.6), str(c["id"]))

func _frame_style(border: Color, width: int, fill: Color, shadow: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(10)
	if shadow:
		sb.shadow_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.5)
		sb.shadow_size = 14
	return sb

func _make_node(n: Dictionary, col: Color) -> Control:
	var st: String = str(_hall().node_state(n))
	var nid: String = str(n["id"])
	var key: bool = KEY_KINDS.has(str(n.get("kind", "")))
	var sz: float = KEY_SIZE if key else NODE_SIZE
	var box := Control.new()
	box.name = "HallNode_" + nid
	box.position = _node_center(n) - Vector2(sz, sz) * 0.5  # центр одинаков для узлов любого размера
	box.size = Vector2(sz, sz)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border: Color = col
	var width: int = 2
	var shadow: bool = false
	var dim: float = 1.0
	match st:
		"owned":
			border = GOLD
			width = 3
			shadow = true
		"available":
			border = col.lightened(0.15)
		"gated":
			border = Color(0.45, 0.4, 0.6)
			dim = 0.6
		_:
			border = Color(0.3, 0.28, 0.4)
			dim = 0.45
	if nid == _selected:
		border = Color.WHITE
		width = 3
	# V91: узел — круглый медальон (у рисованной иконки своя рамка), вокруг — кольцо состояния.
	var ring := Panel.new()
	ring.position = Vector2(-4.0, -4.0)
	ring.size = Vector2(sz + 8.0, sz + 8.0)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0.03, 0.02, 0.07, 0.95)
	rs.border_color = border
	rs.set_border_width_all(width)
	rs.set_corner_radius_all(int((sz + 8.0) * 0.5))
	if shadow:
		rs.shadow_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.45)
		rs.shadow_size = 12
	ring.add_theme_stylebox_override("panel", rs)
	box.add_child(ring)
	var icon := TextureRect.new()
	icon.texture = _node_icon(n, col)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(0.0, 0.0)
	icon.size = Vector2(sz, sz)
	icon.modulate = Color(dim, dim, dim, 1.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	if st == "owned":
		box.add_child(_title("✓", 26, GREEN, Rect2(sz - 22.0, sz - 26.0, 30.0, 30.0)))
	if st == "gated":
		box.add_child(_lock_icon(sz))
	var name_lbl := _label(str(n["n"]), 17, INK if st != "locked" else MUTED, Rect2(sz * 0.5 - 104.0, sz + 6.0, 208.0, 24.0), HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(name_lbl)
	var sub_txt: String = ""
	var sub_col: Color = GOLD
	match st:
		"owned":
			sub_txt = "изучено"
			sub_col = GREEN
		"gated":
			var ch: Dictionary = _hall().challenge_def(str(n["gate"]))
			sub_txt = "Испытание: «%s»" % str(ch.get("name", "?"))
			sub_col = Color("b9a6e6")
		_:
			sub_txt = "%d Эха" % int(n["cost"])
	box.add_child(_label(sub_txt, 15, sub_col, Rect2(sz * 0.5 - 104.0, sz + 30.0, 208.0, 22.0), HORIZONTAL_ALIGNMENT_CENTER))
	var hit := Button.new()
	hit.flat = true
	hit.text = ""
	hit.size = Vector2(sz, sz)
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	hit.pressed.connect(_on_node_pressed.bind(nid))
	box.add_child(hit)
	return box

## Замок для узлов за испытанием: дужка и корпус из двух контролов.
func _lock_icon(sz: float) -> Control:
	var holder := Control.new()
	holder.position = Vector2(sz * 0.5 - 12.0, sz * 0.5 - 8.0)
	holder.size = Vector2(24.0, 22.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shackle := Panel.new()
	shackle.position = Vector2(5.0, 0.0)
	shackle.size = Vector2(14.0, 12.0)
	shackle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ss := StyleBoxFlat.new()
	ss.draw_center = false
	ss.border_color = Color(0.85, 0.8, 0.95)
	ss.set_border_width_all(3)
	ss.set_corner_radius_all(6)
	shackle.add_theme_stylebox_override("panel", ss)
	holder.add_child(shackle)
	var body := ColorRect.new()
	body.position = Vector2(0.0, 10.0)
	body.size = Vector2(24.0, 12.0)
	body.color = Color(0.85, 0.8, 0.95)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(body)
	return holder

func _on_node_pressed(nid: String) -> void:
	var now: int = Time.get_ticks_msec()
	var dbl: bool = nid == _last_click_id and now - _last_click_ms < 450
	_last_click_id = nid
	_last_click_ms = now
	_selected = nid
	_message = ""
	if dbl:
		_buy(nid)
	else:
		_rebuild()

func _buy(nid: String) -> void:
	var err: String = str(_hall().buy_node(nid))
	_message = err if err != "" else "Узел изучен."
	_message_ok = err == ""
	_rebuild()

func _build_detail() -> void:
	var col: Color = _branch_color(_tab)
	_body.add_child(_panel(Rect2(DETAIL_POS, DETAIL_SZ), col))
	if _selected == "" or _hall().node_def(_selected).is_empty():
		var branch_nodes: Array = _nodes_of(_tab)
		var opened := 0
		for entry in branch_nodes:
			if _hall().owned(str(entry["id"])): opened += 1
		_body.add_child(_title(str(Content.BRANCHES[_tab]["name"]),32,col.lightened(0.22),Rect2(DETAIL_POS + Vector2(16,50),Vector2(498,56))))
		_body.add_child(_label("Изучено: %d из %d" % [opened,branch_nodes.size()],24,GOLD,Rect2(DETAIL_POS + Vector2(20,130),Vector2(490,46)),HORIZONTAL_ALIGNMENT_CENTER))
		for i in branch_nodes.size():
			var unit := 420.0 / float(branch_nodes.size())
			var stone := ColorRect.new()
			stone.position = DETAIL_POS + Vector2(55 + i*unit,199)
			stone.size = Vector2(maxf(1.0,unit-3.0),7)
			stone.color = col if i < opened else Color("423854")
			_body.add_child(stone)
		_body.add_child(_label("Выберите знак на древе, чтобы увидеть его дар и цену.\n\nЗолотой обод — можно изучить.\nГалочка — дар уже получен.\nЗамок — нужно свершение.\n\nПеретаскивайте древо мышью. Колесо меняет масштаб.",22,Color("d8cfe8"),Rect2(DETAIL_POS+Vector2(46,255),Vector2(438,485)),HORIZONTAL_ALIGNMENT_LEFT,true))
		return
	var n: Dictionary = _hall().node_def(_selected)
	var st: String = str(_hall().node_state(n))
	var big: Texture2D = _node_icon(n, col)
	if big == null:
		big = _emblem(int(n["br"]))
	if big != null:
		var pic := TextureRect.new()
		pic.texture = big
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = DETAIL_POS + Vector2(DETAIL_SZ.x - 132.0, 16.0)
		pic.size = Vector2(112, 112)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(pic)
	_body.add_child(_label(str(n["n"]), 32, INK, Rect2(DETAIL_POS + Vector2(24, 20), Vector2(DETAIL_SZ.x - 172.0, 100)), HORIZONTAL_ALIGNMENT_LEFT, true))
	_body.add_child(_label(str(n["d"]), 21, TEXT, Rect2(DETAIL_POS + Vector2(24, 140), Vector2(DETAIL_SZ.x - 48.0, 240)), HORIZONTAL_ALIGNMENT_LEFT, true))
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
	if st == "owned" and str(n["id"]).begins_with("pact_"):
		var active := str(_hall().state().get("next_pact","")) == str(n["id"])
		var toggle := _button("СНЯТЬ ДОГОВОР" if active else "ЗАКЛЮЧИТЬ", GOLD, Rect2(DETAIL_POS+Vector2(24,DETAIL_SZ.y-80),Vector2(DETAIL_SZ.x-48,56)),21)
		toggle.pressed.connect(func() -> void:
			var hs: Dictionary = _hall().state()
			hs["next_pact"] = "" if active else str(n["id"])
			_game.save_meta()
			_message = "Договор снят." if active else "Выбран для следующих забегов."
			_message_ok = true
			_rebuild())
		_body.add_child(toggle)
	if st == "available":
		var buy := _button("ИЗУЧИТЬ — %d" % int(n["cost"]), GREEN, Rect2(DETAIL_POS + Vector2(24, DETAIL_SZ.y - 80.0), Vector2(DETAIL_SZ.x - 48.0, 56)), 24)
		var nid: String = str(n["id"])
		buy.pressed.connect(_buy.bind(nid))
		_body.add_child(buy)

# Обеты (V90): вкладка убрана из Зала — обеты выбираются в окне «Обеты предков» перед стартом забега.

# ------------------------------------------------------------------ свершения (бывшие «испытания») и Архив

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

## Колонка с колесом: holder сдвигается по Y внутри clip_contents, пределы — по высоте содержимого.
## V91: колесо вниз — список едет вверх (как везде), плавная прокрутка, запас снизу и полоса-ползунок справа.
func _scroll_column(rect: Rect2, content_h: float) -> Control:
	var clip := Control.new()
	clip.position = rect.position
	clip.size = rect.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_body.add_child(clip)
	var holder := Control.new()
	holder.position = Vector2(0.0, 6.0)
	var full_h: float = content_h + 40.0
	holder.size = Vector2(rect.size.x - 14.0, full_h)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(holder)
	var max_off: float = maxf(0.0, full_h - rect.size.y)
	var bar_bg := ColorRect.new()
	var bar := ColorRect.new()
	if max_off > 0.0:
		bar_bg.color = Color(0.20, 0.16, 0.28, 0.55)
		bar_bg.position = Vector2(rect.position.x + rect.size.x - 6.0, rect.position.y)
		bar_bg.size = Vector2(4.0, rect.size.y)
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(bar_bg)
		bar.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.75)
		bar.size = Vector2(4.0, maxf(40.0, rect.size.y * rect.size.y / full_h))
		bar.position = bar_bg.position
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(bar)
	var state := {"target": 6.0, "tw": null}
	var apply := func(target: float) -> void:
		state["target"] = clampf(target, -max_off, 6.0)
		if state["tw"] != null and (state["tw"] as Tween).is_valid():
			(state["tw"] as Tween).kill()
		var tw: Tween = holder.create_tween()
		tw.tween_property(holder, "position:y", float(state["target"]), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		state["tw"] = tw
		if max_off > 0.0:
			var k: float = clampf((6.0 - float(state["target"])) / (max_off + 6.0), 0.0, 1.0)
			bar.position.y = bar_bg.position.y + (rect.size.y - bar.size.y) * k
	clip.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				apply.call(float(state["target"]) - SCROLL_STEP * maxf(1.0, mb.factor))
				clip.accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				apply.call(float(state["target"]) + SCROLL_STEP * maxf(1.0, mb.factor))
				clip.accept_event()
		elif ev is InputEventPanGesture:
			apply.call(float(state["target"]) - (ev as InputEventPanGesture).delta.y * 24.0)
			clip.accept_event()
		elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			apply.call(float(state["target"]) + (ev as InputEventMouseMotion).relative.y))
	return holder

## V90: высота многострочного текста в блоке ширины w (для раскладки без наложений).
func _text_h(text: String, size: int, w: float) -> float:
	var f: Font = ThemeDB.fallback_font
	if _canvas != null:
		f = _canvas.get_theme_default_font()
	if f == null or text == "":
		return float(size) * 1.3
	return ceilf(f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w - 14.0, size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y * 1.08) + 6.0

# ------------------------------------------------------------------ короны рас (V91)
var _crown_query: String = ""
var _crown_sel: String = ""
var _crown_msg: String = ""
var _crown_msg_ok: bool = true

func _heritage_svc() -> Variant:
	return _game._architecture_modules.get("heritage")

## V92: кадр портрета расы «по голове»: ширина целиком, высота по пропорции окна,
## начало чуть ниже верхнего края (портреты 504×918 — лицо в верхней трети).
func _portrait_head(tex: Texture2D, box: Vector2) -> Texture2D:
	if tex == null:
		return null
	var key: String = "head:%d:%d:%d" % [tex.get_rid().get_id(), int(box.x), int(box.y)]
	if _art_cache.has(key):
		return _art_cache[key] as Texture2D
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	var out: Texture2D = tex
	if tw > 0.0 and th > 0.0:
		var ch: float = tw * box.y / box.x
		var rw: float = tw
		if ch > th:
			ch = th
			rw = th * box.x / box.y
		var y0: float = clampf(th * 0.06, 0.0, th - ch)
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((tw - rw) * 0.5, y0, rw, ch)
		out = at
	_art_cache[key] = out
	return out

func _race_portrait(rname: String) -> Texture2D:
	var key: String = "race:" + rname
	if not _art_cache.has(key):
		var path: String = str(_game.RaceIconLibrary.get_race_portrait_path(rname))
		_art_cache[key] = load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null
	return _art_cache[key] as Texture2D

func _rarity_color(r: String) -> Color:
	match r:
		"rare": return Color("7fb6ff")
		"epic": return Color("c58cff")
		"legendary": return Color("ffb84a")
	return Color("cfc3e6")

func _rarity_name(r: String) -> String:
	match r:
		"rare": return "редкая"
		"epic": return "эпическая"
		"legendary": return "легендарная"
	return "обычная"

func _crown_races() -> Array:
	var out: Array = []
	var q: String = _crown_query.strip_edges().to_lower()
	for rname in _game.RACES.keys():
		var rn: String = str(rname)
		if q != "":
			var her: String = str(_game._race_heritage(rn)).to_lower()
			if rn.to_lower().find(q) < 0 and her.find(q) < 0:
				continue
		out.append(rn)
	var order := {"legendary": 0, "epic": 1, "rare": 2, "common": 3}
	out.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = int(order.get(str(_game.RACES[a].get("rarity", "common")), 3))
		var rb: int = int(order.get(str(_game.RACES[b].get("rarity", "common")), 3))
		return a < b if ra == rb else ra < rb)
	return out

func _build_crowns() -> void:
	var hs: Variant = _heritage_svc()
	if hs == null:
		_body.add_child(_label("Короны недоступны.", 22, MUTED, Rect2(60, 200, 900, 40)))
		return
	var all: Array = _game.RACES.keys()
	var got_n: int = 0
	for r0 in all:
		if hs.has_crown(str(r0)):
			got_n += 1
	_body.add_child(_title("КОРОНЫ РАС", 30, GOLD, Rect2(60, 186, 520, 40), HORIZONTAL_ALIGNMENT_LEFT))
	_body.add_child(_label("Получено %d из %d" % [got_n, all.size()], 22, GREEN, Rect2(1000, 190, 290, 32), HORIZONTAL_ALIGNMENT_RIGHT))
	# Поиск по названию расы или наследия.
	var search := LineEdit.new()
	search.placeholder_text = "Поиск расы или наследия…"
	search.text = _crown_query
	search.position = Vector2(560, 186)
	search.size = Vector2(420, 42)
	search.add_theme_font_size_override("font_size", 20)
	search.add_theme_color_override("font_color", INK)
	search.add_theme_color_override("font_placeholder_color", MUTED)
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(0.03, 0.02, 0.07, 0.95)
	ss.border_color = GOLD.darkened(0.3)
	ss.set_border_width_all(2)
	ss.set_corner_radius_all(21)
	ss.content_margin_left = 18
	ss.content_margin_right = 18
	search.add_theme_stylebox_override("normal", ss)
	var sf := ss.duplicate() as StyleBoxFlat
	sf.border_color = GOLD
	search.add_theme_stylebox_override("focus", sf)
	search.clear_button_enabled = true
	_body.add_child(search)
	search.text_changed.connect(func(t: String) -> void:
		_crown_query = t
		_rebuild()
		_focus_search())
	var races: Array = _crown_races()
	if _crown_sel == "" or not _game.RACES.has(_crown_sel):
		_crown_sel = str(races[0]) if not races.is_empty() else ""
	# Сетка карточек рас (портрет + корона + состояние).
	var cw: float = 232.0
	var ch: float = 286.0
	var gap: float = 14.0
	var cols: int = 5
	var rows_n: int = int(ceil(float(races.size()) / float(cols)))
	var grid := _scroll_column(Rect2(60, 240, 1230, 806), float(rows_n) * (ch + gap))
	if races.is_empty():
		grid.add_child(_label("Ничего не найдено. Попробуй другое название.", 22, MUTED, Rect2(20, 20, 1100, 40)))
	for i in races.size():
		var rn: String = str(races[i])
		var rdef: Dictionary = _game.RACES[rn]
		var rar: String = str(rdef.get("rarity", "common"))
		var rc: Color = _rarity_color(rar)
		var x: float = float(i % cols) * (cw + gap)
		var y: float = float(i / cols) * (ch + gap)
		var has: bool = bool(hs.has_crown(rn))
		var open: bool = bool(hs.crown_unlocked(rn))
		var sel: bool = rn == _crown_sel
		grid.add_child(_panel(Rect2(x, y, cw, ch), Color.WHITE if sel else (GOLD if has else rc.darkened(0.25)), Color(0.035, 0.025, 0.075, 0.95)))
		var pic: Texture2D = _race_portrait(rn)
		if pic != null:
			var pr := TextureRect.new()
			pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pr.stretch_mode = TextureRect.STRETCH_SCALE
			pr.texture = _portrait_head(pic, Vector2(cw - 16.0, 190.0))
			pr.position = Vector2(x + 8.0, y + 8.0)
			pr.size = Vector2(cw - 16.0, 190.0)
			pr.clip_contents = true
			pr.modulate = Color.WHITE if (has or open) else Color(0.5, 0.48, 0.58, 1.0)
			pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid.add_child(pr)
		# Корона-значок поверх портрета.
		var crown_ic := TextureRect.new()
		crown_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crown_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crown_ic.texture = _picture("res://assets/ui/hall_crown.png")
		crown_ic.position = Vector2(x + cw - 60.0, y + 150.0)
		crown_ic.size = Vector2(52.0, 52.0)
		crown_ic.modulate = Color.WHITE if has else Color(0.45, 0.42, 0.52, 0.9)
		crown_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(crown_ic)
		grid.add_child(_title(rn, 22, INK, Rect2(x + 8.0, y + 202.0, cw - 16.0, 30.0)))
		grid.add_child(_label(_rarity_name(rar), 15, rc, Rect2(x + 8.0, y + 230.0, cw - 16.0, 22.0), HORIZONTAL_ALIGNMENT_CENTER))
		var st_txt: String = "Корона получена" if has else ("Можно получить" if open else "Узлов наследия: %d / %d" % [int(hs.owned_count(str(_game._race_heritage(rn)))), int(hs.CROWN_MIN_NODES)])
		grid.add_child(_label(st_txt, 15, GREEN if has else (GOLD if open else MUTED), Rect2(x + 8.0, y + 252.0, cw - 16.0, 24.0), HORIZONTAL_ALIGNMENT_CENTER))
		var hit := Button.new()
		hit.flat = true
		hit.position = Vector2(x, y)
		hit.size = Vector2(cw, ch)
		hit.mouse_filter = Control.MOUSE_FILTER_PASS
		for sn in ["normal", "hover", "pressed", "focus"]:
			hit.add_theme_stylebox_override(sn, StyleBoxEmpty.new())
		hit.pressed.connect(func() -> void:
			_crown_sel = rn
			_crown_msg = ""
			_rebuild())
		grid.add_child(hit)
	_build_crown_detail(hs)

func _focus_search() -> void:
	if _body == null:
		return
	for c in _body.get_children():
		if c is LineEdit:
			(c as LineEdit).grab_focus()
			(c as LineEdit).caret_column = (c as LineEdit).text.length()

func _build_crown_detail(hs: Variant) -> void:
	_body.add_child(_panel(Rect2(DETAIL_POS, DETAIL_SZ), GOLD))
	if _crown_sel == "":
		return
	var rn: String = _crown_sel
	var rdef: Dictionary = _game.RACES[rn]
	var rar: String = str(rdef.get("rarity", "common"))
	var ox: float = DETAIL_POS.x
	var oy: float = DETAIL_POS.y
	var pic: Texture2D = _race_portrait(rn)
	if pic != null:
		var pr := TextureRect.new()
		pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pr.stretch_mode = TextureRect.STRETCH_SCALE
		pr.texture = _portrait_head(pic, Vector2(DETAIL_SZ.x - 32.0, 300.0))
		pr.position = Vector2(ox + 16.0, oy + 16.0)
		pr.size = Vector2(DETAIL_SZ.x - 32.0, 300.0)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(pr)
		var fade := TextureRect.new()
		var gt := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.colors = PackedColorArray([Color(0.04, 0.03, 0.09, 0.0), Color(0.04, 0.03, 0.09, 1.0)])
		gt.gradient = gr
		gt.fill_from = Vector2(0, 0.45)
		gt.fill_to = Vector2(0, 1)
		fade.texture = gt
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.position = pr.position
		fade.size = pr.size
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(fade)
	var crown: Dictionary = hs.crown_def(rn)
	_body.add_child(_title(rn.to_upper(), 30, INK, Rect2(ox + 16.0, oy + 270.0, DETAIL_SZ.x - 32.0, 40.0)))
	_body.add_child(_label("%s раса · %s" % [_rarity_name(rar).capitalize(), str(_game._race_heritage(rn))], 17, _rarity_color(rar), Rect2(ox + 16.0, oy + 312.0, DETAIL_SZ.x - 32.0, 26.0), HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_label(str(rdef.get("desc", "")), 17, TEXT, Rect2(ox + 28.0, oy + 344.0, DETAIL_SZ.x - 56.0, 96.0), HORIZONTAL_ALIGNMENT_CENTER, true))
	_body.add_child(_title(str(crown.get("name", "Корона")).to_upper(), 24, GOLD, Rect2(ox + 16.0, oy + 450.0, DETAIL_SZ.x - 32.0, 34.0)))
	_body.add_child(_label(str(crown.get("desc", "")), 18, Color("e7dfef"), Rect2(ox + 28.0, oy + 490.0, DETAIL_SZ.x - 56.0, 150.0), HORIZONTAL_ALIGNMENT_CENTER, true))
	var cost: int = int(hs.crown_cost(rn))
	var can: bool = false
	var line: String
	var line_col: Color = MUTED
	var btn_text: String
	if hs.has_crown(rn):
		line = "Корона получена — её сила действует в каждом забеге за эту расу."
		line_col = GREEN
		btn_text = "КОРОНА ПОЛУЧЕНА"
	elif not hs.crown_unlocked(rn):
		line = "Изучи узлов наследия «%s»: %d / %d" % [str(_game._race_heritage(rn)), int(hs.owned_count(str(_game._race_heritage(rn)))), int(hs.CROWN_MIN_NODES)]
		btn_text = "КОРОНА ЗАКРЫТА"
	elif int(hs.echo()) < cost:
		line = "Нужно %d Эха · у тебя %d" % [cost, int(hs.echo())]
		line_col = RED
		btn_text = "НЕ ХВАТАЕТ ЭХА"
	else:
		line = "Стоимость: %d Эха предков" % cost
		line_col = GOLD
		btn_text = "ПОЛУЧИТЬ КОРОНУ · %d" % cost
		can = true
	_body.add_child(_label(line, 18, line_col, Rect2(ox + 24.0, oy + 660.0, DETAIL_SZ.x - 48.0, 52.0), HORIZONTAL_ALIGNMENT_CENTER, true))
	var b := _button(btn_text, GOLD if can else MUTED, Rect2(ox + 40.0, oy + 724.0, DETAIL_SZ.x - 80.0, 60.0), 24)
	b.disabled = not can
	b.pressed.connect(func() -> void:
		var err: String = str(hs.buy_crown(rn))
		_crown_msg = err if err != "" else "Корона получена!"
		_crown_msg_ok = err == ""
		_rebuild())
	_body.add_child(b)
	if _crown_msg != "":
		_body.add_child(_label(_crown_msg, 17, GREEN if _crown_msg_ok else RED, Rect2(ox + 24.0, oy + 792.0, DETAIL_SZ.x - 48.0, 50.0), HORIZONTAL_ALIGNMENT_CENTER, true))

func _build_feats() -> void:
	var total: int = Content.CHALLENGES.size()
	var done_n: int = 0
	for c0 in Content.CHALLENGES:
		if _hall().challenge_done(str(c0["id"])):
			done_n += 1
	_body.add_child(_title("СВЕРШЕНИЯ", 30, GOLD, Rect2(60, 186, 600, 40), HORIZONTAL_ALIGNMENT_LEFT))
	_body.add_child(_label("Выполнено %d из %d" % [done_n, total], 22, GREEN, Rect2(660, 190, 300, 32), HORIZONTAL_ALIGNMENT_RIGHT))
	_body.add_child(_title("АРХИВ — НАГРАДЫ ЗА ОТКРЫТИЯ", 30, GOLD, Rect2(1000, 186, 860, 40), HORIZONTAL_ALIGNMENT_LEFT))
	# Левая колонка: высота каждой карточки — по её тексту, чтобы строки не наезжали друг на друга.
	var col_w: float = 900.0
	var text_x: float = 124.0
	var text_w: float = col_w - text_x - 18.0
	var gap: float = 12.0
	var cards: Array = []
	var y_acc: float = 0.0
	for i in total:
		var c: Dictionary = Content.CHALLENGES[i]
		var desc_h: float = _text_h(str(c["desc"]), 17, text_w)
		var rew: String = "Награда: " + _reward_text(c["reward"])
		var rew_h: float = _text_h(rew, 17, text_w)
		var opens: String = str(c.get("opens", ""))
		var op_h: float = _text_h(opens, 15, text_w) if opens != "" else 0.0
		var h: float = maxf(112.0, 12.0 + 32.0 + desc_h + 4.0 + rew_h + (op_h + 2.0 if opens != "" else 0.0) + 12.0)
		cards.append({"c": c, "y": y_acc, "h": h, "desc_h": desc_h, "rew": rew, "rew_h": rew_h, "opens": opens, "op_h": op_h})
		y_acc += h + gap
	var left := _scroll_column(Rect2(60, 240, col_w, 806), y_acc)
	for it in cards:
		var c: Dictionary = it["c"]
		var done: bool = _hall().challenge_done(str(c["id"]))
		var y: float = float(it["y"])
		var h: float = float(it["h"])
		left.add_child(_panel(Rect2(0, y, col_w, h), GOLD if done else Color(0.35, 0.3, 0.5), Color(0.05, 0.035, 0.1, 0.9 if done else 0.75)))
		var mt := TextureRect.new()
		mt.texture = _feat_icon(c, done)
		mt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mt.position = Vector2(14, y + (h - 96.0) * 0.5)
		mt.size = Vector2(96, 96)
		mt.modulate = Color.WHITE if done else Color(0.6, 0.58, 0.66, 1.0)
		mt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left.add_child(mt)
		var ty: float = y + 10.0
		var head: String = ("✓ " if done else "") + str(c["name"])
		left.add_child(_label(head, 22, GREEN if done else INK, Rect2(text_x, ty, text_w, 30)))
		ty += 34.0
		left.add_child(_label(str(c["desc"]), 17, TEXT if done else MUTED, Rect2(text_x, ty, text_w, float(it["desc_h"])), HORIZONTAL_ALIGNMENT_LEFT, true))
		ty += float(it["desc_h"]) + 4.0
		left.add_child(_label(str(it["rew"]), 17, GOLD if done else Color("bfae7a"), Rect2(text_x, ty, text_w, float(it["rew_h"])), HORIZONTAL_ALIGNMENT_LEFT, true))
		ty += float(it["rew_h"]) + 2.0
		if str(it["opens"]) != "":
			left.add_child(_label(str(it["opens"]), 15, Color("8f84ab"), Rect2(text_x, ty, text_w, float(it["op_h"])), HORIZONTAL_ALIGNMENT_LEFT, true))
	# Правая колонка — Архив: тоже высота по тексту награды.
	var rw: float = 860.0
	var rows: Array = []
	var ry: float = 0.0
	for j in Content.ARCHIVE.size():
		var a: Dictionary = Content.ARCHIVE[j]
		var rew2: String = "Награда: " + _reward_text(a["reward"])
		var rh2: float = _text_h(rew2, 17, rw - 36.0)
		var hh: float = maxf(112.0, 10.0 + 32.0 + 10.0 + 14.0 + 6.0 + 22.0 + rh2 + 10.0)
		rows.append({"a": a, "y": ry, "h": hh, "rew": rew2, "rew_h": rh2})
		ry += hh + gap
	var right := _scroll_column(Rect2(1000, 240, rw, 806), ry)
	for it2 in rows:
		var a: Dictionary = it2["a"]
		var got: bool = str(a["id"]) in _hall().state()["archive"]
		var have: int = int(_hall().archive_count(str(a["src"])))
		var need: int = int(a["count"])
		var src_name: String = {"cards": "карт", "relics": "реликвий", "enemies": "врагов"}.get(str(a["src"]), str(a["src"]))
		var yy: float = float(it2["y"])
		right.add_child(_panel(Rect2(0, yy, rw, float(it2["h"])), GREEN if got else Color(0.35, 0.3, 0.5), Color(0.05, 0.035, 0.1, 0.9)))
		right.add_child(_label(("✓ " if got else "") + "Открыть %d %s" % [need, src_name], 22, GREEN if got else TEXT, Rect2(18, yy + 10.0, 560, 30)))
		right.add_child(_label("%d из %d" % [mini(have, need), need], 18, MUTED, Rect2(rw - 238.0, yy + 10.0, 220, 30), HORIZONTAL_ALIGNMENT_RIGHT))
		var bar_bg := ColorRect.new()
		bar_bg.position = Vector2(18, yy + 52.0)
		bar_bg.size = Vector2(rw - 36.0, 14)
		bar_bg.color = Color(0.12, 0.1, 0.18, 1.0)
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right.add_child(bar_bg)
		var frac: float = clampf(float(have) / float(maxi(need, 1)), 0.0, 1.0)
		var bar := ColorRect.new()
		bar.position = Vector2(18, yy + 52.0)
		bar.size = Vector2((rw - 36.0) * frac, 14)
		bar.color = GREEN if got else GOLD
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right.add_child(bar)
		right.add_child(_label(str(it2["rew"]), 17, GOLD if got else Color("bfae7a"), Rect2(18, yy + 76.0, rw - 36.0, float(it2["rew_h"])), HORIZONTAL_ALIGNMENT_LEFT, true))

# ------------------------------------------------------------------ испытания (бесплатные забеги)

func _build_trials() -> void:
	var trials: Array = Content.TRIALS
	var cols: int = 4
	var cw: float = 298.0
	var ch: float = 392.0
	var gx: float = 16.0
	var gy: float = 22.0
	for i in trials.size():
		var t: Dictionary = trials[i]
		var tid: String = str(t["id"])
		var x: float = 60.0 + float(i % cols) * (cw + gx)
		var y: float = 150.0 + float(i / cols) * (ch + gy)
		var tc: Color = Color(str(t["color"]))
		var sel: bool = tid == _trial_sel
		var done: bool = _hall().trial_done(tid) if _hall().has_method("trial_done") else false
		_body.add_child(_panel(Rect2(x, y, cw, ch), Color.WHITE if sel else (GOLD if done else tc), Color(0.04, 0.03, 0.09, 0.95)))
		var emb := _trial_emblem(t)
		if emb != null:
			var pic := TextureRect.new()
			pic.texture = emb
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.position = Vector2(x + (cw - 168.0) * 0.5, y + 16.0)
			pic.size = Vector2(168, 168)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_body.add_child(pic)
		_body.add_child(_title(str(t["name"]), 26, tc.lightened(0.35), Rect2(x + 12, y + 194, cw - 24, 64)))
		_body.add_child(_label(str(t["tagline"]), 17, TEXT, Rect2(x + 16, y + 262, cw - 32, 72), HORIZONTAL_ALIGNMENT_CENTER, true))
		var st: Dictionary = _hall().trial_stat(tid) if _hall().has_method("trial_stat") else {}
		var wins: int = int(st.get("wins", 0))
		_body.add_child(_label(("✓ пройдено   ·   " if done else "") + "Побед: %d" % wins, 16, GREEN if done else MUTED, Rect2(x + 14, y + ch - 44.0, cw - 28, 28), HORIZONTAL_ALIGNMENT_CENTER))
		var hit := _button("", Color.WHITE, Rect2(x, y, cw, ch), 10)
		hit.flat = true
		hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		hit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		hit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		hit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		hit.pressed.connect(_on_trial_pressed.bind(tid))
		_body.add_child(hit)
	_build_trial_detail()

func _trial_emblem(t: Dictionary) -> Texture2D:
	var path: String = "res://assets/ui/trials/%s.png" % str(t.get("emblem", ""))
	if str(t.get("emblem", "")) == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

func _on_trial_pressed(tid: String) -> void:
	_trial_sel = tid
	_message = ""
	_rebuild()

func _trial_def(tid: String) -> Dictionary:
	for t in Content.TRIALS:
		if str(t["id"]) == tid:
			return t
	return {}

func _build_trial_detail() -> void:
	var px: float = 1330.0
	var pw: float = 530.0
	var top: float = 150.0
	var ph: float = 806.0
	var t: Dictionary = _trial_def(_trial_sel)
	if t.is_empty():
		_body.add_child(_panel(Rect2(px, top, pw, ph), GOLD))
		_body.add_child(_label("Выбери испытание, чтобы увидеть правила и награду.\n\nИспытание — особый забег без обетов: за него начисляется Эхо предков (по этажам, боссам и сложности), а первая победа приносит особую награду. Испытания можно проходить и вдвоём в кооперативе.", 21, Color("cfc8df"), Rect2(px + 24, top + 28, pw - 48, 300), HORIZONTAL_ALIGNMENT_LEFT, true))
		return
	var tc: Color = Color(str(t["color"]))
	_body.add_child(_panel(Rect2(px, top, pw, ph), tc))
	var iw: float = pw - 48.0
	var y: float = top + 18.0
	_body.add_child(_title(str(t["name"]), 30, INK, Rect2(px + 24, y, iw, 48)))
	y += 56.0
	var blocks: Array = [
		[str(t["desc"]), 19, TEXT],
		["Раса: %s — %s" % [str(t["race"]), str(t["race_desc"])], 18, tc.lightened(0.3)],
	]
	var lines: Array = []
	for r in t.get("rules", []):
		lines.append("•  " + str(r))
	if not lines.is_empty():
		blocks.append(["\n".join(lines), 17, TEXT])
	blocks.append(["Награда за первое прохождение: " + _reward_text(t["reward"]), 18, GOLD])
	var err: String = str(_hall().can_start_trial()) if _hall().has_method("can_start_trial") else "Испытания недоступны."
	if _message != "":
		err = _message
	if err != "":
		blocks.append([err, 18, RED])
	var limit: float = top + ph - 96.0
	for b in blocks:
		var h: float = minf(_text_h(str(b[0]), int(b[1]), iw), maxf(30.0, limit - y))
		_body.add_child(_label(str(b[0]), int(b[1]), b[2], Rect2(px + 24, y, iw, h), HORIZONTAL_ALIGNMENT_LEFT, true))
		y += h + 14.0
	var go := _button("НАЧАТЬ ИСПЫТАНИЕ — БЕСПЛАТНО", GREEN, Rect2(px + 24, top + ph - 76.0, iw, 56), 22)
	go.disabled = str(_hall().can_start_trial()) != "" if _hall().has_method("can_start_trial") else true
	go.pressed.connect(_start_trial.bind(str(t["id"])))
	_body.add_child(go)

func _start_trial(tid: String) -> void:
	var err: String = str(_hall().start_trial(tid))
	if err == "":
		close()
		_game._leave_title_and_start(true)
		return
	_message = err
	_message_ok = false
	_rebuild()

# ------------------------------------------------------------------ уведомления (запасной путь)

func _show_notices() -> void:
	var notes: Array = _hall().state()["notices"]
	if notes.is_empty():
		return
	var text: String = "\n".join(notes.slice(0, 6))
	if notes.size() > 6:
		text += "\n… и ещё %d." % (notes.size() - 6)
	notes.clear()
	_canvas.add_child(_panel(Rect2(460, 930, 1000, 120), GOLD, Color(0.05, 0.035, 0.1, 0.95)))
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
	layer.add_child(_title(title, 40, INK, Rect2(0, 110, _game.VW, 56)))
	layer.add_child(_label(sub, 20, Color("d9c8f0"), Rect2(0, 170, _game.VW, 30), HORIZONTAL_ALIGNMENT_CENTER))
	return layer

func _close_pick_layer() -> void:
	if _pick_layer != null and is_instance_valid(_pick_layer):
		_pick_layer.queue_free()
	_pick_layer = null

func _option_card(layer: Control, opt: Dictionary, rect: Rect2) -> Button:
	# V92: медальон-иконка строго внутри круга (circle_icon обрезает картинку по кругу).
	var rarity: String = str(opt.get("rarity", "common"))
	var col: Color = _game.RARITY_COLORS.get(rarity, Color("b45adf"))
	layer.add_child(_panel(rect, col, Color(0.05, 0.035, 0.1, 0.95)))
	var info: Dictionary = _option_icon(opt, col)
	var tex: Texture2D = info.get("tex") as Texture2D
	var top: float = 14.0
	if tex != null:
		var d: float = 124.0
		var c: Vector2 = rect.position + Vector2(rect.size.x * 0.5, 16.0 + d * 0.5)
		layer.add_child(circle_icon(tex, c, d, col, bool(info.get("framed", false))))
		top = 150.0
	layer.add_child(_title(str(opt["name"]), 24, INK, Rect2(rect.position + Vector2(16, top), Vector2(rect.size.x - 32.0, 60))))
	var desc_y: float = top + 66.0
	layer.add_child(_label(str(opt["desc"]), 18, TEXT, Rect2(rect.position + Vector2(20, desc_y), Vector2(rect.size.x - 40.0, rect.size.y - desc_y - 80.0)), HORIZONTAL_ALIGNMENT_CENTER, true))
	var b := _button("ВЫБРАТЬ", col, Rect2(rect.position + Vector2(24, rect.size.y - 66.0), Vector2(rect.size.x - 48.0, 48)), 20)
	layer.add_child(b)
	return b

## V92: медальоны даров Колеса предков (готовые круглые картинки из hall_nodes).
const BOON_ICONS := {
	"b_gold": "g_gold1", "b_potion": "g_pot1", "b_hp": "g_hp2", "b_atk": "g_atk",
	"b_block": "g_blk", "b_relic_c": "g_rel1", "b_upgrade": "g_forge", "b_regen": "g_hp3",
	"b_gold2": "g_gold3", "b_hp2": "g_hp1", "b_relic_r": "g_rel2", "b_card_r": "g_card",
	"b_crit": "h_elf", "b_potion2": "g_pot2", "b_relic_e": "g_rel4", "b_card_e": "g_relS",
	"b_draw": "e_rev", "b_energy": "rr_leg",
}

## Возвращает {"tex": Texture2D, "framed": bool}: framed = у картинки уже есть своя круглая рамка.
func _option_icon(opt: Dictionary, col: Color) -> Dictionary:
	var nm: String = str(opt.get("name", ""))
	var bid: String = str(opt.get("id", ""))
	if BOON_ICONS.has(bid):
		var bp: String = "res://assets/ui/hall_nodes/%s.png" % str(BOON_ICONS[bid])
		if ResourceLoader.exists(bp):
			return {"tex": load(bp) as Texture2D, "framed": true}
	if _game.RELICS.has(nm):
		var t: Texture2D = _game.RelicIconLibrary.get_relic_icon(nm)
		if t == null:
			t = _game._relic_art_texture(nm, str(opt.get("rarity", "common")))
		return {"tex": t, "framed": false}
	if _game.RACES.has(nm):
		return {"tex": _race_portrait(nm), "framed": false, "portrait": true}
	if opt.has("icon_path") and ResourceLoader.exists(str(opt["icon_path"])):
		return {"tex": load(str(opt["icon_path"])) as Texture2D, "framed": false}
	return {"tex": _game.make_game_icon_art(nm, "talent", col, "boon"), "framed": false}

const CIRCLE_MASK_SHADER := [
	"shader_type canvas_item;",
	"uniform float feather = 0.02;",
	"uniform vec2 focus = vec2(0.5, 0.5);",
	"uniform float zoom = 1.0;",
	"void fragment() {",
	"\tvec2 uv = (UV - 0.5) / zoom + focus;",
	"\tvec4 c = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));",
	"\tfloat r = distance(UV, vec2(0.5));",
	"\tc.a *= 1.0 - smoothstep(0.5 - feather, 0.5, r);",
	"\tCOLOR = c * COLOR;",
	"}",
]
var _circle_shader: Shader = null

func circle_shader() -> Shader:
	if _circle_shader == null:
		_circle_shader = Shader.new()
		_circle_shader.code = "\n".join(PackedStringArray(CIRCLE_MASK_SHADER))
	return _circle_shader

## V92: иконка в круге фиксированного диаметра d с центром c. Картинка жёстко
## вписана в квадрат d×d и обрезана кругом, поэтому за кольцо не выходит.
## framed — у картинки своя рамка: рисуем только мягкое свечение позади.
## focus/zoom — какую часть картинки показать (для портретов — лицо сверху).
func circle_icon(tex: Texture2D, c: Vector2, d: float, col: Color, framed: bool = false, focus: Vector2 = Vector2(0.5, 0.5), zoom: float = 1.0) -> Control:
	var holder := Control.new()
	holder.position = c - Vector2(d, d) * 0.5
	holder.size = Vector2(d, d)
	holder.custom_minimum_size = Vector2(d, d)
	holder.clip_contents = false
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := Panel.new()
	ring.position = Vector2.ZERO
	ring.size = Vector2(d, d)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0.02, 0.015, 0.05, 0.0 if framed else 1.0)
	rs.border_color = col
	rs.set_border_width_all(0 if framed else 3)
	rs.set_corner_radius_all(int(d * 0.5))
	rs.shadow_color = Color(col.r, col.g, col.b, 0.40)
	rs.shadow_size = 14
	ring.add_theme_stylebox_override("panel", rs)
	holder.add_child(ring)
	var inset: float = 0.0 if framed else 6.0
	# Картинка родного размера, уменьшенная масштабом: размер не «раздувается».
	var ic := TextureRect.new()
	ic.texture = tex
	ic.position = Vector2(inset, inset)
	var tsz: Vector2 = Vector2(maxf(1.0, float(tex.get_width())), maxf(1.0, float(tex.get_height())))
	ic.scale = Vector2((d - inset * 2.0) / tsz.x, (d - inset * 2.0) / tsz.y)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = circle_shader()
	sm.set_shader_parameter("focus", focus)
	sm.set_shader_parameter("zoom", zoom)
	ic.material = sm
	holder.add_child(ic)
	if not framed:
		var rim := Panel.new()
		rim.position = Vector2.ZERO
		rim.size = Vector2(d, d)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rr := StyleBoxFlat.new()
		rr.draw_center = false
		rr.border_color = col
		rr.set_border_width_all(3)
		rr.set_corner_radius_all(int(d * 0.5))
		rim.add_theme_stylebox_override("panel", rr)
		holder.add_child(rim)
	return holder

## Выбор одного из вариантов. Возвращает номер выбранного.
func pick_one(title: String, sub: String, options: Array, can_reroll: bool) -> int:
	var res: Dictionary = await pick_one_ex(title, sub, options, can_reroll)
	return int(res.get("index", 0))

## То же, но может вернуть {"reroll": true} — игрок попросил перебросить расклад.
func pick_one_ex(title: String, sub: String, options: Array, can_reroll: bool) -> Dictionary:
	if title == "КОЛЕСО ПРЕДКОВ":
		return await _duo_wheel(title, options, can_reroll, true)
	var layer: Control = _open_pick_layer(title, sub)
	var n: int = options.size()
	var w := 360.0
	var gap := 40.0
	var x0: float = (_game.VW - (float(n) * w + float(n - 1) * gap)) * 0.5
	for i in n:
		var b: Button = _option_card(layer, options[i], Rect2(x0 + float(i) * (w + gap), 230.0, w, 490.0))
		var idx: int = i
		b.pressed.connect(func() -> void: picked.emit({"index": idx, "reroll": false}))
	if can_reroll:
		var rr := _button("ПЕРЕБРОСИТЬ РАСКЛАД (1 раз)", VIOLET, Rect2((_game.VW - 520.0) * 0.5, 740.0, 520.0, 56), 22)
		rr.pressed.connect(func() -> void: picked.emit({"index": 0, "reroll": true}))
		layer.add_child(rr)
	var res: Dictionary = await picked
	_close_pick_layer()
	return res

const WHEEL_TEX := "res://assets/ui/wheel/wheel_flat.png"
const WHEEL_TEX_3D := "res://assets/ui/wheel/wheel_3d.png"

func show_wheel_result(title: String, options: Array, can_reroll: bool) -> Dictionary:
	return await _duo_wheel(title, options, can_reroll, false)

func _duo_wheel(title: String, options: Array, can_reroll: bool, choose: bool) -> Dictionary:
	var n := options.size()
	if n < 1 or n > 3: return {"index": 0, "reroll": false}
	var sub := "Рука судьбы  ·  выбери один из отмеченных даров" if choose else ("Второе деление  ·  забери оба дара" if n == 2 else "Дар под золотой стрелкой")
	var layer: Control = _open_pick_layer(title, sub)
	var colors := [Color("ffd165"), Color("5de9fb"), Color("ef95ff")]
	var center := Vector2(float(_game.VW) * 0.5 - 330, 532)
	var disk := Node2D.new()
	disk.name = "AncestorWheel"
	disk.position = center
	layer.add_child(disk)
	var step := TAU / 12.0
	var stop := randi_range(0, 11)
	var slots := {}
	var badges: Array[Label] = []
	var sectors: Array[Polygon2D] = []
	for i in n:
		var slot := (stop + roundi(12.0 * i / n)) % 12
		slots[slot] = i
		var ptr := Polygon2D.new()
		ptr.color = colors[i]
		ptr.position = center
		ptr.rotation = TAU * i / n
		ptr.polygon = PackedVector2Array([Vector2(-19,-289),Vector2(19,-289),Vector2(0,-241)])
		ptr.z_index = 2
		layer.add_child(ptr)
	for j in 12:
		var angle := step * j - PI / 2.0
		var wedge := Polygon2D.new()
		var pts := PackedVector2Array([Vector2.ZERO])
		for q in 17:
			pts.append(Vector2.from_angle(angle + (q / 16.0 - 0.5) * (step - 0.012)) * 268.0)
		wedge.polygon = pts
		wedge.color = Color("493464") if j % 2 else Color("2c2343")
		disk.add_child(wedge)
		sectors.append(wedge)
		var label := _label(str(j+1), 23, GOLD, Rect2(Vector2.from_angle(angle)*211.0-Vector2(47,36),Vector2(94,72)),HORIZONTAL_ALIGNMENT_CENTER,true)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.pivot_offset = label.size * 0.5
		disk.add_child(label)
		badges.append(label)
	var medallion := TextureRect.new()
	medallion.texture = _picture(WHEEL_TEX)
	medallion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medallion.size = Vector2(278,278)
	medallion.position = Vector2(-139,-139)
	medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disk.add_child(medallion)
	var end_angle := 5.0 * TAU - step * stop
	var tw: Tween = layer.create_tween()
	tw.tween_property(disk,"rotation",end_angle,2.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var cap := _label("Колесо вращается…",28,GOLD,Rect2(center.x+345,460,570,90),HORIZONTAL_ALIGNMENT_CENTER)
	layer.add_child(cap)
	var released := false
	while is_instance_valid(layer) and tw.is_running():
		var down := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if not down: released = true
		if released and down: break
		await _game.get_tree().process_frame
	if not is_instance_valid(layer): return {"index": 0, "reroll": false}
	if tw.is_valid(): tw.kill()
	disk.rotation = -step * stop
	cap.queue_free()
	for label in badges: label.rotation = -disk.rotation
	for slot in slots:
		var idx: int = slots[slot]
		var opt: Dictionary = options[idx]
		var col: Color = colors[idx]
		sectors[slot].color = col.darkened(0.58)
		var icon: Dictionary = _option_icon(opt,col)
		badges[slot].text = str(idx+1)
		if icon.get("tex") != null:
			var anchor := Vector2.from_angle(step*float(slot)-PI/2.0)
			var badge := circle_icon(icon["tex"] as Texture2D, anchor*184.0, 60.0, col, bool(icon.get("framed",false)))
			badge.pivot_offset = Vector2(30,30)
			badge.rotation = -disk.rotation
			disk.add_child(badge)
			badges[slot].position = anchor*230.0 - badges[slot].size*0.5
		badges[slot].add_theme_color_override("font_color", col)
		var xx := center.x + 328.0
		var yy := 498.0 - n * 84.0 + idx * 168.0
		layer.add_child(_panel(Rect2(xx,yy,620,152),col))
		layer.add_child(_label("СТРЕЛКА %d  /  %s" % [idx+1, opt["name"]],22,col,Rect2(xx+20,yy+12,580,40),HORIZONTAL_ALIGNMENT_LEFT,true))
		layer.add_child(_label(str(opt["desc"]),19,TEXT,Rect2(xx+20,yy+55,405 if choose else 580,82),HORIZONTAL_ALIGNMENT_LEFT,true))
		if choose:
			var take := _button("ВЫБРАТЬ",col,Rect2(xx+435,yy+67,166,56),18)
			take.pressed.connect(_duo_pick.bind(layer,idx,false))
			layer.add_child(take)
	if not choose:
		var ok := _button("ЗАБРАТЬ ОБА" if n == 2 else "ЗАБРАТЬ ДАР",GREEN,Rect2(center.x+458,688,360,60),22)
		ok.pressed.connect(_duo_pick.bind(layer,0,false))
		layer.add_child(ok)
	if can_reroll:
		var rr := _button("КРУТИТЬ ЕЩЁ РАЗ",VIOLET,Rect2(center.x+458,772,360,60),20)
		rr.pressed.connect(_duo_pick.bind(layer,0,true))
		layer.add_child(rr)
	var res: Dictionary = await picked
	_close_pick_layer()
	return res

func _duo_pick(layer: Control, index: int, reroll: bool) -> void:
	if not is_instance_valid(layer) or layer != _pick_layer or layer.has_meta("resolved"): return
	layer.set_meta("resolved",true)
	picked.emit({"index":index,"reroll":reroll})
