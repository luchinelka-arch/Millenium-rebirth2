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

	_host_btn = _add_button("СОЗДАТЬ ИГРУ", Rect2(cx - 420, 260, 400, 76), Color("5ec27a"), _on_host)
	_join_btn = _add_button("ПОДКЛЮЧИТЬСЯ", Rect2(cx + 20, 260, 400, 76), Color("6aa8e8"), _on_join)

	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "IP-адрес хозяина, например 192.168.1.5"
	_ip_edit.position = Vector2(cx + 20, 350)
	_ip_edit.size = Vector2(400, 52)
	_ip_edit.add_theme_font_size_override("font_size", 22)
	_ip_edit.text_submitted.connect(func(_t: String) -> void: _on_join())
	_layer.add_child(_ip_edit)

	_info = _add_label("", Rect2(cx - 760, 410, 1520, 285), 19, Color("fff1c7"))
	_players_label = _add_label("", Rect2(cx - 500, 700, 1000, 44), 28, Color("b8f0c8"))
	_err = _add_label("", Rect2(cx - 700, 760, 1400, 28), 20, Color("ff8a7a"))

	_start_btn = _add_button("НАЧАТЬ ЗАБЕГ", Rect2(cx - 420, 880, 400, 76), Color("f0cf8e"), _on_start)
	_start_btn.visible = false
	_resume_btn = _add_button("ПРОДОЛЖИТЬ ЗАБЕГ", Rect2(cx - 420, 796, 400, 76), Color("e6c27a"), _on_resume)
	_resume_btn.visible = false
	_add_button("НАЗАД", Rect2(cx + 20, 880, 400, 76), Color("b3a6c6"), _on_back)

	var ns: Node = NetSession
	if not ns.players_changed.is_connected(_refresh):
		ns.players_changed.connect(_refresh)
	if not ns.joined_lobby.is_connected(_on_joined):
		ns.joined_lobby.connect(_on_joined)
	if not ns.join_failed.is_connected(_on_failed):
		ns.join_failed.connect(_on_failed)
	if not ns.run_starting.is_connected(close_lobby):
		ns.run_starting.connect(close_lobby)
	_refresh()


func close_lobby() -> void:
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null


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
	var n: int = NetSession.players.size()
	if _mode == "":
		_players_label.text = ""
	else:
		_players_label.text = "Игроков в лобби: %d из %d" % [n, NetSession.MAX_PLAYERS]
	_start_btn.visible = _mode == "host"
	_start_btn.disabled = n < NetSession.MAX_PLAYERS
	# «Продолжить забег»: только у хозяина и только если у него есть кооп-сохранение
	var saved: Dictionary = NetSession.saved_run_info()
	_resume_btn.visible = _mode == "host" and not saved.is_empty()
	_resume_btn.disabled = n < NetSession.MAX_PLAYERS
	if _resume_btn.visible:
		_resume_btn.text = "ПРОДОЛЖИТЬ ЗАБЕГ (этаж %d)" % int(saved.get("floor", 1))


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
