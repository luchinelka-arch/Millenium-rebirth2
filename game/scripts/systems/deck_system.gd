extends "res://scripts/core/game_module_base.gd"

## Extracted deck responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func draw_cards(n: int) -> void:
	for i in n:
		if _game.deck.is_empty():
			_game.deck = _game.discard.duplicate()
			_game.discard.clear()
			_game.deck.shuffle()
		if _game.deck.is_empty(): return
		var cname: String = _game.deck.pop_back()
		_game.hand.append(cname)
		var info = _game.card_info(cname)
		if int(info.get("draw_damage", 0)) > 0:
			_game.player_hp -= int(info["draw_damage"])
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "-%d (проклятие)" % int(info["draw_damage"]), Color(0.8, 0.3, 0.4))
		if bool(info.get("chaos", false)):
			_game._apply_chaos_curse()
func _apply_chaos_curse() -> void:
	var effect = randi() % 6
	match effect:
		0:
			_game.player_hp -= 4
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Хаос: -4 HP", Color(0.9, 0.35, 0.45))
		1:
			_game.player_poison += 3
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Хаос: яд 3", Color(0.5, 0.9, 0.3))
		2:
			_game.battle_strength -= 2
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Хаос: -2 силы", Color(0.8, 0.5, 0.9))
		3:
			_game.energy = maxi(0, _game.energy - 1)
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Хаос: -1 энергия", Color(0.7, 0.6, 0.9))
		4:
			_game.player_weak = maxi(_game.player_weak, 2)
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Хаос: слабость", Color(0.8, 0.8, 0.3))
		_:
			_game.player_burn += 3
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Хаос: поджог 3", Color(1, 0.55, 0.2))

func _apply_curse_upkeep() -> void:
	var pain = 0
	var weakness = 0
	var darkness = 0
	for pile in [_game.deck, _game.hand, _game.discard, _game.exhaust_pile]:
		for card_name in pile:
			var cinfo = _game.card_info(str(card_name))
			pain += int(cinfo.get("curse_hp_per_turn", 0))
			weakness += int(cinfo.get("curse_str_per_turn", 0))
			darkness += int(cinfo.get("curse_energy_per_turn", 0))
	if pain > 0:
		_game.player_hp -= pain
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Проклятие боли: -%d HP" % pain, Color(0.9, 0.35, 0.45))
	if weakness > 0:
		_game.battle_strength -= weakness
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Проклятие слабости: -%d силы" % weakness, Color(0.8, 0.65, 0.3))
	if darkness > 0:
		_game.energy = maxi(0, _game.energy - darkness)
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Проклятие тьмы: -%d энергии" % darkness, Color(0.65, 0.45, 0.85))

func attack_bonus() -> int:
	var bonus = _game.player_strength + _game.battle_strength + _game.player_flat_dmg
	bonus += int(_game._equipment_bonus("attack"))
	bonus += int(_game._equipment_bonus("strength"))
	for relic_name in _game.relics:
		if _game.RELICS.has(relic_name) and str(_game.RELICS[relic_name].get("eff", "")) == "weapon_dmg":
			bonus += int(_game.RELICS[relic_name].get("val", 0))
	if _game.player_berserk > 0.0 and _game.player_hp < _game.player_max_hp * _game.player_berserk: bonus += 5
	if _game.player_hp * 2 < _game.player_max_hp:
		for companion_name in _game.companions:
			if _game.NPC_DEFS.has(companion_name) and str(_game.NPC_DEFS[companion_name].get("eff", "")) == "rage":
				bonus += int(_game.NPC_DEFS[companion_name].get("val", 0))
	if _game.player_weak > 0: bonus = int(bonus * 0.75)
	return bonus

func _choose_discard_cards(amount: int) -> void:
	var picks_left = mini(maxi(0, amount), _game.hand.size())
	if picks_left <= 0: return
	var overlay = ColorRect.new()
	overlay.name = "DiscardSelectionModal"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0.01, 0.015, 0.03, 0.94)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 240
	overlay.z_as_relative = false
	_game.add_child(overlay)
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null
		_game.call_deferred("_sync_modal_battle_overlay"))
	_game._sync_modal_battle_overlay()
	var title = Label.new()
	title.text = "Выберите карту для сброса · осталось: %d" % picks_left
	title.position = Vector2(_game.VW * 0.5 - 300, _game.VH * 0.16)
	title.size = Vector2(600, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("f2c86c"))
	overlay.add_child(title)
	var picker = HFlowContainer.new()
	picker.position = Vector2(_game.VW * 0.5 - 500, _game.VH * 0.28)
	picker.size = Vector2(1000, 520)
	picker.add_theme_constant_override("h_separation", 14)
	picker.add_theme_constant_override("v_separation", 12)
	overlay.add_child(picker)
	var redraw_picker: Callable
	redraw_picker = func() -> void:
		for child in picker.get_children(): child.queue_free()
		if is_instance_valid(title): title.text = "Выберите карту для сброса · осталось: %d" % picks_left
		for idx in range(_game.hand.size()):
			var card_index = idx
			var card_name = str(_game.hand[card_index])
			var card_btn = _game.make_card_frame(_game.card_info(card_name), card_name, false, Vector2(176, 246))
			var discard_callback = func(selected_index: int) -> void:
				if selected_index < 0 or selected_index >= _game.hand.size(): return
				var selected_card = str(_game.hand[selected_index])
				_game.hand.remove_at(selected_index)
				_game.discard.append(selected_card)
				picks_left -= 1
				_game.refresh_hand()
				if picks_left <= 0:
					if _game.settings_panel == overlay: _game.settings_panel = null
					overlay.queue_free()
					_game.call_deferred("_sync_modal_battle_overlay")
					_game.discard_selection_done.emit()
				else:
					redraw_picker.call()
			card_btn.pressed.connect(discard_callback.bind(card_index))
			picker.add_child(card_btn)
	redraw_picker.call()
	await _game.discard_selection_done
	_game.refresh_hand()
	_game.update_ui()

func play_card(i: int, forced_target_index: int = -1) -> void:
	if _game.busy or i < 0 or i >= _game.hand.size(): return
	var card: String = str(_game.hand[i])
	var info = _game.card_info(card)
	if info.get("curse", false): return
	# Сначала проверяем энергию: при нехватке ресурса не открываем выбор цели.
	var cost = int(info["cost"])
	if _game.all_cards_free or _game.next_card_free or (_game.player_crown_first_card_free and not _game.race_crown_card_used): cost = 0
	if cost > _game.energy: return
	var selected_target_index = forced_target_index
	if selected_target_index >= 0 and (selected_target_index >= _game.enemies.size() or int(_game.enemies[selected_target_index].get("hp", 0)) <= 0):
		selected_target_index = -1
	var card_needs_single_target = not bool(info.get("multi", false)) and (info.has("dmg") or info.has("weaken_dmg") or info.has("vuln"))
	if card_needs_single_target:
		var living_count = 0
		for enemy in _game.enemies:
			if int(enemy.get("hp", 0)) > 0: living_count += 1
		if living_count > 1:
			selected_target_index = await _game._request_enemy_target(card)
			if selected_target_index < 0: return
	var card_flight_ghost = _game._make_card_flight_ghost(i)
	_game.energy -= cost
	if _game.next_card_free: _game.next_card_free = false
	if _game.player_crown_first_card_free and not _game.race_crown_card_used: _game.race_crown_card_used = true
	_game.hand.remove_at(i)
	if bool(info.get("exhaust", false)): _game.exhaust_pile.append(card)
	else: _game.discard.append(card)
	# Класс определяется не только по нескольким старым иконкам: для новых и гибридных
	# карт есть безопасная классификация по эффектам.
	var cls = _game._card_synergy_class(info)
	info = _game._apply_card_synergy(info, cls)
	_game.last_card_class = cls
	_game.busy = true
	_game.play_sfx(_game.sfx_card)
	_game.update_ui()
	_game._animate_card_flight_ghost(card_flight_ghost, selected_target_index, info)
	_game._spawn_runi_skill_vfx(info)
	if bool(info.get("breaks_block", false)):
		var block_targets: Array[int] = []
		if bool(info.get("multi", false)):
			for bi in _game.enemies.size():
				if int(_game.enemies[bi].get("hp", 0)) > 0: block_targets.append(bi)
		else:
			if selected_target_index >= 0:
				block_targets.append(selected_target_index)
			else:
				var first_alive_for_block = _game._alive_enemies()
				if not first_alive_for_block.is_empty():
					var first_block_target = _game.enemies.find(first_alive_for_block[0])
					if first_block_target >= 0: block_targets.append(first_block_target)
		for bi in block_targets:
			var blocked_enemy: Dictionary = _game.enemies[bi]
			blocked_enemy["block"] = 0
			_game.enemies[bi] = blocked_enemy
	var card_effect_targets: Array[int] = []
	if info.has("dmg"):
		_game._set_runi_animation("idle")
		var hits: int = int(info.get("hits", 1))
		var start_x = _game.base_player_pos.x
		var tw = _game.create_tween()
		tw.tween_property(_game.player_visual, "position:x", start_x + 34, 0.10)
		tw.tween_property(_game.player_visual, "position:x", start_x, 0.13)
		await tw.finished
		_game._set_runi_animation("attack")
		var alive = _game._alive_enemies()
		if bool(info.get("multi", false)):
			for h in hits:
				for e in alive:
					if int(e["hp"]) <= 0: continue
					var idx = _game.enemies.find(e)
					if idx < 0: continue
					if not card_effect_targets.has(idx): card_effect_targets.append(idx)
					var dmg: int = int(info["dmg"]) + _game.attack_bonus()
					var target_for_execute: Dictionary = _game.enemies[idx]
					if _game._equipment_bonus("execute") > 0.0 and float(target_for_execute["hp"]) <= float(target_for_execute["max_hp"]) * 0.25: dmg += int(_game._equipment_bonus("execute"))
					if not _game.first_attack_done:
						_game.first_attack_done = true
						dmg += _game._relic_value("first_hit")
					var sacrifice_bonus = _game._relic_value("risk_dmg")
					if sacrifice_bonus > 0:
						dmg = int(float(dmg) * (1.0 + float(sacrifice_bonus) / 100.0))
						_game.player_hp = maxi(1, _game.player_hp - 2)
					var crit_ch = 0.12 + _game.player_crit_chance + _game._equipment_bonus("crit")
					if info.has("crit"): crit_ch = float(info["crit"]) + _game.player_crit_chance + _game._equipment_bonus("crit")
					if randf() < crit_ch: dmg = int(ceil(float(dmg) * _game._crit_multiplier()))
					if _game.player_double_dmg: dmg *= 2
					var ignore_enemy_block = bool(info.get("pierce", false)) or _game._equipment_bonus("pierce") > 0.0 or _game.player_pierce_charges > 0
					_game.deal_damage_to(idx, dmg, ignore_enemy_block)
					if _game.player_pierce_charges > 0 and not bool(info.get("pierce", false)) and _game._equipment_bonus("pierce") <= 0.0: _game.player_pierce_charges -= 1
					if _game.player_lifesteal + int(_game._equipment_bonus("lifesteal")) > 0: _game.player_hp = mini(_game.player_hp + _game.player_lifesteal + int(_game._equipment_bonus("lifesteal")), _game.player_max_hp)
					var hit_enemy: Dictionary = _game.enemies[idx]
					if _game.player_attack_poison + int(_game._equipment_bonus("poison")) > 0: hit_enemy["poison"] = int(hit_enemy.get("poison", 0)) + _game.player_attack_poison + int(_game._equipment_bonus("poison"))
					if _game.player_attack_burn + int(_game._equipment_bonus("burn")) > 0: hit_enemy["burn"] = int(hit_enemy.get("burn", 0)) + _game.player_attack_burn + int(_game._equipment_bonus("burn"))
					_game.enemies[idx] = hit_enemy
					var freeze_chance_multi = clampf(_game.player_freeze_chance + _game._equipment_bonus("freeze"), 0.0, 1.0)
					if freeze_chance_multi > 0.0 and randf() < freeze_chance_multi:
						_game._apply_freeze_to_enemy(idx)
					await _game.get_tree().create_timer(0.2).timeout
		else:
			var idx_target: int = 0
			for h in hits:
				var alive2 = _game._alive_enemies()
				if alive2.is_empty(): break
				if selected_target_index >= 0:
					if selected_target_index >= _game.enemies.size() or int(_game.enemies[selected_target_index].get("hp", 0)) <= 0: break
					idx_target = selected_target_index
				else:
					var first_alive_target: Dictionary = alive2[0]
					idx_target = _game.enemies.find(first_alive_target)
				if idx_target < 0: break
				var tgt: Dictionary = _game.enemies[idx_target]
				if not card_effect_targets.has(idx_target): card_effect_targets.append(idx_target)
				var dmg: int = int(info["dmg"]) + _game.attack_bonus()
				if not _game.first_attack_done:
					_game.first_attack_done = true
					dmg += _game._relic_value("first_hit")
				var sacrifice_bonus2 = _game._relic_value("risk_dmg")
				if sacrifice_bonus2 > 0:
					dmg = int(float(dmg) * (1.0 + float(sacrifice_bonus2) / 100.0))
					_game.player_hp = maxi(1, _game.player_hp - 2)
				if int(info.get("scaling", 0)) > 0 and int(tgt["hp"]) < int(tgt["max_hp"]) / 2: dmg += int(info["scaling"])
				if _game._equipment_bonus("execute") > 0.0 and float(tgt["hp"]) <= float(tgt["max_hp"]) * 0.25: dmg += int(_game._equipment_bonus("execute"))
				if float(info.get("execute", 0.0)) > 0.0 and int(tgt["hp"]) < int(tgt["max_hp"]) * float(info["execute"]): dmg = int(tgt["max_hp"]) + 999
				var crit_ch = 0.12 + _game.player_crit_chance + _game._equipment_bonus("crit")
				if info.has("crit"): crit_ch = float(info["crit"]) + _game.player_crit_chance + _game._equipment_bonus("crit")
				if randf() < crit_ch:
					dmg = int(ceil(float(dmg) * _game._crit_multiplier()))
					_game.float_text(Vector2(_game.VW/2, _game.VH*0.2), "КРИТ x%.2f!" % _game._crit_multiplier(), Color(1, 0.9, 0.3))
				if _game.player_double_dmg: dmg *= 2
				var ignore_enemy_block_single = bool(info.get("pierce", false)) or _game._equipment_bonus("pierce") > 0.0 or _game.player_pierce_charges > 0
				_game.deal_damage_to(idx_target, dmg, ignore_enemy_block_single)
				if _game.player_pierce_charges > 0 and not bool(info.get("pierce", false)) and _game._equipment_bonus("pierce") <= 0.0: _game.player_pierce_charges -= 1
				if _game.player_lifesteal + int(_game._equipment_bonus("lifesteal")) > 0: _game.player_hp = mini(_game.player_hp + _game.player_lifesteal + int(_game._equipment_bonus("lifesteal")), _game.player_max_hp)
				if _game.player_attack_poison + int(_game._equipment_bonus("poison")) > 0:
					var ee: Dictionary = _game.enemies[idx_target]
					ee["poison"] = int(ee.get("poison", 0)) + _game.player_attack_poison + int(_game._equipment_bonus("poison"))
					_game.enemies[idx_target] = ee
				if _game.player_attack_burn + int(_game._equipment_bonus("burn")) > 0:
					var ee2: Dictionary = _game.enemies[idx_target]
					ee2["burn"] = int(ee2.get("burn", 0)) + _game.player_attack_burn + int(_game._equipment_bonus("burn"))
					_game.enemies[idx_target] = ee2
				var freeze_chance_single = clampf(_game.player_freeze_chance + _game._equipment_bonus("freeze"), 0.0, 1.0)
				if freeze_chance_single > 0.0 and randf() < freeze_chance_single:
					_game._apply_freeze_to_enemy(idx_target)
				_game.hit_stop(0.05)
				await _game.get_tree().create_timer(0.2).timeout
	# Дополнительные эффекты привязаны к тем же целям, что и урон.
	# Массовая карта получает все живые цели; одиночная — только выбранную.
	var has_targeted_non_damage_effect = not info.has("dmg") and (info.has("weaken_dmg") or info.has("vuln"))
	if bool(info.get("multi", false)) and (info.has("dmg") or has_targeted_non_damage_effect):
		for enemy_index in _game.enemies.size():
			if int(_game.enemies[enemy_index].get("hp", 0)) > 0 and not card_effect_targets.has(enemy_index):
				card_effect_targets.append(enemy_index)
	elif has_targeted_non_damage_effect:
		if selected_target_index >= 0 and not card_effect_targets.has(selected_target_index):
			card_effect_targets.append(selected_target_index)
		elif selected_target_index < 0:
			var first_effect_target = _game._alive_enemies()
			if not first_effect_target.is_empty():
				var first_effect_index = _game.enemies.find(first_effect_target[0])
				if first_effect_index >= 0 and not card_effect_targets.has(first_effect_index):
					card_effect_targets.append(first_effect_index)
	for enemy_index in card_effect_targets:
		if enemy_index < 0 or enemy_index >= _game.enemies.size(): continue
		var e: Dictionary = _game.enemies[enemy_index]
		if int(e.get("hp", 0)) <= 0: continue
		# Блок уже снят до применения урона этой карты.
		if int(info.get("poison", 0)) > 0: e["poison"] = int(e.get("poison", 0)) + int(info["poison"])
		if int(info.get("burn", 0)) > 0: e["burn"] = int(e.get("burn", 0)) + int(info["burn"])
		if int(info.get("bleed", 0)) > 0: e["bleed"] = int(e.get("bleed", 0)) + int(info["bleed"])
		var has_freeze_control = bool(info.get("freeze", false))
		if not has_freeze_control and float(info.get("stun", 0.0)) > 0.0:
			has_freeze_control = randf() < clampf(float(info["stun"]), 0.0, 1.0)
		if int(info.get("weaken_dmg", 0)) > 0: e["dmg"] = maxi(1, int(e["dmg"]) - int(info["weaken_dmg"]))
		if int(info.get("vuln", 0)) > 0: e["vuln"] = maxi(int(e.get("vuln", 0)), int(info["vuln"]))
		_game.enemies[enemy_index] = e
		if has_freeze_control:
			_game._apply_freeze_to_enemy(enemy_index)
	if info.has("block"):
		_game.player_block += int(info["block"])
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "+%d блок" % int(info["block"]), Color(0.6, 0.8, 1))
	if bool(info.get("retaliate", false)):
		_game.player_block_damage = maxi(_game.player_block_damage, int(info.get("retaliate_damage", info.get("block", 0))))
		_game.float_text(_game.player_visual.position + Vector2(-50, -175), "Ответный урон: %d" % _game.player_block_damage, Color(1.0, 0.65, 0.45))
	if info.has("block_next"): _game.player_block_next += int(info["block_next"])
	if info.has("thorns"): _game.player_thorns += int(info["thorns"])
	if info.has("heal"):
		_game.player_hp = mini(_game.player_hp + int(info["heal"]), _game.player_max_hp)
		_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + int(info["heal"])
		_game.play_sfx(_game.sfx_heal)
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "+%d HP" % int(info["heal"]), Color(0.5, 1, 0.5))
	if bool(info.get("heal_full", false)):
		var healed = _game.player_max_hp - _game.player_hp
		_game.player_hp = _game.player_max_hp
		_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + healed
	if info.has("max_hp"): _game.player_max_hp += int(info["max_hp"]); _game.player_hp += int(info["max_hp"])
	if info.has("battle_max_hp"):
		_game.player_max_hp += int(info["battle_max_hp"])
		_game.player_hp = mini(_game.player_hp + int(info["battle_max_hp"]), _game.player_max_hp)
	if info.has("energy_gain"):
		_game.energy += int(info["energy_gain"])
		_game.float_text(_game.player_visual.position + Vector2(-50, -170), "+%d энер." % int(info["energy_gain"]), Color(1, 0.85, 0.4))
	if info.has("self_damage"):
		_game.player_hp = maxi(1, _game.player_hp - int(info["self_damage"]))
		_game.play_sfx(_game.sfx_hurt, -4.0)
		_game.float_text(_game.player_visual.position + Vector2(-50, -130), "-%d HP" % int(info["self_damage"]), Color(1, 0.5, 0.6))
	if info.has("strength"):
		_game.battle_strength += int(info["strength"]) # КАРТЫ: сила действует только в этом бою
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Сила +%d" % int(info["strength"]), Color(1, 0.7, 0.3))
	if info.has("stone"): _game.stone_armor += int(info["stone"]); _game.float_text(_game.player_visual.position + Vector2(-50, -160), "+%d блок/ход" % int(info["stone"]), Color(0.6, 0.8, 1))
	if info.has("regen"): _game.player_regen += int(info["regen"]); _game.float_text(_game.player_visual.position + Vector2(-50, -160), "+%d HP/ход" % int(info["regen"]), Color(0.5, 1, 0.5))
	if info.has("lifesteal"): _game.player_lifesteal += int(info["lifesteal"])
	if info.has("attack_poison"): _game.player_attack_poison += int(info["attack_poison"])
	if info.has("attack_burn"): _game.player_attack_burn += int(info["attack_burn"])
	if info.has("freeze_chance"): _game.player_freeze_chance += float(info["freeze_chance"])
	if info.has("flat_dmg"): _game.player_flat_dmg += int(info["flat_dmg"])
	if info.has("blood_pact"): _game.player_flat_dmg += int(info["blood_pact"]); _game.player_hp = maxi(1, _game.player_hp - 1) # КАРТЫ: «Кровавый пакт»
	if bool(info.get("double_dmg", false)): _game.player_double_dmg = true
	if info.has("energy_per_turn"): _game.player_energy_per_turn += int(info["energy_per_turn"])
	if info.has("draw"):
		_game.draw_cards(int(info["draw"]))
		if _game._resolve_battle_player_death(): return
	if info.has("discard"):
		await _game._choose_discard_cards(int(info["discard"]))
	if bool(info.get("free_next", false)): _game.next_card_free = true
	if bool(info.get("free_hand", false)): _game.all_cards_free = true
	
	if info.has("hp_drain"):
		_game.player_hp_drain_per_turn += int(info["hp_drain"])
		_game.float_text(_game.player_visual.position + Vector2(-50, -175), "Истощение: -%d HP/ход" % _game.player_hp_drain_per_turn, Color(0.85, 0.45, 0.55))
	if info.has("draw_per_turn"): _game.player_draw_per_turn += int(info["draw_per_turn"])
	if info.has("max_energy"): _game.max_energy += int(info["max_energy"])
	_game.busy = false
	_game.refresh_hand()
	_game.update_ui()
	if _game._all_enemies_dead(): _game.win_floor()
func _deck_replace(old: String, new: String) -> void:
	for i in _game.deck.size():
		if _game.deck[i] == old: _game.deck[i] = new; return
func _deck_remove_one(cname: String) -> void:
	for i in _game.deck.size():
		if _game.deck[i] == cname: _game.deck.remove_at(i); return
func show_card_chooser(title: String, only_upgradable: bool, cb: Callable) -> void:
	var dim = ColorRect.new()
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_action", Callable(_game, "_finish_encounter_to_map").bind(dim))
	dim.tree_exiting.connect(func() -> void:
		if _game.settings_panel == dim: _game.settings_panel = null)
	_game._add_scene_backdrop(dim, _game.EVENT_RUINS_ART, 0.68)
	var header = Label.new()
	header.text = title.to_upper()
	header.position = Vector2(260, 52)
	header.size = Vector2(1400, 54)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 27)
	header.add_theme_color_override("font_color", Color("f0d7a4"))
	header.add_theme_color_override("font_outline_color", Color("080914"))
	header.add_theme_constant_override("outline_size", 5)
	dim.add_child(header)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(460, 142)
	scroll.size = Vector2(1000, 790)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	dim.add_child(scroll)
	var grid = GridContainer.new()
	grid.columns = 5
	grid.custom_minimum_size = Vector2(1000, 0)
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 24)
	scroll.add_child(grid)
	var seen = {}
	var shown = 0
	for cname in _game.deck:
		if seen.has(cname): continue
		seen[cname] = true
		var ci = _game.card_info(cname)
		if bool(ci.get("curse", false)): continue
		if only_upgradable and cname.ends_with("+"): continue
		shown += 1
		var cc: String = cname
		var btn = _game.make_card_frame(ci, cname, false, Vector2(170, 238))
		btn.pressed.connect(func() -> void:
			dim.queue_free(); _game.settings_panel = null; cb.call(cc))
		grid.add_child(btn)
	if shown == 0:
		var empty = Label.new()
		empty.text = "НЕЧЕГО УЛУЧШАТЬ" if only_upgradable else "НЕТ ПОДХОДЯЩИХ КАРТ"
		empty.position = Vector2(620, 480)
		empty.size = Vector2(680, 70)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 22)
		empty.add_theme_color_override("font_color", Color("ded6ec"))
		dim.add_child(empty)
	var close = Button.new()
	close.text = "ОТМЕНА"
	close.position = Vector2(_game.VW / 2.0 - 110, 964)
	close.size = Vector2(220, 52)
	close.add_theme_font_size_override("font_size", 13)
	_game.style_button(close, Color("8a7da8"))
	close.pressed.connect(func() -> void:
		dim.queue_free(); _game.settings_panel = null; _game.show_map())
	dim.add_child(close)

func _generated_card_upgrade_values(info: Dictionary) -> Dictionary:
	var up: Dictionary = {}
	if info.has("dmg"): up["dmg"] = maxi(int(info["dmg"]) + 2, int(int(info["dmg"]) * 1.5))
	if info.has("hits"): up["hits"] = int(info["hits"]) + 1
	if info.has("block"): up["block"] = maxi(int(info["block"]) + 2, int(int(info["block"]) * 1.5))
	if info.has("heal"): up["heal"] = maxi(int(info["heal"]) + 3, int(int(info["heal"]) * 1.5))
	if info.has("strength"): up["strength"] = maxi(int(info["strength"]) + 2, int(int(info["strength"]) * 1.5))
	if info.has("draw"): up["draw"] = int(info["draw"]) + 1
	if info.has("energy_gain"): up["energy_gain"] = int(info["energy_gain"]) + 1
	if info.has("poison"): up["poison"] = int(int(info["poison"]) * 1.5) + 1
	if info.has("burn"): up["burn"] = int(int(info["burn"]) * 1.5) + 1
	if info.has("bleed"): up["bleed"] = int(int(info["bleed"]) * 1.5) + 1
	if info.has("vuln"): up["vuln"] = int(info["vuln"]) + 1
	if info.has("stone"): up["stone"] = maxi(int(info["stone"]) + 2, int(int(info["stone"]) * 1.5))
	if info.has("regen"): up["regen"] = maxi(int(info["regen"]) + 1, int(int(info["regen"]) * 1.5))
	if info.has("lifesteal"): up["lifesteal"] = maxi(int(info["lifesteal"]) + 1, int(int(info["lifesteal"]) * 1.5))
	if info.has("thorns"): up["thorns"] = int(info["thorns"]) + 2
	if info.has("dodge"): up["dodge"] = minf(0.8, float(info["dodge"]) + 0.05)
	if info.has("crit"): up["crit"] = minf(1.0, float(info["crit"]) + 0.08)
	if info.has("max_hp"): up["max_hp"] = int(info["max_hp"]) + 3
	if info.has("attack_poison"): up["attack_poison"] = int(info["attack_poison"]) + 1
	if info.has("attack_burn"): up["attack_burn"] = int(info["attack_burn"]) + 1
	if info.has("energy_per_turn"): up["energy_per_turn"] = int(info["energy_per_turn"]) + 1
	if up.is_empty(): up["dmg"] = 5
	return up

func _card_upgrade_preview_text(card_name: String) -> String:
	if card_name.ends_with("+"):
		return "Карта уже улучшена."
	var current = _game.card_info(card_name)
	var changes: Dictionary = _game.CARD_UPGRADES[card_name].duplicate(true) if _game.CARD_UPGRADES.has(card_name) else _game._generated_card_upgrade_values(current)
	var field_titles = {"dmg":"Урон", "block":"Блок", "heal":"Лечение", "strength":"Сила атаки", "stone":"Блок/ход", "draw":"Добор", "energy_gain":"Энергия", "energy_per_turn":"Энергия/ход", "poison":"Яд", "burn":"Поджог", "bleed":"Кровотечение", "vuln":"Уязвимость", "regen":"Лечение/ход", "lifesteal":"Вампиризм", "thorns":"Шипы", "crit":"Крит", "dodge":"Уклонение", "max_hp":"Макс. HP", "attack_poison":"Яд на атаках", "attack_burn":"Поджог на атаках", "flat_dmg":"Урон атак", "battle_max_hp":"Макс. HP в бою", "max_energy":"Макс. энергия", "freeze_chance":"Шанс заморозки"}
	var preview_parts: Array[String] = []
	for key in changes.keys():
		if key == "cost":
			continue
		var before = current.get(key, false if changes[key] is bool else 0)
		var after = changes[key]
		if before == after:
			continue
		var title_text = str(field_titles.get(key, key))
		if after is bool:
			if bool(after):
				preview_parts.append("Добавится: " + title_text.to_lower())
			else:
				preview_parts.append("Снимется: " + title_text.to_lower())
		else:
			var before_text = "%d%%" % int(round(float(before) * 100.0)) if before is float and float(before) <= 1.0 else str(before)
			var after_text = "%d%%" % int(round(float(after) * 100.0)) if after is float and float(after) <= 1.0 else str(after)
			preview_parts.append("%s: %s → %s" % [title_text, before_text, after_text])
	if preview_parts.is_empty():
		return "После улучшения карта станет сильнее."
	return "После улучшения: " + " · ".join(preview_parts)

func _style_upgrade_action_button(button: Button, accent: Color, pulse: bool = true) -> void:
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("171427", 0.98)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(9)
	normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.42)
	normal.shadow_size = 8
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color("2b2442", 0.99)
	hover.border_color = accent.lightened(0.22)
	hover.set_border_width_all(3)
	hover.shadow_size = 13
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = accent.darkened(0.62)
	pressed.shadow_size = 3
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color("171522", 0.82)
	disabled.border_color = Color("625a70", 0.7)
	disabled.shadow_size = 0
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_color_override("font_color", Color("fff1d2"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("8b8798"))
	button.add_theme_font_size_override("font_size", 12)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if pulse and not button.disabled:
		var glow_tw = button.create_tween().set_loops()
		glow_tw.tween_property(button, "modulate", Color(1.12, 1.08, 1.18, 1.0), 0.68)
		glow_tw.tween_property(button, "modulate", Color.WHITE, 0.68)

func show_upgrade_chooser() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var dim = ColorRect.new()
	dim.name = "CardForgeOverlay"
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0.012, 0.008, 0.025, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_action", Callable(_game, "_finish_encounter_to_map").bind(dim))
	dim.tree_exiting.connect(func() -> void:
		if _game.settings_panel == dim: _game.settings_panel = null)
	_game._add_scene_backdrop(dim, _game.CAMPFIRE_REFUGE_ART, 0.76)
	var title = Label.new()
	title.text = "КУЗНЯ ПАМЯТИ"
	title.position = Vector2(0, 28)
	title.size = Vector2(_game.VW, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("f0d7a4"))
	title.add_theme_color_override("font_outline_color", Color("080914"))
	title.add_theme_constant_override("outline_size", 5)
	dim.add_child(title)
	var subtitle = Label.new()
	subtitle.text = "УЛУЧШЕНИЕ КАРТ БЕСПЛАТНО · СРАВНИ ЭФФЕКТ ДО И ПОСЛЕ."
	subtitle.position = Vector2(0, 70)
	subtitle.size = Vector2(_game.VW, 26)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("c9bddc"))
	dim.add_child(subtitle)
	var forge_cost_badge := Panel.new()
	forge_cost_badge.name = "ForgeUpgradeCostBadge"
	forge_cost_badge.position = Vector2(_game.VW - 328.0, 25.0)
	forge_cost_badge.size = Vector2(250.0, 40.0)
	var forge_cost_style := StyleBoxFlat.new()
	forge_cost_style.bg_color = Color("21152f", 0.96)
	forge_cost_style.border_color = Color("b18be5", 0.72)
	forge_cost_style.set_border_width_all(1)
	forge_cost_style.set_corner_radius_all(7)
	forge_cost_style.shadow_color = Color(0.48, 0.22, 0.72, 0.22)
	forge_cost_style.shadow_size = 5
	forge_cost_badge.add_theme_stylebox_override("panel", forge_cost_style)
	dim.add_child(forge_cost_badge)
	var forge_cost_label := Label.new()
	forge_cost_label.text = "✦  СТОИМОСТЬ: БЕСПЛАТНО"
	forge_cost_label.position = Vector2(8.0, 3.0)
	forge_cost_label.size = Vector2(234.0, 32.0)
	forge_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forge_cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	forge_cost_label.add_theme_font_size_override("font_size", 11)
	forge_cost_label.add_theme_color_override("font_color", Color("eed59c"))
	forge_cost_badge.add_child(forge_cost_label)
	var all_cards: Array = _game.deck + _game.hand + _game.discard + _game.exhaust_pile
	var seen = {}
	var cards_to_show: Array[String] = []
	for card_variant in all_cards:
		var card_name = str(card_variant)
		if seen.has(card_name): continue
		seen[card_name] = true
		if bool(_game.card_info(card_name).get("curse", false)): continue
		cards_to_show.append(card_name)
	var cols = 5 if _game.VW >= 1500.0 else (4 if _game.VW >= 1100.0 else 3)
	var cell_w = minf(236.0, (_game.VW - 100.0 - float(cols - 1) * 18.0) / float(cols))
	var cell_h = 350.0
	var grid_w = cols * cell_w + (cols - 1) * 18.0
	var rows = maxi(1, int(ceil(float(cards_to_show.size()) / float(cols))))
	var grid_h = rows * cell_h + maxi(0, rows - 1) * 16.0
	var scroll = ScrollContainer.new()
	scroll.name = "UpgradeCardsScroll"
	var scroll_y = maxf(112.0, (_game.VH - grid_h - 78.0) * 0.5) if rows == 1 else 112.0
	scroll.position = Vector2((_game.VW - grid_w - 24.0) * 0.5, scroll_y)
	scroll.size = Vector2(grid_w + 24.0, _game.VH - scroll_y - 132.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	dim.add_child(scroll)
	var forge_scrollbar := scroll.get_v_scroll_bar()
	if forge_scrollbar != null:
		var forge_scroll_track := StyleBoxFlat.new()
		forge_scroll_track.bg_color = Color("100b1b", 0.84)
		forge_scroll_track.border_color = Color("6b5488", 0.50)
		forge_scroll_track.set_border_width_all(1)
		forge_scroll_track.set_corner_radius_all(4)
		var forge_scroll_grabber := StyleBoxFlat.new()
		forge_scroll_grabber.bg_color = Color("8c70b7", 0.92)
		forge_scroll_grabber.border_color = Color("d0b1ed", 0.82)
		forge_scroll_grabber.set_border_width_all(1)
		forge_scroll_grabber.set_corner_radius_all(4)
		var forge_scroll_hover := forge_scroll_grabber.duplicate() as StyleBoxFlat
		forge_scroll_hover.bg_color = Color("b18be5", 0.98)
		forge_scrollbar.add_theme_stylebox_override("scroll", forge_scroll_track)
		forge_scrollbar.add_theme_stylebox_override("grabber", forge_scroll_grabber)
		forge_scrollbar.add_theme_stylebox_override("grabber_highlight", forge_scroll_hover)
		forge_scrollbar.add_theme_stylebox_override("grabber_pressed", forge_scroll_hover)
		forge_scrollbar.custom_minimum_size.x = 12.0
	var grid = GridContainer.new()
	grid.name = "UpgradeCardActionGrid"
	grid.columns = cols
	grid.custom_minimum_size = Vector2(grid_w, grid_h)
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)
	for card_name in cards_to_show:
		var cc = card_name
		var info = _game.card_info(cc)
		var copies = all_cards.count(cc)
		var wrap = Control.new()
		wrap.name = "UpgradePair_%s" % cc.validate_filename()
		wrap.custom_minimum_size = Vector2(cell_w, cell_h)
		wrap.size = Vector2(cell_w, cell_h)
		wrap.clip_contents = false
		wrap.mouse_filter = Control.MOUSE_FILTER_PASS
		var backing = Panel.new()
		backing.position = Vector2(5, 2)
		backing.size = Vector2(cell_w - 10.0, cell_h - 4.0)
		_game._style_fantasy_panel(backing, Color("171326", 0.96), Color("80639e"), 8)
		wrap.add_child(backing)
		var card_w = minf(172.0, cell_w - 48.0)
		var card_h = card_w * 260.0 / 186.0
		var prev = _game.make_card_frame(info, cc, false, Vector2(card_w, card_h))
		prev.name = "UpgradeCardPreview"
		prev.position = Vector2((cell_w - card_w) * 0.5, 8.0)
		prev.disabled = true
		prev.mouse_filter = Control.MOUSE_FILTER_PASS
		wrap.add_child(prev)
		var count_lbl = Label.new()
		count_lbl.text = "КОПИЙ В КОЛОДЕ: %d" % copies
		count_lbl.position = Vector2(8, card_h + 7.0)
		count_lbl.size = Vector2(cell_w - 16.0, 16)
		count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count_lbl.add_theme_font_size_override("font_size", 9)
		count_lbl.add_theme_color_override("font_color", Color("b8accd"))
		wrap.add_child(count_lbl)
		var action = Button.new()
		action.name = "UpgradeActionButton"
		action.text = "УЛУЧШИТЬ · БЕСПЛАТНО" if not cc.ends_with("+") else "УЛУЧШЕНА"
		action.position = Vector2(10, card_h + 29.0)
		action.size = Vector2(cell_w - 54.0, 36.0)
		action.disabled = cc.ends_with("+")
		_game._style_upgrade_action_button(action, Color("b49a55"), false)
		action.add_theme_font_size_override("font_size", 10)
		action.tooltip_text = "Что даёт улучшение:\n" + _game._card_upgrade_preview_text(cc)
		if cc.ends_with("+"):
			var upgraded_rune := Label.new()
			upgraded_rune.name = "UpgradedCornerRune"
			upgraded_rune.text = "✦"
			upgraded_rune.position = Vector2(card_w - 27.0, 4.0)
			upgraded_rune.size = Vector2(22.0, 22.0)
			upgraded_rune.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			upgraded_rune.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			upgraded_rune.add_theme_font_size_override("font_size", 18)
			upgraded_rune.add_theme_color_override("font_color", Color("f3d37e"))
			upgraded_rune.add_theme_color_override("font_outline_color", Color("25172d"))
			upgraded_rune.add_theme_constant_override("outline_size", 3)
			upgraded_rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
			prev.add_child(upgraded_rune)
		action.mouse_entered.connect(func() -> void:
			prev.pivot_offset = prev.size * 0.5
			prev.scale = Vector2(1.025, 1.025))
		action.mouse_exited.connect(func() -> void:
			prev.scale = Vector2.ONE)
		action.pressed.connect(func() -> void:
			if cc.ends_with("+"): return
			action.disabled = true
			var flash := ColorRect.new()
			flash.name = "ForgeUpgradeFlash"
			flash.position = Vector2.ZERO
			flash.size = prev.size
			flash.color = Color(1.0, 0.88, 0.58, 0.48)
			flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			flash.z_index = 24
			prev.add_child(flash)
			_game.play_sfx(_game.sfx_hit)
			_game._deck_replace(cc, _game.upgrade_card(cc))
			_game.unlock_achievement("upgrader")
			_game.quest_counters["upgrades"] = int(_game.quest_counters.get("upgrades", 0)) + 1
			_game.save_run_file()
			var flash_tween: Tween = _game.create_tween()
			flash_tween.tween_property(flash, "color:a", 0.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			flash_tween.finished.connect(func() -> void:
				if is_instance_valid(dim):
					dim.queue_free()
				if _game.settings_panel == dim:
					_game.settings_panel = null
				_game.show_upgrade_chooser()))
		wrap.add_child(action)
		var price_label := Label.new()
		price_label.name = "UpgradePriceLabel"
		price_label.text = "ЦЕНА: БЕСПЛАТНО" if not cc.ends_with("+") else "ЭФФЕКТ ПРИМЕНЁН"
		price_label.position = Vector2(8.0, card_h + 67.0)
		price_label.size = Vector2(cell_w - 16.0, 16.0)
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_label.add_theme_font_size_override("font_size", 9)
		price_label.add_theme_color_override("font_color", Color("e4c78d") if not cc.ends_with("+") else Color("98cda9"))
		price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(price_label)
		var remove_btn = Button.new()
		remove_btn.name = "RemoveCardIcon"
		remove_btn.text = ""
		var trash_icon_source: Texture2D = _game.make_game_icon_art("trash_can", "achievement", Color("d9a1ae"), "memory_forge_trash_can")
		var trash_icon_image: Image = trash_icon_source.get_image() if trash_icon_source != null else null
		if trash_icon_image != null and not trash_icon_image.is_empty():
			trash_icon_image.resize(24, 24, Image.INTERPOLATE_NEAREST)
			remove_btn.icon = ImageTexture.create_from_image(trash_icon_image)
		else:
			remove_btn.icon = trash_icon_source
		remove_btn.position = Vector2(cell_w - 40.0, card_h + 29.0)
		remove_btn.size = Vector2(30, 36)
		remove_btn.tooltip_text = "Убрать карту из колоды"
		_game._style_upgrade_action_button(remove_btn, Color("8b465a"), false)
		wrap.add_child(remove_btn)
		var confirm = Panel.new()
		confirm.name = "RemoveConfirmation"
		confirm.position = Vector2(8, cell_h - 82.0)
		confirm.size = Vector2(cell_w - 16.0, 72.0)
		confirm.visible = false
		confirm.z_index = 80
		confirm.z_as_relative = false
		_game._style_fantasy_panel(confirm, Color("160d1b", 0.99), Color("b85b6c"), 8)
		wrap.add_child(confirm)
		var confirm_text = Label.new()
		confirm_text.text = "Убрать «%s» навсегда?" % cc
		confirm_text.position = Vector2(6, 5)
		confirm_text.size = Vector2(cell_w - 28.0, 24)
		confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		confirm_text.add_theme_font_size_override("font_size", 10)
		confirm_text.add_theme_color_override("font_color", Color("f3d9df"))
		confirm.add_child(confirm_text)
		var yes = Button.new()
		yes.text = "ДА"
		yes.position = Vector2(16, 36)
		yes.size = Vector2((cell_w - 48.0) * 0.5, 28)
		_game._style_upgrade_action_button(yes, Color("b84f62"), false)
		yes.pressed.connect(func() -> void:
			_game._deck_remove_one(cc)
			dim.queue_free(); _game.settings_panel = null
			_game.save_run_file(); _game.show_map())
		confirm.add_child(yes)
		var no = Button.new()
		no.text = "НЕТ"
		no.position = Vector2(24 + (cell_w - 48.0) * 0.5, 36)
		no.size = Vector2((cell_w - 48.0) * 0.5, 28)
		_game._style_upgrade_action_button(no, Color("82758f"), false)
		no.pressed.connect(func() -> void: confirm.visible = false)
		confirm.add_child(no)
		remove_btn.pressed.connect(func() -> void: confirm.visible = not confirm.visible)
		grid.add_child(wrap)
	if cards_to_show.is_empty():
		var empty = Label.new()
		empty.text = "НЕТ КАРТ ДЛЯ УЛУЧШЕНИЯ"
		empty.position = Vector2(0, _game.VH * 0.48)
		empty.size = Vector2(_game.VW, 40)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 20)
		empty.add_theme_color_override("font_color", Color("e0d4ef"))
		dim.add_child(empty)
	var close = Button.new()
	close.text = "ВЕРНУТЬСЯ"
	close.position = Vector2(_game.VW * 0.5 - 100.0, _game.VH - 62.0)
	close.size = Vector2(200, 42)
	_game._style_upgrade_action_button(close, Color("8a7da8"), false)
	close.pressed.connect(func() -> void:
		dim.queue_free(); _game.settings_panel = null; _game.show_map())
	dim.add_child(close)

func _card_synergy_class(info: Dictionary) -> String:
	var icon_name = str(info.get("icon", ""))
	if _game.CARD_CLASSES.has(icon_name): return str(_game.CARD_CLASSES[icon_name])
	for key in ["dmg", "hits", "execute", "scaling"]:
		if info.has(key): return "Воин"
	for key in ["block", "stone", "block_next", "thorns", "retaliate", "damage_cap", "breaks_block"]:
		if info.has(key): return "Страж"
	for key in ["heal", "heal_full", "lifesteal", "regen", "max_hp", "self_damage", "blood_pact"]:
		if info.has(key): return "Кровь"
	for key in ["poison", "burn", "bleed", "freeze", "freeze_chance", "stun", "weaken_dmg", "vuln"]:
		if info.has(key): return "Природа"
	for key in ["energy_gain", "energy_per_turn", "draw", "draw_per_turn", "free_next", "free_hand", "max_energy", "chaos"]:
		if info.has(key): return "Маг"
	# Utility cards без прямого числового урона также участвуют в ротации.
	return "Маг"

func _apply_card_synergy(info: Dictionary, synergy_class: String) -> Dictionary:
	if synergy_class == "" or synergy_class != _game.last_card_class:
		_game.class_combo = 0
		return info
	_game.class_combo += 1
	var bonus = 2 + _game.class_combo
	var boosted = false
	# Прямые эффекты получают полный бонус серии.
	for key in ["dmg", "block", "heal", "poison", "burn", "bleed", "strength", "energy_gain"]:
		if info.has(key) and int(info[key]) > 0:
			info[key] = int(info[key]) + bonus
			boosted = true
	# Длительные пассивы усилены осторожнее: +1 за серию, чтобы не ломать баланс.
	for key in ["stone", "regen", "lifesteal", "thorns", "block_next", "max_hp", "flat_dmg", "attack_poison", "attack_burn", "draw_per_turn", "energy_per_turn", "max_energy", "vuln", "weaken_dmg", "blood_pact", "damage_cap"]:
		if info.has(key) and int(info[key]) > 0:
			info[key] = int(info[key]) + 1
			boosted = true
	if info.has("draw"):
		info["draw"] = int(info["draw"]) + 1
		boosted = true
	# Вероятностные эффекты получают небольшой, ограниченный бонус к шансу.
	for key in ["crit", "stun", "freeze_chance"]:
		if info.has(key):
			info[key] = minf(1.0, float(info[key]) + 0.05)
			boosted = true
	if bool(info.get("double_dmg", false)):
		info["flat_dmg"] = int(info.get("flat_dmg", 0)) + bonus
		boosted = true
	# Чисто служебные карты (например, бесплатная рука или полное лечение)
	# тоже получают измеримый эффект, а не только визуальную надпись серии.
	if not boosted:
		info["draw"] = int(info.get("draw", 0)) + 1
	_game.float_text(_game.player_visual.position + Vector2(-50, -190), "Синергия %s ×%d · +%d" % [synergy_class, _game.class_combo, bonus], Color(1, 0.6, 1.0))
	return info

func _card_duration_note(info: Dictionary) -> Dictionary:
	# Internal effect duration stays in the card data and rules; do not append a technical
	# battle-duration disclaimer to the text shown on the card face.
	return info

func _card_energy_impact_score(info: Dictionary) -> float:
	var score = 0.0
	var hit_count = maxi(1, int(info.get("hits", 1)))
	var target_multiplier = 1.45 if bool(info.get("multi", false)) else 1.0
	score += float(info.get("dmg", 0)) * float(hit_count) * target_multiplier
	score += float(info.get("block", 0)) * 0.72
	score += float(info.get("heal", 0)) * 0.78
	score += float(info.get("draw", 0)) * 3.0
	score += float(info.get("energy_gain", 0)) * 5.5
	score += float(info.get("strength", 0)) * 2.6
	score += float(info.get("stone", 0)) * 2.2
	score += float(info.get("poison", 0)) * 1.45 * target_multiplier
	score += float(info.get("burn", 0)) * 1.45 * target_multiplier
	score += float(info.get("bleed", 0)) * 1.25 * target_multiplier
	score += float(info.get("vuln", 0)) * 2.5
	score += float(info.get("weaken_dmg", 0)) * 2.4
	score += float(info.get("regen", 0)) * 2.8
	score += float(info.get("lifesteal", 0)) * 2.0
	score += float(info.get("thorns", 0)) * 1.8
	score += float(info.get("attack_poison", 0)) * 2.4
	score += float(info.get("attack_burn", 0)) * 2.4
	score += float(info.get("energy_per_turn", 0)) * 6.0
	score += float(info.get("block_next", 0)) * 0.25
	score += float(info.get("flat_dmg", 0)) * 3.2
	score += float(info.get("max_hp", 0)) * 0.35
	score += float(info.get("battle_max_hp", 0)) * 0.3
	score += float(info.get("max_energy", 0)) * 6.0
	score += float(info.get("draw_per_turn", 0)) * 3.0
	score += float(info.get("dodge", 0.0)) * 10.0
	score += float(info.get("crit", 0.0)) * 10.0
	score += float(info.get("freeze_chance", 0.0)) * 10.0
	score += float(info.get("stun", 0.0)) * 8.0
	if bool(info.get("pierce", false)): score += 2.0
	if bool(info.get("breaks_block", false)): score += 4.0
	if bool(info.get("freeze", false)): score += 5.0
	if bool(info.get("double_dmg", false)): score += 16.0
	if bool(info.get("free_next", false)): score += 4.0
	if bool(info.get("free_hand", false)): score += 14.0
	if bool(info.get("heal_full", false)): score += 28.0
	if bool(info.get("retaliate", false)): score += 4.0
	if bool(info.get("free_turn", false)): score += 4.0
	score += float(info.get("execute", 0.0)) * 12.0
	score -= float(info.get("self_damage", 0)) * 1.25
	score -= float(info.get("hp_drain", 0)) * 1.0
	return maxf(0.0, score)

func _balanced_card_energy_cost(card_name: String, info: Dictionary) -> int:
	var original_cost = clampi(int(info.get("cost", 1)), 0, 5)
	if bool(info.get("curse", false)):
		return 0
	var impact = _game._card_energy_impact_score(info)
	if original_cost == 0:
		# Бесплатные карты сохраняют свою роль, если они исчерпываются,
		# оплачиваются здоровьем или дают небольшой темп. Сильные бесплатные
		# карты без платы получают реальную цену энергии.
		if bool(info.get("exhaust", false)) or int(info.get("self_damage", 0)) > 0:
			return 0
		if impact <= 9.5:
			return 0
		return 2 if impact > 22.0 else 1
	var justified_cost = 1
	if impact > 40.0: justified_cost = 5
	elif impact > 28.0: justified_cost = 4
	elif impact > 18.5: justified_cost = 3
	elif impact > 9.5: justified_cost = 2
	# Не переписываем задумку автора целиком: стоимость корректируется
	# максимум на один пункт, но уже не отрывается от силы карты.
	if justified_cost > original_cost:
		return mini(justified_cost, original_cost + 1)
	if justified_cost < original_cost:
		return maxi(justified_cost, original_cost - 1)
	return original_cost

func card_info(cname: String) -> Dictionary:
	if cname == "Проклятие слаб.": cname = "Проклятие слабости" # совместимость со старыми колодами
	if _game.CARDS.has(cname):
		var base_info: Dictionary = _game.CARDS[cname].duplicate(true)
		base_info["cost"] = _game._balanced_card_energy_cost(cname, base_info)
		return _game._card_duration_note(base_info)
	var base = cname.trim_suffix("+")
	if _game.CARDS.has(base):
		var info2: Dictionary = _game.CARDS[base].duplicate()
		if _game.CARD_UPGRADES.has(base):
			for k in _game.CARD_UPGRADES[base]: info2[k] = _game.CARD_UPGRADES[base][k]
			info2["is_up"] = true
		elif not _game.auto_upgrades.has(cname):
			# Совместимость со старыми сохранениями: восстанавливаем динамическое
			# улучшение по той же формуле, если старый сейв не хранил его значения.
			_game.auto_upgrades[cname] = _game._generated_card_upgrade_values(info2)
		if _game.auto_upgrades.has(cname):
			for k2 in _game.auto_upgrades[cname]: info2[k2] = _game.auto_upgrades[cname][k2]
			info2["is_up"] = true
		# Пересобираем текст ПОСЛЕ применения всех улучшений: цифры на карточке
		# теперь совпадают с фактическими параметрами, включая auto_upgrades.
		if bool(info2.get("is_up", false)):
			var desc_parts: Array[String] = []
			if info2.has("dmg"): desc_parts.append("%d урона" % int(info2["dmg"]))
			if info2.has("hits") and int(info2["hits"]) > 1: desc_parts.append("%d раза" % int(info2["hits"]))
			if info2.has("block"): desc_parts.append("%d блока" % int(info2["block"]))
			if info2.has("heal"): desc_parts.append("+%d HP" % int(info2["heal"]))
			if info2.has("energy_gain"): desc_parts.append("+%d энергии" % int(info2["energy_gain"]))
			if info2.has("strength"): desc_parts.append("+%d силы" % int(info2["strength"]))
			if info2.has("max_hp"): desc_parts.append("+%d макс. HP" % int(info2["max_hp"]))
			if info2.has("max_energy"): desc_parts.append("+%d макс. энергии" % int(info2["max_energy"]))
			if info2.has("stone"): desc_parts.append("+%d блока/ход" % int(info2["stone"]))
			if info2.has("regen"): desc_parts.append("+%d HP/ход" % int(info2["regen"]))
			if info2.has("lifesteal"): desc_parts.append("+%d HP за атаку" % int(info2["lifesteal"]))
			if info2.has("dodge"): desc_parts.append("+%d%% уклонения" % int(float(info2["dodge"]) * 100.0))
			if info2.has("crit"): desc_parts.append("+%d%% крита" % int(float(info2["crit"]) * 100.0))
			if info2.has("thorns"): desc_parts.append("+%d шипов" % int(info2["thorns"]))
			if info2.has("draw"): desc_parts.append("добор %d" % int(info2["draw"]))
			if info2.has("draw_damage"): desc_parts.append("добор %d при получении урона" % int(info2["draw_damage"]))
			if info2.has("block_next"): desc_parts.append("+%d блока в начале следующего боя" % int(info2["block_next"]))
			if info2.has("energy_per_turn"): desc_parts.append("+%d энергии/ход" % int(info2["energy_per_turn"]))
			if info2.has("flat_dmg"): desc_parts.append("+%d урона к атакам" % int(info2["flat_dmg"]))
			if info2.has("attack_poison"): desc_parts.append("+%d яда на атаках" % int(info2["attack_poison"]))
			if info2.has("attack_burn"): desc_parts.append("+%d поджога на атаках" % int(info2["attack_burn"]))
			if info2.has("freeze"): desc_parts.append("заморозка %d" % int(info2["freeze"]))
			if info2.has("freeze_chance"): desc_parts.append("шанс заморозки %d%%" % int(float(info2["freeze_chance"]) * 100.0))
			if info2.has("weaken_dmg"): desc_parts.append("снижение урона врага на %d" % int(info2["weaken_dmg"]))
			if info2.has("max_hp"): desc_parts.append("+%d макс. HP" % int(info2["max_hp"]))
			if info2.has("poison"): desc_parts.append("+%d яда" % int(info2["poison"]))
			if info2.has("burn"): desc_parts.append("+%d поджога" % int(info2["burn"]))
			if info2.has("bleed"): desc_parts.append("+%d кровотечения" % int(info2["bleed"]))
			if info2.has("vuln"): desc_parts.append("уязвимость %d" % int(info2["vuln"]))
			if info2.has("double_dmg"): desc_parts.append("двойной урон")
			if desc_parts.size() > 0: info2["desc"] = ", ".join(desc_parts)
			else: info2["desc"] = str(info2.get("desc", "Карта улучшена")) + " (Улучшено)"
			info2["cost"] = int(_game.card_info(base).get("cost", info2.get("cost", 1)))
		return _game._card_duration_note(info2)
	return _game._card_duration_note(_game.CARDS["Удар"].duplicate())
func upgrade_card(cname: String) -> String:
	if cname.ends_with("+"): return cname
	var info: Dictionary = _game.card_info(cname)
	if bool(info.get("curse", false)): return cname
	# Один и тот же расчёт используется и в подсказке до клика, и при фактическом улучшении.
	var up: Dictionary = _game.CARD_UPGRADES[cname].duplicate(true) if _game.CARD_UPGRADES.has(cname) else _game._generated_card_upgrade_values(info)
	up["cost"] = int(info.get("cost", 1))
	_game.auto_upgrades[cname + "+"] = up
	return cname + "+"
func refresh_hand() -> void:
	if not _game.hand_box or not is_instance_valid(_game.hand_box) or not _game.hand_strip or not is_instance_valid(_game.hand_strip):
		return
	for c in _game.hand_strip.get_children():
		c.queue_free()
	var n = _game.hand.size()
	var view_w = maxf(320.0, _game.hand_box.size.x)
	var view_h = maxf(250.0, _game.hand_box.size.y)
	if n == 0:
		_game.hand_strip.custom_minimum_size = Vector2(view_w, view_h)
		_game.hand_strip.size = Vector2(view_w, view_h)
		_game.hand_box.set_deferred("scroll_horizontal", 0)
		return
	# Центральный веер: карты перекрываются, крайние слегка наклонены и подняты.
	var overlap = 0.08 if n == 4 else (0.23 if n >= 5 and n <= 6 else (0.28 if n >= 7 else 0.0))
	var preferred_card_w = 200.0 if n <= 3 else (190.0 if n == 4 else (186.0 if n == 5 else 178.0))
	var width_limited_card_w = (view_w - 18.0) / maxf(1.0, 1.0 + float(n - 1) * (1.0 - overlap))
	var height_limited_card_w = (view_h - 24.0) / 1.40
	var card_w = clampf(minf(preferred_card_w, minf(width_limited_card_w, height_limited_card_w)), 112.0, 186.0)
	var card_h = card_w * 1.40
	var step = card_w * (1.0 - overlap)
	var spread = card_w + maxf(0.0, float(n - 1)) * step
	var content_w = maxf(view_w, spread + 12.0)
	_game.hand_strip.custom_minimum_size = Vector2(content_w, view_h)
	_game.hand_strip.size = Vector2(content_w, view_h)
	var start_x = (content_w - spread) * 0.5
	for i in _game.hand.size():
		var card: String = str(_game.hand[i])
		var info = _game.card_info(card)
		var cost = int(info["cost"])
		if _game.all_cards_free or _game.next_card_free: cost = 0
		var display_info: Dictionary = info.duplicate()
		display_info["cost"] = cost
		var btn = _game.make_card_frame(display_info, card, true, Vector2(card_w, card_h))
		var card_affordable = cost <= _game.energy and not bool(info.get("curse", false))
		btn.set_meta("hand_dimmed", true)
		btn.set_meta("hand_unaffordable", not card_affordable)
		btn.modulate = Color(0.90, 0.87, 0.98, 1.0) if card_affordable else Color(0.76, 0.58, 0.62, 1.0)
		var normalized = 0.0 if n <= 1 else (float(i) / float(n - 1)) * 2.0 - 1.0
		var arc_y = absf(normalized) * (10.0 if n <= 4 else 18.0)
		btn.position = Vector2(start_x + float(i) * step, maxf(2.0, view_h - card_h - 12.0 - arc_y))
		btn.rotation = normalized * deg_to_rad(3.0 if n >= 5 else 2.2)
		btn.z_index = i + 2
		btn.set_meta("hand_base_z", i + 2)
		btn.pivot_offset = Vector2(card_w * 0.5, card_h)
		btn.disabled = _game.busy
		btn.tooltip_text = ("Не хватает энергии: нужно %d, доступно %d. " % [cost, _game.energy] if cost > _game.energy else "") + "ЛКМ — разыграть · ПКМ — сбросить без эффекта · перетащи на врага, чтобы выбрать цель."
		btn.pressed.connect(_game._on_hand_card_pressed.bind(i))
		btn.gui_input.connect(_game._on_hand_card_gui_input.bind(i))
		btn.set_meta("hand_card_index", i)
		_game.hand_strip.add_child(btn)
	_game.hand_box.set_deferred("scroll_horizontal", 0)

func _load_card_pile(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		for card_value in value:
			var card_name = str(card_value)
			if card_name == "Проклятие слаб.": card_name = "Проклятие слабости"
			if card_name != "": result.append(card_name)
	return result

func _card_inventory_total() -> int:
	return _game.deck.size() + _game.hand.size() + _game.discard.size() + _game.exhaust_pile.size()
