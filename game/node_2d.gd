extends "res://scripts/core/game_root_base.gd"

## Stable main-scene facade. The original public method surface remains available,
## while method implementations live in focused systems/services/presenters.

const GameBootstrapServiceScript = preload("res://scripts/flow/game_bootstrap_service.gd")

func _init() -> void:
	_bootstrap_service = GameBootstrapServiceScript.new()
	_bootstrap_service.configure(self)
	_bootstrap_service.initialize()

func _curse_card_pool() -> Array[String]:
	return _architecture_modules["race"]._curse_card_pool()

func _heritage_owner_for_card(card_name: String) -> String:
	return _architecture_modules["race"]._heritage_owner_for_card(card_name)

func _card_allowed_for_selected_heritage(card_name: String) -> bool:
	return _architecture_modules["race"]._card_allowed_for_selected_heritage(card_name)

func show_title_screen() -> void:
	_architecture_modules["flow"].show_title_screen()

func _leave_title_and_start(new_run: bool) -> void:
	_architecture_modules["flow"]._leave_title_and_start(new_run)

func _ready() -> void:
	await _architecture_modules["flow"]._ready()

func _input(event: InputEvent) -> void:
	_architecture_modules["flow"]._input(event)

func _quick_reset_allowed() -> bool:
	return _architecture_modules["flow"]._quick_reset_allowed()

func _process(delta: float) -> void:
	_architecture_modules["flow"]._process(delta)

func biome_index() -> int:
	return _architecture_modules["flow"].biome_index()

func floor_in_biome() -> int:
	return _architecture_modules["flow"].floor_in_biome()

func biome() -> Dictionary:
	return _architecture_modules["flow"].biome()

func _restore_pending_quest_rewards() -> void:
	_architecture_modules["persistence"]._restore_pending_quest_rewards()

func start_run(is_new_run: bool = true) -> void:
	_architecture_modules["flow"].start_run(is_new_run)

func load_meta() -> void:
	_architecture_modules["persistence"].load_meta()

func save_meta() -> void:
	_architecture_modules["persistence"].save_meta()

func has_achievement(id: String) -> bool:
	return _architecture_modules["persistence"].has_achievement(id)

func unlock_achievement(id: String) -> void:
	_architecture_modules["persistence"].unlock_achievement(id)

func _is_mid_battle_checkpoint() -> bool:
	return _architecture_modules["persistence"]._is_mid_battle_checkpoint()

func save_run_file() -> void:
	_architecture_modules["persistence"].save_run_file()

func load_run_file() -> bool:
	return _architecture_modules["persistence"].load_run_file()

func delete_save_file() -> void:
	_architecture_modules["persistence"].delete_save_file()

func build_ui() -> void:
	_architecture_modules["ui"].build_ui()

func _style_fantasy_panel(panel: Panel, fill: Color = Color("111522"), edge: Color = Color("8c7141"), radius: int = 14, light: bool = false) -> void:
	_architecture_modules["ui"]._style_fantasy_panel(panel, fill, edge, radius, light)

func _add_title_logo_glow(parent: Control) -> void:
	_architecture_modules["ui"]._add_title_logo_glow(parent)

func _add_title_logo_corner(parent: Control) -> void:
	_architecture_modules["ui"]._add_title_logo_corner(parent)

func _make_title_menu_item(text_value: String, tint: Color, pos: Vector2, item_size: Vector2) -> Button:
	return _architecture_modules["ui"]._make_title_menu_item(text_value, tint, pos, item_size)

func _reveal_title_button(button: Control, delay: float = 0.0) -> void:
	_architecture_modules["ui"]._reveal_title_button(button, delay)

func _attach_runi_button_feedback(button: BaseButton) -> void:
	_architecture_modules["ui"]._attach_runi_button_feedback(button)

func _runi_feedback_tint(base: Color, strength: float) -> Color:
	return _architecture_modules["ui"]._runi_feedback_tint(base, strength)

func _animate_runi_button(button: BaseButton, target_scale: Vector2, target_modulate: Color, duration: float = 0.11) -> void:
	_architecture_modules["ui"]._animate_runi_button(button, target_scale, target_modulate, duration)

func _on_runi_button_mouse_entered(button: BaseButton) -> void:
	_architecture_modules["ui"]._on_runi_button_mouse_entered(button)

func _on_runi_button_mouse_exited(button: BaseButton) -> void:
	_architecture_modules["ui"]._on_runi_button_mouse_exited(button)

func _on_runi_button_down(button: BaseButton) -> void:
	_architecture_modules["ui"]._on_runi_button_down(button)

func _on_runi_button_up(button: BaseButton) -> void:
	_architecture_modules["ui"]._on_runi_button_up(button)

func _on_runi_button_focus_entered(button: BaseButton) -> void:
	_architecture_modules["ui"]._on_runi_button_focus_entered(button)

func _on_runi_button_focus_exited(button: BaseButton) -> void:
	_architecture_modules["ui"]._on_runi_button_focus_exited(button)

func _rarity_card_frame_texture(rarity: String) -> Texture2D:
	return _architecture_modules["ui"]._rarity_card_frame_texture(rarity)

func _add_runi_card_frame(button: Control, tint: Color = Color.WHITE, rarity: String = "rare") -> void:
	_architecture_modules["ui"]._add_runi_card_frame(button, tint, rarity)

func _rarity_archive_frame_texture(rarity: String) -> Texture2D:
	return _architecture_modules["ui"]._rarity_archive_frame_texture(rarity)

func _add_runi_relic_archive_frame(cell: Control, rarity: String) -> void:
	_architecture_modules["ui"]._add_runi_relic_archive_frame(cell, rarity)

func _animate_modal_entrance(control: Control, delay: float = 0.0) -> void:
	_architecture_modules["ui"]._animate_modal_entrance(control, delay)

func _style_clean_gothic_button(btn: Button, accent: Color = Color("a98bdb")) -> void:
	_architecture_modules["ui"]._style_clean_gothic_button(btn, accent)

func _set_button_art(button: Button, art_texture: Texture2D) -> void:
	_architecture_modules["ui"]._set_button_art(button, art_texture)

func _add_scene_backdrop(parent: Control, art_texture: Texture2D, shade_alpha: float = 0.56) -> void:
	_architecture_modules["ui"]._add_scene_backdrop(parent, art_texture, shade_alpha)

func _uses_final_boss_arena() -> bool:
	return _architecture_modules["combat"]._uses_final_boss_arena()

func _battle_background_modulate() -> Color:
	return _architecture_modules["battle_ui"]._battle_background_modulate()

func _battle_background_texture() -> Texture2D:
	return _architecture_modules["battle_ui"]._battle_background_texture()

func _finish_encounter_to_map(overlay: Control = null) -> void:
	_architecture_modules["flow"]._finish_encounter_to_map(overlay)

func _open_map_after_encounter() -> void:
	_architecture_modules["flow"]._open_map_after_encounter()

func _start_event_battle_after_result() -> void:
	_architecture_modules["flow"]._start_event_battle_after_result()

func _equipment_art_texture(display_name: String, slot: String) -> Texture2D:
	return _architecture_modules["art"]._equipment_art_texture(display_name, slot)

func _race_emblem_path(rname: String) -> String:
	return _architecture_modules["art"]._race_emblem_path(rname)

func _race_art_texture(rname: String) -> Texture2D:
	return _architecture_modules["art"]._race_art_texture(rname)

func _relic_art_texture(display_name: String, rarity: String) -> Texture2D:
	return _architecture_modules["art"]._relic_art_texture(display_name, rarity)

func _fit_ui_icon_texture(texture: Texture2D, max_size: Vector2i = Vector2i(64, 64)) -> Texture2D:
	return _architecture_modules["art"]._fit_ui_icon_texture(texture, max_size)

func _mk_top_btn(txt: String, bx: float, tooltip: String, cb: Callable, icon_key: String = "") -> Button:
	return _architecture_modules["ui"]._mk_top_btn(txt, bx, tooltip, cb, icon_key)

func _battle_display_ui_scale() -> float:
	return _architecture_modules["battle_ui"]._battle_display_ui_scale()

func _layout_battle_navigation() -> void:
	_architecture_modules["battle_ui"]._layout_battle_navigation()

func _get_runi_hero_texture() -> Texture2D:
	return _architecture_modules["art"]._get_runi_hero_texture()

func _build_runi_pixel_sprite_frames() -> SpriteFrames:
	return _architecture_modules["art"]._build_runi_pixel_sprite_frames()

func _set_runi_animation(animation_name: String) -> void:
	_architecture_modules["art"]._set_runi_animation(animation_name)

func _hero_title() -> String:
	return _architecture_modules["art"]._hero_title()

func _runi_skin_id() -> String:
	return _architecture_modules["art"]._runi_skin_id()

func _on_runi_animation_finished() -> void:
	_architecture_modules["art"]._on_runi_animation_finished()

func _equipment_item_tint(display_name: String, slot: String) -> Color:
	return _architecture_modules["art"]._equipment_item_tint(display_name, slot)

func make_worn_equipment_art(display_name: String, slot: String, tint: Color) -> ImageTexture:
	return _architecture_modules["art"].make_worn_equipment_art(display_name, slot, tint)

func _add_worn_equipment_layers(target: Node2D, hero_anchor: Vector2, visual_scale: float) -> Array:
	return _architecture_modules["art"]._add_worn_equipment_layers(target, hero_anchor, visual_scale)

func refresh_hero_look() -> void:
	_architecture_modules["art"].refresh_hero_look()

func _load_pixel_png(path: String) -> Texture2D:
	return _architecture_modules["art"]._load_pixel_png(path)

func _additional_enemy_texture(enemy_name: String) -> Texture2D:
	return _architecture_modules["art"]._additional_enemy_texture(enemy_name)

func refresh_companions_visual() -> void:
	_architecture_modules["art"].refresh_companions_visual()

func add_eye_glow(spr: Sprite2D, ox: float, oy: float, r: float) -> void:
	_architecture_modules["art"].add_eye_glow(spr, ox, oy, r)

func make_cave_texture() -> ImageTexture:
	return _architecture_modules["art"].make_cave_texture()

func _cave_rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	_architecture_modules["art"]._cave_rect(img, x, y, w, h, color)

func _draw_biome_landmarks(img: Image, biome_id: int, rng: RandomNumberGenerator) -> void:
	_architecture_modules["art"]._draw_biome_landmarks(img, biome_id, rng)

func warm_light(img: Image, tp: Vector2i) -> void:
	_architecture_modules["art"].warm_light(img, tp)

func _make_radial_texture(size_px: int, inner: Color, outer: Color) -> ImageTexture:
	return _architecture_modules["art"]._make_radial_texture(size_px, inner, outer)

func _make_fog_texture(w: int, h: int, tint: Color, seed_val: int) -> ImageTexture:
	return _architecture_modules["art"]._make_fog_texture(w, h, tint, seed_val)

func _build_battle_atmosphere() -> void:
	_architecture_modules["art"]._build_battle_atmosphere()

func _refresh_zone_theme() -> void:
	_architecture_modules["art"]._refresh_zone_theme()

func pixel_texture(map: Array, colors: Dictionary) -> ImageTexture:
	return _architecture_modules["art"].pixel_texture(map, colors)

func _register_battle_overlay_nodes() -> void:
	_architecture_modules["battle_ui"]._register_battle_overlay_nodes()

func _sync_modal_battle_overlay() -> void:
	_architecture_modules["battle_ui"]._sync_modal_battle_overlay()

func make_energy_orb_texture() -> Texture2D:
	return _architecture_modules["ui"].make_energy_orb_texture()

func make_bar(pos: Vector2, color: Color) -> ColorRect:
	return _architecture_modules["ui"].make_bar(pos, color)

func make_label(pos: Vector2, text: String, size: int, color := Color.WHITE) -> Label:
	return _architecture_modules["ui"].make_label(pos, text, size, color)

func circle(r: float, n := 24) -> PackedVector2Array:
	return _architecture_modules["ui"].circle(r, n)

func _add_button_frame_ornaments(btn: Button, color: Color) -> void:
	_architecture_modules["ui"]._add_button_frame_ornaments(btn, color)

func _button_style_texture(state: String, asset_folder: String = "buttons") -> StyleBoxTexture:
	return _architecture_modules["ui"]._button_style_texture(state, asset_folder)

func style_button(btn: Button, color: Color, add_ornaments: bool = true, legacy_skin: bool = false, semantic_colors: bool = true) -> void:
	_architecture_modules["ui"].style_button(btn, color, add_ornaments, legacy_skin, semantic_colors)

func shake(amount := 6.0, dur := 0.14) -> void:
	_architecture_modules["visual"].shake(amount, dur)

func hit_stop(dur := 0.05) -> void:
	await _architecture_modules["visual"].hit_stop(dur)

func _activate_battle_modal(overlay: Control, modal_name: String) -> void:
	_architecture_modules["battle_ui"]._activate_battle_modal(overlay, modal_name)

func _set_battle_hud_visible(is_visible: bool) -> void:
	_architecture_modules["battle_ui"]._set_battle_hud_visible(is_visible)

func _set_battle_world_visible(is_visible: bool) -> void:
	_architecture_modules["battle_ui"]._set_battle_world_visible(is_visible)

func _map_add_edge_pair(pairs: Array, source_i: int, dest_i: int) -> void:
	_architecture_modules["map_generation"]._map_add_edge_pair(pairs, source_i, dest_i)

func _map_edge_pair_crosses(pairs: Array, source_i: int, dest_i: int) -> bool:
	return _architecture_modules["map_generation"]._map_edge_pair_crosses(pairs, source_i, dest_i)

func _make_sparse_map_edges(tiers: Array, required_taken: Array = [], current_tier: int = 0) -> Array:
	return _architecture_modules["map_generation"]._make_sparse_map_edges(tiers, required_taken, current_tier)

func _default_biome_map_tiers() -> Array:
	return _architecture_modules["map_generation"]._default_biome_map_tiers()

func _map_floor_type_pool(tier: int, elites_already: int) -> Array:
	return _architecture_modules["map_generation"]._map_floor_type_pool(tier, elites_already)

func _map_pick_weighted_kind(pool: Array, tier: int) -> String:
	return _architecture_modules["map_generation"]._map_pick_weighted_kind(pool, tier)

func _map_generate_layout(tiers: Array) -> Dictionary:
	return _architecture_modules["map_generation"]._map_generate_layout(tiers)

func _validate_map_layout(tiers: Array, layout_x: Array, layout_y: Array) -> bool:
	return _architecture_modules["map_generation"]._validate_map_layout(tiers, layout_x, layout_y)

func _generate_map_tiers_from_prefix(prefix: Array = []) -> Array:
	return _architecture_modules["map_generation"]._generate_map_tiers_from_prefix(prefix)

func _validate_map_tiers_legacy_v7(tiers: Array) -> bool:
	return _architecture_modules["map_generation"]._validate_map_tiers_legacy_v7(tiers)

func _validate_map_tiers(tiers: Array) -> bool:
	return _architecture_modules["map_generation"]._validate_map_tiers(tiers)

func _validate_map_edges(tiers: Array, edges: Array) -> bool:
	return _architecture_modules["map_generation"]._validate_map_edges(tiers, edges)

func _repair_map_edges() -> void:
	_architecture_modules["map_generation"]._repair_map_edges()

func _recover_blocked_map(cur_tier: int) -> void:
	_architecture_modules["map_generation"]._recover_blocked_map(cur_tier)

func _gen_biome_map() -> void:
	_architecture_modules["map_generation"]._gen_biome_map()

func _map_display_font_scale() -> float:
	return _architecture_modules["map_navigation"]._map_display_font_scale()

func _map_layout_scale() -> float:
	return _architecture_modules["map_navigation"]._map_layout_scale()

func _map_sidebar_width() -> float:
	return _architecture_modules["map_navigation"]._map_sidebar_width()

func _map_graph_rect() -> Rect2:
	return _architecture_modules["map_navigation"]._map_graph_rect()

func _map_node_pos(tier: int, idx: int) -> Vector2:
	return _architecture_modules["map_navigation"]._map_node_pos(tier, idx)

func _map_start_pos() -> Vector2:
	return _architecture_modules["map_navigation"]._map_start_pos()

func _map_boss_pos() -> Vector2:
	return _architecture_modules["map_navigation"]._map_boss_pos()

func _map_current_runi_center(cur_tier: int) -> Vector2:
	return _architecture_modules["map_navigation"]._map_current_runi_center(cur_tier)

func _map_node_available(t: int, i: int, cur_tier: int) -> bool:
	return _architecture_modules["map_navigation"]._map_node_available(t, i, cur_tier)

func _map_has_available_node(cur_tier: int) -> bool:
	return _architecture_modules["map_navigation"]._map_has_available_node(cur_tier)

func _travel_to(kind: String, target: Vector2, _runi, tier: int, idx: int) -> void:
	_architecture_modules["map_navigation"]._travel_to(kind, target, _runi, tier, idx)

func _travel_end(kind: String) -> void:
	_architecture_modules["map_navigation"]._travel_end(kind)

func _earn_quest_slot() -> void:
	_architecture_modules["map_navigation"]._earn_quest_slot()

func _add_dashed_map_route(parent: Control, a: Vector2, b: Vector2, color: Color, width: float = 5.0) -> void:
	_architecture_modules["map_navigation"]._add_dashed_map_route(parent, a, b, color, width)

func _map_kind_title(kind: String) -> String:
	return _architecture_modules["map_navigation"]._map_kind_title(kind)

func _map_kind_hint(kind: String) -> String:
	return _architecture_modules["map_navigation"]._map_kind_hint(kind)

func _map_kind_reward(kind: String) -> String:
	return _architecture_modules["map_navigation"]._map_kind_reward(kind)

func _map_next_options_summary(tier: int, node_i: int) -> String:
	return _architecture_modules["map_navigation"]._map_next_options_summary(tier, node_i)

func _map_kind_risk(kind: String) -> String:
	return _architecture_modules["map_navigation"]._map_kind_risk(kind)

func _map_available_count(cur_tier: int) -> int:
	return _architecture_modules["map_navigation"]._map_available_count(cur_tier)

func _map_panel_default() -> void:
	_architecture_modules["map_navigation"]._map_panel_default()

func _preview_map_node(kind: String, tier: int, node_i: int) -> void:
	_architecture_modules["map_navigation"]._preview_map_node(kind, tier, node_i)

func _on_map_node_hover(kind: String, tier: int, node_i: int) -> void:
	_architecture_modules["map_navigation"]._on_map_node_hover(kind, tier, node_i)

func _on_map_node_exit(tier: int, node_i: int) -> void:
	_architecture_modules["map_navigation"]._on_map_node_exit(tier, node_i)

func _toggle_map_quick_menu() -> void:
	_architecture_modules["map_navigation"]._toggle_map_quick_menu()

func _run_map_quick_menu_action(action: Callable) -> void:
	_architecture_modules["map_navigation"]._run_map_quick_menu_action(action)

func _map_build_route_list() -> Array:
	return _architecture_modules["map_navigation"]._map_build_route_list()

func _refresh_map_route_highlights() -> void:
	_architecture_modules["map_navigation"]._refresh_map_route_highlights()

func _map_start_runi_idle() -> void:
	_architecture_modules["map_navigation"]._map_start_runi_idle()

func _map_add_texture_rect(parent: Control, node_name: String, texture: Texture2D, rect_position: Vector2, rect_size: Vector2, filter: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_NEAREST) -> TextureRect:
	return _architecture_modules["map_navigation"]._map_add_texture_rect(parent, node_name, texture, rect_position, rect_size, filter)

func _map_node_texture(kind: String) -> Texture2D:
	return _architecture_modules["map_navigation"]._map_node_texture(kind)

func show_map() -> void:
	_architecture_modules["map_navigation"].show_map()

func _map_room_accent(kind: String) -> Color:
	return _architecture_modules["map_navigation"]._map_room_accent(kind)

func _map_room_button_style(kind: String, state: String = "normal") -> StyleBoxFlat:
	return _architecture_modules["map_navigation"]._map_room_button_style(kind, state)

func _map_node_apply_art_size(button: Button, target_size: Vector2) -> void:
	_architecture_modules["map_navigation"]._map_node_apply_art_size(button, target_size)

func make_map_node(kind: String) -> Button:
	return _architecture_modules["map_navigation"].make_map_node(kind)

func enter_map_node(kind: String) -> void:
	_architecture_modules["map_navigation"].enter_map_node(kind)

func _show_dialogue(text: String, duration: float = 3.0, color := Color(0.9, 0.9, 1.0)) -> void:
	await _architecture_modules["story"]._show_dialogue(text, duration, color)

func _elite_trait_for_style(style_name: String) -> String:
	return _architecture_modules["combat"]._elite_trait_for_style(style_name)

func _elite_trait_label(trait_name: String) -> String:
	return _architecture_modules["combat"]._elite_trait_label(trait_name)

func _make_enemy_from_name(nm: String, elite := false) -> Dictionary:
	return _architecture_modules["combat"]._make_enemy_from_name(nm, elite)

func new_enemy() -> void:
	_architecture_modules["combat"].new_enemy()

func _clear_enemy_visuals() -> void:
	_architecture_modules["battle_ui"]._clear_enemy_visuals()

func _build_enemy_visuals() -> void:
	_architecture_modules["battle_ui"]._build_enemy_visuals()

func _on_enemy_target_button_pressed(enemy_index: int) -> void:
	_architecture_modules["combat"]._on_enemy_target_button_pressed(enemy_index)

func _update_target_marker() -> void:
	_architecture_modules["combat"]._update_target_marker()

func _get_locked_target() -> int:
	return _architecture_modules["combat"]._get_locked_target()

func _on_enemy_target_cancel_pressed() -> void:
	_architecture_modules["combat"]._on_enemy_target_cancel_pressed()

func _request_enemy_target(card_name: String) -> int:
	return await _architecture_modules["combat"]._request_enemy_target(card_name)

func _restore_battle_baseline() -> void:
	_architecture_modules["combat"]._restore_battle_baseline()

func _effects_text(e: Dictionary) -> String:
	return _architecture_modules["combat"]._effects_text(e)

func _format_player_combat_line() -> String:
	return _architecture_modules["combat"]._format_player_combat_line()

func _format_enemy_combat_line(e: Dictionary) -> String:
	return _architecture_modules["combat"]._format_enemy_combat_line(e)

func _player_status_badges() -> Array:
	return _architecture_modules["combat"]._player_status_badges()

func _enemy_status_badges(e: Dictionary) -> Array:
	return _architecture_modules["combat"]._enemy_status_badges(e)

func _refresh_status_icon_strip(container: HBoxContainer, entries: Array) -> void:
	_architecture_modules["battle_ui"]._refresh_status_icon_strip(container, entries)

func _make_hud_stat_icon(icon_texture: Texture2D, icon_position: Vector2, hint: String) -> TextureRect:
	return _architecture_modules["battle_ui"]._make_hud_stat_icon(icon_texture, icon_position, hint)

func update_ui() -> void:
	_architecture_modules["battle_ui"].update_ui()

func _intent_text_single(e: Dictionary) -> String:
	return _architecture_modules["combat"]._intent_text_single(e)

func _consume_player_freeze_skip() -> bool:
	return _architecture_modules["combat"]._consume_player_freeze_skip()

func _consume_enemy_freeze_skip(enemy_data: Dictionary) -> bool:
	return _architecture_modules["combat"]._consume_enemy_freeze_skip(enemy_data)

func _boss_frost_reduced_damage(base_damage: int) -> int:
	return _architecture_modules["combat"]._boss_frost_reduced_damage(base_damage)

func _apply_boss_frost_attack_penalty(enemy_data: Dictionary, base_damage: int) -> int:
	return _architecture_modules["combat"]._apply_boss_frost_attack_penalty(enemy_data, base_damage)

func _apply_freeze_to_player() -> String:
	return _architecture_modules["combat"]._apply_freeze_to_player()

func _apply_freeze_to_enemy(enemy_index: int) -> String:
	return _architecture_modules["combat"]._apply_freeze_to_enemy(enemy_index)

func _tick_freeze_resistance_timers() -> void:
	_architecture_modules["combat"]._tick_freeze_resistance_timers()

func start_turn() -> void:
	await _architecture_modules["combat"].start_turn()

func draw_cards(n: int) -> void:
	_architecture_modules["deck"].draw_cards(n)

func _apply_chaos_curse() -> void:
	_architecture_modules["deck"]._apply_chaos_curse()

func _apply_curse_upkeep() -> void:
	_architecture_modules["deck"]._apply_curse_upkeep()

func attack_bonus() -> int:
	return _architecture_modules["deck"].attack_bonus()

func _alive_enemies() -> Array:
	return _architecture_modules["combat"]._alive_enemies()

func deal_damage_to(e_idx: int, dmg: int, ignore_block := false) -> void:
	_architecture_modules["combat"].deal_damage_to(e_idx, dmg, ignore_block)

func _all_enemies_dead() -> bool:
	return _architecture_modules["combat"]._all_enemies_dead()

func _choose_discard_cards(amount: int) -> void:
	await _architecture_modules["deck"]._choose_discard_cards(amount)

func _spawn_runi_skill_vfx(info: Dictionary) -> void:
	_architecture_modules["visual"]._spawn_runi_skill_vfx(info)

func play_card(i: int, forced_target_index: int = -1) -> void:
	var coop_card: Node = NetSession.battle()
	var coop_card_open: bool = coop_card != null and coop_card.before_action()
	var coop_peek: Node = NetSession.peek()
	var energy_before: int = energy
	var hand_before: int = hand.size()
	var played_name: String = str(hand[i]) if i >= 0 and i < hand.size() else ""
	await _architecture_modules["deck"].play_card(i, forced_target_index)
	# Кооп: напарник видит, какую карту я разыграл (карта реально ушла из руки и потратила энергию).
	if coop_peek != null and played_name != "" and (energy < energy_before or hand.size() < hand_before):
		var target_name := ""
		if forced_target_index >= 0 and forced_target_index < enemies.size():
			target_name = str(enemies[forced_target_index].get("name", ""))
		elif locked_enemy_index >= 0 and locked_enemy_index < enemies.size():
			target_name = str(enemies[locked_enemy_index].get("name", ""))
		coop_peek.announce_card(played_name, target_name)
	if coop_card != null: coop_card.after_action(coop_card_open)

func use_potion(i: int) -> void:
	var coop_potion: Node = NetSession.battle()
	var coop_potion_open: bool = coop_potion != null and coop_potion.before_action()
	_architecture_modules["inventory"].use_potion(i)
	if coop_potion != null: coop_potion.after_action(coop_potion_open)

func _play_boss_summon_voice() -> void:
	_architecture_modules["audio"]._play_boss_summon_voice()

func _on_end_turn() -> void:
	await _architecture_modules["combat"]._on_end_turn()

func _hide_enemy_visuals_for_reward() -> void:
	_architecture_modules["battle_ui"]._hide_enemy_visuals_for_reward()

func win_floor() -> void:
	_architecture_modules["rewards"].win_floor()

func _roll_card_picks(table: Array, count: int) -> Array:
	return _architecture_modules["rewards"]._roll_card_picks(table, count)

func _get_reward_table(is_boss: bool, is_elite: bool) -> Array:
	return _architecture_modules["rewards"]._get_reward_table(is_boss, is_elite)

func _story_arc_for_biome(biome_i: int) -> Dictionary:
	return _architecture_modules["rewards"]._story_arc_for_biome(biome_i)

func _show_biome_transition() -> void:
	_architecture_modules["rewards"]._show_biome_transition()

func _companion_banter_for_biome(biome_i: int) -> String:
	return _architecture_modules["rewards"]._companion_banter_for_biome(biome_i)

func _make_visual_choice_button(parent: Control, pos: Vector2, button_size: Vector2, title_text: String, description: String, icon_texture: Texture2D, accent: Color, disabled: bool = false, frame_rarity: String = "rare") -> Button:
	return _architecture_modules["rewards"]._make_visual_choice_button(parent, pos, button_size, title_text, description, icon_texture, accent, disabled, frame_rarity)

func _show_battle_reward(picks: Array, is_boss: bool, was_elite: bool) -> void:
	_architecture_modules["rewards"]._show_battle_reward(picks, is_boss, was_elite)

func _apply_boss_instant_reward(kind: String, overlay: Control) -> void:
	_architecture_modules["rewards"]._apply_boss_instant_reward(kind, overlay)

func _finish_boss_reward(overlay: Control) -> void:
	_architecture_modules["rewards"]._finish_boss_reward(overlay)

func _show_boss_instant_rewards() -> void:
	_architecture_modules["rewards"]._show_boss_instant_rewards()

func _show_relic_choice(is_elite_reward: bool = false) -> void:
	_architecture_modules["rewards"]._show_relic_choice(is_elite_reward)

func _relic_lore_for(rname: String) -> String:
	return _architecture_modules["rewards"]._relic_lore_for(rname)

func _show_relic_acquired(rname: String, after_accept: Callable = Callable(), after_decline: Callable = Callable()) -> void:
	_architecture_modules["rewards"]._show_relic_acquired(rname, after_accept, after_decline)

func _play_ending_theme() -> void:
	_architecture_modules["audio"]._play_ending_theme()

func show_ending_comic(ending: String) -> void:
	_architecture_modules["story"].show_ending_comic(ending)

func _change_ending_comic_page(step: int) -> void:
	_architecture_modules["story"]._change_ending_comic_page(step)

func _load_story_page_texture(path: String) -> Texture2D:
	return _architecture_modules["story"]._load_story_page_texture(path)

func _add_story_book_background(root: Control, accent: Color) -> void:
	_architecture_modules["story"]._add_story_book_background(root, accent)

func _add_story_book_header(root: Control, title_text: String, page_index: int, total_pages: int, accent: Color) -> void:
	_architecture_modules["story"]._add_story_book_header(root, title_text, page_index, total_pages, accent)

func _add_story_book_page(root: Control, page_path: String, accent: Color, top_offset: float = 72.0, bottom_reserved: float = 96.0) -> bool:
	return _architecture_modules["story"]._add_story_book_page(root, page_path, accent, top_offset, bottom_reserved)

func _render_ending_comic_page() -> void:
	_architecture_modules["story"]._render_ending_comic_page()

func _restore_player_music_after_ending() -> void:
	_architecture_modules["story"]._restore_player_music_after_ending()

func _finish_ending_comic(start_new_run: bool) -> void:
	_architecture_modules["story"]._finish_ending_comic(start_new_run)

func _return_to_title_after_ending() -> void:
	_architecture_modules["story"]._return_to_title_after_ending()

func show_ending() -> void:
	_architecture_modules["story"].show_ending()

func full_restart() -> void:
	_architecture_modules["flow"].full_restart()

func _roll_shop() -> void:
	_architecture_modules["rooms"]._roll_shop()

func _refill_shop_card_slot(slot_index: int) -> void:
	_architecture_modules["rooms"]._refill_shop_card_slot(slot_index)

func _refill_shop_item_slot(slot_index: int) -> void:
	_architecture_modules["rooms"]._refill_shop_item_slot(slot_index)

func _play_external_audio(path: String, extra_volume_db: float = 0.0) -> void:
	_architecture_modules["audio"]._play_external_audio(path, extra_volume_db)

func _play_ui_hover() -> void:
	_architecture_modules["audio"]._play_ui_hover()

func _play_ui_select() -> void:
	_architecture_modules["audio"]._play_ui_select()

func _play_shop_enter_sound() -> void:
	_architecture_modules["audio"]._play_shop_enter_sound()

func _play_shop_purchase_sound() -> void:
	_architecture_modules["audio"]._play_shop_purchase_sound()

func _start_campfire_ambience() -> void:
	_architecture_modules["audio"]._start_campfire_ambience()

func _stop_campfire_ambience() -> void:
	_architecture_modules["audio"]._stop_campfire_ambience()

func _set_radio_playlist_mode(playlist: bool) -> void:
	_architecture_modules["audio"]._set_radio_playlist_mode(playlist)

func _shop_need_more_gold() -> void:
	_architecture_modules["rooms"]._shop_need_more_gold()

func _set_shop_dialogue_reply(reply: Label, answer: String) -> void:
	_architecture_modules["rooms"]._set_shop_dialogue_reply(reply, answer)

func _show_shopkeeper_dialogue(shop_overlay: Control) -> void:
	_architecture_modules["rooms"]._show_shopkeeper_dialogue(shop_overlay)

func show_shop_room(is_reroll := false) -> void:
	_architecture_modules["rooms"].show_shop_room(is_reroll)

func _deck_replace(old: String, new: String) -> void:
	_architecture_modules["deck"]._deck_replace(old, new)

func _deck_remove_one(cname: String) -> void:
	_architecture_modules["deck"]._deck_remove_one(cname)

func show_card_chooser(title: String, only_upgradable: bool, cb: Callable) -> void:
	_architecture_modules["deck"].show_card_chooser(title, only_upgradable, cb)

func _generated_card_upgrade_values(info: Dictionary) -> Dictionary:
	return _architecture_modules["deck"]._generated_card_upgrade_values(info)

func _card_upgrade_preview_text(card_name: String) -> String:
	return _architecture_modules["deck"]._card_upgrade_preview_text(card_name)

func _style_upgrade_action_button(button: Button, accent: Color, pulse: bool = true) -> void:
	_architecture_modules["deck"]._style_upgrade_action_button(button, accent, pulse)

func show_upgrade_chooser() -> void:
	_architecture_modules["deck"].show_upgrade_chooser()

func put_on(ename: String) -> void:
	_architecture_modules["inventory"].put_on(ename)

func _race_heritage(rname: String) -> String:
	return _architecture_modules["race"]._race_heritage(rname)

func _heritage_branch_summary(heritage: String, index: int) -> String:
	return _architecture_modules["race"]._heritage_branch_summary(heritage, index)

func _race_progress_data(rname: String) -> Dictionary:
	return _architecture_modules["race"]._race_progress_data(rname)

func _store_race_progress(rname: String, progress: Dictionary) -> void:
	_architecture_modules["race"]._store_race_progress(rname, progress)

func _ensure_race_progress(rname: String) -> Dictionary:
	return _architecture_modules["race"]._ensure_race_progress(rname)

func _talent_is_combat() -> bool:
	return _architecture_modules["race"]._talent_is_combat()

func _race_crown_cost(rname: String) -> int:
	return _architecture_modules["race"]._race_crown_cost(rname)

func _race_crown_definition(rname: String) -> Dictionary:
	return _architecture_modules["race"]._race_crown_definition(rname)

func _apply_race_talent_effect(eff: Dictionary) -> void:
	_architecture_modules["race"]._apply_race_talent_effect(eff)

func _apply_race_crown_effect() -> void:
	_architecture_modules["race"]._apply_race_crown_effect()

func _try_race_crown_survival() -> bool:
	return _architecture_modules["race"]._try_race_crown_survival()

func _apply_saved_race_progress() -> void:
	_architecture_modules["race"]._apply_saved_race_progress()

func _grant_race_talent_points(amount: int, reason: String) -> void:
	_architecture_modules["race"]._grant_race_talent_points(amount, reason)

func _heritage_all_talents_bought() -> bool:
	return _architecture_modules["race"]._heritage_all_talents_bought()

func _talent_art_texture(talent: Dictionary) -> Texture2D:
	return _architecture_modules["race"]._talent_art_texture(talent)

func _talent_branch_accent(talent: Dictionary) -> Color:
	return _architecture_modules["race"]._talent_branch_accent(talent)

func _show_race_talent_detail(talent: Dictionary) -> void:
	_architecture_modules["race"]._show_race_talent_detail(talent)

func _buy_selected_race_talent() -> void:
	_architecture_modules["race"]._buy_selected_race_talent()

func _style_race_tree_scrollbar(scroll: ScrollContainer) -> void:
	_architecture_modules["race"]._style_race_tree_scrollbar(scroll)

func show_talent_tree(race_override: String = "", read_only_preview: bool = false, preview_parent: Control = null) -> void:
	_architecture_modules["heritage_ui"].show_tree(race_override, read_only_preview, preview_parent)

func _unlock_race_talent(tid: String) -> void:
	_architecture_modules["race"]._unlock_race_talent(tid)

func _buy_race_crown() -> void:
	_architecture_modules["race"]._buy_race_crown()

func _unlock_talent(tid: String) -> void:
	_architecture_modules["race"]._unlock_talent(tid)

func _item_uid(category: String, display_name: String) -> String:
	return _architecture_modules["inventory"]._item_uid(category, display_name)

func _same_catalog_item(category_a: String, name_a: String, category_b: String, name_b: String) -> bool:
	return _architecture_modules["inventory"]._same_catalog_item(category_a, name_a, category_b, name_b)

func _card_synergy_class(info: Dictionary) -> String:
	return _architecture_modules["deck"]._card_synergy_class(info)

func _apply_card_synergy(info: Dictionary, synergy_class: String) -> Dictionary:
	return _architecture_modules["deck"]._apply_card_synergy(info, synergy_class)

func _relic_value(effect_name: String) -> int:
	return _architecture_modules["inventory"]._relic_value(effect_name)

func _equipment_bonus(stat: String) -> float:
	return _architecture_modules["inventory"]._equipment_bonus(stat)

func _crit_multiplier() -> float:
	return _architecture_modules["inventory"]._crit_multiplier()

func _energy_capacity() -> int:
	return _architecture_modules["inventory"]._energy_capacity()

func _try_relic_revive() -> bool:
	return _architecture_modules["inventory"]._try_relic_revive()

func _inventory_bonus_summary() -> String:
	return _architecture_modules["inventory"]._inventory_bonus_summary()

func armor_per_turn() -> int:
	return _architecture_modules["inventory"].armor_per_turn()

func _current_biome_scene_texture() -> Texture2D:
	return _architecture_modules["art"]._current_biome_scene_texture()

func _event_scene_texture(event_data: Dictionary) -> Texture2D:
	return _architecture_modules["rooms"]._event_scene_texture(event_data)

func _event_choice_art(choice: Dictionary) -> Texture2D:
	return _architecture_modules["rooms"]._event_choice_art(choice)

func _style_event_dialog_surface(panel: Panel, fill: Color = Color("100c1b", 0.92), radius: int = 16, accent: Color = Color("9874c8")) -> void:
	_architecture_modules["rooms"]._style_event_dialog_surface(panel, fill, radius, accent)

func show_event_room() -> void:
	_architecture_modules["rooms"].show_event_room()

func _show_wanderer(w: Dictionary) -> void:
	_architecture_modules["rooms"]._show_wanderer(w)

func _advance_wanderer_story(next_button: Button, story_label: Label, overlay: Control, story: Array, wanderer: Dictionary) -> void:
	_architecture_modules["rooms"]._advance_wanderer_story(next_button, story_label, overlay, story, wanderer)

func _resolve_wanderer_gift(w: Dictionary) -> void:
	_architecture_modules["rooms"]._resolve_wanderer_gift(w)

func event_effect_preview(eff: Dictionary, event_type: String = "neutral") -> Dictionary:
	return _architecture_modules["rooms"].event_effect_preview(eff, event_type)
func event_choice_text(text: String, eff: Dictionary, event_type: String = "neutral") -> String:
	return _architecture_modules["rooms"].event_choice_text(text, eff, event_type)
func event_resolve(eff: Dictionary, overlay: Control, event_type: String = "neutral") -> void:
	_architecture_modules["rooms"].event_resolve(eff, overlay, event_type)

func _show_optional_event_rewards(rewards: Array, reward_index: int, outcome_lines: Array, start_battle: bool) -> void:
	_architecture_modules["rooms"]._show_optional_event_rewards(rewards, reward_index, outcome_lines, start_battle)

func _show_event_result(lines: Array, start_battle: bool) -> void:
	_architecture_modules["rooms"]._show_event_result(lines, start_battle)

func _show_companion_event(npc: String, overlay: Control) -> void:
	_architecture_modules["rooms"]._show_companion_event(npc, overlay)

func _roll_chest_equipment(excluded: Array = []) -> String:
	return _architecture_modules["rooms"]._roll_chest_equipment(excluded)

func _build_chest_equipment_card(item_name: String, overlay: Control, card_size: Vector2) -> Button:
	return _architecture_modules["rooms"]._build_chest_equipment_card(item_name, overlay, card_size)

func show_chest_room() -> void:
	_architecture_modules["rooms"].show_chest_room()

func roll_loot_card() -> String:
	return _architecture_modules["rooms"].roll_loot_card()

func _show_curse_removal_chooser(return_to_shop: bool = false) -> void:
	_architecture_modules["rooms"]._show_curse_removal_chooser(return_to_shop)

func _make_campfire_action_button(parent: Control, pos: Vector2, button_size: Vector2, title_text: String, description: String, icon_texture: Texture2D, accent: Color, disabled: bool = false) -> Button:
	return _architecture_modules["rooms"]._make_campfire_action_button(parent, pos, button_size, title_text, description, icon_texture, accent, disabled)

func show_rest_room() -> void:
	_architecture_modules["rooms"].show_rest_room()

func _card_duration_note(info: Dictionary) -> Dictionary:
	return _architecture_modules["deck"]._card_duration_note(info)

func _card_energy_impact_score(info: Dictionary) -> float:
	return _architecture_modules["deck"]._card_energy_impact_score(info)

func _balanced_card_energy_cost(card_name: String, info: Dictionary) -> int:
	return _architecture_modules["deck"]._balanced_card_energy_cost(card_name, info)

func card_info(cname: String) -> Dictionary:
	return _architecture_modules["deck"].card_info(cname)

func upgrade_card(cname: String) -> String:
	return _architecture_modules["deck"].upgrade_card(cname)

func _talents_summary() -> String:
	return _architecture_modules["inventory"]._talents_summary()

func _class_name() -> String:
	return _architecture_modules["inventory"]._class_name()

func _art_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	_architecture_modules["art"]._art_rect(img, x, y, w, h, col)

func _art_circle(img: Image, cx: int, cy: int, radius: int, col: Color, inner_radius: int = -1) -> void:
	_architecture_modules["art"]._art_circle(img, cx, cy, radius, col, inner_radius)

func _art_line(img: Image, a: Vector2i, b: Vector2i, col: Color, thickness: int = 1) -> void:
	_architecture_modules["art"]._art_line(img, a, b, col, thickness)

func make_game_icon_art(display_name: String, category: String, tint: Color, variant: String = "") -> Texture2D:
	return _architecture_modules["art"].make_game_icon_art(display_name, category, tint, variant)

func _card_art_file(info: Dictionary, title_text: String) -> String:
	return _architecture_modules["art"]._card_art_file(info, title_text)

func _card_art_texture(info: Dictionary, title_text: String) -> Texture2D:
	return _architecture_modules["art"]._card_art_texture(info, title_text)

func _card_frame_texture(rarity: String) -> Texture2D:
	return _architecture_modules["art"]._card_frame_texture(rarity)

func make_card_frame(info: Dictionary, title_text: String, show_affordability: bool = false, requested_size: Vector2 = Vector2(186, 260)) -> Button:
	return _architecture_modules["art"].make_card_frame(info, title_text, show_affordability, requested_size)

func refresh_hand() -> void:
	_architecture_modules["deck"].refresh_hand()

func _potion_art_texture(potion_info: Dictionary) -> Texture2D:
	return _architecture_modules["art"]._potion_art_texture(potion_info)

func _potion_pixel_icon_texture(potion_info: Dictionary) -> Texture2D:
	return _architecture_modules["art"]._potion_pixel_icon_texture(potion_info)

func refresh_potions() -> void:
	_architecture_modules["inventory"].refresh_potions()

func _toggle_battle_potion_bag() -> void:
	_architecture_modules["inventory"]._toggle_battle_potion_bag()

func _close_battle_potion_bag() -> void:
	_architecture_modules["inventory"]._close_battle_potion_bag()

func _show_battle_potion_bag() -> void:
	_architecture_modules["inventory"]._show_battle_potion_bag()

func _roll_race_offers(excluded_races: Array = []) -> Array:
	return _architecture_modules["race"]._roll_race_offers(excluded_races)

func _return_to_title_after_race_cancel() -> void:
	await _architecture_modules["race"]._return_to_title_after_race_cancel()

func _show_race_talent_preview(rname: String, owner_overlay: Control) -> void:
	_architecture_modules["race"]._show_race_talent_preview(rname, owner_overlay)

func _create_modal_screen(screen_name: String, background_color: Color = Color(0, 0, 0, 0), layer: int = 180) -> Control:
	return _architecture_modules["ui"]._create_modal_screen(screen_name, background_color, layer)

func _mount_primary_ui_layer(modal: Control) -> void:
	_architecture_modules["ui"]._mount_primary_ui_layer(modal)

func show_race_chooser() -> void:
	_architecture_modules["race"].show_race_chooser()

func show_race_chooser_legacy() -> void:
	_architecture_modules["race"].show_race_chooser_legacy()

func _pack_reveal(node: Control, delay: float) -> void:
	_architecture_modules["race"]._pack_reveal(node, delay)

func _soft_reveal_race_card(node: Control, delay: float) -> void:
	_architecture_modules["race"]._soft_reveal_race_card(node, delay)

func _race_starter_deck(rname: String) -> Array:
	return _architecture_modules["race"]._race_starter_deck(rname)

func _load_card_pile(value: Variant) -> Array:
	return _architecture_modules["deck"]._load_card_pile(value)

func _card_inventory_total() -> int:
	return _architecture_modules["deck"]._card_inventory_total()

func _ensure_race_starter_deck_integrity() -> bool:
	return _architecture_modules["race"]._ensure_race_starter_deck_integrity()

func _decorate_race_dropdown_checkmark(option: OptionButton) -> void:
	if option == null or not is_instance_valid(option):
		return
	var popup := option.get_popup()
	if popup == null:
		return
	var check_icon: Texture2D = make_game_icon_art("checkmark", "achievement", Color("9ce5b5"), "achievement_checkmark")
	for item_index in range(option.item_count):
		popup.set_item_as_checkable(item_index, false)
		popup.set_item_as_radio_checkable(item_index, false)
		popup.set_item_icon(item_index, check_icon if item_index == option.selected else null)

func _update_help_race_detail(option: OptionButton, detail: Label) -> void:
	_architecture_modules["race"]._update_help_race_detail(option, detail)
	_decorate_race_dropdown_checkmark(option)

func _filter_help_races(query: String, option: OptionButton, detail: Label) -> void:
	_architecture_modules["race"]._filter_help_races(query, option, detail)
	_decorate_race_dropdown_checkmark(option)

func _pick_race(rname: String, overlay: Control) -> void:
	_architecture_modules["race"]._pick_race(rname, overlay)

func _apply_race(rname: String) -> void:
	_architecture_modules["race"]._apply_race(rname)

func _race_name() -> String:
	return _architecture_modules["race"]._race_name()

func show_intro() -> void:
	_architecture_modules["story"].show_intro()

func _change_intro_page(step: int) -> void:
	_architecture_modules["story"]._change_intro_page(step)

func _render_intro_scene() -> void:
	_architecture_modules["story"]._render_intro_scene()

func _finish_intro_and_open_map() -> void:
	_architecture_modules["story"]._finish_intro_and_open_map()

func show_boss_dialogue() -> void:
	_architecture_modules["story"].show_boss_dialogue()

func _boss_reply(eff: String, reply: String, overlay: Control, player_line: String) -> void:
	_architecture_modules["story"]._boss_reply(eff, reply, overlay, player_line)

func _apply_boss_choice(eff: String) -> void:
	_architecture_modules["story"]._apply_boss_choice(eff)

func game_over() -> void:
	_architecture_modules["story"].game_over()

func show_help() -> void:
	_architecture_modules["ui"].show_help()

func show_relics_panel() -> void:
	_architecture_modules["inventory"].show_relics_panel()

func show_inventory() -> void:
	_architecture_modules["inventory"].show_inventory()

func show_equip_panel() -> void:
	_architecture_modules["inventory"].show_equip_panel()

func _confirm_unequip(slot: String, en: String) -> void:
	_architecture_modules["inventory"]._confirm_unequip(slot, en)

func show_deck_panel() -> void:
	_architecture_modules["inventory"].show_deck_panel()

func show_potion_replace_dialog(new_potion: String, on_replace: Callable, on_cancel: Callable = Callable()) -> void:
	_architecture_modules["inventory"].show_potion_replace_dialog(new_potion, on_replace, on_cancel)

func show_potions_panel() -> void:
	_architecture_modules["inventory"].show_potions_panel()

func show_quests_panel() -> void:
	_architecture_modules["quests"].show_quests_panel()

func _make_quest_row(q: Dictionary, active: bool) -> Button:
	return _architecture_modules["quests"]._make_quest_row(q, active)

func show_quests_panel_refresh() -> void:
	_architecture_modules["quests"].show_quests_panel_refresh()

func abandon_quest(qid: String) -> bool:
	return _architecture_modules["quests"].abandon_quest(qid)

func _track_quest(qid: String) -> void:
	_architecture_modules["quests"]._track_quest(qid)

func _quest_reward_str(r: Dictionary) -> String:
	return _architecture_modules["quests"]._quest_reward_str(r)

func _run_has_cursed_cards() -> bool:
	return _architecture_modules["quests"]._run_has_cursed_cards()

func check_quests() -> void:
	_architecture_modules["quests"].check_quests()

func _grant_quest_reward(q: Dictionary) -> String:
	return _architecture_modules["quests"]._grant_quest_reward(q)

func _obtain_relic(rname: String) -> void:
	_architecture_modules["inventory"]._obtain_relic(rname)

func _relic_static_apply(rname: String) -> void:
	_architecture_modules["inventory"]._relic_static_apply(rname)

func _update_companion_quests() -> void:
	_architecture_modules["quests"]._update_companion_quests()

func _claim_quest_reward(q: Dictionary) -> void:
	_architecture_modules["quests"]._claim_quest_reward(q)

func _mark_enemy_seen(enemy_name_value: String) -> void:
	_architecture_modules["quests"]._mark_enemy_seen(enemy_name_value)

func _enemy_catalog() -> Array:
	return _architecture_modules["quests"]._enemy_catalog()

func _enemy_journal_texture(def: Dictionary, discovered: bool) -> Texture2D:
	return _architecture_modules["quests"]._enemy_journal_texture(def, discovered)

func _enemy_journal_lore(def: Dictionary) -> String:
	return _architecture_modules["quests"]._enemy_journal_lore(def)

func _bestiary_normal_stats(def: Dictionary, biome_idx: int) -> Vector2i:
	return _architecture_modules["quests"]._bestiary_normal_stats(def, biome_idx)

func show_bestiary_panel() -> void:
	_architecture_modules["quests"].show_bestiary_panel()

func _achievement_emblem_texture(achievement_id: String) -> Texture2D:
	# Prefer a dedicated, optically centered V60 emblem when the art pack is installed.
	# companion_1 deliberately shares the friend artwork.
	# V84: новые медальоны V82 важнее; иначе — набор V60.
	var v82_path := "res://assets/ui/v82/achievement_icons/achievement_%s.png" % achievement_id
	if ResourceLoader.exists(v82_path):
		var v82_icon := load(v82_path) as Texture2D
		if v82_icon != null:
			return v82_icon
	var slug := "friend" if achievement_id == "companion_1" else achievement_id
	var path := "res://assets/ui/v60/achievement_icons/achievement_%s.png" % slug
	if ResourceLoader.exists(path):
		var icon := load(path) as Texture2D
		if icon != null:
			return icon
	return _architecture_modules["art"].make_achievement_emblem_texture(achievement_id)

func _make_achievement_emblem_texture(achievement_id: String) -> Texture2D:
	return _achievement_emblem_texture(achievement_id)

func _achievement_progress_info(achievement_id: String) -> Dictionary:
	var current := 0
	var target := 0
	var meta_data: Dictionary = meta
	var counters: Dictionary = quest_counters
	if achievement_id == "first_blood":
		current = int(counters.get("kills", 0)); target = 1
	elif achievement_id == "boss_slayer":
		current = int(meta_data.get("boss_kills", 0)); target = 1
	elif achievement_id == "boss_2":
		current = int(meta_data.get("boss_kills", 0)); target = 2
	elif achievement_id == "boss_x3":
		current = int(meta_data.get("boss_kills", 0)); target = 3
	elif achievement_id == "boss_4":
		current = int(meta_data.get("boss_kills", 0)); target = 4
	elif achievement_id == "boss_8":
		current = int(meta_data.get("boss_kills", 0)); target = 8
	elif achievement_id == "rich":
		current = maxi(int(counters.get("gold", 0)), int(gold)); target = 300
	elif achievement_id == "survivor":
		current = int(meta_data.get("best_floor", 0)); target = 10
	elif achievement_id == "floor_15":
		current = int(meta_data.get("best_floor", 0)); target = 15
	elif achievement_id == "floor_20":
		current = int(meta_data.get("best_floor", 0)); target = 20
	elif achievement_id == "floor_50":
		current = int(meta_data.get("best_floor", 0)); target = 50
	elif achievement_id == "floor_100":
		current = int(meta_data.get("best_floor", 0)); target = 100
	elif achievement_id == "relic_5":
		current = meta_data.get("relics_seen", []).size(); target = 5
	elif achievement_id == "relic_10":
		current = meta_data.get("relics_seen", []).size(); target = 10
	elif achievement_id == "relic_20":
		current = meta_data.get("relics_seen", []).size(); target = 51
	elif achievement_id == "friend" or achievement_id == "companion_1":
		current = meta_data.get("companions_seen", []).size(); target = 1
	elif achievement_id == "companion_3":
		current = meta_data.get("companions_seen", []).size(); target = 3
	elif achievement_id == "companion_5":
		current = meta_data.get("companions_seen", []).size(); target = 5
	elif achievement_id == "quest_done":
		current = meta_data.get("quests_done", []).size(); target = 1
	elif achievement_id == "quest_3":
		current = meta_data.get("quests_done", []).size(); target = 3
	elif achievement_id == "quest_all":
		current = meta_data.get("quests_done", []).size(); target = maxi(1, NPC_QUESTS.size())
	elif achievement_id == "cards_50":
		current = meta_data.get("cards_seen", []).size(); target = 50
	elif achievement_id == "cards_100":
		current = meta_data.get("cards_seen", []).size(); target = 100
	elif achievement_id == "cards_200":
		current = meta_data.get("cards_seen", []).size(); target = 200
	elif achievement_id == "equip_10":
		current = meta_data.get("equip_seen", []).size(); target = 10
	elif achievement_id == "equip_30":
		current = meta_data.get("equip_seen", []).size(); target = 30
	elif achievement_id == "equip_54":
		current = meta_data.get("equip_seen", []).size(); target = 61
	elif achievement_id == "talent_1":
		current = meta_data.get("talents", []).size(); target = 1
	elif achievement_id == "talent_all":
		current = meta_data.get("talents", []).size()
		for tree_key in RACE_TREES.keys():
			var talent_tree: Dictionary = RACE_TREES[tree_key]
			for branch_value in talent_tree.get("branches", []):
				var talent_branch: Dictionary = branch_value
				target += talent_branch.get("tiers", []).size()
	elif achievement_id == "legendary_1" or achievement_id == "legendary_5":
		var cards_seen: Array = meta_data.get("cards_seen", [])
		for seen_card in cards_seen:
			var seen_definition: Dictionary = card_info(str(seen_card))
			if str(seen_definition.get("rarity", "")).to_lower() == "legendary":
				current += 1
		if achievement_id == "legendary_1":
			target = 1
		else:
			target = 5
	elif achievement_id == "one_turn":
		current = 1 if has_achievement("one_turn") else 0
		target = 1
	elif achievement_id == "no_damage":
		current = int(counters.get("no_dmg_floors", 0)); target = 1
	elif achievement_id == "upgrader":
		current = int(counters.get("upgrades", 0)); target = 1
	elif achievement_id == "story_start":
		current = int(meta_data.get("runs", 0)); target = 1
	elif achievement_id == "clean":
		current = int(counters.get("clean_run", 0)); target = 1
	elif achievement_id == "collector":
		current = equipment.size(); target = 5
	elif achievement_id == "cursed":
		for card_value in deck:
			if bool(card_info(str(card_value)).get("curse", false)):
				current = 1
				break
		target = 1
	else:
		return {"show": false, "current": 0, "target": 0}
	if has_achievement(achievement_id) and target > 0:
		current = maxi(current, target)
	return {"show": target > 0, "current": maxi(0, current), "target": maxi(1, target)}

func _decorate_achievement_progress() -> void:
	if settings_panel == null or not is_instance_valid(settings_panel):
		return
	var grid_node := settings_panel.find_child("AchievementsGrid", true, false)
	if grid_node == null:
		return
	var achievement_ids: Array = ACHIEVEMENTS.keys()
	var row_count := mini(achievement_ids.size(), grid_node.get_child_count())
	for row_index in range(row_count):
		var row := grid_node.get_child(row_index) as Control
		if row == null or row.has_meta("achievement_progress_decorated"):
			continue
		var achievement_id := str(achievement_ids[row_index])
		var progress_data: Dictionary = _achievement_progress_info(achievement_id)
		if not bool(progress_data.get("show", false)):
			continue
		row.set_meta("achievement_progress_decorated", true)
		var status_label: Label = null
		for child in row.get_children():
			if child is Label:
				var candidate := child as Label
				if candidate.text.begins_with("✓ ПОЛУЧЕНО") or candidate.text == "ЕЩЁ НЕ ПОЛУЧЕНО":
					status_label = candidate
					break
		if status_label != null:
			status_label.size.x = row.custom_minimum_size.x - 126.0 - 14.0 - 92.0
			status_label.add_theme_font_size_override("font_size", 14)
		var current_value := int(progress_data.get("current", 0))
		var target_value := maxi(1, int(progress_data.get("target", 1)))
		var value_label := Label.new()
		value_label.name = "AchievementProgressValue"
		value_label.text = "%d / %d" % [current_value, target_value]
		value_label.position = Vector2(row.custom_minimum_size.x - 14.0 - 90.0, 90.0)
		value_label.size = Vector2(90.0, 20.0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.add_theme_font_size_override("font_size", 12)
		value_label.add_theme_color_override("font_color", Color("e6cc91") if has_achievement(achievement_id) else Color("c8b7df"))
		row.add_child(value_label)
		var progress_track := ColorRect.new()
		progress_track.name = "AchievementProgressTrack"
		progress_track.position = Vector2(126.0, 118.0)
		progress_track.size = Vector2(row.custom_minimum_size.x - 126.0 - 14.0, 6.0)
		progress_track.color = Color("30283d")
		progress_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(progress_track)
		var progress_fill := ColorRect.new()
		progress_fill.name = "AchievementProgressFill"
		progress_fill.position = Vector2.ZERO
		progress_fill.size = Vector2(progress_track.size.x * clampf(float(current_value) / float(target_value), 0.0, 1.0), 6.0)
		progress_fill.color = Color("cfb075") if has_achievement(achievement_id) else Color("b18be5")
		progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		progress_track.add_child(progress_fill)
	var existing_clearance := grid_node.get_node_or_null("AchievementScrollBottomClearance")
	if existing_clearance == null:
		var bottom_clearance := Control.new()
		bottom_clearance.name = "AchievementScrollBottomClearance"
		bottom_clearance.custom_minimum_size = Vector2(12.0, 64.0)
		grid_node.add_child(bottom_clearance)

func _runi_class_tint(race_name: String = "") -> Color:
	return _architecture_modules["ui"]._runi_class_tint(race_name)

func show_achievements() -> void:
	_architecture_modules["quests"].show_achievements()
	_decorate_achievement_progress()

func _ensure_global_settings_button() -> void:
	_architecture_modules["settings"]._ensure_global_settings_button()

func _make_settings_label(text_value: String, font_size: int = 14, color: Color = Color("d8d1e6")) -> Label:
	return _architecture_modules["settings"]._make_settings_label(text_value, font_size, color)

func _make_settings_action_button(text_value: String, accent: Color, minimum_height: float = 60.0) -> Button:
	return _architecture_modules["settings"]._make_settings_action_button(text_value, accent, minimum_height)

func _close_settings_navigation() -> void:
	_architecture_modules["settings"]._close_settings_navigation()

func _set_settings_background_controls_hidden(hidden: bool) -> void:
	_architecture_modules["settings"]._set_settings_background_controls_hidden(hidden)

func _style_settings_audio_toggle(toggle: CheckBox, accent: Color = Color("9878d3")) -> void:
	_architecture_modules["settings"]._style_settings_audio_toggle(toggle, accent)

func _settings_font_size(base_size: int) -> int:
	return _architecture_modules["settings"]._settings_font_size(base_size)

func _settings_empty_style() -> StyleBoxEmpty:
	return _architecture_modules["settings"]._settings_empty_style()

func _settings_soft_button_style(fill: Color, radius: int = 18) -> StyleBoxFlat:
	return _architecture_modules["settings"]._settings_soft_button_style(fill, radius)

func _settings_glass_card_style(fill: Color = Color(0.18, 0.13, 0.27, 0.26), radius: int = 18, glow: float = 0.10) -> StyleBoxFlat:
	return _architecture_modules["settings"]._settings_glass_card_style(fill, radius, glow)

func _settings_button_palette(profile: String) -> Dictionary:
	return _architecture_modules["settings"]._settings_button_palette(profile)

func _settings_texture_difficulty_frame(_profile: String) -> Texture2D:
	return _architecture_modules["settings"]._settings_texture_difficulty_frame(_profile)

func _settings_button_frame(profile: String, tint: Color = Color.WHITE, state: String = "normal") -> StyleBoxFlat:
	return _architecture_modules["settings"]._settings_button_frame(profile, tint, state)

func _settings_difficulty_frame(profile: String, tint: Color = Color.WHITE) -> StyleBoxFlat:
	return _architecture_modules["settings"]._settings_difficulty_frame(profile, tint)

func _settings_apply_button_frame(button: Button, profile: String = "secondary_silver") -> void:
	_architecture_modules["settings"]._settings_apply_button_frame(button, profile)

func _settings_apply_round_button_frame(button: Button, accent: Color = Color("b895e2")) -> void:
	_architecture_modules["settings"]._settings_apply_round_button_frame(button, accent)

func _settings_add_radio_mode_row(content: VBoxContainer) -> void:
	_architecture_modules["settings"]._settings_add_radio_mode_row(content)

func _settings_style_text_button(button: Button, color: Color = Color("d9c8ee"), font_size: int = 15, profile: String = "secondary_silver") -> void:
	_architecture_modules["settings"]._settings_style_text_button(button, color, font_size, profile)

func _settings_style_checkbox(toggle: CheckBox, accent: Color = Color("b995e4")) -> void:
	_architecture_modules["settings"]._settings_style_checkbox(toggle, accent)

func _settings_style_slider(slider: HSlider, accent: Color = Color("b38cda")) -> void:
	_architecture_modules["settings"]._settings_style_slider(slider, accent)

func _settings_add_page_heading(parent: VBoxContainer, title_text: String, subtitle_text: String) -> void:
	_architecture_modules["settings"]._settings_add_page_heading(parent, title_text, subtitle_text)

func _settings_add_rune_separator(parent: VBoxContainer) -> void:
	_architecture_modules["settings"]._settings_add_rune_separator(parent)

func _settings_add_volume_row(parent: VBoxContainer, title_text: String, initial_db: float, changed: Callable) -> HSlider:
	return _architecture_modules["settings"]._settings_add_volume_row(parent, title_text, initial_db, changed)

func _settings_make_category_button(key: String, title_text: String, group: ButtonGroup) -> Button:
	return _architecture_modules["settings"]._settings_make_category_button(key, title_text, group)

func _settings_clear_radio_widgets() -> void:
	_architecture_modules["settings"]._settings_clear_radio_widgets()

func _settings_render_category(category: String, scroll: ScrollContainer) -> void:
	_architecture_modules["settings"]._settings_render_category(category, scroll)

func _settings_build_sound_page(content: VBoxContainer) -> void:
	_architecture_modules["settings"]._settings_build_sound_page(content)

func _settings_style_option_button(option: OptionButton) -> void:
	_architecture_modules["settings"]._settings_style_option_button(option)

func _settings_build_video_page(content: VBoxContainer) -> void:
	_architecture_modules["settings"]._settings_build_video_page(content)

func _settings_build_game_page(content: VBoxContainer) -> void:
	_architecture_modules["settings"]._settings_build_game_page(content)

func _settings_add_progress_action(parent: VBoxContainer, glyph: String, title_text: String, description: String, button_text: String, accent: Color, action: Callable) -> void:
	_architecture_modules["settings"]._settings_add_progress_action(parent, glyph, title_text, description, button_text, accent, action)

func _settings_build_progress_page(content: VBoxContainer) -> void:
	_architecture_modules["settings"]._settings_build_progress_page(content)

func _settings_build_help_page(content: VBoxContainer) -> void:
	_architecture_modules["settings"]._settings_build_help_page(content)

func _show_settings_confirmation(title_text: String, body_text: String, confirm_text: String, action: Callable) -> void:
	_architecture_modules["settings"]._show_settings_confirmation(title_text, body_text, confirm_text, action)

func toggle_settings() -> void:
	_architecture_modules["settings"].toggle_settings()

func _settings_relayout_overlay() -> void:
	_architecture_modules["settings"]._settings_relayout_overlay()

func _return_to_title_preserve_progress() -> void:
	_architecture_modules["settings"]._return_to_title_preserve_progress()

func _apply_display_preferences() -> void:
	_architecture_modules["settings"]._apply_display_preferences()

func _refresh_window_canvas_metrics() -> void:
	_architecture_modules["settings"]._refresh_window_canvas_metrics()

func apply_audio_settings() -> void:
	_architecture_modules["settings"].apply_audio_settings()

func _load_radio_preferences() -> void:
	_architecture_modules["audio"]._load_radio_preferences()

func _save_radio_preferences() -> void:
	_architecture_modules["audio"]._save_radio_preferences()

func _refresh_radio_track_label() -> void:
	_architecture_modules["audio"]._refresh_radio_track_label()

func _cycle_radio_track(step: int) -> void:
	_architecture_modules["audio"]._cycle_radio_track(step)

func _on_radio_track_finished() -> void:
	_architecture_modules["audio"]._on_radio_track_finished()

func _play_radio_track(requested_index: int) -> void:
	_architecture_modules["audio"]._play_radio_track(requested_index)

func flash(node: Node2D, knock_dir := 0.0, scale_pulse := true) -> void:
	_architecture_modules["visual"].flash(node, knock_dir, scale_pulse)

func _on_visual_flash_tween_finished(visual_id: int, base_scale: Vector2, finished_tween: Tween) -> void:
	_architecture_modules["visual"]._on_visual_flash_tween_finished(visual_id, base_scale, finished_tween)

func _on_visual_recoil_tween_finished(visual_id: int, base_x: float, finished_tween: Tween) -> void:
	_architecture_modules["visual"]._on_visual_recoil_tween_finished(visual_id, base_x, finished_tween)

func float_text(pos: Vector2, text: String, color: Color) -> void:
	_architecture_modules["visual"].float_text(pos, text, color)

func spawn_dust() -> void:
	_architecture_modules["visual"].spawn_dust()

func intent_text() -> String:
	return _architecture_modules["combat"].intent_text()

func wav_from_samples(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	return _architecture_modules["audio"].wav_from_samples(samples, loop)

func make_sfx_hit() -> AudioStreamWAV:
	return _architecture_modules["audio"].make_sfx_hit()

func make_sfx_hurt() -> AudioStreamWAV:
	return _architecture_modules["audio"].make_sfx_hurt()

func make_sfx_card() -> AudioStreamWAV:
	return _architecture_modules["audio"].make_sfx_card()

func make_sfx_heal() -> AudioStreamWAV:
	return _architecture_modules["audio"].make_sfx_heal()

func make_sfx_chest() -> AudioStreamWAV:
	return _architecture_modules["audio"].make_sfx_chest()

func make_sfx_victory() -> AudioStreamWAV:
	return _architecture_modules["audio"].make_sfx_victory()

func make_sfx_death() -> AudioStreamWAV:
	return _architecture_modules["audio"].make_sfx_death()

func generate_music(biome_idx: int, mode := "explore") -> AudioStreamWAV:
	return _architecture_modules["audio"].generate_music(biome_idx, mode)

func ensure_music() -> void:
	_architecture_modules["audio"].ensure_music()

func switch_music(mode := "") -> void:
	_architecture_modules["audio"].switch_music(mode)

func play_sfx(wav: AudioStreamWAV, volume_db := 0.0) -> void:
	_architecture_modules["audio"].play_sfx(wav, volume_db)

## V55.3 additions that did not exist in the V51.2 module extraction.

func _animate_card_discard_ghost(ghost: Control) -> void:
	if ghost == null or not is_instance_valid(ghost):
		return
	var target_pos := Vector2(VW - 280.0, VH - 268.0)
	if discard_zone_panel != null and is_instance_valid(discard_zone_panel):
		target_pos = discard_zone_panel.global_position + discard_zone_panel.size * 0.5
	var embers := CPUParticles2D.new()
	embers.name = "CardDiscardEmbers"
	embers.position = ghost.size * 0.5
	var ember_image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for ember_y in range(8):
		for ember_x in range(8):
			var ember_distance := Vector2(float(ember_x) - 3.5, float(ember_y) - 3.5).length()
			ember_image.set_pixel(ember_x, ember_y, Color(1.0, 1.0, 1.0, clampf(1.0 - ember_distance / 4.0, 0.0, 1.0)))
	embers.texture = ImageTexture.create_from_image(ember_image)
	embers.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	embers.amount = 24
	embers.lifetime = 0.24
	embers.explosiveness = 0.82
	embers.direction = Vector2(0.0, -1.0)
	embers.spread = 180.0
	embers.initial_velocity_min = 18.0
	embers.initial_velocity_max = 52.0
	embers.gravity = Vector2(0.0, -24.0)
	embers.scale_amount_min = 0.30
	embers.scale_amount_max = 0.82
	embers.color = Color("ff9a4a")
	embers.local_coords = false
	embers.emitting = true
	ghost.add_child(embers)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(ghost, "global_position", target_pos, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "scale", Vector2(0.25, 0.25), 0.20)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.20)
	tween.finished.connect(func() -> void:
		if is_instance_valid(ghost): ghost.queue_free())

func _animate_card_flight_ghost(ghost: Control, target_index: int, card_info_data: Dictionary) -> void:
	if ghost == null or not is_instance_valid(ghost):
		return
	var target_pos := player_visual.global_position + Vector2(0.0, -110.0) if player_visual != null and is_instance_valid(player_visual) else Vector2(VW * 0.5, VH * 0.5)
	if card_info_data.has("dmg") or card_info_data.has("execute"):
		if target_index >= 0 and target_index < enemies.size() and enemies[target_index].has("visual") and is_instance_valid(enemies[target_index]["visual"]):
			target_pos = enemies[target_index]["visual"].global_position + Vector2(0.0, -90.0)
		else:
			var alive := _alive_enemies()
			if not alive.is_empty() and alive[0].has("visual") and is_instance_valid(alive[0]["visual"]):
				target_pos = alive[0]["visual"].global_position + Vector2(0.0, -90.0)
	# Keep the entire animation inside the viewport; it must never travel off the
	# top edge, even when a target sprite is positioned unusually high.
	target_pos.x = clampf(target_pos.x, 72.0, VW - 72.0)
	target_pos.y = clampf(target_pos.y, 86.0, VH - 110.0)
	var start_pos := ghost.global_position
	var arc_height := clampf(absf(start_pos.y - target_pos.y) * 0.16 + 24.0, 24.0, 64.0)
	var arc_mid := (start_pos + target_pos) * 0.5 + Vector2(0.0, -arc_height)
	arc_mid.y = clampf(arc_mid.y, 64.0, VH - 90.0)
	var base_scale := ghost.scale
	var trail_color: Color = card_info_data.get("color", Color("b58cff"))
	var trail := CPUParticles2D.new()
	trail.name = "CardMagicFlightTrail"
	trail.position = ghost.size * 0.5
	var spark_image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for spark_y in range(8):
		for spark_x in range(8):
			var spark_distance := Vector2(float(spark_x) - 3.5, float(spark_y) - 3.5).length()
			var spark_alpha := clampf(1.0 - spark_distance / 4.0, 0.0, 1.0)
			spark_image.set_pixel(spark_x, spark_y, Color(1.0, 1.0, 1.0, spark_alpha))
	trail.texture = ImageTexture.create_from_image(spark_image)
	trail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trail.amount = 18
	trail.lifetime = 0.28
	trail.explosiveness = 0.0
	trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINT
	trail.direction = Vector2(0.0, 1.0)
	trail.spread = 180.0
	trail.initial_velocity_min = 12.0
	trail.initial_velocity_max = 36.0
	trail.gravity = Vector2.ZERO
	trail.scale_amount_min = 0.28
	trail.scale_amount_max = 0.72
	trail.color = trail_color
	trail.local_coords = false
	trail.emitting = true
	ghost.add_child(trail)
	var flight := create_tween()
	# 500 ms: lift 120 ms, true quadratic Bezier travel 230 ms, hit pulse 80 ms, fade 70 ms.
	var flight_start := start_pos + Vector2(0.0, -18.0)
	flight.tween_property(ghost, "global_position", flight_start, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flight.parallel().tween_property(ghost, "scale", base_scale * 1.15, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flight.tween_method(Callable(self, "_update_card_flight_bezier").bind(ghost, flight_start, arc_mid, target_pos), 0.0, 1.0, 0.23).set_trans(Tween.TRANS_LINEAR)
	flight.parallel().tween_property(ghost, "scale", base_scale * 1.15, 0.23)
	flight.tween_property(ghost, "scale", base_scale * 1.22, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flight.parallel().tween_property(ghost, "modulate:a", 1.0, 0.08)
	flight.tween_property(ghost, "scale", base_scale * 1.10, 0.07).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	flight.parallel().tween_property(ghost, "modulate:a", 0.0, 0.07)
	flight.finished.connect(func() -> void:
		_spawn_card_impact_ring(target_pos, trail_color)
		if is_instance_valid(ghost): ghost.queue_free())

func _battle_ground_y() -> float:
	# Персонажи ставятся на перспективную плоскость, уже нарисованную в оригинальном
	# фоне каждого биома. Отдельная процедурная "плитка" поверх фона не нужна:
	# она перекрывала арт пола и создавала искусственную полосу/сетку.
	# Небольшая индивидуальная калибровка учитывает линию основания в каждом фоне.
	if _uses_final_boss_arena():
		return VH * 0.715
	var ground_ratios: Array[float] = [
		0.720, # Катакомбы
		0.725, # Грибные гроты
		0.705, # Ледяные пещеры
		0.710, # Кузница Бездны
		0.720, # Кристальные шахты
		0.710, # Проклятое болото
		0.725, # Небесная крепость
		0.720, # Божественное святилище
		0.720, # Разлом времени
		0.725  # Трон Бездны
	]
	var biome_i := clampi(biome_index(), 0, ground_ratios.size() - 1)
	return VH * ground_ratios[biome_i]

func _build_battle_floor(_ground_y: float) -> void:
	# V55.2: материалы и мягкие отражения уже встроены в цельные PNG-фоны биомов.
	# Не накладываем универсальную синюю/цветную вуаль поверх индивидуальных материалов.
	return

func _clear_card_click_suppress() -> void:
	_suppress_card_click = false

func _debug_preview_battle() -> void:
	start_run(true)
	if settings_panel != null and is_instance_valid(settings_panel):
		settings_panel.queue_free()
		settings_panel = null
	if race_chooser_presenter != null:
		race_chooser_presenter = null
	player_race = str(RACES.keys()[0]) if not RACES.is_empty() else "Человек"
	_apply_race(player_race)
	new_enemy()
	start_turn()

func _discard_hand_card(index: int) -> void:
	if busy or index < 0 or index >= hand.size():
		return
	var discard_ghost := _make_card_flight_ghost(index)
	var discarded_card := str(hand[index])
	hand.remove_at(index)
	discard.append(discarded_card)
	play_sfx(sfx_card)
	update_ui()
	_animate_card_discard_ghost(discard_ghost)
	float_text(Vector2(VW - 280.0, VH - 255.0), "СБРОШЕНО", Color("c6a9dc"))

func _enemy_text_pos(e: Dictionary, offset: Vector2) -> Vector2:
	# Безопасная позиция всплывающего текста: визуал врага мог быть освобождён (смена волны, зелье, перезапуск боя).
	var v = e.get("visual")
	if v is Node2D and is_instance_valid(v):
		return (v as Node2D).position + offset
	# Запасная точка: примерно над зоной врагов.
	return Vector2(0.73 * VW, _battle_ground_y()) + offset

func _handle_card_drop(index: int, drop_position: Vector2) -> void:
	# V81: запоминаем, где отпустили карту (оттуда начнётся полёт), и убираем копию у курсора.
	var card_drag = _architecture_modules.get("card_drag")
	if card_drag != null:
		card_drag.release()
	if busy or index < 0 or index >= hand.size():
		return
	var dropped_info := card_info(str(hand[index]))
	var dropped_cost := int(dropped_info.get("cost", 0))
	if all_cards_free or next_card_free: dropped_cost = 0
	if dropped_cost > energy:
		_show_dialogue("Недостаточно энергии для этой карты", 1.4, Color("ff9b9b"))
		return
	# V81: цель — ближайший к точке отпускания враг из тех, чьи зоны её накрывают
	# (зоны соседних врагов перекрываются, и «первый попавшийся» бил не того).
	# Тот же выбор подсвечивает врага во время перетаскивания.
	var best_enemy: int = -1
	var best_dist: float = INF
	# V80: бросок карты в зону сброса больше не сбрасывает её бесплатно.
	for enemy_index in enemies.size():
		var foe: Dictionary = enemies[enemy_index]
		if int(foe.get("hp", 0)) <= 0 or not foe.has("visual") or not is_instance_valid(foe["visual"]):
			continue
		var foe_pos: Vector2 = foe["visual"].global_position
		var target_rect := Rect2(foe_pos + Vector2(-115.0, -250.0), Vector2(230.0, 280.0))
		# V77: зона броска совпадает с кнопкой цели (фигура + подписи над головой) и не уходит
		# ниже ног — иначе карта, отпущенная над рукой, улетала во врага.
		var drop_btn = foe.get("target_button")
		if drop_btn is Control and is_instance_valid(drop_btn):
			target_rect = (drop_btn as Control).get_global_rect().grow(12.0)
		if target_rect.has_point(drop_position):
			var dist: float = target_rect.get_center().distance_to(drop_position)
			if dist < best_dist:
				best_dist = dist
				best_enemy = enemy_index
	if best_enemy >= 0:
		play_card(index, best_enemy)
		return
	var altar_drop_rect := Rect2(hand_box.global_position, hand_box.size) if hand_box != null and is_instance_valid(hand_box) else Rect2()
	if altar_drop_rect.has_point(drop_position):
		var needs_enemy := not bool(dropped_info.get("multi", false)) and (dropped_info.has("dmg") or dropped_info.has("weaken_dmg") or dropped_info.has("vuln"))
		if not needs_enemy:
			play_card(index)
			return
		_show_dialogue("Перетащи атакующую карту на противника", 1.4, Color("ffb2a5"))
		return
	# Drop outside a target is cancelled; the card remains in the hand.
	if hand_box != null and is_instance_valid(hand_box):
		call_deferred("refresh_hand")

func _update_card_flight_bezier(progress: float, ghost: Control, start_point: Vector2, control_point: Vector2, end_point: Vector2) -> void:
	if ghost == null or not is_instance_valid(ghost):
		return
	var t := clampf(progress, 0.0, 1.0)
	var inverse_t := 1.0 - t
	ghost.global_position = inverse_t * inverse_t * start_point + 2.0 * inverse_t * t * control_point + t * t * end_point

func _make_card_flight_ghost(index: int) -> Control:
	if hand_strip == null or not is_instance_valid(hand_strip):
		return null
	for child in hand_strip.get_children():
		if child is Button and int(child.get_meta("hand_card_index", -1)) == index:
			var ghost := (child as Button).duplicate() as Control
			if ghost == null:
				return null
			ghost.name = "CardFlightGhost"
			ghost.position = (child as Control).global_position
			ghost.size = (child as Control).size
			ghost.scale = (child as Control).scale
			ghost.pivot_offset = (child as Control).pivot_offset
			ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ghost.z_index = 220
			ghost.z_as_relative = false
			if ghost is Button:
				(ghost as Button).disabled = true
			add_child(ghost)
			return ghost
	return null

func _on_hand_card_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_drag_card_index = index
		_drag_card_origin = get_global_mouse_position()
		_drag_card_active = false
	# V80: сброс карты правой кнопкой мыши убран. Карты уходят в сброс только
	# эффектами карт («Сбросьте N») — на этом строятся синергии со сбросом.

func _on_hand_card_pressed(index: int) -> void:
	if _suppress_card_click:
		_suppress_card_click = false
		return
	play_card(index)

func _resolve_battle_player_death() -> bool:
	if player_hp > 0:
		return false
	if _try_race_crown_survival():
		return false
	if _try_relic_revive():
		return false
	busy = false
	game_over()
	return true

func _set_enemy_hud_hover(enemy_index: int, hovered: bool) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var e: Dictionary = enemies[enemy_index]
	var show_panel := hovered or _target_selection_active
	for key in ["hud_frame", "label", "status_strip"]:
		var node = e.get(key)
		if node != null and is_instance_valid(node):
			node.visible = show_panel and int(e.get("hp", 0)) > 0
	# Иконка меча намеренно убрана: текст «Атака: X» остаётся в hover HUD.
	var intent_node = e.get("intent")
	if intent_node != null and is_instance_valid(intent_node):
		intent_node.visible = false

func _show_restart_confirmation() -> void:
	if get_node_or_null("RestartRunConfirmationV512") != null:
		return
	# Плашка в стиле игры: затемнение, тёмная панель с золотой каймой, свои кнопки.
	var layer := CanvasLayer.new()
	layer.name = "RestartRunConfirmationV512"
	layer.layer = 120
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.01, 0.07, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var panel := Panel.new()
	var pw := 640.0
	var ph := 330.0
	panel.size = Vector2(pw, ph)
	panel.position = Vector2((VW - pw) * 0.5, (VH - ph) * 0.5)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("120b20", 0.97)
	sb.border_color = Color("c9a45c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.6)
	sb.shadow_size = 28
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	var inner := Panel.new()
	inner.position = Vector2(10, 10)
	inner.size = Vector2(pw - 20.0, ph - 20.0)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0, 0, 0, 0)
	isb.border_color = Color("6e4fa3", 0.7)
	isb.set_border_width_all(1)
	isb.set_corner_radius_all(9)
	inner.add_theme_stylebox_override("panel", isb)
	panel.add_child(inner)
	var rune := Label.new()
	rune.text = "❖"
	rune.position = Vector2(0, 22)
	rune.size = Vector2(pw, 34)
	rune.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rune.add_theme_font_size_override("font_size", 26)
	rune.add_theme_color_override("font_color", Color("b48de8"))
	panel.add_child(rune)
	var title := Label.new()
	title.text = "НАЧАТЬ ПУТЬ ЗАНОВО?"
	title.position = Vector2(0, 62)
	title.size = Vector2(pw, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("f0d7a4"))
	title.add_theme_color_override("font_outline_color", Color("1a0b2b"))
	title.add_theme_constant_override("outline_size", 6)
	panel.add_child(title)
	var line := ColorRect.new()
	line.position = Vector2(pw * 0.5 - 120.0, 112)
	line.size = Vector2(240, 2)
	line.color = Color("c9a45c", 0.55)
	panel.add_child(line)
	var body := Label.new()
	body.text = "Текущий забег будет потерян, и тьма встретит тебя с чистого листа."
	body.position = Vector2(50, 130)
	body.size = Vector2(pw - 100.0, 80)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", Color("ddd2ec"))
	panel.add_child(body)
	var close_fn := func() -> void:
		if is_instance_valid(layer): layer.queue_free()
	var yes := Button.new()
	yes.text = "НАЧАТЬ ЗАНОВО"
	yes.position = Vector2(pw * 0.5 - 290.0, ph - 98.0)
	yes.size = Vector2(280, 60)
	yes.add_theme_font_size_override("font_size", 17)
	_style_clean_gothic_button(yes, Color("c9a45c"))
	yes.pressed.connect(func() -> void:
		close_fn.call()
		full_restart())
	panel.add_child(yes)
	var no := Button.new()
	no.text = "ОСТАТЬСЯ"
	no.position = Vector2(pw * 0.5 + 10.0, ph - 98.0)
	no.size = Vector2(280, 60)
	no.add_theme_font_size_override("font_size", 17)
	_style_clean_gothic_button(no, Color("8e6eaa"))
	no.pressed.connect(close_fn)
	panel.add_child(no)

func _spawn_card_impact_ring(world_position: Vector2, accent: Color) -> void:
	var ring := Line2D.new()
	ring.name = "CardPlayImpactRing"
	var points := PackedVector2Array()
	for point_index in range(33):
		var angle := TAU * float(point_index) / 32.0
		points.append(Vector2(cos(angle), sin(angle)) * 18.0)
	ring.points = points
	ring.closed = true
	ring.width = 3.0
	ring.default_color = Color(accent.r, accent.g, accent.b, 0.88)
	ring.antialiased = false
	ring.position = world_position
	ring.scale = Vector2(0.35, 0.35)
	ring.z_index = 225
	ring.z_as_relative = false
	add_child(ring)
	var impact := create_tween().set_parallel(true)
	impact.tween_property(ring, "scale", Vector2(2.0, 2.0), 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	impact.tween_property(ring, "modulate:a", 0.0, 0.30)
	impact.finished.connect(func() -> void:
		if is_instance_valid(ring): ring.queue_free())

func _update_enemy_hover_state() -> void:
	if _target_selection_active:
		return
	var mouse_pos := get_global_mouse_position()
	var next_hovered := -1
	for idx in enemies.size():
		var e: Dictionary = enemies[idx]
		if int(e.get("hp", 0)) <= 0:
			continue
		var target_btn = e.get("target_button")
		if target_btn is Control and is_instance_valid(target_btn) and target_btn.visible:
			if target_btn.get_global_rect().has_point(mouse_pos):
				next_hovered = idx
				break
	if next_hovered == _hovered_enemy_index:
		return
	if _hovered_enemy_index >= 0:
		_set_enemy_hud_hover(_hovered_enemy_index, false)
	_hovered_enemy_index = next_hovered
	if _hovered_enemy_index >= 0:
		_set_enemy_hud_hover(_hovered_enemy_index, true)

func show_companions_panel() -> void:
	if NetSession.in_run: return
	# V91: панель спутников на фирменных компонентах (рамка, заголовок, кнопка «Закрыть» как в Зале),
	# весь текст — в блоках фиксированной ширины с подбором шрифта.
	if settings_panel != null and is_instance_valid(settings_panel):
		return
	var o = _architecture_modules["ornate"]
	var dim := ColorRect.new()
	dim.name = "CompanionsCodexOverlay"
	dim.size = Vector2(VW, VH)
	dim.color = Color(0.015, 0.01, 0.03, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_add_scene_backdrop(dim, EVENT_RUINS_ART, 0.72)
	settings_panel = dim
	dim.set_meta("escape_closable", true)
	var pw: float = minf(1320.0, VW - 64.0)
	var ph: float = minf(660.0, VH - 64.0)
	var px: float = (VW - pw) * 0.5
	var py: float = (VH - ph) * 0.5
	var gold := Color("e8c170")
	var violet := Color("b98cff")
	var frame: Panel = o.make_panel(Rect2(px, py, pw, ph), gold, Color(0.03, 0.02, 0.06, 0.96))
	frame.name = "CompanionsCodexPanel"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(frame)
	dim.add_child(o.make_title("СПУТНИКИ РУНИ", 40, gold, Rect2(px, py + 22.0, pw, 52.0)))
	dim.add_child(o.make_text("Союзники сопровождают тебя в катакомбах и усиливают отряд. Максимум — 5 спутников.", 18, Color("cbbfe0"), Rect2(px + 80.0, py + 78.0, pw - 160.0, 30.0), HORIZONTAL_ALIGNMENT_CENTER))
	var names: Array = NPC_DEFS.keys()
	var cols: int = 5
	var gap: float = 16.0
	var cw: float = (pw - 64.0 - gap * float(cols - 1)) / float(cols)
	var ch: float = ph - 230.0
	var gx: float = px + 32.0
	var gy: float = py + 124.0
	for k in names.size():
		var npc := str(names[k])
		var def: Dictionary = NPC_DEFS[npc]
		var joined: bool = companions.has(npc)
		var x: float = gx + float(k % cols) * (cw + gap)
		var y: float = gy + float(k / cols) * (ch + gap)
		var accent: Color = gold if joined else violet.darkened(0.25)
		var card: Panel = o.make_panel(Rect2(x, y, cw, ch), accent, Color(0.045, 0.03, 0.085, 0.95))
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.add_child(card)
		var halo := Panel.new()
		halo.position = Vector2(x + cw * 0.5 - 78.0, y + 16.0)
		halo.size = Vector2(156.0, 156.0)
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hs := StyleBoxFlat.new()
		hs.bg_color = Color(0.02, 0.012, 0.045, 1.0)
		hs.border_color = accent
		hs.set_border_width_all(2)
		hs.set_corner_radius_all(78)
		hs.shadow_color = Color(accent.r, accent.g, accent.b, 0.35)
		hs.shadow_size = 12
		halo.add_theme_stylebox_override("panel", hs)
		dim.add_child(halo)
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.position = halo.position + Vector2(14.0, 10.0)
		portrait.size = Vector2(128.0, 136.0)
		portrait.texture = _load_pixel_png(str(COMPANION_SPRITES.get(npc, "")))
		portrait.modulate = Color.WHITE if joined else Color(0.62, 0.58, 0.72, 1.0)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.add_child(portrait)
		dim.add_child(o.make_title(npc, 24, Color("f1e3ff"), Rect2(x + 12.0, y + 182.0, cw - 24.0, 34.0)))
		dim.add_child(o.make_text(str(def.get("title", "Спутник")), 15, Color("c9a8ef"), Rect2(x + 14.0, y + 216.0, cw - 28.0, 40.0), HORIZONTAL_ALIGNMENT_CENTER, true))
		var sep := ColorRect.new()
		sep.color = Color(accent.r, accent.g, accent.b, 0.45)
		sep.position = Vector2(x + cw * 0.2, y + 262.0)
		sep.size = Vector2(cw * 0.6, 1.0)
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.add_child(sep)
		dim.add_child(o.make_text(str(def.get("desc", "Помогает в пути")), 15, Color("e2dce9"), Rect2(x + 16.0, y + 272.0, cw - 32.0, ch - 272.0 - 56.0), HORIZONTAL_ALIGNMENT_CENTER, true))
		var plate := Panel.new()
		plate.position = Vector2(x + 16.0, y + ch - 48.0)
		plate.size = Vector2(cw - 32.0, 32.0)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ps := StyleBoxFlat.new()
		ps.bg_color = Color(0.16, 0.34, 0.22, 0.55) if joined else Color(0.12, 0.09, 0.18, 0.75)
		ps.border_color = Color("9fe0bb") if joined else Color("6d5a86")
		ps.set_border_width_all(1)
		ps.set_corner_radius_all(16)
		plate.add_theme_stylebox_override("panel", ps)
		dim.add_child(plate)
		dim.add_child(o.make_text("В ОТРЯДЕ" if joined else "ЕЩЁ НЕ ПРИСОЕДИНИЛСЯ", 13, Color("bff0d2") if joined else Color("b3a5c6"), Rect2(plate.position, plate.size), HORIZONTAL_ALIGNMENT_CENTER))
	var close: Button = o.make_button("ЗАКРЫТЬ", Rect2(px + pw * 0.5 - 150.0, py + ph - 84.0, 300.0, 56.0), gold, 22)
	close.pressed.connect(func() -> void:
		dim.queue_free()
		settings_panel = null
	)
	dim.add_child(close)
