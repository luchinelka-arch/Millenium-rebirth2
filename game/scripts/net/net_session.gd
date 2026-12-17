extends Node
## Сетевая сессия кооп-режима на 2 игрока. Подключается как автозагрузка «NetSession».
## Хозяин (peer 1) принимает все решения: голосование за узел карты, выдача карты гостю.
## Свой сервер не нужен: один игрок создаёт игру, второй подключается по IP (ENet, UDP-порт PORT).

signal players_changed
signal joined_lobby
signal join_failed(reason: String)
signal run_starting

const PORT := 24565
const MAX_PLAYERS := 2
const PROTOCOL := 1

## Включать ТОЛЬКО когда будет готов общий бой (этап 2): сейчас каждый игрок сражается
## у себя на экране, и усиленные враги были бы просто тяжелее без помощи напарника.
const SHARED_BATTLE := false

## Ребаланс врагов для коопа (применяется, пока в забеге двое игроков и бой общий).
const COOP_HP_MULT := 1.7
const COOP_BOSS_HP_MULT := 1.9
const COOP_DMG_MULT := 1.2

## true с момента старта общего забега и до выхода на титульный экран.
var in_run := false
## peer_id -> {"name": String, "race": String}
var players: Dictionary = {}
var external_ip := ""

var _peer: ENetMultiplayerPeer = null
var _upnp: UPNP = null
var _votes: Dictionary = {}
var _authorized := false
var _pending_map_peer := 0
var _pending_map_biome := -1
var _status: Label = null
var _toast_label: Label = null
var _toast_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_build_hud()


# ------------------------------------------------------------------ состояние

func is_host() -> bool:
	return _peer != null and multiplayer.is_server()


func my_id() -> int:
	if _peer == null:
		return 1
	return multiplayer.get_unique_id()


func _main() -> Variant:
	return get_tree().current_scene


func hp_mult(is_boss: bool = false) -> float:
	if SHARED_BATTLE and in_run and players.size() >= 2:
		return COOP_BOSS_HP_MULT if is_boss else COOP_HP_MULT
	return 1.0


func dmg_mult() -> float:
	if SHARED_BATTLE and in_run and players.size() >= 2:
		return COOP_DMG_MULT
	return 1.0


# ------------------------------------------------------------------ лобби

func host_game() -> int:
	end_session()
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	players = {1: {"name": "Хозяин", "race": ""}}
	players_changed.emit()
	return OK


func join_game(ip: String) -> int:
	end_session()
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_client(ip.strip_edges(), PORT)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	return OK


## Пробует автоматически открыть порт на роутере (UPnP). Возвращает внешний IP или "".
func try_open_port() -> String:
	_upnp = UPNP.new()
	var res: int = _upnp.discover(2000, 2, "InternetGatewayDevice")
	if res != UPNP.UPNP_RESULT_SUCCESS:
		_upnp = null
		return ""
	var gateway: Variant = _upnp.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		_upnp = null
		return ""
	if _upnp.add_port_mapping(PORT, PORT, "Millennium Rebirth Coop", "UDP") != UPNP.UPNP_RESULT_SUCCESS:
		_upnp = null
		return ""
	external_ip = _upnp.query_external_address()
	return external_ip


func local_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		var s: String = str(a)
		if s.contains(":") or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		out.append(s)
	return out


func host_start() -> void:
	if is_host() and players.size() >= MAX_PLAYERS:
		rpc("_rpc_start")


func end_session() -> void:
	in_run = false
	_votes.clear()
	_authorized = false
	_pending_map_peer = 0
	_pending_map_biome = -1
	players.clear()
	if _upnp != null:
		_upnp.delete_port_mapping(PORT, "UDP")
		_upnp = null
	if _peer != null:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = null
	external_ip = ""
	_refresh_status()


# ------------------------------------------------------------------ события сети

func _on_peer_connected(_id: int) -> void:
	pass


func _on_connected_to_server() -> void:
	rpc_id(1, "_rpc_hello", PROTOCOL)


func _on_connection_failed() -> void:
	end_session()
	join_failed.emit("Не удалось подключиться. Проверьте адрес и что хозяин уже создал игру.")


func _on_server_disconnected() -> void:
	var was_running: bool = in_run
	players.clear()
	players_changed.emit()
	if was_running:
		toast("Хозяин отключился. Забег продолжится без напарника.", 6.0)
	else:
		end_session()
		join_failed.emit("Хозяин закрыл лобби.")
	_refresh_status()


func _on_peer_disconnected(id: int) -> void:
	var pname: String = "Партнёр"
	if players.has(id):
		pname = str(players[id].get("name", "Партнёр"))
	players.erase(id)
	_votes.erase(id)
	players_changed.emit()
	if is_host():
		_broadcast_lobby()
	if in_run:
		toast("%s отключился. Дальше идёте без него." % pname, 6.0)
		_check_votes()
	_refresh_status()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_hello(protocol: int) -> void:
	if not is_host():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if protocol != PROTOCOL or in_run or players.size() >= MAX_PLAYERS:
		var why: String = "Версии игры не совпадают." if protocol != PROTOCOL else "Игра уже идёт или в лобби нет мест."
		rpc_id(id, "_rpc_rejected", why)
		await get_tree().create_timer(0.4).timeout
		if _peer != null:
			_peer.disconnect_peer(id)
		return
	players[id] = {"name": "Гость", "race": ""}
	_broadcast_lobby()


@rpc("authority", "call_remote", "reliable")
func _rpc_rejected(reason: String) -> void:
	end_session()
	join_failed.emit(reason)


func _broadcast_lobby() -> void:
	players_changed.emit()
	_refresh_status()
	rpc("_rpc_lobby", players)


@rpc("authority", "call_remote", "reliable")
func _rpc_lobby(state: Dictionary) -> void:
	var first: bool = players.is_empty()
	players = state
	players_changed.emit()
	_refresh_status()
	if first:
		joined_lobby.emit()


@rpc("authority", "call_local", "reliable")
func _rpc_start() -> void:
	in_run = true
	_votes.clear()
	_refresh_status()
	run_starting.emit()
	var g: Variant = _main()
	if g != null:
		g._leave_title_and_start(true)


# ------------------------------------------------------------------ раса партнёра

func report_race(rname: String) -> void:
	if not in_run or _peer == null:
		return
	if is_host():
		_host_set_race(1, rname)
	else:
		rpc_id(1, "_rpc_report_race", rname)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_report_race(rname: String) -> void:
	if is_host():
		_host_set_race(multiplayer.get_remote_sender_id(), rname)


func _host_set_race(id: int, rname: String) -> void:
	if players.has(id):
		players[id]["race"] = rname
		_broadcast_lobby()


# ------------------------------------------------------------------ голосование за узел карты

## Вызывается из _travel_to. true — клик превращён в голос, сам переход пока не делаем.
func intercept_travel(kind: String, tier: int, idx: int) -> bool:
	if not in_run or _peer == null or _authorized or players.size() < 2:
		return false
	var g: Variant = _main()
	var title: String = kind
	if g != null:
		title = str(g._map_kind_title(kind))
	if is_host():
		_host_receive_vote(1, kind, tier, idx)
	else:
		rpc_id(1, "_rpc_vote", kind, tier, idx)
	toast("Твой выбор: %s. Ждём партнёра…" % title, 8.0)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_vote(kind: String, tier: int, idx: int) -> void:
	if is_host():
		_host_receive_vote(multiplayer.get_remote_sender_id(), kind, tier, idx)


func _host_receive_vote(id: int, kind: String, tier: int, idx: int) -> void:
	_votes[id] = [kind, tier, idx]
	rpc("_rpc_vote_info", id, kind)
	_check_votes()


@rpc("authority", "call_local", "reliable")
func _rpc_vote_info(id: int, kind: String) -> void:
	if id == my_id():
		return
	var g: Variant = _main()
	var title: String = kind
	if g != null:
		title = str(g._map_kind_title(kind))
	toast("Партнёр выбрал: %s" % title, 6.0)


func _check_votes() -> void:
	if not is_host() or not in_run or players.is_empty():
		return
	var picks: Array = []
	for id in players.keys():
		if not _votes.has(id):
			return
		picks.append(_votes[id])
	var chosen: Array = picks[0]
	var same: bool = true
	for p in picks:
		if p[0] != chosen[0] or int(p[1]) != int(chosen[1]) or int(p[2]) != int(chosen[2]):
			same = false
	if not same:
		chosen = picks[randi() % picks.size()]
		rpc("_rpc_toast", "Голоса разошлись, путь выбран случайно.", 4.0)
	_votes.clear()
	rpc("_rpc_go", str(chosen[0]), int(chosen[1]), int(chosen[2]))


@rpc("authority", "call_local", "reliable")
func _rpc_toast(text: String, secs: float) -> void:
	toast(text, secs)


@rpc("authority", "call_local", "reliable")
func _rpc_go(kind: String, tier: int, idx: int) -> void:
	var g: Variant = _main()
	if g == null:
		return
	var target: Vector2 = g._map_boss_pos() if tier >= 9 else g._map_node_pos(tier, idx)
	_authorized = true
	g._travel_to(kind, target, null, tier, idx)
	_authorized = false


# ------------------------------------------------------------------ общая карта

func _map_is_valid(g: Variant) -> bool:
	var bm: Variant = g.biome_map
	if not (bm is Dictionary):
		return false
	if not bm.has("tiers") or not (bm["tiers"] is Array) or bm["tiers"].is_empty():
		return false
	return int(bm.get("biome", -1)) == int(g.biome_index())


## Вызывается в начале show_map. true — карту рисовать пока нельзя: ждём её у хозяина.
func map_gate() -> bool:
	if not in_run or _peer == null or players.size() < 2:
		return false
	var g: Variant = _main()
	if g == null:
		return false
	if is_host():
		_host_ensure_map(g)
		return false
	if _map_is_valid(g):
		return false
	toast("Ждём карту от хозяина…", 30.0)
	rpc_id(1, "_rpc_request_map", int(g.biome_index()))
	return true


func _host_ensure_map(g: Variant) -> void:
	if not _map_is_valid(g):
		g._gen_biome_map()
	if _pending_map_peer != 0 and _pending_map_biome == int(g.biome_index()):
		_send_map(_pending_map_peer, g)
		_pending_map_peer = 0
		_pending_map_biome = -1


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_map(biome: int) -> void:
	if not is_host():
		return
	var g: Variant = _main()
	if g == null:
		return
	var id: int = multiplayer.get_remote_sender_id()
	if int(g.biome_index()) == biome:
		if not _map_is_valid(g):
			g._gen_biome_map()
		_send_map(id, g)
	else:
		_pending_map_peer = id
		_pending_map_biome = biome


func _send_map(id: int, g: Variant) -> void:
	rpc_id(id, "_rpc_map", g.biome_map, g.map_taken)


@rpc("authority", "call_remote", "reliable")
func _rpc_map(bm: Dictionary, taken: Array) -> void:
	var g: Variant = _main()
	if g == null:
		return
	g.biome_map = bm
	g.map_taken = taken
	if _toast_label != null:
		_toast_label.visible = false
	g.show_map()


# ------------------------------------------------------------------ подсказки поверх игры

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_status = Label.new()
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.offset_top = 6.0
	_status.offset_right = -12.0
	_status.add_theme_font_size_override("font_size", 20)
	_status.add_theme_color_override("font_color", Color("b8f0c8"))
	_status.add_theme_color_override("font_outline_color", Color("050711"))
	_status.add_theme_constant_override("outline_size", 4)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.visible = false
	root.add_child(_status)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_label.offset_top = 64.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 26)
	_toast_label.add_theme_color_override("font_color", Color("fff1c7"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.03, 0.10, 0.88)
	box.border_color = Color("b79bda")
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	box.content_margin_top = 10.0
	box.content_margin_bottom = 10.0
	_toast_label.add_theme_stylebox_override("normal", box)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.visible = false
	root.add_child(_toast_label)


func toast(text: String, secs: float = 3.5) -> void:
	if _toast_label == null:
		return
	_toast_label.text = text
	_toast_label.visible = true
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(secs)
	_toast_tween.tween_callback(_hide_toast)


func _hide_toast() -> void:
	if _toast_label != null:
		_toast_label.visible = false


func _refresh_status() -> void:
	if _status == null:
		return
	if not in_run:
		_status.visible = false
		return
	var me: int = my_id()
	var text: String = "КООП"
	var partner_seen: bool = false
	for id in players:
		if id == me:
			continue
		partner_seen = true
		var race: String = str(players[id].get("race", ""))
		text += " · %s: %s" % [str(players[id].get("name", "Игрок")), race if race != "" else "выбирает расу…"]
	if not partner_seen:
		text += " · напарник вышел"
	_status.text = text
	_status.visible = true
