extends "res://scripts/core/game_module_base.gd"

## Extracted combat responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

## Заморозка героя: блок «ледяного панциря» (доля макс. HP) и потолок потерь HP за фазу врагов.
const FREEZE_SHELL_BLOCK_PCT := 0.20
const FREEZE_SHELL_LOSS_PCT := 0.35
var _freeze_hp_floor := -1

func _uses_final_boss_arena() -> bool:
	return _game.floor_num >= _game.MAX_FLOORS and _game.floor_in_biome() == _game.FLOORS_PER_BIOME

func _elite_trait_for_style(style_name: String) -> String:
	match style_name:
		"fast": return "ambush"
		"guard", "golem": return "bulwark"
		"eye", "shaman": return "hex"
		"shroom": return "spores"
	return "ambush"

func _elite_trait_label(trait_name: String) -> String:
	match trait_name:
		"ambush": return "ЗАСАДА · тяжёлый выпад каждый 3-й ход"
		"bulwark": return "БАСТИОН · усиленная защита каждый 3-й ход"
		"hex": return "ПОРЧА · ослабление игрока каждый 3-й ход"
		"spores": return "СПОРЫ · яд игроку каждый 3-й ход"
	return "ЭЛИТНАЯ СПОСОБНОСТЬ"

# Элитные враги получают одну читаемую особую способность по своему архетипу.
# Базовые HP/урон и обычные враги остаются без изменений.
# Кривая роста силы врагов по позиции в забеге (0 — начало, 10 — финал).
func _difficulty_curve(run_pos: float) -> float:
	if run_pos <= 1.0: return 1.0 + 0.30 * run_pos
	if run_pos <= 2.0: return 1.30 + 0.20 * (run_pos - 1.0)
	return 1.50 * pow(1.14, run_pos - 2.0)

func _make_enemy_from_name(nm: String, elite := false) -> Dictionary:
	var def: Dictionary = {}
	for candidate in _game.ENEMY_DEFS:
		if str(candidate["name"]) == nm:
			def = candidate
			break
	if def.is_empty():
		for candidate in _game.ADDITIONAL_ENEMIES:
			if str(candidate["name"]) == nm:
				def = candidate
				break
	if def.is_empty(): def = _game._architecture_modules["mobs"].def_for(nm)
	if nm in ["Медный Звонарь","Картограф ночи"]:
		def = {"map":"golem","hp":32 if nm == "Медный Звонарь" else 29,"dmg":5,"style":"guard" if nm == "Медный Звонарь" else "eye"}
	if def.is_empty(): def = _game.ENEMY_DEFS[0]
	_game._mark_enemy_seen(nm)
	var map_key = str(def["map"])
	var colors: Dictionary = _game.ENEMY_ART[map_key]["colors"].duplicate()
	# V69: единая плавная кривая сложности вместо «пилы» (раньше 10-й этаж локации был тяжелее 1-го этажа следующей).
	# Позиция в забеге L: 0..10 (номер локации + доля пройденных этажей внутри неё).
	# Локация 1 → ×1.00…1.30, локация 2 стартует с ×1.30 (+30%) и растёт до ×1.50, дальше около +14% за локацию.
	var is_loshpedus = _game.difficulty <= 0.4
	var run_pos: float = float(_game.biome_index()) + float(_game.floor_in_biome() - 1) / float(_game.FLOORS_PER_BIOME)
	var curve: float = _difficulty_curve(run_pos)
	# Мягкий вход: самые первые этажи слабее, чтобы герой (40 HP) успевал освоиться.
	var ease_in: float = clampf(float(_game.floor_num - 1) / 8.0, 0.0, 1.0)
	var early_mult: float = lerpf(0.62, 1.0, ease_in)
	var depth_hp: float = curve * (1.0 + 0.045 * pow(maxf(0.0, run_pos - 2.0), 1.1))
	var depth_dmg: float = 1.0 + (curve - 1.0) * 0.85
	# V80: враги заметно сильнее. Множитель растёт по ходу забега: на первой локации ×1.2 к урону,
	# к середине — ×1.65, к Бездне — ×2.0. Урон обычного моба в поздних локациях — 25–40 вместо 6–8 в группе.
	var v80_dmg_mult: float = 1.20 + 0.09 * run_pos
	var v80_hp_mult: float = 1.15 + 0.08 * run_pos
	var hp_floor = 5 if is_loshpedus else int(lerpf(16.0, 28.0, ease_in))
	var dmg_floor = 1 if is_loshpedus else (3 if ease_in < 0.5 else 4) + int(run_pos * 1.5)
	var hp = maxi(hp_floor, int(float(def["hp"]) * 2.65 * depth_hp * v80_hp_mult * _game.difficulty * early_mult))
	var dmg = maxi(dmg_floor, int(float(def["dmg"]) * 1.80 * depth_dmg * v80_dmg_mult * _game.difficulty * early_mult + 0.5))
	hp = int(float(hp) * NetSession.hp_mult(false, _game.biome_index()))
	dmg = int(ceil(float(dmg) * NetSession.dmg_mult()))
	if elite:
		hp = int(float(hp) * 1.6)
		dmg = int(ceil(float(dmg) * 1.25)) + 2
		if _game.ENEMY_ELITE_COLORS.has(map_key): colors = _game.ENEMY_ELITE_COLORS[map_key]
	var enemy = {
		"name": ("Элитный " if elite else "") + nm, "original_name": nm,
		"hp": hp, "max_hp": hp, "dmg": dmg, "style": str(def["style"]),
		"map": map_key, "colors": colors, "block": 0, "poison": 0,
		"bleed": 0, "burn": 0, "frozen": 0, "vuln": 0, "turn": 0,
		"freeze_resist_turns": 0, "freeze_resist_pending": false, "freeze_weak_turns": 0,
		"intent_block": false, "intent_heal": false, "next": 0, "mutated": false,
		"is_elite": elite, "elite_trait": _game._elite_trait_for_style(str(def["style"])) if elite else "",
		"intent_elite_ambush": false, "intent_elite_weak": false, "intent_elite_poison": false
	}
	_game._architecture_modules["mobs"].decorate(enemy, nm)
	var mut_chance = 0.06 + float(_game.biome_index()) * 0.004
	if is_loshpedus: mut_chance *= 0.15
	elif is_equal_approx(_game.difficulty, 0.8): mut_chance *= 0.65
	elif _game.difficulty >= 1.3: mut_chance += 0.04
	if nm not in ["Медный Звонарь","Картограф ночи"] and randf() < mut_chance:
		enemy["mutated"] = true
		enemy["name"] = "Мутировавший " + str(enemy["name"])
		enemy["hp"] = int(float(enemy["hp"]) * 1.15)
		enemy["max_hp"] = enemy["hp"]
		enemy["dmg"] = int(float(enemy["dmg"]) * 1.10)
		var mutations: Array = ["poison", "burn", "weak", "vuln", "frost"]
		var mutation_type = str(mutations[randi() % mutations.size()])
		enemy["mutation_type"] = mutation_type
		var mutation_title = str(_game.MUTATION_DEFS.get(mutation_type, {}).get("title", "Мутировавший"))
		enemy["mutation_name"] = mutation_title
		enemy["mutation_desc"] = str(_game.MUTATION_DEFS.get(mutation_type, {}).get("desc", "Изменённый противник"))
		enemy["name"] = ("Элитный " if elite else "") + mutation_title + " " + nm
		# Запоминаем конкретные обнаруженные мутации этого существа для бестиария.
		var mutation_book: Dictionary = _game.meta.get("enemy_mutations_seen", {})
		var recorded: Array = mutation_book.get(nm, [])
		if not mutation_type in recorded:
			recorded.append(mutation_type)
			mutation_book[nm] = recorded
			_game.meta["enemy_mutations_seen"] = mutation_book
			_game.save_meta()
	return enemy

func new_enemy() -> void:
	if _game.run_finished: return
	_game._close_battle_potion_bag()
	_game._set_battle_hud_visible(true)
	if _game.energy_panel != null and is_instance_valid(_game.energy_panel): _game.energy_panel.visible = true
	if _game.energy_orb != null and is_instance_valid(_game.energy_orb): _game.energy_orb.visible = true
	if _game.energy_label != null and is_instance_valid(_game.energy_label): _game.energy_label.visible = true
	_game.player_block_damage = 0
	_game.player_hp_drain_per_turn = 0
	_game.hand_box.visible = true
	_game.potion_box.visible = true
	_game.end_btn.visible = true
	# show_map() disables the end-turn control while nodes are selected.
	# Every fresh battle must re-enable it before the first player turn.
	_game.end_btn.disabled = false
	_game._clear_enemy_visuals()
	# БАЙТ-СКОУП: снимаем слепок боевых статов (таланты/реликвии остаются в базовой линии),
	# карточные баффы (сила, энергия/ход, блок/ход, реген и т.д.) живут только один бой
	var battle_start_max_hp = _game.player_max_hp
	if _game._resume_battle_baseline_pending:
		battle_start_max_hp = maxi(1, _game._resume_battle_base_max_hp)
		_game._resume_battle_baseline_pending = false
		_game._resume_battle_base_max_hp = -1
	var battle_synergy = _game._architecture_modules.get("synergy")
	if battle_synergy != null:
		battle_synergy.reset_battle()
		battle_synergy.clear_powers()
		battle_synergy.demon_battle_reset()
	_game._battle_baseline = {
		"max_hp": battle_start_max_hp, "strength": _game.player_strength, "stone": _game.stone_armor, "thorns": _game.player_thorns,
		"regen": _game.player_regen, "lifesteal": _game.player_lifesteal,
		"atk_poison": _game.player_attack_poison, "atk_burn": _game.player_attack_burn,
		"freeze": _game.player_freeze_chance, "flat_dmg": _game.player_flat_dmg,
		"double_dmg": _game.player_double_dmg, "energy_turn": _game.player_energy_per_turn,
		"draw_turn": _game.player_draw_per_turn, "dodge": _game.player_dodge,
		"damage_cap": _game.player_damage_cap, "berserk": _game.player_berserk,
		"crit": _game.player_crit_chance, "max_energy": _game.max_energy,
		"block_next": _game.player_block_next, "next_free": _game.next_card_free,
		"all_free": _game.all_cards_free, "hp_drain": _game.player_hp_drain_per_turn}
	_game.battle_strength = 0
	_game.class_combo = 0
	_game.last_card_class = ""
	_game.enemy_burn = 0
	_game.enemy_bleed = 0
	_game.enemy_block = 0
	_game.enemy_poison = 0
	_game.enemy_frozen = 0
	_game.enemy_turn = 0
	_game.boss_ability_disabled = false
	_game.boss_turn_counter = 0
	_game.player_frozen = 0
	_game.player_freeze_resist_turns = 0
	_game.player_freeze_resist_pending = false
	_game.player_freeze_skip_turn_pending = false
	_game.race_crown_card_used = false
	_game.race_crown_guard_used = false
	_game.race_crown_revive_used = false
	_game._architecture_modules["heritage"].on_battle_start()
	_game.first_attack_done = false
	_game._floor_won_guard = false
	_game.enemies.clear()
	_game._architecture_modules["mobs"].reset_battle()
	var is_boss = _game.floor_in_biome() == _game.FLOORS_PER_BIOME and not _game.event_battle_active
	var was_elite = _game.map_force_elite
	_game.enter_castle_anim = true
	var b: Dictionary = _game.biome()
	if is_boss:
		var e = _game._make_enemy_from_name(str(b["boss"]))
		e["name"] = str(b["boss"])
		# V80: боссы толще и бьют сильнее: 240 HP / 21 урон на первом, ~980 HP / 52 урона у Хозяина Бездны.
		var boss_bi: int = _game.biome_index()
		e["max_hp"] = maxi(20, int((240.0 + 55.0 * boss_bi + 3.0 * boss_bi * boss_bi) * _game.difficulty * NetSession.hp_mult(true, boss_bi)))
		e["hp"] = e["max_hp"]
		e["dmg"] = maxi(2, int((21.0 + 3.5 * boss_bi) * _game.difficulty * NetSession.dmg_mult()))
		e["style"] = "golem"
		e["map"] = str(b.get("boss_map", "golem"))
		e["colors"] = _game.BOSS_COLORS[_game.biome_index() % _game.BOSS_COLORS.size()]
		e["is_boss"] = true
		e["mutated"] = false # Боссы не мутируют
		_game.enemies.append(e)
	elif _game.event_battle_active and int(_game.run_stats.get("seven_keeper",0)) in [1,2]:
		var guardian_id := int(_game.run_stats["seven_keeper"])
		var foe: Dictionary = _game._make_enemy_from_name("Медный Звонарь" if guardian_id == 1 else "Картограф ночи")
		foe["seven_keeper"] = guardian_id
		_game.enemies.append(foe)
	else:
		# V66: готовые связки (танк + боец + поддержка) вместо случайного набора.
		var pack_names: Array = _game._architecture_modules["mobs"].pick_pack()
		if pack_names.is_empty():
			var pool: Array = _game.ENCOUNTERS.get(_game.biome_index(), [["Могильщик"]]).duplicate(true)
			pack_names = pool[randi() % pool.size()]
		var group_size = mini(pack_names.size(), 3)
		for i in range(group_size):
			var pick_name = str(pack_names[i])
			var e2 = _game._make_enemy_from_name(pick_name, was_elite and i == 0)
			if group_size > 1:
				# Группы остаются опасными, но в связке враги мягче по HP и урону.
				# V80: смягчение для групп уменьшено — раньше тройка мобов била по 6–8 даже в конце.
				var hp_scale = 0.92 if group_size == 2 else 0.82
				var dmg_scale = 0.88 if group_size == 2 else 0.80
				e2["max_hp"] = maxi(1, int(float(e2["max_hp"]) * hp_scale))
				e2["hp"] = e2["max_hp"]
				e2["dmg"] = maxi(1, int(float(e2["dmg"]) * dmg_scale))
			_game.enemies.append(e2)
	_game.energy = _game._energy_capacity()
	if _game.relics.has("Ключ вселенной"): _game.all_cards_free = true
	if _game.enemies.is_empty(): _game.enemies.append(_game._make_enemy_from_name("Могильщик"))
	var relic_battle_fx = _game._architecture_modules.get("relic_fx")
	if relic_battle_fx != null: relic_battle_fx.on_battle_start()
	var coop_extra_start: Node = NetSession.extras()
	if coop_extra_start != null: coop_extra_start.on_battle_start()
	_game._architecture_modules["hall"].on_battle_start_enemies(is_boss)
	_game._build_enemy_visuals()
	_game.locked_enemy_index = _first_living_enemy()
	var taunt_start: int = _game._architecture_modules["mobs"].taunt_index()
	if taunt_start >= 0: _game.locked_enemy_index = taunt_start
	_update_target_marker()
	if _game.bg_rect and is_instance_valid(_game.bg_rect):
		_game.bg_rect.texture = _game._battle_background_texture()
		_game.bg_rect.modulate = _game._battle_background_modulate()
	_game._refresh_zone_theme()
	# V86: у каждого биома свои эффекты арены (сосульки, лава, споры…): при смене биома пересобираем слой.
	var amb_arena = _game._architecture_modules.get("ambient_fx")
	if amb_arena != null:
		for holder in _game.get_tree().get_nodes_in_group("battle_scene_backdrop"):
			if holder is Node2D and holder.name.begins_with("BattleAmbientHolder"):
				if int(holder.get_meta("fx_biome", -1)) != int(_game.biome_index()):
					holder.set_meta("fx_biome", int(_game.biome_index()))
					amb_arena.decorate_battle(holder)
					var amb_snd = _game._architecture_modules.get("battle_ambience")
					if amb_snd != null:
						amb_snd.set_battle_active(true)
	_game.refresh_companions_visual()
	if is_boss or was_elite: # ПУНКТ 12: боевая тема + реплика Руни на элите/боссе
		_game.switch_music("battle")
		var eline: String = _game.BOSS_RUNI_LINE if is_boss else _game.ELITE_RUNI_LINES[randi() % _game.ELITE_RUNI_LINES.size()]
		_game._show_dialogue(eline, 3.0, Color(1.0, 0.75, 0.4))
	else:
		_game.switch_music("explore")
	_game.update_ui()
	var coop_new: Node = NetSession.battle()
	if coop_new != null: coop_new.on_new_enemy()
func _on_enemy_target_button_pressed(enemy_index: int) -> void:
	if enemy_index < 0 or enemy_index >= _game.enemies.size():
		return
	if int(_game.enemies[enemy_index].get("hp", 0)) <= 0:
		return
	var taunt_click: int = _game._architecture_modules["mobs"].taunt_index()
	if taunt_click >= 0 and taunt_click != enemy_index:
		_game._architecture_modules["mobs"].taunt_notice(taunt_click)
		enemy_index = taunt_click
	# Клик по врагу всегда выбирает его постоянной целью: карты бьют по ней сами.
	_set_locked_target(enemy_index)
	if _game._target_selection_active:
		_game.enemy_target_selected.emit(enemy_index)

func _first_living_enemy() -> int:
	for idx in _game.enemies.size():
		if int(_game.enemies[idx].get("hp", 0)) > 0:
			return idx
	return -1

func _get_locked_target() -> int:
	var taunt_idx: int = _game._architecture_modules["mobs"].taunt_index()
	if taunt_idx >= 0:
		if _game.locked_enemy_index != taunt_idx:
			_game.locked_enemy_index = taunt_idx
		return taunt_idx
	var idx: int = _game.locked_enemy_index
	if idx < 0 or idx >= _game.enemies.size() or int(_game.enemies[idx].get("hp", 0)) <= 0:
		idx = _first_living_enemy()
		_game.locked_enemy_index = idx
		_update_target_marker()
	return idx

func _set_locked_target(idx: int) -> void:
	if _game.locked_enemy_index == idx:
		_update_target_marker()
		return
	_game.locked_enemy_index = idx
	_game.play_sfx(_game.sfx_card)
	_update_target_marker()
	# V80: урон на картах зависит от цели (уязвимость, «по раненым») — перерисовываем руку.
	if not _game.busy: _game.refresh_hand()

func _update_target_marker() -> void:
	var living := 0
	for e in _game.enemies:
		if int(e.get("hp", 0)) > 0: living += 1
	var idx: int = _game.locked_enemy_index
	var valid: bool = idx >= 0 and idx < _game.enemies.size() and int(_game.enemies[idx].get("hp", 0)) > 0
	if not valid or living < 2:
		if _game.target_marker != null and is_instance_valid(_game.target_marker):
			_game.target_marker.visible = false
		return
	if _game.target_marker == null or not is_instance_valid(_game.target_marker):
		var holder := Control.new()
		holder.name = "EnemyTargetMarker"
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.z_index = 108
		holder.z_as_relative = false
		var arrow := Label.new()
		arrow.name = "Arrow"
		arrow.text = "▼"
		arrow.size = Vector2(60, 44)
		arrow.position = Vector2(-30, 0)
		arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		arrow.add_theme_font_size_override("font_size", 36)
		arrow.add_theme_color_override("font_color", Color("ffd27a"))
		arrow.add_theme_color_override("font_outline_color", Color("2a0f3a"))
		arrow.add_theme_constant_override("outline_size", 8)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(arrow)
		var cap := Label.new()
		cap.name = "Caption"
		cap.text = "ЦЕЛЬ"
		cap.size = Vector2(100, 20)
		cap.position = Vector2(-50, -20)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_theme_font_size_override("font_size", 14)
		cap.add_theme_color_override("font_color", Color("ffe6b0"))
		cap.add_theme_color_override("font_outline_color", Color("2a0f3a"))
		cap.add_theme_constant_override("outline_size", 5)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(cap)
		holder.add_to_group("battle_overlay_hide")
		_game.add_child(holder)
		_game.target_marker = holder
	var btn = _game.enemies[idx].get("target_button")
	if btn is Control and is_instance_valid(btn):
		_game.target_marker.position = Vector2(btn.position.x + btn.size.x * 0.5, btn.position.y - 26.0)
		_game.target_marker.set_meta("base_y", _game.target_marker.position.y)
		_game.target_marker.visible = true

func _on_enemy_target_cancel_pressed() -> void:
	if _game._target_selection_active:
		_game.enemy_target_selected.emit(-1)

func _request_enemy_target(card_name: String) -> int:
	var living_indices: Array[int] = []
	for idx in _game.enemies.size():
		if int(_game.enemies[idx].get("hp", 0)) > 0:
			living_indices.append(idx)
	if living_indices.is_empty():
		return -1
	if living_indices.size() == 1:
		return living_indices[0]
	var taunt_req: int = _game._architecture_modules["mobs"].taunt_index()
	if taunt_req >= 0:
		return taunt_req
	# Цель выбирает игрок кликом по врагу заранее — карта бьёт по ней без лишних вопросов.
	var locked_idx: int = _get_locked_target()
	if locked_idx >= 0:
		return locked_idx
	if _game.enemy_ui_layer == null or not is_instance_valid(_game.enemy_ui_layer):
		return living_indices[0]
	_game._target_selection_active = true
	_game._target_selection_card_name = card_name
	_game.busy = true
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = true
	if _game.target_prompt_label != null and is_instance_valid(_game.target_prompt_label):
		_game.target_prompt_label.text = "Выберите врага для карты «%s»" % card_name
		_game.target_prompt_label.visible = true
	if _game.target_cancel_button != null and is_instance_valid(_game.target_cancel_button):
		_game.target_cancel_button.visible = true
	for idx in _game.enemies.size():
		var target_btn = _game.enemies[idx].get("target_button")
		if target_btn is Button and is_instance_valid(target_btn):
			var can_target = int(_game.enemies[idx].get("hp", 0)) > 0
			target_btn.visible = can_target
			target_btn.disabled = not can_target
			target_btn.text = "ЦЕЛЬ" if can_target else ""
			target_btn.tooltip_text = "Выбрать %s целью карты" % str(_game.enemies[idx].get("name", "врага")) if can_target else ""
			target_btn.modulate = Color.WHITE if can_target else Color(1.0, 1.0, 1.0, 0.01)
			_game._set_enemy_hud_hover(idx, can_target)
	_game.refresh_hand()
	_game.update_ui()
	var chosen_index: int = await _game.enemy_target_selected
	_game._target_selection_active = false
	_game._target_selection_card_name = ""
	if _game.target_prompt_label != null and is_instance_valid(_game.target_prompt_label):
		_game.target_prompt_label.visible = false
	if _game.target_cancel_button != null and is_instance_valid(_game.target_cancel_button):
		_game.target_cancel_button.visible = false
	for enemy_index in _game.enemies.size():
		var enemy: Dictionary = _game.enemies[enemy_index]
		var target_btn = enemy.get("target_button")
		if target_btn is Button and is_instance_valid(target_btn):
			target_btn.visible = true
			target_btn.disabled = false
			target_btn.text = ""
			target_btn.tooltip_text = ""
			target_btn.modulate = Color(1.0, 1.0, 1.0, 0.01)
		_game._set_enemy_hud_hover(enemy_index, false)
	_game.busy = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = false
	_game.refresh_hand()
	_game.update_ui()
	if chosen_index < 0 or chosen_index >= _game.enemies.size() or int(_game.enemies[chosen_index].get("hp", 0)) <= 0:
		return -1
	return chosen_index

func _restore_battle_baseline() -> void:
	_game.player_block_damage = 0
	# Возврат временных боевых статов к базовой линии.
	# Временный максимум HP, полученный в бою картой «Дар жизни», возвращается к базовому значению.
	if _game._battle_baseline.is_empty(): return
	_game.player_max_hp = maxi(1, int(_game._battle_baseline.get("max_hp", _game.player_max_hp)))
	_game.player_hp = mini(_game.player_hp, _game.player_max_hp)
	_game.player_strength = int(_game._battle_baseline["strength"])
	_game.stone_armor = int(_game._battle_baseline["stone"])
	_game.player_thorns = int(_game._battle_baseline["thorns"])
	_game.player_regen = int(_game._battle_baseline["regen"])
	_game.player_lifesteal = int(_game._battle_baseline["lifesteal"])
	_game.player_attack_poison = int(_game._battle_baseline["atk_poison"])
	_game.player_attack_burn = int(_game._battle_baseline["atk_burn"])
	_game.player_freeze_chance = float(_game._battle_baseline["freeze"])
	_game.player_flat_dmg = int(_game._battle_baseline["flat_dmg"])
	_game.player_double_dmg = bool(_game._battle_baseline["double_dmg"])
	_game.player_energy_per_turn = int(_game._battle_baseline["energy_turn"])
	_game.player_draw_per_turn = int(_game._battle_baseline["draw_turn"])
	_game.player_dodge = float(_game._battle_baseline["dodge"])
	_game.player_damage_cap = int(_game._battle_baseline["damage_cap"])
	_game.player_berserk = float(_game._battle_baseline["berserk"])
	_game.player_crit_chance = float(_game._battle_baseline["crit"])
	_game.max_energy = int(_game._battle_baseline["max_energy"])
	_game.player_block_next = int(_game._battle_baseline["block_next"])
	_game.next_card_free = bool(_game._battle_baseline["next_free"])
	_game.all_cards_free = bool(_game._battle_baseline["all_free"])
	_game.player_hp_drain_per_turn = int(_game._battle_baseline.get("hp_drain", 0))
	_game.player_block = 0
	_game.player_poison = 0
	_game.player_burn = 0
	_game.player_weak = 0
	_game.player_vuln = 0
	_game.player_frozen = 0
	_game.player_freeze_resist_turns = 0
	_game.player_freeze_resist_pending = false
	_game.player_freeze_skip_turn_pending = false
	_game._battle_baseline = {}
func _effects_text(e: Dictionary) -> String:
	var parts: Array[String] = []
	if int(e.get("poison", 0)) > 0: parts.append("ЯД %d" % int(e["poison"]))
	if int(e.get("burn", 0)) > 0: parts.append("ОЖОГ %d" % int(e["burn"]))
	if int(e.get("bleed", 0)) > 0: parts.append("КРОВОТЕЧЕНИЕ %d" % int(e["bleed"]))
	if int(e.get("frozen", 0)) > 0: parts.append("ЗАМОРОЖЕН: ПРОПУСК ХОДА")
	if int(e.get("freeze_resist_turns", 0)) > 0: parts.append("СОПРОТИВЛЕНИЕ ЛЬДУ %d Х." % int(e.get("freeze_resist_turns", 0)))
	if int(e.get("freeze_weak_turns", 0)) > 0: parts.append("ОСЛАБЛЕНИЕ ЛЬДОМ: 25%%")
	if int(e.get("vuln", 0)) > 0: parts.append("УЯЗВИМОСТЬ %d Х." % int(e["vuln"]))
	if int(e.get("block", 0)) > 0: parts.append("БЛОК %d" % int(e["block"]))
	if bool(e.get("mutated", false)): parts.append("МУТАЦИЯ: %s" % str(e.get("mutation_name", "БЕЗДНА")))
	if bool(e.get("is_elite", false)): parts.append("ЭЛИТА: %s" % _game._elite_trait_label(str(e.get("elite_trait", ""))))
	for mob_part in _game._architecture_modules["mobs"].effect_parts(e):
		parts.append(str(mob_part))
	return " · ".join(parts)

func _format_player_combat_line() -> String:
	return "%d/%d" % [_game.player_hp, _game.player_max_hp]

func _format_enemy_combat_line(e: Dictionary) -> String:
	var planned_damage = int(e.get("next", 0))
	if planned_damage <= 0 and not bool(e.get("intent_block", false)) and not bool(e.get("intent_heal", false)) and str(e.get("mob_act", "")) == "" and int(e.get("hp", 0)) > 0:
		planned_damage = int(e.get("dmg", 0))
	var parts: Array[String] = ["%s%s: HP %d/%d" % [_game._architecture_modules["mobs"].role_tag(e), str(e.get("name", "Враг")), maxi(int(e.get("hp", 0)), 0), int(e.get("max_hp", 0))]]
	var mob_line: String = _game._architecture_modules["mobs"].intent_text(e)
	if mob_line != "": parts.append(mob_line)
	elif planned_damage > 0: parts.append("Атака: %d" % planned_damage)
	var current_block = int(e.get("block", 0))
	if current_block > 0: parts.append("Блок: %d" % current_block)
	return "\n".join(parts)

func _player_status_badges() -> Array:
	var entries: Array = []
	if _game.player_poison > 0: entries.append({"key":"poison", "value":_game.player_poison, "hint":"ЯД: %d" % _game.player_poison})
	if _game.player_burn > 0: entries.append({"key":"burn", "value":_game.player_burn, "hint":"ОЖОГ: %d" % _game.player_burn})
	if _game.player_weak > 0: entries.append({"key":"weakness", "value":_game.player_weak, "hint":"СЛАБОСТЬ: %d хода" % _game.player_weak})
	if _game.player_vuln > 0: entries.append({"key":"vulnerability", "value":_game.player_vuln, "hint":"УЯЗВИМОСТЬ: %d хода" % _game.player_vuln})
	if _game.player_frozen > 0: entries.append({"key":"frozen", "value":_game.player_frozen, "hint":"ЗАМОРОЗКА: следующий ход пропускается"})
	if _game.player_freeze_resist_turns > 0: entries.append({"key":"freeze_resistance", "value":_game.player_freeze_resist_turns, "hint":"СОПРОТИВЛЕНИЕ ЗАМОРОЗКЕ: %d хода" % _game.player_freeze_resist_turns})
	if _game.player_block > 0 or _game.stone_armor > 0: entries.append({"key":"block", "value":_game.player_block + _game.stone_armor, "hint":"БЛОК %d: поглощает входящий урон до HP. Остаток сгорает после хода врагов (карта «Бастион» его сохраняет)." % (_game.player_block + _game.stone_armor)})
	if _game.player_block_next > 0: entries.append({"key":"next_turn_block", "value":_game.player_block_next, "hint":"БЛОК НА СЛЕДУЮЩИЙ ХОД: %d" % _game.player_block_next})
	if _game.battle_strength > 0: entries.append({"key":"battle_strength", "value":_game.battle_strength, "hint":"БОЕВАЯ СИЛА: +%d" % _game.battle_strength})
	if _game.player_regen > 0: entries.append({"key":"regeneration", "value":_game.player_regen, "hint":"РЕГЕНЕРАЦИЯ: +%d HP в начале хода" % _game.player_regen})
	if _game.player_thorns > 0: entries.append({"key":"thorns", "value":_game.player_thorns, "hint":"ШИПЫ: %d ответного урона" % _game.player_thorns})
	return entries

func _enemy_status_badges(e: Dictionary) -> Array:
	var entries: Array = []
	if int(e.get("poison", 0)) > 0: entries.append({"key":"poison", "value":int(e["poison"]), "hint":"ЯД: %d" % int(e["poison"])})
	if int(e.get("burn", 0)) > 0: entries.append({"key":"burn", "value":int(e["burn"]), "hint":"ОЖОГ: %d" % int(e["burn"])})
	if int(e.get("oil", 0)) > 0: entries.append({"key":"oil", "value":int(e["oil"]), "hint":"МАСЛО: %d — каждый тик поджога сильнее на 3 за заряд; подрыв («Вспышка») бьёт ×2 от тика." % int(e["oil"])})
	if int(e.get("chill", 0)) > 0: entries.append({"key":"chill", "value":int(e["chill"]), "hint":"ИНЕЙ: %d хода — получает +25%% урона от всего: атак, яда, поджога, спутников." % int(e["chill"])})
	if int(e.get("bleed", 0)) > 0: entries.append({"key":"bleed", "value":int(e["bleed"]), "hint":"КРОВОТЕЧЕНИЕ: %d" % int(e["bleed"])})
	if int(e.get("frozen", 0)) > 0: entries.append({"key":"frozen", "value":int(e["frozen"]), "hint":"ЗАМОРОЖЕН"})
	if int(e.get("freeze_resist_turns", 0)) > 0: entries.append({"key":"freeze_resistance", "value":int(e["freeze_resist_turns"]), "hint":"СОПРОТИВЛЕНИЕ ЛЬДУ: %d хода" % int(e["freeze_resist_turns"])})
	if int(e.get("freeze_weak_turns", 0)) > 0: entries.append({"key":"boss_frost_weakening", "value":int(e["freeze_weak_turns"]), "hint":"ЛЕДЯНОЕ ОСЛАБЛЕНИЕ: 25%%"})
	if int(e.get("vuln", 0)) > 0: entries.append({"key":"vulnerability", "value":int(e["vuln"]), "hint":"УЯЗВИМОСТЬ: %d хода" % int(e["vuln"])})
	if int(e.get("block", 0)) > 0: entries.append({"key":"block", "value":int(e["block"]), "hint":"БЛОК %d: поглощает урон. Обнуляется в начале хода врага." % int(e["block"])})
	if bool(e.get("intent_block", false)) and int(e.get("block_intent_amount", 0)) > 0: entries.append({"key":"next_turn_block", "value":int(e["block_intent_amount"]), "hint":"ПЛАНИРУЕМЫЙ БЛОК: +%d" % int(e["block_intent_amount"])})
	if bool(e.get("mutated", false)): entries.append({"key":"abyss_mutation", "value":0, "hint":"МУТАЦИЯ БЕЗДНЫ: %s" % str(e.get("mutation_name", "неизвестный тип"))})
	if bool(e.get("is_elite", false)):
		var trait_name = str(e.get("elite_trait", ""))
		var trait_key = "elite_ambush"
		if trait_name == "bulwark": trait_key = "elite_bastion"
		elif trait_name == "hex": trait_key = "elite_corruption"
		elif trait_name == "spores": trait_key = "elite_spores"
		entries.append({"key":trait_key, "value":0, "hint":"ЭЛИТНАЯ СПОСОБНОСТЬ: %s" % _game._elite_trait_label(trait_name)})
	return entries

func _intent_text_single(e: Dictionary) -> String:
	if int(e.get("hp", 0)) <= 0: return "повержен"
	if int(e.get("frozen", 0)) > 0: return "заморожен: пропуск 1 хода"
	var mob_intent: String = _game._architecture_modules["mobs"].intent_text(e)
	if mob_intent != "" and not bool(e.get("intent_elite_ambush", false)) and not bool(e.get("intent_elite_weak", false)) and not bool(e.get("intent_elite_poison", false)):
		return mob_intent
	if bool(e.get("intent_elite_ambush", false)):
		return "засада: тяжёлая атака %d урона" % int(e.get("next", 0))
	if bool(e.get("intent_elite_weak", false)):
		return "порча: слабость игроку на 1 ход"
	if bool(e.get("intent_elite_poison", false)):
		return "споры: яд игроку 2"
	if bool(e.get("intent_block", false)):
		if bool(e.get("is_elite", false)) and str(e.get("elite_trait", "")) == "bulwark":
			return "бастион: блок +%d" % int(e.get("block_intent_amount", 0))
		return "защита: блок +%d (сейчас %d)" % [int(e.get("block_intent_amount", 5 + _game.floor_num)), int(e.get("block", 0))]
	if bool(e.get("intent_heal", false)):
		return "лечение: +4 HP"
	var next_damage = int(e.get("next", 0))
	if next_damage > 0:
		var style_name = "сильная атака" if next_damage >= int(e.get("dmg", 0)) * 2 else "атака"
		if bool(e.get("is_boss", false)) and int(e.get("freeze_weak_turns", 0)) > 0:
			var weakened_damage = maxi(1, int(floor(float(next_damage) * (1.0 - _game.BOSS_FROST_DAMAGE_REDUCTION))))
			return "ослабленная льдом атака: %d урона (−25%%)" % weakened_damage
		return "%s: %d урона" % [style_name, next_damage]
	if bool(e.get("is_boss", false)):
		var fallback_block = maxi(8, int(e.get("dmg", 6)) + _game.floor_in_biome() + _game.biome_index())
		e["intent_block"] = true
		e["block_intent_amount"] = fallback_block
		return "укрепление брони: +%d блока (сейчас %d)" % [fallback_block, int(e.get("block", 0))]
	return "выжидает и готовит следующий ход"

func _consume_player_freeze_skip() -> bool:
	if _game.player_frozen <= 0:
		return false
	_game.player_frozen = 0
	_game.player_freeze_skip_turn_pending = true
	return true

func _consume_enemy_freeze_skip(enemy_data: Dictionary) -> bool:
	if int(enemy_data.get("frozen", 0)) <= 0:
		return false
	# Даже старый сохранённый счётчик больше единицы не может отнять второй ход.
	enemy_data["frozen"] = 0
	return true

func _boss_frost_reduced_damage(base_damage: int) -> int:
	if base_damage <= 0:
		return 0
	return maxi(1, int(floor(float(base_damage) * (1.0 - _game.BOSS_FROST_DAMAGE_REDUCTION))))

func _apply_boss_frost_attack_penalty(enemy_data: Dictionary, base_damage: int) -> int:
	if base_damage <= 0 or not bool(enemy_data.get("is_boss", false)) or int(enemy_data.get("freeze_weak_turns", 0)) <= 0:
		return base_damage
	enemy_data["freeze_weak_turns"] = maxi(0, int(enemy_data.get("freeze_weak_turns", 0)) - 1)
	return _game._boss_frost_reduced_damage(base_damage)

func _apply_freeze_to_player() -> String:
	if _game.player_frozen > 0 or _game.player_freeze_resist_turns > 0:
		if _game.player_visual != null and is_instance_valid(_game.player_visual):
			_game.float_text(_game.player_visual.position + Vector2(-50, -145), "Сопротивление заморозке", Color(0.65, 0.86, 1.0))
		return "resisted"
	_game.player_frozen = 1
	_game.player_freeze_resist_turns = _game.FREEZE_RESISTANCE_TURNS
	_game.player_freeze_resist_pending = true
	if _game.player_visual != null and is_instance_valid(_game.player_visual):
		_game.float_text(_game.player_visual.position + Vector2(-50, -170), "Заморожен · пропуск 1 хода", Color(0.6, 0.9, 1.0))
	_game.update_ui()
	return "frozen"

func _apply_freeze_to_enemy(enemy_index: int) -> String:
	if enemy_index < 0 or enemy_index >= _game.enemies.size(): return "invalid"
	var target: Dictionary = _game.enemies[enemy_index]
	if int(target.get("hp", 0)) <= 0: return "dead"
	# V85: любая попытка заморозки оставляет «Иней» на 2 хода (+25% входящего урона),
	# даже если враг сопротивляется — лёд всегда помогает остальной колоде.
	target["chill"] = maxi(int(target.get("chill", 0)), 2)
	_game.enemies[enemy_index] = target
	if int(target.get("frozen", 0)) > 0 or int(target.get("freeze_resist_turns", 0)) > 0:
		if target.has("visual") and is_instance_valid(target.get("visual")):
			_game.float_text(target["visual"].position + Vector2(-40, -135), "Сопротивление · Иней +25% урона", Color(0.65, 0.86, 1.0))
		return "resisted"
	target["freeze_resist_turns"] = _game.FREEZE_RESISTANCE_TURNS
	target["freeze_resist_pending"] = true
	if bool(target.get("is_boss", false)):
		target["freeze_weak_turns"] = maxi(int(target.get("freeze_weak_turns", 0)), 1)
		_game.enemies[enemy_index] = target
		if target.has("visual") and is_instance_valid(target.get("visual")):
			_game.float_text(target["visual"].position + Vector2(-40, -145), "Ослаблен льдом · атака −25%", Color(0.65, 0.86, 1.0))
		return "boss_weakened"
	target["frozen"] = 1
	_game.enemies[enemy_index] = target
	if target.has("visual") and is_instance_valid(target.get("visual")):
		_game.float_text(target["visual"].position + Vector2(-40, -145), "Заморожен · пропуск 1 хода", Color(0.65, 0.86, 1.0))
	_game.update_ui()
	return "frozen"

func _tick_freeze_resistance_timers() -> void:
	# Первый тик после наложения только снимает pending-флаг; два полных цикла сопротивления остаются активны.
	if _game.player_freeze_resist_turns > 0:
		if _game.player_freeze_skip_turn_pending:
			# Сам пропущенный ход не расходует два защитных хода сопротивления.
			_game.player_freeze_skip_turn_pending = false
		elif _game.player_freeze_resist_pending:
			_game.player_freeze_resist_pending = false
		else:
			_game.player_freeze_resist_turns = maxi(0, _game.player_freeze_resist_turns - 1)
	for enemy_index in _game.enemies.size():
		var target: Dictionary = _game.enemies[enemy_index]
		var resist_turns = int(target.get("freeze_resist_turns", 0))
		if resist_turns <= 0: continue
		if bool(target.get("freeze_resist_pending", false)):
			target["freeze_resist_pending"] = false
		else:
			target["freeze_resist_turns"] = maxi(0, resist_turns - 1)
		_game.enemies[enemy_index] = target

func start_turn() -> void:
	if not _game.is_inside_tree(): return
	if _game._consume_player_freeze_skip():
		_game.float_text(_game.player_visual.position + Vector2(-50, -170), "Заморожен! Пропуск 1 хода", Color(0.6, 0.9, 1.0))
		# «Ледяной панцирь»: пока герой скован льдом, лёд сам прикрывает его — иначе пропущенный ход
		# означал бесплатный удар всей пачки по пустому блоку (ваншот). Даём блок и потолок потерь за фазу врагов.
		var shell_block: int = maxi(8, int(ceil(float(_game.player_max_hp) * FREEZE_SHELL_BLOCK_PCT))) + int(_game.armor_per_turn())
		_game.player_block = int(_game.player_block) + shell_block
		_freeze_hp_floor = maxi(1, int(_game.player_hp) - maxi(6, int(ceil(float(_game.player_max_hp) * FREEZE_SHELL_LOSS_PCT))))
		_game.float_text(_game.player_visual.position + Vector2(-50, -200), "Ледяной панцирь: +%d блока" % shell_block, Color(0.65, 0.9, 1.0))
		_game.update_ui()
		_game.busy = true
		if _game.end_btn: _game.end_btn.disabled = true
		await _game.get_tree().create_timer(1.0).timeout
		if not _game.is_inside_tree(): return
		_game.busy = false
		_game._on_end_turn()
		return
	_game.hand_box.visible = true
	_game.potion_box.visible = true
	_game.end_btn.visible = true
	# Энергия задаётся до добора: «Проклятие хаоса» может сразу её уменьшить.
	_game.energy = _game._energy_capacity()
	var turn_synergy = _game._architecture_modules.get("synergy")
	if turn_synergy != null: turn_synergy.on_turn_start()
	_game._architecture_modules["hall"].on_turn_start()
	# Конец хода: рука уходит в сброс. Карты «Удержание» (retain) остаются в руке.
	var kept_hand: Array = []
	var bfx_e: Variant = _game._architecture_modules.get("card_burn_fx")
	for held_i in _game.hand.size():
		var held_card = _game.hand[held_i]
		if bool(_game.card_info(str(held_card)).get("retain", false)): kept_hand.append(held_card)
		elif bool(_game.card_info(str(held_card)).get("ethereal", false)):
			if bfx_e != null: bfx_e.burn_card_visual(str(held_card), held_i)
			_game.exhaust_pile.append(held_card)
			if turn_synergy != null: turn_synergy.on_card_burned(str(held_card))
		else: _game.discard.append(held_card)
	_game.hand = kept_hand
	var hand_goal := 5 + int(_game.player_draw_per_turn) + int(_game._equipment_bonus("draw"))
	# Только при раздаче. Нулевой размер руки из старого сохранения не должен запереть гостя.
	if NetSession.coop_active() and not NetSession.is_host() and hand_goal <= 0 and kept_hand.is_empty():
		hand_goal = 5
	_game.draw_cards(maxi(0, hand_goal - kept_hand.size()))
	if _game.hand.is_empty() and _game._card_inventory_total() == 0 and _game.player_race != "":
		# Страховка: колода потерялась (старое сохранение) — выдаём стартовую колоду расы и добираем руку.
		_game.starter_deck_seeded = false
		_game._ensure_race_starter_deck_integrity()
		_game.draw_cards(5)
	if turn_synergy != null: turn_synergy.demon_turn_bonus()
	var relic_turn_fx = _game._architecture_modules.get("relic_fx")
	if relic_turn_fx != null: relic_turn_fx.on_turn_start()
	_game._architecture_modules["heritage"].stat("turns", 1)
	_game._apply_curse_upkeep()
	if _game.player_hp_drain_per_turn > 0:
		_game.player_hp -= _game.player_hp_drain_per_turn
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Истощение: -%d HP" % _game.player_hp_drain_per_turn, Color(0.85, 0.45, 0.55))

	# ПУНКТ 4: Тик дебаффов на игроке
	if _game.player_poison > 0:
		var poison_tick = _game.player_poison
		_game.player_hp -= poison_tick
		_game.player_poison -= 1
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Яд -%d" % poison_tick, Color(0.5, 0.9, 0.3))
	if _game.player_burn > 0:
		var burn_tick = _game.player_burn
		_game.player_hp -= burn_tick
		_game.player_burn -= 1
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Поджог -%d" % burn_tick, Color(1, 0.6, 0.2))
	if _game.player_weak > 0: _game.player_weak -= 1
	if _game.player_vuln > 0: _game.player_vuln -= 1
	_game.player_block += _game.armor_per_turn()
	var comp_floor: int = int(_game.floor_in_biome())
	for comp_idx in _game.companions.size():
		var npc = _game.companions[comp_idx]
		if not _game.NPC_DEFS.has(npc): continue
		var def: Dictionary = _game.NPC_DEFS[npc]
		if _game._architecture_modules.has("art"):
			_game._architecture_modules["art"].pulse_companion(comp_idx, str(def["eff"]))
		var comp_pos: Vector2 = _game.player_visual.position + Vector2(-130, -150)
		# V69: способности спутников растут с локацией (biome_index) и заметно влияют на бой.
		var comp_biome: int = int(_game.biome_index())
		match str(def["eff"]):
			"block":
				var block_amt: int = int(def["val"]) + comp_biome * 3
				_game.player_block += block_amt
				_game.float_text(comp_pos, "%s: +%d блока" % [npc, block_amt], Color(0.55, 0.78, 1.0))
			"heal":
				var heal_amt: int = int(def["val"]) + comp_biome * 2
				_game.player_hp = mini(_game.player_hp + heal_amt, _game.player_max_hp)
				_game.player_poison = 0
				_game.player_burn = 0
				_game.float_text(comp_pos, "%s: +%d HP" % [npc, heal_amt], Color(0.5, 1.0, 0.6))
			"atk":
				var alive = _game._alive_enemies()
				if not alive.is_empty():
					var tgt: Dictionary = alive[0]
					for cand in alive:
						if int(cand["hp"]) < int(tgt["hp"]): tgt = cand
					var shot: int = int(def["val"]) + comp_biome * 2 + int(comp_floor / 4)
					var remaining: int = maxi(0, int(tgt["hp"]) - int(tgt.get("block", 0)))
					# Добивание: если одного выстрела недостаточно, но цель почти мертва — выстрел усиливается.
					if remaining > shot and remaining <= int(float(shot) * 1.6): shot = remaining
					_game.float_text(comp_pos, "%s: стрела −%d" % [npc, shot], Color(1.0, 0.85, 0.4))
					# V77: выстрел идёт через общий урон — с уязвимостью, смертью, призывами
					# и воскрешением. Раньше HP просто уменьшалось, и гибель врага не обрабатывалась.
					var tgt_index: int = -1
					for ei in range(_game.enemies.size()):
						if is_same(_game.enemies[ei], tgt):
							tgt_index = ei
							break
					if tgt_index >= 0:
						deal_damage_to(tgt_index, shot, true) # как и раньше, стрела бьёт мимо блока
			"energy":
				var mage_block: int = 3 + comp_biome
				_game.energy += int(def["val"])
				_game.player_block += mage_block
				_game.draw_cards(1)
				_game.float_text(comp_pos, "%s: +1 энергия, +1 карта, +%d блока" % [npc, mage_block], Color(0.78, 0.65, 1.0))
			"rage":
				pass # «Берсерк» считается в attack_bonus(): условный бонус, а не накопление каждый ход

	# A companion's passive attack can finish the last enemy before the player
	# gets control. Resolve that kill here instead of leaving a dead, unfinishable
	# encounter on screen with no reward or route transition.
	if _game._all_enemies_dead():
		_game.busy = false
		_game.win_floor()
		return

	if not _game.companions.is_empty() and randf() < 0.3:
		var npc2: String = _game.companions[randi() % _game.companions.size()]
		if _game.NPC_DEFS.has(npc2) and _game.NPC_DEFS[npc2].has("battle_lines"):
			var lines: Array = _game.NPC_DEFS[npc2]["battle_lines"]
			_game._show_dialogue(str(lines[randi() % lines.size()]), 3.0, Color(0.7, 1.0, 0.9))
	if randf() < 0.28:
		_game._show_dialogue(str(_game.HERO_BATTLE_LINES[randi() % _game.HERO_BATTLE_LINES.size()]), 2.5, Color(0.9, 0.9, 1.0))
	for r in _game.relics:
		if not _game.RELICS.has(r): continue
		var rdef: Dictionary = _game.RELICS[r]
		match str(rdef["eff"]):
			"fedor_gear":
				# +1 энергия уже учтена в _energy_capacity(); здесь выдаём блок.
				_game.player_block += 4
			"energy_per_turn": _game.energy += int(rdef["val"])
			"draw": _game.draw_cards(int(rdef["val"]))
			"stone": _game.player_block += int(rdef["val"])
			"risky_energy":
				_game.player_hp = maxi(1, _game.player_hp - 2)
	_game.energy = mini(_game.energy, _game._energy_capacity())
	_game.player_block += _game.player_block_next
	_game.player_block_next = 0
	var total_regen = _game.player_regen + int(_game._equipment_bonus("regen"))
	if total_regen > 0: _game.player_hp = mini(_game.player_hp + total_regen, _game.player_max_hp)
	if _game.stone_armor > 0: _game.player_block += _game.stone_armor
	if _game.player_hp <= 0:
		var curse_revived = _game._try_race_crown_survival()
		if not curse_revived: curse_revived = _game._try_relic_revive()
		if not curse_revived:
			_game.game_over()
			return

	for idx in _game.enemies.size():
		var e: Dictionary = _game.enemies[idx]
		if int(e["hp"]) <= 0: continue
		e["turn"] = int(e.get("turn", 0)) + 1
		e["intent_block"] = false
		e["intent_heal"] = false
		e["block_intent_amount"] = 0
		var et = int(e["turn"])
		e["intent_elite_ambush"] = false
		e["intent_elite_weak"] = false
		e["intent_elite_poison"] = false
		match str(e["style"]):
			"fast": e["next"] = maxi(1, int(e["dmg"]) + randi_range(-1, 1))
			"guard":
				if et % 2 == 0:
					e["next"] = 0
					e["intent_block"] = true
					e["block_intent_amount"] = maxi(6, int(e["dmg"]) + _game.floor_in_biome())
				else: e["next"] = int(e["dmg"])
			"eye":
				if et % 3 == 0: e["next"] = int(e["dmg"]) * 2
				else: e["next"] = maxi(1, int(e["dmg"]) - 1)
			"golem":
				if et % 2 == 0:
					e["next"] = 0
					e["intent_block"] = true
					e["block_intent_amount"] = maxi(8, int(e["dmg"]) + _game.floor_in_biome() + _game.biome_index())
				else: e["next"] = int(e["dmg"]) + 2
			"shroom":
				if et % 3 == 0: e["next"] = 0; e["intent_heal"] = true
				else: e["next"] = int(e["dmg"])
			"shaman":
				if et % 3 == 0:
					e["next"] = 0
					e["intent_block"] = true
					e["block_intent_amount"] = maxi(5, int(e["dmg"]) + 2)
				elif et % 3 == 1: e["next"] = maxi(1, int(e["dmg"]) - 1)
				else: e["next"] = int(e["dmg"]) * 2
		# Каждая элита заранее показывает особое действие; оно заменяет обычный ход, а не добавляется поверх него.
		if bool(e.get("is_elite", false)) and et % 3 == 0:
			match str(e.get("elite_trait", "ambush")):
				"ambush":
					e["next"] = maxi(int(e["dmg"]) + 1, int(ceil(float(e["dmg"]) * 1.5)))
					e["intent_elite_ambush"] = true
				"bulwark":
					e["next"] = 0
					e["intent_heal"] = false
					e["intent_block"] = true
					e["block_intent_amount"] = maxi(int(e.get("block_intent_amount", 0)), int(e["dmg"]) + _game.floor_in_biome() + 4)
				"hex":
					e["next"] = 0
					e["intent_block"] = false
					e["intent_heal"] = false
					e["intent_elite_weak"] = true
				"spores":
					e["next"] = 0
					e["intent_block"] = false
					e["intent_heal"] = false
					e["intent_elite_poison"] = true
		_game.enemies[idx] = e
	_game._architecture_modules["mobs"].plan_all()
	for guardian in _game.enemies:
		var mark := int(guardian.get("seven_keeper",0))
		if mark == 0 or int(guardian.get("hp",0)) <= 0: continue
		var beat := int(guardian.get("turn",1))
		var power := int(guardian.get("dmg",1))
		guardian["intent_block"] = false
		guardian["intent_heal"] = false
		guardian["intent_elite_poison"] = false
		guardian["mob_act"] = ""
		if mark == 1:
			guardian["intent_block"] = beat % 2 == 1
			guardian["block_intent_amount"] = power + 3
			guardian["next"] = 0 if beat % 2 == 1 else power + 4
			guardian["mob_text"] = "Бронзовый свод: блок %d" % (power+3) if beat % 2 == 1 else "Набат: {n} урона"
		else:
			guardian["intent_elite_poison"] = beat % 3 == 1
			guardian["next"] = [2*power,0,power][beat%3]
			guardian["mob_text"] = ["Затмение: {n} урона","Звёздная пыль: яд 2","Комета: {n} урона"][beat%3]
	_game._architecture_modules["mobs"].apply_player_start()
	_game.busy = false
	if _game.end_btn: _game.end_btn.disabled = false
	_game.update_ui()
	var coop_turn: Node = NetSession.battle()
	if coop_turn != null: coop_turn.on_turn_started()
	if NetSession.coop_active() and not NetSession.is_host() and coop_turn != null:
		coop_turn.call_deferred("_repair_guest_hand")
func _alive_enemies() -> Array:
	var res: Array = []
	for e in _game.enemies:
		if int(e["hp"]) > 0: res.append(e)
	return res
func deal_damage_to(e_idx: int, dmg: int, ignore_block := false) -> void:
	if e_idx < 0 or e_idx >= _game.enemies.size(): return
	var e: Dictionary = _game.enemies[e_idx]
	if int(e["hp"]) <= 0: return
	var was_alive = int(e["hp"]) > 0
	# Отрицательный итоговый урон не должен лечить врага или увеличивать его блок.
	var real = maxi(0, dmg)
	real = int(_game._architecture_modules["mobs"].modify_incoming(e, real))
	if int(e.get("vuln", 0)) > 0: real = int(ceil(real * 1.5))
	# V85 Лёд-поддержка: «Иней» — враг получает +25% урона от ВСЕХ источников (атаки, яд, поджог, спутники).
	if int(e.get("chill", 0)) > 0 and real > 0: real = int(ceil(real * 1.25))
	if not ignore_block and int(e.get("block", 0)) > 0:
		var absorbed = mini(int(e["block"]), real)
		e["block"] = int(e["block"]) - absorbed
		real -= absorbed
	e["hp"] = int(e["hp"]) - real
	if was_alive and int(e["hp"]) <= 0:
		var relic_kill_fx = _game._architecture_modules.get("relic_fx")
		if relic_kill_fx != null: relic_kill_fx.on_enemy_killed(e)
		if _game.player_crown_kill_heal > 0:
			_game.player_hp = mini(_game.player_hp + _game.player_crown_kill_heal, _game.player_max_hp)
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "+%d HP за убийство" % _game.player_crown_kill_heal, Color(0.9, 0.35, 0.55))
		var kill_gold = int(_game._equipment_bonus("gold_kill"))
		if kill_gold > 0:
			_game.gold += kill_gold
			_game.quest_counters["gold"] = int(_game.quest_counters.get("gold", 0)) + kill_gold
	_game.quest_counters["dmg_dealt"] = int(_game.quest_counters.get("dmg_dealt", 0)) + real
	_game._architecture_modules["heritage"].stat_max("best_hit", real)
	var ach_hit = _game._architecture_modules.get("achievements_v2")
	if ach_hit != null: ach_hit.on_hit(real)
	_game.play_sfx(_game.sfx_hit)
	if e.has("visual") and is_instance_valid(e["visual"]):
		_game.flash(e["visual"], 1.0)
		if real > 0: _game.float_text(_game._enemy_text_pos(e, Vector2(-40, -140)), "-%d" % real, Color(1, 0.55, 0.4))
		else: _game.float_text(_game._enemy_text_pos(e, Vector2(-40, -140)), "Блок!", Color(0.6, 0.8, 1))
	_game.shake(6.0)
	_game.enemies[e_idx] = e
	_game._architecture_modules["mobs"].on_enemy_hit(e, real)
	_game._architecture_modules["mobs"].after_damage()
	_game.check_quests()
	_game.update_ui()
func _all_enemies_dead() -> bool:
	for e in _game.enemies:
		if int(e["hp"]) > 0: return false
	return true
func _on_end_turn() -> void:
	# Кооп: «конец хода» нажал один из двоих — враги ждут напарника (см. coop_battle.gd).
	var coop_battle: Node = NetSession.battle()
	if coop_battle != null and coop_battle.intercept_end_turn(): return
	if _game.busy: return
	_game._close_battle_potion_bag()
	_game.busy = true
	if _game.end_btn: _game.end_btn.disabled = true
	_game.all_cards_free = false
	_game.next_card_free = false
	_game.player_pierce_charges = 0
	for idx in _game.enemies.size():
		var e: Dictionary = _game.enemies[idx]
		if int(e["hp"]) <= 0: continue
		var tick_synergy = _game._architecture_modules.get("synergy")
		if int(e.get("burn", 0)) > 0:
			# V80: масло усиливает каждый тик поджога (+2 за каждый заряд масла).
			var burn_tick: int = tick_synergy.burn_tick_damage(e) if tick_synergy != null else int(e["burn"])
			if int(e.get("chill", 0)) > 0: burn_tick = int(ceil(burn_tick * 1.25))
			e["hp"] = int(e["hp"]) - burn_tick
			e["burn"] = maxi(0, int(e["burn"]) - 1)
			if tick_synergy != null: e = tick_synergy.after_burn_tick(e)
			if burn_tick > int(e.get("burn", 0)) + 1:
				_game.float_text(_game._enemy_text_pos(e, Vector2(-40, -140)), "Поджог+масло -%d" % burn_tick, Color("ffb347"))
		if int(e.get("poison", 0)) > 0:
			var poison_tick: int = tick_synergy.poison_tick_damage(e) if tick_synergy != null else int(e["poison"])
			if int(e.get("chill", 0)) > 0: poison_tick = int(ceil(poison_tick * 1.25))
			e["hp"] = int(e["hp"]) - poison_tick
			e["poison"] = maxi(0, int(e.get("poison", 0)) - 1)
		if int(e.get("bleed", 0)) > 0: e["hp"] = int(e["hp"]) - int(e["bleed"]); e["bleed"] = maxi(0, int(e.get("bleed", 0)) - 1)
		if int(e.get("vuln", 0)) > 0: e["vuln"] = maxi(0, int(e["vuln"]) - 1)
		if int(e.get("chill", 0)) > 0: e["chill"] = maxi(0, int(e["chill"]) - 1)
		_game.enemies[idx] = e
	_game._architecture_modules["mobs"].after_damage()
	_game.update_ui()
	if _game._all_enemies_dead(): _game.win_floor(); return
	# ПУНКТ v6: Способности боссов работают в бою
	_game.boss_turn_counter += 1
	for idx2 in _game.enemies.size():
		var eb: Dictionary = _game.enemies[idx2]
		if int(eb["hp"]) <= 0: continue
		if not bool(eb.get("is_boss", false)): continue
		if _game.boss_ability_disabled:
			_game.float_text(_game._enemy_text_pos(eb, Vector2(-40, -160)), "Скован", Color(0.7, 0.7, 1.0))
			continue
		var abname = str(_game.biome()["boss"])
		if not _game.BOSS_ABILITIES.has(abname): continue
		var ab_eff = str(_game.BOSS_ABILITIES[abname]["eff"])
		var abt = int(eb.get("abil_turn", 0)) + 1
		eb["abil_turn"] = abt
		var acted = false
		match ab_eff:
			"dark_feast":
				if abt % 3 == 0:
					acted = true
					eb["hp"] = mini(int(eb["hp"]) + 10, int(eb["max_hp"]))
					_game.player_poison += 3
					_game.float_text(_game._enemy_text_pos(eb, Vector2(-40, -150)), "+10 HP", Color(0.5, 1.0, 0.5))
					_game.float_text(_game.player_visual.position + Vector2(-50, -130), "Яд +3", Color(0.5, 0.9, 0.3))
			"summon_spore":
				if abt % 4 == 0 and _game.enemies.size() < 4:
					acted = true
					var spore = _game._make_enemy_from_name("Поганка-попрыгун")
					spore["max_hp"] = maxi(4, int(spore["max_hp"] * 0.6))
					spore["hp"] = spore["max_hp"]
					spore["mutated"] = false
					_game.enemies.append(spore)
					_game._clear_enemy_visuals()
					_game._build_enemy_visuals()
					_game.update_ui()
					_game.float_text(_game.player_visual.position + Vector2(-50, -110), "Спор роняет спору: прыгун!", Color(0.6, 1.0, 0.6))
					_game._play_boss_summon_voice()
			"bone_call":
				if abt % 3 == 0 and _game.enemies.size() < 4:
					acted = true
					var bone_guard = _game._make_enemy_from_name("Кровавый нетопырь")
					bone_guard["max_hp"] = maxi(5, int(bone_guard["max_hp"] * 0.65))
					bone_guard["hp"] = bone_guard["max_hp"]
					_game.enemies.append(bone_guard)
					_game._clear_enemy_visuals()
					_game._build_enemy_visuals()
					_game.update_ui()
					_game.float_text(_game.player_visual.position + Vector2(-50, -110), "Из тьмы вылетает нетопырь!", Color("d8d0b8"))
					_game._play_boss_summon_voice()
			"freeze_player":
				if abt % 3 == 0:
					acted = true
					_game._apply_freeze_to_player()
			"furnace":
				if abt % 2 == 0:
					acted = true
					_game.player_hp -= 6
					_game.player_burn += 2
					_game.float_text(_game.player_visual.position + Vector2(-50, -140), "Горн: -6, поджог 2", Color(1.0, 0.5, 0.2))
			"crystal_shield":
				if abt % 2 == 0:
					acted = true
					var crystal_gain: int = int(12.0 * NetSession.block_mult())
					eb["block"] = int(eb.get("block", 0)) + crystal_gain
					_game.float_text(_game._enemy_text_pos(eb, Vector2(-40, -150)), "+%d блока" % crystal_gain, Color(0.6, 0.8, 1.0))
			"witch_curse":
				if abt % 3 == 0:
					acted = true
					_game.player_poison += 3
					_game.player_hp -= 3
					_game.float_text(_game.player_visual.position + Vector2(-50, -140), "Проклятие плоти: яд 3, -3 HP", Color(0.7, 0.9, 0.4))
			"divine_judgment":
				if abt % 3 == 0:
					acted = true
					_game.player_hp -= 12
					_game.float_text(_game.player_visual.position + Vector2(-50, -140), "Божественный суд: -12", Color(1.0, 0.9, 0.5))
			"omniscient":
				if abt % 4 == 0:
					acted = true
					eb["next"] = int(eb.get("next", 0)) * 2
					_game.float_text(_game._enemy_text_pos(eb, Vector2(-40, -150)), "Всевидение: двойной удар!", Color(1.0, 0.7, 0.7))
			"rewind":
				if abt % 5 == 0:
					acted = true
					var heal_amt = int(int(eb["max_hp"]) * 0.2)
					eb["hp"] = mini(int(eb["hp"]) + heal_amt, int(eb["max_hp"]))
					_game.float_text(_game._enemy_text_pos(eb, Vector2(-40, -150)), "Откат: +%d HP" % heal_amt, Color(0.9, 0.7, 1.0))
			"absolute_dark":
				if abt % 3 == 0:
					acted = true
					_game.player_hp -= 10
					_game.energy = maxi(0, _game.energy - 1)
					_game.float_text(_game.player_visual.position + Vector2(-50, -140), "Абсолютная тьма: -10, -1 энергия", Color(1.0, 0.4, 0.4))
		if acted:
			if eb.has("visual") and is_instance_valid(eb["visual"]):
				_game.flash(eb["visual"], 1.0)
			_game.shake(4.0)
			_game.play_sfx(_game.sfx_hurt)
			var abline = str(_game.BOSS_DIALOGUES.get(abname, {}).get("ability_line", ""))
			if abline != "": _game._show_dialogue(abline, 2.5, Color(1.0, 0.55, 0.55))
		# Не даём следующей способности босса сработать после смертельного эффекта.
		if _game.player_hp <= 0:
			break
	if _game.player_hp <= 0:
		if _game._try_race_crown_survival():
			pass
		elif _game._try_relic_revive():
			pass
		else:
			_game.game_over()
			return
	_game.update_ui()
	for idx in _game.enemies.size():
		var e: Dictionary = _game.enemies[idx]
		if int(e["hp"]) <= 0: continue
		if _game._consume_enemy_freeze_skip(e):
			_game.enemies[idx] = e
			continue
		if _game._architecture_modules["mobs"].enemy_turn(e, idx):
			e["block"] = 0
			_game.enemies[idx] = e
			_game.update_ui()
			await _game.get_tree().create_timer(0.35).timeout
			if not _game.is_inside_tree(): return
			_game._architecture_modules["mobs"].after_damage()
			if _game.player_hp <= 0: break
			continue
		if bool(e.get("intent_elite_weak", false)):
			_game.player_weak = maxi(_game.player_weak, 2)
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Порча элиты: слабость", Color(0.78, 0.55, 0.92))
		elif bool(e.get("intent_elite_poison", false)):
			_game.player_poison += 2
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Ядовитые споры: яд 2", Color(0.5, 0.9, 0.3))
		elif bool(e.get("intent_block", false)):
			var intent_block_gain: int = int(float(int(e.get("block_intent_amount", 4 + _game.floor_num))) * NetSession.block_mult())
			e["block"] = int(e.get("block", 0)) + intent_block_gain
			_game.float_text(_game._enemy_text_pos(e, Vector2(-40, -150)), "+%d БЛОКА" % intent_block_gain, Color("61b7ff"))
		elif bool(e.get("intent_heal", false)): e["hp"] = mini(int(e["hp"]) + 4, int(e["max_hp"]))
		else:
			var atk_base = int(e.get("next", 0))
			var atk = _game._apply_boss_frost_attack_penalty(e, atk_base)
			if atk < atk_base:
				_game.float_text(_game.player_visual.position + Vector2(-50, -175), "Ледяное ослабление: атака босса −25%", Color(0.6, 0.9, 1.0))
			if atk > 0:
				var enemy_attack_visual = e.get("visual")
				if enemy_attack_visual is Node2D and is_instance_valid(enemy_attack_visual):
					var attack_from_x = float(enemy_attack_visual.position.x)
					var attack_dir = -1.0 if _game.player_visual != null and _game.player_visual.position.x < attack_from_x else 1.0
					var attack_tween = _game.create_tween()
					attack_tween.tween_property(enemy_attack_visual, "position:x", attack_from_x + attack_dir * 54.0, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
					attack_tween.tween_property(enemy_attack_visual, "position:x", attack_from_x, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
					if enemy_attack_visual.get_child_count() > 0 and enemy_attack_visual.get_child(0) is Sprite2D:
						var enemy_body_sprite = enemy_attack_visual.get_child(0) as Sprite2D
						enemy_body_sprite.modulate = Color("ffaaaa")
						var enemy_flash = _game.create_tween()
						enemy_flash.tween_property(enemy_body_sprite, "modulate", Color.WHITE, 0.22)
					await attack_tween.finished
				var block_total: int = _game.player_block
				var absorbed_block = mini(block_total, atk)
				var dmg = maxi(0, atk - block_total)
				# V80: блок тратится ровно на поглощённый урон — остаток держит следующие удары.
				# Раньше первый же удар обнулял весь блок, и билд «Страж» не имел смысла.
				_game.player_block = maxi(0, block_total - absorbed_block)
				var effective_dodge = clampf(_game.player_dodge + _game._equipment_bonus("dodge"), 0.0, 0.80)
				var striker := e.get("visual") as Node2D
				if is_instance_valid(striker) and is_instance_valid(_game.player_visual):
					var echo := preload("res://scripts/ember_cast.gd").new()
					_game.add_child(echo)
					var mark := str(e.get("mutation_type",""))
					var sigil := str({"burn":"fire","frost":"ice","weak":"curse","vuln":"blood","poison":"poison"}.get(mark,"strength" if e.get("is_boss",false) else "hit"))
					echo.launch(striker.global_position-Vector2(0,108),_game.player_visual.global_position-Vector2(0,115),sigil)
				var attack_dodged: bool = false
				if effective_dodge > 0.0 and randf() < effective_dodge:
					dmg = 0
					attack_dodged = true
				if _game.player_damage_cap > 0: dmg = mini(dmg, _game.player_damage_cap)
				if _game.player_vuln > 0: dmg = int(dmg * 1.5)
				var effective_thorns = _game.player_thorns + int(_game._equipment_bonus("thorns"))
				# Шипы бьют в ответ по КАЖДОЙ атаке, дошедшей до героя (в том числе погашенной блоком).
				# Раньше они работали только при dmg > 0, то есть когда блок пробит.
				if effective_thorns > 0 and not attack_dodged:
					e["hp"] = int(e["hp"]) - effective_thorns
					_game.float_text(_game._enemy_text_pos(e, Vector2(-40, -95)), "Шипы -%d" % effective_thorns, Color(0.55, 0.95, 0.45))
					var thorn_vis = e.get("visual")
					if thorn_vis is Node2D and is_instance_valid(thorn_vis):
						_game.flash(thorn_vis, 1.0)
					if int(e["hp"]) <= 0:
						e["hp"] = 0
						_game.enemies[idx] = e
						_game._architecture_modules["mobs"].after_damage()
				if absorbed_block > 0 and _game.player_block_damage > 0 and int(e["hp"]) > 0:
					e["hp"] = int(e["hp"]) - _game.player_block_damage
					_game.float_text(_game._enemy_text_pos(e, Vector2(-40, -120)), "Ответ -%d" % _game.player_block_damage, Color(1.0, 0.62, 0.35))
				if dmg > 0:
					_game.player_hp -= dmg
					_game.total_floor_damage += dmg
					_game._architecture_modules["heritage"].stat("dmg_taken", dmg)
					_game.floor_no_damage = false
					_game.play_sfx(_game.sfx_hurt)
					_game._set_runi_animation("hurt")
					_game.flash(_game.player_visual, -1.0, false)
					_game.shake(10.0)
					_game.float_text(_game.player_visual.position + Vector2(-50, -150), "-%d" % dmg, Color(1, 0.4, 0.4))

					# Применение эффекта мутации
					if e.get("mutated", false):
						match str(e.get("mutation_type", "")):
							"poison": _game.player_poison += 3; _game.float_text(_game.player_visual.position + Vector2(-50, -120), "Отравлен!", Color(0.5, 0.9, 0.3))
							"burn": _game.player_burn += 3; _game.float_text(_game.player_visual.position + Vector2(-50, -120), "Горит!", Color(1, 0.6, 0.2))
							"weak": _game.player_weak = 2; _game.float_text(_game.player_visual.position + Vector2(-50, -120), "Слабость!", Color(0.8, 0.8, 0.3))
							"vuln": _game.player_vuln = 2; _game.float_text(_game.player_visual.position + Vector2(-50, -120), "Уязвим!", Color(0.9, 0.5, 0.5))
							"frost": _game._apply_freeze_to_player()

				elif _game.player_block == 0: _game.float_text(_game.player_visual.position + Vector2(-50, -150), "Блок!", Color(0.6, 0.8, 1))
				_game._architecture_modules["mobs"].post_attack(e)
			e["block"] = 0
		_game.enemies[idx] = e
		# Заморозка: за всю фазу врагов герой не теряет больше потолка «ледяного панциря».
		if _freeze_hp_floor > 0 and _game.player_freeze_skip_turn_pending and int(_game.player_hp) < _freeze_hp_floor:
			_game.player_hp = _freeze_hp_floor
		# Смерть/срабатывание воскрешения обрабатывается до следующего врага.
		if _game.player_hp <= 0:
			break
	if _game.player_hp <= 0:
		var revived = _game._try_race_crown_survival()
		if not revived: revived = _game._try_relic_revive()
		if not revived: _game.game_over(); return
	_freeze_hp_floor = -1
	_game._tick_freeze_resistance_timers()
	_game._architecture_modules["mobs"].finish_enemy_phase()
	_game._architecture_modules["mobs"].after_damage()
	if _game._all_enemies_dead(): _game.update_ui(); _game.busy = false; _game.win_floor(); return
	# V80: неиспользованный блок сгорает после хода врагов; карты «Бастион» сохраняют его.
	var keep_synergy = _game._architecture_modules.get("synergy")
	var kept_block: int = keep_synergy.block_to_keep() if keep_synergy != null else 0
	_game.player_block = kept_block
	await _game.get_tree().create_timer(0.3).timeout
	if not _game.is_inside_tree(): return
	_game.start_turn()
func intent_text() -> String:
	if not _game.enemies.is_empty(): return _game._intent_text_single(_game.enemies[0])
	return "—"
# ============================ ЗВУК ============================
