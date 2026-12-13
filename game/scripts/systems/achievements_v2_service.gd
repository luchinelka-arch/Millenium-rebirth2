extends "res://scripts/core/game_module_base.gd"

## V82: расширенные достижения.
## Модуль не хранит своего состояния: пожизненные счётчики лежат в meta["heritage"]["life"]
## (через heritage.life_add), а боевые — в quest_counters и мета-полях synergy.
## Все проверки безопасны: неизвестный id просто игнорируется unlock_achievement().

const ALL_ENDINGS := ["good", "true", "neutral", "bad", "dark"]

func _unlock(id: String) -> void:
	_game.unlock_achievement(id)

func _life() -> Dictionary:
	var heritage = _game._architecture_modules.get("heritage")
	if heritage == null:
		return {}
	var st: Dictionary = heritage.state()
	var life: Dictionary = st.get("life", {}) if st.get("life", {}) is Dictionary else {}
	return life

func _life_add(key: String, amount: int = 1) -> int:
	var heritage = _game._architecture_modules.get("heritage")
	if heritage == null:
		return 0
	heritage.life_add(key, amount)
	return int(_life().get(key, 0))

func _curses_in_deck() -> int:
	var syn = _game._architecture_modules.get("synergy")
	if syn != null:
		return int(syn.curse_count())
	return 0

func _synergy_int(method: String) -> int:
	var syn = _game._architecture_modules.get("synergy")
	if syn != null and syn.has_method(method):
		return int(syn.call(method))
	return 0

# ---------------------------------------------------------------- события игры

## Удар по врагу (после брони и модификаторов).
func on_hit(real: int) -> void:
	if real >= 50: _unlock("hit_50")
	if real >= 100: _unlock("hit_100")
	if real >= 250: _unlock("hit_250")

## Победа на этаже (вызывается из combat_reward_flow_service.win_floor).
func on_floor_won(is_boss: bool, was_elite: bool) -> void:
	var self_dmg: int = _synergy_int("self_damage_this_battle")
	if self_dmg >= 20: _unlock("blood_oath")
	if self_dmg >= 50: _unlock("blood_lord")
	if _synergy_int("burned_count") >= 10: _unlock("burn_10")
	if int(_game.player_hp) <= 5: _unlock("lowhp_win")
	if _curses_in_deck() >= 5: _unlock("curse_5")
	if _curses_in_deck() >= 10: _unlock("curse_10")
	if _curses_in_deck() == 0: _unlock("clean")
	# «Мгновение»: враги пали в первый же ход боя (счётчик ходов растёт с начала второго хода).
	if _synergy_int("battle_turn") == 0: _unlock("one_turn")
	if int(_game.deck.size()) >= 40: _unlock("deck_40")
	if int(_game.quest_counters.get("gold", 0)) >= 1000 or int(_game.gold) >= 1000: _unlock("gold_1000")
	if was_elite:
		if _life_add("elites_v82", 1) >= 10: _unlock("elite_10")
	if is_boss:
		if _synergy_int("battle_turn") <= 2: _unlock("one_turn_boss")
		if bool(_game.floor_no_damage) or int(_game.total_floor_damage) == 0: _unlock("full_hp_boss")
		if int(_game.deck.size()) <= 12: _unlock("deck_thin")
	var spent: int = int(_life().get("gold_spent", 0))
	if spent >= 3000: _unlock("spender")
	var dark: int = int(_life().get("dark_shop_purchases", 0))
	if dark >= 1: _unlock("dark_client")
	if dark >= 10: _unlock("dark_regular")
	_check_board()

## Выпито зелье.
func on_potion_used() -> void:
	if _life_add("potions_v82", 1) >= 25: _unlock("potion_25")

## Брошен кубик судьбы. roll_raw — число на грани без модификаторов.
func on_dice(roll_raw: int, sides: int = 20) -> void:
	if roll_raw >= sides: _unlock("dice_crit")
	if roll_raw <= 1: _unlock("dice_fail")
	if _life_add("dice_rolls", 1) >= 10: _unlock("dice_10")

## Покупка в Тёмном Магазинчике (life-счётчик уже увеличен dark_shop_service).
func on_dark_purchase() -> void:
	var dark: int = int(_life().get("dark_shop_purchases", 0))
	if dark >= 1: _unlock("dark_client")
	if dark >= 10: _unlock("dark_regular")
	if _curses_in_deck() >= 5: _unlock("curse_5")
	if _curses_in_deck() >= 10: _unlock("curse_10")

## Поручения с доски объявлений.
func _check_board() -> void:
	var qc: Dictionary = _game.quest_counters
	if int(qc.get("board_taken", 0)) >= 1 or int(_life().get("board_taken", 0)) >= 1:
		_unlock("board_1")
	if int(_life().get("board_done", 0)) >= 10:
		_unlock("board_10")

func on_board_taken() -> void:
	_life_add("board_taken", 1)
	_check_board()

func on_board_done() -> void:
	_life_add("board_done", 1)
	_check_board()

## Новый забег начат.
func on_run_start() -> void:
	var runs: int = int(_life().get("runs_started", 0)) + 1
	_life_add("runs_started", 1)
	if runs >= 10: _unlock("runs_10")
	if runs >= 50: _unlock("runs_50")

## Итог забега (life уже обновлён heritage.finish_run).
func on_run_end(outcome: String, _ending: String, life: Dictionary) -> void:
	if int(life.get("wins", 0)) >= 3: _unlock("win_3")
	if int(life.get("win_streak", 0)) >= 3: _unlock("streak_3")
	var races: Dictionary = life.get("races", {}) if life.get("races", {}) is Dictionary else {}
	var won_races := 0
	for r in races:
		var row = races[r]
		if row is Dictionary and int(row.get("wins", 0)) > 0:
			won_races += 1
	if won_races >= 5: _unlock("races_5")
	var all_seen := true
	for e in ALL_ENDINGS:
		if not _game.has_achievement("ending_" + e):
			all_seen = false
			break
	if all_seen: _unlock("endings_all")
	if int(life.get("gold_spent", 0)) >= 3000: _unlock("spender")
	if outcome == "win" and _curses_in_deck() == 0: _unlock("clean")

## Иконка достижения: новые медальоны V82 → V60 → общие групповые.
func emblem_path(achievement_id: String) -> String:
	var p82 := "res://assets/ui/v82/achievement_icons/achievement_%s.png" % achievement_id
	if ResourceLoader.exists(p82):
		return p82
	return ""
