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
var _mode := ""


func show_lobby() -> void:
	close_lobby()
	_mode = ""
	_layer = ColorRect.new()
	_layer.name = "CoopLobby"
	_layer.position = Vector2.ZERO
	_layer.size = Vector2(_game.VW, _game.VH)
	(_layer as ColorRect).color = Color(0.02, 0.02, 0.07, 0.94)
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

	_info = _add_label("", Rect2(cx - 700, 430, 1400, 200), 24, Color("fff1c7"))
	_players_label = _add_label("", Rect2(cx - 500, 650, 1000, 140), 28, Color("b8f0c8"))
	_err = _add_label("", Rect2(cx - 700, 800, 1400, 50), 24, Color("ff8a7a"))

	_start_btn = _add_button("НАЧАТЬ ЗАБЕГ", Rect2(cx - 420, 880, 400, 76), Color("f0cf8e"), _on_start)
	_start_btn.visible = false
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
	_info.text = "Игра создана. Ищу внешний адрес…"
	_refresh()
	await _game.get_tree().process_frame
	await _game.get_tree().process_frame
	var ext: String = NetSession.try_open_port()
	if not _alive():
		return
	var lines: Array[String] = []
	var local: PackedStringArray = NetSession.local_addresses()
	if ext != "":
		lines.append("Адрес для друга по интернету: %s" % ext)
	else:
		lines.append("Автоматически открыть порт не вышло. Для игры по интернету откройте на роутере UDP-порт %d или используйте ZeroTier / Radmin VPN и дайте другу свой адрес из этой сети." % NetSession.PORT)
	if local.size() > 0:
		lines.append("Адрес в локальной сети или VPN: %s" % ", ".join(local))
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


func _on_start() -> void:
	if _mode != "host" or NetSession.players.size() < NetSession.MAX_PLAYERS:
		return
	NetSession.host_start()


func _on_back() -> void:
	NetSession.end_session()
	close_lobby()
