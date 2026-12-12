extends "res://node_2d.gd"
## V73 «Рунный стол»: боевой экран в духе Slay the Spire.
## Герой слева, враги справа, карты по центру снизу, энергия кристаллами,
## «Завершить ход» — надпись титульным шрифтом, справа рейка врагов для выбора цели.
## Значки намерений берутся из атласа, собранного из готового арта игры.
const LETTERS = preload("res://assets/fonts/CormorantSC-Bold.ttf")
const BRASS = Color("bd995d")
const VELLUM = Color("ffe5ab")
const RAIL_MAX_ROWS = 5
## Атлас намерений: шесть плиток 128×128 в один ряд.
const INTENT_ATLAS = "res://assets/ui/v70/intent_atlas.png"
const INTENT_TILE = 128
const INTENT_ORDER = ["attack", "block", "buff", "debuff", "heal", "special"]

var merchant_receipt_armed := false
var rail: Panel
var enemy_rail: Panel
var enemy_rail_rows: Array = []
var intent_icons := {}
var _rail_signature := ""

# ---------------------------------------------------------------- стили

func _ink(colour: Color, bright := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("211b25", 0.94) if bright else Color("120e18", 0.88)
	box.border_color = colour
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.shadow_size = 5 if bright else 2
	box.shadow_color = Color(colour, 0.24)
	return box

func _clear_box() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()

func _tex(file_name: String) -> Texture2D:
	var path := "res://assets/ui/v70/" + file_name
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load(path) == OK:
			return ImageTexture.create_from_image(img)
	return null

## Нарезка атласа: каждая плитка — отдельная текстура с областью atlas.
func _load_icons() -> void:
	intent_icons.clear()
	var atlas := _tex("intent_atlas.png")
	if atlas == null:
		return
	for i in range(INTENT_ORDER.size()):
		var piece := AtlasTexture.new()
		piece.atlas = atlas
		piece.region = Rect2(i * INTENT_TILE, 0, INTENT_TILE, INTENT_TILE)
		intent_icons[INTENT_ORDER[i]] = piece

func _filigree(host: Control, margin: int) -> void:
	if host == null or not is_instance_valid(host) or host.has_node("RunicFiligree"):
		return
	var border := NinePatchRect.new()
	border.name = "RunicFiligree"
	border.texture = UI_PANEL_FRAME_LIGHT_ART
	border.draw_center = false
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		border.set_patch_margin(side, margin)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(border)
	border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	border.modulate = Color("e6c99b", 0.7)
	host.move_child(border, 0)

## Надпись на плашке — для покупки лечения в магазине.
func _inscription(button: Button, caption: String, font_size: int) -> void:
	if button == null or not is_instance_valid(button):
		return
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

## Свободная надпись без рамки: только текст титульным шрифтом и золотой росчерк под ним.
func _caption(button: Button, caption: String, font_size: int, underline := true) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.text = caption
	button.add_theme_font_override("font", LETTERS)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", VELLUM)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", BRASS)
	button.add_theme_color_override("font_disabled_color", Color("948879"))
	button.add_theme_color_override("font_outline_color", Color("241521"))
	button.add_theme_constant_override("outline_size", 4)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, _clear_box())
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.set_meta("is_caption", true)
	if not underline or button.has_node("RunicFlourish"):
		return
	var flourish := ColorRect.new()
	flourish.name = "RunicFlourish"
	flourish.color = Color(BRASS.r, BRASS.g, BRASS.b, 0.85)
	flourish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(flourish)
	button.set_meta("flourish", flourish)

# ---------------------------------------------------------------- сборка

func build_ui() -> void:
	super.build_ui()
	_load_icons()
	# Главное действие боя — свободная надпись, а не плашка.
	_caption(end_btn, "Завершить ход", 40)
	_filigree(player_stats_panel, 14)
	_filigree(energy_panel, 10)
	var nameplate := player_stats_panel.get_node_or_null("RuniBattleName") as Label
	if nameplate:
		nameplate.add_theme_font_override("font", LETTERS)
		nameplate.add_theme_color_override("font_color", VELLUM)
		nameplate.add_theme_font_size_override("font_size", 20)
	if not battle_nav_buttons.is_empty():
		var first := battle_nav_buttons[0] as Button
		rail = Panel.new()
		rail.name = "NavigationFrieze"
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rail.show_behind_parent = true
		rail.add_theme_stylebox_override("panel", _ink(BRASS))
		first.add_child(rail)
		_filigree(rail, 12)
		_polish_nav_icons()
	_build_enemy_rail()
	_layout_table()

## Иконки верхней панели остаются штатные, подписи клавиш — тоже.
## Белые точки вокруг иконок — это не подписи клавиш, а грубая выборка пикселя:
## картинка около 200 точек рисуется в 44, и «ближайший пиксель» выхватывает
## случайные блики — отсюда рваные края и мусор вокруг иконки.
## Лечится сглаживанием с мип-уровнями: они дают чистый контур при уменьшении.
func _nav_texture(path: String) -> Texture2D:
	if path == "":
		return null
	var img := Image.new()
	if img.load(path) != OK:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _polish_nav_icons() -> void:
	for i in range(battle_nav_buttons.size()):
		var button := battle_nav_buttons[i] as Button
		if button == null or not is_instance_valid(button):
			continue
		var icon := button.get_node_or_null("NavigationIcon") as TextureRect
		if icon == null or icon.texture == null:
			continue
		var sharp := _nav_texture(icon.texture.resource_path)
		if sharp != null:
			icon.texture = sharp
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _layout_table() -> void:
	if not is_instance_valid(end_btn) or not is_instance_valid(hand_box):
		return
	var wing := clampf(VW * 0.155, 220.0, 286.0)
	var inset := 24.0
	# Надпись конца хода — справа снизу, над счётчиком сброса и в стороне от веера карт.
	end_btn.size = Vector2(324, 62)
	end_btn.position = Vector2(VW - end_btn.size.x - 28.0, VH - 182.0)
	var flourish = end_btn.get_meta("flourish", null)
	if flourish != null and is_instance_valid(flourish):
		flourish.position = Vector2(end_btn.size.x * 0.14, end_btn.size.y - 8.0)
		flourish.size = Vector2(end_btn.size.x * 0.72, 2.0)
	hand_box.position.x = wing
	hand_box.size.x = maxf(320, VW - wing * 2.0)
	if is_instance_valid(rail) and not battle_nav_buttons.is_empty():
		var first := battle_nav_buttons.front() as Button
		var last := battle_nav_buttons.back() as Button
		rail.position = Vector2(-9, -6)
		rail.size = Vector2(last.position.x - first.position.x + last.size.x + 18, first.size.y + 12)
	if is_instance_valid(player_stats_panel):
		player_stats_panel.scale = Vector2.ONE * clampf(VW / 2000.0, 0.76, 0.93)
		player_stats_panel.position = Vector2(
			maxf(inset, VW * 0.24 - player_stats_panel.size.x * player_stats_panel.scale.x * 0.5),
			maxf(142.0, _battle_ground_y() - 335.0))
	_layout_enemy_rail()
	_sync_crystals()

func _refresh_window_canvas_metrics() -> void:
	super._refresh_window_canvas_metrics()
	_layout_table()

# ---------------------------------------------------------------- энергия

func _sync_crystals() -> void:
	if not is_instance_valid(energy_panel) or not is_instance_valid(energy_orb) or not is_instance_valid(energy_label):
		return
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
		if gem:
			gem.position = Vector2(plate.x - 7 if i % 2 else 7.0, plate.y - 7 if i >= 2 else 7.0)

# ---------------------------------------------------------------- намерения

func _intent_kind(foe: Dictionary) -> String:
	var badge = foe.get("intent_badge")
	if not is_instance_valid(badge):
		return "special"
	var icon := badge.get_node_or_null("Icon") as TextureRect
	if icon == null or icon.texture == null:
		return "special"
	var tex: Texture2D = icon.texture
	if tex == intent_tex_block or tex == intent_icons.get("block", null):
		return "block"
	if tex == intent_tex_heal or tex == intent_icons.get("heal", null):
		return "heal"
	if tex == intent_tex_ice or tex == intent_icons.get("debuff", null):
		return "debuff"
	if tex == intent_tex_attack or tex == HUD_SWORD_ART or tex == intent_icons.get("attack", null):
		return "attack"
	if tex == intent_icons.get("buff", null):
		return "buff"
	return "special"

func _intent_number(foe: Dictionary) -> String:
	var badge = foe.get("intent_badge")
	if not is_instance_valid(badge):
		return ""
	var num := badge.get_node_or_null("Num") as Label
	return num.text if num != null else ""

func _apply_intent_icons() -> void:
	for foe in enemies:
		var badge = foe.get("intent_badge")
		if not is_instance_valid(badge):
			continue
		var icon := badge.get_node_or_null("Icon") as TextureRect
		if icon == null:
			continue
		var kind := _intent_kind(foe)
		var tex: Texture2D = intent_icons.get(kind, null)
		if tex == null:
			continue
		icon.texture = tex
		icon.modulate = Color.WHITE
		# Плитка 128 — показываем ровно в 4 раза мельче, чтобы пиксели не «плыли».
		icon.size = Vector2(INTENT_TILE / 4.0, INTENT_TILE / 4.0)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

# ---------------------------------------------------------------- рейка врагов

func _build_enemy_rail() -> void:
	enemy_rail = Panel.new()
	enemy_rail.name = "EnemyRailV70"
	enemy_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_rail.z_index = 130
	enemy_rail.z_as_relative = false
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.055, 0.045, 0.100, 0.82)
	box.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.55)
	box.set_border_width_all(1)
	box.border_width_right = 4
	box.set_corner_radius_all(8)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	box.shadow_size = 10
	enemy_rail.add_theme_stylebox_override("panel", box)
	enemy_rail.visible = false
	add_child(enemy_rail)

func _layout_enemy_rail() -> void:
	if not is_instance_valid(enemy_rail):
		return
	var count := clampi(enemy_rail_rows.size(), 1, RAIL_MAX_ROWS)
	enemy_rail.size = Vector2(292, 16 + count * 52)
	enemy_rail.position = Vector2(VW - 316, 132)

func _alive_enemies() -> Array:
	var alive: Array = []
	for i in range(enemies.size()):
		var foe: Dictionary = enemies[i]
		if int(foe.get("hp", 0)) > 0:
			alive.append({"index": i, "foe": foe})
	return alive

func _refresh_enemy_rail() -> void:
	if not is_instance_valid(enemy_rail):
		return
	var alive := _alive_enemies()
	enemy_rail.visible = not alive.is_empty()
	if not enemy_rail.visible:
		return
	var signature := ""
	for entry in alive:
		var foe: Dictionary = entry["foe"]
		signature += "%d|%s|%d|%d|%s;" % [int(entry["index"]), str(foe.get("name", "")),
			int(foe.get("hp", 0)), int(foe.get("max_hp", 1)), _intent_kind(foe)]
	if signature != _rail_signature:
		_rail_signature = signature
		_rebuild_enemy_rail(alive)
	_layout_enemy_rail()

func _rebuild_enemy_rail(alive: Array) -> void:
	for row in enemy_rail_rows:
		if is_instance_valid(row):
			row.queue_free()
	enemy_rail_rows.clear()
	var y := 8.0
	for entry in alive:
		var foe: Dictionary = entry["foe"]
		var enemy_index := int(entry["index"])
		var row := Panel.new()
		row.name = "EnemyRailRow_%d" % enemy_index
		row.position = Vector2(8, y)
		row.size = Vector2(276, 46)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.add_theme_stylebox_override("panel", _clear_box())
		row.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_on_enemy_target_button_pressed(enemy_index))
		var name_label := Label.new()
		name_label.position = Vector2(4, 1)
		name_label.size = Vector2(268, 24)
		name_label.text = str(foe.get("name", "Враг"))
		name_label.add_theme_font_override("font", LETTERS)
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.add_theme_color_override("font_color", VELLUM)
		name_label.add_theme_color_override("font_outline_color", Color("241521"))
		name_label.add_theme_constant_override("outline_size", 3)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(name_label)
		var mark_tex: Texture2D = intent_icons.get(_intent_kind(foe), null)
		if mark_tex != null:
			var mark := TextureRect.new()
			mark.position = Vector2(4, 24)
			mark.size = Vector2(INTENT_TILE / 8.0, INTENT_TILE / 8.0)
			mark.texture = mark_tex
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(mark)
		var number_text := _intent_number(foe)
		if number_text != "":
			var num_label := Label.new()
			num_label.position = Vector2(24, 23)
			num_label.size = Vector2(80, 20)
			num_label.text = number_text
			num_label.add_theme_font_override("font", LETTERS)
			num_label.add_theme_font_size_override("font_size", 16)
			num_label.add_theme_color_override("font_color", Color("f0a35e"))
			num_label.add_theme_color_override("font_outline_color", Color("241521"))
			num_label.add_theme_constant_override("outline_size", 3)
			num_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(num_label)
		var hp_label := Label.new()
		hp_label.position = Vector2(150, 23)
		hp_label.size = Vector2(122, 20)
		hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hp_label.text = "%d / %d" % [maxi(0, int(foe.get("hp", 0))), int(foe.get("max_hp", 1))]
		hp_label.add_theme_font_size_override("font_size", 13)
		hp_label.add_theme_color_override("font_color", Color("ffc8cd"))
		hp_label.add_theme_color_override("font_outline_color", Color("241521"))
		hp_label.add_theme_constant_override("outline_size", 3)
		hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hp_label)
		var hp_back := ColorRect.new()
		hp_back.position = Vector2(4, 42)
		hp_back.size = Vector2(268, 4)
		hp_back.color = Color("100b1a", 0.95)
		hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hp_back)
		var hp_fill := ColorRect.new()
		var frac := clampf(float(foe.get("hp", 0)) / maxf(1.0, float(foe.get("max_hp", 1))), 0.0, 1.0)
		hp_fill.position = Vector2(4, 42)
		hp_fill.size = Vector2(268.0 * frac, 4)
		hp_fill.color = Color("e0555f")
		hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hp_fill)
		enemy_rail.add_child(row)
		enemy_rail_rows.append(row)
		y += 52.0

# ---------------------------------------------------------------- враги

func _build_enemy_visuals() -> void:
	super._build_enemy_visuals()
	for foe in enemies:
		var badge = foe.get("intent_badge")
		if not is_instance_valid(badge):
			continue
		badge.position.x = -44
		badge.size = Vector2(88, 40)
		var plaque := Panel.new()
		plaque.name = "IntentPlateV70"
		plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var plate_style := StyleBoxFlat.new()
		plate_style.bg_color = Color("1a1424", 0.94)
		plate_style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.9)
		plate_style.set_border_width_all(2)
		plate_style.set_corner_radius_all(9)
		plate_style.shadow_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.28)
		plate_style.shadow_size = 7
		plaque.add_theme_stylebox_override("panel", plate_style)
		badge.add_child(plaque)
		badge.move_child(plaque, 0)
		plaque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var icon := badge.get_node_or_null("Icon") as TextureRect
		var num := badge.get_node_or_null("Num") as Label
		if icon:
			icon.position = Vector2(4, 4)
			icon.size = Vector2(INTENT_TILE / 4.0, INTENT_TILE / 4.0)
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if num:
			num.position = Vector2(40, 4)
			num.size = Vector2(44, 32)
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			num.add_theme_font_size_override("font_size", 19)
	_rail_signature = ""

## Всплывающая панель врага больше не нужна: имя, HP и намерение видны всегда.
func _set_enemy_hud_hover(enemy_index: int, hovered: bool) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var e: Dictionary = enemies[enemy_index]
	var alive := int(e.get("hp", 0)) > 0
	for key in ["hud_frame", "label"]:
		var node = e.get(key)
		if node != null and is_instance_valid(node):
			node.visible = false
	# Эффекты (яд, броня и прочее) остаются на виду, а не только при наведении.
	var strip = e.get("status_strip")
	if strip != null and is_instance_valid(strip):
		strip.visible = alive
	var intent_node = e.get("intent")
	if intent_node != null and is_instance_valid(intent_node):
		intent_node.visible = false

func update_ui() -> void:
	super.update_ui()
	_apply_intent_icons()
	_sync_crystals()
	_refresh_enemy_rail()
	# Блок показываем только когда он есть: пустой значок сбивал с толку.
	var block_total := maxi(0, player_block + stone_armor + armor_per_turn())
	var shield_icon := player_stats_panel.get_node_or_null("RuniBlockShieldIconV55") as TextureRect
	var armor_label_node := player_stats_panel.get_node_or_null("RuniBlockValueV55") as Label
	if shield_icon != null:
		shield_icon.visible = block_total > 0
	if armor_label_node != null:
		armor_label_node.visible = block_total > 0

# ---------------------------------------------------------------- магазин

func show_shop_room(is_reroll := false) -> void:
	var bought_now := is_reroll and merchant_receipt_armed and shop_heal_bought
	super.show_shop_room(is_reroll)
	merchant_receipt_armed = not shop_heal_bought
	if not is_instance_valid(settings_panel):
		return
	for child in settings_panel.get_children():
		if not child is Button:
			continue
		var amount: Label
		var price: Label
		var coin: TextureRect
		for part in child.get_children():
			if part is Label and part.text == "+20": amount = part
			if part is Label and part.text == "35": price = part
			if part is TextureRect and part.texture == CUSTOM_COIN_ART: coin = part
		if not amount or not price or not coin:
			continue
		var shop_button := child as Button
		for part in shop_button.get_children():
			if part is TextureRect and part != coin:
				part.hide()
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
		if shop_button.disabled:
			shop_button.modulate = Color("a69c99")
		if bought_now:
			var flash := shop_button.create_tween()
			shop_button.modulate = Color("e4ffcd")
			flash.tween_property(shop_button, "modulate", Color("a69c99"), 0.6)
		break
