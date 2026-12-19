extends "res://scripts/core/game_module_base.gd"

## V81 «Реликвии архетипов». Эффекты новых реликвий, у которых нет простого статического бонуса.
## Каждая реликвия делает одну свою вещь: стартовый яд, масло, урон за сброс, блок за пепел и т.д.
## Простые бонусы (макс. HP, шипы, крит, уклонение, яд/поджог с атаки) по-прежнему применяются
## в inventory_system._relic_static_apply().

func _has_eff(effect_name: String) -> bool:
	for relic_name in _game.relics:
		if _game.RELICS.has(relic_name) and str(_game.RELICS[relic_name].get("eff", "")) == effect_name:
			return true
	return false

func value(effect_name: String) -> int:
	return int(_game._relic_value(effect_name))

func _pos(offset: Vector2 = Vector2(-70, -260)) -> Vector2:
	if _game.player_visual != null and is_instance_valid(_game.player_visual):
		return _game.player_visual.position + offset
	return Vector2(_game.VW / 2.0, _game.VH / 2.0)

func _say(text: String, color: Color) -> void:
	if _game.player_visual != null and is_instance_valid(_game.player_visual):
		_game.float_text(_pos(), text, color)

## Реликвии, которые не должны выпадать в обычных наградах и обычном магазине.
func is_cursed_relic(relic_name: String) -> bool:
	return _game.RELICS.has(relic_name) and bool(_game.RELICS[relic_name].get("cursed", false))

func is_cursed_potion(potion_name: String) -> bool:
	return _game.POTION_DEFS.has(potion_name) and bool(_game.POTION_DEFS[potion_name].get("cursed", false))

## Пул реликвий для наград: только не проклятые и ещё не полученные.
func reward_relic_pool() -> Array:
	var pool: Array = []
	var hall_pool: Variant = _game._architecture_modules.get("hall")
	for relic_name in _game.RELICS:
		if relic_name in _game.relics: continue
		# Испытание: реликвии его архетипов всегда в игре, включая «проклятые» (например, у Скверны).
		var of_trial: bool = hall_pool != null and hall_pool.trial_owns_relic(str(relic_name))
		if is_cursed_relic(str(relic_name)) and not of_trial: continue
		if not hall_pool.relic_open(str(relic_name)): continue
		pool.append(str(relic_name))
	return pool

## Пул зелий для обычных наград (без проклятых).
func reward_potion_pool() -> Array:
	var pool: Array = []
	for potion_name in _game.POTION_DEFS.keys():
		if is_cursed_potion(str(potion_name)): continue
		pool.append(str(potion_name))
	return pool

## Перевод старых названий реликвий из сохранений.
func migrate_relic_names(saved: Array) -> Array:
	var out: Array = []
	for raw in saved:
		var relic_name := str(raw)
		if not _game.RELICS.has(relic_name) and _game.RELIC_RENAMES.has(relic_name):
			relic_name = str(_game.RELIC_RENAMES[relic_name])
		if _game.RELICS.has(relic_name) and not relic_name in out:
			out.append(relic_name)
	return out

# ---------------------------------------------------------------- начало боя

func on_battle_start() -> void:
	_game.set_meta("v81_ash_return_used", false)
	_game.set_meta("v81_discard_energy_turn", false)
	_game.set_meta("v81_opening_turn", true)
	var poison := value("battle_poison")
	var oil := value("battle_oil")
	for idx in _game.enemies.size():
		var e: Dictionary = _game.enemies[idx]
		if int(e.get("hp", 0)) <= 0: continue
		if poison > 0: e["poison"] = int(e.get("poison", 0)) + poison
		if oil > 0: e["oil"] = int(e.get("oil", 0)) + oil
		_game.enemies[idx] = e
	if poison > 0: _say("Чумной фонарь: яд %d всем" % poison, Color("8fe36a"))
	if oil > 0: _say("Масляная лампа: враги в масле", Color("d8b25a"))
	var curse_str := value("curse_strength")
	if curse_str > 0:
		var synergy = _game._architecture_modules.get("synergy")
		var curses: int = int(synergy.curse_count()) if synergy != null else 0
		var gain := mini(curse_str, curses)
		if gain > 0:
			_game.battle_strength += gain
			_say("Чёрный ковчег: +%d силы" % gain, Color("e6b8ff"))

# ---------------------------------------------------------------- начало хода

## Вызывается после добора карт в start_turn.
func on_turn_start() -> void:
	_game.set_meta("v81_discard_energy_turn", false)
	if bool(_game.get_meta("v81_opening_turn", false)):
		_game.set_meta("v81_opening_turn", false)
		var extra_energy := value("opening_energy")
		var extra_draw := value("opening_draw")
		if extra_energy > 0:
			_game.energy += extra_energy
			_say("Скипетр рассвета: +%d энергии" % extra_energy, Color("ffd88a"))
		if extra_draw > 0:
			_game.draw_cards(extra_draw)
	var curse_block := value("curse_block")
	if curse_block > 0:
		var in_hand := 0
		for card_name in _game.hand:
			var base := str(card_name).trim_suffix("+")
			if _game.CARDS.has(base) and bool(_game.CARDS[base].get("curse", false)):
				in_hand += 1
		if in_hand > 0:
			_game.player_block += curse_block * in_hand
			_say("Кровь Бездны: +%d блока" % (curse_block * in_hand), Color("c07ae8"))

# ---------------------------------------------------------------- атаки и убийства

## После каждого попадания атакой карты.
func on_attack_hit(enemy_index: int) -> void:
	var bleed := value("atk_bleed")
	if bleed <= 0: return
	if enemy_index < 0 or enemy_index >= _game.enemies.size(): return
	var e: Dictionary = _game.enemies[enemy_index]
	if int(e.get("hp", 0)) <= 0: return
	e["bleed"] = int(e.get("bleed", 0)) + bleed
	_game.enemies[enemy_index] = e

func on_enemy_killed(_enemy: Dictionary) -> void:
	var gain := value("kill_strength")
	if gain > 0:
		_game.battle_strength += gain
		_say("Рог берсерка: сила +%d" % gain, Color("ff9a5a"))

# ---------------------------------------------------------------- статусы

func poison_tick_bonus() -> int:
	return value("poison_aura")

func burn_tick_bonus() -> int:
	return value("burn_aura")

# ---------------------------------------------------------------- Страж

func guard_card_bonus() -> int:
	return value("guard_bonus")

## Сколько блока сохранить в конце хода (Печать бастиона).
func retained_block(current_block: int) -> int:
	var pct := value("block_retain_pct")
	if pct <= 0 or current_block <= 0: return 0
	return int(floor(float(current_block) * float(pct) / 100.0))

# ---------------------------------------------------------------- Пепел и сброс

## Вызывается при сожжении одной карты (card_name уже лежит в exhaust_pile).
func on_card_burned(card_name: String) -> void:
	var ash_block := value("ash_block")
	if ash_block > 0:
		_game.player_block += ash_block
	if _has_eff("ash_return") and not bool(_game.get_meta("v81_ash_return_used", false)):
		var info: Dictionary = _game.card_info(card_name)
		if bool(info.get("curse", false)) or bool(info.get("no_return", false)): return
		var idx: int = _game.exhaust_pile.rfind(card_name)
		if idx < 0: return
		_game.set_meta("v81_ash_return_used", true)
		_game.exhaust_pile.remove_at(idx)
		_game.hand.append(card_name)
		_say("Пепельное перо: «%s» вернулась" % card_name, Color("ffd88a"))

func on_card_discarded(_card_name: String) -> void:
	var dmg := value("discard_dmg")
	if dmg > 0:
		var alive: Array = _game._alive_enemies()
		if not alive.is_empty():
			var ti: int = _game.enemies.find(alive[randi() % alive.size()])
			if ti >= 0: _game.deal_damage_to(ti, dmg, true)
	if _has_eff("discard_energy") and not bool(_game.get_meta("v81_discard_energy_turn", false)):
		_game.set_meta("v81_discard_energy_turn", true)
		_game.energy += value("discard_energy")
		_say("Кость фокусника: +1 энергия", Color("cfe8ff"))

# ---------------------------------------------------------------- магазин и награды

func shop_price(base_price: int) -> int:
	var discount := clampi(value("shop_discount"), 0, 60)
	return maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))

## Проклятая монета: после победы над боссом в колоду добавляется проклятие.
func on_boss_defeated() -> void:
	if not _has_eff("cursed_coin"): return
	var pool: Array = _game._curse_card_pool()
	if pool.is_empty(): return
	var curse_name := str(pool[randi() % pool.size()])
	_game.deck.append(curse_name)
	_game._show_dialogue("Проклятая монета требует плату: в колоду добавлено «%s»" % curse_name, 3.0, Color("c07ae8"))

func victory_gold() -> int:
	return value("cursed_coin")
