extends "res://scripts/core/game_module_base.gd"

## Доска объявлений: бесплатные поручения, которые предлагает лавка.
## Предложения лежат в _game.available_quests, взятые поручения — в _game.active_quests.
## Прогресс обычного поручения считается от момента взятия: counter - start.

const MAX_OFFERS := 3
const MAX_ACTIVE_REGULAR := 3
const BOARD_W := 1400.0
const BOARD_H := 820.0
const CARD_W := 300.0
const CARD_H := 520.0
const CARD_GAP := 30.0
const CARD_Y := 118.0

const GOAL_WORDS := {
	"kills": "врагов",
	"elites": "элит",
	"boss_kills": "боссов",
	"no_dmg_floors": "этажей без урона",
	"max_floor": "этажей",
	"dmg_dealt": "урона",
	"gold": "золота",
	"purchases": "покупок",
	"events_done": "событий",
	"chests": "сундуков",
	"upgrades": "карт улучшить",
	"heal_total": "HP восстановить",
	"potions_drunk": "зелий выпить",
	"curses_in_deck": "проклятий в колоде",
	"self_damage": "урона себе",
	"curses_removed": "проклятий очистить",
}

# ---------- состояние и данные ----------

func offer_count() -> int:
	return _game.available_quests.size()

func regular_active_count() -> int:
	var n: int = 0
	for key in _game.active_quests.keys():
		if not str(key).begins_with("cq_"):
			n += 1
	return n

func find_def(qid: String) -> Dictionary:
	for q in _game.QUESTS:
		if str(q["id"]) == qid:
			return q
	return {}

func progress_of(q: Dictionary, st: Dictionary) -> int:
	if str(q["id"]).begins_with("cq_"):
		return int(st.get("progress", 0))
	var counter: int = int(_game.quest_counters.get(str(q["type"]), 0))
	return maxi(0, counter - int(st.get("start", 0)))

func deadline_left(q: Dictionary, st: Dictionary) -> int:
	var dl: int = int(q.get("deadline_floors", 0))
	if dl <= 0:
		return -1
	var used: int = int(_game.floor_num) - int(st.get("taken_floor", int(_game.floor_num)))
	return maxi(0, dl - used)

func _eligible_ids() -> Array[String]:
	var out: Array[String] = []
	for q in _game.QUESTS:
		var qid: String = str(q["id"])
		if qid.begins_with("cq_") or q.has("companion"):
			continue
		if qid in _run_done() or _game.active_quests.has(qid) or qid in _game.available_quests:
			continue
		if int(q.get("min_floor", 0)) > int(_game.floor_num):
			continue
		out.append(qid)
	return out

## Новый набор предложений (ровно MAX_OFFERS = 3, если хватает пула). Вызывается при старте забега и в новой лавке.
## V85: спутниковые поручения (cq_*) тоже висят на доске — они занимают место среди трёх.
func roll_offers() -> void:
	_game.available_quests.clear()
	var companion_offer: String = _companion_offer_id()
	if companion_offer != "":
		_game.available_quests.append(companion_offer)
	var pool: Array[String] = _eligible_ids()
	pool.shuffle()
	var count: int = mini(pool.size(), MAX_OFFERS - _game.available_quests.size())
	for i in range(count):
		_game.available_quests.append(pool[i])

## V85: поручение-вербовка спутника. Одно на доске за раз, только для тех, кого ещё нет в отряде
## и чьё поручение не взято/не выполнено. Шанс появления — 55% (гарантированно, если отряд пуст).
func _companion_offer_id() -> String:
	if _game.companions.size() >= 5:
		return ""
	for key in _game.active_quests.keys():
		if str(find_def(str(key)).get("companion", "")) != "":
			return ""
	var pool: Array[String] = []
	for q in _game.QUESTS:
		var npc: String = str(q.get("companion", ""))
		if npc == "" or npc in _game.companions or not _game.NPC_DEFS.has(npc):
			continue
		var qid: String = str(q["id"])
		if qid in _run_done() or _game.active_quests.has(qid):
			continue
		if int(q.get("min_floor", 0)) > int(_game.floor_num):
			continue
		pool.append(qid)
	if pool.is_empty():
		return ""
	if not _game.companions.is_empty() and randf() > 0.55:
		return ""
	return pool[randi() % pool.size()]

## Совместимость: добавляет одно бесплатное предложение, если на доске меньше MAX_OFFERS.
func add_one_offer() -> void:
	if _game.available_quests.size() >= MAX_OFFERS:
		return
	var pool: Array[String] = _eligible_ids()
	if pool.is_empty():
		return
	pool.shuffle()
	_game.available_quests.append(pool[0])

## Удаляет устаревшие id (старые квесты, которых нет в QUESTS) из активных и предложений.
func sanitize() -> void:
	for key in _game.active_quests.keys():
		var qid: String = str(key)
		if qid.begins_with("cq_"):
			# Поручение спутника без описания показать нельзя — не держим «призрачную» награду.
			if not _game.NPC_QUESTS.has(qid.substr(3)):
				_game.active_quests.erase(key)
				if _game.meta.has("pending_quest_rewards"):
					_game.meta["pending_quest_rewards"].erase(qid)
			continue
		if find_def(qid).is_empty():
			_game.active_quests.erase(key)
			if _game.meta.has("pending_quest_rewards"):
				_game.meta["pending_quest_rewards"].erase(qid)
	var keep: Array[String] = []
	for id_value in _game.available_quests:
		var qid2: String = str(id_value)
		if find_def(qid2).is_empty() or qid2 in keep or _game.active_quests.has(qid2):
			continue
		keep.append(qid2)
	_game.available_quests.clear()
	for k in keep:
		if _game.available_quests.size() >= MAX_OFFERS:
			break
		_game.available_quests.append(k)

## Отказ от взятого поручения. Прогресс сбрасывается, свиток уходит в «выполнено/отклонено в этом забеге»,
## а на доску добавляется новое предложение вместо него.
func abandon(qid: String) -> bool:
	if not _game.active_quests.has(qid):
		return false
	_game.active_quests.erase(qid)
	# Обычное поручение до конца забега не вернётся; вербовка спутника может появиться снова.
	if str(find_def(qid).get("companion", "")) == "":
		var arr: Array = _run_done()
		if not qid in arr:
			arr.append(qid)
	if _game.meta.has("pending_quest_rewards"):
		_game.meta["pending_quest_rewards"].erase(qid)
	add_one_offer()
	_game.save_run_file()
	return true

func take(qid: String) -> void:
	if not qid in _game.available_quests:
		return
	if regular_active_count() >= MAX_ACTIVE_REGULAR:
		return
	var d: Dictionary = find_def(qid)
	if d.is_empty() or qid in _run_done():
		return
	var start: int = int(_game.quest_counters.get(str(d["type"]), 0))
	_game.active_quests[qid] = {"progress": 0, "done": false, "claimed": false, "start": start, "taken_floor": int(_game.floor_num)}
	_game.available_quests.erase(qid)
	_game.quest_counters["board_taken"] = int(_game.quest_counters.get("board_taken", 0)) + 1
	var ach = _game._architecture_modules.get("achievements_v2")
	if ach != null:
		ach.on_board_taken()
	_game.save_run_file()

## Поручения, уже выполненные в этом забеге (повторно на доске не появятся до нового забега).
func _run_done() -> Array:
	if not _game.meta.has("board_done_run"):
		_game.meta["board_done_run"] = []
	return _game.meta["board_done_run"]

func mark_done(qid: String) -> void:
	var arr: Array = _run_done()
	if not qid in arr:
		arr.append(qid)

## Начало нового забега: очистить список выполненных и разложить свежие свитки.
func reset_for_new_run() -> void:
	_game.meta["board_done_run"] = []
	roll_offers()

# ---------- оформление ----------

const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
## Слой доски: выше магазина (180) и боевого HUD (до 240), ниже итогов забега (900+).
## Раньше доска стояла на слое 50 — ПОД магазином. Её не было видно, а невидимый
## слой забирал все клики, и игра «зависала» сразу после нажатия кнопки.
const BOARD_LAYER := 260

const DIFF_WORDS := ["", "ЛЁГКОЕ", "НЕПРОСТОЕ", "ОПАСНОЕ"]
const DIFF_COLORS := [Color("cdb2f2"), Color("8fd19a"), Color("e0bd79"), Color("e2737b")]

func box(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb

func make_label(text: String, pos: Vector2, size_v: Vector2, font: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = true) -> Label:
	return Kit.label(text, pos, size_v, font, color, align, wrap)

## Совместимость со старым вызовом: вместо «деревянных досок» — тёмное окно в стиле игры.
func make_wood_board(parent: Control, board_size: Vector2) -> Panel:
	var pos := Vector2((float(_game.VW) - board_size.x) / 2.0, (float(_game.VH) - board_size.y) / 2.0)
	return Kit.make_window(parent, pos, board_size, "gold")

func _reward_text(d: Dictionary) -> String:
	var r: Dictionary = d.get("reward", {})
	return str(_game._quest_reward_str(r))

func _goal_text(d: Dictionary) -> String:
	var word: String = str(GOAL_WORDS.get(str(d["type"]), ""))
	return "%d %s" % [int(d["goal"]), word]

# ---------- окно доски ----------

## Закрывает доску и один раз вызывает on_close (магазин перерисовывается).
func _close_board(overlay: Control, on_close: Callable) -> void:
	if overlay == null or not is_instance_valid(overlay) or overlay.is_queued_for_deletion():
		return
	if overlay.has_meta("board_closed"):
		return
	overlay.set_meta("board_closed", true)
	if _game.settings_panel == overlay:
		_game.settings_panel = null
	overlay.queue_free()
	if on_close.is_valid():
		on_close.call()

## Окно регистрируется текущим модальным (settings_panel): Escape закрывает именно доску,
## а не магазин под ней, и боевой HUD (полоски HP врагов) прячется.
func show_board(on_close: Callable, animate_in: bool = true) -> void:
	var previous_modal: Control = _game.settings_panel
	var overlay := ColorRect.new()
	overlay.name = "QuestBoardOverlay"
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = BOARD_LAYER
	overlay.z_as_relative = false
	_game.add_child(overlay)
	_game._add_scene_backdrop(overlay, _game.SHOP_BACKGROUND_ART, 0.80)
	overlay.set_meta("escape_closable", true)
	overlay.set_meta("escape_action", Callable(self, "_close_board").bind(overlay, on_close))
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay:
			var back_ok: bool = previous_modal != null and is_instance_valid(previous_modal) and not previous_modal.is_queued_for_deletion()
			_game.settings_panel = previous_modal if back_ok else null)

	var board: Panel = Kit.make_window(overlay, Vector2((float(_game.VW) - BOARD_W) / 2.0, (float(_game.VH) - BOARD_H) / 2.0), Vector2(BOARD_W, BOARD_H), "gold")
	board.name = "QuestBoardWindow"
	var active_n: int = regular_active_count()
	Kit.ribbon(board, "ДОСКА ОБЪЯВЛЕНИЙ", BOARD_W * 0.5, -19.0, 380.0, Kit.GOLD_LIGHT, 20)
	board.add_child(make_label("Бесплатные поручения лавки. Взятое появится во вкладке «Квесты» (Q).", Vector2(60, 34), Vector2(BOARD_W - 120.0, 26), 17, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var counter_col: Color = Kit.BAD if active_n >= MAX_ACTIVE_REGULAR else Kit.GOLD
	var counter_lbl: Label = make_label("Активно поручений: %d из %d" % [active_n, MAX_ACTIVE_REGULAR], Vector2(60, 62), Vector2(BOARD_W - 120.0, 24), 16, counter_col, HORIZONTAL_ALIGNMENT_CENTER, false)
	counter_lbl.name = "QuestBoardCounter"
	board.add_child(counter_lbl)
	Kit.divider(board, 100.0, 620.0, "gold")

	var offers: Array = _game.available_quests.duplicate()
	var shown: int = 0
	for qid_value in offers:
		if not find_def(str(qid_value)).is_empty():
			shown += 1
	if shown == 0:
		Kit.gem(board, Vector2(BOARD_W * 0.5, 330.0), 96.0, 3)
		board.add_child(make_label("Все поручения разобраны.", Vector2(40, 400), Vector2(BOARD_W - 80.0, 40), 28, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
		board.add_child(make_label("Новые свитки появятся в следующей лавке.", Vector2(40, 446), Vector2(BOARD_W - 80.0, 30), 18, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	else:
		var total: float = float(shown) * CARD_W + float(shown - 1) * CARD_GAP
		var x0: float = (BOARD_W - total) / 2.0
		var idx: int = 0
		var holders: Array = []
		for qid_value in offers:
			var qid: String = str(qid_value)
			var d: Dictionary = find_def(qid)
			if d.is_empty():
				continue
			var target: Vector2 = Vector2(x0 + float(idx) * (CARD_W + CARD_GAP), CARD_Y + 14.0)
			var take_cb: Callable = func(holder_ref: Control) -> void:
				take(qid)
				# V85: без перерисовки окна — взятый свиток уносится к журналу,
				# соседние плавно съезжаются к центру, счётчик и кнопки обновляются на месте.
				holders.erase(holder_ref)
				fly_away(holder_ref, func() -> void: _after_take(board, holders))
				_slide_remaining(holders)
			var h: Control = _make_offer_card(board, d, target, 0.0, idx, active_n >= MAX_ACTIVE_REGULAR, animate_in, take_cb)
			holders.append(h)
			idx += 1
		board.set_meta("offer_holders", holders)

	var close_btn := Button.new()
	close_btn.name = "QuestBoardCloseButton"
	close_btn.text = "ЗАКРЫТЬ"
	close_btn.position = Vector2((BOARD_W - 260.0) / 2.0, BOARD_H - 76.0)
	close_btn.size = Vector2(260, 52)
	close_btn.add_theme_font_size_override("font_size", 18)
	_game._style_clean_gothic_button(close_btn, Kit.GOLD)
	close_btn.pressed.connect(func() -> void: _close_board(overlay, on_close))
	board.add_child(close_btn)
	if animate_in:
		_game._animate_modal_entrance(board)

func _make_offer_card(parent: Control, d: Dictionary, target: Vector2, rot: float, idx: int, full: bool, animate: bool, on_take: Callable) -> Control:
	var holder := Control.new()
	holder.name = "QuestOfferCard%d" % idx
	holder.size = Vector2(CARD_W, CARD_H)
	holder.pivot_offset = Vector2(CARD_W / 2.0, CARD_H / 2.0)
	holder.position = target + Vector2(0, 70) if animate else target
	holder.rotation = rot
	holder.modulate = Color(1, 1, 1, 0) if animate else Color(1, 1, 1, 1)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(holder)

	var diff: int = clampi(int(d.get("difficulty", 1)), 1, 3)
	var accent: Color = DIFF_COLORS[diff]
	var paper := Panel.new()
	paper.size = Vector2(CARD_W, CARD_H)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := Kit.surface(Color(0.055, 0.042, 0.090, 0.97), accent, 8, 2)
	sb.shadow_size = 14
	paper.add_theme_stylebox_override("panel", sb)
	holder.add_child(paper)
	Kit.decorate(paper, "violet" if diff == 1 else "gold")

	# Печать сверху: самоцвет и подпись сложности.
	Kit.gem(holder, Vector2(CARD_W * 0.5, 2.0), 46.0, diff)
	var companion_npc: String = str(d.get("companion", ""))
	var diff_caption: String = ("СПУТНИК · %s" % companion_npc.to_upper()) if companion_npc != "" else DIFF_WORDS[diff]
	holder.add_child(make_label(diff_caption, Vector2(0, 30), Vector2(CARD_W, 22), 13, Color("7fe0b0") if companion_npc != "" else accent, HORIZONTAL_ALIGNMENT_CENTER, false))
	holder.add_child(make_label(str(d.get("name", "Поручение")), Vector2(22, 54), Vector2(CARD_W - 44.0, 58), 23, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	Kit.divider(holder, 122.0, CARD_W - 70.0, "silver")
	holder.add_child(make_label(str(d.get("desc", "")), Vector2(26, 138), Vector2(CARD_W - 52.0, 86), 16, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	holder.add_child(make_label("Цель: " + _goal_text(d), Vector2(18, 232), Vector2(CARD_W - 36.0, 26), 16, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var dl: int = int(d.get("deadline_floors", 0))
	if dl > 0:
		holder.add_child(make_label("Срок: %d эт." % dl, Vector2(18, 262), Vector2(CARD_W - 36.0, 22), 14, Kit.BAD, HORIZONTAL_ALIGNMENT_CENTER, false))

	# Награда — плашка с настоящими иконками (монета, сердце, карта, реликвия, зелье).
	var reward_box := Panel.new()
	reward_box.position = Vector2(18, 296)
	reward_box.size = Vector2(CARD_W - 36.0, 110)
	reward_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_box.add_theme_stylebox_override("panel", box(Color(0.10, 0.075, 0.15, 0.72), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.35), 1, 8))
	holder.add_child(reward_box)
	reward_box.add_child(make_label("НАГРАДА", Vector2(0, 8), Vector2(reward_box.size.x, 20), 13, Kit.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false))
	var chips: Array = Kit.effect_chips(d.get("reward", {}))
	if companion_npc != "":
		reward_box.add_child(make_label("%s захочет присоединиться к отряду\n(можно отказаться)" % companion_npc, Vector2(8, 70), Vector2(reward_box.size.x - 16.0, 40), 13, Color("7fe0b0"), HORIZONTAL_ALIGNMENT_CENTER))
		chips = chips.slice(0, 2)
	if chips.is_empty():
		reward_box.add_child(make_label(_reward_text(d), Vector2(8, 40), Vector2(reward_box.size.x - 16.0, 60), 16, Kit.GOOD, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		Kit.chip_row(reward_box, chips.slice(0, 2), Vector2(4, 36), reward_box.size.x - 8.0, 30.0, 16)
		if chips.size() > 2:
			Kit.chip_row(reward_box, chips.slice(2, 4), Vector2(4, 72), reward_box.size.x - 8.0, 30.0, 16)

	var btn := Button.new()
	btn.name = "TakeQuestButton"
	btn.text = "ВЗЯТЬ ПОРУЧЕНИЕ"
	btn.position = Vector2(24, CARD_H - 82.0)
	btn.size = Vector2(CARD_W - 48.0, 50)
	btn.add_theme_font_size_override("font_size", 15)
	_game._style_clean_gothic_button(btn, accent)
	if full:
		btn.disabled = true
		btn.text = "ЛИМИТ ПОРУЧЕНИЙ"
		btn.tooltip_text = "Сначала заверши активные поручения (лимит %d)." % MAX_ACTIVE_REGULAR
	else:
		btn.pressed.connect(func() -> void:
			if btn.disabled:
				return
			btn.disabled = true
			on_take.call(holder))
	holder.add_child(btn)

	holder.mouse_entered.connect(func() -> void:
		if is_instance_valid(holder):
			holder.create_tween().tween_property(holder, "scale", Vector2(1.025, 1.025), 0.12))
	holder.mouse_exited.connect(func() -> void:
		if is_instance_valid(holder):
			holder.create_tween().tween_property(holder, "scale", Vector2.ONE, 0.12))

	if animate:
		var delay: float = 0.07 * float(idx)
		var tw: Tween = holder.create_tween()
		tw.set_parallel(true)
		tw.tween_property(holder, "position", target, 0.42).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "modulate:a", 1.0, 0.30).set_delay(delay)
	return holder

## Взятый свиток: сворачивается, вспыхивает золотом и улетает вверх-вправо — «в сумку к журналу».
func fly_away(holder: Control, done_cb: Callable) -> void:
	if holder == null or not is_instance_valid(holder):
		done_cb.call()
		return
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parent_ctrl: Control = holder.get_parent() as Control
	var stamp: Label = make_label("ВЗЯТО", Vector2(0, CARD_H * 0.42), Vector2(CARD_W, 60), 40, Kit.GOOD, HORIZONTAL_ALIGNMENT_CENTER, false)
	stamp.pivot_offset = Vector2(CARD_W * 0.5, 30)
	stamp.rotation = -0.22
	stamp.scale = Vector2(2.2, 2.2)
	stamp.modulate = Color(1, 1, 1, 0)
	holder.add_child(stamp)
	var tw: Tween = holder.create_tween()
	# 1) печать «ВЗЯТО» прихлопывается
	tw.tween_property(stamp, "modulate:a", 1.0, 0.10)
	tw.parallel().tween_property(stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "scale", Vector2(0.96, 0.96), 0.10)
	tw.tween_property(holder, "scale", Vector2(1.0, 1.0), 0.10)
	tw.tween_interval(0.18)
	# 2) свиток сворачивается по высоте и улетает к правому верхнему углу (кнопка «Квесты»)
	var fly_to: Vector2 = Vector2(BOARD_W - CARD_W * 0.5, -CARD_H * 0.6)
	if parent_ctrl != null:
		fly_to = Vector2(parent_ctrl.size.x - CARD_W * 0.3, -CARD_H * 0.55)
	tw.tween_property(holder, "scale", Vector2(0.9, 0.12), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(holder, "position", fly_to, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(holder, "scale", Vector2(0.25, 0.05), 0.42)
	tw.parallel().tween_property(holder, "modulate", Color(1.5, 1.3, 0.8, 0.0), 0.42)
	tw.finished.connect(func() -> void:
		if is_instance_valid(holder):
			holder.queue_free()
		done_cb.call())

## Соседние свитки плавно съезжаются к центру на освободившееся место.
func _slide_remaining(holders: Array) -> void:
	var live: Array = []
	for h in holders:
		if h != null and is_instance_valid(h):
			live.append(h)
	if live.is_empty():
		return
	var total: float = float(live.size()) * CARD_W + float(live.size() - 1) * CARD_GAP
	var x0: float = (BOARD_W - total) / 2.0
	for i in live.size():
		var hc: Control = live[i]
		var tgt := Vector2(x0 + float(i) * (CARD_W + CARD_GAP), CARD_Y + 14.0)
		var tw: Tween = hc.create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(hc, "position", tgt, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## После взятия: обновить счётчик, при достижении лимита — заблокировать остальные свитки,
## если свитков не осталось — показать надпись «Все поручения разобраны».
func _after_take(board: Control, holders: Array) -> void:
	if board == null or not is_instance_valid(board):
		return
	var active_n: int = regular_active_count()
	var counter: Label = board.get_node_or_null("QuestBoardCounter") as Label
	if counter != null:
		counter.text = "Активно поручений: %d из %d" % [active_n, MAX_ACTIVE_REGULAR]
		counter.add_theme_color_override("font_color", Kit.BAD if active_n >= MAX_ACTIVE_REGULAR else Kit.GOLD)
	var any_left := false
	for h in holders:
		if h == null or not is_instance_valid(h):
			continue
		any_left = true
		if active_n >= MAX_ACTIVE_REGULAR:
			var b: Button = h.get_node_or_null("TakeQuestButton") as Button
			if b != null:
				b.disabled = true
				b.text = "ЛИМИТ ПОРУЧЕНИЙ"
				b.tooltip_text = "Сначала заверши активные поручения (лимит %d)." % MAX_ACTIVE_REGULAR
	if not any_left:
		var a := make_label("Все поручения разобраны.", Vector2(40, 400), Vector2(BOARD_W - 80.0, 40), 28, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		var b2 := make_label("Новые свитки появятся в следующей лавке.", Vector2(40, 446), Vector2(BOARD_W - 80.0, 30), 18, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		for lbl in [a, b2]:
			lbl.modulate = Color(1, 1, 1, 0)
			board.add_child(lbl)
			lbl.create_tween().tween_property(lbl, "modulate:a", 1.0, 0.35)
