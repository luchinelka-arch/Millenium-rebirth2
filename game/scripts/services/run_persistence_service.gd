extends "res://scripts/core/game_module_base.gd"

## Extracted persistence responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _restore_pending_quest_rewards() -> void:
	# Выполненные, но ещё не полученные награды переживают начало нового забега.
	for pending_value in _game.meta.get("pending_quest_rewards", []):
		var pending_id = str(pending_value)
		if _game.active_quests.has(pending_id): continue
		var restored = false
		for q in _game.QUESTS:
			if str(q.get("id", "")) == pending_id:
				_game.active_quests[pending_id] = {"progress":int(q.get("goal", 0)),"done":true,"claimed":false}
				restored = true
				break
		if not restored and pending_id.begins_with("cq_"):
			var npc_name = pending_id.substr(3)
			if _game.NPC_QUESTS.has(npc_name):
				var companion_def: Dictionary = _game.NPC_QUESTS[npc_name]
				_game.active_quests[pending_id] = {"progress":int(companion_def.get("target_floor", _game.MAX_FLOORS)),"done":true,"claimed":false}
				_game.companion_quests_done[npc_name] = true

func load_meta() -> void:
	if not FileAccess.file_exists(_game.META_PATH): return
	var f = FileAccess.open(_game.META_PATH, FileAccess.READ)
	if f == null: return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		for k in _game.meta.keys():
			if data.has(k): _game.meta[k] = data[k]
		_game.meta["boss_kills"] = int(_game.meta["boss_kills"])
		_game.meta["best_floor"] = int(_game.meta["best_floor"])
		_game.meta["runs"] = int(_game.meta["runs"])
		_game.meta["talent_points"] = int(_game.meta.get("talent_points", int(_game.meta["boss_kills"])))
		# Древо наследия больше не хранится в META_PATH: оно сбрасывается между забегами.
		# Старые сохранения могут не содержать новые поля энциклопедии и концовок.
		# Нормализуем их безопасно, не обращаясь напрямую к отсутствующим ключам.
		for key in ["achievements","talents","relics_seen","cards_seen","companions_seen","quests_done","pending_quest_rewards","enemies_seen","equip_seen"]:
			var saved_array: Variant = _game.meta.get(key, [])
			if not (saved_array is Array):
				_game.meta[key] = []
		if not (_game.meta.get("enemy_mutations_seen", {}) is Dictionary): _game.meta["enemy_mutations_seen"] = {}
		# V81: найденные реликвии со старыми названиями переводим на новые.
		var relic_fx_meta = _game._architecture_modules.get("relic_fx")
		if relic_fx_meta != null:
			_game.meta["relics_seen"] = relic_fx_meta.migrate_relic_names(_game.meta.get("relics_seen", []))
		_game.meta["ending_by_death"] = bool(_game.meta.get("ending_by_death", false))
		_game.meta["ending_floor"] = maxi(0, int(_game.meta.get("ending_floor", 0)))
		_game.meta["ending_curses"] = maxi(0, int(_game.meta.get("ending_curses", 0)))
func save_meta() -> void:
	var f = FileAccess.open(_game.META_PATH, FileAccess.WRITE)
	if f != null: f.store_string(JSON.stringify(_game.meta))
func has_achievement(id: String) -> bool: return id in _game.meta["achievements"]
func unlock_achievement(id: String) -> void:
	if not _game.ACHIEVEMENTS.has(id) or _game.has_achievement(id): return
	_game.meta["achievements"].append(id)
	_game.save_meta()
	# V86: некоторые достижения открывают облики Руни.
	var skins_hook = _game._architecture_modules.get("runi_skins")
	if skins_hook != null and skins_hook.has_method("on_achievement"):
		skins_hook.on_achievement(id)
	var hall_hook = _game._architecture_modules.get("hall")
	if hall_hook != null and hall_hook.has_method("on_achievement"):
		hall_hook.on_achievement(id)
	var notice: Variant = _game._architecture_modules.get("ui_notices")
	if notice != null: notice.show_banner(str(_game.ACHIEVEMENTS[id]["name"]), "ДОСТИЖЕНИЕ ПОЛУЧЕНО")
func _is_mid_battle_checkpoint() -> bool:
	# Не полагаемся на busy: он может быть true во время анимации вражеского хода.
	# Живые враги + видимая боевая панель означают, что бой ещё не завершён.
	if _game.player_race == "" or _game.enemies.is_empty():
		return false
	if _game.hand_box == null or not is_instance_valid(_game.hand_box) or not _game.hand_box.visible:
		return false
	if _game.end_btn == null or not is_instance_valid(_game.end_btn) or not _game.end_btn.visible:
		return false
	for enemy_state in _game.enemies:
		if enemy_state is Dictionary and int(enemy_state.get("hp", 0)) > 0:
			return true
	return false

## В кооперативе пишем в отдельный файл, чтобы не затереть одиночное сохранение.
func _path() -> String:
	return NetSession.COOP_SAVE_PATH if NetSession.in_run else _game.RUN_PATH
func save_run_file() -> void:
	var qser = {}
	# Кооп: бой из сохранения не продолжается, поэтому рука, сброс и «сожжённые» карты
	# сохраняются сразу в колоде — иначе у вернувшегося игрока рука окажется пустой.
	var save_deck: Array = _game.deck
	var save_hand: Array = _game.hand
	var save_discard: Array = _game.discard
	var save_exhaust: Array = _game.exhaust_pile
	if NetSession.in_run:
		save_deck = _game.deck + _game.hand + _game.discard + _game.exhaust_pile
		save_hand = []
		save_discard = []
		save_exhaust = []
	var resume_battle_checkpoint = _game._is_mid_battle_checkpoint()
	# Кооп: из середины боя не сохраняем — у двоих он разный. Остаётся прежнее сохранение, до боя.
	# Павший герой («призрак») прячет руку и кнопку хода, поэтому обычная проверка боя его не видит:
	# раньше именно так в файл попадал герой с 0 HP, и после загрузки он снова умирал без карт.
	if NetSession.in_run and (resume_battle_checkpoint or _coop_battle_in_progress()):
		return
	var battle_base_max_hp = int(_game._battle_baseline.get("max_hp", _game.player_max_hp)) if not _game._battle_baseline.is_empty() else _game.player_max_hp
	for k in _game.active_quests: qser[k] = _game.active_quests[k]
	var save_hp: int = _game.player_hp
	if NetSession.in_run and save_hp <= 0:
		# Павшего напарника в файл ставим на ноги: «пал» между боями в сохранении не хранится.
		save_hp = maxi(1, int(ceil(float(_game.player_max_hp) * 0.1)))
	var data = {"floor":_game.floor_num,"hp":save_hp,"max_hp":_game.player_max_hp,"gold":_game.gold,"max_energy":_game.max_energy,
		"deck":save_deck,"hand":save_hand,"discard":save_discard,"exhaust_pile":save_exhaust,"starter_deck_seeded":_game.starter_deck_seeded,
		"auto_upgrades":_game.auto_upgrades,
		"equipment":_game.equipment,"potions":_game.potions,"companions":_game.companions,"relics":_game.relics,
		"difficulty":_game.difficulty,"block":_game.player_block,"quests":qser,"quest_counters":_game.quest_counters, "run_stats":_game._architecture_modules["heritage"].snapshot(),
		"av_quests":_game.available_quests, "strength":_game.player_strength,"flat_dmg":_game.player_flat_dmg,"stone":_game.stone_armor,
		"regen":_game.player_regen,"lifesteal":_game.player_lifesteal,"thorns":_game.player_thorns,
		"atk_poison":_game.player_attack_poison,"atk_burn":_game.player_attack_burn,"freeze_chance":_game.player_freeze_chance,
		"energy_per_turn":_game.player_energy_per_turn,"draw_per_turn":_game.player_draw_per_turn,
		"dodge":_game.player_dodge,"crit":_game.player_crit_chance,"damage_cap":_game.player_damage_cap,"berserk":_game.player_berserk,
		"double_dmg":_game.player_double_dmg, "comp_quests":_game.companion_quests_done, "player_race":_game.player_race, "relics_static":_game.relics_static_done,
		"crown_kill_heal":_game.player_crown_kill_heal, "crown_first_card":_game.player_crown_first_card_free, "crown_first_lethal":_game.player_crown_first_lethal, "crown_revive":_game.player_crown_revive,
		"biome_map":_game.biome_map, "map_taken":_game.map_taken, "map_force_elite":_game.map_force_elite, "event_battle_active":_game.event_battle_active,
		"resume_battle":resume_battle_checkpoint, "battle_base_max_hp":battle_base_max_hp, "race_progress":_game.run_race_progress,
		"coop_run_id":(NetSession.run_id if NetSession.in_run else ""), "player_frozen":_game.player_frozen, "freeze_resist_turns":_game.player_freeze_resist_turns,
		"freeze_resist_pending":_game.player_freeze_resist_pending,
		"freeze_skip_turn_pending":_game.player_freeze_skip_turn_pending}
	# Кооп: пустую колоду у выбравшего расу в файл не пишем — иначе она затрёт хорошее сохранение.
	if NetSession.in_run and (NetSession.resume_pending or NetSession.run_id.is_empty() or _game.player_race == "" or save_deck.is_empty()):
		push_warning("Кооп: колода пуста, сохранение пропущено, чтобы не затереть прежнее.")
		return
	_write_json_safely(_path(), JSON.stringify(data))

## Бой в коопе идёт, даже если рука спрятана (павший герой) или бой общий и уже начался.
func _coop_battle_in_progress() -> bool:
	var cb: Node = NetSession.battle()
	if cb != null and bool(cb.get("_in_battle")):
		return true
	if _game.player_race != "" and int(_game.player_hp) <= 0 and not _game.enemies.is_empty():
		return true
	return false

## Запись через временный файл и резервную копию: обрыв посреди записи не оставит битый файл.
func _write_json_safely(path: String, text: String) -> bool:
	var tmp: String = path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		f = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return false
		f.store_string(text)
		f.close()
		return true
	f.store_string(text)
	f.close()
	var check := FileAccess.open(tmp, FileAccess.READ)
	var ok: bool = check != null and JSON.parse_string(check.get_as_text()) is Dictionary
	if check != null:
		check.close()
	if not ok:
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK

## Читает файл сохранения; если основной повреждён или пуст, берёт резервную копию.
func _read_save_dict(path: String) -> Variant:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var rf := FileAccess.open(candidate, FileAccess.READ)
		if rf == null:
			continue
		var parsed: Variant = JSON.parse_string(rf.get_as_text())
		rf.close()
		if parsed is Dictionary:
			return parsed
	return null

func _coop_cards(snapshot: Dictionary) -> Array:
	var out: Array = []
	for key in ["deck", "hand", "discard", "exhaust_pile"]:
		var pile: Variant = snapshot.get(key, [])
		if not (pile is Array): continue
		for c in pile:
			if c is String and not c.strip_edges().is_empty(): out.append(c.strip_edges())
	return out

func load_run_file() -> bool:
	_game.run_finished = false
	var data: Variant = _read_save_dict(_path())
	if not (data is Dictionary): return false
	if NetSession.in_run:
		if NetSession.run_id == "" or data.get("coop_run_id", "") != NetSession.run_id: return false
		var recovered := _coop_cards(data)
		if recovered.is_empty():
			var backup: Variant = _read_save_dict(_path() + ".bak")
			if backup is Dictionary and backup.get("coop_run_id", "") == NetSession.run_id and backup.get("player_race", "") == data.get("player_race", ""):
				recovered = _coop_cards(backup)
		data["deck"] = recovered
		for key in ["hand", "discard", "exhaust_pile"]: data[key] = []
	_game.floor_num = int(data.get("floor", 1))
	_game.player_hp = int(data.get("hp", 40))
	_game.player_max_hp = int(data.get("max_hp", 40))
	_game.player_block = int(data.get("block", 0))
	_game.gold = int(data.get("gold", 0))
	_game.max_energy = int(data.get("max_energy", 3))
	_game.difficulty = float(data.get("difficulty", 1.0))
	_game.player_strength = int(data.get("strength", 0))
	_game.player_flat_dmg = int(data.get("flat_dmg", 0))
	_game.stone_armor = int(data.get("stone", 0))
	_game.player_regen = int(data.get("regen", 0))
	_game.player_lifesteal = int(data.get("lifesteal", 0))
	_game.player_thorns = int(data.get("thorns", 0))
	_game.player_attack_poison = int(data.get("atk_poison", 0))
	_game.player_attack_burn = int(data.get("atk_burn", 0))
	_game.player_freeze_chance = float(data.get("freeze_chance", 0.0))
	_game.player_frozen = clampi(int(data.get("player_frozen", 0)), 0, 1)
	_game.player_freeze_resist_turns = clampi(int(data.get("freeze_resist_turns", 0)), 0, _game.FREEZE_RESISTANCE_TURNS)
	_game.player_freeze_resist_pending = bool(data.get("freeze_resist_pending", false))
	_game.player_freeze_skip_turn_pending = bool(data.get("freeze_skip_turn_pending", false))
	_game.player_energy_per_turn = int(data.get("energy_per_turn", 0))
	_game.player_draw_per_turn = int(data.get("draw_per_turn", 0))
	_game.player_dodge = float(data.get("dodge", 0.0))
	_game.player_crit_chance = float(data.get("crit", 0.0))
	_game.player_damage_cap = int(data.get("damage_cap", 0))
	_game.player_berserk = float(data.get("berserk", 0.0))
	_game.player_double_dmg = bool(data.get("double_dmg", false))
	_game.player_crown_kill_heal = int(data.get("crown_kill_heal", 0))
	_game.player_crown_first_card_free = bool(data.get("crown_first_card", false))
	_game.player_crown_first_lethal = bool(data.get("crown_first_lethal", false))
	_game.player_crown_revive = bool(data.get("crown_revive", false))
	_game.map_force_elite = bool(data.get("map_force_elite", false))
	_game.event_battle_active = bool(data.get("event_battle_active", false))
	_game.resume_battle_on_continue = bool(data.get("resume_battle", false))
	_game._resume_battle_baseline_pending = _game.resume_battle_on_continue
	_game._resume_battle_base_max_hp = maxi(1, int(data.get("battle_base_max_hp", _game.player_max_hp)))
	_game.player_race = str(data.get("player_race", ""))
	_game.run_race_progress = {}
	var saved_race_progress = data.get("race_progress", {})
	if saved_race_progress is Dictionary:
		for race_key in saved_race_progress:
			var race_entry = saved_race_progress[race_key]
			if race_entry is Dictionary:
				_game.run_race_progress[str(race_key)] = race_entry.duplicate(true)
	_game.deck = []; var dv = data.get("deck", [])
	if dv is Array:
		for c in dv:
			var card_name = str(c)
			if card_name == "Проклятие слаб.": card_name = "Проклятие слабости"
			_game.deck.append(card_name)
	_game.hand = _game._load_card_pile(data.get("hand", []))
	_game.discard = _game._load_card_pile(data.get("discard", []))
	_game.exhaust_pile = _game._load_card_pile(data.get("exhaust_pile", []))
	_game.starter_deck_seeded = bool(data.get("starter_deck_seeded", not (_game.deck + _game.hand + _game.discard + _game.exhaust_pile).is_empty()))
	_game.auto_upgrades.clear()
	var saved_auto_upgrades = data.get("auto_upgrades", {})
	if saved_auto_upgrades is Dictionary:
		for upgrade_name in saved_auto_upgrades:
			var upgrade_values = saved_auto_upgrades[upgrade_name]
			if upgrade_values is Dictionary:
				_game.auto_upgrades[str(upgrade_name)] = upgrade_values.duplicate(true)
	_game.equipment = {}; var eq = data.get("equipment", {})
	if eq is Dictionary:
		for k in eq:
			var loaded_item = str(eq[k])
			if loaded_item == "Абсолютная защита": loaded_item = "Доспех абсолютной защиты"
			elif loaded_item == "Кольцо огня": loaded_item = "Перстень огня"
			elif loaded_item == "Сердце бездны": loaded_item = "Амулет Сердце бездны"
			if _game.EQUIP_DEFS.has(loaded_item): _game.equipment[str(k)] = loaded_item
	_game.potions = []; var pv = data.get("potions", [])
	if pv is Array:
		for p in pv: _game.potions.append(str(p))
	_game.companions = []; var cv = data.get("companions", [])
	if cv is Array:
		for n in cv: _game.companions.append(str(n))
	_game.relics = []; var rv = data.get("relics", [])
	if rv is Array:
		# V81: старые реликвии переименованы/объединены — переводим их на новые названия.
		for r in _game._architecture_modules["relic_fx"].migrate_relic_names(rv): _game.relics.append(str(r))
	_game.relics_static_done = []
	var rsv = data.get("relics_static", [])
	var migrated_static: Array = _game._architecture_modules["relic_fx"].migrate_relic_names(rsv) if rsv is Array else []
	for rk in migrated_static:
		if str(rk) in _game.relics: _game.relics_static_done.append(str(rk))
	for r in _game.relics: _game._relic_static_apply(str(r))
	_game.active_quests = {}; var qv = data.get("quests", {})
	if qv is Dictionary:
		for k in qv: _game.active_quests[str(k)] = qv[k]
	_game.available_quests = []; var avq = data.get("av_quests", [])
	if avq is Array:
		for a in avq:
			var loaded_qid = str(a)
			if not loaded_qid in _game.meta["quests_done"] and not _game.active_quests.has(loaded_qid): _game.available_quests.append(loaded_qid)
	else:
		for q in _game.QUESTS:
			var fallback_qid = str(q["id"])
			if not fallback_qid in _game.meta["quests_done"] and not _game.active_quests.has(fallback_qid): _game.available_quests.append(fallback_qid)
	_game.companion_quests_done = {}; var cq = data.get("comp_quests", {})
	if cq is Dictionary:
		for k in cq: _game.companion_quests_done[str(k)] = bool(cq[k])
	_game._restore_pending_quest_rewards()
	var bm = data.get("biome_map", {})
	if bm is Dictionary and bm.has("tiers") and not (bm["tiers"] is Array and (bm["tiers"] as Array).is_empty()):
		_game.biome_map = {
			"biome": int(bm.get("biome", -1)),
			"tiers": [],
			"edges": [],
			"layout_x": bm.get("layout_x", []),
			"layout_y": bm.get("layout_y", []),
			"layout_version": int(bm.get("layout_version", 0))
		}
		for t in bm.get("tiers", []): _game.biome_map["tiers"].append(t)
		for e in bm.get("edges", []): _game.biome_map["edges"].append(e)
	_game.map_taken = []; var mt = data.get("map_taken", [])
	if mt is Array:
		for v in mt: _game.map_taken.append(int(v))
	if _game.map_taken.size() < 4: _game.map_taken = [-1, -1, -1, -1, -1, -1, -1, -1, -1]
	var qc = data.get("quest_counters", {})
	if qc is Dictionary:
		for k in qc:
			if _game.quest_counters.has(k): _game.quest_counters[k] = int(qc[k])
	_game._architecture_modules["heritage"].restore_run(data.get("run_stats", {}))
	if NetSession.in_run and not NetSession.is_host():
		# карту и пройденные узлы гостю отдаёт хозяин: так они гарантированно совпадают
		_game.biome_map = {"biome": -1, "tiers": [], "edges": []}
	if NetSession.in_run:
		# Кооп: герой с 0 HP из старого сохранения встаёт с 10% здоровья, иначе он снова «умирал» без карт.
		if _game.player_hp <= 0:
			_game.player_hp = maxi(1, int(ceil(float(_game.player_max_hp) * 0.1)))
		var cb_load: Node = NetSession.battle()
		if cb_load != null:
			cb_load.reset()
		# Кооп: начинаем с карты, все карты — в колоде.
		for pile in [_game.hand, _game.discard, _game.exhaust_pile]:
			for c in pile: _game.deck.append(c)
		_game.hand.clear(); _game.discard.clear(); _game.exhaust_pile.clear()
		_game.deck.shuffle()
		if _game.deck.is_empty() and _game.player_race != "":
			_game.starter_deck_seeded = false
	var starter_deck_was_repaired = _game._ensure_race_starter_deck_integrity()
	if _game.player_race != "":
		_game._ensure_race_progress(_game.player_race)
		_game.save_meta()
	if starter_deck_was_repaired:
		push_warning("Старое сохранение не содержало карт. Стартовая колода расы '%s' восстановлена." % _game.player_race)
		_game.save_run_file()
	_game.refresh_hero_look()
	return true
func delete_save_file() -> void:
	if FileAccess.file_exists(_path()): DirAccess.remove_absolute(_path())
	if FileAccess.file_exists(_path() + ".bak"): DirAccess.remove_absolute(_path() + ".bak")
# ============================ UI ============================
