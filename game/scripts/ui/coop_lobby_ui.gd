extends "res://scripts/core/game_module_base.gd"
## Экран кооп-лобби: «Создать игру» / «Подключиться по IP». Открывается с титульного экрана.

var _layer: Control = null
var _info: Label = null
var _players_label: Label = null
var _err: Label = null
var _ip_edit: LineEdit = null
var _host_btn: Button = null
var _join_btn: Button = null
var _start_btn: Button = null
var _resume_btn: Button = null
var _nick_edit: LineEdit = null
var _diff_btns: Array = []
var _trial_pick: OptionButton = null
var _settings_lbl: Label = null
var _hero_btns := {}      # "runi" / "eira" -> Button
var _hero_who := {}       # "runi" / "eira" -> Label (кто занял героя)
const HEROES := [
	{"id": "runi", "name": "РУНИ", "tag": "Страж с оранжевым фонарём", "color": "b79bff", "idle": "res://assets/hero/v68/runi_idle_0.png"},
	{"id": "eira", "name": "ЭЙРА", "tag": "Рыцарь с голубым фонарём", "color": "6aa8e8", "idle": "res://assets/hero/eira/eira_default/eira_idle_0.png"},
]
const DIFFS := [["Лошпедус", 0.35], ["Легко", 0.8], ["Норма", 1.0], ["Сложно", 1.3]]
var _mode := ""


func show_lobby() -> void:
	close_lobby()
	_mode = ""
	_layer = ColorRect.new()
	_layer.name = "CoopLobby"
	_layer.position = Vector2.ZERO
	_layer.size = Vector2(_game.VW, _game.VH)
	(_layer as ColorRect).color = Color(0.02, 0.02, 0.07, 1.0)
	_layer.z_index = 300
	_layer.z_as_relative = false
	_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(_layer)

	var cx: float = _game.VW * 0.5
	_add_label("КООПЕРАТИВ · ДВОЕ ИГРОКОВ", Rect2(cx - 600, 90, 1200, 60), 44, Color("f0d7a4"))
	_add_label("Один игрок создаёт игру, второй подключается по его адресу. Расу каждый выбирает себе сам.",
		Rect2(cx - 700, 160, 1400, 40), 22, Color("c4bad8"))

	_add_label("ВАШ НИК", Rect2(cx - 420, 212, 400, 28), 20, Color("e0bd79"))
	_nick_edit = LineEdit.new()
	_nick_edit.placeholder_text = "Как вас зовут в игре?"
	_nick_edit.max_length = NetSession.NICK_MAX
	_nick_edit.text = NetSession.load_nick()
	_nick_edit.position = Vector2(cx - 20, 206)
	_nick_edit.size = Vector2(440, 40)
	_nick_edit.add_theme_font_size_override("font_size", 22)
	_nick_edit.text_changed.connect(func(t: String) -> void: NetSession.set_nick(t))
	_layer.add_child(_nick_edit)
	_host_btn = _add_button("СОЗДАТЬ ИГРУ", Rect2(cx - 420, 260, 400, 76), Color("5ec27a"), _on_host)
	_join_btn = _add_button("ПОДКЛЮЧИТЬСЯ", Rect2(cx + 20, 260, 400, 76), Color("6aa8e8"), _on_join)

	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "IP-адрес хозяина, например 192.168.1.5"
	_ip_edit.position = Vector2(cx + 20, 350)
	_ip_edit.size = Vector2(400, 52)
	_ip_edit.add_theme_font_size_override("font_size", 22)
	_ip_edit.text_submitted.connect(func(_t: String) -> void: _on_join())
	_layer.add_child(_ip_edit)

	_build_hero_picker(cx)
	_info = _add_label("", Rect2(cx - 760, 410, 1520, 255), 19, Color("fff1c7"))
	_players_label = _add_label("", Rect2(cx - 500, 676, 1000, 40), 26, Color("b8f0c8"))
	_err = _add_label("", Rect2(cx - 700, 852, 1400, 26), 20, Color("ff8a7a"))

	# Общая сложность и режим группы: выбирает хозяин, гость видит выбор.
	_add_label("СЛОЖНОСТЬ ГРУППЫ", Rect2(cx - 700, 716, 1400, 28), 20, Color("e0bd79"))
	_diff_btns.clear()
	for i in DIFFS.size():
		var db := _add_button(str(DIFFS[i][0]), Rect2(cx - 420 + i * 212, 748, 200, 48), Color("b79bff"), _on_diff.bind(float(DIFFS[i][1])))
		db.add_theme_font_size_override("font_size", 22)
		db.toggle_mode = true
		_diff_btns.append(db)
	_trial_pick = OptionButton.new()
	_trial_pick.position = Vector2(cx - 420, 804)
	_trial_pick.size = Vector2(840, 44)
	_trial_pick.add_theme_font_size_override("font_size", 22)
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
	_settings_lbl = _add_label("", Rect2(cx - 700, 760, 1400, 60), 26, Color("f0d7a4"))
	_start_btn = _add_button("НАЧАТЬ ЗАБЕГ", Rect2(cx - 420, 880, 400, 76), Color("f0cf8e"), _on_start)
	_start_btn.visible = false
	_resume_btn = _add_button("ПРОДОЛЖИТЬ ЗАБЕГ", Rect2(cx + 20, 880, 400, 76), Color("e6c27a"), _on_resume)
	_resume_btn.visible = false
	_add_button("НАЗАД", Rect2(cx - 420, 966, 400, 60), Color("b3a6c6"), _on_back)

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


## Выбор героя: две карточки с портретом. Выбранный подсвечен, занятый напарником — подписан.
func _build_hero_picker(cx: float) -> void:
	_hero_btns.clear()
	_hero_who.clear()
	_add_label("ВАШ ГЕРОЙ", Rect2(cx + 470, 206, 380, 28), 20, Color("e0bd79"))
	for i in HEROES.size():
		var hd: Dictionary = HEROES[i]
		var hid := str(hd["id"])
		var x: float = cx + 450.0 + float(i) * 230.0
		var box := Panel.new()
		box.position = Vector2(x, 240)
		box.size = Vector2(210, 420)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.03, 0.10, 0.9)
		sb.border_color = Color(str(hd["color"]))
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		box.add_theme_stylebox_override("panel", sb)
		_layer.add_child(box)
		var pic := TextureRect.new()
		pic.texture = _game._load_pixel_png(str(hd["idle"]))
		pic.position = Vector2(x - 40, 252)
		pic.size = Vector2(290, 186)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(pic)
		_add_label(str(hd["name"]), Rect2(x, 442, 210, 34), 26, Color(str(hd["color"])))
		_add_label(str(hd["tag"]), Rect2(x + 8, 478, 194, 50), 15, Color("c4bad8"))
		var who := _add_label("", Rect2(x, 534, 210, 26), 17, Color("b8f0c8"))
		_hero_who[hid] = who
		var b := _add_button("ВЫБРАТЬ", Rect2(x + 15, 580, 180, 56), Color(str(hd["color"])), _on_pick_hero.bind(hid))
		b.add_theme_font_size_override("font_size", 22)
		_hero_btns[hid] = b


func _on_pick_hero(hero: String) -> void:
	NetSession.choose_hero(hero)
	_refresh()


## Подписи на карточках героев: кто кого играет. Выбор возможен только в лобби.
func _refresh_heroes() -> void:
	if _hero_btns.is_empty():
		return
	var connected: bool = _mode != ""
	var mine: String = NetSession.my_hero() if connected else str(_game.meta.get("coop_hero", "runi"))
	for hid in _hero_btns:
		var b: Button = _hero_btns[hid]
		var who: Label = _hero_who[hid]
		var taken_by := ""
		if connected:
			for pid in NetSession.players:
				if NetSession.hero_of(int(pid)) == str(hid):
					var nm: String = str(NetSession.players[pid].get("name", "Игрок"))
					taken_by = nm if int(pid) != NetSession.my_id() else "вы"
		who.text = taken_by if taken_by != "" else ""
		if mine == str(hid):
			b.text = "✔ ВАШ ГЕРОЙ"
			b.disabled = true
		else:
			b.text = "ВЫБРАТЬ"
			b.disabled = false


func _alive() -> bool:
	return _layer != null and is_instance_valid(_layer)


func _add_label(text: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("050711"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _add_button(text: String, rect: Rect2, color: Color, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", 28)
	_game.style_button(b, color)
	b.pressed.connect(handler)
	_layer.add_child(b)
	return b


func _on_host() -> void:
	_err.text = ""
	var err: int = NetSession.host_game()
	if err != OK:
		_err.text = "Не удалось создать игру (порт %d занят?). Код ошибки: %d" % [NetSession.PORT, err]
		return
	_mode = "host"
	# Хозяин сразу занимает героя, выбранного заранее (по умолчанию Руни).
	NetSession.choose_hero(str(_game.meta.get("coop_hero", "runi")))
	_host_btn.disabled = true
	_join_btn.disabled = true
	_ip_edit.visible = false
	_info.text = "Игра создана. Открываю порт на роутере и проверяю адрес…\n(это занимает несколько секунд, окно не закрывайте)"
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
	_info.text = "\n".join(lines)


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
	_host_btn.disabled = true
	_join_btn.disabled = true
	_ip_edit.editable = false
	_info.text = "Подключаюсь к %s…" % ip


func _on_joined() -> void:
	if not _alive():
		return
	# Гость заранее выбранного героя сообщает хозяину; конфликт разрешит хозяин.
	var saved_hero: String = str(_game.meta.get("coop_hero", "runi"))
	if saved_hero == "eira":
		NetSession.choose_hero("eira")
	_info.text = "Подключились. Ждём, пока хозяин начнёт забег."
	_refresh()


func _on_failed(reason: String) -> void:
	if not _alive():
		return
	_err.text = reason
	_mode = ""
	_host_btn.disabled = false
	_join_btn.disabled = false
	_ip_edit.editable = true
	_ip_edit.visible = true
	_info.text = ""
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
	_start_btn.visible = _mode == "host"
	_start_btn.disabled = n < NetSession.MAX_PLAYERS
	# «Продолжить забег»: только у хозяина и только если у него есть кооп-сохранение
	var saved: Dictionary = NetSession.saved_run_info()
	_resume_btn.visible = _mode == "host" and not saved.is_empty()
	_resume_btn.disabled = n < NetSession.MAX_PLAYERS
	if _resume_btn.visible:
		_resume_btn.text = "ПРОДОЛЖИТЬ ЗАБЕГ (этаж %d)" % int(saved.get("floor", 1))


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
