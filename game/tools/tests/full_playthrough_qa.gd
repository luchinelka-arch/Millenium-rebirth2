extends SceneTree

const RUN_COUNT := 3
const SAVE_PATHS := ["user://runi_meta.save", "user://runi_run.save", "user://music_preferences.cfg"]
const MAIN_SCENE_PATH := "res://node_2d.tscn"
const DriverScript = preload("res://tools/tests/full_run_driver.gd")

var _save_backup: Dictionary = {}
var _results: Array[Dictionary] = []
var _failures: Array[String] = []

func _initialize() -> void:
	_backup_user_saves()
	call_deferred("_run_all")

func _frames(count: int = 1) -> void:
	for _i in range(count):
		await process_frame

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
				push_error("FULL_RUN_SAVE_RESTORE_FAILED: " + save_path)
				continue
			file.store_buffer(backup.get("bytes", PackedByteArray()))
			file.close()
		elif FileAccess.file_exists(save_path):
			var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
			if remove_error != OK:
				push_error("FULL_RUN_SAVE_CLEANUP_FAILED: %s (%s)" % [save_path, error_string(remove_error)])

func _run_all() -> void:
	Engine.time_scale = 8.0
	var scene := load(MAIN_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("FULL_RUN_SCENE_LOAD_FAILED")
		_restore_user_saves()
		quit(1)
		return

	for run_index in range(RUN_COUNT):
		await _run_one(scene, run_index)

	var passed := _results.size() - _failures.size()
	for result in _results:
		print("FULL_RUN_RESULT " + JSON.stringify(result))
	print("FULL_RUN_SUMMARY passed=%d failed=%d" % [passed, _failures.size()])
	for failure in _failures:
		push_error("FULL_RUN_FAILURE: " + failure)
	_restore_user_saves()
	Engine.time_scale = 1.0
	quit(1 if not _failures.is_empty() else 0)

func _run_one(scene: PackedScene, run_index: int) -> void:
	seed(741903 + run_index * 1009)
	var game: Variant = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await _frames(4)

	if not game.has_method("_leave_title_and_start"):
		_failures.append("run %d: missing new-game entry point" % (run_index + 1))
		game.queue_free()
		await _frames(3)
		return

	game._leave_title_and_start(true)
	await _frames(4)

	var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
	for _i in range(600):
		if vow_gate != null and vow_gate.is_open():
			break
		await process_frame
	if vow_gate != null and vow_gate.is_open():
		vow_gate._on_no_vows()

	var race_ready := false
	for _i in range(900):
		if game.race_offers.size() == 3 and is_instance_valid(game.settings_panel) and bool(game.settings_panel.get_meta("race_selection_screen", false)):
			race_ready = true
			break
		await process_frame
	if not race_ready:
		_failures.append("run %d: race selection did not open" % (run_index + 1))
		_results.append({"run": run_index + 1, "ok": false, "failure": "race selection did not open"})
		game.queue_free()
		await _frames(3)
		return

	var race_name := str(game.race_offers[run_index % game.race_offers.size()])
	var race_module: Variant = game._architecture_modules.get("race")
	if race_module == null:
		_failures.append("run %d: race progression module missing" % (run_index + 1))
		game.queue_free()
		await _frames(3)
		return
	race_module._pick_race(race_name, game.settings_panel)
	await _frames(3)
	if str(game.player_race) != race_name or game.deck.is_empty():
		_failures.append("run %d: race or starter deck not committed" % (run_index + 1))
		_results.append({"run": run_index + 1, "ok": false, "race": race_name, "failure": "race/deck"})
		game.queue_free()
		await _frames(3)
		return

	game._finish_intro_and_open_map()
	var map_ready := false
	for _i in range(900):
		if is_instance_valid(game.map_layer) and not game.biome_map.get("tiers", []).is_empty():
			map_ready = true
			break
		await process_frame
	if not map_ready:
		_failures.append("run %d: procedural map did not open" % (run_index + 1))
		_results.append({"run": run_index + 1, "ok": false, "race": race_name, "failure": "map"})
		game.queue_free()
		await _frames(3)
		return

	var driver: RefCounted = DriverScript.new()
	driver.configure(self, game, false)
	var result: Dictionary = await driver.run_to_terminal(280)
	result["run"] = run_index + 1
	result["race"] = race_name
	_results.append(result)
	if not bool(result.get("ok", false)):
		_failures.append("run %d: %s" % [run_index + 1, str(result.get("error", "unknown failure"))])
	print("FULL_RUN_PROGRESS " + JSON.stringify(result))

	game.queue_free()
	await _frames(5)
	current_scene = null
