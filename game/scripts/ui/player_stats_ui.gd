extends "res://scripts/core/game_module_base.gd"

## V81 «Статистика» — экран итогов игрока в главном меню.
## Данные: meta["heritage"]["life"] (пополняется в heritage_service.finish_run), счётчики
## энциклопедий meta[...] и достижения. Ничего не пишет — только показывает.

const PANEL_SIZE := Vector2(1440, 880)

const ENDING_TITLES := {
	"good": "Свет во тьме",
	"neutral": "Тень на грани",
	"bad": "Падение замка",
	"true": "Истинное сияние",
	"dark": "Пучина тьмы",
}

func _life() -> Dictionary:
	var h = _game._architecture_modules.get("heritage")
	if h == null: return {}
	var st: Dictionary = h.state()
	var life = st.get("life", {})
	return life if life is Dictionary else {}

func _fmt_time(sec: int) -> String:
	sec = maxi(0, sec)
	var h := int(sec / 3600)
	var m := int((sec % 3600) / 60)
	if h > 0: return "%d ч %02d мин" % [h, m]
	if m > 0: return "%d мин" % m
	return "%d сек" % sec

func _num(v: int) -> String:
	var s := str(v)
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0 and s[i - 1] != "-": out = " " + out
	return out

func _arr_size(key: String) -> int:
	var v = _game.meta.get(key, [])
	return v.size() if v is Array else 0

func show_stats() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free()
	var life := _life()
	var dim := ColorRect.new()
	dim.name = "PlayerStatistics"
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
	var panel := Panel.new()
	panel.position = Vector2((_game.VW - PANEL_SIZE.x) / 2.0, (_game.VH - PANEL_SIZE.y) / 2.0)
	panel.size = PANEL_SIZE
	_game._style_fantasy_panel(panel, Color("120f1c"), Color("a7874b"), 16)
	dim.add_child(panel)
	var title := Label.new()
	title.text = "СТАТИСТИКА ПУТНИКА"
	title.position = Vector2(40, 18)
	title.size = Vector2(900, 36)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("f0cf8e"))
	panel.add_child(title)

	var runs := int(life.get("runs", 0))
	var wins := int(life.get("wins", 0))
	var deaths := int(life.get("deaths", 0))
	var winrate := 0.0 if runs <= 0 else float(wins) * 100.0 / float(runs)

	# Верхняя строка — крупные плашки
	var tiles := [
		["Время в игре", _fmt_time(int(life.get("play_sec", 0))), Color("f0cf8e")],
		["Забегов", _num(runs), Color("d9c8f0")],
		["Побед", _num(wins), Color("8fe38f")],
		["Поражений", _num(deaths), Color("ff8d8d")],
		["Процент побед", "%.0f%%" % winrate, Color("9fc8e8")],
	]
	var tw := (PANEL_SIZE.x - 80.0 - 4 * 16.0) / 5.0
	for i in tiles.size():
		_tile(panel, Vector2(40 + i * (tw + 16), 72), Vector2(tw, 104), str(tiles[i][0]), str(tiles[i][1]), tiles[i][2])

	# Три колонки
	var col_w := (PANEL_SIZE.x - 80.0 - 2 * 20.0) / 3.0
	var y0 := 196.0
	var col_h := PANEL_SIZE.y - y0 - 80.0
	_column(panel, Vector2(40, y0), Vector2(col_w, col_h), "БОЙ", [
		["Боёв проведено", _num(int(life.get("battles", 0)))],
		["Врагов повержено", _num(int(life.get("kills", 0)))],
		["Элитных врагов", _num(int(life.get("elites", 0)))],
		["Боссов побеждено", _num(int(life.get("bosses", 0)))],
		["Самый сильный удар", _num(int(life.get("best_hit", 0)))],
		["Урона нанесено", _num(int(life.get("dmg_dealt", 0)))],
		["Урона получено", _num(int(life.get("dmg_taken", 0)))],
		["Ходов сделано", _num(int(life.get("turns", 0)))],
		["Карт разыграно", _num(int(life.get("cards_played", 0)))],
		["Зелий выпито", _num(int(life.get("potions_used", 0)))],
		["Покупок в лавке", _num(int(life.get("shop_purchases", 0)))],
		["Сделок в Тёмной лавке", _num(int(life.get("dark_shop_purchases", 0)))],
		["Золота потрачено", _num(int(life.get("gold_spent", 0)))],
		["Отдано крови (HP)", _num(int(life.get("blood_spent", 0)))],
	])
	_column(panel, Vector2(40 + col_w + 20, y0), Vector2(col_w, col_h), "РЕКОРДЫ", [
		["Лучший этаж", _num(maxi(int(life.get("best_floor", 0)), int(_game.meta.get("best_floor", 0))))],
		["Больше всего убийств", _num(int(life.get("best_kills", 0)))],
		["Больше всего золота", _num(int(life.get("best_gold", 0)))],
		["Самая большая колода", _num(int(life.get("best_deck", 0)))],
		["Больше всего реликвий", _num(int(life.get("best_relics", 0)))],
		["Серия побед (лучшая)", _num(int(life.get("best_win_streak", 0)))],
		["Самый долгий забег", _fmt_time(int(life.get("longest_run_sec", 0)))],
		["Самая быстрая победа", "—" if int(life.get("fastest_win_sec", 0)) <= 0 else _fmt_time(int(life.get("fastest_win_sec", 0)))],
		["Золота собрано всего", _num(int(life.get("gold_total", 0)))],
		["Эха предков всего", _num(int(life.get("echo_total", 0)))],
	])
	var ends: Dictionary = life.get("endings", {}) if life.get("endings", {}) is Dictionary else {}
	var rows: Array = []
	for key in ENDING_TITLES.keys():
		var n := int(ends.get(key, 0))
		rows.append([str(ENDING_TITLES[key]), ("✓ ×%d" % n) if n > 0 else "не открыта"])
	rows.append(["", ""])
	var comp = _game._architecture_modules.get("compendium")
	var cp: Vector2i = comp.progress() if comp != null else Vector2i(_arr_size("cards_seen"), _game.CARDS.size())
	rows.append(["Карт в архиве", "%d / %d" % [cp.x, cp.y]])
	rows.append(["Существ в бестиарии", _num(_arr_size("enemies_seen"))])
	rows.append(["Реликвий найдено", _num(_arr_size("relics_seen"))])
	rows.append(["Достижений", "%d / %d" % [_arr_size("achievements"), _game.ACHIEVEMENTS.size()]])
	var races: Dictionary = life.get("races", {}) if life.get("races", {}) is Dictionary else {}
	var fav := ""
	var fav_n := 0
	for r in races.keys():
		var rr = races[r]
		if rr is Dictionary and int(rr.get("runs", 0)) > fav_n:
			fav_n = int(rr.get("runs", 0)); fav = str(r)
	rows.append(["Любимая раса", "—" if fav == "" else "%s (%d)" % [fav, fav_n]])
	_column(panel, Vector2(40 + 2 * (col_w + 20), y0), Vector2(col_w, col_h), "КОНЦОВКИ И КОЛЛЕКЦИИ", rows)

	# V91: фирменная кнопка «Закрыть» (как в Зале предков).
	var close: Button = _game._architecture_modules["ornate"].make_button("ЗАКРЫТЬ", Rect2(PANEL_SIZE.x / 2.0 - 130, PANEL_SIZE.y - 62, 260, 50), Color("e8c170"), 20)
	close.pressed.connect(func() -> void:
		dim.queue_free()
		_game.settings_panel = null)
	panel.add_child(close)

func _tile(parent: Control, pos: Vector2, sz: Vector2, caption: String, value: String, tint: Color) -> void:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	_game._style_fantasy_panel(p, Color("1b1628"), Color("6b5a8c"), 12)
	parent.add_child(p)
	var v := Label.new()
	v.text = value
	v.position = Vector2(0, 14)
	v.size = Vector2(sz.x, 46)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", 32)
	v.add_theme_color_override("font_color", tint)
	p.add_child(v)
	var c := Label.new()
	c.text = caption
	c.position = Vector2(0, 66)
	c.size = Vector2(sz.x, 24)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_theme_font_size_override("font_size", 14)
	c.add_theme_color_override("font_color", Color("b9add0"))
	p.add_child(c)

func _column(parent: Control, pos: Vector2, sz: Vector2, head: String, rows: Array) -> void:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	_game._style_fantasy_panel(p, Color("17132a"), Color("5c4e7a"), 12)
	parent.add_child(p)
	var h := Label.new()
	h.text = head
	h.position = Vector2(20, 14)
	h.size = Vector2(sz.x - 40, 28)
	h.add_theme_font_size_override("font_size", 17)
	h.add_theme_color_override("font_color", Color("e1c27b"))
	p.add_child(h)
	var y := 54.0
	for row in rows:
		if str(row[0]) == "":
			y += 14.0
			continue
		var k := Label.new()
		k.text = str(row[0])
		k.position = Vector2(20, y)
		k.size = Vector2(sz.x * 0.6, 24)
		k.add_theme_font_size_override("font_size", 15)
		k.add_theme_color_override("font_color", Color("cfc6e4"))
		p.add_child(k)
		var v := Label.new()
		v.text = str(row[1])
		v.position = Vector2(sz.x * 0.55, y)
		v.size = Vector2(sz.x * 0.45 - 20, 24)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_theme_font_size_override("font_size", 15)
		v.add_theme_color_override("font_color", Color("f3ead2"))
		p.add_child(v)
		y += 31.0
