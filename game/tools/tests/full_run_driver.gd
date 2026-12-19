extends RefCounted

var _tree: SceneTree
var _game: Variant
var _coop := false
var _net: Node
var _node_counts: Dictionary = {}
var _shop_attempted_floors: Dictionary = {}
var _combats := 0
var _turns := 0
var _cards_played := 0
var _last_floor := 1
var _last_progress_frame := 0

func configure(tree: SceneTree, game: Variant, coop: bool = false) -> void:
	_tree = tree
	_game = game
	_coop = coop
	_net = tree.root.get_node_or_null("NetSession")
	_node_counts = {}
	_shop_attempted_floors = {}
	_combats = 0
	_turns = 0
	_cards_played = 0
	_last_floor = int(game.floor_num)

func _frames(count: int = 1) -> void:
	for _i in range(count):
		await _tree.process_frame

func _battle_turn() -> int:
	var hall: Variant = _game._architecture_modules.get("hall")
	if hall == null:
		return -1
	var battle_state: Variant = hall.get("_battle")
	if battle_state is Dictionary:
		return int(battle_state.get("turn", 0))
	return -1

func _collect_visible_text(node: Node) -> String:
	var collected := ""
	if node is Button:
		collected += " " + str(node.text)
	elif node is Label:
		collected += " " + str(node.text)
	for child in node.get_children():
		collected += " " + _collect_visible_text(child)
	return collected

func _find_button(node: Node, terms: Array[String]) -> BaseButton:
	if node is BaseButton and not node.disabled and node.is_visible_in_tree():
		var label := str(node.name) + _collect_visible_text(node)
		for term in terms:
			if label.to_lower().contains(term.to_lower()):
				return node
	for child in node.get_children():
		var found := _find_button(child, terms)
		if found != null:
			return found
	return null

func _first_button(node: Node) -> BaseButton:
	if node is BaseButton and not node.disabled and node.is_visible_in_tree():
		return node
	for child in node.get_children():
		var found := _first_button(child)
		if found != null:
			return found
	return null


func _find_affordable_shop_purchase(node: Node) -> BaseButton:
	if node is BaseButton and not node.disabled and node.is_visible_in_tree():
		var price := -1
		var tooltip := str(node.tooltip_text)
		var price_marker := tooltip.find("Цена:")
		if price_marker >= 0:
			var price_text := tooltip.substr(price_marker + 5).strip_edges()
			price = price_text.split(" ", false)[0].to_int()
		elif str(node.name).begins_with("ShopPotionBuy") and node is Button:
			price = str(node.text).strip_edges().split(" ", false)[0].to_int()
		if price > 0 and int(_game.gold) >= price:
			return node
	for child in node.get_children():
		var found := _find_affordable_shop_purchase(child)
		if found != null:
			return found
	return null

func _find_escape_overlay(node: Node) -> Control:
	if node is Control and node.has_meta("escape_action") and node.is_visible_in_tree():
		return node
	for child in node.get_children():
		var found := _find_escape_overlay(child)
		if found != null:
			return found
	return null

func _press(btn: BaseButton) -> bool:
	if btn == null or btn.disabled or not btn.is_visible_in_tree():
		return false
	btn.pressed.emit()
	await _frames(3)
	return true

func _handle_modal() -> bool:
	var overlay: Node = null
	if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer):
		overlay = _game.relic_discovery_layer
	elif is_instance_valid(_game.settings_panel) and not _game.settings_panel.is_queued_for_deletion():
		overlay = _game.settings_panel
	else:
		overlay = _find_escape_overlay(_game)
	if overlay == null:
		return false

	var modal_name := str(overlay.name)
	var button: BaseButton = null
	if modal_name == "BossInstantRewardModal":
		button = _find_button(overlay, ["ЖИЗНЕННАЯ СИЛА"])
	elif modal_name == "BiomeTransitionModal":
		button = _find_button(overlay, ["ДАЛЬШЕ"])
	elif modal_name == "EquipmentChestRewardModal":
		# Take a real equipment reward after its entrance animation finishes.
		for _i in range(180):
			button = _first_button(overlay)
			if button != null:
				break
			await _tree.process_frame
	elif modal_name == "BossDialogueModal" or modal_name.to_lower().contains("bossdialogue"):
		button = _find_button(overlay, ["В БОЙ"])
	elif modal_name == "RelicDiscoveryLayer" or overlay == _game.relic_discovery_layer:
		button = _find_button(overlay, ["ПРИНЯТЬ РЕЛИКВИЮ"])
	elif modal_name == "BattleRewardModal" or modal_name == "EliteRelicChoiceModal" or modal_name == "BossRelicChoiceModal":
		# Take a real card/relic pick. The optional Skip button is appended last.
		button = _first_button(overlay)
	elif modal_name == "ReadableEventDialogueOverlay":
		# Resolve an event choice rather than always escaping the encounter.
		button = _first_button(overlay)
	elif modal_name == "ShopModal":
		var shop_floor := str(_game.floor_num)
		if not bool(_shop_attempted_floors.get(shop_floor, false)):
			_shop_attempted_floors[shop_floor] = true
			button = _find_affordable_shop_purchase(overlay)
		if button == null:
			button = _find_button(overlay, ["УЙТИ", "ВЫЙТИ", "ПОКИНУТЬ ЛАВКУ"])
	else:
		button = _find_button(overlay, ["ПРОПУСТИТЬ", "ПРОДОЛЖИТЬ", "В БОЙ", "ПОКИНУТЬ ПРИВАЛ"])

	if button != null:
		return await _press(button)

	# Prefer the real campfire rest action, not the escape shortcut.
	button = _find_button(overlay, ["ОТДОХНУТЬ"])
	if button != null:
		return await _press(button)
	button = _find_button(overlay, ["ПОКИНУТЬ ПРИВАЛ"])
	if button != null:
		return await _press(button)

	var escape_value: Variant = overlay.get_meta("escape_action", Callable())
	if escape_value is Callable and escape_value.is_valid():
		escape_value.call()
		await _frames(4)
		return true

	# A chest can expose a card-like Button without a text caption.
	if modal_name == "EquipmentChestRewardModal":
		button = _first_button(overlay)
		if button != null:
			return await _press(button)
	# Shared co-op events and less common room modals may have no Escape callback.
	# Select a real available option instead of silently skipping the encounter.
	button = _first_button(overlay)
	if button != null:
		return await _press(button)
	return false

func _in_battle() -> bool:
	if _game.enemies.is_empty():
		return false
	if _game.run_finished:
		return false
	return _game.hand_box != null and is_instance_valid(_game.hand_box) and _game.hand_box.visible

func _best_card_index() -> int:
	var best_index := -1
	var best_score := -999999.0
	for i in range(_game.hand.size()):
		var card_name := str(_game.hand[i])
		var info: Dictionary = _game.card_info(card_name)
		var synergy_mod: Variant = _game._architecture_modules.get("synergy")
		if synergy_mod != null:
			info = synergy_mod.scaled_info(info)
		if info.is_empty() or bool(info.get("curse", false)) or bool(info.get("unplayable", false)):
			continue
		# These cards await the player's discard-selection modal inside play_card().
		# Keep the autonomous full-run driver from deadlocking inside that UI coroutine.
		if int(info.get("discard", 0)) > 0:
			continue
		var cost := int(info.get("cost", 0))
		if _game.all_cards_free or _game.next_card_free or (_game.player_crown_first_card_free and not _game.race_crown_card_used):
			cost = 0
		if cost > int(_game.energy):
			continue
		var score := float(info.get("dmg", 0)) * 2.4
		score += float(info.get("block", 0)) * 1.15
		score += float(info.get("heal", 0)) * 1.7
		score += float(info.get("poison", 0)) * 1.35
		score += float(info.get("burn", 0)) * 1.25
		score += float(info.get("bleed", 0)) * 1.2
		score += float(info.get("weak", 0)) * 1.4
		score += float(info.get("draw", 0)) * 1.2
		score -= float(cost) * 0.12
		if bool(info.get("multi", false)):
			score += 1.0
		if score > best_score:
			best_score = score
			best_index = i
	return best_index

func _weakest_enemy_index() -> int:
	var best := -1
	var hp := 2147483647
	for i in range(_game.enemies.size()):
		var enemy: Dictionary = _game.enemies[i]
		var current := int(enemy.get("hp", 0))
		if current > 0 and current < hp:
			hp = current
			best = i
	return maxi(0, best)

func _is_local_ghost() -> bool:
	if not _coop or _net == null:
		return false
	var battle: Variant = _net.battle()
	if battle == null:
		return false
	return bool(battle.get("_dead_local"))

func _drive_battle() -> Dictionary:
	_combats += 1
	var initial_floor := int(_game.floor_num)
	var combat_turns := 0
	var idle := 0
	while combat_turns < 36:
		if _game.run_finished:
			print("FULL_RUN_COMBAT_END floor=%d outcome=run_finished hp=%d" % [initial_floor, int(_game.player_hp)])
			return {"ok": true, "combat": _combats, "outcome": "run_finished"}
		if _game._all_enemies_dead():
			await _frames(4)
			print("FULL_RUN_COMBAT_END floor=%d outcome=victory turns=%d hp=%d" % [initial_floor, combat_turns, int(_game.player_hp)])
			return {"ok": true, "combat": _combats, "turns": combat_turns, "outcome": "victory"}
		if _is_local_ghost():
			var wait_floor := int(_game.floor_num)
			for _i in range(1800):
				if _game.run_finished or int(_game.floor_num) != wait_floor or not _is_local_ghost():
					break
				await _tree.process_frame
			if _game.run_finished or int(_game.floor_num) != wait_floor:
				return {"ok": true, "combat": _combats, "turns": combat_turns, "outcome": "partner_carried"}
			if _is_local_ghost():
				return {"ok": false, "error": "ghost player was not released after co-op battle"}
		if _game.busy:
			idle += 1
			await _tree.process_frame
			if idle > 1200:
				return {"ok": false, "error": "combat stayed busy for too long", "floor": initial_floor}
			continue
		idle = 0
		var played_this_turn := 0
		while played_this_turn < 8 and not _game.busy and not _game._all_enemies_dead():
			var idx := _best_card_index()
			if idx < 0:
				break
			var before_size := _game.hand.size()
			await _game.play_card(idx, _weakest_enemy_index())
			played_this_turn += 1
			_cards_played += 1
			await _frames(2)
			if _game.run_finished or _game._all_enemies_dead():
				break
			if _game.hand.size() >= before_size and int(_game.energy) <= 0:
				break
		if _game.run_finished or _game._all_enemies_dead():
			continue
		var old_turn := _battle_turn()
		if _coop:
			_game._on_end_turn()
		else:
			await _game._on_end_turn()
		combat_turns += 1
		_turns += 1
		if _coop:
			var advanced := false
			for _i in range(2400):
				await _tree.process_frame
				if _game.run_finished or _game._all_enemies_dead():
					advanced = true
					break
				if not _game.busy and _battle_turn() > old_turn:
					advanced = true
					break
			if not advanced:
				return {"ok": false, "error": "co-op end-turn handshake did not advance", "turn": old_turn, "floor": initial_floor}
		else:
			for _i in range(2400):
				await _tree.process_frame
				if _game.run_finished or _game._all_enemies_dead():
					break
				if not _game.busy and (_battle_turn() > old_turn or old_turn < 0):
					break
			if _game.busy and not _game.run_finished:
				return {"ok": false, "error": "solo end-turn did not finish", "turn": old_turn, "floor": initial_floor}
		if _game.player_hp <= 0 and not _game.run_finished and not _coop:
			for _i in range(120):
				await _tree.process_frame
				if _game.run_finished:
					break
	if _game._all_enemies_dead():
		return {"ok": true, "combat": _combats, "turns": combat_turns, "outcome": "victory"}
	return {"ok": false, "error": "combat exceeded 36 turns", "floor": initial_floor, "hp": int(_game.player_hp), "enemies": _game.enemies}

func _travel_next() -> Dictionary:
	var tier := clampi(int(_game.floor_in_biome()) - 1, 0, 9)
	var kind := "boss"
	var idx := 0
	var target: Vector2
	if tier >= 9:
		target = _game._map_boss_pos()
	else:
		var tiers: Array = _game.biome_map.get("tiers", [])
		if tier >= tiers.size():
			return {"ok": false, "error": "map tier missing", "tier": tier, "floor": int(_game.floor_num)}
		var nodes: Array = tiers[tier]
		idx = -1
		for i in range(nodes.size()):
			if _game._map_node_available(tier, i, tier):
				idx = i
				break
		if idx < 0:
			return {"ok": false, "error": "no reachable map node", "tier": tier, "nodes": nodes, "taken": _game.map_taken}
		kind = str(nodes[idx])
		target = _game._map_node_pos(tier, idx)
	var old_floor := int(_game.floor_num)
	print("FULL_RUN_ROUTE floor=%d kind=%s tier=%d index=%d hp=%d gold=%d" % [old_floor, kind, tier, idx, int(_game.player_hp), int(_game.gold)])
	_game._travel_to(kind, target, null, tier, idx)
	_node_counts[kind] = int(_node_counts.get(kind, 0)) + 1
	var arrived := false
	for _i in range(2400):
		await _tree.process_frame
		if _game.run_finished:
			return {"ok": true, "kind": kind, "floor": old_floor, "outcome": "run_finished"}
		var has_overlay := is_instance_valid(_game.settings_panel) and not _game.settings_panel.is_queued_for_deletion()
		if not has_overlay:
			has_overlay = _find_escape_overlay(_game) != null
		if not _game._traveling and _game.map_layer == null and (not _game.enemies.is_empty() or has_overlay):
			arrived = true
			break
	if not arrived:
		return {"ok": false, "error": "map travel timed out", "kind": kind, "tier": tier, "index": idx, "floor": old_floor, "traveling": bool(_game._traveling), "map": _game.map_layer != null}
	if kind in ["battle", "elite", "boss"]:
		var battle_ready := false
		for _i in range(1200):
			await _tree.process_frame
			if _game.run_finished or (not _game.enemies.is_empty() and not _game.hand.is_empty() and not _game.busy):
				battle_ready = true
				break
			if is_instance_valid(_game.settings_panel):
				var name := str(_game.settings_panel.name)
				if name.contains("BossDialogue"):
					break
		if not battle_ready and kind != "boss":
			return {"ok": false, "error": "battle failed to deal initial hand", "floor": old_floor, "kind": kind}
	return {"ok": true, "kind": kind, "floor": old_floor, "tier": tier, "index": idx}

func _verify_ending_comic() -> Dictionary:
	var comic: Variant = _game.ending_comic_layer
	if comic == null or not is_instance_valid(comic):
		return {"ok": false, "error": "terminal state did not create an ending comic"}
	var story: Variant = _game._architecture_modules.get("story")
	if story == null or not story.has_method("_ending_pages"):
		return {"ok": false, "error": "ending page resolver is unavailable"}
	var ending_id := str(_game.ending_comic_id)
	var pages: Array = story._ending_pages(ending_id)
	if pages.is_empty():
		return {"ok": false, "error": "ending comic has no pages", "ending_id": ending_id}
	for page_index in range(pages.size()):
		if int(_game.ending_comic_page) != page_index:
			return {"ok": false, "error": "ending comic page index did not advance", "expected": page_index, "actual": int(_game.ending_comic_page)}
		if page_index < pages.size() - 1:
			var next_button := _find_button(comic, ["ДАЛЕЕ"])
			if next_button == null:
				return {"ok": false, "error": "ending comic next button is missing", "page": page_index + 1}
			if not await _press(next_button):
				return {"ok": false, "error": "ending comic next button did not respond", "page": page_index + 1}
		else:
			var menu_button := _find_button(comic, ["ГЛАВНОЕ МЕНЮ"])
			if menu_button == null:
				return {"ok": false, "error": "ending comic final menu button is missing"}
	return {"ok": true, "ending_id": ending_id, "pages": pages.size()}

func run_to_terminal(max_steps: int = 280) -> Dictionary:
	var idle := 0
	for step in range(max_steps):
		if not is_instance_valid(_game) or not _game.is_inside_tree():
			return {"ok": false, "error": "game scene was freed before run ended", "step": step}
		if _game.run_finished:
			var ending := int(_game.floor_num) > int(_game.MAX_FLOORS)
			var comic_result: Dictionary = await _verify_ending_comic()
			if not bool(comic_result.get("ok", false)):
				return comic_result
			var terminal_result: Dictionary = _report(ending, "ending" if ending else "game_over")
			terminal_result["ending_comic"] = comic_result
			return terminal_result
		if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer):
			if not await _handle_modal():
				return {"ok": false, "error": "relic discovery modal has no working accept action", "floor": int(_game.floor_num)}
			idle = 0
			continue
		if is_instance_valid(_game.settings_panel) and not _game.settings_panel.is_queued_for_deletion():
			if not await _handle_modal():
				return {"ok": false, "error": "modal could not be resolved", "modal": str(_game.settings_panel.name), "floor": int(_game.floor_num)}
			idle = 0
			continue
		if _coop and _is_local_ghost():
			var ghost_floor := int(_game.floor_num)
			var released := false
			for _i in range(3600):
				if _game.run_finished or int(_game.floor_num) != ghost_floor or not _is_local_ghost():
					released = true
					break
				await _tree.process_frame
			if not released and _is_local_ghost():
				return {"ok": false, "error": "co-op ghost waited too long for partner progress", "floor": ghost_floor}
			idle = 0
			continue
		var escape_overlay := _find_escape_overlay(_game)
		if escape_overlay != null and _game.map_layer == null and not _in_battle():
			if not await _handle_modal():
				return {"ok": false, "error": "room overlay has no supported action", "modal": str(escape_overlay.name), "floor": int(_game.floor_num)}
			idle = 0
			continue
		if _in_battle():
			var battle_result: Dictionary = await _drive_battle()
			if not bool(battle_result.get("ok", false)):
				return battle_result
			idle = 0
			continue
		if is_instance_valid(_game.map_layer) and not _game._traveling:
			var map_result: Dictionary = await _travel_next()
			if not bool(map_result.get("ok", false)):
				return map_result
			idle = 0
			continue
		await _tree.process_frame
		idle += 1
		if idle > 2400:
			return {"ok": false, "error": "run stopped progressing", "floor": int(_game.floor_num), "hp": int(_game.player_hp), "map": _game.map_layer != null, "traveling": bool(_game._traveling), "busy": bool(_game.busy)}
	return {"ok": false, "error": "run exceeded node/action budget", "floor": int(_game.floor_num), "steps": max_steps}

func _report(ending: bool, outcome: String) -> Dictionary:
	return {
		"ok": true,
		"outcome": outcome,
		"ending": ending,
		"floor": int(_game.floor_num) - 1,
		"terminal_floor": 100 if ending else int(_game.floor_num),
		"current_floor": int(_game.floor_num),
		"hp": int(_game.player_hp),
		"hp_max": int(_game.player_max_hp),
		"gold": int(_game.gold),
		"race": str(_game.player_race),
		"combats": _combats,
		"turns": _turns,
		"cards_played": _cards_played,
		"deck_size": _game.deck.size(),
		"relics": _game.relics.size(),
		"equipment": _game.equipment.size(),
		"companions": _game.companions.size(),
		"bosses_killed": int(_game.quest_counters.get("boss_kills", 0)),
		"shop_purchases": int(_game.quest_counters.get("purchases", 0)),
		"node_counts": _node_counts.duplicate(true),
		"quest_counters": _game.quest_counters.duplicate(true)
	}
