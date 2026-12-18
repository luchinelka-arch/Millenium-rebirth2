extends "res://scripts/core/game_module_base.gd"

## Extracted map generation responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _map_add_edge_pair(pairs: Array, source_i: int, dest_i: int) -> void:
	for pair in pairs:
		if int(pair[0]) == source_i and int(pair[1]) == dest_i:
			return
	pairs.append([source_i, dest_i])

func _map_edge_pair_crosses(pairs: Array, source_i: int, dest_i: int) -> bool:
	for pair in pairs:
		var other_source = int(pair[0])
		var other_dest = int(pair[1])
		if source_i == other_source or dest_i == other_dest:
			continue
		if (source_i < other_source and dest_i > other_dest) or (source_i > other_source and dest_i < other_dest):
			return true
	return false

func _make_sparse_map_edges(tiers: Array, required_taken: Array = [], current_tier: int = 0) -> Array:
	# Нерегулярная сеть: каждое помещение соединено с предыдущим и следующим,
	# ветви расходятся и снова сходятся. Порядок индексов сохраняется слева направо.
	var edges: Array = []
	if tiers.size() != 9:
		return edges
	for node_i in range(tiers[0].size()):
		edges.append([-1, -1, node_i])
	for layer in range(8):
		var source_count: int = tiers[layer].size()
		var dest_count: int = tiers[layer + 1].size()
		var pairs: Array = []
		# Сохраняем уже завершённые переходы при обновлении старого сохранения.
		if layer < current_tier and layer + 1 < required_taken.size():
			var required_source = int(required_taken[layer])
			var required_dest = int(required_taken[layer + 1])
			if required_source >= 0 and required_source < source_count and required_dest >= 0 and required_dest < dest_count:
				_game._map_add_edge_pair(pairs, required_source, required_dest)
		# Монотонная базовая сеть гарантирует вход и выход у каждого узла.
		for source_i in range(source_count):
			var mapped_dest = int(round(float(source_i) * float(dest_count - 1) / float(maxi(1, source_count - 1))))
			_game._map_add_edge_pair(pairs, source_i, mapped_dest)
		for dest_i in range(dest_count):
			var mapped_source = int(round(float(dest_i) * float(source_count - 1) / float(maxi(1, dest_count - 1))))
			_game._map_add_edge_pair(pairs, mapped_source, dest_i)
		# Добавляем 1–2 дополнительных ответвления без пересечений.
		var outgoing_counts: Array[int] = []
		var incoming_counts: Array[int] = []
		for _i in range(source_count): outgoing_counts.append(0)
		for _i in range(dest_count): incoming_counts.append(0)
		for pair in pairs:
			outgoing_counts[int(pair[0])] += 1
			incoming_counts[int(pair[1])] += 1
		var candidates: Array = []
		for source_i in range(source_count):
			if outgoing_counts[source_i] >= 2:
				continue
			for dest_i in range(dest_count):
				if incoming_counts[dest_i] >= 2:
					continue
				var exists = false
				for pair in pairs:
					if int(pair[0]) == source_i and int(pair[1]) == dest_i:
						exists = true
						break
				if exists or _game._map_edge_pair_crosses(pairs, source_i, dest_i):
					continue
				candidates.append([source_i, dest_i])
		candidates.shuffle()
		var branch_targets = 1
		var branch_count = 0
		for candidate in candidates:
			if branch_count >= branch_targets:
				break
			var candidate_source = int(candidate[0])
			var candidate_dest = int(candidate[1])
			if outgoing_counts[candidate_source] >= 2 or incoming_counts[candidate_dest] >= 2:
				continue
			if _game._map_edge_pair_crosses(pairs, candidate_source, candidate_dest):
				continue
			_game._map_add_edge_pair(pairs, candidate_source, candidate_dest)
			outgoing_counts[candidate_source] += 1
			incoming_counts[candidate_dest] += 1
			branch_count += 1
		for pair in pairs:
			edges.append([layer, int(pair[0]), int(pair[1])])
	for source_i in range(tiers[8].size()):
		edges.append([8, source_i, 0])
	return edges

func _default_biome_map_tiers() -> Array:
	return [
		["battle", "event", "chest", "shop"],
		["shop", "battle", "event"],
		["elite", "event", "chest", "battle"],
		["fire", "battle", "event"],
		["shop", "elite", "battle"],
		["battle", "chest", "event", "fire"],
		["elite", "event", "battle"],
		["shop", "battle", "event"],
		["fire"]
	]

func _map_floor_type_pool(tier: int, elites_already: int) -> Array:
	var pool: Array = ["battle", "event", "chest", "shop", "fire"]
	if tier >= 2 and tier <= 6 and elites_already < 3:
		pool.append("elite")
	if tier >= 7:
		pool.erase("chest")
	if tier >= 8:
		return ["fire"]
	return pool

func _map_pick_weighted_kind(pool: Array, tier: int) -> String:
	var candidates: Array = []
	var weights: Array[int] = []
	for value in pool:
		var kind = str(value)
		var weight = 1
		match kind:
			"battle": weight = 34
			"event": weight = 23
			"chest": weight = 17
			"shop": weight = 11 if tier >= 1 and tier <= 6 else 5
			"fire": weight = 10 if tier >= 1 and tier <= 6 else 6
			"elite": weight = 8
		candidates.append(kind)
		weights.append(weight)
	var total = 0
	for weight in weights: total += weight
	if candidates.is_empty(): return "battle"
	var roll = randi_range(1, maxi(1, total))
	for i in range(candidates.size()):
		roll -= weights[i]
		if roll <= 0:
			return str(candidates[i])
	return str(candidates.back())

func _map_generate_layout(tiers: Array) -> Dictionary:
	# Four broad route lanes are visible immediately, but the rooms drift
	# between them so the map feels like a branching expedition, not columns.
	var layout_x: Array = []
	var layout_y: Array = []
	for tier_i in range(tiers.size()):
		var count: int = tiers[tier_i].size()
		var base: Array[float] = []
		match count:
			1: base = [0.50]
			2: base = [0.30, 0.70]
			3: base = [0.18, 0.50, 0.82]
			4: base = [0.085, 0.355, 0.645, 0.915]
			_: base = [0.18, 0.50, 0.82]
		var row_x: Array = []
		var row_y: Array = []
		for node_i in range(count):
			# Each floor drifts slightly across the parchment. Ordering and a
			# 0.13 minimum gap remain invariant, so real graph edges never cross.
			var drift = sin(float(tier_i) * 0.91 + float(node_i) * 1.63) * (0.055 if count >= 4 else 0.066)
			var jitter_range = 0.014 if count >= 4 else 0.020
			var x_value = clampf(base[node_i] + drift + randf_range(-jitter_range, jitter_range), 0.045, 0.955)
			if node_i > 0:
				x_value = maxf(x_value, float(row_x[node_i - 1]) + 0.13)
			row_x.append(minf(x_value, 0.955))
			var y_jitter = randf_range(-0.006, 0.006) if tier_i > 0 and tier_i < 8 else 0.0
			row_y.append(y_jitter)
		layout_x.append(row_x)
		layout_y.append(row_y)
	return {"layout_x": layout_x, "layout_y": layout_y}

func _validate_map_layout(tiers: Array, layout_x: Array, layout_y: Array) -> bool:
	if tiers.size() != 9 or layout_x.size() != 9 or layout_y.size() != 9:
		return false
	for tier_i in range(9):
		if not (layout_x[tier_i] is Array) or not (layout_y[tier_i] is Array):
			return false
		if layout_x[tier_i].size() != tiers[tier_i].size() or layout_y[tier_i].size() != tiers[tier_i].size():
			return false
		var previous_x = -1.0
		for x_value in layout_x[tier_i]:
			var x = float(x_value)
			if x < 0.035 or x > 0.965 or (previous_x >= 0.0 and x - previous_x < 0.12):
				return false
			previous_x = x
		for y_value in layout_y[tier_i]:
			if absf(float(y_value)) > 0.008:
				return false
	return true

func _generate_map_tiers_from_prefix(prefix: Array = []) -> Array:
	var tiers: Array = prefix.duplicate(true)
	var elites_used = 0
	for old_tier in tiers:
		for old_kind in old_tier:
			if str(old_kind) == "elite": elites_used += 1
	var previous_count: int = int(tiers[-1].size()) if not tiers.is_empty() else 0
	while tiers.size() < 9:
		var tier = tiers.size()
		if tier == 8:
			tiers.append(["fire"])
			continue
		var count = 4 if tier == 0 and prefix.is_empty() else 3
		if tier > 0:
			var count_pool: Array[int] = [2, 3, 3, 4, 4]
			if previous_count == 4: count_pool = [3, 3, 3, 4, 4]
			elif previous_count == 2: count_pool = [3, 3, 4, 4]
			count = count_pool[randi_range(0, count_pool.size() - 1)]
			if tier == 7 and count == 4 and randf() < 0.45:
				count = 3
		var pool: Array = _game._map_floor_type_pool(tier, elites_used)
		if tier > 0 and tiers[-1].has("elite"):
			pool.erase("elite")
		if tier > 0 and tiers[-1].has("fire"):
			pool.erase("fire")
		count = mini(count, pool.size())
		var chosen: Array = []
		if tier == 0 and prefix.is_empty():
			# Four clearly different openings; all four routes remain optional.
			chosen = ["battle", "event", "chest", "shop"]
		else:
			var combat_pool: Array = []
			for option in ["battle", "elite"]:
				if pool.has(option): combat_pool.append(option)
			if not combat_pool.is_empty():
				var combat_kind = _game._map_pick_weighted_kind(combat_pool, tier)
				chosen.append(combat_kind)
				pool.erase(combat_kind)
			var support_pool: Array = []
			for option in ["event", "chest", "shop", "fire"]:
				if pool.has(option): support_pool.append(option)
			if chosen.size() < count and not support_pool.is_empty():
				var support_kind = _game._map_pick_weighted_kind(support_pool, tier)
				chosen.append(support_kind)
				pool.erase(support_kind)
			while chosen.size() < count and not pool.is_empty():
				var selected_kind = _game._map_pick_weighted_kind(pool, tier)
				chosen.append(selected_kind)
				pool.erase(selected_kind)
			while chosen.size() < count:
				chosen.append("battle")
		chosen.shuffle()
		var elite_count = 0
		for kind in chosen:
			if str(kind) == "elite": elite_count += 1
		elites_used += elite_count
		previous_count = chosen.size()
		tiers.append(chosen)
	return tiers

func _validate_map_tiers_legacy_v7(tiers: Array) -> bool:
	if tiers.size() != 9 or not (tiers[0] is Array) or tiers[0].size() != 3:
		return false
	var elite_total = 0
	for tier_i in range(9):
		if not (tiers[tier_i] is Array) or tiers[tier_i].is_empty(): return false
		if tier_i == 8:
			if tiers[tier_i] != ["fire"]: return false
		elif tier_i == 0:
			if tiers[tier_i].size() != 3: return false
		elif tiers[tier_i].size() < 2 or tiers[tier_i].size() > 4:
			return false
		for kind in tiers[tier_i]:
			var type_name = str(kind)
			if type_name == "elite": elite_total += 1
			if not ["battle", "elite", "chest", "fire", "shop", "event"].has(type_name): return false
			if tier_i >= 7 and type_name == "chest": return false
			if tier_i >= 8 and type_name == "shop": return false
	return elite_total <= 3

func _validate_map_tiers(tiers: Array) -> bool:
	if tiers.size() != 9 or not (tiers[0] is Array) or tiers[0].size() != 4:
		return false
	var elite_total = 0
	for tier_i in range(9):
		if not (tiers[tier_i] is Array) or tiers[tier_i].is_empty():
			return false
		if tier_i == 8:
			if tiers[tier_i] != ["fire"]: return false
		elif tier_i == 0:
			if tiers[tier_i].size() != 4: return false
		elif tiers[tier_i].size() < 2 or tiers[tier_i].size() > 4:
			return false
		for kind in tiers[tier_i]:
			var type_name = str(kind)
			if type_name == "elite": elite_total += 1
			if not ["battle", "elite", "chest", "fire", "shop", "event"].has(type_name): return false
			if tier_i >= 7 and type_name == "chest": return false
			if tier_i >= 8 and type_name == "shop": return false
	return elite_total <= 3

func _validate_map_edges(tiers: Array, edges: Array) -> bool:
	if tiers.size() != 9 or edges.is_empty(): return false
	var incoming_counts: Array = []
	var outgoing_counts: Array = []
	var layer_pairs: Array = []
	for layer in range(9):
		incoming_counts.append([])
		outgoing_counts.append([])
		for _node in range(tiers[layer].size()):
			incoming_counts[layer].append(0)
			outgoing_counts[layer].append(0)
	for layer in range(8): layer_pairs.append([])
	var start_reached: Array = []
	for _node in range(tiers[0].size()): start_reached.append(false)
	var boss_reachable = false
	var unique_edges: Dictionary = {}
	for edge in edges:
		if not (edge is Array) or edge.size() < 3: return false
		var layer = int(edge[0])
		var source_i = int(edge[1])
		var dest_i = int(edge[2])
		var edge_key = "%d:%d:%d" % [layer, source_i, dest_i]
		if unique_edges.has(edge_key): return false
		unique_edges[edge_key] = true
		if layer == -1:
			if source_i != -1 or dest_i < 0 or dest_i >= tiers[0].size(): return false
			start_reached[dest_i] = true
		elif layer == 8:
			if source_i < 0 or source_i >= tiers[8].size() or dest_i != 0: return false
			outgoing_counts[8][source_i] += 1
			boss_reachable = true
		else:
			if layer < 0 or layer >= 8: return false
			if source_i < 0 or source_i >= tiers[layer].size() or dest_i < 0 or dest_i >= tiers[layer + 1].size(): return false
			outgoing_counts[layer][source_i] += 1
			incoming_counts[layer + 1][dest_i] += 1
			layer_pairs[layer].append([source_i, dest_i])
	for layer in range(8):
		var pairs: Array = layer_pairs[layer]
		for a in range(pairs.size()):
			for b in range(a + 1, pairs.size()):
				var sa = int(pairs[a][0]); var da := int(pairs[a][1])
				var sb = int(pairs[b][0]); var db := int(pairs[b][1])
				if sa != sb and da != db and ((sa < sb and da > db) or (sa > sb and da < db)):
					return false
	for node_i in range(start_reached.size()):
		if not start_reached[node_i]: return false
	for layer in range(9):
		for node_i in range(tiers[layer].size()):
			if layer > 0 and incoming_counts[layer][node_i] < 1: return false
			if outgoing_counts[layer][node_i] < 1 or outgoing_counts[layer][node_i] > 2: return false
			# The final single campfire is an intentional convergence point before the boss.
			var incoming_limit = 4 if layer == 8 and tiers[layer].size() == 1 else 2
			if layer > 0 and incoming_counts[layer][node_i] > incoming_limit: return false
	return boss_reachable
func _repair_map_edges() -> void:
	if not (_game.biome_map is Dictionary):
		_game._gen_biome_map()
		return
	var old_tiers: Array = _game.biome_map.get("tiers", [])
	while _game.map_taken.size() < 9: _game.map_taken.append(-1)
	if _game.map_taken.size() > 9: _game.map_taken.resize(9)
	var current_tier = clampi(_game.floor_in_biome() - 1, 0, 9)
	var preserve_until = current_tier
	if current_tier < 9 and int(_game.map_taken[current_tier]) >= 0:
		preserve_until = current_tier + 1
	var version = int(_game.biome_map.get("layout_version", 0))
	var valid_current = _game._validate_map_tiers(old_tiers)
	var valid_legacy = version == 7 and _game._validate_map_tiers_legacy_v7(old_tiers)
	var valid_old = valid_current or valid_legacy
	if version < 8 or not valid_old:
		var prefix: Array = []
		if valid_old:
			for i in range(mini(preserve_until, 9)):
				prefix.append(old_tiers[i].duplicate(true))
			# V40.5 started with three openings. Add a fourth without changing
			# the saved index of the room the player already visited.
			if valid_legacy and not prefix.is_empty() and prefix[0].size() == 3:
				for candidate in ["shop", "fire", "event", "chest", "battle"]:
					if not prefix[0].has(candidate):
						prefix[0].append(candidate)
						break
		_game.biome_map["tiers"] = _game._generate_map_tiers_from_prefix(prefix)
		for i in range(preserve_until, 9): _game.map_taken[i] = -1
		var generated_layout = _game._map_generate_layout(_game.biome_map["tiers"])
		_game.biome_map["layout_x"] = generated_layout["layout_x"]
		_game.biome_map["layout_y"] = generated_layout["layout_y"]
	var tiers: Array = _game.biome_map.get("tiers", [])
	if not _game._validate_map_tiers(tiers):
		tiers = _game._default_biome_map_tiers()
		_game.biome_map["tiers"] = tiers
		for i in range(preserve_until, 9): _game.map_taken[i] = -1
	if not _game._validate_map_layout(tiers, _game.biome_map.get("layout_x", []), _game.biome_map.get("layout_y", [])):
		var repaired_layout = _game._map_generate_layout(tiers)
		_game.biome_map["layout_x"] = repaired_layout["layout_x"]
		_game.biome_map["layout_y"] = repaired_layout["layout_y"]
	var saved_edges: Array = _game.biome_map.get("edges", [])
	if version < 8 or not _game._validate_map_edges(tiers, saved_edges):
		_game.biome_map["edges"] = _game._make_sparse_map_edges(tiers, _game.map_taken, current_tier)
	_game.biome_map["layout_version"] = 8
	_game.biome_map["biome"] = _game.biome_index()
	while _game.map_taken.size() < 9: _game.map_taken.append(-1)
	if _game.map_taken.size() > 9: _game.map_taken.resize(9)
	for tier_i in range(9):
		var node_count: int = tiers[tier_i].size()
		var taken_index = int(_game.map_taken[tier_i])
		if tier_i < current_tier or (tier_i == current_tier and taken_index >= 0):
			_game.map_taken[tier_i] = clampi(taken_index, 0, node_count - 1)
		elif taken_index < -1 or taken_index >= node_count:
			_game.map_taken[tier_i] = -1
	if current_tier >= 9:
		_game.map_taken[8] = 0
	if not _game._validate_map_edges(tiers, _game.biome_map["edges"]):
		_game.biome_map["edges"] = _game._make_sparse_map_edges(tiers, _game.map_taken, current_tier)
	_game.save_run_file()

func _recover_blocked_map(cur_tier: int) -> void:
	if _game._traveling or cur_tier < 0 or cur_tier >= 9: return
	_game._traveling = true
	var previous_taken: Array = _game.map_taken.duplicate()
	_game._repair_map_edges()
	while _game.map_taken.size() < 9: _game.map_taken.append(-1)
	if cur_tier > 0:
		var previous_tier = cur_tier - 1
		var previous_count = int(_game.biome_map["tiers"][previous_tier].size())
		var previous_index = int(previous_taken[previous_tier]) if previous_tier < previous_taken.size() else -1
		_game.map_taken[previous_tier] = clampi(previous_index, 0, previous_count - 1)
		_game.biome_map["edges"] = _game._make_sparse_map_edges(_game.biome_map["tiers"], _game.map_taken, cur_tier)
	if not _game._map_has_available_node(cur_tier) and cur_tier > 0:
		_game.map_taken[cur_tier - 1] = 0
		_game.biome_map["edges"] = _game._make_sparse_map_edges(_game.biome_map["tiers"], _game.map_taken, cur_tier)
	_game._traveling = false
	if _game.map_layer and is_instance_valid(_game.map_layer): _game.map_layer.queue_free()
	_game.map_layer = null
	_game.save_run_file()
	_game.show_map()

func _gen_biome_map() -> void:
	var tiers = _game._generate_map_tiers_from_prefix()
	if not _game._validate_map_tiers(tiers):
		tiers = _game._default_biome_map_tiers()
	var edges = _game._make_sparse_map_edges(tiers)
	var layout = _game._map_generate_layout(tiers)
	_game.biome_map = {"biome": _game.biome_index(), "tiers": tiers, "edges": edges, "layout_x": layout["layout_x"], "layout_y": layout["layout_y"], "layout_version": 9}
	_game.biome_map["seven_bridge"] = bool(_game._architecture_modules["hall"].owned("fate_1"))
	_game.map_taken = [-1, -1, -1, -1, -1, -1, -1, -1, -1]
	_game.save_run_file()
