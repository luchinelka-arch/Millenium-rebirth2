extends "res://scripts/core/game_module_base.gd"

## Extracted quests responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func show_quests_panel() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var dim = ColorRect.new()
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game.CAMPFIRE_REFUGE_ART, 0.66)
	var panel = Panel.new()
	panel.position = Vector2(_game.VW / 2.0 - 560.0, _game.VH / 2.0 - 390.0)
	panel.size = Vector2(1120, 780)
	_game._style_fantasy_panel(panel, Color("101624"), Color("b48a45"), 16)
	dim.add_child(panel)
	var title = Label.new()
	title.text = "ЖУРНАЛ КВЕСТОВ"
	title.position = Vector2(64, 18)
	title.size = Vector2(992, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("f2cb78"))
	panel.add_child(title)
	var hint = Label.new()
	hint.text = "Выполненный квест навсегда отмечается в летописи и больше не предлагается повторно."
	hint.position = Vector2(48, 56)
	hint.size = Vector2(1024, 26)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("b7c1d8"))
	panel.add_child(hint)

	var scroll_panel = Panel.new()
	scroll_panel.name = "QuestJournalContentSurface"
	scroll_panel.position = Vector2(22, 94)
	scroll_panel.size = Vector2(1076, 624)
	var content_surface = StyleBoxFlat.new()
	content_surface.bg_color = Color("101624", 0.34)
	content_surface.border_color = Color(0.0, 0.0, 0.0, 0.0)
	content_surface.set_border_width_all(0)
	content_surface.set_corner_radius_all(4)
	scroll_panel.add_theme_stylebox_override("panel", content_surface)
	panel.add_child(scroll_panel)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(32, 20)
	scroll.size = Vector2(1012, 584)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	scroll_panel.add_child(scroll)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(1000, 0)
	scroll.add_child(vb)

	var active_list: Array = []
	for qid_value in _game.active_quests:
		var qid = str(qid_value)
		var found_standard = false
		for q in _game.QUESTS:
			if str(q["id"]) == qid:
				active_list.append(q)
				found_standard = true
				break
		if not found_standard and qid.begins_with("cq_"):
			var npc_name = qid.substr(3)
			if _game.NPC_QUESTS.has(npc_name):
				var companion_q: Dictionary = _game.NPC_QUESTS[npc_name]
				active_list.append({"id":qid, "name":companion_q["name"], "desc":companion_q["desc"], "type":"max_floor", "goal":int(companion_q["target_floor"]), "reward":{"gold":15}})

	var active_lbl = Label.new()
	active_lbl.text = "АКТИВНЫЕ И ВЫПОЛНЕННЫЕ КВЕСТЫ  ·  %d" % active_list.size()
	active_lbl.add_theme_color_override("font_color", Color("8fe0a2"))
	active_lbl.add_theme_font_size_override("font_size", 16)
	# Верхний внутренний угол рамы занят крупным ромбом-орнаментом.
	# Отдельный отступ у заголовка не сдвигает карточки квестов и оставляет им ширину.
	var active_header_row = HBoxContainer.new()
	var active_header_indent = Control.new()
	active_header_indent.custom_minimum_size = Vector2(76, 1)
	active_header_row.add_child(active_header_indent)
	active_header_row.add_child(active_lbl)
	vb.add_child(active_header_row)
	if active_list.is_empty():
		var no_active = Label.new()
		no_active.text = "Пока нет активных заданий. Новые поручения встречаются у торговца и в событиях."
		no_active.custom_minimum_size = Vector2(920, 42)
		no_active.add_theme_color_override("font_color", Color("aab4ca"))
		vb.add_child(no_active)
	else:
		for q in active_list: vb.add_child(_game._make_quest_row(q, true))

	var available_lbl = Label.new()
	available_lbl.text = "ДОСТУПНЫЕ КВЕСТЫ  ·  %d" % _game.available_quests.size()
	available_lbl.add_theme_color_override("font_color", Color("e2c47a"))
	available_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(available_lbl)
	if _game.available_quests.is_empty():
		var no_available = Label.new()
		no_available.text = "Новых поручений сейчас нет. Завершённые задания повторно не выдаются."
		no_available.custom_minimum_size = Vector2(920, 42)
		no_available.add_theme_color_override("font_color", Color("aab4ca"))
		vb.add_child(no_available)
	else:
		for qid in _game.available_quests:
			for q in _game.QUESTS:
				if str(q["id"]) == str(qid):
					vb.add_child(_game._make_quest_row(q, false))
					break

	var close = Button.new()
	close.text = "Закрыть"
	close.position = Vector2(488, 736)
	close.size = Vector2(144, 34)
	_game.style_button(close, Color("9b83c5"), true, false, false)
	close.pressed.connect(func() -> void:
		dim.queue_free()
		_game.settings_panel = null)
	panel.add_child(close)
func _make_quest_row(q: Dictionary, active: bool) -> Button:
	var qid = str(q["id"])
	var st: Dictionary = _game.active_quests.get(qid, {})
	var prog = int(st.get("progress", _game.quest_counters.get(q["type"], 0)))
	var goal = int(q["goal"])
	var done = prog >= goal or bool(st.get("done", false))
	var row = Button.new()
	row.text = ""
	# Карточка квеста почти на всю ширину колонки: текст не прижимается к краю.
	row.custom_minimum_size = Vector2(1000, 108)
	row.clip_contents = true
	row.add_theme_font_size_override("font_size", 14)
	var claimed = bool(st.get("claimed", false))
	var row_text = ""
	if done and active and not claimed:
		row_text = "✓ %s\n%s · %d/%d\nНаграда: %s · Нажми, чтобы получить" % [q["name"], q["desc"], prog, goal, _game._quest_reward_str(q["reward"])]
		_game.style_button(row, Color("8271a8"), true, false, false)
		row.pressed.connect(_game._claim_quest_reward.bind(q))
	elif done and claimed:
		row_text = "✓ %s\n%s · награда получена" % [q["name"], q["desc"]]
		_game.style_button(row, Color("5d526f"), true, false, false)
		row.disabled = true
	else:
		row_text = "%s %s\n%s · %d/%d\nНаграда: %s" % ["…" if active else "•", q["name"], q["desc"], prog, goal, _game._quest_reward_str(q["reward"])]
		_game.style_button(row, Color("8271a8"), true, false, false)
		row.disabled = true
	var row_surface = StyleBoxFlat.new()
	row_surface.bg_color = Color("20263a", 0.72)
	row_surface.border_color = Color("78809a", 0.24)
	row_surface.set_border_width_all(1)
	row_surface.set_corner_radius_all(6)
	var row_hover_surface = row_surface.duplicate() as StyleBoxFlat
	row_hover_surface.bg_color = Color("34314b", 0.82)
	row_hover_surface.border_color = Color("aa91c9", 0.52)
	for state_name in ["normal", "disabled"]:
		row.add_theme_stylebox_override(state_name, row_surface)
	for state_name in ["hover", "pressed", "focus"]:
		row.add_theme_stylebox_override(state_name, row_hover_surface)
	var body = Label.new()
	body.text = row_text
	body.position = Vector2(24, 8)
	body.size = Vector2(952, 92)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.clip_text = true
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color("f0ecd8"))
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(body)
	return row
func _track_quest(qid: String) -> void:
	# Уже завершённые навсегда квесты нельзя взять повторно ни у торговца, ни в событии.
	if qid in _game.meta["quests_done"] or _game.active_quests.has(qid):
		_game.available_quests.erase(qid)
		return
	if not qid in _game.available_quests: return
	_game.active_quests[qid] = {"progress":0,"done":false}
	_game.available_quests.erase(qid)
	_game.save_run_file()
func _quest_reward_str(r: Dictionary) -> String:
	var parts: Array = []
	if r.has("gold"): parts.append("+%d золота" % int(r["gold"]))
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
	for q in _game.QUESTS:
		var qid = str(q["id"])
		var st: Dictionary = _game.active_quests.get(qid, {})
		var type = str(q["type"])
		var goal = int(q["goal"])
		var prog = int(_game.quest_counters.get(type, 0))
		if st.is_empty(): continue

		st["progress"] = prog
		_game.active_quests[qid] = st
		if prog >= goal and not bool(st.get("done", false)):
			st["done"] = true
			_game.active_quests[qid] = st
			# Фиксируем завершение сразу, а не только после нажатия «Забрать награду».
			if not qid in _game.meta["quests_done"]: _game.meta["quests_done"].append(qid)
			if not qid in _game.meta["pending_quest_rewards"]: _game.meta["pending_quest_rewards"].append(qid)
			_game.available_quests.erase(qid)
			_game.save_meta()
			_game.save_run_file()
			if _game.player_visual and is_instance_valid(_game.player_visual):
				_game._show_dialogue("Квест выполнен: «%s» — забери награду в панели квестов!" % str(q["name"]), 4.5, Color(1, 0.9, 0.4))
func _grant_quest_reward(q: Dictionary) -> String:
	var r: Dictionary = q["reward"]
	var relic_reward_name = ""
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
	if r.has("card_random"):
		var pool: Array = []
		for k in _game.CARDS:
			if str(_game.CARDS[k].get("rarity", "common")) == str(r["card_random"]) and not _game.CARDS[k].get("curse", false) and _game._card_allowed_for_selected_heritage(str(k)):
				pool.append(k)
		if not pool.is_empty(): _game.deck.append(pool[randi() % pool.size()])
	if r.has("relic_random"):
		var pool2: Array = []
		for rr in _game.RELICS:
			if not rr in _game.relics: pool2.append(rr)
		if not pool2.is_empty():
			relic_reward_name = str(pool2[randi() % pool2.size()])
	if r.has("potion_random"):
		if _game.potions.size() < _game.MAX_POTIONS:
			var pk: Array = _game.POTION_DEFS.keys()
			_game.potions.append(str(pk[randi() % pk.size()]))
	if r.has("talent_points"):
		_game._grant_race_talent_points(int(r["talent_points"]), "награда за квест")
	return relic_reward_name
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
			_game._show_dialogue("История спутника завершена: «%s». Забери награду в панели квестов." % str(qdef["name"]), 5.0, Color(0.7, 1.0, 0.85))
			_game.save_run_file()

func _claim_quest_reward(q: Dictionary) -> void:
	# КВЕСТЫ: награда выдаётся нажатием на выполненный квест
	var qid = str(q["id"])
	var st: Dictionary = _game.active_quests.get(qid, {})
	if not bool(st.get("done", false)) or bool(st.get("claimed", false)): return
	st["claimed"] = true
	_game.active_quests.erase(qid)
	var quest_relic_reward = _game._grant_quest_reward(q)
	var companion_story = ""
	if qid.begins_with("cq_"):
		var companion_name = qid.substr(3)
		_game.companion_quests_done[companion_name] = true
		_game.quest_counters["companion_quests"] = int(_game.quest_counters.get("companion_quests", 0)) + 1
		if _game.COMPANION_ARCS.has(companion_name):
			companion_story = str(_game.COMPANION_ARCS[companion_name]["ending"])
	if not qid in _game.meta["quests_done"]: _game.meta["quests_done"].append(qid)
	_game.meta["pending_quest_rewards"].erase(qid)
	# Обновляем общие квесты «Верный союзник» и «Наставник» после завершения истории.
	_game.check_quests()
	_game.unlock_achievement("quest_done")
	if _game.meta["quests_done"].size() >= 3: _game.unlock_achievement("quest_3")
	var all_q = true
	for qq in _game.QUESTS:
		if not str(qq["id"]) in _game.meta["quests_done"]: all_q = false
	if all_q: _game.unlock_achievement("quest_all")
	_game.save_meta(); _game.save_run_file()
	_game.play_sfx(_game.sfx_chest)
	if _game.player_visual and is_instance_valid(_game.player_visual):
		var reward_message = "Награда получена: " + str(q["name"])
		if companion_story != "": reward_message += "\n" + companion_story
		_game._show_dialogue(reward_message, 6.0 if companion_story != "" else 3.0, Color(0.6, 1.0, 0.6))
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free(); _game.settings_panel = null
	_game.show_quests_panel()
	if quest_relic_reward != "":
		_game._show_relic_acquired(quest_relic_reward, func() -> void: _game.show_quests_panel(), func() -> void: _game.show_quests_panel())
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
	for i in _game.BIOMES.size():
		var boss_name = str(_game.BIOMES[i].get("boss", "Страж замка"))
		if names.has(boss_name): continue
		names[boss_name] = true
		catalogue.append({"name":boss_name,"hp":88 + 19 * i,"dmg":9 + i,"style":"golem","map":str(_game.BIOMES[i].get("boss_map", "golem")),"biome":i,"boss":true})
	return catalogue

func _enemy_journal_texture(def: Dictionary, discovered: bool) -> Texture2D:
	var map_key = str(def.get("map", "rat"))
	var art: Dictionary = _game.ENEMY_ART.get(map_key, _game.ENEMY_ART["rat"])
	var enemy_name = str(def.get("name", ""))
	# Flame Elemental has a custom portrait, not the generic shaman silhouette.
	if enemy_name.to_lower().contains("пламенный элементаль"):
		var flame_art = _game._load_pixel_png("res://assets/enemies/13_flame_elemental.png")
		if flame_art != null:
			return flame_art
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
		"Крыса-тень":"Мелкий падальщик катакомб. Выходит из щелей на короткий резкий выпад и тут же прячется обратно; опасна не силой, а тем, что её легко недооценить.",
		"Костяной страж":"Останки караульного, сросшиеся с ржавыми пластинами. Держит проход и принимает удар на костяной панцирь, пока ищет момент для ответа.",
		"Око бездны":"Летающий наблюдатель, который заранее собирает тёмную энергию. Его следующий удар легко заметить по предупреждению, но нельзя игнорировать.",
		"Грибной ползун":"Низкое существо из корней и мокрой плоти. Переживает бой за счёт спор и затягивания ран, поэтому затяжная схватка играет ему на пользу.",
		"Спорный призрак":"Туманная оболочка погибшего грибника. Накопив силу, выпускает её одним тяжёлым импульсом; не позволяй ему спокойно готовиться.",
		"Ядовитая жаба":"Болотная жаба с ядовитыми железами. Её прыжки коротки, но яд делает даже небольшой промах дорогим.",
		"Морозный волк":"Ледяной хищник, выслеживающий тепло под бронёй. Сближается рывком и не даёт долго оставаться без защиты.",
		"Ледяной шаман":"Отшельник пещер, заменивший кровь инеем. Его заклинания держат путника на расстоянии и наказывают за слабую защиту.",
		"Кристальный паук":"Прячется среди прозрачных жил. Резкие выпады и тонкие нити позволяют ему атаковать из неудобного угла.",
		"Служитель кузни":"Бывший подмастерье, чьё тело обожгло пламя печи. Он чередует короткие удары с огненными вспышками.",
		"Пепельный голем":"Собран из шлака и остывшего металла. Медленно поднимает тяжёлые руки, зато способен выдержать продолжительный обмен ударами.",
		"Кристальный страж":"Охранный механизм кузни. Кристаллические пластины закрывают его слабые места, поэтому пробивать оборону приходится терпеливо.",
		"Шахтёр-призрак":"Дух рабочего, навсегда оставшийся в забое. Он помнит каждый тоннель и нападает из слепых зон.",
		"Страж гранёных глубин":"Каменный часовой шахт. Его многослойная броня делает его крепким заслоном на пути к нижним выработкам.",
		"Шахтный паук":"Слепой обитатель рудных трещин. Слышит шаги по камню и бросается на добычу прежде, чем та успеет развернуться.",
		"Болотный утопленник":"Разбухший страж затопленных проходов. Тянет бой вязкими ударами и неохотно отпускает тех, кто вошёл в трясину.",
		"Ведьма болот":"Собирательница болотных проклятий. Предпочитает ослабить противника чарами, а уже потом добивать его посохом.",
		"Болотная жаба":"Тяжёлая болотная тварь с липкой кожей. Не слишком быстра, зато её прыжок способен сбить темп боя.",
		"Небесный рыцарь":"Страж воздушных мостов в расколотых доспехах. Выдерживает натиск и отвечает точным тяжёлым ударом.",
		"Ангел смерти":"Падший исполнитель небесного приговора. Его бесстрастная маска скрывает не милость, а готовность закончить бой одним решительным выпадом.",
		"Грифон":"Хищник верхних башен. Пикирует с высоты и старается не дать путнику спокойно разыграть защиту.",
		"Страж обители":"Каменный хранитель святилища. Большой корпус прикрывает слабое ядро, а тяжёлые шаги заранее выдают его намерения.",
		"Жрица света":"Служительница алтарей, чья вера пережила самих богов. Пользуется светлой магией не для исцеления путника, а для подавления его сил.",
		"Херувим":"Искажённый хранитель верхних галерей. Скрывает свою силу за неподвижной позой и резко бросается в атаку.",
		"Хронолог":"Смотритель временного разлома. Его магия сбивает ритм боя, будто один и тот же миг повторяется несколько раз.",
		"Эхо стража":"Отпечаток старого караульного приказа. Повторяет движения погибших стражей и не отступает, даже когда его тело уже рассыпается.",
		"Отражение":"Чужой образ, вышедший из зеркальной трещины. Оно повторяет силу противника и превращает знакомые приёмы в угрозу.",
		"Тёмный страж":"Последний дозорный перед Троном. Носит броню, пропитанную Бездной, и не оставляет открытого прохода.",
		"Эхо бездны":"Сгусток голосов тех, кого стёр замок. Его удары звучат как несколько атак сразу.",
		"Аватар бездны":"Плотная оболочка воли Трона. Внутри неё нет живого существа — только сила, которая ищет новое тело.",
		"Кристальный червь":"Тонкий червь, прокладывающий ходы через кристаллические пласты. Его панцирь хрупок, но он появляется внезапно из-под ног.",
		"Площадной призрак":"Дух погибшего горожанина, застрявший на пустой площади. Он путает движение и заставляет путника смотреть не туда.",
		"Костяной маг":"Некромант, собравший посох из останков караульных. Предпочитает проклинать издали и оставляет ближний бой своим слугам.",
		"Чумная крыса":"Падальщик, напитавшийся болотной заразой. Её укус переносит болезнь, поэтому затягивать схватку особенно опасно.",
		"Обсидиановый голем":"Голем из чёрного вулканического стекла. Его края режут клинок, а массивное тело почти не реагирует на лёгкие удары.",
		"Призрачный рыцарь":"Воин без лица, всё ещё исполняющий приказ держать шахтный мост. Его тяжёлая поступь предупреждает о следующей атаке.",
		"Грибной великан":"Старый хозяин грибных гротов. Гигантские споры затягивают повреждения, и победить его проще быстрым натиском.",
		"Болотный слизень":"Слизень, впитавший воду и грязь из нижних каналов. Его медленные выпады оставляют после себя вязкую отравленную лужу.",
		"Ледяной лучник":"Охотник, покрывший стрелы инеем. Бьёт с дистанции и пользуется паузами между атаками.",
		"Чумной доктор":"Бывший лекарь, превративший инструменты лечения в орудия заражения. Его маска скрывает запах разложения, но не опасность.",
		"Песчаный страж":"Охранник погребённых залов. Песок забивает суставы брони, но его удары остаются тяжёлыми и точными.",
		"Осколок пустоты":"Фрагмент разлома, принявший форму существа. Чем дольше он остаётся в зале, тем плотнее становится его тёмная оболочка.",
		"Пламенный элементаль":"Сгусток кузнечного огня, которому не нужна плоть. Его жар опасен даже тогда, когда он не атакует напрямую.",
		"Морозный маг":"Заклинатель из ледяных архивов. Он замедляет противника и вынуждает пережидать холодные всплески за щитом.",
		"Теневой убийца":"Охотник из небесных пролётов. Скрывается в тени декора и наносит короткие серии, пока путник отвлечён.",
		"Шипастый энт":"Корень проклятого болота, поднявшийся на ноги. Шипы делают размен ударами болезненным для обеих сторон.",
		"Проклятый рыцарь":"Бывший защитник трона, чья клятва пережила разум. Проклятая броня не даёт ему отступить и усиливает каждый выпад.",
		"Призрачное дерево":"Дерево, выросшее из забытых могил. Его корни удерживают жертву, а призрачные ветви закрывают проход.",
		"Кровавый культист":"Служитель ритуала, питающий заклинания собственной кровью. Опасен, пока успевает завершить обряд.",
		"Каменная гаргулья":"Крылатая статуя с небесных карнизов. Камень выдерживает удары, а короткий бросок превращает оборону в атаку.",
		"Некротический лич":"Архивариус смерти, переживший своё тело. Он хранит заклинания в костяных печатях и не тратит силу впустую.",
		"Кристальный голем":"Страж рудной жилы, собранный из цельных кристаллов. Его запас здоровья велик, а трещины проступают только после сильных попаданий.",
		"Бездная тварь":"Плоть, собранная из обломков разлома. Она не знает страха и давит на противника грубой силой.",
		"Проклятая статуя":"Статуя, ожившая от чужой клятвы. Пока руны на её основании горят, каменная оболочка держится крепче обычного.",
		"Смотритель катакомб":"Начальник мёртвого караула. Каждый третий ход поднимает из пола нового костяного стража; если дать ему время, бой быстро превратится в толпу.",
		"Древний спор":"Колония спор, научившаяся говорить одним голосом. Раз в четыре хода плодит Спорного призрака, поэтому нельзя бесконечно откладывать урон по самому ядру.",
		"Ледяной титан":"Хранитель замёрзшего времени. Каждый третий ход накрывает путника абсолютным холодом и замораживает его действия.",
		"Кузненный идол":"Живой горн старой кузни. Каждый второй ход выпускает огненную волну и поджигает цель; его ритм нужно читать заранее.",
		"Кристальный страж-исполин":"Огромный кристальный механизм. Через ход поднимает кристальный щит на 12 блока, так что выгодно планировать сильную серию после его защиты.",
		"Ведьма-королева":"Повелительница затопленных армий. Каждый третий ход насылает 3 яда и отнимает ещё 3 HP напрямую.",
		"Серафим-хранитель":"Последний ангел небесной крепости. Каждый третий ход выносит божественный приговор на 12 прямого урона, обходящего блок.",
		"Око Творца":"Глаз, следящий за всеми этажами. Каждый четвёртый ход удваивает подготовленный удар; следи за намерением босса.",
		"Владыка времени":"Существо временного разлома. Каждый пятый ход возвращает себе пятую часть максимального здоровья — затягивать битву опасно.",
		"Хозяин Бездны":"Воля Трона, принявшая форму последнего врага. Каждый третий ход наносит 10 урона и отнимает единицу энергии, пытаясь сломать не только тело, но и план игрока.",
		"Босс":"Неопознанный страж глубин. Наблюдай за его намерением и готовь защиту к следующему действию — запись будет уточнена после идентификации."
	}
	if lore_by_name.has(enemy_name): return str(lore_by_name[enemy_name])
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
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var dim = ColorRect.new()
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game._current_biome_scene_texture(), 0.72)
	var panel = Panel.new()
	panel.position = Vector2(_game.VW / 2.0 - 660.0, _game.VH / 2.0 - 405.0)
	panel.size = Vector2(1320, 810)
	_game._style_fantasy_panel(panel, Color("101624"), Color("657ba5"), 16)
	dim.add_child(panel)
	var title = Label.new()
	title.text = "БЕСТИАРИЙ ЗАМКА ЯНДЕКСА"
	title.position = Vector2(64, 20)
	title.size = Vector2(860, 30)
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("d6c5ff"))
	panel.add_child(title)
	var catalogue: Array = _game._enemy_catalog()
	var seen_array: Array = _game.meta.get("enemies_seen", [])
	var discovered_count = 0
	for def in catalogue:
		if str(def.get("name", "")) in seen_array: discovered_count += 1
	var progress = Label.new()
	progress.text = "Изучено существ: %d / %d" % [discovered_count, catalogue.size()]
	progress.position = Vector2(64, 52)
	progress.size = Vector2(500, 24)
	progress.add_theme_font_size_override("font_size", 13)
	progress.add_theme_color_override("font_color", Color("aab8d5"))
	panel.add_child(progress)

	var list_panel = Panel.new()
	list_panel.position = Vector2(22, 84)
	list_panel.size = Vector2(470, 674)
	_game._style_fantasy_panel(list_panel, Color("151c2d"), Color("465477"), 12)
	panel.add_child(list_panel)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(10, 10)
	scroll.size = Vector2(450, 650)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	list_panel.add_child(scroll)
	var list_box = VBoxContainer.new()
	list_box.custom_minimum_size = Vector2(432, 0)
	list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(list_box)

	var detail = Panel.new()
	detail.position = Vector2(510, 84)
	detail.size = Vector2(786, 674)
	_game._style_fantasy_panel(detail, Color("171b2b"), Color("665a82"), 12)
	panel.add_child(detail)
	var portrait = TextureRect.new()
	portrait.position = Vector2(292, 28)
	portrait.size = Vector2(190, 190)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	detail.add_child(portrait)
	var enemy_title = Label.new()
	enemy_title.position = Vector2(24, 232)
	enemy_title.size = Vector2(738, 44)
	enemy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_title.add_theme_font_size_override("font_size", 25)
	detail.add_child(enemy_title)
	var enemy_location = Label.new()
	enemy_location.position = Vector2(24, 276)
	enemy_location.size = Vector2(738, 28)
	enemy_location.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_location.add_theme_font_size_override("font_size", 14)
	enemy_location.add_theme_color_override("font_color", Color("c5b6ed"))
	detail.add_child(enemy_location)
	var stats_lbl = Label.new()
	stats_lbl.name = "BestiaryStatsList"
	stats_lbl.position = Vector2(48.0, 324.0)
	stats_lbl.size = Vector2(690.0, 92.0)
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_lbl.add_theme_font_size_override("font_size", 16)
	stats_lbl.add_theme_color_override("font_color", Color("f0d99b"))
	detail.add_child(stats_lbl)
	var lore_head = Label.new()
	lore_head.text = "ЗАПИСЬ ИССЛЕДОВАТЕЛЯ"
	lore_head.position = Vector2(34, 438)
	lore_head.size = Vector2(716, 26)
	lore_head.add_theme_font_size_override("font_size", 13)
	lore_head.add_theme_color_override("font_color", Color("e1c27b"))
	detail.add_child(lore_head)
	var lore_scroll = ScrollContainer.new()
	lore_scroll.position = Vector2(34, 470)
	lore_scroll.size = Vector2(716, 132)
	lore_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lore_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	lore_scroll.clip_contents = true
	detail.add_child(lore_scroll)
	var lore_lbl = Label.new()
	lore_lbl.size = Vector2(690, 0)
	lore_lbl.custom_minimum_size = Vector2(690, 0)
	lore_lbl.add_theme_font_size_override("font_size", 14)
	lore_lbl.add_theme_color_override("font_color", Color("d5dced"))
	lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_lbl.clip_text = false
	lore_scroll.add_child(lore_lbl)
	var warning = Label.new()
	warning.position = Vector2(34, 612)
	warning.size = Vector2(716, 34)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_theme_font_size_override("font_size", 11)
	warning.add_theme_color_override("font_color", Color("8f9ab5"))
	detail.add_child(warning)

	var update_detail = func(def: Dictionary) -> void:
		var nm = str(def.get("name", "Неизвестное существо"))
		var discovered: bool = nm in _game.meta.get("enemies_seen", [])
		var boss = bool(def.get("boss", false))
		var biome_idx = clampi(int(def.get("biome", 0)), 0, _game.BIOMES.size() - 1)
		portrait.texture = _game._enemy_journal_texture(def, discovered)
		portrait.modulate = Color.WHITE if discovered else Color(0.55, 0.57, 0.66, 0.82)
		enemy_title.text = nm if discovered else "НЕИЗВЕСТНОЕ СУЩЕСТВО"
		enemy_title.add_theme_color_override("font_color", Color("f0d99b") if discovered else Color("8e95a8"))
		enemy_location.text = ("Босс · " if boss else "Обитатель · ") + str(_game.BIOMES[biome_idx].get("name", "Замок")) if discovered else "Запись появится после первой встречи"
		var normal_stats = _game._bestiary_normal_stats(def, biome_idx)
		stats_lbl.text = "HP %d | [УРОН] %d" % [normal_stats.x, normal_stats.y] if discovered else "HP ??? | [УРОН] ???"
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
		lore_lbl.text = (_game._enemy_journal_lore(def) + mutation_notes) if discovered else "В старых книгах это существо упоминается лишь силуэтом. Найдите его в бою, чтобы открыть портрет, характеристики и заметку исследователя."
		warning.text = "Запись открыта" if discovered else "Неизученная запись · встретить в соответствующем биоме"

	for def_value in catalogue:
		var def: Dictionary = def_value
		var nm = str(def.get("name", ""))
		var discovered: bool = nm in _game.meta.get("enemies_seen", [])
		var row = Button.new()
		row.text = ""
		row.custom_minimum_size = Vector2(432, 58)
		_game.style_button(row, Color("405b69") if discovered else Color("303548"))
		var thumb = TextureRect.new()
		thumb.position = Vector2(6, 5)
		thumb.size = Vector2(48, 48)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		thumb.texture = _game._enemy_journal_texture(def, discovered)
		thumb.modulate = Color.WHITE if discovered else Color(0.55, 0.57, 0.66, 0.82)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(thumb)
		var nm_lbl = Label.new()
		nm_lbl.text = nm if discovered else "Неизвестное существо"
		nm_lbl.position = Vector2(64, 6)
		nm_lbl.size = Vector2(344, 23)
		nm_lbl.add_theme_font_size_override("font_size", 13)
		nm_lbl.add_theme_color_override("font_color", Color("eef0ff") if discovered else Color("9299aa"))
		nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(nm_lbl)
		var zone_lbl = Label.new()
		var bi = clampi(int(def.get("biome", 0)), 0, _game.BIOMES.size() - 1)
		zone_lbl.text = str(_game.BIOMES[bi].get("name", "Замок")) + (" · БОСС" if bool(def.get("boss", false)) else "")
		zone_lbl.position = Vector2(64, 30)
		zone_lbl.size = Vector2(344, 20)
		zone_lbl.add_theme_font_size_override("font_size", 10)
		zone_lbl.add_theme_color_override("font_color", Color("abb8d2") if discovered else Color("777f91"))
		zone_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(zone_lbl)
		var selected_def: Dictionary = def.duplicate(true)
		row.pressed.connect(func() -> void: update_detail.call(selected_def))
		list_box.add_child(row)

	var close = Button.new()
	close.text = "Закрыть"
	close.position = Vector2(588, 762)
	close.size = Vector2(144, 34)
	_game.style_button(close, Color("d8a83a"))
	close.pressed.connect(func() -> void:
		dim.queue_free()
		_game.settings_panel = null)
	panel.add_child(close)
	if not catalogue.is_empty(): update_detail.call(catalogue[0])

func _achievement_emblem_texture(achievement_id: String) -> Texture2D:
	var icon_defs := {
		"first_blood":["blood_sword", Color("e45d70")], "boss_slayer":["skull_blade", Color("c6b6d8")],
		"boss_x3":["three_skulls", Color("c18be9")], "rich":["coin_purse", Color("e3bd5c")],
		"cursed":["cursed_rune", Color("bb6ddb")], "collector":["treasure_chest", Color("d7a65a")],
		"friend":["companion", Color("e8bf87")], "upgrader":["blacksmith_hammer", Color("a9bde2")],
		"survivor":["shield", Color("75b8e4")], "clean":["clean_heart", Color("e6d6bc")],
		"story_start":["lantern", Color("e4b85e")], "boss_2":["crossed_blades", Color("a8c6f0")],
		"boss_4":["four_skulls", Color("b9a6d7")], "boss_8":["crown_skull", Color("e2bd73")],
		"floor_100":["castle_tower", Color("b5a0e8")], "ending_good":["sun_crown", Color("f0d47a")],
		"ending_true":["true_light", Color("f2e6ff")], "ending_neutral":["balance_scales", Color("b7bdd0")],
		"ending_bad":["broken_crown", Color("bb8294")], "ending_dark":["abyss_eye", Color("a66bd1")],
		"relic_5":["relic_chest", Color("c8a56a")], "relic_10":["relic_gem", Color("74c4e8")],
		"relic_20":["relic_crown", Color("d9b4f2")], "companion_1":["single_companion", Color("e7c68c")],
		"companion_3":["three_companions", Color("91c69d")], "companion_5":["five_companions", Color("b5a1df")],
		"quest_done":["sealed_scroll", Color("c8a66d")], "quest_3":["three_scrolls", Color("d6b87d")],
		"quest_all":["open_codex", Color("b9a3df")], "cards_50":["single_card", Color("8caee8")],
		"cards_100":["twin_cards", Color("ad91e0")], "cards_200":["card_stack", Color("d3b8f4")],
		"equip_10":["helmet", Color("9eb5d7")], "equip_30":["armor", Color("a6a4c8")],
		"equip_54":["armory", Color("d6b47a")], "legendary_1":["gold_card", Color("f0d078")],
		"legendary_5":["five_gold_cards", Color("f3c45f")], "talent_1":["sprout", Color("82c78b")],
		"talent_all":["tree_of_paths", Color("a4d49b")], "floor_15":["stone_ladder", Color("8eb6d9")],
		"floor_20":["mountain_peak", Color("9daddf")], "floor_50":["high_tower", Color("b9a0e6")],
		"no_damage":["crystal_heart", Color("7bd7d1")], "one_turn":["lightning_bolt", Color("eacb68")]
	}
	var icon_data: Array = icon_defs.get(achievement_id, ["rune_medallion", Color("b39bd1")])
	var icon_tint: Color = icon_data[1]
	return _game.make_game_icon_art(str(icon_data[0]), "achievement", icon_tint, "achievement_" + achievement_id)

func _achievement_progress_info(achievement_id: String) -> Dictionary:
	var current: int = 0
	var target: int = 0
	var relics_seen: Array = _game.meta.get("relics_seen", [])
	var cards_seen: Array = _game.meta.get("cards_seen", [])
	var companions_seen: Array = _game.meta.get("companions_seen", [])
	var quests_done: Array = _game.meta.get("quests_done", [])
	var equip_seen: Array = _game.meta.get("equip_seen", [])
	var talents_seen: Array = _game.meta.get("talents", [])
	var best_floor: int = int(_game.meta.get("best_floor", 0))
	var boss_kills: int = int(_game.meta.get("boss_kills", 0))
	var counters: Dictionary = _game.quest_counters
	if achievement_id == "first_blood":
		current = int(counters.get("kills", 0)); target = 1
	elif achievement_id == "boss_slayer":
		current = boss_kills; target = 1
	elif achievement_id == "boss_2":
		current = boss_kills; target = 2
	elif achievement_id == "boss_x3":
		current = boss_kills; target = 3
	elif achievement_id == "boss_4":
		current = boss_kills; target = 4
	elif achievement_id == "boss_8":
		current = boss_kills; target = 8
	elif achievement_id == "rich":
		current = maxi(int(counters.get("gold", 0)), int(_game.gold)); target = 300
	elif achievement_id == "survivor":
		current = best_floor; target = 10
	elif achievement_id == "floor_15":
		current = best_floor; target = 15
	elif achievement_id == "floor_20":
		current = best_floor; target = 20
	elif achievement_id == "floor_50":
		current = best_floor; target = 50
	elif achievement_id == "floor_100":
		current = best_floor; target = 100
	elif achievement_id == "relic_5":
		current = relics_seen.size(); target = 5
	elif achievement_id == "relic_10":
		current = relics_seen.size(); target = 10
	elif achievement_id == "relic_20":
		current = relics_seen.size(); target = 51
	elif achievement_id == "friend" or achievement_id == "companion_1":
		current = companions_seen.size(); target = 1
	elif achievement_id == "companion_3":
		current = companions_seen.size(); target = 3
	elif achievement_id == "companion_5":
		current = companions_seen.size(); target = 5
	elif achievement_id == "quest_done":
		current = quests_done.size(); target = 1
	elif achievement_id == "quest_3":
		current = quests_done.size(); target = 3
	elif achievement_id == "quest_all":
		current = quests_done.size(); target = maxi(1, _game.NPC_QUESTS.size())
	elif achievement_id == "cards_50":
		current = cards_seen.size(); target = 50
	elif achievement_id == "cards_100":
		current = cards_seen.size(); target = 100
	elif achievement_id == "cards_200":
		current = cards_seen.size(); target = 200
	elif achievement_id == "equip_10":
		current = equip_seen.size(); target = 10
	elif achievement_id == "equip_30":
		current = equip_seen.size(); target = 30
	elif achievement_id == "equip_54":
		current = equip_seen.size(); target = 61
	elif achievement_id == "talent_1":
		current = talents_seen.size(); target = 1
	elif achievement_id == "talent_all":
		current = talents_seen.size()
		for tree_name in _game.RACE_TREES.keys():
			var tree_data: Dictionary = _game.RACE_TREES[tree_name]
			var branches: Array = tree_data.get("branches", [])
			for branch_data in branches:
				var tiers: Array = branch_data.get("tiers", [])
				target += tiers.size()
	elif achievement_id == "no_damage":
		current = int(counters.get("no_dmg_floors", 0)); target = 1
	elif achievement_id == "upgrader":
		current = int(counters.get("upgrades", 0)); target = 1
	elif achievement_id == "story_start":
		current = int(_game.meta.get("runs", 0)); target = 1
	elif achievement_id == "clean":
		current = int(counters.get("clean_run", 0)); target = 1
	elif achievement_id == "cursed":
		for card_value in _game.deck:
			if bool(_game.card_info(str(card_value)).get("curse", false)):
				current = 1
				break
		target = 1
	elif achievement_id == "collector":
		current = _game.equipment.size(); target = 5
	elif achievement_id == "legendary_1" or achievement_id == "legendary_5":
		for card_value in cards_seen:
			var card_def: Dictionary = _game.card_info(str(card_value))
			if str(card_def.get("rarity", "")).to_lower() == "legendary":
				current += 1
		if achievement_id == "legendary_1":
			target = 1
		else:
			target = 5
	else:
		return {"show": false, "current": 0, "target": 0}
	return {"show": target > 0, "current": maxi(0, current), "target": maxi(1, target)}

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
		row.custom_minimum_size = Vector2((sc.size.x - 50.0) * 0.5, 140.0)
		var row_style = StyleBoxFlat.new()
		row_style.bg_color = Color(0.075, 0.082, 0.12, 0.96) if unlocked else Color(0.045, 0.047, 0.073, 0.94)
		row_style.border_color = Color("b18b5b") if unlocked else Color("544b66")
		row_style.set_border_width_all(1)
		row_style.set_corner_radius_all(8)
		row.add_theme_stylebox_override("panel", row_style)
		grid.add_child(row)
		var emblem = Panel.new()
		emblem.position = Vector2(14, 24)
		emblem.size = Vector2(58, 58)
		emblem.clip_contents = true
		var emblem_style = StyleBoxFlat.new()
		emblem_style.bg_color = Color("34264a") if unlocked else Color("22202f")
		emblem_style.border_color = Color("d2ad71") if unlocked else Color("5d526d")
		emblem_style.set_border_width_all(1)
		emblem_style.set_corner_radius_all(7)
		emblem.add_theme_stylebox_override("panel", emblem_style)
		row.add_child(emblem)
		var emblem_art = TextureRect.new()
		emblem_art.name = "AchievementEmblem"
		emblem_art.texture = _game._achievement_emblem_texture(str(id))
		emblem_art.position = Vector2(5, 5)
		emblem_art.size = Vector2(48, 48)
		emblem_art.clip_contents = true
		emblem_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		emblem_art.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.43, 0.43, 0.52, 0.82)
		emblem_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emblem.add_child(emblem_art)
		var name_label = Label.new()
		name_label.text = str(def.get("name", "Достижение"))
		name_label.position = Vector2(84, 12)
		name_label.size = Vector2(row.custom_minimum_size.x - 98.0, 28)
		name_label.add_theme_font_size_override("font_size", 17)
		name_label.add_theme_color_override("font_color", Color("f1d49a") if unlocked else Color("d3c8dc"))
		name_label.clip_text = true
		row.add_child(name_label)
		var desc_label = Label.new()
		desc_label.text = str(def.get("desc", ""))
		desc_label.position = Vector2(84, 43)
		desc_label.size = Vector2(row.custom_minimum_size.x - 98.0, 48)
		desc_label.add_theme_font_size_override("font_size", 14)
		desc_label.add_theme_color_override("font_color", Color("d2d0dc") if unlocked else Color("938da0"))
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.clip_text = true
		row.add_child(desc_label)
		var state = Label.new()
		state.text = "✓ ПОЛУЧЕНО" if unlocked else "ЕЩЁ НЕ ПОЛУЧЕНО"
		state.position = Vector2(84, 98)
		state.size = Vector2(row.custom_minimum_size.x - 174.0, 22)
		state.add_theme_font_size_override("font_size", 14)
		state.add_theme_color_override("font_color", Color("86d6aa") if unlocked else Color("9b93a8"))
		row.add_child(state)
		var progress_info: Dictionary = _game._achievement_progress_info(str(id))
		if bool(progress_info.get("show", false)):
			var progress_value := int(progress_info.get("current", 0))
			var progress_target := maxi(1, int(progress_info.get("target", 1)))
			var progress_value_label = Label.new()
			progress_value_label.name = "AchievementProgressValue"
			progress_value_label.text = "%d / %d" % [progress_value, progress_target]
			progress_value_label.position = Vector2(row.custom_minimum_size.x - 88.0, 99.0)
			progress_value_label.size = Vector2(76.0, 20.0)
			progress_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			progress_value_label.add_theme_font_size_override("font_size", 11)
			progress_value_label.add_theme_color_override("font_color", Color("e6cc91") if unlocked else Color("c8b7df"))
			row.add_child(progress_value_label)
			var progress_track = ColorRect.new()
			progress_track.name = "AchievementProgressTrack"
			progress_track.position = Vector2(84.0, 126.0)
			progress_track.size = Vector2(row.custom_minimum_size.x - 100.0, 6.0)
			progress_track.color = Color("30283d")
			progress_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(progress_track)
			var progress_fill = ColorRect.new()
			progress_fill.name = "AchievementProgressFill"
			progress_fill.position = Vector2.ZERO
			progress_fill.size = Vector2(progress_track.size.x * clampf(float(progress_value) / float(progress_target), 0.0, 1.0), 6.0)
			progress_fill.color = Color("cfb075") if unlocked else Color("b18be5")
			progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			progress_track.add_child(progress_fill)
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
