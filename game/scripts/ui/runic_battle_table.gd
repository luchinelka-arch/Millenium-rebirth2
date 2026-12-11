extends "res://node_2d.gd"
## Layout adapter: keep combat, targeting, shop transactions and shortcuts on the original facade.
const LETTERS = preload("res://assets/fonts/CormorantSC-Bold.ttf")
const BRASS = Color("bd995d")
const VELLUM = Color("ffe5ab")
var merchant_receipt_armed := false
var rail: Panel

func _ink(colour: Color, bright := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("211b25", 0.94) if bright else Color("120e18", 0.88)
	box.border_color = colour
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.shadow_size = 5 if bright else 2
	box.shadow_color = Color(colour, 0.24)
	return box

func _filigree(host: Control, margin: int) -> void:
	if host.has_node("RunicFiligree"): return
	var border := NinePatchRect.new()
	border.name = "RunicFiligree"
	border.texture = UI_PANEL_FRAME_LIGHT_ART
	border.draw_center = false
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: border.set_patch_margin(side, margin)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(border)
	border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	border.modulate = Color("e6c99b", 0.7)
	host.move_child(border, 0)

func _inscription(button: Button, caption: String, font_size: int) -> void:
	button.text = caption
	button.add_theme_font_override("font", LETTERS)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", VELLUM)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("948879"))
	button.add_theme_color_override("font_outline_color", Color("241521"))
	button.add_theme_constant_override("outline_size", 3)
	button.add_theme_stylebox_override("normal", _ink(BRASS))
	button.add_theme_stylebox_override("hover", _ink(VELLUM, true))
	button.add_theme_stylebox_override("focus", _ink(VELLUM, true))
	button.add_theme_stylebox_override("pressed", _ink(Color("886640")))
	button.add_theme_stylebox_override("disabled", _ink(Color("514755")))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_filigree(button, 12)

func build_ui() -> void:
	super.build_ui()
	_inscription(end_btn, "Завершить ход", 29)
	_filigree(player_stats_panel, 14)
	_filigree(energy_panel, 10)
	var nameplate := player_stats_panel.get_node_or_null("RuniBattleName") as Label
	if nameplate:
		nameplate.add_theme_font_override("font", LETTERS)
		nameplate.add_theme_color_override("font_color", VELLUM)
		nameplate.add_theme_font_size_override("font_size", 18)
	if not battle_nav_buttons.is_empty():
		var first := battle_nav_buttons[0] as Button
		rail = Panel.new()
		rail.name = "NavigationFrieze"
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rail.show_behind_parent = true
		rail.add_theme_stylebox_override("panel", _ink(BRASS))
		first.add_child(rail)
		_filigree(rail, 12)
	_layout_table()

func _layout_table() -> void:
	if not is_instance_valid(end_btn) or not is_instance_valid(hand_box): return
	var wing := clampf(VW * 0.155, 220.0, 286.0)
	var inset := 24.0
	var dock_bottom := VH - 108.0
	end_btn.size = Vector2(wing - inset * 1.5, 64)
	end_btn.position = Vector2(VW - end_btn.size.x - inset, dock_bottom - 72.0)
	hand_box.position.x = wing
	hand_box.size.x = maxf(320, VW - wing * 2.0)
	if is_instance_valid(rail) and not battle_nav_buttons.is_empty():
		var first := battle_nav_buttons.front() as Button
		var last := battle_nav_buttons.back() as Button
		rail.position = Vector2(-9, -6)
		rail.size = Vector2(last.position.x - first.position.x + last.size.x + 18, first.size.y + 12)
	if is_instance_valid(player_stats_panel):
		player_stats_panel.scale = Vector2.ONE * clampf(VW / 2000.0, 0.76, 0.93)
		player_stats_panel.position = Vector2(maxf(inset, VW * 0.24 - player_stats_panel.size.x * player_stats_panel.scale.x * 0.5), maxf(142.0, _battle_ground_y() - 335.0))
	_sync_crystals()

func _refresh_window_canvas_metrics() -> void:
	super._refresh_window_canvas_metrics()
	_layout_table()

func _sync_crystals() -> void:
	if not is_instance_valid(energy_panel) or not is_instance_valid(energy_orb) or not is_instance_valid(energy_label): return
	var slots := maxi(1, maxi(energy, _energy_capacity()))
	var cols := mini(6, slots)
	var rows := ceili(float(slots) / cols)
	var step := minf(26, maxf(1.0, (VH - 390.0) / rows))
	var plate := Vector2(maxf(148, cols * 26 + 22), 41 + rows * step)
	energy_panel.size = plate
	energy_panel.position = Vector2(24, VH - 199 - plate.y)
	energy_label.size.x = plate.x - 14
	while energy_pips.size() < slots:
		var pip := Sprite2D.new()
		pip.texture = energy_orb.texture
		pip.texture_filter = energy_orb.texture_filter
		energy_panel.add_child(pip)
		energy_pips.append(pip)
	while energy_pips.size() > slots:
		var extra: Sprite2D = energy_pips.pop_back()
		extra.hide()
		extra.queue_free()
	for i in range(slots):
		var pip: Sprite2D = energy_pips[i]
		var width := mini(cols, slots - floori(float(i) / cols) * cols) * 26
		pip.position = Vector2((plate.x - width) * 0.5 + 13 + (i % cols) * 26, 34 + (floori(float(i) / cols) + 0.5) * step)
		if pip.texture:
			pip.scale = Vector2.ONE * (minf(23, step - 0.2) / maxf(pip.texture.get_width(), pip.texture.get_height()))
		pip.modulate = Color.WHITE if i < energy else Color("63546e", 0.66)
	for i in range(4):
		var gem := energy_panel.get_node_or_null("RuneFrameCornerGem_%d" % i) as Polygon2D
		if gem: gem.position = Vector2(plate.x - 7 if i % 2 else 7.0, plate.y - 7 if i >= 2 else 7.0)

func update_ui() -> void:
	super.update_ui()
	_sync_crystals()
	for foe in enemies:
		var badge = foe.get("intent_badge")
		if not is_instance_valid(badge): continue
		var icon := badge.get_node_or_null("Icon") as TextureRect
		if icon and icon.texture == intent_tex_attack and icon.modulate == Color.WHITE: icon.texture = HUD_SWORD_ART

func _build_enemy_visuals() -> void:
	super._build_enemy_visuals()
	for foe in enemies:
		var badge = foe.get("intent_badge")
		if not is_instance_valid(badge): continue
		badge.position.x = -44
		badge.size = Vector2(88, 40)
		var plaque := Panel.new()
		plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaque.add_theme_stylebox_override("panel", _ink(BRASS))
		badge.add_child(plaque)
		badge.move_child(plaque, 0)
		plaque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_filigree(plaque, 8)
		var icon := badge.get_node_or_null("Icon") as TextureRect
		var num := badge.get_node_or_null("Num") as Label
		if icon: icon.position = Vector2(6, 3)
		if num:
			num.position.x = 40
			num.size.x = 43
			num.add_theme_font_size_override("font_size", 16)

func show_shop_room(is_reroll := false) -> void:
	var bought_now := is_reroll and merchant_receipt_armed and shop_heal_bought
	super.show_shop_room(is_reroll)
	merchant_receipt_armed = not shop_heal_bought
	if not is_instance_valid(settings_panel): return
	for child in settings_panel.get_children():
		if not child is Button: continue
		var amount: Label
		var price: Label
		var coin: TextureRect
		for part in child.get_children():
			if part is Label and part.text == "+20": amount = part
			if part is Label and part.text == "35": price = part
			if part is TextureRect and part.texture == CUSTOM_COIN_ART: coin = part
		if not amount or not price or not coin: continue
		var shop_button := child as Button
		for part in shop_button.get_children():
			if part is TextureRect and part != coin: part.hide()
		_inscription(shop_button, "", 18)
		amount.text = "Восстановить 20 HP"
		amount.position = Vector2(6, 3)
		amount.size = Vector2(shop_button.size.x - 12, 27)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.add_theme_font_override("font", LETTERS)
		amount.add_theme_font_size_override("font_size", 17)
		amount.add_theme_color_override("font_color", VELLUM)
		coin.position = Vector2(54, 30)
		coin.custom_minimum_size = Vector2(17, 17)
		coin.size = Vector2(17, 17)
		price.position = Vector2(77, 27)
		price.size = Vector2(35, 23)
		price.add_theme_font_size_override("font_size", 14)
		shop_button.tooltip_text = "Лечение куплено" if shop_heal_bought else ("Здоровье полное" if player_hp >= player_max_hp else "Восстановить до 20 HP за 35 золота")
		if shop_button.disabled: shop_button.modulate = Color("a69c99")
		if bought_now:
			var flash := shop_button.create_tween()
			shop_button.modulate = Color("e4ffcd")
			flash.tween_property(shop_button, "modulate", Color("a69c99"), 0.6)
		break
