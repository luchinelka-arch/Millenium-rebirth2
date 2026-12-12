extends SceneTree
## V81: регресс-тест перетаскивания карты на врага.
##  1) при перетаскивании у курсора появляется копия карты и прицел;
##  2) карта, брошенная на второго из двух врагов, бьёт именно его — без окна выбора цели;
##  3) после броска копия и прицел убраны, игра не «занята»;
##  4) карта, отпущенная мимо врагов, остаётся в руке и не тратит энергию.
## Итоговая строка: V81_DRAG_SUMMARY passed=N failed=M

const MAIN_SCENE: PackedScene = preload("res://node_2d.tscn")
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
		print("V81_OK ", what)
	else:
		failures.append(what)
		print("V81_FAIL ", what)

func _run_all() -> void:
	await _scenario_drag_to_second_enemy()
	await _scenario_drop_on_empty_table()
	print("V81_DRAG_SUMMARY passed=%d failed=%d" % [passed, failures.size()])
	for failure in failures:
		push_error("V81_DRAG_FAILURE: " + failure)
	_restore_user_saves()
	quit(1 if not failures.is_empty() else 0)

func _start_battle() -> Node:
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game._leave_title_and_start(true)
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
		copy.erase("role") # «танк» сам притягивает атаки — это правило игры, не цель теста
		kept.append(copy)
	game._clear_enemy_visuals()
	game.enemies = kept
	game._build_enemy_visuals()
	game.update_ui()

func _attack_card(game: Node) -> String:
	if game.CARDS.has("Удар"):
		return "Удар"
	for card_name in game.CARDS.keys():
		var info: Dictionary = game.card_info(str(card_name))
		if bool(info.get("curse", false)) or not info.has("dmg") or bool(info.get("multi", false)):
			continue
		if int(info.get("cost", 9)) <= 3 and int(info.get("dmg", 0)) > 0:
			return str(card_name)
	return ""

func _give_card(game: Node, card_name: String) -> void:
	game.hand.clear()
	game.hand.append(card_name)
	game.energy = 3
	game.busy = false
	game.refresh_hand()

## Точка на враге, по которой игра принимает бросок карты.
func _enemy_drop_point(game: Node, enemy_index: int) -> Vector2:
	var foe: Dictionary = game.enemies[enemy_index]
	var btn = foe.get("target_button")
	if btn is Control and is_instance_valid(btn):
		return (btn as Control).get_global_rect().get_center()
	return (foe["visual"] as Node2D).global_position + Vector2(0, -110)

## Имитирует «зажал карту и тянет»: то же состояние, что выставляет _input игры.
func _begin_drag(game: Node, index: int) -> void:
	game._drag_card_index = index
	game._drag_card_origin = Vector2(game.VW * 0.5, game.VH - 120.0)
	game._drag_card_active = true
	for _frame in range(4):
		await process_frame

func _drag_ghost(game: Node) -> Node:
	return game.get_node_or_null("CardDragGhostV81")

func _scenario_drag_to_second_enemy() -> void:
	var game := await _start_battle()
	if game.enemies.is_empty():
		_check(false, "бой не начался (перетаскивание на врага)")
		game.queue_free()
		await process_frame
		return
	_keep_enemies(game, 2, 200)
	var card_name := _attack_card(game)
	_check(card_name != "", "в игре есть атакующая карта для проверки")
	_give_card(game, card_name)
	await process_frame
	var drag = game._architecture_modules.get("card_drag")
	_check(drag != null, "модуль перетаскивания карт подключён")
	await _begin_drag(game, 0)
	_check(_drag_ghost(game) != null, "при перетаскивании у курсора появилась копия карты")
	_check(game.get_node_or_null("CardAimArrowV81") != null, "при перетаскивании появился прицел")
	var hp_first := int(game.enemies[0].get("hp", 0))
	var hp_second := int(game.enemies[1].get("hp", 0))
	var drop_at := _enemy_drop_point(game, 1)
	game._drag_card_active = false
	game._drag_card_index = -1
	game._handle_card_drop(0, drop_at)
	for _frame in range(40):
		await process_frame
		if not game.busy:
			break
	await create_timer(0.6).timeout
	_check(int(game.enemies[1].get("hp", 0)) < hp_second, "карта, брошенная на второго врага, ранила именно его")
	_check(int(game.enemies[0].get("hp", 0)) == hp_first, "первый враг не пострадал")
	_check(_drag_ghost(game) == null, "после броска копия карты убрана")
	_check(game.get_node_or_null("CardAimArrowV81") == null, "после броска прицел убран")
	_check(not game.busy, "после броска игра не осталась «занятой»")
	_check(game.hand.is_empty(), "сыгранная карта ушла из руки")
	game.queue_free()
	await process_frame
	await process_frame

func _scenario_drop_on_empty_table() -> void:
	var game := await _start_battle()
	if game.enemies.is_empty():
		_check(false, "бой не начался (бросок мимо)")
		game.queue_free()
		await process_frame
		return
	_keep_enemies(game, 2, 200)
	var card_name := _attack_card(game)
	_give_card(game, card_name)
	await process_frame
	await _begin_drag(game, 0)
	var energy_before := int(game.energy)
	game._drag_card_active = false
	game._drag_card_index = -1
	# Левый верхний угол стола — там нет ни врагов, ни Руни.
	game._handle_card_drop(0, Vector2(8, 8))
	for _frame in range(12):
		await process_frame
	await create_timer(0.3).timeout
	_check(game.hand.size() == 1, "карта, отпущенная мимо врагов, осталась в руке")
	_check(int(game.energy) == energy_before, "бросок мимо не потратил энергию")
	_check(_drag_ghost(game) == null, "копия карты исчезла после броска мимо")
	_check(not game.busy, "после броска мимо игра не «занята»")
	game.queue_free()
	await process_frame
	await process_frame
