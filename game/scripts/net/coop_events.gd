extends Node
## Общие события кооператива, v2: тайный выбор, асимметричная информация, совместные броски d20.
## Данные: scripts/data/coop_events_data.gd (черновик: эта папка, файл coop_events_data.gd).
##
## Правила (поле rule):
##   prisoner — дилемма: каждый тайно выбирает 0 (сотрудничать) или 1 (предать). Исход свой, по паре выборов: cc/cd/dc/dd.
##   cipher   — шифр из двух половин: у каждого своя подсказка. Оба верно -> win, один -> half, никто -> fail (общий).
##   scales   — весы доверия: сумма тайных вкладов (каждый 1..3): low / balance / over (общий).
##   bid      — тайная ставка: won / lost / tie, исход свой.
##   dice     — совместный бросок d20 у обоих. Режим mode: sum | compare | both. Оба кубика видны каждому.
##
## Защита от договорённостей:
##   - выбор скрыт до вскрытия; вскрытие одновременно у обоих;
##   - порядок кнопок перемешан на каждом запуске (хозяин присылает order), «первая кнопка» не значит одно и то же;
##   - подсказки у каждого свои (seat 0 / seat 1), без объединения их решить нельзя.
## Таймауты: выбор и бросок — 60 с, затем решение за игрока автоматически (хозяин — за отсутствующего).
## Разрыв связи: событие закрывается без награды (on_partner_gone).
##
## Все RPC объявлены в этом узле: NetSession.CoopEvents, путь совпадает у обоих игроков.

const Data = preload("res://scripts/data/coop_events_data.gd")
const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
const D20Die = preload("res://scripts/ui/d20_die.gd")
const CHOICE_TIMEOUT := 60.0
const DICE_TIMEOUT := 60.0
const SPIN_STEPS := 14
const GUEST_WAIT_SKIP := 15.0

var _ev: Dictionary = {}
var _overlay: Control = null
var _order: Array = []            # позиция кнопки -> канонический индекс выбора (одинаков у обоих игроков)
var _buttons: Array = []
var _answers: Dictionary = {}     # только у хозяина: peer id -> канонический выбор
var _used: Array = []
var _my_pick := -1                # канонический индекс
var _wait_label: Label = null
var _res_label: Label = null
var _accept_btn: Button = null
var _dice_roll_btn: Button = null
var _dice_mine: Control = null
var _dice_other: Control = null
var _dice_ready: Dictionary = {}  # только у хозяина
var _dice_rolled := false
var _busy := false
var _token := 0                   # растёт при каждом событии: таймеры старых событий ничего не делают


func _g() -> Variant:
	return NetSession._main()


func _my_id() -> int:
	return multiplayer.get_unique_id()


func _my_seat() -> int:
	return 0 if NetSession.is_host() else 1


func _partner_of(me: int) -> int:
	for pid in NetSession.players.keys():
		if int(pid) != me:
			return int(pid)
	return me


func _identity(n: int) -> Array:
	var a: Array = []
	for i in n:
		a.append(i)
	return a


func _pairs_to_dict(pairs: Array) -> Dictionary:
	var d: Dictionary = {}
	for p in pairs:
		d[int((p as Array)[0])] = int((p as Array)[1])
	return d


## true — событие взято общим модулем, обычную комнату рисовать не нужно.
func try_show() -> bool:
	if not NetSession.coop_active():
		return false
	if _busy:
		return true
	_busy = true
	if NetSession.is_host():
		var idx: int = _pick_event()
		var n: int = (Data.get_event(idx).get("choices", []) as Array).size()
		var order: Array = _identity(n)
		order.shuffle()
		rpc("_rpc_ce_open", idx, order)
		_open(idx, order)
	else:
		# Гость ждёт, пока хозяин выберет и пришлёт событие.
		_show_wait("Ждём общее событие от хозяина…")
	return true


func _pick_event() -> int:
	var total: int = Data.EVENTS.size()-3
	var actor: Variant = _g()
	var vault: int = actor._architecture_modules["hall"].next_vault() if actor != null else 0
	if vault > 0: return total+vault-1
	var pool: Array = []
	for i in total:
		if not _used.has(i):
			pool.append(i)
	if pool.is_empty():
		_used.clear()
		for i in total:
			pool.append(i)
	var idx: int = pool[randi() % pool.size()]
	_used.append(idx)
	return idx


@rpc("authority", "call_remote", "reliable")
func _rpc_ce_open(idx: int, order: Array) -> void:
	open_from_host(idx, order)


## Совместимость: вызов без order строит тождественный порядок кнопок.
func open_from_host(idx: int, order: Array = []) -> void:
	_busy = true
	_open(idx, order)


func _show_wait(text: String) -> void:
	var g: Variant = _g()
	if g == null:
		return
	_clear()
	_overlay = _make_overlay(g)
	var l: Label = Kit.label(text, Vector2(0, g.VH * 0.45), Vector2(g.VW, 40), 26, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	_overlay.add_child(l)
	# Страховка от зависания: если хозяин так и не прислал событие, через 15 секунд можно уйти на карту.
	var ov: Control = _overlay
	get_tree().create_timer(GUEST_WAIT_SKIP).timeout.connect(func() -> void:
		if not is_instance_valid(ov) or ov != _overlay or not _ev.is_empty():
			return
		var skip := Button.new()
		skip.text = "ПРОДОЛЖИТЬ БЕЗ СОБЫТИЯ"
		skip.size = Vector2(420, 60)
		skip.position = Vector2((g.VW - 420.0) * 0.5, g.VH * 0.45 + 70.0)
		g._style_clean_gothic_button(skip, Color("b79bff"))
		skip.pressed.connect(func() -> void:
			_overlay = null
			_busy = false
			g._finish_encounter_to_map(ov))
		ov.add_child(skip))


func _make_overlay(g: Variant) -> Control:
	var ov := ColorRect.new()
	ov.name = "CoopEventOverlay"
	ov.size = Vector2(g.VW, g.VH)
	ov.color = Color(0, 0, 0, 0)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	g.add_child(ov)
	g.settings_panel = ov
	ov.tree_exiting.connect(func() -> void:
		if g.settings_panel == ov:
			g.settings_panel = null)
	g._add_scene_backdrop(ov, load("res://assets/ember/room%d.webp" % int({910:2,911:1,912:0}.get(int(_ev.get("id",1)),posmod(int(_ev.get("id",1))-1,4)))), 0.44)
	return ov


func _clear() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_wait_label = null
	_res_label = null
	_accept_btn = null
	_dice_roll_btn = null
	_dice_mine = null
	_dice_other = null
	_buttons = []


func _open(idx: int, order: Array) -> void:
	var g: Variant = _g()
	if g == null:
		_busy = false
		return
	_ev = Data.get_event(idx)
	if _ev.is_empty():
		_busy = false
		return
	_token += 1
	_answers.clear()
	_dice_ready.clear()
	_dice_rolled = false
	_my_pick = -1
	var is_dice: bool = str(_ev["rule"]) == "dice"
	var n: int = (_ev.get("choices", []) as Array).size()
	_order = order if order.size() == n else _identity(n)
	g.busy = true
	_clear()
	_overlay = _make_overlay(g)
	var ov: Control = _overlay
	var amb: Variant = g._architecture_modules.get("ambient_fx")
	if amb != null:
		amb.decorate_event(ov)

	var pw := 1040.0
	var ph := 740.0 if is_dice else 720.0
	var pos := Vector2((g.VW - pw) * 0.5, (g.VH - ph) * 0.5)
	var accent: String = "gold" if is_dice else "violet"
	var win: Panel = Kit.make_window(ov, pos, Vector2(pw, ph), accent)
	Kit.crest(win, "companions", Vector2(46,41))
	var badge: String = "ОБЩЕЕ СОБЫТИЕ · %s" % str(_ev["group"]).to_upper()
	Kit.ribbon(win, badge, pw * 0.5, -19.0, 520.0, Kit.GOLD_LIGHT if is_dice else Kit.VIOLET_LIGHT, 16)
	win.add_child(Kit.label(str(_ev["title"]), Vector2(100, 34), Vector2(pw - 200.0, 50), 32, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var desc: Label = Kit.label(str(_ev["desc"]), Vector2(70, 92), Vector2(pw - 140.0, 120), 19, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Kit.readable(win, desc)
	Kit.divider(win, 222.0, 680.0, accent)
	win.add_child(Kit.label(_hint_for(str(_ev["rule"])), Vector2(70, 232), Vector2(pw - 140.0, 30), 16, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))

	if is_dice:
		_build_dice(g, win, pw, ph)
	else:
		_build_choice(g, win, pw)
	_update_wait()
	_arm_timeout(_token)


func _build_choice(g: Variant, win: Panel, pw: float) -> void:
	# Тайная подсказка: у каждого игрока своя, напарник её не видит.
	var hints: Array = _ev.get("hints", [])
	var seat: int = _my_seat()
	var hint_txt: String = str(hints[seat]) if hints.size() > seat else ""
	var hint: Label = Kit.label("Только ты знаешь: " + hint_txt, Vector2(70, 262), Vector2(pw - 140.0, 60), 18, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	win.add_child(hint)

	var choices: Array = _ev.get("choices", [])
	var btn_w := 820.0
	var step := 74.0
	var y0 := 336.0
	for pos_i in choices.size():
		var b := Button.new()
		b.text = str(choices[int(_order[pos_i])])
		b.position = Vector2((pw - btn_w) * 0.5, y0 + float(pos_i) * step)
		b.size = Vector2(btn_w, 62)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.tooltip_text = b.text
		b.add_theme_font_size_override("font_size", 21)
		g._style_clean_gothic_button(b, Color("a98bdb"))
		b.pressed.connect(_on_pick.bind(pos_i))
		win.add_child(b)
		_buttons.append(b)
	_wait_label = Kit.label("", Vector2(70, 640), Vector2(pw - 140.0, 40), 19, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	win.add_child(_wait_label)


func _build_dice(g: Variant, win: Panel, pw: float, ph: float) -> void:
	var lbl_mine: Label = Kit.label("Ваш бросок", Vector2(120, 236), Vector2(210, 26), 18, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	win.add_child(lbl_mine)
	var lbl_other: Label = Kit.label("Бросок напарника", Vector2(690, 236), Vector2(230, 26), 18, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	win.add_child(lbl_other)
	_dice_mine = _make_die(win, Vector2(170, 266))
	_dice_other = _make_die(win, Vector2(700, 266))

	var table: Array = _ev.get("table", [])
	for i in table.size():
		win.add_child(Kit.label(str(table[i]), Vector2(90, 468.0 + float(i) * 32.0), Vector2(pw - 180.0, 30), 16, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER, false))

	_res_label = Kit.label("", Vector2(70, 596), Vector2(pw - 140.0, 40), 19, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	win.add_child(_res_label)
	_wait_label = Kit.label("", Vector2(70, ph - 112.0), Vector2(pw - 140.0, 26), 17, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	win.add_child(_wait_label)

	_dice_roll_btn = Button.new()
	_dice_roll_btn.text = "БРОСИТЬ КОСТИ"
	_dice_roll_btn.position = Vector2(pw * 0.5 - 170.0, ph - 84.0)
	_dice_roll_btn.size = Vector2(340, 60)
	_dice_roll_btn.add_theme_font_size_override("font_size", 22)
	g._style_clean_gothic_button(_dice_roll_btn, Color("e0bd79"))
	_dice_roll_btn.pressed.connect(_on_dice_press)
	win.add_child(_dice_roll_btn)

	_accept_btn = Button.new()
	_accept_btn.text = "ПРИНЯТЬ СУДЬБУ"
	_accept_btn.position = Vector2(pw * 0.5 - 170.0, ph - 84.0)
	_accept_btn.size = Vector2(340, 60)
	_accept_btn.add_theme_font_size_override("font_size", 22)
	_accept_btn.visible = false
	g._style_clean_gothic_button(_accept_btn, Color("b79bff"))
	win.add_child(_accept_btn)


func _make_die(parent: Control, pos: Vector2) -> Control:
	var die := Control.new()
	die.set_script(D20Die)
	die.size = Vector2(170, 190)
	die.position = pos
	die.pivot_offset = Vector2(85, 95)
	parent.add_child(die)
	die.call("set_value", "?")
	return die


func _hint_for(rule: String) -> String:
	if _ev.has("keeper"): return "Бой только по обоюдному согласию. При истечении времени вы уйдёте без боя."
	match rule:
		"prisoner": return "Выбор тайный. Награда зависит от пары: что выбрали вы и что выбрал напарник."
		"cipher": return "У каждого своя половина шифра. Вместе вы сложите ответ, но выбор делается втайне."
		"scales": return "Вложите тайно. Сумма вкладов решает, что случится с весами."
		"bid": return "Тайная ставка: кто ставит больше, тот забирает реликвию, у второго остаётся мелочь."
		"dice": return "Оба бросают d20. Каждый видит оба кубика, решает итог таблицы."
	return ""


func _update_wait() -> void:
	if _wait_label == null or not is_instance_valid(_wait_label):
		return
	if _my_pick < 0:
		_wait_label.text = ""
	else:
		_wait_label.text = "Ответ принят, выбор скрыт. Ждём напарника…"


func _wait_text(t: String) -> void:
	if _wait_label != null and is_instance_valid(_wait_label):
		_wait_label.text = t


## Таймауты: выбор и бросок. Срабатывают только для текущего события (токен).
func _arm_timeout(tok: int) -> void:
	var dl: float = DICE_TIMEOUT if str(_ev["rule"]) == "dice" else CHOICE_TIMEOUT
	get_tree().create_timer(dl).timeout.connect(_on_timeout.bind(tok))


func _on_timeout(tok: int) -> void:
	if tok != _token or _ev.is_empty():
		return
	var dice: bool = str(_ev["rule"]) == "dice"
	if NetSession.is_host():
		if dice:
			_host_roll_dice()
		else:
			for pid in NetSession.players.keys():
				if not _answers.has(int(pid)):
					_host_receive(int(pid), 1 if _ev.has("keeper") else randi() % maxi(1, _order.size()))
	else:
		if dice:
			_on_dice_press()
		elif _my_pick < 0 and not _buttons.is_empty():
			_on_pick(_order.find(1) if _ev.has("keeper") else randi() % _buttons.size())


# ------------------------------------------------------------------ выбор (тайный)

func _on_pick(pos: int) -> void:
	if _my_pick >= 0 or _ev.is_empty() or str(_ev["rule"]) == "dice":
		return
	if pos < 0 or pos >= _order.size():
		return
	var canon: int = int(_order[pos])
	_my_pick = canon
	for b in _buttons:
		if is_instance_valid(b):
			(b as Button).disabled = true
	_update_wait()
	if NetSession.is_host():
		_host_receive(_my_id(), canon)
	else:
		rpc_id(1, "_rpc_ce_answer", canon)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_ce_answer(canon: int) -> void:
	if NetSession.is_host():
		_host_receive(multiplayer.get_remote_sender_id(), canon)


func host_receive_answer(id: int, canon: int) -> void:
	_host_receive(id, canon)


func _host_receive(id: int, canon: int) -> void:
	if not NetSession.is_host() or _ev.is_empty() or _answers.has(id):
		return
	if canon < 0 or canon >= _order.size():
		return
	_answers[id] = canon
	if _answers.size() < NetSession.players.size():
		return
	_resolve_host()


func _resolve_host() -> void:
	var picks: Array = []
	for id in _answers.keys():
		picks.append([int(id), int(_answers[id])])
	# call_local: хозяин тоже получает результат через тот же путь.
	rpc("_rpc_ce_result", picks)


@rpc("authority", "call_local", "reliable")
func _rpc_ce_result(picks: Array) -> void:
	_on_choice_result(picks)


func _on_choice_result(picks: Array) -> void:
	if _ev.is_empty() or str(_ev["rule"]) == "dice":
		return
	var pd: Dictionary = _pairs_to_dict(picks)
	var me: int = _my_id()
	var other: int = _partner_of(me)
	var key: String = _outcome_key(me, pd, {})
	var prefix: String = "Вы выбрали: «%s». Напарник выбрал: «%s».\n" % [_label_of(int(pd.get(me, 0))), _label_of(int(pd.get(other, 0)))]
	_apply_outcome(key, prefix)


func _label_of(canon: int) -> String:
	var choices: Array = _ev.get("choices", [])
	if canon < 0 or canon >= choices.size():
		return "?"
	return str(choices[canon])


## Ключ исхода ДЛЯ ЭТОГО ИГРОКА. picks: id -> канонический выбор, rolls: id -> бросок d20.
## У всех игроков входные данные одинаковы, поэтому общие исходы совпадают, а личные различаются по «своему» выбору.
func _outcome_key(me: int, picks: Dictionary, rolls: Dictionary) -> String:
	var other: int = _partner_of(me)
	var mine: int = int(picks.get(me, -1))
	var theirs: int = int(picks.get(other, -1))
	match str(_ev["rule"]):
		"prisoner":
			return ("c" if mine == 0 else "d") + ("c" if theirs == 0 else "d")
		"cipher":
			var c: int = int(_ev.get("correct", -1))
			var good: int = (1 if mine == c else 0) + (1 if theirs == c else 0)
			return "win" if good == 2 else ("half" if good == 1 else "fail")
		"scales":
			var total: int = (mine + 1) + (theirs + 1)
			return "low" if total <= 3 else ("balance" if total == 4 else "over")
		"bid":
			if mine == theirs:
				return "tie"
			return "won" if mine > theirs else "lost"
		"dice":
			return _dice_key(me, other, rolls)
	return "fail"


func _dice_key(me: int, other: int, rolls: Dictionary) -> String:
	var a: int = int(rolls.get(me, 1))
	var b: int = int(rolls.get(other, 1))
	match str(_ev.get("mode", "sum")):
		"sum":
			if a == 20 and b == 20:
				return "both_crit"
			if a == 1 and b == 1:
				return "both_fail"
			return "win" if a + b >= int(_ev["dc"]) else "fail"
		"compare":
			if a == b:
				return "tie"
			return "won" if a > b else "lost"
		"both":
			var need: int = int(_ev["dc"])
			var passed: int = (1 if a >= need else 0) + (1 if b >= need else 0)
			return "both" if passed == 2 else ("one" if passed == 1 else "none")
	return "fail"


# ------------------------------------------------------------------ совместный бросок d20

func _on_dice_press() -> void:
	if _dice_roll_btn == null or not is_instance_valid(_dice_roll_btn) or _dice_roll_btn.disabled or _dice_rolled:
		return
	_dice_roll_btn.disabled = true
	_dice_roll_btn.visible = false
	_wait_text("Бросок принят. Ждём напарника…")
	if NetSession.is_host():
		_host_dice_ready(_my_id())
	else:
		rpc_id(1, "_rpc_ce_dice_ready")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_ce_dice_ready() -> void:
	if NetSession.is_host():
		_host_dice_ready(multiplayer.get_remote_sender_id())


func _host_dice_ready(id: int) -> void:
	if not NetSession.is_host() or _ev.is_empty() or str(_ev["rule"]) != "dice" or _dice_rolled:
		return
	_dice_ready[id] = true
	if _dice_ready.size() >= NetSession.players.size():
		_host_roll_dice()


## Хозяин бросает за всех и рассылает одинаковый набор значений. Вызов без готовности — только по таймауту.
func _host_roll_dice() -> void:
	if _dice_rolled or _ev.is_empty():
		return
	_dice_rolled = true
	var rolls: Array = []
	for pid in NetSession.players.keys():
		rolls.append([int(pid), randi_range(1, 20)])
	rpc("_rpc_ce_dice_go", rolls)


@rpc("authority", "call_local", "reliable")
func _rpc_ce_dice_go(rolls: Array) -> void:
	_on_dice_go(rolls)


func _on_dice_go(rolls: Array) -> void:
	if _ev.is_empty() or str(_ev["rule"]) != "dice" or _dice_mine == null or _dice_other == null:
		return
	_dice_rolled = true
	if _dice_roll_btn != null and is_instance_valid(_dice_roll_btn):
		_dice_roll_btn.visible = false
	_wait_text("")
	var rd: Dictionary = _pairs_to_dict(rolls)
	var me: int = _my_id()
	var other: int = _partner_of(me)
	_spin(_dice_mine, int(rd.get(me, 1)))
	_spin(_dice_other, int(rd.get(other, 1)))
	var tok: int = _token
	get_tree().create_timer(1.6).timeout.connect(_finish_dice.bind(tok, rd))


func _spin(die: Control, final_v: int) -> void:
	if die == null or not is_instance_valid(die):
		return
	var t: Tween = die.create_tween()
	for i in SPIN_STEPS:
		t.tween_callback(func() -> void: die.call("set_value", str(randi_range(1, 20))))
		t.tween_interval(0.04 + 0.03 * float(i) / float(SPIN_STEPS))
	t.tween_callback(func() -> void: die.call("set_value", str(final_v)))


func _finish_dice(tok: int, rd: Dictionary) -> void:
	if tok != _token or _ev.is_empty() or _res_label == null or not is_instance_valid(_res_label):
		return
	var me: int = _my_id()
	var other: int = _partner_of(me)
	var key: String = _outcome_key(me, {}, rd)
	var out: Dictionary = _outcome(key)
	var prefix: String = "Ваш бросок: %d. Бросок напарника: %d.\n" % [int(rd.get(me, 1)), int(rd.get(other, 1))]
	if int(rd.get(me, 1)) == 20 or int(rd.get(other, 1)) == 20:
		prefix += "Критический бросок! "
	_res_label.text = prefix + str(out.get("text", ""))
	if _accept_btn != null and is_instance_valid(_accept_btn):
		_accept_btn.visible = true
		_accept_btn.pressed.connect(_apply_outcome.bind(key, ""), CONNECT_ONE_SHOT)


# ------------------------------------------------------------------ исход и завершение

func _outcome(key: String) -> Dictionary:
	var outs: Dictionary = _ev.get("outs", {})
	return outs.get(key, {}) as Dictionary


func _apply_outcome(key: String, prefix: String) -> void:
	var g: Variant = _g()
	var out: Dictionary = _outcome(key)
	if g == null or out.is_empty():
		_abort_to_map()
		return
	var eff: Dictionary = (out["eff"] as Dictionary).duplicate(true)
	# Исход общего события честный: ни компенсаций золотом, ни скрытых бонусов (флаг читает event_resolve).
	eff["_dice"] = true
	var was_dice: bool = str(_ev.get("rule", "")) == "dice"
	var text: String = prefix + str(out["text"])
	var tone: String = str(out.get("tone", "neutral"))
	var overlay: Control = _overlay
	_overlay = null
	_ev = {}
	_busy = false
	_token += 1
	# Достижения кооператива: удачный бросок и 5 общих событий.
	g.meta["coop_events_done"] = int(g.meta.get("coop_events_done", 0)) + 1
	if was_dice and tone == "good":
		g.unlock_achievement("coop_dice")
	if int(g.meta["coop_events_done"]) >= 5:
		g.unlock_achievement("coop_campfire")
	g.save_meta()
	# Эффект применяется каждому у себя отдельно: тот же механизм, что у обычных событий.
	g.set_meta("coop_event_story", text)
	if eff.has("start_battle"):
		g.set_meta("coop_shared_event_battle", true)
	g.event_resolve(eff, overlay, tone)


## Выход на карту без награды: используется при разрыве связи и при сбое данных.
func _abort_to_map() -> void:
	var g: Variant = _g()
	var stuck: Control = _overlay
	_overlay = null
	_ev = {}
	_busy = false
	_token += 1
	if g != null:
		if g.has_meta("coop_event_story"):
			g.remove_meta("coop_event_story")
		g._finish_encounter_to_map(stuck)


## Напарник ушёл посреди события: окно закрывается безопасно, без награды (защита от софтлока).
func on_partner_gone() -> void:
	if _ev.is_empty() and _overlay == null:
		_busy = false
		return
	_abort_to_map()


## Сброс при выходе из коопа.
func on_reset() -> void:
	_clear()
	_ev = {}
	_answers.clear()
	_dice_ready.clear()
	_used.clear()
	_order = []
	_busy = false
	_my_pick = -1
	_dice_rolled = false
	_token += 1
