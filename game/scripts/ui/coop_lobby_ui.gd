extends "res://scripts/core/game_module_base.gd"
## Экран кооп-лобби: «Создать игру» / «Подключиться по IP». Открывается с титульного экрана.
## Оформлен как титульный экран игры: картина с Руни и Эйрой, логотип, меню-надписи без рамок, туман и угольки.

var _layer: Control = null
var _info: Label = null
var _info_panel: Panel = null
var _players_label: Label = null
var _err: Label = null
var _ip_edit: LineEdit = null
var _host_btn: Button = null
var _join_btn: Button = null
var _start_btn: Button = null
var _resume_btn: Button = null
var _nick_edit: LineEdit = null
var _diff_btns: Array = []
var _diff_caption: Label = null
var _trial_pick: OptionButton = null
var _settings_lbl: Label = null
var _hero_btns := {}      # "runi" / "eira" -> Button
var _hero_who := {}       # "runi" / "eira" -> Label (кто занял героя)
var _hero_mark := {}      # "runi" / "eira" -> ColorRect (подчёркивание выбранного)
const COOP_BG_PATH := "res://assets/scene_art/title_coop_rebirth.png"
const HEROES := [
	{"id": "runi", "name": "РУНИ", "color": "ffb86b"},
	{"id": "eira", "name": "ЭЙРА", "color": "8fc8ff"},
]
const DIFFS := [["Лошпедус", 0.35], ["Легко", 0.8], ["Норма", 1.0], ["Сложно", 1.3]]
var _mode := ""


## Картина лобби с двумя героями; если файла нет — обычный титульный фон.
func _coop_background() -> Texture2D:
	if ResourceLoader.exists(COOP_BG_PATH):
		var t := load(COOP_BG_PATH) as Texture2D
		if t != null:
			return t
	return _game.TITLE_BACKGROUND_ART


func _title_font() -> Font:
	return load(_game.TITLE_MENU_FONT_PATH) as Font


func _flat_box(bg: Color, border: Color, border_w: int = 1, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	return sb


func show_lobby() -> void:
	close_lobby()
	_mode = ""
	_layer = ColorRect.new()
	_layer.name = "CoopLobby"
	_layer.position = Vector2.ZERO
	_layer.size = Vector2(_game.VW, _game.VH)
	(_layer as ColorRect).color = Color(0.01, 0.005, 0.045, 1.0)
	_layer.z_index = 300
	_layer.z_as_relative = false
	_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(_layer)

	# Картина: Руни и Эйра на скале перед замком; слева тёмный туман под меню.
	var bg := TextureRect.new()
	bg.name = "CoopTitleBackground"
	bg.position = Vector2.ZERO
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.texture = _coop_background()
	bg.size = Vector2(_game.VW, _game.VH)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bg)
	var shade := ColorRect.new()
	shade.size = Vector2(_game.VW, _game.VH)
	shade.color = Color(0.006, 0.008, 0.028, 0.12)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(shade)
	# Лучи, туман, угольки, светлячки и руны — те же, что на титульном экране.
	var amb: Variant = _game._architecture_modules.get("ambient_fx")
	if amb != null:
		amb.decorate_screen(_layer, "title", _layer.get_child_count() - 1)
	# Мягкое затемнение под меню — читаемость надписей без рамок.
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.01, 0.005, 0.045, 0.74), Color(0.01, 0.005, 0.045, 0.46), Color(0.01, 0.005, 0.045, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 256
	gtex.height = 256
	var menu_shade := TextureRect.new()
	menu_shade.name = "CoopMenuShade"
	menu_shade.position = Vector2(-320.0, 330.0)
	menu_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_shade.texture = gtex
	menu_shade.size = Vector2(1180.0, 900.0)
	menu_shade.stretch_mode = TextureRect.STRETCH_SCALE
	menu_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(menu_shade)

	# Логотип игры в левом верхнем углу, как на титульном экране; свечение дышит.
	_game._add_title_logo_corner(_layer)
	var glow := _layer.get_node_or_null("TitleLogoCornerGlow") as CanvasItem
	if glow != null:
		glow.modulate.a = 0.6
		var gt := glow.create_tween().set_loops()
		gt.tween_property(glow, "modulate:a", 0.78, 1.8).set_trans(Tween.TRANS_SINE)
		gt.tween_property(glow, "modulate:a", 0.42, 1.8).set_trans(Tween.TRANS_SINE)
	var sub := _add_label("КООПЕРАТИВ · ДВА ФОНАРЯ", Rect2(76, 408, 560, 30), 24, Color("d9c8f0"), HORIZONTAL_ALIGNMENT_LEFT)
	var tf := _title_font()
	if tf != null:
		sub.add_theme_font_override("font", tf)

	# Меню слева (те же надписи с руной и подчёркиванием, что на титульном экране).
	_host_btn = _menu_item("СОЗДАТЬ ИГРУ", Color("8fe0b0"), Vector2(76, 446), _on_host, 0)
	_join_btn = _menu_item("ПОДКЛЮЧИТЬСЯ", Color("8fc8ff"), Vector2(76, 502), _on_join, 1)

	_add_label("ВАШ НИК", Rect2(130, 566, 400, 22), 18, Color("e0bd79"), HORIZONTAL_ALIGNMENT_LEFT)
	_nick_edit = LineEdit.new()
	_nick_edit.placeholder_text = "Как вас зовут в игре?"
	_nick_edit.max_length = NetSession.NICK_MAX
	_nick_edit.text = NetSession.load_nick()
	_nick_edit.position = Vector2(130, 590)
	_nick_edit.size = Vector2(506, 40)
	_nick_edit.add_theme_font_size_override("font_size", 22)
	_style_edit(_nick_edit)
	_nick_edit.text_changed.connect(func(t: String) -> void: NetSession.set_nick(t))
	_layer.add_child(_nick_edit)

	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "IP-адрес хозяина, например 192.168.1.5"
	_ip_edit.position = Vector2(130, 640)
	_ip_edit.size = Vector2(506, 42)
	_ip_edit.add_theme_font_size_override("font_size", 22)
	_style_edit(_ip_edit)
	_ip_edit.text_submitted.connect(func(_t: String) -> void: _on_join())
	_layer.add_child(_ip_edit)

	# Сложность группы и режим: выбирает хозяин, гость видит выбор.
	_diff_caption = _add_label("СЛОЖНОСТЬ ГРУППЫ", Rect2(130, 694, 400, 22), 18, Color("e0bd79"), HORIZONTAL_ALIGNMENT_LEFT)
	_diff_btns.clear()
	for i in DIFFS.size():
		var db := _chip(str(DIFFS[i][0]), Rect2(130 + i * 128, 718, 122, 42), Color("b79bff"), _on_diff.bind(float(DIFFS[i][1])))
		_diff_btns.append(db)
	_trial_pick = OptionButton.new()
	_trial_pick.position = Vector2(130, 770)
	_trial_pick.size = Vector2(506, 42)
	_trial_pick.add_theme_font_size_override("font_size", 20)
	_style_option(_trial_pick)
	_trial_pick.add_item("Обычный забег", 0)
	_trial_pick.set_item_metadata(0, "")
	var hall_l: Variant = _game._architecture_modules.get("hall")
	if hall_l != null:
		var idx := 1
		for t in hall_l.trial_defs():
			_trial_pick.add_item("Испытание «%s» — %s" % [str(t["name"]), str(t["tagline"])], idx)
			_trial_pick.set_item_metadata(idx, str(t["id"]))
			idx += 1
	_trial_pick.item_selected.connect(_on_trial_pick)
	_layer.add_child(_trial_pick)
	_settings_lbl = _add_label("", Rect2(130, 718, 506, 90), 22, Color("f0d7a4"), HORIZONTAL_ALIGNMENT_LEFT)

	_start_btn = _menu_item("НАЧАТЬ ЗАБЕГ", Color("f0cf8e"), Vector2(76, 828), _on_start, 2, false)
	_start_btn.visible = false
	_resume_btn = _menu_item("ПРОДОЛЖИТЬ ЗАБЕГ", Color("e6c27a"), Vector2(76, 884), _on_resume, 3, false)
	_resume_btn.visible = false
	_menu_item("НАЗАД", Color("b3a6c6"), Vector2(76, 940), _on_back, 4, false)

	# Подсказки по подключению: тёмная плашка поверх картины, видна только когда есть текст.
	_info_panel = Panel.new()
	_info_panel.position = Vector2(690, 560)
	_info_panel.size = Vector2(610, 400)
	_info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_panel.add_theme_stylebox_override("panel", _flat_box(Color(0.02, 0.01, 0.07, 0.8), Color(0.55, 0.45, 0.80, 0.45), 1, 10))
	_info_panel.visible = false
	_layer.add_child(_info_panel)
	_info = _add_label("", Rect2(706, 572, 578, 376), 18, Color("fff1c7"), HORIZONTAL_ALIGNMENT_LEFT)
	_err = _add_label("", Rect2(690, 520, 610, 34), 20, Color("ff8a7a"), HORIZONTAL_ALIGNMENT_LEFT)
	_players_label = _add_label("", Rect2(690, 972, 590, 40), 24, Color("b8f0c8"), HORIZONTAL_ALIGNMENT_CENTER)

	# Выбор героя — плашки под фигурами на картине.
	_build_hero_plates()

	var ns: Node = NetSession
	if not ns.players_changed.is_connected(_refresh):
		ns.players_changed.connect(_refresh)
	if not ns.joined_lobby.is_connected(_on_joined):
		ns.joined_lobby.connect(_on_joined)
	if not ns.join_failed.is_connected(_on_failed):
		ns.join_failed.connect(_on_failed)
	if not ns.group_settings_changed.is_connected(_refresh):
		ns.group_settings_changed.connect(_refresh)
	if not ns.run_starting.is_connected(close_lobby):
		ns.run_starting.connect(close_lobby)
	_refresh()


func close_lobby() -> void:
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null


## Пункт меню в стиле титульного экрана (надпись без рамки, руна и подчёркивание при наведении).
func _menu_item(text: String, tint: Color, pos: Vector2, handler: Callable, idx: int, reveal: bool = true, w: float = 560.0, h: float = 52.0) -> Button:
	var b: Button = _game._make_title_menu_item(text, tint, pos, Vector2(w, h))
	b.pressed.connect(handler)
	_layer.add_child(b)
	if reveal:
		_game._reveal_title_button(b, 0.08 + 0.07 * float(idx))
	return b


func _set_item_text(btn: Button, text: String) -> void:
	var l := btn.get_node_or_null("MenuItemHolder/MenuItemLabel") as Label
	if l != null:
		l.text = text


## Пункт меню «выключен»: не нажимается и приглушён.
func _set_enabled(btn: Button, enabled: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	btn.disabled = not enabled
	btn.modulate.a = 1.0 if enabled else 0.38


func _chip(text: String, rect: Rect2, tint: Color, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var f := _title_font()
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 25)
	b.add_theme_stylebox_override("normal", _flat_box(Color(0.03, 0.02, 0.09, 0.58), Color(tint.r, tint.g, tint.b, 0.35), 1, 8))
	b.add_theme_stylebox_override("hover", _flat_box(Color(0.06, 0.04, 0.14, 0.7), Color(tint.r, tint.g, tint.b, 0.75), 1, 8))
	var on_box := _flat_box(Color(tint.r * 0.28, tint.g * 0.28, tint.b * 0.34, 0.85), Color(tint.r, tint.g, tint.b, 1.0), 2, 8)
	b.add_theme_stylebox_override("pressed", on_box)
	b.add_theme_stylebox_override("hover_pressed", on_box)
	b.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.85))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_hover_pressed_color", Color(1, 1, 1, 1))
	b.pressed.connect(handler)
	_layer.add_child(b)
	return b


func _style_edit(le: LineEdit) -> void:
	le.add_theme_stylebox_override("normal", _flat_box(Color(0.03, 0.02, 0.09, 0.72), Color(0.42, 0.35, 0.65, 0.8), 1, 8))
	le.add_theme_stylebox_override("focus", _flat_box(Color(0.05, 0.03, 0.12, 0.85), Color("e0bd79"), 2, 8))
	le.add_theme_stylebox_override("read_only", _flat_box(Color(0.03, 0.02, 0.09, 0.45), Color(0.3, 0.26, 0.45, 0.6), 1, 8))
	le.add_theme_color_override("font_color", Color("f0e6ff"))
	le.add_theme_color_override("font_placeholder_color", Color("8f86ad"))
	le.add_theme_color_override("caret_color", Color("e0bd79"))


func _style_option(ob: OptionButton) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		ob.add_theme_stylebox_override(st, _flat_box(Color(0.03, 0.02, 0.09, 0.72), Color(0.42, 0.35, 0.65, 0.8), 1, 8))
	ob.add_theme_color_override("font_color", Color("f0e6ff"))
	ob.add_theme_color_override("font_hover_color", Color("ffffff"))


## Выбор героя: две надписи-плашки под фигурами на картине (слева Руни, справа Эйра).
func _build_hero_plates() -> void:
	_hero_btns.clear()
	_hero_who.clear()
	_hero_mark.clear()
	_add_label("ВАШ ГЕРОЙ", Rect2(1290, 920, 300, 24), 18, Color("e0bd79"), HORIZONTAL_ALIGNMENT_LEFT)
	var xs: Array = [1290.0, 1610.0]
	for i in HEROES.size():
		var hd: Dictionary = HEROES[i]
		var hid := str(hd["id"])
		var tint := Color(str(hd["color"]))
		var x: float = float(xs[i])
		var b: Button = _menu_item(str(hd["name"]), tint, Vector2(x, 946), _on_pick_hero.bind(hid), 5 + i, true, 300.0, 52.0)
		_hero_btns[hid] = b
		var mark := ColorRect.new()
		mark.position = Vector2(x + 54.0, 1000.0)
		mark.size = Vector2(190.0, 2.0)
		mark.color = Color(tint.r, tint.g, tint.b, 0.9)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(mark)
		_hero_mark[hid] = mark
		_hero_who[hid] = _add_label("", Rect2(x + 54.0, 1006.0, 250.0, 26), 18, tint, HORIZONTAL_ALIGNMENT_LEFT)


func _on_pick_hero(hero: String) -> void:
	NetSession.choose_hero(hero)
	_refresh()


## Подписи под плашками: кто кого играет. Выбор возможен до начала забега.
func _refresh_heroes() -> void:
	if _hero_btns.is_empty():
		return
	var connected: bool = _mode != ""
	var mine: String = NetSession.my_hero() if connected else str(_game.meta.get("coop_hero", "runi"))
	for hid in _hero_btns:
		var who: Label = _hero_who[hid]
		var mark: ColorRect = _hero_mark[hid]
		var taken_by := ""
		if connected:
			for pid in NetSession.players:
				if NetSession.hero_of(int(pid)) == str(hid) and int(pid) != NetSession.my_id():
					taken_by = str(NetSession.players[pid].get("name", "Игрок"))
		mark.visible = mine == str(hid)
		if mine == str(hid):
			who.text = "✔ ваш герой"
			who.add_theme_color_override("font_color", Color("b8f0c8"))
		elif taken_by != "":
			who.text = "играет: " + taken_by
			who.add_theme_color_override("font_color", Color("d9c8f0"))
		else:
			who.text = "нажмите, чтобы выбрать"
			who.add_theme_color_override("font_color", Color("9a90b8"))


func _alive() -> bool:
	return _layer != null and is_instance_valid(_layer)


func _set_info(text: String) -> void:
	if _info == null or not is_instance_valid(_info):
		return
	_info.text = text
	if _info_panel != null and is_instance_valid(_info_panel):
		_info_panel.visible = text != ""


func _add_label(text: String, rect: Rect2, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("050711"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _on_host() -> void:
	_err.text = ""
	var err: int = NetSession.host_game()
	if err != OK:
		_err.text = "Не удалось создать игру (порт %d занят?). Код ошибки: %d" % [NetSession.PORT, err]
		return
	_mode = "host"
	# Хозяин сразу занимает героя, выбранного заранее (по умолчанию Руни).
	NetSession.choose_hero(str(_game.meta.get("coop_hero", "runi")))
	_set_enabled(_host_btn, false)
	_set_enabled(_join_btn, false)
	_ip_edit.visible = false
	_set_info("Игра создана. Открываю порт на роутере и проверяю адрес…\n(это занимает несколько секунд, окно не закрывайте)")
	_refresh()
	if not NetSession.port_result.is_connected(_on_port_result):
		NetSession.port_result.connect(_on_port_result)
	NetSession.open_port_async()


func _first_local() -> String:
	var local: PackedStringArray = NetSession.local_addresses()
	return local[0] if local.size() > 0 else "этот компьютер"


func _local_line() -> String:
	var local: PackedStringArray = NetSession.local_addresses()
	if local.size() == 0:
		return ""
	return "В одной домашней сети или через VPN: %s" % ", ".join(local)


func _on_port_result(verdict: String, address: String, details: String) -> void:
	if not _alive() or _mode != "host":
		return
	var lines: Array[String] = []
	match verdict:
		"ok":
			lines.append("✔ Порт %d открыт автоматически. Отправьте другу этот адрес:" % NetSession.PORT)
			lines.append(address)
		"manual":
			lines.append("⚠ Роутер нашёлся, но порт открыть не разрешил.")
			lines.append("Откройте в настройках роутера UDP-порт %d на этот компьютер, затем отправьте другу адрес: %s" % [NetSession.PORT, address])
		"no_upnp":
			lines.append("⚠ Автоматически открыть порт не вышло: в роутере выключена функция UPnP (или её нет).")
			lines.append("1) Откройте настройки роутера (обычно адрес 192.168.х.1 в браузере) и включите UPnP, затем создайте игру заново.")
			lines.append("2) Либо добавьте в роутере переадресацию UDP-порта %d на этот компьютер (%s)." % [NetSession.PORT, _first_local()])
			lines.append("Адрес для друга: %s. Проверьте в роутере: если его «внешний (WAN) IP» такой же, адрес белый и всё получится. Если другой, адрес серый, и нужен белый IP у провайдера или VPN." % address)
			lines.append("Если UPnP включён, а порт не открывается, проверьте, что брандмауэр Windows не блокирует игру в частных сетях.")
		"cgnat":
			lines.append("✖ У вас «серый» адрес: провайдер делит один внешний адрес на многих клиентов, поэтому подключиться к вам из интернета напрямую нельзя. Роутер тут ни при чём.")
			lines.append("Что можно сделать:")
			lines.append("1) Позвонить провайдеру и попросить услугу «белый (выделенный) IP-адрес», обычно она стоит около 100–200 ₽ в месяц.")
			lines.append("2) Если хозяином может быть друг, у которого адрес не серый, пусть игру создаст он, а вы подключитесь.")
			lines.append("3) Либо поставить бесплатный ZeroTier или Radmin VPN: тогда адрес хозяина берётся из этой программы.")
		_:
			lines.append("✖ Не удалось связаться с интернетом.")
	if details != "":
		lines.append("(" + details + ")")
	var vpn: PackedStringArray = NetSession.vpn_addresses()
	if vpn.size() > 0:
		# Игра через Radmin/Hamachi: внешний адрес не нужен, остальные подсказки только мешают.
		if verdict != "ok":
			lines.clear()
		lines.append("✔ Виртуальная сеть найдена. Другу вводить адрес: %s" % ", ".join(vpn))
		lines.append("Если друг не может подключиться: на ЭТОМ компьютере разрешите UDP-порт %d в брандмауэре Windows (все профили сети)." % NetSession.PORT)
		lines.append("Команда для администратора (cmd): netsh advfirewall firewall add rule name=\"Millennium Coop\" dir=in action=allow protocol=UDP localport=%d profile=any" % NetSession.PORT)
	else:
		var local_line: String = _local_line()
		if local_line != "":
			lines.append(local_line)
	lines.append("Порт %d (UDP). Ждём второго игрока…" % NetSession.PORT)
	_set_info("\n".join(lines))


func _on_join() -> void:
	_err.text = ""
	var ip: String = _ip_edit.text.strip_edges()
	if ip == "":
		_err.text = "Впишите IP-адрес хозяина."
		return
	var err: int = NetSession.join_game(ip)
	if err != OK:
		_err.text = "Не удалось начать подключение. Код ошибки: %d" % err
		return
	_mode = "guest"
	_set_enabled(_host_btn, false)
	_set_enabled(_join_btn, false)
	_ip_edit.editable = false
	_set_info("Подключаюсь к %s…" % ip)


func _on_joined() -> void:
	if not _alive():
		return
	# Гость заранее выбранного героя сообщает хозяину; конфликт разрешит хозяин.
	var saved_hero: String = str(_game.meta.get("coop_hero", "runi"))
	if saved_hero == "eira":
		NetSession.choose_hero("eira")
	_set_info("Подключились. Ждём, пока хозяин начнёт забег.")
	_refresh()


func _on_failed(reason: String) -> void:
	if not _alive():
		return
	_err.text = reason
	_mode = ""
	_set_enabled(_host_btn, true)
	_set_enabled(_join_btn, true)
	_ip_edit.editable = true
	_ip_edit.visible = true
	_set_info("")
	_refresh()


func _refresh() -> void:
	if not _alive():
		return
	_refresh_heroes()
	var n: int = NetSession.players.size()
	if _mode == "":
		_players_label.text = ""
	else:
		var names: Array = []
		for pid in NetSession.players:
			names.append(str(NetSession.players[pid].get("name", "Игрок")))
		_players_label.text = "В лобби %d из %d: %s" % [n, NetSession.MAX_PLAYERS, ", ".join(names)]
	var is_h: bool = _mode == "host"
	for i in _diff_btns.size():
		var b: Button = _diff_btns[i]
		b.visible = is_h
		b.set_pressed_no_signal(is_equal_approx(float(DIFFS[i][1]), NetSession.group_difficulty))
	_trial_pick.visible = is_h
	if is_h:
		for i in _trial_pick.item_count:
			if str(_trial_pick.get_item_metadata(i)) == NetSession.group_trial:
				_trial_pick.select(i)
	_settings_lbl.visible = _mode != "" and not is_h
	_settings_lbl.text = "Хозяин выбрал: сложность «%s» · %s" % [NetSession.group_difficulty_name(), NetSession.group_trial_name()]
	_diff_caption.visible = is_h
	_start_btn.visible = _mode == "host"
	_set_enabled(_start_btn, n >= NetSession.MAX_PLAYERS)
	# «Продолжить забег»: только у хозяина и только если у него есть кооп-сохранение
	var saved: Dictionary = NetSession.saved_run_info()
	_resume_btn.visible = _mode == "host" and not saved.is_empty()
	_set_enabled(_resume_btn, n >= NetSession.MAX_PLAYERS)
	if _resume_btn.visible:
		_set_item_text(_resume_btn, "ПРОДОЛЖИТЬ · ЭТАЖ %d" % int(saved.get("floor", 1)))


func _on_diff(value: float) -> void:
	if _mode == "host":
		NetSession.set_group_settings(value, NetSession.group_trial)


func _on_trial_pick(index: int) -> void:
	if _mode == "host":
		NetSession.set_group_settings(NetSession.group_difficulty, str(_trial_pick.get_item_metadata(index)))


func _on_start() -> void:
	if _mode != "host" or NetSession.players.size() < NetSession.MAX_PLAYERS:
		return
	NetSession.host_start()


func _on_resume() -> void:
	if _mode != "host" or NetSession.players.size() < NetSession.MAX_PLAYERS:
		return
	_err.text = ""
	NetSession.host_resume()


func _on_back() -> void:
	NetSession.end_session()
	close_lobby()
