extends "res://scripts/core/game_module_base.gd"

## Extracted deck responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func draw_cards(n: int) -> void:
	for i in n:
		if _game.deck.is_empty():
			# Колода кончилась — сброс перемешивается и становится новой колодой добора.
			# Сожжённые карты (Пепел) в перемешивание не попадают.
			if _game.discard.is_empty(): return
			_game.deck = _game.discard.duplicate()
			_game.discard.clear()
			_game.deck.shuffle()
			if _game.player_visual != null and is_instance_valid(_game.player_visual):
				_game.float_text(_game.player_visual.position + Vector2(-70, -260), "Сброс перемешан в колоду", Color("cfe8ff"))
		if _game.deck.is_empty(): return
		var cname: String = _game.deck.pop_back()
		_game.hand.append(cname)
		_game._architecture_modules["heritage"].mark_card_seen(cname)
		var info = _game.card_info(cname)
		var demon_draw = _game._architecture_modules.get("synergy")
		if demon_draw != null and bool(info.get("curse", false)):
			demon_draw.on_curse_drawn()
		if demon_draw != null and demon_draw.is_demon() and bool(info.get("curse", false)):
			# Демон: добор проклятия даёт 1 энергию вместо урона или хаоса.
			_game.energy += 1
			continue
		if int(info.get("draw_damage", 0)) > 0:
			_game.player_hp -= int(info["draw_damage"])
			_blood_pain(int(info["draw_damage"]))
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
	# V80: демон не страдает от проклятий — он ими питается (см. card_synergy_system.demon_turn_bonus).
	var curse_synergy = _game._architecture_modules.get("synergy")
	if curse_synergy != null and curse_synergy.demon_curse_upkeep_factor() <= 0.0:
		return
	for pile in [_game.deck, _game.hand, _game.discard, _game.exhaust_pile]:
		for card_name in pile:
			var cinfo = _game.card_info(str(card_name))
			pain += int(cinfo.get("curse_hp_per_turn", 0))
			weakness += int(cinfo.get("curse_str_per_turn", 0))
			darkness += int(cinfo.get("curse_energy_per_turn", 0))
	if pain > 0:
		_game.player_hp -= pain
		_blood_pain(pain)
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
	for companion_name in _game.companions:
		if _game.NPC_DEFS.has(companion_name) and str(_game.NPC_DEFS[companion_name].get("eff", "")) == "rage":
			bonus += 2 + int(_game.biome_index() / 2) # V69: Тор даёт +2 силы всегда, растёт с локациями
			if _game.player_hp * 2 < _game.player_max_hp:
				bonus += int(_game.NPC_DEFS[companion_name].get("val", 0))
	var hall_atk: Variant = _game._architecture_modules.get("hall")
	if hall_atk != null: bonus += int(hall_atk.attack_bonus_extra())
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
				var discard_synergy = _game._architecture_modules.get("synergy")
				if discard_synergy != null: discard_synergy.on_card_discarded(selected_card)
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

const EmberCast = preload("res://scripts/ember_cast.gd")
func cast_cue(info: Dictionary, target: int, partner: bool) -> void:
	if not is_instance_valid(_game.player_visual) or not _game.player_visual.is_visible_in_tree(): return
	var actor: Node2D = _game.player_visual
	if partner:
		actor = actor.get_node_or_null("CoopPartnerFigure") as Node2D
		if actor == null: return
	var start: Vector2 = actor.global_position - Vector2(0,98 if partner else 126)
	var school := EmberCast.school(info)
	var ends: Array[Vector2] = []
	if info.has("dmg") or info.has("poison") or info.has("burn") or info.has("chill") or info.has("vuln") or info.get("multi",false):
		for idx in _game.enemies.size():
			if not info.get("multi",false) and target >= 0 and idx != target: continue
			var foe: Dictionary = _game.enemies[idx]
			var body: Node2D = foe.get("visual") as Node2D
			if is_instance_valid(body) and int(foe.get("hp",0)) > 0:
				ends.append(body.global_position-Vector2(0,107))
				if not info.get("multi",false): break
	if ends.is_empty(): ends.append(start)
	for end_point in ends:
		var burst := EmberCast.new()
		_game.add_child(burst)
		burst.launch(start,end_point,school)

func affects_enemy(info: Dictionary) -> bool:
	for key in ["dmg", "weaken_dmg", "vuln", "chill", "poison", "burn", "bleed", "freeze", "stun", "oil", "ignite_burst", "burn_mult", "poison_mult", "poison_tick", "breaks_block", "execute", "chill_poison", "chill_burn"]:
		if info.has(key): return true
	return false

func play_card(i: int, forced_target_index: int = -1) -> void:
	if _game.busy or i < 0 or i >= _game.hand.size(): return
	var card: String = str(_game.hand[i])
	var info = _game.card_info(card)
	if info.get("curse", false): return
	# V80: цифры карты учитывают проклятия, сожжения, сброс и текущий блок (архетипы).
	var synergy_mod = _game._architecture_modules.get("synergy")
	if synergy_mod != null: info = synergy_mod.scaled_info(info)
	# Сначала проверяем энергию: при нехватке ресурса не открываем выбор цели.
	var cost = int(info["cost"])
	if _game.all_cards_free or _game.next_card_free or (_game.player_crown_first_card_free and not _game.race_crown_card_used): cost = 0
	if cost > _game.energy: return
	var selected_target_index = forced_target_index
	if selected_target_index >= 0 and (selected_target_index >= _game.enemies.size() or int(_game.enemies[selected_target_index].get("hp", 0)) <= 0):
		selected_target_index = -1
	var card_needs_single_target = not bool(info.get("multi", false)) and affects_enemy(info)
	var taunt_force: int = _game._architecture_modules["mobs"].taunt_index()
	if card_needs_single_target and taunt_force >= 0 and selected_target_index != taunt_force:
		if selected_target_index >= 0: _game._architecture_modules["mobs"].taunt_notice(taunt_force)
		selected_target_index = taunt_force
	if card_needs_single_target:
		var living_count = 0
		for enemy in _game.enemies:
			if int(enemy.get("hp", 0)) > 0: living_count += 1
		# V81: если карту бросили прямо на врага, цель уже выбрана — не спрашиваем повторно.
		if living_count > 1 and selected_target_index < 0:
			selected_target_index = await _game._request_enemy_target(card)
			if selected_target_index < 0: return
	var card_flight_ghost = _game._make_card_flight_ghost(i)
	# V81: если карту тащили мышью, полёт начинается с того места, где её отпустили.
	var drag_presenter = _game._architecture_modules.get("card_drag")
	if drag_presenter != null:
		var drop_from: Vector2 = drag_presenter.take_drop_position()
		if card_flight_ghost != null and is_instance_valid(card_flight_ghost) and drop_from.x >= 0.0:
			card_flight_ghost.global_position = drop_from
	_game.energy -= cost
	cast_cue(info,selected_target_index,false)
	# Кооп: напарник видит, какую карту я разыграл и по кому
	if NetSession.coop_active():
		var peek_node: Node = NetSession.peek()
		if peek_node != null:
			var target_title := ""
			if card_needs_single_target and selected_target_index >= 0 and selected_target_index < _game.enemies.size():
				target_title = str(_game.enemies[selected_target_index].get("name", "враг"))
			elif bool(info.get("multi", false)):
				target_title = "все враги"
			peek_node.announce_card(card, target_title, selected_target_index)
	if _game.next_card_free: _game.next_card_free = false
	if _game.player_crown_first_card_free and not _game.race_crown_card_used: _game.race_crown_card_used = true
	_game.hand.remove_at(i)
	_game._architecture_modules["heritage"].stat("cards", 1)
	var burn_now: bool = bool(info.get("exhaust", false))
	if burn_now:
		_game.exhaust_pile.append(card)
		var bfx0: Variant = _game._architecture_modules.get("card_burn_fx")
		if bfx0 != null: bfx0.mark_shown()  # звук сыграет сам эффект сгорания этой карты
		if synergy_mod != null: synergy_mod.on_card_burned(card)
	else: _game.discard.append(card)
	# Класс определяется не только по нескольким старым иконкам: для новых и гибридных
	# карт есть безопасная классификация по эффектам.
	var cls = _game._card_synergy_class(info)
	info = _game._apply_card_synergy(info, cls)
	_game.last_card_class = cls
	_game.busy = true
	_game.play_sfx(_game.sfx_card)
	_game.update_ui()
	var hall_card_mod: Variant = _game._architecture_modules.get("hall")
	if hall_card_mod != null and (info.has("roll") or str(info.get("arch", "")) == "gold"):
		info = await hall_card_mod.resolve_card(info)
	# V91: сжигаемая карта сгорает на месте (пламя, угольки, пепел, звук) вместо полёта к цели.
	var burn_fx: Variant = _game._architecture_modules.get("card_burn_fx")
	if burn_now and burn_fx != null and card_flight_ghost != null and is_instance_valid(card_flight_ghost):
		burn_fx.burn(card_flight_ghost, info.get("color", Color("ff8a2a")))
	else:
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
	# V80: «сбрось, затем ударь» — для карт, чей урон растёт от сброса в этот ход.
	if synergy_mod != null and int(info.get("dmg_per_discard", 0)) > 0 and int(info.get("discard_random", 0)) > 0:
		var pre_drop := mini(int(info["discard_random"]), _game.hand.size())
		for _pd in pre_drop:
			var pdi: int = randi() % int(_game.hand.size())
			var pre_card := str(_game.hand[pdi])
			_game.hand.remove_at(pdi)
			_game.discard.append(pre_card)
			synergy_mod.on_card_discarded(pre_card)
		info.erase("discard_random")
		info["dmg"] = int(info.get("dmg", 0)) + int(info["dmg_per_discard"]) * pre_drop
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
					var relic_hit_fx = _game._architecture_modules.get("relic_fx")
					if relic_hit_fx != null: relic_hit_fx.on_attack_hit(idx)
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
				if int(info.get("dmg_vs_frozen", 0)) > 0 and (int(tgt.get("frozen", 0)) > 0 or int(tgt.get("chill", 0)) > 0): dmg += int(info["dmg_vs_frozen"])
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
				var relic_hit_fx2 = _game._architecture_modules.get("relic_fx")
				if relic_hit_fx2 != null: relic_hit_fx2.on_attack_hit(idx_target)
				var freeze_chance_single = clampf(_game.player_freeze_chance + _game._equipment_bonus("freeze"), 0.0, 1.0)
				if freeze_chance_single > 0.0 and randf() < freeze_chance_single:
					_game._apply_freeze_to_enemy(idx_target)
				_game.hit_stop(0.05)
				await _game.get_tree().create_timer(0.2).timeout
	# Дополнительные эффекты привязаны к тем же целям, что и урон.
	# Массовая карта получает все живые цели; одиночная — только выбранную.
	var has_targeted_non_damage_effect = not info.has("dmg") and affects_enemy(info)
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
		# V85: «Хрупкость» — если цель УЖЕ была в Инее/заморозке (до этой карты), доп. поджог/яд.
		var was_chilled: bool = int(e.get("chill", 0)) > 0 or int(e.get("frozen", 0)) > 0
		if int(info.get("chill_burn", 0)) > 0 and was_chilled: e["burn"] = int(e.get("burn", 0)) + int(info["chill_burn"])
		if int(info.get("chill_poison", 0)) > 0 and was_chilled: e["poison"] = int(e.get("poison", 0)) + int(info["chill_poison"])
		# V85: «Иней» — гарантированный эффект ледяных карт: +25% любого урона по цели.
		if int(info.get("chill", 0)) > 0: e["chill"] = maxi(int(e.get("chill", 0)), int(info["chill"]))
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
		if synergy_mod != null: synergy_mod.on_self_damage(int(info["self_damage"]))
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
	if info.has("blood_pact"): _game.player_flat_dmg += int(info["blood_pact"]); _game.player_hp = maxi(1, _game.player_hp - 1); _blood_pain(1) # КАРТЫ: «Кровавый пакт»
	if bool(info.get("double_dmg", false)): _game.player_double_dmg = true
	if info.has("energy_per_turn"): _game.player_energy_per_turn += int(info["energy_per_turn"])
	if synergy_mod != null:
		synergy_mod.apply_power(info)
		synergy_mod.apply_card_extras(info, card_effect_targets, card)
	if info.has("draw"):
		_game.draw_cards(int(info["draw"]))
		if _game._resolve_battle_player_death(): return
	if info.has("discard"):
		await _game._choose_discard_cards(int(info["discard"]))
	if synergy_mod != null and int(info.get("after_discard_draw", 0)) > 0:
		_game.draw_cards(int(info["after_discard_draw"]))
	if bool(info.get("free_next", false)): _game.next_card_free = true
	if bool(info.get("free_hand", false)): _game.all_cards_free = true
	
	if info.has("hp_drain"):
		_game.player_hp_drain_per_turn += int(info["hp_drain"])
		_game.float_text(_game.player_visual.position + Vector2(-50, -175), "Истощение: -%d HP/ход" % _game.player_hp_drain_per_turn, Color(0.85, 0.45, 0.55))
	if info.has("draw_per_turn"): _game.player_draw_per_turn += int(info["draw_per_turn"])
	if info.has("max_energy"): _game.max_energy += int(info["max_energy"])
	var coop_extra_card: Node = NetSession.extras()
	if coop_extra_card != null: coop_extra_card.on_card_played(info, card)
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

const V80_UPGRADE_TITLES := {
	"retain": "Удержание", "exhaust": "Сжигается", "oil": "Масло", "chill": "Иней", "chill_burn": "Поджог по Инею", "chill_poison": "Яд по Инею", "ignite_burst": "Сила подрыва", "oil_aura": "Урон тика поджога",
	"poison_mult": "Множитель яда", "poison_tick": "Внеочередные тики яда", "venom_aura": "Урон тика яда", "poison_on_attack_bonus": "Яд на атаках",
	"dmg_from_block": "Урон от блока", "guard_echo": "Блок за защиту", "dmg_per_curse": "Урон за проклятие", "block_per_curse": "Блок за проклятие",
	"strength_per_curse": "Сила за проклятие", "heal_per_eaten": "Лечение за проклятие", "dmg_per_burned": "Урон за сожжённую", "block_per_burned": "Блок за сожжённую",
	"return_burned": "Возврат из пепла", "on_burn_dmg": "Урон при сгорании", "ash_block": "Блок за сожжение", "ash_dmg": "Урон за сожжение",
	"dmg_per_discard": "Урон за сброс", "on_discard_dmg": "Отголосок: урон", "on_discard_draw": "Отголосок: добор", "draw_from_discard": "Карты из сброса",
	"discard_block": "Блок за сброс", "discard_dmg": "Урон за сброс", "weaken_dmg": "Ослабление врага", "block_next": "Блок на след. ход",
	"hp_drain": "Потеря HP/ход", "self_damage": "Плата здоровьем", "scaling": "Бонус по раненым", "execute": "Порог добивания", "stun": "Шанс оглушить",
	"blood_pact": "Урон атак", "hits": "Удары",
	"pain_strength": "Сила за свою кровь", "pain_block": "Блок за свою кровь", "pain_dmg": "Урон за свою кровь",
	"block_per_self_dmg": "Блок за потерянное HP", "curse_draw_block": "Блок за проклятие в руке", "curse_draw_dmg": "Урон за проклятие в руке",
	"ash_strength": "Сила за сожжение",
	"strength_per_eaten": "Сила за проклятие", "block_per_frozen": "Блок за замороженного", "dmg_vs_frozen": "Урон по замороженному",
	"burn_mult": "Множитель поджога", "on_discard_energy": "Отголосок: энергия", "shatter": "Урон раскола",
}

## Служебный ключ без русской подписи никогда не показываем игроку как есть (strength_per_eaten и т.п.).
func _upgrade_key_fallback(key: Variant) -> String:
	var k := str(key)
	var has_latin := false
	for i in k.length():
		var ch := k.unicode_at(i)
		if (ch >= 65 and ch <= 90) or (ch >= 97 and ch <= 122):
			has_latin = true
			break
	return "Особый эффект" if has_latin else k

func _generated_card_upgrade_values(info: Dictionary) -> Dictionary:
	# V80: улучшение усиливает то, ради чего карту берут, а не добавляет случайные «+5 урона».
	# 1) Числовые эффекты растут примерно в 1.35–1.5 раза (как «+» в Slay the Spire).
	# 2) Служебные карты без чисел (сила боя, бесплатная рука, полное лечение…) становятся
	#    дешевле на 1, теряют «Сжигается» или получают «Удержание» — то есть играются чаще.
	var up: Dictionary = {}
	if info.has("dmg") and int(info["dmg"]) > 0: up["dmg"] = maxi(int(info["dmg"]) + 3, int(round(float(info["dmg"]) * 1.4)))
	if info.has("hits") and int(info["hits"]) >= 3: up["hits"] = int(info["hits"]) + 1
	if info.has("block") and int(info["block"]) > 0: up["block"] = maxi(int(info["block"]) + 3, int(round(float(info["block"]) * 1.4)))
	if info.has("heal"): up["heal"] = maxi(int(info["heal"]) + 3, int(round(float(info["heal"]) * 1.4)))
	if info.has("strength"): up["strength"] = int(info["strength"]) + maxi(1, int(int(info["strength"]) / 2))
	if info.has("draw"): up["draw"] = int(info["draw"]) + 1
	if info.has("energy_gain"): up["energy_gain"] = int(info["energy_gain"]) + 1
	if info.has("poison"): up["poison"] = int(info["poison"]) + maxi(2, int(int(info["poison"]) / 2))
	if info.has("burn"): up["burn"] = int(info["burn"]) + maxi(2, int(int(info["burn"]) / 2))
	if info.has("bleed"): up["bleed"] = int(info["bleed"]) + maxi(1, int(int(info["bleed"]) / 2))
	if info.has("vuln"): up["vuln"] = int(info["vuln"]) + 1
	if info.has("weaken_dmg"): up["weaken_dmg"] = int(info["weaken_dmg"]) + 2
	if info.has("stone"): up["stone"] = int(info["stone"]) + maxi(2, int(int(info["stone"]) / 2))
	if info.has("regen"): up["regen"] = int(info["regen"]) + 1
	if info.has("lifesteal"): up["lifesteal"] = int(info["lifesteal"]) + 1
	if info.has("thorns"): up["thorns"] = int(info["thorns"]) + 2
	if info.has("block_next"): up["block_next"] = int(info["block_next"]) + 5
	if info.has("battle_max_hp"): up["battle_max_hp"] = int(info["battle_max_hp"]) + 4
	if info.has("dodge"): up["dodge"] = minf(0.8, float(info["dodge"]) + 0.05)
	if info.has("crit") and float(info["crit"]) < 1.0: up["crit"] = minf(1.0, float(info["crit"]) + 0.15)
	if info.has("stun"): up["stun"] = minf(1.0, float(info["stun"]) + 0.15)
	if info.has("freeze_chance"): up["freeze_chance"] = minf(0.6, float(info["freeze_chance"]) + 0.1)
	if info.has("execute"): up["execute"] = minf(0.5, float(info["execute"]) + 0.08)
	if info.has("scaling"): up["scaling"] = int(info["scaling"]) + 5
	if info.has("max_hp"): up["max_hp"] = int(info["max_hp"]) + 3
	if info.has("attack_poison"): up["attack_poison"] = int(info["attack_poison"]) + 1
	if info.has("attack_burn"): up["attack_burn"] = int(info["attack_burn"]) + 1
	if info.has("flat_dmg"): up["flat_dmg"] = int(info["flat_dmg"]) + 1
	if info.has("blood_pact"): up["blood_pact"] = int(info["blood_pact"]) + 2
	if info.has("energy_per_turn") and int(info.get("cost", 1)) > 1: up["cost"] = int(info["cost"]) - 1
	if info.has("hp_drain"): up["hp_drain"] = maxi(0, int(info["hp_drain"]) - 1)
	if info.has("self_damage"): up["self_damage"] = maxi(0, int(info["self_damage"]) - 1)
	# --- Архетипы V80: усиливаем именно механику.
	if info.has("oil"): up["oil"] = int(info["oil"]) + 2
	if info.has("chill"): up["chill"] = int(info["chill"]) + 1
	if info.has("ignite_burst"): up["ignite_burst"] = float(info["ignite_burst"]) + 1.0
	if info.has("burn_mult"): up["keep_cost_zero"] = true
	if info.has("oil_aura"): up["oil_aura"] = int(info["oil_aura"]) + 2
	if info.has("poison_mult"): up["poison_mult"] = int(info["poison_mult"]) + 1
	if info.has("poison_tick"): up["poison_tick"] = int(info["poison_tick"]) + 1
	if info.has("venom_aura"): up["venom_aura"] = int(info["venom_aura"]) + 1
	if info.has("poison_on_attack_bonus"): up["poison_on_attack_bonus"] = int(info["poison_on_attack_bonus"]) + 1
	if info.has("dmg_from_block"): up["dmg_from_block"] = float(info["dmg_from_block"]) + 0.5
	if info.has("guard_echo"): up["guard_echo"] = int(info["guard_echo"]) + 2
	if info.has("dmg_per_curse"): up["dmg_per_curse"] = int(info["dmg_per_curse"]) + 2
	if info.has("block_per_curse"): up["block_per_curse"] = int(info["block_per_curse"]) + 1
	if info.has("strength_per_curse"): up["strength_per_curse"] = int(info["strength_per_curse"]) + 1
	if info.has("heal_per_eaten"): up["heal_per_eaten"] = int(info["heal_per_eaten"]) + 3
	if info.has("dmg_per_burned"): up["dmg_per_burned"] = int(info["dmg_per_burned"]) + 2
	if info.has("block_per_burned"): up["block_per_burned"] = int(info["block_per_burned"]) + 2
	if info.has("burn_from_hand"): up["draw"] = int(info.get("draw", 0)) + 1
	if info.has("return_burned"): up["return_burned"] = int(info["return_burned"]) + 1
	if info.has("on_burn_dmg"): up["on_burn_dmg"] = int(info["on_burn_dmg"]) + 3
	if info.has("ash_block"): up["ash_block"] = int(info["ash_block"]) + 2
	if info.has("ash_dmg"): up["ash_dmg"] = int(info["ash_dmg"]) + 2
	if info.has("dmg_per_discard"): up["dmg_per_discard"] = int(info["dmg_per_discard"]) + 2
	if info.has("on_discard_dmg"): up["on_discard_dmg"] = int(info["on_discard_dmg"]) + 4
	if info.has("on_discard_energy"): up["on_discard_draw"] = int(info.get("on_discard_draw", 0)) + 1
	if info.has("draw_from_discard"): up["draw_from_discard"] = int(info["draw_from_discard"]) + 1
	if info.has("discard_block"): up["discard_block"] = int(info["discard_block"]) + 2
	if info.has("discard_dmg"): up["discard_dmg"] = int(info["discard_dmg"]) + 2
	# V82: новые силы Крови, Скверны и Пепла.
	if info.has("pain_strength"): up["cost"] = maxi(0, int(info.get("cost", 1)) - 1)
	if info.has("pain_block"): up["pain_block"] = int(info["pain_block"]) + 2
	if info.has("pain_dmg"): up["pain_dmg"] = int(info["pain_dmg"]) + 1
	if info.has("block_per_self_dmg"): up["block"] = int(info.get("block", 0)) + 3
	if info.has("curse_draw_block"): up["curse_draw_block"] = int(info["curse_draw_block"]) + 2
	if info.has("curse_draw_dmg"): up["curse_draw_dmg"] = int(info["curse_draw_dmg"]) + 2
	if info.has("ash_strength"): up["cost"] = maxi(0, int(info.get("cost", 1)) - 1)
	up.erase("keep_cost_zero")
	# --- Карты без чисел: делаем их удобнее.
	var numeric_changed := not up.is_empty()
	if bool(info.get("free_hand", false)) or bool(info.get("heal_full", false)) or bool(info.get("double_dmg", false)) or bool(info.get("free_next", false)) or bool(info.get("retain_block", false)) or bool(info.get("block_mult", false)) or info.has("burn_mult") or info.has("poison_spread") or bool(info.get("shuffle_discard_now", false)) or bool(info.get("consume_curses", false)):
		if int(info.get("cost", 1)) > 0:
			up["cost"] = int(info["cost"]) - 1
		elif not bool(info.get("retain", false)):
			up["retain"] = true
		numeric_changed = true
	if bool(info.get("exhaust", false)) and not bool(info.get("no_return", false)) and (info.has("energy_gain") or info.has("draw")) and int(info.get("energy_gain", 0)) <= 1:
		# «Сжигается» снимается только у слабых карт темпа: сильная бесплатная энергия навсегда сломала бы баланс.
		up["exhaust"] = false
	if not numeric_changed:
		if int(info.get("cost", 1)) > 0:
			up["cost"] = int(info.get("cost", 1)) - 1
		else:
			up["retain"] = true
	return up

func _forge_preview_changes(card_name: String, current: Dictionary) -> Dictionary:
	var chosen: int = _temper_mode(card_name)
	if chosen >= 1 and chosen <= 3:
		var prop: String = str(["", "block", "draw", "cost"][chosen])
		var result: Dictionary = _tempered(card_name, chosen)
		var delta: Dictionary = {}
		delta[prop] = result.get(prop, 0)
		return delta
	if _game.CARD_UPGRADES.has(card_name):
		return _game.CARD_UPGRADES[card_name].duplicate(true)
	return _game._generated_card_upgrade_values(current)

func _card_upgrade_preview_text(card_name: String) -> String:
	if card_name.ends_with("+"):
		return "Карта уже улучшена."
	var current = _game.card_info(card_name)
	var changes: Dictionary = _forge_preview_changes(card_name, current)
	var field_titles = {"ally_draw":"Добор союзника", "ally_block":"Блок союзника", "ally_strength":"Сила союзника", "ally_heal":"Лечение союзника", "ally_energy":"Энергия союзника", "ally_thorns":"Шипы союзника", "dmg":"Урон", "block":"Блок", "heal":"Лечение", "strength":"Сила атаки", "stone":"Блок/ход", "draw":"Добор", "energy_gain":"Энергия", "energy_per_turn":"Энергия/ход", "poison":"Яд", "burn":"Поджог", "bleed":"Кровотечение", "vuln":"Уязвимость", "regen":"Лечение/ход", "lifesteal":"Вампиризм", "thorns":"Шипы", "crit":"Крит", "dodge":"Уклонение", "max_hp":"Макс. HP", "attack_poison":"Яд на атаках", "attack_burn":"Поджог на атаках", "flat_dmg":"Урон атак", "battle_max_hp":"Макс. HP в бою", "max_energy":"Макс. энергия", "freeze_chance":"Шанс заморозки", "retain":"Сохраняется в руке", "exhaust":"Сжигается", "chill":"Иней", "ignite_burst":"Сила подрыва"}
	var preview_parts: Array[String] = []
	# V85: цену показываем явно — раньше улучшение «только цена» выглядело пустым.
	if changes.has("cost") and int(changes["cost"]) != int(current.get("cost", 0)):
		preview_parts.append("Стоимость: %d → %d" % [int(current.get("cost", 0)), int(changes["cost"])])
	for key in changes.keys():
		if key == "cost" or key == "v80" or key == "up_desc":
			continue
		var before = current.get(key, false if changes[key] is bool else 0)
		var after = changes[key]
		if before == after:
			continue
		var title_text = str(field_titles.get(key, V80_UPGRADE_TITLES.get(key, _upgrade_key_fallback(key))))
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

## V79: «Кузня памяти» — экран улучшения карт в духе роглайков.
## Слева — колода сеткой с фильтром, справа — сравнение «было → станет» и кнопка «Выковать».
## За один привал куётся ОДНА карта; после ковки — вспышка, звук и возврат на карту.
## Имена узлов UpgradeActionButton / RemoveCardIcon / RemoveConfirmation / CardForgeOverlay сохранены для тестов.
const FORGE_GOLD := Color("e0b25a")
const FORGE_VELLUM := Color("ffe5ab")
const FORGE_INK := Color("090713")
const FORGE_FONT_PATH := "res://assets/fonts/CormorantSC-Bold.ttf"
const FORGE_DECOR := "res://assets/ui/v60/decor_v60/"

func _forge_font() -> Font:
	if ResourceLoader.exists(FORGE_FONT_PATH):
		return load(FORGE_FONT_PATH) as Font
	return null

func _forge_tex(file_name: String) -> Texture2D:
	var path := FORGE_DECOR + file_name
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load(path) == OK:
			return ImageTexture.create_from_image(img)
	return null

func _forge_label(text_value: String, font_size: int, colour: Color, rect: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER, title_font := false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if title_font:
		var f := _forge_font()
		if f != null:
			label.add_theme_font_override("font", f)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", FORGE_INK)
	label.add_theme_constant_override("outline_size", 4 if title_font else 3)
	return label

func _forge_panel_box(fill: Color, edge: Color, radius := 10, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0, 0, 0, 0.55)
	box.shadow_size = 10
	return box

## Золотые уголки на рамке панели — те же, что в окнах инвентаря.
func _forge_corners(host: Control) -> void:
	var tl := _forge_tex("corner_gold_tl.png")
	var tr := _forge_tex("corner_gold_tr.png")
	if tl == null or tr == null:
		return
	var corner_size := Vector2(46, 46)
	var places := [
		[tl, Vector2(-6, -6), false],
		[tr, Vector2(host.size.x - corner_size.x + 6, -6), false],
		[tr, Vector2(-6, host.size.y - corner_size.y + 6), true],
		[tl, Vector2(host.size.x - corner_size.x + 6, host.size.y - corner_size.y + 6), true],
	]
	for p in places:
		var c := TextureRect.new()
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.stretch_mode = TextureRect.STRETCH_SCALE
		c.texture = p[0]
		c.position = p[1]
		c.size = corner_size
		c.flip_v = bool(p[2])
		c.flip_h = bool(p[2])
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(c)

func _forge_divider(host: Control, center: Vector2, width: float) -> void:
	var tex := _forge_tex("divider_gold_short.png")
	if tex == null:
		return
	var d := TextureRect.new()
	d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d.stretch_mode = TextureRect.STRETCH_SCALE
	d.texture = tex
	d.size = Vector2(width, width * 45.0 / 377.0)
	d.position = center - d.size * 0.5
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(d)

## Кнопка в общем стиле игры: тёмная плашка, тонкая латунная рамка, титульный шрифт.
func _forge_button(text_value: String, rect: Rect2, accent: Color, font_size := 18) -> Button:
	var b := Button.new()
	b.text = text_value
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta("runi_keep_legacy_skin", true)
	var normal := _forge_panel_box(Color("150f1f", 0.96), Color(accent, 0.85), 6, 1)
	normal.shadow_size = 4
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("261a33", 0.99)
	hover.border_color = accent.lightened(0.25)
	hover.set_border_width_all(2)
	hover.shadow_color = Color(accent, 0.35)
	hover.shadow_size = 10
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.70)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("110d18", 0.85)
	disabled.border_color = Color("4d4558", 0.8)
	disabled.shadow_size = 0
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	var f := _forge_font()
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", FORGE_VELLUM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", FORGE_VELLUM)
	b.add_theme_color_override("font_disabled_color", Color("7d7489"))
	b.add_theme_color_override("font_outline_color", FORGE_INK)
	b.add_theme_constant_override("outline_size", 3)
	return b

## Строки сравнения «поле: было → станет» для правой панели.
func _card_upgrade_rows(card_name: String) -> Array:
	var rows: Array = []
	if card_name.ends_with("+"):
		return rows
	var current: Dictionary = _game.card_info(card_name)
	var changes: Dictionary = _forge_preview_changes(card_name, current)
	var titles = {"ally_draw":"Добор союзника", "ally_block":"Блок союзника", "ally_strength":"Сила союзника", "ally_heal":"Лечение союзника", "ally_energy":"Энергия союзника", "ally_thorns":"Шипы союзника", "dmg":"Урон", "hits":"Удары", "block":"Блок", "heal":"Лечение", "strength":"Сила", "stone":"Блок/ход", "draw":"Добор", "energy_gain":"Энергия", "energy_per_turn":"Энергия/ход", "poison":"Яд", "burn":"Поджог", "bleed":"Кровотечение", "vuln":"Уязвимость", "regen":"Лечение/ход", "lifesteal":"Вампиризм", "thorns":"Шипы", "crit":"Крит", "dodge":"Уклонение", "max_hp":"Макс. HP", "attack_poison":"Яд на атаках", "attack_burn":"Поджог на атаках", "flat_dmg":"Урон атак", "battle_max_hp":"Макс. HP в бою", "max_energy":"Макс. энергия", "freeze_chance":"Шанс заморозки", "cost":"Стоимость"}
	for key in changes.keys():
		if key == "v80" or key == "up_desc": continue
		var before = current.get(key, false if changes[key] is bool else 0)
		var after = changes[key]
		if before == after:
			continue
		var title_text = str(titles.get(key, V80_UPGRADE_TITLES.get(key, _upgrade_key_fallback(key))))
		if after is bool:
			rows.append([title_text, "нет" if bool(after) else "есть", "есть" if bool(after) else "нет"])
			continue
		var as_pct := (before is float or after is float) and float(after) <= 1.0
		var bt = "%d%%" % int(round(float(before) * 100.0)) if as_pct else str(before)
		var at = "%d%%" % int(round(float(after) * 100.0)) if as_pct else str(after)
		rows.append([title_text, bt, at])
	return rows

## Карта «как станет» — та же функция, что у игры, но без записи в auto_upgrades.
func _upgraded_preview_info(card_name: String) -> Dictionary:
	var target := card_name + "+"
	var had_auto: bool = _game.auto_upgrades.has(target)
	var saved = _game.auto_upgrades.get(target, null)
	var preview := {}
	if not _game.CARD_UPGRADES.has(card_name):
		var info: Dictionary = _game.card_info(card_name)
		var up: Dictionary = _game._generated_card_upgrade_values(info)
		up["cost"] = int(info.get("cost", 1))
		_game.auto_upgrades[target] = up
	preview = _game.card_info(target)
	if had_auto:
		_game.auto_upgrades[target] = saved
	else:
		_game.auto_upgrades.erase(target)
	return preview

func _forge_card_kind(info: Dictionary) -> String:
	for key in ["dmg", "hits", "execute"]:
		if info.has(key): return "attack"
	for key in ["block", "stone", "thorns", "block_next"]:
		if info.has(key): return "skill"
	return "power"

## Одна карта во всех стопках забега: колода, рука, сброс, изгнанные.
func _forge_replace_everywhere(old_name: String, new_name: String) -> void:
	for pile in [_game.deck, _game.hand, _game.discard, _game.exhaust_pile]:
		for i in pile.size():
			if str(pile[i]) == old_name:
				pile[i] = new_name
				return

func _forge_remove_everywhere(card_name: String) -> void:
	for pile in [_game.deck, _game.hand, _game.discard, _game.exhaust_pile]:
		for i in pile.size():
			if str(pile[i]) == card_name:
				pile.remove_at(i)
				return

func show_upgrade_chooser() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel): return
	var VW: float = _game.VW
	var VH: float = _game.VH
	var dim = ColorRect.new()
	dim.name = "CardForgeOverlay"
	dim.size = Vector2(VW, VH)
	dim.color = Color(0.012, 0.008, 0.025, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_action", Callable(_game, "_finish_encounter_to_map").bind(dim))
	dim.tree_exiting.connect(func() -> void:
		if _game.settings_panel == dim: _game.settings_panel = null)
	_game._add_scene_backdrop(dim, _game.CAMPFIRE_REFUGE_ART, 0.72)
	# Тёплый отсвет горна снизу.
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.0))
	grad.set_color(1, Color(0.55, 0.25, 0.08, 0.22))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.35)
	gtex.fill_to = Vector2(0.5, 1.0)
	var glow_rect := TextureRect.new()
	glow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow_rect.stretch_mode = TextureRect.STRETCH_SCALE
	glow_rect.texture = gtex
	glow_rect.size = Vector2(VW, VH)
	glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(glow_rect)

	# ---------- заголовок
	var margin := 48.0
	dim.add_child(_forge_label("КУЗНЯ ПАМЯТИ", 40, FORGE_VELLUM, Rect2(0, 22, VW, 50), HORIZONTAL_ALIGNMENT_CENTER, true))
	_forge_divider(dim, Vector2(VW * 0.5, 80), 360.0)
	dim.add_child(_forge_label("Выбери одну карту и перекуй её в усиленную форму. Огонь горна разгорается лишь раз за привал.", 14, Color("cdbfe0"), Rect2(0, 90, VW, 24)))

	var all_cards: Array = _game.deck + _game.hand + _game.discard + _game.exhaust_pile
	var seen = {}
	var cards_to_show: Array[String] = []
	for card_variant in all_cards:
		var card_name = str(card_variant)
		if seen.has(card_name): continue
		seen[card_name] = true
		if bool(_game.card_info(card_name).get("curse", false)): continue
		cards_to_show.append(card_name)
	# Сначала те, что можно улучшить; внутри — по стоимости и имени.
	cards_to_show.sort_custom(func(x: String, y: String) -> bool:
		var xu := x.ends_with("+")
		var yu := y.ends_with("+")
		if xu != yu: return not xu
		var xc := int(_game.card_info(x).get("cost", 0))
		var yc := int(_game.card_info(y).get("cost", 0))
		if xc != yc: return xc < yc
		return x < y)

	# ---------- правая панель «Наковальня»
	var side_w := clampf(VW * 0.27, 380.0, 500.0)
	var top := 130.0
	var bottom := VH - 92.0
	var side := Panel.new()
	side.name = "ForgeAnvilPanel"
	side.position = Vector2(VW - margin - side_w, top)
	side.size = Vector2(side_w, bottom - top)
	side.add_theme_stylebox_override("panel", _forge_panel_box(Color("0e0a16", 0.93), Color(FORGE_GOLD, 0.55), 10, 1))
	dim.add_child(side)
	_forge_corners(side)

	# ---------- левая панель «Колода»
	var list_w := VW - margin * 2.0 - side_w - 24.0
	var list := Panel.new()
	list.name = "ForgeDeckPanel"
	list.position = Vector2(margin, top)
	list.size = Vector2(list_w, bottom - top)
	list.add_theme_stylebox_override("panel", _forge_panel_box(Color("0e0a16", 0.86), Color("6f5890", 0.55), 10, 1))
	dim.add_child(list)

	var upgradable := 0
	for c in cards_to_show:
		if not c.ends_with("+"): upgradable += 1
	list.add_child(_forge_label("КОЛОДА  ·  можно улучшить: %d" % upgradable, 18, FORGE_VELLUM, Rect2(20, 10, 420, 30), HORIZONTAL_ALIGNMENT_LEFT, true))

	# Фильтры: Все / Атаки / Навыки / Особые.
	var filter_state := {"kind": "all"}
	var filter_buttons: Array = []
	var filters := [["all", "Все"], ["attack", "Атаки"], ["skill", "Защита"], ["power", "Особые"]]
	var fx := list_w - 20.0
	for k in range(filters.size() - 1, -1, -1):
		var fb := _forge_button(str(filters[k][1]), Rect2(fx - 92.0, 10, 92, 30), Color("8f74b8"), 15)
		fb.name = "ForgeFilter_" + str(filters[k][0])
		fb.toggle_mode = true
		fb.button_pressed = filters[k][0] == "all"
		fb.set_meta("kind", filters[k][0])
		list.add_child(fb)
		filter_buttons.append(fb)
		fx -= 100.0

	var scroll := ScrollContainer.new()
	scroll.name = "UpgradeCardsScroll"
	scroll.position = Vector2(12, 50)
	scroll.size = Vector2(list_w - 24.0, list.size.y - 62.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	list.add_child(scroll)
	var bar := scroll.get_v_scroll_bar()
	if bar != null:
		var track := _forge_panel_box(Color("100b1b", 0.8), Color("4f3f66", 0.6), 4, 1)
		track.shadow_size = 0
		var grab := _forge_panel_box(Color("8c70b7", 0.9), Color("d0b1ed", 0.8), 4, 1)
		grab.shadow_size = 0
		bar.add_theme_stylebox_override("scroll", track)
		bar.add_theme_stylebox_override("grabber", grab)
		bar.add_theme_stylebox_override("grabber_highlight", grab)
		bar.add_theme_stylebox_override("grabber_pressed", grab)
		bar.custom_minimum_size.x = 10.0

	var gap := 14.0
	var usable_w := scroll.size.x - 16.0
	var cols := clampi(int((usable_w + gap) / (182.0 + gap)), 3, 6)
	var cell_w := floorf((usable_w - gap * float(cols - 1)) / float(cols))
	var card_w := minf(180.0, cell_w - 12.0)
	var card_h := card_w * 260.0 / 186.0
	var cell_h := card_h + 52.0
	var grid := GridContainer.new()
	grid.name = "UpgradeCardActionGrid"
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", int(gap))
	grid.add_theme_constant_override("v_separation", int(gap))
	scroll.add_child(grid)

	var state := {"selected": "", "done": false}
	var cells := {}

	# ---------- содержимое правой панели (перестраивается при выборе)
	var side_body := Control.new()
	side_body.name = "ForgeAnvilBody"
	side_body.size = side.size
	side_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(side_body)

	var forge_btn := _forge_button("ВЫКОВАТЬ", Rect2(28, side.size.y - 74, side_w - 56, 50), FORGE_GOLD, 22)
	forge_btn.name = "ForgeConfirmButton"
	forge_btn.disabled = true
	side.add_child(forge_btn)

	var render_side := func() -> void:
		for ch in side_body.get_children():
			side_body.remove_child(ch)
			ch.queue_free()
		var cname: String = str(state["selected"])
		side_body.add_child(_forge_label("НАКОВАЛЬНЯ", 22, FORGE_VELLUM, Rect2(0, 14, side_w, 30), HORIZONTAL_ALIGNMENT_CENTER, true))
		_forge_divider(side_body, Vector2(side_w * 0.5, 50), 220.0)
		if cname == "":
			var anvil := TextureRect.new()
			anvil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			anvil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			anvil.texture = _game.CAMP_ACTION_ICONS.get("forge", null)
			anvil.size = Vector2(150, 150)
			anvil.position = Vector2((side_w - 150.0) * 0.5, side.size.y * 0.30)
			anvil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			anvil.modulate = Color(1, 1, 1, 0.85)
			anvil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			side_body.add_child(anvil)
			var pulse := anvil.create_tween().set_loops()
			pulse.tween_property(anvil, "modulate:a", 0.55, 1.1)
			pulse.tween_property(anvil, "modulate:a", 0.9, 1.1)
			side_body.add_child(_forge_label("Выбери карту слева —\nздесь появится её усиленная форма.", 16, Color("cdbfe0"), Rect2(30, side.size.y * 0.30 + 170.0, side_w - 60, 60)))
			forge_btn.disabled = true
			forge_btn.text = "ВЫКОВАТЬ"
			return
		var before_info: Dictionary = _game.card_info(cname)
		var after_info: Dictionary = _upgraded_preview_info(cname)
		var pw := minf(190.0, (side_w - 80.0) * 0.5)
		var ph := pw * 260.0 / 186.0
		var py := 66.0
		var left_x := (side_w * 0.5 - pw) * 0.5 + 6.0
		var right_x := side_w * 0.5 + (side_w * 0.5 - pw) * 0.5 - 6.0
		var before := _game.make_card_frame(before_info, cname, false, Vector2(pw, ph)) as Button
		before.name = "ForgeBeforeCard"
		before.position = Vector2(left_x, py)
		before.disabled = true
		before.mouse_filter = Control.MOUSE_FILTER_IGNORE
		before.modulate = Color(0.78, 0.76, 0.84, 1.0)
		side_body.add_child(before)
		var after := _game.make_card_frame(after_info, cname + "+", false, Vector2(pw, ph)) as Button
		after.name = "ForgeAfterCard"
		after.position = Vector2(right_x, py)
		after.disabled = true
		after.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side_body.add_child(after)
		# Золотое сияние вокруг усиленной карты.
		var halo := Panel.new()
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.position = after.position - Vector2(5, 5)
		halo.size = Vector2(pw + 10, ph + 10)
		var hb := StyleBoxFlat.new()
		hb.bg_color = Color(0, 0, 0, 0)
		hb.border_color = Color(FORGE_GOLD, 0.9)
		hb.set_border_width_all(2)
		hb.set_corner_radius_all(10)
		hb.shadow_color = Color(1.0, 0.72, 0.3, 0.45)
		hb.shadow_size = 16
		halo.add_theme_stylebox_override("panel", hb)
		side_body.add_child(halo)
		side_body.move_child(halo, side_body.get_child_count() - 2)
		var hp := halo.create_tween().set_loops()
		hp.tween_property(halo, "modulate:a", 0.45, 0.9)
		hp.tween_property(halo, "modulate:a", 1.0, 0.9)
		var arrow := _forge_label("➜", 30, FORGE_GOLD, Rect2(side_w * 0.5 - 20, py + ph * 0.5 - 20, 40, 40), HORIZONTAL_ALIGNMENT_CENTER)
		side_body.add_child(arrow)
		side_body.add_child(_forge_label("СЕЙЧАС", 13, Color("a99cc0"), Rect2(left_x, py + ph + 6, pw, 20), HORIZONTAL_ALIGNMENT_CENTER, true))
		side_body.add_child(_forge_label("ПОСЛЕ КОВКИ", 13, FORGE_GOLD, Rect2(right_x, py + ph + 6, pw, 20), HORIZONTAL_ALIGNMENT_CENTER, true))
		# Таблица изменений.
		var rows := _card_upgrade_rows(cname)
		var ty := py + ph + 40.0
		var table := Panel.new()
		table.name = "ForgeDiffTable"
		table.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row_h := 30.0
		var shown := mini(rows.size(), 6)
		table.position = Vector2(24, ty)
		table.size = Vector2(side_w - 48, maxf(1.0, float(shown)) * row_h + 16.0)
		table.add_theme_stylebox_override("panel", _forge_panel_box(Color("160f22", 0.92), Color("5c4a78", 0.6), 6, 1))
		side_body.add_child(table)
		if rows.is_empty():
			table.add_child(_forge_label("Карта станет сильнее.", 15, Color("e6dcf2"), Rect2(0, 8, table.size.x, row_h)))
		for r in range(shown):
			var row: Array = rows[r]
			var ry := 8.0 + float(r) * row_h
			table.add_child(_forge_label(str(row[0]), 15, Color("d9cdea"), Rect2(14, ry, table.size.x * 0.48, row_h), HORIZONTAL_ALIGNMENT_LEFT))
			table.add_child(_forge_label(str(row[1]), 16, Color("9a8fae"), Rect2(table.size.x * 0.50, ry, 56, row_h), HORIZONTAL_ALIGNMENT_RIGHT))
			table.add_child(_forge_label("→", 16, Color("8f74b8"), Rect2(table.size.x * 0.50 + 58, ry, 26, row_h)))
			table.add_child(_forge_label(str(row[2]), 17, Color("8fe0a0"), Rect2(table.size.x * 0.50 + 84, ry, 64, row_h), HORIZONTAL_ALIGNMENT_LEFT))
		var copies_total := all_cards.count(cname)
		var note_y := table.position.y + table.size.y + 18.0
		var note := "Улучшится одна копия из %d." % copies_total if copies_total > 1 else "Карта в колоде одна — она и станет сильнее."
		side_body.add_child(_forge_label(note + "\nПосле ковки привал завершится.", 14, Color("b9acd0"), Rect2(28, note_y, side_w - 56, 44)))
		forge_btn.disabled = bool(state["done"])
		forge_btn.text = "ВЫБРАТЬ ЗАКАЛКУ" if _game._architecture_modules["hall"].owned("forge_1") and _temper_mode(cname)==0 and not all_cards.has(cname+"+") and not _game.CARDS.has(cname+"+") else "ВЫКОВАТЬ"

	var select_card := func(cname: String) -> void:
		if bool(state["done"]) or cname.ends_with("+"):
			return
		state["selected"] = cname
		for key in cells.keys():
			var hl := (cells[key] as Control).get_node_or_null("ForgeSelectFrame") as Panel
			if hl != null:
				hl.visible = key == cname
		_game.play_sfx(_game.sfx_card)
		render_side.call()

	for card_name in cards_to_show:
		var cc: String = card_name
		var info: Dictionary = _game.card_info(cc)
		var copies := all_cards.count(cc)
		var cell := Control.new()
		cell.name = "UpgradePair_%s" % cc.validate_filename()
		cell.custom_minimum_size = Vector2(cell_w, cell_h)
		cell.size = Vector2(cell_w, cell_h)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.set_meta("kind", _forge_card_kind(info))
		var sel := Panel.new()
		sel.name = "ForgeSelectFrame"
		sel.visible = false
		sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel.position = Vector2((cell_w - card_w) * 0.5 - 5, 1)
		sel.size = Vector2(card_w + 10, card_h + 10)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = FORGE_GOLD
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		sb.shadow_color = Color(1.0, 0.72, 0.3, 0.5)
		sb.shadow_size = 14
		sel.add_theme_stylebox_override("panel", sb)
		cell.add_child(sel)
		var prev := _game.make_card_frame(info, cc, false, Vector2(card_w, card_h)) as Button
		prev.name = "UpgradeCardPreview"
		prev.position = Vector2((cell_w - card_w) * 0.5, 6.0)
		prev.tooltip_text = "" # сравнение уже видно справа
		if cc.ends_with("+"):
			prev.modulate = Color(0.62, 0.60, 0.68, 1.0)
			var rune := _forge_label("✦ УЛУЧШЕНА", 12, FORGE_GOLD, Rect2(0, card_h * 0.42, card_w, 24), HORIZONTAL_ALIGNMENT_CENTER, true)
			rune.name = "UpgradedCornerRune"
			var plate := ColorRect.new()
			plate.color = Color(0.03, 0.02, 0.06, 0.78)
			plate.position = Vector2(0, card_h * 0.42)
			plate.size = Vector2(card_w, 24)
			plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			prev.add_child(plate)
			prev.add_child(rune)
		prev.pressed.connect(func() -> void: select_card.call(cc))
		cell.add_child(prev)
		# Нижняя строка: копии слева, «Улучшить» по центру, корзина справа.
		var by := card_h + 16.0
		if copies > 1:
			var badge := _forge_label("×%d" % copies, 14, Color("d8ccec"), Rect2(prev.position.x + card_w - 34, 10, 30, 20), HORIZONTAL_ALIGNMENT_CENTER)
			badge.name = "ForgeCopiesBadge"
			cell.add_child(badge)
		var action := _forge_button("УЛУЧШИТЬ" if not cc.ends_with("+") else "УЛУЧШЕНА", Rect2(4, by, cell_w - 46, 30), FORGE_GOLD, 14)
		action.name = "UpgradeActionButton"
		action.disabled = cc.ends_with("+")
		action.tooltip_text = "Что даёт улучшение:\n" + _game._card_upgrade_preview_text(cc)
		action.pressed.connect(func() -> void: select_card.call(cc))
		cell.add_child(action)
		var remove_btn := _forge_button("", Rect2(cell_w - 36, by, 32, 30), Color("b0596b"), 12)
		remove_btn.name = "RemoveCardIcon"
		var trash_src: Texture2D = _game.make_game_icon_art("trash_can", "achievement", Color("d9a1ae"), "memory_forge_trash_can")
		var trash_img: Image = trash_src.get_image() if trash_src != null else null
		if trash_img != null and not trash_img.is_empty():
			trash_img.resize(20, 20, Image.INTERPOLATE_NEAREST)
			remove_btn.icon = ImageTexture.create_from_image(trash_img)
		else:
			remove_btn.icon = trash_src
		remove_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		remove_btn.tooltip_text = "Убрать карту из колоды"
		cell.add_child(remove_btn)
		var confirm := Panel.new()
		confirm.name = "RemoveConfirmation"
		confirm.position = Vector2(0, card_h * 0.36)
		confirm.size = Vector2(cell_w, 92.0)
		confirm.visible = false
		confirm.z_index = 80
		confirm.z_as_relative = false
		confirm.add_theme_stylebox_override("panel", _forge_panel_box(Color("160d1b", 0.98), Color("b85b6c", 0.9), 8, 1))
		cell.add_child(confirm)
		confirm.add_child(_forge_label("Убрать «%s» навсегда?\nЭто займёт ковку привала." % cc, 12, Color("f3d9df"), Rect2(6, 4, cell_w - 12, 44)))
		var yes := _forge_button("ДА", Rect2(10, 54, (cell_w - 30.0) * 0.5, 28), Color("b84f62"), 14)
		yes.pressed.connect(func() -> void:
			if bool(state["done"]): return
			state["done"] = true
			_forge_remove_everywhere(cc)
			_game.save_run_file()
			_game._finish_encounter_to_map(dim))
		confirm.add_child(yes)
		var no := _forge_button("НЕТ", Rect2(20 + (cell_w - 30.0) * 0.5, 54, (cell_w - 30.0) * 0.5, 28), Color("82758f"), 14)
		no.pressed.connect(func() -> void: confirm.visible = false)
		confirm.add_child(no)
		remove_btn.pressed.connect(func() -> void: confirm.visible = not confirm.visible)
		grid.add_child(cell)
		cells[cc] = cell

	var apply_filter := func(kind: String) -> void:
		filter_state["kind"] = kind
		for fb in filter_buttons:
			(fb as Button).set_pressed_no_signal(str((fb as Button).get_meta("kind")) == kind)
		for key in cells.keys():
			var cell_node := cells[key] as Control
			cell_node.visible = kind == "all" or str(cell_node.get_meta("kind")) == kind
	for fb in filter_buttons:
		var kind_value := str((fb as Button).get_meta("kind"))
		(fb as Button).pressed.connect(func() -> void: apply_filter.call(kind_value))

	if cards_to_show.is_empty():
		list.add_child(_forge_label("НЕТ КАРТ ДЛЯ УЛУЧШЕНИЯ", 22, Color("e0d4ef"), Rect2(0, list.size.y * 0.45, list_w, 40), HORIZONTAL_ALIGNMENT_CENTER, true))

	# ---------- ковка
	var finish_forge := func() -> void:
		var cname: String = str(state["selected"])
		if cname == "" or bool(state["done"]) or cname.ends_with("+"):
			return
		state["done"] = true
		forge_btn.disabled = true
		forge_btn.text = "КАРТА ВЫКОВАНА"
		var new_name: String = _game.upgrade_card(cname)
		_forge_replace_everywhere(cname, new_name)
		_game.unlock_achievement("upgrader")
		_game.quest_counters["upgrades"] = int(_game.quest_counters.get("upgrades", 0)) + 1
		_game.save_run_file()
		_game.play_sfx(_game.sfx_hit)
		var after_card := side_body.get_node_or_null("ForgeAfterCard") as Control
		var before_card := side_body.get_node_or_null("ForgeBeforeCard") as Control
		var flash := ColorRect.new()
		flash.name = "ForgeUpgradeFlash"
		flash.color = Color(1.0, 0.86, 0.52, 0.0)
		flash.size = side.size
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(flash)
		var tw: Tween = _game.create_tween()
		tw.tween_property(flash, "color:a", 0.55, 0.10)
		tw.tween_property(flash, "color:a", 0.0, 0.35)
		if before_card != null:
			var bt: Tween = _game.create_tween()
			bt.tween_property(before_card, "modulate:a", 0.25, 0.35)
		if after_card != null:
			after_card.pivot_offset = after_card.size * 0.5
			var at: Tween = _game.create_tween()
			at.tween_property(after_card, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			at.tween_property(after_card, "scale", Vector2.ONE, 0.22)
		# Искры от наковальни.
		for i in range(14):
			var spark := ColorRect.new()
			spark.color = Color(1.0, 0.78 + randf() * 0.2, 0.35, 1.0)
			spark.size = Vector2(4, 4)
			spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var origin: Vector2 = (after_card.position + after_card.size * 0.5) if after_card != null else side.size * 0.5
			spark.position = origin
			side_body.add_child(spark)
			var dir := Vector2.from_angle(randf() * TAU) * (70.0 + randf() * 90.0)
			var st: Tween = _game.create_tween().set_parallel(true)
			st.tween_property(spark, "position", origin + dir, 0.55).set_ease(Tween.EASE_OUT)
			st.tween_property(spark, "modulate:a", 0.0, 0.55)
		var leave_timer: SceneTreeTimer = _game.get_tree().create_timer(1.15)
		leave_timer.timeout.connect(func() -> void:
			if is_instance_valid(dim):
				_game._finish_encounter_to_map(dim))

	forge_btn.pressed.connect(func() -> void:
		var base := str(state["selected"])
		if base.is_empty() or bool(state["done"]) or base.ends_with("+") or dim.has_node("SevenTemper"): return
		var hall: Variant = _game._architecture_modules["hall"]
		if not hall.owned("forge_1") or _temper_mode(base) > 0 or _game.CARDS.has(base+"+"):
			finish_forge.call()
			return
		for pile in [_game.deck,_game.hand,_game.discard,_game.exhaust_pile]:
			if pile.has(base+"+"):
				finish_forge.call()
				return
		var veil := ColorRect.new()
		veil.name = "SevenTemper"
		veil.size = dim.size
		veil.color = Color("10091bee")
		veil.mouse_filter = Control.MOUSE_FILTER_STOP
		veil.z_index = 38
		dim.add_child(veil)
		var options := [0,1]
		if hall.owned("forge_2"): options.append(2)
		if hall.owned("forge_3") and int(card_info(base).get("cost",0)) > 0: options.append(3)
		var heading := _forge_label("КУЗНИЦА ПРЕДКОВ  ·  " + base.to_upper(),28,FORGE_GOLD,Rect2(0,VH*0.5-332,VW,58),HORIZONTAL_ALIGNMENT_CENTER,true)
		veil.add_child(heading)
		veil.add_child(_forge_label("Улучшится одна копия. Все будущие улучшения этой карты в забеге повторят выбранную закалку.",18,FORGE_VELLUM,Rect2(0,VH*0.5-273,VW,46),HORIZONTAL_ALIGNMENT_CENTER))
		for slot in options.size():
			var m := int(options[slot])
			var center: float = VW*0.5 + (slot-(options.size()-1)*0.5)*286.0
			var spec: Dictionary = _upgraded_preview_info(base) if m == 0 else _tempered(base,m)
			var thumb := _game.make_card_frame(spec,base+"+",false,Vector2(205,287)) as Button
			thumb.position = Vector2(center-102,VH*0.5-210)
			thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			veil.add_child(thumb)
			var effect := str(["Штатное улучшение","Исходная карта +5 блока","Исходная карта +1 добор","Исходная карта −1 энергии"][m])
			veil.add_child(_forge_label(effect,16,FORGE_VELLUM,Rect2(center-142,VH*0.5+88,284,40),HORIZONTAL_ALIGNMENT_CENTER))
			var pick := _forge_button(str(["ОБЫЧНАЯ","ЛАТЫ","ИСКРА","ЛЁГКИЙ СПЛАВ"][m]),Rect2(center-118,VH*0.5+142,236,50),FORGE_GOLD,18)
			veil.add_child(pick)
			pick.pressed.connect(func() -> void:
				if bool(state["done"]) or str(state["selected"]) != base: return
				if m > 0:
					var book: Dictionary = _game.run_stats.get("seven_forge",{}) if _game.run_stats.get("seven_forge",{}) is Dictionary else {}
					book[base] = m
					_game.run_stats["seven_forge"] = book
					render_side.call()
				veil.queue_free()
				finish_forge.call())
		var back := _forge_button("НАЗАД",Rect2(VW*0.5-120,VH*0.5+237,240,46),Color("9986b6"),18)
		back.pressed.connect(veil.queue_free)
		veil.add_child(back))

	# ---------- низ: подсказка и выход
	var close := _forge_button("ВЕРНУТЬСЯ К КОСТРУ", Rect2(VW * 0.5 - 150.0, VH - 70.0, 300, 46), Color("8a7da8"), 18)
	close.name = "ForgeBackButton"
	close.pressed.connect(func() -> void:
		if bool(state["done"]): return
		if _game.settings_panel == dim: _game.settings_panel = null
		dim.queue_free()
		_game.show_rest_room())
	dim.add_child(close)
	render_side.call()
	# Плавное появление.
	dim.modulate.a = 0.0
	var fade: Tween = _game.create_tween()
	fade.tween_property(dim, "modulate:a", 1.0, 0.18)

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
	if bool(info.get("exhaust", false)):
		var text := str(info.get("desc", "")).strip_edges()
		if not text.to_lower().begins_with("сжигается"):
			info["desc"] = "Сжигается. " + text.replace("Сжигается.", "").replace("Сжигается", "").strip_edges()
	return info

func _card_energy_impact_score(info: Dictionary) -> float:
	var score = 0.0
	var hit_count = maxi(1, int(info.get("hits", 1)))
	var target_multiplier = 1.25 if bool(info.get("multi", false)) else 1.0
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
	if bool(info.get("coop", false)): return original_cost
	if bool(info.get("curse", false)):
		return 0
	# V80: у карт архетипов главный эффект не числовой (масло, подрыв, катализатор, сожжение),
	# поэтому автоматическая формула их недооценивает — цена задана вручную.
	if str(info.get("arch", "")) != "":
		return original_cost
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

func _temper_mode(base: String) -> int:
	var book: Variant = _game.run_stats.get("seven_forge",{})
	if not (book is Dictionary): return 0
	var mode: Variant = book.get(base,0)
	if not (mode is int or mode is float): return 0
	return int(mode) if int(mode) in [1,2,3] else 0

func _tempered(base: String, mode: int) -> Dictionary:
	var tempered: Dictionary = card_info(base).duplicate(true)
	tempered["is_up"] = true
	match mode:
		1:
			tempered["block"] = int(tempered.get("block",0))+5
			tempered["desc"] = str(tempered.get("desc","")) + " Латы: ещё 5 блока."
		2:
			tempered["draw"] = int(tempered.get("draw",0))+1
			tempered["desc"] = str(tempered.get("desc","")) + " Искра: добор +1."
		3:
			tempered["cost"] = maxi(0,int(tempered.get("cost",1))-1)
			tempered["desc"] = str(tempered.get("desc","")) + " Сплав: цена −1."
	return tempered

func card_info(cname: String, remote_mode: int = -1) -> Dictionary:
	if cname == "Проклятие слаб.": cname = "Проклятие слабости" # совместимость со старыми колодами
	if _game.CARDS.has(cname):
		var base_info: Dictionary = _game.CARDS[cname].duplicate(true)
		base_info["cost"] = _game._balanced_card_energy_cost(cname, base_info)
		return _game._card_duration_note(base_info)
	var base = cname.trim_suffix("+")
	if _game.CARDS.has(base):
		var mode := _temper_mode(base) if remote_mode < 0 else remote_mode
		if mode != 0: return _tempered(str(base),mode)
		var info2: Dictionary = _game.CARDS[base].duplicate()
		if _game.CARD_UPGRADES.has(base):
			for k in _game.CARD_UPGRADES[base]: info2[k] = _game.CARD_UPGRADES[base][k]
			info2["is_up"] = true
		elif not _game.auto_upgrades.has(cname) or not bool((_game.auto_upgrades[cname] as Dictionary).get("v80", false)):
			# V80: улучшения из старых сохранений (там был бессмысленный «+5 урона») пересчитываются
			# по новой формуле. Ручные цены карт берём из каталога, а не из старого слепка.
			var regenerated: Dictionary = _game._generated_card_upgrade_values(info2)
			if not regenerated.has("cost"): regenerated["cost"] = int(_game.card_info(base).get("cost", info2.get("cost", 1)))
			regenerated["v80"] = true
			_game.auto_upgrades[cname] = regenerated
		if _game.auto_upgrades.has(cname) and not bool(info2.get("coop", false)):
			for k2 in _game.auto_upgrades[cname]: info2[k2] = _game.auto_upgrades[cname][k2]
			info2["is_up"] = true
		# V80: текст улучшенной карты больше не собирается из одних цифр (раньше «Совершенство+»
		# превращалось в «5 урона»). Берём исходный текст и заменяем в нём старые числа новыми,
		# а изменения без чисел (стоимость, «Удержание», снятое сжигание) дописываем отдельной строкой.
		if bool(info2.get("is_up", false)):
			var base_info: Dictionary = _game.CARDS[base]
			info2["desc"] = _upgraded_desc(base_info, info2)
			var upgraded_cost := int(_game.card_info(base).get("cost", info2.get("cost", 1)))
			var up_src: Dictionary = _game.CARD_UPGRADES[base] if _game.CARD_UPGRADES.has(base) else _game.auto_upgrades.get(cname, {})
			if up_src.has("cost"):
				upgraded_cost = mini(upgraded_cost, clampi(int(up_src["cost"]), 0, 5))
			info2["cost"] = upgraded_cost
		return _game._card_duration_note(info2)
	return _game._card_duration_note(_game.CARDS["Удар"].duplicate())
## Текст улучшенной карты: исходное описание, где числа заменены новыми значениями.
## V80: число ищется рядом со «своим» словом (урон, яд, блок…), а каждое место в тексте
## заменяется не больше одного раза — так «2 урона и 3 яда» → «3 урона и 5 яда», а не путаница.
const V80_DESC_KEYWORDS := {
	"hits": "удар", "dmg": "урон", "block": "блок", "heal": "HP|здоров", "strength": "сил", "energy_gain": "энерг",
	"poison": "яд", "burn": "поджог", "bleed": "кровот", "vuln": "х\\.|ход", "stone": "блока/ход", "regen": "HP/ход",
	"lifesteal": "HP", "thorns": "шип", "oil": "масл", "chill": "иней", "chill_burn": "поджог", "chill_poison": "яд", "oil_aura": "урон", "venom_aura": "урон", "poison_on_attack_bonus": "яд",
	"guard_echo": "блок", "dmg_per_curse": "за кажд", "block_per_curse": "за кажд", "strength_per_curse": "сил",
	"strength_per_eaten": "сил", "heal_per_eaten": "HP", "dmg_per_burned": "за кажд", "block_per_burned": "блок",
	"return_burned": "сожж", "on_burn_dmg": "урон", "ash_block": "блок", "ash_dmg": "урон", "dmg_per_discard": "урон|за кажд",
	"pain_block": "блок", "pain_dmg": "урон", "curse_draw_block": "блок", "curse_draw_dmg": "урон",
	"on_discard_dmg": "урон", "on_discard_energy": "энерг", "draw_from_discard": "случайн|карт", "discard_block": "блок",
	"discard_dmg": "урон", "poison_mult": "", "burn_mult": "", "poison_tick": "раз", "self_damage": "HP", "hp_drain": "HP",
	"energy_per_turn": "энерг", "attack_burn": "поджог", "attack_poison": "яд", "block_next": "блок", "flat_dmg": "урон",
}
const V80_DESC_PREFIX := {"chill": "[Ии]ней\\s*", "draw": "[Дд]обор\\s*", "on_discard_draw": "[Дд]обор\\s*", "poison_mult": "×", "burn_mult": "×", "max_hp": "\\+"}

func _v80_find_number(text: String, value: int, key: String, claimed: Array) -> Vector2i:
	# Каждое выражение ловит само число первой группой захвата (без «плавающего» lookbehind).
	var patterns: Array[String] = []
	if V80_DESC_PREFIX.has(key):
		patterns.append("(?:%s)(%d)(?![0-9])" % [V80_DESC_PREFIX[key], value])
	var kw := str(V80_DESC_KEYWORDS.get(key, ""))
	if kw != "":
		patterns.append("(?<![0-9])(%d)(?=\\s*[^0-9\\s]{0,3}\\s*(?:%s))" % [value, kw])
	patterns.append("(?<![0-9])(%d)(?![0-9%%])" % value)
	for pat in patterns:
		var rx := RegEx.new()
		if rx.compile(pat) != OK: continue
		for m in rx.search_all(text):
			var span: Vector2i = Vector2i(int(m.get_start(1)), int(m.get_end(1)))
			var busy := false
			for c in claimed:
				if (c as Vector2i).x == span.x: busy = true
			if not busy: return span
	return Vector2i(-1, -1)

func _upgraded_desc(base_info: Dictionary, up_info: Dictionary) -> String:
	if up_info.has("up_desc"):
		return str(up_info["up_desc"])
	var text := str(base_info.get("desc", ""))
	var notes: Array[String] = []
	var claimed: Array = []
	var edits: Array = []
	var fields := ["hits", "dmg", "block", "heal", "strength", "draw", "energy_gain", "poison", "burn", "bleed", "vuln", "stone", "regen", "lifesteal", "thorns", "weaken_dmg", "block_next", "battle_max_hp", "max_hp", "attack_poison", "attack_burn", "flat_dmg", "blood_pact", "scaling", "hp_drain", "self_damage", "oil", "chill", "chill_burn", "chill_poison", "oil_aura", "poison_mult", "burn_mult", "poison_tick", "venom_aura", "poison_on_attack_bonus", "guard_echo", "dmg_per_curse", "block_per_curse", "strength_per_curse", "strength_per_eaten", "heal_per_eaten", "dmg_per_burned", "block_per_burned", "return_burned", "on_burn_dmg", "ash_block", "ash_dmg", "dmg_per_discard", "on_discard_dmg", "on_discard_energy", "on_discard_draw", "draw_from_discard", "discard_block", "discard_dmg", "energy_per_turn"]
	for key in fields:
		if not up_info.has(key): continue
		var after := int(up_info[key])
		if not base_info.has(key):
			if after > 0:
				match key:
					"draw": notes.append("Добор %d" % after)
					"on_discard_draw": notes.append("Отголосок: добор %d" % after)
					"vuln": notes.append("Уязвимость %d х." % after)
					"burn": notes.append("+%d поджога" % after)
					"thorns": notes.append("+%d шипов" % after)
					"hits": notes.append("Ударов: %d" % after)
					_: pass
			continue
		var before := int(base_info[key])
		if before == after: continue
		var span := _v80_find_number(text, before, key, claimed)
		if span.x >= 0:
			claimed.append(span)
			edits.append([span, str(after)])
		else:
			notes.append("%s: %d" % [str(V80_UPGRADE_TITLES.get(key, _upgrade_key_fallback(key))), after])
	# Замены применяем с конца текста, чтобы не сдвигать позиции.
	edits.sort_custom(func(a, b): return (a[0] as Vector2i).x > (b[0] as Vector2i).x)
	for ed in edits:
		var sp: Vector2i = ed[0]
		text = text.substr(0, sp.x) + str(ed[1]) + text.substr(sp.y)
	for fkey in ["ignite_burst", "dmg_from_block", "crit", "stun", "freeze_chance", "execute", "dodge"]:
		if up_info.has(fkey) and base_info.has(fkey) and float(up_info[fkey]) != float(base_info[fkey]):
			var bpct := int(round(float(base_info[fkey]) * 100.0))
			var apct := int(round(float(up_info[fkey]) * 100.0))
			if text.contains("%d%%" % bpct):
				text = text.replace("%d%%" % bpct, "%d%%" % apct)
			else:
				match fkey:
					"ignite_burst": notes.append("Подрыв ×%.1f" % float(up_info[fkey]))
					"dmg_from_block": notes.append("Урон ×%.2f от блока" % float(up_info[fkey]))
					"crit": notes.append("Крит %d%%" % apct)
					"stun": notes.append("Шанс оглушить %d%%" % apct)
					"freeze_chance": notes.append("Заморозка %d%%" % apct)
					"execute": notes.append("Добивание при HP < %d%%" % apct)
					"dodge": notes.append("Уклонение %d%%" % apct)
	if bool(base_info.get("exhaust", false)) and up_info.has("exhaust") and not bool(up_info["exhaust"]):
		text = text.replace("Сжигается. ", "").replace(" Сжигается.", "")
		notes.append("Больше не сжигается")
	if bool(up_info.get("retain", false)) and not bool(base_info.get("retain", false)):
		notes.append("Удержание: остаётся в руке")
	if not notes.is_empty():
		text = text.strip_edges() + "\n" + " · ".join(notes)
	return text

func upgrade_card(cname: String) -> String:
	if cname.ends_with("+"): return cname
	var info: Dictionary = _game.card_info(cname)
	if bool(info.get("curse", false)): return cname
	# Один и тот же расчёт используется и в подсказке до клика, и при фактическом улучшении.
	var up: Dictionary = _game.CARD_UPGRADES[cname].duplicate(true) if _game.CARD_UPGRADES.has(cname) else _game._generated_card_upgrade_values(info)
	# V80: снижение стоимости — тоже улучшение, его больше не затираем.
	if not up.has("cost"): up["cost"] = int(info.get("cost", 1))
	up["v80"] = true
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
		# V80: на карте в руке — актуальные цифры (сила, снаряжение, реликвии, проклятия, блок, уязвимость).
		var live_synergy = _game._architecture_modules.get("synergy")
		if live_synergy != null:
			display_info = live_synergy.live_card_info(info)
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
		btn.tooltip_text = ("Не хватает энергии: нужно %d, доступно %d. " % [cost, _game.energy] if cost > _game.energy else "") + "ЛКМ — разыграть · перетащи на врага, чтобы выбрать цель."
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

## V82: потеря HP от собственных эффектов — сигнал для «сил» Крови.
func _blood_pain(amount: int) -> void:
	var syn = _game._architecture_modules.get("synergy")
	if syn != null:
		syn.on_self_damage(amount)
