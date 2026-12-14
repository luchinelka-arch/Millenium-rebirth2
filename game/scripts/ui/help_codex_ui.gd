extends "res://scripts/core/game_module_base.gd"

## КОДЕКС ЗНАНИЙ — окно «Помощь»: разделы справки и поиск по всем записям.
## Открывается из меню и из забега через show_help(). Закрытие — кнопка «ЗАКРЫТЬ» или Esc.

const SYNERGY_SCRIPT = preload("res://scripts/systems/card_synergy_system.gd")
const PANEL_SIZE := Vector2(1500, 900)
const SIDEBAR_W := 252.0
const CONTENT_X := 330.0
const CONTENT_W := 1146.0
const GOLD := Color("f0d7a4")
const ACCENT := Color("9b7ac9")
const TEXT := Color("e8e0f0")
const CARD_BG := Color(0.07, 0.075, 0.12, 0.96)
const RARITY_COLORS := {
	"common": Color("b8b8c0"),
	"rare": Color("63b9ff"),
	"epic": Color("c58bff"),
	"legendary": Color("f0cf8e"),
}
const RARITY_NAMES := {
	"common": "обычная",
	"rare": "редкая",
	"epic": "эпическая",
	"legendary": "легендарная",
}

var _current: String = "basics"
var _sections_data: Array = []
var _nav_titles: Dictionary = {}
var _nav_buttons: Dictionary = {}
var _dim: ColorRect = null
var _search: LineEdit = null
var _nav_box: VBoxContainer = null
var _heading: Label = null
var _scroll: ScrollContainer = null
var _pad: MarginContainer = null
var _list: VBoxContainer = null


func show_help() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		return
	_sections_data = _build_sections()
	_current = "basics"

	_dim = ColorRect.new()
	_dim.name = "HelpCodex"
	_dim.size = Vector2(_game.VW, _game.VH)
	_dim.color = Color(0, 0, 0, 0)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.z_index = 240
	_dim.z_as_relative = false
	_dim.set_meta("escape_closable", true)
	_dim.set_meta("escape_action", Callable(self, "close_help"))
	_game.add_child(_dim)
	_game.settings_panel = _dim
	_game._add_scene_backdrop(_dim, _game.TITLE_BACKGROUND_ART, 0.72)

	var panel: Panel = Panel.new()
	panel.clip_contents = true
	panel.position = Vector2(_game.VW * 0.5 - PANEL_SIZE.x * 0.5, _game.VH * 0.5 - PANEL_SIZE.y * 0.5)
	panel.size = PANEL_SIZE
	_game._style_fantasy_panel(panel, Color(0.018, 0.022, 0.048, 0.97), ACCENT, 16)
	_dim.add_child(panel)

	var title: Label = Label.new()
	title.text = "КОДЕКС ЗНАНИЙ"
	title.position = Vector2(40, 18)
	title.size = Vector2(700, 36)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", GOLD)
	panel.add_child(title)

	_search = LineEdit.new()
	_search.placeholder_text = "Поиск по кодексу…"
	_search.position = Vector2(24, 80)
	_search.size = Vector2(SIDEBAR_W, 40)
	_search.text_changed.connect(_on_search_changed)
	var search_sb := StyleBoxFlat.new()
	search_sb.bg_color = Color(0.06, 0.055, 0.10, 0.96)
	search_sb.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.7)
	search_sb.set_border_width_all(1)
	search_sb.set_corner_radius_all(7)
	search_sb.content_margin_left = 12
	_search.add_theme_stylebox_override("normal", search_sb)
	var search_focus := search_sb.duplicate() as StyleBoxFlat
	search_focus.border_color = GOLD
	_search.add_theme_stylebox_override("focus", search_focus)
	panel.add_child(_search)

	_nav_box = VBoxContainer.new()
	_nav_box.position = Vector2(24, 136)
	_nav_box.size = Vector2(SIDEBAR_W, 560)
	_nav_box.add_theme_constant_override("separation", 6)
	panel.add_child(_nav_box)
	_nav_buttons.clear()
	_nav_titles.clear()
	for sec in _sections_data:
		var sd: Dictionary = sec
		var sid: String = str(sd["id"])
		var btn: Button = Button.new()
		btn.name = "CodexTab_%s" % sid
		btn.custom_minimum_size = Vector2(SIDEBAR_W, 42)
		btn.add_theme_font_size_override("font_size", 14)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = str(sd["title"])
		btn.pressed.connect(_select_section.bind(sid))
		_style_tab(btn, false)
		_nav_box.add_child(btn)
		_nav_buttons[sid] = btn
		_nav_titles[sid] = str(sd["title"])

	var close_btn: Button = Button.new()
	close_btn.text = "ЗАКРЫТЬ"
	close_btn.position = Vector2(24, 820)
	close_btn.size = Vector2(SIDEBAR_W, 48)
	close_btn.add_theme_font_size_override("font_size", 16)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_tab(close_btn, false)
	close_btn.add_theme_color_override("font_color", GOLD)
	close_btn.pressed.connect(close_help)
	panel.add_child(close_btn)

	_heading = Label.new()
	_heading.position = Vector2(CONTENT_X, 80)
	_heading.size = Vector2(CONTENT_W, 36)
	_heading.add_theme_font_size_override("font_size", 22)
	_heading.add_theme_color_override("font_color", GOLD)
	panel.add_child(_heading)

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(CONTENT_X, 124)
	_scroll.size = Vector2(CONTENT_W, 696)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_scroll)

	_pad = MarginContainer.new()
	_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pad.add_theme_constant_override("margin_right", 14)
	_scroll.add_child(_pad)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_pad.add_child(_list)

	_update_nav()
	_render(true)


func close_help() -> void:
	var was_panel: bool = _dim != null and is_instance_valid(_dim) and _game.settings_panel == _dim
	if _dim and is_instance_valid(_dim):
		_dim.queue_free()
	if was_panel:
		_game.settings_panel = null
		_game._set_settings_background_controls_hidden(false)
	_dim = null


func _select_section(sid: String) -> void:
	_current = sid
	_search.text = ""
	_update_nav()
	_render(true)


func _on_search_changed(_new_text: String) -> void:
	_render(false)


func _update_nav() -> void:
	for sid in _nav_buttons.keys():
		var btn: Button = _nav_buttons[sid]
		var active: bool = str(sid) == _current
		btn.text = str(_nav_titles[sid])
		btn.modulate = Color(1, 1, 1, 1)
		_style_tab(btn, active)


func _render(animate: bool) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0

	var q: String = _search.text.strip_edges().to_lower()
	var entries: Array = []
	if q == "":
		_heading.text = _section_title(_current)
		entries = _section_entries(_current)
	else:
		for sec in _sections_data:
			var sd: Dictionary = sec
			for e in sd["entries"]:
				var ed: Dictionary = e
				var hay: String = (str(ed["title"]) + " " + str(ed["text"])).to_lower()
				if hay.contains(q):
					entries.append(ed)
		_heading.text = "Поиск: «%s» — совпадений: %d" % [q, entries.size()]

	if entries.is_empty():
		var empty: Label = Label.new()
		empty.text = "Ничего не найдено. Попробуйте другое слово."
		empty.add_theme_font_size_override("font_size", 16)
		empty.add_theme_color_override("font_color", TEXT)
		_list.add_child(empty)
	for ed in entries:
		_list.add_child(_make_card(ed))

	if animate:
		_list.modulate.a = 0.0
		_set_pad_left(20.0)
		var tw: Tween = _list.create_tween()
		tw.set_parallel(true)
		tw.tween_property(_list, "modulate:a", 1.0, 0.2)
		tw.tween_method(Callable(self, "_set_pad_left"), 20.0, 0.0, 0.2)
	else:
		_list.modulate.a = 1.0
		_set_pad_left(0.0)


func _set_pad_left(v: float) -> void:
	if _pad and is_instance_valid(_pad):
		_pad.add_theme_constant_override("margin_left", int(round(v)))


func _section_title(sid: String) -> String:
	return str(_nav_titles.get(sid, ""))


func _section_entries(sid: String) -> Array:
	for sec in _sections_data:
		var sd: Dictionary = sec
		if str(sd["id"]) == sid:
			return sd["entries"]
	return []


func _make_card(e: Dictionary) -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = CARD_BG
	sb.set_border_width_all(0)
	sb.border_width_left = 4
	var col_v: Variant = e.get("color", ACCENT)
	var col: Color = ACCENT
	if col_v is Color:
		col = col_v
	sb.border_color = col
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12.0)
	sb.content_margin_left = 18.0
	card.add_theme_stylebox_override("panel", sb)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var icon_v: Variant = e.get("icon", null)
	if icon_v is Texture2D:
		var tr: TextureRect = TextureRect.new()
		tr.custom_minimum_size = Vector2(40, 40)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture = icon_v
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(tr)

	var col_box: VBoxContainer = VBoxContainer.new()
	col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_box.add_theme_constant_override("separation", 4)
	row.add_child(col_box)

	var t: Label = Label.new()
	t.text = str(e.get("title", ""))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", GOLD)
	col_box.add_child(t)

	var body: RichTextLabel = RichTextLabel.new()
	body.bbcode_enabled = false
	body.fit_content = true
	body.scroll_active = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.text = str(e.get("text", ""))
	body.add_theme_font_size_override("normal_font_size", 15)
	body.add_theme_color_override("default_color", TEXT)
	col_box.add_child(body)
	return card


func _entry(title_text: String, body: String, icon: Texture2D, col: Color) -> Dictionary:
	return {"title": title_text, "text": body, "icon": icon, "color": col}


func _sec(sid: String, title_text: String, entries: Array) -> Dictionary:
	return {"id": sid, "title": title_text, "entries": entries}


func _status_icon(key: String) -> Texture2D:
	var icons: Dictionary = _game.STATUS_EFFECT_ICON_TEXTURES
	var raw: Variant = icons.get(key, null)
	if raw is Texture2D:
		return raw
	return null


func _status(key: String, title_text: String, body: String) -> Dictionary:
	return _entry(title_text, body, _status_icon(key), ACCENT)


func _build_sections() -> Array:
	var out: Array = []

	out.append(_sec("basics", "1. Основы забега", [
		_entry("Цель", "Проходите этажи до конца. Счётчик «Этаж N/MAX» вверху экрана показывает прогресс.", null, ACCENT),
		_entry("Карта", "Между боями выбирайте путь на карте. За каждой точкой — своя встреча.", null, ACCENT),
		_entry("Золото и здоровье", "Золото — рядом с монетой вверху. Здоровье — полоска игрока: при 0 HP забег заканчивается.", null, ACCENT),
		_entry("Раса", "Раса даёт постоянный бонус на весь забег. Список рас — в разделе «6. Расы».", null, ACCENT),
		_entry("Добор и колода", "В начале каждого хода вы добираете 5 карт (плюс бонусы). Когда колода добора пуста, сброс перемешивается в новую колоду.", null, ACCENT),
	]))

	out.append(_sec("controls", "2. Управление и кнопки", [
		_entry("Клавиши в бою", "Пробел — завершить ход. I — инвентарь, C — колода, P — зелья, L — реликвии, Q — квесты, T — древо талантов, K — спутники, B — бестиарий, O — достижения. Работают, когда открыта рука карт и не открыто другое окно.", null, ACCENT),
		_entry("Esc и Enter", "Esc закрывает верхнее окно и в бою отменяет выбор цели. Enter в древе талантов изучает выбранный талант.", null, ACCENT),
		_entry("Карты", "Карту можно перетащить на цель. Если энергии не хватает, подсказка карты сообщает об этом.", null, ACCENT),
		_entry("Счётчики колод в бою", "«Колода добора», «Сброс», «Сожжено» — наведите курсор, чтобы увидеть число карт. Сожжённые карты не возвращаются в этом бою.", null, ACCENT),
		_entry("Верхняя панель", "ЭНЕРГИЯ x/y, этаж, биом и Я-коины. Зелёный кружок с цифрой на «Журнале» — столько поручений выполнено и ждут награды.", null, ACCENT),
	]))

	out.append(_sec("battle", "3. Бой", [
		_entry("Ход", "Энергия тратится на карты. Ход заканчивается кнопкой конца хода или пробелом, после чего ходят враги.", null, ACCENT),
		_entry("Конец вашего хода", "Срабатывают эффекты, которые бьют в конце хода: яд, кровотечение, поджог. Блок сгорает после хода врагов.", null, ACCENT),
		_entry("Цели", "Атакующие карты требуют цель. Кнопка «ОТМЕНА» или Esc снимает выбор.", null, ACCENT),
	]))

	out.append(_sec("effects", "4. Эффекты и статусы", [
		_status("poison", "Яд", "Урон в конце хода. Счётчик убывает на 1 каждый ход."),
		_status("burn", "Поджог", "Урон в конце хода. Масло усиливает поджог: +3 за каждую единицу масла; масло тратится по 1. «Подрыв» мгновенно бьёт ×2 урона тика (улучшенный — ×3), половина поджога остаётся."),
		_status("oil", "Масло", "Тратится на усиление поджога: +3 урона в тик за каждую единицу."),
		_status("chill", "Иней", "Ставят ледяные карты и любая заморозка. Пока держится (2 хода) — враг получает +25% урона от ВСЕГО: атак, яда, поджога, спутников. Лёд — поддержка для любой колоды."),
		_status("bleed", "Кровотечение", "Урон N в конце хода, затем счётчик −1."),
		_status("weakness", "Слабость", "−25% урона, 2 хода."),
		_status("vulnerability", "Уязвимость", "×1.5 входящего урона, 2 хода."),
		_status("thorns", "Шипы", "Ответный урон атакующему."),
		_status("block", "Блок", "Поглощает урон. Сгорает после хода врагов — кроме карты «Бастион», которая сохраняет блок."),
		_status("frozen", "Заморозка", "Враг пропускает следующий ход и получает Иней. Даже если враг сопротивляется заморозке, Иней всё равно ложится."),
		_status("regeneration", "Регенерация", "+HP каждый ход."),
		_status("battle_strength", "Сила боя", "+урон каждой атаки до конца боя."),
		_status("exhaust_pile", "Сожжение («Сжигается»)", "Карта уходит в Пепел до конца боя. После боя все карты возвращаются в колоду."),
		_status("discard_pile", "Сброс", "Сюда уходят сыгранные и сброшенные карты до перемешивания."),
		_entry("Удержание", "Карта с удержанием не сбрасывается в конце хода.", null, ACCENT),
	]))

	out.append(_sec("groups", "5. Группы карт", _group_entries()))
	out.append(_sec("races", "6. Расы", _race_entries()))
	out.append(_sec("items", "7. Реликвии и снаряжение", _item_entries()))

	out.append(_sec("shops", "8. Магазины", [
		_entry("Обычная лавка", "Карты, реликвии, снаряжение, полка из 3 зелий, лечение, удаление проклятия и доска объявлений.", null, ACCENT),
		_entry("Доска объявлений", "Бесплатные поручения-свитки: на доске не больше 3, активных — тоже до 3. Прогресс и награда — во вкладке «Квесты» (Q). У части поручений есть срок в этажах. Свиток с зелёной печатью «СПУТНИК» — поручение будущего союзника.", null, ACCENT),
		_entry("Тёмный Магазинчик", "Открывается из лавки при 3+ проклятиях в колоде. Продаёт только проклятые карты, реликвии, зелья и снаряжение. Оплата на выбор: Я-коины со скидкой 20% или здоровье «кровью». Проклятое снаряжение добавляет проклятие в колоду.", null, Color("6fcf4a")),
	]))

	out.append(_sec("curses", "9. Проклятия", [
		_entry("Что это", "Проклятия — карты-помехи в колоде. Попавшее в колоду проклятие остаётся НАВСЕГДА, пока его не снимут (костёр, лавка, события). Виды: боль (−HP каждый ход), слабость (−сила), тьма (−энергия), урон при доборе, хаос.", null, Color("c58bff")),
		_entry("Снятие", "Снимаются у костра («Очищение» — видно саму карту проклятия), в лавке и в некоторых событиях.", null, Color("c58bff")),
		_entry("Демон", "Игрок с 3+ проклятиями или расой-демоном считается демоном: добор проклятия даёт +1 энергию вместо вреда.", null, Color("c58bff")),
		_entry("Скверна", "Карты Скверны усиливаются за каждое проклятие в колоде.", null, Color("c58bff")),
	]))

	out.append(_sec("events", "10. События и кубик судьбы", [
		_entry("Выбор в событии", "Варианты показаны с подсказкой цены и риска. Читайте текст перед выбором.", null, ACCENT),
		_entry("Испытание судьбы (d20)", "Большинство событий решается броском d20. Таблица исходов видна заранее. 1 — критический провал, 20 — критический успех. В тёмных событиях каждое проклятие добавляет +1 к броску.", null, ACCENT),
		_entry("Сделки", "Иногда ценой выбора становится проклятие.", null, ACCENT),
	]))

	out.append(_sec("quests", "11. Квесты и спутники", [
		_entry("Квесты", "Вкладка «Квесты» (клавиша Q в бою): активные поручения, прогресс и награды. Поручения берутся на доске объявлений в лавке. Если наградой выпала карта, реликвия или зелье — предложат 3 на выбор, от награды можно отказаться.", null, ACCENT),
		_entry("Спутники", "Спутники не приходят сами: сначала выполни их поручение с доски объявлений (зелёная печать «СПУТНИК»). После этого спутник предложит присоединиться — можно принять или отказаться. Панель спутников — клавиша K в бою.", null, ACCENT),
		_entry("Древо талантов", "Клавиша T в бою открывает древо талантов. Выбери узел и нажми Enter, чтобы изучить.", null, ACCENT),
		_entry("Древо наследия", "Открывается из главного меню.", null, ACCENT),
	]))

	var ach_n: int = int(_game.ACHIEVEMENTS.size())
	out.append(_sec("records", "12. Достижения и архив", [
		_entry("Летопись достижений", "Всего достижений: %d. Открывается из главного меню или клавишей O в бою." % ach_n, null, ACCENT),
		_entry("Архив карт", "Карта открывается, когда вы её встретили: в руке, в награде или на витрине. Ненайденные карты — «???». Сверху — фильтр по группам.", null, ACCENT),
		_entry("Статистика", "Сводка по забегам и боям — кнопка «СТАТИСТИКА» в главном меню.", null, ACCENT),
		_entry("Эта справка", "Слева — разделы, сверху — поиск по всем разделам сразу.", null, ACCENT),
	]))

	return out


func _group_entries() -> Array:
	var out: Array = []
	var arch_map: Dictionary = SYNERGY_SCRIPT.ARCHETYPES
	var counts: Dictionary = {}
	var cards: Dictionary = _game.CARDS
	for cname in cards.keys():
		var info_v: Variant = cards[cname]
		if not (info_v is Dictionary):
			continue
		var info: Dictionary = info_v
		var a: String = str(info.get("arch", ""))
		counts[a] = int(counts.get(a, 0)) + 1
	out.append(_entry("Что такое группа", "Карты делятся на группы (архетипы). Карты одной группы усиливают друг друга; подсказка к каждой группе описывает её механику.", null, ACCENT))
	for aid in arch_map.keys():
		var ad: Dictionary = arch_map[aid]
		var n: int = int(counts.get(str(aid), 0))
		var col: Color = ad["color"]
		out.append(_entry("%s — карт: %d" % [str(ad["title"]), n], str(ad["hint"]), null, col))
	out.append(_entry("Новые карты", "Кровь: «Багровый обет» — каждая потеря своего HP даёт +1 силу боя; «Шрамы ярости». Скверна: «Голос проклятых» — проклятие в руке даёт блок и урон. Пепел: «Пламя жертвенника» — сжигание даёт силу.", null, ACCENT))
	return out


func _race_entries() -> Array:
	var out: Array = []
	var races: Dictionary = _game.RACES
	for rname in races.keys():
		var rd: Dictionary = races[rname]
		var rarity: String = str(rd.get("rarity", "common"))
		var col: Color = RARITY_COLORS.get(rarity, ACCENT)
		var rarity_name: String = str(RARITY_NAMES.get(rarity, rarity))
		out.append(_entry("%s — %s" % [str(rname), rarity_name], str(rd.get("desc", "")), null, col))
	return out


func _item_entries() -> Array:
	var out: Array = []
	out.append(_entry("Реликвии", "Постоянные предметы с эффектом на весь забег. Всего в игре: %d. Список — в инвентаре (I)." % int(_game.RELICS.size()), null, ACCENT))
	out.append(_entry("Зелья", "Всего в игре: %d. Одновременно можно носить до %d. Открыть — клавиша P в бою." % [int(_game.POTION_DEFS.size()), int(_game.MAX_POTIONS)], null, ACCENT))
	out.append(_entry("Снаряжение", "Всего предметов снаряжения: %d. Подробности — в инвентаре (I)." % int(_game.EQUIP_DEFS.size()), null, ACCENT))
	return out


## V85: вкладки разделов кодекса — в стиле карточек справа (тёмная плашка с цветной
## полосой слева), вместо старых «шипастых» кнопок. Активная — золотая полоса и подсветка.
func _style_tab(btn: Button, active: bool) -> void:
	var base := StyleBoxFlat.new()
	base.bg_color = Color(0.085, 0.075, 0.13, 0.96) if not active else Color(0.17, 0.12, 0.25, 0.98)
	base.border_color = GOLD if active else Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.55)
	base.border_width_left = 4
	base.border_width_top = 0 if not active else 1
	base.border_width_right = 0 if not active else 1
	base.border_width_bottom = 0 if not active else 1
	base.set_corner_radius_all(7)
	base.content_margin_left = 16
	base.content_margin_right = 10
	if active:
		base.shadow_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.22)
		base.shadow_size = 6
	var hover := base.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.15, 0.11, 0.22, 0.99)
	hover.border_color = GOLD
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.20, 0.14, 0.29, 1.0)
	btn.add_theme_stylebox_override("normal", base)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", base)
	btn.add_theme_color_override("font_color", Color("f1d49a") if active else Color("d9cdea"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("f1d49a"))
