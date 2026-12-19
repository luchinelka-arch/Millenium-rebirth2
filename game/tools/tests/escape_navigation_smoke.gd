extends SceneTree

var MAIN_SCENE: PackedScene
const SAVE_PATHS := ["user://runi_meta.save", "user://runi_run.save", "user://music_preferences.cfg"]

var _save_backup: Dictionary = {}
var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _target_cancel_received := false
var _relic_decline_received := false
var _target_test_game: Node2D = null
var _relic_test_game: Node2D = null

func _initialize() -> void:
	_backup_user_saves()
	call_deferred("_run_all")

func _backup_user_saves() -> void:
	for save_path in SAVE_PATHS:
		var exists := FileAccess.file_exists(save_path)
		_save_backup[save_path] = {
			"exists": exists,
			"bytes": FileAccess.get_file_as_bytes(save_path) if exists else PackedByteArray()
		}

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
				var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
				if remove_error != OK:
					_fail("save cleanup failed: %s (%s)" % [save_path, error_string(remove_error)])

func _run_all() -> void:
	# Load the game scene after SceneTree initialization so project autoloads (NetSession) are registered.
	MAIN_SCENE = load("res://node_2d.tscn") as PackedScene
	if MAIN_SCENE == null:
		push_error("QA could not load res://node_2d.tscn")
		quit(1)
		return
	await _test_race_cancel_returns_to_title()
	await _test_race_talent_preview_escape_stack()
	await _test_prologue_escape_skips_to_map()
	await _test_map_and_battle_modal_escape()
	await _test_target_selection_escape()
	await _test_relic_offer_escape_declines_safely()
	_restore_user_saves()
	print("ESC_NAV_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	for failure in _failures:
		push_error("ESC_NAV_FAILURE: " + failure)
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

func _test_race_cancel_returns_to_title() -> void:
	var game := await _new_game()
	var race_opened := await _start_at_race_selection(game)
	_expect(race_opened, "race selection opened")
	_expect(game.player_bar != null and is_instance_valid(game.player_bar), "pre-cancel run HUD was actually created")
	await _press_escape(game)
	_expect(game.title_screen_layer != null and is_instance_valid(game.title_screen_layer), "Escape from race selection opens title screen")
	_expect(game.settings_panel == null or not is_instance_valid(game.settings_panel), "race selection modal removed")
	_expect(game.player_bar == null or not is_instance_valid(game.player_bar), "old battle HUD detached and freed")
	_expect(game.hand_box == null or not is_instance_valid(game.hand_box), "old battle hand detached and freed")
	_expect(game.race_chooser_presenter == null, "race chooser presenter reference cleared")
	_expect(not game.busy and not game._traveling, "cancelled start has no busy/travel lock")
	_expect(game.player_race.is_empty(), "cancelled start does not commit a race")
	_expect(not FileAccess.file_exists(game.RUN_PATH), "cancelled new run does not leave a run save")
	await _dispose_game(game)

func _test_race_talent_preview_escape_stack() -> void:
	var game := await _new_game()
	var race_opened := await _start_at_race_selection(game)
	_expect(race_opened, "race selection opened for preview stack")
	var race_name := str(game.race_offers[0])
	game._show_race_talent_preview(race_name, game.settings_panel)
	for _frame in range(2):
		await process_frame
	_expect(game.race_talent_preview_layer != null and is_instance_valid(game.race_talent_preview_layer), "race talent preview opened")
	await _press_escape(game)
	_expect(game.race_talent_preview_layer == null, "first Escape closes nested race talent preview only")
	_expect(game.settings_panel != null and is_instance_valid(game.settings_panel) and game.settings_panel.name == "RaceSelectionScreen", "first Escape preserves race selection underneath")
	await _press_escape(game)
	_expect(game.title_screen_layer != null and is_instance_valid(game.title_screen_layer), "second Escape cancels race selection to title")
	_expect(game.settings_panel == null or not is_instance_valid(game.settings_panel), "second Escape removes race selector")
	await _dispose_game(game)

func _test_prologue_escape_skips_to_map() -> void:
	var game := await _new_game()
	var race_opened := await _start_at_race_selection(game)
	_expect(race_opened, "race selection opened for prologue route")
	var race_name := str(game.race_offers[0])
	game._architecture_modules["race"]._pick_race(race_name, game.settings_panel)
	for _frame in range(3):
		await process_frame
	_expect(game.intro_overlay != null and is_instance_valid(game.intro_overlay), "race choice opens prologue")
	await _press_escape(game)
	_expect(game.intro_overlay == null, "Escape closes prologue")
	_expect(game.map_layer != null and is_instance_valid(game.map_layer), "prologue Escape continues to map, not an empty battle")
	_expect(not game.busy, "prologue Escape releases busy state")
	_expect(game.player_race == race_name, "prologue Escape preserves selected race")
	await _dispose_game(game)

func _test_map_and_battle_modal_escape() -> void:
	var game := await _new_game()
	var race_opened := await _start_at_race_selection(game)
	_expect(race_opened, "race selection opened for modal test")
	var race_name := str(game.race_offers[0])
	game._architecture_modules["race"]._pick_race(race_name, game.settings_panel)
	for _frame in range(3):
		await process_frame
	game._finish_intro_and_open_map()
	for _frame in range(3):
		await process_frame
	_expect(game.map_layer != null and is_instance_valid(game.map_layer), "map created for Escape modal tests")
	game.show_quests_panel()
	for _frame in range(2):
		await process_frame
	_expect(game.settings_panel != null and is_instance_valid(game.settings_panel), "quest journal opened on map")
	await _press_escape(game)
	_expect(game.settings_panel == null or not is_instance_valid(game.settings_panel), "Escape closes quest journal")
	_expect(game.map_layer != null and is_instance_valid(game.map_layer), "closing quest journal returns to map")
	_expect(not game.busy, "closing quest journal does not lock the run")

	var tiers: Array = game.biome_map.get("tiers", [])
	if tiers.is_empty():
		_fail("generated map has tiers for battle test")
		await _dispose_game(game)
		return
	var first_tier: Array = tiers[0]
	var battle_index := first_tier.find("battle")
	if battle_index < 0 or not game._map_node_available(0, battle_index, 0):
		_fail("first-tier battle node is reachable for Escape test")
		await _dispose_game(game)
		return
	game._travel_to("battle", game._map_node_pos(0, battle_index), null, 0, battle_index)
	await create_timer(1.25).timeout
	for _frame in range(8):
		await process_frame
		if not game._traveling and not game.enemies.is_empty():
			break
	_expect(not game.enemies.is_empty(), "map travel reaches battle before modal Escape test")
	if game.enemies.is_empty():
		await _dispose_game(game)
		return
	game.show_deck_panel()
	for _frame in range(2):
		await process_frame
	_expect(game.settings_panel != null and is_instance_valid(game.settings_panel), "deck panel opens in active battle")
	await _press_escape(game)
	_expect(game.settings_panel == null or not is_instance_valid(game.settings_panel), "Escape closes deck panel")
	_expect(game.enemies.size() > 0, "closing deck panel does not discard battle state")
	_expect(game.hand_box != null and is_instance_valid(game.hand_box) and game.hand_box.visible, "closing deck panel restores player hand")
	_expect(not game.busy, "closing deck panel does not leave battle busy")
	await _dispose_game(game)

func _test_target_selection_escape() -> void:
	var game := await _new_game()
	_target_test_game = game
	game.enemy_target_selected.connect(_on_target_cancel_test)
	game._target_selection_active = true
	_target_cancel_received = false
	await _press_escape(game)
	_expect(_target_cancel_received, "Escape emits target cancellation sentinel")
	_expect(not game._target_selection_active, "target owner can clear selection without losing turn state")
	_target_test_game = null
	await _dispose_game(game)

func _on_target_cancel_test(index: int) -> void:
	if index == -1:
		_target_cancel_received = true
		if _target_test_game != null and is_instance_valid(_target_test_game):
			_target_test_game._target_selection_active = false

func _test_relic_offer_escape_declines_safely() -> void:
	var game := await _new_game()
	var race_opened := await _start_at_race_selection(game)
	_expect(race_opened, "race selection opened for relic decline route")
	var race_name := str(game.race_offers[0])
	game._architecture_modules["race"]._pick_race(race_name, game.settings_panel)
	for _frame in range(3):
		await process_frame
	game._finish_intro_and_open_map()
	for _frame in range(3):
		await process_frame
	_relic_test_game = game
	var relic_offer := CanvasLayer.new()
	relic_offer.name = "EscapeRelicOfferTest"
	relic_offer.set_meta("after_decline", Callable(self, "_on_relic_decline_test"))
	game.add_child(relic_offer)
	game.relic_discovery_layer = relic_offer
	_relic_decline_received = false
	await _press_escape(game)
	_expect(_relic_decline_received, "Escape invokes relic after-decline callback")
	_expect(game.relic_discovery_layer == null, "Escape clears relic discovery layer reference")
	_expect(game.map_layer != null and is_instance_valid(game.map_layer), "declining relic returns to map safely")
	_relic_test_game = null
	await _dispose_game(game)

func _on_relic_decline_test() -> void:
	_relic_decline_received = true
	if _relic_test_game != null and is_instance_valid(_relic_test_game):
		_relic_test_game.show_map()
