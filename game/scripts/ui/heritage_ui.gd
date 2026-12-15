extends "res://scripts/core/game_module_base.gd"

## Экран «Древо наследия»: большая панорама-созвездие (как в Enshrouded).
## Колесо мыши — масштаб, перетаскивание — сдвиг, клик по узлу — описание, двойной клик — изучить.
## Работает в трёх режимах: "run" (в забеге), "preview" (при выборе расы), "title" (из главного меню).

const HeritageData = preload("res://scripts/data/heritage_data.gd")
const HeritageIcons = preload("res://scripts/data/heritage_icons.gd")
const ICON_DIR := "res://assets/heritage_icons/"

const GOLD := Color("f0cf8e")
const GREEN := Color("9df2c0")
const RED := Color("f08a95")
const NODE_SIZE := 84.0
const KEY_SIZE := 108.0
const ROOT_SIZE := 128.0
const VP_POS := Vector2(60.0, 176.0)
const VP_SIZE := Vector2(1290.0, 820.0)
const MIN_ZOOM := 0.25
const MAX_ZOOM := 1.5
const START_ZOOM := 0.5
var _by_id: Dictionary = {}

var _overlay: Control = null
var _canvas: Control = null
var _vp: Control = null
var _world: Control = null
var _detail: Control = null
var _tab_holder: Control = null
var _echo_label: Label = null
var _count_label: Label = null
var _sub_label: Label = null
var _mode: String = "run"
var _race: String = ""
var _heritage: String = ""
var _selected: String = ""
var _zoom: float = START_ZOOM
var _pan: Vector2 = Vector2.ZERO
var _positions: Dictionary = {}
var _art_cache: Dictionary = {}
var _message: String = ""
var _message_ok: bool = false

func _o() -> Variant:
	return _game._architecture_modules["ornate"]

func _hs() -> Variant:
	return _game._architecture_modules["heritage"]

func is_open() -> bool:
	return _overlay != null and is_instance_valid(_overlay)

# ------------------------------------------------------------------ вход

func show_tree(race_override: String = "", preview: bool = false, preview_parent: Control = null) -> void:
	if is_open():
		return
	var race: String = ""
	if preview and race_override != "" and preview_parent != null and is_instance_valid(preview_parent):
		_mode = "preview"
		race = race_override
	elif str(_game.player_race) != "" and not _hs().run_is_over():
		_mode = "run"
		race = str(_game.player_race)
	else:
		_mode = "title"
	if _mode != "preview" and _game.settings_panel != null and is_instance_valid(_game.settings_panel):
		return
	_race = race
	_heritage = ""
	if race != "":
		_heritage = str(_game._race_heritage(race))
	if _heritage == "":
		var last: Dictionary = {}
		var last_raw: Variant = _hs().state().get("last_run", {})
		if last_raw is Dictionary:
			last = last_raw
		_heritage = str(last.get("heritage", ""))
		var last_race: String = str(last.get("race", ""))
		if last_race != "" and _game.RACES.has(last_race):
			_race = last_race
			race = last_race
	var hall_pick: Variant = _game._architecture_modules.get("hall")
	if not HeritageData.TREES.has(_heritage) or (hall_pick != null and _mode != "preview" and not hall_pick.heritage_open(_heritage)):
		_heritage = str(HeritageData.ORDER[0])
	_selected = HeritageData.TREES[_heritage]["nodes"][0]["id"]
	_message = ""
	_pan = Vector2.ZERO
	_zoom = START_ZOOM

	var restore_box: bool = false
	var restore_btn: bool = false
	if _mode == "run":
		restore_box = _game.potion_box != null and is_instance_valid(_game.potion_box) and _game.potion_box.visible
		restore_btn = _game.potion_btn != null and is_instance_valid(_game.potion_btn) and _game.potion_btn.visible
		if _game.potion_box != null and is_instance_valid(_game.potion_box):
			_game.potion_box.visible = false
		if _game.potion_btn != null and is_instance_valid(_game.potion_btn):
			_game.potion_btn.visible = false

	var vp_size: Vector2 = _game.get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(_game.VW, _game.VH)
	var ov := ColorRect.new()
	ov.name = "HeritageTreeModal"
	ov.color = Color(0.0, 0.0, 0.0, 1.0)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.z_index = 900 if _mode == "preview" else 1000
	ov.z_as_relative = false
	_overlay = ov
	if _mode == "preview":
		preview_parent.add_child(ov)
		ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_game.race_talent_preview_layer = ov
		_game.talent_tree_preview_mode = true
		_game.talent_tree_preview_race = race
	else:
		ov.size = vp_size
		_game.add_child(ov)
		_game.settings_panel = ov
		ov.set_meta("escape_closable", true)
		ov.set_meta("restore_potion_hud", restore_box)
		ov.set_meta("restore_potion_button", restore_btn)
	ov.tree_exited.connect(_on_overlay_gone.bind(ov))

	var backdrop := TextureRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.texture = _game.TALENT_TREE_BACKDROP_ART
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.modulate = Color(0.50, 0.42, 0.66, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(backdrop)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.005, 0.024, 0.62)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(shade)

	var canvas := Control.new()
	canvas.name = "HeritageDesignCanvas"
	canvas.size = Vector2(1920.0, 1080.0)
	ov.add_child(canvas)
	var k: float = minf(vp_size.x / 1920.0, vp_size.y / 1080.0)
	canvas.scale = Vector2.ONE * k
	canvas.position = Vector2((vp_size.x - 1920.0 * k) * 0.5, (vp_size.y - 1080.0 * k) * 0.5)
	_canvas = canvas
	_build_static()
	_build_tabs()
	_rebuild_world()
	_refresh_detail()
	_update_header()
	_apply_view()

func _on_overlay_gone(ov: Control) -> void:
	if _overlay == ov:
		_overlay = null
		_world = null
		_detail = null
		if _mode == "preview":
			_game.talent_tree_preview_mode = false
			_game.talent_tree_preview_race = ""
			if _game.race_talent_preview_layer == ov:
				_game.race_talent_preview_layer = null

func close() -> void:
	if not is_open():
		return
	var ov: Control = _overlay
	_overlay = null
	if _mode == "preview":
		_game.race_talent_preview_layer = null
	else:
		_game.settings_panel = null
		if _mode == "run" and not _hs().run_is_over():
			var box_on: bool = bool(ov.get_meta("restore_potion_hud", false))
			var btn_on: bool = bool(ov.get_meta("restore_potion_button", false))
			if _game.potion_box != null and is_instance_valid(_game.potion_box):
				_game.potion_box.visible = box_on
			if _game.potion_btn != null and is_instance_valid(_game.potion_btn):
				_game.potion_btn.visible = btn_on
	_game.talent_tree_preview_mode = false
	_game.talent_tree_preview_race = ""
	ov.queue_free()

# ------------------------------------------------------------------ каркас экрана

func _build_static() -> void:
	var ui: Variant = _o()
	_canvas.add_child(ui.make_title("ДРЕВО НАСЛЕДИЯ", 52, Color("f3e6c4"), Rect2(0.0, 14.0, 1920.0, 64.0)))
	_sub_label = ui.make_title("", 22, Color("d9c8f0"), Rect2(0.0, 74.0, 1920.0, 28.0))
	_canvas.add_child(_sub_label)
	_echo_label = ui.make_title("", 30, GOLD, Rect2(60.0, 26.0, 640.0, 44.0), HORIZONTAL_ALIGNMENT_LEFT)
	_canvas.add_child(_echo_label)
	_count_label = ui.make_title("", 26, Color("cfc3e6"), Rect2(1220.0, 26.0, 640.0, 44.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_canvas.add_child(_count_label)

	_tab_holder = Control.new()
	_tab_holder.name = "HeritageTabs"
	_tab_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_tab_holder)

	_canvas.add_child(ui.make_panel(Rect2(VP_POS - Vector2(4.0, 4.0), VP_SIZE + Vector2(8.0, 8.0)), Color("8f77c7"), Color(0.008, 0.006, 0.024, 0.80)))
	_vp = Control.new()
	_vp.name = "HeritageViewport"
	_vp.position = VP_POS
	_vp.size = VP_SIZE
	_vp.clip_contents = true
	_vp.mouse_filter = Control.MOUSE_FILTER_STOP
	_vp.gui_input.connect(_on_vp_input)
	_canvas.add_child(_vp)
	_world = Control.new()
	_world.name = "HeritageWorld"
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp.add_child(_world)

	_canvas.add_child(ui.make_panel(Rect2(1380.0, 172.0, 480.0, 828.0), Color("8f77c7"), Color(0.012, 0.009, 0.030, 0.90)))
	_detail = Control.new()
	_detail.name = "HeritageDetail"
	_detail.position = Vector2(1380.0, 172.0)
	_detail.size = Vector2(480.0, 828.0)
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_detail)

	var zoom_in: Button = ui.make_button("ПРИБЛИЗИТЬ", Rect2(60.0, 1008.0, 250.0, 62.0), Color("e0d0ff"), 28)
	zoom_in.pressed.connect(_zoom_step.bind(1.25))
	_canvas.add_child(zoom_in)
	var zoom_out: Button = ui.make_button("ОТДАЛИТЬ", Rect2(316.0, 1008.0, 230.0, 62.0), Color("e0d0ff"), 28)
	zoom_out.pressed.connect(_zoom_step.bind(0.8))
	_canvas.add_child(zoom_out)
	var center: Button = ui.make_button("К КОРНЮ", Rect2(552.0, 1008.0, 210.0, 62.0), Color("e0d0ff"), 28)
	center.pressed.connect(_recenter)
	_canvas.add_child(center)
	_canvas.add_child(ui.make_text("Колесо мыши — масштаб · перетаскивание — сдвиг · двойной щелчок — изучить", 18, Color("a59fbd"), Rect2(780.0, 1008.0, 560.0, 62.0), HORIZONTAL_ALIGNMENT_CENTER, true))
	var close_text: String = "НАЗАД К ВЫБОРУ РАСЫ" if _mode == "preview" else "ЗАКРЫТЬ"
	var close_w: float = 470.0 if _mode == "preview" else 260.0
	var close_btn: Button = ui.make_button(close_text, Rect2(1860.0 - close_w, 1008.0, close_w, 62.0), Color("f0cf8e"), 30)
	close_btn.pressed.connect(close)
	_canvas.add_child(close_btn)

func _build_tabs() -> void:
	if _tab_holder == null:
		return
	for c in _tab_holder.get_children():
		c.queue_free()
	var ui: Variant = _o()
	var order: Array = []
	var hall_tabs: Variant = _game._architecture_modules.get("hall")
	for tab_h in HeritageData.ORDER:
		if hall_tabs == null or hall_tabs.heritage_open(str(tab_h)) or str(tab_h) == _heritage:
			order.append(tab_h)
	var w: float = 236.0 if order.size() <= 7 else 200.0 # 9 вкладок наследий
	var gap: float = 6.0
	var total: float = float(order.size()) * w + float(order.size() - 1) * gap
	var x0: float = (1920.0 - total) * 0.5
	for i in order.size():
		var h: String = str(order[i])
		var t: Dictionary = HeritageData.TREES[h]
		var sel: bool = h == _heritage
		var col: Color = t["color"]
		var label: String = "%s  %d/%d" % [str(t["tab"]), _hs().owned_count(h), t["nodes"].size() - 1]
		var b: Button = ui.make_button(label, Rect2(x0 + float(i) * (w + gap), 104.0, w, 54.0), col if sel else Color("a39bb8"), 26 if order.size() <= 7 else 22)
		b.pressed.connect(_switch_heritage.bind(h))
		_tab_holder.add_child(b)
		if sel:
			var bar := ColorRect.new()
			bar.color = Color(col.r, col.g, col.b, 0.95)
			bar.position = Vector2(x0 + float(i) * (w + gap) + 8.0, 160.0)
			bar.size = Vector2(w - 16.0, 3.0)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_tab_holder.add_child(bar)

func _update_header() -> void:
	if _echo_label == null:
		return
	_echo_label.text = "ЭХО ПРЕДКОВ: %d" % _hs().echo()
	var tree: Dictionary = HeritageData.TREES[_heritage]
	_count_label.text = "ИЗУЧЕНО: %d / %d" % [_hs().owned_count(_heritage), tree["nodes"].size() - 1]
	var sub: String = _heritage
	if _race != "":
		sub = "%s  ·  раса: %s" % [_heritage, _race]
	_sub_label.text = sub

func _switch_heritage(h: String) -> void:
	if h == _heritage:
		return
	_heritage = h
	_selected = HeritageData.TREES[h]["nodes"][0]["id"]
	_message = ""
	_recenter()
	_build_tabs()
	_rebuild_world()
	_refresh_detail()
	_update_header()

# ------------------------------------------------------------------ вид: масштаб и сдвиг

func _apply_view() -> void:
	if _world == null or not is_instance_valid(_world):
		return
	_world.scale = Vector2(_zoom, _zoom)
	_world.position = VP_SIZE * 0.5 + _pan

func _zoom_at(mouse: Vector2, factor: float) -> void:
	var new_zoom: float = clampf(_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(new_zoom, _zoom):
		return
	var under: Vector2 = (mouse - _world.position) / _zoom
	_zoom = new_zoom
	var new_pos: Vector2 = mouse - under * _zoom
	_pan = (new_pos - VP_SIZE * 0.5).limit_length(1800.0)
	_apply_view()

func _zoom_step(factor: float) -> void:
	_zoom_at(VP_SIZE * 0.5, factor)

func _recenter() -> void:
	_pan = Vector2.ZERO
	_zoom = START_ZOOM
	_apply_view()

func _on_vp_input(ev: InputEvent) -> void:
	var motion := ev as InputEventMouseMotion
	if motion != null:
		if (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_pan = (_pan + motion.relative).limit_length(1800.0)
			_apply_view()
		return
	var click := ev as InputEventMouseButton
	if click != null and click.pressed:
		if click.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(click.position, 1.12)
		elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(click.position, 1.0 / 1.12)

# ------------------------------------------------------------------ полотно с узлами

func _rebuild_world() -> void:
	if _world == null or not is_instance_valid(_world):
		return
	for c in _world.get_children():
		c.queue_free()
	var ui: Variant = _o()
	var hs: Variant = _hs()
	var tree: Dictionary = HeritageData.TREES[_heritage]
	_positions = {}
	_by_id = {}
	for n0 in tree["nodes"]:
		_by_id[str(n0["id"])] = n0
	for n in tree["nodes"]:
		_positions[str(n["id"])] = _npos(n)

	var lines := Control.new()
	lines.name = "HeritageLines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size = Vector2(2.0, 2.0)
	lines.draw.connect(_draw_lines.bind(lines))
	_world.add_child(lines)

	for lb in tree["labels"]:
		var bcol: Color = tree["branches"][int(lb["b"])]["color"]
		_world.add_child(ui.make_title(str(lb["t"]), 34, bcol.lightened(0.15), Rect2(float(lb["x"]) * SPREAD - 240.0, float(lb["y"]) * SPREAD - 34.0, 480.0, 42.0)))
		_world.add_child(ui.make_text(str(lb["s"]), 18, Color("b5abcc"), Rect2(float(lb["x"]) * SPREAD - 240.0, float(lb["y"]) * SPREAD + 8.0, 480.0, 26.0), HORIZONTAL_ALIGNMENT_CENTER))

	for n in tree["nodes"]:
		var st: String = hs.node_state(_heritage, n)
		var bc: Color = tree["color"]
		if int(n["b"]) >= 0:
			bc = tree["branches"][int(n["b"])]["color"]
		if st == "root":
			_world.add_child(_make_root(n, tree))
		else:
			_world.add_child(_make_node(n, st, bc))
	lines.queue_redraw()

## V91: дерево раздвинуто от центра (было впритык: шаг 95 при узле 84) — координаты из данных × SPREAD.
const SPREAD := 1.45
func _npos(n: Dictionary) -> Vector2:
	return Vector2(float(n["x"]), float(n["y"])) * SPREAD

func _nrad(n: Dictionary) -> float:
	if int(n.get("b", 0)) < 0:
		return ROOT_SIZE * 0.5
	return (KEY_SIZE if bool(n.get("k", false)) else NODE_SIZE) * 0.5

func _draw_lines(c: Control) -> void:
	var hs: Variant = _hs()
	var tree: Dictionary = HeritageData.TREES[_heritage]
	var owned: Array = hs.owned_nodes(_heritage)
	for n in tree["nodes"]:
		if int(n["b"]) < 0:
			continue
		var nid: String = str(n["id"])
		var bc: Color = tree["branches"][int(n["b"])]["color"]
		for r in n["r"]:
			var rid: String = str(r)
			if not _positions.has(rid) or not _positions.has(nid):
				continue
			var a_own: bool = rid.ends_with("_root") or rid in owned
			var b_own: bool = nid in owned
			var col: Color
			var width: float
			if a_own and b_own:
				col = bc.lightened(0.30)
				width = 6.0
			elif a_own:
				col = Color(bc.r, bc.g, bc.b, 0.80)
				width = 4.0
			else:
				col = Color(0.36, 0.32, 0.46, 0.55)
				width = 3.0
			# V91: плавная ветвь от края до края медальона (не заходит на иконку), тень и светящиеся концы.
			var pa: Vector2 = _positions[rid]
			var pb: Vector2 = _positions[nid]
			var dv: Vector2 = pb - pa
			var dist: float = dv.length()
			var ra: float = _nrad(_by_id.get(rid, {})) + 10.0
			var rb: float = _nrad(n) + 10.0
			if dist <= ra + rb + 4.0:
				continue
			var dir: Vector2 = dv / dist
			var a: Vector2 = pa + dir * ra
			var b: Vector2 = pb - dir * rb
			var bend: Vector2 = Vector2(-dir.y, dir.x) * (b - a).length() * 0.10
			var pts := PackedVector2Array()
			for k in 13:
				var t: float = float(k) / 12.0
				var u: float = 1.0 - t
				pts.append(a * (u * u) + (a.lerp(b, 0.5) + bend) * (2.0 * u * t) + b * (t * t))
			c.draw_polyline(pts, Color(0, 0, 0, 0.55), width + 4.0, true)
			if a_own and b_own:
				c.draw_polyline(pts, Color(bc.r, bc.g, bc.b, 0.22), width + 10.0, true)
			c.draw_polyline(pts, col, width * 0.75, true)
			c.draw_circle(a, width * 0.7, col)
			c.draw_circle(b, width * 0.7, col)

func _icon_tex(icon_name: String) -> Texture2D:
	var path: String = ICON_DIR + icon_name + ".png"
	if _art_cache.has(path):
		return _art_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_art_cache[path] = tex
	return tex

func _art_for(n: Dictionary, tint: Color) -> Texture2D:
	var icon_name: String = str(HeritageIcons.NODE_ICONS.get(str(n["id"]), ""))
	var tex: Texture2D = null
	if icon_name != "":
		tex = _icon_tex(icon_name)
	if tex == null:
		tex = _game.make_game_icon_art(str(n["n"]), "talent", tint, str(n["id"]))
	return tex

func _make_root(n: Dictionary, tree: Dictionary) -> Control:
	var col: Color = tree["color"]
	var s: float = ROOT_SIZE
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.size = Vector2(s, s)
	btn.custom_minimum_size = Vector2(s, s)
	btn.position = _npos(n) - Vector2(s, s) * 0.5
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(state_name, empty)
	var ring := Polygon2D.new()
	ring.polygon = PackedVector2Array([Vector2(0, -s * 0.5), Vector2(s * 0.5, 0), Vector2(0, s * 0.5), Vector2(-s * 0.5, 0)])
	ring.color = Color(col.r, col.g, col.b, 0.95)
	ring.position = Vector2(s * 0.5, s * 0.5)
	btn.add_child(ring)
	var core := Polygon2D.new()
	core.polygon = PackedVector2Array([Vector2(0, -s * 0.40), Vector2(s * 0.40, 0), Vector2(0, s * 0.40), Vector2(-s * 0.40, 0)])
	core.color = Color(0.04, 0.03, 0.08, 1.0)
	core.position = Vector2(s * 0.5, s * 0.5)
	btn.add_child(core)
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([Vector2(0, -s * 0.20), Vector2(s * 0.20, 0), Vector2(0, s * 0.20), Vector2(-s * 0.20, 0)])
	gem.color = col.lightened(0.25)
	gem.position = Vector2(s * 0.5, s * 0.5)
	btn.add_child(gem)
	var emblem_tex: Texture2D = _icon_tex(str(HeritageIcons.EMBLEMS.get(_heritage, "")))
	if emblem_tex != null:
		var emblem := TextureRect.new()
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.texture = emblem_tex
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		emblem.position = Vector2(s * 0.5 - s * 0.66, s * 0.5 - s * 0.66)
		emblem.size = Vector2(s * 1.32, s * 1.32)
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(emblem)
		ring.visible = false
		core.visible = false
		gem.visible = false
	btn.tooltip_text = str(tree["tab"])
	btn.pressed.connect(_select.bind(str(n["id"])))
	if _selected == str(n["id"]):
		var sel_ring := Polygon2D.new()
		sel_ring.polygon = PackedVector2Array([Vector2(0, -s * 0.62), Vector2(s * 0.62, 0), Vector2(0, s * 0.62), Vector2(-s * 0.62, 0)])
		sel_ring.color = Color(1, 1, 1, 0.22)
		sel_ring.position = Vector2(s * 0.5, s * 0.5)
		btn.add_child(sel_ring)
		btn.move_child(sel_ring, 0)
	return btn

func _make_node(n: Dictionary, st: String, bc: Color) -> Control:
	var is_key: bool = bool(n["k"])
	var s: float = KEY_SIZE if is_key else NODE_SIZE
	var btn := Button.new()
	btn.name = "Node_" + str(n["id"])
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.size = Vector2(s, s)
	btn.custom_minimum_size = Vector2(s, s)
	btn.position = _npos(n) - Vector2(s, s) * 0.5
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.clip_contents = false
	var empty := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(state_name, empty)

	var frame := Panel.new()
	frame.size = Vector2(s, s)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.035, 0.085, 0.97)
	sb.set_corner_radius_all(20 if is_key else 10)
	match st:
		"owned":
			sb.border_color = GOLD
			sb.set_border_width_all(4)
			sb.shadow_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.50)
			sb.shadow_size = 12
		"available":
			sb.border_color = bc
			sb.set_border_width_all(3)
			sb.shadow_color = Color(bc.r, bc.g, bc.b, 0.55)
			sb.shadow_size = 10
		_:
			sb.border_color = Color(0.30, 0.27, 0.38, 0.95)
			sb.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", sb)
	btn.add_child(frame)

	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture = _art_for(n, bc)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.position = Vector2(6.0, 6.0)
	art.size = Vector2(s - 12.0, s - 12.0)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if st == "locked":
		art.modulate = Color(0.34, 0.32, 0.42, 1.0)
	elif int(n["b"]) == 3:
		art.modulate = Color(1.0, 0.86, 0.55, 1.0)
	else:
		art.modulate = Color.WHITE
	btn.add_child(art)

	# V91: цена/галочка — плашка под медальоном, не поверх рисунка.
	var plate := Panel.new()
	plate.position = Vector2(s * 0.5 - 22.0, s - 6.0)
	plate.size = Vector2(44.0, 22.0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.03, 0.02, 0.06, 0.95)
	ps.border_color = GOLD if st == "owned" else (bc if st == "available" else Color(0.30, 0.27, 0.38))
	ps.set_border_width_all(1)
	ps.set_corner_radius_all(10)
	plate.add_theme_stylebox_override("panel", ps)
	btn.add_child(plate)
	var badge := Label.new()
	badge.text = "✓" if st == "owned" else str(_hs().node_cost(n))
	badge.position = Vector2(s * 0.5 - 22.0, s - 7.0)
	badge.size = Vector2(44.0, 22.0)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override("font_size", 15)
	badge.add_theme_color_override("font_color", GREEN if st == "owned" else (GOLD if st == "available" else Color("8a82a0")))
	badge.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.07, 1.0))
	badge.add_theme_constant_override("outline_size", 5)
	btn.add_child(badge)

	if is_key:
		var star := Polygon2D.new()
		star.polygon = PackedVector2Array([Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0)])
		star.color = GOLD if st != "locked" else Color("5a5470")
		star.position = Vector2(s * 0.5, -2.0)
		btn.add_child(star)

	if _selected == str(n["id"]):
		var ring := Panel.new()
		ring.position = Vector2(-6.0, -6.0)
		ring.size = Vector2(s + 12.0, s + 12.0)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rs := StyleBoxFlat.new()
		rs.bg_color = Color(0, 0, 0, 0)
		rs.border_color = Color(1.0, 1.0, 1.0, 0.92)
		rs.set_border_width_all(2)
		rs.set_corner_radius_all(24 if is_key else 14)
		ring.add_theme_stylebox_override("panel", rs)
		btn.add_child(ring)

	btn.tooltip_text = "%s\n%s\nЦена: %d Эха" % [str(n["n"]), str(n["d"]), _hs().node_cost(n)]
	btn.pressed.connect(_select.bind(str(n["id"])))
	btn.gui_input.connect(_on_node_input.bind(str(n["id"])))
	return btn

func _on_node_input(ev: InputEvent, node_id: String) -> void:
	var click := ev as InputEventMouseButton
	if click != null and click.pressed and click.double_click and click.button_index == MOUSE_BUTTON_LEFT:
		_selected = node_id
		_try_buy()

func _select(node_id: String) -> void:
	_selected = node_id
	_message = ""
	_rebuild_world()
	_refresh_detail()

# ------------------------------------------------------------------ правая панель

func _refresh_detail() -> void:
	if _detail == null or not is_instance_valid(_detail):
		return
	for c in _detail.get_children():
		c.queue_free()
	var ui: Variant = _o()
	var hs: Variant = _hs()
	var tree: Dictionary = HeritageData.TREES[_heritage]
	var node: Dictionary = hs.find_node(_heritage, _selected)
	if node.is_empty():
		node = tree["nodes"][0]
	var st: String = hs.node_state(_heritage, node)
	var col: Color = tree["color"]
	var branch_name: String = "Корень наследия"
	if int(node["b"]) >= 0:
		col = tree["branches"][int(node["b"])]["color"]
		branch_name = "%s · ступень %d" % [str(tree["branches"][int(node["b"])]["name"]), int(node["t"])]
		if bool(node["k"]):
			branch_name += " · ключевой узел"

	if st != "root":
		var art := TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.texture = _art_for(node, col)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.position = Vector2(190.0, 20.0)
		art.size = Vector2(100.0, 100.0)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_detail.add_child(art)
	_detail.add_child(ui.make_title(str(node["n"]).to_upper(), 30, Color("f3e6c4"), Rect2(10.0, 128.0, 460.0, 44.0)))
	_detail.add_child(ui.make_text(branch_name, 18, col.lightened(0.2), Rect2(10.0, 172.0, 460.0, 26.0), HORIZONTAL_ALIGNMENT_CENTER))
	ui.add_rule(_detail, Vector2(240.0, 212.0), 380.0, col)
	_detail.add_child(ui.make_text(str(node["d"]), 21, Color("e7dfef"), Rect2(28.0, 228.0, 424.0, 120.0), HORIZONTAL_ALIGNMENT_CENTER, true))

	var state_text: String = ""
	var state_color: Color = Color("cfc3e6")
	var buy_text: String = "ИЗУЧИТЬ ТАЛАНТ"
	var can_buy: bool = false
	var echo_now: int = hs.echo()
	var cost: int = _hs().node_cost(node)
	match st:
		"root":
			state_text = "Выбери узел, чтобы прочитать его описание"
			buy_text = "ВЫБЕРИ УЗЕЛ"
		"owned":
			state_text = "Изучено"
			state_color = GREEN
			buy_text = "ИЗУЧЕНО"
		"locked":
			state_text = "Сначала изучи соседний узел цепочки"
			state_color = Color("a89fbf")
			buy_text = "ЗАКРЫТО"
		_:
			state_text = "Цена: %d Эха предков" % cost
			state_color = GOLD
			if hs.in_combat_now():
				buy_text = "ПОСЛЕ БОЯ"
				state_text = "Во время боя изучать нельзя"
			elif echo_now < cost:
				buy_text = "НЕ ХВАТАЕТ ЭХА"
				state_text = "Цена: %d · у тебя %d" % [cost, echo_now]
				state_color = RED
			else:
				can_buy = true
	_detail.add_child(ui.make_text(state_text, 20, state_color, Rect2(10.0, 352.0, 460.0, 28.0), HORIZONTAL_ALIGNMENT_CENTER))
	if can_buy:
		buy_text = "ИЗУЧИТЬ  [ENTER]"
	var buy: Button = ui.make_button(buy_text, Rect2(40.0, 384.0, 400.0, 60.0), GOLD if can_buy else Color("a39bb8"), 30)
	buy.disabled = not can_buy
	buy.name = "HeritageLearnButton"
	buy.pressed.connect(_try_buy)
	_detail.add_child(buy)
	var msg: Label = ui.make_text(_message, 17, GREEN if _message_ok else RED, Rect2(20.0, 442.0, 440.0, 44.0), HORIZONTAL_ALIGNMENT_CENTER, true)
	_detail.add_child(msg)

	_build_crown_block(ui, hs)

func _build_crown_block(ui: Variant, hs: Variant) -> void:
	ui.add_rule(_detail, Vector2(240.0, 498.0), 420.0, GOLD)
	if _race == "":
		_detail.add_child(ui.make_title("КОРОНЫ РАС", 26, GOLD, Rect2(10.0, 512.0, 460.0, 36.0)))
		_detail.add_child(ui.make_text("Корона принадлежит конкретной расе. Открой это древо при выборе расы или во время забега — там её можно получить за Эхо предков.", 18, Color("cfc3e6"), Rect2(28.0, 556.0, 424.0, 150.0), HORIZONTAL_ALIGNMENT_CENTER, true))
		return
	var crown: Dictionary = hs.crown_def(_race)
	var crown_title: String = str(crown["name"]).to_upper()
	var crown_font: Font = ui.font()
	var crown_size := 24
	# Подбираем кегль так, чтобы название всегда помещалось в панель (ширина 440 px).
	if crown_font != null:
		while crown_size > 14 and crown_font.get_string_size(crown_title, HORIZONTAL_ALIGNMENT_LEFT, -1, crown_size).x > 440.0:
			crown_size -= 1
	else:
		crown_size = clampi(int(440.0 / maxf(1.0, float(crown_title.length()) * 0.62)), 14, 24)
	var crown_label: Label = ui.make_title(crown_title, crown_size, GOLD, Rect2(20.0, 510.0, 440.0, 34.0))
	crown_label.clip_text = true
	_detail.add_child(crown_label)
	_detail.add_child(ui.make_text(str(crown["desc"]), 17, Color("e7dfef"), Rect2(24.0, 550.0, 432.0, 150.0), HORIZONTAL_ALIGNMENT_CENTER, true))
	var cost: int = hs.crown_cost(_race)
	var line: String = ""
	var line_color: Color = Color("cfc3e6")
	var btn_text: String = "ПОЛУЧИТЬ КОРОНУ · %d" % cost
	var can: bool = false
	if hs.has_crown(_race):
		line = "Корона получена"
		line_color = GREEN
		btn_text = "КОРОНА ПОЛУЧЕНА"
	elif not hs.crown_unlocked(_race):
		line = "Нужно изучить узлов этого наследия: %d / %d" % [hs.owned_count(_heritage), hs.CROWN_MIN_NODES]
		line_color = Color("a89fbf")
		btn_text = "КОРОНА ЗАКРЫТА"
	elif hs.in_combat_now():
		line = "Во время боя получать корону нельзя"
		btn_text = "ПОСЛЕ БОЯ"
	elif hs.echo() < cost:
		line = "Нужно %d Эха · у тебя %d" % [cost, hs.echo()]
		line_color = RED
		btn_text = "НЕ ХВАТАЕТ ЭХА"
	else:
		line = "Стоимость короны: %d Эха" % cost
		line_color = GOLD
		can = true
	_detail.add_child(ui.make_text(line, 18, line_color, Rect2(10.0, 712.0, 460.0, 28.0), HORIZONTAL_ALIGNMENT_CENTER))
	var crown_btn: Button = ui.make_button(btn_text, Rect2(30.0, 744.0, 420.0, 66.0), GOLD if can else Color("a39bb8"), 28)
	crown_btn.disabled = not can
	crown_btn.pressed.connect(_try_crown)
	_detail.add_child(crown_btn)

# ------------------------------------------------------------------ покупки

func _after_change() -> void:
	_build_tabs()
	_rebuild_world()
	_refresh_detail()
	_update_header()

func _try_buy() -> void:
	var err: String = _hs().buy_node(_heritage, _selected)
	if err == "":
		_message = "Талант изучен!"
		_message_ok = true
		_game.play_sfx(_game.sfx_heal, -2.0)
	else:
		_message = err
		_message_ok = false
	_after_change()

func _try_crown() -> void:
	var err: String = _hs().buy_crown(_race)
	if err == "":
		_message = "Корона получена!"
		_message_ok = true
		_game.play_sfx(_game.sfx_chest, -2.0)
	else:
		_message = err
		_message_ok = false
	_after_change()


## V85: Enter в окне Наследия = «Изучить талант» (если кнопка доступна).
func press_learn_if_possible() -> bool:
	if _overlay == null or not is_instance_valid(_overlay) or not _overlay.is_visible_in_tree():
		return false
	if _detail == null or not is_instance_valid(_detail):
		return false
	var b: Button = _detail.get_node_or_null("HeritageLearnButton") as Button
	if b == null or b.disabled or not b.is_visible_in_tree():
		return false
	b.emit_signal("pressed")
	return true
