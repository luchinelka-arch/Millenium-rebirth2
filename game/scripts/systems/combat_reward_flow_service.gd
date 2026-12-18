extends "res://scripts/core/game_module_base.gd"

## Extracted rewards responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func win_floor() -> void:
	# Защита: зелье/ожог/карта могут добить последнего врага повторно — награда выдаётся один раз.
	if _game._floor_won_guard: return
	_game._floor_won_guard = true
	var coop_win: Node = NetSession.battle()
	if coop_win != null: coop_win.on_victory()
	NetSession.solo_battle = false
	_game.busy = true
	_game._hide_enemy_visuals_for_reward()
	_game.play_sfx(_game.sfx_victory, -1.5)
	if _game.end_btn: _game.end_btn.disabled = true
	_game.switch_music("explore") # ПУНКТ 12: после боя — обычная тема биома
	_game._restore_battle_baseline() # БАЙТ-СКОУП: карточные баффы не переносятся в следующий бой
	_game.energy = _game._energy_capacity() # ЭНЕРГИЯ: сброс после боя к эффективной ёмкости
	# КАРТЫ: после боя все карты (рука/сброс/израсходованные) возвращаются в инвентарь-колоду
	for c in _game.hand: _game.deck.append(c)
	for c in _game.discard: _game.deck.append(c)
	for c in _game.exhaust_pile: _game.deck.append(c)
	_game.hand.clear(); _game.discard.clear(); _game.exhaust_pile.clear()
	_game.quest_counters["kills"] = int(_game.quest_counters.get("kills", 0)) + _game.enemies.size()
	if _game.floor_no_damage:
		_game.quest_counters["no_dmg_floors"] = int(_game.quest_counters.get("no_dmg_floors", 0)) + 1
		_game.unlock_achievement("no_damage")
	if _game.total_floor_damage == 0: _game.unlock_achievement("no_damage")
	var is_boss = _game.floor_in_biome() == _game.FLOORS_PER_BIOME and not _game.event_battle_active
	var was_elite = _game.map_force_elite
	var loot_min = 4 + int(float(_game.floor_num) * 0.4)
	var loot_max = 7 + int(float(_game.floor_num) * 0.8)
	if was_elite: loot_min += 10; loot_max += 15; _game.quest_counters["elites"] = int(_game.quest_counters.get("elites", 0)) + 1
	if is_boss: loot_min += 20; loot_max += 25; _game.quest_counters["boss_kills"] = int(_game.quest_counters.get("boss_kills", 0)) + 1
	if was_elite: _game._earn_quest_slot()
	if is_boss: _game._earn_quest_slot()
	var loot = _game._architecture_modules["hall"].loot_mod(randi_range(loot_min, loot_max))
	var heritage_gold: int = _game._architecture_modules["heritage"].on_victory(loot)
	_game.gold += loot + heritage_gold + int(_game._equipment_bonus("gold_win"))
	_game.gold = maxi(0, _game.gold + int(_game._architecture_modules["hall"].victory_delta()))
	_game.quest_counters["gold"] = int(_game.quest_counters.get("gold", 0)) + loot
	for relic_name in _game.relics:
		if not _game.RELICS.has(relic_name): continue
		var relic_def: Dictionary = _game.RELICS[relic_name]
		match str(relic_def.get("eff", "")):
			"gold", "cursed_coin": _game.gold += int(relic_def.get("val", 0))
			"end_heal": _game.player_hp = mini(_game.player_hp + int(relic_def.get("val", 0)), _game.player_max_hp)
			"floor_heal":
				if is_boss: _game.player_hp = mini(_game.player_max_hp, _game.player_hp + maxi(1, int(ceil(float(_game.player_max_hp) * float(relic_def.get("val", 35)) / 100.0))))
	if is_boss:
		var relic_boss_fx = _game._architecture_modules.get("relic_fx")
		if relic_boss_fx != null: relic_boss_fx.on_boss_defeated()
	# Частый, но не гарантированный расходник: элиты дают его заметно чаще.
	var potion_chance = 0.68 if was_elite else 0.38
	potion_chance += _game._architecture_modules["heritage"].bonus("potion_pct") / 100.0
	if randf() < potion_chance:
		if _game.potions.size() < _game.MAX_POTIONS:
			var potion_pool: Array = _game._architecture_modules["relic_fx"].reward_potion_pool()
			_game.potions.append(str(potion_pool[randi() % potion_pool.size()]))
		else:
			_game.gold += 4
	if _game.gold >= 300: _game.unlock_achievement("rich")
	_game.unlock_achievement("first_blood")
	var ach_v2 = _game._architecture_modules.get("achievements_v2")
	if ach_v2 != null: ach_v2.on_floor_won(is_boss, was_elite)
	if is_boss:
		_game.meta["boss_kills"] = int(_game.meta["boss_kills"]) + 1
		_game._grant_race_talent_points(2, "победа над боссом")
		_game.unlock_achievement("boss_slayer")
	elif _game.floor_in_biome() == 5:
		_game._grant_race_talent_points(1, "середина биома")
	if was_elite:
		_game._grant_race_talent_points(1, "победа над элитой")
	if int(_game.meta["boss_kills"]) >= 2: _game.unlock_achievement("boss_2")
	if int(_game.meta["boss_kills"]) >= 3: _game.unlock_achievement("boss_x3")
	if int(_game.meta["boss_kills"]) >= 4: _game.unlock_achievement("boss_4")
	if int(_game.meta["boss_kills"]) >= 8: _game.unlock_achievement("boss_8")
	_game.quest_counters["max_floor"] = _game.floor_num
	# Чистый забег считается только после победы над финальным боссом.
	if _game.floor_num > _game.MAX_FLOORS:
		_game.quest_counters["clean_run"] = 0 if _game._run_has_cursed_cards() else 1
	if _game.event_battle_active:
		var guardian_id := int(_game.run_stats.get("seven_keeper",0))
		_game.run_stats.erase("seven_keeper")
		if guardian_id in [1,2]:
			var bonus := 35 if guardian_id == 1 else 50
			_game.gold += bonus
			_game._architecture_modules["ui_notices"].show_banner("+%d золота" % bonus,"Хранитель повержен")
		_game.event_battle_active = false
	else:
		_game.floor_num += 1
	_game._update_companion_quests()
	if _game.floor_num - 1 > int(_game.meta["best_floor"]): _game.meta["best_floor"] = _game.floor_num - 1
	if _game.floor_num - 1 >= 10: _game.unlock_achievement("survivor")
	if _game.floor_num - 1 >= 15: _game.unlock_achievement("floor_15")
	if _game.floor_num - 1 >= 20: _game.unlock_achievement("floor_20")
	if _game.floor_num - 1 >= 50: _game.unlock_achievement("floor_50")
	if _game.floor_num - 1 >= 100: _game.unlock_achievement("floor_100")
	_game.check_quests()
	_game.save_meta()
	_game.map_force_elite = false
	var hall_trial: Variant = _game._architecture_modules.get("hall")
	if hall_trial != null and hall_trial.finish_trial_if_done():
		return
	_game.save_run_file()

	if _game.floor_num > _game.MAX_FLOORS:
		_game.show_ending()
		return
	if (_game.floor_num - 1) % _game.FLOORS_PER_BIOME == 0 and _game.floor_num > 1:
		_game._show_biome_transition()
		return
	var table: Array = _game._get_reward_table(is_boss, was_elite)
	var picks = _game._roll_card_picks(table, 4 if _game._architecture_modules["hall"].owned("fate_2") else 3)
	_game._show_battle_reward(picks, is_boss, was_elite)
func _roll_card_picks(table: Array, count: int) -> Array:
	var picks: Array = []
	var keys: Array = _game.CARDS.keys()
	var used = {}
	for i in count:
		var pool: Array = []
		for k in keys:
			if k in used: continue
			if str(_game.CARDS[k].get("rarity", "common")) in table:
				if _game.CARDS[k].get("curse", false): continue
				if not _game._card_allowed_for_selected_heritage(str(k)): continue
				pool.append(k)
		if pool.is_empty(): pool = ["Удар"]
		# V80: награды поддерживают выбранный архетип. Если в колоде уже есть 2+ карты одного
		# архетипа (масло, яд, страж, скверна, пепел, отголоски), первая карта — из него с шансом 60%,
		# вторая — 30%, третья всегда случайная: есть и смысл собирать колоду, и выход сменить план.
		var arch_synergy = _game._architecture_modules.get("synergy")
		if arch_synergy != null and i < 2:
			var focus: String = arch_synergy.dominant_archetype()
			var focus_chance: float = 0.6 if i == 0 else 0.3
			if focus != "" and randf() < focus_chance:
				var focus_pool: Array = pool.filter(func(card_key): return arch_synergy.card_archetype(_game.CARDS[card_key]) == focus)
				if not focus_pool.is_empty():
					pool = focus_pool
		var coop_pool: Node = NetSession.extras()
		if coop_pool != null: pool = coop_pool.bias_pool(pool)
		var pick: String = pool[randi() % pool.size()]
		picks.append(pick)
		used[pick] = true
	return picks
func _get_reward_table(is_boss: bool, is_elite: bool) -> Array:
	if is_boss: return ["epic", "epic", "epic", "legendary"]
	if is_elite: return ["rare", "rare", "epic", "epic", "legendary"]
	return ["common", "common", "rare", "epic"]
func _story_arc_for_biome(biome_i: int) -> Dictionary:
	var safe_index = clampi(biome_i, 0, _game.STORY_ARCS.size() - 1)
	for arc in _game.STORY_ARCS:
		if safe_index >= int(arc["from"]) and safe_index <= int(arc["to"]):
			return arc
	return _game.STORY_ARCS[0]

func _show_biome_transition() -> void:
	var b: Dictionary = _game.biome()
	var current_biome_index = clampi(_game.biome_index(), 0, _game.BIOMES.size() - 1)
	var arc = _game._story_arc_for_biome(current_biome_index)
	var biome_owner = str(_game.BIOME_OWNERS[current_biome_index])
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0.94)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_game._activate_battle_modal(overlay, "BiomeTransitionModal")
	overlay.set_meta("escape_action", Callable(self, "_finish_biome_transition").bind(overlay))
	_game._add_scene_backdrop(overlay, _game._current_biome_scene_texture(), 0.78)
	var chapter_label = Label.new()
	chapter_label.text = "ГЛАВА %02d / 10" % (current_biome_index + 1)
	chapter_label.position = Vector2(_game.VW / 2.0 - 280, _game.VH * 0.12)
	chapter_label.size = Vector2(560, 28)
	chapter_label.add_theme_font_size_override("font_size", 15)
	chapter_label.add_theme_color_override("font_color", Color("9e91b8"))
	chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(chapter_label)
	var l = Label.new()
	l.text = "%s · ЭТАЖИ %d–%d\nХозяин: %s · Страж яруса: %s\n\n%s\n\n%s\n\n%s" % [
		str(arc["name"]).to_upper(),
		current_biome_index * _game.FLOORS_PER_BIOME + 1,
		(current_biome_index + 1) * _game.FLOORS_PER_BIOME,
		biome_owner,
		str(b.get("boss", "неизвестен")),
		"\n".join(b.get("intro", [])),
		str(arc.get("desc", "")),
		str(arc.get("reveal", ""))
	]
	l.position = Vector2(_game.VW / 2.0 - 500, _game.VH * 0.22)
	l.size = Vector2(1000, 330)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.94, 0.91, 1.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = false
	overlay.add_child(l)
	var runi_line = str(_game.BIOME_RUNI_LINES.get(str(b["name"]), ""))
	if runi_line != "" and not _game.EXTRA_BIOME_LINES.is_empty():
		runi_line += "\n" + _game.EXTRA_BIOME_LINES[current_biome_index % _game.EXTRA_BIOME_LINES.size()]
	var companion_banter = _game._companion_banter_for_biome(current_biome_index)
	if companion_banter != "":
		runi_line += "\n" + companion_banter
	if runi_line != "":
		var rl = Label.new()
		rl.text = runi_line
		rl.position = Vector2(_game.VW / 2.0 - 570, _game.VH * 0.57)
		rl.size = Vector2(1140, 175)
		rl.add_theme_font_size_override("font_size", 15)
		rl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.clip_text = false
		overlay.add_child(rl)
	var btn = Button.new()
	btn.text = "ДАЛЬШЕ · " + str(b["name"])
	btn.position = Vector2(_game.VW / 2.0 - 175, _game.VH * 0.80)
	btn.size = Vector2(350, 58)
	btn.add_theme_font_size_override("font_size", 18)
	_game.style_button(btn, Color("d8a83a"))
	btn.pressed.connect(_finish_biome_transition.bind(overlay))
	overlay.add_child(btn)

func _finish_biome_transition(overlay: Control) -> void:
	if overlay != null and is_instance_valid(overlay):
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
	_game.save_run_file()
	_game.show_map()

func _companion_banter_for_biome(biome_i: int) -> String:
	if _game.companions.is_empty():
		return ""
	var selected_lines: PackedStringArray = []
	var max_speakers = mini(2, _game.companions.size())
	for offset in range(max_speakers):
		var companion_index = posmod(biome_i + offset, _game.companions.size())
		var companion_name = str(_game.companions[companion_index])
		var reactions: Array = _game.COMPANION_BIOME_BANTER.get(companion_name, [])
		if biome_i >= 0 and biome_i < reactions.size():
			selected_lines.append(str(reactions[biome_i]))
	return "\n".join(selected_lines)
func _make_visual_choice_button(parent: Control, pos: Vector2, button_size: Vector2, title_text: String, description: String, icon_texture: Texture2D, accent: Color, disabled: bool = false, frame_rarity: String = "rare") -> Button:
	var btn = Button.new()
	btn.position = pos
	btn.size = button_size
	btn.custom_minimum_size = button_size
	btn.text = ""
	btn.clip_contents = true
	btn.disabled = disabled
	_game.style_button(btn, accent, true)
	if icon_texture != null:
		var icon_glow = ColorRect.new()
		icon_glow.position = Vector2(button_size.x * 0.5 - 60.0, 26)
		icon_glow.size = Vector2(120, 110)
		icon_glow.color = Color(accent.r, accent.g, accent.b, 0.10)
		icon_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon_glow)
		var icon = TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(button_size.x * 0.5 - 56.0, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = icon_texture
		icon.size = Vector2(112, 112)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon)
		icon.size = Vector2(112, 112)
	var name_label = Label.new()
	name_label.text = title_text
	name_label.position = Vector2(12, 144)
	name_label.size = Vector2(button_size.x - 24, 42)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", Color("fff0d2"))
	name_label.add_theme_color_override("font_outline_color", Color("080914"))
	name_label.add_theme_constant_override("outline_size", 3)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(name_label)
	var desc_label = Label.new()
	desc_label.text = description
	desc_label.position = Vector2(14, 190)
	desc_label.size = Vector2(button_size.x - 28, button_size.y - 202)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_font_size_override("font_size", 15)
	desc_label.add_theme_color_override("font_color", Color("d6d5e5"))
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(desc_label)	
	_game._add_runi_card_frame(btn, accent, frame_rarity)
	if parent != null:
		parent.add_child(btn)
	return btn

func _show_battle_reward(picks: Array, is_boss: bool, was_elite: bool) -> void:
	_game._hide_enemy_visuals_for_reward()
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_game._activate_battle_modal(overlay, "BattleRewardModal")
	overlay.set_meta("escape_action", Callable(self, "_escape_battle_reward").bind(overlay, is_boss, was_elite))
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.68)
	var title = Label.new()
	var ttext = "Победа! "
	if is_boss: ttext += "БОСС ПОВЕРЖЕН!"
	elif was_elite: ttext += "Элита пала!"
	else: ttext += "Этаж пройден!"
	title.text = ttext
	title.position = Vector2(_game.VW/2 - 420, _game.VH*0.06)
	title.size = Vector2(840, 56)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(title)
	var sub = Label.new()
	sub.text = "Возьми карту:"
	sub.position = Vector2(_game.VW/2 - 360, _game.VH*0.14)
	sub.size = Vector2(720, 30)
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(sub)
	if is_boss and _game.BOSS_DIALOGUES.has(str(_game.biome()["boss"])):
		var dlines: Array = _game.BOSS_DIALOGUES[str(_game.biome()["boss"])]["death"]
		if not dlines.is_empty():
			var dl = Label.new()
			dl.text = "\n".join(dlines)
			dl.position = Vector2(_game.VW / 2.0 - 340, _game.VH * 0.66)
			dl.size = Vector2(680, 90)
			dl.add_theme_font_size_override("font_size", 13)
			dl.add_theme_color_override("font_color", Color(0.75, 0.7, 0.9))
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			overlay.add_child(dl)
	var reward_card_w = 186.0
	var reward_gap = 16.0
	var reward_total_w = picks.size() * reward_card_w + maxi(0, picks.size() - 1) * reward_gap
	var reward_start_x = (_game.VW - reward_total_w) / 2.0
	for i in picks.size():
		var cname: String = picks[i]
		_game._architecture_modules["heritage"].mark_card_seen(cname)
		var btn = _game.make_card_frame(_game.card_info(cname), cname)
		btn.position = Vector2(reward_start_x + i * (reward_card_w + reward_gap), _game.VH * 0.24)
		btn.pressed.connect(func() -> void:
			if overlay.has_meta("card_claimed"): return
			overlay.set_meta("card_claimed", true)
			_game.deck.append(cname)
			if NetSession.in_run: _game.save_run_file()
			if not cname in _game.meta["cards_seen"]: _game.meta["cards_seen"].append(cname)
			if str(_game.CARDS[cname].get("rarity", "common")) == "legendary":
				_game.unlock_achievement("legendary_1")
				var legendary_owned = 0
				for owned_card in _game.deck:
					if _game.CARDS.has(owned_card) and str(_game.CARDS[owned_card].get("rarity", "common")) == "legendary": legendary_owned += 1
				if legendary_owned >= 5: _game.unlock_achievement("legendary_5")
			if _game.meta["cards_seen"].size() >= 50: _game.unlock_achievement("cards_50")
			if _game.meta["cards_seen"].size() >= 100: _game.unlock_achievement("cards_100")
			if _game.meta["cards_seen"].size() >= 200: _game.unlock_achievement("cards_200")
			if _game.settings_panel == overlay: _game.settings_panel = null
			overlay.queue_free()
			if is_boss: _game._show_boss_instant_rewards()
			elif was_elite: _game._show_relic_choice(true)
			else: _game.save_run_file(); _game.show_map())
		overlay.add_child(btn)
		_game._pack_reveal(btn, 0.25 + 0.18 * i) # АНИМАЦИЯ: бустер-пак — карты вылетают и раскрываются по очереди
	var skip = Button.new()
	skip.text = "Пропустить"
	skip.position = Vector2(_game.VW/2 - 90, _game.VH * 0.70)
	skip.size = Vector2(160, 42)
	skip.add_theme_font_size_override("font_size", 15)
	_game.style_button(skip, Color("6a6a9a"))
	skip.pressed.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
		if is_boss: _game._show_boss_instant_rewards()
		elif was_elite: _game._show_relic_choice(true)
		else: _game.save_run_file(); _game.show_map())
	overlay.add_child(skip)

func _escape_battle_reward(overlay: Control, is_boss: bool, was_elite: bool) -> void:
	# Escape mirrors the explicit Skip button, rather than deleting the overlay
	# and leaving the post-combat state (busy=true, HUD hidden) on screen.
	if overlay != null and is_instance_valid(overlay):
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
	if is_boss:
		_game._show_boss_instant_rewards()
	elif was_elite:
		_game._show_relic_choice(true)
	else:
		_game.save_run_file()
		_game.show_map()

func _apply_boss_instant_reward(kind: String, overlay: Control) -> void:
	match kind:
		"hp":
			_game.player_max_hp += 10
			_game.player_hp = mini(_game.player_hp + 10, _game.player_max_hp)
			_game._finish_boss_reward(overlay)
		"gold":
			_game.gold += 25
			_game._finish_boss_reward(overlay)
		"relic":
			if _game.settings_panel == overlay: _game.settings_panel = null
			overlay.queue_free()
			_game._show_relic_choice()
		"upgrade":
			if _game.settings_panel == overlay: _game.settings_panel = null
			overlay.queue_free()
			_game.show_card_chooser("Выберите карту для улучшения", true, func(cname: String) -> void:
				_game._deck_replace(cname, _game.upgrade_card(cname))
				_game.quest_counters["upgrades"] = int(_game.quest_counters.get("upgrades", 0)) + 1
				_game.save_run_file(); _game.show_map())

func _finish_boss_reward(overlay: Control) -> void:
	if _game.settings_panel == overlay: _game.settings_panel = null
	overlay.queue_free()
	_game.save_run_file()
	_game.show_map()

func _show_boss_instant_rewards() -> void:
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_game._activate_battle_modal(overlay, "BossInstantRewardModal")
	overlay.set_meta("escape_action", Callable(self, "_finish_boss_reward").bind(overlay))
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.68)
	var title = Label.new()
	title.text = "ВЫБЕРИ НАГРАДУ"
	title.position = Vector2(420, 82)
	title.size = Vector2(1080, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("e5d1ff"))
	title.add_theme_color_override("font_outline_color", Color("080914"))
	title.add_theme_constant_override("outline_size", 5)
	overlay.add_child(title)
	var subtitle = Label.new()
	subtitle.text = "Победа над хранителем принесла тебе право на один дар."
	subtitle.position = Vector2(440, 144)
	subtitle.size = Vector2(1040, 30)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color("d0c9df"))
	overlay.add_child(subtitle)

	var icons = [
		_game.pixel_texture(_game.ICON_MAPS["heart"], {"X": Color("5ec27a")}),
		_game.pixel_texture(_game.COIN_MAP, {"X": Color("d8a83a")}),
		_game._relic_art_texture("Кристалл Бездны", "epic"),
		_game.pixel_texture(_game.ICON_MAPS["sword"], {"X": Color("b45adf")})
	]
	var titles = ["ЖИЗНЕННАЯ СИЛА", "ЗОЛОТО", "РЕЛИКВИЯ", "МАСТЕРСТВО"]
	var descs = ["+10 к максимальному HP и столько же к текущему.", "+25 Я-коинов для покупок в следующем магазине.", "Выбрать одну реликвию из предложенных.", "Улучшить одну карту из своей колоды."]
	var accents: Array[Color] = [Color("5ec27a"), Color("d8a83a"), Color("b45adf"), Color("8b71d2")]
	var card_w = 250.0
	var card_h = 300.0
	var gap = 26.0
	var start_x = (_game.VW - (card_w * 4.0 + gap * 3.0)) * 0.5
	for i in 4:
		var reward_btn = _game._make_visual_choice_button(overlay, Vector2(start_x + i * (card_w + gap), 320), Vector2(card_w, card_h), titles[i], descs[i], icons[i], accents[i])
		reward_btn.pressed.connect(_game._apply_boss_instant_reward.bind(["hp", "gold", "relic", "upgrade"][i], overlay))
	var skip = Button.new()
	skip.text = "ПРОПУСТИТЬ"
	skip.position = Vector2(_game.VW / 2.0 - 130, 850)
	skip.size = Vector2(260, 50)
	skip.add_theme_font_size_override("font_size", 15)
	_game.style_button(skip, Color("666581"))
	skip.pressed.connect(func() -> void: _game._finish_boss_reward(overlay))
	overlay.add_child(skip)

func _show_relic_choice(is_elite_reward: bool = false) -> void:
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_game._activate_battle_modal(overlay, "EliteRelicChoiceModal" if is_elite_reward else "BossRelicChoiceModal")
	overlay.set_meta("escape_action", Callable(self, "_finish_boss_reward").bind(overlay))
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.68)
	var title = Label.new()
	title.text = "ВЫБЕРИ РЕЛИКВИЮ"
	title.position = Vector2(420, 90)
	title.size = Vector2(1080, 54)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 29)
	title.add_theme_color_override("font_color", Color("e8d4ff"))
	title.add_theme_color_override("font_outline_color", Color("080914"))
	title.add_theme_constant_override("outline_size", 5)
	overlay.add_child(title)
	var sub = Label.new()
	sub.text = "Элита оставила древний трофей. Выбери одну реликвию." if is_elite_reward else "Выбери один древний предмет для этого забега."
	sub.position = Vector2(440, 148)
	sub.size = Vector2(1040, 28)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color("cfc8df"))
	overlay.add_child(sub)

	var pool: Array = _game._architecture_modules["relic_fx"].reward_relic_pool()
	pool.shuffle()
	var offered = mini(3, pool.size())
	var card_w = 280.0
	var card_h = 360.0
	var gap = 52.0
	var total = offered * card_w + maxi(0, offered - 1) * gap
	var start_x = (_game.VW - total) * 0.5
	for i in offered:
		var rname: String = str(pool[i])
		var rdef: Dictionary = _game.RELICS[rname]
		var rarity = str(rdef.get("rarity", "common"))
		var accent: Color = _game.RARITY_COLORS.get(rarity, Color("b45adf"))
		var btn = _game._make_visual_choice_button(overlay, Vector2(start_x + i * (card_w + gap), 270), Vector2(card_w, card_h), rname, "%s\n\nРедкость: %s" % [str(rdef.get("desc", "")), str(_game.RARITY_NAMES.get(rarity, rarity.capitalize()))], _game._fit_ui_icon_texture(_game._relic_art_texture(rname, rarity), Vector2i(128, 128)), accent, false, rarity)
		btn.pressed.connect(func() -> void:
			if _game.settings_panel == overlay: _game.settings_panel = null
			overlay.queue_free()
			_game._show_relic_acquired(rname))
	if pool.is_empty():
		var empty = Label.new()
		empty.text = "Все известные реликвии уже собраны."
		empty.position = Vector2(520, 430)
		empty.size = Vector2(880, 60)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 22)
		empty.add_theme_color_override("font_color", Color("e0d4ef"))
		overlay.add_child(empty)
	var skip = Button.new()
	skip.text = "ПРОПУСТИТЬ"
	skip.position = Vector2(_game.VW / 2.0 - 130, 850)
	skip.size = Vector2(260, 50)
	skip.add_theme_font_size_override("font_size", 15)
	_game.style_button(skip, Color("666581"))
	skip.pressed.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
		_game.save_run_file()
		_game.show_map())
	overlay.add_child(skip)

func _relic_lore_for(rname: String) -> String:
	if _game.RELIC_LORE.has(rname): return str(_game.RELIC_LORE[rname])
	var lower = rname.to_lower()
	if lower.contains("кров") or lower.contains("жертв"):
		return "%s — запись из лазарета нижнего крыла. Замок берёт плату не за исцеление, а за память о боли." % rname
	if lower.contains("дракон") or lower.contains("пепел") or lower.contains("плам"):
		return "%s — трофей из кузни, где плавили чешую древних чудовищ. Его жар не гаснет даже под дождём из пепла." % rname
	if lower.contains("тень") or lower.contains("душ") or lower.contains("зерк"):
		return "%s — найдено в зеркальной галерее. Отражение владельца всегда запаздывает на один удар сердца." % rname
	if lower.contains("корон") or lower.contains("власт") or lower.contains("скипетр"):
		return "%s — знак прежнего правителя Замка Тысячелетия. Архив утверждает, что его хозяин никогда не сидел на троне добровольно." % rname
	if lower.contains("щит") or lower.contains("кам") or lower.contains("печать"):
		return "%s — защитная печать из обрушенного бастиона. На внутренней стороне выцарапаны имена тех, кто удерживал проход до рассвета." % rname
	if lower.contains("книг") or lower.contains("ключ") or lower.contains("компас"):
		return "%s — архивный инструмент смотрителей. Он помнит коридоры, которых больше нет на карте." % rname
	if lower.contains("монет") or lower.contains("золот") or lower.contains("жетон"):
		return "%s — плата за проход, которую один из торговцев отказался принять. С тех пор монета возвращается в карман тому, кто пытается её выбросить." % rname
	return "%s — реликвия из забытого этажа. В журнале экспедиции сказано, что предмет был оставлен не как награда, а как предупреждение следующему путнику." % rname

func _show_relic_acquired(rname: String, after_accept: Callable = Callable(), after_decline: Callable = Callable()) -> void:
	if not _game.RELICS.has(rname):
		_game.show_map()
		return
	if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer):
		_game.relic_discovery_layer.queue_free()
	_game.relic_discovery_layer = CanvasLayer.new()
	_game.relic_discovery_layer.name = "RelicDiscoveryLayer"
	_game.relic_discovery_layer.layer = 150
	_game.relic_discovery_layer.set_meta("after_decline", after_decline)
	_game.add_child(_game.relic_discovery_layer)
	_game.relic_discovery_layer.tree_exiting.connect(func() -> void: _game.call_deferred("_sync_modal_battle_overlay"))
	_game._sync_modal_battle_overlay()
	var root = Control.new()
	root.size = Vector2(_game.VW, _game.VH)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.relic_discovery_layer.add_child(root)
	_game._add_scene_backdrop(root, _game.EVENT_RUINS_ART, 0.62)
	var panel = Panel.new()
	panel.position = Vector2(_game.VW * 0.5 - 350.0, _game.VH * 0.5 - 325.0)
	panel.size = Vector2(700, 650)
	panel.clip_contents = true
	_game._style_fantasy_panel(panel, Color("111322", 0.97), Color("b18b5c"), 18)
	root.add_child(panel)
	var heading = Label.new()
	heading.text = "НОВАЯ РЕЛИКВИЯ"
	heading.position = Vector2(32, 24)
	heading.size = Vector2(636, 40)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color("f0d7a4"))
	panel.add_child(heading)
	var relic_def: Dictionary = _game.RELICS[rname]
	var rarity = str(relic_def.get("rarity", "common"))
	var accent: Color = _game.RARITY_COLORS.get(rarity, Color("b48a45"))
	var rarity_label = Label.new()
	rarity_label.text = str(_game.RARITY_NAMES.get(rarity, rarity)).to_upper()
	rarity_label.position = Vector2(32, 68)
	rarity_label.size = Vector2(636, 24)
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity_label.add_theme_font_size_override("font_size", 13)
	rarity_label.add_theme_color_override("font_color", accent)
	panel.add_child(rarity_label)
	var art_frame = Panel.new()
	art_frame.position = Vector2(237, 112)
	art_frame.size = Vector2(226, 226)
	_game._style_fantasy_panel(art_frame, Color("080b16"), accent.darkened(0.15), 14)
	panel.add_child(art_frame)
	var art = TextureRect.new()
	art.position = Vector2(18, 18)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture = _game._fit_ui_icon_texture(_game._relic_art_texture(rname, rarity), Vector2i(190, 190))
	art.size = Vector2(190, 190)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_frame.add_child(art)
	var name_label = Label.new()
	name_label.text = rname
	name_label.position = Vector2(36, 352)
	name_label.size = Vector2(628, 42)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.add_theme_color_override("font_color", accent.lightened(0.18))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.clip_text = true
	panel.add_child(name_label)
	var desc_scroll = ScrollContainer.new()
	desc_scroll.position = Vector2(48, 405)
	desc_scroll.size = Vector2(604, 130)
	desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desc_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	desc_scroll.clip_contents = true
	panel.add_child(desc_scroll)
	var desc = Label.new()
	desc.text = str(relic_def.get("desc", "")) + "\n\n" + _game._relic_lore_for(rname)
	var relic_desc_height = maxf(150.0, float(ceili(float(desc.text.length()) / 55.0) * 24.0))
	desc.custom_minimum_size = Vector2(580, relic_desc_height)
	desc.size = Vector2(580, relic_desc_height)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color("e4e0ef"))
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_scroll.add_child(desc)
	var accept = Button.new()
	accept.text = "ПРИНЯТЬ РЕЛИКВИЮ"
	accept.position = Vector2(190, 560)
	accept.size = Vector2(320, 56)
	accept.add_theme_font_size_override("font_size", 15)
	_game.style_button(accept, accent)
	accept.pressed.connect(func() -> void:
		if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer):
			_game.relic_discovery_layer.queue_free()
		_game.relic_discovery_layer = null
		_game._obtain_relic(rname)
		if _game.relics.size() >= 5: _game.unlock_achievement("relic_5")
		if _game.relics.size() >= 10: _game.unlock_achievement("relic_10")
		if _game.relics.size() >= _game.RELICS.keys().filter(func(r): return not bool(_game.RELICS[r].get("coop", false))).size(): _game.unlock_achievement("relic_20")
		_game.quest_counters["relic_count"] = _game.relics.size()
		_game.check_quests()
		_game.save_run_file()
		if after_accept.is_valid(): after_accept.call()
		else: _game.show_map())
	panel.add_child(accept)
	var decline = Button.new()
	decline.text = "ОТКЛОНИТЬ"
	decline.position = Vector2(370, 560)
	decline.size = Vector2(220, 56)
	decline.add_theme_font_size_override("font_size", 15)
	_game.style_button(decline, Color("776c91"))
	decline.pressed.connect(func() -> void:
		if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer):
			_game.relic_discovery_layer.queue_free()
		_game.relic_discovery_layer = null
		_game.save_run_file()
		if after_decline.is_valid(): after_decline.call()
		else: _game.show_map())
	panel.add_child(decline)
	accept.position = Vector2(90, 560)
	accept.size = Vector2(250, 56)
