extends "res://scripts/core/game_module_base.gd"

## Доска объявлений: бесплатные поручения, которые предлагает лавка.
## Предложения лежат в _game.available_quests, взятые поручения — в _game.active_quests.
## Прогресс обычного поручения считается от момента взятия: counter - start.

const MAX_OFFERS := 4
const MAX_ACTIVE_REGULAR := 4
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
		if qid.begins_with("cq_"):
			continue
		if qid in _run_done() or _game.active_quests.has(qid) or qid in _game.available_quests:
			continue
		if int(q.get("min_floor", 0)) > int(_game.floor_num):
			continue
		out.append(qid)
	return out

## Новый набор предложений (3–4 случайных). Вызывается при старте забега и при входе в новую лавку.
func roll_offers() -> void:
	_game.available_quests.clear()
	var pool: Array[String] = _eligible_ids()
	pool.shuffle()
	var count: int = mini(pool.size(), randi_range(3, MAX_OFFERS))
	for i in range(count):
		_game.available_quests.append(pool[i])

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
			continue
		if find_def(qid).is_empty():
			_game.active_quests.erase(key)
	var keep: Array[String] = []
	for id_value in _game.available_quests:
		var qid2: String = str(id_value)
		if qid2.begins_with("cq_"):
			continue
		if find_def(qid2).is_empty() or qid2 in keep:
			continue
		keep.append(qid2)
	_game.available_quests.clear()
	for k in keep:
		_game.available_quests.append(k)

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

func box(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb

func make_label(text: String, pos: Vector2, size_v: Vector2, font: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_v
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Деревянная доска: 6 досок с тёмными щелями и гвозди по углам.
func make_wood_board(parent: Control, board_size: Vector2) -> Panel:
	var board := Panel.new()
	board.size = board_size
	board.position = Vector2((float(_game.VW) - board_size.x) / 2.0, (float(_game.VH) - board_size.y) / 2.0)
	board.add_theme_stylebox_override("panel", box(Color("3a2614"), Color("5a3a1e"), 10, 14))
	parent.add_child(board)
	var tones: Array = ["3a2614", "422b18", "36230f", "3f2816", "392512", "442c19"]
	var plank_h: float = (board_size.y - 20.0) / 6.0
	for i in range(6):
		var y: float = 10.0 + float(i) * plank_h
		var plank := ColorRect.new()
		plank.color = Color(str(tones[i]))
		plank.position = Vector2(10.0, y)
		plank.size = Vector2(board_size.x - 20.0, plank_h - 4.0)
		plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(plank)
		var gap := ColorRect.new()
		gap.color = Color("1e1008")
		gap.position = Vector2(10.0, y + plank_h - 4.0)
		gap.size = Vector2(board_size.x - 20.0, 4.0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(gap)
	var nails: Array[Vector2] = [Vector2(22, 22), Vector2(board_size.x - 34.0, 22), Vector2(22, board_size.y - 34.0), Vector2(board_size.x - 34.0, board_size.y - 34.0)]
	for p in nails:
		var nail := Panel.new()
		nail.position = p
		nail.size = Vector2(12, 12)
		nail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nail.add_theme_stylebox_override("panel", box(Color("b8b8c0"), Color("56565e"), 2, 6))
		board.add_child(nail)
	return board

func _reward_text(d: Dictionary) -> String:
	var r: Dictionary = d.get("reward", {})
	var text: String = str(_game._quest_reward_str(r))
	return text

func _goal_text(d: Dictionary) -> String:
	var word: String = str(GOAL_WORDS.get(str(d["type"]), ""))
	return "%d %s" % [int(d["goal"]), word]

# ---------- окно доски ----------

func show_board(on_close: Callable, animate_in: bool = true) -> void:
	var overlay := ColorRect.new()
	overlay.name = "QuestBoardOverlay"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0.62)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 50
	_game.add_child(overlay)
	overlay.set_meta("escape_closable", true)
	_game._add_scene_backdrop(overlay, _game.BATTLE_ARENA_ART, 0.7)

	var close_cb: Callable = func() -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
		on_close.call()

	var board: Panel = make_wood_board(overlay, Vector2(BOARD_W, BOARD_H))
	var active_n: int = regular_active_count()
	board.add_child(make_label("ДОСКА ОБЪЯВЛЕНИЙ", Vector2(0, 26), Vector2(BOARD_W, 50), 36, Color("f2cb78"), HORIZONTAL_ALIGNMENT_CENTER, false))
	board.add_child(make_label("Поручения бесплатны. Активно %d/%d" % [active_n, MAX_ACTIVE_REGULAR], Vector2(0, 80), Vector2(BOARD_W, 26), 17, Color("d8c28a"), HORIZONTAL_ALIGNMENT_CENTER, false))

	var offers: Array = _game.available_quests.duplicate()
	var shown: int = 0
	for qid_value in offers:
		if find_def(str(qid_value)).is_empty():
			continue
		shown += 1
	if shown == 0:
		board.add_child(make_label("Все поручения разобраны. Загляни в следующую лавку.", Vector2(40, 320), Vector2(BOARD_W - 80.0, 60), 24, Color("f2cb78"), HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var total: float = float(shown) * CARD_W + float(shown - 1) * CARD_GAP
		var x0: float = (BOARD_W - total) / 2.0
		var idx: int = 0
		for qid_value in offers:
			var qid: String = str(qid_value)
			var d: Dictionary = find_def(qid)
			if d.is_empty():
				continue
			var target: Vector2 = Vector2(x0 + float(idx) * (CARD_W + CARD_GAP), CARD_Y)
			var rot: float = 0.03 if idx % 2 == 0 else -0.03
			var take_cb: Callable = func(holder_ref: Control) -> void:
				take(qid)
				var rebuild: Callable = func() -> void:
					if is_instance_valid(overlay):
						overlay.queue_free()
					show_board(on_close, false)
				fly_away(holder_ref, rebuild)
			_make_offer_card(board, d, target, rot, idx, active_n >= MAX_ACTIVE_REGULAR, animate_in, take_cb)
			idx += 1

	var close_btn := Button.new()
	close_btn.text = "Закрыть"
	close_btn.position = Vector2((BOARD_W - 160.0) / 2.0, 752)
	close_btn.size = Vector2(160, 44)
	_game.style_button(close_btn, Color("9b83c5"), true, false, false)
	close_btn.pressed.connect(close_cb)
	board.add_child(close_btn)
	_game._animate_modal_entrance(board)

func _make_offer_card(parent: Control, d: Dictionary, target: Vector2, rot: float, idx: int, full: bool, animate: bool, on_take: Callable) -> Control:
	var holder := Control.new()
	holder.size = Vector2(CARD_W, CARD_H)
	holder.pivot_offset = Vector2(CARD_W / 2.0, CARD_H / 2.0)
	holder.position = target + Vector2(0, -300) if animate else target
	holder.rotation = rot - 0.12 if animate else rot
	holder.modulate = Color(1, 1, 1, 0) if animate else Color(1, 1, 1, 1)
	parent.add_child(holder)

	var paper := Panel.new()
	paper.size = Vector2(CARD_W, CARD_H)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", box(Color("e8d6ae"), Color("b8955a"), 3, 4))
	holder.add_child(paper)
	for roll_y in [14.0, 486.0]:
		var roll := Panel.new()
		roll.position = Vector2(-12, roll_y)
		roll.size = Vector2(CARD_W + 24.0, 24)
		roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roll.add_theme_stylebox_override("panel", box(Color("c39a5c"), Color("7a5524"), 2, 12))
		holder.add_child(roll)
	var pin := Panel.new()
	pin.position = Vector2(CARD_W / 2.0 - 11.0, -6)
	pin.size = Vector2(22, 22)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_theme_stylebox_override("panel", box(Color("b02a2a"), Color("5a1010"), 2, 11))
	holder.add_child(pin)

	var diff: int = clampi(int(d.get("difficulty", 1)), 1, 3)
	var stars: String = "★".repeat(diff) + "☆".repeat(3 - diff)
	holder.add_child(make_label(str(d["name"]), Vector2(18, 48), Vector2(264, 56), 22, Color("3a2414"), HORIZONTAL_ALIGNMENT_CENTER))
	holder.add_child(make_label(stars, Vector2(18, 106), Vector2(264, 30), 20, Color("8a5a1e"), HORIZONTAL_ALIGNMENT_CENTER, false))
	holder.add_child(make_label(str(d.get("desc", "")), Vector2(18, 140), Vector2(264, 110), 15, Color("3a2414")))
	holder.add_child(make_label("Цель: " + _goal_text(d), Vector2(18, 254), Vector2(264, 40), 15, Color("3a2414")))
	var dl: int = int(d.get("deadline_floors", 0))
	if dl > 0:
		holder.add_child(make_label("Срок: %d этажей" % dl, Vector2(18, 296), Vector2(264, 26), 14, Color("7a2a1a")))
	holder.add_child(make_label("НАГРАДА", Vector2(18, 332), Vector2(264, 24), 14, Color("8a6a1e"), HORIZONTAL_ALIGNMENT_CENTER, false))
	holder.add_child(make_label(_reward_text(d), Vector2(18, 356), Vector2(264, 66), 18, Color("8a5a12"), HORIZONTAL_ALIGNMENT_CENTER))

	var btn := Button.new()
	btn.text = "ВЗЯТЬ ПОРУЧЕНИЕ"
	btn.position = Vector2(40, 436)
	btn.size = Vector2(220, 40)
	_game.style_button(btn, Color("8a5a1e"), true, false, false)
	if full:
		btn.disabled = true
		btn.tooltip_text = "Сначала заверши активные поручения (лимит %d)." % MAX_ACTIVE_REGULAR
	else:
		btn.pressed.connect(on_take.bind(holder))
	holder.add_child(btn)

	if animate:
		var delay: float = 0.08 * float(idx)
		var tw: Tween = holder.create_tween()
		tw.set_parallel(true)
		tw.tween_property(holder, "position", target, 0.55).set_delay(delay).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "rotation", rot, 0.6).set_delay(delay).set_trans(Tween.TRANS_ELASTIC)
		tw.tween_property(holder, "modulate:a", 1.0, 0.25).set_delay(delay)
	return holder

## Взятый свиток улетает вверх-вправо с поворотом и исчезает.
func fly_away(holder: Control, done_cb: Callable) -> void:
	var tw: Tween = holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "position", holder.position + Vector2(260, -700), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(holder, "rotation", holder.rotation + 0.6, 0.5)
	tw.tween_property(holder, "modulate:a", 0.0, 0.5)
	tw.finished.connect(done_cb)
