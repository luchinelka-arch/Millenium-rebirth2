extends SceneTree

## Проверка «Зала предков», обетов, архетипов «Азарт» (d6) и «Золото».
## Запуск:  godot --headless --path game --script res://tools/tests/meta_hall_smoke.gd
## Итоговая строка:  META_HALL_SUMMARY passed=N failed=M  (код выхода 1, если есть провалы).
## Сохранения игрока на время теста копируются и после теста возвращаются как были.

var MAIN_SCENE: PackedScene
const HeritageData = preload("res://scripts/data/heritage_data.gd")
const Content = preload("res://scripts/data/meta_content_data.gd")
const D6Die = preload("res://scripts/ui/d6_die.gd")
const SAVE_PATHS := ["user://runi_meta.save", "user://runi_run.save", "user://music_preferences.cfg"]
const HUMAN := "Кровь людей"

var _save_backup: Dictionary = {}
var passed := 0
var failed := 0

func _initialize() -> void:
	for save_path in SAVE_PATHS:
		var exists := FileAccess.file_exists(save_path)
		_save_backup[save_path] = {"exists": exists, "bytes": FileAccess.get_file_as_bytes(save_path) if exists else PackedByteArray()}
	call_deferred("_run_all")

func _restore_saves() -> void:
	for save_path in SAVE_PATHS:
		var backup: Dictionary = _save_backup.get(save_path, {"exists": false})
		if bool(backup.get("exists", false)):
			var file := FileAccess.open(save_path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(backup.get("bytes", PackedByteArray()))
				file.close()
		elif FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func _check(check_name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("META_HALL_PASS ", check_name)
	else:
		failed += 1
		push_error("META_HALL_FAIL: %s %s" % [check_name, detail])
		print("META_HALL_FAIL ", check_name, " ", detail)

## Чистое состояние мета-прогресса: как у нового игрока (без миграции старых сохранений).
func _fresh(game: Node) -> void:
	game.meta["heritage"] = {"echo": 0, "nodes": {}, "crowns": {}, "life": {}, "hall": {"migrated": true}}
	game.meta["achievements"] = []
	game.meta["cards_seen"] = []
	game.meta["relics_seen"] = []
	game.meta["enemies_seen"] = []
	game.player_race = ""
	game.run_stats = {}
	game.gold = 0

func _hall_state(game: Node) -> Dictionary:
	return game._architecture_modules["hall"].state()

func _run_all() -> void:
	# Load the game scene after SceneTree initialization so project autoloads (NetSession) are registered.
	MAIN_SCENE = load("res://node_2d.tscn") as PackedScene
	if MAIN_SCENE == null:
		push_error("QA could not load res://node_2d.tscn")
		quit(1)
		return
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var mods: Dictionary = game._architecture_modules
	_check("модули hall и hall_ui подключены", mods.has("hall") and mods.has("hall_ui"))
	if not mods.has("hall"):
		_finish()
		return
	var hall: Object = mods["hall"]

	# ---------- данные и каталоги
	_check("в Зале 105 узлов", Content.NODES.size() == 105, str(Content.NODES.size()))
	var ids := {}
	for n in Content.NODES:
		ids[str(n["id"])] = true
	_check("id узлов уникальны", ids.size() == Content.NODES.size())
	for track in ["soul","forge","secret","hunt","legacy","pact","fate"]:
		for rank in range(1,4):
			var tag := "%s_%d" % [track,rank]
			var entry: Dictionary = hall.node_def(tag)
			_check(tag, not entry.is_empty() and int(entry.get("cost",0)) > 0 and (rank == 1 or ("%s_%d" % [track,rank-1]) in entry.get("req",[])))
	var broken_req := ""
	for n in Content.NODES:
		for r in (n["req"] as Array) + (n["req_any"] as Array):
			if not ids.has(str(r)):
				broken_req = "%s→%s" % [str(n["id"]), str(r)]
	_check("все требования узлов существуют", broken_req == "", broken_req)
	_check("Мидас и Шулер есть в RACES", game.RACES.has("Мидас") and game.RACES.has("Шулер"))
	_check("наследие Мидаса — золото", str(game._race_heritage("Мидас")) == "Наследие золота", str(game._race_heritage("Мидас")))
	_check("наследие Шулера — случай", str(game._race_heritage("Шулер")) == "Наследие случая", str(game._race_heritage("Шулер")))
	for hname in ["Наследие золота", "Наследие случая"]:
		var tree: Dictionary = HeritageData.TREES.get(hname, {})
		var node_count: int = (tree.get("nodes", []) as Array).size() - 1 # минус корень
		_check("«%s»: ровно 20 узлов" % hname, node_count == 20, str(node_count))
		_check("«%s» есть в ORDER" % hname, HeritageData.ORDER.has(hname))
		_check("«%s»: 5 стартовых карт" % hname, (game.HERITAGE_CARD_SETS.get(hname, []) as Array).size() == 5)
	var dice_cards := 0
	var gold_cards := 0
	var no_upgrade: Array = []
	for card_key in game.CARDS.keys():
		var arch := str(game.CARDS[card_key].get("arch", ""))
		if arch == "dice": dice_cards += 1
		if arch == "gold": gold_cards += 1
		if (arch == "dice" or arch == "gold") and not game.CARD_UPGRADES.has(card_key):
			no_upgrade.append(card_key)
	_check("карт «Азарт» не меньше 22", dice_cards >= 22, str(dice_cards))
	_check("карт «Золото» не меньше 21", gold_cards >= 21, str(gold_cards))
	_check("у новых карт есть улучшения", no_upgrade.is_empty(), str(no_upgrade))

	# ---------- новый игрок: открыты только люди
	_fresh(game)
	var allowed: Array = hall.allowed_races()
	var wrong := ""
	for r in allowed:
		if str(game._race_heritage(str(r))) != HUMAN:
			wrong = str(r)
	_check("на старте доступны только люди", wrong == "" and allowed.size() >= 10, "%s / %d" % [wrong, allowed.size()])
	_check("Мидас и Шулер закрыты", not hall.race_allowed("Мидас") and not hall.race_allowed("Шулер"))
	_check("Эльфы, нежить и гномы закрыты", not hall.race_allowed("Гном-рудокоп") and not hall.race_allowed("Орк-наёмник"))
	var leaked := ""
	for i in 40:
		for offer in game._roll_race_offers([]):
			if not hall.race_allowed(str(offer)):
				leaked = str(offer)
	_check("в предложениях рас нет закрытых", leaked == "", leaked)
	_check("архетипы «dice» и «gold» закрыты", not hall.archetype_open("dice") and not hall.archetype_open("gold"))
	_check("архетип «Огонь» (burn) закрыт, пока не куплен", not hall.archetype_open("burn"))

	# ---------- покупка узлов
	var echo_before := 1000
	game.meta["heritage"]["echo"] = echo_before
	var elf_cost := int(hall.node_def("h_elf")["cost"])
	_check("узел h_elf без требований доступен", str(hall.node_state(hall.node_def("h_elf"))) == "available")
	_check("узел h_nig закрыт без h_elf", str(hall.buy_node("h_nig")) != "")
	var res_elf: String = str(hall.buy_node("h_elf"))
	_check("узел «Дозор леса» куплен", res_elf == "" and hall.heritage_open("Наследие эльфов"), res_elf)
	var first_step_echo := int(Content.ACH_REWARDS.get("hall_first", {}).get("echo", 0)) # награда достижения за первый узел
	_check("Эхо списано по цене узла (с учётом награды за достижение)", int(game.meta["heritage"]["echo"]) == echo_before - elf_cost + first_step_echo, "%s / ожидалось %d" % [str(game.meta["heritage"]["echo"]), echo_before - elf_cost + first_step_echo])
	_check("повторная покупка отклонена", str(hall.buy_node("h_elf")) != "")
	_check("неизвестный узел отклонён", str(hall.buy_node("нет_такого")) != "")
	_check("достижение «Первый шаг рода» выдано", game.has_achievement("hall_first"))
	_check("после покупки расы эльфов открываются", _any_race_of(game, hall, "Наследие эльфов"))
	game.meta["heritage"]["echo"] = 0
	_check("без Эха купить нельзя", str(hall.buy_node("h_mnt")) != "" and not hall.heritage_open("Наследие гор"))
	game.meta["heritage"]["echo"] = 10000
	var gated: String = str(hall.buy_node("a_dice"))
	_check("узел «Азарт» закрыт испытанием", gated != "" and not hall.archetype_open("dice"), gated)
	game.meta["achievements"].append("dice_10")
	hall.evaluate_challenges()
	_check("свершение «Игрок в кости» засчитано", hall.challenge_done("ch_fate"))
	_check("после испытания узел «Азарт» куплен", str(hall.buy_node("a_dice")) == "" and hall.archetype_open("dice"))
	_check("карта «Азарта» теперь открыта", _first_card_of(game, "dice") != "" and hall.card_unlocked(_first_card_of(game, "dice")))

	# ---------- миграция старого сохранения
	_fresh(game)
	var elf_tree: Dictionary = HeritageData.TREES["Наследие эльфов"]
	var elf_ids: Array = [str(elf_tree["nodes"][1]["id"]), str(elf_tree["nodes"][2]["id"])]
	var human_ids: Array = [str(HeritageData.TREES[HUMAN]["nodes"][1]["id"])]
	game.meta["heritage"] = {"echo": 10, "nodes": {"Наследие эльфов": elf_ids.duplicate(), HUMAN: human_ids.duplicate()}, "crowns": {}, "life": {}}
	var expected_refund := 0
	for n in elf_tree["nodes"]:
		if str(n["id"]) in elf_ids:
			expected_refund += int(mods["heritage"].node_cost(n))
	hall.state()
	_check("миграция вернула Эхо в полном размере", int(game.meta["heritage"]["echo"]) == 10 + expected_refund, "%s / %d" % [str(game.meta["heritage"]["echo"]), 10 + expected_refund])
	_check("узлы эльфов сброшены", (game.meta["heritage"]["nodes"]["Наследие эльфов"] as Array).is_empty())
	_check("узлы людей сохранены", (game.meta["heritage"]["nodes"][HUMAN] as Array).size() == 1)
	var echo_after := int(game.meta["heritage"]["echo"])
	hall.state()
	_check("миграция не повторяется", int(game.meta["heritage"]["echo"]) == echo_after)

	# ---------- обеты
	_fresh(game)
	game.meta["heritage"]["echo"] = 10000
	var one_heat := int(Content.VOWS["v_hp"]["heat"])
	_check("обет v_hp ранг 3 принят", str(hall.set_vow("v_hp", 3)) == "")
	_check("тяжесть = ранг × вес", hall.heat() == 3 * one_heat, str(hall.heat()))
	var mult: float = hall.echo_mult_for(hall.heat())
	_check("Эхо растёт нелинейно: ранг 3 из 5 даёт 8.5%", absf(hall.vow_echo_pct("v_hp", 3) - 8.5) < 0.01, str(hall.vow_echo_pct("v_hp", 3)))
	_check("множитель Эха = 1 + бонус обетов", absf(mult - (1.0 + hall.echo_total_pct() / 100.0)) < 0.0001, str(mult))
	_check("бонус растёт всё быстрее: прибавка 5-го ранга больше 1-го", hall.vow_echo_pct("v_hp", 5) - hall.vow_echo_pct("v_hp", 4) > hall.vow_echo_pct("v_hp", 1))
	var locked_vow := ""
	for vid in Content.VOWS.keys():
		if int(Content.VOWS[vid]["pack"]) > 0:
			locked_vow = str(vid)
			break
	_check("обет из закрытого пакета недоступен", str(hall.set_vow(locked_vow, 1)) != "")
	for vid2 in Content.VOWS.keys():
		if int(Content.VOWS[vid2]["pack"]) == 0:
			hall.set_vow(str(vid2), int(Content.VOWS[vid2]["max"]))
	_check("тяжесть не выше предела", hall.heat() <= hall.heat_cap(), "%d / %d" % [hall.heat(), hall.heat_cap()])
	hall.clear_vows()
	_check("обеты сняты", hall.heat() == 0)

	# ---------- кубик d6 как элемент интерфейса
	var die: Control = D6Die.new()
	die.custom_minimum_size = Vector2(120, 120)
	die.size = Vector2(120, 120)
	root.add_child(die)
	await process_frame
	for face in [1, 2, 3, 4, 5, 6]:
		die.set_value(face)
		await process_frame
	die.roll_to(6, 0.2)
	await create_timer(0.4).timeout
	_check("кубик d6 рисуется и бросается", is_instance_valid(die))
	die.queue_free()

	# ---------- бой: бросок кости (формулы из карт)
	_fresh(game)
	game.player_race = "Человек"
	hall.on_battle_start_player()
	var dice_out: Dictionary = await hall.resolve_card({"cost": 1, "roll": 6, "dmg": 2, "dmg_pip": 2, "arch": "dice"})
	_check("после броска служебные ключи убраны", not dice_out.has("roll") and not dice_out.has("dmg_pip"))
	var dmg_val := int(dice_out.get("dmg", 0))
	_check("урон кости в пределах 2+2×(1..6)", dmg_val >= 4 and dmg_val <= 14, str(dmg_val))
	_check("исходная карта не изменена", int(game.CARDS.get("Бросок кости", {}).get("dmg", 2)) < 100)

	# ---------- бой: золото
	game.gold = 100
	var gold_out: Dictionary = await hall.resolve_card({"cost": 1, "arch": "gold", "dmg": 3, "dmg_per_gold": 2, "gold_cap": 8})
	_check("золото: 100 монет = 4 единицы → урон 3+2×4 = 11", int(gold_out.get("dmg", 0)) == 11, str(gold_out.get("dmg", 0)))
	_check("служебные ключи золота убраны", not gold_out.has("dmg_per_gold") and not gold_out.has("gold_cap"))
	game.gold = 100
	var cap_out: Dictionary = await hall.resolve_card({"cost": 1, "arch": "gold", "dmg": 0, "dmg_per_gold": 1, "gold_cap": 2})
	_check("золото: предел «до +2» работает", int(cap_out.get("dmg", 0)) == 2, str(cap_out.get("dmg", 0)))
	game.gold = 100
	var spend_out: Dictionary = await hall.resolve_card({"cost": 1, "arch": "gold", "block": 4, "spend": 30, "block_per_spent": 1})
	_check("трата 30 монет: блок 4+6 = 10, остаток 70", int(spend_out.get("block", 0)) == 10 and int(game.gold) == 70, "%s / %s" % [str(spend_out.get("block", 0)), str(game.gold)])
	game.player_race = "Мидас"
	game.gold = 100
	var midas_out: Dictionary = await hall.resolve_card({"cost": 1, "arch": "gold", "dmg": 3, "dmg_per_gold": 2, "gold_cap": 8})
	_check("Мидас: золотые карты на 25% сильнее → ceil(11×1.25) = 14", int(midas_out.get("dmg", 0)) == 14, str(midas_out.get("dmg", 0)))
	game.player_race = ""


	# ---------- испытания (бесплатные забеги)
	_fresh(game)
	_check("в Зале 8 испытаний", hall.trial_defs().size() == 8, str(hall.trial_defs().size()))
	for t in hall.trial_defs():
		_check("испытание %s: раса существует" % str(t["id"]), game.RACES.has(str(t["race"])), str(t["race"]))
		var deck_ok := true
		for cn in t["deck"]:
			if not game.CARDS.has(str(cn)):
				deck_ok = false
		_check("испытание %s: все карты колоды есть в каталоге" % str(t["id"]), deck_ok)
	_check("вне испытания пулы не ограничены", hall.trial_card_allowed("Бросок кости") and hall.trial_relic_allowed("Кость предка"))
	game.run_stats = {"trial": "t_gambler"}
	_check("испытание «Шулер» определяется по метке забега", hall.active_trial_id() == "t_gambler")
	_check("пул испытания: карта чужого архетипа не проходит", not hall.trial_card_allowed("Удар"), "Удар")
	game.run_stats = {}
	hall.push_unlock("card", "Тест", "Карта", "описание", "ffffff", "")
	_check("очередь «Открыто новое» отдаёт и очищает", hall.pop_unlocks().size() == 1 and hall.pop_unlocks().is_empty())
	_check("бесплатный забег: статистика пуста", int(hall.trial_stat("t_gambler")["wins"]) == 0)

	_finish()

func _first_card_of(game: Node, arch: String) -> String:
	var names: Array = []
	for k in game.CARDS.keys():
		if str(game.CARDS[k].get("arch", "")) == arch:
			names.append(str(k))
	names.sort()
	# берём карту, которая не выдаётся расой, а открывается архетипом
	for c in names:
		if str(game._heritage_owner_for_card(c)) == "":
			return c
	return ""

func _any_race_of(game: Node, hall: Object, heritage: String) -> bool:
	for r in hall.allowed_races():
		if str(game._race_heritage(str(r))) == heritage:
			return true
	return false

func _finish() -> void:
	print("META_HALL_SUMMARY passed=%d failed=%d" % [passed, failed])
	_restore_saves()
	quit(1 if failed > 0 else 0)
