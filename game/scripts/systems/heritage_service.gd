extends "res://scripts/core/game_module_base.gd"

## Мета-прогресс «Прокачка наследия».
## Валюта «Эхо предков» выдаётся по итогам забега и тратится на узлы деревьев наследий и на короны рас.
## Всё хранится в meta["heritage"] и переживает забеги; стирается только полным сбросом прогресса.

const HeritageData = preload("res://scripts/data/heritage_data.gd")

const ECHO_PER_POINT := 6
const CROWN_MIN_NODES := 5
const MAX_IDLE_SEC := 600.0
## V86: таланты давали слишком много за слишком мало Эха — все цены узлов и корон умножаются на этот коэффициент.
## Данные деревьев (heritage_data.gd, автогенерация) не трогаем: цена считается через node_cost()/crown_cost().
const TALENT_COST_MULT := 1.75
const CROWN_COST_MULT := 1.5

# Эффекты, которые обрабатывает этот модуль сам (остальные передаются в _apply_race_talent_effect).
const CUSTOM_KEYS := ["gold_win_pct", "battle_block", "battle_heal_pct", "potion_pct", "shop_pct", "echo_pct", "run_revive",
	"gold_block", "gold_dmg", "gold_hit", "gold_interest", "dice_crit_pct", "dice_floor", "dice_plus", "dice_reroll"]

# Фирменный бонус короны от наследия: корона расы усиливает и особенность расы, и дух наследия.
const SIGNATURE := {
	"Кровь людей": {"eff": {"battle_heal_pct": 4, "gold_win_pct": 6}, "desc": "Дух людей: +4% HP после боя и +6% золота за победы."},
	"Наследие эльфов": {"eff": {"dodge": 0.04, "potion_pct": 6}, "desc": "Дух леса: +4% уклонения и +6% к шансу найти зелье."},
	"Наследие ночи": {"eff": {"lifesteal": 1, "kill_heal": 2}, "desc": "Дух ночи: +1 HP за попадание и +2 HP за убийство."},
	"Наследие гор": {"eff": {"stone": 1, "battle_block": 4}, "desc": "Дух гор: +1 блока каждый ход и +4 блока в начале боя."},
	"Наследие орды": {"eff": {"flat_dmg": 1, "thorns": 1}, "desc": "Дух орды: +1 к урону атак и +1 к шипам."},
	"Наследие драконов": {"eff": {"atk_burn": 1, "battle_block": 3}, "desc": "Дух драконов: +1 поджога от атак и +3 блока в начале боя."},
	"Наследие монстров": {"eff": {"atk_poison": 1, "max_hp": 6}, "desc": "Дух стаи: +1 яда от атак и +6 к максимальному HP."},
	"Наследие золота": {"eff": {"gold_win_pct": 6, "gold_hit": 1}, "desc": "Дух золота: +6% золота за победы и +1 монета с каждой победы."},
	"Наследие случая": {"eff": {"dice_plus": 1}, "desc": "Дух случая: +1 к результату каждого броска d6."},
}

func trees() -> Dictionary:
	return HeritageData.TREES

func heritage_order() -> Array:
	return HeritageData.ORDER

func points_to_echo(points: int) -> int:
	return points * ECHO_PER_POINT

# ---------------------------------------------------------------- состояние

func state() -> Dictionary:
	var meta: Dictionary = _game.meta
	if not (meta.get("heritage", null) is Dictionary):
		meta["heritage"] = {}
	var st: Dictionary = meta["heritage"]
	if not (st.get("nodes", null) is Dictionary):
		st["nodes"] = {}
	if not (st.get("crowns", null) is Dictionary):
		st["crowns"] = {}
	if not (st.get("life", null) is Dictionary):
		st["life"] = {}
	st["echo"] = maxi(0, int(st.get("echo", 0)))
	return st

func echo() -> int:
	return int(state()["echo"])

func owned_nodes(hname: String) -> Array:
	var nodes_by_heritage: Dictionary = state()["nodes"]
	var raw = nodes_by_heritage.get(hname, [])
	var result: Array = []
	if raw is Array:
		for item in raw:
			result.append(str(item))
	return result

func owned_count(hname: String) -> int:
	var tree: Dictionary = trees().get(hname, {})
	if tree.is_empty():
		return 0
	var owned: Array = owned_nodes(hname)
	var count: int = 0
	for n in tree["nodes"]:
		if str(n["id"]) in owned:
			count += 1
	return count

func find_node(hname: String, node_id: String) -> Dictionary:
	var tree: Dictionary = trees().get(hname, {})
	if tree.is_empty():
		return {}
	for n in tree["nodes"]:
		if str(n["id"]) == node_id:
			return n
	return {}

func is_root(node: Dictionary) -> bool:
	return int(node.get("b", 0)) < 0

func requirement_met(hname: String, node: Dictionary) -> bool:
	if is_root(node):
		return true
	var reqs: Array = node.get("r", [])
	if reqs.is_empty():
		return true
	var owned: Array = owned_nodes(hname)
	for r in reqs:
		var rid: String = str(r)
		if rid.ends_with("_root") or rid in owned:
			return true
	return false

func node_cost(node: Dictionary) -> int:
	var base: int = int(node.get("c", 0))
	if base <= 0:
		return 0
	return maxi(1, int(round(float(base) * TALENT_COST_MULT)))

func node_state(hname: String, node: Dictionary) -> String:
	if is_root(node):
		return "root"
	if str(node["id"]) in owned_nodes(hname):
		return "owned"
	if requirement_met(hname, node):
		return "available"
	return "locked"

# ---------------------------------------------------------------- покупки

func run_is_over() -> bool:
	## Забег закончен (поражение или победа): новые эффекты в него уже не применяются.
	return bool(_game.run_finished) or bool(_game.run_stats.get("finished", false))

func in_combat_now() -> bool:
	if str(_game.player_race) == "" or run_is_over():
		return false
	return bool(_game._talent_is_combat())

func buy_node(hname: String, node_id: String) -> String:
	## Возвращает пустую строку при успехе, иначе причину отказа.
	var node: Dictionary = find_node(hname, node_id)
	if node.is_empty() or is_root(node):
		return "Узел не найден."
	var hall_gate: Variant = _game._architecture_modules.get("hall")
	if hall_gate != null and not hall_gate.heritage_open(hname):
		return "Это наследие закрыто: открой его в Зале предков."
	if node_state(hname, node) == "owned":
		return "Уже изучено."
	if not requirement_met(hname, node):
		return "Сначала изучи соседний узел."
	if in_combat_now():
		return "Во время боя изучать таланты нельзя."
	var cost: int = node_cost(node)
	var st: Dictionary = state()
	if int(st["echo"]) < cost:
		return "Не хватает Эха предков: нужно %d." % cost
	st["echo"] = int(st["echo"]) - cost
	var nodes_by_heritage: Dictionary = st["nodes"]
	var owned: Array = owned_nodes(hname)
	owned.append(node_id)
	nodes_by_heritage[hname] = owned
	_game.save_meta()
	_apply_live(hname, node["e"])
	_game.unlock_achievement("talent_1")
	var total_nodes: int = trees()[hname]["nodes"].size() - 1
	if owned_count(hname) >= total_nodes:
		_game.unlock_achievement("talent_all")
	return ""

func _apply_live(hname: String, eff: Dictionary) -> void:
	# Если забег уже идёт и раса принадлежит этому наследию — эффект действует сразу.
	var race: String = str(_game.player_race)
	if race == "" or run_is_over():
		return
	if str(_game._race_heritage(race)) != hname:
		return
	var live: Dictionary = eff.duplicate()
	live.erase("gold")
	live.erase("potion")
	_apply_effect(live)
	_game.update_ui()
	_game.save_run_file()

# ---------------------------------------------------------------- короны

func crown_def(rname: String) -> Dictionary:
	var base: Dictionary = _game._race_crown_definition(rname)
	var eff: Dictionary = {}
	var base_eff: Dictionary = base.get("eff", {})
	for k in base_eff.keys():
		eff[k] = base_eff[k]
	var sig: Dictionary = SIGNATURE.get(str(_game._race_heritage(rname)), {})
	var sig_eff: Dictionary = sig.get("eff", {})
	for k in sig_eff.keys():
		if eff.has(k) and (eff[k] is int or eff[k] is float):
			eff[k] = eff[k] + sig_eff[k]
		else:
			eff[k] = sig_eff[k]
	return {"name": str(base.get("name", "Корона")), "desc": (str(base.get("desc", "")) + " " + str(sig.get("desc", ""))).strip_edges(), "eff": eff}

func crown_cost(rname: String) -> int:
	var rarity: String = str(_game.RACES.get(rname, {}).get("rarity", "common"))
	var base: int = 60
	match rarity:
		"rare": base = 90
		"epic": base = 130
		"legendary": base = 200
	return int(round(float(base) * CROWN_COST_MULT))

func has_crown(rname: String) -> bool:
	var crowns: Dictionary = state()["crowns"]
	return bool(crowns.get(rname, false))

func crown_unlocked(rname: String) -> bool:
	return owned_count(str(_game._race_heritage(rname))) >= CROWN_MIN_NODES

func buy_crown(rname: String) -> String:
	if rname == "" or not _game.RACES.has(rname):
		return "Сначала выбери расу."
	if has_crown(rname):
		return "Корона уже получена."
	if not crown_unlocked(rname):
		return "Изучи не меньше %d узлов наследия." % CROWN_MIN_NODES
	if in_combat_now():
		return "Во время боя получать корону нельзя."
	var cost: int = crown_cost(rname)
	var st: Dictionary = state()
	if int(st["echo"]) < cost:
		return "Не хватает Эха предков: нужно %d." % cost
	st["echo"] = int(st["echo"]) - cost
	var crowns: Dictionary = st["crowns"]
	crowns[rname] = true
	_game.save_meta()
	if str(_game.player_race) == rname and not run_is_over():
		var live: Dictionary = crown_def(rname)["eff"].duplicate()
		live.erase("gold")
		live.erase("potion")
		_apply_effect(live)
		_game.update_ui()
		_game.save_run_file()
	return ""

# ---------------------------------------------------------------- эффекты

func _apply_effect(eff: Dictionary) -> void:
	var plain: Dictionary = {}
	for key in eff.keys():
		var k: String = str(key)
		match k:
			"kill_heal":
				_game.player_crown_kill_heal = int(_game.player_crown_kill_heal) + int(eff[key])
			"first_card_free":
				_game.player_crown_first_card_free = true
			"first_lethal":
				_game.player_crown_first_lethal = true
			"revive":
				_game.player_crown_revive = true
			"berserk":
				_game.player_berserk = maxf(float(_game.player_berserk), float(eff[key]))
			_:
				if not (k in CUSTOM_KEYS):
					plain[key] = eff[key]
	if not plain.is_empty():
		_game._apply_race_talent_effect(plain)

func apply_all() -> void:
	## Вызывается один раз при выборе расы: накладывает изученное наследие и корону.
	var race: String = str(_game.player_race)
	if race == "":
		return
	var hname: String = str(_game._race_heritage(race))
	var tree: Dictionary = trees().get(hname, {})
	if tree.is_empty():
		return
	var owned: Array = owned_nodes(hname)
	for n in tree["nodes"]:
		if str(n["id"]) in owned:
			_apply_effect(n["e"])
	if has_crown(race):
		_apply_effect(crown_def(race)["eff"])

func on_victory(loot: int) -> int:
	## Вызывается после победы в бою: лечит по наследию и возвращает дополнительное золото.
	var heal_pct: float = bonus("battle_heal_pct")
	if heal_pct > 0.0:
		var heal: int = int(ceil(float(_game.player_max_hp) * heal_pct / 100.0))
		_game.player_hp = mini(int(_game.player_max_hp), int(_game.player_hp) + heal)
	var gold_pct: float = bonus("gold_win_pct")
	if gold_pct <= 0.0:
		return 0
	return int(round(float(loot) * gold_pct / 100.0))

func shop_price(price: int) -> int:
	var hall_shop: Variant = _game._architecture_modules.get("hall")
	if hall_shop != null: price = hall_shop.price_mod(price)
	var pct: float = minf(bonus("shop_pct"), 40.0)
	if pct <= 0.0:
		return price
	return maxi(1, int(round(float(price) * (1.0 - pct / 100.0))))

func bonus(key: String) -> float:
	var hall_perk: Variant = _game._architecture_modules.get("hall")
	var perk_extra: float = float(hall_perk.perk_bonus(key)) if hall_perk != null else 0.0
	return _bonus_tree(key) + perk_extra

func _bonus_tree(key: String) -> float:
	## Сумма «динамических» бонусов наследия и короны текущей расы (золото, блок в бою, скидки и т. д.).
	var race: String = str(_game.player_race)
	if race == "":
		return 0.0
	var hname: String = str(_game._race_heritage(race))
	var tree: Dictionary = trees().get(hname, {})
	if tree.is_empty():
		return 0.0
	var total: float = 0.0
	var owned: Array = owned_nodes(hname)
	for n in tree["nodes"]:
		if str(n["id"]) in owned:
			var eff: Dictionary = n["e"]
			if eff.has(key):
				total += float(eff[key])
	if has_crown(race):
		var crown_eff: Dictionary = crown_def(race)["eff"]
		if crown_eff.has(key):
			total += float(crown_eff[key])
	return total

func on_battle_start() -> void:
	var block_gain: int = int(bonus("battle_block"))
	if block_gain > 0:
		_game.player_block = int(_game.player_block) + block_gain
	stat("battles", 1)
	var hall_battle: Variant = _game._architecture_modules.get("hall")
	if hall_battle != null: hall_battle.on_battle_start_player()

func try_revive() -> bool:
	var pct: float = bonus("run_revive")
	if pct <= 0.0:
		return false
	var rs: Dictionary = _game.run_stats
	if bool(rs.get("revive_used", false)):
		return false
	rs["revive_used"] = true
	_game.player_hp = maxi(1, int(ceil(float(_game.player_max_hp) * pct / 100.0)))
	if _game.player_visual != null and is_instance_valid(_game.player_visual):
		_game.float_text(_game.player_visual.position + Vector2(-50, -170), "Воля предков: %d HP" % int(_game.player_hp), Color(0.95, 0.85, 0.5))
	_game.update_ui()
	return true

func grant_bonus(points: int, reason: String) -> void:
	var gain: int = points_to_echo(points)
	var rs: Dictionary = _game.run_stats
	rs["bonus_echo"] = int(rs.get("bonus_echo", 0)) + gain
	_game._show_dialogue("Эхо предков: +%d к награде за забег · %s" % [gain, reason], 2.8, Color(0.95, 0.85, 0.5))

# ---------------------------------------------------------------- статистика забега

func reset_run() -> void:
	_game.run_stats = {
		"dmg_taken": 0, "cards": 0, "potions": 0, "turns": 0, "battles": 0,
		"best_hit": 0, "bonus_echo": 0, "play_sec": 0.0, "mark": Time.get_unix_time_from_system(),
		"revive_used": false, "finished": false,
	}

## V81: карта встречена (в руке, в награде, в магазине) — открывается в «Архиве карт».
func mark_card_seen(card_name: String) -> void:
	var cname := str(card_name).trim_suffix("+")
	if cname == "" or not _game.CARDS.has(cname): return
	if not (_game.meta.get("cards_seen", null) is Array): _game.meta["cards_seen"] = []
	if cname in _game.meta["cards_seen"]: return
	_game.meta["cards_seen"].append(cname)

## V81: пожизненный счётчик (покупки, траты) — сразу в мета-сохранение.
func life_add(key: String, amount: int = 1) -> void:
	var life: Dictionary = state()["life"]
	life[key] = int(life.get(key, 0)) + amount
	_game.save_meta()

func stat(key: String, amount: int = 1) -> void:
	var rs: Dictionary = _game.run_stats
	rs[key] = int(rs.get(key, 0)) + amount

func stat_max(key: String, value: int) -> void:
	var rs: Dictionary = _game.run_stats
	if value > int(rs.get(key, 0)):
		rs[key] = value

func touch_time() -> void:
	var rs: Dictionary = _game.run_stats
	var now: float = Time.get_unix_time_from_system()
	var mark: float = float(rs.get("mark", now))
	rs["play_sec"] = float(rs.get("play_sec", 0.0)) + clampf(now - mark, 0.0, MAX_IDLE_SEC)
	rs["mark"] = now

func snapshot() -> Dictionary:
	touch_time()
	var copy: Dictionary = _game.run_stats.duplicate()
	copy.erase("mark")
	return copy

func restore_run(saved) -> void:
	reset_run()
	if saved is Dictionary:
		var rs: Dictionary = _game.run_stats
		for k in saved.keys():
			rs[k] = saved[k]
		rs["mark"] = Time.get_unix_time_from_system()
		rs["finished"] = false

func difficulty_name() -> String:
	var d: float = float(_game.difficulty)
	if d <= 0.4:
		return "Лошпедус"
	if d <= 0.9:
		return "Легко"
	if d <= 1.1:
		return "Норма"
	return "Сложно"

func difficulty_multiplier() -> float:
	var d: float = float(_game.difficulty)
	if d <= 0.4:
		return 0.5
	if d <= 0.9:
		return 0.85
	if d <= 1.1:
		return 1.0
	return 1.35

func finish_run(outcome: String, ending: String) -> void:
	## Подводит итог забега: начисляет Эхо предков, обновляет общую статистику, готовит экран итогов.
	var rs: Dictionary = _game.run_stats
	if bool(rs.get("finished", false)):
		return
	touch_time()
	rs["finished"] = true
	var qc: Dictionary = _game.quest_counters
	var cleared: int = clampi(int(_game.floor_num) - 1, 0, int(_game.MAX_FLOORS))
	var kills: int = int(qc.get("kills", 0))
	var bosses: int = int(qc.get("boss_kills", 0))
	var elites: int = int(qc.get("elites", 0))
	var e_floors: int = cleared * 2
	var e_chapters: int = int(floor(float(cleared) / float(_game.FLOORS_PER_BIOME))) * 15
	var e_bosses: int = bosses * 20
	var e_elites: int = elites * 6
	var e_kills: int = kills
	var e_bonus: int = int(rs.get("bonus_echo", 0))
	var e_end: int = 0
	if outcome == "win":
		e_end = 250
		match ending:
			"good": e_end += 50
			"true": e_end += 150
	var subtotal: int = e_floors + e_chapters + e_bosses + e_elites + e_kills + e_bonus + e_end
	var diff_mult: float = difficulty_multiplier()
	var hall_echo: Variant = _game._architecture_modules.get("hall")
	var echo_mult: float = 1.0 + bonus("echo_pct") / 100.0
	if hall_echo != null: echo_mult += float(hall_echo.vow_echo_mult()) - 1.0
	var total: int = maxi(5, int(round(float(subtotal) * diff_mult * echo_mult)))
	var trial_name := ""
	if hall_echo != null and str(hall_echo.active_trial_id()) != "":
		# Испытание: обеты не действуют, поэтому Эхо считается по заслугам забега и сложности
		# (без множителей обетов). Раньше здесь стоял 0 — за испытания Эхо не давали вообще.
		total = maxi(5, int(round(float(subtotal) * diff_mult * (1.0 + bonus("echo_pct") / 100.0))))
		trial_name = str(hall_echo.active_trial().get("name", ""))
	var st: Dictionary = state()
	st["echo"] = int(st["echo"]) + total
	var life: Dictionary = st["life"]
	life["runs"] = int(life.get("runs", 0)) + 1
	life["kills"] = int(life.get("kills", 0)) + kills
	life["bosses"] = int(life.get("bosses", 0)) + bosses
	life["echo_total"] = int(life.get("echo_total", 0)) + total
	if outcome == "win":
		life["wins"] = int(life.get("wins", 0)) + 1
	else:
		life["deaths"] = int(life.get("deaths", 0)) + 1
	life["best_floor"] = maxi(int(life.get("best_floor", 0)), cleared)
	var race: String = str(_game.player_race)
	# V81: расширенная пожизненная статистика для экрана «Статистика» в главном меню.
	life["play_sec"] = int(life.get("play_sec", 0)) + int(rs.get("play_sec", 0.0))
	life["elites"] = int(life.get("elites", 0)) + elites
	life["cards_played"] = int(life.get("cards_played", 0)) + int(rs.get("cards", 0))
	life["potions_used"] = int(life.get("potions_used", 0)) + int(rs.get("potions", 0))
	life["turns"] = int(life.get("turns", 0)) + int(rs.get("turns", 0))
	life["battles"] = int(life.get("battles", 0)) + int(rs.get("battles", 0))
	life["dmg_dealt"] = int(life.get("dmg_dealt", 0)) + int(qc.get("dmg_dealt", 0))
	life["dmg_taken"] = int(life.get("dmg_taken", 0)) + int(rs.get("dmg_taken", 0))
	life["gold_total"] = int(life.get("gold_total", 0)) + int(qc.get("gold", 0))
	life["best_hit"] = maxi(int(life.get("best_hit", 0)), int(rs.get("best_hit", 0)))
	life["best_kills"] = maxi(int(life.get("best_kills", 0)), kills)
	life["best_gold"] = maxi(int(life.get("best_gold", 0)), int(qc.get("gold", 0)))
	life["best_deck"] = maxi(int(life.get("best_deck", 0)), _game.deck.size())
	life["best_relics"] = maxi(int(life.get("best_relics", 0)), _game.relics.size())
	if int(rs.get("play_sec", 0.0)) > 0:
		life["longest_run_sec"] = maxi(int(life.get("longest_run_sec", 0)), int(rs.get("play_sec", 0.0)))
		if outcome == "win":
			var prev_fast := int(life.get("fastest_win_sec", 0))
			if prev_fast <= 0 or int(rs.get("play_sec", 0.0)) < prev_fast:
				life["fastest_win_sec"] = int(rs.get("play_sec", 0.0))
	if outcome == "win" and ending != "":
		var ends: Dictionary = life.get("endings", {}) if life.get("endings", {}) is Dictionary else {}
		ends[ending] = int(ends.get(ending, 0)) + 1
		life["endings"] = ends
	if race != "":
		var races: Dictionary = life.get("races", {}) if life.get("races", {}) is Dictionary else {}
		var rrow: Dictionary = races.get(race, {}) if races.get(race, {}) is Dictionary else {}
		rrow["runs"] = int(rrow.get("runs", 0)) + 1
		if outcome == "win": rrow["wins"] = int(rrow.get("wins", 0)) + 1
		races[race] = rrow
		life["races"] = races
	var diffs: Dictionary = life.get("difficulty_wins", {}) if life.get("difficulty_wins", {}) is Dictionary else {}
	if outcome == "win":
		diffs[difficulty_name()] = int(diffs.get(difficulty_name(), 0)) + 1
		life["difficulty_wins"] = diffs
	if outcome != "win":
		life["win_streak"] = 0
	else:
		life["win_streak"] = int(life.get("win_streak", 0)) + 1
		life["best_win_streak"] = maxi(int(life.get("best_win_streak", 0)), int(life["win_streak"]))
	var ach_run = _game._architecture_modules.get("achievements_v2")
	if ach_run != null and trial_name == "": ach_run.on_run_end(outcome, ending, life)
	var relics_count: int = _game.relics.size()
	var companions_count: int = _game.companions.size()
	st["last_run"] = {
		"outcome": outcome, "ending": ending, "race": race,
		"heritage": str(_game._race_heritage(race)) if race != "" else "",
		"trial": trial_name,
		"difficulty": difficulty_name(), "cleared": cleared, "kills": kills, "bosses": bosses, "elites": elites,
		"gold": int(qc.get("gold", 0)), "dmg_dealt": int(qc.get("dmg_dealt", 0)), "dmg_taken": int(rs.get("dmg_taken", 0)),
		"cards": int(rs.get("cards", 0)), "potions": int(rs.get("potions", 0)), "turns": int(rs.get("turns", 0)),
		"battles": int(rs.get("battles", 0)), "best_hit": int(rs.get("best_hit", 0)), "play_sec": int(rs.get("play_sec", 0.0)),
		"deck": _game.deck.size(), "relics": relics_count, "companions": companions_count,
		"echo": {"floors": e_floors, "chapters": e_chapters, "bosses": e_bosses, "elites": e_elites, "kills": e_kills,
			"bonus": e_bonus, "ending": e_end, "diff_mult": diff_mult, "echo_mult": echo_mult, "total": total},
		"echo_balance": int(st["echo"]),
		"life": {"runs": int(life["runs"]), "wins": int(life.get("wins", 0)), "best_floor": int(life["best_floor"])},
	}
	if hall_echo != null: hall_echo.on_run_end(outcome, ending, race, rs)
	st["summary_pending"] = true
	_game.save_meta()
