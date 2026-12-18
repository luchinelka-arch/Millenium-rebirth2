extends RefCounted

## V84: общий набор оформления окон в стиле «Руни» — пиксельные уголки, разделители,
## самоцветы и иконки наград из уже существующих ассетов игры. Используется доской
## объявлений, окном события, броском костей и итогом встречи, чтобы все эти окна
## выглядели одинаково и не рисовались «прямоугольниками из ColorRect».
## Модуль статический: не хранит состояние и не трогает игру.

const CORNER_GOLD_TL: Texture2D = preload("res://assets/ui/v60/decor_v60/corner_gold_tl.png")
const CORNER_GOLD_TR: Texture2D = preload("res://assets/ui/v60/decor_v60/corner_gold_tr.png")
const CORNER_VIOLET_TL: Texture2D = preload("res://assets/ui/v60/decor_v60/corner_violet_tl.png")
const CORNER_VIOLET_TR: Texture2D = preload("res://assets/ui/v60/decor_v60/corner_violet_tr.png")
const DIVIDER_GOLD: Texture2D = preload("res://assets/ui/v60/decor_v60/divider_gold_short.png")
const DIVIDER_SILVER: Texture2D = preload("res://assets/ui/v60/decor_v60/divider_silver_center.png")
const DIVIDER_VIOLET: Texture2D = preload("res://assets/ui/v60/decor_v60/divider_violet_center.png")
const ORNAMENT_LEFT: Texture2D = preload("res://assets/ui/v60/decor_v60/vertical_ornament_left.png")
const ORNAMENT_RIGHT: Texture2D = preload("res://assets/ui/v60/decor_v60/vertical_ornament_right.png")
const GEM_MEDALLIONS: Texture2D = preload("res://assets/ui/v60/decor_v60/gem_medallions.png")

const ICON_GOLD: Texture2D = preload("res://assets/ui/custom/coin.png")
const ICON_HEART: Texture2D = preload("res://assets/ui/custom/hp_heart_ui.png")
const ICON_CARD: Texture2D = preload("res://assets/ui/nav_icons/deck.png")
const ICON_RELIC: Texture2D = preload("res://assets/ui/nav_icons/relics.png")
const ICON_SCROLL: Texture2D = preload("res://assets/ui/nav_icons/journal.png")
const ICON_POTION: Texture2D = preload("res://assets/ui/nav_icons/potions.png")
const ICON_GEAR: Texture2D = preload("res://assets/ui/nav_icons/inventory.png")
const ICON_STRENGTH: Texture2D = preload("res://assets/ui/status_effects/battle_strength.png")
const ICON_CURSE: Texture2D = preload("res://assets/ui/status_effects/abyss_mutation.png")
const ICON_REGEN: Texture2D = preload("res://assets/ui/status_effects/regeneration.png")
const ICON_BLOCK: Texture2D = preload("res://assets/ui/status_effects/block.png")
const ICON_POISON: Texture2D = preload("res://assets/ui/status_effects/poison.png")
const ICON_THORNS: Texture2D = preload("res://assets/ui/status_effects/thorns.png")
const ICON_ENERGY: Texture2D = preload("res://assets/ui/custom/energy_rune.png")
const ICON_SWORD: Texture2D = preload("res://assets/ui/custom/hud_sword.png")
const ICON_BLOOD: Texture2D = preload("res://assets/ui/status_effects/bleed.png")

const INK := Color(0.030, 0.024, 0.052, 0.96)
const INK_SOFT := Color(0.070, 0.052, 0.110, 0.86)
const GOLD := Color("e0bd79")
const GOLD_LIGHT := Color("f6deaa")
const VIOLET := Color("9874c8")
const VIOLET_LIGHT := Color("cdb2f2")
const PARCH_TEXT := Color("e9e2f2")
const GOOD := Color("8fd19a")
const BAD := Color("e2737b")

## Тёмная «бархатная» поверхность окна с тонкой кромкой и тенью.
static func surface(bg: Color = INK, edge: Color = VIOLET, radius: int = 10, border: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(edge.r, edge.g, edge.b, 0.62)
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.62)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	sb.anti_aliasing = true
	return sb

static func _tex_rect(tex: Texture2D, pos: Vector2, size_v: Vector2, flip_v: bool = false) -> TextureRect:
	var r := TextureRect.new()
	# Порядок важен: сначала режим растяжения, потом размер — иначе Godot
	# оставляет минимальный размер по текстуре и картинка «вылезает».
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.position = pos
	r.size = size_v
	r.flip_v = flip_v
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## Готовая панель окна: поверхность, четыре пиксельных уголка и боковые орнаменты.
## accent: "gold" или "violet".
static func make_window(parent: Control, pos: Vector2, size_v: Vector2, accent: String = "gold") -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = size_v
	panel.pivot_offset = size_v * 0.5
	var edge: Color = GOLD if accent == "gold" else VIOLET
	panel.add_theme_stylebox_override("panel", surface(INK, edge, 10, 2))
	parent.add_child(panel)
	decorate(panel, accent)
	return panel

static func decorate(panel: Control, accent: String = "gold") -> void:
	var tl: Texture2D = CORNER_GOLD_TL if accent == "gold" else CORNER_VIOLET_TL
	var tr: Texture2D = CORNER_GOLD_TR if accent == "gold" else CORNER_VIOLET_TR
	var c: float = clampf(minf(panel.size.x, panel.size.y) * 0.16, 64.0, 104.0)
	var w: float = panel.size.x
	var h: float = panel.size.y
	panel.add_child(_tex_rect(tl, Vector2(-6, -6), Vector2(c, c)))
	panel.add_child(_tex_rect(tr, Vector2(w - c + 6.0, -6), Vector2(c, c)))
	panel.add_child(_tex_rect(tl, Vector2(-6, h - c + 6.0), Vector2(c, c), true))
	panel.add_child(_tex_rect(tr, Vector2(w - c + 6.0, h - c + 6.0), Vector2(c, c), true))
	if h >= 360.0:
		var oh: float = minf(266.0, h * 0.42)
		var ow: float = oh * 46.0 / 266.0
		panel.add_child(_tex_rect(ORNAMENT_LEFT, Vector2(-ow * 0.5, (h - oh) * 0.5), Vector2(ow, oh)))
		panel.add_child(_tex_rect(ORNAMENT_RIGHT, Vector2(w - ow * 0.5, (h - oh) * 0.5), Vector2(ow, oh)))

## Пиксельный разделитель по центру панели.
static func divider(parent: Control, y: float, width: float, accent: String = "gold") -> TextureRect:
	var tex: Texture2D = DIVIDER_GOLD
	var ratio: float = 45.0 / 377.0
	if accent == "violet":
		tex = DIVIDER_VIOLET
		ratio = 62.0 / 506.0
	elif accent == "silver":
		tex = DIVIDER_SILVER
		ratio = 64.0 / 644.0
	var h: float = maxf(18.0, width * ratio)
	var d := _tex_rect(tex, Vector2((parent.size.x - width) * 0.5, y - h * 0.5), Vector2(width, h))
	parent.add_child(d)
	return d

## Самоцвет-медальон из атласа gem_medallions (0 — тёмный, 1 — фиолетовый, 2 — в золоте, 3 — большой).
static func gem(parent: Control, center: Vector2, size_px: float, index: int = 2) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = GEM_MEDALLIONS
	var frames := [Rect2(0, 22, 62, 50), Rect2(70, 22, 72, 50), Rect2(150, 16, 80, 62), Rect2(232, 6, 103, 84)]
	atlas.region = frames[clampi(index, 0, 3)]
	var g := _tex_rect(atlas, center - Vector2(size_px, size_px) * 0.5, Vector2(size_px, size_px))
	parent.add_child(g)
	return g

## Плашка-лента с текстом (тип события, заголовок доски).
static func ribbon(parent: Control, text: String, center_x: float, y: float, width: float, colour: Color, font_size: int = 16) -> Panel:
	var p := Panel.new()
	p.size = Vector2(width, 38)
	p.position = Vector2(center_x - width * 0.5, y)
	var sb := surface(Color(0.045, 0.034, 0.075, 0.98), colour, 19, 2)
	sb.shadow_size = 10
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	var l := Label.new()
	l.text = text
	l.size = p.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color("070510"))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	for side in [-1.0, 1.0]:
		var cx: float = width * 0.5 + side * (width * 0.5 - 2.0)
		gem(p, Vector2(cx, 19.0), 26.0, 1)
	return p

static func label(text: String, pos: Vector2, size_v: Vector2, font_size: int, colour: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_v
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color("070510"))
	l.add_theme_constant_override("outline_size", 2)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif size_v.x > 0.0:
		var face: Font = l.get_theme_font("font")
		var px := font_size
		while px > 11 and face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size_v.x - 3.0:
			px -= 1
		l.add_theme_font_size_override("font_size", px)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Иконка по ключу эффекта события/награды поручения.
static func reward_icon(key: String) -> Texture2D:
	match key:
		"gold": return ICON_GOLD
		"heal", "heal_full", "max_hp": return ICON_HEART
		"card_random", "upgrade_random_card", "remove_random_card", "draw_per_turn": return ICON_CARD
		"relic_random", "stone": return ICON_RELIC
		"potion_random": return ICON_POTION
		"equip_random": return ICON_GEAR
		"strength", "flat_dmg": return ICON_STRENGTH
		"curse", "curse_count": return ICON_CURSE
		"regen": return ICON_REGEN
		"block": return ICON_BLOCK
		"poison_player": return ICON_POISON
		"thorns": return ICON_THORNS
		"energy_per_turn", "max_energy": return ICON_ENERGY
		"start_battle": return ICON_SWORD
		"self_damage": return ICON_BLOOD
		"quest", "dice": return ICON_SCROLL
	return null

const _RARITY_WORDS := {"common": "обычная", "rare": "редкая", "epic": "эпическая", "legendary": "легендарная"}

static func rarity_word(r: String) -> String:
	return str(_RARITY_WORDS.get(r.to_lower(), r))

## Короткие подписи «иконка + текст» для словаря эффектов. Цены и выгоды разделены.
static func effect_chips(eff: Dictionary) -> Array:
	var out: Array = []
	var g: int = int(eff.get("gold", 0))
	if g > 0: out.append({"key": "gold", "text": "+%d" % g, "good": true})
	elif g < 0: out.append({"key": "gold", "text": "−%d" % (-g), "good": false})
	if eff.has("self_damage"): out.append({"key": "self_damage", "text": "−%d HP" % int(eff["self_damage"]), "good": false})
	if eff.has("heal"): out.append({"key": "heal", "text": "+%d HP" % int(eff["heal"]), "good": true})
	if eff.has("heal_full"): out.append({"key": "heal_full", "text": "полное лечение", "good": true})
	if eff.has("max_hp"):
		var mh: int = int(eff["max_hp"])
		out.append({"key": "max_hp", "text": ("+%d макс. HP" % mh) if mh >= 0 else ("−%d макс. HP" % (-mh)), "good": mh >= 0})
	if eff.has("card_random"):
		var cr: String = str(eff["card_random"])
		out.append({"key": "card_random", "text": "карта" if cr in ["true", "", "any"] else "карта: " + rarity_word(cr), "good": true})
	if eff.has("upgrade_random_card"): out.append({"key": "upgrade_random_card", "text": "улучшение карты", "good": true})
	if eff.has("remove_random_card"): out.append({"key": "remove_random_card", "text": "карта уйдёт", "good": false})
	if eff.has("relic_random"): out.append({"key": "relic_random", "text": "реликвия", "good": true})
	if eff.has("potion_random"): out.append({"key": "potion_random", "text": "зелье", "good": true})
	if eff.has("equip_random"): out.append({"key": "equip_random", "text": "снаряжение", "good": true})
	if eff.has("strength"):
		var s: int = int(eff["strength"])
		out.append({"key": "strength", "text": ("+%d сила" % s) if s >= 0 else ("−%d сила" % (-s)), "good": s >= 0})
	if eff.has("block"): out.append({"key": "block", "text": "+%d блок" % int(eff["block"]), "good": true})
	if eff.has("regen"): out.append({"key": "regen", "text": "регенерация", "good": true})
	if eff.has("thorns"): out.append({"key": "thorns", "text": "шипы", "good": true})
	if eff.has("flat_dmg"): out.append({"key": "flat_dmg", "text": "+%d урон" % int(eff["flat_dmg"]), "good": true})
	if eff.has("energy_per_turn") or eff.has("max_energy"): out.append({"key": "max_energy", "text": "+энергия", "good": true})
	if eff.has("draw_per_turn"): out.append({"key": "draw_per_turn", "text": "+добор", "good": true})
	if eff.has("poison_player"): out.append({"key": "poison_player", "text": "отравление", "good": false})
	if eff.has("curse") or eff.has("curse_count"): out.append({"key": "curse", "text": "проклятие навсегда", "good": false})
	if eff.has("stone"): out.append({"key": "stone", "text": "камень", "good": true})
	if eff.has("quest"): out.append({"key": "quest", "text": "поручение", "good": true})
	if eff.has("start_battle"): out.append({"key": "start_battle", "text": "бой", "good": false})
	if eff.has("random_effect"): out.append({"key": "relic_random", "text": "неизвестно", "good": true})
	return out

## Ряд иконок с подписями. Возвращает HBoxContainer, уже добавленный в parent.
static func chip_row(parent: Control, chips: Array, pos: Vector2, width: float, icon_px: float = 26.0, font_size: int = 15, centered: bool = true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = pos
	row.size = Vector2(width, icon_px + 4.0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER if centered else BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	for chip in chips:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tex: Texture2D = reward_icon(str(chip.get("key", "")))
		if tex != null:
			var ic := TextureRect.new()
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.texture = tex
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(icon_px, icon_px)
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(ic)
		var l := Label.new()
		l.text = str(chip.get("text", ""))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(0, icon_px)
		l.add_theme_font_size_override("font_size", font_size)
		l.add_theme_color_override("font_color", GOOD if bool(chip.get("good", true)) else BAD)
		l.add_theme_color_override("font_outline_color", Color("070510"))
		l.add_theme_constant_override("outline_size", 2)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
		row.add_child(box)
	return row


static func readable(parent: Control, text_label: Label) -> void:
	var pane := ScrollContainer.new()
	pane.name = "EventDescriptionScroll"
	pane.position = text_label.position
	pane.size = text_label.size
	pane.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(pane)
	text_label.custom_minimum_size = Vector2(0, pane.size.y)
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pane.add_child(text_label)

static func crest(parent: Control, key: String, at: Vector2) -> void:
	var seal := TextureRect.new()
	seal.texture = load("res://assets/ui/duo/%s.png" % key)
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.position = at
	seal.size = Vector2(36,36)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(seal)
