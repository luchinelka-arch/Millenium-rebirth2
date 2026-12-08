extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://node_2d.tscn")

var _output_dir := ""
var _captured: Array[String] = []
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_output_dir = OS.get_environment("UI_SCREENSHOT_DIR")
	if _output_dir.is_empty():
		_output_dir = "/tmp/runi-ui-screenshots"
	DirAccess.make_dir_recursive_absolute(_output_dir)
	DisplayServer.window_set_size(Vector2i(1920, 1080))

	var game: Node2D = MAIN_SCENE.instantiate()
	root.add_child(game)
	for _frame in range(8):
		await process_frame
	await create_timer(0.7).timeout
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
	# Keep the preview's unlocked states consistent with its seeded counters/collections.
	game.meta["achievements"] = [
		"first_blood", "boss_slayer", "boss_2", "boss_x3", "survivor",
		"collector", "friend", "companion_1", "companion_3", "companion_5",
		"quest_done", "cards_50", "cards_100", "cards_200",
		"equip_10", "equip_30", "equip_54", "relic_5", "relic_10", "relic_20",
		"talent_1", "upgrader", "no_damage"
	]
	game.quest_counters["kills"] = 11
	game.quest_counters["gold"] = 240
	game.quest_counters["upgrades"] = 2
	game.quest_counters["no_dmg_floors"] = 1

	game.show_achievements()
	await _capture("02_achievements")
	await _close_modal(game)

	game._architecture_modules["quests"].show_quests_panel()
	await _capture("03_quest_journal")
	await _close_modal(game)

	game._architecture_modules["inventory"].show_equip_panel()
	await _capture("04_equipment")
	await _close_modal(game)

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

	game._architecture_modules["deck"].show_upgrade_chooser()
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
	var help_tabs := _find_node_by_name(game, "HelpTabs") as TabContainer
	if help_tabs != null:
		help_tabs.current_tab = 1
		await process_frame
		await process_frame
	var race_option := _find_node_by_name(game, "HelpRaceDropdown") as OptionButton
	if race_option != null:
		race_option.show_popup()
		await _capture("12_race_dropdown")
	else:
		_failures.append("HelpRaceDropdown was not found in the knowledge archive")
	await _close_modal(game)

	# Use the actual race/prologue/map transition to capture the combat HUD.
	game._leave_title_and_start(true)
	for _frame in range(5):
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
