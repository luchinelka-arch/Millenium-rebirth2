extends Node
## Общие события кооператива: оба игрока видят ОДНО событие и решают его вместе.
## Хозяин выбирает событие и считает исход, гость только показывает окно и отправляет ответ.
## Данные — scripts/data/coop_events_data.gd (70 событий). Правила исхода:
##   match  — одинаковый выбор -> same0/same1, разный -> split
##   riddle — оба верно -> win, один -> half, никто -> fail
##   differ — разный выбор -> win, одинаковый -> fail
##   dice   — оба бросают d20 (бросок делает хозяин, показывается у обоих), сумма >= dc -> win
## Каждый исход выдаёт эффект КАЖДОМУ игроку отдельно через event_resolve (числа масштабируются глубиной).

const Data = preload("res://scripts/data/coop_events_data.gd")
const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")

var _ev: Dictionary = {}
var _overlay: Control = null
var _answers: Dictionary = {}        # id -> индекс выбора (только у хозяина)
var _used: Array = []                # уже показанные события (в этом забеге)
var _my_pick := -1
var _wait_label: Label = null
var _busy := false


func _g() -> Variant:
	return NetSession._main()


## true — событие взято общим модулем, обычную комнату рисовать не нужно.
func try_show() -> bool:
	if not NetSession.coop_active():
		return false
	if _busy:
		return true
	_busy = true
	if NetSession.is_host():
		var idx := _pick_event()
		NetSession.rpc("_rpc_coop_event_open", idx)
		_open(idx)
	else:
		# Гость ждёт, пока хозяин выберет и пришлёт событие.
		_show_wait("Ждём общее событие от хозяина…")
	return true


func _pick_event() -> int:
	var total: int = Data.EVENTS.size()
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


func _show_wait(text: String) -> void:
	var g: Variant = _g()
	if g == null:
		return
	_clear()
	_overlay = _make_overlay(g)
	var l := Kit.label(text, Vector2(0, g.VH * 0.45), Vector2(g.VW, 40), 26, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	_overlay.add_child(l)
	# Страховка от зависания: если хозяин так и не прислал событие, через 15 секунд можно уйти на карту.
	var ov: Control = _overlay
	get_tree().create_timer(15.0).timeout.connect(func() -> void:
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
	g._add_scene_backdrop(ov, g.EVENT_RUINS_ART, 0.66)
	return ov


func _clear() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


## Вызывается по сети у обоих игроков.
func open_from_host(idx: int) -> void:
	_busy = true
	_open(idx)


func _open(idx: int) -> void:
	var g: Variant = _g()
	if g == null:
		return
	g.busy = true
	_ev = Data.get_event(idx)
	if _ev.is_empty():
		_busy = false
		return
	_answers.clear()
	_my_pick = -1
	_clear()
	_overlay = _make_overlay(g)
	var ov: Control = _overlay
	var amb: Variant = g._architecture_modules.get("ambient_fx")
	if amb != null:
		amb.decorate_event(ov)

	var pw := 1040.0
	var ph := 720.0
	var pos := Vector2((g.VW - pw) * 0.5, (g.VH - ph) * 0.5)
	var rule: String = str(_ev["rule"])
	var accent: String = "gold" if rule == "dice" else "violet"
	var win: Panel = Kit.make_window(ov, pos, Vector2(pw, ph), accent)
	var badge: String = "ОБЩЕЕ СОБЫТИЕ · %s" % str(_ev["group"]).to_upper()
	Kit.ribbon(win, badge, pw * 0.5, -19.0, 520.0, Kit.GOLD_LIGHT if rule == "dice" else Kit.VIOLET_LIGHT, 16)
	win.add_child(Kit.label(str(_ev["title"]), Vector2(100, 34), Vector2(pw - 200.0, 50), 32, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var desc: Label = Kit.label(str(_ev["desc"]), Vector2(70, 92), Vector2(pw - 140.0, 120), 19, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	win.add_child(desc)
	Kit.divider(win, 222.0, 680.0, accent)

	var hint: String = _hint_for(rule)
	win.add_child(Kit.label(hint, Vector2(70, 232), Vector2(pw - 140.0, 30), 16, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))

	var choices: Array = _ev["choices"]
	var btn_w := 820.0
	var step := 86.0 if choices.size() <= 3 else 72.0
	var y0 := 276.0
	var buttons: Array = []
	for i in choices.size():
		var b := Button.new()
		b.text = str(choices[i])
		b.position = Vector2((pw - btn_w) * 0.5, y0 + float(i) * step)
		b.size = Vector2(btn_w, 64)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 21)
		g._style_clean_gothic_button(b, Kit.GOLD if rule == "dice" else Color("a98bdb"))
		var pick := i
		b.pressed.connect(func() -> void: _on_pick(pick, buttons))
		win.add_child(b)
		buttons.append(b)
	_wait_label = Kit.label("", Vector2(70, ph - 90.0), Vector2(pw - 140.0, 60), 19, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	win.add_child(_wait_label)
	_update_wait()


func _hint_for(rule: String) -> String:
	match rule:
		"match": return "Выбирайте вместе: итог зависит от того, совпадёт ли ваш выбор."
		"riddle": return "Каждый отвечает сам. Награда растёт, если верны оба ответа."
		"differ": return "Здесь выбор должен быть РАЗНЫМ: договоритесь, кто за что берётся."
		"dice": return "Оба бросают d20: решает общая сумма бросков."
	return ""


func _update_wait() -> void:
	if _wait_label == null or not is_instance_valid(_wait_label):
		return
	if _my_pick < 0:
		_wait_label.text = ""
	else:
		_wait_label.text = "Ответ принят. Ждём напарника…"


func _on_pick(i: int, buttons: Array) -> void:
	if _my_pick >= 0:
		return
	_my_pick = i
	for b in buttons:
		if is_instance_valid(b):
			(b as Button).disabled = true
	_update_wait()
	if NetSession.is_host():
		_host_receive(1, i)
	else:
		NetSession.rpc_id(1, "_rpc_coop_event_answer", i)


func host_receive_answer(id: int, i: int) -> void:
	_host_receive(id, i)


func _host_receive(id: int, i: int) -> void:
	if not NetSession.is_host() or _ev.is_empty() or _answers.has(id):
		return
	_answers[id] = i
	var need: int = NetSession.players.size()
	if _answers.size() < need:
		return
	_resolve_host()


func _resolve_host() -> void:
	var rule: String = str(_ev["rule"])
	var ids: Array = _answers.keys()
	var a: int = int(_answers[ids[0]])
	var b: int = int(_answers[ids[1]]) if ids.size() > 1 else a
	var key := ""
	var rolls: Array = []
	match rule:
		"match":
			key = ("same%d" % a) if a == b else "split"
		"riddle":
			var c: int = int(_ev["correct"])
			var good: int = (1 if a == c else 0) + (1 if b == c else 0)
			key = "win" if good == 2 else ("half" if good == 1 else "fail")
		"differ":
			key = "win" if a != b else "fail"
		"dice":
			var r1: int = randi_range(1, 20)
			var r2: int = randi_range(1, 20)
			rolls = [r1, r2]
			key = "win" if r1 + r2 >= int(_ev["dc"]) else "fail"
	NetSession.rpc("_rpc_coop_event_result", key, rolls)


## Исход приходит обоим одновременно.
func show_result(key: String, rolls: Array) -> void:
	var g: Variant = _g()
	if g == null:
		_busy = false
		return
	var out: Dictionary = _ev["outs"].get(key, {}) if not _ev.is_empty() else {}
	if out.is_empty():
		# Событие у этого игрока не открывалось (сбой связи): выходим на карту, а не висим в ожидании.
		var stuck := _overlay
		_overlay = null
		_ev = {}
		_busy = false
		if g.has_meta("coop_event_story"):
			g.remove_meta("coop_event_story")
		g._finish_encounter_to_map(stuck)
		return
	var eff: Dictionary = (out["eff"] as Dictionary).duplicate(true)
	var text: String = str(out["text"])
	if not rolls.is_empty():
		text = "Броски: %d и %d (сумма %d, нужно %d).\n%s" % [int(rolls[0]), int(rolls[1]), int(rolls[0]) + int(rolls[1]), int(_ev["dc"]), text]
	var ev_type := "neutral"
	if key in ["fail", "split"] and (eff.has("self_damage") or eff.has("curse")):
		ev_type = "bad"
	elif key in ["win", "same0", "same1"]:
		ev_type = "good"
	var overlay := _overlay
	_overlay = null
	_ev = {}
	_busy = false
	# Эффект применяется каждому у себя: числа считаются так же, как у обычных событий.
	# Перед применением вставляем общий текст исхода первой строкой итога.
	g.set_meta("coop_event_story", text)
	# Бой из такого события — общий для двоих (оба получили один и тот же исход).
	if eff.has("start_battle"):
		g.set_meta("coop_shared_event_battle", true)
	g.event_resolve(eff, overlay, ev_type)


## Напарник ушёл посреди события: решаем его в одиночку по ответу, который есть, иначе выходим на карту.
func on_partner_gone() -> void:
	if _busy == false and _ev.is_empty():
		return
	var g: Variant = _g()
	if g == null:
		return
	if not _ev.is_empty() and _my_pick >= 0 and NetSession.is_host():
		_answers[1] = _my_pick
		var rule: String = str(_ev["rule"])
		var key := "split"
		match rule:
			"match": key = ("same%d" % _my_pick)
			"riddle": key = "win" if _my_pick == int(_ev["correct"]) else "fail"
			"differ": key = "fail"
			"dice": key = "fail"
		show_result(key, [])
		return
	if _overlay != null and is_instance_valid(_overlay):
		var ov := _overlay
		_overlay = null
		_ev = {}
		_busy = false
		g._finish_encounter_to_map(ov)
		return
	_busy = false
	_ev = {}


## Сброс при выходе из коопа.
func on_reset() -> void:
	_clear()
	_ev = {}
	_answers.clear()
	_used.clear()
	_busy = false
	_my_pick = -1
