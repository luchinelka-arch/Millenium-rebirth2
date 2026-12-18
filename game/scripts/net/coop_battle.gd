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
var _initial_hand_pending := false # First guest turn must start with a playable hand.
var _phase_shadow: Array = []      # здоровье врагов до фазы врагов: нужно, чтобы пересылать урон шипов
## Цена воскрешения напарника у костра (Я-коины) и доля здоровья, с которой он встаёт.
const REVIVE_COST := 150
const REVIVE_HP_SHARE := 0.10
## С какой долей здоровья павший герой встаёт сам после победы в бою.
const RISE_HP_SHARE := 0.30

var _dead_local := false           # мой герой «призрак» в текущем бою (пропускает ход)
var _fallen_local := false         # мой герой пал и ещё не воскрешён (держится и между боями)
var _partner_fallen := false       # напарник пал и ещё не воскрешён
var _fallen_peers: Dictionary = {} # только у хозяина: peer_id -> true, пока герой не воскрешён
var _dead_peers: Dictionary = {}   # только у хозяина: кто в этом бою считается «закончившим ход»


# ------------------------------------------------------------------ служебное

func reset() -> void:
	_in_battle = false
	_ready_for_snapshots = false
	_in_action = false
	_shadow = []
	_phase_shadow = []
	_ended_local = false
	_phase_pass = false
	_ended.clear()
	_pending = {}
	_bid = 0
	_done_bid = 0
	_over_sent = false
	_initial_hand_pending = false
	_dead_local = false
	_fallen_local = false
	_partner_fallen = false
	_fallen_peers.clear()
	_dead_peers.clear()
	NetSession.partner_info = ""
	var ex_reset: Node = NetSession.extras()
	if ex_reset != null:
		ex_reset.on_reset()
	var pk_reset: Node = NetSession.peek()
	if pk_reset != null:
		pk_reset.on_reset()


## Цена воскрешения напарника: «Колокол павших» делает её дешевле на 50.
func revive_cost() -> int:
	var g: Variant = _g()
	if g != null and "Колокол павших" in g.relics:
		return maxi(0, REVIVE_COST - 50)
	return REVIVE_COST


## Напарник пал и ждёт воскрешения (для костра).
func partner_is_fallen() -> bool:
	return _partner_fallen and NetSession.in_run and NetSession.players.size() >= 2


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
	if NetSession.solo_battle:
		# Личный бой из события: общий бой не включаем, напарника не ждём.
		_in_battle = false
		_ready_for_snapshots = false
		_ended_local = false
		_phase_pass = false
		return
	_in_battle = true
	_ready_for_snapshots = false
	_in_action = false
	_ended_local = false
	_phase_pass = false
	_ended.clear()
	_over_sent = false
	_initial_hand_pending = true
	# Герой, павший в прошлом бою, в новый бой выходит живым: после победы он уже поднялся (on_victory),
	# а при сбое (например, напарник вышел) фиксируем это здесь, чтобы он никогда не оставался без карт.
	if _fallen_local and (not _partner_fallen or NetSession.players.size() < 2):
		_fallen_local = false
	_dead_local = _fallen_local
	if not _dead_local:
		_unghost_view()
	_dead_peers.clear()
	if NetSession.is_host():
		_dead_peers = _fallen_peers.duplicate()
		_bid += 1
	if not _pending.is_empty() and int(_pending.get("bid", 0)) <= _done_bid:
		_pending = {}


## Вызывается в конце start_turn(): враги расписали намерения, можно ходить.
## Урон, который враги получили во время фазы врагов (шипы, ответный урон блоком), у гостя
## иначе затёрся бы снимком хозяина. Пересылаем его хозяину приращением, как урон картами.
func _flush_phase_delta() -> void:
	if _phase_shadow.is_empty():
		return
	var g: Variant = _g()
	var before: Array = _phase_shadow
	_phase_shadow = []
	if g == null or NetSession.is_host():
		return
	var now: Array = _shadow_of(g.enemies)
	var names: Array = []
	var deltas: Array = []
	var any := false
	for i in range(mini(now.size(), before.size())):
		names.append(str(now[i]["name"]))
		var d: Dictionary = {}
		if str(now[i]["name"]) == str(before[i]["name"]):
			var diff: int = int(now[i]["hp"]) - int(before[i]["hp"])
			if diff < 0:
				d["hp"] = diff
				any = true
		deltas.append(d)
	if any:
		rpc_id(1, "_rpc_delta", names, deltas)


func on_turn_started() -> void:
	if not active():
		_phase_shadow = []
		return
	_flush_phase_delta()
	_ready_for_snapshots = true
	if not NetSession.is_host() and not _dead_local:
		_restore_guest_initial_hand()
	if _dead_local:
		_apply_ghost()
	else:
		var ex_turn: Node = NetSession.extras()
		if ex_turn != null:
			ex_turn.on_turn_start()
	if NetSession.is_host():
		_broadcast("turn")
	else:
		_try_apply()
	_send_hero()


## At the start of a fresh battle a guest must receive their initial hand.
## This runs once per battle, so an intentionally emptied hand later in the turn is never refilled.
func _restore_guest_initial_hand() -> void:
	if not _initial_hand_pending:
		return
	var g: Variant = _g()
	if g == null or not is_instance_valid(g):
		_initial_hand_pending = false
		return
	if g.hand.is_empty():
		# Recover the race starter deck if all four saved piles were lost.
		if int(g._card_inventory_total()) <= 0:
			g._ensure_race_starter_deck_integrity()
		# The normal first-turn draw may have been skipped by an old/corrupt save.
		if g.hand.is_empty() and (not g.deck.is_empty() or not g.discard.is_empty()):
			g.draw_cards(5)
			g.refresh_hand()
			g.update_ui()
	_initial_hand_pending = false


## Вернуть живому герою руку и кнопку «Конец хода» (после воскрешения или ухода напарника).
func _unghost() -> void:
	var g: Variant = _g()
	if g == null:
		return
	if g.hand_box != null and is_instance_valid(g.hand_box):
		g.hand_box.visible = true
	if g.end_btn != null and is_instance_valid(g.end_btn):
		g.end_btn.disabled = false
	g.busy = false


## Мягкий возврат руки и кнопки хода в начале боя (без сброса busy, чтобы не прервать анимации).
func _unghost_view() -> void:
	var g: Variant = _g()
	if g == null:
		return
	if g.hand_box != null and is_instance_valid(g.hand_box):
		g.hand_box.visible = true
	if g.end_btn != null and is_instance_valid(g.end_btn):
		g.end_btn.visible = true
		g.end_btn.disabled = false
	if g.player_visual != null and is_instance_valid(g.player_visual):
		g.player_visual.visible = true
	if int(g.player_hp) <= 0:
		g.player_hp = 1


## Павший герой в бою: руки нет, кнопка хода выключена, ход пропускается.
func _apply_ghost() -> void:
	var g: Variant = _g()
	if g == null:
		return
	g.player_hp = 0
	g.busy = true
	_ended_local = true
	if g.end_btn != null and is_instance_valid(g.end_btn):
		g.end_btn.disabled = true
	if g.hand_box != null and is_instance_valid(g.hand_box):
		g.hand_box.visible = false
	g.update_ui()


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
	if any and not _partner_fallen:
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


## Бой выигран (вызывается из win_floor). Победу видит тот, у кого враги умерли первыми:
## он сообщает напарнику, и тот тоже переходит к наградам. Павший герой встаёт с 1 HP.
func on_victory() -> void:
	if not _in_battle:
		return
	var won_bid: int = _bid
	var g: Variant = _g()
	var rose := false
	if _fallen_local and g != null:
		# Победа: павший герой встаёт сам (с долей здоровья) и со следующего боя снова играет с рукой.
		# Раньше он оставался «призраком» на всю игру — без карт и кнопки хода, пока не воскресят у костра.
		_fallen_local = false
		rose = true
		g.player_hp = maxi(1, int(ceil(float(g.player_max_hp) * RISE_HP_SHARE)))
		g.busy = true  # дальше ход ведёт обычный поток наград
		if g.hand_box != null and is_instance_valid(g.hand_box):
			g.hand_box.visible = true
		if g.end_btn != null and is_instance_valid(g.end_btn):
			g.end_btn.visible = true
		NetSession.toast("Победа! Твой герой поднялся на ноги: здоровье %d." % int(g.player_hp), 6.0)
		if NetSession.is_host():
			_fallen_peers.erase(1)
			_dead_peers.erase(1)
	_dead_local = false
	_in_battle = false
	_ready_for_snapshots = false
	_ended_local = false
	_ended.clear()
	_pending = {}
	_dead_peers.clear()
	_done_bid = maxi(_done_bid, _bid)
	var ex_won: Node = NetSession.extras()
	if ex_won != null:
		ex_won.on_battle_won()
	if NetSession.SHARED_BATTLE and NetSession.in_run and NetSession.players.size() >= 2:
		rpc("_rpc_won", won_bid)
		if rose:
			rpc("_rpc_partner_risen")


## Напарник поднялся сам после победы: снова считаем его живым.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_partner_risen() -> void:
	_partner_fallen = false
	NetSession.partner_info = ""
	if NetSession.is_host():
		_fallen_peers.erase(multiplayer.get_remote_sender_id())
		_dead_peers.erase(multiplayer.get_remote_sender_id())
	NetSession._refresh_status()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_won(_bid_from_partner: int) -> void:
	# напарник уже победил: у меня бой ещё идёт, закрываем его тем же путём, что и обычную победу
	if not _in_battle:
		return
	var g: Variant = _g()
	if g == null:
		return
	for i in range(g.enemies.size()):
		g.enemies[i]["hp"] = 0
	g.update_ui()
	g.win_floor()


## Герой погиб. Если напарник жив, забег продолжается: мой герой пропускает остаток боя и
## следующие бои, пока напарник не воскресит его у костра. true — настоящий конец забега отменён.
func intercept_death() -> bool:
	var coop_on: bool = NetSession.SHARED_BATTLE and NetSession.in_run and NetSession.players.size() >= 2
	if not coop_on or _over_sent:
		return false
	if NetSession.solo_battle:
		return false  # личный бой из события: воскрешать посреди боя некому, забег заканчивается
	var g: Variant = _g()
	if g == null:
		return false
	if _fallen_local:
		# призрак второй раз не умирает
		g.player_hp = 0 if _in_battle else 1
		return true
	if _partner_fallen:
		return false  # напарник уже пал — теперь это настоящий конец забега
	_fallen_local = true
	NetSession.toast("Твой герой пал. Напарник сможет воскресить тебя у костра за %d Я-коинов." % REVIVE_COST, 7.0)
	if _in_battle:
		_dead_local = true
		_ready_for_snapshots = true  # павший продолжает видеть бой и получит итог победы
		_apply_ghost()
	else:
		g.player_hp = 1
		g.update_ui()
	if NetSession.is_host():
		_fallen_peers[1] = true
		if _in_battle:
			_dead_peers[1] = true
			_host_mark_ended(1)
	rpc("_rpc_fallen")
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_fallen() -> void:
	var id: int = multiplayer.get_remote_sender_id()
	_partner_fallen = true
	_pending = {}
	NetSession.partner_info = "пал — воскресите его у костра"
	NetSession._refresh_status()
	if NetSession.is_host():
		_fallen_peers[id] = true
		if _in_battle:
			_dead_peers[id] = true
			_host_mark_ended(id)
			_host_check_all_dead()
	NetSession.toast("Напарник пал. Доведи бой и воскреси его у костра за %d Я-коинов." % revive_cost(), 6.0)


## Воскресить павшего напарника (кнопка у костра): платит тот, кто жив.
func revive_partner() -> bool:
	var g: Variant = _g()
	if g == null or not partner_is_fallen() or int(g.gold) < revive_cost():
		return false
	g.gold = int(g.gold) - revive_cost()
	_partner_fallen = false
	NetSession.partner_info = ""
	if NetSession.is_host():
		for id in NetSession.players.keys():
			if int(id) != 1:
				_fallen_peers.erase(id)
				rpc_id(int(id), "_rpc_revived")
	else:
		rpc_id(1, "_rpc_revived")
	NetSession._refresh_status()
	g.update_ui()
	NetSession.toast("Напарник воскрешён (%d%% здоровья)." % int(REVIVE_HP_SHARE * 100.0), 5.0)
	g.unlock_achievement("coop_revive")
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_revived() -> void:
	var g: Variant = _g()
	if g == null or not _fallen_local:
		return
	_fallen_local = false
	_dead_local = false
	if NetSession.is_host():
		_fallen_peers.erase(1)
		_dead_peers.erase(1)
	g.player_hp = maxi(1, int(ceil(float(g.player_max_hp) * REVIVE_HP_SHARE)))
	_unghost()
	g.update_ui()
	NetSession.toast("Напарник воскресил тебя! Здоровье: %d." % int(g.player_hp), 6.0)


## Пали оба в одну фазу: воскрешать некому, забег заканчивается у обоих.
func _host_check_all_dead() -> void:
	for id in NetSession.players.keys():
		if not _dead_peers.get(id, false):
			return
	var g: Variant = _g()
	if g != null and not g.run_finished:
		_fallen_local = false
		g.game_over()


## Герой погиб (вызывается из game_over): забег заканчивается у обоих.
func on_game_over() -> void:
	if _over_sent or not (NetSession.in_run and NetSession.players.size() >= 2):
		return
	_over_sent = true
	rpc("_rpc_run_over")


## Напарник отключился: если мы ждали его в конце хода, сразу начинаем ход врагов.
func on_partner_left() -> void:
	_phase_pass = false
	_phase_shadow.clear()
	_in_action = false
	var was_ghost: bool = _fallen_local
	var waiting: bool = _in_battle and _ended_local and not was_ghost
	var in_fight: bool = _in_battle
	_ready_for_snapshots = false
	_ended_local = false
	_ended.clear()
	_pending = {}
	_dead_local = false
	_fallen_local = false
	_partner_fallen = false
	_fallen_peers.clear()
	_dead_peers.clear()
	_in_battle = false
	NetSession.partner_info = ""
	var ex_left: Node = NetSession.extras()
	if ex_left != null:
		ex_left.on_reset()
	var g: Variant = _g()
	if g == null:
		return
	if was_ghost:
		# воскрешать некому: герой встаёт сам с 10% здоровья и играет дальше один
		g.player_hp = maxi(1, int(ceil(float(g.player_max_hp) * REVIVE_HP_SHARE)))
		if in_fight:
			_unghost()
		g.update_ui()
		return
	if waiting:
		_unghost()
		g._sync_modal_battle_overlay()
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
		if not _ended.get(id, false) and not _dead_peers.get(id, false):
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
	if g == null or not _in_battle or _dead_local:
		return
	_ended_local = false
	_ready_for_snapshots = false
	_in_action = false
	g.busy = false
	_phase_pass = true
	_phase_shadow = _shadow_of(g.enemies)
	await g._architecture_modules["combat"]._on_end_turn()


# ------------------------------------------------------------------ общее состояние врагов

func _broadcast(kind: String) -> void:
	if not NetSession.is_host() or NetSession.players.size() < 2 or _dead_local:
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
	if not NetSession.is_host() or not _in_battle or _dead_local:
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
	rpc("_rpc_hero", int(g.player_hp), int(g.player_max_hp), int(g.player_block), _ended_local, int(g.energy), int(g.max_energy))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_hero(hp: int, max_hp: int, block: int, ended: bool, energy: int = 0, max_energy: int = 0) -> void:
	var text := "HP %d/%d" % [hp, max_hp]
	if hp <= 0:
		text = "пал — воскресите у костра"
	else:
		if block > 0:
			text += " · блок %d" % block
		text += " · ход завершён" if ended else " · ходит"
	NetSession.partner_info = text
	NetSession._refresh_status()
	var ex_hero: Node = NetSession.extras()
	if ex_hero != null:
		ex_hero.update_partner(hp, max_hp, block, ended, energy, max_energy)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_run_over() -> void:
	if _over_sent:
		return
	_over_sent = true
	var g: Variant = _g()
	if g != null and not g.run_finished:
		NetSession.toast("Напарник пал. Забег окончен.", 4.0)
		g.game_over()


# Локальные кнопки гостя не входят в сетевой снимок врагов.
var _hand_check_delay := 0.0
var _retry_hand: Array = []

func _process(delta: float) -> void:
	if not _in_battle: return
	_hand_check_delay -= delta
	if _hand_check_delay > 0.0: return
	_hand_check_delay = 0.35
	_repair_guest_hand()

func _repair_guest_hand() -> void:
	if not active() or NetSession.is_host() or not _ready_for_snapshots: return
	if _dead_local or _fallen_local or _ended_local or _in_action or _phase_pass: return
	var g: Variant = _g()
	if not is_instance_valid(g) or g.busy or g.run_finished or g.player_hp <= 0 or g._traveling: return
	if g.enemies.is_empty() or g._all_enemies_dead(): return
	_restore_guest_initial_hand()
	if g.hand.is_empty(): return
	if g._target_selection_active or not g._modal_battle_visibility_snapshot.is_empty(): return
	for panel in [g.settings_panel, g.settings_window_layer, g.relic_discovery_layer, g.map_layer]:
		if is_instance_valid(panel) and panel.visible and not panel.is_queued_for_deletion(): return
	if not is_instance_valid(g.hand_box) or not is_instance_valid(g.hand_strip): return
	if not is_instance_valid(g.end_btn) or not g.end_btn.is_visible_in_tree() or g.end_btn.disabled: return
	var box: Control = g.hand_box
	var strip: Control = g.hand_strip
	box.show()
	strip.show()
	box.modulate.a = 1.0
	strip.modulate.a = 1.0
	var found := {}
	var visible_cards := 0
	for child in strip.get_children():
		if not (child is Button) or child.is_queued_for_deletion(): continue
		var button := child as Button
		var idx := int(button.get_meta("hand_card_index", -1))
		if idx < 0 or idx >= g.hand.size() or not button.is_visible_in_tree(): continue
		if button.disabled or button.modulate.a <= 0.01 or button.pressed.get_connections().is_empty(): continue
		found[idx] = true
		if button.get_global_rect().intersects(box.get_global_rect()): visible_cards += 1
	if found.size() == g.hand.size() and visible_cards > 0:
		_retry_hand.clear()
		return
	if _retry_hand == g.hand:
		_guest_text_hand(g, box, strip)
		return
	_retry_hand = g.hand.duplicate()
	# Только перерисовка: не меняем энергию, колоду, сброс и пепел.
	g.refresh_hand()

func _guest_text_hand(g: Variant, box: Control, strip: Control) -> void:
	for old in strip.get_children(): old.queue_free()
	var w := maxf(320.0, float(g.VW) - 600.0)
	box.size = Vector2(w, 270.0)
	box.position = Vector2((float(g.VW) - w) * 0.5, float(g.VH) - 290.0)
	var step := clampf(w / float(g.hand.size()), 125.0, 185.0)
	strip.custom_minimum_size = Vector2(maxf(w, step * g.hand.size()), 240.0)
	strip.size = strip.custom_minimum_size
	for i in g.hand.size():
		var card := str(g.hand[i])
		var info: Dictionary = g.card_info(card)
		var btn := Button.new()
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.clip_text = true
		btn.position = Vector2(step * i, 5)
		btn.size = Vector2(step - 4, 230)
		btn.text = "%s  ·  %d\n%s" % [card, 0 if g.all_cards_free or g.next_card_free else int(info.get("cost", 0)), str(info.get("desc", ""))]
		btn.set_meta("hand_card_index", i)
		btn.pressed.connect(g._on_hand_card_pressed.bind(i))
		btn.gui_input.connect(g._on_hand_card_gui_input.bind(i))
		strip.add_child(btn)
	box.set_deferred("scroll_horizontal", 0)
