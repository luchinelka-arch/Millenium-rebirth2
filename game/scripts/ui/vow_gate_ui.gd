extends "res://scripts/core/game_module_base.gd"

## Экран «ОБЕТЫ ПРЕДКОВ» перед выбором расы (как «Договор наказаний» в Hades 2, наш тёмный стиль).
## show_gate(on_done) открывает полноэкранный оверлей. «ПРИНЯТЬ» и «БЕЗ ОБЕТОВ» закрывают его и вызывают on_done.
## Escape не закрывает экран: цепочка «обеты -> выбор расы» не должна теряться.
## Дизайн-холст 1920x1080, масштаб k = min(vp.x/1920, vp.y/1080), центровка (как show_tree в heritage_ui.gd).

const Content = preload("res://scripts/data/meta_content_data.gd")

const GOLD := Color("f0cf8e")
const GOLD_DIM := Color("8f7a4a")
const LAZUR := Color("9fd8ff")
const EMBER := Color("ff9a5c")
const RED := Color("f08a95")
const TEXT := Color("e8dcc4")
const MUTED := Color("8c8278")
const HEAD_SUB := Color("d9c8f0")
const DESIGN := Vector2(1920.0, 1080.0)
const GRID_RECT := Rect2(60.0, 150.0, 1200.0, 790.0)
const CARD_SIZE := Vector2(580.0, 168.0)
const SUMMARY_POS := Vector2(1300.0, 150.0)
const SUMMARY_SIZE := Vector2(560.0, 790.0)
const PIP_R := 7.0
const PIP_STEP := 19.0

var _overlay: Control = null
var _canvas: Control = null
var _scroll: ScrollContainer = null
var _grid: GridContainer = null
var _summary: Control = null
var _error_label: Label = null
var _accept_btn: Button = null
var _cards: Dictionary = {}
var _on_done: Callable = Callable()
var _first_build: bool = true
var _closing: bool = false

func _ornate() -> Variant:
	return _game._architecture_modules["ornate"]

func _hall() -> Variant:
	return _game._architecture_modules["hall"]

func is_open() -> bool:
	return _overlay != null and is_instance_valid(_overlay)

# ------------------------------------------------------------------ вход и выход

func show_gate(on_done: Callable) -> void:
	if is_open():
		return
	if _game.settings_panel != null and is_instance_valid(_game.settings_panel):
		# Поверх уже открыто другое окно: не теряем цепочку, сразу продолжаем.
		if on_done.is_valid():
			on_done.call()
		return
	_on_done = on_done
	_closing = false
	_first_build = true
	_cards.clear()
	var vp_size: Vector2 = _game.get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(_game.VW, _game.VH)

	var ov := ColorRect.new()
	ov.name = "VowGateOverlay"
	ov.color = Color(0.0, 0.0, 0.0, 1.0)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.z_index = 1000
	ov.z_as_relative = false
	ov.size = vp_size
	ov.set_meta("escape_closable", false)
	_game.add_child(ov)
	_game.settings_panel = ov
	_overlay = ov

	var backdrop := TextureRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.texture = _game.TALENT_TREE_BACKDROP_ART
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.modulate = Color(0.42, 0.34, 0.55, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(backdrop)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.010, 0.006, 0.025, 0.74)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(shade)
	# V90: живой фон окна обетов — кровавые искры, руны и туман.
	var amb_vow = _game._architecture_modules.get("ambient_fx")
	if amb_vow != null:
		amb_vow.decorate_screen(ov, "vows", ov.get_child_count() - 1)

	var k: float = minf(vp_size.x / DESIGN.x, vp_size.y / DESIGN.y)
	var canvas := Control.new()
	canvas.name = "VowGateCanvas"
	canvas.size = DESIGN
	canvas.scale = Vector2(k, k)
	canvas.position = (vp_size - DESIGN * k) * 0.5
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(canvas)
	_canvas = canvas

	_build_static()
	_rebuild()

	ov.modulate.a = 0.0
	var fade: Tween = ov.create_tween()
	fade.tween_property(ov, "modulate:a", 1.0, 0.3)
	if _accept_btn != null:
		_accept_btn.focus_mode = Control.FOCUS_ALL
		_accept_btn.grab_focus()

func _close(proceed: bool) -> void:
	if not is_open() or _closing:
		return
	_closing = true
	var ov: Control = _overlay
	_overlay = null
	if _game.settings_panel == ov:
		_game.settings_panel = null
	ov.queue_free()
	_canvas = null
	_scroll = null
	_grid = null
	_summary = null
	_cards.clear()
	_closing = false
	var cb: Callable = _on_done
	_on_done = Callable()
	if proceed and cb.is_valid():
		cb.call()

# ------------------------------------------------------------------ каркас

func _build_static() -> void:
	var ui: Variant = _ornate()

	_canvas.add_child(ui.make_title("ОБЕТЫ ПРЕДКОВ", 52, Color("f3e6c4"), Rect2(0.0, 14.0, 1920.0, 64.0)))
	_canvas.add_child(ui.make_title("Усложни забег — получишь больше Эха", 22, HEAD_SUB, Rect2(0.0, 74.0, 1920.0, 30.0)))
	ui.add_rule(_canvas, Vector2(960.0, 116.0), 760.0, GOLD)

	_scroll = ScrollContainer.new()
	_scroll.name = "VowScroll"
	_scroll.position = GRID_RECT.position
	_scroll.size = GRID_RECT.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_canvas.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "VowGrid"
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 14)
	_scroll.add_child(_grid)

	_summary = Control.new()
	_summary.name = "VowSummary"
	_summary.position = SUMMARY_POS
	_summary.size = SUMMARY_SIZE
	_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_summary)

	_error_label = ui.make_text("", 22, RED, Rect2(GRID_RECT.position.x, 946.0, 1200.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT)
	_canvas.add_child(_error_label)

	var clear_btn: Button = ui.make_button("СНЯТЬ ВСЕ", Rect2(60.0, 1000.0, 240.0, 60.0), LAZUR, 24)
	clear_btn.pressed.connect(_on_clear_all)
	_canvas.add_child(clear_btn)
	var none_btn: Button = ui.make_button("БЕЗ ОБЕТОВ", Rect2(316.0, 1000.0, 240.0, 60.0), MUTED, 24)
	none_btn.pressed.connect(_on_no_vows)
	_canvas.add_child(none_btn)
	var menu_btn: Button = ui.make_button("НАЗАД В МЕНЮ", Rect2(572.0, 1000.0, 260.0, 60.0), MUTED, 24)
	menu_btn.pressed.connect(_on_back_menu)
	_canvas.add_child(menu_btn)
	_accept_btn = ui.make_button("ПРИНЯТЬ ОБЕТЫ — К ВЫБОРУ РАСЫ", Rect2(900.0, 1000.0, 960.0, 60.0), GOLD, 30)
	_accept_btn.pressed.connect(_on_accept)
	_canvas.add_child(_accept_btn)

func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

func _rebuild() -> void:
	if not is_open() or _grid == null:
		return
	var sv: int = _scroll.scroll_vertical
	_clear(_grid)
	_cards.clear()
	var i: int = 0
	for key in Content.VOWS.keys():
		var vid: String = str(key)
		var card: Control = _make_card(vid, Content.VOWS[vid], i, _first_build)
		_grid.add_child(card)
		_cards[vid] = card
		i += 1
	_first_build = false
	_clear(_summary)
	_build_summary()
	_restore_scroll.bind(sv).call_deferred()

func _restore_scroll(sv: int) -> void:
	if _scroll != null and is_instance_valid(_scroll):
		_scroll.scroll_vertical = sv

func _show_error(text_value: String) -> void:
	if _error_label != null:
		_error_label.text = text_value
		_error_label.add_theme_color_override("font_color", RED)

# ------------------------------------------------------------------ карточка обета

func _diamond(center: Vector2, r: float, col: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.7, 0.0),
		center + Vector2(0.0, r),
		center + Vector2(-r * 0.7, 0.0),
	])
	p.color = col
	return p

func _glow_ring(rect: Rect2, col: Color) -> Panel:
	var ring := Panel.new()
	ring.position = rect.position
	ring.size = rect.size
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	st.border_color = col
	st.set_border_width_all(2)
	st.set_corner_radius_all(int(minf(rect.size.x, rect.size.y) * 0.5))  # V91: круглое свечение под медальон
	st.shadow_color = Color(col.r, col.g, col.b, 0.55)
	st.shadow_size = 12
	ring.add_theme_stylebox_override("panel", st)
	return ring

func _make_card(vid: String, v: Dictionary, idx: int, animate: bool) -> Control:
	var ui: Variant = _ornate()
	var svc: Variant = _hall()
	var avail: bool = bool(svc.vow_available(vid))
	var rank: int = int(svc.vow_rank(vid))
	var max_rank: int = int(v.get("max", 1))
	var name_s: String = str(v.get("name", vid))
	var per: int = int(v.get("per", 0))
	var desc: String = str(v.get("desc", "")).replace("%d", str(per))
	var base_col: Color = GOLD if avail else MUTED
	var frame_col: Color = GOLD if rank > 0 else (LAZUR if avail else GOLD_DIM)
	var base_mod: Color = Color(1.0, 1.0, 1.0, 1.0) if avail else Color(0.72, 0.72, 0.78, 0.8)

	var card := Control.new()
	card.name = "Vow_" + vid
	card.custom_minimum_size = CARD_SIZE
	card.size = CARD_SIZE
	card.pivot_offset = CARD_SIZE * 0.5
	card.mouse_filter = Control.MOUSE_FILTER_PASS

	var bg: Control = ui.make_panel(Rect2(Vector2.ZERO, CARD_SIZE), frame_col, Color(0.018, 0.012, 0.040, 0.90))
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bg)

	# V91: у рисованного медальона своя круглая рамка — квадратную подложку не рисуем.
	var has_art: bool = ResourceLoader.exists("res://assets/ui/vows/vow_%s.png" % vid)
	if not has_art:
		var icon_frame: Control = ui.make_panel(Rect2(16.0, 24.0, 120.0, 120.0), frame_col, Color(0.04, 0.03, 0.08, 0.95))
		icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon_frame)
	if rank > 0 and avail:
		var ring: Panel = _glow_ring(Rect2(18.0, 26.0, 116.0, 116.0), GOLD)
		card.add_child(ring)
		var pulse: Tween = ring.create_tween()
		pulse.set_loops()
		pulse.tween_property(ring, "modulate:a", 0.45, 1.2).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(ring, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)

	# V90: рисованные медальоны обетов (assets/ui/vows/vow_<id>.png); запасной путь — процедурная иконка.
	var icon_tex: Texture2D = null
	var drawn: bool = false
	var vow_path: String = "res://assets/ui/vows/vow_%s.png" % vid
	if ResourceLoader.exists(vow_path):
		icon_tex = load(vow_path) as Texture2D
		drawn = icon_tex != null
	if icon_tex == null:
		icon_tex = _game.make_game_icon_art(name_s, "talent", base_col, vid)
	if icon_tex != null:
		# V92: медальон уменьшаем масштабом внутри обрезающего держателя —
		# так размер не зависит от порядка свойств TextureRect и за кружок не выходит.
		var d: float = 116.0 if drawn else 104.0
		var holder := Control.new()
		holder.position = Vector2(76.0, 84.0) - Vector2(d, d) * 0.5
		holder.size = Vector2(d, d)
		holder.custom_minimum_size = Vector2(d, d)
		holder.clip_contents = true
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.position = Vector2.ZERO
		var tsz: Vector2 = Vector2(maxf(1.0, float(icon_tex.get_width())), maxf(1.0, float(icon_tex.get_height())))
		tr.scale = Vector2(d / tsz.x, d / tsz.y)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not avail:
			tr.modulate = Color(0.35, 0.35, 0.4, 1.0)
		holder.add_child(tr)
		card.add_child(holder)
	if not avail:
		var shade := ColorRect.new()
		shade.color = Color(0.02, 0.01, 0.05, 0.78)
		shade.position = Vector2(16.0, 110.0)
		shade.size = Vector2(120.0, 28.0)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(shade)
		card.add_child(ui.make_title("ЗАКРЫТО", 16, MUTED, Rect2(16.0, 110.0, 120.0, 28.0)))

	card.add_child(ui.make_title(name_s, 24, base_col, Rect2(152.0, 12.0, 264.0, 34.0), HORIZONTAL_ALIGNMENT_LEFT))
	card.add_child(ui.make_text(desc, 16, TEXT if avail else MUTED, Rect2(152.0, 50.0, 412.0, 68.0), HORIZONTAL_ALIGNMENT_LEFT, true))

	if not avail:
		card.add_child(ui.make_text("Откроется в Зале предков", 18, MUTED, Rect2(152.0, 126.0, 410.0, 28.0)))
	else:
		var info: Dictionary = svc.vow_echo_info(vid, rank)
		var total: float = float(info.get("total_pct", 0.0))
		var next_pct: float = float(info.get("next_pct", 0.0))

		var badge_bg: Control = ui.make_panel(Rect2(428.0, 10.0, 140.0, 36.0), GOLD, Color(0.06, 0.04, 0.02, 0.92))
		badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(badge_bg)
		card.add_child(ui.make_title("+%s%% Эха" % _pct(total), 19, GOLD, Rect2(428.0, 10.0, 140.0, 36.0)))
		if rank < max_rank:
			card.add_child(ui.make_text("след.: +%s%%" % _pct(next_pct), 15, MUTED, Rect2(424.0, 132.0, 146.0, 22.0), HORIZONTAL_ALIGNMENT_CENTER))

		for k in range(max_rank):
			var c: Vector2 = Vector2(156.0 + PIP_R + float(k) * PIP_STEP, 142.0)
			if k < rank:
				var halo: Polygon2D = _diamond(c, PIP_R + 6.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.25))
				card.add_child(halo)
				card.add_child(_diamond(c, PIP_R, GOLD))
			else:
				card.add_child(_diamond(c, PIP_R, Color(0.22, 0.17, 0.12, 0.9)))

		var minus_btn: Button = ui.make_button("−", Rect2(258.0, 124.0, 40.0, 36.0), LAZUR, 24)
		minus_btn.disabled = rank <= 0
		minus_btn.pressed.connect(_on_step.bind(vid, rank - 1, false))
		card.add_child(minus_btn)
		card.add_child(ui.make_title("%d / %d" % [rank, max_rank], 20, GOLD, Rect2(300.0, 124.0, 64.0, 36.0)))
		var plus_btn: Button = ui.make_button("+", Rect2(366.0, 124.0, 40.0, 36.0), LAZUR, 24)
		plus_btn.disabled = rank >= max_rank
		plus_btn.pressed.connect(_on_step.bind(vid, rank + 1, true))
		card.add_child(plus_btn)

	if animate:
		var delay: float = float(mini(idx, 20)) * 0.035
		card.scale = Vector2(0.94, 0.94)
		card.modulate = Color(base_mod.r, base_mod.g, base_mod.b, 0.0)
		var tw: Tween = card.create_tween()
		tw.set_parallel(true)
		tw.tween_property(card, "modulate", base_mod, 0.35).set_delay(delay)
		tw.tween_property(card, "scale", Vector2.ONE, 0.4).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		card.modulate = base_mod
	return card

func _flash(card: Control) -> void:
	var fr := Panel.new()
	fr.position = Vector2.ZERO
	fr.size = CARD_SIZE
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.95, 0.8, 0.12)
	st.border_color = GOLD
	st.set_border_width_all(3)
	st.set_corner_radius_all(6)
	fr.add_theme_stylebox_override("panel", st)
	card.add_child(fr)
	var tw: Tween = fr.create_tween()
	tw.tween_property(fr, "modulate:a", 0.0, 0.35).from(1.0)
	tw.tween_callback(fr.queue_free)

func _pct(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return "%d" % int(roundf(v))
	return "%.1f" % v

# ------------------------------------------------------------------ сводка «ДОГОВОР»

func _build_summary() -> void:
	var ui: Variant = _ornate()
	var svc: Variant = _hall()
	_summary.add_child(ui.make_panel(Rect2(Vector2.ZERO, SUMMARY_SIZE), GOLD, Color(0.012, 0.009, 0.030, 0.90)))
	_summary.add_child(ui.make_title("ДОГОВОР", 40, GOLD, Rect2(0.0, 18.0, 560.0, 52.0)))
	ui.add_rule(_summary, Vector2(280.0, 80.0), 420.0, GOLD)

	var heat_v: int = int(svc.heat())
	var cap: int = maxi(1, int(svc.heat_cap()))
	_summary.add_child(ui.make_title("ТЯЖЕСТЬ", 20, MUTED, Rect2(0.0, 98.0, 560.0, 30.0)))
	_summary.add_child(ui.make_title("%d / %d" % [heat_v, int(svc.heat_cap())], 60, TEXT, Rect2(0.0, 126.0, 560.0, 78.0)))
	var ratio: float = clampf(float(heat_v) / float(cap), 0.0, 1.0)
	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(40.0, 214.0)
	bar_bg.size = Vector2(480.0, 20.0)
	bar_bg.color = Color(0.10, 0.08, 0.12, 1.0)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summary.add_child(bar_bg)
	var bar_fill := ColorRect.new()
	bar_fill.position = Vector2(40.0, 214.0)
	bar_fill.size = Vector2(480.0 * ratio, 20.0)
	bar_fill.color = EMBER if ratio > 0.85 else GOLD
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summary.add_child(bar_fill)

	var echo: float = 0.0
	if svc.has_method("echo_total_pct"):
		echo = float(svc.echo_total_pct())
	_summary.add_child(ui.make_title("ЭХО ПРЕДКОВ +%s%%" % _pct(echo), 40, GOLD, Rect2(0.0, 252.0, 560.0, 56.0)))
	_summary.add_child(ui.make_text("Чем выше ранг обета, тем больше прибавка: низкие ранги дают мало, высокие — много.", 18, TEXT, Rect2(40.0, 318.0, 480.0, 70.0), HORIZONTAL_ALIGNMENT_CENTER, true))

	_summary.add_child(ui.make_title("КРИВАЯ РАНГОВ", 20, MUTED, Rect2(0.0, 404.0, 560.0, 28.0)))
	var arr: Array = Content.ECHO_RANK_CURVE
	if not arr.is_empty():
		var max_w: float = 0.0001
		for w in arr:
			max_w = maxf(max_w, float(w))
		for i in range(arr.size()):
			var y: float = 444.0 + float(i) * 52.0
			var wv: float = float(arr[i])
			_summary.add_child(ui.make_text("Ранг %d" % (i + 1), 20, TEXT, Rect2(40.0, y, 120.0, 32.0)))
			var rbg := ColorRect.new()
			rbg.position = Vector2(170.0, y + 8.0)
			rbg.size = Vector2(250.0, 16.0)
			rbg.color = Color(0.10, 0.08, 0.12, 1.0)
			rbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_summary.add_child(rbg)
			var rfill := ColorRect.new()
			rfill.position = Vector2(170.0, y + 8.0)
			rfill.size = Vector2(250.0 * wv / max_w, 16.0)
			rfill.color = GOLD
			rfill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_summary.add_child(rfill)
			_summary.add_child(ui.make_text("×%.2f" % wv, 20, GOLD, Rect2(430.0, y, 90.0, 32.0), HORIZONTAL_ALIGNMENT_RIGHT))
	else:
		_summary.add_child(ui.make_text("Кривая рангов не найдена в данных (ECHO_RANK_CURVE).", 18, RED, Rect2(40.0, 444.0, 480.0, 50.0), HORIZONTAL_ALIGNMENT_LEFT, true))

	var best: int = 0
	var st: Dictionary = svc.state()
	best = int(st.get("heat_best", 0))
	_summary.add_child(ui.make_title("Лучшая тяжесть: %d" % best, 20, MUTED, Rect2(0.0, 728.0, 560.0, 30.0)))
	_summary.add_child(ui.make_text("Обеты меняются только в главном меню.", 16, MUTED, Rect2(0.0, 760.0, 560.0, 24.0), HORIZONTAL_ALIGNMENT_CENTER))

# ------------------------------------------------------------------ действия

func _on_step(vid: String, new_rank: int, is_plus: bool) -> void:
	var svc: Variant = _hall()
	var err: String = str(svc.set_vow(vid, new_rank))
	if err != "":
		_show_error(err)
		return
	_show_error("")
	_rebuild()
	if is_plus and _cards.has(vid):
		_flash(_cards[vid] as Control)

func _on_clear_all() -> void:
	var svc: Variant = _hall()
	svc.clear_vows()
	_show_error("")
	_rebuild()

func _on_no_vows() -> void:
	var svc: Variant = _hall()
	svc.clear_vows()
	_close(true)

func _on_accept() -> void:
	_close(true)

func _on_back_menu() -> void:
	_close(false)
	_game._return_to_title_preserve_progress()
