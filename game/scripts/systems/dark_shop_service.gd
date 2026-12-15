extends "res://scripts/core/game_module_base.gd"

## V81 «Тёмный Магазинчик». Отдельное окно поверх обычной лавки.
## Вход — только если в колоде не меньше REQUIRED_CURSES проклятий.
## Продаёт ТОЛЬКО проклятое: карты проклятой колоды, проклятые реликвии, зелья и снаряжение.
## Оплата на выбор: Я-коины со скидкой 20% или здоровье («кровью»).

const REQUIRED_CURSES := 3
const GOLD_DISCOUNT := 0.8
const BACKGROUND_PATH := "res://assets/ui/dark_shop/dark_shop_background.jpg"
const CARD_PRICES := {"common": 45, "rare": 70, "epic": 95, "legendary": 120}
const RELIC_PRICES := {"common": 100, "uncommon": 110, "rare": 120, "epic": 160, "legendary": 200}
const KEEPER_LINES := [
	"Тише... Здесь торгуют тем, что светлые лавки прячут под прилавком.",
	"Три метки на твоей колоде. Значит, тьма уже знает тебя по имени.",
	"Платишь Я-коинами — я делаю скидку. Платишь кровью — я делаю вид, что не заметил.",
	"Каждая вещь здесь берёт плату дважды. Второй раз — потом.",
	"Не бойся проклятий. Бойся тех, кто ими не пользуется.",
	"Свечи гаснут, когда покупатель передумывает. Не передумывай.",
]

var _overlay: Control = null
var _shop_overlay: Control = null

func curse_count() -> int:
	var synergy = _game._architecture_modules.get("synergy")
	return int(synergy.curse_count()) if synergy != null else 0

func is_unlocked() -> bool:
	return curse_count() >= REQUIRED_CURSES

## Кнопка-дверь в обычной лавке вызывает этот метод.
func try_open(shop_overlay: Control) -> void:
	if not is_unlocked():
		_game._show_dialogue("Дверь запечатана: нужно %d проклятия в колоде (у вас %d)." % [REQUIRED_CURSES, curse_count()], 3.0, Color("c07ae8"))
		return
	_shop_overlay = shop_overlay
	if _shop_overlay != null and is_instance_valid(_shop_overlay):
		_shop_overlay.visible = false
	show_dark_shop()

# ---------------------------------------------------------------- ассортимент

func _is_dark_card(card_name: String) -> bool:
	if card_name.ends_with("+") or not _game.CARDS.has(card_name): return false
	var info: Dictionary = _game.CARDS[card_name]
	return bool(info.get("dark_shop", false)) or str(info.get("arch", "")) == "curse"

func _roll_stock() -> void:
	var cards: Array = []
	for card_name in _game.CARDS.keys():
		if _is_dark_card(str(card_name)): cards.append(str(card_name))
	cards.shuffle()
	var relics: Array = []
	for relic_name in _game.RELICS.keys():
		if bool(_game.RELICS[relic_name].get("cursed", false)) and not relic_name in _game.relics:
			relics.append(str(relic_name))
	relics.shuffle()
	var potions: Array = []
	for potion_name in _game.POTION_DEFS.keys():
		if bool(_game.POTION_DEFS[potion_name].get("cursed", false)): potions.append(str(potion_name))
	potions.shuffle()
	var gear: Array = []
	for item_name in _game.EQUIP_DEFS.keys():
		if bool(_game.EQUIP_DEFS[item_name].get("cursed", false)): gear.append(str(item_name))
	gear.shuffle()
	_game.dark_shop_stock = {
		"cards": cards.slice(0, 3),
		"relics": relics.slice(0, 2),
		"potions": potions.slice(0, 2),
		"gear": gear.slice(0, 1),
		"line": str(KEEPER_LINES[randi() % KEEPER_LINES.size()]),
	}

func _base_price(kind: String, item_name: String) -> int:
	match kind:
		"cards":
			return int(CARD_PRICES.get(str(_game.CARDS[item_name].get("rarity", "common")), 60))
		"relics":
			return int(RELIC_PRICES.get(str(_game.RELICS[item_name].get("rarity", "rare")), 140))
		"potions":
			return int(_game.POTION_DEFS[item_name].get("price", 40))
		"gear":
			return maxi(40, 60 + int(_game.EQUIP_DEFS[item_name].get("val", 0)) * 10)
	return 60

func gold_price(kind: String, item_name: String) -> int:
	return maxi(1, int(round(float(_base_price(kind, item_name)) * GOLD_DISCOUNT)))

func blood_price(kind: String, item_name: String) -> int:
	# 1 HP ≈ 1,75 золота (лечение в лавке: 20 HP за 35). Кровью выходит выгоднее золота, но бьёт по выживанию.
	return maxi(6, int(round(float(_base_price(kind, item_name)) / 5.0)))

# ---------------------------------------------------------------- окно

func show_dark_shop() -> void:
	if _game.dark_shop_stock.is_empty(): _roll_stock()
	if _overlay != null and is_instance_valid(_overlay):
		# Отвязываем старое окно, чтобы его tree_exiting не сбросил ссылку на новое.
		_overlay.set_meta("replaced", true)
		_overlay.queue_free()
	var overlay = ColorRect.new()
	overlay.name = "DarkShopModal"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color("06030c")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 190
	overlay.z_as_relative = false
	_game.add_child(overlay)
	_overlay = overlay
	_game.settings_panel = overlay
	overlay.set_meta("escape_closable", true)
	overlay.set_meta("escape_action", Callable(self, "close_dark_shop"))
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay and not bool(overlay.get_meta("replaced", false)):
			_game.settings_panel = null)
	var bg_texture: Texture2D = null
	if ResourceLoader.exists(BACKGROUND_PATH): bg_texture = load(BACKGROUND_PATH) as Texture2D
	if bg_texture != null:
		var bg = TextureRect.new()
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.texture = bg_texture
		bg.size = Vector2(_game.VW, _game.VH)
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(bg)
	var shade = ColorRect.new()
	shade.size = Vector2(_game.VW, _game.VH)
	shade.color = Color(0.03, 0.0, 0.06, 0.28)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	var breath: Tween = shade.create_tween().set_loops()
	breath.tween_property(shade, "color", Color(0.06, 0.0, 0.10, 0.40), 2.4)
	breath.tween_property(shade, "color", Color(0.03, 0.0, 0.06, 0.24), 2.4)
	# V85: настоящий дым, туман и мерцание свечей вместо квадратных вспышек.
	var amb_fx = _game._architecture_modules.get("ambient_fx")
	if amb_fx != null:
		amb_fx.decorate_dark_shop(overlay)
	else:
		_add_candles(overlay)

	var panel_x: float = float(_game.VW) * 0.44
	var panel_w: float = _game.VW - panel_x - 30.0
	var title = Label.new()
	title.text = "ТЁМНЫЙ МАГАЗИНЧИК"
	title.position = Vector2(panel_x, 20.0)
	title.size = Vector2(panel_w, 50.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("e7c8ff"))
	title.add_theme_color_override("font_outline_color", Color("1a0628"))
	title.add_theme_constant_override("outline_size", 6)
	overlay.add_child(title)
	var glow: Tween = title.create_tween().set_loops()
	glow.tween_property(title, "modulate", Color(1.2, 0.95, 1.3, 1.0), 1.4)
	glow.tween_property(title, "modulate", Color(1, 1, 1, 1), 1.4)

	var status = Label.new()
	status.name = "DarkShopStatus"
	status.text = "Я-коины: %d     HP: %d / %d     Проклятий в колоде: %d" % [_game.gold, _game.player_hp, _game.player_max_hp, curse_count()]
	status.position = Vector2(panel_x, 70.0)
	status.size = Vector2(panel_w, 26.0)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 16)
	status.add_theme_color_override("font_color", Color("f2d6a0"))
	status.add_theme_color_override("font_outline_color", Color("080713"))
	status.add_theme_constant_override("outline_size", 3)
	overlay.add_child(status)

	var keeper = Label.new()
	keeper.text = "«%s»" % str(_game.dark_shop_stock.get("line", KEEPER_LINES[0]))
	keeper.position = Vector2(40.0, _game.VH - 200.0)
	keeper.size = Vector2(panel_x - 80.0, 90.0)
	keeper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keeper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keeper.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keeper.add_theme_font_size_override("font_size", 17)
	keeper.add_theme_color_override("font_color", Color("d8b8f0"))
	keeper.add_theme_color_override("font_outline_color", Color("08020f"))
	keeper.add_theme_constant_override("outline_size", 4)
	overlay.add_child(keeper)
	var talk = Button.new()
	talk.text = "ГОВОРИТЬ С ТЕНЬЮ"
	talk.position = Vector2(panel_x * 0.5 - 150.0, _game.VH - 100.0)
	talk.size = Vector2(300.0, 46.0)
	talk.add_theme_font_size_override("font_size", 14)
	_game._style_clean_gothic_button(talk, Color("8a4ab8"))
	talk.pressed.connect(func() -> void:
		_game.dark_shop_stock["line"] = str(KEEPER_LINES[randi() % KEEPER_LINES.size()])
		keeper.text = "«%s»" % str(_game.dark_shop_stock["line"]))
	overlay.add_child(talk)

	var scroll = ScrollContainer.new()
	scroll.position = Vector2(panel_x, 104.0)
	scroll.size = Vector2(panel_w, _game.VH - 190.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)
	var content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(panel_w - 24.0, 0)
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	_add_section(content, "ПРОКЛЯТЫЕ КАРТЫ", "cards", panel_w)
	_add_section(content, "ТЁМНЫЕ РЕЛИКВИИ", "relics", panel_w)
	_add_section(content, "ПРОКЛЯТЫЕ ЗЕЛЬЯ", "potions", panel_w)
	_add_section(content, "ПРОКЛЯТОЕ СНАРЯЖЕНИЕ", "gear", panel_w)

	var back = Button.new()
	back.name = "DarkShopBackButton"
	back.text = "НАЗАД В ЛАВКУ"
	back.position = Vector2(panel_x + panel_w * 0.5 - 140.0, _game.VH - 74.0)
	back.size = Vector2(280.0, 52.0)
	back.add_theme_font_size_override("font_size", 16)
	_game._style_clean_gothic_button(back, Color("bd6878"))
	back.pressed.connect(close_dark_shop)
	overlay.add_child(back)
	_game._animate_modal_entrance(scroll, 0.04)

func _add_candles(overlay: Control) -> void:
	var spots := [Vector2(0.05, 0.12), Vector2(0.09, 0.30), Vector2(0.46, 0.43), Vector2(0.95, 0.47), Vector2(0.26, 0.55)]
	for spot in spots:
		var flame = ColorRect.new()
		flame.size = Vector2(70.0, 70.0)
		flame.position = Vector2(spot.x * _game.VW - 35.0, spot.y * _game.VH - 35.0)
		flame.color = Color(0.72, 0.34, 1.0, 0.10)
		flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(flame)
		var flicker: Tween = flame.create_tween().set_loops()
		flicker.tween_property(flame, "color", Color(0.80, 0.40, 1.0, 0.20), randf_range(0.35, 0.8))
		flicker.tween_property(flame, "color", Color(0.60, 0.25, 0.9, 0.06), randf_range(0.35, 0.8))

func _item_texture(kind: String, item_name: String) -> Texture2D:
	match kind:
		"relics":
			return _game._relic_art_texture(item_name, str(_game.RELICS[item_name].get("rarity", "rare")))
		"potions":
			var info: Dictionary = _game.POTION_DEFS[item_name]
			var key := str(info.get("icon", ""))
			if _game.POTION_ICON_TEXTURES.has(key): return _game.POTION_ICON_TEXTURES[key]
			return _game.make_game_icon_art(item_name, "potion", info.get("color", Color("9a4ad8")), key)
		"gear":
			# V85: своя иконка проклятого предмета из атласа (кинжал, клинок шёпота, доспех пепла…).
			# Раньше лавка рисовала общий процедурный меч для всего снаряжения.
			var slot_key := str(_game.EQUIP_DEFS[item_name].get("slot", ""))
			var supplied: Texture2D = _game.EquipmentIconLibrary.get_equipment_icon(item_name)
			if supplied != null: return supplied
			return _game._equipment_art_texture(item_name, slot_key)
	return null

func _item_desc(kind: String, item_name: String) -> String:
	match kind:
		"cards": return str(_game.CARDS[item_name].get("desc", ""))
		"relics": return str(_game.RELICS[item_name].get("desc", ""))
		"potions": return str(_game.POTION_DEFS[item_name].get("desc", ""))
		"gear": return str(_game.EQUIP_DEFS[item_name].get("desc", ""))
	return ""

func _item_exists(kind: String, item_name: String) -> bool:
	match kind:
		"cards": return _game.CARDS.has(item_name)
		"relics": return _game.RELICS.has(item_name)
		"potions": return _game.POTION_DEFS.has(item_name)
		"gear": return _game.EQUIP_DEFS.has(item_name)
	return false

func _add_section(content: VBoxContainer, caption: String, kind: String, panel_w: float) -> void:
	var items: Array = _game.dark_shop_stock.get(kind, [])
	var head = Label.new()
	head.text = caption
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 17)
	head.add_theme_color_override("font_color", Color("d6a8ff"))
	head.add_theme_color_override("font_outline_color", Color("08020f"))
	head.add_theme_constant_override("outline_size", 3)
	content.add_child(head)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(panel_w - 24.0, 0.0)
	content.add_child(row)
	var shown := 0
	for idx in items.size():
		var item_name := str(items[idx])
		if item_name == "" or not _item_exists(kind, item_name): continue
		row.add_child(_make_slot(kind, idx, item_name, panel_w))
		shown += 1
	if shown == 0:
		var empty = Label.new()
		empty.text = "— распродано —"
		empty.add_theme_color_override("font_color", Color("8f7aa8"))
		row.add_child(empty)

func _make_slot(kind: String, idx: int, item_name: String, panel_w: float) -> Control:
	# V85: вёрстка слота переписана. Все размеры фиксированы, иконка — в круглом медальоне
	# с обрезкой, кнопки цены — плоские плашки без «шипов» (старая рамка съедала текст «HP кровью»).
	var slot_w := minf(250.0, (panel_w - 60.0) / 3.0)
	var is_card := kind == "cards"
	# V91: карта в родной пропорции 186:260 (раньше высоту срезало до 268 — карты выглядели «широкими»).
	var card_w: float = minf(slot_w - 66.0, 184.0)
	var card_h: float = card_w * 260.0 / 186.0
	var slot_h := (card_h + 150.0) if is_card else 320.0
	var slot = Panel.new()
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	slot.custom_minimum_size = Vector2(slot_w, slot_h)
	slot.size = Vector2(slot_w, slot_h)
	slot.clip_contents = true
	slot.add_theme_stylebox_override("panel", _dark_frame_style(kind))
	slot.tooltip_text = "%s\n%s" % [item_name, _item_desc(kind, item_name)]
	_add_frame_ornaments(slot, Vector2(slot_w, slot_h))
	var y := 36.0
	if is_card:
		_game._architecture_modules["heritage"].mark_card_seen(item_name)
		var frame_w: float = card_w
		var frame_h: float = card_h
		var card_frame = _game.make_card_frame(_game.card_info(item_name), item_name, false, Vector2(frame_w, frame_h))
		card_frame.position = Vector2((slot_w - frame_w) * 0.5, y)
		card_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(card_frame)
		y += frame_h + 10.0
		var note = Label.new()
		note.text = "Проклятая карта\nостанется в колоде навсегда"
		note.position = Vector2(34.0, y - 2.0)
		note.size = Vector2(slot_w - 68.0, 36.0)
		note.custom_minimum_size = Vector2(0.0, 40.0)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.clip_text = true
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 11)
		note.add_theme_color_override("font_color", Color("c99ae8"))
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(note)
	else:
		var medal = Panel.new()
		medal.name = "Medallion"
		medal.position = Vector2(slot_w * 0.5 - 46.0, y + 6.0)
		medal.size = Vector2(92.0, 92.0)
		medal.clip_contents = true
		var msb := StyleBoxFlat.new()
		msb.bg_color = Color(0.10, 0.03, 0.16, 0.95)
		msb.border_color = Color("b46ae8")
		msb.set_border_width_all(2)
		msb.set_corner_radius_all(46)
		msb.shadow_color = Color(0.55, 0.15, 0.85, 0.45)
		msb.shadow_size = 10
		medal.add_theme_stylebox_override("panel", msb)
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(medal)
		# Пульсирующая проклятая аура медальона.
		var aura_tw: Tween = medal.create_tween().set_loops()
		aura_tw.tween_property(medal, "modulate", Color(1.18, 0.95, 1.25, 1.0), 1.6).set_trans(Tween.TRANS_SINE)
		aura_tw.tween_property(medal, "modulate", Color(1, 1, 1, 1), 1.6).set_trans(Tween.TRANS_SINE)
		var icon = TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(60.0, 60.0)
		icon.texture = _item_texture(kind, item_name)
		icon.position = Vector2(16.0, 16.0)
		icon.size = Vector2(60.0, 60.0)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal.add_child(icon)
		y += 110.0
		var name_lbl = Label.new()
		name_lbl.text = item_name
		name_lbl.position = Vector2(34.0, y)
		name_lbl.size = Vector2(slot_w - 68.0, 24.0)
		name_lbl.custom_minimum_size = Vector2(slot_w - 68.0, 24.0)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", Color("f1d49a"))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(name_lbl)
		y += 28.0
		var desc = Label.new()
		desc.text = _item_desc(kind, item_name)
		desc.position = Vector2(34.0, y)
		desc.size = Vector2(slot_w - 68.0, slot_h - y - 84.0)
		desc.custom_minimum_size = Vector2(slot_w - 68.0, slot_h - y - 84.0)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc.max_lines_visible = 5
		desc.clip_text = true
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", Color("d6c8e8"))
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(desc)
	var gold_cost := gold_price(kind, item_name)
	var blood_cost := blood_price(kind, item_name)
	var gap := 8.0
	var half := (slot_w - 68.0 - gap) * 0.5
	var pay_gold = Button.new()
	pay_gold.name = "DarkShopGold_%s_%d" % [kind, idx]
	pay_gold.text = "%d Я-коинов" % gold_cost
	pay_gold.position = Vector2(34.0, slot_h - 74.0)
	pay_gold.size = Vector2(half, 36.0)
	pay_gold.clip_text = true
	pay_gold.add_theme_font_size_override("font_size", 12)
	pay_gold.tooltip_text = "Скидка 20%% за Я-коины (было %d)" % _base_price(kind, item_name)
	_style_price_button(pay_gold, Color("d5a85c") if _game.gold >= gold_cost else Color("8a5a5e"))
	pay_gold.pressed.connect(_buy.bind(kind, idx, "gold"))
	slot.add_child(pay_gold)
	var pay_blood = Button.new()
	pay_blood.name = "DarkShopBlood_%s_%d" % [kind, idx]
	pay_blood.text = "−%d HP" % blood_cost
	pay_blood.position = Vector2(34.0 + half + gap, slot_h - 74.0)
	pay_blood.size = Vector2(half, 36.0)
	pay_blood.clip_text = true
	pay_blood.add_theme_font_size_override("font_size", 13)
	pay_blood.tooltip_text = "Заплатить кровью: −%d HP" % blood_cost
	_style_price_button(pay_blood, Color("e0506e") if _game.player_hp > blood_cost else Color("5a3040"))
	pay_blood.disabled = _game.player_hp <= blood_cost
	pay_blood.pressed.connect(_buy.bind(kind, idx, "blood"))
	slot.add_child(pay_blood)
	return slot

## V85: своя готическая рамка тёмной лавки — двойной контур, «кровавая» подложка и
## угловые шипы-ромбы. Не используется нигде больше, чтобы лавка смотрелась особенно.
func _dark_frame_style(kind: String) -> StyleBox:
	# V91: сгенерированная готическая рамка (железо, аметисты, руны) — 9-patch, углы не тянутся.
	var path := "res://assets/ui/dark_shop/slot_frame.png"
	if ResourceLoader.exists(path):
		var st := StyleBoxTexture.new()
		st.texture = load(path) as Texture2D
		st.texture_margin_left = 28
		st.texture_margin_right = 28
		st.texture_margin_top = 34
		st.texture_margin_bottom = 34
		st.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		st.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		if kind == "gear":
			st.modulate_color = Color(1.0, 0.82, 0.86)
		return st
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.025, 0.11, 0.95)
	style.border_color = Color("b04ad8")
	style.set_border_width_all(2)
	return style

func _add_frame_ornaments(slot: Control, size_v: Vector2) -> void:
	if ResourceLoader.exists("res://assets/ui/dark_shop/slot_frame.png"):
		return  # V91: орнамент уже нарисован в новой рамке
	# Внутренний тонкий контур.
	var inner = Panel.new()
	inner.position = Vector2(5.0, 5.0)
	inner.size = size_v - Vector2(10.0, 10.0)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0, 0, 0, 0)
	isb.border_color = Color(0.85, 0.55, 1.0, 0.28)
	isb.set_border_width_all(1)
	isb.set_corner_radius_all(2)
	inner.add_theme_stylebox_override("panel", isb)
	slot.add_child(inner)
	# Ромбы-шипы в углах и в центре верхней кромки.
	var spots: Array = [Vector2(6, 6), Vector2(size_v.x - 6, 6), Vector2(6, size_v.y - 6), Vector2(size_v.x - 6, size_v.y - 6), Vector2(size_v.x * 0.5, 4)]
	for i in spots.size():
		var gem = ColorRect.new()
		var gsz: float = 10.0 if i < 4 else 12.0
		gem.size = Vector2(gsz, gsz)
		gem.pivot_offset = gem.size * 0.5
		gem.position = (spots[i] as Vector2) - gem.size * 0.5
		gem.rotation = PI * 0.25
		gem.color = Color("e7b8ff") if i == 4 else Color("9a3ad0")
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(gem)
	# Тихое пульсирующее свечение верхнего ромба.
	var top_gem: ColorRect = slot.get_child(slot.get_child_count() - 1) as ColorRect
	if top_gem != null:
		var tw: Tween = top_gem.create_tween().set_loops()
		tw.tween_property(top_gem, "modulate", Color(1.4, 1.0, 1.5, 1.0), 1.2)
		tw.tween_property(top_gem, "modulate", Color(1, 1, 1, 1), 1.2)

func _style_price_button(btn: Button, accent: Color) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.04, 0.13, 0.96) if state != "hover" else Color(accent.r * 0.32, accent.g * 0.20, accent.b * 0.32, 0.98)
		if state == "pressed": sb.bg_color = Color(accent.r * 0.45, accent.g * 0.25, accent.b * 0.40, 1.0)
		sb.border_color = accent if state != "disabled" else Color(accent.r, accent.g, accent.b, 0.4)
		sb.set_border_width_all(1 if state != "hover" else 2)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		if state == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
		btn.add_theme_stylebox_override(state, sb)
	btn.add_theme_color_override("font_color", accent.lightened(0.25))
	btn.add_theme_color_override("font_hover_color", Color("fff2dc"))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.45, 0.55))
	btn.focus_mode = Control.FOCUS_NONE

func _buy(kind: String, idx: int, method: String, replace_slot: int = -1) -> void:
	var items: Array = _game.dark_shop_stock.get(kind, [])
	if idx < 0 or idx >= items.size(): return
	var item_name := str(items[idx])
	if item_name == "" or not _item_exists(kind, item_name): return
	var gold_cost := gold_price(kind, item_name)
	var blood_cost := blood_price(kind, item_name)
	if kind == "potions" and _game.potions.size() >= _game.MAX_POTIONS and replace_slot < 0:
		# Сумка полна: сначала проверяем, хватает ли платы, потом предлагаем заменить зелье.
		if method == "gold" and _game.gold < gold_cost:
			_game._shop_need_more_gold()
			return
		if method != "gold" and _game.player_hp <= blood_cost:
			_game._show_dialogue("Тень качает головой: у тебя не хватит крови.", 2.4, Color("e58aa8"))
			return
		_game.show_potion_replace_dialog(item_name, func(slot: int) -> void: _buy(kind, idx, method, slot))
		return
	if method == "gold":
		if _game.gold < gold_cost:
			_game._shop_need_more_gold()
			return
		_game.gold -= gold_cost
	else:
		if _game.player_hp <= blood_cost:
			_game._show_dialogue("Тень качает головой: у тебя не хватит крови.", 2.4, Color("e58aa8"))
			return
		_game.player_hp -= blood_cost
	match kind:
		"cards": _game.deck.append(item_name)
		"relics": _game._obtain_relic(item_name)
		"potions":
			if replace_slot >= 0 and replace_slot < _game.potions.size():
				_game.potions[replace_slot] = item_name
			else:
				_game.potions.append(item_name)
		"gear":
			# Проклятое снаряжение верно своему описанию: приносит ещё одно проклятие в колоду.
			var curse_pool: Array = _game._curse_card_pool()
			if not curse_pool.is_empty():
				var extra_curse := str(curse_pool[randi() % curse_pool.size()])
				_game.deck.append(extra_curse)
				_game._show_dialogue("Тень улыбается. В колоду добавлено: %s." % extra_curse, 2.4, Color("e58aa8"))
			_game.put_on(item_name)
	items[idx] = ""
	_game.dark_shop_stock[kind] = items
	_game._play_shop_purchase_sound()
	_game.quest_counters["purchases"] = int(_game.quest_counters.get("purchases", 0)) + 1
	var heritage = _game._architecture_modules.get("heritage")
	if heritage != null:
		heritage.life_add("dark_shop_purchases", 1)
		if method == "gold": heritage.life_add("gold_spent", gold_cost)
		else: heritage.life_add("blood_spent", blood_cost)
	var ach_dark = _game._architecture_modules.get("achievements_v2")
	if ach_dark != null: ach_dark.on_dark_purchase()
	_game.unlock_achievement("cursed")
	_game.check_quests()
	_game.save_run_file()
	show_dark_shop()

func close_dark_shop() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		if _game.settings_panel == _overlay: _game.settings_panel = null
		_overlay.queue_free()
	_overlay = null
	if _shop_overlay != null and is_instance_valid(_shop_overlay):
		_shop_overlay.queue_free()
	_shop_overlay = null
	# Перерисовываем обычную лавку тихо: золото и HP могли измениться.
	_game.show_shop_room(true)
