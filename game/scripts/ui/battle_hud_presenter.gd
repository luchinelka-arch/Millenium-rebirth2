extends "res://scripts/core/game_module_base.gd"

## Extracted battle ui responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

const ARENA_LIGHTS := [
	["ff9947", "7158bf", Vector2(0.22, 0.54), 2.6], # Катакомбы
	["46ffd2", "fc6bc2", Vector2(0.37, 0.76), 1.2], # Гроты
	["96eaff", "5686ff", Vector2(0.64, 0.12), 0.7], # Лёд
	["ff5816", "ffbc45", Vector2(0.50, 0.81), 3.8], # Кузня
	["c478ff", "55ddff", Vector2(0.18, 0.31), 1.8], # Шахты
	["b1e950", "50a488", Vector2(0.72, 0.66), 1.4], # Болото
	["83cfff", "fff0b5", Vector2(0.30, 0.09), 0.6], # Крепость
	["ffda83", "fff1cc", Vector2(0.50, 0.08), 0.9], # Обитель
	["ec68ff", "56eaff", Vector2(0.68, 0.27), 2.2], # Разлом
	["ae43ec", "eb305d", Vector2(0.55, 0.35), 1.6], # Трон
	["b4bcff", "ff3254", Vector2(0.50, 0.21), 2.9] # Финал
]

func _battle_background_modulate() -> Color:
	var idx := 10 if _game._uses_final_boss_arena() else clampi(_game.biome_index(), 0, 9)
	var cfg: Array = ARENA_LIGHTS[idx]
	var bg: TextureRect = _game.bg_rect
	if is_instance_valid(bg) and int(bg.get_meta("light_id", -1)) != idx:
		bg.set_meta("light_id", idx)
		var mat := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
uniform vec4 key_light : source_color;
uniform vec4 rim : source_color;
uniform vec2 source_pos;
uniform float speed;
void fragment(){
 vec2 p = UV - source_pos;
 vec2 q = UV - (vec2(1.0) - source_pos);
 float a = exp(-dot(p,p)*6.0)*(0.16+0.022*sin(TIME*speed));
 float b = exp(-dot(q,q)*9.0)*0.115;
 vec3 light = a*key_light.rgb + b*rim.rgb;
 COLOR.rgb = COLOR.rgb * (vec3(0.89)+light) + light*0.44;
}
"""
		mat.shader = sh
		mat.set_shader_parameter("key_light", Color(cfg[0]))
		mat.set_shader_parameter("rim", Color(cfg[1]))
		mat.set_shader_parameter("source_pos", cfg[2])
		mat.set_shader_parameter("speed", cfg[3])
		bg.material = mat
	return Color.WHITE

func _battle_background_texture() -> Texture2D:
	# Оригинальная арена остаётся только для последнего этажа финального босса.
	if _game._uses_final_boss_arena():
		return _game.BATTLE_ARENA_ART
	var biome_i = clampi(_game.biome_index(), 0, _game.BIOME_BATTLE_ART_PATHS.size() - 1)
	var cache_key = "biome_battle_background_%d" % biome_i
	if _game.visual_texture_cache.has(cache_key):
		return _game.visual_texture_cache[cache_key] as Texture2D
	var art = _game._load_pixel_png(str(_game.BIOME_BATTLE_ART_PATHS[biome_i]))
	if art == null:
		return _game.BATTLE_ARENA_ART if _game.BATTLE_ARENA_ART != null else _game.make_cave_texture()
	_game.visual_texture_cache[cache_key] = art
	return art

func _battle_display_ui_scale() -> float:
	return 1.0

func _layout_battle_navigation() -> void:
	var valid_buttons: Array[Button] = []
	for button in _game.battle_nav_buttons:
		if button != null and is_instance_valid(button):
			valid_buttons.append(button)
	if valid_buttons.is_empty():
		return
	var button_w = 88.0
	var button_h = 78.0
	var gap = 8.0
	var total_width = float(valid_buttons.size()) * button_w + float(maxi(0, valid_buttons.size() - 1)) * gap
	var x = maxf(10.0, (_game.VW - total_width) * 0.5)
	for button in valid_buttons:
		button.position = Vector2(x, 44.0)
		button.size = Vector2(button_w, button_h)
		x += button_w + gap

func _register_battle_overlay_nodes() -> void:
	# Любой элемент боя попадает в одну группу: модальные окна скрывают их целиком,
	# включая отдельные статусные плашки призванных врагов.
	var nodes: Array = [
		_game.bg_rect, _game.player_visual, _game.player_block_aura, _game.player_stats_panel, _game.player_status_strip, _game.potion_bag_button, _game.potion_bag_popup, _game.player_bar, _game.player_block_bar, _game.enemy_bar, _game.enemy_ui_layer,
		_game.hp_label, _game.strength_label, _game.armor_label, _game.enemy_label, _game.floor_label, _game.biome_label, _game.gold_label, _game.equip_label,
		_game.race_icon_ui, _game.energy_panel, _game.energy_orb, _game.energy_label, _game.hand_panel, _game.hand_box, _game.potion_field_title, _game.potion_box,
		_game.potion_btn, _game.end_btn, _game.quick_reset_hint, _game.dialogue_panel, _game.inv_btn, _game.deck_btn, _game.relic_btn,
		_game.quest_btn, _game.talent_btn, _game.ach_btn, _game.journal_btn, _game.companion_btn, _game.discard_zone_panel
	]
	for node in nodes:
		if node != null and is_instance_valid(node) and node is CanvasItem:
			if not node.is_in_group("battle_overlay_hide"):
				node.add_to_group("battle_overlay_hide")
	for icon_node in _game.hud_icons:
		if icon_node != null and is_instance_valid(icon_node) and icon_node is CanvasItem:
			if not icon_node.is_in_group("battle_overlay_hide"):
				icon_node.add_to_group("battle_overlay_hide")

func _sync_modal_battle_overlay() -> void:
	# Снимок сохраняет исходную видимость и восстанавливает её только после закрытия последнего окна.
	if not _game.is_inside_tree():
		return
	var modal_active = false
	var active_modal_controls: Array = []
	for modal_candidate in [_game.settings_panel, _game.settings_window_layer]:
		if modal_candidate != null and is_instance_valid(modal_candidate) and not modal_candidate.is_queued_for_deletion():
			modal_active = true
			active_modal_controls.append(modal_candidate)
	if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer) and not _game.relic_discovery_layer.is_queued_for_deletion():
		modal_active = true
	if not modal_active:
		for entry in _game._modal_battle_visibility_snapshot:
			var saved_node = entry.get("node")
			if is_instance_valid(saved_node) and saved_node is CanvasItem and not saved_node.is_queued_for_deletion():
				saved_node.visible = bool(entry.get("visible", true))
		_game._modal_battle_visibility_snapshot.clear()
		return

	_game._register_battle_overlay_nodes()
	for active_control in active_modal_controls:
		if active_control is Control:
			active_control.z_as_relative = false
			active_control.z_index = maxi(active_control.z_index, 240)
	var battle_nodes: Array[CanvasItem] = []
	for grouped_node in _game.get_tree().get_nodes_in_group("battle_overlay_hide"):
		if is_instance_valid(grouped_node) and grouped_node is CanvasItem:
			battle_nodes.append(grouped_node as CanvasItem)
	for candidate in [_game.player_stats_panel, _game.player_status_strip, _game.player_block_aura, _game.potion_field_title, _game.potion_box, _game.potion_bag_button, _game.potion_bag_popup, _game.potion_btn, _game.enemy_ui_layer, _game.enemy_label, _game.enemy_visual, _game.intent_spr, _game.enemy_bar, _game.player_visual, _game.hand_panel, _game.hand_box, _game.energy_panel, _game.discard_zone_panel]:
		if is_instance_valid(candidate) and candidate is CanvasItem:
			battle_nodes.append(candidate as CanvasItem)
	for enemy in _game.enemies:
		if typeof(enemy) != TYPE_DICTIONARY:
			continue
		for key in ["visual", "intent", "intent_badge", "label", "bar_bg"]:
			var enemy_node = enemy.get(key)
			if is_instance_valid(enemy_node) and enemy_node is CanvasItem:
				battle_nodes.append(enemy_node as CanvasItem)

	var seen_ids: Dictionary = {}
	for entry in _game._modal_battle_visibility_snapshot:
		var old_node = entry.get("node")
		if is_instance_valid(old_node) and old_node is CanvasItem:
			seen_ids[old_node.get_instance_id()] = true
	for battle_node in battle_nodes:
		if not is_instance_valid(battle_node):
			continue
		var instance_id = battle_node.get_instance_id()
		if not seen_ids.has(instance_id):
			_game._modal_battle_visibility_snapshot.append({"node": battle_node, "visible": battle_node.visible})
			seen_ids[instance_id] = true
		battle_node.visible = false
# Энергия оформлена как фиолетовая руна-молния в стиле карт наследия.
func _activate_battle_modal(overlay: Control, modal_name: String) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	overlay.name = modal_name
	overlay.z_index = 240
	overlay.z_as_relative = false
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay:
			_game.settings_panel = null)


func _set_battle_hud_visible(is_visible: bool) -> void:
	var hud_nodes: Array = [
		_game.inv_btn, _game.deck_btn, _game.potion_btn, _game.relic_btn, _game.quest_btn, _game.talent_btn, _game.ach_btn, _game.journal_btn,
		_game.player_stats_panel, _game.player_status_strip, _game.hp_label, _game.strength_label, _game.armor_label, _game.floor_label, _game.biome_label, _game.gold_label, _game.equip_label, _game.race_icon_ui, _game.potion_shelf_backdrop, _game.potion_field_title,
		_game.potion_bag_button, _game.potion_bag_popup, _game.player_bar, _game.player_block_bar, _game.enemy_bar, _game.enemy_ui_layer, _game.energy_panel, _game.energy_orb, _game.energy_label,
		_game.hand_panel, _game.hand_box, _game.potion_box, _game.end_btn, _game.quick_reset_hint,
		_game.get_node_or_null("PileDrawV69"), _game.get_node_or_null("PileDiscardV69"), _game.get_node_or_null("PileExhaustV80")
	]
	for hud_node in hud_nodes:
		if hud_node != null and is_instance_valid(hud_node):
			hud_node.visible = is_visible
	for hud_icon in _game.hud_icons:
		if hud_icon != null and is_instance_valid(hud_icon): hud_icon.visible = is_visible
	if is_visible and not _game.run_finished:
		if _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = false
		if _game.potion_btn != null and is_instance_valid(_game.potion_btn): _game.potion_btn.visible = false
		if _game.potion_bag_button != null and is_instance_valid(_game.potion_bag_button): _game.potion_bag_button.visible = true
	else:
		_game._close_battle_potion_bag()
		if _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = false
		if _game.potion_btn != null and is_instance_valid(_game.potion_btn): _game.potion_btn.visible = false
		if _game.potion_bag_button != null and is_instance_valid(_game.potion_bag_button): _game.potion_bag_button.visible = false


func _set_battle_world_visible(is_visible: bool) -> void:
	# V92: фоновые звуки локации звучат только пока видна арена боя.
	var amb_snd = _game._architecture_modules.get("battle_ambience")
	if amb_snd != null:
		amb_snd.set_battle_active(is_visible)
	# V92: прогрев кубиков/сжигания — один раз, при первом показе арены.
	var warm = _game._architecture_modules.get("fx_warmup")
	if is_visible and warm != null:
		warm.warm_up()
	# The map is a separate travel screen; hide the active arena artwork behind it.
	for backdrop_node in _game.get_tree().get_nodes_in_group("battle_scene_backdrop"):
		if backdrop_node != null and is_instance_valid(backdrop_node) and backdrop_node is CanvasItem:
			backdrop_node.visible = is_visible
	for node in [_game.bg_rect, _game.player_visual, _game.enemy_visual, _game.enemy_ui_layer, _game.zone_tint, _game.floor_line]:
		if node != null and is_instance_valid(node) and node is CanvasItem:
			node.visible = is_visible
	for glow in _game.torch_glows:
		if glow != null and is_instance_valid(glow) and glow is CanvasItem:
			glow.visible = is_visible
	for particle in _game.dust_particles:
		if particle is Dictionary:
			var particle_node = particle.get("node")
			if particle_node != null and is_instance_valid(particle_node) and particle_node is CanvasItem:
				particle_node.visible = is_visible
	for enemy_state in _game.enemies:
		if not (enemy_state is Dictionary): continue
		for key in ["visual", "intent", "intent_badge", "label", "bar", "bar_bg", "target_button", "hover_area"]:
			var enemy_node = enemy_state.get(key)
			if enemy_node != null and is_instance_valid(enemy_node) and enemy_node is CanvasItem:
				enemy_node.visible = is_visible

func _clear_enemy_visuals() -> void:
	_game._close_battle_potion_bag()
	_game._target_selection_active = false
	_game._target_selection_card_name = ""
	_game._hovered_enemy_index = -1
	_game.target_prompt_label = null
	_game.target_cancel_button = null
	_game.locked_enemy_index = -1
	if _game.target_marker != null and is_instance_valid(_game.target_marker): _game.target_marker.queue_free()
	_game.target_marker = null
	if _game.enemy_visual and is_instance_valid(_game.enemy_visual): _game.enemy_visual.queue_free()
	_game.enemy_visual = null
	if _game.enemy_ui_layer and is_instance_valid(_game.enemy_ui_layer): _game.enemy_ui_layer.queue_free()
	_game.enemy_ui_layer = null
	for e in _game.enemies:
		if e.has("visual") and is_instance_valid(e["visual"]): e["visual"].queue_free()
		if e.has("bar") and is_instance_valid(e["bar"]): e["bar"].queue_free()
		if e.has("label") and is_instance_valid(e["label"]): e["label"].queue_free()
		if e.has("intent") and is_instance_valid(e["intent"]): e["intent"].queue_free()
		# Кнопка выбора цели и область наведения лежат в корне сцены — без явного удаления копились от боя к бою.
		if e.has("target_button") and is_instance_valid(e["target_button"]): e["target_button"].queue_free()
		if e.has("hover_area") and is_instance_valid(e["hover_area"]): e["hover_area"].queue_free()
# ПУНКТ 5: Текст врагов больше не накладывается
func _build_enemy_visuals() -> void:
	var ground = _game._battle_ground_y()
	var n = maxi(1, _game._alive_enemies().size())
	var center_x = 0.73 * _game.VW
	var enemy_zone_width = _game.VW * 0.48
	# Ширина статусной подписи подстраивается под число призванных врагов.
	# При любом количестве врагов сохраняется минимум 12 px между подписями.
	var enemy_status_gap = 24.0
	var status_width = 420.0 if n == 1 else (300.0 if n == 2 else (248.0 if n == 3 else minf(190.0, (enemy_zone_width - maxf(0.0, float(n - 1) * 18.0)) / maxf(1.0, float(n)))))
	var spread_candidate = status_width + enemy_status_gap if n > 1 else 0.0
	var spread = minf(360.0, spread_candidate)
	# Каждый враг получает свой масштаб: босс остаётся крупным и в группе с призванными мобами.
	# ПУНКТ 3: имена и полосы HP — на отдельном слое поверх спрайтов
	_game.enemy_ui_layer = Control.new()
	_game.enemy_ui_layer.position = Vector2.ZERO
	_game.enemy_ui_layer.size = Vector2(_game.VW, _game.VH)
	_game.enemy_ui_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.enemy_ui_layer.add_to_group("battle_overlay_hide")
	_game.enemy_ui_layer.z_index = 100
	_game.enemy_ui_layer.z_as_relative = false
	_game.add_child(_game.enemy_ui_layer)
	var slot_counter = 0
	for i in _game.enemies.size():
		var e: Dictionary = _game.enemies[i]
		var enemy_slot = slot_counter
		if int(e.get("hp", 0)) > 0: slot_counter += 1
		var enemy_name = str(e.get("name", ""))
		var enemy_key = enemy_name.to_lower()
		var enemy_map_key = str(e.get("map", ""))
		var enemy_is_boss = bool(e.get("is_boss", false))
		var enemy_is_small = enemy_key.contains("крыса") or enemy_key.contains("паук") or enemy_key.contains("жаб") or enemy_key.contains("черв") or enemy_key.contains("полз") or enemy_key.contains("слиз") or enemy_key.contains("осколок") or enemy_key.contains("око бездны")
		var enemy_is_large = enemy_key.contains("стату") or enemy_key.contains("голем") or enemy_key.contains("титан") or enemy_key.contains("грифон") or enemy_key.contains("великан") or enemy_key.contains("исполин") or enemy_key.contains("дракон") or enemy_key.contains("страж") or enemy_key.contains("рыцарь") or enemy_key.contains("гаргул") or enemy_key.contains("энт") or enemy_key.contains("дерев") or enemy_map_key == "golem"
		# Масштаб подбирается по силуэту существа: мелкие хищники остаются компактными,
		# гуманоиды видимы отчётливо, а големы/статуи занимают заметно больше места.
		var mob_size: String = str(_game._architecture_modules["mobs"].size_of(str(e.get("original_name", ""))))
		if mob_size == "small": enemy_is_small = true; enemy_is_large = false
		elif mob_size == "large": enemy_is_small = false; enemy_is_large = true
		elif mob_size == "medium": enemy_is_small = false; enemy_is_large = false
		var enemy_scale = 2.0
		var desired_art_height = 188.0
		var desired_art_width = 204.0
		if enemy_is_small:
			enemy_scale = 1.55
			desired_art_height = 132.0
			desired_art_width = 168.0
		elif enemy_is_large:
			enemy_scale = 2.45
			desired_art_height = 228.0
			desired_art_width = 238.0
		if n >= 5 and not enemy_is_boss:
			enemy_scale *= 0.82
			desired_art_height *= 0.82
			desired_art_width *= 0.82
		elif n >= 4 and not enemy_is_boss:
			enemy_scale *= 0.90
			desired_art_height *= 0.90
			desired_art_width *= 0.90
		if enemy_is_boss:
			enemy_scale = 2.85
			desired_art_height = 258.0
			desired_art_width = 274.0
		# V68: точная высота из таблицы HEIGHTS (Руни = 238 px) — мобы больше не «плавают» в масштабе.
		var exact_h: float = float(_game._architecture_modules["mobs"].height_of(str(e.get("original_name", ""))))
		if exact_h > 0.0 and not enemy_is_boss:
			var crowd_k: float = 0.82 if n >= 5 else (0.9 if n >= 4 else 1.0)
			desired_art_height = exact_h * crowd_k
			desired_art_width = exact_h * 1.25 * crowd_k
		elif enemy_is_boss:
			desired_art_height = 340.0
			desired_art_width = 380.0
		var x = center_x + (enemy_slot - (n - 1) / 2.0) * spread
		var e_vis = Node2D.new()
		e_vis.add_to_group("battle_overlay_hide")
		e_vis.position = Vector2(x, ground)
		e["base_pos"] = Vector2(x, ground)
		var spr = Sprite2D.new()
		spr.name = "EnemyBodySprite"
		var art: Dictionary = _game.ENEMY_ART.get(str(e["map"]), _game.ENEMY_ART["rat"])
		var enemy_tint: Color = Color("d85a57")
		if e["colors"] is Dictionary:
			if e["colors"].has("X"):
				enemy_tint = e["colors"]["X"]
			elif e["colors"].has("G"):
				enemy_tint = e["colors"]["G"]
		var supplied_enemy_texture = _game._additional_enemy_texture(str(e.get("original_name", e["name"])))
		spr.texture = supplied_enemy_texture if supplied_enemy_texture != null else _game.make_game_icon_art(str(e["name"]), "enemy", enemy_tint, str(e["map"]))
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var actual_art_height = 92.0
		if supplied_enemy_texture != null:
			var native_width = maxf(1.0, float(supplied_enemy_texture.get_width()))
			var native_height = maxf(1.0, float(supplied_enemy_texture.get_height()))
			var fit_scale = minf(desired_art_width / native_width, desired_art_height / native_height)
			spr.scale = Vector2.ONE * fit_scale
			actual_art_height = native_height * fit_scale
			spr.position = Vector2(0, -actual_art_height * 0.5)
		else:
			spr.scale = Vector2.ONE * enemy_scale
			spr.position = Vector2(0, -32.0 * enemy_scale)
			actual_art_height = 64.0 * enemy_scale
		# HP-плашка и имя ставятся относительно фактического размера PNG, а не его исходных пикселей.
		var bar_y = ground - actual_art_height - 14.0
		# V68: плашка не уезжает за верх экрана у очень высоких мобов и не налезает на стопку карт.
		var name_y = maxf(bar_y - 72.0, 14.0)
		# Не добавляем белое свечение поверх арта: оно вызывало мигание пикселей.
		if supplied_enemy_texture == null: _game.add_eye_glow(spr, -0.5, -2.5, 4.0)
		e_vis.add_child(spr)
		# V86: враги «дышат» (лёгкое сжатие/растяжение с разным ритмом), а у боссов и элиты есть пульсирующая аура.
		var amb_breath = _game._architecture_modules.get("ambient_fx")
		if amb_breath != null:
			amb_breath.breathe(spr, 0.022 if not enemy_is_boss else 0.014, randf_range(2.2, 3.2))
			if enemy_is_boss or bool(e.get("elite", false)):
				var aura_col: Color = Color("ff5a5a") if enemy_is_boss else Color("ffb040")
				var aura: Sprite2D = amb_breath.add_light(e_vis, Vector2(0, -actual_art_height * 0.5), actual_art_height * 0.9, aura_col, 0.20)
				e_vis.move_child(aura, 0)
		# Не рисуем отдельный крупный меч над врагом: намерение атаки
		# читается текстом в контекстной панели при наведении.
		var intent = Sprite2D.new()
		intent.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		intent.texture = null
		intent.position = Vector2.ZERO
		intent.z_index = 120
		intent.z_as_relative = false
		intent.visible = false
		e_vis.add_child(intent)
		e["intent"] = intent
		var shad = Polygon2D.new()
		shad.name = "EnemyGroundShadow"
		shad.polygon = _game.circle(10.0 * enemy_scale)
		shad.scale = Vector2(1.55, 0.34)
		shad.position = Vector2(0, 5)
		shad.color = Color(0, 0, 0, 0.52)
		e_vis.add_child(shad)
		# Тень рисуется под существом: ставим её первым дочерним узлом.
		e_vis.move_child(shad, 0)
		_game.add_child(e_vis)
		e["visual"] = e_vis
		if int(e.get("hp", 0)) <= 0:
			e_vis.visible = false
			e_vis.set_meta("mob_dead_fx", true)
		# Нажатие по портрету врага используется только в режиме выбора цели карты.
		# В обычном бою прозрачная кнопка скрыта и не перехватывает ввод.
		var target_btn = Button.new()
		target_btn.name = "EnemyTargetButton_%d" % i
		target_btn.text = ""
		target_btn.position = Vector2(x - status_width * 0.5, name_y - 10.0)
		target_btn.size = Vector2(status_width, ground - name_y + 132.0)
		target_btn.visible = true
		target_btn.disabled = false
		target_btn.modulate = Color(1.0, 1.0, 1.0, 0.01)
		target_btn.focus_mode = Control.FOCUS_NONE
		target_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		target_btn.z_index = 105
		target_btn.z_as_relative = false
		var target_invisible = StyleBoxFlat.new()
		target_invisible.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		target_invisible.border_color = Color(0.0, 0.0, 0.0, 0.0)
		target_invisible.set_border_width_all(0)
		target_invisible.set_corner_radius_all(0)
		target_btn.add_theme_stylebox_override("normal", target_invisible)
		target_btn.add_theme_stylebox_override("hover", target_invisible)
		target_btn.add_theme_stylebox_override("pressed", target_invisible)
		target_btn.add_theme_font_size_override("font_size", 13)
		target_btn.add_theme_color_override("font_color", Color("f5e8ff"))
		target_btn.add_theme_color_override("font_outline_color", Color("160a25"))
		target_btn.add_theme_constant_override("outline_size", 3)
		target_btn.tooltip_text = ""
		target_btn.pressed.connect(_game._on_enemy_target_button_pressed.bind(i))
		target_btn.mouse_entered.connect(func() -> void: _game._set_enemy_hud_hover(i, true))
		target_btn.mouse_exited.connect(func() -> void: _game._set_enemy_hud_hover(i, false))
		target_btn.add_to_group("battle_overlay_hide")
		_game.add_child(target_btn)
		e["target_button"] = target_btn
		# Physics hover zone follows the enemy's screen-space footprint and is independent of UI layering.
		var enemy_hover_area = Area2D.new()
		enemy_hover_area.name = "EnemyHoverArea_%d" % i
		enemy_hover_area.position = Vector2(x, (name_y - 10.0 + ground + 132.0) * 0.5)
		enemy_hover_area.input_pickable = true
		enemy_hover_area.collision_layer = 1
		enemy_hover_area.collision_mask = 0
		var enemy_hover_shape = CollisionShape2D.new()
		var enemy_hover_rect = RectangleShape2D.new()
		enemy_hover_rect.size = Vector2(status_width, ground - name_y + 142.0)
		enemy_hover_shape.shape = enemy_hover_rect
		enemy_hover_area.add_child(enemy_hover_shape)
		enemy_hover_area.mouse_entered.connect(func() -> void: _game._set_enemy_hud_hover(i, true))
		enemy_hover_area.mouse_exited.connect(func() -> void: _game._set_enemy_hud_hover(i, false))
		enemy_hover_area.add_to_group("battle_overlay_hide")
		_game.add_child(enemy_hover_area)
		e["hover_area"] = enemy_hover_area
		# V51.2: информативная панель над противником — название, HP, урон, блок и действие.
		var enemy_frame_width = status_width + (26.0 if n == 1 else 18.0)
		var enemy_frame_height = 120.0
		var enemy_hud_frame = Panel.new()
		enemy_hud_frame.name = "EnemyStatusFrameV520_%d" % i
		var enemy_plate_style = StyleBoxFlat.new()
		enemy_plate_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		enemy_plate_style.border_color = Color(0.0, 0.0, 0.0, 0.0)
		enemy_plate_style.set_border_width_all(0)
		enemy_plate_style.set_corner_radius_all(0)
		enemy_plate_style.shadow_size = 0
		enemy_hud_frame.add_theme_stylebox_override("panel", enemy_plate_style)
		# V69: панель врага в том же стиле, что и панель Руни (красный акцент вместо готической текстуры).
		var enemy_gothic_frame = Panel.new()
		enemy_gothic_frame.name = "EnemyGothicFrameV524"
		enemy_gothic_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		enemy_gothic_frame.add_theme_stylebox_override("panel", _game._architecture_modules["ui"]._make_v69_plate_style(Color("d8626c")))
		enemy_gothic_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enemy_gothic_frame.z_index = -1
		enemy_hud_frame.add_child(enemy_gothic_frame)
		enemy_hud_frame.position = Vector2(x - enemy_frame_width * 0.5, name_y - 38.0)
		enemy_hud_frame.size = Vector2(enemy_frame_width, enemy_frame_height)
		enemy_hud_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enemy_hud_frame.z_index = 110
		enemy_hud_frame.z_as_relative = false
		_game.enemy_ui_layer.add_child(enemy_hud_frame)
		enemy_hud_frame.visible = false
		e["hud_frame"] = enemy_hud_frame
		var actual_art_width = desired_art_width if supplied_enemy_texture != null else float(spr.texture.get_width()) * absf(spr.scale.x)
		var hp_bar_width = maxf(48.0, actual_art_width)
		var is_elite_or_boss = enemy_is_boss or bool(e.get("is_elite", false))
		# V69: как в Slay the Spire — полоска здоровья всегда под ногами врага, с цифрами; значок намерения над головой.
		hp_bar_width = clampf(hp_bar_width, 96.0, 230.0)
		var bar_bg = ColorRect.new()
		bar_bg.name = "EnemyHpBarV69"
		bar_bg.position = Vector2(-hp_bar_width * 0.5, 14.0)
		bar_bg.size = Vector2(hp_bar_width, 12.0)
		bar_bg.color = Color("100b1a", 0.96)
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.z_index = 119
		bar_bg.z_as_relative = false
		e_vis.add_child(bar_bg)
		var bar_edge = ColorRect.new()
		bar_edge.position = Vector2(-1.0, -1.0)
		bar_edge.size = Vector2(hp_bar_width + 2.0, 14.0)
		bar_edge.color = Color("d9ad57") if is_elite_or_boss else Color("5b4a78")
		bar_edge.show_behind_parent = true
		bar_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.add_child(bar_edge)
		var fill = ColorRect.new()
		fill.position = Vector2(1.0, 1.0)
		fill.size = Vector2(hp_bar_width - 2.0, 10.0)
		fill.color = Color("e0555f")
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.add_child(fill)
		if is_elite_or_boss:
			for phase_mark in range(1, 4):
				var phase_tick = ColorRect.new()
				phase_tick.position = Vector2(hp_bar_width * float(phase_mark) * 0.25 - 1.0, 0.0)
				phase_tick.size = Vector2(2.0, 12.0)
				phase_tick.color = Color("f3d48c", 0.96)
				phase_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
				bar_bg.add_child(phase_tick)
		var block_bar = ColorRect.new()
		block_bar.position = Vector2(1.0, 8.0)
		block_bar.size = Vector2(0.0, 3.0)
		block_bar.color = Color("63b9ff", 0.98)
		block_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.add_child(block_bar)
		var hp_text = Label.new()
		hp_text.name = "EnemyHpTextV69"
		hp_text.position = Vector2(0.0, -2.0)
		hp_text.size = Vector2(hp_bar_width, 16.0)
		hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hp_text.add_theme_font_size_override("font_size", 11)
		hp_text.add_theme_color_override("font_color", Color("fff5e8"))
		hp_text.add_theme_color_override("font_outline_color", Color("090711"))
		hp_text.add_theme_constant_override("outline_size", 4)
		hp_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.add_child(hp_text)
		e["hp_text"] = hp_text
		# Значок намерения над головой: иконка + число. Всегда виден, пока враг жив.
		var intent_badge := Control.new()
		intent_badge.name = "EnemyIntentBadgeV69"
		intent_badge.position = Vector2(-30.0, -actual_art_height - 46.0)
		intent_badge.size = Vector2(60.0, 40.0)
		intent_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intent_badge.z_index = 121
		intent_badge.z_as_relative = false
		var intent_icon := TextureRect.new()
		intent_icon.name = "Icon"
		intent_icon.position = Vector2(2.0, 2.0)
		intent_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		intent_icon.size = Vector2(34.0, 34.0)
		intent_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		intent_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		intent_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intent_badge.add_child(intent_icon)
		var intent_num := Label.new()
		intent_num.name = "Num"
		intent_num.position = Vector2(34.0, 4.0)
		intent_num.size = Vector2(28.0, 30.0)
		intent_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		intent_num.add_theme_font_size_override("font_size", 20)
		intent_num.add_theme_color_override("font_color", Color("fff0df"))
		intent_num.add_theme_color_override("font_outline_color", Color("090711"))
		intent_num.add_theme_constant_override("outline_size", 5)
		intent_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intent_badge.add_child(intent_num)
		e_vis.add_child(intent_badge)
		e["intent_badge"] = intent_badge
		e["bar"] = fill
		e["block_bar"] = block_bar
		e["bar_bg"] = bar_bg
		e["bar_frame"] = null
		e["bar_fill_max_width"] = hp_bar_width - 2.0
		var nm_lbl = Label.new()
		nm_lbl.name = "EnemyReadableStatsV512_%d" % i
		nm_lbl.position = Vector2(x - status_width * 0.5 + 14.0, name_y - 1.0)
		nm_lbl.size = Vector2(status_width - 34.0, 43.0)
		var enemy_status_font = 15 if n == 1 else (13 if n == 2 else (12 if n == 3 else 11))
		nm_lbl.add_theme_font_size_override("font_size", enemy_status_font)
		nm_lbl.add_theme_color_override("font_color", Color("fff0df"))
		nm_lbl.add_theme_color_override("font_outline_color", Color("090711", 0.98))
		nm_lbl.add_theme_constant_override("outline_size", 4)
		nm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm_lbl.clip_text = false
		nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm_lbl.z_index = 112
		nm_lbl.z_as_relative = false
		nm_lbl.tooltip_text = ""
		nm_lbl.visible = false
		_game.enemy_ui_layer.add_child(nm_lbl)
		e["label"] = nm_lbl
		var status_strip = HBoxContainer.new()
		status_strip.name = "EnemyStatusEffects_%d" % i
		status_strip.position = Vector2(x - status_width * 0.5 + 12.0, name_y + 43.0)
		status_strip.size = Vector2(status_width - 24.0, 22.0)
		status_strip.add_theme_constant_override("separation", 3)
		status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_strip.z_index = 112
		status_strip.z_as_relative = false
		status_strip.alignment = BoxContainer.ALIGNMENT_CENTER
		status_strip.visible = false
		_game.enemy_ui_layer.add_child(status_strip)
		e["status_strip"] = status_strip
		_game.enemies[i] = e
	# Подсказка и отмена показываются только когда карта требует выбрать одного врага.
	_game.target_prompt_label = Label.new()
	_game.target_prompt_label.name = "EnemyTargetPrompt"
	_game.target_prompt_label.position = Vector2(_game.VW * 0.5 - 340, _game.VH * 0.31 - 32)
	_game.target_prompt_label.size = Vector2(680, 38)
	_game.target_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_game.target_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game.target_prompt_label.add_theme_font_size_override("font_size", 22)
	_game.target_prompt_label.add_theme_color_override("font_color", Color("ead2ff"))
	_game.target_prompt_label.add_theme_color_override("font_outline_color", Color("10051b"))
	_game.target_prompt_label.add_theme_constant_override("outline_size", 5)
	_game.target_prompt_label.text = ""
	_game.target_prompt_label.visible = false
	_game.target_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.enemy_ui_layer.add_child(_game.target_prompt_label)
	_game.target_cancel_button = Button.new()
	_game.target_cancel_button.name = "CancelEnemyTargetButton"
	_game.target_cancel_button.text = "ОТМЕНА"
	_game.target_cancel_button.position = Vector2(_game.VW * 0.5 - 65, _game.VH * 0.31 + 12)
	_game.target_cancel_button.size = Vector2(130, 38)
	_game.target_cancel_button.visible = false
	_game.target_cancel_button.focus_mode = Control.FOCUS_NONE
	_game.target_cancel_button.pressed.connect(_game._on_enemy_target_cancel_pressed)
	_game.style_button(_game.target_cancel_button, Color("8e6eaa"))
	_game.enemy_ui_layer.add_child(_game.target_cancel_button)
	_game._sync_modal_battle_overlay()
func _refresh_status_icon_strip(container: HBoxContainer, entries: Array) -> void:
	if container == null or not is_instance_valid(container):
		return
	var signature_parts: Array[String] = []
	for entry_value in entries:
		var entry: Dictionary = entry_value
		signature_parts.append("%s:%s:%s" % [str(entry.get("key", "")), str(entry.get("value", 0)), str(entry.get("hint", ""))])
	var signature = "|".join(signature_parts)
	if str(container.get_meta("status_signature", "")) == signature:
		container.visible = not entries.is_empty()
		if container == _game.player_status_strip and _game.player_stats_panel != null and is_instance_valid(_game.player_stats_panel):
			_game.player_stats_panel.size.y = 150.0
			var player_frame_existing = _game.player_stats_panel.get_node_or_null("RuniBattleStatsFrameV524") as TextureRect
			if player_frame_existing != null:
				player_frame_existing.size = _game.player_stats_panel.size
		return
	container.set_meta("status_signature", signature)
	for old_child in container.get_children():
		old_child.queue_free()
	for entry_value in entries:
		var entry: Dictionary = entry_value
		var icon_key = str(entry.get("key", ""))
		var icon_texture = _game.STATUS_EFFECT_ICON_TEXTURES.get(icon_key)
		if not icon_texture is Texture2D:
			continue
		var badge = Control.new()
		badge.name = "StatusBadge_%s" % icon_key
		badge.custom_minimum_size = Vector2(28.0, 28.0)
		badge.size = Vector2(28.0, 28.0)
		badge.tooltip_text = str(entry.get("hint", icon_key))
		var icon = TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2.ZERO
		icon.position = Vector2(1.0, 1.0)
		icon.size = Vector2(26.0, 26.0)
		icon.texture = icon_texture as Texture2D
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(icon)
		var value = int(entry.get("value", 0))
		if value > 0:
			var count_label = Label.new()
			count_label.text = str(value)
			count_label.position = Vector2(16.0, 15.0)
			count_label.size = Vector2(12.0, 12.0)
			count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			count_label.add_theme_font_size_override("font_size", 9)
			count_label.add_theme_color_override("font_color", Color("fff5dd"))
			count_label.add_theme_color_override("font_outline_color", Color("090711"))
			count_label.add_theme_constant_override("outline_size", 3)
			count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(count_label)
		container.add_child(badge)
	container.visible = not entries.is_empty()
	if container == _game.player_status_strip and _game.player_stats_panel != null and is_instance_valid(_game.player_stats_panel):
		_game.player_stats_panel.size.y = 150.0
		var player_frame_existing = _game.player_stats_panel.get_node_or_null("RuniBattleStatsFrameV524") as TextureRect
		if player_frame_existing != null:
			player_frame_existing.size = _game.player_stats_panel.size

func _make_hud_stat_icon(icon_texture: Texture2D, icon_position: Vector2, hint: String) -> TextureRect:
	var icon = TextureRect.new()
	icon.name = "HeroStatIcon"
	icon.position = icon_position
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = icon_texture
	icon.size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.tooltip_text = hint
	_game.add_child(icon)
	return icon

func _update_pile_counters() -> void:
	var draw_btn = _game.get_node_or_null("PileDrawV69")
	if draw_btn != null:
		var c = draw_btn.get_node_or_null("Count") as Label
		if c != null: c.text = str(_game.deck.size())
		draw_btn.tooltip_text = "Колода добора: %d карт.\nКогда она кончится, сброс перемешается и вернётся сюда.\nНажми, чтобы посмотреть состав колоды." % _game.deck.size()
	var discard_btn = _game.get_node_or_null("PileDiscardV69")
	if discard_btn != null:
		var c2 = discard_btn.get_node_or_null("Count") as Label
		if c2 != null: c2.text = str(_game.discard.size())
		discard_btn.tooltip_text = "Сброс: %d карт.\nСюда уходят сыгранные и сброшенные карты.\nКогда колода добора пустеет, сброс перемешивается и становится новой колодой." % _game.discard.size()
	var exhaust_btn = _game.get_node_or_null("PileExhaustV80")
	if exhaust_btn != null:
		var c3 = exhaust_btn.get_node_or_null("Count") as Label
		if c3 != null: c3.text = str(_game.exhaust_pile.size())
		exhaust_btn.tooltip_text = "Сожжено: %d карт.\nСожжённые карты не вернутся в этом бою — только картами «Восставший из пепла» и «Феникс».\nПосле боя все карты снова в колоде." % _game.exhaust_pile.size()

func update_ui() -> void:
	_update_pile_counters()
	# Рука не зависит от готовности подписей и полос врагов после сетевой замены.
	_game.refresh_hand()
	if _game.energy_label and is_instance_valid(_game.energy_label): _game.energy_label.text = "ЭНЕРГИЯ %d/%d" % [_game.energy, _game._energy_capacity()]
	for pip_index in range(_game.energy_pips.size()):
		var pip = _game.energy_pips[pip_index]
		if pip != null and is_instance_valid(pip):
			pip.modulate = Color("ffffff") if pip_index < mini(_game.energy, _game.energy_pips.size()) else Color("554866", 0.82)
	if _game.energy_orb and is_instance_valid(_game.energy_orb) and _game.energy < _game._last_energy:
		var ptw = _game.create_tween()
		ptw.tween_property(_game.energy_orb, "scale", Vector2(0.22, 0.22), 0.08)
		ptw.tween_property(_game.energy_orb, "scale", Vector2(0.18, 0.18), 0.14)
	_game._last_energy = _game.energy
	if _game.floor_label and is_instance_valid(_game.floor_label): _game.floor_label.text = "Этаж %d/%d" % [_game.floor_num, _game.MAX_FLOORS]
	if _game.biome_label and is_instance_valid(_game.biome_label): _game.biome_label.text = "%s [%d/%d]" % [str(_game.biome()["name"]), _game.floor_in_biome(), _game.FLOORS_PER_BIOME]
	if _game.gold_label and is_instance_valid(_game.gold_label): _game.gold_label.text = "%d" % _game.gold
	if _game.talent_btn and is_instance_valid(_game.talent_btn):
		var talent_progress = _game._race_progress_data(_game.player_race)
		var available_talent_points = int(talent_progress.get("points", 0))
		_game.talent_btn.text = ""
		_game.talent_btn.tooltip_text = ("Таланты (%d) · Древо наследия: %s\nГорячая клавиша: T" % [available_talent_points, _game._race_heritage(_game.player_race)]) if _game.player_race != "" else "Древо талантов расы\nГорячая клавиша: T"
		var talent_dot = _game.talent_btn.get_node_or_null("NavNotificationDot") as ColorRect
		if talent_dot != null:
			talent_dot.visible = available_talent_points > 0
	if _game.equip_label and is_instance_valid(_game.equip_label):
		var txt = ""
		for slot in _game.EQUIP_SLOTS_ORDER:
			if _game.equipment.has(slot): txt += str(_game.equipment[slot]) + "\n"
		if _game.relics.size() > 0: txt += "Реликвий: %d" % _game.relics.size()
		_game.equip_label.text = txt
		_game.equip_label.tooltip_text = txt if not txt.is_empty() else "Снаряжение и реликвии появятся после первых находок."
	# HP never exceeds the displayed maximum (temporary max-HP reductions are clamped here too).
	_game.player_max_hp = maxi(1, _game.player_max_hp)
	_game.player_hp = clampi(_game.player_hp, 0, _game.player_max_hp)
	if _game.hp_label and is_instance_valid(_game.hp_label):
		_game.hp_label.text = "%d/%d" % [_game.player_hp, _game.player_max_hp]
		_game.hp_label.tooltip_text = ""
	if _game.strength_label and is_instance_valid(_game.strength_label):
		_game.strength_label.text = "%d" % _game.attack_bonus()
		_game.strength_label.tooltip_text = "Сила атаки с учётом экипировки и боевых эффектов"
	var total_armor = maxi(0, _game.player_block + _game.stone_armor + _game.armor_per_turn())
	if _game.armor_label and is_instance_valid(_game.armor_label):
		_game.armor_label.text = "%d" % total_armor
		_game.armor_label.tooltip_text = "Броня: постоянная защита и текущий блок (%d)" % _game.player_block
	if _game.player_stats_panel != null and is_instance_valid(_game.player_stats_panel):
		_game.player_stats_panel.tooltip_text = ""
	_game._refresh_status_icon_strip(_game.player_status_strip, _game._player_status_badges())
	if _game.player_bar and is_instance_valid(_game.player_bar):
		var health_fraction = clampf(float(_game.player_hp) / maxf(1.0, float(_game.player_max_hp)), 0.0, 1.0)
		var target_hp_width = 210.0 * health_fraction
		var low_hp_mix = clampf((0.55 - health_fraction) / 0.55, 0.0, 1.0)
		_game.player_bar.modulate = Color("b493e7").lerp(Color("e35463"), low_hp_mix)
		var previous_hp_width = _game.player_bar.size.x
		_game.player_bar.size = Vector2(target_hp_width, 20.0)
		if _game.player_hp_trail != null and is_instance_valid(_game.player_hp_trail):
			if target_hp_width < previous_hp_width - 0.5:
				_game.player_hp_trail.size = Vector2(maxf(_game.player_hp_trail.size.x, previous_hp_width), 20.0)
				if _game.player_hp_flash != null and is_instance_valid(_game.player_hp_flash):
					_game.player_hp_flash.size = Vector2(target_hp_width, 20.0)
					_game.player_hp_flash.color.a = 0.95
					var flash_tween = _game.create_tween()
					flash_tween.tween_property(_game.player_hp_flash, "color:a", 0.0, 0.16)
				var trail_tween = _game.create_tween()
				trail_tween.tween_interval(0.36)
				trail_tween.tween_property(_game.player_hp_trail, "size", Vector2(target_hp_width, 20.0), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				_game.player_hp_trail.size = Vector2(target_hp_width, 20.0)
	if _game.player_block_bar and is_instance_valid(_game.player_block_bar):
		var displayed_block = maxi(0, _game.player_block + _game.stone_armor + _game.armor_per_turn())
		var player_block_fraction = clampf(float(displayed_block) / maxf(1.0, float(_game.player_max_hp)), 0.0, 1.0)
		_game.player_block_bar.size = Vector2(210.0 * player_block_fraction, 4.0)
		_game.player_block_bar.visible = displayed_block > 0
	if _game.player_block_aura != null and is_instance_valid(_game.player_block_aura):
		var aura_block = maxi(0, _game.player_block + _game.stone_armor + _game.armor_per_turn())
		# V68: вместо старой ауры — щиток возле Руни (рисунок shield.png) и поза защиты.
		_game.player_block_aura.visible = false
		_update_runi_shield(aura_block)
	for e in _game.enemies:
		var max_enemy_bar_width = float(e.get("bar_fill_max_width", 112.0))
		if e.has("bar") and is_instance_valid(e["bar"]):
			var frac = maxf(0.0, float(e["hp"])) / maxf(1.0, float(e["max_hp"]))
			e["bar"].size = Vector2(max_enemy_bar_width * frac, 10.0)
			if e.has("bar_bg") and is_instance_valid(e["bar_bg"]):
				e["bar_bg"].visible = int(e.get("hp", 0)) > 0
		if e.get("hp_text") != null and is_instance_valid(e["hp_text"]):
			e["hp_text"].text = "%d / %d" % [maxi(0, int(e.get("hp", 0))), int(e.get("max_hp", 1))]
		if e.has("block_bar") and is_instance_valid(e["block_bar"]):
			var enemy_block_fraction = clampf(float(e.get("block", 0)) / maxf(1.0, float(e.get("max_hp", 1))), 0.0, 1.0)
			e["block_bar"].size = Vector2(max_enemy_bar_width * enemy_block_fraction, 3.0)
		_update_enemy_intent_badge(e)
		if e.has("label") and is_instance_valid(e["label"]):
			e["label"].text = _game._format_enemy_combat_line(e)
			# Не используем стандартную чёрную всплывающую плашку Godot: все данные видны строками над врагом.
			e["label"].tooltip_text = ""
		if e.has("status_strip") and is_instance_valid(e["status_strip"]):
			_game._refresh_status_icon_strip(e["status_strip"], _game._enemy_status_badges(e))
		if e.has("intent") and is_instance_valid(e["intent"]):
			if int(e["hp"]) <= 0: e["intent"].texture = null
			elif int(e.get("frozen", 0)) > 0 or int(e.get("freeze_weak_turns", 0)) > 0 or bool(e.get("intent_elite_weak", false)) or bool(e.get("intent_elite_poison", false)): e["intent"].texture = _game.intent_tex_ice
			elif bool(e.get("intent_block", false)): e["intent"].texture = _game.intent_tex_block
			elif bool(e.get("intent_heal", false)): e["intent"].texture = _game.intent_tex_heal
			else: e["intent"].texture = _game.intent_tex_attack
	if _game.enemy_label and is_instance_valid(_game.enemy_label):
		var enemy_lines: Array[String] = []
		for group_enemy_value in _game.enemies:
			var group_enemy: Dictionary = group_enemy_value
			if int(group_enemy.get("hp", 0)) <= 0:
				continue
			enemy_lines.append("- " + _game._format_enemy_combat_line(group_enemy))
		_game.enemy_label.text = "ВРАГИ\n" + "\n".join(enemy_lines)
	_game.refresh_potions()
# V69: значок намерения над врагом (меч + урон, щит + блок, зелье — лечение, лёд — заморозка, фиолетовый — особое действие).
func _update_enemy_intent_badge(e: Dictionary) -> void:
	var badge = e.get("intent_badge")
	if badge == null or not is_instance_valid(badge):
		return
	var icon := badge.get_node_or_null("Icon") as TextureRect
	var num := badge.get_node_or_null("Num") as Label
	if int(e.get("hp", 0)) <= 0:
		badge.visible = false
		return
	badge.visible = true
	var tex: Texture2D = _game.intent_tex_attack
	var value_text := ""
	var tint := Color(1, 1, 1, 1)
	var planned: int = int(e.get("next", 0))
	var act: String = str(e.get("mob_act", ""))
	if e.get("intent_elite_weak",false) or e.get("intent_elite_poison",false): planned = 0
	if int(e.get("frozen", 0)) > 0:
		tex = _game.intent_tex_ice
	elif act in ["shield", "bulwark", "guard_ally", "totem", "alarm"] or bool(e.get("intent_block", false)):
		tex = _game.intent_tex_block
		if int(e.get("block_intent_amount", 0)) > 0: value_text = str(int(e.get("block_intent_amount", 0)))
	elif act in ["heal", "resurrect", "incense", "rewind_ally"] or bool(e.get("intent_heal", false)):
		tex = _game.intent_tex_heal
	elif act in ["charge", "thief_wait", "hatch_wait", "rest", "dig", "brood", "puppet", "entangle", "doom", "spores", "steal", "flee", "hatch"]:
		# Особое действие, а не простой удар: фиолетовый значок с «?», детали — в подсказке при наведении.
		tint = Color(0.85, 0.6, 1.0, 1.0)
		value_text = ""
	else:
		if planned > 0: value_text = str(planned)
		if act == "double": value_text = "%d×2" % maxi(1, planned)
	if icon != null:
		icon.texture = tex
		icon.modulate = tint
	if num != null:
		num.text = value_text

func _hide_enemy_visuals_for_reward() -> void:
	# Некоторые статусные панели создаются отдельно от общего слоя врагов.
	# Скрываем все их варианты до открытия окна награды, чтобы ни одна плашка
	# не проступала поверх выбора карты/реликвии. Новая битва создаёт их заново.
	var enemy_nodes: Array = [_game.enemy_visual, _game.enemy_ui_layer, _game.enemy_label, _game.intent_spr, _game.enemy_bar]
	for candidate in enemy_nodes:
		if candidate != null and is_instance_valid(candidate) and candidate is CanvasItem:
			candidate.visible = false
	for enemy_entry in _game.enemies:
		if not (enemy_entry is Dictionary):
			continue
		for visual_key in ["visual", "intent", "label", "bar_bg", "bar", "block_bar"]:
			var enemy_node = enemy_entry.get(visual_key)
			if enemy_node != null and is_instance_valid(enemy_node) and enemy_node is CanvasItem:
				enemy_node.visible = false


# ───────────────────────── V68: щиток брони возле Руни ─────────────────────────
const SHIELD_TEX := "res://assets/fx/v68/shield.png"
const SHIELD_CRACKED_TEX := "res://assets/fx/v68/shield_cracked.png"
var _v68_shield: Sprite2D = null
var _v68_last_block: int = 0

func _update_runi_shield(block_value: int) -> void:
	if _game.player_visual == null or not is_instance_valid(_game.player_visual):
		return
	if _v68_shield == null or not is_instance_valid(_v68_shield):
		_v68_shield = Sprite2D.new()
		_v68_shield.name = "V68_RuniShield"
		_v68_shield.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_v68_shield.position = Vector2(71, -112)
		_v68_shield.z_index = 3
		_game.player_visual.add_child(_v68_shield)
	var tex_path: String = "res://assets/ember/buckler.png"
	var tex = _game._load_pixel_png(tex_path)
	if tex != null and _v68_shield.texture != tex:
		_v68_shield.texture = tex
		var k: float = 87.0 / maxf(1.0, float(tex.get_height()))
		_v68_shield.scale = Vector2(k, k)
	_v68_shield.visible = block_value > 0
	# Чем меньше брони относительно запаса — тем прозрачнее; пульсация даёт ощущение «живого» щита.
	if block_value > 0:
		var strength: float = clampf(float(block_value) / 12.0, 0.45, 1.0)
		_v68_shield.modulate = Color(1, 1, 1, strength * (0.85 + 0.15 * sin(_game.t * 3.0)))
		_v68_shield.position.y = -112.0 + sin(_game.t * 2.0) * 3.0
	# Поза защиты, пока есть броня; при её потере возвращаемся в стойку.
	var spr = _game.runi_battle_sprite
	if spr != null and is_instance_valid(spr) and spr.sprite_frames != null and spr.sprite_frames.has_animation("guard"):
		if block_value > 0 and spr.animation == "idle":
			spr.play("guard")
		elif block_value <= 0 and spr.animation == "guard":
			spr.play("idle")
	# Всплеск при получении брони.
	if block_value > _v68_last_block and _v68_shield.visible:
		var tw = _game.create_tween()
		tw.tween_property(_v68_shield, "scale", _v68_shield.scale * 1.18, 0.08)
		tw.tween_property(_v68_shield, "scale", _v68_shield.scale, 0.14)
	_v68_last_block = block_value
