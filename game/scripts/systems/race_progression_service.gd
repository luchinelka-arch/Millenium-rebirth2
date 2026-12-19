extends "res://scripts/core/game_module_base.gd"

## Extracted race responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _curse_card_pool() -> Array[String]:
	var pool: Array[String] = []
	for card_name in _game.CARDS.keys():
		if bool(_game.CARDS[card_name].get("curse", false)):
			pool.append(str(card_name))
	return pool

func _heritage_owner_for_card(card_name: String) -> String:
	var normalized_name = card_name.trim_suffix("+")
	for heritage_name in _game.HERITAGE_CARD_SETS.keys():
		var heritage_cards: Array = _game.HERITAGE_CARD_SETS[heritage_name]
		if normalized_name in heritage_cards:
			return str(heritage_name)
	return str(_game.HERITAGE_EXTRA_CARD_OWNERS.get(normalized_name, ""))

func _card_allowed_for_selected_heritage(card_name: String) -> bool:
	# Любая карта с владельцем наследия доступна только соответствующей расе.
	# Стартовые наборы остаются отдельными и содержат ровно пять карт.
	var base_card: String = card_name.trim_suffix("+")
	if _game.CARDS.has(base_card) and bool(_game.CARDS[base_card].get("coop", false)) and not NetSession.coop_active():
		return false
	var owner = _game._heritage_owner_for_card(card_name)
	var hall_card: Variant = _game._architecture_modules.get("hall")
	# Испытание: все карты его архетипов всегда доступны, даже если они «принадлежат» другому наследию.
	if hall_card != null and hall_card.trial_owns_card(card_name):
		return true
	if hall_card != null and not hall_card.card_unlocked(card_name): return false
	if hall_card != null and not hall_card.trial_card_allowed(card_name): return false
	if owner.is_empty() or _game.player_race == "":
		return true
	return _game._race_heritage(_game.player_race) == owner
func _race_heritage(rname: String) -> String:
	# Every playable race has an explicit entry. Empty means an invalid/legacy value,
	# never a silent classification as human heritage.
	var mapped = _game.RaceHeritageRegistry.heritage_for(rname)
	if not mapped.is_empty():
		return mapped
	push_warning("Race heritage registry has no entry for '%s'; using legacy compatibility branch." % rname)
	return "Кровь людей"

func _heritage_branch_summary(heritage: String, index: int) -> String:
	if not _game.RACE_TREES.has(heritage): return ""
	var branches: Array = _game.RACE_TREES[heritage]["branches"]
	if index < 0 or index >= branches.size(): return ""
	return str(branches[index].get("subtitle", ""))

func _race_progress_data(rname: String) -> Dictionary:
	var progress: Dictionary = _game.run_race_progress.get(rname, {})
	if progress.is_empty():
		return {"points":0,"spent":0,"talents":[],"crown":false}
	var owned: Array = progress.get("talents", [])
	if not (owned is Array): owned = []
	return {"points":int(progress.get("points", 0)),"spent":int(progress.get("spent", 0)),"talents":owned.duplicate(),"crown":bool(progress.get("crown", false))}

func _store_race_progress(rname: String, progress: Dictionary) -> void:
	if rname.strip_edges().is_empty(): return
	_game.run_race_progress[rname] = progress.duplicate(true)

func _ensure_race_progress(rname: String) -> Dictionary:
	if rname.strip_edges().is_empty():
		return {"points":0,"spent":0,"talents":[],"crown":false}
	var progress: Dictionary = _game.run_race_progress.get(rname, {})
	if progress.is_empty():
		progress = {"points":0,"spent":0,"talents":[],"crown":false}
	else:
		if not (progress.get("talents", []) is Array): progress["talents"] = []
		progress["points"] = int(progress.get("points", 0))
		progress["spent"] = int(progress.get("spent", 0))
		progress["crown"] = bool(progress.get("crown", false))
	_game.run_race_progress[rname] = progress
	return progress

func _talent_is_combat() -> bool:
	for e in _game.enemies:
		if int(e.get("hp", 0)) > 0: return true
	return false

func _race_crown_cost(rname: String) -> int:
	var rarity = str(_game.RACES.get(rname, {}).get("rarity", "common"))
	match rarity:
		"rare": return 5
		"epic": return 6
		"legendary": return 8
		_: return 3 # common и uncommon

func _race_crown_definition(rname: String) -> Dictionary:
	var lower = rname.to_lower()
	if lower.contains("вампир"):
		return {"name":"Кровавая корона","desc":"Каждая атака лечит на 2 HP. Убийство врага восстанавливает ещё 5 HP.","eff":{"lifesteal":2,"kill_heal":5}}
	if lower.contains("голем"):
		return {"name":"Сердце голема","desc":"Первый смертельный удар в каждом бою оставляет тебе 1 HP.","eff":{"first_lethal":true}}
	if lower.contains("фея"):
		return {"name":"Коронный полёт","desc":"Первая сыгранная карта каждого боя бесплатна.","eff":{"first_card_free":true}}
	if lower.contains("павший ангел") or lower.contains("феникс"):
		return {"name":"Возрождение феникса","desc":"Один раз за бой после смертельного удара возвращаешься с 30% HP.","eff":{"revive":true}}
	var race_eff: Dictionary = _game.RACES.get(rname, {}).get("eff", {})
	var eff: Dictionary = {}
	var desc_parts: Array = []
	# Обычные короны усиливают набор характеристик именно выбранной расы,
	# а не выдают всем расам один и тот же талант наследия.
	if race_eff.has("atk_poison"):
		var poison_gain = maxi(1, int(race_eff["atk_poison"]))
		eff["atk_poison"] = poison_gain
		desc_parts.append("ещё %d яда от атак" % poison_gain)
	if race_eff.has("atk_burn"):
		var burn_gain = maxi(1, int(race_eff["atk_burn"]))
		eff["atk_burn"] = burn_gain
		desc_parts.append("ещё %d поджога от атак" % burn_gain)
	if race_eff.has("lifesteal"):
		eff["lifesteal"] = maxi(1, int(race_eff["lifesteal"]))
		desc_parts.append("+%d HP за попадание" % int(eff["lifesteal"]))
	if race_eff.has("regen"):
		eff["regen"] = maxi(1, int(race_eff["regen"]))
		desc_parts.append("+%d HP в начале хода" % int(eff["regen"]))
	if race_eff.has("crit"):
		eff["crit"] = maxf(0.08, float(race_eff["crit"]))
		desc_parts.append("+%d%% к криту" % int(round(float(eff["crit"]) * 100.0)))
	if race_eff.has("dodge"):
		eff["dodge"] = maxf(0.08, float(race_eff["dodge"]))
		desc_parts.append("+%d%% уклонения" % int(round(float(eff["dodge"]) * 100.0)))
	if race_eff.has("thorns"):
		eff["thorns"] = maxi(2, int(race_eff["thorns"]) * 2)
		desc_parts.append("+%d шипов" % int(eff["thorns"]))
	if race_eff.has("flat_dmg"):
		eff["flat_dmg"] = maxi(2, int(race_eff["flat_dmg"]) + 2)
		desc_parts.append("+%d к урону" % int(eff["flat_dmg"]))
	if race_eff.has("max_hp"):
		eff["max_hp"] = 12 if int(race_eff["max_hp"]) >= 0 else 8
		desc_parts.append("+%d к максимальному HP" % int(eff["max_hp"]))
	if race_eff.has("freeze_chance"):
		eff["freeze"] = maxf(0.10, float(race_eff["freeze_chance"]))
		desc_parts.append("+%d%% шанса заморозки" % int(round(float(eff["freeze"]) * 100.0)))
	if race_eff.has("energy_per_turn"):
		eff["energy_turn"] = 1
		desc_parts.append("+1 энергия каждый ход")
	if race_eff.has("draw_per_turn"):
		eff["draw"] = 1
		desc_parts.append("+1 карта добора каждый ход")
	if race_eff.has("max_energy"):
		eff["max_energy"] = 1
		desc_parts.append("+1 к максимальной энергии")
	if race_eff.has("gold"):
		eff["gold"] = int(race_eff["gold"])
		desc_parts.append("+%d Я-коинов" % int(eff["gold"]))
	if race_eff.has("potion"):
		eff["potion"] = maxi(1, int(race_eff["potion"]))
		desc_parts.append("+%d зелье(я)" % int(eff["potion"]))
	if race_eff.has("damage_cap"):
		eff["damage_cap"] = maxi(8, int(race_eff["damage_cap"]) - 5)
		desc_parts.append("получаемый удар ограничен %d HP" % int(eff["damage_cap"]))
	if race_eff.has("double_dmg"):
		eff["flat_dmg"] = int(eff.get("flat_dmg", 0)) + 3
		desc_parts.append("+3 к урону атак")
	if race_eff.has("potion") and desc_parts.is_empty():
		eff["heal"] = 10
		desc_parts.append("восстановление 10 HP при покупке")
	if desc_parts.is_empty():
		match _game._race_heritage(rname):
			"Наследие эльфов": eff = {"dodge":0.10}; desc_parts.append("+10% уклонения")
			"Наследие ночи": eff = {"regen":2}; desc_parts.append("+2 HP в начале каждого хода")
			"Наследие гор": eff = {"stone":5}; desc_parts.append("+5 блоков в начале хода")
			"Наследие орды": eff = {"flat_dmg":3}; desc_parts.append("+3 к урону атак")
			"Наследие драконов": eff = {"atk_burn":2}; desc_parts.append("+2 поджога от атак")
			_: eff = {"max_hp":10}; desc_parts.append("+10 к максимальному HP")
	return {"name":"Корона: %s" % rname,"desc":"Усиливает твою расовую особенность: " + ", ".join(desc_parts) + ".","eff":eff}

func _apply_race_talent_effect(eff: Dictionary) -> void:
	# Поддерживаемые ключи перечислены явно; новое неизвестное свойство не теряется молча.
	var known_keys = ["max_hp", "heal", "flat_dmg", "crit", "dodge", "atk_poison", "atk_burn", "attack_poison", "attack_burn", "lifesteal", "regen", "draw", "draw_per_turn", "energy_turn", "energy_per_turn", "max_energy", "stone", "thorns", "spikes", "damage_cap", "freeze", "freeze_chance", "gold", "potion", "kill_heal", "first_card_free", "first_lethal", "revive"]
	if eff.has("max_hp"):
		var hp_gain = int(eff["max_hp"])
		_game.player_max_hp = maxi(1, _game.player_max_hp + hp_gain)
		if hp_gain > 0: _game.player_hp = mini(_game.player_hp + hp_gain, _game.player_max_hp)
		else: _game.player_hp = mini(_game.player_hp, _game.player_max_hp)
	if eff.has("heal"): _game.player_hp = mini(_game.player_hp + int(eff["heal"]), _game.player_max_hp)
	if eff.has("flat_dmg"): _game.player_flat_dmg += int(eff["flat_dmg"])
	if eff.has("crit"): _game.player_crit_chance = clampf(_game.player_crit_chance + float(eff["crit"]), 0.0, 0.75)
	if eff.has("dodge"): _game.player_dodge = clampf(_game.player_dodge + float(eff["dodge"]), 0.0, 0.6)
	if eff.has("atk_poison"): _game.player_attack_poison += int(eff["atk_poison"])
	if eff.has("attack_poison"): _game.player_attack_poison += int(eff["attack_poison"])
	if eff.has("atk_burn"): _game.player_attack_burn += int(eff["atk_burn"])
	if eff.has("attack_burn"): _game.player_attack_burn += int(eff["attack_burn"])
	if eff.has("lifesteal"): _game.player_lifesteal += int(eff["lifesteal"])
	if eff.has("regen"): _game.player_regen += int(eff["regen"])
	if eff.has("draw"): _game.player_draw_per_turn += int(eff["draw"])
	if eff.has("draw_per_turn"): _game.player_draw_per_turn += int(eff["draw_per_turn"])
	if eff.has("energy_turn"): _game.player_energy_per_turn += int(eff["energy_turn"])
	if eff.has("energy_per_turn"): _game.player_energy_per_turn += int(eff["energy_per_turn"])
	if eff.has("max_energy"):
		var energy_gain = int(eff["max_energy"])
		_game.max_energy = mini(_game.max_energy + energy_gain, 10)
		_game.energy = mini(_game.energy + energy_gain, _game.max_energy + _game.player_energy_per_turn)
	if eff.has("stone"): _game.stone_armor += int(eff["stone"])
	if eff.has("thorns"): _game.player_thorns += int(eff["thorns"])
	if eff.has("spikes"): _game.player_thorns += int(eff["spikes"])
	if eff.has("damage_cap"):
		var cap = int(eff["damage_cap"])
		_game.player_damage_cap = cap if _game.player_damage_cap <= 0 else mini(_game.player_damage_cap, cap)
	if eff.has("freeze"): _game.player_freeze_chance += float(eff["freeze"])
	if eff.has("freeze_chance"): _game.player_freeze_chance += float(eff["freeze_chance"])
	if eff.has("gold"): _game.gold = maxi(0, _game.gold + int(eff["gold"]))
	if eff.has("potion"):
		for potion_i in maxi(1, int(eff["potion"])):
			if _game.potions.size() >= _game.MAX_POTIONS: break
			var potion_names: Array = _game._architecture_modules["relic_fx"].reward_potion_pool()
			if not potion_names.is_empty(): _game.potions.append(str(potion_names[randi() % potion_names.size()]))
	for key in eff.keys():
		if not str(key) in known_keys:
			push_warning("Неизвестный эффект расового таланта '%s' со значением '%s' для расы '%s'." % [str(key), str(eff[key]), _game.player_race])

func _apply_race_crown_effect() -> void:
	var crown: Dictionary = _game._race_crown_definition(_game.player_race)
	var eff: Dictionary = crown.get("eff", {})
	if eff.has("kill_heal"): _game.player_crown_kill_heal = int(eff["kill_heal"])
	if eff.has("first_card_free"): _game.player_crown_first_card_free = true
	if eff.has("first_lethal"): _game.player_crown_first_lethal = true
	if eff.has("revive"): _game.player_crown_revive = true
	_game._apply_race_talent_effect(eff)

func _try_race_crown_survival() -> bool:
	if _game.player_hp > 0: return false
	# Голем переживает первый смертельный удар в каждом бою с 1 HP.
	if _game.player_crown_first_lethal and not _game.race_crown_guard_used:
		_game.race_crown_guard_used = true
		_game.player_hp = 1
		_game.float_text(_game.player_visual.position + Vector2(-50, -160), "Каменное сердце: 1 HP", Color(0.75, 0.78, 0.88))
		_game.update_ui()
		return true
	# Корона павшего ангела/феникса возвращает героя один раз за бой.
	if _game.player_crown_revive and not _game.race_crown_revive_used:
		_game.race_crown_revive_used = true
		_game.player_hp = maxi(1, int(ceil(float(_game.player_max_hp) * 0.30)))
		_game.float_text(_game.player_visual.position + Vector2(-50, -160), "Возрождение: %d HP" % _game.player_hp, Color(1.0, 0.78, 0.45))
		_game.update_ui()
		return true
	return _game._architecture_modules["heritage"].try_revive()

func _apply_saved_race_progress() -> void:
	if _game.player_race == "": return
	var heritage = _game._race_heritage(_game.player_race)
	if not _game.RACE_TREES.has(heritage): return
	var progress = _game._ensure_race_progress(_game.player_race)
	var owned: Array = progress.get("talents", [])
	for branch in _game.RACE_TREES[heritage]["branches"]:
		for talent in branch["tiers"]:
			if str(talent["id"]) in owned:
				_game._apply_race_talent_effect(talent.get("eff", {}))
	if bool(progress.get("crown", false)):
		_game._apply_race_crown_effect()

func _grant_race_talent_points(amount: int, reason: String) -> void:
	if _game.player_race == "" or amount <= 0: return
	# Очки внутри забега больше не копятся: награда идёт в «Эхо предков» по итогам забега.
	_game._architecture_modules["heritage"].grant_bonus(amount, reason)
	return
	var progress = _game._ensure_race_progress(_game.player_race)
	progress["points"] = int(progress.get("points", 0)) + amount
	_game._store_race_progress(_game.player_race, progress)
	_game.save_run_file()
	if amount == 1:
		_game._show_dialogue("Получено очко наследия: %s · %s" % [_game.player_race, reason], 2.8, Color(0.85, 0.55, 1.0))
	_game.update_ui()

func _heritage_all_talents_bought() -> bool:
	if _game.player_race == "": return false
	var heritage = _game._race_heritage(_game.player_race)
	var progress = _game._ensure_race_progress(_game.player_race)
	var owned: Array = progress.get("talents", [])
	for branch in _game.RACE_TREES[heritage]["branches"]:
		for talent in branch["tiers"]:
			if not str(talent["id"]) in owned: return false
	return true

func _talent_art_texture(talent: Dictionary) -> Texture2D:
	var talent_id = str(talent.get("id", ""))
	var branch_key = "common"
	if talent_id.contains("_attack_"):
		branch_key = "attack"
	elif talent_id.contains("_defense_"):
		branch_key = "defense"
	var parts = talent_id.split("_")
	var tier = 1
	if not parts.is_empty():
		tier = clampi(int(parts[parts.size() - 1]) if str(parts[parts.size() - 1]).is_valid_int() else 1, 1, 4)
	var asset_path = "res://assets/talents/%s_%d.png" % [branch_key, tier]
	if _game.visual_texture_cache.has(asset_path):
		return _game.visual_texture_cache[asset_path] as Texture2D
	var art: Texture2D = null
	if ResourceLoader.exists(asset_path):
		art = load(asset_path) as Texture2D
	if art == null:
		art = _game.make_game_icon_art(str(talent.get("name", talent_id)), "talent", _talent_branch_accent(talent), talent_id)
	if art != null:
		_game.visual_texture_cache[asset_path] = art
	return art

func _talent_branch_accent(talent: Dictionary) -> Color:
	var talent_id = str(talent.get("id", ""))
	if talent_id.contains("_attack_"):
		return Color("e85b68")
	if talent_id.contains("_defense_"):
		return Color("6bb4ed")
	return Color("b48aff")

func _show_race_talent_detail(talent: Dictionary) -> void:
	var display_race = _game.talent_tree_preview_race if _game.talent_tree_preview_mode else _game.player_race
	if display_race.is_empty(): return
	if not is_instance_valid(_game.talent_detail_icon) or not is_instance_valid(_game.talent_detail_purchase): return
	var heritage = _game._race_heritage(display_race)
	var tree: Dictionary = _game.RACE_TREES.get(heritage, {})
	if tree.is_empty(): return
	# Preview reads saved progress without creating or changing any state.
	var progress = _game._race_progress_data(display_race) if _game.talent_tree_preview_mode else _game._ensure_race_progress(display_race)
	var owned: Array = progress.get("talents", [])
	var tid = str(talent.get("id", ""))
	var is_owned = tid in owned
	var previous_ok = true
	var branch_label = "Наследие"
	var accent = Color("a78aff")
	for branch in tree["branches"]:
		var tiers: Array = branch["tiers"]
		for tier_i in tiers.size():
			if str(tiers[tier_i]["id"]) != tid: continue
			branch_label = str(branch["name"])
			accent = branch["color"]
			if tier_i > 0:
				previous_ok = str(tiers[tier_i - 1]["id"]) in owned
			break
	var cost = int(talent.get("cost", 0))
	var can_buy = not _game.talent_tree_preview_mode and not is_owned and previous_ok and int(progress["points"]) >= cost
	# The purchase action reads this exact selected id; update it whenever a node is inspected.
	_game.talent_detail_purchase.set_meta("talent_id", tid)
	_game.talent_detail_icon.texture = _game._talent_art_texture(talent)
	if _game.talent_detail_icon.texture == null:
		_game.talent_detail_icon.texture = _game.make_game_icon_art(str(talent.get("name", "Талант")), "talent", accent, tid)
	_game.talent_detail_name.text = str(talent.get("name", "Талант"))
	_game.talent_detail_desc.text = str(talent.get("desc", ""))
	if _game.talent_tree_preview_mode:
		_game.talent_detail_state.text = "%s · %s" % [branch_label, "Уже изучено в сохранённом прогрессе" if is_owned else "Предпросмотр до выбора расы"]
		_game.talent_detail_cost.text = "Стоимость после выбора: %d оч." % cost
		_game.talent_detail_purchase.text = "ДОСТУПНО ПОСЛЕ ВЫБОРА РАСЫ"
		_game.talent_detail_purchase.disabled = true
	else:
		_game.talent_detail_state.text = "%s · %s" % [branch_label, "Уже изучено" if is_owned else ("Цепочка открыта" if previous_ok else "Сначала изучи прошлый узел")]
		_game.talent_detail_cost.text = "Цена: %d очка" % cost
		_game.talent_detail_purchase.text = "Изучено" if is_owned else ("Изучить талант  [Enter]" if can_buy else ("Нужен предыдущий узел" if not previous_ok else "Не хватает очков"))
		_game.talent_detail_purchase.disabled = is_owned or not can_buy

func _buy_selected_race_talent() -> void:
	if _game.talent_tree_preview_mode: return
	if not is_instance_valid(_game.talent_detail_purchase): return
	_game._unlock_race_talent(str(_game.talent_detail_purchase.get_meta("talent_id", "")))

func _style_race_tree_scrollbar(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	var bar = scroll.get_v_scroll_bar() as VScrollBar
	if bar == null:
		return
	var track = StyleBoxFlat.new()
	track.bg_color = Color("21182f", 0.68)
	track.set_corner_radius_all(4)
	var grabber = StyleBoxFlat.new()
	grabber.bg_color = Color("80649f", 0.88)
	grabber.set_corner_radius_all(4)
	var grabber_hover = StyleBoxFlat.new()
	grabber_hover.bg_color = Color("b08bda", 0.96)
	grabber_hover.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grabber)
	bar.add_theme_stylebox_override("grabber_highlight", grabber_hover)
	bar.add_theme_stylebox_override("grabber_pressed", grabber_hover)
	bar.add_theme_constant_override("scrollbar_width", 5)

func show_talent_tree(race_override: String = "", read_only_preview: bool = false, preview_parent: Control = null) -> void:
	var display_race = race_override if read_only_preview else _game.player_race
	if display_race.is_empty() or not _game.RACES.has(display_race): return
	if not _game.RACE_TREES.has(_game._race_heritage(display_race)): return
	if not read_only_preview and _game.settings_panel and is_instance_valid(_game.settings_panel): return
	if read_only_preview and (preview_parent == null or not is_instance_valid(preview_parent)): return

	_game.talent_tree_preview_mode = read_only_preview
	_game.talent_tree_preview_race = display_race if read_only_preview else ""
	var heritage = _game._race_heritage(display_race)
	var tree: Dictionary = _game.RACE_TREES[heritage]
	var progress = _game._race_progress_data(display_race) if read_only_preview else _game._ensure_race_progress(display_race)
	var owned: Array = progress.get("talents", [])
	var in_combat = not read_only_preview and _game._talent_is_combat()
	var crown: Dictionary = _game._race_crown_definition(display_race)
	var crown_cost = _game._race_crown_cost(display_race)

	var restore_potion_hud = _game.potion_box != null and is_instance_valid(_game.potion_box) and _game.potion_box.visible
	var restore_potion_button = _game.potion_btn != null and is_instance_valid(_game.potion_btn) and _game.potion_btn.visible
	if not read_only_preview:
		if _game.settings_panel != null and is_instance_valid(_game.settings_panel):
			restore_potion_hud = bool(_game.settings_panel.get_meta("restore_potion_hud", restore_potion_hud))
			restore_potion_button = bool(_game.settings_panel.get_meta("restore_potion_button", restore_potion_button))
		if _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = false
		if _game.potion_btn != null and is_instance_valid(_game.potion_btn): _game.potion_btn.visible = false
	var dim = ColorRect.new()
	dim.name = "TalentTreeReadOnlyPreview" if read_only_preview else "TalentTreeModal"
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var tree_canvas: Control = dim
	if read_only_preview:
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Replace the visible race-selection controls with the same castle artwork,
		# rather than allowing the old labels and cards to ghost through the modal.
		dim.color = Color(0.0, 0.0, 0.0, 1.0)
		dim.z_index = 900
		dim.z_as_relative = false
		preview_parent.add_child(dim)
		_game.race_talent_preview_layer = dim
		var tree_backdrop = TextureRect.new()
		tree_backdrop.name = "TalentTreeCastleBackdrop"
		tree_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tree_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tree_backdrop.texture = _game.TALENT_TREE_BACKDROP_ART
		tree_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tree_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tree_backdrop.modulate = Color(0.56, 0.48, 0.72, 1.0)
		tree_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.add_child(tree_backdrop)
		var tree_backdrop_shade = ColorRect.new()
		tree_backdrop_shade.name = "TalentTreeBackdropShade"
		tree_backdrop_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tree_backdrop_shade.color = Color(0.008, 0.005, 0.024, 0.48)
		tree_backdrop_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.add_child(tree_backdrop_shade)
		# Keep one authored 1920x1080 composition and letterbox it at smaller resolutions.
		var design_canvas = Control.new()
		design_canvas.name = "TalentTreeDesignCanvas"
		design_canvas.size = Vector2(1920, 1080)
		dim.add_child(design_canvas)
		var viewport_size = preview_parent.get_viewport_rect().size
		if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
			viewport_size = Vector2(_game.VW, _game.VH)
		var preview_scale = minf(viewport_size.x / 1920.0, viewport_size.y / 1080.0)
		design_canvas.scale = Vector2.ONE * preview_scale
		design_canvas.position = Vector2((viewport_size.x - 1920.0 * preview_scale) * 0.5, (viewport_size.y - 1080.0 * preview_scale) * 0.5)
		tree_canvas = design_canvas
	else:
		dim.size = Vector2(_game.VW, _game.VH)
		dim.color = Color(0, 0, 0, 0)
		_game.add_child(dim)
		_game._add_scene_backdrop(dim, _game.EVENT_RUINS_ART, 0.68)
		_game.settings_panel = dim
		dim.set_meta("escape_closable", true)
		dim.set_meta("restore_potion_hud", restore_potion_hud)
		dim.set_meta("restore_potion_button", restore_potion_button)
	var panel = Panel.new()
	panel.name = "TalentTreeWindow"
	panel.clip_contents = true
	var tree_window_style = StyleBoxFlat.new()
	tree_window_style.bg_color = Color(0.010, 0.008, 0.025, 0.82)
	tree_window_style.border_color = Color("9d80c6", 0.68)
	tree_window_style.set_border_width_all(1)
	tree_window_style.set_corner_radius_all(8)
	tree_window_style.shadow_color = Color(0.0, 0.0, 0.015, 0.42)
	tree_window_style.shadow_size = 9
	panel.add_theme_stylebox_override("panel", tree_window_style)
	panel.position = Vector2(76, 36)
	panel.size = Vector2(1768, 1008)
	tree_canvas.add_child(panel)
	var panel_velvet = TextureRect.new()
	panel_velvet.name = "TalentTreeVelvetTexture"
	panel_velvet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_velvet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel_velvet.texture = _game.TALENT_TREE_DETAIL_SURFACE
	panel_velvet.stretch_mode = TextureRect.STRETCH_SCALE
	panel_velvet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	panel_velvet.modulate = Color(0.76, 0.70, 0.90, 0.18)
	panel_velvet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(panel_velvet)
	# Keep decoration subordinate to the content: one narrow, low-contrast divider.
	var top_filigree = TextureRect.new()
	top_filigree.name = "TalentTreeHeaderRule"
	top_filigree.position = Vector2(560, 57)
	top_filigree.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_filigree.texture = _game.TALENT_TREE_MINI_DIVIDER
	top_filigree.size = Vector2(650, 22)
	top_filigree.stretch_mode = TextureRect.STRETCH_SCALE
	top_filigree.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	top_filigree.modulate = Color(0.78, 0.68, 0.92, 0.38)
	top_filigree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(top_filigree)

	var title = Label.new()
	title.text = "ДРЕВО НАСЛЕДИЯ · %s" % heritage.to_upper()
	title.position = Vector2(350, 16)
	title.size = Vector2(1060, 36)
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("e4d4ff"))
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(title,"talents",Vector2(-43,0))
	panel.add_child(title)
	var status = Label.new()
	status.text = ("Раса: %s     Наследие: %s     ПРЕДПРОСМОТР ДО ВЫБОРА" % [display_race, heritage] if read_only_preview else "Раса: %s     Свободные очки: %d     Вложено: %d     Корона: %s" % [display_race, int(progress["points"]), int(progress["spent"]), "получена" if bool(progress["crown"]) else "не получена"])
	status.position = Vector2(350, 53)
	status.size = Vector2(1060, 24)
	status.add_theme_font_size_override("font_size", 14)
	status.add_theme_color_override("font_color", Color("b8c5e1"))
	panel.add_child(status)
	var note = Label.new()
	note.text = ("Карточки, описания и эффекты действующего дерева. Просмотр не тратит очки и не меняет прогресс." if read_only_preview else ("Покупай таланты по цепочке: следующий узел каждой ветки открывается после предыдущего." if not in_combat else "Таланты можно покупать прямо во время боя — их эффекты применяются немедленно."))
	note.position = Vector2(350, 80)
	note.size = Vector2(1060, 22)
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color("9ba8c7"))
	panel.add_child(note)

	# Левый профиль намеренно компактный: без второй рамки вокруг всей колонки.
	var side = Panel.new()
	side.name = "TalentTreeRaceProfile"
	side.position = Vector2(20, 136)
	side.size = Vector2(278, 748)
	var side_style = StyleBoxFlat.new()
	side_style.bg_color = Color(0.018, 0.012, 0.034, 0.48)
	side_style.border_color = Color("8f78ae", 0.28)
	side_style.set_border_width_all(1)
	side_style.set_corner_radius_all(7)
	side.add_theme_stylebox_override("panel", side_style)
	panel.add_child(side)
	var portrait = TextureRect.new()
	portrait.name = "TalentTreeRacePortrait"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.texture = _game._race_art_texture(display_race)
	portrait.custom_minimum_size = Vector2.ZERO
	portrait.position = Vector2(14, 14)
	portrait.size = Vector2(250, 518)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(portrait)
	portrait.position = Vector2(14, 14)
	portrait.size = Vector2(250, 518)
	var portrait_vignette = TextureRect.new()
	portrait_vignette.name = "TalentTreePortraitVignette"
	portrait_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_vignette.texture = _game.TALENT_TREE_PORTRAIT_VIGNETTE
	portrait_vignette.custom_minimum_size = Vector2.ZERO
	portrait_vignette.position = Vector2(14, 420)
	portrait_vignette.size = Vector2(250, 112)
	portrait_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	portrait_vignette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait_vignette.modulate = Color(0.78, 0.72, 0.92, 0.38)
	portrait_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(portrait_vignette)
	portrait_vignette.position = Vector2(14, 420)
	portrait_vignette.size = Vector2(250, 112)
	var portrait_outline = Panel.new()
	portrait_outline.name = "TalentTreePortraitOutline"
	portrait_outline.position = Vector2(10, 10)
	portrait_outline.size = Vector2(258, 526)
	portrait_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait_outline_style = StyleBoxFlat.new()
	portrait_outline_style.bg_color = Color(0, 0, 0, 0)
	portrait_outline_style.border_color = Color("aa91c9", 0.48)
	portrait_outline_style.set_border_width_all(1)
	portrait_outline_style.set_corner_radius_all(6)
	portrait_outline.add_theme_stylebox_override("panel", portrait_outline_style)
	side.add_child(portrait_outline)

	var race_info_plate = Panel.new()
	race_info_plate.name = "TalentTreeRaceNameplate"
	race_info_plate.position = Vector2(14, 548)
	race_info_plate.size = Vector2(250, 34)
	var race_info_style = StyleBoxFlat.new()
	race_info_style.bg_color = Color(0.035, 0.022, 0.060, 0.58)
	race_info_style.border_color = Color("9279b0", 0.18)
	race_info_style.set_border_width_all(0)
	race_info_style.set_corner_radius_all(2)
	race_info_plate.add_theme_stylebox_override("panel", race_info_style)
	side.add_child(race_info_plate)
	var race_label = Label.new()
	race_label.name = "TalentTreeRaceTitle"
	race_label.text = display_race
	race_label.position = Vector2(6, 2)
	race_label.size = Vector2(238, 30)
	race_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	race_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	race_label.add_theme_font_size_override("font_size", 16)
	race_label.add_theme_color_override("font_color", Color("eadcc9"))
	race_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_info_plate.add_child(race_label)

	var stats_plate = Panel.new()
	stats_plate.name = "TalentTreeRaceSummary"
	stats_plate.position = Vector2(14, 592)
	stats_plate.size = Vector2(250, 70)
	var stats_style = StyleBoxFlat.new()
	stats_style.bg_color = Color(0.022, 0.016, 0.046, 0.72)
	stats_style.border_color = Color("66547d", 0.34)
	stats_style.set_border_width_all(1)
	stats_style.set_corner_radius_all(5)
	stats_plate.add_theme_stylebox_override("panel", stats_style)
	side.add_child(stats_plate)
	var points_value = Label.new()
	points_value.name = "TalentTreePointsValue"
	points_value.text = "12" if read_only_preview else str(int(progress["points"]))
	points_value.position = Vector2(6, 7)
	points_value.size = Vector2(40, 54)
	points_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	points_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	points_value.add_theme_font_size_override("font_size", 22)
	points_value.add_theme_color_override("font_color", Color("bd9aff"))
	stats_plate.add_child(points_value)
	var points_caption = Label.new()
	points_caption.name = "TalentTreePointsCaption"
	points_caption.text = "ТАЛАНТЫ И НАСЛЕДИЕ" if read_only_preview else "ОЧКИ НАСЛЕДИЯ"
	points_caption.position = Vector2(52, 9)
	points_caption.size = Vector2(190, 20)
	points_caption.add_theme_font_size_override("font_size", 10)
	points_caption.add_theme_color_override("font_color", Color("c4b8d5"))
	stats_plate.add_child(points_caption)
	var stat_line = Label.new()
	stat_line.name = "TalentTreeRaceStats"
	stat_line.text = "3 ветви развития · 4 ступени" if read_only_preview else "Изучено: %d / 12 · Вложено: %d" % [owned.size(), int(progress["spent"])]
	stat_line.position = Vector2(52, 32)
	stat_line.size = Vector2(190, 22)
	stat_line.add_theme_font_size_override("font_size", 10)
	stat_line.add_theme_color_override("font_color", Color("9da9c5"))
	stats_plate.add_child(stat_line)

	# Правая карточка выбранного таланта.
	var detail = Panel.new()
	detail.name = "TalentTreeInspector"
	detail.clip_contents = true
	var detail_style = StyleBoxFlat.new()
	detail_style.bg_color = Color(0.025, 0.018, 0.052, 0.84)
	detail_style.border_color = Color("8d75b2", 0.46)
	detail_style.set_border_width_all(1)
	detail_style.set_corner_radius_all(8)
	detail.add_theme_stylebox_override("panel", detail_style)
	detail.position = Vector2(1382, 136)
	detail.size = Vector2(364, 748)
	panel.add_child(detail)
	var detail_velvet = TextureRect.new()
	detail_velvet.name = "TalentDetailVelvetTexture"
	detail_velvet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_velvet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_velvet.texture = _game.TALENT_TREE_DETAIL_SURFACE
	detail_velvet.stretch_mode = TextureRect.STRETCH_SCALE
	detail_velvet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	detail_velvet.modulate = Color(0.84, 0.76, 0.96, 0.18)
	detail_velvet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(detail_velvet)
	var detail_head = Label.new()
	detail_head.text = "ИЗБРАННЫЙ ТАЛАНТ"
	detail_head.position = Vector2(12, 12)
	detail_head.size = Vector2(340, 24)
	detail_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_head.add_theme_font_size_override("font_size", 14)
	detail_head.add_theme_color_override("font_color", Color("d9c2ff"))
	detail.add_child(detail_head)
	var detail_divider = TextureRect.new()
	detail_divider.name = "TalentInspectorFiligree"
	detail_divider.position = Vector2(92, 31)
	detail_divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_divider.texture = _game.TALENT_TREE_MINI_DIVIDER
	detail_divider.size = Vector2(180, 18)
	detail_divider.stretch_mode = TextureRect.STRETCH_SCALE
	detail_divider.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	detail_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(detail_divider)
	var detail_icon_well = Panel.new()
	detail_icon_well.clip_contents = true
	var icon_well_style = StyleBoxFlat.new()
	icon_well_style.bg_color = Color(0.015, 0.02, 0.05, 0.28)
	icon_well_style.set_corner_radius_all(8)
	detail_icon_well.add_theme_stylebox_override("panel", icon_well_style)
	detail_icon_well.position = Vector2(116, 48)
	detail_icon_well.size = Vector2(132, 118)
	detail.add_child(detail_icon_well)
	var detail_icon = TextureRect.new()
	detail_icon.position = Vector2(7, 4)
	detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_icon.size = Vector2(118, 110)
	detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_icon_well.add_child(detail_icon)
	detail_icon.position = Vector2(7, 4)
	detail_icon.size = Vector2(118, 110)
	var detail_name = Label.new()
	detail_name.position = Vector2(14, 174)
	detail_name.size = Vector2(336, 46)
	detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_name.clip_text = true
	detail_name.add_theme_font_size_override("font_size", 17)
	detail_name.add_theme_color_override("font_color", Color("f2e7ff"))
	detail.add_child(detail_name)
	var detail_desc_scroll = ScrollContainer.new()
	detail_desc_scroll.position = Vector2(20, 228)
	detail_desc_scroll.size = Vector2(324, 86)
	detail_desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_desc_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	detail_desc_scroll.clip_contents = true
	detail.add_child(detail_desc_scroll)
	_game._style_race_tree_scrollbar(detail_desc_scroll)
	var detail_desc = Label.new()
	detail_desc.custom_minimum_size = Vector2(306, 150)
	detail_desc.size = Vector2(306, 150)
	detail_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_desc.add_theme_font_size_override("font_size", 14)
	detail_desc.clip_text = false
	detail_desc.add_theme_color_override("font_color", Color("c5cce0"))
	detail_desc_scroll.add_child(detail_desc)
	var detail_state = Label.new()
	detail_state.position = Vector2(14, 322)
	detail_state.size = Vector2(336, 28)
	detail_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_state.add_theme_font_size_override("font_size", 12)
	detail_state.clip_text = true
	detail_state.add_theme_color_override("font_color", Color("a8b7d5"))
	detail.add_child(detail_state)
	var detail_cost = Label.new()
	detail_cost.position = Vector2(14, 352)
	detail_cost.size = Vector2(336, 24)
	detail_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_cost.add_theme_font_size_override("font_size", 14)
	detail_cost.add_theme_color_override("font_color", Color("e4bf79"))
	detail.add_child(detail_cost)
	var buy = Button.new()
	buy.position = Vector2(28, 386)
	buy.size = Vector2(308, 44)
	buy.add_theme_font_size_override("font_size", 16)
	_game._style_clean_gothic_button(buy, Color("a77ce5"))
	buy.pressed.connect(_game._buy_selected_race_talent)
	detail.add_child(buy)
	_game.talent_detail_icon = detail_icon
	_game.talent_detail_name = detail_name
	_game.talent_detail_desc = detail_desc
	_game.talent_detail_state = detail_state
	_game.talent_detail_cost = detail_cost
	_game.talent_detail_purchase = buy

	# Корона расы — отдельная награда внизу карточки.
	var crown_panel = Panel.new()
	crown_panel.clip_contents = true
	var crown_style = StyleBoxFlat.new()
	crown_style.bg_color = Color("171124", 0.86)
	crown_style.border_color = Color("80678f", 0.42)
	crown_style.set_border_width_all(1)
	crown_style.set_corner_radius_all(6)
	crown_panel.add_theme_stylebox_override("panel", crown_style)
	crown_panel.position = Vector2(14, 444)
	crown_panel.size = Vector2(336, 288)
	detail.add_child(crown_panel)
	var crown_title = Label.new()
	crown_title.name = "TalentTreeCrownTitle"
	crown_title.text = str(crown.get("name", "Корона расы"))
	crown_title.position = Vector2(10, 8)
	crown_title.size = Vector2(316, 28)
	crown_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crown_title.add_theme_font_size_override("font_size", 15)
	crown_title.add_theme_color_override("font_color", Color("d9b98a"))
	crown_panel.add_child(crown_title)
	var crown_desc_scroll = ScrollContainer.new()
	crown_desc_scroll.position = Vector2(16, 40)
	crown_desc_scroll.size = Vector2(292, 132)
	crown_desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	crown_desc_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	crown_desc_scroll.clip_contents = true
	crown_panel.add_child(crown_desc_scroll)
	_game._style_race_tree_scrollbar(crown_desc_scroll)
	var crown_desc = Label.new()
	crown_desc.name = "TalentTreeCrownDescription"
	crown_desc.text = str(crown.get("desc", "Особый дар твоей расы"))
	crown_desc.custom_minimum_size = Vector2(276, 220)
	crown_desc.size = Vector2(276, 220)
	crown_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crown_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	crown_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crown_desc.clip_text = false
	crown_desc.add_theme_font_size_override("font_size", 13)
	crown_desc.add_theme_color_override("font_color", Color("d2c8dc"))
	crown_desc_scroll.add_child(crown_desc)
	var crown_reason = Label.new()
	crown_reason.text = "Корона станет доступна после выбора расы" if read_only_preview else ("Открыта" if bool(progress["crown"]) else ("Вложи 2 очка в ветки" if int(progress["spent"]) < 2 else ("Не хватает очков" if int(progress["points"]) < crown_cost else "Можно получить")))
	crown_reason.position = Vector2(10, 178)
	crown_reason.size = Vector2(316, 28)
	crown_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crown_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crown_reason.add_theme_font_size_override("font_size", 10)
	crown_reason.clip_text = false
	crown_reason.add_theme_color_override("font_color", Color("b8a4c8"))
	crown_panel.add_child(crown_reason)
	var crown_buy = Button.new()
	var crown_available = not read_only_preview and not bool(progress["crown"]) and int(progress["spent"]) >= 2 and int(progress["points"]) >= crown_cost
	crown_buy.text = "ПОСЛЕ ВЫБОРА РАСЫ" if read_only_preview else ("Корона получена" if bool(progress["crown"]) else "Получить корону · %d оч." % crown_cost)
	crown_buy.position = Vector2(20, 232)
	crown_buy.size = Vector2(296, 38)
	crown_buy.add_theme_font_size_override("font_size", 11)
	_game._style_clean_gothic_button(crown_buy, Color("bd79a6") if crown_available else Color("554054"))
	crown_buy.disabled = not crown_available
	if not read_only_preview:
		crown_buy.pressed.connect(_game._buy_race_crown)
	crown_panel.add_child(crown_buy)

	# Центральное древо. Линии рисуются раньше узлов, поэтому не перекрывают кнопки.
	var branch_centers: Array[float] = [620.0, 910.0, 1200.0]
	var node_ys: Array[float] = [380.0, 502.0, 624.0, 746.0]
	var root_center = Vector2(910, 196)
	for branch_i in 3:
		var branch: Dictionary = tree["branches"][branch_i]
		var branch_x = branch_centers[branch_i]
		var branch_color: Color = branch["color"]
		var link = Line2D.new()
		link.points = PackedVector2Array([root_center, Vector2(branch_x, 244)])
		link.width = 5.0
		link.default_color = Color(branch_color.r, branch_color.g, branch_color.b, 0.16)
		panel.add_child(link)
		var link_tail = Line2D.new()
		link_tail.points = PackedVector2Array([Vector2(branch_x, 326), Vector2(branch_x, node_ys[0] - 48)])
		link_tail.width = 5.0
		link_tail.default_color = Color(branch_color.r, branch_color.g, branch_color.b, 0.16)
		panel.add_child(link_tail)
		var link_core = Line2D.new()
		link_core.points = PackedVector2Array([root_center, Vector2(branch_x, 244), Vector2(branch_x, node_ys[0] - 48)])
		link_core.width = 1.8
		link_core.default_color = Color(branch_color.r, branch_color.g, branch_color.b, 0.78)
		panel.add_child(link_core)
		for tier_i in range(3):
			var owned_line = str(branch["tiers"][tier_i]["id"]) in owned
			var next_line = str(branch["tiers"][tier_i + 1]["id"]) in owned
			var edge = Line2D.new()
			edge.points = PackedVector2Array([Vector2(branch_x, node_ys[tier_i] + 48), Vector2(branch_x, node_ys[tier_i + 1] - 48)])
			edge.width = 3.0
			edge.default_color = branch_color if owned_line and next_line else Color(branch_color.r, branch_color.g, branch_color.b, 0.28)
			panel.add_child(edge)
		var branch_head = Label.new()
		branch_head.name = "TalentBranchTitle_%d" % branch_i
		branch_head.text = str(branch["name"])
		branch_head.position = Vector2(branch_x - 140, 276)
		branch_head.size = Vector2(280, 28)
		branch_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		branch_head.add_theme_font_size_override("font_size", 16)
		branch_head.add_theme_color_override("font_color", branch_color)
		panel.add_child(branch_head)
		var branch_sub = Label.new()
		branch_sub.name = "TalentBranchSubtitle_%d" % branch_i
		branch_sub.text = str(branch["subtitle"])
		branch_sub.position = Vector2(branch_x - 145, 304)
		branch_sub.size = Vector2(290, 22)
		branch_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		branch_sub.add_theme_font_size_override("font_size", 10)
		branch_sub.add_theme_color_override("font_color", Color("9ba6c2"))
		panel.add_child(branch_sub)

	var root_node = Panel.new()
	var root_style = StyleBoxFlat.new()
	root_style.bg_color = Color("21143a")
	root_style.border_color = Color("c18cff")
	root_style.set_border_width_all(2)
	root_style.set_corner_radius_all(14)
	root_style.shadow_color = Color(0.62, 0.28, 1.0, 0.34)
	root_style.shadow_size = 5
	root_node.add_theme_stylebox_override("panel", root_style)
	root_node.position = root_center - Vector2(31, 31)
	root_node.size = Vector2(62, 62)
	root_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(root_node)
	var root_tree_icon = TextureRect.new()
	root_tree_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root_tree_icon.texture = _game.CUSTOM_TALENT_TREE_ART
	root_tree_icon.custom_minimum_size = Vector2.ZERO
	root_tree_icon.position = Vector2(4, 4)
	root_tree_icon.size = Vector2(54, 54)
	root_tree_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root_tree_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root_tree_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_node.add_child(root_tree_icon)
	root_tree_icon.position = Vector2(4, 4)
	root_tree_icon.size = Vector2(54, 54)

	var selected_first: Dictionary = {}
	for branch_i in 3:
		var branch: Dictionary = tree["branches"][branch_i]
		var branch_color: Color = branch["color"]
		var tiers: Array = branch["tiers"]
		for tier_i in tiers.size():
			var talent: Dictionary = tiers[tier_i]
			var tid = str(talent["id"])
			var is_owned = tid in owned
			var previous_ok = tier_i == 0 or str(tiers[tier_i - 1]["id"]) in owned
			var can_buy = not is_owned and previous_ok and int(progress["points"]) >= int(talent["cost"])
			var node_btn = Button.new()
			node_btn.name = "TalentNode_%d_%d" % [branch_i, tier_i]
			node_btn.text = ""
			node_btn.position = Vector2(branch_centers[branch_i] - 48, node_ys[tier_i] - 48)
			node_btn.size = Vector2(96, 96)
			node_btn.custom_minimum_size = Vector2(96, 96)
			node_btn.clip_contents = false
			node_btn.focus_mode = Control.FOCUS_NONE
			var empty_skin = StyleBoxEmpty.new()
			node_btn.add_theme_stylebox_override("normal", empty_skin)
			node_btn.add_theme_stylebox_override("hover", empty_skin)
			node_btn.add_theme_stylebox_override("pressed", empty_skin)
			node_btn.add_theme_stylebox_override("disabled", empty_skin)
			node_btn.add_theme_stylebox_override("focus", empty_skin)
			var node_art = TextureRect.new()
			node_art.name = "TalentNodeArtwork"
			node_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			node_art.texture = _game._talent_art_texture(talent)
			node_art.custom_minimum_size = Vector2.ZERO
			node_art.position = Vector2(4, 4)
			node_art.size = Vector2(88, 88)
			node_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			node_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			node_art.modulate = Color.WHITE if read_only_preview or is_owned or can_buy else Color(0.72, 0.70, 0.80, 1.0)
			node_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			node_btn.add_child(node_art)
			node_art.position = Vector2(4, 4)
			node_art.size = Vector2(88, 88)
			var node_badge = Panel.new()
			node_badge.name = "TalentNodeCostBadge"
			node_badge.position = Vector2(75, 75)
			node_badge.size = Vector2(18, 18)
			var badge_style = StyleBoxFlat.new()
			badge_style.bg_color = Color("170f25", 0.96)
			badge_style.border_color = Color("a98ac8", 0.92)
			badge_style.set_border_width_all(1)
			badge_style.set_corner_radius_all(8)
			node_badge.add_theme_stylebox_override("panel", badge_style)
			node_btn.add_child(node_badge)
			var node_mark = Label.new()
			node_mark.text = "✓" if is_owned else str(int(talent["cost"]))
			node_mark.position = Vector2(0, 0)
			node_mark.size = Vector2(18, 18)
			node_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			node_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			node_mark.add_theme_font_size_override("font_size", 10)
			node_mark.add_theme_color_override("font_color", Color("9df2c0") if is_owned else Color("f5dc9a"))
			node_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			node_badge.add_child(node_mark)
			node_btn.tooltip_text = "%s\n%s\nЦена: %d оч." % [str(talent["name"]), str(talent["desc"]), int(talent["cost"])]
			node_btn.set_meta("talent_id", tid)
			var talent_copy: Dictionary = talent.duplicate(true)
			node_btn.pressed.connect(_game._show_race_talent_detail.bind(talent_copy))
			panel.add_child(node_btn)
			if selected_first.is_empty() and not is_owned:
				selected_first = talent_copy

	# По умолчанию показываем первый ещё не изученный узел; клик по любому узлу обновляет карточку справа.
	for branch_i in 3:
		var tiers: Array = tree["branches"][branch_i]["tiers"]
		for talent in tiers:
			if selected_first.is_empty(): selected_first = talent.duplicate(true)
	if not selected_first.is_empty(): _game._show_race_talent_detail(selected_first)

	var footer = Label.new()
	footer.text = "ПРЕДПРОСМОТР: можно изучить все карточки и эффекты. Покупки, очки и прогресс до выбора расы не изменяются." if read_only_preview else "Очки и таланты сохраняются отдельно для каждой расы. Выбор узла показывает его описание и условия покупки."
	footer.position = Vector2(430, 942)
	footer.size = Vector2(980, 24)
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color("8794b2"))
	panel.add_child(footer)
	var close = Button.new()
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(1518, 936)
	close.size = Vector2(198, 42)
	close.add_theme_font_size_override("font_size", 13)
	_game._style_clean_gothic_button(close, Color("8f77c7"))
	close.text = "НАЗАД К ВЫБОРУ РАСЫ" if read_only_preview else "ЗАКРЫТЬ"
	close.pressed.connect(func() -> void:
		if read_only_preview:
			if _game.race_talent_preview_layer != null and is_instance_valid(_game.race_talent_preview_layer):
				_game.race_talent_preview_layer.queue_free()
			_game.race_talent_preview_layer = null
			_game.talent_tree_preview_mode = false
			_game.talent_tree_preview_race = ""
		else:
			var restored_potion_hud_on_close = bool(_game.settings_panel.get_meta("restore_potion_hud", false)) if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else false
			var restored_potion_button_on_close = bool(_game.settings_panel.get_meta("restore_potion_button", false)) if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else false
			_game.settings_panel.queue_free()
			_game.settings_panel = null
			_game.talent_tree_preview_mode = false
			_game.talent_tree_preview_race = ""
			if not _game.run_finished:
				if _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = restored_potion_hud_on_close
				if _game.potion_btn != null and is_instance_valid(_game.potion_btn): _game.potion_btn.visible = restored_potion_button_on_close)
	panel.add_child(close)

func _unlock_race_talent(tid: String) -> void:
	if _game.talent_tree_preview_mode: return
	if _game.player_race == "": return
	var heritage = _game._race_heritage(_game.player_race)
	var progress = _game._ensure_race_progress(_game.player_race)
	var owned: Array = progress.get("talents", [])
	if tid in owned: return
	var found: Dictionary = {}
	for branch in _game.RACE_TREES[heritage]["branches"]:
		var tiers: Array = branch["tiers"]
		for i in tiers.size():
			if str(tiers[i]["id"]) != tid: continue
			if i > 0 and not str(tiers[i - 1]["id"]) in owned: return
			found = tiers[i]
			break
		if not found.is_empty(): break
	if found.is_empty(): return
	var cost = int(found["cost"])
	if int(progress["points"]) < cost: return
	progress["points"] = int(progress["points"]) - cost
	progress["spent"] = int(progress["spent"]) + cost
	owned.append(tid)
	progress["talents"] = owned
	_game._store_race_progress(_game.player_race, progress)
	_game._apply_race_talent_effect(found.get("eff", {}))
	_game.save_run_file()
	_game.unlock_achievement("talent_1")
	if _game._heritage_all_talents_bought(): _game.unlock_achievement("talent_all")
	var restore_potions = bool(_game.settings_panel.get_meta("restore_potion_hud", false)) if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else false
	var restore_potion_button = bool(_game.settings_panel.get_meta("restore_potion_button", false)) if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else false
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free()
		_game.settings_panel = null
	if restore_potions and _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = true
	if restore_potion_button and _game.potion_btn != null and is_instance_valid(_game.potion_btn): _game.potion_btn.visible = true
	_game.show_talent_tree()
	_game.update_ui()

func _buy_race_crown() -> void:
	if _game.talent_tree_preview_mode: return
	if _game.player_race == "": return
	var progress = _game._ensure_race_progress(_game.player_race)
	if bool(progress.get("crown", false)) or int(progress.get("spent", 0)) < 2: return
	var cost = _game._race_crown_cost(_game.player_race)
	if int(progress.get("points", 0)) < cost: return
	progress["points"] = int(progress["points"]) - cost
	progress["crown"] = true
	_game._store_race_progress(_game.player_race, progress)
	_game._apply_race_crown_effect()
	_game.save_run_file()
	var restore_potions = bool(_game.settings_panel.get_meta("restore_potion_hud", false)) if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else false
	var restore_potion_button = bool(_game.settings_panel.get_meta("restore_potion_button", false)) if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else false
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free()
		_game.settings_panel = null
	if restore_potions and _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = true
	if restore_potion_button and _game.potion_btn != null and is_instance_valid(_game.potion_btn): _game.potion_btn.visible = true
	_game.show_talent_tree()
	_game.update_ui()

func _unlock_talent(tid: String) -> void:
	# Совместимое имя обработчика; теперь талант всегда относится к наследию выбранной расы.
	_game._unlock_race_talent(tid)

func _roll_race_offers(excluded_races: Array = []) -> Array:
	var offers: Array = []
	var hall_gate: Variant = _game._architecture_modules.get("hall")
	if hall_gate != null:
		excluded_races = excluded_races.duplicate()
		for locked_race in hall_gate.locked_races():
			if not locked_race in excluded_races: excluded_races.append(locked_race)
	var guard = 0
	while offers.size() < 3 and guard < 50:
		guard += 1
		var r = randf() * 100.0
		var rar = "common"
		var acc = 0.0
		for k in _game.RACE_RARITY_W:
			acc += float(_game.RACE_RARITY_W[k])
			if r < acc:
				rar = str(k)
				break
		var pool: Array = []
		var used_heritages: Array[String] = []
		for offered_race in offers:
			var offered_heritage = _game._race_heritage(str(offered_race))
			if not offered_heritage in used_heritages: used_heritages.append(offered_heritage)
		for rn in _game.RACES:
			if str(_game.RACES[rn]["rarity"]) == rar and not rn in offers and not rn in excluded_races and not _game._race_heritage(str(rn)) in used_heritages: pool.append(rn)
		# Если у выпавшей редкости нет нового наследия, сначала пробуем любую
		# другую расу с ещё не показанной школой. Повтор наследия — последний вариант.
		if pool.is_empty():
			for rn in _game.RACES:
				if not rn in offers and not rn in excluded_races and not _game._race_heritage(str(rn)) in used_heritages: pool.append(rn)
		if pool.is_empty():
			for rn in _game.RACES:
				if not rn in offers and not rn in excluded_races and str(_game.RACES[rn]["rarity"]) == rar: pool.append(rn)
		if pool.is_empty():
			for rn in _game.RACES:
				if not rn in offers and not rn in excluded_races: pool.append(rn)
		if pool.is_empty(): continue
		offers.append(pool[randi() % pool.size()])
	if offers.is_empty(): offers.append("Человек")
	return offers
func _return_to_title_after_race_cancel() -> void:
	# Отмена выбора расы происходит ДО начала забега. Нельзя просто снять модальное
	# окно: start_run() уже успел создать боевой HUD, фон и остальные узлы сцены.
	# Используем тот же централизованный teardown, что и у кнопки «Главное меню».
	if _game.race_chooser_presenter != null:
		_game.race_chooser_presenter.restore_global_settings_button()
	if _game.race_talent_preview_layer != null and is_instance_valid(_game.race_talent_preview_layer):
		_game.race_talent_preview_layer.queue_free()
	_game.race_talent_preview_layer = null
	_game.race_chooser_presenter = null
	_game._quick_reset_held = false
	_game._quick_reset_elapsed = 0.0
	_game._quick_reset_triggered = false
	_game._target_selection_active = false
	_game._drag_card_index = -1
	_game._drag_card_active = false
	_game._suppress_card_click = false
	_game._encounter_return_pending = false
	_game._traveling = false
	_game.busy = false
	_game._return_to_title_preserve_progress()

func _show_race_talent_preview(rname: String, owner_overlay: Control) -> void:
	if _game.race_talent_preview_layer != null and is_instance_valid(_game.race_talent_preview_layer):
		_game.race_talent_preview_layer.queue_free()
	_game.race_talent_preview_layer = Control.new()
	_game.race_talent_preview_layer.name = "RaceTalentPreviewModal"
	_game.race_talent_preview_layer.size = Vector2(_game.VW, _game.VH)
	_game.race_talent_preview_layer.z_index = 320
	_game.race_talent_preview_layer.z_as_relative = false
	owner_overlay.add_child(_game.race_talent_preview_layer)
	var shade = ColorRect.new()
	shade.color = Color(0.012, 0.008, 0.025, 0.90)
	shade.size = Vector2(_game.VW, _game.VH)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.race_talent_preview_layer.add_child(shade)
	var panel = Panel.new()
	panel.position = Vector2(_game.VW * 0.5 - 560.0, _game.VH * 0.5 - 390.0)
	panel.size = Vector2(1120, 780)
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("0c0b1c", 0.98)
	panel_style.border_color = Color("b18ad4")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	_game.race_talent_preview_layer.add_child(panel)
	var title = Label.new()
	title.text = "ТАЛАНТЫ · %s · %s" % [rname, _game._race_heritage(rname)]
	title.position = Vector2(28, 20)
	title.size = Vector2(1064, 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("efd0a0"))
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(title,"talents",Vector2(0,0))
	panel.add_child(title)
	var hint = Label.new()
	hint.text = "Все ветви наследия и эффекты, которые можно открыть после выбора расы."
	hint.position = Vector2(34, 62)
	hint.size = Vector2(1052, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("c6bad8"))
	panel.add_child(hint)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(30, 104)
	scroll.size = Vector2(1060, 590)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	panel.add_child(scroll)
	var content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(1020, 0)
	content.add_theme_constant_override("separation", 18)
	scroll.add_child(content)
	var heritage = _game._race_heritage(rname)
	if _game.RACE_TREES.has(heritage):
		var tree: Dictionary = _game.RACE_TREES[heritage]
		for branch in tree.get("branches", []):
			var branch_panel = Panel.new()
			branch_panel.custom_minimum_size = Vector2(1000, 184)
			var bs = StyleBoxFlat.new()
			bs.bg_color = Color("171328", 0.95)
			bs.border_color = Color(branch.get("color", Color("9274c2"))).darkened(0.12)
			bs.set_border_width_all(1)
			bs.set_corner_radius_all(8)
			branch_panel.add_theme_stylebox_override("panel", bs)
			content.add_child(branch_panel)
			var block = VBoxContainer.new()
			block.position = Vector2(14, 10)
			block.custom_minimum_size = Vector2(970, 0)
			block.add_theme_constant_override("separation", 7)
			branch_panel.add_child(block)
			var branch_head = Label.new()
			branch_head.text = "%s · %s" % [str(branch.get("name", "Ветвь")), str(branch.get("subtitle", ""))]
			branch_head.add_theme_font_size_override("font_size", 16)
			branch_head.add_theme_color_override("font_color", Color(branch.get("color", Color("e0c58c"))))
			block.add_child(branch_head)
			for talent in branch.get("tiers", []):
				var talent_label = Label.new()
				talent_label.text = "• %s — %s  ·  Цена: %s" % [str(talent.get("name", "Талант")), str(talent.get("desc", "")), str(talent.get("cost", 1))]
				talent_label.custom_minimum_size = Vector2(950, 28)
				talent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				talent_label.clip_text = false
				talent_label.add_theme_font_size_override("font_size", 12)
				talent_label.add_theme_color_override("font_color", Color("e7dfef"))
				block.add_child(talent_label)
	var close = Button.new()
	close.text = "ВОЗВРАТ К ВЫБОРУ РАСЫ"
	close.position = Vector2(350, 714)
	close.size = Vector2(420, 46)
	close.add_theme_font_size_override("font_size", 13)
	_game.style_button(close, Color("9c75c8"))
	close.pressed.connect(func() -> void:
		if is_instance_valid(_game.race_talent_preview_layer): _game.race_talent_preview_layer.queue_free()
		_game.race_talent_preview_layer = null)
	panel.add_child(close)

func show_race_chooser() -> void:
	if _game.race_chooser_presenter == null:
		_game.race_chooser_presenter = _game.RaceChooserPresenterScript.new()
		_game.race_chooser_presenter.configure(_game)
	_game.race_chooser_presenter._show_race_chooser_impl()

func show_race_chooser_legacy() -> void:
	_game.busy = true
	if _game.end_btn: _game.end_btn.disabled = true
	if _game.race_offers.is_empty(): _game.race_offers = _game._roll_race_offers()
	var overlay = ColorRect.new()
	overlay.name = "RaceSelectionScreen"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color("050711")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_game.settings_panel = overlay
	# Не используем логотипный фон титульного экрана: он не конкурирует с текстом выбора.
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.82)

	var title = Label.new()
	title.text = "ВЫБЕРИ СВОЮ РАСУ"
	title.position = Vector2(_game.VW / 2.0 - 650.0, 20)
	title.size = Vector2(1300, 44)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("f0d7a4"))
	title.add_theme_color_override("font_outline_color", Color("090812"))
	title.add_theme_constant_override("outline_size", 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(title)
	var subtitle = Label.new()
	subtitle.text = "Три пути. Одно начало. Выбери наследие, которое переживёт тебя."
	subtitle.position = Vector2(_game.VW / 2.0 - 650.0, 65)
	subtitle.size = Vector2(1300, 26)
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color("c4bad8"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(subtitle)

	var card_width = 450.0
	var card_height = 565.0
	var card_gap = 40.0
	var cards_total_width = card_width * 3.0 + card_gap * 2.0
	var cards_left = (_game.VW - cards_total_width) * 0.5
	for i in _game.race_offers.size():
		var rname: String = str(_game.race_offers[i])
		if not _game.RACES.has(rname):
			continue
		var rd: Dictionary = _game.RACES[rname]
		var rar = str(rd.get("rarity", "common"))
		var rarity_color: Color = _game.RARITY_COLORS.get(rar, Color("a8a8a8"))
		var card = Panel.new()
		card.name = "RaceCard_%d" % i
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color("0b0d1b", 0.94)
		sb.border_color = rarity_color.darkened(0.08)
		sb.set_border_width_all(2 if i == 1 else 1)
		sb.set_corner_radius_all(7)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
		sb.shadow_size = 20
		card.add_theme_stylebox_override("panel", sb)
		card.position = Vector2(cards_left + i * (card_width + card_gap), 114)
		card.size = Vector2(card_width, card_height)
		card.clip_contents = true
		overlay.add_child(card)

		var card_frame = NinePatchRect.new()
		card_frame.texture = _game.UI_PANEL_FRAME_LIGHT_ART
		card_frame.patch_margin_left = 40
		card_frame.patch_margin_right = 40
		card_frame.patch_margin_top = 40
		card_frame.patch_margin_bottom = 40
		card_frame.draw_center = false
		card_frame.anchor_right = 1.0
		card_frame.anchor_bottom = 1.0
		card_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		card.add_child(card_frame)

		# Заголовок, редкость и происхождение занимают отдельную верхнюю полосу.
		var nl = Label.new()
		nl.text = rname
		nl.position = Vector2(30, 20)
		nl.size = Vector2(310, 32)
		var name_font = 24
		if rname.length() > 19: name_font = 21
		elif rname.length() > 15: name_font = 22
		nl.add_theme_font_size_override("font_size", name_font)
		nl.add_theme_color_override("font_color", rarity_color.lightened(0.12))
		nl.add_theme_color_override("font_outline_color", Color("070812"))
		nl.add_theme_constant_override("outline_size", 2)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nl.clip_text = true
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.add_child(nl)

		var rl = Label.new()
		rl.text = "✦ %s ✦" % str(_game.RARITY_NAMES.get(rar, "Обычная")).to_upper()
		rl.position = Vector2(18, 53)
		rl.size = Vector2(216, 24)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rl.add_theme_font_size_override("font_size", 15)
		rl.add_theme_color_override("font_color", rarity_color)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(rl)
		var talent_question = Button.new()
		talent_question.text = "?"
		talent_question.position = Vector2(card_width - 52.0, 14.0)
		talent_question.size = Vector2(36, 36)
		talent_question.tooltip_text = "Узнать таланты и улучшения этого наследия"
		talent_question.add_theme_font_size_override("font_size", 20)
		_game.style_button(talent_question, Color("a984d1"))
		talent_question.pressed.connect(_game._show_race_talent_preview.bind(rname, overlay))
		card.add_child(talent_question)
		var talent_help_label = Label.new()
		talent_help_label.text = "УЗНАТЬ ТАЛАНТЫ"
		talent_help_label.position = Vector2(238, 57)
		talent_help_label.size = Vector2(164, 18)
		talent_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		talent_help_label.add_theme_font_size_override("font_size", 10)
		talent_help_label.add_theme_color_override("font_color", Color("c4a4e8"))
		talent_help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(talent_help_label)

		var heritage_lbl = Label.new()
		heritage_lbl.text = _game._race_heritage(rname)
		heritage_lbl.position = Vector2(36, 80)
		heritage_lbl.size = Vector2(378, 23)
		heritage_lbl.add_theme_font_size_override("font_size", 14)
		heritage_lbl.add_theme_color_override("font_color", Color("c9c0da"))
		heritage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(heritage_lbl)

		# Портрет размещён в отдельном окне 2:3; область текста начинается ниже него.
		var portrait_well = Panel.new()
		portrait_well.position = Vector2(130, 108)
		portrait_well.size = Vector2(190, 252)
		portrait_well.clip_contents = true
		var well_style = StyleBoxFlat.new()
		well_style.bg_color = Color("050812", 0.94)
		well_style.border_color = rarity_color.darkened(0.25)
		well_style.set_border_width_all(1)
		well_style.set_corner_radius_all(4)
		portrait_well.add_theme_stylebox_override("panel", well_style)
		portrait_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait_well)

		var portrait = TextureRect.new()
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.position = Vector2(141, 108)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.texture = _game._race_art_texture(rname)
		portrait.size = Vector2(168, 252)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait)

		var separator = ColorRect.new()
		separator.position = Vector2(42, 371)
		separator.size = Vector2(366, 1)
		separator.color = Color(rarity_color.r, rarity_color.g, rarity_color.b, 0.42)
		separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(separator)

		var dl = Label.new()
		dl.text = str(rd.get("desc", ""))
		dl.position = Vector2(24, 377)
		dl.size = Vector2(402, 76)
		dl.add_theme_font_size_override("font_size", 14)
		dl.add_theme_color_override("font_color", Color("eeeaf7"))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.clip_text = true
		card.add_child(dl)

		var pick = Button.new()
		pick.text = "ВЫБРАТЬ РАСУ"
		pick.position = Vector2(70, 458)
		pick.size = Vector2(310, 56)
		pick.add_theme_font_size_override("font_size", 19)
		_game.style_button(pick, rarity_color)
		pick.pressed.connect(func() -> void:
			_game._pick_race(rname, overlay))
		card.add_child(pick)

		var card_footer = Label.new()
		card_footer.text = "СТАРТОВОЕ НАСЛЕДИЕ · ПАССИВНЫЙ БОНУС"
		card_footer.position = Vector2(18, 521)
		card_footer.size = Vector2(414, 22)
		card_footer.add_theme_font_size_override("font_size", 10)
		card_footer.add_theme_color_override("font_color", Color("8f87a4"))
		card_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(card_footer)
		_game._soft_reveal_race_card(card, 0.10 + 0.13 * i)

	# Сводка талантов показывает все три предложенные расы до подтверждения выбора.
	var preview = Panel.new()
	var preview_style = StyleBoxFlat.new()
	preview_style.bg_color = Color("090b18", 0.94)
	preview_style.border_color = Color("8170b4", 0.9)
	preview_style.set_border_width_all(1)
	preview_style.set_corner_radius_all(8)
	preview.add_theme_stylebox_override("panel", preview_style)
	preview.clip_contents = true
	var preview_frame = NinePatchRect.new()
	preview_frame.texture = _game.UI_PANEL_FRAME_LIGHT_ART
	preview_frame.patch_margin_left = 40
	preview_frame.patch_margin_right = 40
	preview_frame.patch_margin_top = 40
	preview_frame.patch_margin_bottom = 40
	preview_frame.draw_center = false
	preview_frame.anchor_right = 1.0
	preview_frame.anchor_bottom = 1.0
	preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	preview.add_child(preview_frame)
	preview.position = Vector2(250, 696)
	preview.size = Vector2(1420, 164)
	overlay.add_child(preview)
	var preview_title = Label.new()
	preview_title.text = "ПЕРВЫЕ ТАЛАНТЫ · СРАВНЕНИЕ ПРЕДЛОЖЕННЫХ НАСЛЕДИЙ"
	preview_title.position = Vector2(24, 14)
	preview_title.size = Vector2(1370, 20)
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title.add_theme_font_size_override("font_size", 14)
	preview_title.add_theme_color_override("font_color", Color("e8c1df"))
	preview.add_child(preview_title)
	for offer_i in _game.race_offers.size():
		var preview_race = str(_game.race_offers[offer_i])
		var preview_heritage = _game._race_heritage(preview_race)
		if not _game.RACE_TREES.has(preview_heritage):
			continue
		var preview_tree: Dictionary = _game.RACE_TREES[preview_heritage]
		var col_x = 15.0 + float(offer_i) * 465.0
		var race_head = Label.new()
		race_head.text = "%s · %s" % [preview_race, preview_heritage]
		race_head.position = Vector2(col_x, 36)
		race_head.size = Vector2(445, 21)
		race_head.add_theme_font_size_override("font_size", 13)
		race_head.add_theme_color_override("font_color", _game.RARITY_COLORS.get(str(_game.RACES.get(preview_race, {}).get("rarity", "common")), Color("f0d7a4")))
		race_head.clip_text = true
		race_head.tooltip_text = race_head.text
		preview.add_child(race_head)
		for branch_i in 3:
			var branch: Dictionary = preview_tree["branches"][branch_i]
			var first_talent: Dictionary = branch["tiers"][0]
			var talent_line = Label.new()
			talent_line.text = "%s: %s — %s" % [str(branch.get("name", "Ветвь")), str(first_talent.get("name", "Талант")), str(first_talent.get("desc", ""))]
			talent_line.position = Vector2(col_x + 5.0, 59.0 + float(branch_i) * 27.0)
			talent_line.size = Vector2(435, 25)
			talent_line.add_theme_font_size_override("font_size", 10)
			talent_line.add_theme_color_override("font_color", Color("e1dced"))
			talent_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			talent_line.clip_text = true
			talent_line.tooltip_text = talent_line.text
			preview.add_child(talent_line)

	var rr = Button.new()
	rr.text = "ПЕРЕБРОСИТЬ РАСЫ · 1 РАЗ" if not _game.race_rerolled else "ПЕРЕБРОС УЖЕ ИСПОЛЬЗОВАН"
	rr.position = Vector2(_game.VW / 2.0 - 205, 878)
	rr.size = Vector2(410, 60)
	rr.add_theme_font_size_override("font_size", 18)
	_game.style_button(rr, Color("a77ad3"))
	rr.disabled = _game.race_rerolled
	rr.pressed.connect(func() -> void:
		_game.race_rerolled = true
		_game.race_offers = _game._roll_race_offers()
		overlay.queue_free()
		_game.settings_panel = null
		if _game.race_talent_preview_layer != null and is_instance_valid(_game.race_talent_preview_layer): _game.race_talent_preview_layer.queue_free()
		_game.race_talent_preview_layer = null
		_game.show_race_chooser())
	overlay.add_child(rr)

	var hint = Label.new()
	hint.text = "Редкость влияет на силу расового эффекта. Очки талантов и ветви наследия сохраняются отдельно для каждой расы."
	hint.position = Vector2(_game.VW / 2.0 - 700, 955)
	hint.size = Vector2(1400, 42)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color("aaa3bd"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay.add_child(hint)

func _pack_reveal(node: Control, delay: float) -> void:
	# Карта/реликвия вылетает из точки сундука и мягко занимает своё место.
	var final_position = node.position
	var origin = Vector2(_game.VW * 0.5 - node.size.x * 0.5, _game.VH * 0.17)
	node.position = origin
	node.rotation = -0.08
	node.modulate.a = 0.0
	node.scale = Vector2(0.35, 0.35)
	node.pivot_offset = node.size / 2.0
	var tw = _game.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.20)
	tw.parallel().tween_property(node, "position", final_position, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "rotation", 0.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "scale", Vector2(1.08, 1.08), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
func _soft_reveal_race_card(node: Control, delay: float) -> void:
	var final_position = node.position
	node.position = final_position + Vector2(0, 16)
	node.modulate.a = 0.0
	node.scale = Vector2(0.97, 0.97)
	node.pivot_offset = node.size * 0.5
	var tw = _game.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.28)
	tw.parallel().tween_property(node, "position", final_position, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _race_starter_deck(rname: String) -> Array:
	var heritage = _game._race_heritage(rname)
	var source_cards: Array = _game.HERITAGE_CARD_SETS.get(heritage, _game.HERITAGE_CARD_SETS["Кровь людей"]).duplicate()
	var heritage_cards: Array = []
	for card_value in source_cards:
		var card_name = str(card_value)
		if card_name != "" and not heritage_cards.has(card_name):
			heritage_cards.append(card_name)
	# Каждое наследие должно дать ровно пять разных карт. Не заменяем их нейтральными картами.
	if heritage_cards.size() != 5:
		push_error("Наследие '%s': ожидалось 5 уникальных стартовых карт, получено %d" % [heritage, heritage_cards.size()])
	while heritage_cards.size() > 5:
		heritage_cards.pop_back()
	var all_heritage_cards: Array = []
	for set_cards in _game.HERITAGE_CARD_SETS.values():
		for heritage_card in set_cards:
			if not all_heritage_cards.has(heritage_card): all_heritage_cards.append(heritage_card)
	var pool: Array = ["Удар", "Теневой клинок", "Двойной удар", "Быстрый удар", "Пинок", "Порез", "Тычок", "Копьё", "Стрела", "Большой щит", "Второе дыхание", "Ядовитый клинок", "Огненный шар", "Ледяная игла", "Разведка", "Подготовка"]
	var rng = RandomNumberGenerator.new()
	rng.seed = int(abs(rname.hash()))
	for exclusive_card in all_heritage_cards: pool.erase(exclusive_card)
	for i in range(pool.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var temp = str(pool[i])
		pool[i] = pool[j]
		pool[j] = temp
	# Все пять карт наследия гарантированно входят в стартовую колоду; остальные слоты нейтральны.
	var starter: Array = heritage_cards.duplicate()
	starter.append("Щит")
	starter.append("Удар щитом")
	for i in range(3): starter.append(str(pool[i]))
	return starter

func _ensure_race_starter_deck_integrity() -> bool:
	# A chosen race must always own its 10-card starter deck. Older V40.17–V40.21
	# saves did not serialize all card piles and could load an empty deck. The
	# persisted flag is only a hint: empty piles mean the cards are gone, even
	# when a damaged/older save incorrectly kept starter_deck_seeded = true.
	if _game.player_race == "" or not _game.RACES.has(_game.player_race):
		return false
	if _game._card_inventory_total() > 0:
		_game.starter_deck_seeded = true
		return false
	_game.deck = _game._race_starter_deck(_game.player_race)
	_game.hand.clear()
	_game.discard.clear()
	_game.exhaust_pile.clear()
	var race_eff: Dictionary = _game.RACES[_game.player_race].get("eff", {})
	if race_eff.has("curse_card") and _game.CARDS.has("Проклятие"):
		_game.deck.append("Проклятие")
	for curse_name_value in race_eff.get("curse_cards", []):
		var curse_name = str(curse_name_value)
		if _game.CARDS.has(curse_name): _game.deck.append(curse_name)
	_game.starter_deck_seeded = not _game.deck.is_empty()
	return _game.starter_deck_seeded

func _update_help_race_detail(option: OptionButton, detail: Label) -> void:
	if option.item_count <= 0:
		detail.text = "Совпадений нет. Измени поисковый запрос."
		return
	var rname = option.get_item_text(option.selected)
	if not _game.RACES.has(rname): return
	var race_def: Dictionary = _game.RACES[rname]
	var race_deck: Array = _game._race_starter_deck(rname)
	var race_eff: Dictionary = race_def.get("eff", {})
	if race_eff.has("curse_card"):
		race_deck.append("Проклятие")
	for curse_card_name in race_eff.get("curse_cards", []):
		if _game.CARDS.has(str(curse_card_name)):
			race_deck.append(str(curse_card_name))
	var cards_text: Array[String] = []
	for card_name in race_deck:
		var card_def: Dictionary = _game.card_info(str(card_name))
		cards_text.append("• %s — %s" % [str(card_name), str(card_def.get("desc", ""))])
	var heritage_name = _game._race_heritage(rname)
	var talent_summary: Array[String] = []
	if _game.RACE_TREES.has(heritage_name):
		for branch_def in _game.RACE_TREES[heritage_name]["branches"]:
			var first_talent: Dictionary = branch_def["tiers"][0]
			talent_summary.append("%s: %s (%s)" % [str(branch_def["name"]), str(first_talent["name"]), str(first_talent["desc"])])
	var extra_cards: Array[String] = []
	for extra_card_name in _game.HERITAGE_EXTRA_CARD_OWNERS.keys():
		if str(_game.HERITAGE_EXTRA_CARD_OWNERS[extra_card_name]) == heritage_name:
			extra_cards.append(str(extra_card_name))
	var exclusive_summary = "Стартовые карты наследия (5): %s" % ", ".join(_game.HERITAGE_CARD_SETS.get(heritage_name, []))
	if not extra_cards.is_empty():
		exclusive_summary += "\nДополнительные карты этого наследия: %s" % ", ".join(extra_cards)
	detail.text = "%s\n%s\nНаследие: %s\nРедкость: %s\n\nТаланты (первые узлы веток):\n%s\n\n%s\n\nСтартовая колода (%d карт):\n%s" % [rname, str(race_def.get("desc", "")), heritage_name, str(race_def.get("rarity", "обычная")), "\n".join(talent_summary), exclusive_summary, race_deck.size(), "\n".join(cards_text)]

func _filter_help_races(query: String, option: OptionButton, detail: Label) -> void:
	var keep = ""
	if option.item_count > 0: keep = option.get_item_text(option.selected)
	option.clear()
	var q = query.strip_edges().to_lower()
	for race_name in _game.RACES.keys():
		var rn = str(race_name)
		var desc = str(_game.RACES[rn].get("desc", ""))
		var race_text = (rn + " " + desc + " " + _game._race_heritage(rn)).to_lower()
		if q == "" or race_text.contains(q): option.add_item(rn)
	if option.item_count > 0:
		var target_idx = 0
		for idx in range(option.item_count):
			if option.get_item_text(idx) == keep: target_idx = idx
		option.select(target_idx)
		_game._update_help_race_detail(option, detail)
	else:
		detail.text = "Не найдено ни одной расы. Попробуй другое название или бонус."

func _pick_race(rname: String, overlay: Control) -> void:
	_game.player_race = rname
	_game.deck = _game._race_starter_deck(rname)
	_game.hand.clear()
	_game.discard.clear()
	_game.exhaust_pile.clear()
	_game.starter_deck_seeded = true
	_game._apply_race(rname)
	NetSession.report_race(rname)
	var progress = _game._ensure_race_progress(_game.player_race)
	progress["points"] = int(progress.get("points", 0)) + 1
	_game._store_race_progress(_game.player_race, progress)
	_game._apply_saved_race_progress()
	_game._architecture_modules["heritage"].apply_all()
	if _game.race_talent_preview_layer != null and is_instance_valid(_game.race_talent_preview_layer): _game.race_talent_preview_layer.queue_free()
	_game.race_talent_preview_layer = null
	overlay.queue_free()
	_game.settings_panel = null
	if _game.race_chooser_presenter != null:
		_game.race_chooser_presenter.restore_global_settings_button()
	var hall_start: Variant = _game._architecture_modules.get("hall")
	if hall_start != null:
		await hall_start.apply_run_start()
	_game.save_meta()
	_game.save_run_file()
	_game.update_ui()
	_game._show_dialogue("Раса выбрана: " + rname + ". " + str(_game.RACES[rname]["desc"]) + " Наследие: " + _game._race_heritage(rname) + ". Получено стартовое очко.", 4.0, Color(1, 0.85, 0.4))
	_game.show_intro()
func _apply_race(rname: String) -> void:
	if not _game.RACES.has(rname): return
	var e: Dictionary = _game.RACES[rname]["eff"]
	if e.has("max_hp"):
		_game.player_max_hp = maxi(1, _game.player_max_hp + int(e["max_hp"]))
		_game.player_hp = mini(_game.player_hp + maxi(0, int(e["max_hp"])), _game.player_max_hp)
	if e.has("gold"): _game.gold = maxi(0, _game.gold + int(e["gold"]))
	if e.has("flat_dmg"): _game.player_flat_dmg += int(e["flat_dmg"])
	if e.has("thorns"): _game.player_thorns += int(e["thorns"])
	if e.has("regen"): _game.player_regen += int(e["regen"])
	if e.has("lifesteal"): _game.player_lifesteal += int(e["lifesteal"])
	if e.has("atk_poison"): _game.player_attack_poison += int(e["atk_poison"])
	if e.has("atk_burn"): _game.player_attack_burn += int(e["atk_burn"])
	if e.has("freeze_chance"): _game.player_freeze_chance += float(e["freeze_chance"])
	if e.has("crit"): _game.player_crit_chance += float(e["crit"])
	if e.has("dodge"): _game.player_dodge = clampf(_game.player_dodge + float(e["dodge"]), 0.0, 0.6)
	if e.has("damage_cap"): _game.player_damage_cap = int(e["damage_cap"])
	if e.has("energy_per_turn"): _game.player_energy_per_turn += int(e["energy_per_turn"])
	if e.has("draw_per_turn"): _game.player_draw_per_turn += int(e["draw_per_turn"])
	if e.has("max_energy"): _game.max_energy += int(e["max_energy"])
	if e.has("double_dmg"): _game.player_double_dmg = true
	if e.has("potion") and _game.potions.size() < _game.MAX_POTIONS:
		var pk: Array = _game._architecture_modules["relic_fx"].reward_potion_pool()
		_game.potions.append(pk[randi() % pk.size()])
	if e.has("curse_card"):
		_game.deck.append("Проклятие")
	for curse_name in e.get("curse_cards", []):
		if _game.CARDS.has(str(curse_name)):
			_game.deck.append(str(curse_name))
func _race_name() -> String:
	return _game.player_race if _game.player_race != "" else "—"
