extends SceneTree

var MAIN_SCENE: PackedScene

var _output_dir := ""
var _captured: Array[String] = []
var _failures: Array[String] = []
var _expected_window_size := Vector2i(1920, 1080)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Load the game scene after SceneTree initialization so project autoloads (NetSession) are registered.
	MAIN_SCENE = load("res://node_2d.tscn") as PackedScene
	if MAIN_SCENE == null:
		push_error("QA could not load res://node_2d.tscn")
		quit(1)
		return
	_output_dir = OS.get_environment("UI_SCREENSHOT_DIR")
	if _output_dir.is_empty():
		_output_dir = "/tmp/runi-ui-screenshots"
	DirAccess.make_dir_recursive_absolute(_output_dir)
	var width_text := OS.get_environment("UI_SCREENSHOT_WIDTH")
	var height_text := OS.get_environment("UI_SCREENSHOT_HEIGHT")
	if not width_text.is_empty() and not height_text.is_empty():
		_expected_window_size = Vector2i(maxi(1280, width_text.to_int()), maxi(720, height_text.to_int()))
	DisplayServer.window_set_size(_expected_window_size)
	for _resize_frame in range(4):
		await process_frame

	var game: Node2D = MAIN_SCENE.instantiate()
	root.add_child(game)
	# This is a visual-only fixture: discard historic Hall unlock notices so no
	# modal "Открыто новое" card obscures the title or subsequent screenshots.
	var hall_preview: Variant = game._architecture_modules.get("hall")
	if hall_preview != null:
		var hall_preview_state: Dictionary = hall_preview.state()
		(hall_preview_state.get("unlock_q", []) as Array).clear()
	for _frame in range(8):
		await process_frame
	await create_timer(0.7).timeout
	# The title notification is intentionally disabled for visual review only.
	var unlock_preview: Variant = game._architecture_modules.get("unlock_ui")
	if unlock_preview != null and unlock_preview.is_open():
		unlock_preview._skip_everything()
		for _frame in range(5):
			await process_frame
	var logical_aspect: float = float(game.VW) / maxf(1.0, float(game.VH))
	var requested_aspect: float = float(_expected_window_size.x) / maxf(1.0, float(_expected_window_size.y))
	print("UI_WINDOW requested=%s logical_canvas=%sx%s viewport=%s" % [str(_expected_window_size), str(game.VW), str(game.VH), str(root.get_visible_rect().size)])
	# canvas_items stretch intentionally keeps the 1920x1080 design canvas and scales
	# it to the physical window; validate aspect here and exact PNG dimensions in _capture().
	if game.VW < 1.0 or game.VH < 1.0 or absf(logical_aspect - requested_aspect) > 0.02:
		_failures.append("Logical UI canvas aspect does not match requested display: %sx%s vs %s" % [str(game.VW), str(game.VH), str(requested_aspect)])
	await _capture("01_title")

	# Seed only in-memory preview data so every requested screen has representative content.
	game.player_race = "Человек"
	game._apply_race("Человек")
	game.deck = game._race_starter_deck("Человек")
	game.potions = ["Зелье силы", "Ядовитая склянка", "Эликсир второй жизни"]
	game.gold = 240
	game.equipment = {
		"weapon":"Меч бродяги",
		"armor":"Кольчуга",
		"amulet":"Амулет жизни",
		"ring":"Кольцо ярости",
		"rune":"Руна огня"
	}
	game.companions = game.NPC_DEFS.keys().slice(0, 3)
	game.meta["boss_kills"] = 3
	game.meta["best_floor"] = 11
	game.meta["cards_seen"] = game.CARDS.keys()
	game.meta["relics_seen"] = game.RELICS.keys()
	game.meta["companions_seen"] = game.NPC_DEFS.keys()
	game.meta["equip_seen"] = game.EQUIP_DEFS.keys()
	game.meta["talents"] = ["preview_talent_1", "preview_talent_2"]
	game.meta["quests_done"] = ["q_kill10", "q_boss1"]
	# Seed unlocked states in memory only. Calling unlock_achievement() would
	# intentionally enqueue achievement banners, which obscure the UI screenshots.
	game.meta["achievements"].clear()
	var preview_unlocked_ids: Array[String] = [
		"story_start", "first_blood", "boss_slayer", "boss_2", "boss_x3", "survivor",
		"collector", "friend", "companion_1", "companion_3",
		"quest_done", "cards_50", "cards_100", "cards_200",
		"equip_10", "equip_30", "equip_54", "relic_5", "relic_10",
		"talent_1", "upgrader", "no_damage"
	]
	for preview_id in preview_unlocked_ids:
		if not game.ACHIEVEMENTS.has(preview_id):
			_failures.append("Unknown preview achievement id: " + preview_id)
		else:
			if not game.meta["achievements"].has(preview_id):
				game.meta["achievements"].append(preview_id)
			if not game.has_achievement(preview_id):
				_failures.append("Preview achievement state was not seeded: " + preview_id)
	game.quest_counters["kills"] = 11
	game.quest_counters["gold"] = 240
	game.quest_counters["upgrades"] = 2
	game.quest_counters["no_dmg_floors"] = 1

	game.show_achievements()
	await _capture("02_achievements")
	var achievements_scroll := _find_node_by_name(game, "AchievementsScroll") as ScrollContainer
	if achievements_scroll == null:
		_failures.append("Achievements scroll container was not found")
	else:
		await process_frame
		achievements_scroll.scroll_vertical = int(achievements_scroll.get_v_scroll_bar().max_value)
		await process_frame
		await process_frame
		await _capture("02b_achievements_bottom")
	await _close_modal(game)

	game._architecture_modules["quests"].show_quests_panel()
	await _capture("03_quest_journal")
	await _close_modal(game)

	var saved_equipment_preview: Dictionary = game.equipment.duplicate(true)
	game._architecture_modules["inventory"].show_equip_panel()
	await _capture("04_equipment")
	await _close_modal(game)
	game.equipment = {}
	game._architecture_modules["inventory"].show_equip_panel()
	await _capture("04b_equipment_empty_slots")
	await _close_modal(game)
	game.equipment = saved_equipment_preview

	game._architecture_modules["inventory"].show_deck_panel()
	await _capture("05_card_chronicle")
	await _close_modal(game)

	game.potions = []
	game._architecture_modules["inventory"].show_potions_panel()
	await _capture("06_potion_shelf_0_of_5")
	await _close_modal(game)

	game.potions = ["Зелье силы", "Ядовитая склянка", "Эликсир второй жизни"]
	game._architecture_modules["inventory"].show_potions_panel()
	await _capture("07_potion_shelf_3_of_5")
	await _close_modal(game)

	game.potions = game.POTION_DEFS.keys().slice(0, 5)
	game._architecture_modules["inventory"].show_potions_panel()
	await _capture("08_potion_shelf_5_of_5")
	await _close_modal(game)

	game.show_companions_panel()
	await _capture("09_companions")
	await _close_modal(game)

	if not game.deck.is_empty():
		game.deck[0] = game.upgrade_card(str(game.deck[0]))
	game._architecture_modules["deck"].show_upgrade_chooser()
	var forge_upgrade_buttons := _find_nodes_by_name(game, "UpgradeActionButton")
	var forge_remove_buttons := _find_nodes_by_name(game, "RemoveCardIcon")
	var forge_upgrade_button: Button = null
	var forge_upgraded_button: Button = null
	for candidate_node in forge_upgrade_buttons:
		var candidate_button := candidate_node as Button
		if candidate_button == null:
			continue
		if candidate_button.disabled:
			if candidate_button.text == "УЛУЧШЕНА":
				forge_upgraded_button = candidate_button
			continue
		if candidate_button.text == "УЛУЧШИТЬ" and forge_upgrade_button == null:
			forge_upgrade_button = candidate_button
	var forge_remove_button: Button = null
	for candidate_remove in forge_remove_buttons:
		if candidate_remove is Button:
			forge_remove_button = candidate_remove as Button
			break
	if forge_upgrade_button == null:
		_failures.append("Memory Forge enabled upgrade action is missing")
	if _find_node_by_name(game, "ForgeUpgradeCostBadge") != null or _find_node_by_name(game, "UpgradePriceLabel") != null:
		_failures.append("Memory Forge still displays a separate invented cost/currency label")
	if forge_upgraded_button == null:
		_failures.append("Memory Forge does not show the upgraded card state on its action button")
	if forge_remove_button == null or forge_remove_button.icon == null or forge_remove_button.tooltip_text != "Убрать карту из колоды":
		_failures.append("Memory Forge remove affordance is missing its trash icon/tooltip")
	else:
		var remove_confirmation := forge_remove_button.get_parent().get_node_or_null("RemoveConfirmation") as Panel
		forge_remove_button.emit_signal("pressed")
		await process_frame
		if remove_confirmation == null or not remove_confirmation.visible:
			_failures.append("Memory Forge remove confirmation did not open")
		else:
			for confirm_child in remove_confirmation.get_children():
				if confirm_child is Button and (confirm_child as Button).text == "НЕТ":
					(confirm_child as Button).emit_signal("pressed")
					break
			await process_frame
			if remove_confirmation.visible:
				_failures.append("Memory Forge remove confirmation did not cancel")
	await _capture("10_memory_forge")
	await _close_modal(game)

	var talent_preview_host := Control.new()
	talent_preview_host.name = "TalentTreeScreenshotHost"
	talent_preview_host.position = Vector2.ZERO
	talent_preview_host.size = Vector2(game.VW, game.VH)
	game.add_child(talent_preview_host)
	game._architecture_modules["race"].show_talent_tree("Человек", true, talent_preview_host)
	await _capture("11_talent_tree")
	await _close_modal(game)
	if is_instance_valid(talent_preview_host):
		talent_preview_host.queue_free()
	await process_frame

	game.show_help()
	await process_frame
	var race_tab := _find_node_by_name(game, "CodexTab_races") as Button
	if race_tab != null:
		# The current knowledge archive uses a left navigation rail and content cards,
		# not the retired HelpTabs/HelpRaceDropdown OptionButton.
		race_tab.emit_signal("pressed")
		for _frame in range(3):
			await process_frame
		var help_module: Variant = game._architecture_modules.get("help_codex")
		if help_module == null or str(help_module._current) != "races":
			_failures.append("Knowledge archive did not select the current races page")
		else:
			if str(help_module._heading.text).strip_edges() != "6. Расы":
				_failures.append("Knowledge archive race page heading is incorrect")
			var race_entries: Array = help_module._section_entries("races")
			if help_module._list.get_child_count() != race_entries.size() or race_entries.size() != game.RACES.size():
				_failures.append("Knowledge archive race page does not show the complete race list")
		await _capture("12_race_codex")
	else:
		_failures.append("CodexTab_races was not found in the knowledge archive")
	await _close_modal(game)

	# Use the actual vow gate → race → prologue → map transition to capture the combat HUD.
	game._leave_title_and_start(true)
	for _frame in range(5):
		await process_frame
	var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
	if vow_gate != null and vow_gate.is_open():
		vow_gate._on_no_vows()
		for _frame in range(3):
			await process_frame
	if game.race_offers.is_empty() or game.settings_panel == null:
		_failures.append("Race chooser did not open for battle HUD capture")
	else:
		var race_name := str(game.race_offers[0])
		game._architecture_modules["race"]._pick_race(race_name, game.settings_panel)
		for _frame in range(4):
			await process_frame
		game._finish_intro_and_open_map()
		for _frame in range(5):
			await process_frame
		var tiers: Array = game.biome_map.get("tiers", [])
		if tiers.is_empty():
			_failures.append("The map did not create its first tier for battle HUD capture")
		else:
			var first_tier: Array = tiers[0]
			var battle_index := first_tier.find("battle")
			if battle_index < 0:
				_failures.append("No battle node was available for battle HUD capture")
			else:
				game._travel_to("battle", game._map_node_pos(0, battle_index), null, 0, battle_index)
				await create_timer(1.25).timeout
				for _frame in range(8):
					await process_frame
				if game.enemies.is_empty():
					_failures.append("Battle did not open for HUD capture")
				else:
					_dump_runi_visual_nodes(game)
					var mini_portrait_check := _find_node_by_name(game, "RuniMiniPortrait") as Sprite2D
					if mini_portrait_check == null or mini_portrait_check.texture == null:
						_failures.append("Battle HUD mini portrait Sprite2D is missing")
					else:
						var mini_visual_size := mini_portrait_check.texture.get_size() * mini_portrait_check.global_scale
						if mini_visual_size.x > 40.0 or mini_visual_size.y > 40.0:
							_failures.append("Battle HUD mini portrait exceeds 40x40: " + str(mini_visual_size))
					if game.potion_bag_button == null or not is_instance_valid(game.potion_bag_button) or not game.potion_bag_button.visible:
						_failures.append("Battle HUD Alchemist bag button is not visible")
					if game.energy_panel == null or not game.energy_panel.visible:
						_failures.append("Battle HUD energy panel is not visible")
					await _capture("13_battle_hud")

	game.queue_free()
	for _frame in range(3):
		await process_frame
	print("UI_SNAPSHOT_SUMMARY captured=%d failed=%d" % [_captured.size(), _failures.size()])
	for file_name in _captured:
		print("UI_SNAPSHOT_FILE ", file_name)
	for failure in _failures:
		push_error("UI_SNAPSHOT_FAILURE: " + failure)
	quit(1 if not _failures.is_empty() else 0)

func _close_modal(game: Node2D) -> void:
	if game.settings_panel != null and is_instance_valid(game.settings_panel):
		game.settings_panel.queue_free()
	game.settings_panel = null
	if game.race_talent_preview_layer != null and is_instance_valid(game.race_talent_preview_layer):
		game.race_talent_preview_layer.queue_free()
	game.race_talent_preview_layer = null
	game.talent_tree_preview_mode = false
	game.talent_tree_preview_race = ""
	await process_frame
	await process_frame

func _capture(file_stem: String) -> void:
	for _frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var viewport_image := root.get_texture().get_image()
	if viewport_image == null or viewport_image.is_empty():
		_failures.append("%s produced an empty viewport image" % file_stem)
		return
	if viewport_image.get_width() != _expected_window_size.x or viewport_image.get_height() != _expected_window_size.y:
		_failures.append("%s viewport capture size %sx%s does not match requested %sx%s" % [file_stem, str(viewport_image.get_width()), str(viewport_image.get_height()), str(_expected_window_size.x), str(_expected_window_size.y)])
	var file_path := _output_dir.path_join(file_stem + ".png")
	var save_error := viewport_image.save_png(file_path)
	if save_error != OK:
		_failures.append("Could not save %s (%s)" % [file_path, error_string(save_error)])
		return
	_captured.append(file_path)
	print("UI_SNAPSHOT ", file_path, " ", viewport_image.get_width(), "x", viewport_image.get_height())

func _dump_runi_visual_nodes(parent: Node) -> void:
	for child in parent.get_children():
		if child is Sprite2D:
			var sprite := child as Sprite2D
			var texture_path := sprite.texture.resource_path if sprite.texture != null else "<no texture>"
			print("UI_VISUAL_NODE class=Sprite2D name=%s global=%s scale=%s texture=%s" % [str(sprite.get_path()), str(sprite.global_position), str(sprite.global_scale), texture_path])
		elif child is AnimatedSprite2D:
			var animated := child as AnimatedSprite2D
			var frame_texture := animated.sprite_frames.get_frame_texture(animated.animation, animated.frame) if animated.sprite_frames != null else null
			var texture_path := frame_texture.resource_path if frame_texture != null else "<no frame texture>"
			print("UI_VISUAL_NODE class=AnimatedSprite2D name=%s global=%s scale=%s animation=%s texture=%s" % [str(animated.get_path()), str(animated.global_position), str(animated.global_scale), animated.animation, texture_path])
		elif child is TextureRect:
			var texture_rect := child as TextureRect
			var texture_path := texture_rect.texture.resource_path if texture_rect.texture != null else "<no texture>"
			var screen_rect := texture_rect.get_global_rect()
			if screen_rect.size.x >= 120.0 and screen_rect.size.y >= 120.0:
				print("UI_VISUAL_NODE class=TextureRect name=%s global=%s scale=%s rect=%s texture=%s" % [str(texture_rect.get_path()), str(texture_rect.global_position), str(texture_rect.get_global_transform().get_scale()), str(screen_rect), texture_path])
		_dump_runi_visual_nodes(child)

func _find_node_by_name(parent: Node, target_name: String) -> Node:
	if parent.name == target_name:
		return parent
	for child in parent.get_children():
		var found := _find_node_by_name(child, target_name)
		if found != null:
			return found
	return null

func _find_nodes_by_name(parent: Node, target_name: String) -> Array[Node]:
	var found_nodes: Array[Node] = []
	if parent.name == target_name:
		found_nodes.append(parent)
	for child in parent.get_children():
		found_nodes.append_array(_find_nodes_by_name(child, target_name))
	return found_nodes
