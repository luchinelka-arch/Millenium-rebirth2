extends "res://scripts/core/game_module_base.gd"

## Extracted inventory responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func use_potion(i: int) -> void:
	if _game.run_finished or _game.busy or i < 0 or i >= _game.potions.size() or _game._all_enemies_dead(): return
	var potion_name = str(_game.potions[i])
	if not _game.POTION_DEFS.has(potion_name): return
	var def: Dictionary = _game.POTION_DEFS[potion_name]
	_game.potions.remove_at(i)
	_game._architecture_modules["heritage"].stat("potions", 1)
	_game.quest_counters["potions_drunk"] = int(_game.quest_counters.get("potions_drunk", 0)) + 1
	var ach_pot = _game._architecture_modules.get("achievements_v2")
	if ach_pot != null: ach_pot.on_potion_used()
	var value = int(def.get("val", 0))
	match str(def.get("eff", "")):
		"poison":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0: enemy["poison"] = int(enemy.get("poison", 0)) + value
		"poison_all":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0: enemy["poison"] = int(enemy.get("poison", 0)) + value
		"burn_all":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0: enemy["burn"] = int(enemy.get("burn", 0)) + value
		"burn_block":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0: enemy["burn"] = int(enemy.get("burn", 0)) + value
			_game.player_block += value
		"bleed_all":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0: enemy["bleed"] = int(enemy.get("bleed", 0)) + value
		"energy": _game.energy = mini(_game.energy + value, 12)
		"heal":
			_game.player_hp = mini(_game.player_hp + value, _game.player_max_hp)
			_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + value
		"heal_percent":
			var heal_value = int(ceil(float(_game.player_max_hp) * float(def.get("val", 0.30))))
			_game.player_hp = mini(_game.player_hp + heal_value, _game.player_max_hp)
			_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + heal_value
		"strength": _game.battle_strength += value
		"freeze":
			for enemy_index in _game.enemies.size():
				if int(_game.enemies[enemy_index].get("hp", 0)) > 0:
					_game._apply_freeze_to_enemy(enemy_index)
		"block": _game.player_block += value
		"thorns": _game.player_thorns += value
		"cleanse":
			_game.player_poison = 0; _game.player_burn = 0; _game.player_weak = 0; _game.player_vuln = 0
		"draw": _game.draw_cards(value)
		"crit": _game.player_crit_chance += float(def.get("val", 0.25))
		"dodge": _game.player_dodge = clampf(_game.player_dodge + float(def.get("val", 0.25)), 0.0, 0.8)
		"lifesteal": _game.player_lifesteal += value
		"regen": _game.player_regen += value
		"double_damage": _game.player_double_dmg = true
		"vulnerability":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0: enemy["vuln"] = maxi(int(enemy.get("vuln", 0)), value)
		"weaken":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0: enemy["dmg"] = maxi(1, int(enemy.get("dmg", 1)) - value)
		"max_hp":
			_game.player_max_hp += value
			_game.player_hp = mini(_game.player_max_hp, _game.player_hp + value)
		"pierce": _game.player_pierce_charges = value
		"execute":
			var alive = _game._alive_enemies()
			if not alive.is_empty():
				var target: Dictionary = alive[0]
				var target_index = _game.enemies.find(target)
				if target_index >= 0: _game.deal_damage_to(target_index, value, true)
		"max_energy": _game.max_energy = mini(_game.max_energy + value, 10)
		"clarity":
			_game.player_weak = 0
			_game.draw_cards(value)
		"damage_all":
			for enemy_index in range(_game.enemies.size()):
				if int(_game.enemies[enemy_index].get("hp", 0)) > 0: _game.deal_damage_to(enemy_index, value)
		"guard":
			_game.player_block += value
			_game.player_thorns += int(def.get("extra", 0))
		"energy_draw":
			_game.energy = mini(_game.energy + value, _game._energy_capacity())
			_game.draw_cards(int(def.get("draw", value)))
		"fortify":
			var fortify_heal = mini(value, _game.player_max_hp - _game.player_hp)
			_game.player_hp += fortify_heal
			_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + fortify_heal
			_game.player_block += value
		# V81: зелья архетипов.
		"oil_burn":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0:
					enemy["oil"] = int(enemy.get("oil", 0)) + int(def.get("oil", 1))
					enemy["burn"] = int(enemy.get("burn", 0)) + value
		"ash_burst":
			var burn_count = mini(int(def.get("count", 2)), _game.deck.size())
			var potion_synergy = _game._architecture_modules.get("synergy")
			for _ash_i in burn_count:
				var burned_card = str(_game.deck.pop_back())
				_game.exhaust_pile.append(burned_card)
				var bfx_p: Variant = _game._architecture_modules.get("card_burn_fx")
				if bfx_p != null: bfx_p.burn_card_visual(burned_card, -1)
				if potion_synergy != null: potion_synergy.on_card_burned(burned_card)
				var ash_alive = _game._alive_enemies()
				if not ash_alive.is_empty():
					var ash_target = _game.enemies.find(ash_alive[randi() % ash_alive.size()])
					if ash_target >= 0: _game.deal_damage_to(ash_target, value, true)
		"echo_return":
			for _echo_i in value:
				if _game.discard.is_empty(): break
				var echo_index = randi() % _game.discard.size()
				_game.hand.append(_game.discard[echo_index])
				_game.discard.remove_at(echo_index)
			_game.refresh_hand()
		"poison_double":
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0 and int(enemy.get("poison", 0)) > 0:
					enemy["poison"] = int(enemy["poison"]) * maxi(2, value)
		"keep_block":
			_game.player_block += value
			_game.set_meta("v81_keep_block_once", true)
		"bleed_heal":
			var bleeding = 0
			for enemy in _game.enemies:
				if int(enemy.get("hp", 0)) > 0:
					enemy["bleed"] = int(enemy.get("bleed", 0)) + value
					bleeding += 1
			var bleed_heal_value = mini(bleeding * value, _game.player_max_hp - _game.player_hp)
			_game.player_hp += bleed_heal_value
			_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + bleed_heal_value
		"curse_rage":
			var rage_curses = 0
			for held in _game.hand:
				var held_base = str(held).trim_suffix("+")
				if _game.CARDS.has(held_base) and bool(_game.CARDS[held_base].get("curse", false)): rage_curses += 1
			_game.battle_strength += rage_curses * value
		"curse_purge":
			var purged = 0
			var purge_synergy = _game._architecture_modules.get("synergy")
			for purge_i in range(_game.hand.size() - 1, -1, -1):
				var purge_name = str(_game.hand[purge_i])
				var purge_base = purge_name.trim_suffix("+")
				if _game.CARDS.has(purge_base) and bool(_game.CARDS[purge_base].get("curse", false)):
					var bfx_q: Variant = _game._architecture_modules.get("card_burn_fx")
					if bfx_q != null: bfx_q.burn_card_visual(purge_name, purge_i)
					_game.hand.remove_at(purge_i)
					_game.exhaust_pile.append(purge_name)
					purged += 1
					if purge_synergy != null: purge_synergy.on_card_burned(purge_name)
			_game.player_block += purged * value
			_game.refresh_hand()
		"abyss_energy":
			_game.energy = mini(_game.energy + value, 12)
			var abyss_pool: Array = _game._curse_card_pool()
			if not abyss_pool.is_empty(): _game.deck.append(str(abyss_pool[randi() % abyss_pool.size()]))
	if _game._resolve_battle_player_death(): return
	_game.play_sfx(_game.sfx_heal)
	_game._show_dialogue("Зелье использовано: %s · одноразовый предмет" % potion_name, 1.8, Color("bce9c7"))
	_game.refresh_potions()
	_game.update_ui()
	if _game._all_enemies_dead(): _game.win_floor()

func put_on(ename: String) -> void:
	if not _game.EQUIP_DEFS.has(ename): return
	var slot = str(_game.EQUIP_DEFS[ename].get("slot", ""))
	if slot == "" or not _game.EQUIP_SLOT_NAMES.has(slot): return
	var old_max_bonus = int(_game._equipment_bonus("max_hp"))
	_game.equipment[slot] = ename
	var new_max_bonus = int(_game._equipment_bonus("max_hp"))
	var max_delta = new_max_bonus - old_max_bonus
	if max_delta != 0:
		_game.player_max_hp = maxi(1, _game.player_max_hp + max_delta)
		_game.player_hp = clampi(_game.player_hp + maxi(0, max_delta), 1, _game.player_max_hp)
	_game.quest_counters["equip_count"] = _game.equipment.size()
	# Достижения за коллекцию предметов: считаем уникальные предметы за все забеги.
	if not (_game.meta.get("equip_seen", []) is Array): _game.meta["equip_seen"] = []
	if not ename in _game.meta["equip_seen"]: _game.meta["equip_seen"].append(ename)
	if _game.meta["equip_seen"].size() >= 10: _game.unlock_achievement("equip_10")
	if _game.meta["equip_seen"].size() >= 30: _game.unlock_achievement("equip_30")
	if _game.meta["equip_seen"].size() >= _game.EQUIP_DEFS.size(): _game.unlock_achievement("equip_54")
	_game.play_sfx(_game.sfx_chest)
	_game.refresh_hero_look()
	if _game.player_visual != null and is_instance_valid(_game.player_visual):
		_game.float_text(_game.player_visual.position + Vector2(-50, -180), "Надето: %s" % ename, _game.EQUIP_COLORS.get(slot, Color.WHITE))
	if not ename in _game.meta["cards_seen"]: _game.meta["cards_seen"].append(ename)
	if _game.equipment.size() >= 5: _game.unlock_achievement("collector")
	_game.check_quests()
	_game.update_ui()
	_game.save_run_file()

func _item_uid(category: String, display_name: String) -> String:
	# Внутренний ключ всегда включает категорию: card:ring of fire != equipment:ring of fire.
	return category.to_lower().strip_edges() + ":" + display_name.to_lower().strip_edges()

func _same_catalog_item(category_a: String, name_a: String, category_b: String, name_b: String) -> bool:
	return _game._item_uid(category_a, name_a) == _game._item_uid(category_b, name_b)

func _relic_value(effect_name: String) -> int:
	var total = 0
	for relic_name in _game.relics:
		if _game.RELICS.has(relic_name) and str(_game.RELICS[relic_name].get("eff", "")) == effect_name:
			total += int(_game.RELICS[relic_name].get("val", 0))
	return total

func _equipment_bonus(stat: String) -> float:
	var total = 0.0
	for slot in _game.equipment.keys():
		var item_name = str(_game.equipment[slot])
		var effects: Dictionary = _game.EQUIP_PASSIVES.get(item_name, {})
		total += float(effects.get(stat, 0.0))
	return total

func _crit_multiplier() -> float:
	return clampf(2.0 + _game._equipment_bonus("crit_damage"), 2.0, 3.0)

func _energy_capacity() -> int:
	var bonus = int(_game._equipment_bonus("energy"))
	for relic_name in _game.relics:
		if not _game.RELICS.has(relic_name): continue
		var relic_def: Dictionary = _game.RELICS[relic_name]
		# Шестерня Фёдора добавляет вместимость до начала хода, а не пытается
		# поднять уже заполненную энергию, которая затем обрезалась бы лимитом.
		if str(relic_def.get("eff", "")) in ["energy_per_turn", "risky_energy", "fedor_gear"]:
			bonus += int(relic_def.get("val", 0))
	for companion_name in _game.companions:
		if _game.NPC_DEFS.has(companion_name):
			var companion_def: Dictionary = _game.NPC_DEFS[companion_name]
			if str(companion_def.get("eff", "")) == "energy":
				bonus += int(companion_def.get("val", 0))
	return clampi(_game.max_energy + _game.player_energy_per_turn + bonus, 1, 10)

func _try_relic_revive() -> bool:
	if _game.revive_used or not _game.relics.has("Пепел феникса"): return false
	_game.revive_used = true
	var revive_pct = float(_game.RELICS.get("Пепел феникса", {}).get("val", 50)) / 100.0
	_game.player_hp = maxi(1, int(ceil(float(_game.player_max_hp) * revive_pct)))
	_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Пепел феникса: возрождение %d%% HP" % int(revive_pct * 100.0), Color(1.0, 0.65, 0.3))
	return true

func _inventory_bonus_summary() -> String:
	var lines: Array[String] = ["ПОЛУЧЕННЫЕ БОНУСЫ"]
	var bonus_rows: Array[String] = []
	var vals = {
		"Урон атак": _game.attack_bonus(),
		"Сила": _game.player_strength + int(_game._equipment_bonus("strength")),
		"Блок в начале хода": _game.stone_armor + _game.armor_per_turn(),
		"Шипы": _game.player_thorns + int(_game._equipment_bonus("thorns")),
		"Уклонение": int(round(clampf(_game.player_dodge + _game._equipment_bonus("dodge"), 0.0, 0.8) * 100.0)),
		"HP/ход": _game.player_regen + int(_game._equipment_bonus("regen")),
		"HP за атаку": _game.player_lifesteal + int(_game._equipment_bonus("lifesteal")),
		"Доп. добор/ход": _game.player_draw_per_turn + int(_game._equipment_bonus("draw")),
		"Яд на атаках": _game.player_attack_poison + int(_game._equipment_bonus("poison")),
		"Поджог на атаках": _game.player_attack_burn + int(_game._equipment_bonus("burn")),
		"Критический шанс": int(round(clampf(0.12 + _game.player_crit_chance + _game._equipment_bonus("crit") - 0.12, 0.0, 1.0) * 100.0)),
		"Энергия/ход сверх базы": _game.player_energy_per_turn + int(_game._equipment_bonus("energy")),
		"Добивание": int(_game._equipment_bonus("execute")),
		"Золото за убийство": int(_game._equipment_bonus("gold_kill")),
		"Золото за победу": int(_game._equipment_bonus("gold_win"))
	}
	for stat_name in vals.keys():
		var stat_value = int(vals[stat_name])
		if stat_value > 0: bonus_rows.append("• %s: +%d" % [stat_name, stat_value])
	if _game._equipment_bonus("crit_damage") > 0.0: bonus_rows.append("• Критический урон: ×%.2f" % _game._crit_multiplier())
	if _game._equipment_bonus("pierce") > 0.0: bonus_rows.append("• Пробивание блока")
	if _game.player_double_dmg: bonus_rows.append("• Двойной урон в текущем бою")
	if _game.player_block > 0: bonus_rows.append("• Текущий блок: %d" % _game.player_block)
	if bonus_rows.is_empty(): lines.append("Пока нет дополнительных положительных эффектов. Полученные улучшения появятся здесь.")
	else: lines.append("\n".join(bonus_rows))
	if not _game.equipment.is_empty():
		lines.append("\nЭКИПИРОВКА")
		for slot in _game.EQUIP_SLOTS_ORDER:
			if _game.equipment.has(slot):
				var item_name = str(_game.equipment[slot])
				lines.append("• %s — %s" % [item_name, str(_game.EQUIP_DEFS.get(item_name, {}).get("desc", ""))])
	if not _game.relics.is_empty():
		lines.append("\nРЕЛИКВИИ")
		for relic_name in _game.relics:
			lines.append("• %s — %s" % [str(relic_name), str(_game.RELICS.get(relic_name, {}).get("desc", "Эффект не описан"))])
	if not _game.potions.is_empty(): lines.append("\nЗЕЛЬЯ: " + ", ".join(_game.potions))
	lines.append("\nКОЛОДА: %d · Рука: %d · Сброс: %d · Сожжено: %d" % [_game.deck.size(), _game.hand.size(), _game.discard.size(), _game.exhaust_pile.size()])
	return "\n".join(lines)

func armor_per_turn() -> int:
	return int(_game._equipment_bonus("block"))

func _talents_summary() -> String:
	if _game.player_race == "": return "Наследие: раса ещё не выбрана"
	var heritage = _game._race_heritage(_game.player_race)
	var progress = _game._ensure_race_progress(_game.player_race)
	var owned: Array = progress.get("talents", [])
	var lines = "Наследие: %s\nОчки: %d\n\n" % [heritage, int(progress["points"])]
	for branch in _game.RACE_TREES[heritage]["branches"]:
		lines += str(branch["name"]) + ":\n"
		var found = false
		for talent in branch["tiers"]:
			if str(talent["id"]) in owned:
				lines += "• %s\n" % str(talent["name"])
				found = true
		if not found: lines += "— пока нет —\n"
	if bool(progress["crown"]): lines += "\nКорона: получена"
	return lines

func _class_name() -> String:
	return "—"

func refresh_potions() -> void:
	if _game.run_finished:
		_game.potions.clear()
		if _game.potion_box != null and is_instance_valid(_game.potion_box):
			for child in _game.potion_box.get_children(): child.queue_free()
			_game.potion_box.visible = false
		if _game.potion_bag_button != null and is_instance_valid(_game.potion_bag_button):
			_game.potion_bag_button.visible = false
		return
	if _game.potion_box != null and is_instance_valid(_game.potion_box):
		for child in _game.potion_box.get_children(): child.queue_free()
		_game.potion_box.visible = false
	if _game.potion_bag_button != null and is_instance_valid(_game.potion_bag_button):
		_game.potion_bag_button.visible = true
		_game.potion_bag_button.disabled = _game.potions.is_empty() or _game.busy
		_game.potion_bag_button.tooltip_text = "Сумка алхимика: %d из %d зелий. Нажми, чтобы выбрать флакон и использовать его в бою." % [_game.potions.size(), _game.MAX_POTIONS]
	if _game.potion_bag_count_label != null and is_instance_valid(_game.potion_bag_count_label):
		_game.potion_bag_count_label.text = "%d / %d" % [_game.potions.size(), _game.MAX_POTIONS]
	if _game.potion_field_title != null and is_instance_valid(_game.potion_field_title):
		_game.potion_field_title.text = ""
		_game.potion_field_title.visible = false

func _toggle_battle_potion_bag() -> void:
	if _game.potion_bag_popup != null and is_instance_valid(_game.potion_bag_popup):
		_game._close_battle_potion_bag()
	else:
		_game._show_battle_potion_bag()

func _close_battle_potion_bag() -> void:
	if _game.potion_bag_popup != null and is_instance_valid(_game.potion_bag_popup):
		_game.potion_bag_popup.queue_free()
	_game.potion_bag_popup = null

## V79: «Сумка алхимика» — пять ячеек-флаконов в ряд, как пояс зелий в роглайках.
## Каждая ячейка: флакон на светящейся подставке цвета зелья, имя, эффект и «Выпить» при наведении.
## Пустые ячейки видны, чтобы было понятно, сколько ещё влезет.
const BAG_GOLD := Color("e0b25a")
const BAG_VELLUM := Color("ffe5ab")
const BAG_INK := Color("090713")
const BAG_FONT_PATH := "res://assets/fonts/CormorantSC-Bold.ttf"

func _bag_font() -> Font:
	if ResourceLoader.exists(BAG_FONT_PATH):
		return load(BAG_FONT_PATH) as Font
	return null

func _bag_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load(path) == OK:
			return ImageTexture.create_from_image(img)
	return null

func _bag_label(text_value: String, font_size: int, colour: Color, rect: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER, title_font := false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if title_font:
		var f := _bag_font()
		if f != null:
			label.add_theme_font_override("font", f)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", BAG_INK)
	label.add_theme_constant_override("outline_size", 4 if title_font else 3)
	return label

func _bag_box(fill: Color, edge: Color, radius := 10, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = 8
	return box

func _show_battle_potion_bag() -> void:
	_game._close_battle_potion_bag()
	if _game.potions.is_empty() or _game.run_finished or _game.busy or _game._all_enemies_dead():
		return
	var popup = Control.new()
	popup.name = "BattlePotionBagPopup"
	popup.size = Vector2(_game.VW, _game.VH)
	popup.z_index = 180
	popup.z_as_relative = false
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_to_group("battle_overlay_hide")
	_game.add_child(popup)
	_game.potion_bag_popup = popup
	var shade = ColorRect.new()
	shade.name = "BattlePotionBagOutsideDismiss"
	shade.size = Vector2(_game.VW, _game.VH)
	shade.color = Color(0.01, 0.005, 0.03, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_game._close_battle_potion_bag())
	popup.add_child(shade)

	var slots: int = _game.MAX_POTIONS
	var slot_w := 158.0
	var slot_h := 252.0
	var slot_gap := 14.0
	var pad := 30.0
	var panel := Panel.new()
	panel.name = "BattlePotionBagPanel"
	panel.size = Vector2(pad * 2.0 + float(slots) * slot_w + float(slots - 1) * slot_gap, 392.0)
	var bag_ui_scale: float = _game._battle_display_ui_scale()
	panel.scale = Vector2(bag_ui_scale, bag_ui_scale)
	panel.position = Vector2(maxf(18.0, (_game.VW - panel.size.x * bag_ui_scale) * 0.5), maxf(18.0, (_game.VH - panel.size.y * bag_ui_scale) * 0.5 - 12.0 * bag_ui_scale))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := _bag_box(Color("0d0915", 0.97), Color(BAG_GOLD, 0.60), 12, 1)
	panel_style.shadow_size = 18
	panel_style.shadow_color = Color(0, 0, 0, 0.7)
	panel.add_theme_stylebox_override("panel", panel_style)
	popup.add_child(panel)
	# Золотые уголки из набора интерфейса.
	var tl := _bag_tex("res://assets/ui/v60/decor_v60/corner_gold_tl.png")
	var tr := _bag_tex("res://assets/ui/v60/decor_v60/corner_gold_tr.png")
	if tl != null and tr != null:
		var cs := Vector2(44, 44)
		for spec in [[tl, Vector2(-6, -6), false], [tr, Vector2(panel.size.x - cs.x + 6, -6), false], [tr, Vector2(-6, panel.size.y - cs.y + 6), true], [tl, Vector2(panel.size.x - cs.x + 6, panel.size.y - cs.y + 6), true]]:
			var corner := TextureRect.new()
			corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			corner.stretch_mode = TextureRect.STRETCH_SCALE
			corner.texture = spec[0]
			corner.position = spec[1]
			corner.size = cs
			corner.flip_h = bool(spec[2])
			corner.flip_v = bool(spec[2])
			corner.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(corner)

	var title := _bag_label("СУМКА АЛХИМИКА", 28, BAG_VELLUM, Rect2(0, 12, panel.size.x, 36), HORIZONTAL_ALIGNMENT_CENTER, true)
	title.name = "BattlePotionBagWindowTitle"
	panel.add_child(title)
	var divider := _bag_tex("res://assets/ui/v60/decor_v60/divider_gold_short.png")
	if divider != null:
		var d := TextureRect.new()
		d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		d.stretch_mode = TextureRect.STRETCH_SCALE
		d.texture = divider
		d.size = Vector2(300, 36)
		d.position = Vector2((panel.size.x - 300.0) * 0.5, 44)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(d)
	var count_label := _bag_label("%d / %d" % [_game.potions.size(), slots], 15, Color("cdbfe0"), Rect2(pad, 20, 120, 24), HORIZONTAL_ALIGNMENT_LEFT, true)
	count_label.name = "BattlePotionBagCountLabel"
	panel.add_child(count_label)

	var close = Button.new()
	close.name = "BattlePotionBagClose"
	close.text = "✕"
	close.tooltip_text = "Закрыть"
	close.position = Vector2(panel.size.x - pad - 34.0, 16.0)
	close.size = Vector2(34.0, 34.0)
	close.focus_mode = Control.FOCUS_NONE
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.set_meta("runi_keep_legacy_skin", true)
	var close_box := _bag_box(Color("150f1f", 0.9), Color("8f74b8", 0.7), 17, 1)
	close_box.shadow_size = 0
	var close_hover := close_box.duplicate() as StyleBoxFlat
	close_hover.border_color = BAG_GOLD
	close_hover.bg_color = Color("2a1d38", 1.0)
	close.add_theme_stylebox_override("normal", close_box)
	close.add_theme_stylebox_override("hover", close_hover)
	close.add_theme_stylebox_override("pressed", close_hover)
	close.add_theme_stylebox_override("focus", close_box)
	close.add_theme_font_size_override("font_size", 16)
	close.add_theme_color_override("font_color", Color("d9cdea"))
	close.add_theme_color_override("font_hover_color", Color.WHITE)
	close.pressed.connect(_game._close_battle_potion_bag)
	panel.add_child(close)

	var row_y := 92.0
	var visible_potion_count = mini(_game.potions.size(), slots)
	for i in range(slots):
		var slot_x := pad + float(i) * (slot_w + slot_gap)
		if i >= visible_potion_count:
			var empty := Panel.new()
			empty.name = "BattlePotionBagEmpty_%d" % i
			empty.position = Vector2(slot_x, row_y)
			empty.size = Vector2(slot_w, slot_h)
			empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var eb := _bag_box(Color("0f0b17", 0.6), Color("3e3350", 0.7), 10, 1)
			eb.shadow_size = 0
			empty.add_theme_stylebox_override("panel", eb)
			panel.add_child(empty)
			var socket := Panel.new()
			socket.position = Vector2((slot_w - 76.0) * 0.5, 44)
			socket.size = Vector2(76, 76)
			socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sk := _bag_box(Color(0, 0, 0, 0.25), Color("3e3350", 0.8), 38, 1)
			sk.shadow_size = 0
			socket.add_theme_stylebox_override("panel", sk)
			empty.add_child(socket)
			empty.add_child(_bag_label("Пустая ячейка", 14, Color("6f6683"), Rect2(0, 140, slot_w, 24), HORIZONTAL_ALIGNMENT_CENTER, true))
			continue
		var pname: String = str(_game.potions[i])
		if not _game.POTION_DEFS.has(pname):
			continue
		var pdef: Dictionary = _game.POTION_DEFS[pname]
		var accent: Color = Color(pdef.get("color", Color("b48ada")))
		var item_button := Button.new()
		item_button.name = "BattlePotionBagItem_%d" % i
		item_button.text = ""
		item_button.position = Vector2(slot_x, row_y)
		item_button.size = Vector2(slot_w, slot_h)
		item_button.focus_mode = Control.FOCUS_NONE
		item_button.clip_contents = false
		item_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		item_button.set_meta("runi_keep_legacy_skin", true)
		var effect_display: String = str(pdef.get("desc", ""))
		if pname == "Дымовая бомба":
			effect_display = "Обычные враги пропускают 1 ход. Боссы ослабляются."
		item_button.tooltip_text = "%s\n%s\nОдноразовое зелье: нажми, чтобы выпить." % [pname, effect_display]
		var item_style := _bag_box(Color("160f22", 0.97), Color(accent, 0.55), 10, 1)
		item_style.shadow_size = 4
		var item_hover := item_style.duplicate() as StyleBoxFlat
		item_hover.bg_color = Color("22172f", 1.0)
		item_hover.border_color = accent.lightened(0.25)
		item_hover.set_border_width_all(2)
		item_hover.shadow_color = Color(accent, 0.45)
		item_hover.shadow_size = 16
		item_button.add_theme_stylebox_override("normal", item_style)
		item_button.add_theme_stylebox_override("hover", item_hover)
		item_button.add_theme_stylebox_override("focus", item_style)
		item_button.add_theme_stylebox_override("pressed", item_hover)
		# Номер ячейки в уголке.
		item_button.add_child(_bag_label(str(i + 1), 13, Color("8f84a3"), Rect2(8, 4, 20, 20), HORIZONTAL_ALIGNMENT_LEFT, true))
		# Светящаяся подставка цвета зелья.
		var socket_glow := Panel.new()
		socket_glow.name = "PotionSocketGlow"
		socket_glow.position = Vector2((slot_w - 96.0) * 0.5, 22)
		socket_glow.size = Vector2(96, 96)
		socket_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gb := StyleBoxFlat.new()
		gb.bg_color = Color(accent.r, accent.g, accent.b, 0.16)
		gb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
		gb.set_border_width_all(1)
		gb.set_corner_radius_all(48)
		gb.shadow_color = Color(accent.r, accent.g, accent.b, 0.35)
		gb.shadow_size = 14
		socket_glow.add_theme_stylebox_override("panel", gb)
		item_button.add_child(socket_glow)
		var bottle := TextureRect.new()
		bottle.name = "PotionBottleArt"
		bottle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bottle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bottle.texture = _game._potion_art_texture(pdef)
		if bottle.texture == null:
			bottle.texture = _game._potion_pixel_icon_texture(pdef)
		bottle.position = Vector2((slot_w - 80.0) * 0.5, 30)
		bottle.size = Vector2(80, 80)
		bottle.pivot_offset = Vector2(40, 40)
		bottle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_button.add_child(bottle)
		var item_name := _bag_label(pname, 17, Color("f4ead9"), Rect2(8, 124, slot_w - 16, 44), HORIZONTAL_ALIGNMENT_CENTER, true)
		item_name.name = "PotionName"
		item_button.add_child(item_name)
		var line := ColorRect.new()
		line.color = Color(accent.r, accent.g, accent.b, 0.45)
		line.position = Vector2(30, 170)
		line.size = Vector2(slot_w - 60, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_button.add_child(line)
		var item_effect := _bag_label(effect_display, 13, Color("cbbfdc"), Rect2(10, 176, slot_w - 20, 46), HORIZONTAL_ALIGNMENT_CENTER)
		item_effect.name = "PotionEffect"
		item_effect.clip_text = true
		item_effect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		item_effect.max_lines_visible = 3
		item_effect.add_theme_font_size_override("font_size", 12)
		item_button.add_child(item_effect)
		var drink := _bag_label("ВЫПИТЬ", 15, BAG_GOLD, Rect2(0, slot_h - 28, slot_w, 22), HORIZONTAL_ALIGNMENT_CENTER, true)
		drink.name = "PotionDrinkHint"
		drink.modulate.a = 0.35
		item_button.add_child(drink)
		item_button.mouse_entered.connect(func() -> void:
			var tw: Tween = item_button.create_tween().set_parallel(true)
			tw.tween_property(bottle, "scale", Vector2(1.12, 1.12), 0.12)
			tw.tween_property(bottle, "position:y", 24.0, 0.12)
			tw.tween_property(drink, "modulate:a", 1.0, 0.12))
		item_button.mouse_exited.connect(func() -> void:
			var tw: Tween = item_button.create_tween().set_parallel(true)
			tw.tween_property(bottle, "scale", Vector2.ONE, 0.12)
			tw.tween_property(bottle, "position:y", 30.0, 0.12)
			tw.tween_property(drink, "modulate:a", 0.35, 0.12))
		var index = i
		item_button.pressed.connect(func() -> void:
			_game._close_battle_potion_bag()
			_game.use_potion(index))
		panel.add_child(item_button)
	panel.add_child(_bag_label("Нажми на флакон, чтобы выпить его сразу в этом бою  ·  клик мимо окна — закрыть", 13, Color("9d91b3"), Rect2(0, panel.size.y - 40, panel.size.x, 24)))
	# Появление: лёгкий подъём и проявление.
	panel.modulate.a = 0.0
	var appear_y: float = panel.position.y
	panel.position.y = appear_y + 14.0
	var appear: Tween = panel.create_tween().set_parallel(true)
	appear.tween_property(panel, "modulate:a", 1.0, 0.16)
	appear.tween_property(panel, "position:y", appear_y, 0.18).set_ease(Tween.EASE_OUT)

## Окно «сумка полна — какое зелье заменить?». Показывает новое зелье и пять флаконов сумки;
## клик по флакону вызывает on_replace(индекс_слота). «ОСТАВИТЬ КАК ЕСТЬ» ничего не меняет.
func show_potion_replace_dialog(new_potion: String, on_replace: Callable, on_cancel: Callable = Callable()) -> void:
	var old_dialog: Node = _game.get_node_or_null("PotionReplaceDialog")
	if old_dialog != null:
		old_dialog.queue_free()
	var overlay := ColorRect.new()
	overlay.name = "PotionReplaceDialog"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0.01, 0.0, 0.03, 0.78)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 420
	overlay.z_as_relative = false
	_game.add_child(overlay)
	var close_fn := func(cancelled: bool) -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
		if cancelled and on_cancel.is_valid():
			on_cancel.call()
	var slots: int = _game.MAX_POTIONS
	var slot_w := 170.0
	var slot_h := 214.0
	var gap := 14.0
	var pad := 34.0
	var panel := Panel.new()
	panel.size = Vector2(pad * 2.0 + float(slots) * slot_w + float(slots - 1) * gap, 520.0)
	panel.position = Vector2((float(_game.VW) - panel.size.x) * 0.5, (float(_game.VH) - panel.size.y) * 0.5)
	var ps := _bag_box(Color("0d0915", 0.98), Color(BAG_GOLD, 0.7), 12, 2)
	ps.shadow_size = 22
	panel.add_theme_stylebox_override("panel", ps)
	overlay.add_child(panel)
	panel.add_child(_bag_label("СУМКА ПОЛНА", 30, BAG_VELLUM, Rect2(0, 12, panel.size.x, 40), HORIZONTAL_ALIGNMENT_CENTER, true))
	panel.add_child(_bag_label("Выбери зелье, которое нужно заменить на новое. Заменённое пропадёт.", 15, Color("cdbfe0"), Rect2(pad, 52, panel.size.x - pad * 2.0, 26)))
	# Новое зелье
	var ndef: Dictionary = _game.POTION_DEFS.get(new_potion, {})
	var ncol: Color = Color(ndef.get("color", Color("8fc8ff")))
	var nbox := Panel.new()
	nbox.position = Vector2((panel.size.x - 520.0) * 0.5, 86)
	nbox.size = Vector2(520, 96)
	nbox.add_theme_stylebox_override("panel", _bag_box(Color(ncol.r * 0.12, ncol.g * 0.12, ncol.b * 0.12, 0.95), Color(ncol, 0.85), 10, 2))
	panel.add_child(nbox)
	var nring := Panel.new()
	nring.position = Vector2(14, 10)
	nring.size = Vector2(76, 76)
	nring.clip_contents = true
	var nrs := StyleBoxFlat.new()
	nrs.bg_color = Color(ncol.r * 0.25, ncol.g * 0.25, ncol.b * 0.25, 0.92)
	nrs.border_color = Color(ncol, 0.9)
	nrs.set_border_width_all(2)
	nrs.set_corner_radius_all(38)
	nring.add_theme_stylebox_override("panel", nrs)
	nring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nbox.add_child(nring)
	nring.add_child(_potion_icon_rect(ndef, Vector2(8, 8), Vector2(60, 60)))
	nbox.add_child(_bag_label("НОВОЕ:  " + new_potion, 19, Color("f4ead9"), Rect2(104, 8, 400, 30), HORIZONTAL_ALIGNMENT_LEFT, true))
	var nd := _bag_label(str(ndef.get("desc", "")), 14, Color("cbbfdc"), Rect2(104, 38, 400, 50), HORIZONTAL_ALIGNMENT_LEFT)
	nd.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	nbox.add_child(nd)
	# Слоты сумки
	for i in range(mini(slots, _game.potions.size())):
		var pname: String = str(_game.potions[i])
		var pdef: Dictionary = _game.POTION_DEFS.get(pname, {})
		var accent: Color = Color(pdef.get("color", Color("b48ada")))
		var b := Button.new()
		b.name = "ReplacePotionSlot_%d" % i
		b.position = Vector2(pad + float(i) * (slot_w + gap), 206)
		b.size = Vector2(slot_w, slot_h)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_contents = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = "Заменить «%s» на «%s»" % [pname, new_potion]
		var nrm := _bag_box(Color("160f22", 0.97), Color(accent, 0.55), 10, 1)
		var hov := nrm.duplicate() as StyleBoxFlat
		hov.bg_color = Color("2a1520", 1.0)
		hov.border_color = Color("e2737b")
		hov.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", nrm)
		b.add_theme_stylebox_override("hover", hov)
		b.add_theme_stylebox_override("pressed", hov)
		b.add_theme_stylebox_override("focus", nrm)
		var ring := Panel.new()
		ring.position = Vector2((slot_w - 80.0) * 0.5, 14)
		ring.size = Vector2(80, 80)
		ring.clip_contents = true
		var rs := StyleBoxFlat.new()
		rs.bg_color = Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.9)
		rs.border_color = Color(accent, 0.8)
		rs.set_border_width_all(2)
		rs.set_corner_radius_all(40)
		ring.add_theme_stylebox_override("panel", rs)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ring)
		ring.add_child(_potion_icon_rect(pdef, Vector2(8, 8), Vector2(64, 64)))
		b.add_child(_bag_label(pname, 15, Color("f4ead9"), Rect2(6, 100, slot_w - 12, 38), HORIZONTAL_ALIGNMENT_CENTER, true))
		var eff := _bag_label(str(pdef.get("desc", "")), 12, Color("cbbfdc"), Rect2(8, 138, slot_w - 16, 50), HORIZONTAL_ALIGNMENT_CENTER)
		eff.clip_text = true
		eff.max_lines_visible = 3
		b.add_child(eff)
		b.add_child(_bag_label("ЗАМЕНИТЬ", 14, Color("e2737b"), Rect2(0, slot_h - 24, slot_w, 20), HORIZONTAL_ALIGNMENT_CENTER, true))
		var slot_index := i
		b.pressed.connect(func() -> void:
			close_fn.call(false)
			on_replace.call(slot_index))
		panel.add_child(b)
	var keep := Button.new()
	keep.name = "ReplacePotionCancel"
	keep.text = "ОСТАВИТЬ КАК ЕСТЬ"
	keep.position = Vector2((panel.size.x - 300.0) * 0.5, panel.size.y - 70.0)
	keep.size = Vector2(300, 48)
	keep.add_theme_font_size_override("font_size", 16)
	_game._style_clean_gothic_button(keep, Color("bd6878"))
	keep.pressed.connect(func() -> void: close_fn.call(true))
	panel.add_child(keep)
	panel.modulate.a = 0.0
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, 0.16)

func _potion_icon_rect(pdef: Dictionary, pos: Vector2, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture = _game._potion_art_texture(pdef)
	if r.texture == null:
		r.texture = _game._potion_pixel_icon_texture(pdef)
	r.position = pos
	r.size = sz
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# V86: новая карточка архива реликвий. Раньше поверх подписи ложилась ажурная рамка-текстура,
# и названия тонули в узоре. Теперь: чёткая рамка цвета редкости, иконка в круглом медальоне,
# подпись под ней в отдельной полосе, отметка «найдена» в углу. Орнамент — только цветная полоска сверху.
func _make_relic_archive_cell(r_name: String, rarity: String, tint: Color, owned: bool, discovered: bool) -> Button:
	var cw := 144.0
	var ch := 136.0
	var cell := Button.new()
	cell.name = "RelicArchiveCell"
	cell.text = ""
	cell.custom_minimum_size = Vector2(cw, ch)
	cell.size = Vector2(cw, ch)
	cell.clip_contents = true
	cell.tooltip_text = r_name if discovered else "Неизвестная реликвия"
	cell.focus_mode = Control.FOCUS_NONE
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var edge: Color = tint if discovered else Color("48506a")
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(edge.r * 0.10 + 0.045, edge.g * 0.10 + 0.045, edge.b * 0.10 + 0.07, 0.98)
	normal.border_color = Color(edge.r, edge.g, edge.b, 0.80 if discovered else 0.55)
	normal.set_border_width_all(2)
	normal.border_width_top = 4
	normal.set_corner_radius_all(9)
	normal.shadow_color = Color(edge.r, edge.g, edge.b, 0.22 if discovered else 0.0)
	normal.shadow_size = 6
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.10)
	hover.border_color = edge.lightened(0.30)
	hover.shadow_size = 12
	hover.shadow_color = Color(edge.r, edge.g, edge.b, 0.45 if discovered else 0.1)
	cell.add_theme_stylebox_override("normal", normal)
	cell.add_theme_stylebox_override("hover", hover)
	cell.add_theme_stylebox_override("pressed", hover)
	cell.add_theme_stylebox_override("focus", hover)
	# Медальон под иконку.
	var medal := Panel.new()
	medal.position = Vector2((cw - 64.0) * 0.5, 12)
	medal.size = Vector2(64, 64)
	medal.clip_contents = true
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ms := StyleBoxFlat.new()
	ms.bg_color = Color(0.02, 0.02, 0.05, 0.85)
	ms.border_color = Color(edge.r, edge.g, edge.b, 0.65)
	ms.set_border_width_all(1)
	ms.set_corner_radius_all(32)
	medal.add_theme_stylebox_override("panel", ms)
	cell.add_child(medal)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = _game._fit_ui_icon_texture(_game._relic_art_texture(r_name, rarity), Vector2i(48, 48))
	art.position = Vector2(8, 8)
	art.size = Vector2(48, 48)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.modulate = Color.WHITE if discovered else Color(0.0, 0.0, 0.0, 0.55)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.add_child(art)
	# Подпись — в нижней полосе, 2 строки максимум, без наложений.
	var strip := ColorRect.new()
	strip.position = Vector2(4, 82)
	strip.size = Vector2(cw - 8.0, ch - 86.0)
	strip.color = Color(0, 0, 0, 0.28)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(strip)
	var name_lbl := Label.new()
	name_lbl.text = r_name if discovered else "???"
	name_lbl.position = Vector2(8, 84)
	name_lbl.size = Vector2(cw - 16.0, ch - 90.0)
	name_lbl.add_theme_font_size_override("font_size", 13 if r_name.length() <= 16 else 11)
	name_lbl.add_theme_color_override("font_color", Color("f0e6d0") if discovered else Color("8d94aa"))
	name_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 1.0))
	name_lbl.add_theme_constant_override("outline_size", 3)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.max_lines_visible = 2
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.clip_text = true
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(name_lbl)
	if owned:
		var mark := Label.new()
		mark.text = "✓"
		mark.position = Vector2(cw - 26.0, 8)
		mark.size = Vector2(20, 20)
		mark.add_theme_font_size_override("font_size", 16)
		mark.add_theme_color_override("font_color", Color("9ae0a6"))
		mark.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 1.0))
		mark.add_theme_constant_override("outline_size", 3)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(mark)
	# Мягкое «дыхание» свечения у легендарных находок.
	if discovered and rarity == "legendary":
		var pulse: Tween = cell.create_tween().set_loops()
		pulse.tween_property(medal, "modulate", Color(1.25, 1.15, 0.95, 1.0), 1.3).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(medal, "modulate", Color(1, 1, 1, 1), 1.3).set_trans(Tween.TRANS_SINE)
	return cell

func show_relics_panel() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var dim = ColorRect.new()
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game._add_scene_backdrop(dim, _game.TITLE_BACKGROUND_ART, 0.78)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	var panel = Panel.new()
	panel.clip_contents = true
	panel.position = Vector2(_game.VW / 2.0 - 620.0, _game.VH / 2.0 - 390.0)
	panel.size = Vector2(1240, 780)
	_game._style_fantasy_panel(panel, Color("101624"), Color("b48a45"), 16)
	dim.add_child(panel)

	var title = Label.new()
	title.text = "АРХИВ РЕЛИКВИЙ"
	title.position = Vector2(24, 14)
	title.size = Vector2(820, 34)
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(title,"relics",Vector2(-42,0))
	title.position.x += 42
	title.size.x -= 42
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("f2cb78"))
	panel.add_child(title)
	var subtitle = Label.new()
	subtitle.text = "Изучено за все забеги: %d / %d    ·    Сейчас с собой: %d" % [_game.meta.get("relics_seen", []).size(), _game.RELICS.size(), _game.relics.size()]
	subtitle.position = Vector2(26, 50)
	subtitle.size = Vector2(860, 26)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("b7c1d8"))
	panel.add_child(subtitle)

	var list_panel = Panel.new()
	list_panel.clip_contents = true
	list_panel.position = Vector2(22, 88)
	list_panel.size = Vector2(650, 640)
	_game._style_fantasy_panel(list_panel, Color("151c2d"), Color("465477"), 12)
	panel.add_child(list_panel)
	var sc = ScrollContainer.new()
	sc.position = Vector2(12, 12)
	sc.size = Vector2(626, 610)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	list_panel.add_child(sc)
	var relic_grid = GridContainer.new()
	relic_grid.columns = 4
	relic_grid.custom_minimum_size = Vector2(606, 0)
	relic_grid.add_theme_constant_override("h_separation", 8)
	relic_grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(relic_grid)

	var detail = Panel.new()
	detail.clip_contents = true
	detail.position = Vector2(694, 88)
	detail.size = Vector2(524, 640)
	_game._style_fantasy_panel(detail, Color("171b2b"), Color("665a82"), 12)
	panel.add_child(detail)
	var detail_art = TextureRect.new()
	detail_art.clip_contents = true
	detail_art.position = Vector2(164, 24)
	detail_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_art.size = Vector2(190, 166)
	detail_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	detail.add_child(detail_art)
	var detail_name = Label.new()
	detail_name.position = Vector2(20, 198)
	detail_name.size = Vector2(484, 40)
	detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_name.add_theme_font_size_override("font_size", 22)
	(detail_name as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_name.clip_text = true
	detail.add_child(detail_name)
	var detail_rarity = Label.new()
	detail_rarity.position = Vector2(20, 240)
	detail_rarity.size = Vector2(484, 28)
	detail_rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_rarity.add_theme_font_size_override("font_size", 15)
	detail.add_child(detail_rarity)
	var detail_status = Label.new()
	detail_status.position = Vector2(20, 272)
	detail_status.size = Vector2(484, 26)
	detail_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_status.add_theme_font_size_override("font_size", 13)
	detail.add_child(detail_status)
	var detail_desc_scroll = ScrollContainer.new()
	detail_desc_scroll.position = Vector2(24, 316)
	detail_desc_scroll.size = Vector2(476, 76)
	detail_desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_desc_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	detail_desc_scroll.clip_contents = true
	detail.add_child(detail_desc_scroll)
	var detail_desc = Label.new()
	detail_desc.size = Vector2(456, 130)
	detail_desc.custom_minimum_size = Vector2(456, 130)
	detail_desc.add_theme_font_size_override("font_size", 14)
	detail_desc.add_theme_color_override("font_color", Color("f0edff"))
	detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_desc_scroll.add_child(detail_desc)
	var lore_head = Label.new()
	lore_head.text = "ЛЕГЕНДА"
	lore_head.position = Vector2(24, 404)
	lore_head.size = Vector2(470, 24)
	lore_head.add_theme_font_size_override("font_size", 12)
	lore_head.add_theme_color_override("font_color", Color("e4bd70"))
	detail.add_child(lore_head)
	var detail_lore_scroll = ScrollContainer.new()
	detail_lore_scroll.position = Vector2(24, 430)
	detail_lore_scroll.size = Vector2(476, 108)
	detail_lore_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_lore_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	detail_lore_scroll.clip_contents = true
	detail.add_child(detail_lore_scroll)
	var detail_lore = Label.new()
	detail_lore.size = Vector2(456, 180)
	detail_lore.custom_minimum_size = Vector2(456, 180)
	detail_lore.add_theme_font_size_override("font_size", 12)
	detail_lore.add_theme_color_override("font_color", Color("c4cce0"))
	detail_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_lore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_lore_scroll.add_child(detail_lore)
	var detail_source = Label.new()
	detail_source.position = Vector2(24, 552)
	detail_source.size = Vector2(476, 54)
	detail_source.add_theme_font_size_override("font_size", 11)
	detail_source.add_theme_color_override("font_color", Color("9daac7"))
	detail_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_source.clip_text = true
	detail.add_child(detail_source)

	var update_detail = func(relic_name: String) -> void:
		var rdef: Dictionary = _game.RELICS[relic_name]
		var rarity = str(rdef.get("rarity", "common"))
		var owned = relic_name in _game.relics
		var discovered: bool = relic_name in _game.meta.get("relics_seen", [])
		var tint: Color = _game.RARITY_COLORS.get(rarity, Color("d8a83a"))
		detail_art.texture = _game._relic_art_texture(relic_name, rarity)
		detail_art.modulate = Color.WHITE if discovered else Color(0.50, 0.54, 0.66, 0.78)
		detail_name.text = relic_name if discovered else "??? · Неизвестная реликвия"
		detail_name.add_theme_color_override("font_color", tint if discovered else Color("c1c5d3"))
		detail_rarity.text = "Редкость: %s" % str(_game.RARITY_NAMES.get(rarity, rarity)) if discovered else "Редкость не раскрыта"
		detail_rarity.add_theme_color_override("font_color", tint if discovered else Color("8b91a4"))
		if owned: detail_status.text = "✓ Найдена · есть в текущем забеге"
		elif discovered: detail_status.text = "✓ Уже встречалась в прошлых забегах"
		else: detail_status.text = "Ещё не найдено"
		detail_status.add_theme_color_override("font_color", Color("88df9b") if discovered else Color("8b91a4"))
		detail_desc.text = str(rdef.get("desc", "Свойства неизвестны")) if discovered else "Свойства неизвестны. Найдите эту реликвию в забеге, чтобы раскрыть её силу."
		detail_lore.text = str(_game.RELIC_LORE.get(relic_name, "Древний артефакт, переживший смену многих хозяев Замка.")) if discovered else "В архивах сохранился лишь силуэт этой находки."
		detail_source.text = "Где искать: %s" % str(rdef.get("obtain", "Неизвестно")) if discovered else "Местонахождение неизвестно"

	for r_name_raw in _game.RELICS:
		var r_name = str(r_name_raw)
		var rdef: Dictionary = _game.RELICS[r_name]
		if bool(rdef.get("coop", false)) and not NetSession.coop_active() and not (r_name in _game.relics): continue
		var rarity = str(rdef.get("rarity", "common"))
		var owned = r_name in _game.relics
		var discovered: bool = r_name in _game.meta.get("relics_seen", [])
		var tint: Color = _game.RARITY_COLORS.get(rarity, Color("d8a83a"))
		var cell = _make_relic_archive_cell(r_name, rarity, tint, owned, discovered)
		var selected_relic = r_name
		cell.pressed.connect(func() -> void: update_detail.call(selected_relic))
		relic_grid.add_child(cell)
	var close = Button.new()
	close.text = "Закрыть"
	close.position = Vector2(548, 738)
	close.size = Vector2(144, 34)
	_game.style_button(close, Color("d8a83a"))
	close.pressed.connect(func() -> void:
		dim.queue_free()
		_game.settings_panel = null)
	panel.add_child(close)
	var first_relic = str(_game.RELICS.keys()[0]) if not _game.RELICS.is_empty() else ""
	if first_relic != "": update_detail.call(first_relic)

# Подгружает картинку пакета V60; если файла нет — возвращает null, и экран использует прежнюю графику.
func _v60_texture(relative_path: String) -> Texture2D:
	var path := "res://assets/ui/v60/%s" % relative_path
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func show_inventory() -> void:
	_game.show_equip_panel()

func show_equip_panel() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var dim = ColorRect.new()
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	var inventory_bg_art: Texture2D = _v60_texture("inventory_v60/inventory_background.png")
	_game._add_scene_backdrop(dim, inventory_bg_art if inventory_bg_art != null else _game.TITLE_BACKGROUND_ART, 0.52 if inventory_bg_art != null else 0.80)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)

	var panel = Panel.new()
	panel.clip_contents = true
	panel.position = Vector2(_game.VW * 0.5 - 560.0, _game.VH * 0.5 - 380.0)
	panel.size = Vector2(1120, 760)
	_game._style_fantasy_panel(panel, Color("0d101c", 0.90), Color("8c7141"), 16)
	dim.add_child(panel)

	var title = Label.new()
	title.text = "СНАРЯЖЕНИЕ " + ("ЭЙРЫ" if _game._hero_title() == "ЭЙРА" else "РУНИ")
	title.position = Vector2(64, 18)
	title.size = Vector2(1038, 34)
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(title,"inventory",Vector2(-42,0))
	title.position.x += 42
	title.size.x -= 42
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("f2c86c"))
	panel.add_child(title)

	var inventory_heart = TextureRect.new()
	inventory_heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inventory_heart.texture = _game.make_game_icon_art("Сердце бездны", "relic", Color("e45e73"), "heart")
	inventory_heart.position = Vector2(30, 66)
	inventory_heart.size = Vector2(23, 23)
	inventory_heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	inventory_heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inventory_heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inventory_heart)
	var inventory_hp = Label.new()
	inventory_hp.text = "%d/%d" % [_game.player_hp, _game.player_max_hp]
	inventory_hp.position = Vector2(58, 58)
	inventory_hp.size = Vector2(92, 40)
	inventory_hp.add_theme_font_size_override("font_size", 15)
	inventory_hp.add_theme_color_override("font_color", Color("edf0ff"))
	inventory_hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(inventory_hp)
	var inventory_coin = TextureRect.new()
	inventory_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inventory_coin.texture = _game.CUSTOM_COIN_ART
	inventory_coin.position = Vector2(166, 66)
	inventory_coin.size = Vector2(23, 23)
	inventory_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	inventory_coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inventory_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inventory_coin)
	var inventory_gold = Label.new()
	inventory_gold.text = "%d" % _game.gold
	inventory_gold.position = Vector2(194, 58)
	inventory_gold.size = Vector2(82, 40)
	inventory_gold.add_theme_font_size_override("font_size", 15)
	inventory_gold.add_theme_color_override("font_color", Color("f4d17e"))
	inventory_gold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(inventory_gold)
	var stats = Label.new()
	stats.text = "Энергия %d/%d   ·   Урон атаки %d" % [_game.energy, _game._energy_capacity(), _game.attack_bonus()]
	stats.position = Vector2(300, 58)
	stats.size = Vector2(780, 40)
	stats.add_theme_font_size_override("font_size", 14)
	stats.add_theme_color_override("font_color", Color("d8dced"))
	stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(stats)

	# LEFT: equipment slots. Each row owns its art, name, description and action.
	var loadout = Panel.new()
	loadout.name = "EquipmentLoadoutList"
	loadout.clip_contents = true
	loadout.position = Vector2(24, 136)
	loadout.size = Vector2(292, 554)
	var loadout_style = StyleBoxFlat.new()
	loadout_style.bg_color = Color("171b2b")
	loadout_style.border_color = Color("414965")
	loadout_style.set_border_width_all(1)
	loadout_style.set_corner_radius_all(12)
	loadout.add_theme_stylebox_override("panel", loadout_style)
	_game._style_fantasy_panel(loadout, Color("141829", 0.94), Color("66718f"), 10, true)
	panel.add_child(loadout)
	var loadout_title = Label.new()
	loadout_title.text = "СНАРЯЖЕНИЕ"
	loadout_title.position = Vector2(12, 12)
	loadout_title.size = Vector2(268, 22)
	loadout_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_title.add_theme_font_size_override("font_size", 12)
	loadout_title.add_theme_color_override("font_color", Color("c9d4f4"))
	loadout.add_child(loadout_title)

	var slot_order = ["weapon", "armor", "amulet", "ring", "rune"]
	for i in slot_order.size():
		var slot: String = str(slot_order[i])
		var row_btn = Button.new()
		row_btn.name = "EquipmentSlot_%s" % slot
		row_btn.text = ""
		row_btn.position = Vector2(12, 48 + i * 100)
		row_btn.size = Vector2(268, 88)
		row_btn.clip_contents = true
		_game.style_button(row_btn, _game.EQUIP_COLORS[slot])
		row_btn.focus_mode = Control.FOCUS_NONE
		var has_item = _game.equipment.has(slot) and _game.EQUIP_DEFS.has(str(_game.equipment[slot]))
		var slot_icon = TextureRect.new()
		slot_icon.clip_contents = true
		slot_icon.position = Vector2(10, 12)
		slot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot_icon.size = Vector2(62, 62)
		slot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slot_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if has_item:
			var item_name = str(_game.equipment[slot])
			var equipped_rarity = str(_game.EQUIP_DEFS[item_name].get("rarity", "common"))
			var equipped_tint: Color = _game.RARITY_COLORS.get(equipped_rarity, Color("a8a8a8"))
			slot_icon.texture = _game._fit_ui_icon_texture(_game._equipment_art_texture(item_name, slot), Vector2i(58, 58))
			row_btn.tooltip_text = item_name + "\n" + str(_game.EQUIP_DEFS[item_name].get("desc", ""))
			var equipped_surface := StyleBoxFlat.new()
			equipped_surface.bg_color = Color("17182a", 0.98)
			equipped_surface.border_color = equipped_tint
			equipped_surface.set_border_width_all(1)
			equipped_surface.set_corner_radius_all(7)
			equipped_surface.shadow_color = Color(equipped_tint.r, equipped_tint.g, equipped_tint.b, 0.30)
			equipped_surface.shadow_size = 5
			var equipped_hover := equipped_surface.duplicate() as StyleBoxFlat
			equipped_hover.bg_color = Color("262238", 0.99)
			equipped_hover.border_color = equipped_tint.lightened(0.20)
			equipped_hover.set_border_width_all(2)
			for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
				row_btn.add_theme_stylebox_override(style_name, equipped_hover if style_name == "hover" else equipped_surface)
			row_btn.add_theme_color_override("font_color", Color("fff0ce"))
			row_btn.add_theme_color_override("font_hover_color", Color("fff7de"))
			var equipped_aura = ColorRect.new()
			equipped_aura.name = "EquippedSlotRarityAura"
			equipped_aura.position = Vector2(8, 10)
			equipped_aura.size = Vector2(66, 66)
			equipped_aura.color = Color(equipped_tint.r, equipped_tint.g, equipped_tint.b, 0.14)
			equipped_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_btn.add_child(equipped_aura)
			row_btn.add_child(slot_icon)
		else:
			# Пустой слот остаётся понятной частью схемы экипировки, но больше не выглядит пустой карточкой.
			# У него есть своя пиксельная эмблема и подпись, однако нет декоративной рамки и ложного состояния кнопки.
			slot_icon.name = "EquipmentEmptySlotIcon"
			row_btn.disabled = true
			row_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_btn.tooltip_text = _game.EQUIP_SLOT_NAMES[slot] + ": свободный слот"
			var empty_style := StyleBoxFlat.new()
			empty_style.bg_color = Color("141222", 0.92)
			empty_style.border_color = Color("645a78", 0.68)
			empty_style.set_border_width_all(1)
			empty_style.set_corner_radius_all(6)
			empty_style.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
			empty_style.shadow_size = 4
			var empty_hover := empty_style.duplicate() as StyleBoxFlat
			empty_hover.bg_color = Color("1d1830", 0.96)
			empty_hover.border_color = Color("9d82be", 0.78)
			for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
				row_btn.add_theme_stylebox_override(style_name, empty_hover if style_name == "hover" else empty_style)
			var empty_slot_art: Texture2D = _v60_texture("inventory_v60/empty_%s.png" % slot)
			if empty_slot_art != null:
				slot_icon.texture = empty_slot_art
			else:
				slot_icon.texture = _game._fit_ui_icon_texture(_game.make_game_icon_art(str(_game.EQUIP_SLOT_NAMES[slot]), "equipment", Color("68708a"), slot), Vector2i(54, 54))
			slot_icon.position = Vector2(12, 12)
			slot_icon.size = Vector2(62, 62)
			row_btn.add_child(slot_icon)
			var empty_divider = ColorRect.new()
			empty_divider.position = Vector2(82, 84)
			empty_divider.size = Vector2(174, 1)
			empty_divider.color = Color("9d8bbd", 0.18)
			empty_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_btn.add_child(empty_divider)

		var rarity = str(_game.EQUIP_DEFS[str(_game.equipment[slot])].get("rarity", "common")) if has_item else "common"
		var rarity_color: Color = _game.RARITY_COLORS.get(rarity, Color("a8a8a8")) if has_item else Color("9291a8")
		if has_item:
			var rarity_edge = ColorRect.new()
			rarity_edge.position = Vector2(3, 8)
			rarity_edge.size = Vector2(4, 72)
			rarity_edge.color = rarity_color
			rarity_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_btn.add_child(rarity_edge)
		var slot_tag = Label.new()
		slot_tag.text = "✓ ЭКИПИРОВАНО" if has_item else "СЛОТ · " + str(_game.EQUIP_SLOT_NAMES[slot]).to_upper()
		slot_tag.position = Vector2(82, 4)
		slot_tag.size = Vector2(174, 14)
		slot_tag.add_theme_font_size_override("font_size", 10)
		slot_tag.add_theme_color_override("font_color", _game.EQUIP_COLORS[slot])
		slot_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(slot_tag)
		var item_title = Label.new()
		item_title.text = str(_game.equipment[slot]) if has_item else "Не экипировано"
		item_title.position = Vector2(82, 18)
		item_title.size = Vector2(174, 24)
		item_title.add_theme_font_size_override("font_size", 11)
		item_title.add_theme_color_override("font_color", Color("fff0ce") if has_item else Color("9da4b8"))
		item_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_title.clip_text = true
		item_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(item_title)
		var rarity_lbl = Label.new()
		rarity_lbl.text = str(_game.RARITY_NAMES.get(rarity, rarity)).to_upper() if has_item else "СВОБОДНЫЙ СЛОТ"
		rarity_lbl.position = Vector2(82, 42)
		rarity_lbl.size = Vector2(174, 16)
		rarity_lbl.add_theme_font_size_override("font_size", 9)
		rarity_lbl.add_theme_color_override("font_color", rarity_color)
		rarity_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(rarity_lbl)
		var item_desc = Label.new()
		item_desc.text = str(_game.EQUIP_DEFS[str(_game.equipment[slot])].get("desc", "")) if has_item else "Найди в лавке или событии"
		item_desc.position = Vector2(82, 59)
		item_desc.size = Vector2(174, 24)
		item_desc.add_theme_font_size_override("font_size", 9)
		item_desc.add_theme_color_override("font_color", Color("c7cde0"))
		item_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_desc.clip_text = true
		item_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(item_desc)
		if has_item:
			var selected_slot = slot
			var selected_name = str(_game.equipment[slot])
			row_btn.pressed.connect(_game._confirm_unequip.bind(selected_slot, selected_name))
		loadout.add_child(row_btn)

	# CENTER: full character preview with gear attached to body anchors.
	var stage = Panel.new()
	stage.position = Vector2(330, 136)
	stage.size = Vector2(444, 554)
	var stage_style = StyleBoxFlat.new()
	stage_style.bg_color = Color("191d30")
	stage_style.border_color = Color("555d7f")
	stage_style.set_border_width_all(2)
	stage_style.set_corner_radius_all(14)
	stage.add_theme_stylebox_override("panel", stage_style)
	_game._style_fantasy_panel(stage, Color("12162a", 0.55), Color("707da4"), 10, true)
	stage.clip_contents = true
	panel.add_child(stage)

	var stage_title = Label.new()
	stage_title.text = _game._hero_title()
	stage_title.position = Vector2(16, 10)
	stage_title.size = Vector2(412, 28)
	stage_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_title.add_theme_font_size_override("font_size", 18)
	stage_title.add_theme_color_override("font_color", Color("e1d8ff"))
	stage.add_child(stage_title)

	# V77: цветной овал за Руни в инвентаре (зелёный круг) убран. Тень под ногами остаётся.

	var hero_shadow := Polygon2D.new()
	hero_shadow.name = "RuniPortraitDropShadow"
	hero_shadow.polygon = _game.circle(100, 34)
	hero_shadow.position = Vector2(222, 490)
	hero_shadow.scale = Vector2(0.74, 0.16)
	hero_shadow.color = Color(0.0, 0.0, 0.0, 0.42)
	stage.add_child(hero_shadow)
	var hero_preview = Node2D.new()
	hero_preview.name = "RuniInventoryPreview"
	hero_preview.position = Vector2(222, 470)
	stage.add_child(hero_preview)
	# V69: в инвентаре стоит тот же новый Руни, что и в бою (анимация покоя), старый портрет убран.
	var hero_frames: SpriteFrames = _game._build_runi_pixel_sprite_frames()
	if hero_frames != null and hero_frames.has_animation("idle"):
		var hero_anim := AnimatedSprite2D.new()
		hero_anim.sprite_frames = hero_frames
		hero_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hero_anim.scale = Vector2(1.0, 1.0)
		# Холст кадра 500x320, ноги на y=313: поднимаем так, чтобы стопы стояли на тени.
		hero_anim.position = Vector2(20, -135)
		hero_preview.add_child(hero_anim)
		hero_anim.play("idle")
		RuniFx.attach(hero_anim, _game._runi_skin_id())
	else:
		var hero_sprite = Sprite2D.new()
		hero_sprite.texture = _game._get_runi_hero_texture()
		hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hero_sprite.scale = Vector2(7.6, 7.6)
		hero_sprite.position = Vector2(0, -150)
		hero_preview.add_child(hero_sprite)

	# Чистый портрет без синтетических пиксельных накладок: они не совпадали с художественным стилем героя.

	var stage_note = Label.new()
	stage_note.text = "Экипировка закреплена на персонаже"
	stage_note.position = Vector2(18, 510)
	stage_note.size = Vector2(408, 28)
	stage_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_note.add_theme_font_size_override("font_size", 11)
	stage_note.add_theme_color_override("font_color", Color("aeb8d4"))
	stage.add_child(stage_note)

	# RIGHT: compact readable character information and talent summary.
	var details = Panel.new()
	details.position = Vector2(788, 136)
	details.size = Vector2(308, 554)
	var details_style = StyleBoxFlat.new()
	details_style.bg_color = Color("171b2b")
	details_style.border_color = Color("414965")
	details_style.set_border_width_all(1)
	details_style.set_corner_radius_all(12)
	details.add_theme_stylebox_override("panel", details_style)
	_game._style_fantasy_panel(details, Color("141829", 0.94), Color("66718f"), 10, true)
	panel.add_child(details)

	var details_title = Label.new()
	details_title.text = "БОНУСЫ И ТАЛАНТЫ"
	details_title.position = Vector2(12, 12)
	details_title.size = Vector2(284, 22)
	details_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details_title.add_theme_font_size_override("font_size", 12)
	details_title.add_theme_color_override("font_color", Color("c9d4f4"))
	details.add_child(details_title)

	var details_scroll = ScrollContainer.new()
	details_scroll.position = Vector2(12, 88)
	details_scroll.size = Vector2(284, 450)
	details_scroll.visible = true
	details_scroll.clip_contents = true
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	details.add_child(details_scroll)
	var stats_toggle = Button.new()
	stats_toggle.text = "СКРЫТЬ БОНУСЫ И ТАЛАНТЫ"
	stats_toggle.position = Vector2(12, 48)
	stats_toggle.size = Vector2(284, 32)
	stats_toggle.add_theme_font_size_override("font_size", 10)
	_game._style_clean_gothic_button(stats_toggle, Color("8e79ba"))
	stats_toggle.pressed.connect(func() -> void:
		details_scroll.visible = not details_scroll.visible
		stats_toggle.text = "СКРЫТЬ БОНУСЫ И ТАЛАНТЫ" if details_scroll.visible else "ПОКАЗАТЬ БОНУСЫ И ТАЛАНТЫ")
	details.add_child(stats_toggle)
	var details_text = Label.new()
	details_text.text = _game._inventory_bonus_summary() + "\n\n" + _game._talents_summary()
	details_text.custom_minimum_size = Vector2(264, 560)
	details_text.size = Vector2(264, 560)
	details_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_text.add_theme_font_size_override("font_size", 12)
	details_text.add_theme_color_override("font_color", Color("edf0ff"))
	details_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_text.clip_text = false
	details_scroll.add_child(details_text)


	var close = Button.new()
	close.text = "Закрыть"
	close.position = Vector2(490, 704)
	close.size = Vector2(140, 42)
	close.add_theme_font_size_override("font_size", 14)
	_game.style_button(close, Color("d8a83a"))
	close.pressed.connect(func() -> void:
		if _game.settings_panel and is_instance_valid(_game.settings_panel): _game.settings_panel.queue_free()
		_game.settings_panel = null)
	panel.add_child(close)

func _finish_unequip() -> void:
	_game.refresh_hero_look()
	_game.update_ui()
	_game.save_run_file()
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free()
		_game.settings_panel = null
	# Ждём кадр, чтобы старое окно успело уйти, и открываем новое.
	await _game.get_tree().process_frame
	_game.show_equip_panel()

func _confirm_unequip(slot: String, en: String) -> void:
	if not _game.equipment.has(slot) or _game.equipment[slot] != en: return
	var confirm = ColorRect.new()
	confirm.size = Vector2(_game.VW, _game.VH)
	confirm.color = Color(0,0,0,0.85)
	confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(confirm)
	var lbl = Label.new()
	lbl.text = "Вы уверены, что хотите снять %s?" % en
	lbl.position = Vector2(_game.VW/2 - 200, _game.VH/2 - 50)
	lbl.size = Vector2(400, 40)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm.add_child(lbl)
	var yes = Button.new()
	yes.text = "Да"
	yes.position = Vector2(_game.VW/2 - 110, _game.VH/2 + 20)
	yes.size = Vector2(100, 40)
	_game.style_button(yes, Color("d84438"))
	yes.pressed.connect(func():
		yes.disabled = true
		if _game.equipment.has(slot):
			var old_max_bonus = int(_game._equipment_bonus("max_hp"))
			_game.equipment.erase(slot)
			var new_max_bonus = int(_game._equipment_bonus("max_hp"))
			_game.player_max_hp = maxi(1, _game.player_max_hp + new_max_bonus - old_max_bonus)
			_game.player_hp = clampi(_game.player_hp, 1, _game.player_max_hp)
			_game.quest_counters["equip_count"] = _game.equipment.size()
		if is_instance_valid(confirm): confirm.queue_free()
		# Окно перерисовываем в конце кадра: нажатая кнопка принадлежит старому окну, и удалять его «на лету» нельзя.
		_game.get_tree().process_frame.connect(_finish_unequip, CONNECT_ONE_SHOT))
	confirm.add_child(yes)
	var no = Button.new()
	no.text = "Нет"
	no.position = Vector2(_game.VW/2 + 10, _game.VH/2 + 20)
	no.size = Vector2(100, 40)
	_game.style_button(no, Color("6a6a9a"))
	no.pressed.connect(func(): confirm.queue_free())
	confirm.add_child(no)
func show_deck_panel() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var repaired = _game._ensure_race_starter_deck_integrity()
	if repaired: _game.save_run_file()
	var total_cards = _game._card_inventory_total()
	var dim = ColorRect.new()
	dim.name = "DeckArchiveOverlay"
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0.018, 0.012, 0.035, 0.76)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game.EVENT_RUINS_ART, 0.82)

	# V86: у панели появилась настоящая рамка (раньше была голая текстура без границ,
	# карты упирались в края). Бархат лежит внутри рамки с отступом.
	var panel = Panel.new()
	panel.name = "DeckArchiveVelvetPanel"
	panel.position = Vector2(_game.VW * 0.5 - 585.0, _game.VH * 0.5 - 400.0)
	panel.size = Vector2(1170.0, 800.0)
	panel.clip_contents = true
	var deck_frame := StyleBoxFlat.new()
	deck_frame.bg_color = Color("0f0a1a")
	deck_frame.border_color = Color("b8964f")
	deck_frame.set_border_width_all(4)
	deck_frame.set_corner_radius_all(16)
	deck_frame.shadow_color = Color(0, 0, 0, 0.6)
	deck_frame.shadow_size = 24
	panel.add_theme_stylebox_override("panel", deck_frame)
	dim.add_child(panel)
	var velvet = TextureRect.new()
	velvet.name = "DeckArchiveVelvetSurface"
	velvet.position = Vector2(8.0, 8.0)
	velvet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	velvet.texture = _game.V40_19_MAP_SIDEBAR_ART
	velvet.size = panel.size - Vector2(16.0, 16.0)
	velvet.stretch_mode = TextureRect.STRETCH_SCALE
	velvet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	velvet.modulate = Color(0.92, 0.9, 0.96, 0.96)
	velvet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(velvet)
	var inner_line := Panel.new()
	inner_line.name = "DeckArchiveInnerLine"
	inner_line.position = Vector2(14.0, 14.0)
	inner_line.size = panel.size - Vector2(28.0, 28.0)
	inner_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var il := StyleBoxFlat.new()
	il.bg_color = Color(0, 0, 0, 0)
	il.border_color = Color("6e5a8e", 0.8)
	il.set_border_width_all(1)
	il.set_corner_radius_all(10)
	inner_line.add_theme_stylebox_override("panel", il)
	panel.add_child(inner_line)
	for corner in [Vector2(10, 10), Vector2(panel.size.x - 26, 10), Vector2(10, panel.size.y - 26), Vector2(panel.size.x - 26, panel.size.y - 26)]:
		var gem := ColorRect.new()
		gem.position = corner
		gem.size = Vector2(16, 16)
		gem.rotation = deg_to_rad(45.0)
		gem.pivot_offset = Vector2(8, 8)
		gem.color = Color("d9b867")
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(gem)

	var edge_glow = ColorRect.new()
	edge_glow.name = "DeckArchiveTopGlow"
	edge_glow.position = Vector2(42.0, 140.0)
	edge_glow.size = Vector2(1086.0, 1.5)
	edge_glow.color = Color("b995e4", 0.58)
	edge_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(edge_glow)
	var title = Label.new()
	title.name = "DeckArchiveTitle"
	title.text = "ЛЕТОПИСЬ КАРТ  ·  %d КАРТ" % total_cards
	title.position = Vector2(70.0, 24.0)
	title.size = Vector2(1030.0, 42.0)
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(title,"deck",Vector2(0,0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("f0d7a4"))
	title.add_theme_color_override("font_outline_color", Color("150e20"))
	title.add_theme_constant_override("outline_size", 3)
	panel.add_child(title)

	var race_line = Label.new()
	race_line.name = "DeckArchiveRaceSubtitle"
	var heritage_line = _game._race_heritage(_game.player_race) if _game.player_race != "" else "Наследие не выбрано"
	race_line.text = "РАСА: %s  ·  НАСЛЕДИЕ: %s" % [_game._race_name(), heritage_line]
	race_line.position = Vector2(70.0, 72.0)
	race_line.size = Vector2(1030.0, 26.0)
	race_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	race_line.add_theme_font_size_override("font_size", 12)
	race_line.add_theme_color_override("font_color", Color("c7b5d8"))
	panel.add_child(race_line)

	var pile_summary = Label.new()
	pile_summary.name = "DeckArchivePileSummary"
	pile_summary.text = "В КОЛОДЕ: %d    ·    В РУКЕ: %d    ·    В СБРОСЕ: %d    ·    СОЖЖЕНО: %d" % [_game.deck.size(), _game.hand.size(), _game.discard.size(), _game.exhaust_pile.size()]
	pile_summary.position = Vector2(70.0, 102.0)
	pile_summary.size = Vector2(1030.0, 26.0)
	pile_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pile_summary.add_theme_font_size_override("font_size", 11)
	pile_summary.add_theme_color_override("font_color", Color("a99ab9"))
	panel.add_child(pile_summary)

	var scroll = ScrollContainer.new()
	scroll.name = "DeckArchiveScroll"
	scroll.position = Vector2(34.0, 152.0)
	scroll.size = Vector2(1102.0, 540.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	panel.add_child(scroll)
	var archive_sections := VBoxContainer.new()
	archive_sections.name = "DeckArchiveCardSections"
	archive_sections.add_theme_constant_override("separation", 14)
	archive_sections.custom_minimum_size = Vector2(1080.0, 0.0)
	scroll.add_child(archive_sections)

	var counts: Dictionary = {}
	var all_cards: Array = _game.deck + _game.hand + _game.discard + _game.exhaust_pile
	for card_value in all_cards:
		var card_key = str(card_value)
		counts[card_key] = int(counts.get(card_key, 0)) + 1
	var grouped_cards: Dictionary = {"АТАКА": [], "ЗАЩИТА": [], "ПОДДЕРЖКА": [], "ПРОКЛЯТИЯ": []}
	var shown_card_count = 0
	# Stable ordering inside each role; repeated cards appear once with their copy count.
	var seen_card_names: Dictionary = {}
	for card_value in all_cards:
		var card_name = str(card_value)
		if seen_card_names.has(card_name):
			continue
		seen_card_names[card_name] = true
		var card_info_data: Dictionary = _game.card_info(card_name)
		var role := "ПОДДЕРЖКА"
		if bool(card_info_data.get("curse", false)):
			role = "ПРОКЛЯТИЯ"
		elif card_info_data.has("dmg") or card_info_data.has("execute"):
			role = "АТАКА"
		elif card_info_data.has("block") or card_info_data.has("stone") or card_info_data.has("retaliate"):
			role = "ЗАЩИТА"
		grouped_cards[role].append(card_name)
		shown_card_count += 1

	for role_name in ["АТАКА", "ЗАЩИТА", "ПОДДЕРЖКА", "ПРОКЛЯТИЯ"]:
		var role_cards: Array = grouped_cards[role_name]
		if role_cards.is_empty():
			continue
		var role_header := Label.new()
		role_header.name = "DeckArchiveGroupTitle_" + role_name
		var role_total := 0
		for rc in role_cards:
			role_total += int(counts[str(rc)])
		role_header.text = "◆  %s  ·  %d ВИДОВ  ·  %d КАРТ" % [role_name, role_cards.size(), role_total]
		role_header.custom_minimum_size = Vector2(1040.0, 28.0)
		role_header.add_theme_font_size_override("font_size", 15)
		role_header.add_theme_color_override("font_color", Color("d4b8ee"))
		archive_sections.add_child(role_header)
		var grid := HFlowContainer.new()
		grid.name = "DeckArchiveCardGrid_" + role_name
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		grid.custom_minimum_size = Vector2(1080.0, 0.0)
		archive_sections.add_child(grid)
		for card_name_value in role_cards:
			var card_name := str(card_name_value)
			var copies: int = int(counts[card_name])
			# V93: карта в держателе — за ней «стопка» из рубашек (если копий несколько),
			# а в правом верхнем углу золотой значок «x2», «x10» поверх рамки.
			var cell := Control.new()
			cell.name = "DeckCell_%s" % card_name.validate_filename()
			cell.custom_minimum_size = Vector2(200.0, 274.0)
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			var layers: int = 0 if copies <= 1 else (1 if copies == 2 else 2)
			for li in range(layers, 0, -1):
				var back := Panel.new()
				back.position = Vector2(4.0 + float(li) * 5.0, 10.0 - float(li) * 5.0)
				back.size = Vector2(186.0, 260.0)
				back.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var bsb := StyleBoxFlat.new()
				bsb.bg_color = Color(0.10, 0.06, 0.17, 1.0).lightened(0.04 * float(li))
				bsb.border_color = Color("8f7440")
				bsb.set_border_width_all(2)
				bsb.set_corner_radius_all(12)
				back.add_theme_stylebox_override("panel", bsb)
				cell.add_child(back)
			var card_frame = _game.make_card_frame(_game.card_info(card_name), card_name, false, Vector2(186.0, 260.0))
			card_frame.name = "DeckCard_%s" % card_name.validate_filename()
			card_frame.clip_contents = true
			card_frame.position = Vector2(4.0, 10.0)
			card_frame.tooltip_text = "%s  ·  копий в колоде: %d" % [card_name, copies]
			cell.add_child(card_frame)
			var badge := Panel.new()
			badge.name = "DeckCardCountBadge"
			var bw: float = 46.0 if copies < 10 else 56.0
			badge.size = Vector2(bw, 30.0)
			badge.position = Vector2(200.0 - bw, 0.0)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var bs := StyleBoxFlat.new()
			bs.bg_color = Color(0.10, 0.06, 0.02, 0.96) if copies > 1 else Color(0.06, 0.05, 0.10, 0.92)
			bs.border_color = Color("e0bd79") if copies > 1 else Color("7d6c9a")
			bs.set_border_width_all(2)
			bs.set_corner_radius_all(15)
			bs.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
			bs.shadow_size = 4
			badge.add_theme_stylebox_override("panel", bs)
			var count_lbl := Label.new()
			count_lbl.text = "x%d" % copies
			count_lbl.position = Vector2.ZERO
			count_lbl.size = badge.size
			count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			count_lbl.add_theme_font_size_override("font_size", 17)
			count_lbl.add_theme_color_override("font_color", Color("fff0b8") if copies > 1 else Color("c9bcdc"))
			count_lbl.add_theme_color_override("font_outline_color", Color("1a1025"))
			count_lbl.add_theme_constant_override("outline_size", 4)
			count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(count_lbl)
			if copies > 1:  # одиночную карту значком не загромождаем
				cell.add_child(badge)
			grid.add_child(cell)

	if shown_card_count == 0:
		var empty_state = Label.new()
		empty_state.name = "DeckArchiveEmptyState"
		if _game.player_race == "":
			empty_state.text = "СНАЧАЛА ВЫБЕРИ РАСУ\nЕё стартовые карты появятся в этом архиве."
		else:
			empty_state.text = "КОЛОДА ПОКА НЕ СФОРМИРОВАНА\nПроверь выбор расы или восстанови сохранение."
		empty_state.position = Vector2(120.0, 215.0)
		empty_state.size = Vector2(930.0, 120.0)
		empty_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_state.add_theme_font_size_override("font_size", 22)
		empty_state.add_theme_color_override("font_color", Color("d8c6e8"))
		panel.add_child(empty_state)

	var close = Button.new()
	close.name = "DeckArchiveCloseButton"
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(470.0, 734.0)
	close.size = Vector2(230.0, 48.0)
	close.add_theme_font_size_override("font_size", 14)
	_game._settings_apply_button_frame(close, "secondary_silver")
	close.add_theme_color_override("font_color", Color("f1e2cf"))
	close.pressed.connect(func() -> void:
		if is_instance_valid(dim): dim.queue_free()
		if _game.settings_panel == dim: _game.settings_panel = null)
	panel.add_child(close)

func show_potions_panel() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var dim = ColorRect.new()
	dim.name = "PotionInventoryOverlay"
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0.0, 0.0, 0.0, 0.08)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.z_index = 240
	dim.z_as_relative = false
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game.POTIONS_BACKGROUND_ART, 0.62)

	var panel = Panel.new()
	panel.name = "PotionShelfInventoryPanel"
	panel.size = Vector2(1020.0, 1000.0)
	var shelf_ui_scale := minf(1.0, maxf(0.62, (_game.VH - 32.0) / 1000.0))
	panel.scale = Vector2.ONE * shelf_ui_scale
	panel.position = Vector2((_game.VW - panel.size.x * shelf_ui_scale) * 0.5, (_game.VH - panel.size.y * shelf_ui_scale) * 0.5)
	panel.clip_contents = true
	_game._style_fantasy_panel(panel, Color("100c1b", 0.97), Color("9878c4"), 16)
	dim.add_child(panel)
	_game._animate_modal_entrance(panel)

	var title = Label.new()
	title.text = "ЗЕЛЬЯ · %d / %d" % [_game.potions.size(), _game.MAX_POTIONS]
	title.position = Vector2(90.0, 24.0)
	title.size = Vector2(840.0, 42.0)
	preload("res://scripts/ui/runi_gothic_kit.gd").crest(title,"potions",Vector2(0,0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("f0d7ff"))
	title.add_theme_color_override("font_outline_color", Color("090713"))
	title.add_theme_constant_override("outline_size", 4)
	panel.add_child(title)
	var hint = Label.new()
	hint.text = "ВЫБЕРИ ФЛАКОН НА ПОЛКЕ — НАЖАТИЕ ИСПОЛЬЗУЕТ ЗЕЛЬЕ"
	hint.position = Vector2(90.0, 67.0)
	hint.size = Vector2(840.0, 24.0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("c9bbdc"))
	panel.add_child(hint)

	var shelf = TextureRect.new()
	shelf.name = "PotionShelfArtworkInInventory"
	# The source is a 3x export (1254px); cache a 418px logical copy and draw it at an exact 2x scale.
	var shelf_texture_2x: Texture2D = _game.get_meta("PotionShelfTexture2x") as Texture2D if _game.has_meta("PotionShelfTexture2x") else null
	if shelf_texture_2x == null and _game.V38_POTION_SHELF_ART != null:
		var shelf_image: Image = _game.V38_POTION_SHELF_ART.get_image()
		if shelf_image != null and not shelf_image.is_empty():
			shelf_image.resize(418, 418, Image.INTERPOLATE_NEAREST)
			shelf_texture_2x = ImageTexture.create_from_image(shelf_image)
			_game.set_meta("PotionShelfTexture2x", shelf_texture_2x)
	shelf.position = Vector2(92.0, 95.0)
	shelf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shelf.texture = shelf_texture_2x if shelf_texture_2x != null else _game.V38_POTION_SHELF_ART
	shelf.size = Vector2(836.0, 836.0)
	shelf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shelf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(shelf)

	# Five fixed niches keep the shelf composition stable at 0/5, 3/5 and 5/5.
	var shelf_positions: Array[Vector2] = [
		Vector2(390.0, 246.0), Vector2(790.0, 246.0),
		Vector2(300.0, 432.0), Vector2(650.0, 432.0), Vector2(445.0, 618.0)
	]
	for i in range(_game.MAX_POTIONS):
		var slot_pos: Vector2 = shelf_positions[i]
		if i < _game.potions.size():
			var pname = str(_game.potions[i])
			if not _game.POTION_DEFS.has(pname): continue
			var pdef: Dictionary = _game.POTION_DEFS[pname]
			var pi = i
			var accent = Color(pdef.get("color", Color("b48ada")))
			var btn = Button.new()
			btn.name = "PotionShelfBottle_%d" % i
			btn.position = slot_pos
			btn.size = Vector2(120.0, 122.0)
			btn.custom_minimum_size = btn.size
			btn.text = ""
			btn.clip_contents = true
			btn.focus_mode = Control.FOCUS_NONE
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.tooltip_text = "%s\n%s\nОдноразовое зелье" % [pname, str(pdef.get("desc", ""))]
			var normal = StyleBoxFlat.new()
			normal.bg_color = Color(0.015, 0.012, 0.035, 0.10)
			normal.border_color = Color(accent.r, accent.g, accent.b, 0.48)
			normal.set_border_width_all(1)
			normal.set_corner_radius_all(4)
			btn.add_theme_stylebox_override("normal", normal)
			var hover = normal.duplicate() as StyleBoxFlat
			hover.bg_color = Color(accent.r, accent.g, accent.b, 0.16)
			hover.border_color = accent.lightened(0.25)
			hover.set_border_width_all(2)
			btn.add_theme_stylebox_override("hover", hover)
			btn.add_theme_stylebox_override("focus", hover)
			btn.add_theme_stylebox_override("pressed", hover)
			var bottle = TextureRect.new()
			bottle.name = "PotionBottleArt"
			if bottle.texture == null: bottle.texture = _game._potion_pixel_icon_texture(pdef)
			bottle.position = Vector2(10.0, 18.0)
			bottle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bottle.texture = _game._potion_art_texture(pdef)
			bottle.size = Vector2(100.0, 108.0)
			bottle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bottle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(bottle)
			btn.pressed.connect(func() -> void:
				if is_instance_valid(dim): dim.queue_free()
				if _game.settings_panel == dim: _game.settings_panel = null
				_game.use_potion(pi))
			panel.add_child(btn)
		else:
			var empty_slot = Panel.new()
			empty_slot.name = "PotionShelfEmptySlot_%d" % i
			empty_slot.position = slot_pos
			empty_slot.size = Vector2(120.0, 122.0)
			var empty_style = StyleBoxFlat.new()
			empty_style.bg_color = Color("100c1b", 0.62)
			empty_style.border_color = Color("716386", 0.42)
			empty_style.set_border_width_all(1)
			empty_style.set_corner_radius_all(4)
			empty_slot.add_theme_stylebox_override("panel", empty_style)
			empty_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(empty_slot)
			var empty_bottle = TextureRect.new()
			empty_bottle.name = "EmptyPotionBottleSilhouette"
			empty_bottle.position = Vector2(31.0, 8.0)
			empty_bottle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			empty_bottle.texture = _game.make_game_icon_art("Пустой флакон", "potion", Color("655b78"), "empty_bottle")
			empty_bottle.size = Vector2(58.0, 82.0)
			empty_bottle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			empty_bottle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			empty_bottle.modulate = Color(0.62, 0.58, 0.72, 0.62)
			empty_bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
			empty_slot.add_child(empty_bottle)
			var empty_label = Label.new()
			empty_label.text = "ПУСТО"
			empty_label.position = Vector2(6.0, 98.0)
			empty_label.size = Vector2(108.0, 18.0)
			empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_label.add_theme_font_size_override("font_size", 11)
			empty_label.add_theme_color_override("font_color", Color("9d92b1"))
			empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			empty_slot.add_child(empty_label)

	var close = Button.new()
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(410.0, 944.0)
	close.size = Vector2(200.0, 40.0)
	close.add_theme_font_size_override("font_size", 13)
	_game._style_clean_gothic_button(close, Color("9874ca"))
	close.pressed.connect(func() -> void:
		if is_instance_valid(dim): dim.queue_free()
		if _game.settings_panel == dim: _game.settings_panel = null)
	panel.add_child(close)

func _obtain_relic(rname: String) -> void:
	if not _game.RELICS.has(rname): return
	var first_time: bool = not (rname in _game.meta.get("relics_seen", []))
	if not rname in _game.relics:
		_game.relics.append(rname)
		_game._relic_static_apply(rname)
	if first_time:
		_game.meta["relics_seen"].append(rname)
		var lore = str(_game.RELIC_LORE.get(rname, rname + " — артефакт, переживший несколько владельцев Замка."))
		_game._show_dialogue(lore, 5.0, Color(1.0, 0.82, 0.45))
	_game.quest_counters["relic_count"] = _game.relics.size()
	_game.save_meta()
	_game.save_run_file()

func _relic_static_apply(rname: String) -> void:
	if rname in _game.relics_static_done: return
	_game.relics_static_done.append(rname)
	if not _game.RELICS.has(rname): return
	var relic: Dictionary = _game.RELICS[rname]
	var value = int(relic.get("val", 0))
	match str(relic.get("eff", "")):
		"max_hp":
			_game.player_max_hp += value
			_game.player_hp = mini(_game.player_max_hp, _game.player_hp + maxi(0, value))
		"thorns": _game.player_thorns += value
		"crit": _game.player_crit_chance += float(value) / 100.0
		"double_dmg": _game.player_double_dmg = true
		"regen": _game.player_regen += value
		"lifesteal": _game.player_lifesteal += value
		"dodge": _game.player_dodge = clampf(_game.player_dodge + float(value) / 100.0, 0.0, 0.8)
		"flat_dmg": _game.player_flat_dmg += value
		"atk_poison": _game.player_attack_poison += value
		"atk_burn": _game.player_attack_burn += value
		"damage_cap": _game.player_damage_cap = value if _game.player_damage_cap <= 0 else mini(_game.player_damage_cap, value)
		"freeze_chance": _game.player_freeze_chance += float(value) / 100.0
		"dark_crown":
			_game.player_strength += value if value > 0 else 4
			_game.player_max_hp = maxi(10, _game.player_max_hp - 10)
			_game.player_hp = mini(_game.player_hp, _game.player_max_hp)
		# Остальные реликвии срабатывают через боевые/победные хуки ниже.
