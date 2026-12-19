extends SceneTree

var MAIN_SCENE: PackedScene
const RUN_COUNT := 5
const MAX_TURNS_PER_RUN := 4
const SAVE_PATHS := ["user://runi_meta.save", "user://runi_run.save", "user://music_preferences.cfg"]

var _save_backup: Dictionary = {}
var failures: Array[String] = []
var results: Array[Dictionary] = []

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
				push_error("FIVE_RUN_SAVE_RESTORE_FAILED: " + save_path)
				continue
			file.store_buffer(backup.get("bytes", PackedByteArray()))
			file.close()
		else:
			var absolute_path := ProjectSettings.globalize_path(save_path)
			if FileAccess.file_exists(save_path):
				var remove_error := DirAccess.remove_absolute(absolute_path)
				if remove_error != OK:
					push_error("FIVE_RUN_SAVE_CLEANUP_FAILED: %s (%s)" % [save_path, error_string(remove_error)])

func _run_all() -> void:
	# Load the game scene after SceneTree initialization so project autoloads (NetSession) are registered.
	MAIN_SCENE = load("res://node_2d.tscn") as PackedScene
	if MAIN_SCENE == null:
		push_error("QA could not load res://node_2d.tscn")
		quit(1)
		return
	for run_index in range(RUN_COUNT):
		await _run_one(run_index)
	for result in results:
		print("FIVE_RUN_RESULT ", JSON.stringify(result))
	print("FIVE_RUN_SUMMARY passed=%d failed=%d" % [results.size() - failures.size(), failures.size()])
	for failure in failures:
		push_error("FIVE_RUN_FAILURE: " + failure)
	_restore_user_saves()
	quit(1 if not failures.is_empty() else 0)

func _run_one(run_index: int) -> void:
	var row := {"run": run_index + 1, "race": "", "floor": 0, "enemy_count": 0, "turns": 0, "cards_played": 0, "outcome": "", "hp": 0}
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	if not game.has_method("_leave_title_and_start"):
		_fail(row, "missing title start handler")
		game.queue_free()
		await process_frame
		return

	game._leave_title_and_start(true)
	await process_frame
	await process_frame
	# The current start flow opens the vow gate before race selection.
	var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
	if vow_gate != null and vow_gate.is_open():
		vow_gate._on_no_vows() # Exercise the actual "БЕЗ ОБЕТОВ" action.
		await process_frame
		await process_frame

	if not (game.player_bar is TextureRect):
		_fail(row, "player_bar is not TextureRect after build_ui; actual=%s" % [game.player_bar.get_class() if game.player_bar != null else "null"])
		game.queue_free()
		await process_frame
		return
	if game.player_bar.get_parent() == null:
		_fail(row, "player_bar has no parent after UI construction")
		game.queue_free()
		await process_frame
		return

	if game.race_offers.is_empty() or game.settings_panel == null:
		_fail(row, "race selection did not open")
		game.queue_free()
		await process_frame
		return

	var race_name := str(game.race_offers[run_index % game.race_offers.size()])
	row["race"] = race_name
	var race_module: Object = game._architecture_modules["race"]
	race_module._pick_race(race_name, game.settings_panel)
	await process_frame
	await process_frame

	if str(game.player_race) != race_name:
		_fail(row, "race selection did not commit")
		game.queue_free()
		await process_frame
		return
	if game.deck.is_empty():
		_fail(row, "race starter deck is empty")
		game.queue_free()
		await process_frame
		return

	# The real run goes through the prologue into the procedural map.
	game._finish_intro_and_open_map()
	await process_frame
	await process_frame
	if game.map_layer == null or not is_instance_valid(game.map_layer):
		_fail(row, "map did not open after prologue")
		game.queue_free()
		await process_frame
		return
	if game.biome_map.get("tiers", []).is_empty():
		_fail(row, "procedural map has no tiers")
		game.queue_free()
		await process_frame
		return

	# Enter battle through the same selectable map node and travel tween used by players.
	var first_tier: Array = game.biome_map.get("tiers", [])[0]
	var battle_node_index := first_tier.find("battle")
	if battle_node_index < 0 or not game._map_node_available(0, battle_node_index, 0):
		_fail(row, "first map tier has no reachable battle node")
		game.queue_free()
		await process_frame
		return
	var battle_node_position: Vector2 = game._map_node_pos(0, battle_node_index)
	game._travel_to("battle", battle_node_position, null, 0, battle_node_index)
	# Headless runs can advance process_frame faster than wall-clock time; the
	# travel tween is time-based, so wait for its full documented maximum duration.
	await create_timer(1.25).timeout
	for wait_frame in range(8):
		await process_frame
		if not game._traveling and not game.enemies.is_empty():
			break
	if game.enemies.is_empty():
		_fail(row, "map travel did not enter selected battle node; traveling=%s map=%s sprite=%s tween=%s map_taken=%s tier0=%s selected=%d paused=%s" % [str(game._traveling), str(game.map_layer != null and is_instance_valid(game.map_layer)), str(game._map_runi_sprite != null and is_instance_valid(game._map_runi_sprite)), str(game._map_runi_idle_tween != null and game._map_runi_idle_tween.is_valid()), str(game.map_taken), str(first_tier), battle_node_index, str(game.get_tree().paused)])
		game.queue_free()
		await process_frame
		return
	# Keep one target for deterministic card targeting; this still uses the real
	# encounter generator and selected map-node battle transition.
	if game.enemies.size() > 1:
		game.enemies = [game.enemies[0]]
		game._clear_enemy_visuals()
		game._build_enemy_visuals()
	row["floor"] = int(game.floor_num)
	row["enemy_count"] = int(game.enemies.size())
	await process_frame

	if game.enemies.is_empty():
		_fail(row, "enemy generation returned no enemies")
		game.queue_free()
		await process_frame
		return
	if game.hand.is_empty():
		_fail(row, "first player turn dealt no cards")
		game.queue_free()
		await process_frame
		return
	if not (game.player_bar is TextureRect):
		_fail(row, "player health TextureRect lost during battle setup")
		game.queue_free()
		await process_frame
		return

	# A small deterministic card-play loop exercises cost checks, card effects,
	# target routing, enemy HP updates, end-turn processing and death handling.
	for turn_index in range(MAX_TURNS_PER_RUN):
		row["turns"] = turn_index + 1
		var plays_this_turn := 0
		while plays_this_turn < 5 and not game._all_enemies_dead():
			var best_index := -1
			var best_score := -999999.0
			for card_index in range(game.hand.size()):
				var card_name := str(game.hand[card_index])
				var card_info: Dictionary = game.card_info(card_name)
				if bool(card_info.get("curse", false)):
					continue
				var cost := int(card_info.get("cost", 0))
				if game.all_cards_free or game.next_card_free or (game.player_crown_first_card_free and not game.race_crown_card_used):
					cost = 0
				if cost > int(game.energy):
					continue
				var score := float(int(card_info.get("dmg", 0))) * 2.0 + float(int(card_info.get("block", 0))) * 0.7 - float(cost) * 0.1
				if bool(card_info.get("multi", false)):
					score += 1.0
				if score > best_score:
					best_score = score
					best_index = card_index
			if best_index < 0:
				break
			await game.play_card(best_index, 0)
			plays_this_turn += 1
			row["cards_played"] = int(row["cards_played"]) + 1
			await process_frame
			if game.run_finished or not is_instance_valid(game):
				break
		if game._all_enemies_dead():
			row["outcome"] = "first_encounter_victory"
			break
		if int(game.player_hp) <= 0 or bool(game.run_finished):
			row["outcome"] = "death_or_run_end"
			break
		await game._on_end_turn()
		await process_frame
		await process_frame

	if str(row["outcome"]).is_empty():
		row["outcome"] = "combat_smoke_completed"
	row["hp"] = int(game.player_hp)
	results.append(row)
	print("FIVE_RUN_PROGRESS ", JSON.stringify(row))
	game.queue_free()
	await process_frame
	await process_frame

func _fail(row: Dictionary, reason: String) -> void:
	row["outcome"] = "failed"
	row["failure"] = reason
	results.append(row)
	failures.append("run %d: %s" % [int(row["run"]), reason])
	print("FIVE_RUN_PROGRESS ", JSON.stringify(row))
