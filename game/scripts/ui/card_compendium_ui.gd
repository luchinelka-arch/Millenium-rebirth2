extends "res://scripts/core/game_module_base.gd"

## V81 «Архив карт» — энциклопедия всех карт игры, как Бестиарий, только для карт.
## Карта открывается, когда игрок её встретил: увидел в руке, в награде или на витрине
## (meta["cards_seen"], см. heritage_service.mark_card_seen). Ненайденные карты —
## тёмные силуэты с «???». Сверху — фильтр по группам (архетипам) и счётчик прогресса.

const PANEL_SIZE := Vector2(1500, 900)
const CARD_SIZE := Vector2(160, 224)
const COLUMNS := 7
const PAGE_GAP := 14.0

var _filter := "all"
var _grid: GridContainer = null
var _progress_lbl: Label = null
var _detail_lbl: RichTextLabel = null
var _filter_buttons: Dictionary = {}

func _all_cards() -> Array:
	var out: Array = []
	for cname in _game.CARDS.keys():
		var info: Dictionary = _game.CARDS[cname]
		if bool(info.get("hidden", false)) or bool(info.get("quest_only", false)):
			continue
		if bool(info.get("coop", false)) and not NetSession.coop_active():
			continue
		out.append(str(cname))
	out.sort_custom(func(a, b) -> bool:
		var ra := _rarity_rank(str(_game.CARDS[a].get("rarity", "common")))
		var rb := _rarity_rank(str(_game.CARDS[b].get("rarity", "common")))
		if ra != rb: return ra < rb
		return str(a) < str(b))
	return out

func _rarity_rank(r: String) -> int:
	match r:
		"common": return 0
		"uncommon": return 1
		"rare": return 2
		"epic": return 3
		"legendary": return 4
	return 5

func _group_of(cname: String) -> String:
	var info: Dictionary = _game.CARDS.get(cname, {})
	if bool(info.get("curse", false)) or str(info.get("type", "")) == "curse":
		return "curses"
	var synergy = _game._architecture_modules.get("synergy")
	if synergy != null:
		var a := str(synergy.card_archetype(info))
		if a != "": return a
	return "neutral"

func _groups() -> Array:
	var out: Array = [["all", "Все", Color("e8d6a8")]]
	var synergy = _game._architecture_modules.get("synergy")
	if synergy != null:
		for key in synergy.ARCHETYPES.keys():
			var a: Dictionary = synergy.ARCHETYPES[key]
			out.append([str(key), str(a.get("title", key)), a.get("color", Color.WHITE)])
	out.append(["neutral", "Общие", Color("c9c9d6")])
	out.append(["curses", "Карты-проклятия", Color("8a5aa8")])
	return out

## Для экрана статистики: сколько карт архива открыто и сколько их всего.
func progress() -> Vector2i:
	var seen := _seen()
	var all_cards := _all_cards()
	var found := 0
	for cname in all_cards:
		if cname in seen: found += 1
	return Vector2i(found, all_cards.size())

func _seen() -> Array:
	var raw = _game.meta.get("cards_seen", [])
	return raw if raw is Array else []

func show_compendium() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free()
	_filter = "all"
	var dim := ColorRect.new()
	dim.name = "CardCompendium"
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_meta("escape_closable", true)
	dim.set_meta("escape_action", func() -> void:
		if is_instance_valid(dim): dim.queue_free()
		_game.settings_panel = null)
	var host: Node = _game.title_screen_layer if (_game.title_screen_layer and is_instance_valid(_game.title_screen_layer)) else _game
	host.add_child(dim)
	_game.settings_panel = dim
	_game._add_scene_backdrop(dim, _game.TITLE_BACKGROUND_ART, 0.78)
	# V90: пыль и лучи света в архиве (под панелью).
	var amb_arc = _game._architecture_modules.get("ambient_fx")
	if amb_arc != null:
		amb_arc.decorate_screen(dim, "archive", dim.get_child_count() - 1)
	var panel := Panel.new()
	panel.position = Vector2((_game.VW - PANEL_SIZE.x) / 2.0, (_game.VH - PANEL_SIZE.y) / 2.0)
	panel.size = PANEL_SIZE
	_game._style_fantasy_panel(panel, Color("120f1c"), Color("a7874b"), 16)
	dim.add_child(panel)

	var title := Label.new()
	title.text = "АРХИВ КАРТ"
	title.position = Vector2(40, 18)
	title.size = Vector2(700, 36)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("f0cf8e"))
	panel.add_child(title)
	_progress_lbl = Label.new()
	_progress_lbl.position = Vector2(42, 58)
	_progress_lbl.size = Vector2(900, 24)
	_progress_lbl.add_theme_font_size_override("font_size", 14)
	_progress_lbl.add_theme_color_override("font_color", Color("b9add0"))
	panel.add_child(_progress_lbl)

	# Фильтры по группам — V90: две строки (с Азартом и Золотом групп стало 13), подпись ужимается под ширину кнопки.
	var groups_all: Array = _groups()
	var per_row: int = int(ceil(float(groups_all.size()) / 2.0))
	var fw: float = (PANEL_SIZE.x - 72.0 - 6.0 * float(per_row - 1)) / float(per_row)
	_filter_buttons.clear()
	for gi in groups_all.size():
		var g: Array = groups_all[gi]
		var b := Button.new()
		b.text = str(g[1])
		b.position = Vector2(36.0 + float(gi % per_row) * (fw + 6.0), 88.0 + float(gi / per_row) * 40.0)
		b.size = Vector2(fw, 34)
		b.custom_minimum_size = Vector2(fw, 34)
		b.clip_text = true
		var fsz: int = 13
		var fnt: Font = b.get_theme_default_font()
		if fnt != null:
			while fsz > 10 and fnt.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > fw - 16.0:
				fsz -= 1
		b.add_theme_font_size_override("font_size", fsz)
		_game.style_button(b, g[2] if g[2] is Color else Color("8c7141"))
		b.add_theme_font_size_override("font_size", fsz)
		var key := str(g[0])
		b.pressed.connect(func() -> void:
			_filter = key
			_rebuild())
		panel.add_child(b)
		_filter_buttons[key] = b

	# Сетка карт
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(30, 172)
	scroll.size = Vector2(COLUMNS * (CARD_SIZE.x + PAGE_GAP) + 18, PANEL_SIZE.y - 242)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", int(PAGE_GAP))
	_grid.add_theme_constant_override("v_separation", int(PAGE_GAP))
	scroll.add_child(_grid)
	_grid.sort_children.connect(_paint_nearby)
	scroll.get_v_scroll_bar().value_changed.connect(func(_value): _paint_nearby())

	# Правая колонка — описание выбранной карты
	var side := Panel.new()
	side.position = Vector2(scroll.position.x + scroll.size.x + 12, 172)
	side.size = Vector2(PANEL_SIZE.x - side.position.x - 30, PANEL_SIZE.y - 242)
	_game._style_fantasy_panel(side, Color("19142a"), Color("6b5a8c"), 12)
	panel.add_child(side)
	_detail_lbl = RichTextLabel.new()
	_detail_lbl.bbcode_enabled = true
	_detail_lbl.position = Vector2(16, 16)
	_detail_lbl.size = side.size - Vector2(32, 32)
	_detail_lbl.add_theme_font_size_override("normal_font_size", 15)
	_detail_lbl.add_theme_color_override("default_color", Color("ddd6ee"))
	_detail_lbl.text = "[color=#f0cf8e]Выберите карту[/color]\n\nНайденные карты можно рассмотреть подробно. Ненайденные скрыты — встретьте их в бою, в награде или в лавке."
	side.add_child(_detail_lbl)

	# V91: фирменная кнопка «Закрыть» (как в Зале предков).
	var close: Button = _game._architecture_modules["ornate"].make_button("ЗАКРЫТЬ", Rect2(PANEL_SIZE.x / 2.0 - 130, PANEL_SIZE.y - 60, 260, 50), Color("e8c170"), 20)
	close.pressed.connect(func() -> void:
		dim.queue_free()
		_game.settings_panel = null)
	panel.add_child(close)
	_rebuild()

var _paint_list: Array = []
var _paint_queued := false
func _paint_nearby() -> void:
	if _paint_queued or not is_instance_valid(_grid) or not _grid.is_inside_tree(): return
	_paint_queued = true
	_game.get_tree().process_frame.connect(_draw_slice, CONNECT_ONE_SHOT)

func _draw_slice() -> void:
	_paint_queued = false
	if not is_instance_valid(_grid) or not _grid.is_visible_in_tree(): return
	var window := (_grid.get_parent() as Control).get_global_rect().grow(200)
	var budget := 6
	for record in _paint_list:
		var cell: Control = record[0]
		if not is_instance_valid(cell) or cell.get_child_count() != 0: continue
		if not window.intersects(cell.get_global_rect()): continue
		var view := _make_slot(str(record[1]),bool(record[2]))
		cell.add_child(view)
		budget -= 1
		if budget <= 0:
			_paint_nearby()
			return

func _rebuild() -> void:
	_paint_list.clear()
	if _grid == null or not is_instance_valid(_grid): return
	for ch in _grid.get_children():
		ch.queue_free()
	var seen := _seen()
	var all_cards := _all_cards()
	var total := 0
	var found := 0
	var shown := 0
	for cname in all_cards:
		var group := _group_of(cname)
		var discovered: bool = cname in seen
		total += 1
		if discovered: found += 1
		if _filter != "all" and group != _filter: continue
		shown += 1
		var cell := Control.new()
		cell.custom_minimum_size = CARD_SIZE
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(cell)
		_paint_list.append([cell,cname,discovered])
	_paint_nearby()
	_grid.queue_sort()
	var group_total := 0
	var group_found := 0
	for cname in all_cards:
		if _filter == "all" or _group_of(cname) == _filter:
			group_total += 1
			if cname in seen: group_found += 1
	_progress_lbl.text = "Открыто карт: %d / %d  ·  в разделе: %d / %d" % [found, total, group_found, group_total]
	for key in _filter_buttons.keys():
		var b: Button = _filter_buttons[key]
		b.modulate = Color.WHITE if key == _filter else Color(0.72, 0.72, 0.78)

func _make_slot(cname: String, discovered: bool) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = CARD_SIZE
	holder.size = CARD_SIZE
	if discovered:
		var frame: Button = _game.make_card_frame(_game.card_info(cname), cname, false, CARD_SIZE)
		frame.position = Vector2.ZERO
		frame.pressed.connect(func() -> void: _show_detail(cname))
		holder.add_child(frame)
	else:
		var back := Button.new()
		back.size = CARD_SIZE
		back.text = ""
		_game.style_button(back, Color("2a2538"))
		back.modulate = Color(0.55, 0.55, 0.65, 0.9)
		holder.add_child(back)
		var q := Label.new()
		q.text = "???"
		q.size = CARD_SIZE
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.add_theme_font_size_override("font_size", 34)
		q.add_theme_color_override("font_color", Color("7f7896"))
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(q)
		var rar := Label.new()
		rar.text = _rarity_title(str(_game.CARDS[cname].get("rarity", "common")))
		rar.position = Vector2(0, CARD_SIZE.y - 34)
		rar.size = Vector2(CARD_SIZE.x, 24)
		rar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rar.add_theme_font_size_override("font_size", 11)
		rar.add_theme_color_override("font_color", Color("8b84a3"))
		rar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(rar)
		back.pressed.connect(func() -> void:
			_detail_lbl.text = "[color=#9b93b8]Неизвестная карта[/color]\n\nРедкость: %s\n\nВстретьте её в бою, в награде или в лавке, чтобы открыть." % rar.text)
	return holder

func _rarity_title(r: String) -> String:
	match r:
		"common": return "Обычная"
		"uncommon": return "Необычная"
		"rare": return "Редкая"
		"epic": return "Эпическая"
		"legendary": return "Легендарная"
	return "Особая"

func _show_detail(cname: String) -> void:
	var info: Dictionary = _game.card_info(cname)
	var group := _group_of(cname)
	var gtitle := "Общие"
	var synergy = _game._architecture_modules.get("synergy")
	if group == "curses":
		gtitle = "Карта-проклятие"
	elif synergy != null and synergy.ARCHETYPES.has(group):
		gtitle = str(synergy.ARCHETYPES[group]["title"])
	var text := "[font_size=22][color=#f0cf8e]%s[/color][/font_size]\n" % cname
	text += "[color=#b9add0]%s · %s · стоимость %d[/color]\n\n" % [_rarity_title(str(info.get("rarity", "common"))), gtitle, int(info.get("cost", 0))]
	text += str(info.get("desc", "")) + "\n\n"
	if synergy != null:
		var hint := str(synergy.archetype_hint(info))
		if hint != "": text += "[color=#9fc8e8]%s[/color]\n" % hint
	_detail_lbl.text = text
