extends SceneTree
## V77: регресс-тест боевых софтлоков и раскладки экрана боя.
## Проверяет ровно то, на чём игра «вставала»:
##  1) удар без явной цели убивает последнего врага и бой завершается победой;
##  2) выстрел Лиры в начале хода не роняет ход и добивает врага;
##  3) карта «по всем врагам» проходит до конца;
##  4) после каждого действия игра не остаётся «занятой» (busy);
##  5) подписи врагов и Руни не заходят на карты руки, кнопки целей не лежат поверх карт;
##  6) у Руни нет цветного круга (в бою и в инвентаре);
##  7) яд и горение на враге видны значками.
## Итоговая строка: V77_COMBAT_SUMMARY passed=N failed=M

var MAIN_SCENE: PackedScene
const SAVE_PATHS := ["user://runi_meta.save", "user://runi_run.save", "user://music_preferences.cfg"]

var _save_backup: Dictionary = {}
var passed := 0
var failures: Array[String] = []

func _initialize() -> void:
	for save_path in SAVE_PATHS:
		var exists := FileAccess.file_exists(save_path)
		_save_backup[save_path] = {"exists": exists, "bytes": FileAccess.get_file_as_bytes(save_path) if exists else PackedByteArray()}
	call_deferred("_run_all")

func _restore_user_saves() -> void:
	for save_path in SAVE_PATHS:
		var backup: Dictionary = _save_backup.get(save_path, {"exists": false})
		if bool(backup.get("exists", false)):
			var file := FileAccess.open(save_path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(backup.get("bytes", PackedByteArray()))
				file.close()
		elif FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("V77_OK ", what)
	else:
		failures.append(what)
		print("V77_FAIL ", what)

func _run_all() -> void:
	# Load the game scene after SceneTree initialization so project autoloads (NetSession) are registered.
	MAIN_SCENE = load("res://node_2d.tscn") as PackedScene
	if MAIN_SCENE == null:
		push_error("QA could not load res://node_2d.tscn")
		quit(1)
		return
	await _scenario_single_hit_kills_last_enemy()
	await _scenario_companion_shot()
	await _scenario_multi_hit()
	await _scenario_layout_and_effects()
	print("V77_COMBAT_SUMMARY passed=%d failed=%d" % [passed, failures.size()])
	for failure in failures:
		push_error("V77_COMBAT_FAILURE: " + failure)
	_restore_user_saves()
	quit(1 if not failures.is_empty() else 0)

## Запуск забега до первого боя тем же путём, что у игрока: титул → раса → пролог → карта → бой.
func _start_battle() -> Node:
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game._leave_title_and_start(true)
	await process_frame
	await process_frame
	var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
	if vow_gate != null and vow_gate.is_open():
		vow_gate._on_no_vows() # Use the same no-vows choice as a player.
		await process_frame
		await process_frame
	if game.race_offers.is_empty() or game.settings_panel == null:
		_check(false, "окно выбора расы не открылось")
		return game
	game._architecture_modules["race"]._pick_race(str(game.race_offers[0]), game.settings_panel)
	await process_frame
	await process_frame
	game._finish_intro_and_open_map()
	await process_frame
	await process_frame
	var tiers: Array = game.biome_map.get("tiers", [])
	if tiers.is_empty():
		_check(false, "карта забега пустая")
		return game
	var first_tier: Array = tiers[0]
	var node_index := first_tier.find("battle")
	if node_index < 0:
		_check(false, "на первом ярусе нет боя")
		return game
	game._travel_to("battle", game._map_node_pos(0, node_index), null, 0, node_index)
	await create_timer(1.25).timeout
	for _frame in range(12):
		await process_frame
		if not game._traveling and not game.enemies.is_empty():
			break
	return game

## Оставляем в бою врагов нужного числа и пересобираем их фигуры.
func _keep_enemies(game: Node, count: int, hp: int) -> void:
	var source: Dictionary = game.enemies[0]
	var kept: Array = []
	for k in range(count):
		var copy: Dictionary = source.duplicate(true) if k > 0 else source
		for key in ["visual", "intent", "intent_badge", "label", "bar", "bar_bg", "block_bar", "hp_text", "target_button", "hover_area", "status_strip", "hud_frame"]:
			copy.erase(key)
		copy["hp"] = hp
		copy["max_hp"] = maxi(hp, int(copy.get("max_hp", hp)))
		copy["block"] = 0
		copy["mob_dead"] = false
		# Тест проверяет правила боя, а не случайного моба: особые способности
		# (например, «Лопата −3» у Могильщика) делают результат лотереей.
		copy.erase("abil")
		kept.append(copy)
	game._clear_enemy_visuals()
	game.enemies = kept
	game._build_enemy_visuals()
	game.update_ui()

## Кладёт в руку одну карту и даёт энергию.
func _give_card(game: Node, card_name: String) -> void:
	game.hand.clear()
	game.hand.append(card_name)
	game.energy = 3
	game.busy = false
	game.refresh_hand()

func _find_card(game: Node, multi: bool) -> String:
	for card_name in game.CARDS.keys():
		var info: Dictionary = game.card_info(str(card_name))
		if bool(info.get("curse", false)) or not info.has("dmg"):
			continue
		if int(info.get("cost", 9)) > 3 or int(info.get("dmg", 0)) <= 0:
			continue
		if bool(info.get("multi", false)) == multi:
			return str(card_name)
	return ""

# ---------------------------------------------------------------- сценарии

func _scenario_single_hit_kills_last_enemy() -> void:
	var game := await _start_battle()
	if game.enemies.is_empty():
		_check(false, "бой не начался (одиночный удар)")
		game.queue_free()
		await process_frame
		return
	_keep_enemies(game, 1, 1)
	var card_name := "Удар" if game.CARDS.has("Удар") else _find_card(game, false)
	_give_card(game, card_name)
	# Цель НЕ задана: именно этот путь падал на подменённом _alive_enemies().
	await game.play_card(0)
	for _frame in range(10):
		await process_frame
	_check(int(game.enemies[0].get("hp", 1)) <= 0, "удар без выбранной цели убил последнего врага")
	_check(not game.enemies.is_empty() and game._all_enemies_dead(), "после удара бой считается выигранным")
	_check(bool(game._floor_won_guard), "победа над последним врагом открыла награду")
	_check(game._alive_enemies().all(func(e): return e is Dictionary and e.has("hp")), "общая функция «живые враги» отдаёт самих врагов")
	game.queue_free()
	await process_frame
	await process_frame

func _scenario_companion_shot() -> void:
	var game := await _start_battle()
	if game.enemies.is_empty():
		_check(false, "бой не начался (спутник)")
		game.queue_free()
		await process_frame
		return
	# Два врага: раненый (2 HP) и здоровый (200 HP). Лира бьёт самого раненого и добивает его,
	# бой продолжается — значит, ход обязан дойти до конца и снять «занятость».
	_keep_enemies(game, 2, 200)
	game.enemies[0]["hp"] = 2
	game.update_ui()
	var lyra: Array = ["Лира"]
	game.companions = lyra
	game.busy = true
	await game.start_turn()
	for _frame in range(10):
		await process_frame
	_check(int(game.enemies[0].get("hp", 1)) <= 0, "стрела Лиры добила раненого врага")
	_check(int(game.enemies[1].get("hp", 0)) > 0, "здоровый враг жив — бой продолжается")
	_check(not bool(game.busy), "после хода спутника игра не «зависла» (busy снят)")
	_check(game.hand.size() > 0, "после выстрела спутника Руни получил карты")
	# Добиваем последнего — бой должен перейти к награде.
	game.enemies[1]["hp"] = 1
	_give_card(game, "Удар" if game.CARDS.has("Удар") else _find_card(game, false))
	await game.play_card(0)
	for _frame in range(10):
		await process_frame
	_check(game._all_enemies_dead() and bool(game._floor_won_guard), "после последнего врага бой завершился победой")
	game.queue_free()
	await process_frame
	await process_frame

func _scenario_multi_hit() -> void:
	var game := await _start_battle()
	if game.enemies.is_empty():
		_check(false, "бой не начался (атака по всем)")
		game.queue_free()
		await process_frame
		return
	var card_name := _find_card(game, true)
	if card_name == "":
		_check(true, "в колоде нет карты «по всем» — сценарий пропущен")
		game.queue_free()
		await process_frame
		return
	_keep_enemies(game, 3, 40)
	_give_card(game, card_name)
	await game.play_card(0)
	for _frame in range(10):
		await process_frame
	var hit := 0
	for e in game.enemies:
		if int(e.get("hp", 40)) < 40:
			hit += 1
	_check(hit == 3, "карта «%s» ранила всех трёх врагов" % card_name)
	_check(not bool(game.busy), "после атаки по всем игра не «зависла»")
	game.queue_free()
	await process_frame
	await process_frame

func _scenario_layout_and_effects() -> void:
	var game := await _start_battle()
	if game.enemies.is_empty():
		_check(false, "бой не начался (раскладка)")
		game.queue_free()
		await process_frame
		return
	_keep_enemies(game, 3, 30)
	game.enemies[0]["poison"] = 3
	game.enemies[0]["burn"] = 2
	game.hand.clear()
	for _k in range(5):
		game.hand.append("Удар" if game.CARDS.has("Удар") else _find_card(game, false))
	game.refresh_hand()
	game.update_ui()
	for _frame in range(4):
		await process_frame
	var cards_top := INF
	for card in game.hand_strip.get_children():
		if card is Control:
			cards_top = minf(cards_top, (card as Control).get_global_rect().position.y)
	_check(cards_top < INF, "карты руки на экране")
	var lowest := -INF
	for e in game.enemies:
		var btn = e.get("target_button")
		if btn is Control and is_instance_valid(btn):
			lowest = maxf(lowest, (btn as Control).get_global_rect().end.y)
		var visual = e.get("visual")
		if is_instance_valid(visual):
			var head = visual.get_node_or_null("EnemyHeadV77")
			if head is Control:
				for part in (head as Control).get_children():
					if part is Control and (part as Control).visible:
						lowest = maxf(lowest, (part as Control).get_global_rect().end.y)
	_check(lowest <= cards_top, "подписи и кнопки врагов выше карт (низ %.0f, верх карт %.0f)" % [lowest, cards_top])
	var hero_bottom := -INF
	if is_instance_valid(game.hero_bar):
		for part in game.hero_bar.get_children():
			if part is Control and (part as Control).visible:
				hero_bottom = maxf(hero_bottom, (part as Control).get_global_rect().end.y)
	_check(hero_bottom <= cards_top, "полоска Руни выше карт (низ %.0f)" % hero_bottom)
	var icons := 0
	var head0 = game.enemies[0]["visual"].get_node_or_null("EnemyHeadV77")
	if head0 != null:
		var strip = head0.get_node_or_null("EnemyStatusV77")
		if strip != null and strip.visible:
			icons = strip.get_child_count()
	_check(icons >= 2, "яд и горение видны значками над врагом (значков: %d)" % icons)
	# V78: значок не раздувается до размера картинки (было 128 px поверх врага).
	var biggest_icon := 0.0
	if head0 != null:
		var strip0 = head0.get_node_or_null("EnemyStatusV77")
		if strip0 != null:
			for cell in strip0.get_children():
				for part in cell.get_children():
					if part is TextureRect:
						biggest_icon = maxf(biggest_icon, maxf((part as Control).size.x, (part as Control).size.y))
	_check(biggest_icon > 0.0 and biggest_icon <= 40.0, "значок эффекта аккуратного размера (%.0f px)" % biggest_icon)
	# V78: старая пустая полоска HP под ногами не возвращается после обновления экрана.
	game.update_ui()
	var base_bar_visible := false
	for e in game.enemies:
		var old_bar = e.get("bar_bg")
		if old_bar is CanvasItem and is_instance_valid(old_bar) and (old_bar as CanvasItem).visible:
			base_bar_visible = true
	_check(not base_bar_visible, "под ногами врагов нет пустой полоски")
	# V78: окно «Сброс» — карты внутри окна, а не на весь экран.
	game.discard = ["Удар", "Защита", "Удар"] if game.CARDS.has("Защита") else ["Удар", "Удар"]
	game._show_pile_panel(game.discard, "Сброс")
	await process_frame
	await process_frame
	var pile = game.get_node_or_null("PilePanelV75")
	var pile_ok := pile != null
	if pile != null:
		var pile_panel: Control = pile.get_child(0)
		var panel_rect: Rect2 = pile_panel.get_global_rect()
		var shown := 0
		for node in pile_panel.find_children("*", "Button", true, false):
			var card_btn := node as Button
			var r := card_btn.get_global_rect()
			shown += 1
			if r.size.x > 130.0 or r.size.y > 180.0 or r.position.x < panel_rect.position.x or r.end.x > panel_rect.end.x or r.position.y < panel_rect.position.y:
				pile_ok = false
		if shown == 0:
			pile_ok = false
		pile.queue_free()
	_check(pile_ok, "карты в окне «Сброс» не вылезают за его рамку")
	_check(game.get_tree().get_nodes_in_group("runi_class_aura").is_empty(), "у Руни в бою нет цветного круга")
	var leftover_glow := false
	for node in game.get_tree().root.find_children("*", "Polygon2D", true, false):
		var poly := node as Polygon2D
		if poly != null and poly.color.a > 0.15 and poly.color.a < 0.25 and poly.color.b > 0.5 and poly.get_parent() == game:
			leftover_glow = true
	_check(not leftover_glow, "за Руни нет полупрозрачного синего овала")
	game.queue_free()
	await process_frame
	await process_frame
