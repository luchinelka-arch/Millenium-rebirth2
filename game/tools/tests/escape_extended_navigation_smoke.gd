extends SceneTree

var MAIN_SCENE: PackedScene
const SAVE_PATHS := ["user://runi_meta.save", "user://runi_run.save", "user://music_preferences.cfg"]

var _save_backup: Dictionary = {}
var _passed := 0
var _failed := 0
var _failures: Array[String] = []

func _initialize() -> void:
	_backup_user_saves()
	call_deferred("_run_all")

func _backup_user_saves() -> void:
	for save_path in SAVE_PATHS:
		var exists := FileAccess.file_exists(save_path)
		_save_backup[save_path] = {"exists": exists, "bytes": FileAccess.get_file_as_bytes(save_path) if exists else PackedByteArray()}

func _restore_user_saves() -> void:
	for save_path in SAVE_PATHS:
		var backup: Dictionary = _save_backup.get(save_path, {"exists": false})
		if bool(backup.get("exists", false)):
			var file := FileAccess.open(save_path, FileAccess.WRITE)
			if file == null:
				_fail("save restore failed: " + save_path)
				continue
			file.store_buffer(backup.get("bytes", PackedByteArray()))
			file.close()
		else:
			if FileAccess.file_exists(save_path):
				var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
				if err != OK: _fail("save cleanup failed: %s (%s)" % [save_path, error_string(err)])

func _run_all() -> void:
	# Load the game scene after SceneTree initialization so project autoloads (NetSession) are registered.
	MAIN_SCENE = load("res://node_2d.tscn") as PackedScene
	if MAIN_SCENE == null:
		push_error("QA could not load res://node_2d.tscn")
		quit(1)
		return
	await _test_room_screens_escape_to_map()
	await _test_campfire_nested_escape()
	await _test_optional_event_reward_escape()
	await _test_combat_reward_escape_paths()
	await _test_biome_transition_escape()
	await _test_boss_dialogue_escape_enters_battle()
	await _test_boss_reply_escape_preserves_choice()
	_restore_user_saves()
	print("ESC_EXT_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	for failure in _failures: push_error("ESC_EXT_FAILURE: " + failure)
	quit(1 if _failed > 0 else 0)


func _new_game() -> Node2D:
	var game: Node2D = MAIN_SCENE.instantiate()
	root.add_child(game)
	for _frame in range(4):
		await process_frame
	return game

func _start_at_race_selection(game: Node2D) -> bool:
	game._leave_title_and_start(true)
	for _frame in range(3):
		await process_frame
	var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
	if vow_gate != null and vow_gate.is_open():
		vow_gate._on_no_vows()
		for _frame in range(3):
			await process_frame
	return game.settings_panel != null and is_instance_valid(game.settings_panel) and game.settings_panel.name == "RaceSelectionScreen"

func _press_escape(game: Node2D) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	event.echo = false
	game.get_viewport().push_input(event)
	for _frame in range(5):
		await process_frame

func _dispose_game(game: Node2D) -> void:
	if game != null and is_instance_valid(game):
		game.queue_free()
		await process_frame
		await process_frame

func _pass(label: String) -> void:
	_passed += 1
	print("ESC_NAV_PASS ", label)

func _fail(label: String) -> void:
	_failed += 1
	_failures.append(label)
	print("ESC_NAV_FAIL ", label)

func _expect(condition: bool, label: String) -> void:
	if condition:
		_pass(label)
	else:
		_fail(label)

func _start_at_map(game: Node2D) -> bool:
	var race_opened := await _start_at_race_selection(game)
	if not race_opened:
		return false
	var race_name := str(game.race_offers[0])
	game._architecture_modules["race"]._pick_race(race_name, game.settings_panel)
	for _frame in range(3):
		await process_frame
	game._finish_intro_and_open_map()
	for _frame in range(5):
		await process_frame
	return game.map_layer != null and is_instance_valid(game.map_layer)

func _wait_for_room_map(game: Node2D, label: String) -> void:
	for _frame in range(10):
		await process_frame
	_expect(game.map_layer != null and is_instance_valid(game.map_layer), label + " returns to map")
	_expect(not game.busy and not game._traveling and not game._encounter_return_pending, label + " releases busy/travel/return locks")
	_expect(game.settings_panel == null or not is_instance_valid(game.settings_panel), label + " clears the room modal reference")

func _expect_escape_action(panel: Control, label: String) -> void:
	var action_value: Variant = panel.get_meta("escape_action", Callable()) if panel != null and is_instance_valid(panel) else Callable()
	_expect(action_value is Callable and action_value.is_valid(), label + " has a valid Escape action")

func _campfire_button_by_title(panel: Control, wanted_title: String) -> Button:
	if panel == null or not is_instance_valid(panel):
		return null
	for candidate in panel.find_children("*", "Button", true, false):
		if not (candidate is Button):
			continue
		for label in candidate.find_children("*", "Label", true, false):
			if label is Label and str(label.text) == wanted_title:
				return candidate
	return null

func _test_room_screens_escape_to_map() -> void:
	var game := await _new_game()
	var map_opened := await _start_at_map(game)
	_expect(map_opened, "room Escape test starts on map")
	if not map_opened:
		await _dispose_game(game)
		return

	game.show_shop_room()
	await process_frame
	var shop_panel := game.settings_panel as Control
	_expect(shop_panel != null and shop_panel.name == "ShopModal", "shop modal opens and is tracked")
	_expect_escape_action(shop_panel, "shop modal")
	await _press_escape(game)
	await _wait_for_room_map(game, "shop Escape")

	game.gold = maxi(game.gold, 100)
	game.show_shop_room()
	await process_frame
	var shop_for_remove := game.settings_panel as Control
	var remove_button: Button = null
	if shop_for_remove != null:
		for candidate in shop_for_remove.find_children("*", "Button", true, false):
			if candidate is Button and str(candidate.text).begins_with("УДАЛИТЬ"):
				remove_button = candidate
				break
	_expect(remove_button != null, "shop exposes the card-removal action for nested modal test")
	if remove_button != null:
		remove_button.emit_signal("pressed")
		await process_frame
		var card_chooser := game.settings_panel as Control
		_expect(card_chooser != null, "shop card chooser opens")
		_expect_escape_action(card_chooser, "shop card chooser")
		await _press_escape(game)
		for _frame in range(4): await process_frame
		_expect(game.settings_panel != null and is_instance_valid(game.settings_panel) and game.settings_panel.name == "ShopModal", "Escape from shop card chooser returns to shop")
		_expect(game.busy, "returning to shop keeps room state active")
		await _press_escape(game)
		await _wait_for_room_map(game, "shop exit after nested chooser")
	else:
		await _press_escape(game)
		await _wait_for_room_map(game, "shop Escape fallback")

	game.show_event_room()
	await process_frame
	var event_panel := game.settings_panel as Control
	_expect(event_panel != null and is_instance_valid(event_panel), "random event branch registers its active dialog")
	_expect_escape_action(event_panel, "random event dialog")
	await _press_escape(game)
	await _wait_for_room_map(game, "random event Escape")

	if not game.WANDERERS.is_empty():
		game._show_wanderer(game.WANDERERS[0])
		await process_frame
		var wanderer_panel := game.settings_panel as Control
		_expect(wanderer_panel != null and is_instance_valid(wanderer_panel), "wanderer dialogue is tracked as a modal")
		_expect_escape_action(wanderer_panel, "wanderer dialogue")
		await _press_escape(game)
		await _wait_for_room_map(game, "wanderer Escape")
	else:
		_fail("wanderer definitions available for Escape test")

	var npc_names: Array = game.NPC_DEFS.keys()
	if not npc_names.is_empty():
		var companion_overlay := ColorRect.new()
		companion_overlay.size = Vector2(game.VW, game.VH)
		game.add_child(companion_overlay)
		game._show_companion_event(str(npc_names[0]), companion_overlay)
		await process_frame
		var companion_panel := game.settings_panel as Control
		_expect(companion_panel != null and is_instance_valid(companion_panel), "companion meeting dialog is tracked as a modal")
		_expect_escape_action(companion_panel, "companion meeting dialog")
		await _press_escape(game)
		await _wait_for_room_map(game, "companion meeting Escape")
	else:
		_fail("companion definitions available for Escape test")

	game.show_chest_room()
	await process_frame
	var chest_panel := game.settings_panel as Control
	_expect(chest_panel != null and chest_panel.name == "EquipmentChestRewardModal", "chest reward modal opens and is tracked")
	_expect_escape_action(chest_panel, "chest reward modal")
	await _press_escape(game)
	await _wait_for_room_map(game, "chest Escape")

	game.show_rest_room()
	await process_frame
	var campfire_panel := game.settings_panel as Control
	_expect(campfire_panel != null and is_instance_valid(campfire_panel), "campfire is tracked as a modal")
	_expect_escape_action(campfire_panel, "campfire")
	await _press_escape(game)
	await _wait_for_room_map(game, "campfire Escape")
	await _dispose_game(game)

func _test_campfire_nested_escape() -> void:
	var game := await _new_game()
	var map_opened := await _start_at_map(game)
	_expect(map_opened, "campfire nested test starts on map")
	if not map_opened:
		await _dispose_game(game)
		return
	game.show_rest_room()
	await process_frame
	var campfire := game.settings_panel as Control
	var forge_button := _campfire_button_by_title(campfire, "КОВКА")
	_expect(forge_button != null, "campfire forge action is present")
	if forge_button != null:
		forge_button.emit_signal("pressed")
		for _frame in range(3): await process_frame
		var forge_panel := game.settings_panel as Control
		_expect(forge_panel != null and forge_panel.name == "CardForgeOverlay", "campfire opens card forge chooser")
		_expect_escape_action(forge_panel, "campfire card forge")
		await _press_escape(game)
		await _wait_for_room_map(game, "campfire forge Escape")
	else:
		await _dispose_game(game)
		return

	var curse_pool: Array = game._curse_card_pool()
	_expect(not curse_pool.is_empty(), "curse pool available for campfire cleanse test")
	if not curse_pool.is_empty():
		game.deck.append(str(curse_pool[0]))
		game.show_rest_room()
		await process_frame
		var campfire_for_curse := game.settings_panel as Control
		var cleanse_button := _campfire_button_by_title(campfire_for_curse, "ОЧИЩЕНИЕ")
		_expect(cleanse_button != null and not cleanse_button.disabled, "campfire cleanse action enables for a cursed deck")
		if cleanse_button != null:
			cleanse_button.emit_signal("pressed")
			await process_frame
			var curse_panel := game.settings_panel as Control
			_expect(curse_panel != null, "campfire opens curse removal chooser")
			_expect_escape_action(curse_panel, "campfire curse removal chooser")
			await _press_escape(game)
			await _wait_for_room_map(game, "campfire cleanse Escape")
	await _dispose_game(game)

func _test_optional_event_reward_escape() -> void:
	var game := await _new_game()
	var map_opened := await _start_at_map(game)
	_expect(map_opened, "optional event reward test starts on map")
	if not map_opened:
		await _dispose_game(game)
		return
	game.busy = true
	var reward: Dictionary = {"kind":"Монеты", "name":"5 Я-коинов", "desc":"Тестовая награда", "grant":func() -> void: game.gold += 5}
	game._show_optional_event_rewards([reward], 0, ["Тест события"], false)
	await process_frame
	var reward_panel := game.settings_panel as Control
	_expect(reward_panel != null, "optional event reward dialog is registered")
	_expect_escape_action(reward_panel, "optional event reward dialog")
	await _press_escape(game)
	await _wait_for_room_map(game, "optional event reward Escape")
	await _dispose_game(game)

func _test_combat_reward_escape_paths() -> void:
	var game := await _new_game()
	var map_opened := await _start_at_map(game)
	_expect(map_opened, "combat reward test starts on map")
	if not map_opened:
		await _dispose_game(game)
		return
	game._show_battle_reward(["Удар", "Щит", "Огненный шар"], false, false)
	await process_frame
	var standard_reward := game.settings_panel as Control
	_expect(standard_reward != null and standard_reward.name == "BattleRewardModal", "standard battle reward opens")
	_expect_escape_action(standard_reward, "standard battle reward")
	await _press_escape(game)
	await _wait_for_room_map(game, "standard battle reward Escape")

	game._show_battle_reward(["Удар", "Щит", "Огненный шар"], true, false)
	await process_frame
	var boss_card_reward := game.settings_panel as Control
	_expect(boss_card_reward != null and boss_card_reward.name == "BattleRewardModal", "boss card reward opens")
	await _press_escape(game)
	for _frame in range(3): await process_frame
	var boss_instant_reward := game.settings_panel as Control
	_expect(boss_instant_reward != null and boss_instant_reward.name == "BossInstantRewardModal", "Escape from boss card reward advances to the boss instant reward")
	_expect_escape_action(boss_instant_reward, "boss instant reward")
	await _press_escape(game)
	await _wait_for_room_map(game, "boss instant reward Escape")

	game._show_relic_choice(true)
	await process_frame
	var relic_choice := game.settings_panel as Control
	_expect(relic_choice != null and relic_choice.name == "EliteRelicChoiceModal", "elite relic reward opens")
	_expect_escape_action(relic_choice, "elite relic choice")
	await _press_escape(game)
	await _wait_for_room_map(game, "elite relic choice Escape")
	await _dispose_game(game)

func _test_biome_transition_escape() -> void:
	var game := await _new_game()
	var map_opened := await _start_at_map(game)
	_expect(map_opened, "biome transition test starts on map")
	if not map_opened:
		await _dispose_game(game)
		return
	game._show_biome_transition()
	await process_frame
	var transition_panel := game.settings_panel as Control
	_expect(transition_panel != null and transition_panel.name == "BiomeTransitionModal", "biome transition is registered as a modal")
	_expect_escape_action(transition_panel, "biome transition")
	await _press_escape(game)
	await _wait_for_room_map(game, "biome transition Escape")
	await _dispose_game(game)

func _test_boss_dialogue_escape_enters_battle() -> void:
	var game := await _new_game()
	var map_opened := await _start_at_map(game)
	_expect(map_opened, "boss dialogue test starts on map")
	if not map_opened:
		await _dispose_game(game)
		return
	game.floor_num = game.FLOORS_PER_BIOME
	game.show_boss_dialogue()
	await process_frame
	var boss_panel := game.settings_panel as Control
	_expect(boss_panel != null and boss_panel.name == "BossDialogueModal", "boss dialogue opens")
	_expect_escape_action(boss_panel, "boss dialogue")
	await _press_escape(game)
	for _frame in range(4): await process_frame
	_expect(game.settings_panel == null or not is_instance_valid(game.settings_panel), "boss dialogue closes after Escape")
	_expect(not game.enemies.is_empty(), "boss dialogue Escape proceeds into the mandatory battle")
	_expect(game.hand_box != null and is_instance_valid(game.hand_box) and game.hand_box.visible, "boss dialogue Escape restores the battle hand")
	_expect(not game.busy, "boss dialogue Escape releases the turn lock")
	await _dispose_game(game)

func _test_boss_reply_escape_preserves_choice() -> void:
	var game := await _new_game()
	var map_opened := await _start_at_map(game)
	_expect(map_opened, "boss reply test starts on map")
	if not map_opened:
		await _dispose_game(game)
		return
	game.floor_num = game.FLOORS_PER_BIOME
	game.player_hp = maxi(1, game.player_max_hp - 20)
	var boss_name := str(game.biome().get("boss", ""))
	var boss_dialogue: Dictionary = game.BOSS_DIALOGUES.get(boss_name, {})
	var boss_choices: Array = boss_dialogue.get("choices", [])
	var expected_effect := str(boss_choices[0].get("eff", "")) if not boss_choices.is_empty() else ""
	var strength_before := int(game.player_strength)
	var block_before := int(game.player_block)
	var hp_before := int(game.player_hp)
	game.show_boss_dialogue()
	await process_frame
	var boss_panel := game.settings_panel as Control
	var choice_buttons: Array = boss_panel.find_children("*", "Button", true, false) if boss_panel != null else []
	_expect(not choice_buttons.is_empty(), "boss dialogue exposes response choices")
	_expect(not expected_effect.is_empty(), "boss response has a defined gameplay effect")
	if not choice_buttons.is_empty():
		(choice_buttons[0] as Button).emit_signal("pressed")
		for _frame in range(2): await process_frame
		var reply_panel := game.settings_panel as Control
		_expect_escape_action(reply_panel, "boss reply confirmation")
		await _press_escape(game)
		for _frame in range(4): await process_frame
		_expect(not game.enemies.is_empty(), "Escape from boss reply proceeds to the boss battle")
		var effect_preserved := false
		match expected_effect:
			"BOSS_A": effect_preserved = int(game.player_block) >= block_before + 8
			"BOSS_B":
				for enemy in game.enemies:
					if int(enemy.get("vuln", 0)) >= 3: effect_preserved = true
			"BOSS_C": effect_preserved = int(game.player_strength) >= strength_before + 3
			"BOSS_SILENCE": effect_preserved = bool(game.boss_ability_disabled)
			"BOSS_POISON":
				for enemy in game.enemies:
					if int(enemy.get("poison", 0)) >= 5: effect_preserved = true
			"BOSS_HEAL": effect_preserved = int(game.player_hp) >= mini(game.player_max_hp, hp_before + 15)
		_expect(effect_preserved, "Escape preserves selected boss response effect: " + expected_effect)
		_expect(not game.busy, "boss reply Escape releases the turn lock")
	await _dispose_game(game)
