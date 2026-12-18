extends "res://scripts/core/game_module_base.gd"

## Extracted quests responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
const DIFF_WORDS := ["", "ЛЁГКОЕ", "НЕПРОСТОЕ", "ОПАСНОЕ"]
const DIFF_COLORS := [Color("cdb2f2"), Color("8fd19a"), Color("e0bd79"), Color("e2737b")]

func show_quests_panel() -> void:
	if NetSession.in_run and (NetSession.route_committed or NetSession.leaving_pair or _game._traveling): return
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var board_mod = _game._architecture_modules.get("quest_board")
	if board_mod == null: return
	board_mod.sanitize()
	var dim := ColorRect.new()
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game.CAMPFIRE_REFUGE_ART, 0.7)
	var bw: float = 1500.0
	var bh: float = 900.0
	var board: Panel = board_mod.make_wood_board(dim, Vector2(bw, bh))
	Kit.ribbon(board, "ВЗЯТЫЕ ПОРУЧЕНИЯ", bw * 0.5, -19.0, 380.0, Kit.GOLD_LIGHT, 20)
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(board,"journal",Vector2(36,23))
	board.add_child(board_mod.make_label("Новые поручения висят на доске объявлений в лавке. Активно %d из %d" % [int(board_mod.regular_active_count()), int(board_mod.MAX_ACTIVE_REGULAR)], Vector2(0, 40), Vector2(bw, 24), 17, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	Kit.divider(board, 84.0, 620.0, "gold")
	var regular: Array = []
	var companion: Array = []
	for key in _game.active_quests.keys():
		var qid: String = str(key)
		if qid.begins_with("cq_"):
			var npc_name: String = qid.substr(3)
			if _game.NPC_QUESTS.has(npc_name):
				var cq: Dictionary = _game.NPC_QUESTS[npc_name]
				companion.append({"id": qid, "name": str(cq["name"]), "desc": str(cq["desc"]), "type": "max_floor", "goal": int(cq["target_floor"]), "reward": {"gold": 15}})
		else:
			var d: Dictionary = board_mod.find_def(qid)
			if not d.is_empty():
				regular.append(d)
	if regular.is_empty():
		board.add_child(board_mod.make_label("Доска пуста. Загляни на доску объявлений в лавке.", Vector2(60, 300), Vector2(bw - 120.0, 60), 24, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var cw: float = 330.0
		var gap: float = 24.0
		var total: float = float(regular.size()) * cw + float(regular.size() - 1) * gap
		var x0: float = (bw - total) / 2.0
		for i in range(regular.size()):
			var d2: Dictionary = regular[i]
			_make_taken_scroll(board, d2, Vector2(x0 + float(i) * (cw + gap), 112), cw, 0.025 if i % 2 == 0 else -0.025, i)
	# Лента историй спутников
	var strip := Panel.new()
	strip.position = Vector2(40, 690)
	strip.size = Vector2(bw - 80.0, 130)
	strip.add_theme_stylebox_override("panel", board_mod.box(Color(0.10, 0.06, 0.16, 0.92), Color("9874c8"), 2, 10))
	board.add_child(strip)
	strip.add_child(board_mod.make_label("ИСТОРИИ СПУТНИКОВ", Vector2(18, 8), Vector2(400, 24), 16, Color("c4a4ef"), HORIZONTAL_ALIGNMENT_LEFT, false))
	if companion.is_empty():
		strip.add_child(board_mod.make_label("Спутники ещё не доверили тебе свои истории. Ищи их поручения на доске объявлений в лавке (зелёная печать «СПУТНИК»).", Vector2(18, 44), Vector2(strip.size.x - 36.0, 60), 15, Color("b9aed0")))
	else:
		var hb := HBoxContainer.new()
		hb.position = Vector2(18, 38)
		hb.size = Vector2(strip.size.x - 36.0, 84)
		hb.add_theme_constant_override("separation", 12)
		strip.add_child(hb)
		for cqd in companion:
			var row: Button = _game._make_quest_row(cqd, true)
			row.custom_minimum_size = Vector2(minf(440.0, (strip.size.x - 60.0) / float(companion.size())), 84)
			hb.add_child(row)
	_add_quest_close_buttons(dim, board, bw, bh)
	_game._animate_modal_entrance(board)

## Кнопки закрытия журнала: большая «ЗАКРЫТЬ» снизу и крестик в правом верхнем углу.
func _add_quest_close_buttons(dim: Control, board: Control, bw: float, bh: float) -> void:
	var close_fn := func() -> void:
		if is_instance_valid(dim):
			dim.queue_free()
		if _game.settings_panel == dim:
			_game.settings_panel = null
	var close := Button.new()
	close.name = "QuestPanelCloseButton"
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2((bw - 260.0) / 2.0, bh - 70.0)
	close.size = Vector2(260, 52)
	close.add_theme_font_size_override("font_size", 18)
	_game._style_clean_gothic_button(close, Kit.GOLD)
	close.pressed.connect(close_fn)
	board.add_child(close)
	var cross := Button.new()
	cross.name = "QuestPanelCrossButton"
	cross.text = "✕"
	cross.tooltip_text = "Закрыть журнал (Esc)"
	cross.position = Vector2(bw - 58.0, 12.0)
	cross.size = Vector2(44, 44)
	cross.add_theme_font_size_override("font_size", 22)
	_game._style_clean_gothic_button(cross, Kit.BAD)
	cross.z_index = 20
	cross.pressed.connect(close_fn)
	board.add_child(cross)

## Строка квеста спутника в ленте «Истории спутников». Выполненный — по клику забирается награда.
func _make_quest_row(q: Dictionary, _active: bool) -> Button:
	var board_mod = _game._architecture_modules.get("quest_board")
	var qid: String = str(q.get("id", ""))
	var st: Dictionary = _game.active_quests.get(qid, {})
	var done: bool = bool(st.get("done", false))
	var goal: int = maxi(1, int(q.get("goal", 1)))
	var prog: int = mini(goal, int(st.get("progress", 0)))
	var row := Button.new()
	row.name = "CompanionQuestRow"
	row.custom_minimum_size = Vector2(380, 84)
	row.focus_mode = Control.FOCUS_NONE
	row.clip_contents = true
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var edge: Color = Kit.GOOD if done else Color("9874c8")
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var bg := Color(0.10, 0.20, 0.12, 0.96) if done else Color(0.09, 0.06, 0.15, 0.96)
		if state == "hover":
			bg = bg.lightened(0.12)
		row.add_theme_stylebox_override(state, board_mod.box(bg, edge, 2 if state == "hover" else 1, 8))
	var title: Label = board_mod.make_label(str(q.get("name", "Поручение спутника")), Vector2(12, 6), Vector2(300, 22), 16, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, false)
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(title)
	var desc: Label = board_mod.make_label(str(q.get("desc", "")), Vector2(12, 30), Vector2(356, 26), 12, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_LEFT, false)
	desc.clip_text = true
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(desc)
	var foot_text: String = "ЗАБРАТЬ НАГРАДУ" if done else "Этаж %d / %d" % [prog, goal]
	var foot: Label = board_mod.make_label(foot_text, Vector2(12, 58), Vector2(356, 20), 13, Kit.GOOD if done else Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, false)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(foot)
	if done:
		row.pressed.connect(func() -> void:
			if not NetSession.in_run: row.disabled = true
			_game._claim_quest_reward(q))
	else:
		row.tooltip_text = "Поручение спутника: идёт, пока ты поднимаешься по этажам."
	return row

## Отказ от взятого поручения: свиток снимается с журнала, доска подбирает вместо него новое.
## Отказанное поручение до конца забега на доске не появится.
func abandon_quest(qid: String) -> bool:
	var board_mod = _game._architecture_modules.get("quest_board")
	if board_mod == null or qid.begins_with("cq_") or not _game.active_quests.has(qid):
		return false
	var st: Dictionary = _game.active_quests[qid]
	if bool(st.get("done", false)):
		return false
	return bool(board_mod.abandon(qid))

func show_quests_panel_refresh() -> void:
	if _game.settings_panel != null and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free()
		_game.settings_panel = null
	show_quests_panel()

func _make_taken_scroll(parent: Control, d: Dictionary, pos: Vector2, w: float, rot: float, idx: int) -> void:
	var board_mod = _game._architecture_modules.get("quest_board")
	var qid: String = str(d["id"])
	var st: Dictionary = _game.active_quests.get(qid, {})
	var goal: int = int(d["goal"])
	var prog: int = mini(goal, int(board_mod.progress_of(d, st)))
	var done: bool = bool(st.get("done", false))
	var h: float = 540.0
	var holder := Control.new()
	holder.size = Vector2(w, h)
	holder.pivot_offset = Vector2(w / 2.0, 0)
	holder.position = pos + Vector2(0, -40)
	holder.rotation = 0.0 * rot
	holder.modulate = Color(1, 1, 1, 0)
	parent.add_child(holder)
	var diff: int = clampi(int(d.get("difficulty", 1)), 1, 3)
	var accent: Color = DIFF_COLORS[diff]
	var paper := Panel.new()
	paper.size = Vector2(w, h)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", Kit.surface(Color(0.055, 0.042, 0.090, 0.97), Kit.GOOD if done else accent, 8, 2))
	holder.add_child(paper)
	Kit.decorate(paper, "gold" if done else "violet")
	Kit.gem(holder, Vector2(w * 0.5, 2.0), 46.0, diff)
	holder.add_child(board_mod.make_label(DIFF_WORDS[diff], Vector2(0, 30), Vector2(w, 22), 13, accent, HORIZONTAL_ALIGNMENT_CENTER, false))
	holder.add_child(board_mod.make_label(str(d["name"]), Vector2(16, 52), Vector2(w - 32.0, 52), 22, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	Kit.divider(holder, 112.0, w - 70.0, "silver")
	holder.add_child(board_mod.make_label(str(d.get("desc", "")), Vector2(22, 128), Vector2(w - 44.0, 80), 15, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	# Полоса прогресса
	var bar_bg := Panel.new()
	bar_bg.position = Vector2(24, 222)
	bar_bg.size = Vector2(w - 48.0, 24)
	bar_bg.add_theme_stylebox_override("panel", board_mod.box(Color(0.03, 0.02, 0.05, 0.95), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.55), 2, 8))
	holder.add_child(bar_bg)
	var fill := Panel.new()
	fill.position = Vector2(26, 224)
	var full_w: float = w - 52.0
	fill.size = Vector2(0, 20)
	fill.add_theme_stylebox_override("panel", board_mod.box(Color("6aa84a") if done else Color("8f6ad0"), Color(0, 0, 0, 0), 0, 7))
	holder.add_child(fill)
	var ratio: float = clampf(float(prog) / float(maxi(1, goal)), 0.0, 1.0)
	holder.add_child(board_mod.make_label("%d / %d" % [prog, goal], Vector2(24, 248), Vector2(w - 48.0, 24), 16, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var left: int = int(board_mod.deadline_left(d, st))
	if left >= 0 and not done:
		holder.add_child(board_mod.make_label("Осталось этажей: %d" % left, Vector2(16, 278), Vector2(w - 32.0, 24), 15, Kit.BAD, HORIZONTAL_ALIGNMENT_CENTER, false))
	var reward_box := Panel.new()
	reward_box.position = Vector2(18, 310)
	reward_box.size = Vector2(w - 36.0, 100)
	reward_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_box.add_theme_stylebox_override("panel", board_mod.box(Color(0.10, 0.075, 0.15, 0.72), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.35), 1, 8))
	holder.add_child(reward_box)
	reward_box.add_child(board_mod.make_label("НАГРАДА", Vector2(0, 6), Vector2(reward_box.size.x, 20), 13, Kit.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false))
	var chips: Array = Kit.effect_chips(d.get("reward", {}))
	if chips.is_empty():
		reward_box.add_child(board_mod.make_label(_quest_reward_str(d["reward"]), Vector2(8, 34), Vector2(reward_box.size.x - 16.0, 60), 16, Kit.GOOD, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		Kit.chip_row(reward_box, chips.slice(0, 2), Vector2(4, 32), reward_box.size.x - 8.0, 28.0, 16)
		if chips.size() > 2:
			Kit.chip_row(reward_box, chips.slice(2, 4), Vector2(4, 64), reward_box.size.x - 8.0, 28.0, 16)
	if done:
		var stamp := Panel.new()
		stamp.size = Vector2(170, 78)
		stamp.position = Vector2(w / 2.0 - 85.0, 150)
		stamp.pivot_offset = Vector2(85, 39)
		stamp.rotation = -0.25
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp.add_theme_stylebox_override("panel", board_mod.box(Color(0.20, 0.45, 0.22, 0.22), Color("8fd19a"), 4, 60))
		var st_lbl: Label = board_mod.make_label("ВЫПОЛНЕНО", Vector2(0, 22), Vector2(170, 34), 22, Color("b8f0bf"), HORIZONTAL_ALIGNMENT_CENTER, false)
		stamp.add_child(st_lbl)
		holder.add_child(stamp)
		stamp.scale = Vector2(1.6, 1.6)
		var stw: Tween = stamp.create_tween()
		stw.tween_property(stamp, "scale", Vector2.ONE, 0.35).set_delay(0.3 + 0.08 * float(idx)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var btn := Button.new()
		btn.text = "ЗАБРАТЬ НАГРАДУ"
		btn.position = Vector2(30, 438)
		btn.size = Vector2(w - 60.0, 50)
		_game._style_clean_gothic_button(btn, Kit.GOLD)
		btn.pressed.connect(func() -> void:
			if NetSession.in_run:
				_game._claim_quest_reward(d)
				return
			btn.disabled = true
			_coin_burst(holder)
			var ftw: Tween = holder.create_tween()
			ftw.set_parallel(true)
			ftw.tween_property(holder, "position:y", holder.position.y - 120.0, 0.45)
			ftw.tween_property(holder, "modulate:a", 0.0, 0.45)
			ftw.chain().tween_callback(func() -> void: _game._claim_quest_reward(d)))
		holder.add_child(btn)
	if not done and not qid.begins_with("cq_"):
		var drop := Button.new()
		drop.name = "AbandonQuestButton"
		drop.text = "ОТКАЗАТЬСЯ"
		drop.tooltip_text = "Отказаться от поручения — на доске появится новое."
		drop.position = Vector2(30, 438)
		drop.size = Vector2(w - 60.0, 50)
		drop.add_theme_font_size_override("font_size", 16)
		_game._style_clean_gothic_button(drop, Kit.BAD)
		var armed := [false]
		drop.pressed.connect(func() -> void:
			if not armed[0]:
				armed[0] = true
				drop.text = "ТОЧНО ОТКАЗАТЬСЯ?"
				drop.create_tween().tween_interval(3.0).finished.connect(func() -> void:
					if is_instance_valid(drop) and armed[0]:
						armed[0] = false
						drop.text = "ОТКАЗАТЬСЯ")
				return
			drop.disabled = true
			if abandon_quest(qid):
				_game.play_sfx(_game.sfx_hit)
				_game.show_quests_panel_refresh())
		holder.add_child(drop)
	var tw: Tween = holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "position", pos, 0.42).set_delay(0.07 * float(idx)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 1.0, 0.25).set_delay(0.07 * float(idx))
	tw.tween_property(fill, "size:x", full_w * ratio, 0.7).set_delay(0.35 + 0.07 * float(idx)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _coin_burst(holder: Control) -> void:
	var parent: Node = holder.get_parent()
	if parent == null: return
	var center: Vector2 = holder.position + Vector2(holder.size.x / 2.0, 440)
	for i in range(10):
		var coin := Panel.new()
		coin.size = Vector2(14, 14)
		coin.position = center
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f0c850")
		sb.border_color = Color("8a6010")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(7)
		coin.add_theme_stylebox_override("panel", sb)
		parent.add_child(coin)
		var ang: float = TAU * float(i) / 10.0 + randf_range(-0.2, 0.2)
		var dist: float = randf_range(90.0, 170.0)
		var ctw: Tween = coin.create_tween()
		ctw.set_parallel(true)
		ctw.tween_property(coin, "position", center + Vector2(cos(ang), sin(ang) - 0.6) * dist, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ctw.tween_property(coin, "modulate:a", 0.0, 0.6).set_delay(0.2)
		ctw.chain().tween_callback(coin.queue_free)

func _track_quest(qid: String) -> void:
	# Уже завершённые навсегда квесты нельзя взять повторно ни у торговца, ни в событии.
	if qid in _game.meta["quests_done"] or _game.active_quests.has(qid):
		_game.available_quests.erase(qid)
		return
	if not qid in _game.available_quests: return
	var board_mod = _game._architecture_modules.get("quest_board")
	if board_mod != null: board_mod.take(qid)
func _quest_reward_str(r: Dictionary) -> String:
	var parts: Array = []
	if r.has("gold"): parts.append("+%d Я-коинов" % int(r["gold"]))
	if r.has("card_random"): parts.append("карта (%s)" % str(r["card_random"]))
	if r.has("relic_random"): parts.append("реликвия")
	if r.has("potion_random"): parts.append("зелье")
	if r.has("heal"): parts.append("+%d HP" % int(r["heal"]))
	if r.has("max_hp"): parts.append("+%d макс. HP" % int(r["max_hp"]))
	if r.has("talent_points"): parts.append("+%d очков талантов" % int(r["talent_points"]))
	return ", ".join(parts) if not parts.is_empty() else "—"
func _run_has_cursed_cards() -> bool:
	for card in _game.deck:
		if bool(_game.CARDS.get(str(card), {}).get("curse", false)):
			return true
	return false

func check_quests() -> void:
	# КВЕСТЫ: производные счётчики синхронизируются перед проверкой
	_game.quest_counters["deck_size"] = _game.deck.size()
	_game.quest_counters["potion_count"] = _game.potions.size()
	_game.quest_counters["relic_count"] = _game.relics.size()
	_game.quest_counters["companion_count"] = _game.companions.size()
	_game.quest_counters["equip_count"] = _game.equipment.size()
	var syn = _game._architecture_modules.get("synergy")
	if syn != null:
		_game.quest_counters["curses_in_deck"] = int(syn.curse_count())
	var board_mod = _game._architecture_modules.get("quest_board")
	if board_mod == null: return
	board_mod.sanitize()
	for key in _game.active_quests.keys():
		var qid: String = str(key)
		if qid.begins_with("cq_"): continue
		var q: Dictionary = board_mod.find_def(qid)
		if q.is_empty(): continue
		var st: Dictionary = _game.active_quests[key]
		if bool(st.get("done", false)): continue
		var goal: int = int(q["goal"])
		var prog: int = int(board_mod.progress_of(q, st))
		st["progress"] = mini(prog, goal)
		if prog >= goal:
			st["done"] = true
			_game.active_quests[key] = st
			if not qid in _game.meta["pending_quest_rewards"]: _game.meta["pending_quest_rewards"].append(qid)
			_game.save_meta()
			_game.save_run_file()
			var notices = _game._architecture_modules.get("ui_notices")
			if notices != null:
				notices.quest_done_banner(str(q["name"]))
			elif _game.player_visual and is_instance_valid(_game.player_visual):
				_game._show_dialogue("Поручение выполнено: «%s» — забери награду во вкладке «Квесты»!" % str(q["name"]), 4.5, Color(1, 0.9, 0.4))
			continue
		var left: int = int(board_mod.deadline_left(q, st))
		if left == 0 and int(_game.floor_num) - int(st.get("taken_floor", 0)) > int(q.get("deadline_floors", 0)):
			_game.active_quests.erase(key)
			_game.save_run_file()
			if _game.player_visual and is_instance_valid(_game.player_visual):
				_game._show_dialogue("Поручение провалено: «%s». Срок истёк." % str(q["name"]), 4.0, Color(1, 0.5, 0.5))
		else:
			_game.active_quests[key] = st
func _grant_quest_reward(q: Dictionary) -> String:
	# V85: сразу начисляются только монеты, HP, энергия и таланты.
	# Карта, реликвия и зелье выдаются через окно выбора (3 варианта + «Отказаться») —
	# см. quest_reward_picker.gd; запуск — в _claim_quest_reward.
	var r: Dictionary = q["reward"]
	if r.has("gold"): _game.gold += int(r["gold"])
	if r.has("heal"):
		var quest_heal = int(r["heal"])
		_game.player_hp = mini(_game.player_hp + quest_heal, _game.player_max_hp)
	if r.has("max_hp"):
		var quest_max_hp = int(r["max_hp"])
		_game.player_max_hp += quest_max_hp
		_game.player_hp = mini(_game.player_max_hp, _game.player_hp + quest_max_hp)
	if r.has("energy"):
		_game.max_energy = mini(10, _game.max_energy + int(r["energy"]))
	if r.has("talent_points"):
		_game._grant_race_talent_points(int(r["talent_points"]), "награда за квест")
	return ""
func _update_companion_quests() -> void:
	for npc in _game.companions:
		var qid = "cq_" + str(npc)
		if not _game.active_quests.has(qid) or not _game.NPC_QUESTS.has(npc) or bool(_game.companion_quests_done.get(npc, false)):
			continue
		var qdef: Dictionary = _game.NPC_QUESTS[npc]
		var target = int(qdef.get("target_floor", _game.MAX_FLOORS))
		var state: Dictionary = _game.active_quests[qid]
		state["progress"] = mini(_game.floor_num, target)
		if _game.floor_num >= target and not bool(state.get("done", false)):
			state["done"] = true
			_game.active_quests[qid] = state
			if not qid in _game.meta["quests_done"]: _game.meta["quests_done"].append(qid)
			if not qid in _game.meta["pending_quest_rewards"]: _game.meta["pending_quest_rewards"].append(qid)
			_game.companion_quests_done[npc] = true
			_game.save_meta()
			var notices_c = _game._architecture_modules.get("ui_notices")
			if notices_c != null:
				notices_c.quest_done_banner(str(qdef["name"]))
			else:
				_game._show_dialogue("История спутника завершена: «%s». Забери награду в панели квестов." % str(qdef["name"]), 5.0, Color(0.7, 1.0, 0.85))
			_game.save_run_file()

func _claim_quest_reward(q: Dictionary) -> void:
	if NetSession.in_run and (NetSession.reward_pending or NetSession.route_committed or NetSession.leaving_pair or _game._traveling or _game._is_mid_battle_checkpoint() or (NetSession.battle() != null and NetSession.battle().active())):
		NetSession.toast("Награда останется в журнале. Забери её между боями до выбора пути.", 4.0)
		return
	# КВЕСТЫ: награда выдаётся нажатием на выполненный квест
	var qid = str(q["id"])
	var st: Dictionary = _game.active_quests.get(qid, {})
	if not bool(st.get("done", false)) or bool(st.get("claimed", false)): return
	st["claimed"] = true
	_game.active_quests.erase(qid)
	_game._grant_quest_reward(q)
	var companion_story = ""
	if qid.begins_with("cq_"):
		var companion_name = qid.substr(3)
		_game.companion_quests_done[companion_name] = true
		_game.quest_counters["companion_quests"] = int(_game.quest_counters.get("companion_quests", 0)) + 1
		if _game.COMPANION_ARCS.has(companion_name):
			companion_story = str(_game.COMPANION_ARCS[companion_name]["ending"])
	if qid.begins_with("cq_") and not qid in _game.meta["quests_done"]: _game.meta["quests_done"].append(qid)
	_game.meta["pending_quest_rewards"].erase(qid)
	# Обновляем общие квесты «Верный союзник» и «Наставник» после завершения истории.
	_game.check_quests()
	_game.unlock_achievement("quest_done")
	if int(_game.meta.get("board_quests_total", 0)) + _game.meta["quests_done"].size() >= 3: _game.unlock_achievement("quest_3")
	if not qid.begins_with("cq_"):
		var bm = _game._architecture_modules.get("quest_board")
		if bm != null: bm.mark_done(qid)
		_game.quest_counters["board_done"] = int(_game.quest_counters.get("board_done", 0)) + 1
		_game.meta["board_quests_total"] = int(_game.meta.get("board_quests_total", 0)) + 1
		var ach_b = _game._architecture_modules.get("achievements_v2")
		if ach_b != null: ach_b.on_board_done()
	var quest_total: int = int(_game.meta.get("board_quests_total", 0))
	for done_id in _game.meta["quests_done"]:
		if str(done_id).begins_with("cq_"): quest_total += 1
	if quest_total >= 15: _game.unlock_achievement("quest_all")
	_game.save_meta(); _game.save_run_file()
	_game.play_sfx(_game.sfx_chest)
	if _game.player_visual and is_instance_valid(_game.player_visual):
		var reward_message = "Награда получена: " + str(q["name"])
		if companion_story != "": reward_message += "\n" + companion_story
		_game._show_dialogue(reward_message, 6.0 if companion_story != "" else 3.0, Color(0.6, 1.0, 0.6))
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free(); _game.settings_panel = null
	var picker = _game._architecture_modules.get("quest_rewards")
	var steps: Array = picker.steps_from_reward(q.get("reward", {})) if picker != null else []
	var recruit_npc: String = str(q.get("companion", ""))
	if recruit_npc != "" and picker != null and not recruit_npc in _game.companions:
		steps.insert(0, {"kind": "companion", "npc": recruit_npc})
	if steps.is_empty():
		_game.show_quests_panel()
	else:
		var paired: bool = NetSession.in_run
		var origin: String = NetSession.run_id
		NetSession.reward_pending = paired
		picker.run(str(q.get("name", "Поручение")), steps, func() -> void:
			if paired and (not NetSession.in_run or NetSession.run_id != origin): return
			NetSession.reward_pending = false
			_game.save_run_file()
			_game._sync_modal_battle_overlay()
			if not paired: _game.show_quests_panel())
func _mark_enemy_seen(enemy_name_value: String) -> void:
	var clean_name = enemy_name_value.replace("Элитный ", "").replace("Мутировавший ", "")
	if not _game.meta.has("enemies_seen") or not (_game.meta["enemies_seen"] is Array): _game.meta["enemies_seen"] = []
	if clean_name == "" or clean_name in _game.meta["enemies_seen"]: return
	_game.meta["enemies_seen"].append(clean_name)
	_game.save_meta()

func _enemy_catalog() -> Array:
	var catalogue: Array = []
	var names = {}
	for source in _game.ENEMY_DEFS:
		var entry: Dictionary = source.duplicate(true)
		entry["boss"] = false
		var nm = str(entry.get("name", ""))
		if nm != "" and not names.has(nm):
			names[nm] = true
			catalogue.append(entry)
	for source in _game.ADDITIONAL_ENEMIES:
		var entry: Dictionary = source.duplicate(true)
		entry["boss"] = false
		var nm = str(entry.get("name", ""))
		if nm != "" and not names.has(nm):
			names[nm] = true
			catalogue.append(entry)
	var mob_book = preload("res://scripts/data/mob_data.gd")
	for mob_name in mob_book.MOBS.keys():
		var mob_info: Dictionary = mob_book.MOBS[mob_name]
		if bool(mob_info.get("hidden", false)) or names.has(str(mob_name)): continue
		names[str(mob_name)] = true
		var mob_biome = 0
		for pack_biome in mob_book.PACKS.keys():
			for pack in mob_book.PACKS[pack_biome]:
				if str(mob_name) in pack["mobs"]: mob_biome = int(pack_biome)
		catalogue.append({"name":str(mob_name),"hp":int(mob_info["hp"]),"dmg":int(mob_info["dmg"]),"style":str(mob_info["style"]),"map":str(mob_info["map"]),"biome":mob_biome,"boss":false})
	for i in _game.BIOMES.size():
		var boss_name = str(_game.BIOMES[i].get("boss", "Страж замка"))
		if names.has(boss_name): continue
		names[boss_name] = true
		catalogue.append({"name":boss_name,"hp":88 + 19 * i,"dmg":9 + i,"style":"golem","map":str(_game.BIOMES[i].get("boss_map", "golem")),"biome":i,"boss":true})
	catalogue.append({"name":"Медный Звонарь","map":"golem","biome":0,"style":"guard","hp":32,"dmg":5,"boss":false})
	catalogue.append({"name":"Картограф ночи","map":"golem","biome":0,"style":"eye","hp":29,"dmg":5,"boss":false})
	return catalogue

func _enemy_journal_texture(def: Dictionary, discovered: bool) -> Texture2D:
	var map_key = str(def.get("map", "rat"))
	var art: Dictionary = _game.ENEMY_ART.get(map_key, _game.ENEMY_ART["rat"])
	var enemy_name = str(def.get("name", ""))
	if discovered:
		var supplied = _game._additional_enemy_texture(enemy_name)
		if supplied != null: return supplied
		return _game.pixel_texture(art["map"], art["colors"])
	var dark_colors = {}
	for key in art["colors"]: dark_colors[key] = Color("151824")
	return _game.pixel_texture(art["map"], dark_colors)

func _enemy_journal_lore(def: Dictionary) -> String:
	var enemy_name = str(def.get("name", ""))
	var lore_by_name = {
		"Медный Звонарь":"Сторож колокольни запирает себя под бронзовым сводом. Сначала набирает блок, затем бьёт молотом. Готовьте защиту ко второму ходу.",
		"Картограф ночи":"Он заносит живых на карту мёртвых. Накладывает яд, атакует и на третий ход наносит двойной урон. Затем цикл повторяется.",
		"Могильщик":"Сторож погоста, не заметивший собственной смерти. Железная лопата — и оружие, и щит: мелкие удары от неё отскакивают, поэтому могильщика выгодно бить тяжёлыми картами.",
		"Восковой призрак":"Тень, оплывшая свечным воском. Горящая свеча в его руке поджигает того, кто подошёл слишком близко.",
		"Кровавый нетопырь":"Хищная летучая мышь из подземных склепов. Каждый укус возвращает ей силы, поэтому затягивать с ней бой нельзя.",
		"Грибная черепаха":"Огромная панцирная тварь, на спине которой вырос целый грибной сад. Каждые два хода она стряхивает споры: они травят героя и лечат всех её соседей.",
		"Поганка-попрыгун":"Круглый гриб на кривых ножках. Прыгает на героя с двойной силой, но после приземления оглушена — тут её бить выгоднее всего.",
		"Споротканка":"Паук, сплетающий паутину из грибницы. Её нити ослабляют героя и делают его уязвимым для всех следующих ударов.",
		"Ловец-морозник":"Охотник ледяных пещер с арбалетом и капканом. Его болты бьют мимо блока, поэтому защита от них не спасает.",
		"Ледяной дикобраз":"Зверь, покрытый кристаллическими иглами. Каждый удар по нему оборачивается уколом для самого героя.",
		"Ледяная паучиха":"Хозяйка паучьего логова. Откладывает кладки яиц, из которых вылупляются голодные паучата — яйца лучше разбивать сразу.",
		"Паучьи яйца":"Прозрачная кладка во льду. Через два хода из неё вылупится паучонок, если кладку не успеют разбить.",
		"Паучонок":"Только что вылупившийся ледяной паучонок. С каждым ходом он растёт и кусает всё сильнее.",
		"Йети":"Снежный великан, бродящий по пещерам. Пока здоров — просто сильный; ниже половины здоровья впадает в ярость и вешает на героя слабость.",
		"Кузнечный демон":"Мастер горна, закованный в обгоревший фартук. Раз в три хода бьёт молотом по наковальне: двойной удар и ожог.",
		"Шлаковый ползун":"Расплавленная порода с глазами-углями. После каждой атаки остывает, наращивая слой шлака вместо брони.",
		"Плавильщик":"Подручный литейщика с баком жидкого огня. Кислота из его сопла смывает весь блок героя разом.",
		"Звонарь шахты":"Погибший шахтёр с треснувшим колоколом. Его набат бодрит всех вокруг: блок и урон союзников растут, пока звонарь жив.",
		"Крот-копатель":"Слепой зверь, роющий ходы в породе. Зарывается и становится неуязвимым, а затем вылезает под ноги и бьёт вдвое сильнее.",
		"Резчик самоцветов":"Огранщик с кристаллической кожей. Лечит союзников и вставляет в них самоцветы, дающие дополнительный блок.",
		"Блуждающий огонёк":"Болотный дух в лампе-черепе. Первый удар в каждом ходу проходит сквозь него — карты с несколькими ударами против него надёжнее.",
		"Болотный охотник":"Гниющий следопыт с гарпунным арбалетом. Ядовитые дротики бьют особенно больно по тому, кто уже отравлен.",
		"Старый энт":"Древний хранитель трясины. Корни постоянно лечат его, так что бить нужно быстро и сильно.",
		"Громовая птица":"Гигантский орёл, несущий в крыльях грозу. Каждые два хода бьёт двумя молниями подряд — блок съедается первым ударом.",
		"Небесный палач":"Падший ангел с огромным топором. Добивает раненых: если у героя меньше 40% здоровья, его удар становится вдвое сильнее.",
		"Фанатик-смертник":"Исступлённый жрец с бочонками пороха на груди. Погибая, взрывается и ранит героя мимо блока.",
		"Страж храма":"Мраморный хранитель святыни. Прикрывает раненых союзников и гасит часть каждого удара.",
		"Кадильный монах":"Монах с золотой кадильницей. Дым исцеляет сразу всех союзников — его стоит убирать первым.",
		"Каратель света":"Слепой инквизитор с копьём света. Копьё срезает половину блока героя, а затем бьёт на два сильнее.",
		"Зеркальный страж":"Рыцарь с зеркальным щитом. Первые пять ударов по нему отражаются обратно в героя.",
		"Хранитель часов":"Существо с песочными часами вместо тела. Раз в три хода отматывает время, возвращая союзникам потерянное здоровье.",
		"Эхо-убийца":"Двойник из отголосков. Каждый второй удар попадает в его эхо и пролетает мимо.",
		"Падальщик бездны":"Тощий стервятник, питающийся душами. Каждая смерть рядом даёт ему здоровье и силу.",
		"Жрец рока":"Жрец с множеством закрытых глаз. Ставит Метку рока: герой становится уязвимым и слабым.",
		"Страж пустоты":"Обсидиановый часовой с ядром бездны. Пустота внутри поглощает любой удар сильнее восьми.",
		"Смотритель катакомб":"Хозяин мёртвого караула с вязанкой ключей. Фаза 2 (70%): звон ключей призывает нетопырей. Фаза 3 (40%): кандалы — один ваш ход пропадает. Фаза 4 (15%): последний обход — яростный урон и броня.",
		"Древний спор":"Колония грибов, говорящая одним голосом. Фаза 2 (70%): туча спор травит героя. Фаза 3 (40%): грибной выводок из попрыгунов. Фаза 4 (15%): мицелий затягивает раны.",
		"Ледяной титан":"Хранитель замёрзшего времени. Фаза 2 (70%): ледяная броня. Фаза 3 (40%): вечная мерзлота замораживает героя. Фаза 4 (15%): раскол льда — сильнейшие удары и потеря блока.",
		"Кузненный идол":"Живой горн старой кузни. Фаза 2 (70%): герой горит. Фаза 3 (40%): литьё шлаковых ползунов. Фаза 4 (15%): расплав срывает блок и усиливает удары.",
		"Кристальный страж-исполин":"Огромный кристальный механизм. Фаза 2 (70%): грани дают броню. Фаза 3 (40%): резонанс зовёт огранщика. Фаза 4 (15%): осколки режут сильнее.",
		"Ведьма-королева":"Повелительница затопленных армий. Фаза 2 (70%): зовёт болотные огни. Фаза 3 (40%): проклятие слабости и яда. Фаза 4 (15%): из трясины встаёт старый энт.",
		"Серафим-хранитель":"Последний ангел небесной крепости. Фаза 2 (70%): священный щит. Фаза 3 (40%): призывает карателя света. Фаза 4 (15%): небесный суд бьёт мимо блока.",
		"Око Творца":"Глаз, следящий за всеми этажами. Фаза 2 (70%): раскрытый взор усиливает удары. Фаза 3 (40%): прозрение делает героя уязвимым. Фаза 4 (15%): око бури — ожог.",
		"Владыка времени":"Существо временного разлома. Фаза 2 (70%): Тик и Так. Фаза 3 (40%): откат здоровья. Фаза 4 (15%): остановка времени отнимает энергию.",
		"Хозяин Бездны":"Воля Трона, принявшая форму последнего врага. Четыре фазы: падальщики (70%), бездонный голод (45%), метка рока (25%), последний рывок (10%).",
		"Босс":"Неопознанный страж глубин. Наблюдай за его намерением и готовь защиту к следующему действию — запись будет уточнена после идентификации."
	}
	if lore_by_name.has(enemy_name): return str(lore_by_name[enemy_name])
	var mob_trait: String = _game._architecture_modules["mobs"].desc_of(enemy_name)
	if mob_trait != "": return mob_trait
	var style = str(def.get("style", ""))
	match style:
		"fast": return "Быстрый противник, стремящийся прорвать защиту короткой атакой."
		"guard": return "Оборонительный страж, который набирает блок и удерживает позицию."
		"eye": return "Порождение Бездны, заранее предупреждающее о подготовке сильного удара."
		"golem": return "Тяжёлый противник с большим запасом прочности и медленными атаками."
		"shroom": return "Грибное существо, которому выгодно затягивать бой."
		"shaman", "witch": return "Заклинатель, использующий магию биома и ослабляющие эффекты."
		_: return "Неизученное существо Замка. Запись пополнится после первой встречи."

func _bestiary_normal_stats(def: Dictionary, biome_idx: int) -> Vector2i:
	var idx = clampi(biome_idx, 0, _game.BIOMES.size() - 1)
	var base_hp = float(def.get("hp", 0))
	var base_dmg = float(def.get("dmg", 0))
	if bool(def.get("boss", false)):
		return Vector2i(maxi(20, int(180 + 35 * idx + 6 * _game.FLOORS_PER_BIOME)), maxi(2, int(17 + 2.35 * idx)))
	var local_step = float(maxi(0, _game.floor_in_biome() - 1))
	var hp_value = maxi(22, int((base_hp * (1.0 + float(idx) * 0.065) * 2.65 + local_step * 7.4)))
	var dmg_value = maxi(3, int((base_dmg * (1.80 + float(idx) * 0.07) + local_step * 1.45) + 0.5))
	return Vector2i(hp_value, dmg_value)

func show_bestiary_panel() -> void:
	# V91: бестиарий в новом фирменном стиле (рамки Зала предков, медальон-портрет, плитки
	# характеристик с иконками, поиск). Концепция прежняя: список слева, запись справа.
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var o = _game._architecture_modules["ornate"]
	var GOLD := Color("e8c170")
	var INK := Color("f3e6c8")
	var MUTED := Color("8e86a3")
	var VIOLET := Color("b98cff")
	var dim = ColorRect.new()
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game._current_biome_scene_texture(), 0.72)
	var pw: float = 1400.0
	var ph: float = 880.0
	var px: float = (_game.VW - pw) * 0.5
	var py: float = (_game.VH - ph) * 0.5
	var frame: Panel = o.make_panel(Rect2(px, py, pw, ph), GOLD, Color(0.025, 0.018, 0.05, 0.96))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(frame)
	dim.add_child(o.make_title("БЕСТИАРИЙ ЗАМКА ТЫСЯЧЕЛЕТИЯ", 38, GOLD, Rect2(px, py + 20.0, pw, 50.0)))
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(dim,"bestiary",Vector2(px+40,py+24))
	var catalogue: Array = _game._enemy_catalog()
	var seen_array: Array = _game.meta.get("enemies_seen", [])
	var discovered_count = 0
	for def in catalogue:
		if str(def.get("name", "")) in seen_array: discovered_count += 1
	dim.add_child(o.make_text("Изучено существ: %d из %d" % [discovered_count, catalogue.size()], 18, Color("cbbfe0"), Rect2(px, py + 72.0, pw, 28.0), HORIZONTAL_ALIGNMENT_CENTER))
	# Полоса прогресса изучения.
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.12, 0.09, 0.18, 0.9)
	bar_bg.position = Vector2(px + pw * 0.5 - 200.0, py + 104.0)
	bar_bg.size = Vector2(400.0, 6.0)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(bar_bg)
	var bar := ColorRect.new()
	bar.color = GOLD
	bar.position = bar_bg.position
	bar.size = Vector2(400.0 * float(discovered_count) / maxf(1.0, float(catalogue.size())), 6.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(bar)

	# ---- левая колонка: поиск + список
	var lx: float = px + 32.0
	var ly: float = py + 128.0
	var lw: float = 470.0
	var lh: float = ph - 128.0 - 104.0
	var lp: Panel = o.make_panel(Rect2(lx, ly, lw, lh), VIOLET.darkened(0.3), Color(0.035, 0.025, 0.07, 0.92))
	lp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(lp)
	var search := LineEdit.new()
	search.placeholder_text = "Поиск существа или биома…"
	search.position = Vector2(lx + 14.0, ly + 14.0)
	search.size = Vector2(lw - 28.0, 42.0)
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 18)
	search.add_theme_color_override("font_color", INK)
	search.add_theme_color_override("font_placeholder_color", MUTED)
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(0.02, 0.014, 0.045, 1.0)
	ss.border_color = GOLD.darkened(0.35)
	ss.set_border_width_all(2)
	ss.set_corner_radius_all(21)
	ss.content_margin_left = 16
	ss.content_margin_right = 12
	search.add_theme_stylebox_override("normal", ss)
	var sfc := ss.duplicate() as StyleBoxFlat
	sfc.border_color = GOLD
	search.add_theme_stylebox_override("focus", sfc)
	dim.add_child(search)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(lx + 10.0, ly + 66.0)
	scroll.size = Vector2(lw - 20.0, lh - 76.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dim.add_child(scroll)
	var list_box = VBoxContainer.new()
	list_box.custom_minimum_size = Vector2(lw - 36.0, 0)
	list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(list_box)

	# ---- правая колонка: запись
	var dx: float = lx + lw + 24.0
	var dy: float = ly
	var dw: float = pw - (dx - px) - 32.0
	var dh: float = lh
	var dp: Panel = o.make_panel(Rect2(dx, dy, dw, dh), GOLD.darkened(0.25), Color(0.035, 0.025, 0.07, 0.92))
	dp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(dp)
	var detail := Control.new()
	detail.position = Vector2(dx, dy)
	detail.size = Vector2(dw, dh)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(detail)

	var stat_tile := func(parent: Control, rect: Rect2, icon_key: String, caption: String, value: String, tint: Color) -> void:
		var t: Panel = o.make_panel(rect, tint.darkened(0.2), Color(0.02, 0.014, 0.04, 0.95))
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(t)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.texture = load("res://assets/ui/hall_nodes/%s.png" % icon_key) as Texture2D
		ic.position = rect.position + Vector2(14.0, (rect.size.y - 44.0) * 0.5)
		ic.size = Vector2(44.0, 44.0)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(ic)
		parent.add_child(o.make_text(caption, 14, MUTED, Rect2(rect.position + Vector2(68.0, 8.0), Vector2(rect.size.x - 80.0, 22.0))))
		parent.add_child(o.make_title(value, 26, tint, Rect2(rect.position + Vector2(68.0, 28.0), Vector2(rect.size.x - 80.0, 34.0)), HORIZONTAL_ALIGNMENT_LEFT))

	var update_detail = func(def: Dictionary) -> void:
		for c in detail.get_children():
			c.queue_free()
		var nm = str(def.get("name", "Неизвестное существо"))
		var discovered: bool = nm in _game.meta.get("enemies_seen", [])
		var boss = bool(def.get("boss", false))
		var biome_idx = clampi(int(def.get("biome", 0)), 0, _game.BIOMES.size() - 1)
		var accent: Color = Color("ff7a5a") if boss else GOLD
		# Медальон-портрет.
		var ring := Panel.new()
		ring.position = Vector2(dw * 0.5 - 110.0, 22.0)
		ring.size = Vector2(220.0, 220.0)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rs := StyleBoxFlat.new()
		rs.bg_color = Color(0.015, 0.01, 0.035, 1.0)
		rs.border_color = accent if discovered else MUTED
		rs.set_border_width_all(3)
		rs.set_corner_radius_all(110)
		rs.shadow_color = Color(accent.r, accent.g, accent.b, 0.35 if discovered else 0.0)
		rs.shadow_size = 18
		ring.add_theme_stylebox_override("panel", rs)
		detail.add_child(ring)
		var portrait = TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.position = ring.position + Vector2(26.0, 26.0)
		portrait.size = Vector2(168.0, 168.0)
		portrait.texture = _game._enemy_journal_texture(def, discovered)
		portrait.modulate = Color.WHITE if discovered else Color(0.30, 0.28, 0.38, 0.9)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.add_child(portrait)
		detail.add_child(o.make_title(nm if discovered else "НЕИЗВЕСТНОЕ СУЩЕСТВО", 32, INK if discovered else MUTED, Rect2(24.0, 252.0, dw - 48.0, 44.0)))
		var loc: String = ((("Босс · " if boss else "Обитатель · ") + str(_game.BIOMES[biome_idx].get("name", "Замок"))) if discovered else "Запись появится после первой встречи")
		detail.add_child(o.make_text(loc, 17, accent if discovered else MUTED, Rect2(24.0, 296.0, dw - 48.0, 26.0), HORIZONTAL_ALIGNMENT_CENTER))
		var normal_stats = _game._bestiary_normal_stats(def, biome_idx)
		var tw: float = (dw - 48.0 - 16.0 * 2.0) / 3.0
		stat_tile.call(detail, Rect2(24.0, 336.0, tw, 70.0), "g_hp1", "Здоровье", str(normal_stats.x) if discovered else "???", Color("ff6b6b"))
		stat_tile.call(detail, Rect2(24.0 + tw + 16.0, 336.0, tw, 70.0), "g_atk", "Урон", str(normal_stats.y) if discovered else "???", Color("ffb35a"))
		stat_tile.call(detail, Rect2(24.0 + (tw + 16.0) * 2.0, 336.0, tw, 70.0), "e_win2" if boss else "a_curse", "Ранг", ("Босс" if boss else "Обычный") if discovered else "???", VIOLET)
		detail.add_child(o.make_title("ЗАПИСЬ ИССЛЕДОВАТЕЛЯ", 20, GOLD, Rect2(24.0, 420.0, dw - 48.0, 28.0)))
		var sep := ColorRect.new()
		sep.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.4)
		sep.position = Vector2(dw * 0.25, 452.0)
		sep.size = Vector2(dw * 0.5, 1.0)
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.add_child(sep)
		var mutation_notes = "\n\nМУТАЦИИ ЭТОГО СУЩЕСТВА\n"
		var mutation_book: Dictionary = _game.meta.get("enemy_mutations_seen", {})
		var recorded_mutations: Array = mutation_book.get(nm, [])
		if recorded_mutations.is_empty():
			mutation_notes += "Пока не встречались. Возможные виды мутаций:\n"
			for mutation_key in _game.MUTATION_DEFS.keys(): mutation_notes += "• %s — %s\n" % [str(_game.MUTATION_DEFS[mutation_key].get("title", "")), str(_game.MUTATION_DEFS[mutation_key].get("desc", ""))]
		else:
			for mutation_key in recorded_mutations:
				var mutation_data: Dictionary = _game.MUTATION_DEFS.get(str(mutation_key), {})
				if not mutation_data.is_empty(): mutation_notes += "• %s — %s\n" % [str(mutation_data.get("title", "")), str(mutation_data.get("desc", ""))]
		var lore_scroll = ScrollContainer.new()
		lore_scroll.position = Vector2(34.0, 462.0)
		lore_scroll.size = Vector2(dw - 68.0, dh - 462.0 - 56.0)
		lore_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lore_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		lore_scroll.clip_contents = true
		detail.add_child(lore_scroll)
		var lore_lbl = Label.new()
		lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lore_lbl.custom_minimum_size = Vector2(dw - 90.0, 0)
		lore_lbl.size = Vector2(dw - 90.0, 0)
		lore_lbl.add_theme_font_size_override("font_size", 16)
		lore_lbl.add_theme_color_override("font_color", Color("ddd5ea"))
		lore_lbl.text = (_game._enemy_journal_lore(def) + mutation_notes) if discovered else "В старых книгах это существо упоминается лишь силуэтом. Найдите его в бою, чтобы открыть портрет, характеристики и заметку исследователя."
		lore_scroll.add_child(lore_lbl)
		detail.add_child(o.make_text("Запись открыта" if discovered else "Неизученная запись · встретить в соответствующем биоме", 14, Color("9fe0bb") if discovered else MUTED, Rect2(24.0, dh - 44.0, dw - 48.0, 26.0), HORIZONTAL_ALIGNMENT_CENTER))

	var rows: Array = []
	for def_value in catalogue:
		var def: Dictionary = def_value
		var nm = str(def.get("name", ""))
		var discovered: bool = nm in _game.meta.get("enemies_seen", [])
		var boss: bool = bool(def.get("boss", false))
		var bi = clampi(int(def.get("biome", 0)), 0, _game.BIOMES.size() - 1)
		var zone: String = str(_game.BIOMES[bi].get("name", "Замок"))
		var row = Button.new()
		row.text = ""
		row.custom_minimum_size = Vector2(lw - 36.0, 66)
		var rsn := StyleBoxFlat.new()
		rsn.bg_color = Color(0.06, 0.045, 0.10, 0.95) if discovered else Color(0.04, 0.03, 0.06, 0.9)
		rsn.border_color = (Color("ff7a5a") if boss else GOLD.darkened(0.35)) if discovered else Color(0.25, 0.22, 0.32)
		rsn.set_border_width_all(1)
		rsn.set_corner_radius_all(12)
		var rsh := rsn.duplicate() as StyleBoxFlat
		rsh.border_color = GOLD
		rsh.bg_color = Color(0.10, 0.07, 0.16, 0.98)
		row.add_theme_stylebox_override("normal", rsn)
		row.add_theme_stylebox_override("hover", rsh)
		row.add_theme_stylebox_override("pressed", rsh)
		row.add_theme_stylebox_override("focus", rsh)
		var medal := Panel.new()
		medal.position = Vector2(8, 5)
		medal.size = Vector2(56, 56)
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ms := StyleBoxFlat.new()
		ms.bg_color = Color(0.015, 0.01, 0.03, 1.0)
		ms.border_color = rsn.border_color
		ms.set_border_width_all(2)
		ms.set_corner_radius_all(28)
		medal.add_theme_stylebox_override("panel", ms)
		row.add_child(medal)
		var thumb = TextureRect.new()
		thumb.position = Vector2(14, 11)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.size = Vector2(44, 44)
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var fetch_portrait := func() -> void:
			if not is_instance_valid(thumb) or not thumb.is_visible_in_tree() or thumb.texture != null: return
			if scroll.get_global_rect().grow(92).intersects(thumb.get_global_rect()):
				thumb.texture = _game._enemy_journal_texture(def,discovered)
		scroll.get_v_scroll_bar().value_changed.connect(func(_v): fetch_portrait.call())
		thumb.visibility_changed.connect(fetch_portrait)
		row.item_rect_changed.connect(fetch_portrait)
		_game.get_tree().process_frame.connect(fetch_portrait, CONNECT_ONE_SHOT)
		thumb.modulate = Color.WHITE if discovered else Color(0.30, 0.28, 0.38, 0.9)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(thumb)
		row.add_child(o.make_text(nm if discovered else "Неизвестное существо", 17, INK if discovered else MUTED, Rect2(76, 8, lw - 130.0, 26)))
		row.add_child(o.make_text(zone + ("  ·  БОСС" if boss else ""), 13, (Color("ff9a7a") if boss else Color("b8a8d6")) if discovered else Color("6f6880"), Rect2(76, 36, lw - 130.0, 22)))
		var selected_def: Dictionary = def.duplicate(true)
		row.pressed.connect(func() -> void: update_detail.call(selected_def))
		list_box.add_child(row)
		rows.append({"row": row, "key": (nm + " " + zone).to_lower() if discovered else zone.to_lower()})
	search.text_changed.connect(func(t: String) -> void:
		var qq: String = t.strip_edges().to_lower()
		for r in rows:
			(r["row"] as Control).visible = qq == "" or str(r["key"]).find(qq) >= 0)

	var close: Button = o.make_button("ЗАКРЫТЬ", Rect2(px + pw * 0.5 - 150.0, py + ph - 82.0, 300.0, 56.0), GOLD, 22)
	close.pressed.connect(func() -> void:
		dim.queue_free()
		_game.settings_panel = null)
	dim.add_child(close)
	if not catalogue.is_empty(): update_detail.call(catalogue[0])

func _achievement_emblem_texture(achievement_id: String) -> Texture2D:
	var groups = {
		1: ["first_blood", "boss_slayer", "boss_x3", "boss_2", "boss_4", "boss_8", "one_turn"],
		2: ["rich", "equip_10", "equip_30", "equip_54"],
		3: ["survivor", "floor_15", "floor_20", "floor_50", "floor_100"],
		4: ["ending_good", "ending_true", "ending_neutral", "ending_bad", "ending_dark"],
		5: ["no_damage", "clean"],
		6: ["collector", "talent_1", "talent_all"],
		7: ["cursed", "legendary_1", "legendary_5"],
		8: ["cards_50", "cards_100", "cards_200"],
		9: ["relic_5", "relic_10", "relic_20"],
		10: ["story_start", "friend"],
		11: ["upgrader"],
		12: ["quest_done", "quest_3", "quest_all"],
		13: ["companion_1", "companion_3", "companion_5"],
		14: ["cards_50"],
		15: ["boss_x3", "boss_4", "boss_8"],
		16: ["ending_true", "floor_100"]
	}
	# V60: у каждого достижения своя круглая иконка 128x128 (assets/ui/v60/achievement_icons).
	# У companion_1 отдельной иконки нет - берём иконку группы спутников.
	# V82: новые медальоны достижений.
	var v82_path := "res://assets/ui/v82/achievement_icons/achievement_%s.png" % achievement_id
	if ResourceLoader.exists(v82_path):
		var v82_texture := load(v82_path) as Texture2D
		if v82_texture != null:
			return v82_texture
	var icon_id := achievement_id
	if icon_id == "companion_1":
		icon_id = "companion_3"
	var v60_path := "res://assets/ui/v60/achievement_icons/achievement_%s.png" % icon_id
	if ResourceLoader.exists(v60_path):
		var v60_texture := load(v60_path) as Texture2D
		if v60_texture != null:
			return v60_texture
	# запасной вариант: прежние общие иконки по группам
	var icon_index = 1
	for candidate in groups:
		if achievement_id in groups[candidate]:
			icon_index = int(candidate)
			break
	var path = "res://assets/ui/achievements/achievement_%02d.png" % icon_index
	return load(path) as Texture2D

func show_achievements() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		return
	var dim = ColorRect.new()
	dim.name = "AchievementsOverlay"
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game.BATTLE_ARENA_ART, 0.68)
	var panel = Panel.new()
	panel.name = "AchievementsJournalPanel"
	panel.position = Vector2(_game.VW * 0.5 - 500.0, _game.VH * 0.5 - 430.0)
	panel.size = Vector2(1000.0, 860.0)
	_game._style_fantasy_panel(panel, Color(0.045, 0.038, 0.070, 0.97), Color("9878c4"), 16)
	dim.add_child(panel)
	_game._animate_modal_entrance(panel)
	var available_race_points = 0
	for race_key in _game.run_race_progress:
		available_race_points += int(_game.run_race_progress[race_key].get("points", 0))
	var unlocked_count = 0
	for achievement_id in _game.ACHIEVEMENTS:
		if _game.has_achievement(str(achievement_id)):
			unlocked_count += 1
	var header = Label.new()
	header.text = "ЛЕТОПИСЬ ДОСТИЖЕНИЙ"
	header.position = Vector2(28, 18)
	header.size = Vector2(panel.size.x - 56.0, 38)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 25)
	header.add_theme_color_override("font_color", Color("f0d39d"))
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(header,"achievements",Vector2(0,0))
	panel.add_child(header)
	var stats = Panel.new()
	stats.position = Vector2(30, 66)
	stats.size = Vector2(panel.size.x - 60.0, 68)
	var stats_style = StyleBoxFlat.new()
	stats_style.bg_color = Color(0.10, 0.075, 0.14, 0.90)
	stats_style.border_color = Color("6e568f", 0.88)
	stats_style.set_border_width_all(1)
	stats_style.set_corner_radius_all(8)
	stats.add_theme_stylebox_override("panel", stats_style)
	panel.add_child(stats)
	var stats_label = Label.new()
	stats_label.text = "ОТКРЫТО %d / %d     ·     БОССОВ %d     ·     ЛУЧШИЙ ЭТАЖ %d     ·     ОЧКИ НАСЛЕДИЯ %d" % [unlocked_count, _game.ACHIEVEMENTS.size(), int(_game.meta["boss_kills"]), int(_game.meta["best_floor"]), available_race_points]
	stats_label.position = Vector2(14, 10)
	stats_label.size = Vector2(stats.size.x - 28.0, 46)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats_label.add_theme_font_size_override("font_size", 15)
	stats_label.add_theme_color_override("font_color", Color("e8d8f3"))
	stats.add_child(stats_label)
	var progress_bg = ColorRect.new()
	progress_bg.position = Vector2(20, 48)
	progress_bg.size = Vector2(stats.size.x - 40.0, 6)
	progress_bg.color = Color("342641")
	stats.add_child(progress_bg)
	var progress_fill = ColorRect.new()
	progress_fill.position = progress_bg.position
	progress_fill.size = Vector2(progress_bg.size.x * (float(unlocked_count) / maxf(1.0, float(_game.ACHIEVEMENTS.size()))), 6)
	progress_fill.color = Color("b28be5")
	stats.add_child(progress_fill)
	var sc = ScrollContainer.new()
	sc.name = "AchievementsScroll"
	sc.position = Vector2(30, 150)
	sc.size = Vector2(panel.size.x - 60.0, 586)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.clip_contents = true
	panel.add_child(sc)
	var grid = GridContainer.new()
	grid.name = "AchievementsGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.custom_minimum_size = Vector2(sc.size.x - 18.0, 0)
	sc.add_child(grid)
	for id in _game.ACHIEVEMENTS:
		var def: Dictionary = _game.ACHIEVEMENTS[id]
		var unlocked = _game.has_achievement(str(id))
		var row = Panel.new()
		row.name = "AchievementCard"
		row.custom_minimum_size = Vector2((sc.size.x - 50.0) * 0.5, 132.0)
		var row_style = StyleBoxFlat.new()
		row_style.bg_color = Color(0.095, 0.080, 0.135, 0.97) if unlocked else Color(0.050, 0.048, 0.072, 0.94)
		row_style.border_color = Color("c9a064") if unlocked else Color("4a4259")
		row_style.set_border_width_all(2 if unlocked else 1)
		row_style.set_corner_radius_all(10)
		row.add_theme_stylebox_override("panel", row_style)
		grid.add_child(row)
		# круглая подложка под иконку: золотистое свечение у полученных, тёмная у закрытых
		var emblem = Panel.new()
		emblem.name = "AchievementEmblemFrame"
		emblem.position = Vector2(14, 18)
		emblem.size = Vector2(96, 96)
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var emblem_style = StyleBoxFlat.new()
		emblem_style.bg_color = Color(0.30, 0.21, 0.10, 0.55) if unlocked else Color(0.10, 0.09, 0.14, 0.85)
		emblem_style.set_corner_radius_all(48)
		emblem_style.shadow_color = Color(0.93, 0.72, 0.36, 0.38) if unlocked else Color(0, 0, 0, 0)
		emblem_style.shadow_size = 7 if unlocked else 0
		emblem.add_theme_stylebox_override("panel", emblem_style)
		row.add_child(emblem)
		# сама иконка вписана целиком: 88x88 внутри круга 96x96, без обрезки по краям
		var emblem_art = TextureRect.new()
		emblem_art.name = "AchievementEmblem"
		# сначала режим растягивания, потом текстура и размер: иначе Godot оставит размер 128x128
		emblem_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem_art.texture = _game._achievement_emblem_texture(str(id))
		emblem_art.custom_minimum_size = Vector2(88, 88)
		emblem_art.position = Vector2(4, 4)
		emblem_art.size = Vector2(88, 88)
		emblem_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		emblem_art.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.36, 0.36, 0.44, 0.88)
		emblem_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emblem.add_child(emblem_art)
		var text_x := 126.0
		var text_w: float = row.custom_minimum_size.x - text_x - 14.0
		var name_label = Label.new()
		name_label.text = str(def.get("name", "Достижение"))
		name_label.position = Vector2(text_x, 10)
		name_label.size = Vector2(text_w, 28)
		name_label.add_theme_font_size_override("font_size", 18)
		name_label.add_theme_color_override("font_color", Color("f1d49a") if unlocked else Color("cfc5da"))
		name_label.clip_text = true
		row.add_child(name_label)
		var desc_label = Label.new()
		desc_label.text = str(def.get("desc", ""))
		desc_label.position = Vector2(text_x, 40)
		desc_label.size = Vector2(text_w, 44)
		desc_label.add_theme_font_size_override("font_size", 14)
		desc_label.add_theme_color_override("font_color", Color("d6d3e0") if unlocked else Color("9a94a8"))
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.clip_text = true
		row.add_child(desc_label)
		var state = Label.new()
		state.text = "✓ ПОЛУЧЕНО" if unlocked else "ЕЩЁ НЕ ПОЛУЧЕНО"
		state.position = Vector2(text_x, 88)
		state.size = Vector2(text_w, 22)
		state.add_theme_font_size_override("font_size", 14)
		state.add_theme_color_override("font_color", Color("e5c27a") if unlocked else Color("8a8497"))
		row.add_child(state)
	var close = Button.new()
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(panel.size.x * 0.5 - 105.0, panel.size.y - 64.0)
	close.size = Vector2(210.0, 44.0)
	close.add_theme_font_size_override("font_size", 14)
	_game._style_clean_gothic_button(close, Color("d8a83a"))
	close.pressed.connect(func() -> void:
		if is_instance_valid(dim):
			dim.queue_free()
		if _game.settings_panel == dim:
			_game.settings_panel = null)
	panel.add_child(close)
