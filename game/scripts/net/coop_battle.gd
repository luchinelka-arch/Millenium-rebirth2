extends Node
## Общий бой кооператива (2 игрока), по образцу Slay the Spire 2:
##  - оба игрока ходят ОДНОВРЕМЕННО: у каждого своя рука, колода, энергия и здоровье;
##  - враги бьют, только когда ОБА нажали «Конец хода», и бьют каждого героя отдельно;
##  - общее состояние врагов ведёт хозяин: урон гостя приходит к нему «приращениями»
##    (на сколько изменилось), хозяин применяет их и рассылает актуальное состояние.
## Узел создаётся автозагрузкой NetSession под именем «CoopBattle»: путь должен совпадать
## у обоих игроков, иначе @rpc не дойдут.

## Поля врага, которые гость передаёт хозяину приращением (остальные берутся только у хозяина).
const DELTA_KEYS := ["hp", "block", "poison", "bleed", "burn", "vuln", "chill", "oil", "frozen", "freeze_weak_turns", "dmg"]

var _in_battle := false
var _ready_for_snapshots := false  # игрок в своей фазе хода: можно принимать состояние врагов
var _in_action := false            # идёт розыгрыш карты или зелья: состояние врагов не трогаем
var _shadow: Array = []
var _ended_local := false          # я нажал «Конец хода» и жду напарника
var _phase_pass := false           # следующий вызов _on_end_turn — это сама фаза врагов
var _ended: Dictionary = {}        # только у хозяина: peer_id -> true
var _pending: Dictionary = {}      # последний полученный снимок врагов, ещё не применённый
var _bid := 0                      # номер боя (ведёт хозяин, гость запоминает из снимков)
var _done_bid := 0                 # последний завершённый бой: старые снимки отбрасываем
var _over_sent := false


# ------------------------------------------------------------------ служебное

func reset() -> void:
	_in_battle = false
	_ready_for_snapshots = false
	_in_action = false
	_shadow = []
	_ended_local = false
	_phase_pass = false
	_ended.clear()
	_pending = {}
	_bid = 0
	_done_bid = 0
	_over_sent = false
	NetSession.partner_info = ""


## Общий бой включён: кооп-забег, двое игроков на связи, мы в бою.
func active() -> bool:
	return NetSession.SHARED_BATTLE and NetSession.in_run and NetSession.players.size() >= 2 and _in_battle


func _g() -> Variant:
	return NetSession._main()


## Копия данных без узлов сцены: по сети уходят только числа, строки, словари и массивы.
func _clean(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return null
		TYPE_ARRAY:
			var arr: Array = []
			for x in v:
				var c: Variant = _clean(x)
				if c != null or x == null:
					arr.append(c)
			return arr
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k in v:
				var c2: Variant = _clean(v[k])
				if c2 != null or v[k] == null:
					d[k] = c2
			return d
	return v


func _snapshot() -> Array:
	var g: Variant = _g()
	var out: Array = []
	if g == null:
		return out
	for e in g.enemies:
		out.append(_clean(e))
	return out


func _shadow_of(enemies: Array) -> Array:
	var out: Array = []
	for e in enemies:
		var d: Dictionary = {"name": str(e.get("name", ""))}
		for k in DELTA_KEYS:
			d[k] = int(e.get(k, 0))
		out.append(d)
	return out


# ------------------------------------------------------------------ жизненный цикл боя

## Вызывается в конце new_enemy().
func on_new_enemy() -> void:
	if not (NetSession.SHARED_BATTLE and NetSession.in_run and NetSession.players.size() >= 2):
		return
	_in_battle = true
	_ready_for_snapshots = false
	_in_action = false
	_ended_local = false
	_phase_pass = false
	_ended.clear()
	_over_sent = false
	if NetSession.is_host():
		_bid += 1
	if not _pending.is_empty() and int(_pending.get("bid", 0)) <= _done_bid:
		_pending = {}


## Вызывается в конце start_turn(): враги расписали намерения, можно ходить.
func on_turn_started() -> void:
	if not active():
		return
	_ready_for_snapshots = true
	if NetSession.is_host():
		_broadcast("turn")
	else:
		_try_apply()
	_send_hero()


## Перед розыгрышем карты или зелья. true — мы открыли «окно действия» и обязаны закрыть его.
func before_action() -> bool:
	if not active() or _in_action:
		return false
	_in_action = true
	var g: Variant = _g()
	_shadow = _shadow_of(g.enemies) if g != null else []
	return true


## После розыгрыша: что изменилось у врагов — уходит хозяину (или рассылается им).
func after_action(started: bool) -> void:
	if not started:
		return
	_in_action = false
	var g: Variant = _g()
	if g == null:
		return
	var now: Array = _shadow_of(g.enemies)
	var names: Array = []
	var deltas: Array = []
	var any := false
	for i in range(mini(now.size(), _shadow.size())):
		names.append(str(now[i]["name"]))
		var d: Dictionary = {}
		if str(now[i]["name"]) == str(_shadow[i]["name"]):
			for k in DELTA_KEYS:
				var diff: int = int(now[i][k]) - int(_shadow[i][k])
				if diff != 0:
					d[k] = diff
					any = true
		deltas.append(d)
	if any:
		if NetSession.is_host():
			_broadcast("state")
		else:
			rpc_id(1, "_rpc_delta", names, deltas)
	_send_hero()
	_try_apply()


## Нажали «Конец хода» (или заморозка пропустила ход). true — нажатие перехвачено:
## враги ждут напарника. Сама фаза врагов проходит мимо (_phase_pass).
func intercept_end_turn() -> bool:
	if _phase_pass:
		_phase_pass = false
		return false
	if not active():
		return false
	var g: Variant = _g()
	if g == null:
		return false
	if g.busy or _ended_local:
		return true
	_ended_local = true
	g.busy = true
	if g.end_btn != null and is_instance_valid(g.end_btn):
		g.end_btn.disabled = true
	NetSession.toast("Ход завершён. Ждём напарника…", 4.0)
	_send_hero()
	if NetSession.is_host():
		_host_mark_ended(1)
	else:
		rpc_id(1, "_rpc_ended")
	return true


## Бой выигран (вызывается из win_floor).
func on_victory() -> void:
	if not _in_battle:
		return
	_in_battle = false
	_ready_for_snapshots = false
	_ended_local = false
	_ended.clear()
	_pending = {}
	_done_bid = maxi(_done_bid, _bid)
	if NetSession.SHARED_BATTLE and NetSession.in_run and NetSession.players.size() >= 2 and NetSession.is_host():
		# напарнику — последнее состояние (все враги мертвы): он сам перейдёт к наградам
		rpc("_rpc_snapshot", "state", _bid, _snapshot())


## Герой погиб (вызывается из game_over): забег заканчивается у обоих.
## Воскрешение павшего напарника на следующем этаже — этап 3.
func on_game_over() -> void:
	if _over_sent or not (NetSession.in_run and NetSession.players.size() >= 2):
		return
	_over_sent = true
	rpc("_rpc_run_over")


## Напарник отключился: если мы ждали его в конце хода, сразу начинаем ход врагов.
func on_partner_left() -> void:
	var waiting: bool = _in_battle and _ended_local
	_in_battle = false
	_ready_for_snapshots = false
	_ended_local = false
	_ended.clear()
	_pending = {}
	NetSession.partner_info = ""
	if waiting:
		var g: Variant = _g()
		if g != null:
			g.busy = false
			await g._architecture_modules["combat"]._on_end_turn()


# ------------------------------------------------------------------ конец хода у обоих

func _host_mark_ended(id: int) -> void:
	_ended[id] = true
	rpc("_rpc_partner_ended", id)
	_host_check_phase()


func _host_check_phase() -> void:
	if not NetSession.is_host() or not _in_battle:
		return
	for id in NetSession.players.keys():
		if not _ended.get(id, false):
			return
	_ended.clear()
	rpc("_rpc_phase")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_ended() -> void:
	if NetSession.is_host() and _in_battle:
		_host_mark_ended(multiplayer.get_remote_sender_id())


@rpc("authority", "call_local", "reliable")
func _rpc_partner_ended(id: int) -> void:
	if id != NetSession.my_id():
		NetSession.toast("Напарник закончил ход.", 3.0)


## Оба закончили ход: у каждого на своём экране враги бьют его героя, как в одиночной игре.
@rpc("authority", "call_local", "reliable")
func _rpc_phase() -> void:
	var g: Variant = _g()
	if g == null or not _in_battle:
		return
	_ended_local = false
	_ready_for_snapshots = false
	_in_action = false
	g.busy = false
	_phase_pass = true
	await g._architecture_modules["combat"]._on_end_turn()


# ------------------------------------------------------------------ общее состояние врагов

func _broadcast(kind: String) -> void:
	if not NetSession.is_host() or NetSession.players.size() < 2:
		return
	rpc("_rpc_snapshot", kind, _bid, _snapshot())


@rpc("authority", "call_remote", "reliable")
func _rpc_snapshot(kind: String, bid: int, enemies: Array) -> void:
	if bid <= _done_bid:
		return
	_bid = maxi(_bid, bid)
	_pending = {"kind": kind, "bid": bid, "enemies": enemies}
	_try_apply()


func _try_apply() -> void:
	if _pending.is_empty() or _in_action or not _ready_for_snapshots or not _in_battle:
		return
	var g: Variant = _g()
	if g == null:
		return
	var snaps: Array = _pending.get("enemies", [])
	_pending = {}
	_merge(g, snaps)


func _merge(g: Variant, snaps: Array) -> void:
	var cur: Array = g.enemies
	var structure_changed: bool = cur.size() != snaps.size()
	var death_changed := false
	if not structure_changed:
		for i in range(cur.size()):
			if str(cur[i].get("name", "")) != str(snaps[i].get("name", "")):
				structure_changed = true
				break
			if (int(cur[i].get("hp", 0)) <= 0) != (int(snaps[i].get("hp", 0)) <= 0):
				death_changed = true
	if structure_changed:
		# у гостя набор врагов выпал свой: берём точно такой же, как у хозяина
		g._clear_enemy_visuals()
		g.enemies = snaps
		g._build_enemy_visuals()
		g.locked_enemy_index = -1
		g._get_locked_target()
	else:
		for i in range(cur.size()):
			for k in snaps[i]:
				cur[i][k] = snaps[i][k]
		if death_changed:
			g._architecture_modules["mobs"].rebuild_visuals()
	g.update_ui()
	if g._all_enemies_dead():
		g.win_floor()


## Урон/эффекты гостя по врагам приходят хозяину приращениями и складываются с его собственными.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_delta(names: Array, deltas: Array) -> void:
	if not NetSession.is_host() or not _in_battle:
		return
	var g: Variant = _g()
	if g == null:
		return
	for i in range(mini(deltas.size(), g.enemies.size())):
		var e: Dictionary = g.enemies[i]
		if i < names.size() and str(e.get("name", "")) != str(names[i]):
			continue  # у гостя в этой позиции другой враг: чужой урон не применяем
		var d: Dictionary = deltas[i]
		for k in d:
			e[k] = int(e.get(k, 0)) + int(d[k])
		e["block"] = maxi(0, int(e.get("block", 0)))
		e["hp"] = mini(int(e.get("hp", 0)), int(e.get("max_hp", 1)))
		g.enemies[i] = e
	g._architecture_modules["mobs"].after_damage()
	g.update_ui()
	_broadcast("state")
	if g._all_enemies_dead():
		g.win_floor()


# ------------------------------------------------------------------ состояние напарника и гибель

func _send_hero() -> void:
	var g: Variant = _g()
	if g == null or not active():
		return
	rpc("_rpc_hero", int(g.player_hp), int(g.player_max_hp), int(g.player_block), _ended_local)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_hero(hp: int, max_hp: int, block: int, ended: bool) -> void:
	var text := "HP %d/%d" % [hp, max_hp]
	if block > 0:
		text += " · блок %d" % block
	text += " · ход завершён" if ended else " · ходит"
	NetSession.partner_info = text
	NetSession._refresh_status()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_run_over() -> void:
	if _over_sent:
		return
	_over_sent = true
	var g: Variant = _g()
	if g != null and not g.run_finished:
		NetSession.toast("Напарник пал. Забег окончен.", 4.0)
		g.game_over()
