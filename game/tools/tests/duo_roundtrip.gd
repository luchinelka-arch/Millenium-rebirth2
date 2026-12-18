extends SceneTree
## Только для изолированных профилей тестового запуска tools/duo_roundtrip.py.
var stage := "запуск"
var host := false
var game: Variant
var net: Variant
var base := ""

func _initialize() -> void:
	call_deferred("_run")

func _fail() -> void:
	push_error("DUO_FAIL " + stage)
	quit(1)

func _barrier(key: String) -> void:
	stage = key
	var flag := FileAccess.open(base + key + (".host" if host else ".guest"), FileAccess.WRITE)
	flag.close()
	while not FileAccess.file_exists(base + key + (".guest" if host else ".host")):
		await create_timer(0.05).timeout

func _hand_debug() -> String:
	if game == null or not is_instance_valid(game):
		return "game-invalid"
	var panel_text := "none"
	if is_instance_valid(game.settings_panel):
		panel_text = "%s visible=%s queued=%s" % [game.settings_panel.name, str(game.settings_panel.visible), str(game.settings_panel.is_queued_for_deletion())]
	var parts: Array[String] = []
	if is_instance_valid(game.hand_strip):
		for child in game.hand_strip.get_children():
			var idx := int(child.get_meta("hand_card_index", -1)) if child.has_meta("hand_card_index") else -1
			var connections: int = child.pressed.get_connections().size() if child is Button else -1
			var rect_text := str(child.get_global_rect()) if child is Control else "no-rect"
			var intersects_box: bool = child.get_global_rect().intersects(game.hand_box.get_global_rect()) if child is Control and is_instance_valid(game.hand_box) else false
			parts.append("%s idx=%d queued=%s tree=%s visible=%s disabled=%s alpha=%.2f conn=%d intersects=%s rect=%s" % [
				child.get_class(), idx, str(child.is_queued_for_deletion()), str(child.is_inside_tree()),
				str(child.is_visible_in_tree()), str(child.disabled) if child is BaseButton else "n/a",
				float(child.modulate.a) if child is CanvasItem else 0.0, connections, str(intersects_box), rect_text])
	var viewport_text := str(game.get_viewport_rect()) if game != null else "none"
	var box_rect_text := str(game.hand_box.get_global_rect()) if is_instance_valid(game.hand_box) else "none"
	var box_size_text := str(game.hand_box.size) if is_instance_valid(game.hand_box) else "none"
	var box_scale_text := str(game.hand_box.scale) if is_instance_valid(game.hand_box) else "none"
	var box_transform_text := str(game.hand_box.get_global_transform()) if is_instance_valid(game.hand_box) else "none"
	var box_parent_text := str(game.hand_box.get_parent().get_path()) if is_instance_valid(game.hand_box) and game.hand_box.get_parent() != null else "none"
	var strip_rect_text := str(game.hand_strip.get_global_rect()) if is_instance_valid(game.hand_strip) else "none"
	return "hand=%s deck=%d discard=%d exhaust=%d VW=%.1f VH=%.1f viewport=%s box_rect=%s box_size=%s box_scale=%s box_transform=%s box_parent=%s strip_rect=%s box_valid=%s box_visible=%s strip_valid=%s strip_visible=%s end_visible=%s end_disabled=%s panel={%s} children={%s}" % [
		JSON.stringify(game.hand), game.deck.size(), game.discard.size(), game.exhaust_pile.size(), float(game.VW), float(game.VH),
		viewport_text, box_rect_text, box_size_text, box_scale_text, box_transform_text, box_parent_text, strip_rect_text,
		str(is_instance_valid(game.hand_box)), str(game.hand_box.is_visible_in_tree()) if is_instance_valid(game.hand_box) else "false",
		str(is_instance_valid(game.hand_strip)), str(game.hand_strip.is_visible_in_tree()) if is_instance_valid(game.hand_strip) else "false",
		str(game.end_btn.is_visible_in_tree()) if is_instance_valid(game.end_btn) else "false",
		str(game.end_btn.disabled) if is_instance_valid(game.end_btn) else "true", panel_text, " | ".join(parts)]

func _playable_hand() -> bool:
	if game.hand.is_empty() or not game.hand_box.is_visible_in_tree(): return false
	var seen := {}
	for c in game.hand_strip.get_children():
		if not (c is Button) or c.is_queued_for_deletion() or not c.is_visible_in_tree() or c.disabled: continue
		if not c.get_global_rect().intersects(game.hand_box.get_global_rect()): continue
		if c.pressed.get_connections().is_empty(): continue
		seen[c.get_meta("hand_card_index", -1)] = true
	return seen.size() == game.hand.size()

## Reproduce the reported legacy guest save: all card piles are empty, but the
## old starter_deck_seeded flag still says that a starter deck was already created.
func _corrupt_guest_card_save() -> bool:
	var save_path := "user://runi_coop.save"
	if not FileAccess.file_exists(save_path):
		return false
	var source := FileAccess.open(save_path, FileAccess.READ)
	if source == null:
		return false
	var parsed: Variant = JSON.parse_string(source.get_as_text())
	source.close()
	if not (parsed is Dictionary):
		return false
	for pile_name in ["deck", "hand", "discard", "exhaust_pile"]:
		parsed[pile_name] = []
	parsed["starter_deck_seeded"] = true
	var damaged_text := JSON.stringify(parsed)
	# Corrupt both copies so the test proves the starter-deck fallback, rather
	# than passing because a valid backup happens to exist.
	for path in [save_path, save_path + ".bak"]:
		var output := FileAccess.open(path, FileAccess.WRITE)
		if output == null:
			return false
		output.store_string(damaged_text)
		output.close()
	return true

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or OS.get_environment("DUO_TEST_PROFILE") != "isolated":
		_fail()
		return
	host = args[0] == "host"
	var resume_run := args[1] == "resume"
	base = args[2] + "/" + args[1] + "-"
	create_timer(90.0).timeout.connect(_fail)
	net = root.get_node("NetSession")
	game = load("res://node_2d.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	stage = "сеть"
	if host:
		if net.host_game() != OK:
			_fail()
			return
	await _barrier("server")
	if not host and net.join_game("127.0.0.1") != OK:
		_fail()
		return
	while net.players.size() != 2:
		await process_frame
	await _barrier("lobby")
	if host:
		if resume_run: net.host_resume()
		else: net.host_start()
	while not net.in_run: await process_frame
	if not resume_run:
		# Current start flow presents vows before the race chooser. The automated
		# duo test explicitly chooses the "no vows" route, then continues normally.
		stage = "обеты"
		var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
		while vow_gate == null or not vow_gate.is_open(): await process_frame
		vow_gate._on_no_vows()
		stage = "раса"
		while game.race_offers.size() != 3 or not is_instance_valid(game.settings_panel) or not bool(game.settings_panel.get_meta("race_selection_screen", false)):
			await process_frame
		game._pick_race(str(game.race_offers[0]), game.settings_panel)
		await _barrier("race")
		await create_timer(0.6).timeout
		game._finish_intro_and_open_map()
	stage = "карта"
	while game.biome_map.get("tiers", []).is_empty() or game.player_race == "": await process_frame
	await _barrier("map")
	await create_timer(0.8).timeout
	stage = "колода"
	if game.deck.is_empty():
		_fail()
		return
	var cards: Array = game.deck.duplicate()
	cards.sort()
	if not resume_run:
		game.save_run_file()
		var out := FileAccess.open("user://qa_cards.json", FileAccess.WRITE)
		out.store_string(JSON.stringify(cards))
		out.close()
		if net.saved_run_info().get("id", "") != net.run_id or net.run_id == "":
			_fail()
			return
		if not host and not _corrupt_guest_card_save():
			stage = "не удалось подготовить повреждённое сохранение гостя"
			_fail()
			return
		await _barrier("saved")
	else:
		if host:
			if JSON.stringify(cards) != FileAccess.get_file_as_string("user://qa_cards.json"):
				_fail()
				return
		else:
			# Guest save was deliberately emptied on disk while keeping the stale true flag.
			# A valid race starter deck must be reconstructed before entering the map.
			if game.player_race == "" or game._card_inventory_total() < 10 or not game.starter_deck_seeded:
				stage = "стартовая колода гостя не восстановлена из пустого сохранения"
				_fail()
				return
		var idx: int = game.biome_map["tiers"][0].find("battle")
		if idx < 0:
			_fail()
			return
		if not host:
			game.show_quests_panel()
			await process_frame
			if not is_instance_valid(game.settings_panel):
				stage = "не открыт журнал"
				_fail()
				return
		await _barrier("journal")
		net.intercept_travel("battle", 0, idx)
		stage = "первый ход"
		while game._traveling or game.enemies.is_empty() or game.hand.is_empty() or game.busy or not net.battle().active(): await process_frame
		await _barrier("turn")
		stage = "кнопки гостя после загрузки"
		await create_timer(0.8).timeout
		if not _playable_hand():
			push_error("DUO_HAND_DEBUG " + ("host" if host else "guest") + " " + _hand_debug())
			_fail()
			return
		if not host:
			var saved_cards: Array = game.hand.duplicate()
			var remaining: Array = game.deck.duplicate()
			game.hand_box.hide()
			for child in game.hand_strip.get_children(): child.queue_free()
			await create_timer(1.0).timeout
			if not _playable_hand() or game.hand != saved_cards or game.deck != remaining:
				_fail()
				return
		await _barrier("visible")
		if is_instance_valid(game.settings_panel) and game.settings_panel.visible:
			push_error("DUO_MODAL_DEBUG " + ("host" if host else "guest") + " " + _hand_debug())
			_fail()
			return
		await create_timer(0.5).timeout
		var poison: Dictionary = {}
		for i in game.enemies.size():
			if game.enemies[i].get("hp", 0) > 0: poison[i] = int(game.enemies[i].get("poison", 0))
		if host: game.player_hp = maxi(1, game.player_max_hp - 8)
		var hp_before: int = game.player_hp
		await _barrier("before_poison")
		if not host:
			game.hand[0] = "Маска лекаря"
			game.energy = maxi(game.energy, 3)
			game.refresh_hand()
			await game.play_card(0)
			if not game.exhaust_pile.has("Маска лекаря"):
				_fail()
				return
		stage = "яд и лечение"
		for i in poison:
			while int(game.enemies[i].get("poison", 0)) < int(poison[i]) + 5: await process_frame
		if host:
			while game.player_hp < mini(game.player_max_hp, hp_before + 5): await process_frame
		await _barrier("after_poison")
		var hall: Variant = game._architecture_modules["hall"]
		var turn: int = int(hall._battle.get("turn", 0))
		game._on_end_turn()
		stage = "второй ход"
		while game.busy or game.hand.is_empty() or int(hall._battle.get("turn", 0)) <= turn: await process_frame
		await create_timer(0.8).timeout
		if not _playable_hand():
			_fail()
			return
		await _barrier("passed")
	print("DUO_PASS ", args[0], " ", args[1])
	quit(0)
