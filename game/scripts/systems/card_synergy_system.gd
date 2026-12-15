extends "res://scripts/core/game_module_base.gd"

## V80 «Архетипы колоды». Один модуль — все новые механики:
##   • Масло + Поджог: «масло» на враге усиливает каждый тик поджога, «Вспышка» подрывает поджог разом.
##   • Яд: карты-катализаторы удваивают/повторяют тик яда, яд растёт от каждой атаки.
##   • Страж: урон от текущего блока, блок не сгорает между ходами, блок за каждую сыгранную защиту.
##   • Демон и проклятия: чем больше проклятий в колоде, тем сильнее карты Скверны и сама Руни-демон.
##   • Сожжение: карта уходит в «Пепел» до конца боя; карты сжигают другие, возвращают сожжённые и
##     дают бонус за каждое сожжение.
##   • Сброс: эффекты «Сбросьте N», бонусы за каждую сброшенную карту и карты «Отголосок»,
##     которые срабатывают, когда их сбрасывают.
## Все параметры — поля в CARDS (game_catalog_v55_3.gd). Модуль не хранит состояние: счётчики живут
## в мета-полях GameRoot, которые обнуляются в начале каждого боя (reset_battle).

const ARCHETYPES := {
	"fire": {"title": "Пламя и масло", "color": Color("ff8a3d"), "hint": "Поджог тикает каждый ход (по 4–6 стаков за карту). Масло: +3 к каждому тику. Подрыв мгновенно бьёт ×2 урона тика (улучшенный ×3)."},
	"poison": {"title": "Яды", "color": Color("6fcf4a"), "hint": "Яд бьёт в конце хода и убывает на 1. Катализаторы удваивают яд и вызывают внеочередной тик."},
	"guard": {"title": "Страж", "color": Color("63b9ff"), "hint": "Копи блок: карты Стража бьют уроном, равным блоку, а Бастион сохраняет блок между ходами."},
	"curse": {"title": "Скверна (демон)", "color": Color("b44ad8"), "hint": "Каждое проклятие в колоде усиливает карты Скверны. Демон получает силу и вампиризм за проклятия."},
	"burn": {"title": "Пепел (сожжение)", "color": Color("ffb347"), "hint": "Сожжённая карта уходит в Пепел до конца боя. Карты Пепла сильнее с каждой сожжённой картой."},
	"discard": {"title": "Отголоски (сброс)", "color": Color("9fc8e8"), "hint": "Сбрасывай карты эффектами. Отголоски срабатывают, когда их сбрасывают, а карты Сброса бьют за каждую сброшенную карту."},
	"blood": {"title": "Кровь", "color": Color("d8405e"), "hint": "Кровотечение бьёт врага каждый ход. Карты крови платят здоровьем за мощь и лечат за каждого кровоточащего врага."},
	"ice": {"title": "Лёд", "color": Color("8fd0ff"), "hint": "Поддержка для любой колоды: Иней даёт +25% ко ВСЕМУ урону по цели (атаки, яд, поджог). Заморозка лишает хода, «Термический шок» и «Ледяной яд» добавляют поджог и яд по Инею."},
	"strength": {"title": "Сила и комбо", "color": Color("ff9a5a"), "hint": "Сила усиливает каждую атаку. Многоударные карты получают бонус силы за каждый удар."},
	"dice": {"title": "Азарт (кости d6, d20, d100)", "color": Color("b57cff"), "hint": "Карты бросают d6, d20 или d100: результат даёт урон, блок, лечение или монеты. Перебросы, «Тяжёлая кость» и «звёздные» шестёрки делают броски надёжнее; дубли на двух костях дают бонус."},
	"gold": {"title": "Золото", "color": Color("f2c53d"), "hint": "Кошелёк — оружие: карты бьют и защищают сильнее за каждые 25 монет, а часть монет можно потратить прямо в бою ради мощного эффекта. Копите золото ранними картами и добивайте финишерами."},
}

## Расы, которые игра считает «демоническими»: на них работает пассив «Сердце Бездны».
const DEMON_RACES := ["Полудемон", "Драколич", "Павший ангел", "Теневой житель"]

# ---------------------------------------------------------------- счётчики боя

func _meta_int(key: String) -> int:
	return int(_game.get_meta(key, 0)) if _game.has_meta(key) else 0

func _meta_add(key: String, value: int) -> void:
	_game.set_meta(key, _meta_int(key) + value)

func reset_battle() -> void:
	for key in ["v80_burned_this_battle", "v80_discarded_this_battle", "v80_discarded_this_turn", "v80_guard_cards_this_turn", "v80_block_retain", "v82_battle_turn", "v82_self_damage_battle"]:
		_game.set_meta(key, 0)

func on_turn_start() -> void:
	_meta_add("v82_battle_turn", 1)
	_game.set_meta("v80_discarded_this_turn", 0)
	_game.set_meta("v80_guard_cards_this_turn", 0)

func burned_count() -> int:
	return _meta_int("v80_burned_this_battle")

func discarded_this_battle() -> int:
	return _meta_int("v80_discarded_this_battle")

func discarded_this_turn() -> int:
	return _meta_int("v80_discarded_this_turn")

## Проклятия во всех стопках боя (вне боя — во всей колоде).
func curse_count() -> int:
	var total := 0
	for pile in [_game.deck, _game.hand, _game.discard, _game.exhaust_pile]:
		for card_name in pile:
			var base: String = str(card_name).trim_suffix("+")
			if _game.CARDS.has(base) and bool(_game.CARDS[base].get("curse", false)):
				total += 1
	return total

func is_demon() -> bool:
	return str(_game.player_race) in DEMON_RACES or curse_count() >= 3

# ---------------------------------------------------------------- масштабирование карты

## Возвращает копию info, где числа уже учитывают проклятия, сожжения, сброс и блок.
## Используется и при розыгрыше, и при отрисовке карты (актуальные цифры на лице карты).
func scaled_info(info: Dictionary) -> Dictionary:
	var out: Dictionary = info.duplicate(true)
	var curses := curse_count()
	var burned := burned_count()
	var discarded := discarded_this_turn()
	var block_now := maxi(0, int(_game.player_block))
	if int(out.get("dmg_per_curse", 0)) > 0:
		out["dmg"] = int(out.get("dmg", 0)) + int(out["dmg_per_curse"]) * curses
	if int(out.get("block_per_curse", 0)) > 0:
		out["block"] = int(out.get("block", 0)) + int(out["block_per_curse"]) * curses
	if int(out.get("heal_per_curse", 0)) > 0:
		out["heal"] = int(out.get("heal", 0)) + int(out["heal_per_curse"]) * curses
	if int(out.get("dmg_per_burned", 0)) > 0:
		out["dmg"] = int(out.get("dmg", 0)) + int(out["dmg_per_burned"]) * burned
	if int(out.get("block_per_burned", 0)) > 0:
		out["block"] = int(out.get("block", 0)) + int(out["block_per_burned"]) * burned
	if int(out.get("dmg_per_discard", 0)) > 0:
		out["dmg"] = int(out.get("dmg", 0)) + int(out["dmg_per_discard"]) * discarded
	if float(out.get("dmg_from_block", 0.0)) > 0.0:
		out["dmg"] = int(out.get("dmg", 0)) + int(floor(float(block_now) * float(out["dmg_from_block"])))
	if int(out.get("cost_minus_per_discard", 0)) > 0 and discarded > 0:
		out["cost"] = maxi(0, int(out.get("cost", 0)) - discarded * int(out["cost_minus_per_discard"]))
	# V81: Кровь — урон за каждые 5 недостающих HP героя.
	if int(out.get("dmg_per_missing_hp", 0)) > 0:
		var missing := maxi(0, int(_game.player_max_hp) - int(_game.player_hp))
		out["dmg"] = int(out.get("dmg", 0)) + int(out["dmg_per_missing_hp"]) * int(missing / 5)
	# V81: Сила и комбо — урон за каждую единицу силы боя.
	if int(out.get("dmg_per_strength", 0)) > 0:
		out["dmg"] = int(out.get("dmg", 0)) + int(out["dmg_per_strength"]) * maxi(0, int(_game.battle_strength))
	# V82: Кровь — блок за собственноручно потерянное здоровье.
	if int(out.get("block_per_self_dmg", 0)) > 0:
		out["block"] = int(out.get("block", 0)) + int(self_damage_this_battle() / maxi(1, int(out["block_per_self_dmg"])))
	# V81: Лёд — блок за каждого замороженного врага.
	if int(out.get("block_per_frozen", 0)) > 0:
		out["block"] = int(out.get("block", 0)) + int(out["block_per_frozen"]) * frozen_count()
	return out

## V81: сколько живых врагов заморожено прямо сейчас.
func frozen_count() -> int:
	var n := 0
	if not ("enemies" in _game): return 0
	for foe in _game.enemies:
		if foe is Dictionary and int(foe.get("hp", 0)) > 0 and (int(foe.get("frozen", 0)) > 0 or int(foe.get("chill", 0)) > 0): n += 1
	return n

func bleeding_count() -> int:
	var n := 0
	if not ("enemies" in _game): return 0
	for foe in _game.enemies:
		if foe is Dictionary and int(foe.get("hp", 0)) > 0 and int(foe.get("bleed", 0)) > 0: n += 1
	return n

## Итоговый урон одного удара карты против текущей (или первой живой) цели — для лица карты.
## Повторяет формулу розыгрыша: сила боя + сила героя + снаряжение + реликвии + архетипы,
## удвоение урона, бонус первого удара и уязвимость цели. Крит не учитываем — он случайный.
func preview_damage(info: Dictionary) -> int:
	if not info.has("dmg"):
		return -1
	var s := scaled_info(info)
	var dmg: int = int(s.get("dmg", 0)) + int(_game.attack_bonus())
	if not bool(_game.first_attack_done):
		dmg += int(_game._relic_value("first_hit"))
	var risk := int(_game._relic_value("risk_dmg"))
	if risk > 0:
		dmg = int(float(dmg) * (1.0 + float(risk) / 100.0))
	if bool(_game.player_double_dmg):
		dmg *= 2
	var target = _preview_target()
	if target is Dictionary and not (target as Dictionary).is_empty():
		var t: Dictionary = target
		if int(info.get("scaling", 0)) > 0 and int(t.get("hp", 0)) < int(t.get("max_hp", 1)) / 2:
			dmg += int(info["scaling"])
		if int(info.get("dmg_vs_frozen", 0)) > 0 and (int(t.get("frozen", 0)) > 0 or int(t.get("chill", 0)) > 0):
			dmg += int(info["dmg_vs_frozen"])
		if int(t.get("vuln", 0)) > 0:
			dmg = int(ceil(float(dmg) * 1.5))
		if int(t.get("chill", 0)) > 0:
			dmg = int(ceil(float(dmg) * 1.25))
	return maxi(0, dmg)

## Итоговый блок карты (с учётом проклятий, сожжённых карт и пассивки «Клятва стража»).
func preview_block(info: Dictionary) -> int:
	if not info.has("block") and int(info.get("block_per_curse", 0)) <= 0 and int(info.get("block_per_burned", 0)) <= 0 and int(info.get("block_per_self_dmg", 0)) <= 0 and int(info.get("block_per_frozen", 0)) <= 0:
		return -1
	var s := scaled_info(info)
	var blk := int(s.get("block", 0))
	if blk > 0 and _game.has_meta("v80_guard_echo") and _game._card_synergy_class(info) == "Страж":
		blk += int(_game.get_meta("v80_guard_echo", 0))
	if blk > 0 and _game._card_synergy_class(info) == "Страж":
		var relic_fx = _game._architecture_modules.get("relic_fx")
		if relic_fx != null: blk += int(relic_fx.guard_card_bonus())
	return maxi(0, blk)

## Копия info для лица карты в руке: числа в тексте уже актуальные, изменённые выделены.
## Пример: «5 урона» при +3 силы и уязвимой цели → «[color=#8dff8d]12[/color] урона».
func live_card_info(info: Dictionary) -> Dictionary:
	var out: Dictionary = info.duplicate(true)
	if _game.enemies.is_empty():
		return out
	var text := str(out.get("desc", ""))
	var changed := false
	var base_dmg := int(info.get("dmg", -1))
	var live_dmg := preview_damage(info)
	if base_dmg >= 0 and live_dmg >= 0 and live_dmg != base_dmg:
		var rx := RegEx.new()
		rx.compile("(?<![0-9])(%d)(?=\\s*(?:урон|удар))" % base_dmg)
		var m := rx.search(text)
		if m == null:
			rx.compile("(?<![0-9])(%d)(?![0-9%%])" % base_dmg)
			m = rx.search(text)
		var tag: String = "[color=#8dff8d]%d[/color]" % live_dmg if live_dmg > base_dmg else "[color=#ff8d8d]%d[/color]" % live_dmg
		if m != null:
			text = text.substr(0, m.get_start(1)) + tag + text.substr(m.get_end(1))
		else:
			text = text + "\nСейчас: " + tag + " урона"
		changed = true
		out["live_dmg"] = live_dmg
	var base_blk := int(info.get("block", -1))
	var live_blk := preview_block(info)
	if base_blk >= 0 and live_blk >= 0 and live_blk != base_blk:
		var rxb := RegEx.new()
		rxb.compile("(?<![0-9])(%d)(?=\\s*блок)" % base_blk)
		var mb := rxb.search(text)
		var btag: String = "[color=#8dd6ff]%d[/color]" % live_blk
		if mb != null:
			text = text.substr(0, mb.get_start(1)) + btag + text.substr(mb.get_end(1))
		else:
			text = text + "\nСейчас: " + btag + " блока"
		changed = true
		out["live_block"] = live_blk
	if changed:
		out["desc_bbcode"] = text
	return out

func _preview_target() -> Variant:
	if not ("enemies" in _game):
		return {}
	var idx := -1
	if "locked_enemy_index" in _game:
		idx = int(_game.locked_enemy_index)
	if idx >= 0 and idx < _game.enemies.size() and int(_game.enemies[idx].get("hp", 0)) > 0:
		return _game.enemies[idx]
	for foe in _game.enemies:
		if foe is Dictionary and int(foe.get("hp", 0)) > 0:
			return foe
	return {}

# ---------------------------------------------------------------- розыгрыш

## Вызывается из play_card сразу после урона/статусов карты.
## targets — индексы врагов, по которым прошла карта (может быть пусто).
func apply_card_extras(info: Dictionary, targets: Array, played_card: String) -> void:
	var pos: Vector2 = _game.player_visual.position + Vector2(-60, -205)
	# --- V81: Кровь
	if int(info.get("bleed_mult", 0)) > 1:
		for idx in _targets_or_all(info, targets):
			var be: Dictionary = _game.enemies[idx]
			be["bleed"] = int(be.get("bleed", 0)) * int(info["bleed_mult"])
			_game.enemies[idx] = be
		_game.float_text(pos, "Кровотечение ×%d" % int(info["bleed_mult"]), Color("ff6a7e"))
	if int(info.get("heal_per_bleeding", 0)) > 0:
		var bleed_heal := mini(int(info["heal_per_bleeding"]) * bleeding_count(), int(_game.player_max_hp) - int(_game.player_hp))
		if bleed_heal > 0:
			_game.player_hp += bleed_heal
			_game.float_text(pos + Vector2(0, 24), "+%d HP" % bleed_heal, Color("8fe38f"))
	if int(info.get("bleed_burst", 0)) > 0:
		for idx in _targets_or_all(info, targets):
			var bb: Dictionary = _game.enemies[idx]
			var stacks := int(bb.get("bleed", 0))
			if stacks > 0 and int(bb.get("hp", 0)) > 0:
				_game.deal_damage_to(idx, stacks * int(info["bleed_burst"]), true)
	# --- V81: Лёд
	if int(info.get("shatter", 0)) > 0:
		for idx in _targets_or_all(info, targets):
			var fe: Dictionary = _game.enemies[idx]
			if (int(fe.get("frozen", 0)) > 0 or int(fe.get("chill", 0)) > 0) and int(fe.get("hp", 0)) > 0:
				_game.deal_damage_to(idx, int(info["shatter"]), true)
				_game.float_text(pos, "Раскол льда!", Color("bfe8ff"))
	if bool(info.get("freeze_all", false)):
		for idx in _game.enemies.size():
			if int(_game.enemies[idx].get("hp", 0)) > 0:
				_game._apply_freeze_to_enemy(idx)
	# --- Масло и поджог
	if int(info.get("oil", 0)) > 0:
		for idx in _targets_or_all(info, targets):
			var e: Dictionary = _game.enemies[idx]
			e["oil"] = int(e.get("oil", 0)) + int(info["oil"])
			_game.enemies[idx] = e
		_game.float_text(pos, "Масло +%d" % int(info["oil"]), Color("d8b25a"))
	if float(info.get("ignite_burst", 0.0)) > 0.0:
		for idx in _targets_or_all(info, targets):
			var e2: Dictionary = _game.enemies[idx]
			var burn := int(e2.get("burn", 0))
			if burn <= 0: continue
			# V85: подрыв = ПОЛНЫЙ тик поджога (поджог + масло×2 + ауры) × множитель (×2, улучшенный ×3).
			# Раньше считалось «поджог + масло» ×1 — меньше обычного тика, поэтому карта была бесполезна.
			var tick_now: int = burn_tick_damage(e2)
			var burst := int(ceil(float(tick_now) * float(info["ignite_burst"])))
			_game.deal_damage_to(idx, burst, true)
			_game.float_text(_game._enemy_text_pos(_game.enemies[idx], Vector2(-40, -150)), "Подрыв ×%s -%d" % [str(info["ignite_burst"]).trim_suffix(".0"), burst], Color("ffb347"))
			if not bool(info.get("keep_burn", false)):
				# Подрыв больше не стирает поджог целиком: половина углей тлеет дальше.
				var e3: Dictionary = _game.enemies[idx]
				e3["burn"] = int(floor(float(int(e3.get("burn", 0))) * 0.5))
				_game.enemies[idx] = e3
	if int(info.get("burn_mult", 0)) > 1:
		for idx in _targets_or_all(info, targets):
			var e4: Dictionary = _game.enemies[idx]
			if int(e4.get("burn", 0)) > 0:
				e4["burn"] = int(e4["burn"]) * int(info["burn_mult"])
				_game.enemies[idx] = e4
	# --- Яд
	if int(info.get("poison_mult", 0)) > 1:
		for idx in _targets_or_all(info, targets):
			var p: Dictionary = _game.enemies[idx]
			if int(p.get("poison", 0)) > 0:
				p["poison"] = int(p["poison"]) * int(info["poison_mult"])
				_game.enemies[idx] = p
	if int(info.get("poison_tick", 0)) > 0:
		for _i in int(info["poison_tick"]):
			for idx in _targets_or_all(info, targets):
				var pt: Dictionary = _game.enemies[idx]
				var amount := int(pt.get("poison", 0))
				if amount <= 0 or int(pt.get("hp", 0)) <= 0: continue
				_game.deal_damage_to(idx, amount, true)
				_game.float_text(_game._enemy_text_pos(_game.enemies[idx], Vector2(-40, -150)), "Яд -%d" % amount, Color("8fe36a"))
	if int(info.get("poison_spread", 0)) > 0:
		var best := 0
		for foe in _game.enemies:
			if foe is Dictionary and int(foe.get("hp", 0)) > 0:
				best = maxi(best, int(foe.get("poison", 0)))
		if best > 0:
			for idx2 in _game.enemies.size():
				var sp: Dictionary = _game.enemies[idx2]
				if int(sp.get("hp", 0)) <= 0: continue
				sp["poison"] = maxi(int(sp.get("poison", 0)), best)
				_game.enemies[idx2] = sp
	if int(info.get("poison_on_attack_bonus", 0)) > 0:
		_game.player_attack_poison += int(info["poison_on_attack_bonus"])
	# --- Страж
	if bool(info.get("retain_block", false)):
		_game.set_meta("v80_block_retain", 1)
		_game.float_text(pos, "Бастион: блок сохранится", Color("8fd0ff"))
	if int(info.get("block_mult", 0)) > 1:
		_game.player_block = int(_game.player_block) * int(info["block_mult"])
		_game.float_text(pos, "Блок ×%d" % int(info["block_mult"]), Color("8fd0ff"))
	if _game._card_synergy_class(info) == "Страж" and (info.has("block") or info.has("stone")):
		_meta_add("v80_guard_cards_this_turn", 1)
		var echo: int = int(_game.get_meta("v80_guard_echo", 0)) if _game.has_meta("v80_guard_echo") else 0
		if echo > 0:
			_game.player_block += echo
		var guard_fx = _game._architecture_modules.get("relic_fx")
		if guard_fx != null and info.has("block") and int(guard_fx.guard_card_bonus()) > 0:
			_game.player_block += int(guard_fx.guard_card_bonus())
	if int(info.get("guard_echo", 0)) > 0:
		_game.set_meta("v80_guard_echo", int(_game.get_meta("v80_guard_echo", 0)) + int(info["guard_echo"]))
	# --- Скверна
	if int(info.get("add_curse", 0)) > 0:
		var pool: Array = _game._curse_card_pool()
		if not pool.is_empty():
			for _c in int(info["add_curse"]):
				_game.discard.append(str(pool[randi() % pool.size()]))
			_game.float_text(pos, "+%d проклятие в колоду (навсегда)" % int(info["add_curse"]), Color("c07ae8"))
	if int(info.get("energy_per_curse", 0)) > 0:
		var gain := mini(4, int(curse_count() / maxi(1, int(info.get("curses_per_energy", 2)))) * int(info["energy_per_curse"]))
		if gain > 0:
			_game.energy += gain
			_game.float_text(pos, "+%d энергии (проклятия)" % gain, Color("e6b8ff"))
	if int(info.get("strength_per_curse", 0)) > 0:
		var str_gain: int = curse_count() * int(info["strength_per_curse"])
		if str_gain > 0:
			_game.battle_strength += str_gain
			_game.float_text(pos, "Сила +%d (проклятия)" % str_gain, Color("e6b8ff"))
	if bool(info.get("consume_curses", false)):
		var eaten := 0
		for i in range(_game.hand.size() - 1, -1, -1):
			var cn: String = str(_game.hand[i])
			if _game.CARDS.has(cn.trim_suffix("+")) and bool(_game.CARDS[cn.trim_suffix("+")].get("curse", false)):
				var bfx_c: Variant = _game._architecture_modules.get("card_burn_fx")
				if bfx_c != null: bfx_c.burn_card_visual(cn, i)
				_game.hand.remove_at(i)
				_game.exhaust_pile.append(cn)
				eaten += 1
		if eaten > 0:
			_on_cards_burned(eaten)
			_game.player_hp = mini(_game.player_max_hp, _game.player_hp + eaten * int(info.get("heal_per_eaten", 4)))
			_game.battle_strength += eaten * int(info.get("strength_per_eaten", 1))
			_game.float_text(pos, "Пожрано проклятий: %d" % eaten, Color("e6b8ff"))
	# --- Сожжение
	if int(info.get("burn_from_hand", 0)) > 0:
		_burn_from_hand(int(info["burn_from_hand"]), bool(info.get("burn_random", false)))
	if int(info.get("burn_top_deck", 0)) > 0:
		var n := mini(int(info["burn_top_deck"]), _game.deck.size())
		var bfx_d: Variant = _game._architecture_modules.get("card_burn_fx")
		for _b in n:
			var top_card = _game.deck.pop_back()
			_game.exhaust_pile.append(top_card)
			if bfx_d != null: bfx_d.burn_card_visual(str(top_card), -1)  # V92: горит над стопкой колоды
		if n > 0:
			_on_cards_burned(n)
			_game.float_text(pos, "Сожжено с колоды: %d" % n, Color("ffb347"))
	if int(info.get("return_burned", 0)) > 0:
		var back := 0
		for _r in int(info["return_burned"]):
			var pick := _pick_returnable()
			if pick < 0: break
			var returned := str(_game.exhaust_pile[pick])
			_game.exhaust_pile.remove_at(pick)
			_game.hand.append(returned)
			back += 1
		if back > 0:
			_game.float_text(pos, "Из пепла в руку: %d" % back, Color("ffd88a"))
			if bool(info.get("returned_free", false)):
				_game.next_card_free = true
	# --- Сброс
	if int(info.get("discard_random", 0)) > 0:
		var count := mini(int(info["discard_random"]), _game.hand.size())
		for _d in count:
			var di: int = randi() % int(_game.hand.size())
			var dropped := str(_game.hand[di])
			_game.hand.remove_at(di)
			_game.discard.append(dropped)
			on_card_discarded(dropped)
	if int(info.get("draw_from_discard", 0)) > 0:
		var pulled := 0
		for _p in int(info["draw_from_discard"]):
			if _game.discard.is_empty(): break
			var di2: int = randi() % int(_game.discard.size())
			_game.hand.append(_game.discard[di2])
			_game.discard.remove_at(di2)
			pulled += 1
		if pulled > 0:
			_game.float_text(pos, "Из сброса в руку: %d" % pulled, Color("cfe8ff"))
	if bool(info.get("shuffle_discard_now", false)):
		_game.deck.append_array(_game.discard)
		_game.discard.clear()
		_game.deck.shuffle()
		_game.float_text(pos, "Сброс перемешан в колоду", Color("cfe8ff"))

func _targets_or_all(info: Dictionary, targets: Array) -> Array:
	var out: Array = []
	if bool(info.get("multi", false)) or targets.is_empty():
		for i in _game.enemies.size():
			if int(_game.enemies[i].get("hp", 0)) > 0:
				out.append(i)
		if not bool(info.get("multi", false)) and not out.is_empty():
			return [out[0]]
		return out
	for t in targets:
		var ti := int(t)
		if ti >= 0 and ti < _game.enemies.size() and int(_game.enemies[ti].get("hp", 0)) > 0:
			out.append(ti)
	return out

func _pick_returnable() -> int:
	# Возвращаем самую ценную не-проклятую карту из пепла.
	var best := -1
	var best_cost := -1
	for i in _game.exhaust_pile.size():
		var cn: String = str(_game.exhaust_pile[i])
		var cinfo: Dictionary = _game.card_info(cn)
		if bool(cinfo.get("curse", false)): continue
		if bool(cinfo.get("no_return", false)): continue
		var c := int(cinfo.get("cost", 0))
		if c > best_cost:
			best_cost = c
			best = i
	return best

## Сжечь карты из руки. Если в руке есть проклятия — сначала горят они (так играет демон).
func _burn_from_hand(amount: int, random_pick: bool) -> void:
	var burned := 0
	for _i in amount:
		if _game.hand.is_empty(): break
		var pick := -1
		for i in _game.hand.size():
			var cn: String = str(_game.hand[i]).trim_suffix("+")
			if _game.CARDS.has(cn) and bool(_game.CARDS[cn].get("curse", false)):
				pick = i
				break
		if pick < 0:
			if random_pick:
				pick = randi() % _game.hand.size()
			else:
				# Самая слабая (дешёвая) карта руки — чтобы не сжечь ключевую.
				var low := 99
				for i2 in _game.hand.size():
					var c := int(_game.card_info(str(_game.hand[i2])).get("cost", 0))
					if c < low:
						low = c
						pick = i2
		if pick < 0: break
		var card_name := str(_game.hand[pick])
		var bfx_h: Variant = _game._architecture_modules.get("card_burn_fx")
		if bfx_h != null: bfx_h.burn_card_visual(card_name, pick)  # V92: горит на своём месте в руке
		_game.hand.remove_at(pick)
		_game.exhaust_pile.append(card_name)
		burned += 1
		on_card_burned(card_name)
	if burned > 0:
		_game.float_text(_game.player_visual.position + Vector2(-60, -225), "Сожжено: %d" % burned, Color("ffb347"))

## Любая карта, ушедшая в Пепел (сыгранная «Сжигается» или сожжённая эффектом).
func on_card_burned(card_name: String) -> void:
	_on_cards_burned(1)
	# V91: звук горения и вспышка у счётчика «Сожжено» для карт, сгоревших не из руки.
	var bfx: Variant = _game._architecture_modules.get("card_burn_fx")
	if bfx != null and not _game.hand.has(card_name):
		bfx.pile_flash()  # сам пропустит звук, если карту только что показали горящей
	var relic_fx = _game._architecture_modules.get("relic_fx")
	if relic_fx != null: relic_fx.on_card_burned(card_name)
	var cinfo: Dictionary = _game.card_info(card_name)
	# Карты «Пепельный след»: срабатывают, когда сгорают.
	if int(cinfo.get("on_burn_dmg", 0)) > 0:
		for i in _game.enemies.size():
			if int(_game.enemies[i].get("hp", 0)) > 0:
				_game.deal_damage_to(i, int(cinfo["on_burn_dmg"]), true)
	if int(cinfo.get("on_burn_energy", 0)) > 0:
		_game.energy += int(cinfo["on_burn_energy"])
	if int(cinfo.get("on_burn_draw", 0)) > 0:
		_game.draw_cards(int(cinfo["on_burn_draw"]))

func _on_cards_burned(n: int) -> void:
	_meta_add("v80_burned_this_battle", n)
	# Пассивы-«силы» Пепла (действуют до конца боя): блок и урон за каждое сожжение.
	var per_block: int = int(_game.get_meta("v80_ash_block", 0)) if _game.has_meta("v80_ash_block") else 0
	var per_dmg: int = int(_game.get_meta("v80_ash_dmg", 0)) if _game.has_meta("v80_ash_dmg") else 0
	var ash_str: int = _meta_int("v82_ash_strength")
	if ash_str > 0:
		_game.battle_strength += ash_str * n
	if per_block > 0:
		_game.player_block += per_block * n
	if per_dmg > 0:
		for i in _game.enemies.size():
			if int(_game.enemies[i].get("hp", 0)) > 0:
				_game.deal_damage_to(i, per_dmg * n, true)
	# Демон питается сгорающими проклятиями.
	if is_demon():
		_game.player_hp = mini(_game.player_max_hp, _game.player_hp + n)

## Любая карта, ушедшая в сброс НЕ розыгрышем (эффект «Сбросьте N»).
func on_card_discarded(card_name: String) -> void:
	_meta_add("v80_discarded_this_battle", 1)
	_meta_add("v80_discarded_this_turn", 1)
	var relic_fx = _game._architecture_modules.get("relic_fx")
	if relic_fx != null: relic_fx.on_card_discarded(card_name)
	var cinfo: Dictionary = _game.card_info(card_name)
	var pos: Vector2 = _game.player_visual.position + Vector2(-60, -230)
	# «Отголосок»: эффект при сбросе (как «Рефлекс»/«Тактик» в других рогаликах).
	if int(cinfo.get("on_discard_draw", 0)) > 0:
		_game.draw_cards(int(cinfo["on_discard_draw"]))
	if int(cinfo.get("on_discard_energy", 0)) > 0:
		_game.energy += int(cinfo["on_discard_energy"])
		_game.float_text(pos, "Отголосок: +%d энергии" % int(cinfo["on_discard_energy"]), Color("cfe8ff"))
	if int(cinfo.get("on_discard_dmg", 0)) > 0:
		var alive: Array = _game._alive_enemies()
		if not alive.is_empty():
			var ti: int = _game.enemies.find(alive[randi() % alive.size()])
			if ti >= 0:
				_game.deal_damage_to(ti, int(cinfo["on_discard_dmg"]) + int(_game.attack_bonus()), false)
	if int(cinfo.get("on_discard_block", 0)) > 0:
		_game.player_block += int(cinfo["on_discard_block"])
	if int(cinfo.get("on_discard_poison", 0)) > 0:
		for i in _game.enemies.size():
			var e: Dictionary = _game.enemies[i]
			if int(e.get("hp", 0)) > 0:
				e["poison"] = int(e.get("poison", 0)) + int(cinfo["on_discard_poison"])
				_game.enemies[i] = e
	# Силы «Отголосков», действующие до конца боя.
	var per_block: int = int(_game.get_meta("v80_discard_block", 0)) if _game.has_meta("v80_discard_block") else 0
	var per_dmg: int = int(_game.get_meta("v80_discard_dmg", 0)) if _game.has_meta("v80_discard_dmg") else 0
	if per_block > 0:
		_game.player_block += per_block
	if per_dmg > 0:
		var alive2: Array = _game._alive_enemies()
		if not alive2.is_empty():
			var ti2: int = _game.enemies.find(alive2[randi() % alive2.size()])
			if ti2 >= 0:
				_game.deal_damage_to(ti2, per_dmg, true)

## Боевые «силы» архетипов (кладутся картами-пассивами до конца боя).
func apply_power(info: Dictionary) -> void:
	if int(info.get("ash_block", 0)) > 0:
		_game.set_meta("v80_ash_block", int(_game.get_meta("v80_ash_block", 0)) + int(info["ash_block"]))
	if int(info.get("ash_dmg", 0)) > 0:
		_game.set_meta("v80_ash_dmg", int(_game.get_meta("v80_ash_dmg", 0)) + int(info["ash_dmg"]))
	if int(info.get("discard_block", 0)) > 0:
		_game.set_meta("v80_discard_block", int(_game.get_meta("v80_discard_block", 0)) + int(info["discard_block"]))
	if int(info.get("discard_dmg", 0)) > 0:
		_game.set_meta("v80_discard_dmg", int(_game.get_meta("v80_discard_dmg", 0)) + int(info["discard_dmg"]))
	if int(info.get("oil_aura", 0)) > 0:
		_game.set_meta("v80_oil_aura", int(_game.get_meta("v80_oil_aura", 0)) + int(info["oil_aura"]))
	if int(info.get("venom_aura", 0)) > 0:
		_game.set_meta("v80_venom_aura", int(_game.get_meta("v80_venom_aura", 0)) + int(info["venom_aura"]))
	# V82 Кровь: «силы» за потерю собственного здоровья.
	if int(info.get("pain_strength", 0)) > 0:
		_meta_add("v82_pain_strength", int(info["pain_strength"]))
	if int(info.get("pain_block", 0)) > 0:
		_meta_add("v82_pain_block", int(info["pain_block"]))
	if int(info.get("pain_dmg", 0)) > 0:
		_meta_add("v82_pain_dmg", int(info["pain_dmg"]))
	# V82 Скверна: каждое проклятие, попавшее в руку, даёт блок/урон всем.
	if int(info.get("curse_draw_block", 0)) > 0:
		_meta_add("v82_curse_draw_block", int(info["curse_draw_block"]))
	if int(info.get("curse_draw_dmg", 0)) > 0:
		_meta_add("v82_curse_draw_dmg", int(info["curse_draw_dmg"]))
	# V82 Пепел: каждое сожжение даёт силу.
	if int(info.get("ash_strength", 0)) > 0:
		_meta_add("v82_ash_strength", int(info["ash_strength"]))

func clear_powers() -> void:
	for key in ["v80_ash_block", "v80_ash_dmg", "v80_discard_block", "v80_discard_dmg", "v80_oil_aura", "v80_venom_aura", "v80_guard_echo", "v80_block_retain", "v82_pain_strength", "v82_pain_block", "v82_pain_dmg", "v82_curse_draw_block", "v82_curse_draw_dmg", "v82_ash_strength", "v82_self_damage_battle"]:
		_game.set_meta(key, 0)

# ---------------------------------------------------------------- тики конца хода

## Урон тика поджога с учётом масла. Масло тратится по 1 за тик.
func burn_tick_damage(e: Dictionary) -> int:
	var burn := int(e.get("burn", 0))
	if burn <= 0:
		return 0
	var oil := int(e.get("oil", 0))
	var aura: int = int(_game.get_meta("v80_oil_aura", 0)) if _game.has_meta("v80_oil_aura") else 0
	var relic_fx = _game._architecture_modules.get("relic_fx")
	if relic_fx != null: aura += int(relic_fx.burn_tick_bonus())
	# V85: масло +3 за заряд (было +2) — поджог-архетип раньше отставал от яда.
	return burn + oil * 3 + aura

func after_burn_tick(e: Dictionary) -> Dictionary:
	if int(e.get("oil", 0)) > 0:
		e["oil"] = int(e["oil"]) - 1
	return e

## Яд: «Ядовитая железа» добавляет урон каждому тику.
func poison_tick_damage(e: Dictionary) -> int:
	var poison := int(e.get("poison", 0))
	if poison <= 0:
		return 0
	var aura: int = int(_game.get_meta("v80_venom_aura", 0)) if _game.has_meta("v80_venom_aura") else 0
	var relic_fx = _game._architecture_modules.get("relic_fx")
	if relic_fx != null: aura += int(relic_fx.poison_tick_bonus())
	return poison + aura

## Блок между ходами: «Бастион» сохраняет его, демон — нет.
func block_to_keep() -> int:
	if _game.has_meta("v80_block_retain") and int(_game.get_meta("v80_block_retain", 0)) > 0:
		return int(_game.player_block)
	# V81: зелье «Броня гиганта» сохраняет блок на один ход.
	if _game.has_meta("v81_keep_block_once") and bool(_game.get_meta("v81_keep_block_once", false)):
		_game.set_meta("v81_keep_block_once", false)
		return int(_game.player_block)
	var relic_fx = _game._architecture_modules.get("relic_fx")
	if relic_fx != null:
		return int(relic_fx.retained_block(int(_game.player_block)))
	return 0

## Пассив демона в начале хода: проклятия становятся силой.
func demon_turn_bonus() -> void:
	if not is_demon():
		return
	var curses := curse_count()
	if curses <= 0:
		return
	# Каждые 2 проклятия — +1 сила (до +6) и +1 вампиризм на этот бой (до +3).
	var str_bonus := mini(6, int(curses / 2))
	if str_bonus > 0 and not _game.has_meta("v80_demon_applied"):
		_game.battle_strength += str_bonus
		_game.player_lifesteal += mini(3, int(curses / 3))
		_game.set_meta("v80_demon_applied", true)
		_game.float_text(_game.player_visual.position + Vector2(-70, -240), "Сердце Бездны: +%d силы" % str_bonus, Color("e6b8ff"))

func demon_battle_reset() -> void:
	if _game.has_meta("v80_demon_applied"):
		_game.remove_meta("v80_demon_applied")

## Снижение урона проклятий для демона: проклятия больше не отнимают HP/энергию, а дают ману.
func demon_curse_upkeep_factor() -> float:
	return 0.0 if is_demon() else 1.0

# ---------------------------------------------------------------- подсказки и подбор наград

func card_archetype(info: Dictionary) -> String:
	var tag := str(info.get("arch", ""))
	if tag != "":
		return tag
	if info.has("oil") or info.has("ignite_burst") or info.has("burn") or info.has("attack_burn") or info.has("burn_mult"):
		return "fire"
	if info.has("poison") or info.has("attack_poison") or info.has("poison_mult") or info.has("poison_tick"):
		return "poison"
	if info.has("dmg_from_block") or info.has("retain_block") or info.has("block_mult"):
		return "guard"
	if info.has("dmg_per_curse") or info.has("add_curse") or info.has("consume_curses"):
		return "curse"
	if info.has("burn_from_hand") or info.has("return_burned") or info.has("dmg_per_burned"):
		return "burn"
	if info.has("discard") or info.has("on_discard_draw") or info.has("dmg_per_discard") or info.has("discard_random"):
		return "discard"
	if info.has("bleed") or info.has("bleed_mult") or info.has("heal_per_bleeding") or info.has("dmg_per_missing_hp"):
		return "blood"
	if info.has("stun") or info.has("shatter") or info.has("freeze_all") or info.has("freeze") or info.has("freeze_chance") or info.has("dmg_vs_frozen") or info.has("block_per_frozen"):
		return "ice"
	if info.has("strength") or info.has("dmg_per_strength"):
		return "strength"
	return ""

## Самый частый архетип в колоде — награды чаще предлагают его карты.
func dominant_archetype() -> String:
	var counts := {}
	for pile in [_game.deck, _game.hand, _game.discard, _game.exhaust_pile]:
		for card_name in pile:
			var a := card_archetype(_game.card_info(str(card_name)))
			if a == "": continue
			counts[a] = int(counts.get(a, 0)) + 1
	var best := ""
	var best_n := 1
	for k in counts.keys():
		if int(counts[k]) > best_n:
			best_n = int(counts[k])
			best = str(k)
	if best == "" and is_demon():
		return "curse"
	return best

## Строка-описание архетипа для подсказки карты.
func archetype_hint(info: Dictionary) -> String:
	var a := card_archetype(info)
	if a == "" or not ARCHETYPES.has(a):
		return ""
	return "Архетип «%s»: %s" % [str(ARCHETYPES[a]["title"]), str(ARCHETYPES[a]["hint"])]

# ---------------------------------------------------------------- V82: плата кровью

## Сколько HP герой сам себе снял в этом бою (картами, пактами, проклятиями).
## Номер хода игрока в текущем бою (0 — первый ход).
func battle_turn() -> int:
	return _meta_int("v82_battle_turn")

func self_damage_this_battle() -> int:
	return _meta_int("v82_self_damage_battle")

## Вызывается при ЛЮБОЙ потере HP по воле героя или от собственных проклятий.
## Срабатывают «силы» Крови: Багровый обет, Шрамы ярости, Мученический щит.
func on_self_damage(amount: int) -> void:
	if amount <= 0:
		return
	_meta_add("v82_self_damage_battle", amount)
	_game.quest_counters["self_damage"] = int(_game.quest_counters.get("self_damage", 0)) + amount
	var pos: Vector2 = _game.player_visual.position + Vector2(-60, -205) if _game.player_visual != null else Vector2(400, 400)
	var st: int = _meta_int("v82_pain_strength")
	if st > 0:
		_game.battle_strength += st
		_game.float_text(pos, "Багровый обет: сила +%d" % st, Color("ff6a7a"))
	var bl: int = _meta_int("v82_pain_block")
	if bl > 0:
		_game.player_block += bl
	var dm: int = _meta_int("v82_pain_dmg")
	if dm > 0:
		for i in _game.enemies.size():
			if int(_game.enemies[i].get("hp", 0)) > 0:
				_game.deal_damage_to(i, dm, true)
	var qc: Dictionary = _game.quest_counters
	qc["self_damage"] = int(qc.get("self_damage", 0)) + amount

## Скверна: проклятие пришло в руку.
func on_curse_drawn() -> void:
	var bl: int = _meta_int("v82_curse_draw_block")
	if bl > 0:
		_game.player_block += bl
	var dm: int = _meta_int("v82_curse_draw_dmg")
	if dm > 0:
		for i in _game.enemies.size():
			if int(_game.enemies[i].get("hp", 0)) > 0:
				_game.deal_damage_to(i, dm, true)
	if bl > 0 or dm > 0:
		var pos: Vector2 = _game.player_visual.position + Vector2(-60, -190) if _game.player_visual != null else Vector2(400, 400)
		_game.float_text(pos, "Скверна откликается", Color("c07ae8"))

## Плата здоровьем внутри эффектов карт: «hp_cost», «self_damage», «blood_pact».
func pay_hp(amount: int) -> void:
	if amount <= 0:
		return
	_game.player_hp = maxi(1, int(_game.player_hp) - amount)
	on_self_damage(amount)
