extends "res://scripts/core/game_module_base.gd"

## Extracted map navigation responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _map_display_font_scale() -> float:
	var logical_width = maxf(_game.get_viewport_rect().size.x, 1.0)
	var physical_width = maxf(float(DisplayServer.window_get_size().x), 1.0)
	return clampf(logical_width / physical_width, 1.0, 2.15)

func _map_layout_scale() -> float:
	return sqrt(_game._map_display_font_scale())

func _map_sidebar_width() -> float:
	return clampf(390.0 * _game._map_layout_scale(), 390.0, 520.0)

func _map_graph_rect() -> Rect2:
	# Use more of the parchment horizontally, but keep a clean gutter before
	# the route inspector so room buttons never sit underneath the panel.
	var left = maxf(_game.VW * 0.12, 156.0)
	var side_width = _game._map_sidebar_width()
	var panel_left = _game.VW - side_width - 22.0
	var right = panel_left - 26.0
	return Rect2(Vector2(left, _game.VH * 0.24), Vector2(maxf(420.0, right - left), _game.VH * 0.52))

func _map_node_pos(tier: int, idx: int) -> Vector2:
	if not _game.biome_map.has("tiers") or tier < 0 or tier >= _game.biome_map["tiers"].size():
		return Vector2(_game.VW * 0.49, _game.VH * 0.77)
	var node_count: int = _game.biome_map["tiers"][tier].size()
	var fallback_x = 0.50
	if node_count == 2: fallback_x = [0.285, 0.715][clampi(idx, 0, 1)]
	elif node_count == 3: fallback_x = [0.14, 0.50, 0.86][clampi(idx, 0, 2)]
	elif node_count == 4: fallback_x = [0.08, 0.36, 0.64, 0.92][clampi(idx, 0, 3)]
	var x_fraction = fallback_x
	var layout_x: Array = _game.biome_map.get("layout_x", [])
	if tier < layout_x.size() and idx >= 0 and idx < layout_x[tier].size():
		x_fraction = float(layout_x[tier][idx])
	var graph = _game._map_graph_rect()
	var x = graph.position.x + graph.size.x * x_fraction
	# Nine floors sit fully on the parchment instead of stretching from the
	# castle roof to the lower stone platform. Tighter spacing keeps the whole
	# route visible at 1280x720 without making the room medallions collide.
	var y = _game.VH * 0.740 - float(tier) * _game.VH * 0.0585
	var layout_y: Array = _game.biome_map.get("layout_y", [])
	if tier < layout_y.size() and idx >= 0 and idx < layout_y[tier].size():
		y += _game.VH * float(layout_y[tier][idx])
	return Vector2(x, y)

func _map_start_pos() -> Vector2:
	return Vector2(_game.VW * 0.50, _game.VH * 0.88)

func _map_boss_pos() -> Vector2:
	return Vector2(_game.VW * 0.50, _game.VH * 0.145)

func _map_current_runi_center(cur_tier: int) -> Vector2:
	if cur_tier <= 0:
		return _game._map_start_pos()
	var last_tier = clampi(cur_tier - 1, 0, 8)
	var last_index = int(_game.map_taken[last_tier]) if last_tier < _game.map_taken.size() else -1
	var map_tiers: Array = _game.biome_map.get("tiers", [])
	if last_tier >= map_tiers.size() or not (map_tiers[last_tier] is Array):
		return _game._map_start_pos()
	if last_index < 0 or last_index >= (map_tiers[last_tier] as Array).size():
		return _game._map_start_pos()
	var last_pos = _game._map_node_pos(last_tier, last_index)
	var graph = _game._map_graph_rect()
	var side_offset = -66.0 if last_pos.x > graph.position.x + graph.size.x * 0.50 else 66.0
	return last_pos + Vector2(side_offset, 10.0)

func _map_node_available(t: int, i: int, cur_tier: int) -> bool:
	if t != cur_tier or t < 0 or t >= 9 or not _game.biome_map.has("edges"): return false
	if not _game.biome_map.has("tiers") or t >= _game.biome_map["tiers"].size(): return false
	if i < 0 or i >= _game.biome_map["tiers"][t].size(): return false
	var src_t = cur_tier - 1
	var src_i = -1
	if cur_tier > 0:
		if _game.map_taken.size() < cur_tier: return false
		src_i = int(_game.map_taken[cur_tier - 1])
		if src_i < 0 or src_i >= _game.biome_map["tiers"][cur_tier - 1].size(): return false
	if t in [2,6] and bool(_game.biome_map.get("seven_bridge",false)): return true
	for edge in _game.biome_map["edges"]:
		if edge is Array and edge.size() >= 3 and int(edge[0]) == src_t and int(edge[1]) == src_i and int(edge[2]) == i:
			return true
	return false

func _map_has_available_node(cur_tier: int) -> bool:
	if cur_tier < 0 or cur_tier >= 9: return false
	if not _game.biome_map.has("tiers") or not _game.biome_map.has("edges"): return false
	if cur_tier >= _game.biome_map["tiers"].size(): return false
	for node_i in range(_game.biome_map["tiers"][cur_tier].size()):
		if _game._map_node_available(cur_tier, node_i, cur_tier): return true
	return false

func _travel_to(kind: String, target: Vector2, _runi, tier: int, idx: int) -> void:
	if _game._traveling:
		return
	var cur_tier = clampi(_game.floor_in_biome() - 1, 0, 9)
	if tier < 0 or tier > 9:
		_game._recover_blocked_map(clampi(cur_tier, 0, 8))
		return
	if tier < 9:
		if tier >= _game.biome_map.get("tiers", []).size() or idx < 0 or idx >= _game.biome_map["tiers"][tier].size():
			_game._recover_blocked_map(clampi(cur_tier, 0, 8))
			return
		if not _game._map_node_available(tier, idx, cur_tier):
			_game._show_dialogue("Этот путь пока недоступен. Выбери соединённую точку.", 2.2, Color("f0c879"))
			return
	else:
		if cur_tier < 9:
			_game._show_dialogue("Сначала пройди путь до босса.", 2.2, Color("f0c879"))
			return
	if NetSession.intercept_travel(kind, tier, idx):
		return
	_game._traveling = true
	if tier < 9: _game.map_taken[tier] = idx
	if kind == "elite": _game.map_force_elite = true
	_game.save_run_file()
	if _game.map_layer and is_instance_valid(_game.map_layer):
		for child in _game.map_layer.get_children():
			if child is BaseButton: child.disabled = true
	if _game._map_runi_idle_tween != null and _game._map_runi_idle_tween.is_valid():
		_game._map_runi_idle_tween.kill()
	_game._map_runi_idle_tween = null
	if _game._map_runi_sprite != null and is_instance_valid(_game._map_runi_sprite):
		var sprite = _game._map_runi_sprite
		var base_scale = sprite.scale
		var from_center = sprite.position
		var travel_graph = _game._map_graph_rect()
		var arrival_side = -60.0 if target.x > travel_graph.position.x + travel_graph.size.x * 0.50 else 60.0
		var to_center = target + Vector2(arrival_side, 8.0)
		var route_layer = tier - 1
		var route_source = -1 if route_layer < 0 else int(_game.map_taken[route_layer])
		var sway_key = absi(route_layer * 17 + route_source * 11 + idx * 7) % 7
		var sway = float(sway_key - 3) * 7.0
		var direction = (to_center - from_center).normalized()
		var normal = Vector2(-direction.y, direction.x)
		var p1 = from_center.lerp(to_center, 0.32) + normal * sway * 0.72
		var p2 = from_center.lerp(to_center, 0.70) + normal * sway
		var travel_duration = clampf(from_center.distance_to(to_center) / 610.0, 0.58, 1.02)
		sprite.play("walk")
		var travel_tween = _game.create_tween()
		travel_tween.tween_method(func(progress: float) -> void:
			if sprite == null or not is_instance_valid(sprite): return
			var u = 1.0 - progress
			var center = from_center * (u * u * u) + p1 * (3.0 * u * u * progress) + p2 * (3.0 * u * progress * progress) + to_center * (progress * progress * progress)
			sprite.position = center
			sprite.rotation = sin(progress * PI * 8.0) * 0.045
			sprite.scale = Vector2(base_scale.x * (1.0 + absf(sin(progress * PI * 8.0)) * 0.035), base_scale.y)
		, 0.0, 1.0, travel_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		travel_tween.tween_callback(_game._travel_end.bind(kind))
	else:
		var fallback_tween = _game.create_tween()
		fallback_tween.tween_interval(0.25)
		fallback_tween.tween_callback(_game._travel_end.bind(kind))

func _travel_end(kind: String) -> void:
	_game._traveling = false
	_game.enter_map_node(kind)

func _earn_quest_slot() -> void:
	# Поручения больше не продаются: событие лишь вешает новый бесплатный свиток на доску объявлений.
	var board_mod = _game._architecture_modules.get("quest_board")
	if board_mod == null: return
	var before: int = int(board_mod.offer_count())
	board_mod.add_one_offer()
	if int(board_mod.offer_count()) > before:
		_game._show_dialogue("На доске объявлений появилось новое поручение.", 3.0, Color(1, 0.9, 0.4))

func _add_dashed_map_route(parent: Control, a: Vector2, b: Vector2, color: Color, width: float = 5.0) -> void:
	if a.distance_to(b) <= 1.0: return
	_game._map_route_batch.append({"from": a, "to": b, "color": color, "width": width})
func _map_kind_title(kind: String) -> String:
	match kind:
		"battle": return "Обычный бой"
		"elite": return "Элитный противник"
		"chest": return "Сокровищница"
		"fire": return "Костёр"
		"shop": return "Торговец"
		"event": return "Неизвестное событие"
		"boss": return "Босс биома"
	return "Неизвестная точка"

func _map_kind_hint(kind: String) -> String:
	match kind:
		"battle": return "Впереди обычные противники. Победа продвинет Руни дальше по этажу."
		"elite": return "Сильный противник. Опаснее обычного боя, но награда заметно ценнее."
		"chest": return "Здесь можно найти экипировку, а иногда и редкую реликвию."
		"fire": return "Передышка: восстановление сил, улучшение или удаление карты."
		"shop": return "Можно потратить золото на карты, зелья и экипировку."
		"event": return "Неизвестная встреча. Решение может принести пользу или неприятные последствия."
		"boss": return "Главное испытание биома. Подготовься перед тем, как войти."
	return "Выбери точку на карте, чтобы узнать больше."

func _map_kind_reward(kind: String) -> String:
	match kind:
		"battle": return "Награда: золото и возможность получить карту."
		"elite": return "Награда: ценная добыча и шанс получить реликвию."
		"chest": return "Находка: экипировка или реликвия."
		"fire": return "Выгода: восстановление или улучшение колоды."
		"shop": return "Выгода: покупки за собранное золото."
		"event": return "Награда и риск зависят от твоего решения."
		"boss": return "Награда за завершение биома и переход дальше."
	return ""

func _map_next_options_summary(tier: int, node_i: int) -> String:
	if tier >= 8:
		return "Далее: БОСС БИОМА"
	var kinds: Array[String] = []
	for edge in _game.biome_map.get("edges", []):
		if edge is Array and edge.size() >= 3 and int(edge[0]) == tier and int(edge[1]) == node_i:
			var next_kind = str(_game.biome_map["tiers"][tier + 1][int(edge[2])])
			var label = _game._map_kind_title(next_kind)
			if not kinds.has(label): kinds.append(label)
	if kinds.is_empty():
		return "Дальше: путь ещё не определён."
	if kinds.size() > 2:
		return "Далее: %s, %s и ещё %d варианта." % [kinds[0], kinds[1], kinds.size() - 2]
	return "Далее: " + " и ".join(kinds) + "."

func _map_kind_risk(kind: String) -> String:
	match kind:
		"battle": return "СРЕДНИЙ"
		"elite": return "ВЫСОКИЙ"
		"chest": return "НИЗКИЙ"
		"fire": return "МИНИМАЛЬНЫЙ"
		"shop": return "МИНИМАЛЬНЫЙ"
		"event": return "НЕИЗВЕСТЕН"
		"boss": return "КРИТИЧЕСКИЙ"
	return "НЕИЗВЕСТЕН"

func _map_available_count(cur_tier: int) -> int:
	var count = 0
	if cur_tier >= 0 and cur_tier < 9:
		for node_i in range(_game.biome_map.get("tiers", [])[cur_tier].size()):
			if _game._map_node_available(cur_tier, node_i, cur_tier): count += 1
	return count

func _map_panel_default() -> void:
	_game._map_preview_node = Vector2i(-1, -1)
	if _game._map_side_node_title == null or not is_instance_valid(_game._map_side_node_title): return
	var choices = _game._map_available_count(_game._map_current_tier)
	var choice_word = "МАРШРУТОВ"
	if choices == 1: choice_word = "МАРШРУТ"
	elif choices in [2, 3, 4]: choice_word = "МАРШРУТА"
	_game._map_side_node_title.text = "Куда отправится Руни?"
	if _game._map_side_kind_icon != null and is_instance_valid(_game._map_side_kind_icon):
		_game._map_side_kind_icon.texture = _game.V40_19_MAP_PORTAL_ART
	_game._map_side_status.text = "ДОСТУПНО: %d %s" % [choices, choice_word] if choices > 0 else "ПУТЬ ВПЕРЁД ПОКА НЕ ОТКРЫТ"
	_game._map_side_desc.text = "Четыре ветви ведут к боссу. Выбирай путь по риску и награде."
	_game._map_side_reward.text = "Бой даёт опыт; тайник — добычу; костёр помогает восстановиться."
	_game._map_side_next.text = "Наведись на яркий узел, чтобы увидеть следующие переходы."

func _preview_map_node(kind: String, tier: int, node_i: int) -> void:
	if not _game._map_node_available(tier, node_i, _game._map_current_tier): return
	_game._map_preview_node = Vector2i(tier, node_i)
	if _game._map_side_node_title != null and is_instance_valid(_game._map_side_node_title):
		_game._map_side_node_title.text = _game._map_kind_title(kind)
		if _game._map_side_kind_icon != null and is_instance_valid(_game._map_side_kind_icon):
			_game._map_side_kind_icon.texture = _game._map_node_texture(kind)
		_game._map_side_status.text = "РИСК: %s" % _game._map_kind_risk(kind)
		_game._map_side_desc.text = _game._map_kind_hint(kind)
		_game._map_side_reward.text = _game._map_kind_reward(kind)
		_game._map_side_next.text = _game._map_next_options_summary(tier, node_i)
	_game._refresh_map_route_highlights()

func _on_map_node_hover(kind: String, tier: int, node_i: int) -> void:
	_game._preview_map_node(kind, tier, node_i)
	var key = "%d:%d" % [tier, node_i]
	var node: Control = _game._map_node_controls.get(key)
	if node != null and is_instance_valid(node):
		node.scale = Vector2(1.12, 1.12)

func _on_map_node_exit(tier: int, node_i: int) -> void:
	var key = "%d:%d" % [tier, node_i]
	var node: Control = _game._map_node_controls.get(key)
	if node != null and is_instance_valid(node): node.scale = Vector2.ONE
	if _game._map_preview_node == Vector2i(tier, node_i):
		_game._map_panel_default()
		_game._refresh_map_route_highlights()

func _toggle_map_quick_menu() -> void:
	if _game._map_quick_menu_panel == null or not is_instance_valid(_game._map_quick_menu_panel):
		return
	_game._map_quick_menu_panel.visible = not _game._map_quick_menu_panel.visible
	if _game._map_quick_menu_panel.visible:
		_game._map_quick_menu_panel.move_to_front()
	if _game._map_quick_menu_toggle != null and is_instance_valid(_game._map_quick_menu_toggle):
		_game._map_quick_menu_toggle.modulate = Color(1.0, 0.94, 0.78, 1.0) if _game._map_quick_menu_panel.visible else Color.WHITE

func _run_map_quick_menu_action(action: Callable) -> void:
	if _game._map_quick_menu_panel != null and is_instance_valid(_game._map_quick_menu_panel):
		_game._map_quick_menu_panel.visible = false
	if _game._map_quick_menu_toggle != null and is_instance_valid(_game._map_quick_menu_toggle):
		_game._map_quick_menu_toggle.modulate = Color.WHITE
	if action.is_valid():
		action.call()

func _map_build_route_list() -> Array:
	var routes: Array = []
	var cur_tier = _game._map_current_tier
	var preview_tier = _game._map_preview_node.x
	var preview_idx = _game._map_preview_node.y
	for edge in _game.biome_map.get("edges", []):
		if not (edge is Array) or edge.size() < 3: continue
		var layer_i = int(edge[0])
		var source_i = int(edge[1])
		var dest_i = int(edge[2])
		var from_pos = _game._map_start_pos() if layer_i < 0 else _game._map_node_pos(layer_i, source_i)
		var to_pos = _game._map_boss_pos() if layer_i == 8 else _game._map_node_pos(layer_i + 1, dest_i)
		var completed = false
		if layer_i >= 0 and layer_i < cur_tier - 1:
			completed = layer_i + 1 < _game.map_taken.size() and int(_game.map_taken[layer_i]) == source_i and int(_game.map_taken[layer_i + 1]) == dest_i
		elif layer_i == -1 and cur_tier > 0:
			completed = int(_game.map_taken[0]) == dest_i
		var leads_now = layer_i == cur_tier - 1 and source_i == (-1 if cur_tier == 0 else int(_game.map_taken[cur_tier - 1]))
		var preview_incoming = preview_tier >= 0 and layer_i == preview_tier - 1 and dest_i == preview_idx
		var preview_outgoing = preview_tier >= 0 and layer_i == preview_tier and source_i == preview_idx
		# Every visible line corresponds to a real edge in biome_map.edges.
		# Future links stay muted; the currently relevant and completed branches
		# use brighter, warmer rune-dots so the next choice is easy to read.
		var route_color = Color("896b91", 0.84)
		var route_width = 2.8 * _game._map_display_font_scale()
		var dashed = false
		if completed:
			route_color = Color("e4b66f", 0.98)
			route_width = 4.6 * _game._map_display_font_scale()
		elif preview_incoming:
			route_color = Color("fff0b8", 1.0)
			route_width = 5.4 * _game._map_display_font_scale()
		elif preview_outgoing:
			route_color = Color("91e5dc", 1.0)
			route_width = 4.8 * _game._map_display_font_scale()
		elif leads_now:
			route_color = Color("f0c47c", 1.0)
			route_width = 4.2 * _game._map_display_font_scale()
		if preview_tier >= 0 and not (preview_incoming or preview_outgoing or completed):
			route_color = Color("765775", 0.40)
			route_width = 2.0 * _game._map_display_font_scale()
		# Slight deterministic bends make the route feel hand-drawn. The map graph
		# itself remains unchanged and is still validated for non-crossing edges.
		var sway_key = absi(layer_i * 31 + source_i * 17 + dest_i * 13) % 5
		var route_sway = float(sway_key - 2) * 5.0
		dashed = true
		routes.append({"from": from_pos, "to": to_pos, "color": route_color, "width": route_width, "sway": route_sway, "dashed": dashed})
	return routes

func _refresh_map_route_highlights() -> void:
	if _game._map_route_painter == null or not is_instance_valid(_game._map_route_painter): return
	_game._map_route_painter.set("routes", _game._map_build_route_list())
	_game._map_route_painter.queue_redraw()

func _map_start_runi_idle() -> void:
	if _game._map_runi_sprite == null or not is_instance_valid(_game._map_runi_sprite): return
	if _game._map_runi_idle_tween != null and _game._map_runi_idle_tween.is_valid():
		_game._map_runi_idle_tween.kill()
	_game._map_runi_idle_tween = null
	_game._map_runi_idle_base_y = _game._map_runi_sprite.position.y

func _map_add_texture_rect(parent: Control, node_name: String, texture: Texture2D, rect_position: Vector2, rect_size: Vector2, filter: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_NEAREST) -> TextureRect:
	var rect = TextureRect.new()
	rect.name = node_name
	rect.custom_minimum_size = Vector2.ZERO
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.texture = texture
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = filter
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	# Set after add_child: TextureRect can otherwise restore its source texture's
	# 192×192 minimum size and cover neighboring labels in the inspector.
	rect.position = rect_position
	rect.size = rect_size
	return rect

func _map_node_texture(kind: String) -> Texture2D:
	var tex: Variant = _game.V38_MAP_NODE_ART.get(kind, _game.V38_MAP_NODE_ART["event"])
	return tex as Texture2D

func show_map() -> void:
	if NetSession.map_gate():
		return
	_game._stop_campfire_ambience()
	var font_scale = _game._map_display_font_scale()
	var layout_scale = _game._map_layout_scale()
	_game.busy = true
	_game._set_battle_hud_visible(false)
	_game._set_battle_world_visible(false)
	if _game.quick_reset_hint != null and is_instance_valid(_game.quick_reset_hint): _game.quick_reset_hint.visible = false
	if _game.end_btn: _game.end_btn.disabled = true; _game.end_btn.visible = false
	_game.switch_music("explore")
	if _game.hand_box and is_instance_valid(_game.hand_box): _game.hand_box.visible = false
	if _game.potion_box and is_instance_valid(_game.potion_box): _game.potion_box.visible = false
	if _game.energy_panel and is_instance_valid(_game.energy_panel): _game.energy_panel.visible = false
	if _game.energy_orb and is_instance_valid(_game.energy_orb): _game.energy_orb.visible = false
	if _game.energy_label and is_instance_valid(_game.energy_label): _game.energy_label.visible = false
	if _game.dialogue_panel and is_instance_valid(_game.dialogue_panel): _game.dialogue_panel.visible = false
	if _game._map_runi_idle_tween != null and _game._map_runi_idle_tween.is_valid(): _game._map_runi_idle_tween.kill()
	_game._map_runi_idle_tween = null
	_game._map_runi_sprite = null
	if _game.map_layer and is_instance_valid(_game.map_layer): _game.map_layer.queue_free()
	_game._map_route_painter = null
	_game._map_node_controls.clear()
	_game._map_side_node_title = null
	_game._map_side_kind_icon = null
	_game._map_side_status = null
	_game._map_side_desc = null
	_game._map_side_reward = null
	_game._map_side_next = null
	_game._map_quick_menu_panel = null
	_game._map_quick_menu_toggle = null
	_game._map_preview_node = Vector2i(-1, -1)
	_game.map_layer = Control.new()
	_game.map_layer.name = "V49_VerticalMapPolished"
	_game.map_layer.position = Vector2.ZERO
	_game.map_layer.size = Vector2(_game.VW, _game.VH)
	_game.map_layer.z_index = 80
	_game.map_layer.z_as_relative = false
	_game.map_layer.clip_contents = true
	_game.add_child(_game.map_layer)
	var amb_map = _game._architecture_modules.get("ambient_fx")
	if amb_map != null: amb_map.call_deferred("decorate_map", _game.map_layer)

	# New biome background: gothic ruins above, clear parchment in the center,
	# and a stone platform below for Runi. No text or nodes are baked into it.
	var bg = TextureRect.new()
	bg.name = "V40_7_GothicVerticalMapBackground"
	bg.position = Vector2.ZERO
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.texture = _game.V40_7_VERTICAL_MAP_BACKGROUND_ART
	bg.size = Vector2(_game.VW, _game.VH)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.map_layer.add_child(bg)
	bg.position = Vector2.ZERO
	bg.size = Vector2(_game.VW, _game.VH)
	# A faint plum veil keeps the parchment atmospheric without competing with nodes.
	var bg_veil = ColorRect.new()
	bg_veil.name = "V40_7_BackgroundReadabilityVeil"
	bg_veil.position = Vector2.ZERO
	bg_veil.size = Vector2(_game.VW, _game.VH)
	bg_veil.color = Color(0.08, 0.05, 0.11, 0.035)
	bg_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.map_layer.add_child(bg_veil)

	if not _game.biome_map.has("tiers") or not (_game.biome_map["tiers"] is Array) or _game.biome_map["tiers"].is_empty() or int(_game.biome_map.get("biome", -1)) != _game.biome_index():
		_game._gen_biome_map()
	else:
		_game._repair_map_edges()
	# One-time migration: existing saves keep their room graph and choices, but
	# receive the more organic node positions introduced in V40.21.
	if int(_game.biome_map.get("layout_version", 0)) < 9 and _game.biome_map.has("tiers"):
		var migrated_layout = _game._map_generate_layout(_game.biome_map["tiers"])
		_game.biome_map["layout_x"] = migrated_layout["layout_x"]
		_game.biome_map["layout_y"] = migrated_layout["layout_y"]
		_game.biome_map["layout_version"] = 9
		_game.save_run_file()
	while _game.map_taken.size() < 9: _game.map_taken.append(-1)
	_game._map_current_tier = clampi(_game.floor_in_biome() - 1, 0, 9)
	var cur_tier = _game._map_current_tier
	var boss_pos = _game._map_boss_pos()
	var start_pos = _game._map_start_pos()
	var graph = _game._map_graph_rect()
	var node_diameter = clampf(_game.VH * 0.072, 52.0, 78.0)
	var node_size = Vector2(node_diameter, node_diameter)

	# Route lines are drawn behind every icon and UI panel.
	var route_painter = Node2D.new()
	route_painter.name = "V40_6_VerticalRoutePainter"
	route_painter.set_script(_game.V38_MAP_ROUTE_PAINTER_SCRIPT)
	route_painter.set("routes", _game._map_build_route_list())
	route_painter.z_index = 2
	_game.map_layer.add_child(route_painter)
	_game._map_route_painter = route_painter

	# Floor numbers are small, aligned to the left edge of the graph.
	for tier_i in range(9):
		var layer_nodes: Array = _game.biome_map["tiers"][tier_i]
		var row_y_total = 0.0
		for row_i in range(layer_nodes.size()): row_y_total += _game._map_node_pos(tier_i, row_i).y
		var row_y = row_y_total / float(maxi(1, layer_nodes.size()))
		var floor_tag = Label.new()
		floor_tag.text = "%02d" % (tier_i + 1)
		floor_tag.position = Vector2(graph.position.x - 31.0, row_y - 12.0)
		floor_tag.size = Vector2(28, 24)
		floor_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var is_current_floor = tier_i == cur_tier
		var is_cleared_floor = tier_i < cur_tier
		floor_tag.add_theme_font_size_override("font_size", clampi(int(_game.VH * (0.020 if is_current_floor else 0.018) * font_scale), 12, 30))
		floor_tag.add_theme_color_override("font_color", Color("f5d69c", 1.0) if is_current_floor else (Color("b487a0", 0.88) if is_cleared_floor else Color("70556f", 0.92)))
		floor_tag.add_theme_color_override("font_outline_color", Color("24142b", 0.94))
		floor_tag.add_theme_constant_override("outline_size", 2)
		floor_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_game.map_layer.add_child(floor_tag)

	# Draw all rooms. Four distinct first-floor openings form the four main routes.
	for tier_i in range(9):
		var layer_nodes: Array = _game.biome_map["tiers"][tier_i]
		for node_i in range(layer_nodes.size()):
			var kind = str(layer_nodes[node_i])
			var pos = _game._map_node_pos(tier_i, node_i)
			var node: Button = _game.make_map_node(kind)
			node.name = "MapNode_%02d_%d_%s" % [tier_i + 1, node_i, kind]
			node.z_index = 8
			node.position = pos - node_size * 0.5
			node.size = node_size
			node.custom_minimum_size = node_size
			_game._map_node_apply_art_size(node, node_size)
			node.tooltip_text = "%s\n%s" % [_game._map_kind_title(kind), _game._map_kind_hint(kind)]
			var taken = tier_i < cur_tier and int(_game.map_taken[tier_i]) == node_i
			var available = _game._map_node_available(tier_i, node_i, cur_tier)
			if available and tier_i in [2,6] and bool(_game.biome_map.get("seven_bridge",false)):
				node.tooltip_text += "\nНити судьбы: можно перейти без дороги."
			if taken:
				node.disabled = true
				node.modulate = Color("f5d69c", 1.0)
				var cleared_badge = TextureRect.new()
				cleared_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				cleared_badge.texture = _game.MAP_PROGRESS_CHECK_ART
				cleared_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				cleared_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				cleared_badge.position = Vector2(node_size.x * 0.62, node_size.y * 0.62)
				cleared_badge.size = Vector2(node_diameter * 0.34, node_diameter * 0.34)
				cleared_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				node.add_child(cleared_badge)
			elif available:
				node.modulate = Color(1.0, 0.99, 0.92, 1.0)
				node.mouse_entered.connect(_game._on_map_node_hover.bind(kind, tier_i, node_i))
				node.mouse_exited.connect(_game._on_map_node_exit.bind(tier_i, node_i))
				node.pressed.connect(_game._travel_to.bind(kind, pos, null, tier_i, node_i))
			else:
				node.disabled = true
				node.modulate = Color(0.82, 0.78, 0.88, 0.92)
			if available:
				var available_aura = TextureRect.new()
				available_aura.name = "AvailableRoomAura_%02d_%d" % [tier_i + 1, node_i]
				available_aura.position = pos - node_size * 0.92
				available_aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				available_aura.texture = _game.V40_19_MAP_NODE_AURA_ART
				available_aura.size = node_size * 1.84
				available_aura.stretch_mode = TextureRect.STRETCH_SCALE
				available_aura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				available_aura.modulate = Color(0.86, 0.66, 1.0, 0.52)
				available_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
				available_aura.z_index = 7
				_game.map_layer.add_child(available_aura)
			_game.map_layer.add_child(node)
			_game._map_node_controls["%d:%d" % [tier_i, node_i]] = node

	# The portal emblem marks the gate; the horned mask identifies the boss room.
	var boss_size = node_size * 1.12
	var boss_portal = _game._map_add_texture_rect(_game.map_layer, "MapBossGatePortalEmblem", _game.V40_19_MAP_PORTAL_ART, boss_pos - boss_size * 0.82, boss_size * 1.64)
	boss_portal.modulate = Color(0.88, 0.70, 1.0, 0.62)
	boss_portal.z_index = 7
	# Boss waits at the top gate.
	var boss_node: Button = _game.make_map_node("boss")
	boss_node.name = "MapNode_Boss"
	boss_node.z_index = 9
	boss_node.position = boss_pos - boss_size * 0.5
	boss_node.size = boss_size
	boss_node.custom_minimum_size = boss_size
	_game._map_node_apply_art_size(boss_node, boss_size)
	boss_node.tooltip_text = _game._map_kind_hint("boss")
	if cur_tier >= 9:
		boss_node.modulate = Color(1.0, 0.96, 0.82, 1.0)
		boss_node.pressed.connect(_game._travel_to.bind("boss", boss_pos, null, 9, 0))
	else:
		boss_node.disabled = true
		boss_node.modulate = Color(0.84, 0.77, 0.90, 0.96)
	_game.map_layer.add_child(boss_node)
	var boss_lbl = Label.new()
	boss_lbl.text = "БОСС БИОМА · ЭТАЖ 10"
	boss_lbl.position = boss_pos + Vector2(-132, boss_size.y * 0.59)
	boss_lbl.size = Vector2(264, 24)
	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_lbl.add_theme_font_size_override("font_size", clampi(int(_game.VH * 0.016 * font_scale), 12, 30))
	boss_lbl.add_theme_color_override("font_color", Color("f4d18c"))
	boss_lbl.add_theme_color_override("font_outline_color", Color("241628"))
	boss_lbl.add_theme_constant_override("outline_size", 3)
	boss_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.map_layer.add_child(boss_lbl)

	# Runi is a full-body map character. He idles on the lower dais and is
	# tweened along the selected route when the player chooses a room.
	_game._map_runi_sprite = AnimatedSprite2D.new()
	_game._map_runi_sprite.name = "V40_7_RuniAnimatedMapCharacter"
	var map_runi_frames: SpriteFrames = _game.runi_battle_sprite.sprite_frames if _game.runi_battle_sprite != null and is_instance_valid(_game.runi_battle_sprite) else _game._build_runi_pixel_sprite_frames()
	_game._map_runi_sprite.sprite_frames = map_runi_frames
	_game._map_runi_sprite.animation = "idle"
	_game._map_runi_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	RuniFx.attach(_game._map_runi_sprite, _game._runi_skin_id())
	var map_runi_scale = clampf(_game.VH / 1080.0, 0.66, 1.0) * (0.465 if cur_tier == 0 else 0.35)
	_game._map_runi_sprite.scale = Vector2(map_runi_scale, map_runi_scale)
	var runi_center = _game._map_current_runi_center(cur_tier)
	var runi_glow = TextureRect.new()
	runi_glow.name = "MapRuniStartGlow"
	runi_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	runi_glow.texture = _game.V40_19_MAP_NODE_AURA_ART
	runi_glow.size = node_size * 2.45
	runi_glow.position = runi_center - runi_glow.size * 0.5
	runi_glow.stretch_mode = TextureRect.STRETCH_SCALE
	runi_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	runi_glow.modulate = Color(0.77, 0.47, 1.0, 0.42)
	runi_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	runi_glow.z_index = 10
	_game.map_layer.add_child(runi_glow)
	_game._map_runi_sprite.position = runi_center
	_game._map_runi_sprite.z_index = 12
	_game.map_layer.add_child(_game._map_runi_sprite)
	_game._map_runi_sprite.position = runi_center
	_game._map_runi_sprite.scale = Vector2(map_runi_scale, map_runi_scale)
	_game._map_runi_sprite.play("idle")
	_game._map_start_runi_idle()
	if cur_tier == 0:
		var start_lbl = Label.new()
		start_lbl.text = "РУНИ · НАЧАЛО ПУТИ"
		start_lbl.position = Vector2(start_pos.x - 110, _game.VH * 0.94)
		start_lbl.size = Vector2(220, 20)
		start_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		start_lbl.add_theme_font_size_override("font_size", clampi(int(_game.VH * 0.015 * font_scale), 11, 28))
		start_lbl.add_theme_color_override("font_color", Color("f0d7b4"))
		start_lbl.add_theme_color_override("font_outline_color", Color("211426"))
		start_lbl.add_theme_constant_override("outline_size", 3)
		start_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_game.map_layer.add_child(start_lbl)

	# Route inspector: a soft velvet surface with no rectangular frame.
	# Its width is deliberately generous so room descriptions remain readable.
	var side_width = _game._map_sidebar_width()
	var side_x = _game.VW - side_width - 22.0
	var side_y = _game.VH * 0.12
	var side_h = _game.VH * 0.75
	var ui_scale = clampf(_game.VH / 1080.0, 0.70, 1.0)
	var side_panel = Control.new()
	side_panel.name = "V40_19_OrganicRouteGuide"
	side_panel.position = Vector2(side_x, side_y)
	side_panel.size = Vector2(side_width, side_h)
	side_panel.clip_contents = true
	side_panel.z_index = 22
	_game.map_layer.add_child(side_panel)
	var side_surface = TextureRect.new()
	side_surface.name = "MapGuideVelvetSurface"
	side_surface.position = Vector2.ZERO
	side_surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side_surface.texture = _game.V40_19_MAP_SIDEBAR_ART
	side_surface.size = side_panel.size
	side_surface.stretch_mode = TextureRect.STRETCH_SCALE
	side_surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	side_surface.modulate = Color(1.0, 0.96, 1.0, 0.97)
	side_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_panel.add_child(side_surface)
	var side = Control.new()
	side.name = "V40_19_RouteGuideContent"
	side.position = Vector2(18, 14)
	side.size = side_panel.size - Vector2(36, 28)
	side.clip_contents = true
	side_panel.add_child(side)
	var content_w = side.size.x
	var header_gem = _game._map_add_texture_rect(side, "MapGuideHeaderGem", _game.MAP_RARITY_ICON_ART["epic"], Vector2(content_w * 0.5 - 10.0 * layout_scale, 0), Vector2(20, 20) * layout_scale)
	var side_title = Label.new()
	side_title.name = "MapGuideTitle"
	side_title.text = "ВЫБЕРИ СВОЙ ПУТЬ"
	side_title.position = Vector2(4, 20 * layout_scale)
	side_title.size = Vector2(content_w - 8, 28 * layout_scale)
	side_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	side_title.add_theme_font_size_override("font_size", clampi(int(19 * font_scale), 15, 40))
	side_title.add_theme_color_override("font_color", Color("f5dfb9"))
	side_title.add_theme_color_override("font_outline_color", Color("160e21"))
	side_title.add_theme_constant_override("outline_size", 2)
	side.add_child(side_title)
	var biome_line = Label.new()
	biome_line.name = "MapGuideBiomeLine"
	biome_line.text = "%s · ЭТАЖ %d / %d" % [str(_game.biome()["name"]).to_upper(), _game.floor_in_biome(), _game.FLOORS_PER_BIOME]
	biome_line.position = Vector2(4, 50 * layout_scale)
	biome_line.size = Vector2(content_w - 8, 18 * layout_scale)
	biome_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	biome_line.add_theme_font_size_override("font_size", clampi(int(12 * font_scale), 11, 26))
	biome_line.add_theme_color_override("font_color", Color("d0b8d7"))
	side.add_child(biome_line)
	_game._map_side_kind_icon = _game._map_add_texture_rect(side, "MapGuideRoomIcon", _game.V40_19_MAP_PORTAL_ART, Vector2(2, 76 * layout_scale), Vector2(42, 42) * layout_scale)
	_game._map_side_node_title = Label.new()
	_game._map_side_node_title.name = "MapGuideRoomTitle"
	_game._map_side_node_title.position = Vector2(45 * layout_scale, 75 * layout_scale)
	_game._map_side_node_title.size = Vector2(content_w - 50 * layout_scale, 32 * layout_scale)
	_game._map_side_node_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game._map_side_node_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game._map_side_node_title.add_theme_font_size_override("font_size", clampi(int(19 * font_scale), 15, 40))
	_game._map_side_node_title.add_theme_color_override("font_color", Color("fff0d6"))
	side.add_child(_game._map_side_node_title)
	_game._map_side_status = Label.new()
	_game._map_side_status.name = "MapGuideStatus"
	_game._map_side_status.position = Vector2(7, 111 * layout_scale)
	_game._map_side_status.size = Vector2(content_w - 14, 21 * layout_scale)
	_game._map_side_status.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 11, 30))
	_game._map_side_status.add_theme_color_override("font_color", Color("edc77b"))
	side.add_child(_game._map_side_status)
	_game._map_side_desc = Label.new()
	_game._map_side_desc.name = "MapGuideDescription"
	_game._map_side_desc.position = Vector2(7, 137 * layout_scale)
	_game._map_side_desc.size = Vector2(content_w - 14, 80 * layout_scale)
	_game._map_side_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game._map_side_desc.clip_text = true
	_game._map_side_desc.add_theme_font_size_override("font_size", clampi(int(15 * font_scale), 12, 32))
	_game._map_side_desc.add_theme_color_override("font_color", Color("f0e8e4"))
	side.add_child(_game._map_side_desc)
	var reward_caption = Label.new()
	reward_caption.name = "MapGuideRewardCaption"
	reward_caption.text = "ВОЗМОЖНАЯ ВЫГОДА"
	reward_caption.position = Vector2(7, 224 * layout_scale)
	reward_caption.size = Vector2(content_w - 14, 19 * layout_scale)
	reward_caption.add_theme_font_size_override("font_size", clampi(int(12 * font_scale), 11, 26))
	reward_caption.add_theme_color_override("font_color", Color("d2a9e8"))
	side.add_child(reward_caption)
	_game._map_side_reward = Label.new()
	_game._map_side_reward.name = "MapGuideReward"
	_game._map_side_reward.position = Vector2(7, 246 * layout_scale)
	_game._map_side_reward.size = Vector2(content_w - 14, 55 * layout_scale)
	_game._map_side_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game._map_side_reward.clip_text = true
	_game._map_side_reward.add_theme_font_size_override("font_size", clampi(int(14 * font_scale), 12, 30))
	_game._map_side_reward.add_theme_color_override("font_color", Color("f0dfc7"))
	side.add_child(_game._map_side_reward)
	var next_caption = Label.new()
	next_caption.name = "MapGuideNextCaption"
	next_caption.text = "СЛЕДУЮЩИЕ ПУТИ"
	next_caption.position = Vector2(7, 310 * layout_scale)
	next_caption.size = Vector2(content_w - 14, 19 * layout_scale)
	next_caption.add_theme_font_size_override("font_size", clampi(int(12 * font_scale), 11, 26))
	next_caption.add_theme_color_override("font_color", Color("d2a9e8"))
	side.add_child(next_caption)
	_game._map_side_next = Label.new()
	_game._map_side_next.name = "MapGuideNextOptions"
	_game._map_side_next.position = Vector2(7, 332 * layout_scale)
	_game._map_side_next.size = Vector2(content_w - 14, 54 * layout_scale)
	_game._map_side_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game._map_side_next.clip_text = true
	_game._map_side_next.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 11, 28))
	_game._map_side_next.add_theme_color_override("font_color", Color("aee5df"))
	side.add_child(_game._map_side_next)
	var legend_title = Label.new()
	legend_title.name = "MapGuideLegendTitle"
	legend_title.text = "ТИПЫ КОМНАТ"
	legend_title.position = Vector2(7, 399 * layout_scale)
	legend_title.size = Vector2(content_w - 14, 20 * layout_scale)
	legend_title.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 11, 28))
	legend_title.add_theme_color_override("font_color", Color("efd2a1"))
	side.add_child(legend_title)
	var legend_items: Array = [
		["battle", "Бой"], ["elite", "Элита"], ["chest", "Сокровище"],
		["shop", "Магазин"], ["fire", "Костёр"], ["event", "Событие"], ["boss", "Босс"]
	]
	var legend_col_w = content_w * 0.5 - 5.0 * layout_scale
	var legend_row_h = 28.0 * layout_scale
	for li in range(legend_items.size()):
		var col = li % 2
		var row = int(li / 2)
		var lx = 4.0 * layout_scale + float(col) * (legend_col_w + 6.0 * layout_scale)
		var ly = 424.0 * layout_scale + float(row) * legend_row_h
		var legend_icon = _game._map_add_texture_rect(side, "MapLegendIcon_%s" % str(legend_items[li][0]), _game._map_node_texture(str(legend_items[li][0])), Vector2(lx, ly + 1.0 * layout_scale), Vector2(24, 24) * layout_scale)
		var legend_lbl = Label.new()
		legend_lbl.text = str(legend_items[li][1])
		legend_lbl.position = Vector2(lx + 27.0 * layout_scale, ly)
		legend_lbl.size = Vector2(legend_col_w - 30.0 * layout_scale, 25.0 * layout_scale)
		legend_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		legend_lbl.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 11, 28))
		legend_lbl.add_theme_color_override("font_color", Color("f2e4d7"))
		legend_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(legend_lbl)
	_game._map_panel_default()

	# One clear access point replaces the cramped permanent rail. The popover
	# uses the same purple/gold fantasy button art as the rest of the game.
	var menu_items: Array = [
		["Колода", Callable(_game, "show_deck_panel"), _game.NAV_ICON_ART["deck"]],
		["Реликвии", Callable(_game, "show_relics_panel"), _game.NAV_ICON_ART["relics"]],
		["Квесты", Callable(_game, "show_quests_panel"), _game.NAV_ICON_ART["journal"]],
		["Инвентарь", Callable(_game, "show_inventory"), _game.NAV_ICON_ART["inventory"]],
		["Таланты", Callable(_game, "show_talent_tree"), _game.NAV_ICON_ART["talents"]]
	]
	var chapter_w = clampf(226.0 * layout_scale, 226.0, 340.0)
	var menu_toggle = Button.new()
	menu_toggle.name = "V40_20_QuickMenuToggle"
	menu_toggle.text = "✣  РАЗДЕЛЫ"
	menu_toggle.position = Vector2(18, 16 + 82 * layout_scale + 14 * layout_scale)
	menu_toggle.size = Vector2(clampf(204.0 * layout_scale, 204.0, 300.0), 38.0 * layout_scale)
	menu_toggle.custom_minimum_size = menu_toggle.size
	menu_toggle.focus_mode = Control.FOCUS_NONE
	menu_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_game._settings_apply_button_frame(menu_toggle, "secondary_silver")
	menu_toggle.add_theme_font_size_override("font_size", clampi(int(14 * font_scale), 12, 30))
	menu_toggle.add_theme_color_override("font_color", Color("f4e3c9"))
	menu_toggle.pressed.connect(_game._toggle_map_quick_menu)
	_game.map_layer.add_child(menu_toggle)
	_game._map_quick_menu_toggle = menu_toggle

	var popup_w = clampf(336.0 * layout_scale, 336.0, 470.0)
	var popup_cols = 2 if _game.VW >= 1500.0 else 1
	var popup_btn_h = 43.0 * layout_scale
	var popup_rows = int(ceil(float(menu_items.size()) / float(popup_cols)))
	var popup_btn_w = (popup_w - 28.0 * layout_scale - float(popup_cols - 1) * 8.0 * layout_scale) / float(popup_cols)
	var popup_h = 36.0 * layout_scale + float(popup_rows) * (popup_btn_h + 7.0 * layout_scale) + 12.0 * layout_scale
	var quick_menu = Panel.new()
	quick_menu.name = "V40_20_SectionPopover"
	quick_menu.position = Vector2(18, menu_toggle.position.y + menu_toggle.size.y + 8 * layout_scale)
	quick_menu.size = Vector2(popup_w, popup_h)
	quick_menu.z_index = 34
	quick_menu.clip_contents = true
	var quick_style = StyleBoxFlat.new()
	quick_style.bg_color = Color(0.045, 0.028, 0.065, 0.97)
	quick_style.set_border_width_all(0)
	quick_style.set_corner_radius_all(15)
	quick_style.shadow_color = Color(0.30, 0.16, 0.48, 0.32)
	quick_style.shadow_size = 10
	quick_style.content_margin_left = 10 * layout_scale
	quick_style.content_margin_right = 10 * layout_scale
	quick_style.content_margin_top = 8 * layout_scale
	quick_style.content_margin_bottom = 8 * layout_scale
	quick_menu.add_theme_stylebox_override("panel", quick_style)
	_game.map_layer.add_child(quick_menu)
	quick_menu.position = Vector2(18, menu_toggle.position.y + menu_toggle.size.y + 8 * layout_scale)
	quick_menu.size = Vector2(popup_w, popup_h)
	_game._map_quick_menu_panel = quick_menu
	var quick_title = Label.new()
	quick_title.text = "РАЗДЕЛЫ ПУТЕШЕСТВИЯ"
	quick_title.position = Vector2(10 * layout_scale, 5 * layout_scale)
	quick_title.size = Vector2(popup_w - 20 * layout_scale, 23 * layout_scale)
	quick_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quick_title.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 11, 28))
	quick_title.add_theme_color_override("font_color", Color("efd2a1"))
	quick_menu.add_child(quick_title)
	for mi in range(menu_items.size()):
		var col = mi % popup_cols
		var row = int(mi / popup_cols)
		var btn = Button.new()
		btn.name = "V40_20_Menu_%s" % str(menu_items[mi][0]).replace(" ", "_")
		btn.text = ""
		btn.position = Vector2(10 * layout_scale + float(col) * (popup_btn_w + 8 * layout_scale), 32 * layout_scale + float(row) * (popup_btn_h + 7 * layout_scale))
		btn.size = Vector2(popup_btn_w, popup_btn_h)
		btn.custom_minimum_size = btn.size
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_game._settings_apply_button_frame(btn, "selector_violet")
		btn.pressed.connect(_game._run_map_quick_menu_action.bind(menu_items[mi][1]))
		quick_menu.add_child(btn)
		btn.position = Vector2(10 * layout_scale + float(col) * (popup_btn_w + 8 * layout_scale), 32 * layout_scale + float(row) * (popup_btn_h + 7 * layout_scale))
		btn.size = Vector2(popup_btn_w, popup_btn_h)
		var menu_icon = _game._map_add_texture_rect(btn, "SectionIcon_%d" % mi, menu_items[mi][2] as Texture2D, Vector2(7 * layout_scale, 7 * layout_scale), Vector2(28, 28) * layout_scale)
		var menu_lbl = Label.new()
		menu_lbl.text = str(menu_items[mi][0])
		menu_lbl.position = Vector2(39 * layout_scale, 1 * layout_scale)
		menu_lbl.size = Vector2(popup_btn_w - 43 * layout_scale, popup_btn_h - 2 * layout_scale)
		menu_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		menu_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_lbl.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 11, 28))
		menu_lbl.add_theme_color_override("font_color", Color("f4e3c9"))
		menu_lbl.add_theme_color_override("font_hover_color", Color.WHITE)
		menu_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(menu_lbl)
	quick_menu.visible = false

	# Chapter heading floats over the scene; no framed rectangle.
	var chapter_panel = Control.new()
	chapter_panel.name = "V40_20_ChapterHeader"
	chapter_panel.position = Vector2(18, 14)
	chapter_panel.size = Vector2(chapter_w, 66 * layout_scale)
	chapter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.map_layer.add_child(chapter_panel)
	var chapter_icon = _game._map_add_texture_rect(chapter_panel, "MapChapterPortalMark", _game.V40_19_MAP_PORTAL_ART, Vector2.ZERO, Vector2(46, 46) * layout_scale)
	var chapter_lbl = Label.new()
	chapter_lbl.name = "MapChapterTitle"
	chapter_lbl.text = "ГЛАВА %d\n%s" % [_game.biome_index() + 1, str(_game.biome()["name"])]
	chapter_lbl.position = Vector2(50 * layout_scale, 2 * layout_scale)
	chapter_lbl.size = Vector2(chapter_w - 54 * layout_scale, 58 * layout_scale)
	chapter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	chapter_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chapter_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chapter_lbl.add_theme_font_size_override("font_size", clampi(int(15 * font_scale), 12, 30))
	chapter_lbl.add_theme_color_override("font_color", Color("f4d7a2"))
	chapter_lbl.add_theme_color_override("font_outline_color", Color("201426"))
	chapter_lbl.add_theme_constant_override("outline_size", 2)
	chapter_panel.add_child(chapter_lbl)

	# Resource bar beside the persistent settings button.
	var resource_panel = Panel.new()
	resource_panel.name = "V49_CompactResourceBar"
	var resource_bar_width = 214.0 * layout_scale
	# The settings button is anchored 58px from the right edge. Keep only a
	# small gutter between it and the resource chips instead of a wide empty slab.
	resource_panel.position = Vector2(_game.VW - 58.0 * layout_scale - 12.0 * layout_scale - resource_bar_width, 16.0 * layout_scale)
	resource_panel.size = Vector2(resource_bar_width, 54.0 * layout_scale)
	var resource_style = StyleBoxFlat.new()
	resource_style.bg_color = Color(0.045, 0.028, 0.065, 0.78)
	resource_style.set_border_width_all(0)
	resource_style.set_corner_radius_all(18)
	resource_style.shadow_color = Color(0.17, 0.08, 0.28, 0.24)
	resource_style.shadow_size = 6
	resource_panel.add_theme_stylebox_override("panel", resource_style)
	_game.map_layer.add_child(resource_panel)
	resource_panel.position = Vector2(_game.VW - 58.0 * layout_scale - 12.0 * layout_scale - resource_bar_width, 16.0 * layout_scale)
	resource_panel.size = Vector2(resource_bar_width, 54.0 * layout_scale)
	var coin_icon = _game._map_add_texture_rect(resource_panel, "MapCoinIcon", _game.CUSTOM_COIN_ART, Vector2(8 * layout_scale, 12 * layout_scale), Vector2(22, 22) * layout_scale)
	var coin_lbl = Label.new()
	coin_lbl.text = str(_game.gold)
	coin_lbl.position = Vector2(31 * layout_scale, 8 * layout_scale)
	coin_lbl.size = Vector2(54 * layout_scale, 34 * layout_scale)
	coin_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_lbl.add_theme_font_size_override("font_size", clampi(int(16 * font_scale), 12, 30))
	coin_lbl.add_theme_color_override("font_color", Color("f5d17c"))
	resource_panel.add_child(coin_lbl)
	var resource_divider = ColorRect.new()
	resource_divider.name = "MapResourceDivider"
	resource_divider.position = Vector2(88.0 * layout_scale, 12.0 * layout_scale)
	resource_divider.size = Vector2(1.0 * layout_scale, 30.0 * layout_scale)
	resource_divider.color = Color("a98ac0", 0.34)
	resource_panel.add_child(resource_divider)
	var hp_icon = _game._map_add_texture_rect(resource_panel, "MapHealthIcon", _game.CUSTOM_HP_ART, Vector2(95 * layout_scale, 12 * layout_scale), Vector2(20, 20) * layout_scale)
	var hp_lbl = Label.new()
	hp_lbl.text = "%d/%d" % [_game.player_hp, _game.player_max_hp]
	hp_lbl.position = Vector2(117 * layout_scale, 8 * layout_scale)
	hp_lbl.size = Vector2(66 * layout_scale, 34 * layout_scale)
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 10, 28))
	hp_lbl.add_theme_color_override("font_color", Color("f0e9ee"))
	resource_panel.add_child(hp_lbl)

	# Progress is a small floating HUD marker, not another framed window.
	var progress_panel = Panel.new()
	progress_panel.name = "V40_19_ProgressMarker"
	var progress_w = clampf(244.0 * layout_scale, 244.0, 360.0)
	progress_panel.position = Vector2(18, _game.VH * 0.855)
	progress_panel.size = Vector2(progress_w, 58 * layout_scale)
	var progress_style = StyleBoxFlat.new()
	progress_style.bg_color = Color(0.035, 0.022, 0.055, 0.72)
	progress_style.set_border_width_all(0)
	progress_style.set_corner_radius_all(20)
	progress_panel.add_theme_stylebox_override("panel", progress_style)
	_game.map_layer.add_child(progress_panel)
	var progress_check = _game._map_add_texture_rect(progress_panel, "MapProgressCheck", _game.MAP_PROGRESS_CHECK_ART, Vector2(6, 5 * layout_scale), Vector2(46, 46) * layout_scale)
	var prog_lbl = Label.new()
	prog_lbl.name = "MapProgressText"
	prog_lbl.text = "ПРОЙДЕНО · %d / %d" % [_game.floor_num - 1, _game.MAX_FLOORS]
	prog_lbl.position = Vector2(56 * layout_scale, 6 * layout_scale)
	prog_lbl.size = Vector2(progress_w - 64 * layout_scale, 20 * layout_scale)
	prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prog_lbl.add_theme_font_size_override("font_size", clampi(int(13 * font_scale), 11, 28))
	prog_lbl.add_theme_color_override("font_color", Color("f3dfc0"))
	progress_panel.add_child(prog_lbl)
	var progress_bg = ColorRect.new()
	progress_bg.position = Vector2(58 * layout_scale, 34 * layout_scale)
	progress_bg.size = Vector2(progress_w - 72 * layout_scale, 7 * layout_scale)
	progress_bg.color = Color("21182c", 0.96)
	progress_panel.add_child(progress_bg)
	var progress_fill = ColorRect.new()
	progress_fill.position = Vector2.ZERO
	progress_fill.size = Vector2((progress_w - 72 * layout_scale) * clampf(float(_game.floor_num - 1) / float(_game.MAX_FLOORS), 0.0, 1.0), 7 * layout_scale)
	progress_fill.color = Color("aa75dd", 0.98)
	progress_bg.add_child(progress_fill)

	_game._traveling = false
	_game.busy = false

func _map_room_accent(kind: String) -> Color:
	match kind:
		"battle": return Color("b98c78")
		"elite": return Color("c66b78")
		"boss": return Color("ba78d4")
		"chest": return Color("d0a75f")
		"fire": return Color("d99558")
		"shop": return Color("9b83c5")
		"event": return Color("a984d0")
		"start": return Color("ba91e4")
		_: return Color("9b83c5")

func _map_room_button_style(kind: String, state: String = "normal") -> StyleBoxFlat:
	var accent = _game._map_room_accent(kind)
	var style = StyleBoxFlat.new()
	var fill = Color("1b1726", 0.96)
	var border = accent.darkened(0.28)
	var shadow = Color(accent.r, accent.g, accent.b, 0.18)
	var shadow_size = 4
	match state:
		"hover":
			fill = Color("352542", 0.99)
			border = accent.lightened(0.22)
			shadow = Color(accent.r, accent.g, accent.b, 0.40)
			shadow_size = 8
		"pressed":
			fill = Color("281d38", 1.0)
			border = accent.lightened(0.12)
			shadow = Color(accent.r, accent.g, accent.b, 0.24)
			shadow_size = 2
		"disabled":
			fill = Color("211b29", 0.78)
			border = accent.darkened(0.48)
			shadow = Color(0.08, 0.06, 0.10, 0.10)
			shadow_size = 1
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(34)
	style.shadow_color = shadow
	style.shadow_size = shadow_size
	style.shadow_offset = Vector2(0, 2)
	style.content_margin_left = 4.0
	style.content_margin_right = 4.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style

func _map_node_apply_art_size(button: Button, target_size: Vector2) -> void:
	if button == null: return
	var medallion = button.find_child("RoomMedallion", true, false) as TextureRect
	var glyph = button.find_child("RoomGlyph", true, false) as TextureRect
	if medallion != null:
		medallion.position = Vector2.ZERO
		medallion.size = target_size
	if glyph != null:
		var glyph_size = target_size * 0.64
		glyph.position = (target_size - glyph_size) * 0.5
		glyph.size = glyph_size

func make_map_node(kind: String) -> Button:
	var btn = Button.new()
	btn.name = "MapNode_%s" % kind
	btn.text = ""
	btn.custom_minimum_size = Vector2(72, 72)
	btn.size = Vector2(72, 72)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# The room sprite sits inside a real gothic medallion, not a generic square.
	# The art is always present, so there are no empty decorative frames.
	var empty_style = StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(state, empty_style)
	var medallion = TextureRect.new()
	medallion.name = "RoomMedallion"
	medallion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medallion.texture = _game.V40_21_MAP_NODE_MEDALLION_ART
	medallion.stretch_mode = TextureRect.STRETCH_SCALE
	medallion.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(medallion)
	medallion.position = Vector2.ZERO
	medallion.size = Vector2(72, 72)
	var glyph = TextureRect.new()
	glyph.name = "RoomGlyph"
	glyph.custom_minimum_size = Vector2.ZERO
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.texture = _game._map_node_texture(kind)
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(glyph)
	# The supplied symbol remains crisp and has transparent breathing room around it.
	glyph.position = Vector2(13, 13)
	glyph.size = Vector2(46, 46)
	btn.mouse_entered.connect(func() -> void:
		medallion.modulate = Color(1.08, 1.04, 1.14, 1.0)
		glyph.modulate = Color(1.06, 1.02, 1.10, 1.0))
	btn.mouse_exited.connect(func() -> void:
		medallion.modulate = Color.WHITE
		glyph.modulate = Color.WHITE)
	return btn

func enter_map_node(kind: String) -> void:
	if _game.map_layer and is_instance_valid(_game.map_layer):
		_game.map_layer.queue_free()
		_game.map_layer = null
	# Защита старых/повреждённых сохранений от неизвестного типа комнаты.
	var safe_kind = kind if kind in ["battle", "elite", "boss", "chest", "fire", "shop", "event"] else "battle"
	if safe_kind in ["battle", "elite", "boss"]:
		_game._set_battle_world_visible(true)
		_game._set_battle_hud_visible(true)
	match safe_kind:
		"battle": _game.new_enemy(); _game.start_turn()
		"elite": _game.map_force_elite = true; _game.save_run_file(); _game.new_enemy(); _game.start_turn()
		"boss": _game.show_boss_dialogue()
		"chest": _game.floor_num += 1; _game.show_chest_room()
		"fire": _game.floor_num += 1; _game.show_rest_room()
		"shop": _game.floor_num += 1; _game.show_shop_room()
		"event": _game.floor_num += 1; _game.show_event_room()
	_game.update_ui()
	# ============================ БОЙ ============================
