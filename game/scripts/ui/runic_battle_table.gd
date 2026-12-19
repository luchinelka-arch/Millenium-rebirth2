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
## Полоски здоровья в духе Slay the Spire: под ногами, с цифрами внутри и щитом слева.
const BAR_W := 220.0
const BAR_H := 20.0
## V77: столбик над головой — отступ от макушки, высота имени и значка эффекта.
const HEAD_GAP := 8.0
const NAME_H := 20.0
const STATUS_ICON := 34.0
var hero_bar: Control
var hero_fill: Panel
var hero_text: Label
var hero_shield: Panel
var hero_shield_text: Label
var hero_guard: Panel
var hero_guard_text: Label
var enemy_bars := {}
var hero_status_strip: HBoxContainer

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
	for key in ["attack","block","heal","buff","poison","burn","frost","weak","vuln","charge","steal","doom","double","bow","special","bleed"]:
		intent_icons[key] = load("res://assets/ember/%s.png" % key)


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
	_build_hero_bar()
	_tune_hand()
	_rewire_piles()
	_layout_table()

## Иконки верхней панели остаются штатные, подписи клавиш — тоже.
## Белые точки вокруг иконок — это не подписи клавиш, а грубая выборка пикселя:
## картинка около 200 точек рисуется в 44, и «ближайший пиксель» выхватывает
## случайные блики — отсюда рваные края и мусор вокруг иконки.
## Лечится сглаживанием с мип-уровнями: они дают чистый контур при уменьшении.
func _nav_texture(path: String) -> Texture2D:
	if path == "":
		return null
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

func _polish_nav_icons() -> void:
	for i in range(battle_nav_buttons.size()):
		var button := battle_nav_buttons[i] as Button
		if button == null or not is_instance_valid(button):
			continue
		var icon := button.get_node_or_null("NavigationIcon") as TextureRect
		if icon == null or icon.texture == null:
			continue
		var sharp := icon.texture
		if sharp != null:
			icon.texture = sharp
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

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
	# ScrollContainer can be left with a zero-width viewport after the window's
	# fullscreen/viewport resize. Set the complete size (not only size.x), keep
	# a positive minimum size, and reapply after the container's deferred sort.
	var hand_view_h: float = minf(340.0, maxf(250.0, VH - 320.0))
	var hand_view_w: float = maxf(320.0, VW - wing * 2.0)
	hand_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hand_box.position = Vector2(wing, VH - hand_view_h - 18.0)
	hand_box.custom_minimum_size = Vector2(hand_view_w, hand_view_h)
	hand_box.size = Vector2(hand_view_w, hand_view_h)
	hand_box.set_deferred("size", Vector2(hand_view_w, hand_view_h))
	call_deferred("_apply_hand_viewport_layout", hand_view_w, hand_view_h, wing)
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


## Deferred reapplication is required because viewport/ScrollContainer sorting can
## collapse the horizontal clipping region to zero after fullscreen size changes.
func _apply_hand_viewport_layout(view_w: float, view_h: float, wing: float) -> void:
	if not is_instance_valid(hand_box):
		return
	var target_size := Vector2(maxf(320.0, view_w), maxf(250.0, view_h))
	hand_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hand_box.position = Vector2(wing, VH - target_size.y - 18.0)
	hand_box.custom_minimum_size = target_size
	hand_box.size = target_size
	hand_box.queue_sort()
	if is_instance_valid(hand_strip) and not hand.is_empty():
		call_deferred("refresh_hand")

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
	if int(foe.get("frozen",0)) > 0: return "frost"
	if foe.get("intent_elite_poison",false): return "poison"
	if foe.get("intent_elite_weak",false): return "weak"
	if foe.get("intent_elite_ambush",false): return "attack"
	var act := str(foe.get("mob_act",""))
	if foe.get("intent_block",false) or act in ["shield","bulwark","guard_ally","totem"]: return "block"
	if foe.get("intent_heal",false) or act in ["heal","resurrect","incense","rewind_ally"]: return "heal"
	if act in ["steal","thief_wait","flee"]: return "steal"
	if act in ["charge","double","doom"]: return act
	if act in ["alarm","brood","hatch"]: return "buff"
	var txt := str(foe.get("mob_text", "")).to_lower()
	for pair in [["ядов","poison"],[" яд ","poison"],["спор","poison"],["ожог","burn"],["замороз","frost"],["слабость","weak"],["уязвим","vuln"],["кровотеч","bleed"],["залп","bow"],["стрел","bow"]]:
		if txt.contains(str(pair[0])): return str(pair[1])
	if int(foe.get("next",0)) > 0 and (txt.is_empty() or act in ["attack","hit"]): return "attack"
	return "special"

const IMPACT_TRAITS := {"poison":"яд 3", "burn":"горение 3", "weak":"слабость на 2 хода", "vuln":"уязвимость на 2 хода", "frost":"заморозка"}
func _impact_trait(foe: Dictionary) -> String:
	if not foe.get("mutated",false) or int(foe.get("next",0)) <= 0 or int(foe.get("frozen",0)) > 0: return ""
	if foe.get("intent_block",false) or foe.get("intent_heal",false) or foe.get("intent_elite_poison",false) or foe.get("intent_elite_weak",false): return ""
	var key := str(foe.get("mutation_type",""))
	return key if IMPACT_TRAITS.has(key) else ""

func _move_tip(foe: Dictionary) -> String:
	var tip := str(foe.get("name","Враг")) + " • " + str(_architecture_modules["combat"]._intent_text_single(foe))
	var trait_key := _impact_trait(foe)
	if trait_key != "": tip += "\nПри уроне по здоровью: " + str(IMPACT_TRAITS[trait_key])
	return tip + str(_architecture_modules["mobs"].tooltip_extra(foe))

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
		var tip_stamp := str([kind,foe.get("next"),foe.get("mob_text"),foe.get("frozen"),foe.get("block_intent_amount"),foe.get("mutation_type"),foe.get("block"),foe.get("freeze_weak_turns")])
		if icon.get_meta("tip_stamp", "") != tip_stamp:
			icon.set_meta("tip_stamp",tip_stamp)
			icon.tooltip_text = _move_tip(foe)
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		var rune := icon.get_node_or_null("ImpactRune") as TextureRect
		var trait_key := _impact_trait(foe)
		if rune == null and trait_key != "":
			rune = TextureRect.new()
			rune.name = "ImpactRune"
			rune.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rune.size = Vector2(23,23)
			rune.position = Vector2(-17,-4)
			rune.mouse_filter = Control.MOUSE_FILTER_PASS
			icon.add_child(rune)
		if rune != null:
			rune.visible = trait_key != ""
			rune.texture = intent_icons.get(trait_key)
			rune.tooltip_text = icon.tooltip_text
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

## V77: раньше эта функция называлась _alive_enemies() и ПОДМЕНЯЛА общую функцию игры.
## Общая отдаёт самих врагов, а эта — обёртки {index, foe}. Карты, выстрел Лиры и «Добивание»
## брали у обёртки поле hp, получали ошибку посреди хода — враг не умирал, а игра оставалась
## «занятой» и больше не реагировала. Теперь у рейки своё имя, общая функция не тронута.
func _alive_enemy_entries() -> Array:
	var alive: Array = []
	for i in range(enemies.size()):
		var foe: Dictionary = enemies[i]
		if int(foe.get("hp", 0)) > 0:
			alive.append({"index": i, "foe": foe})
	return alive

func _refresh_enemy_rail() -> void:
	if not is_instance_valid(enemy_rail):
		return
	var alive := _alive_enemy_entries()
	enemy_rail.visible = not alive.is_empty()
	if not enemy_rail.visible:
		return
	var signature := ""
	for entry in alive:
		var foe: Dictionary = entry["foe"]
		signature += "%d|%s|%d|%d|%s;" % [int(entry["index"]), str(foe.get("name", "")),
			int(foe.get("hp", 0)), int(foe.get("max_hp", 1)), _intent_kind(foe) + _intent_number(foe) + _impact_trait(foe) + str(foe.get("mob_text",""))]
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
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.texture = mark_tex
			mark.size = Vector2(INTENT_TILE / 8.0, INTENT_TILE / 8.0)
			mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			mark.mouse_filter = Control.MOUSE_FILTER_PASS
			mark.tooltip_text = _move_tip(foe)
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

# ---------------------------------------------------------------- полоски здоровья

func _bar_style(fill_colour: Color, radius: int, border_colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill_colour
	box.border_color = border_colour
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	return box

func _bar_shield_badge() -> Dictionary:
	var badge := Panel.new()
	badge.size = Vector2(34, BAR_H)
	badge.visible = false
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _bar_style(Color("0f1b2e"), 6, Color("63b9ff")))
	var crest := TextureRect.new()
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.texture = HUD_SHIELD_ART
	crest.position = Vector2(3, 3)
	crest.size = Vector2(14, 14)
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(crest)
	var value := Label.new()
	value.position = Vector2(16, 0)
	value.size = Vector2(17, BAR_H)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_font_size_override("font_size", 12)
	value.add_theme_color_override("font_color", Color("d3ebff"))
	value.add_theme_color_override("font_outline_color", Color("090711"))
	value.add_theme_constant_override("outline_size", 2)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(value)
	return {"badge": badge, "value": value}

## Герой: тонкая полоска под ногами, как в Slay the Spire.
## Большая прямоугольная плашка со статами и иконкой расы убрана совсем.
func _build_hero_bar() -> void:
	if is_instance_valid(player_stats_panel):
		player_stats_panel.visible = false
	hero_bar = Control.new()
	hero_bar.name = "HeroBarV75"
	hero_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_bar.z_index = 126
	hero_bar.z_as_relative = false
	# V77: полоска — часть фигуры Руни: прячется на карте и в меню вместе с ним.
	if is_instance_valid(player_visual):
		player_visual.add_child(hero_bar)
	else:
		hero_bar.add_to_group("battle_overlay_hide")
		add_child(hero_bar)
	var frame := Panel.new()
	frame.name = "Frame"
	frame.size = Vector2(BAR_W, BAR_H)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _bar_style(Color("171021"), 8, Color("0a0713")))
	hero_bar.add_child(frame)
	hero_fill = Panel.new()
	hero_fill.name = "Fill"
	hero_fill.position = Vector2(2, 2)
	hero_fill.size = Vector2(BAR_W - 4.0, BAR_H - 4.0)
	hero_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_fill.add_theme_stylebox_override("panel", _bar_style(Color("c23a44"), 6, Color("ff9a9a")))
	frame.add_child(hero_fill)
	hero_text = Label.new()
	hero_text.name = "Value"
	hero_text.size = Vector2(BAR_W, BAR_H)
	hero_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hero_text.add_theme_font_size_override("font_size", 13)
	hero_text.add_theme_constant_override("line_spacing", -6)
	hero_text.add_theme_color_override("font_color", Color("fff6e8"))
	hero_text.add_theme_color_override("font_outline_color", Color("090711"))
	hero_text.add_theme_constant_override("outline_size", 4)
	hero_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(hero_text)
	var shield_parts := _bar_shield_badge()
	hero_shield = shield_parts["badge"]
	hero_shield_text = shield_parts["value"]
	hero_shield.position = Vector2(-34, 0)
	frame.add_child(hero_shield)
	# Полоска брони: растёт с каждым очком блока, число блока — под ней.
	hero_guard = Panel.new()
	hero_guard.name = "Guard"
	hero_guard.position = Vector2(0, BAR_H + 3.0)
	hero_guard.size = Vector2(0, 5)
	hero_guard.visible = false
	hero_guard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_guard.add_theme_stylebox_override("panel", _bar_style(Color("4f9fd8"), 3, Color("8fd0ff")))
	hero_bar.add_child(hero_guard)
	hero_guard_text = Label.new()
	hero_guard_text.name = "GuardValue"
	hero_guard_text.position = Vector2(0, BAR_H + 9.0)
	hero_guard_text.size = Vector2(BAR_W, 14)
	hero_guard_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_guard_text.add_theme_font_size_override("font_size", 11)
	hero_guard_text.add_theme_color_override("font_color", Color("cfe8ff"))
	hero_guard_text.add_theme_color_override("font_outline_color", Color("090711"))
	hero_guard_text.add_theme_constant_override("outline_size", 3)
	hero_guard_text.visible = false
	hero_guard_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_bar.add_child(hero_guard_text)
	# V77: эффекты Руни (яд, слабость, сила…) — строкой значков над полоской HP.
	# Раньше они жили в панели характеристик, которую экран боя прячет, и не были видны вовсе.
	hero_status_strip = _make_status_strip("HeroStatusV77")
	hero_status_strip.position = Vector2(0.0, -STATUS_ICON - 6.0)
	hero_status_strip.size = Vector2(BAR_W, STATUS_ICON)
	hero_bar.add_child(hero_status_strip)

## Высота Руни над линией ног: в кадрах v68 макушка на y≈7, ноги на y=313 (≈306 px),
## на экране — с масштабом спрайта (0.74 → ≈226 px). Полоска встаёт сразу над головой.
func _hero_art_height() -> float:
	if is_instance_valid(runi_battle_sprite):
		return 306.0 * absf(runi_battle_sprite.scale.y)
	return 226.0

func _update_hero_bar() -> void:
	if not is_instance_valid(hero_bar) or not is_instance_valid(player_visual):
		return
	# V77: над головой Руни, как у врагов. Под ногами полоска заходила на руку карт.
	var head_offset := Vector2(-BAR_W * 0.5, -_hero_art_height() - HEAD_GAP - BAR_H)
	# Берём ту же опору, что и при раскладке сцены; не наследуем сдвиг удара.
	var anchor := Vector2(VW * 0.24, _battle_ground_y()) + head_offset
	if hero_bar.get_parent() == player_visual:
		hero_bar.position = player_visual.to_local(to_global(anchor))
	else:
		hero_bar.position = anchor
	var frac := clampf(float(player_hp) / maxf(1.0, float(player_max_hp)), 0.0, 1.0)
	hero_fill.size.x = maxf(0.0, (BAR_W - 4.0) * frac)
	hero_text.text = "%d/%d" % [maxi(0, player_hp), player_max_hp]
	var block_total := maxi(0, player_block + stone_armor + armor_per_turn())
	hero_shield.visible = block_total > 0
	hero_shield_text.text = str(block_total)
	hero_guard.visible = block_total > 0
	hero_guard_text.visible = block_total > 0
	hero_guard.size.x = minf(BAR_W, float(block_total) * 8.0)
	hero_guard_text.text = "БЛОК %d" % block_total
	if is_instance_valid(hero_status_strip):
		var hero_effects: Array = _player_status_badges().filter(func(entry): return str(entry.get("key", "")) != "block")
		_fill_status_strip(hero_status_strip, hero_effects)

## Штатные полоски врагов убираем: вместо них — аккуратные, в стиле Slay the Spire.
func _hide_base_bars() -> void:
	for foe in enemies:
		for key in ["bar_bg", "bar_frame", "bar", "block_bar", "hp_text"]:
			var node = foe.get(key)
			if node != null and is_instance_valid(node):
				node.visible = false

## Плашка со статами и медальон расы скрываются каждый кадр: базовый код включает
## их обратно, когда закрываются служебные панели, — поэтому разовое скрытие не держится.
func _hide_leftover_panels() -> void:
	if is_instance_valid(player_stats_panel):
		player_stats_panel.visible = false
	for leftover in ["RuniBattleStatsFrameV524", "RuniRaceMedallionV512"]:
		var node := get_node_or_null(leftover) as CanvasItem
		if node != null:
			node.visible = false

## Закреплённая цель погибла — переводим её на живого врага.
## Иначе карты продолжают бить труп, и бой заходит в тупик.
func _ensure_live_target() -> void:
	if locked_enemy_index < 0 or locked_enemy_index >= enemies.size():
		return
	if int(enemies[locked_enemy_index].get("hp", 0)) > 0:
		return
	var combat = _architecture_modules.get("combat")
	if combat == null:
		return
	for i in range(enemies.size()):
		if int(enemies[i].get("hp", 0)) > 0:
			combat._set_locked_target(i)
			return

## V77: всё о враге — в одном столбике НАД головой: намерение, имя, полоска HP с блоком
## и строка эффектов (яд, горение, уязвимость…). Под ногами больше ничего нет, поэтому
## рука карт ничего не закрывает. Полоска висит на фигуре врага и двигается вместе с ним.
func _enemy_art_height(foe: Dictionary) -> float:
	var visual = foe.get("visual")
	if not is_instance_valid(visual):
		return 180.0
	var spr: Sprite2D = visual.get_node_or_null("EnemyBodySprite") as Sprite2D
	if spr == null or spr.texture == null:
		return 180.0
	return float(spr.texture.get_height()) * absf(spr.scale.y)

func _make_status_strip(strip_name: String) -> HBoxContainer:
	var strip := HBoxContainer.new()
	strip.name = strip_name
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 4)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return strip

## V78: значок эффекта — круглый медальон в цвет эффекта, иконка строго внутри,
## число на тёмной «таблетке» снизу справа, подсказка при наведении.
## Размеры задаются ПОСЛЕ режима растяжения: раньше иконка оставалась 128 px и закрывала врага.
const STATUS_TINTS := {
	"poison": Color("6fcf4a"), "burn": Color("ff8a3d"), "bleed": Color("e0445a"),
	"frozen": Color("7fd4ff"), "freeze_resistance": Color("9fc8e8"), "boss_frost_weakening": Color("7fb6ff"),
	"vulnerability": Color("ffb347"), "weakness": Color("b08cff"), "battle_strength": Color("ff6a5e"),
	"regeneration": Color("63e0a0"), "thorns": Color("c9a26b"), "next_turn_block": Color("63b9ff"),
	"oil": Color("d8b25a"), "chill": Color("bfefff"),
}

func _fill_status_strip(strip: HBoxContainer, entries: Array) -> void:
	if not is_instance_valid(strip):
		return
	var signature := ""
	for entry in entries:
		signature += "%s:%s;" % [str(entry.get("key", "")), str(entry.get("value", 0))]
	strip.visible = not entries.is_empty()
	if str(strip.get_meta("sig", "-")) == signature:
		return
	strip.set_meta("sig", signature)
	for old in strip.get_children():
		strip.remove_child(old)
		old.queue_free()
	for entry in entries:
		var key := str(entry.get("key", ""))
		var tex = STATUS_EFFECT_ICON_TEXTURES.get(key)
		if not tex is Texture2D:
			continue
		var tint: Color = STATUS_TINTS.get(key, BRASS)
		var cell := Panel.new()
		cell.custom_minimum_size = Vector2(STATUS_ICON, STATUS_ICON)
		cell.size = Vector2(STATUS_ICON, STATUS_ICON)
		cell.clip_contents = false
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.tooltip_text = str(entry.get("hint", key))
		var disc := StyleBoxFlat.new()
		disc.bg_color = Color("150f20", 0.92)
		disc.border_color = tint
		disc.set_border_width_all(2)
		disc.set_corner_radius_all(int(STATUS_ICON * 0.5))
		disc.shadow_color = Color(0, 0, 0, 0.45)
		disc.shadow_size = 3
		cell.add_theme_stylebox_override("panel", disc)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = tex
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 5.0
		icon.offset_top = 5.0
		icon.offset_right = -5.0
		icon.offset_bottom = -5.0
		icon.custom_minimum_size = Vector2.ZERO
		cell.add_child(icon)
		var value := int(entry.get("value", 0))
		if value > 0:
			var pill := Panel.new()
			pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var pill_w := 16.0 if value < 10 else 22.0
			pill.position = Vector2(STATUS_ICON - pill_w + 4.0, STATUS_ICON - 12.0)
			pill.size = Vector2(pill_w, 16.0)
			var pill_box := StyleBoxFlat.new()
			pill_box.bg_color = Color("0b0712", 0.96)
			pill_box.border_color = tint
			pill_box.set_border_width_all(1)
			pill_box.set_corner_radius_all(7)
			pill.add_theme_stylebox_override("panel", pill_box)
			cell.add_child(pill)
			var num := Label.new()
			num.text = str(value)
			num.set_anchors_preset(Control.PRESET_FULL_RECT)
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			num.add_theme_font_size_override("font_size", 12)
			num.add_theme_constant_override("line_spacing", -4)
			num.add_theme_color_override("font_color", Color("fff6e8"))
			num.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pill.add_child(num)
		strip.add_child(cell)

func _build_enemy_bars() -> void:
	enemy_bars.clear()
	for i in range(enemies.size()):
		var foe: Dictionary = enemies[i]
		var visual = foe.get("visual")
		if not is_instance_valid(visual):
			continue
		var width := clampf(float(foe.get("bar_fill_max_width", BAR_W - 2.0)) + 2.0, 120.0, BAR_W)
		var art_h := _enemy_art_height(foe)
		# V78: снизу вверх от макушки — эффекты (медальоны), полоска HP, имя, намерение.
		# Эффекты стоят у самой головы, но не на ней: отступ HEAD_GAP от верхней точки арта.
		var status_y := -art_h - HEAD_GAP - STATUS_ICON
		var bar_y := status_y - 5.0 - BAR_H
		var name_y := bar_y - 1.0 - NAME_H
		var intent_y := name_y - 2.0 - 40.0
		# Очень высокий моб не должен уводить подписи за верх экрана.
		var base: Vector2 = foe.get("base_pos", visual.position)
		var lift := maxf(0.0, 46.0 - (base.y + intent_y))
		status_y += lift
		bar_y += lift
		name_y += lift
		intent_y += lift
		var holder := Control.new()
		holder.name = "EnemyHeadV77"
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.z_index = 124
		holder.z_as_relative = false
		visual.add_child(holder)
		var title := Label.new()
		title.name = "Name"
		title.text = str(foe.get("name", "Враг"))
		title.position = Vector2(-130.0, name_y)
		title.size = Vector2(260.0, NAME_H)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.clip_text = true
		title.add_theme_font_override("font", LETTERS)
		title.add_theme_font_size_override("font_size", 17)
		var is_big := bool(foe.get("is_boss", false)) or bool(foe.get("is_elite", false))
		title.add_theme_color_override("font_color", Color("ffd98a") if is_big else VELLUM)
		title.add_theme_color_override("font_outline_color", Color("120a18"))
		title.add_theme_constant_override("outline_size", 5)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(title)
		var bar := Panel.new()
		bar.name = "EnemyBarV75"
		bar.position = Vector2(-width * 0.5, bar_y)
		bar.size = Vector2(width, BAR_H)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("panel", _bar_style(Color("171021"), 8, Color("d9ad57") if is_big else Color("0a0713")))
		holder.add_child(bar)
		var fill := Panel.new()
		fill.position = Vector2(2, 2)
		fill.size = Vector2(width - 4.0, BAR_H - 4.0)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.add_theme_stylebox_override("panel", _bar_style(Color("cf4048"), 6, Color("ff9a9a")))
		bar.add_child(fill)
		var text := Label.new()
		text.size = Vector2(width, BAR_H)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# V78: цифры строго внутри полоски — без завитушечного шрифта и межстрочного запаса.
		text.add_theme_font_size_override("font_size", 13)
		text.add_theme_constant_override("line_spacing", -6)
		text.add_theme_color_override("font_color", Color("fff6e8"))
		text.add_theme_color_override("font_outline_color", Color("090711"))
		text.add_theme_constant_override("outline_size", 4)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(text)
		var shield_parts := _bar_shield_badge()
		var shield: Panel = shield_parts["badge"]
		shield.position = Vector2(-38, 0)
		bar.add_child(shield)
		var strip := _make_status_strip("EnemyStatusV77")
		strip.position = Vector2(-130.0, status_y)
		strip.size = Vector2(260.0, STATUS_ICON)
		holder.add_child(strip)
		# Значок намерения — над именем, по центру.
		var badge = foe.get("intent_badge")
		if is_instance_valid(badge):
			badge.position = Vector2(-44.0, intent_y)
		# Старая полоска эффектов (пряталась под значком намерения) больше не нужна.
		var old_strip = foe.get("status_strip")
		if old_strip != null and is_instance_valid(old_strip):
			old_strip.visible = false
		_fit_enemy_hit_zone(foe, base, intent_y, width)
		enemy_bars[i] = {"bar": bar, "fill": fill, "text": text, "width": width,
			"shield": shield, "shield_text": shield_parts["value"], "strip": strip, "holder": holder}

## Кнопка выбора цели — ровно по фигуре врага и его подписям, от значка намерения до ног.
## Раньше она тянулась на 132 px ниже ног и прозрачным слоем ловила клики по картам руки.
func _fit_enemy_hit_zone(foe: Dictionary, base: Vector2, intent_y: float, width: float) -> void:
	var zone_w := maxf(width, 150.0) + 20.0
	var zone_top := maxf(40.0, base.y + intent_y)
	var zone_bottom := base.y - 2.0 # по ногам: ниже начинается рука карт
	var target_btn = foe.get("target_button")
	if target_btn is Control and is_instance_valid(target_btn):
		target_btn.position = Vector2(base.x - zone_w * 0.5, zone_top)
		target_btn.size = Vector2(zone_w, zone_bottom - zone_top)
	var hover = foe.get("hover_area")
	if hover is Area2D and is_instance_valid(hover):
		hover.position = Vector2(base.x, (zone_top + zone_bottom) * 0.5)
		for child in hover.get_children():
			if child is CollisionShape2D and child.shape is RectangleShape2D:
				(child.shape as RectangleShape2D).size = Vector2(zone_w, zone_bottom - zone_top)

func _update_enemy_bars() -> void:
	for i in range(enemies.size()):
		var foe: Dictionary = enemies[i]
		if not enemy_bars.has(i):
			continue
		var parts: Dictionary = enemy_bars[i]
		var holder = parts.get("holder")
		if not is_instance_valid(holder):
			continue
		var visual = foe.get("visual")
		if is_instance_valid(visual):
			# Враг покачивается — столбик держим ровно, чтобы цифры не «плавали».
			var base: Vector2 = foe.get("base_pos", visual.position)
			holder.position = base - visual.position
		var hp := maxi(0, int(foe.get("hp", 0)))
		var max_hp := maxi(1, int(foe.get("max_hp", 1)))
		holder.visible = hp > 0
		if hp <= 0:
			continue
		var frac := clampf(float(hp) / float(max_hp), 0.0, 1.0)
		var fill: Panel = parts["fill"]
		fill.size.x = maxf(0.0, (float(parts["width"]) - 4.0) * frac)
		(parts["text"] as Label).text = "%d/%d" % [hp, max_hp]
		var guard := maxi(0, int(foe.get("block", 0)))
		var shield: Panel = parts["shield"]
		shield.visible = guard > 0
		if guard > 0:
			(parts["shield_text"] as Label).text = str(guard)
		# Блок уже показан щитком у полоски — в строке эффектов его не дублируем.
		var effects: Array = _enemy_status_badges(foe).filter(func(entry): return str(entry.get("key", "")) != "block")
		_fill_status_strip(parts["strip"], effects)

# ---------------------------------------------------------------- стол и кучи

## Карты больше не залезают на полоски врагов: рука опущена, а полоски рисуются поверх.
## Слой руки не трогаем: под ним лежит затемнение, из-за которого карты читались хуже.
func _tune_hand() -> void:
	if not is_instance_valid(hand_panel):
		return
	hand_panel.position.y = VH - 274.0
	# V77: пустое поле над картами больше не «съедает» клики по врагам — мышь ловят только сами карты.
	if is_instance_valid(hand_strip):
		hand_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(hand_box):
		hand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

## Счётчики стопок: «Колода» открывает добор, «Сброс» — сброс. Раньше обе кнопки
## открывали одну и ту же летопись карт, из-за чего сброс показывал не себя.
func _rewire_piles() -> void:
	var draw_btn := get_node_or_null("PileDrawV69") as Button
	if draw_btn != null:
		for conn in draw_btn.pressed.get_connections():
			draw_btn.pressed.disconnect(conn["callable"])
		draw_btn.pressed.connect(func() -> void: _show_pile_panel(deck, "Колода добора"))
	var discard_btn := get_node_or_null("PileDiscardV69") as Button
	if discard_btn != null:
		for conn in discard_btn.pressed.get_connections():
			discard_btn.pressed.disconnect(conn["callable"])
		discard_btn.pressed.connect(func() -> void: _show_pile_panel(discard, "Сброс"))
	# V80: значки стопок — горящие карты у «Сожжено», карты со стрелкой у «Сброса».
	for pile_icon in [["PileDiscardV69", "discard_pile"], ["PileExhaustV80", "exhaust_pile"]]:
		var pile_node: Button = get_node_or_null(str(pile_icon[0])) as Button
		if pile_node == null or pile_node.get_node_or_null("PileIconV80") != null:
			continue
		var pile_tex = STATUS_EFFECT_ICON_TEXTURES.get(str(pile_icon[1]))
		if pile_tex == null:
			continue
		var pile_rect := TextureRect.new()
		pile_rect.name = "PileIconV80"
		pile_rect.position = Vector2(4, 26)
		pile_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pile_rect.texture = pile_tex
		pile_rect.size = Vector2(32, 32)
		pile_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pile_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pile_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pile_node.add_child(pile_rect)
	var exhaust_btn := get_node_or_null("PileExhaustV80") as Button
	if exhaust_btn != null:
		for conn in exhaust_btn.pressed.get_connections():
			exhaust_btn.pressed.disconnect(conn["callable"])
		exhaust_btn.pressed.connect(func() -> void: _show_pile_panel(exhaust_pile, "Сожжено"))
		var ex_style := exhaust_btn.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		if ex_style != null:
			ex_style.border_color = Color("e0743a", 0.95)
			exhaust_btn.add_theme_stylebox_override("normal", ex_style)
		var ex_title := exhaust_btn.get_node_or_null("Title") as Label
		if ex_title != null:
			ex_title.add_theme_color_override("font_color", Color("ffb27a"))

## Миниатюра карты для панелей добора и сброса: настоящая карта, а не строка названия.
## V78: миниатюра — настоящая карта игры в уменьшенном виде (как в руке), только для просмотра.
const PILE_CARD_SIZE := Vector2(116, 162)

func _card_thumb(card_name: String, spot: Vector2) -> Control:
	var deck_mod = _architecture_modules.get("deck")
	var info: Dictionary = deck_mod.card_info(card_name) if deck_mod != null else {}
	var holder := Control.new()
	holder.custom_minimum_size = PILE_CARD_SIZE
	holder.size = PILE_CARD_SIZE
	holder.position = spot
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card: Button = make_card_frame(info, card_name, false, PILE_CARD_SIZE)
	card.disabled = false
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.position = Vector2.ZERO
	holder.add_child(card)
	return holder

func _show_pile_panel(cards: Array, title_text: String) -> void:
	if get_node_or_null("PilePanelV75") != null:
		return
	var dim := ColorRect.new()
	dim.name = "PilePanelV75"
	dim.color = Color(0.02, 0.015, 0.035, 0.78)
	dim.size = Vector2(VW, VH)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.z_index = 400
	dim.z_as_relative = false
	dim.gui_input.connect(func(event: InputEvent) -> void:
		# Колесо мыши прокручивает список карт, закрывает окно только щелчок.
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			dim.queue_free())
	add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(VW * 0.5 - 350.0, VH * 0.5 - 310.0)
	panel.size = Vector2(700, 620)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			dim.queue_free())
	var box := StyleBoxFlat.new()
	box.bg_color = Color("141020", 0.98)
	box.border_color = BRASS
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", box)
	dim.add_child(panel)
	var title := Label.new()
	title.text = "%s  ·  %d" % [title_text, cards.size()]
	title.position = Vector2(0, 14)
	title.size = Vector2(700, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", LETTERS)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", VELLUM)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(title)
	if cards.is_empty():
		var empty := Label.new()
		empty.text = "Пусто"
		empty.position = Vector2(0, 200)
		empty.size = Vector2(700, 30)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", Color("9c8fa8"))
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(empty)
	else:
		# V78: в окне — те же карты, что и в руке (рамка, арт, стоимость, описание),
		# сеткой по 5 в ряд с прокруткой. Самодельные миниатюры вылезали за рамку окна.
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(22, 58)
		scroll.size = Vector2(656, 512)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.mouse_filter = Control.MOUSE_FILTER_PASS
		panel.add_child(scroll)
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scroll.add_child(grid)
		var sorted_cards: Array = cards.duplicate()
		sorted_cards.sort()
		for card_name in sorted_cards:
			grid.add_child(_card_thumb(str(card_name), Vector2.ZERO))
	var hint := Label.new()
	# V80: подсказка для планирования хода — когда сброс вернётся в колоду.
	var plan_text := "Нажми в любом месте, чтобы закрыть"
	if title_text == "Колода добора":
		plan_text = "Порядок карт скрыт. Ещё %d карт до перемешивания сброса (%d) · " % [deck.size(), discard.size()] + plan_text
	elif title_text == "Сброс":
		plan_text = "Эти карты перемешаются в новую колоду, когда в колоде добора останется 0 (сейчас %d) · " % deck.size() + plan_text
	elif title_text == "Сожжено":
		plan_text = "Сожжённые карты не вернутся до конца боя без «Восставшего из пепла» или «Феникса» · " + plan_text
	hint.text = plan_text
	hint.position = Vector2(0, 584)
	hint.size = Vector2(700, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("8d7f9a"))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hint)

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
	_hide_base_bars()
	_build_enemy_bars()
	_rail_signature = ""
	# V77: подсказка «Выберите врага» и «Отмена» — у верхнего края, над подписями врагов.
	if is_instance_valid(target_prompt_label):
		target_prompt_label.position.y = 150.0
	if is_instance_valid(target_cancel_button):
		target_cancel_button.position.y = 194.0

## Всплывающая панель врага больше не нужна: имя, HP и намерение видны всегда.
func _set_enemy_hud_hover(enemy_index: int, hovered: bool) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var e: Dictionary = enemies[enemy_index]
	for key in ["hud_frame", "label"]:
		var node = e.get(key)
		if node != null and is_instance_valid(node):
			node.visible = false
	# V77: эффекты теперь в столбике над головой (EnemyStatusV77) и видны всегда.
	# Старая полоска лежала под значком намерения, поэтому держим её скрытой.
	var strip = e.get("status_strip")
	if strip != null and is_instance_valid(strip):
		strip.visible = false
	var intent_node = e.get("intent")
	if intent_node != null and is_instance_valid(intent_node):
		intent_node.visible = false

## V80: полоска здоровья Руни видна ТОЛЬКО в бою. Раньше она висела на фигуре героя
## поверх всех слоёв (z 126) и проступала поверх комикса-пролога, карты мира и меню.
func _hero_bar_should_show() -> bool:
	if not is_instance_valid(player_visual) or not player_visual.is_visible_in_tree():
		return false
	for overlay in [intro_overlay, ending_comic_layer, map_layer, title_screen_layer]:
		if overlay != null and is_instance_valid(overlay) and overlay is CanvasItem and (overlay as CanvasItem).visible:
			return false
	if enemies.is_empty():
		return false
	var any_alive := false
	for foe in enemies:
		if foe is Dictionary and int(foe.get("hp", 0)) > 0:
			any_alive = true
			break
	if not any_alive:
		return false
	return is_instance_valid(hand_box) and hand_box.visible

func _sync_hero_bar_visibility() -> void:
	if is_instance_valid(hero_bar):
		hero_bar.visible = _hero_bar_should_show()
	# V80: вкладка зелий снята с боевого экрана навсегда — зелья пьются из сумки алхимика.
	if potion_btn != null and is_instance_valid(potion_btn) and potion_btn.visible:
		potion_btn.visible = false

func _sync_modal_battle_overlay() -> void:
	super._sync_modal_battle_overlay()
	# Сразу, без ожидания следующей проверки в _process: ни одного кадра HP поверх окна.
	_sync_battle_heads_under_modals()

func _process(delta: float) -> void:
	super._process(delta)
	_sync_hero_bar_visibility()
	_modal_check_timer -= delta
	if _modal_check_timer <= 0.0:
		_modal_check_timer = 0.1
		_sync_battle_heads_under_modals()

## V84: полоски HP, имена, намерения врагов и правая рейка рисуются на слоях 124–130
## поверх обычных окон. Раньше их прятали только для окон, зарегистрированных как
## settings_panel, — сюжетные вставки, итоги, находки и доска объявлений их не гасили.
## Теперь каждый кадр ищем любой открытый полноэкранный слой, который ловит мышь,
## и пока он есть — прячем всё «боевое над головой».
var _heads_hidden_by_modal := false
var _modal_check_timer := 0.0

func _modal_covers_battle() -> bool:
	for candidate in [settings_panel, settings_window_layer, relic_discovery_layer]:
		if candidate != null and is_instance_valid(candidate) and not candidate.is_queued_for_deletion() and (candidate as CanvasItem).visible:
			return true
	for child in get_children():
		if not (child is Control) or child.is_queued_for_deletion():
			continue
		var c: Control = child as Control
		if not c.visible or c.mouse_filter != Control.MOUSE_FILTER_STOP:
			continue
		if c == rail or c == enemy_rail or c == hero_bar:
			continue
		# Полноэкранный слой (с запасом на смену размера окна после его открытия).
		if c.size.x >= float(VW) * 0.9 and c.size.y >= float(VH) * 0.9 and c.position.x <= float(VW) * 0.05 and c.position.y <= float(VH) * 0.05:
			return true
	return false

func _set_battle_heads_visible(show_heads: bool) -> void:
	for key in enemy_bars:
		var parts: Dictionary = enemy_bars[key]
		var holder = parts.get("holder")
		if holder != null and is_instance_valid(holder):
			var alive_here := true
			if int(key) >= 0 and int(key) < enemies.size() and enemies[int(key)] is Dictionary:
				alive_here = int((enemies[int(key)] as Dictionary).get("hp", 0)) > 0
			(holder as CanvasItem).visible = show_heads and alive_here
	if is_instance_valid(enemy_rail):
		if show_heads:
			_refresh_enemy_rail()
		else:
			enemy_rail.visible = false
	if is_instance_valid(hero_bar) and not show_heads:
		hero_bar.visible = false

func _sync_battle_heads_under_modals() -> void:
	var covered := _modal_covers_battle()
	if covered:
		if not _heads_hidden_by_modal or (is_instance_valid(enemy_rail) and enemy_rail.visible):
			_set_battle_heads_visible(false)
		_heads_hidden_by_modal = true
	elif _heads_hidden_by_modal:
		_heads_hidden_by_modal = false
		_set_battle_heads_visible(true)
		_sync_hero_bar_visibility()

func update_ui() -> void:
	super.update_ui()
	_sync_hero_bar_visibility()
	_hide_leftover_panels()
	_ensure_live_target()
	_apply_intent_icons()
	_sync_crystals()
	_refresh_enemy_rail()
	_update_hero_bar()
	# V78: базовый код на каждом обновлении снова включает старую полоску HP под ногами
	# (пустую рамку) — гасим её тут же, а не один раз при постройке.
	_hide_base_bars()
	_update_enemy_bars()
	if _modal_covers_battle():
		_heads_hidden_by_modal = true
		_set_battle_heads_visible(false)

# ---------------------------------------------------------------- магазин

func show_shop_room(is_reroll := false) -> void:
	# V79: кнопка лечения больше не перерисовывается отдельной плашкой — она в общем стиле ряда кнопок магазина.
	super.show_shop_room(is_reroll)
