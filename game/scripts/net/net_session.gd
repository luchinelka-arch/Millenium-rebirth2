extends Node
## Сетевая сессия кооп-режима на 2 игрока. Подключается как автозагрузка «NetSession».
## Хозяин (peer 1) принимает все решения: голосование за узел карты, выдача карты гостю.
## Свой сервер не нужен: один игрок создаёт игру, второй подключается по IP (ENet, UDP-порт PORT).

signal players_changed
signal joined_lobby
signal join_failed(reason: String)
signal run_starting
## verdict: ok / cgnat / manual / no_upnp / offline; address — внешний адрес для друга ("" если неизвестен).
signal port_result(verdict: String, address: String, details: String)

const PORT := 24565
const MAX_PLAYERS := 2
const PROTOCOL := 7
const COOP_SAVE_PATH := "user://runi_coop.save"
const PROFILE_PATH := "user://coop_profile.cfg"
const NICK_MAX := 16

## Общий бой (этап 2): оба героя ходят одновременно против одних и тех же врагов.
## Если что-то пойдёт не так, поставьте false: каждый будет драться у себя на экране.
const SHARED_BATTLE := true

## Баланс по образцу Slay the Spire 2 (2 игрока): здоровье врагов растёт, а сила их ударов нет:
## враги бьют каждого героя отдельно. В StS2 здоровье ×2,2 в первом акте, ×2,4 дальше, ×2,6 у последнего босса;
## у нас 10 локаций, поэтому множитель плавно растёт от ×2,2 до ×2,6.
const COOP_HP_FIRST := 2.2
const COOP_HP_LAST := 2.6
const COOP_BOSS_HP_BONUS := 0.1
const COOP_BLOCK_MULT := 2.0

## Подпись о напарнике в углу экрана (здоровье, ход), заполняет CoopBattle.
var partner_info := ""

## true с момента старта общего забега и до выхода на титульный экран.
var in_run := false
## Личный бой из события: игрок дерётся один, напарник в это время идёт по карте (иначе — софт-лок).
var solo_battle := false
## Ник этого игрока: хранится на компьютере, показывается напарнику и в бою.
var my_nick := ""
## Общие настройки группы: выбирает хозяин в лобби, гость видит их и получает при старте.
var group_difficulty := 1.0
var group_trial := ""
signal group_settings_changed
## Номер общего забега: один и тот же у обоих игроков, по нему сверяются сохранения при «Продолжить забег».
var run_id := ""
## true, пока кооп-забег загружается из сохранения (start_run берёт файл сохранения, а не начинает заново).
var resume_pending := false
## peer_id -> {"name": String, "race": String}
var players: Dictionary = {}
var external_ip := ""

var _peer: ENetMultiplayerPeer = null
var _upnp: UPNP = null
var _port_thread: Thread = null
var _port_gen := 0
var _port_wanted := false
var _votes: Dictionary = {}
var _authorized := false
var route_committed := false
var waiting_for_map := false
var reward_pending := false
var leaving_pair := false
var lobby_done := false

func _save_between_rooms() -> void:
	var root_game: Variant = _main()
	if in_run and root_game != null and root_game.player_race != "" and not root_game.run_finished:
		root_game.save_run_file()

func _clear_pair_state() -> void:
	waiting_for_map = false
	route_committed = false
	reward_pending = false
	leaving_pair = false
	lobby_done = false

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
	var cb := Node.new()
	cb.name = "CoopBattle"
	cb.set_script(load("res://scripts/net/coop_battle.gd"))
	add_child(cb)
	var ex := Node.new()
	ex.name = "CoopExtras"
	ex.set_script(load("res://scripts/net/coop_extras.gd"))
	add_child(ex)
	var pk := Node.new()
	pk.name = "CoopPeek"
	pk.set_script(load("res://scripts/net/coop_peek.gd"))
	add_child(pk)
	var cev := Node.new()
	cev.name = "CoopEvents"
	cev.set_script(load("res://scripts/net/coop_events.gd"))
	add_child(cev)


# ------------------------------------------------------------------ состояние

func _exit_tree() -> void:
	if _port_thread != null:
		_port_thread.wait_to_finish()
		_port_thread = null


func is_host() -> bool:
	return _peer != null and multiplayer.is_server()


func my_id() -> int:
	if _peer == null:
		return 1
	return multiplayer.get_unique_id()


func _main() -> Variant:
	return get_tree().current_scene


func battle() -> Node:
	return get_node_or_null("CoopBattle")


## Дополнения коопа: панель напарника, кооп-карты и реликвии, узы наследия.
func extras() -> Node:
	return get_node_or_null("CoopExtras")


## Просмотр колоды друга и плашки «партнёр разыграл карту / выбрал путь».
func peek() -> Node:
	return get_node_or_null("CoopPeek")


## Общие события для двоих (70 штук): выбор события у хозяина, исход у обоих.
func coop_events() -> Node:
	return get_node_or_null("CoopEvents")


## Идёт кооп-забег с двумя игроками (от этого зависят кооп-карты и кооп-реликвии).
func coop_active() -> bool:
	return SHARED_BATTLE and in_run and players.size() >= 2


## Множитель здоровья врагов. biome — номер локации 0..9.
func hp_mult(is_boss: bool = false, biome: int = 0) -> float:
	if SHARED_BATTLE and in_run and players.size() >= 2 and not solo_battle:
		var t: float = clampf(float(biome) / 9.0, 0.0, 1.0)
		return lerpf(COOP_HP_FIRST, COOP_HP_LAST, t) + (COOP_BOSS_HP_BONUS if is_boss else 0.0)
	return 1.0


## Урон врагов в коопе НЕ растёт: как в StS2, они просто бьют каждого героя.
func dmg_mult() -> float:
	return 1.0


func block_mult() -> float:
	if SHARED_BATTLE and in_run and players.size() >= 2 and not solo_battle:
		return COOP_BLOCK_MULT
	return 1.0


# ------------------------------------------------------------------ лобби

# ------------------------------------------------------------------ общие настройки группы

func set_group_settings(diff: float, trial: String) -> void:
	if not is_host():
		return
	group_difficulty = diff
	group_trial = trial
	group_settings_changed.emit()
	if _peer != null:
		rpc("_rpc_group_settings", diff, trial)


@rpc("authority", "call_remote", "reliable")
func _rpc_group_settings(diff: float, trial: String) -> void:
	group_difficulty = diff
	group_trial = trial
	group_settings_changed.emit()


func group_difficulty_name() -> String:
	if group_difficulty <= 0.4:
		return "Лошпедус"
	if group_difficulty <= 0.9:
		return "Легко"
	if group_difficulty <= 1.1:
		return "Норма"
	return "Сложно"


func group_trial_name() -> String:
	if group_trial == "":
		return "Обычный забег"
	var g: Variant = _main()
	if g != null:
		var hall: Variant = g._architecture_modules.get("hall")
		if hall != null:
			var d: Dictionary = hall.trial_def(group_trial)
			if not d.is_empty():
				return "Испытание «%s»" % str(d.get("name", group_trial))
	return "Испытание"


# ------------------------------------------------------------------ ник игрока

func load_nick() -> String:
	if my_nick != "":
		return my_nick
	var cf := ConfigFile.new()
	if cf.load(PROFILE_PATH) == OK:
		my_nick = clean_nick(str(cf.get_value("profile", "nick", "")))
	return my_nick


func set_nick(value: String) -> void:
	my_nick = clean_nick(value)
	var cf := ConfigFile.new()
	cf.load(PROFILE_PATH)
	cf.set_value("profile", "nick", my_nick)
	cf.save(PROFILE_PATH)
	# уже в лобби — сообщаем напарнику новый ник
	if _peer != null and not players.is_empty():
		if is_host():
			players[1]["name"] = nick_or(my_nick, "Хозяин")
			_broadcast_lobby()
		else:
			rpc_id(1, "_rpc_nick", my_nick)


func clean_nick(value: String) -> String:
	var t: String = value.strip_edges().replace("\n", " ").replace("\t", " ")
	if t.length() > NICK_MAX:
		t = t.substr(0, NICK_MAX)
	return t


func nick_or(value: String, fallback: String) -> String:
	return value if value.strip_edges() != "" else fallback


@rpc("any_peer", "call_remote", "reliable")
func _rpc_nick(nick: String) -> void:
	if not is_host():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if players.has(id):
		players[id]["name"] = nick_or(clean_nick(nick), "Гость")
		_broadcast_lobby()


## Имя игрока по номеру соединения (для надписей в бою).
func name_of(id: int) -> String:
	if players.has(id):
		return str(players[id].get("name", "Игрок"))
	return "Игрок"


func my_name() -> String:
	return name_of(my_id())



func host_game() -> int:
	end_session()
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	players = {1: {"name": nick_or(load_nick(), "Хозяин"), "race": "", "skin": "default", "hero": "runi"}}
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


## Вид IPv4-адреса: "private" (домашняя сеть), "cgnat" (серый адрес провайдера), "public", "bad".
func ip_kind(ip: String) -> String:
	var parts: PackedStringArray = ip.strip_edges().split(".")
	if parts.size() != 4:
		return "bad"
	for p in parts:
		if not p.is_valid_int() or int(p) < 0 or int(p) > 255:
			return "bad"
	var a: int = int(parts[0])
	var b: int = int(parts[1])
	if a == 10 or a == 127 or a == 0 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or (a == 169 and b == 254):
		return "private"
	if a == 100 and b >= 64 and b <= 127:
		return "cgnat"
	return "public"


## Запускает в фоне: найти роутер, открыть UDP-порт (UPnP), узнать внешний адрес и понять,
## не серый ли он. Итог приходит сигналом port_result.
func open_port_async() -> void:
	_port_wanted = true
	if _port_thread != null:
		return
	_port_gen += 1
	_port_thread = Thread.new()
	_port_thread.start(_port_worker.bind(_port_gen))


func _port_worker(gen: int) -> void:
	var result: Dictionary = {"found": false, "mapped": false, "router_ip": "", "upnp": null, "gen": gen}
	var u := UPNP.new()
	var res: int = u.discover(2000, 2, "InternetGatewayDevice")
	if res != UPNP.UPNP_RESULT_SUCCESS:
		res = u.discover(3500, 6, "InternetGatewayDevice")
	if res == UPNP.UPNP_RESULT_SUCCESS:
		var gw: Variant = u.get_gateway()
		if gw != null and gw.is_valid_gateway():
			result["found"] = true
			var m: int = u.add_port_mapping(PORT, PORT, "Millennium Rebirth Coop", "UDP", 0)
			if m != UPNP.UPNP_RESULT_SUCCESS:
				m = u.add_port_mapping(PORT, PORT, "Millennium Rebirth Coop", "UDP", 7200)
			result["mapped"] = m == UPNP.UPNP_RESULT_SUCCESS
			result["router_ip"] = str(u.query_external_address())
			result["upnp"] = u
	call_deferred("_port_done", result)


func _port_done(result: Dictionary) -> void:
	if _port_thread != null:
		_port_thread.wait_to_finish()
		_port_thread = null
	var u: UPNP = result.get("upnp", null)
	# сессию закрыли, пока шёл поиск: убираем за собой и молчим
	if int(result.get("gen", 0)) != _port_gen or _peer == null or not is_host():
		if u != null and bool(result.get("mapped", false)):
			u.delete_port_mapping(PORT, "UDP")
		# игру успели закрыть и создать заново, пока шёл поиск: запускаем поиск ещё раз
		if _port_wanted and _peer != null and is_host():
			open_port_async()
		return
	_upnp = u if bool(result.get("mapped", false)) else null
	var public_ip: String = await _lookup_public_ip()
	if int(result.get("gen", 0)) != _port_gen or _peer == null:
		return
	_judge_port(result, public_ip)


## Спрашивает у обычного сайта «какой у меня адрес» (одно короткое обращение, ничего не передаём).
func _lookup_public_ip() -> String:
	for url in ["https://api.ipify.org", "https://icanhazip.com"]:
		var http := HTTPRequest.new()
		http.timeout = 5.0
		add_child(http)
		if http.request(url) != OK:
			http.queue_free()
			continue
		var r: Array = await http.request_completed
		http.queue_free()
		if int(r[0]) == HTTPRequest.RESULT_SUCCESS and int(r[1]) == 200:
			var ip: String = (r[3] as PackedByteArray).get_string_from_utf8().strip_edges()
			if ip_kind(ip) != "bad":
				return ip
	return ""


func _judge_port(result: Dictionary, public_ip: String) -> void:
	var found: bool = bool(result.get("found", false))
	var mapped: bool = bool(result.get("mapped", false))
	var router_ip: String = str(result.get("router_ip", ""))
	var router_kind: String = ip_kind(router_ip) if router_ip != "" else "bad"
	var verdict := ""
	var address := ""
	var details := ""
	if found and router_kind in ["private", "cgnat"]:
		verdict = "cgnat"
		details = "Роутер сообщает адрес %s: это «серый» адрес провайдера." % router_ip
	elif found and router_kind == "public" and public_ip != "" and public_ip != router_ip:
		verdict = "cgnat"
		details = "Роутер видит адрес %s, а из интернета вы выглядите как %s: между вами и интернетом ещё одно оборудование провайдера." % [router_ip, public_ip]
	elif found and mapped and router_kind == "public":
		verdict = "ok"
		address = router_ip
	elif found and mapped and router_kind == "bad" and public_ip != "":
		verdict = "ok"
		address = public_ip
	elif found:
		verdict = "manual"
		address = public_ip if public_ip != "" else router_ip
		details = "Роутер нашёлся, но не разрешил открыть порт."
	elif public_ip != "":
		verdict = "no_upnp"
		address = public_ip
		details = "Роутер не отвечает на автоматическое открытие порта (UPnP выключен или его нет)."
	else:
		verdict = "offline"
		details = "Не удалось узнать внешний адрес: нет интернета или он закрыт."
	external_ip = address
	port_result.emit(verdict, address, details)


func local_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		var s: String = str(a)
		if s.contains(":") or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		out.append(s)
	return out


## Адреса виртуальных сетей (Radmin VPN — 26.x.x.x, Hamachi — 25.x.x.x): их друг вводит вместо внешнего адреса.
func vpn_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in local_addresses():
		if a.begins_with("26.") or a.begins_with("25."):
			out.append(a)
	return out


func host_start() -> void:
	if is_host() and players.size() >= MAX_PLAYERS:
		rpc("_rpc_start", "%d_%d" % [Time.get_unix_time_from_system(), randi() % 100000], group_difficulty, group_trial)


## Что записано в кооп-сохранении этого компьютера: {} если сохранения нет.
func saved_run_info() -> Dictionary:
	for path in [COOP_SAVE_PATH, COOP_SAVE_PATH + ".bak"]:
		if not FileAccess.file_exists(path): continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (data is Dictionary) or str(data.get("coop_run_id", "")) == "": continue
		return {"id": str(data["coop_run_id"]), "floor": int(data.get("floor", 1)), "race": str(data.get("player_race", ""))}
	return {}


## Хозяин: продолжить сохранённый забег. Сначала спрашиваем гостя, есть ли у него то же сохранение.
func host_resume() -> void:
	if not is_host() or players.size() < MAX_PLAYERS:
		return
	var info: Dictionary = saved_run_info()
	if info.is_empty():
		toast("У вас нет сохранённого совместного забега.", 4.0)
		return
	rpc("_rpc_resume_query", str(info["id"]))


@rpc("authority", "call_remote", "reliable")
func _rpc_resume_query(id: String) -> void:
	var mine: Dictionary = saved_run_info()
	var ok: bool = not mine.is_empty() and str(mine["id"]) == id
	rpc_id(1, "_rpc_resume_answer", id, ok)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_resume_answer(id: String, ok: bool) -> void:
	if not is_host():
		return
	if not ok:
		toast("У напарника нет сохранения этого забега (или оно от другого забега). Начните новый.", 7.0)
		return
	rpc("_rpc_start_resume", id)


@rpc("authority", "call_local", "reliable")
func _rpc_start_resume(id: String) -> void:
	in_run = true
	resume_pending = true
	run_id = id
	solo_battle = false
	_votes.clear()
	var cb_res: Node = battle()
	if cb_res != null:
		cb_res.reset()
	_refresh_status()
	run_starting.emit()
	var g: Variant = _main()
	if g != null:
		g._leave_title_and_start(false)


## Меню паузы: сохранить забег и выйти в кооп-лобби; напарника зовём сделать то же самое.
## Хозяин НЕ рвёт связь, пока напарник не подтвердит, что его файл сохранения записан
## (раньше хозяин закрывал сеть через 0,35 с, а гость сохранялся через 0,6 с и терял карты).
var _save_ack_received := false
var _save_declined := false

func leave_to_lobby_saving() -> void:
	if not in_run or leaving_pair:
		return
	if reward_pending:
		toast("Сначала заверши выбор награды.", 3.0)
		return
	leaving_pair = true
	_save_between_rooms()
	if _peer != null and players.size() >= MAX_PLAYERS:
		_save_ack_received = false
		_save_declined = false
		rpc("_rpc_partner_to_lobby")
		# ждём подтверждения до 4 секунд; без ответа (старая версия игры, обрыв) выходим как раньше
		var waited := 0.0
		while not _save_ack_received and not _save_declined and in_run and waited < 4.0:
			await get_tree().create_timer(0.1).timeout
			waited += 0.1
		if _save_declined or (not _save_ack_received and coop_active()):
			leaving_pair = false
			toast("Нет подтверждения. Дождись напарника и повтори выход.", 4.0)
			return
		# небольшая пауза, чтобы последний пакет дошёл до напарника до закрытия сессии
		await get_tree().create_timer(0.25).timeout
	_go_lobby_saved()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_partner_to_lobby() -> void:
	if not in_run:
		return
	if reward_pending:
		rpc_id(multiplayer.get_remote_sender_id(), "_rpc_reward_busy")
		return
	leaving_pair = true
	toast("Напарник вышел в лобби. Забег сохранён.", 3.0)
	# Сначала записываем файл прямо сейчас и подтверждаем хозяину, потом уходим на титульный экран.
	var g: Variant = _main()
	if g != null:
		g.save_run_file()
	if _peer != null:
		rpc_id(multiplayer.get_remote_sender_id(), "_rpc_save_ack")
	await get_tree().create_timer(0.3).timeout
	_go_lobby_saved()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_reward_busy() -> void:
	if leaving_pair and players.has(multiplayer.get_remote_sender_id()): _save_declined = true

@rpc("any_peer", "call_remote", "reliable")
func _rpc_save_ack() -> void:
	if leaving_pair and players.has(multiplayer.get_remote_sender_id()):
		_save_ack_received = true


func _go_lobby_saved() -> void:
	if lobby_done or not in_run: return
	lobby_done = true
	var g: Variant = _main()
	if g == null:
		return
	# сохранение и возврат на титульный экран (там же закрывается сетевая сессия)
	g._return_to_title_preserve_progress()
	var lobby: Variant = g._architecture_modules.get("coop_lobby")
	if lobby != null:
		lobby.show_lobby()


func end_session() -> void:
	_clear_pair_state()
	solo_battle = false
	var pk_end: Node = peek()
	if pk_end != null:
		pk_end.on_reset()
	var cbr: Node = battle()
	if cbr != null:
		cbr.reset()
	_coin_active = false
	if _coin_ui != null and is_instance_valid(_coin_ui):
		_coin_ui.close()
	_coin_ui = null
	var cev_end: Node = coop_events()
	if cev_end != null:
		cev_end.on_reset()
	in_run = false
	resume_pending = false
	group_difficulty = 1.0
	group_trial = ""
	_votes.clear()
	_authorized = false
	_pending_map_peer = 0
	_pending_map_biome = -1
	players.clear()
	_port_gen += 1
	_port_wanted = false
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
	rpc_id(1, "_rpc_hello", PROTOCOL, load_nick())


func _on_connection_failed() -> void:
	end_session()
	join_failed.emit("Не удалось подключиться. Проверьте адрес, что хозяин уже создал игру и что у него открыт UDP-порт %d (лобби хозяина покажет, получилось ли). Если играете через Radmin: на компьютере хозяина разрешите UDP-порт %d в брандмауэре Windows (для всех профилей сети) и проверьте, что хозяин отвечает на пинг." % [PORT, PORT])


func _on_server_disconnected() -> void:
	_save_between_rooms()
	if leaving_pair: return
	var was_running: bool = in_run
	players.clear()
	players_changed.emit()
	var cb_gone: Node = battle()
	if cb_gone != null and was_running:
		cb_gone.on_partner_left()
	if was_running:
		release_waits()
		toast("Хозяин отключился. Забег продолжится без напарника.", 6.0)
	else:
		end_session()
		join_failed.emit("Хозяин закрыл лобби.")
	_refresh_status()


func _on_peer_disconnected(id: int) -> void:
	if not players.has(id): return
	_save_between_rooms()
	if leaving_pair: return
	var pname: String = "Партнёр"
	if players.has(id):
		pname = str(players[id].get("name", "Партнёр"))
	players.erase(id)
	_votes.erase(id)
	players_changed.emit()
	if is_host():
		_broadcast_lobby()
	if in_run:
		release_waits()
		toast("%s отключился. Дальше идёте без него." % pname, 6.0)
		var cb_left: Node = battle()
		if cb_left != null:
			cb_left.on_partner_left()
		_check_votes()
	_refresh_status()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_hello(protocol: int, nick: String = "") -> void:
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
	var guest_name: String = nick_or(clean_nick(nick), "Гость")
	if players.has(1) and str(players[1].get("name", "")) == guest_name:
		guest_name += " (2)"
	players[id] = {"name": guest_name, "race": "", "skin": "default", "hero": _free_hero_for(id)}
	rpc_id(id, "_rpc_group_settings", group_difficulty, group_trial)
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
func _rpc_start(new_run_id: String = "", diff: float = 1.0, trial: String = "") -> void:
	in_run = true
	resume_pending = false
	run_id = new_run_id
	solo_battle = false
	group_difficulty = diff
	group_trial = trial
	_votes.clear()
	var cb_new: Node = battle()
	if cb_new != null:
		cb_new.reset()
	_refresh_status()
	run_starting.emit()
	var g: Variant = _main()
	if g != null:
		# Общая сложность группы и (если выбрано) испытание действуют у обоих игроков.
		g.difficulty = diff
		var hall: Variant = g._architecture_modules.get("hall")
		if hall != null:
			# Испытание хозяина действует у обоих игроков. Раньше тут вызывался start_trial(),
			# который молча отказывал, если у игрока остался незавершённый забег, и кооп шёл без условий.
			var trial_err: String = ""
			if hall.has_method("start_trial_for_coop"):
				trial_err = str(hall.start_trial_for_coop(trial))
			elif trial != "" and hall.has_method("start_trial"):
				trial_err = str(hall.start_trial(trial))
			if trial_err != "":
				toast(trial_err, 5.0)
		g._leave_title_and_start(true)


# ------------------------------------------------------------------ выбор героя (Руни / Эйра)

## Герой, которого сейчас занимает игрок (по умолчанию Руни).
func hero_of(id: int) -> String:
	if players.has(id):
		var h: String = str(players[id].get("hero", "runi"))
		return h if h == "eira" else "runi"
	return "runi"


## Герой локального игрока. Вне кооператива всегда Руни.
func my_hero() -> String:
	if _peer == null or players.size() < 2:
		return "runi"
	return hero_of(my_id())


## Герой партнёра (для призрака в бою, значков карты и т.п.).
func partner_hero() -> String:
	var me: int = my_id()
	for id in players:
		if int(id) != me:
			return hero_of(int(id))
	return "runi"


## Герой, свободный для нового игрока: тот, которого не выбрал первый.
func _free_hero_for(id: int) -> String:
	for other in players:
		if int(other) != id:
			return "runi" if hero_of(int(other)) == "eira" else "eira"
	return "runi"


## Игрок выбирает героя в лобби. Хозяин решает: если партнёр уже играет этим героем,
## партнёр получает другого — так два игрока никогда не окажутся одинаковыми.
func choose_hero(hero: String) -> void:
	if hero != "runi" and hero != "eira":
		return
	var g: Variant = _main()
	if g != null:
		g.meta["coop_hero"] = hero
		g.save_meta()
	if _peer == null:
		return
	if is_host():
		_host_set_hero(1, hero)
	else:
		rpc_id(1, "_rpc_choose_hero", hero)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_choose_hero(hero: String) -> void:
	if is_host() and (hero == "runi" or hero == "eira"):
		_host_set_hero(multiplayer.get_remote_sender_id(), hero)


func _host_set_hero(id: int, hero: String) -> void:
	if not players.has(id) or in_run:
		return
	players[id]["hero"] = hero
	for other in players:
		if int(other) != id and hero_of(int(other)) == hero:
			players[other]["hero"] = "runi" if hero == "eira" else "eira"
	_broadcast_lobby()


# ------------------------------------------------------------------ раса партнёра

func report_race(rname: String) -> void:
	if not in_run or _peer == null:
		return
	var skin: String = "default"
	var g: Variant = _main()
	if g != null:
		skin = str(g._runi_skin_id())
	if is_host():
		_host_set_race(1, rname, skin)
	else:
		rpc_id(1, "_rpc_report_race", rname, skin)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_report_race(rname: String, skin: String = "default") -> void:
	if is_host():
		_host_set_race(multiplayer.get_remote_sender_id(), rname, skin)


func _host_set_race(id: int, rname: String, skin: String = "default") -> void:
	if players.has(id):
		players[id]["race"] = rname
		players[id]["skin"] = skin
		_broadcast_lobby()


# ------------------------------------------------------------------ голосование за узел карты

## Вызывается из _travel_to. true — клик превращён в голос, сам переход пока не делаем.
func intercept_travel(kind: String, tier: int, idx: int) -> bool:
	if in_run and reward_pending and not _authorized:
		toast("Заверши выбор награды перед переходом.", 3.0)
		return true
	if not in_run or _peer == null or _authorized or players.size() < 2:
		return false
	var g: Variant = _main()
	if route_committed: return true
	route_committed = true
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
	rpc("_rpc_vote_info", id, kind, tier, idx)
	_check_votes()


@rpc("authority", "call_local", "reliable")
func _rpc_vote_info(id: int, kind: String, tier_i: int = -1, idx_i: int = -1) -> void:
	if id == my_id():
		return
	var g: Variant = _main()
	var title: String = kind
	if g != null:
		title = str(g._map_kind_title(kind))
	toast("Партнёр выбрал: %s" % title, 6.0)
	var pk_vote: Node = peek()
	if pk_vote != null:
		pk_vote.set_partner_vote(kind, tier_i, idx_i)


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
		# Пути разошлись — решает бросок монеты: каждый берёт сторону, побеждает выпавшая.
		_start_coin_flip()
		return
	_votes.clear()
	rpc("_rpc_go", str(chosen[0]), int(chosen[1]), int(chosen[2]))




# ------------------------------------------------------------------ общие события

# Общие события: все RPC теперь объявлены в самом узле CoopEvents (scripts/net/coop_events.gd).



## Напарник ушёл: снимаем всё, что могло ждать его ответа (монета, общее событие, ожидание карты, голоса),
## чтобы игра не зависала. Вызывается при отключении любой стороны.
func release_waits(reason: String = "") -> void:
	if waiting_for_map:
		waiting_for_map = false
		var map_game: Variant = _main()
		if map_game != null and in_run and not leaving_pair: map_game.call_deferred("show_map")
	route_committed = false
	_coin_active = false
	_coin_sides.clear()
	_coin_votes.clear()
	if _coin_ui != null and is_instance_valid(_coin_ui):
		_coin_ui.close()
	_coin_ui = null
	_votes.clear()
	var ce_rel: Node = coop_events()
	if ce_rel != null:
		ce_rel.on_partner_gone()
	if _toast_label != null:
		_toast_label.visible = false
	var pk_rel: Node = peek()
	if pk_rel != null:
		pk_rel.clear_votes()

# ------------------------------------------------------------------ монета судьбы

var _coin_ui: Node = null
var _coin_sides: Dictionary = {}   # id -> "heads" / "tails" (только у хозяина)
var _coin_votes: Dictionary = {}   # id -> [kind, tier, idx] (только у хозяина)
var _coin_active := false


func _start_coin_flip() -> void:
	if _coin_active:
		return
	_coin_active = true
	_coin_sides.clear()
	_coin_votes = _votes.duplicate(true)
	_votes.clear()
	var ids: Array = players.keys()
	var packed: Array = []
	for id in ids:
		packed.append([int(id), str(_coin_votes[id][0]), int(_coin_votes[id][1]), int(_coin_votes[id][2])])
	rpc("_rpc_coin_open", packed)
	# Страховка: игрок не выбрал сторону за 45 секунд — сторона достаётся ему автоматически.
	get_tree().create_timer(45.0).timeout.connect(func() -> void:
		if not _coin_active:
			return
		for pid in players.keys():
			if not _coin_sides.has(pid):
				_host_coin_side(int(pid), "heads" if not _coin_sides.values().has("heads") else "tails"))


@rpc("authority", "call_local", "reliable")
func _rpc_coin_open(packed: Array) -> void:
	var g: Variant = _main()
	if g == null:
		return
	var mine := ""
	var theirs := ""
	var their_name := "Напарник"
	for e in packed:
		var title: String = str(g._map_kind_title(str(e[1])))
		if int(e[0]) == my_id():
			mine = title
		else:
			theirs = title
			if players.has(int(e[0])):
				their_name = str(players[int(e[0])].get("name", "Напарник"))
	if _coin_ui != null and is_instance_valid(_coin_ui):
		_coin_ui.close()
	var script: Script = load("res://scripts/ui/coin_flip_ui.gd")
	_coin_ui = script.new()
	g.add_child(_coin_ui)
	_coin_ui.open(mine, theirs, their_name)
	_coin_ui.side_picked.connect(_on_coin_side_picked)
	var pk_c: Node = peek()
	if pk_c != null:
		pk_c.clear_votes()


func _on_coin_side_picked(side: String) -> void:
	if is_host():
		_host_coin_side(1, side)
	else:
		rpc_id(1, "_rpc_coin_side", side)
	if _coin_ui != null and is_instance_valid(_coin_ui):
		_coin_ui.set_sides(side, "")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_coin_side(side: String) -> void:
	if is_host():
		_host_coin_side(multiplayer.get_remote_sender_id(), side)


func _host_coin_side(id: int, side: String) -> void:
	if not _coin_active or _coin_sides.has(id) or not (side == "heads" or side == "tails"):
		return
	_coin_sides[id] = side
	# Второму игроку достаётся оставшаяся сторона.
	var other := "tails" if side == "heads" else "heads"
	for pid in players.keys():
		if pid != id and not _coin_sides.has(pid):
			_coin_sides[pid] = other
	rpc("_rpc_coin_sides", _coin_sides)
	if _coin_sides.size() >= players.size() and players.size() >= 1:
		var result: String = "heads" if randi() % 2 == 0 else "tails"
		var winner_id := -1
		for pid in _coin_sides.keys():
			if _coin_sides[pid] == result:
				winner_id = int(pid)
		rpc("_rpc_coin_flip", result)
		var chosen: Array = _coin_votes.get(winner_id, _coin_votes.values()[0])
		await get_tree().create_timer(3.9).timeout
		if not _coin_active:
			return
		_coin_active = false
		_coin_votes.clear()
		_coin_sides.clear()
		rpc("_rpc_coin_done")
		rpc("_rpc_go", str(chosen[0]), int(chosen[1]), int(chosen[2]))


@rpc("authority", "call_local", "reliable")
func _rpc_coin_sides(sides: Dictionary) -> void:
	if _coin_ui == null or not is_instance_valid(_coin_ui):
		return
	var mine: String = str(sides.get(my_id(), ""))
	var theirs := ""
	for k in sides.keys():
		if int(k) != my_id():
			theirs = str(sides[k])
	_coin_ui.set_sides(mine, theirs)


@rpc("authority", "call_local", "reliable")
func _rpc_coin_flip(result: String) -> void:
	if _coin_ui != null and is_instance_valid(_coin_ui):
		_coin_ui.flip(result, 2.4)


@rpc("authority", "call_local", "reliable")
func _rpc_coin_done() -> void:
	if _coin_ui != null and is_instance_valid(_coin_ui):
		_coin_ui.close()
	_coin_ui = null


@rpc("authority", "call_local", "reliable")
func _rpc_toast(text: String, secs: float) -> void:
	toast(text, secs)


@rpc("authority", "call_local", "reliable")
func _rpc_go(kind: String, tier: int, idx: int) -> void:
	route_committed = false
	if not in_run or leaving_pair: return
	var g: Variant = _main()
	if g == null:
		return
	var target: Vector2 = g._map_boss_pos() if tier >= 9 else g._map_node_pos(tier, idx)
	# Закрываем локальную навигацию до запуска общей поездки, без возврата в старое меню.
	var overlay: Variant = g.settings_panel
	if is_instance_valid(overlay):
		overlay.hide()
		overlay.queue_free()
		g._close_settings_navigation()
	var pk_go: Node = peek()
	if pk_go != null:
		pk_go.clear_votes()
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
	waiting_for_map = false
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
	waiting_for_map = true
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
	if not waiting_for_map or not in_run: return
	waiting_for_map = false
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

	# Плашка коопа: компактная, слева под «Этаж/Биом» (справа её закрывали шестерёнка и список врагов).
	_status = Label.new()
	_status.position = Vector2(292.0, 12.0)
	_status.custom_minimum_size = Vector2(0.0, 26.0)
	_status.size = Vector2(250.0, 26.0)
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", Color("b8f0c8"))
	var status_box := StyleBoxFlat.new()
	status_box.bg_color = Color(0.04, 0.03, 0.10, 0.78)
	status_box.border_color = Color("6f58a0")
	status_box.set_border_width_all(1)
	status_box.set_corner_radius_all(8)
	status_box.content_margin_left = 10.0
	status_box.content_margin_right = 10.0
	status_box.content_margin_top = 2.0
	status_box.content_margin_bottom = 2.0
	_status.add_theme_stylebox_override("normal", status_box)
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
	var tip: String = ""
	var partner_seen: bool = false
	for id in players:
		if id == me:
			continue
		partner_seen = true
		var race: String = str(players[id].get("race", ""))
		text += " · %s" % str(players[id].get("name", "Игрок"))
		tip = "%s: %s" % [str(players[id].get("name", "Игрок")), race if race != "" else "выбирает расу…"]
		if partner_info.begins_with("пал"):
			text += " (%s)" % partner_info
	if not partner_seen:
		text += " · напарник вышел"
	_status.tooltip_text = tip
	_status.text = text
	_status.visible = true
