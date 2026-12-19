extends SceneTree

const MAIN_SCENE_PATH := "res://node_2d.tscn"
const DriverScript = preload("res://tools/tests/full_run_driver.gd")

var stage := "startup"
var host := false
var game: Variant
var net: Variant
var base := ""

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String = "") -> void:
	push_error("DUO_FULL_RUN_FAIL stage=%s reason=%s" % [stage, reason])
	quit(1)

func _barrier(key: String) -> void:
	stage = key
	var suffix := ".host" if host else ".guest"
	var flag := FileAccess.open(base + key + suffix, FileAccess.WRITE)
	if flag == null:
		_fail("cannot create barrier file")
		return
	flag.store_string("ready")
	flag.close()
	var other_suffix := ".guest" if host else ".host"
	for _i in range(12000):
		if FileAccess.file_exists(base + key + other_suffix):
			return
		await process_frame
	_fail("barrier timeout: " + key)

func _frames(count: int = 1) -> void:
	for _i in range(count):
		await process_frame

func _run() -> void:
	Engine.time_scale = 8.0
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or OS.get_environment("DUO_FULL_TEST_PROFILE") != "isolated":
		_fail("missing isolated host/guest arguments")
		return
	host = args[0] == "host"
	base = args[1].trim_suffix("/") + "/"
	var watchdog := create_timer(7200.0)
	watchdog.timeout.connect(func() -> void: _fail("overall timeout"))

	net = root.get_node_or_null("NetSession")
	if net == null:
		_fail("NetSession autoload missing")
		return
	var scene := load(MAIN_SCENE_PATH) as PackedScene
	if scene == null:
		_fail("main game scene failed to load")
		return
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await _frames(4)

	stage = "create_session"
	if host:
		if net.host_game() != OK:
			_fail("host_game failed")
			return
	await _barrier("server_ready")
	if not host and net.join_game("127.0.0.1") != OK:
		_fail("guest join_game failed")
		return

	stage = "connect_peer"
	var connected := false
	for _i in range(12000):
		if net.players.size() == 2:
			connected = true
			break
		await process_frame
	if not connected:
		_fail("two players did not connect")
		return
	await _barrier("lobby_ready")

	if host:
		net.host_start()
	stage = "start_run"
	var started := false
	for _i in range(12000):
		if net.in_run:
			started = true
			break
		await process_frame
	if not started:
		_fail("host did not start shared run")
		return

	stage = "vow_gate"
	var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
	var vow_open := false
	for _i in range(12000):
		if vow_gate != null and vow_gate.is_open():
			vow_open = true
			break
		await process_frame
	if not vow_open:
		_fail("vow gate did not open")
		return
	vow_gate._on_no_vows()

	stage = "race_select"
	var race_ready := false
	for _i in range(12000):
		if game.race_offers.size() == 3 and is_instance_valid(game.settings_panel) and bool(game.settings_panel.get_meta("race_selection_screen", false)):
			race_ready = true
			break
		await process_frame
	if not race_ready:
		_fail("race selection screen did not open")
		return
	await _barrier("race_screen_ready")
	var race_name := str(game.race_offers[0])
	game._pick_race(race_name, game.settings_panel)
	await _barrier("race_selected")
	await _frames(4)
	game._finish_intro_and_open_map()

	stage = "map_ready"
	var map_ready := false
	for _i in range(12000):
		if is_instance_valid(game.map_layer) and not game.biome_map.get("tiers", []).is_empty() and game.player_race != "":
			map_ready = true
			break
		await process_frame
	if not map_ready:
		_fail("shared procedural map did not load")
		return
	await _barrier("both_maps_ready")

	var driver: RefCounted = DriverScript.new()
	driver.configure(self, game, true)
	var result: Dictionary = await driver.run_to_terminal(280)
	result["role"] = args[0]
	result["race"] = race_name
	print("DUO_FULL_RUN_RESULT " + JSON.stringify(result))
	if not bool(result.get("ok", false)):
		_fail(str(result.get("error", "unknown playthrough error")))
		return
	await _barrier("playthrough_finished")
	print("DUO_FULL_RUN_PASS role=%s" % args[0])
	quit(0)
