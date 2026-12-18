extends "res://scripts/core/game_module_base.gd"

## Орнаментные надписи вместо плоских кнопок (стиль титульного экрана):
## шрифт Cormorant SC, обводка, тонкая линия-подчёркивание и ромбы-руны по бокам, подсветка при наведении.

const AUTO_ACCENT := Color("c9b3f0")

var _font_cache: Font = null
var _auto_installed: bool = false

func font() -> Font:
	if _font_cache == null:
		var path: String = str(_game.TITLE_MENU_FONT_PATH)
		if ResourceLoader.exists(path):
			_font_cache = load(path) as Font
	return _font_cache

# ------------------------------------------------------------------ кнопки

func style_button(btn: Button, accent: Color = AUTO_ACCENT, font_size: int = 0) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var tint: Color = accent.lerp(Color("f0e2c0"), 0.42)
	var empty := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(state_name, empty)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var f: Font = font()
	if f != null:
		btn.add_theme_font_override("font", f)
	var size_value: int = font_size
	if size_value <= 0:
		size_value = btn.get_theme_font_size("font_size")
		if size_value <= 0:
			size_value = 16
		if not btn.has_meta("ornate_done"):
			size_value += 2
		size_value = maxi(size_value, 17)
	btn.add_theme_font_size_override("font_size", size_value)
	btn.add_theme_color_override("font_color", tint)
	btn.add_theme_color_override("font_hover_color", tint.lightened(0.28))
	btn.add_theme_color_override("font_pressed_color", Color("fff0d4"))
	btn.add_theme_color_override("font_hover_pressed_color", Color("fff0d4"))
	btn.add_theme_color_override("font_focus_color", tint.lightened(0.18))
	btn.add_theme_color_override("font_disabled_color", Color("77708a"))
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.07, 0.95))
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_color_override("icon_normal_color", tint)
	if btn.has_meta("ornate_done"):
		_recolor(btn, tint)
		return
	btn.set_meta("ornate_done", true)
	btn.set_meta("ornate_tint", tint)
	btn.clip_contents = false

	var rule := ColorRect.new()
	rule.name = "OrnateRule"
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = Color(tint.r, tint.g, tint.b, 0.34)
	rule.anchor_left = 0.10
	rule.anchor_right = 0.90
	rule.anchor_top = 1.0
	rule.anchor_bottom = 1.0
	rule.offset_top = -3.0
	rule.offset_bottom = -2.0
	btn.add_child(rule)

	var gem_l := _make_gem(tint, 5.0)
	gem_l.name = "OrnateGemL"
	btn.add_child(gem_l)
	var gem_r := _make_gem(tint, 5.0)
	gem_r.name = "OrnateGemR"
	btn.add_child(gem_r)
	_place_gems(btn)
	if not btn.resized.is_connected(_place_gems.bind(btn)):
		btn.resized.connect(_place_gems.bind(btn))
	btn.mouse_entered.connect(_set_hover.bind(btn, true))
	btn.mouse_exited.connect(_set_hover.bind(btn, false))
	btn.focus_entered.connect(_set_hover.bind(btn, true))
	btn.focus_exited.connect(_set_hover.bind(btn, false))
	btn.button_down.connect(_set_press.bind(btn, true))
	btn.button_up.connect(_set_press.bind(btn, false))

func _recolor(btn: Button, tint: Color) -> void:
	btn.set_meta("ornate_tint", tint)
	var rule := btn.get_node_or_null("OrnateRule") as ColorRect
	if rule != null:
		rule.color = Color(tint.r, tint.g, tint.b, 0.34)
	for gem_name in ["OrnateGemL", "OrnateGemR"]:
		var gem := btn.get_node_or_null(gem_name) as Polygon2D
		if gem != null:
			gem.color = tint

func _make_gem(tint: Color, radius: float) -> Polygon2D:
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([Vector2(0, -radius), Vector2(radius, 0), Vector2(0, radius), Vector2(-radius, 0)])
	gem.color = tint
	gem.modulate.a = 0.42
	return gem

func _place_gems(btn: Button) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var gem_l := btn.get_node_or_null("OrnateGemL") as Polygon2D
	var gem_r := btn.get_node_or_null("OrnateGemR") as Polygon2D
	if gem_l == null or gem_r == null:
		return
	var y: float = btn.size.y * 0.5
	gem_l.position = Vector2(9.0, y)
	gem_r.position = Vector2(maxf(18.0, btn.size.x - 9.0), y)

func _set_hover(btn: Button, active: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var disabled: bool = btn.disabled
	var rule := btn.get_node_or_null("OrnateRule") as ColorRect
	var gem_l := btn.get_node_or_null("OrnateGemL") as Polygon2D
	var gem_r := btn.get_node_or_null("OrnateGemR") as Polygon2D
	var on: bool = active and not disabled
	var tw := btn.create_tween()
	tw.set_parallel(true)
	if rule != null:
		tw.tween_property(rule, "modulate:a", 2.6 if on else 1.0, 0.14)
	for gem in [gem_l, gem_r]:
		if gem != null:
			tw.tween_property(gem, "modulate:a", 1.0 if on else 0.42, 0.14)
			tw.tween_property(gem, "scale", Vector2(1.45, 1.45) if on else Vector2.ONE, 0.14)

func _set_press(btn: Button, down: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var tint: Color = btn.get_meta("ornate_tint", AUTO_ACCENT)
	var rule := btn.get_node_or_null("OrnateRule") as ColorRect
	if rule != null:
		rule.color = Color(1.0, 0.94, 0.8, 0.95) if down else Color(tint.r, tint.g, tint.b, 0.34)

func make_button(text_value: String, rect: Rect2, accent: Color = AUTO_ACCENT, font_size: int = 22) -> Button:
	var btn := Button.new()
	btn.text = text_value
	btn.position = rect.position
	btn.size = rect.size
	btn.custom_minimum_size = rect.size
	btn.flat = true
	# V90: длинная подпись уменьшается, чтобы не вылезать за кнопку (место под ромбы — по 26 px с боков).
	var fitted: int = fit_font_size(text_value, font(), font_size, Vector2(rect.size.x - 52.0, rect.size.y), false)
	style_button(btn, accent, fitted)
	if _game.has_method("_attach_runi_button_feedback"):
		_game._attach_runi_button_feedback(btn)
	return btn

# ------------------------------------------------------------------ надписи и орнаменты

func make_title(text_value: String, font_size: int, color: Color, rect: Rect2, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	if text_value == "СПУТНИКИ РУНИ": preload("res://scripts/ui/runi_gothic_kit.gd").crest(label,"companions",Vector2(40,6))
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	label.text = text_value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = font()
	if f != null:
		label.add_theme_font_override("font", f)
	var fitted: int = fit_font_size(text_value, f, font_size, rect.size, false)
	label.add_theme_font_size_override("font_size", fitted)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.07, 0.95))
	label.add_theme_constant_override("outline_size", maxi(3, int(fitted / 7)))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.clip_text = true
	return label

func make_text(text_value: String, font_size: int, color: Color, rect: Rect2, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var label := Label.new()
	# V91: перенос и обрезка включаются ДО задания размера — иначе Godot растягивает метку
	# на всю длину строки и текст вылезает за карточку (выбор предка, спутники, лавки).
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	label.text = text_value
	label.position = rect.position
	label.size = rect.size
	label.custom_minimum_size = Vector2(rect.size.x, 0.0)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP if wrap else VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fitted: int = fit_font_size(text_value, label.get_theme_default_font(), font_size, rect.size, wrap)
	label.add_theme_font_size_override("font_size", fitted)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.07, 0.9))
	label.add_theme_constant_override("outline_size", 3)
	label.size = rect.size
	return label

## V90: подбор размера шрифта, чтобы текст целиком помещался в свой блок.
## Однострочный — по ширине (и высоте строки), с переносом — по высоте абзаца.
## Шрифт уменьшается не больше чем до 60% от заданного (минимум 11 px).
func fit_font_size(text_value: String, f: Font, font_size: int, box: Vector2, wrap: bool) -> int:
	if f == null:
		f = ThemeDB.fallback_font
	if f == null or text_value == "" or box.x <= 4.0 or box.y <= 4.0:
		return font_size
	var min_size: int = maxi(11, int(round(float(font_size) * 0.6)))
	var sz: int = font_size
	var avail_w: float = box.x - 6.0
	while sz > min_size:
		if wrap:
			var h: float = f.get_multiline_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, avail_w, sz, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
			if h <= box.y + 2.0:
				break
		else:
			var widest: float = 0.0
			var lines: PackedStringArray = text_value.split("\n")
			for ln in lines:
				widest = maxf(widest, f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
			var tall: float = f.get_height(sz) * float(lines.size())
			if widest <= avail_w and tall <= box.y + 4.0:
				break
		sz -= 1
	return sz

func add_rule(parent: Control, center: Vector2, width: float, color: Color) -> Control:
	## Орнаментная черта: линия с ромбом в центре и двумя малыми ромбами по краям.
	var holder := Control.new()
	holder.name = "OrnateRuleBar"
	holder.position = center - Vector2(width * 0.5, 0.0)
	holder.size = Vector2(width, 2.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var half: float = width * 0.5
	for side in [-1.0, 1.0]:
		var line := ColorRect.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.color = Color(color.r, color.g, color.b, 0.55)
		line.size = Vector2(half - 26.0, 1.0)
		line.position = Vector2(0.0 if side < 0.0 else half + 26.0, 0.0)
		holder.add_child(line)
		var small := _make_gem(color, 4.0)
		small.modulate.a = 0.8
		small.position = Vector2(half + side * 18.0, 0.5)
		holder.add_child(small)
	var big := _make_gem(color, 8.0)
	big.modulate.a = 1.0
	big.position = Vector2(half, 0.5)
	holder.add_child(big)
	parent.add_child(holder)
	return holder

func make_panel(rect: Rect2, border: Color, fill: Color = Color(0.020, 0.014, 0.045, 0.88)) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = Color(border.r, border.g, border.b, 0.62)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 10
	panel.add_theme_stylebox_override("panel", st)
	return panel

# ------------------------------------------------------------------ автоматическая замена «голых» кнопок

func install_auto_style() -> void:
	if _auto_installed or _game == null:
		return
	var tree: SceneTree = _game.get_tree()
	if tree == null:
		return
	_auto_installed = true
	tree.node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node is Button and node.get_class() == "Button":
		call_deferred("_auto_style", node)

func _auto_style(btn: Button) -> void:
	# Трогаем только обычные кнопки без собственного оформления, иконок и пустого текста.
	if btn == null or not is_instance_valid(btn):
		return
	if btn.has_meta("ornate_done") or btn.has_meta("runi_keep_legacy_skin"):
		return
	if btn.flat or btn.icon != null or btn.toggle_mode:
		return
	if btn.text.strip_edges() == "" or btn.get_child_count() > 0:
		return
	if btn.has_theme_stylebox_override("normal"):
		return
	style_button(btn, AUTO_ACCENT)
