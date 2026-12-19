extends SceneTree
## V79: регресс-тест новых экранов.
##  1) Кузня памяти: открывается с привала, выбор карты заполняет «Наковальню» (было → станет),
##     ковка улучшает ровно ОДНУ карту, повторно ковать нельзя, после ковки — возврат на карту;
##  2) «Вернуться к костру» возвращает на привал, Escape по-прежнему уводит на карту;
##  3) Сумка алхимика: 5 ячеек (флаконы + пустые), флакон не больше 100 px, окно в пределах экрана;
##  4) Кнопка верхней панели подписана «Достижения» и подпись не шире кнопки;
##  5) Кнопка лечения в магазине — обычная надпись в стиле соседних кнопок, без отдельной плашки.
## Итоговая строка: V79_FORGE_SUMMARY passed=N failed=M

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
		print("V79_OK ", what)
	else:
		failures.append(what)
		print("V79_FAIL ", what)

func _run_all() -> void:
	# Load the game scene after SceneTree initialization so project autoloads (NetSession) are registered.
	MAIN_SCENE = load("res://node_2d.tscn") as PackedScene
	if MAIN_SCENE == null:
		push_error("QA could not load res://node_2d.tscn")
		quit(1)
		return
	await _scenario_forge()
	await _scenario_forge_back_and_escape()
	await _scenario_bag()
	await _scenario_shop_and_nav()
	print("V79_FORGE_SUMMARY passed=%d failed=%d" % [passed, failures.size()])
	for failure in failures:
		push_error("V79_FORGE_FAILURE: " + failure)
	_restore_user_saves()
	quit(1 if not failures.is_empty() else 0)

func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame

## Новый забег до карты: титул → раса → пролог → карта.
func _start_run() -> Node:
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	await _frames(2)
	game._leave_title_and_start(true)
	await _frames(2)
	var vow_gate: Variant = game._architecture_modules.get("vow_gate_ui")
	if vow_gate != null and vow_gate.is_open():
		vow_gate._on_no_vows()
		await _frames(2)
	if game.race_offers.is_empty() or game.settings_panel == null:
		_check(false, "окно выбора расы не открылось")
		return game
	game._architecture_modules["race"]._pick_race(str(game.race_offers[0]), game.settings_panel)
	await _frames(2)
	game._finish_intro_and_open_map()
	await _frames(3)
	return game

func _dispose(game: Node) -> void:
	if game != null and is_instance_valid(game):
		game.queue_free()
	await _frames(2)

func _find(node: Node, wanted: String) -> Node:
	if node == null:
		return null
	if node.name == wanted:
		return node
	for child in node.get_children():
		var hit := _find(child, wanted)
		if hit != null:
			return hit
	return null

func _find_all(node: Node, prefix: String, out: Array) -> void:
	if node == null:
		return
	if str(node.name).begins_with(prefix):
		out.append(node)
	for child in node.get_children():
		_find_all(child, prefix, out)

func _campfire_button(panel: Node, title: String) -> Button:
	if panel == null:
		return null
	for candidate in panel.find_children("*", "Button", true, false):
		for label in candidate.find_children("*", "Label", true, false):
			if label is Label and str(label.text) == title:
				return candidate as Button
	return null

func _open_forge(game: Node) -> Control:
	game.show_rest_room()
	await _frames(2)
	var fire := _campfire_button(game.settings_panel, "КОВКА")
	_check(fire != null, "на привале есть кнопка «Ковка»")
	if fire == null:
		return null
	fire.emit_signal("pressed")
	await _frames(4)
	var forge := game.settings_panel as Control
	_check(forge != null and forge.name == "CardForgeOverlay", "«Ковка» открывает Кузню памяти")
	return forge

func _scenario_forge() -> void:
	var game := await _start_run()
	var forge := await _open_forge(game)
	if forge == null:
		await _dispose(game)
		return
	var forge_btn := _find(forge, "ForgeConfirmButton") as Button
	_check(forge_btn != null and forge_btn.disabled, "пока карта не выбрана, «Выковать» неактивна")
	var actions: Array = []
	_find_all(forge, "UpgradeActionButton", actions)
	var pick: Button = null
	for a in actions:
		if a is Button and not (a as Button).disabled:
			pick = a
			break
	_check(pick != null, "в кузне есть карта, которую можно улучшить")
	var removes: Array = []
	_find_all(forge, "RemoveCardIcon", removes)
	_check(not removes.is_empty() and (removes[0] as Button).icon != null and (removes[0] as Button).tooltip_text == "Убрать карту из колоды", "у карт есть корзина с подсказкой")
	# Карты в сетке одного размера и не выходят за панель колоды.
	var deck_panel := _find(forge, "ForgeDeckPanel") as Control
	var previews: Array = []
	_find_all(forge, "UpgradeCardPreview", previews)
	var sizes_ok := not previews.is_empty()
	for p in previews:
		var c := p as Control
		if c.size.x < 120.0 or c.size.x > 200.0:
			sizes_ok = false
		if deck_panel != null and c.get_global_rect().position.x + c.size.x > deck_panel.get_global_rect().end.x + 1.0:
			sizes_ok = false
	_check(sizes_ok, "карты в кузне 120–200 px и не вылезают за панель колоды")
	if pick == null:
		await _dispose(game)
		return
	var cell := pick.get_parent()
	var card_name := str(cell.name).trim_prefix("UpgradePair_")
	var before_count := 0
	var before_plus := 0
	for c in game.deck + game.hand + game.discard + game.exhaust_pile:
		if str(c).ends_with("+"):
			before_plus += 1
		before_count += 1
	pick.emit_signal("pressed")
	await _frames(3)
	_check(_find(forge, "ForgeBeforeCard") != null and _find(forge, "ForgeAfterCard") != null, "выбор карты показывает «Сейчас» и «После ковки»")
	_check(_find(forge, "ForgeDiffTable") != null, "выбор карты показывает таблицу изменений")
	_check(forge_btn != null and not forge_btn.disabled, "после выбора «Выковать» активна")
	# Превью не должно само улучшать карту.
	var plus_after_preview := 0
	for c in game.deck + game.hand + game.discard + game.exhaust_pile:
		if str(c).ends_with("+"):
			plus_after_preview += 1
	_check(plus_after_preview == before_plus, "просмотр улучшения не меняет колоду")
	forge_btn.emit_signal("pressed")
	await _frames(2)
	var plus_after := 0
	var total_after := 0
	for c in game.deck + game.hand + game.discard + game.exhaust_pile:
		if str(c).ends_with("+"):
			plus_after += 1
		total_after += 1
	_check(plus_after == before_plus + 1, "ковка улучшает ровно одну карту")
	_check(total_after == before_count, "ковка не меняет число карт")
	_check(forge_btn.disabled, "после ковки повторно ковать нельзя")
	# Повторное нажатие ничего не делает.
	forge_btn.emit_signal("pressed")
	await _frames(1)
	var plus_again := 0
	for c in game.deck + game.hand + game.discard + game.exhaust_pile:
		if str(c).ends_with("+"):
			plus_again += 1
	_check(plus_again == plus_after, "двойной клик не улучшает вторую карту")
	await create_timer(1.6).timeout
	await _frames(10)
	_check(game.map_layer != null and is_instance_valid(game.map_layer), "после ковки игра возвращается на карту")
	_check(not game.busy and not game._encounter_return_pending, "после ковки игра не «занята»")
	_check(card_name != "", "имя выбранной карты определено")
	await _dispose(game)

func _scenario_forge_back_and_escape() -> void:
	var game := await _start_run()
	var forge := await _open_forge(game)
	if forge == null:
		await _dispose(game)
		return
	var back := _find(forge, "ForgeBackButton") as Button
	_check(back != null, "в кузне есть «Вернуться к костру»")
	if back != null:
		back.emit_signal("pressed")
		await _frames(4)
		_check(_campfire_button(game.settings_panel, "КОВКА") != null, "«Вернуться к костру» возвращает на привал")
	var forge2 := await _open_forge(game)
	if forge2 != null:
		var esc = forge2.get_meta("escape_action", Callable())
		_check(esc is Callable and (esc as Callable).is_valid(), "у кузни есть действие для Escape")
	await _dispose(game)

func _scenario_bag() -> void:
	var game := await _start_run()
	var tiers: Array = game.biome_map.get("tiers", [])
	if tiers.is_empty():
		_check(false, "карта забега пустая")
		await _dispose(game)
		return
	var node_index: int = (tiers[0] as Array).find("battle")
	if node_index < 0:
		_check(false, "на первом ярусе нет боя")
		await _dispose(game)
		return
	game._travel_to("battle", game._map_node_pos(0, node_index), null, 0, node_index)
	await create_timer(1.25).timeout
	for _frame in range(12):
		await process_frame
		if not game._traveling and not game.enemies.is_empty():
			break
	game.potions = game.POTION_DEFS.keys().slice(0, 3)
	game.busy = false
	game._show_battle_potion_bag()
	await _frames(3)
	var popup = game.potion_bag_popup
	_check(popup != null and is_instance_valid(popup), "сумка алхимика открывается")
	if popup == null or not is_instance_valid(popup):
		await _dispose(game)
		return
	var items: Array = []
	_find_all(popup, "BattlePotionBagItem_", items)
	var empties: Array = []
	_find_all(popup, "BattlePotionBagEmpty_", empties)
	_check(items.size() == 3 and empties.size() == game.MAX_POTIONS - 3, "в сумке 3 флакона и %d пустых ячеек" % (game.MAX_POTIONS - 3))
	var bottles: Array = []
	_find_all(popup, "PotionBottleArt", bottles)
	var bottle_ok := not bottles.is_empty()
	for b in bottles:
		var r := (b as Control).get_global_rect()
		if r.size.x > 100.0 or r.size.y > 100.0:
			bottle_ok = false
	_check(bottle_ok, "флаконы в сумке не больше 100 px")
	var panel := popup.get_node_or_null("BattlePotionBagPanel") as Control
	var vp := Rect2(Vector2.ZERO, Vector2(game.VW, game.VH))
	_check(panel != null and vp.grow(2.0).encloses(panel.get_global_rect()), "окно сумки целиком на экране")
	var names_ok := true
	for it in items:
		var nm := (it as Node).get_node_or_null("PotionName") as Label
		if nm == null or nm.text.strip_edges() == "":
			names_ok = false
	_check(names_ok, "у каждого флакона есть название")
	var count_before: int = game.potions.size()
	(items[0] as Button).emit_signal("pressed")
	await _frames(4)
	_check(game.potions.size() == count_before - 1, "нажатие на флакон выпивает зелье")
	_check(game.potion_bag_popup == null or not is_instance_valid(game.potion_bag_popup), "после выбора сумка закрывается")
	await _dispose(game)

func _scenario_shop_and_nav() -> void:
	var game := await _start_run()
	var ach := game.ach_btn as Button
	if ach != null and is_instance_valid(ach):
		var cap := ach.get_node_or_null("NavCaption") as Label
		_check(cap != null and cap.text == "Достижения", "кнопка верхней панели подписана «Достижения»")
		if cap != null:
			var font := cap.get_theme_font("font")
			var fs := cap.get_theme_font_size("font_size")
			var w := font.get_string_size(cap.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if font != null else 0.0
			_check(w <= ach.size.x, "подпись «Достижения» помещается в кнопку")
	else:
		_check(false, "кнопка «Достижения» не найдена")
	game.player_hp = maxi(1, game.player_max_hp - 30)
	game.gold = 200
	game.show_shop_room(false)
	await _frames(4)
	var heal := _find(game.settings_panel, "ShopHealButton") as Button
	_check(heal != null, "в магазине есть кнопка лечения")
	if heal != null:
		_check(heal.text.begins_with("ЛЕЧЕНИЕ"), "кнопка лечения подписана как соседние («ЛЕЧЕНИЕ · 35»)")
		_check(heal.get_node_or_null("RunicFiligree") == null, "у кнопки лечения нет отдельной рамки-плашки")
		var hp_before: int = game.player_hp
		heal.emit_signal("pressed")
		await _frames(4)
		_check(game.player_hp == mini(hp_before + 20, game.player_max_hp) and game.gold == 165, "лечение в магазине работает: +20 HP за 35 золота")
	await _dispose(game)
