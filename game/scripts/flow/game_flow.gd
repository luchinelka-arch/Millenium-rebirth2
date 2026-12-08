extends "res://scripts/core/game_module_base.gd"

## Extracted flow responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func show_title_screen() -> void:
	if _game.title_screen_layer and is_instance_valid(_game.title_screen_layer):
		_game.title_screen_layer.queue_free()
	var root = Control.new()
	root.name = "MilleniumRebirthTitleScreen"
	root.position = Vector2.ZERO
	root.size = Vector2(_game.VW, _game.VH)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(root)
	_game.title_screen_layer = root

	# Полный титульный лист из нового комплекта — без старого логотипа поверх него.
	var background = TextureRect.new()
	background.texture = _game.TITLE_BACKGROUND_ART
	background.position = Vector2.ZERO
	background.size = Vector2(_game.VW, _game.VH)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)

	var global_shade = ColorRect.new()
	global_shade.position = Vector2.ZERO
	global_shade.size = Vector2(_game.VW, _game.VH)
	global_shade.color = Color(0.006, 0.008, 0.028, 0.12)
	global_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(global_shade)

	# Два прозрачных световых слоя усиливают свечение логотипа, не меняя титульный арт.
	_game._add_title_logo_glow(root)

	# Кнопки остаются в готическом металлическом стиле, но тяжёлая подложка убрана:
	# логотип Millennium Rebirth снова полностью открыт и читается на фоне.
	var logo_rune_line := ColorRect.new()
	logo_rune_line.name = "TitleLogoRuneDivider"
	logo_rune_line.position = Vector2(_game.VW * 0.5 - 190.0, 566.0)
	logo_rune_line.size = Vector2(380.0, 2.0)
	logo_rune_line.color = Color("b79bda", 0.42)
	logo_rune_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo_rune_line)
	var logo_rune_gem := Polygon2D.new()
	logo_rune_gem.name = "TitleLogoRuneGem"
	logo_rune_gem.polygon = PackedVector2Array([Vector2(0,-5),Vector2(5,0),Vector2(0,5),Vector2(-5,0)])
	logo_rune_gem.position = Vector2(_game.VW * 0.5, 567.0)
	logo_rune_gem.color = Color("d7c3ef")
	logo_rune_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo_rune_gem)
	var button_w = 450.0
	var button_x = _game.VW * 0.5 - button_w * 0.5
	var button_h = 80.0
	var button_gap = 12.0
	var button_y = 590.0
	if FileAccess.file_exists(_game.RUN_PATH):
		var continue_btn = Button.new()
		continue_btn.text = "ПРОДОЛЖИТЬ ПУТЬ"
		continue_btn.position = Vector2(button_x, button_y)
		continue_btn.size = Vector2(button_w, button_h)
		continue_btn.add_theme_font_size_override("font_size", 17)
		_game.style_button(continue_btn, Color("9b83c5"), true, false, false)
		continue_btn.pressed.connect(_game._leave_title_and_start.bind(false))
		root.add_child(continue_btn)
		_game._reveal_title_button(continue_btn, 0.10)
		button_y += button_h + button_gap

	var new_btn = Button.new()
	new_btn.text = "НОВАЯ ИГРА"
	new_btn.position = Vector2(button_x, button_y)
	new_btn.size = Vector2(button_w, button_h)
	new_btn.add_theme_font_size_override("font_size", 17)
	_game.style_button(new_btn, Color("9b83c5"), true, false, false)
	new_btn.pressed.connect(_game._leave_title_and_start.bind(true))
	root.add_child(new_btn)
	_game._reveal_title_button(new_btn, 0.18)
	button_y += button_h + button_gap

	var achievements_btn = Button.new()
	achievements_btn.text = "ЛЕТОПИСЬ ДОСТИЖЕНИЙ"
	achievements_btn.position = Vector2(button_x, button_y)
	achievements_btn.size = Vector2(button_w, button_h)
	achievements_btn.add_theme_font_size_override("font_size", 16)
	_game.style_button(achievements_btn, Color("9b83c5"), true, false, false)
	achievements_btn.pressed.connect(_game.show_achievements)
	root.add_child(achievements_btn)
	_game._reveal_title_button(achievements_btn, 0.26)
	button_y += button_h + button_gap
	var title_divider = ColorRect.new()
	title_divider.name = "TitleMenuSectionDivider"
	title_divider.position = Vector2(button_x + 60.0, button_y + 4.0)
	title_divider.size = Vector2(button_w - 120.0, 2.0)
	title_divider.color = Color("b89be0", 0.32)
	title_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_divider)
	button_y += 16.0

	var settings_btn = Button.new()
	settings_btn.text = "НАСТРОЙКИ"
	settings_btn.position = Vector2(button_x, button_y)
	settings_btn.size = Vector2(button_w, button_h)
	settings_btn.add_theme_font_size_override("font_size", 16)
	_game.style_button(settings_btn, Color("9b83c5"), true, false, false)
	settings_btn.pressed.connect(_game.toggle_settings)
	root.add_child(settings_btn)
	_game._reveal_title_button(settings_btn, 0.34)
	button_y += button_h + button_gap

	var exit_btn = Button.new()
	exit_btn.text = "ВЫХОД"
	exit_btn.position = Vector2(button_x, button_y)
	exit_btn.size = Vector2(button_w, button_h)
	exit_btn.add_theme_font_size_override("font_size", 16)
	_game.style_button(exit_btn, Color("9b83c5"), true, false, false)
	exit_btn.pressed.connect(func() -> void: _game.get_tree().quit())
	root.add_child(exit_btn)
	_game._reveal_title_button(exit_btn, 0.42)

func _leave_title_and_start(new_run: bool) -> void:
	if _game.title_screen_layer and is_instance_valid(_game.title_screen_layer):
		_game.title_screen_layer.queue_free()
		_game.title_screen_layer = null
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		_game.settings_panel.queue_free()
	_game.settings_panel = null
	_game.settings_window_layer = null
	_game.settings_previous_panel = null
	if new_run:
		_game.delete_save_file()
	_game.start_run(new_run)

func _ready() -> void:
	# ШИРОКИЙ ЭКРАН: держим минимальный размер окна, при котором сетки и магазин не сжимаются.
	DisplayServer.window_set_min_size(Vector2i(1280, 720))
	_game.VW = 1920.0
	_game.VH = 1080.0
	_game.intent_tex_attack = _game.pixel_texture(_game.ICON_MAPS["sword"], {"X": Color("ff5544")})
	_game.intent_tex_block  = _game.pixel_texture(_game.ICON_MAPS["shield"], {"X": Color("5aa8d8")})
	_game.intent_tex_ice    = _game.pixel_texture(_game.ICON_MAPS["ice"], {"X": Color("aef2ff")})
	_game.intent_tex_heal   = _game.pixel_texture(_game.ICON_MAPS["potion"], {"X": Color("5ec27a")})
	_game.sfx_hit = _game.make_sfx_hit()
	_game.sfx_card = _game.make_sfx_card()
	_game.sfx_heal = _game.make_sfx_heal()
	_game.sfx_chest = _game.make_sfx_chest()
	_game.sfx_hurt = _game.make_sfx_hurt()
	_game.sfx_victory = _game.make_sfx_victory()
	_game.sfx_death = _game.make_sfx_death()
	_game.camera = Camera2D.new()
	_game.camera.position = Vector2(_game.VW/2, _game.VH/2)
	_game.add_child(_game.camera)
	_game.camera.make_current()
	if not _game.get_viewport().size_changed.is_connected(_game._refresh_window_canvas_metrics):
		_game.get_viewport().size_changed.connect(_game._refresh_window_canvas_metrics)

	_game.available_quests.clear()
	for q in _game.QUESTS:
		_game.available_quests.append(str(q["id"]))

	_game.load_meta()
	_game._load_radio_preferences()
	_game._apply_display_preferences()
	# Дожидаемся фактического размера максимизированного окна до размещения титульного UI.
	await _game.get_tree().process_frame
	_game._refresh_window_canvas_metrics()
	if OS.get_cmdline_user_args().has("--preview-battle"):
		_game.call_deferred("_debug_preview_battle")
	else:
		_game.show_title_screen()
		_game._ensure_global_settings_button()
		_game.ensure_music()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_game._update_enemy_hover_state()
	if _game._drag_card_index >= 0:
		if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if _game.get_global_mouse_position().distance_to(_game._drag_card_origin) >= 14.0:
				_game._drag_card_active = true
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			var dragged_index = _game._drag_card_index
			var did_drag = _game._drag_card_active
			_game._drag_card_index = -1
			_game._drag_card_active = false
			if did_drag:
				_game._suppress_card_click = true
				_game._handle_card_drop(dragged_index, _game.get_global_mouse_position())
				_game.call_deferred("_clear_card_click_suppress")
				_game.get_viewport().set_input_as_handled()
	if _game._target_selection_active and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_game.enemy_target_selected.emit(-1)
		_game.get_viewport().set_input_as_handled()
		return
	# Пролог — электронная книга: стрелки, PageUp/PageDown, пробел и колесо мыши.
	if _game.intro_overlay and is_instance_valid(_game.intro_overlay):
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				_game._finish_intro_and_open_map()
				_game.get_viewport().set_input_as_handled()
				return
			if event.keycode in [KEY_RIGHT, KEY_PAGEDOWN, KEY_SPACE]:
				# На последней странице перелистывание не должно случайно пропускать книгу.
				# Забег запускается только явной кнопкой или командой пропуска.
				_game._change_intro_page(1)
				_game.get_viewport().set_input_as_handled()
				return
			if event.keycode in [KEY_LEFT, KEY_PAGEUP, KEY_BACKSPACE]:
				_game._change_intro_page(-1)
				_game.get_viewport().set_input_as_handled()
				return
		# Не листаем пролог колесом мыши: случайная прокрутка не меняет страницы.
	# Финальный комикс листается клавишами; Escape завершает просмотр и возвращает в меню.
	if _game.ending_comic_layer and is_instance_valid(_game.ending_comic_layer):
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				_game._return_to_title_after_ending()
				_game.get_viewport().set_input_as_handled()
				return
			if event.keycode in [KEY_RIGHT, KEY_PAGEDOWN, KEY_SPACE]:
				_game._change_ending_comic_page(1)
				_game.get_viewport().set_input_as_handled()
				return
			if event.keycode in [KEY_LEFT, KEY_PAGEUP, KEY_BACKSPACE]:
				_game._change_ending_comic_page(-1)
				_game.get_viewport().set_input_as_handled()
				return
		# Колесо мыши принадлежит ScrollContainer и прокручивает текущую страницу.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		var focus_owner = _game.get_viewport().gui_get_focus_owner()
		var typing_text = focus_owner is LineEdit or focus_owner is TextEdit
		if not typing_text and _game._quick_reset_allowed():
			_game._show_restart_confirmation()
		_game.get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _game.race_talent_preview_layer != null and is_instance_valid(_game.race_talent_preview_layer):
				_game.race_talent_preview_layer.queue_free()
				_game.race_talent_preview_layer = null
				_game.get_viewport().set_input_as_handled()
				return
			if _game.settings_panel != null and is_instance_valid(_game.settings_panel) and _game.settings_panel.name == "RaceSelectionScreen":
				_game.get_viewport().set_input_as_handled()
				_game.call_deferred("_return_to_title_after_race_cancel")
				return
			if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer):
				# Escape равно отказу от предмета: события/квесты получают свой callback
				# и не теряют цепочку наград, а обычный сундук возвращается на карту.
				var escape_decline: Callable = _game.relic_discovery_layer.get_meta("after_decline", Callable())
				_game.relic_discovery_layer.queue_free()
				_game.relic_discovery_layer = null
				_game.save_run_file()
				if escape_decline.is_valid(): escape_decline.call()
				else: _game.show_map()
				_game.get_viewport().set_input_as_handled()
				return
			if _game.settings_window_layer != null and is_instance_valid(_game.settings_window_layer):
				_game.toggle_settings()
				_game.get_viewport().set_input_as_handled()
				return
			if _game.settings_panel != null and is_instance_valid(_game.settings_panel) and bool(_game.settings_panel.get_meta("escape_closable", true)):
				var escape_action_value: Variant = _game.settings_panel.get_meta("escape_action", Callable())
				if escape_action_value is Callable and escape_action_value.is_valid():
					escape_action_value.call()
					_game.get_viewport().set_input_as_handled()
					return
				var restore_potions = bool(_game.settings_panel.get_meta("restore_potion_hud", false))
				var restore_potion_button = bool(_game.settings_panel.get_meta("restore_potion_button", false))
				_game.settings_panel.queue_free()
				_game.settings_panel = null
				if not _game.run_finished:
					if _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = restore_potions or (_game.hand_box != null and _game.hand_box.visible)
					if _game.potion_btn != null and is_instance_valid(_game.potion_btn): _game.potion_btn.visible = restore_potion_button or (_game.hand_box != null and _game.hand_box.visible)
				_game.call_deferred("_sync_modal_battle_overlay")
				_game.get_viewport().set_input_as_handled()
				return
		# Быстрые клавиши доступны только в активном бою и не перехватывают ввод текста.
		var focus_owner = _game.get_viewport().gui_get_focus_owner()
		var typing_text = focus_owner is LineEdit or focus_owner is TextEdit
		if not typing_text and _game.hand_box != null and is_instance_valid(_game.hand_box) and _game.hand_box.visible and _game.settings_panel == null and _game.settings_window_layer == null:
			match event.keycode:
				KEY_SPACE:
					if not _game.busy: _game._on_end_turn()
					_game.get_viewport().set_input_as_handled()
					return
				KEY_I: _game.show_inventory()
				KEY_C: _game.show_deck_panel()
				KEY_P: _game.show_potions_panel()
				KEY_L: _game.show_relics_panel()
				KEY_Q: _game.show_quests_panel()
				KEY_T: _game.show_talent_tree()
				KEY_K: _game.show_companions_panel()
				KEY_B: _game.show_bestiary_panel()
				KEY_O: _game.show_achievements()
				_:
					pass
			if event.keycode in [KEY_I, KEY_C, KEY_P, KEY_L, KEY_Q, KEY_T, KEY_K, KEY_B, KEY_O]:
				_game.get_viewport().set_input_as_handled()
				return
		if event.keycode == KEY_F10:
			_game.toggle_settings()
			_game.get_viewport().set_input_as_handled()
			return

func _quick_reset_allowed() -> bool:
	# Быстрый сброс доступен в спокойной фазе карты/боя; во время
	# анимации, события, магазина или диалога не перехватываем R.
	if _game.player_race == "" or _game.run_finished or _game.busy: return false
	if _game.intro_overlay != null and is_instance_valid(_game.intro_overlay): return false
	if _game.ending_comic_layer != null and is_instance_valid(_game.ending_comic_layer): return false
	if _game.title_screen_layer != null and is_instance_valid(_game.title_screen_layer): return false
	if _game.settings_panel != null and is_instance_valid(_game.settings_panel): return false
	if _game.settings_window_layer != null and is_instance_valid(_game.settings_window_layer): return false
	if _game.relic_discovery_layer != null and is_instance_valid(_game.relic_discovery_layer): return false
	return true

func _process(delta: float) -> void:
	if _game.quick_reset_hint != null and is_instance_valid(_game.quick_reset_hint):
		_game.quick_reset_hint.visible = false
	_game.t += delta
	_game._update_enemy_hover_state()
	# Мягкое дыхание логотипа работает только на титульном экране и не создаёт циклических Tween.
	if _game.title_screen_layer != null and is_instance_valid(_game.title_screen_layer):
		var soft_glow = _game.title_screen_layer.get_node_or_null("TitleLogoSoftGlow") as CanvasItem
		var core_glow = _game.title_screen_layer.get_node_or_null("TitleLogoCoreGlow") as CanvasItem
		if soft_glow != null:
			soft_glow.modulate.a = 0.43 + 0.13 * sin(_game.t * 1.25)
		if core_glow != null:
			core_glow.modulate.a = 0.21 + 0.075 * sin(_game.t * 1.55 + 0.8)
	# На карте Руни слегка покачивается в idle; при движении управление передаётся tween пути.
	if _game._map_runi_sprite != null and is_instance_valid(_game._map_runi_sprite) and not _game._traveling:
		_game._map_runi_sprite.position.y = _game._map_runi_idle_base_y + sin(_game.t * 2.15) * 2.2
		_game._map_runi_sprite.rotation = sin(_game.t * 1.65) * 0.010
	if not _game.radio_mode_active and _game.music_on and _game.music_player and is_instance_valid(_game.music_player) and not _game.music_player.playing:
		_game.music_player.play()
	for i in _game.torch_glows.size():
		if is_instance_valid(_game.torch_glows[i]): _game.torch_glows[i].modulate.a = 0.5 + 0.2 * sin(_game.t * 7.0 + i * 2.1)
	if _game.player_visual and is_instance_valid(_game.player_visual):
		# Руни в бою стоит на одной опорной линии. Анимация движения используется только на карте.
		_game.player_visual.position.y = _game.base_player_pos.y
		_game.player_visual.rotation = 0.0
	if _game.player_bar != null and is_instance_valid(_game.player_bar):
		var hp_ratio_for_pulse = float(_game.player_hp) / maxf(1.0, float(_game.player_max_hp))
		_game.player_bar.modulate.a = (0.78 + 0.22 * (0.5 + 0.5 * sin(_game.t * 6.0))) if hp_ratio_for_pulse <= 0.25 else 1.0
	if _game.runi_battle_sprite != null and is_instance_valid(_game.runi_battle_sprite):
		if _game.runi_battle_sprite.animation in ["walk", "run", "move"]:
			_game._set_runi_animation("idle")
	if _game.talent_btn != null and is_instance_valid(_game.talent_btn):
		var talent_dot = _game.talent_btn.get_node_or_null("NavNotificationDot") as ColorRect
		if talent_dot != null and talent_dot.visible:
			talent_dot.modulate.a = 0.62 + 0.38 * sin(_game.t * 4.0)
	var dragged_card_unaffordable = false
	if _game._drag_card_active and _game._drag_card_index >= 0 and _game._drag_card_index < _game.hand.size():
		var dragged_info = _game.card_info(str(_game.hand[_game._drag_card_index]))
		var dragged_cost = int(dragged_info.get("cost", 0))
		if _game.all_cards_free or _game.next_card_free: dragged_cost = 0
		dragged_card_unaffordable = dragged_cost > _game.energy
	for e in _game.enemies:
		if e.has("visual") and is_instance_valid(e["visual"]): e["visual"].position.y = e["base_pos"].y + sin(_game.t * 1.7 + 1.0) * 4.0
		if e.has("target_button") and is_instance_valid(e["target_button"]):
			var target_control = e["target_button"] as Button
			var target_is_active = (_game._drag_card_active or _game._target_selection_active) and int(e.get("hp", 0)) > 0
			target_control.visible = target_is_active
			target_control.disabled = not target_is_active
			target_control.modulate = Color("ff7777") if dragged_card_unaffordable else Color.WHITE
			if dragged_card_unaffordable:
				target_control.tooltip_text = "Не хватает энергии: %d / %d" % [_game.energy, int(_game.card_info(str(_game.hand[_game._drag_card_index])).get("cost", 0))]
			else:
				target_control.tooltip_text = "Выбрать %s целью карты" % str(e.get("name", "врага"))
	# ПУНКТ 9: параллакс-слои тумана дрейфуют с разной скоростью
	for pl in _game.parallax_layers:
		if pl["node"] and is_instance_valid(pl["node"]):
			pl["node"].position.x = -_game.VW * 0.08 + fmod(_game.t * pl["speed"] + pl["off"], _game.VW * 1.16)
	# частицы пыли медленно поднимаются и тают
	for p in _game.dust_particles:
		if p["node"] and is_instance_valid(p["node"]):
			var rise: float = fmod(_game.t * p["spd"] + p["off"], 260.0)
			p["node"].position.y = p["base"].y - rise
			p["node"].position.x = p["base"].x + sin(_game.t * p["sway"] + p["off"]) * 14.0
			p["node"].modulate.a = 0.22 * (1.0 - rise / 260.0)
	_game.dust_timer -= delta
	if _game.dust_timer <= 0.0:
		_game.dust_timer = randf_range(0.4, 1.2)
		_game.spawn_dust()
func biome_index() -> int: return ((_game.floor_num - 1) / _game.FLOORS_PER_BIOME) % _game.BIOMES.size()
func floor_in_biome() -> int: return ((_game.floor_num - 1) % _game.FLOORS_PER_BIOME) + 1
func biome() -> Dictionary: return _game.BIOMES[_game.biome_index()]
func start_run(is_new_run: bool = true) -> void:
	_game._quick_reset_held = false
	_game._quick_reset_elapsed = 0.0
	_game._quick_reset_triggered = false
	_game.run_finished = false
	_game.auto_upgrades.clear()
	_game.resume_battle_on_continue = false
	# Новый забег всегда начинается с чистого древа наследия.
	# Для продолжения активного забега сохранённое древо загрузится из RUN_PATH.
	if is_new_run:
		_game.run_race_progress.clear()
	else:
		_game.run_race_progress = {}
	_game.floor_num = 1
	_game.player_hp = 40
	_game.player_max_hp = 40
	_game.player_block = 0
	_game.player_block_next = 0
	_game.stone_armor = 0
	_game.max_energy = 3
	_game.energy = 3
	_game.player_pierce_charges = 0
	_game.gold = 0
	_game.equipment = {}
	_game.relics = []
	_game.player_strength = 0
	_game.player_thorns = 0
	_game.player_regen = 0
	_game.player_lifesteal = 0
	_game.player_attack_poison = 0
	_game.player_attack_burn = 0
	_game.player_freeze_chance = 0.0
	_game.player_flat_dmg = 0
	_game.player_double_dmg = false
	_game.player_energy_per_turn = 0
	_game.player_draw_per_turn = 0
	_game.player_dodge = 0.0
	_game.player_damage_cap = 0
	_game.player_berserk = 0.0
	_game.player_crit_chance = 0.0
	_game.next_card_free = false
	_game.all_cards_free = false
	_game.revive_used = false
	_game.relics_static_done = []
	_game.enemy_burn = 0
	_game.enemy_bleed = 0
	_game.player_poison = 0
	_game.player_burn = 0
	_game.player_weak = 0
	_game.player_vuln = 0
	_game.potions = []
	_game.companions = []
	_game.biome_map = {"biome": -1, "tiers": [], "edges": []}
	_game.map_taken = [-1, -1, -1, -1, -1, -1, -1, -1, -1]
	_game.map_force_elite = false
	_game.event_battle_active = false
	_game.resume_battle_on_continue = false
	_game.player_block_damage = 0
	_game.active_quests = {}
	_game.companion_quests_done = {}
	_game._restore_pending_quest_rewards()
	_game.boss_ability_disabled = false
	_game.first_attack_done = false
	if _game.relics.has("Ключ вселенной"): _game.all_cards_free = true # РЕЛИКВИИ: все карты бесплатны первый ход (1 раз/бой)
	_game.boss_turn_counter = 0
	_game.player_frozen = 0
	_game.player_freeze_resist_turns = 0
	_game.player_freeze_resist_pending = false
	_game.player_freeze_skip_turn_pending = false
	_game.player_race = ""
	_game.player_crown_kill_heal = 0
	_game.player_crown_first_card_free = false
	_game.player_crown_first_lethal = false
	_game.player_crown_revive = false
	_game.race_crown_card_used = false
	_game.race_crown_guard_used = false
	_game.race_crown_revive_used = false
	_game.enemies.clear()
	_game.race_offers = []
	_game.race_rerolled = false
	_game.deck = ["Удар","Удар","Удар","Удар","Щит","Щит","Щит","Огненный шар","Зелье","Теневой клинок"]
	_game.discard = []
	_game.hand = []
	_game.exhaust_pile = []
	_game.starter_deck_seeded = false
	_game.busy = false
	_game.total_floor_damage = 0
	_game.floor_no_damage = true
	Engine.time_scale = 1.0
	for k in _game.quest_counters.keys(): _game.quest_counters[k] = 0

	_game.available_quests.clear()
	var starter_quest_ids: Array[String] = ["q_kill10", "q_floor5", "q_gold100"]
	for starter_id in starter_quest_ids:
		if not starter_id in _game.meta["quests_done"]: _game.available_quests.append(starter_id)

	_game.torch_glows = []
	_game.build_ui()
	_game.ensure_music()
	_game.meta["runs"] = int(_game.meta["runs"]) + 1
	_game.unlock_achievement("story_start")
	var loaded = false
	if FileAccess.file_exists(_game.RUN_PATH): loaded = _game.load_run_file()
	if loaded and _game.player_race != "":
		var resume_battle = _game.resume_battle_on_continue or _game.map_force_elite
		_game.resume_battle_on_continue = false
		if resume_battle:
			# Сейв из середины боя продолжает на том же этаже: враг появляется заново,
			# но забег, HP, колода, экипировка и статус элиты/босса сохраняются.
			_game.new_enemy()
			_game.start_turn()
		else:
			_game.show_map()
	else: _game.show_race_chooser() # РАСЫ: выбор расы при старте каждого забега (и для старых сейвов без расы)
func _finish_encounter_to_map(overlay: Control = null) -> void:
	# Идемпотентный выход: повторный клик/сигнал не запускает два перехода.
	if _game._encounter_return_pending:
		return
	_game._encounter_return_pending = true
	if overlay != null and is_instance_valid(overlay):
		overlay.hide()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.queue_free()
	_game._traveling = false
	_game.busy = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = false
		_game.end_btn.visible = false
	if _game.hand_box != null and is_instance_valid(_game.hand_box):
		_game.hand_box.visible = false
	if _game.potion_box != null and is_instance_valid(_game.potion_box):
		_game.potion_box.visible = false
	_game.save_run_file()
	_game.call_deferred("_open_map_after_encounter")

func _open_map_after_encounter() -> void:
	if not _game.is_inside_tree():
		_game._encounter_return_pending = false
		return
	_game._traveling = false
	_game.busy = false
	_game.show_map()
	_game.busy = false
	_game._encounter_return_pending = false

func _start_event_battle_after_result() -> void:
	_game.event_battle_active = true
	_game._traveling = false
	_game.busy = false
	if _game.bg_rect != null and is_instance_valid(_game.bg_rect):
		_game.bg_rect.texture = _game._battle_background_texture()
		_game.bg_rect.modulate = _game._battle_background_modulate()
	if _game.hand_box != null and is_instance_valid(_game.hand_box):
		_game.hand_box.visible = true
	if _game.potion_box != null and is_instance_valid(_game.potion_box):
		_game.potion_box.visible = true
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.visible = true
		_game.end_btn.disabled = false
	_game.save_run_file()
	_game.new_enemy()
	# new_enemy() refreshes the same biome background; explicitly unlock the first player turn.
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.visible = true
		_game.end_btn.disabled = false
	_game.start_turn()
	_game.busy = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn) and _game.player_frozen <= 0:
		_game.end_btn.disabled = false
	_game.update_ui()

func full_restart() -> void:
	_game._quick_reset_held = false
	_game._quick_reset_elapsed = 0.0
	_game._quick_reset_triggered = false
	_game._set_settings_background_controls_hidden(false)
	_game.delete_save_file()
	if _game.music_player != null and is_instance_valid(_game.music_player):
		_game.music_player.stop()
	_game.music_player = null
	_game.current_music_key = ""
	_game.sfx_players.clear()
	for child in _game.get_children():
		if child == _game.camera:
			continue
		_game.remove_child(child)
		child.queue_free()
	_game.settings_panel = null
	_game.settings_window_layer = null
	_game.settings_canvas_layer = null
	_game.settings_previous_panel = null
	_game.global_settings_layer = null
	_game.global_settings_button = null
	_game.map_layer = null
	_game.enemy_visual = null
	_game.player_visual = null
	_game.ending_comic_layer = null
	_game.ending_comic_id = ""
	_game.ending_comic_page = 0
	_game.intro_overlay = null
	_game.title_screen_layer = null
	_game.enemies.clear()
	_game.start_run(true)
