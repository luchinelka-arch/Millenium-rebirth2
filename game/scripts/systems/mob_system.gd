extends RefCounted

## Механики мобов V66 + V67: роли (танк/лекарь/вор), способности, готовые связки, стадии боссов и анимации.
## Данные лежат в scripts/data/mob_data.gd. Бой (combat_system.gd) вызывает этот модуль в нескольких точках.

const MobData = preload("res://scripts/data/mob_data.gd")
const MAX_TOTAL := 7
const MAX_ALIVE := 5

var _game: Variant = null
var _state: Dictionary = {}
var _last_pack_id: String = ""
var _pending_rebuild: bool = false
var _pending_block: Array = []

## «Страж пустоты»: порог поглощения (доля макс. HP) и доля урона сверх порога, которая всё же проходит.
const VOID_CAP_THRESHOLD_PCT := 0.15
const VOID_CAP_EXCESS_PASS := 0.4

func configure(game: Variant) -> void:
	_game = game
	_state = {"entangle": 0}

func reset_battle() -> void:
	_state = {"entangle": 0}
	_pending_block = []
	_pending_rebuild = false

# ───────────────────────── Справочные функции ─────────────────────────

func ability_of(nm: String) -> String:
	if MobData.MOBS.has(nm):
		return str(MobData.MOBS[nm].get("abil", "none"))
	if MobData.LEGACY.has(nm):
		return str(MobData.LEGACY[nm].get("abil", "none"))
	return "none"

## V68: точная высота моба на экране в пикселях; 0 — не задана (тогда работает старый размер small/medium/large).
func height_of(nm: String) -> float:
	return float(MobData.HEIGHTS.get(nm, 0))

func size_of(nm: String) -> String:
	return str(MobData.SIZES.get(nm, ""))

func role_of(nm: String) -> String:
	if MobData.MOBS.has(nm):
		return str(MobData.MOBS[nm].get("role", "dd"))
	return "dd"

func desc_of(nm: String) -> String:
	if MobData.MOBS.has(nm):
		return str(MobData.MOBS[nm].get("desc", ""))
	if MobData.LEGACY.has(nm):
		return str(MobData.LEGACY[nm].get("desc", ""))
	return ""

## Описание моба для _make_enemy_from_name. Пустой словарь — это не новый моб.
func def_for(nm: String) -> Dictionary:
	if not MobData.MOBS.has(nm):
		return {}
	var m: Dictionary = MobData.MOBS[nm]
	return {"name": nm, "hp": int(m["hp"]), "dmg": int(m["dmg"]), "style": str(m["style"]), "map": str(m["map"])}

## Добавляет к только что созданному врагу его роль и способность.
func decorate(enemy: Dictionary, nm: String) -> void:
	var abil: String = ability_of(nm)
	enemy["role"] = role_of(nm)
	enemy["abil"] = abil
	enemy["mob_act"] = ""
	enemy["mob_post"] = ""
	enemy["mob_text"] = ""
	enemy["mob_dead"] = false
	enemy["twin"] = ""
	enemy["split_name"] = ""
	enemy["split_count"] = 0
	if MobData.MOBS.has(nm):
		var info: Dictionary = MobData.MOBS[nm]
		enemy["twin"] = str(info.get("twin", ""))
		enemy["split_name"] = str(info.get("split_name", ""))
		enemy["split_count"] = int(info.get("split_count", 0))
	if abil == "bomb":
		enemy["bomb_timer"] = 3
	if abil == "hatch":
		enemy["hatch_in"] = 2
	if abil == "mirror":
		enemy["mirror_left"] = 5

func role_tag(e: Dictionary) -> String:
	match str(e.get("role", "dd")):
		"tank": return "Танк "
		"healer": return "Лекарь "
		"thief": return "Вор "
	return ""

func effect_parts(e: Dictionary) -> Array:
	var parts: Array = []
	if int(e.get("hp", 0)) <= 0:
		return parts
	if str(e.get("role", "")) == "tank":
		parts.append("ПРОВОКАЦИЯ: пока жив — карты бьют только его")
	var nm: String = str(e.get("original_name", ""))
	var d: String = desc_of(nm)
	if d != "":
		parts.append("ЧЕРТА: " + d)
	if bool(e.get("is_boss", false)) and int(e.get("phase", 0)) > 0:
		parts.append("ФАЗА %d" % (int(e.get("phase", 0)) + 1))
	if int(e.get("stolen_gold", 0)) > 0:
		parts.append("УКРАДЕНО ЗОЛОТА: %d" % int(e.get("stolen_gold", 0)))
	return parts

func intent_text(e: Dictionary) -> String:
	if int(e.get("hp", 0)) <= 0:
		return ""
	var txt: String = str(e.get("mob_text", ""))
	if txt == "":
		return ""
	return txt.replace("{n}", str(int(e.get("next", 0))))

func has_intent_text(e: Dictionary) -> bool:
	return str(e.get("mob_text", "")) != ""

func tooltip_extra(e: Dictionary) -> String:
	var lines: Array = []
	if str(e.get("role", "")) == "tank":
		lines.append("ТАНК: пока жив, карты бьют только его")
	elif str(e.get("role", "")) == "healer":
		lines.append("ЛЕКАРЬ: убейте его раньше остальных")
	var d: String = desc_of(str(e.get("original_name", "")))
	if d != "":
		lines.append(d)
	if lines.is_empty():
		return ""
	return "\n" + "\n".join(lines)

# ───────────────────────── Танк-провокация ─────────────────────────

func taunt_index() -> int:
	if _game == null:
		return -1
	for i in _game.enemies.size():
		var e: Dictionary = _game.enemies[i]
		if int(e.get("hp", 0)) > 0 and str(e.get("role", "")) == "tank":
			return i
	return -1

func taunt_notice(idx: int) -> void:
	if idx < 0 or idx >= _game.enemies.size():
		return
	var e: Dictionary = _game.enemies[idx]
	_game.float_text(_game._enemy_text_pos(e, Vector2(-60, -175)), "Танк прикрывает пачку!", Color(0.95, 0.8, 0.45))

# ───────────────────────── Готовые связки ─────────────────────────

func pick_pack() -> Array:
	var b: int = int(_game.biome_index())
	var options: Array = []
	if MobData.PACKS.has(b):
		for p in MobData.PACKS[b]:
			options.append(p)
	# V67: никакой «местной фауны» и одиночек из старого каталога — только готовые связки из mob_data.gd.
	if options.is_empty():
		return []
	var pool: Array = []
	for p2 in options:
		if str(p2["id"]) != _last_pack_id:
			pool.append(p2)
	if pool.is_empty():
		pool = options
	var chosen: Dictionary = pool[randi() % pool.size()]
	_last_pack_id = str(chosen["id"])
	var names: Array = []
	for n in chosen["mobs"]:
		names.append(str(n))
	# На первом этаже биома не вываливаем сразу тройку: берём первого (обычно танк) и последнего (боец).
	if int(_game.floor_in_biome()) <= 1 and names.size() > 2:
		names = [names[0], names[names.size() - 1]]
	return names

# ───────────────────────── Планирование хода врагов ─────────────────────────

func _elite_override(e: Dictionary) -> bool:
	return bool(e.get("intent_elite_ambush", false)) or bool(e.get("intent_elite_weak", false)) or bool(e.get("intent_elite_poison", false))

func _set_act(e: Dictionary, act: String, text: String) -> void:
	e["mob_act"] = act
	e["mob_text"] = text
	e["next"] = 0
	e["intent_block"] = false
	e["intent_heal"] = false

func _wounded_ally(e: Dictionary) -> int:
	var best: int = -1
	var best_ratio: float = 0.85
	for i in _game.enemies.size():
		var a: Dictionary = _game.enemies[i]
		if int(a.get("hp", 0)) <= 0:
			continue
		var ratio: float = float(a.get("hp", 0)) / maxf(1.0, float(a.get("max_hp", 1)))
		if ratio < best_ratio:
			best_ratio = ratio
			best = i
	return best

func _dead_ally() -> int:
	if _game._alive_enemies().size() >= MAX_ALIVE:
		return -1
	for i in _game.enemies.size():
		var a: Dictionary = _game.enemies[i]
		if int(a.get("hp", 0)) > 0:
			continue
		if bool(a.get("fled", false)) or bool(a.get("is_boss", false)) or bool(a.get("no_res", false)):
			continue
		if str(a.get("abil", "")) == "bomb":
			continue
		return i
	return -1

func _heal_amount(target: Dictionary) -> int:
	return maxi(6, int(float(target.get("max_hp", 10)) * 0.3))

func _check_frenzy(e: Dictionary) -> void:
	if str(e.get("abil", "")) != "frenzy" or bool(e.get("frenzied", false)) or int(e.get("hp", 0)) <= 0:
		return
	if int(e.get("hp", 0)) * 2 <= int(e.get("max_hp", 1)):
		e["frenzied"] = true
		e["dmg"] = int(e.get("dmg", 1)) + 4
		if int(e.get("next", 0)) > 0:
			e["next"] = int(e["next"]) + 4
		_text_at(e, "ЯРОСТЬ! +4", Color(1.0, 0.45, 0.4))

## Прямой урон героя мимо блока. Возвращает нанесённый урон.
func _direct_hit(amount: int, lethal: bool = true) -> int:
	var dmg: int = amount
	if int(_game.player_damage_cap) > 0:
		dmg = mini(dmg, int(_game.player_damage_cap))
	if int(_game.player_vuln) > 0:
		dmg = int(dmg * 1.5)
	if dmg <= 0:
		return 0
	if lethal:
		_game.player_hp -= dmg
	else:
		_game.player_hp = maxi(1, int(_game.player_hp) - dmg)
	_game.total_floor_damage += dmg
	_game.floor_no_damage = false
	_game.play_sfx(_game.sfx_hurt)
	_game.flash(_game.player_visual, -1.0, false)
	_game.shake(8.0)
	_game.float_text(_game.player_visual.position + Vector2(-50, -150), "-%d" % dmg, Color(1, 0.4, 0.4))
	return dmg

## Вызывается в конце start_turn: враги уже получили обычные намерения, здесь накладываем особые.
func plan_all() -> void:
	if _game == null:
		return
	var fl: int = int(_game.floor_in_biome())
	var bi: int = int(_game.biome_index())
	var banners: int = 0
	for e0 in _game.enemies:
		if int(e0.get("hp", 0)) > 0 and str(e0.get("abil", "")) == "rally":
			banners += 1
	for es in _game.enemies:
		if int(es.get("hp", 0)) > 0:
			es["hp_snap"] = int(es.get("hp", 0))
			es["dodge_ready"] = true
	for idx in _game.enemies.size():
		var e: Dictionary = _game.enemies[idx]
		if int(e.get("hp", 0)) <= 0:
			continue
		e["mob_act"] = ""
		e["mob_post"] = ""
		e["mob_text"] = ""
		_check_frenzy(e)
		if _elite_override(e):
			continue
		var abil: String = str(e.get("abil", "none"))
		var et: int = int(e.get("turn", 0))
		var dmg: int = int(e.get("dmg", 0))
		match abil:
			"shield_ally":
				if et % 2 == 0:
					_set_act(e, "shield", "прикрывает союзников: блок +%d" % (6 + fl))
					e["intent_block"] = true
					e["block_intent_amount"] = 6 + fl
			"bulwark":
				if et % 2 == 0:
					_set_act(e, "bulwark", "копит броню: себе +%d, союзникам +4" % (8 + fl + bi))
					e["intent_block"] = true
					e["block_intent_amount"] = 8 + fl + bi
			"heal_ally", "spore_heal", "gem_heal":
				if et % 2 == 0 and _wounded_ally(e) >= 0:
					_set_act(e, "heal", "лечит раненого союзника")
					e["intent_heal"] = true
			"resurrect":
				if not bool(e.get("res_used", false)) and et % 3 == 0 and _dead_ally() >= 0:
					_set_act(e, "resurrect", "воскрешает павшего союзника")
					e["intent_heal"] = true
				elif et % 2 == 0 and _wounded_ally(e) >= 0:
					_set_act(e, "heal", "лечит раненого союзника")
					e["intent_heal"] = true
			"entangle":
				if et % 3 == 0:
					_set_act(e, "entangle", "цепи: −1 энергия герою")
			"weaken_whip":
				if et % 2 == 0 and int(e.get("next", 0)) > 0:
					e["mob_post"] = "weak2"
					e["mob_text"] = "хлыст: атака {n} + слабость"
			"venom_bite":
				if et % 2 == 0 and int(e.get("next", 0)) > 0:
					e["mob_post"] = "poison3"
					e["mob_text"] = "ядовитый укус: {n} урона + яд 3"
			"heavy_swing":
				if et % 3 == 0 and int(e.get("next", 0)) > 0:
					e["next"] = dmg * 2
					e["mob_post"] = "weak3"
					e["mob_text"] = "сокрушительный удар: {n} урона + слабость"
			"charge_blast":
				var phase: int = et % 3
				if phase == 2:
					_set_act(e, "charge", "копит заряд — на следующем ходу залп")
				elif phase == 0 and int(e.get("next", 0)) > 0:
					e["next"] = int(ceil(float(dmg) * 2.5))
					e["mob_text"] = "ЗАЛП: {n} урона"
			"steal_gold":
				if int(e.get("stolen_gold", 0)) > 0:
					if int(e.get("flee_in", 0)) <= 1:
						_set_act(e, "flee", "СБЕГАЕТ с вашим золотом!")
					else:
						_set_act(e, "thief_wait", "готовится бежать с золотом!")
						e["intent_block"] = true
						e["block_intent_amount"] = 6
				elif int(_game.gold) > 0:
					_set_act(e, "steal", "крадёт золото")
			"totem":
				_set_act(e, "totem", "ледяной покров: блок союзникам, слабость")
			"puppets":
				if et % 3 == 0 and int(e.get("puppets", 0)) < 2 and _game.enemies.size() < MAX_TOTAL and _game._alive_enemies().size() < MAX_ALIVE:
					_set_act(e, "puppet", "собирает марионетку")
			"glass_cannon":
				if int(e.get("next", 0)) > 0:
					e["next"] = int(ceil(float(dmg) * 1.7))
					e["mob_text"] = "рывок: {n} урона"
			"bomb":
				var timer: int = int(e.get("bomb_timer", 3))
				if timer <= 1:
					_set_act(e, "explode", "ВЗРЫВ: %d урона героя!" % (dmg * 3))
				elif int(e.get("next", 0)) > 0:
					e["mob_text"] = "тикает: взрыв через %d х. · атака {n}" % timer
			"pack_hunter":
				if int(e.get("next", 0)) > 0:
					var mates: int = 0
					for j in _game.enemies.size():
						if j == idx:
							continue
						var o: Dictionary = _game.enemies[j]
						if int(o.get("hp", 0)) > 0 and str(o.get("abil", "")) == "pack_hunter":
							mates += 1
					if mates > 0:
						e["next"] = int(e["next"]) + mates
						e["mob_text"] = "стая: атака {n} (+%d)" % mates
			# ───── V67 ─────
			"candle":
				if et % 2 == 0 and int(e.get("next", 0)) > 0:
					e["mob_post"] = "burn2"
					e["mob_text"] = "горящая свеча: {n} урона + ожог 2"
			"vampire":
				if int(e.get("next", 0)) > 0:
					e["mob_text"] = "кусает и лечится: {n} урона"
			"cap_spores":
				if et % 2 == 0:
					_set_act(e, "spores", "споры: яд 2 герою, союзники лечатся")
			"bounce":
				if bool(e.get("stunned", false)):
					_set_act(e, "rest", "оглушена: по ней бьют на 50% сильнее")
				elif et % 2 == 0 and int(e.get("next", 0)) > 0:
					e["next"] = dmg * 2
					e["mob_post"] = "stun"
					e["mob_text"] = "прыжок: {n} урона, потом оглушена"
			"web_snare":
				if et % 2 == 0 and int(e.get("next", 0)) > 0:
					e["mob_post"] = "web"
					e["mob_text"] = "паутина: {n} урона + слабость и уязвимость"
			"crossbow":
				if et % 2 == 0:
					_set_act(e, "bolt", "бронебойный болт: %d урона МИМО блока" % (dmg + 2))
			"quills":
				e["mob_text"] = "ледяные иглы: удар по нему ранит героя · атака {n}" if int(e.get("next", 0)) > 0 else ""
			"brood":
				if et % 3 == 0 and int(e.get("brood", 0)) < 2 and _game.enemies.size() < MAX_TOTAL and _game._alive_enemies().size() < MAX_ALIVE:
					_set_act(e, "brood", "откладывает кладку: Паучьи яйца")
			"hatch":
				if int(e.get("hatch_in", 2)) <= 1:
					_set_act(e, "hatch", "ВЫЛУПЛЯЕТСЯ: Паучонок!")
				else:
					_set_act(e, "hatch_wait", "вылупится через %d х. — разбейте кладку" % int(e.get("hatch_in", 2)))
			"grow":
				if int(e.get("next", 0)) > 0:
					var grown: int = mini(maxi(0, et - 1), 4)
					e["next"] = int(e["next"]) + grown
					e["mob_text"] = "растёт: атака {n}"
			"frenzy":
				if bool(e.get("frenzied", false)) and int(e.get("next", 0)) > 0:
					e["mob_post"] = "weak2"
					e["mob_text"] = "ЯРОСТЬ: {n} урона + слабость"
			"anvil":
				if et % 3 == 0 and int(e.get("next", 0)) > 0:
					e["next"] = dmg * 2
					e["mob_post"] = "burn3"
					e["mob_text"] = "молот по наковальне: {n} урона + ожог 3"
			"slag_armor":
				if int(e.get("next", 0)) > 0:
					e["mob_text"] = "остывающий шлак: атака {n}, потом +4 блока"
			"armor_melt":
				if et % 2 == 0:
					_set_act(e, "melt", "кислота: смывает весь блок и бьёт на %d" % (dmg + 1))
			"alarm":
				if et % 2 == 0 and int(e.get("alarms", 0)) < 3:
					_set_act(e, "alarm", "НАБАТ: союзникам +4 блока и +1 к урону")
			"burrow":
				if et % 2 == 1:
					e["burrowed"] = true
					_set_act(e, "dig", "зарыт: неуязвим, дальше вылезет и ударит ×2")
				else:
					e["burrowed"] = false
					if int(e.get("next", 0)) > 0:
						e["next"] = dmg * 2
						e["mob_text"] = "вылезает: {n} урона"
			"poison_dart":
				if int(e.get("next", 0)) > 0:
					e["mob_post"] = "poison1"
					if int(_game.player_poison) > 0:
						e["next"] = int(e["next"]) + 2
						e["mob_text"] = "дротик по отравленному: {n} урона (+2) и яд 1"
					else:
						e["mob_text"] = "ядовитый дротик: {n} урона + яд 1"
			"regrow":
				if int(e.get("next", 0)) > 0:
					e["mob_text"] = "корни: лечит себя на 4 · атака {n}"
			"double_strike":
				if et % 2 == 0:
					_set_act(e, "double", "двойной удар: 2 × %d" % dmg)
			"execute":
				if int(e.get("next", 0)) > 0:
					if int(_game.player_hp) * 100 < int(_game.player_max_hp) * 40:
						e["next"] = int(e["next"]) * 2
						e["mob_text"] = "КАЗНЬ: герой ранен — {n} урона!"
					else:
						e["mob_text"] = "казнь добивает раненых (<40% HP) · атака {n}"
			"martyr":
				if int(e.get("next", 0)) > 0:
					e["mob_text"] = "бочки с порохом: взорвётся при смерти · атака {n}"
			"holy_guard":
				if et % 2 == 0:
					_set_act(e, "guard_ally", "прикрывает раненого: ему блок +8, себе +4")
					e["intent_block"] = true
					e["block_intent_amount"] = 4
			"incense":
				if et % 2 == 0 and _wounded_ally(e) >= 0:
					_set_act(e, "incense", "кадит: лечит ВСЕХ союзников")
					e["intent_heal"] = true
			"light_spear":
				if et % 2 == 0:
					_set_act(e, "spear", "копьё света: срезает ½ блока, урон %d" % (dmg + 2))
			"mirror":
				if int(e.get("mirror_left", 0)) > 0 and int(e.get("next", 0)) > 0:
					e["mob_text"] = "зеркало отражает удары (%d) · атака {n}" % int(e.get("mirror_left", 0))
			"rewind_ally":
				if et % 3 == 0:
					_set_act(e, "rewind_ally", "ОТКАТ: союзники вернут здоровье, потерянное в этот ход")
			"afterimage":
				if int(e.get("next", 0)) > 0:
					e["mob_text"] = "эхо: каждый 2-й удар по нему мимо · атака {n}"
			"soul_feast":
				if int(e.get("next", 0)) > 0:
					e["mob_text"] = "падальщик: питается смертями · атака {n}"
			"doom":
				if et % 3 == 0:
					_set_act(e, "doom", "МЕТКА РОКА: уязвимость 2 и слабость 2")
	# Знамя: пока знаменосец жив, все союзники бьют сильнее.
	if banners > 0:
		for e2 in _game.enemies:
			if int(e2.get("hp", 0)) > 0 and int(e2.get("next", 0)) > 0:
				e2["next"] = int(e2["next"]) + 2 * banners
				if str(e2.get("mob_text", "")) == "":
					e2["mob_text"] = "под знаменем: атака {n}"

## Игрок начинает ход: применяем то, что на него повесили враги в прошлом ходу.
func apply_player_start() -> void:
	var ent: int = int(_state.get("entangle", 0))
	if ent > 0:
		_state["entangle"] = 0
		_game.energy = maxi(0, int(_game.energy) - ent)
		_game.float_text(_game.player_visual.position + Vector2(-50, -170), "Опутан цепями: −%d энергии" % ent, Color(0.75, 0.75, 0.85))

# ───────────────────────── Ход моба ─────────────────────────

## Блок союзникам выдаём после хода всех врагов: иначе атака следующего врага его бы обнулила.
func _give_block(target: Dictionary, amount: int) -> void:
	_pending_block.append({"t": target, "a": int(float(amount) * NetSession.block_mult())})

func finish_enemy_phase() -> void:
	for item in _pending_block:
		var tgt: Dictionary = item["t"]
		if int(tgt.get("hp", 0)) > 0:
			tgt["block"] = int(tgt.get("block", 0)) + int(item["a"])
	_pending_block = []

func _flash(e: Dictionary) -> void:
	var v = e.get("visual")
	if v is Node2D and is_instance_valid(v):
		_game.flash(v, 1.0)

func _text_at(e: Dictionary, text: String, col: Color) -> void:
	_game.float_text(_game._enemy_text_pos(e, Vector2(-60, -150)), text, col)

func _hit_player(amount: int) -> int:
	var absorbed: int = mini(int(_game.player_block), amount)
	var dmg: int = maxi(0, amount - int(_game.player_block))
	_game.player_block = maxi(0, int(_game.player_block) - absorbed)
	if int(_game.player_damage_cap) > 0:
		dmg = mini(dmg, int(_game.player_damage_cap))
	if int(_game.player_vuln) > 0:
		dmg = int(dmg * 1.5)
	if dmg > 0:
		_game.player_hp -= dmg
		_game.total_floor_damage += dmg
		_game._architecture_modules["heritage"].stat("dmg_taken", dmg)
		_game.floor_no_damage = false
		_game.play_sfx(_game.sfx_hurt)
		_game._set_runi_animation("hurt")
		_game.flash(_game.player_visual, -1.0, false)
		_game.shake(10.0)
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "-%d" % dmg, Color(1, 0.4, 0.4))
	else:
		_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Блок!", Color(0.6, 0.8, 1))
	return dmg

## Возвращает true, если особое действие целиком заменило обычную атаку.
func enemy_turn(e: Dictionary, idx: int) -> bool:
	var act: String = str(e.get("mob_act", ""))
	if act == "":
		return false
	if _elite_override(e):
		return false
	var fl: int = int(_game.floor_in_biome())
	match act:
		"shield":
			for a in _game.enemies:
				if int(a.get("hp", 0)) > 0:
					_give_block(a, 6 + fl)
			_flash(e)
			_text_at(e, "Щит союзникам +%d" % (6 + fl), Color(0.55, 0.75, 1.0))
			return true
		"bulwark":
			var amt: int = 8 + fl + int(_game.biome_index())
			for j in _game.enemies.size():
				var a2: Dictionary = _game.enemies[j]
				if int(a2.get("hp", 0)) > 0:
					_give_block(a2, amt if j == idx else 4)
			_flash(e)
			_text_at(e, "+%d БРОНИ" % amt, Color(0.55, 0.75, 1.0))
			return true
		"heal":
			var ti: int = _wounded_ally(e)
			if ti < 0:
				e["next"] = maxi(1, int(e.get("dmg", 1)))
				return false
			var t: Dictionary = _game.enemies[ti]
			var h: int = _heal_amount(t)
			t["hp"] = mini(int(t["hp"]) + h, int(t["max_hp"]))
			_flash(e)
			_text_at(t, "+%d HP" % h, Color(0.5, 1.0, 0.55))
			if str(e.get("abil", "")) == "gem_heal":
				_give_block(t, 5)
				_text_at(t, "Самоцвет +5 блока", Color(0.8, 0.6, 1.0))
			if str(e.get("abil", "")) == "spore_heal":
				_game.player_poison += 2
				_game.float_text(_game.player_visual.position + Vector2(-50, -130), "Споры: яд +2", Color(0.5, 0.9, 0.3))
			return true
		"resurrect":
			var di: int = _dead_ally()
			if di < 0:
				e["next"] = maxi(1, int(e.get("dmg", 1)))
				return false
			var d: Dictionary = _game.enemies[di]
			d["hp"] = maxi(1, int(float(d["max_hp"]) * 0.4))
			d["mob_dead"] = false
			d["block"] = 0
			d["poison"] = 0
			d["burn"] = 0
			d["bleed"] = 0
			d["turn"] = 0
			e["res_used"] = true
			_flash(e)
			_text_at(e, "Воскрешение!", Color(1.0, 0.95, 0.6))
			_pending_rebuild = true
			return true
		"entangle":
			_state["entangle"] = int(_state.get("entangle", 0)) + 1
			_flash(e)
			_text_at(e, "Цепи!", Color(0.8, 0.8, 0.9))
			return true
		"charge":
			_flash(e)
			_text_at(e, "Копит заряд...", Color(1.0, 0.7, 0.4))
			return true
		"steal":
			var stolen: int = mini(int(_game.gold), maxi(10, int(float(_game.gold) * 0.3)))
			if stolen <= 0:
				e["next"] = maxi(1, int(e.get("dmg", 1)))
				return false
			_game.gold -= stolen
			e["stolen_gold"] = stolen
			e["flee_in"] = 2
			_flash(e)
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Украдено золота: %d" % stolen, Color(1.0, 0.85, 0.3))
			return true
		"thief_wait":
			e["flee_in"] = int(e.get("flee_in", 2)) - 1
			_give_block(e, 6)
			_text_at(e, "+6 БЛОКА", Color(0.55, 0.75, 1.0))
			return true
		"flee":
			_game.float_text(_game._enemy_text_pos(e, Vector2(-60, -150)), "Вор сбежал с золотом!", Color(1.0, 0.6, 0.4))
			e["fled"] = true
			e["hp"] = 0
			e["mob_dead"] = true
			return true
		"totem":
			var tb: int = 4 + fl / 2
			for a3 in _game.enemies:
				if int(a3.get("hp", 0)) > 0:
					_give_block(a3, tb)
			_game.player_weak = maxi(int(_game.player_weak), 2)
			_flash(e)
			_text_at(e, "Ледяной покров +%d" % tb, Color(0.6, 0.9, 1.0))
			_game.float_text(_game.player_visual.position + Vector2(-50, -130), "Слабость", Color(0.7, 0.8, 1.0))
			return true
		"puppet":
			if spawn("Марионетка", 0.6):
				e["puppets"] = int(e.get("puppets", 0)) + 1
				_pending_rebuild = true
				_flash(e)
				_text_at(e, "Марионетка!", Color(0.85, 0.75, 1.0))
			return true
		# ───── V67 ─────
		"spores":
			var sh: int = 3 + int(float(fl) * 0.5)
			for a4 in _game.enemies:
				if int(a4.get("hp", 0)) > 0:
					a4["hp"] = mini(int(a4["hp"]) + sh, int(a4["max_hp"]))
			_game.player_poison += 2
			_flash(e)
			_text_at(e, "Споры: +%d HP всем" % sh, Color(0.5, 1.0, 0.55))
			_game.float_text(_game.player_visual.position + Vector2(-50, -130), "Споры: яд +2", Color(0.5, 0.9, 0.3))
			return true
		"rest":
			e["stunned"] = false
			_text_at(e, "Встаёт...", Color(0.8, 0.8, 0.9))
			return true
		"bolt":
			_flash(e)
			_direct_hit(int(e.get("dmg", 3)) + 2)
			return true
		"brood":
			if spawn("Паучьи яйца", 0.5):
				e["brood"] = int(e.get("brood", 0)) + 1
				_pending_rebuild = true
				_flash(e)
				_text_at(e, "Кладка!", Color(0.7, 0.9, 1.0))
			else:
				e["next"] = maxi(1, int(e.get("dmg", 1)))
				return false
			return true
		"hatch_wait":
			e["hatch_in"] = int(e.get("hatch_in", 2)) - 1
			_text_at(e, "Яйца трескаются...", Color(0.7, 0.9, 1.0))
			return true
		"hatch":
			e["hp"] = 0
			e["mob_dead"] = true
			if spawn("Паучонок", 0.5):
				_pending_rebuild = true
				_text_at(e, "Вылупился паучонок!", Color(0.7, 0.9, 1.0))
			return true
		"melt":
			var had: int = int(_game.player_block)
			_game.player_block = 0
			_flash(e)
			if had > 0:
				_game.float_text(_game.player_visual.position + Vector2(-50, -175), "Кислота смыла блок (−%d)" % had, Color(0.6, 1.0, 0.3))
			_hit_player(int(e.get("dmg", 3)) + 1)
			return true
		"alarm":
			e["alarms"] = int(e.get("alarms", 0)) + 1
			for a5 in _game.enemies:
				if int(a5.get("hp", 0)) > 0:
					_give_block(a5, 4)
					a5["dmg"] = int(a5.get("dmg", 1)) + 1
			_flash(e)
			_game.shake(6.0)
			_text_at(e, "НАБАТ!", Color(1.0, 0.85, 0.4))
			return true
		"dig":
			_text_at(e, "Зарывается...", Color(0.75, 0.6, 0.4))
			return true
		"double":
			_flash(e)
			_hit_player(int(e.get("dmg", 3)))
			if int(_game.player_hp) > 0:
				_hit_player(int(e.get("dmg", 3)))
			return true
		"spear":
			var cut: int = int(float(_game.player_block) * 0.5)
			_game.player_block = int(_game.player_block) - cut
			_flash(e)
			if cut > 0:
				_game.float_text(_game.player_visual.position + Vector2(-50, -175), "Копьё срезало блок (−%d)" % cut, Color(1.0, 0.95, 0.6))
			_hit_player(int(e.get("dmg", 3)) + 2)
			return true
		"guard_ally":
			var gi: int = _wounded_ally(e)
			var gt: Dictionary = _game.enemies[gi] if gi >= 0 else e
			_give_block(gt, 8)
			_give_block(e, 4)
			_flash(e)
			_text_at(gt, "Прикрыт +8", Color(0.55, 0.75, 1.0))
			return true
		"incense":
			var hv: int = maxi(4, int(float(_heal_amount(e)) * 0.7))
			for a6 in _game.enemies:
				if int(a6.get("hp", 0)) > 0:
					a6["hp"] = mini(int(a6["hp"]) + hv, int(a6["max_hp"]))
					_text_at(a6, "+%d HP" % hv, Color(1.0, 0.95, 0.6))
			_flash(e)
			return true
		"rewind_ally":
			var undone: int = 0
			for a7 in _game.enemies:
				if int(a7.get("hp", 0)) > 0 and int(a7.get("hp_snap", 0)) > int(a7.get("hp", 0)):
					undone += 1
					a7["hp"] = mini(int(a7["hp_snap"]), int(a7["max_hp"]))
					_text_at(a7, "Откат +", Color(0.85, 0.75, 1.0))
			_flash(e)
			if undone == 0:
				_text_at(e, "Время тикает...", Color(0.85, 0.75, 1.0))
			return true
		"doom":
			_game.player_vuln = maxi(int(_game.player_vuln), 2)
			_game.player_weak = maxi(int(_game.player_weak), 2)
			_flash(e)
			_text_at(e, "Метка рока", Color(0.9, 0.4, 0.5))
			_game.float_text(_game.player_visual.position + Vector2(-50, -130), "Уязвимость и слабость", Color(0.9, 0.5, 0.5))
			return true
		"explode":
			_flash(e)
			_game.shake(14.0)
			var boom: int = int(e.get("dmg", 3)) * 3
			_game.float_text(_game._enemy_text_pos(e, Vector2(-40, -150)), "ВЗРЫВ!", Color(1.0, 0.55, 0.2))
			_hit_player(boom)
			e["hp"] = 0
			e["mob_dead"] = true
			return true
	return false

## Вызывается после обычной атаки моба: накладывает яд/слабость и тикает бомба.
func post_attack(e: Dictionary) -> void:
	match str(e.get("mob_post", "")):
		"poison3":
			_game.player_poison += 3
			_game.float_text(_game.player_visual.position + Vector2(-50, -125), "Яд +3", Color(0.5, 0.9, 0.3))
		"weak2":
			_game.player_weak = maxi(int(_game.player_weak), 2)
			_game.float_text(_game.player_visual.position + Vector2(-50, -125), "Слабость", Color(0.8, 0.8, 0.3))
		"weak3":
			_game.player_weak = maxi(int(_game.player_weak), 3)
			_game.float_text(_game.player_visual.position + Vector2(-50, -125), "Слабость", Color(0.8, 0.8, 0.3))
		"burn2":
			_game.player_burn += 2
			_game.float_text(_game.player_visual.position + Vector2(-50, -125), "Ожог +2", Color(1.0, 0.6, 0.2))
		"burn3":
			_game.player_burn += 3
			_game.float_text(_game.player_visual.position + Vector2(-50, -125), "Ожог +3", Color(1.0, 0.6, 0.2))
		"poison1":
			_game.player_poison += 1
			_game.float_text(_game.player_visual.position + Vector2(-50, -125), "Яд +1", Color(0.5, 0.9, 0.3))
		"web":
			_game.player_weak = maxi(int(_game.player_weak), 2)
			_game.player_vuln = maxi(int(_game.player_vuln), 1)
			_game.float_text(_game.player_visual.position + Vector2(-50, -125), "Паутина: слабость, уязвимость", Color(0.7, 0.9, 0.8))
		"stun":
			e["stunned"] = true
			_text_at(e, "Оглушена!", Color(1.0, 0.9, 0.5))
	e["mob_post"] = ""
	match str(e.get("abil", "")):
		"vampire":
			if int(e.get("hp", 0)) > 0:
				e["hp"] = mini(int(e["hp"]) + 3, int(e["max_hp"]))
				_text_at(e, "Кровь +3", Color(0.9, 0.3, 0.4))
		"slag_armor":
			_give_block(e, 4)
		"regrow":
			if int(e.get("hp", 0)) > 0:
				e["hp"] = mini(int(e["hp"]) + 4, int(e["max_hp"]))
				_text_at(e, "Корни +4", Color(0.5, 1.0, 0.5))
	if str(e.get("abil", "")) == "bomb" and int(e.get("hp", 0)) > 0:
		e["bomb_timer"] = int(e.get("bomb_timer", 3)) - 1

# ───────────────────────── Удары по мобам и смерть ─────────────────────────

## Корректирует входящий урон (близнецы). Возвращает новый урон.
func modify_incoming(e: Dictionary, amount: int) -> int:
	if amount > 0:
		match str(e.get("abil", "")):
			"iron_hide":
				_text_at(e, "Лопата −3", Color(0.8, 0.8, 0.9))
				return maxi(1, amount - 3)
			"void_cap":
				# Порог растёт вместе со здоровьем моба (на 90–100 этажах у него ~1000 HP, а не 26):
				# раньше удар в 2000 превращался в 8. Теперь до порога урон проходит целиком,
				# а избыток над порогом пустота поглощает лишь частично.
				var void_max: int = maxi(1, int(e.get("max_hp", 26)))
				var void_thr: int = maxi(8, int(ceil(float(void_max) * VOID_CAP_THRESHOLD_PCT)))
				if amount > void_thr:
					_text_at(e, "Пустота поглощает", Color(0.7, 0.5, 1.0))
					if void_max <= 60:
						return void_thr
					return void_thr + int(ceil(float(amount - void_thr) * VOID_CAP_EXCESS_PASS))
			"phase_dodge":
				if bool(e.get("dodge_ready", true)):
					e["dodge_ready"] = false
					_text_at(e, "Сквозь огонёк!", Color(0.6, 1.0, 0.7))
					return 0
			"burrow":
				if bool(e.get("burrowed", false)):
					_text_at(e, "Зарыт!", Color(0.75, 0.6, 0.4))
					return 0
			"afterimage":
				e["echo_hits"] = int(e.get("echo_hits", 0)) + 1
				if int(e["echo_hits"]) % 2 == 0:
					_text_at(e, "Эхо!", Color(0.8, 0.7, 1.0))
					return 0
			"bounce":
				if bool(e.get("stunned", false)):
					_text_at(e, "Оглушена +50%", Color(1.0, 0.9, 0.5))
					return int(ceil(float(amount) * 1.5))
	if str(e.get("abil", "")) == "twin" and amount > 0:
		var tw: String = str(e.get("twin", ""))
		for o in _game.enemies:
			if int(o.get("hp", 0)) > 0 and str(o.get("original_name", "")) == tw:
				_text_at(e, "Близнец прикрывает", Color(0.8, 0.7, 1.0))
				return int(ceil(float(amount) * 0.5))
	return amount

func on_enemy_hit(e: Dictionary, raw_damage: int) -> void:
	if raw_damage <= 0 or int(e.get("hp", 0)) <= 0:
		return
	match str(e.get("abil", "none")):
		"curl_up":
			if not bool(e.get("curled", false)):
				e["curled"] = true
				var blk: int = 8 + int(_game.floor_in_biome())
				e["block"] = int(e.get("block", 0)) + blk
				_text_at(e, "Сворачивается +%d" % blk, Color(0.55, 0.75, 1.0))
		"quills":
			_game.player_hp = maxi(1, int(_game.player_hp) - 2)
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Иглы: −2", Color(0.6, 0.9, 1.0))
		"mirror":
			if int(e.get("mirror_left", 0)) > 0:
				e["mirror_left"] = int(e["mirror_left"]) - 1
				var refl: int = maxi(1, int(float(raw_damage) * 0.3))
				_game.player_hp = maxi(1, int(_game.player_hp) - refl)
				_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Отражение: −%d" % refl, Color(0.85, 0.8, 1.0))
		"frenzy":
			_check_frenzy(e)
		"enrage_on_hit":
			e["dmg"] = int(e.get("dmg", 1)) + 1
			if int(e.get("next", 0)) > 0:
				e["next"] = int(e["next"]) + 1
			_text_at(e, "Ярость +1", Color(1.0, 0.5, 0.4))

func spawn(nm: String, hp_frac: float) -> bool:
	if _game.enemies.size() >= MAX_TOTAL or _game._alive_enemies().size() >= MAX_ALIVE:
		return false
	var ne: Dictionary = _game._make_enemy_from_name(nm)
	ne["mutated"] = false
	ne["name"] = nm
	var hp: int = maxi(4, int(float(ne["max_hp"]) * hp_frac))
	ne["max_hp"] = hp
	ne["hp"] = hp
	ne["dmg"] = maxi(1, int(float(ne["dmg"]) * 0.7))
	ne["summoned"] = true
	_game.enemies.append(ne)
	return true

func _handle_death(e: Dictionary) -> void:
	if bool(e.get("fled", false)):
		return
	var abil: String = str(e.get("abil", "none"))
	# Вор погиб — золото возвращается с процентами.
	if abil == "steal_gold" and int(e.get("stolen_gold", 0)) > 0:
		var back: int = int(e["stolen_gold"]) + int(float(e["stolen_gold"]) * 0.25)
		_game.gold += back
		_game.float_text(_game._enemy_text_pos(e, Vector2(-60, -150)), "Золото возвращено: +%d" % back, Color(1.0, 0.85, 0.3))
		e["stolen_gold"] = 0
	if abil == "burst_on_death" or abil == "split_on_death":
		if abil == "burst_on_death":
			_game.player_poison += 4
			_game.float_text(_game.player_visual.position + Vector2(-50, -130), "Гной: яд +4", Color(0.5, 0.9, 0.3))
		var cnt: int = int(e.get("split_count", 0))
		var sn: String = str(e.get("split_name", ""))
		if cnt > 0 and sn != "":
			var made: int = 0
			for k in cnt:
				if spawn(sn, 0.35):
					made += 1
			if made > 0:
				_pending_rebuild = true
				_text_at(e, "Делится на %d!" % made, Color(0.6, 1.0, 0.6))
	# V67: смертник взрывается, падальщик пирует.
	if abil == "martyr":
		_game.float_text(_game._enemy_text_pos(e, Vector2(-40, -150)), "ВЗРЫВ ПОРОХА!", Color(1.0, 0.55, 0.2))
		_game.shake(10.0)
		_direct_hit(maxi(4, int(e.get("dmg", 3)) * 2), false)
	for sc in _game.enemies:
		if int(sc.get("hp", 0)) > 0 and str(sc.get("abil", "")) == "soul_feast" and sc != e and int(sc.get("feasts", 0)) < 3:
			sc["feasts"] = int(sc.get("feasts", 0)) + 1
			sc["hp"] = mini(int(sc["hp"]) + 5, int(sc["max_hp"]))
			sc["dmg"] = int(sc.get("dmg", 1)) + 2
			if int(sc.get("next", 0)) > 0:
				sc["next"] = int(sc["next"]) + 2
			_text_at(sc, "Пир: +5 HP, +2 урона", Color(0.85, 0.4, 0.6))
	# Близнец погиб — второй впадает в ярость.
	var own: String = str(e.get("original_name", ""))
	for o in _game.enemies:
		if int(o.get("hp", 0)) > 0 and str(o.get("twin", "")) == own and own != "":
			o["dmg"] = int(o.get("dmg", 1)) + 3
			if int(o.get("next", 0)) > 0:
				o["next"] = int(o["next"]) + 3
			_text_at(o, "Ярость близнеца +3", Color(1.0, 0.45, 0.4))

func process_deaths() -> void:
	for e in _game.enemies.duplicate():
		if int(e.get("hp", 0)) > 0:
			continue
		if bool(e.get("mob_dead", false)):
			continue
		e["mob_dead"] = true
		_handle_death(e)

# ───────────────────────── Фазы боссов ─────────────────────────

func _trigger_phase(e: Dictionary, p: Dictionary, number: int) -> void:
	var title: String = str(p.get("title", ""))
	var eff: String = str(p.get("effect", ""))
	var val: int = int(p.get("val", 0))
	var col: Color = Color(str(p.get("color", "ffffff")))
	_game.float_text(_game._enemy_text_pos(e, Vector2(-100, -200)), "Фаза %d: %s" % [number, title], col)
	_game._show_dialogue(str(p.get("line", "")), 2.6, col)
	_game.shake(9.0)
	_flash(e)
	match eff:
		"summon":
			for _k in maxi(1, int(p.get("count", 1))):
				if spawn(str(p.get("mob", "")), 0.6):
					_pending_rebuild = true
		"chain":
			_state["entangle"] = int(_state.get("entangle", 0)) + maxi(1, val)
		"rage_shield":
			e["dmg"] = int(e.get("dmg", 1)) + val
			if int(e.get("next", 0)) > 0:
				e["next"] = int(e["next"]) + val
			e["block"] = int(e.get("block", 0)) + int(p.get("shield", 0))
		"strip_rage":
			e["dmg"] = int(e.get("dmg", 1)) + val
			if int(e.get("next", 0)) > 0:
				e["next"] = int(e["next"]) + val
			_game.player_block = 0
		"smite":
			_direct_hit(val, false)
		"mark":
			_game.player_vuln = maxi(int(_game.player_vuln), 2)
			_game.player_weak = maxi(int(_game.player_weak), 2)
		"time_stop":
			_game.energy = maxi(0, int(_game.energy) - val)
		"summon_twins":
			var made: bool = spawn("Тик", 0.5)
			if spawn("Так", 0.5):
				made = true
			if made:
				_pending_rebuild = true
		"enrage":
			e["dmg"] = int(e.get("dmg", 1)) + val
			if int(e.get("next", 0)) > 0:
				e["next"] = int(e["next"]) + val
		"shield":
			e["block"] = int(e.get("block", 0)) + val
		"poison_cloud":
			_game.player_poison += val
		"burn_field":
			_game.player_burn += val
		"freeze_player":
			_game._apply_freeze_to_player()
		"curse":
			_game.player_weak = maxi(int(_game.player_weak), 2)
			_game.player_poison += val
		"rewind":
			var heal: int = int(float(e["max_hp"]) * float(val) / 100.0)
			e["hp"] = mini(int(e["hp"]) + heal, int(e["max_hp"]))
			_text_at(e, "Откат +%d HP" % heal, Color(0.9, 0.75, 1.0))

func check_phases() -> void:
	for e in _game.enemies.duplicate():
		if not bool(e.get("is_boss", false)) or int(e.get("hp", 0)) <= 0:
			continue
		var key: String = str(e.get("original_name", e.get("name", "")))
		if not MobData.BOSS_PHASES.has(key):
			continue
		var phases: Array = MobData.BOSS_PHASES[key]
		var ph: int = int(e.get("phase", 0))
		while ph < phases.size() and float(e["hp"]) <= float(phases[ph]["at"]) * float(e["max_hp"]) and int(e["hp"]) > 0:
			_trigger_phase(e, phases[ph], ph + 2)
			ph += 1
		e["phase"] = ph

func rebuild_visuals() -> void:
	var prev_lock: int = int(_game.locked_enemy_index)
	_game._clear_enemy_visuals()
	_game._build_enemy_visuals()
	var ti: int = taunt_index()
	if ti >= 0:
		_game.locked_enemy_index = ti
	elif prev_lock >= 0 and prev_lock < _game.enemies.size() and int(_game.enemies[prev_lock].get("hp", 0)) > 0:
		_game.locked_enemy_index = prev_lock
	else:
		var first: int = -1
		for i in _game.enemies.size():
			if int(_game.enemies[i].get("hp", 0)) > 0:
				first = i
				break
		_game.locked_enemy_index = first
	_game._update_target_marker()
	_game.update_ui()

## После любого урона: смерти (деление, лопание), стадии боссов и, если нужно, перерисовка врагов.
func after_damage() -> void:
	if _game == null:
		return
	process_deaths()
	check_phases()
	if _pending_rebuild:
		_pending_rebuild = false
		rebuild_visuals()

# ───────────────────────── Анимации ─────────────────────────

func _find_sprite(vis: Node2D) -> Sprite2D:
	var named = vis.get_node_or_null("EnemyBodySprite")
	if named is Sprite2D:
		return named as Sprite2D
	for c in vis.get_children():
		if c is Sprite2D and (c as Sprite2D).texture != null:
			return c as Sprite2D
	return null

func animate_enemy(e: Dictionary, t: float) -> void:
	var vis = e.get("visual")
	if not (vis is Node2D) or not is_instance_valid(vis):
		return
	var spr: Sprite2D = _find_sprite(vis)
	if spr == null:
		return
	if int(e.get("hp", 0)) <= 0:
		for hud_key in ["bar_bg", "bar_frame", "bar", "block_bar", "intent_badge"]:
			var hud_node = e.get(hud_key)
			if hud_node != null and is_instance_valid(hud_node) and hud_node is CanvasItem:
				(hud_node as CanvasItem).visible = false
		if not vis.has_meta("mob_dead_fx"):
			vis.set_meta("mob_dead_fx", true)
			var tw: Tween = vis.create_tween()
			tw.set_parallel(true)
			tw.tween_property(spr, "modulate:a", 0.0, 0.6)
			tw.tween_property(spr, "scale", spr.scale * Vector2(1.15, 0.2), 0.6)
			tw.chain().tween_callback(vis.hide)
		return
	if not spr.has_meta("mob_base"):
		spr.set_meta("mob_base", {"sx": spr.scale.x, "sy": spr.scale.y, "px": spr.position.x, "py": spr.position.y, "h": float(spr.texture.get_height())})
	var b: Dictionary = spr.get_meta("mob_base")
	var nm: String = str(e.get("original_name", ""))
	var prof: String = str(MobData.ANIMS.get(nm, MobData.MAP_ANIMS.get(str(e.get("map", "")), "heavy")))
	if bool(e.get("is_boss", false)) and MobData.BOSS_ANIMS.has(nm):
		var stages: Array = MobData.BOSS_ANIMS[nm]
		prof = str(stages[mini(int(e.get("phase", 0)), stages.size() - 1)])
	var seed_phase: float = float(str(e.get("name", "")).hash() % 628) / 100.0
	var amp: float = 1.0
	var phase_no: int = int(e.get("phase", 0))
	if bool(e.get("is_boss", false)):
		amp = 1.0 + 0.5 * float(phase_no)
		var ti: int = mini(phase_no, MobData.PHASE_TINTS.size() - 1)
		spr.self_modulate = MobData.PHASE_TINTS[ti]
	var sx: float = 1.0
	var sy: float = 1.0
	var ox: float = 0.0
	var oy: float = 0.0
	var rot: float = 0.0
	match prof:
		"squash":
			var w: float = sin(t * 3.2 * amp + seed_phase)
			sy = 1.0 + 0.07 * w
			sx = 1.0 - 0.05 * w
		"skitter":
			ox = sin(t * 23.0 + seed_phase) * 1.4
			rot = sin(t * 9.0 + seed_phase) * 0.03
		"hop":
			oy = -absf(sin(t * 3.0 * amp + seed_phase)) * 12.0
			sy = 1.0 + 0.03 * sin(t * 6.0 * amp + seed_phase)
		"heavy":
			sy = 1.0 + 0.025 * amp * sin(t * 1.4 + seed_phase)
			sx = 1.0 - 0.012 * amp * sin(t * 1.4 + seed_phase)
		"float":
			oy = sin(t * 1.9 + seed_phase) * 7.0
			rot = sin(t * 1.1 + seed_phase) * 0.02
		"tick":
			rot = 0.05 * (1.0 if sin(t * 5.0 + seed_phase) >= 0.0 else -1.0)
		"sway":
			rot = sin(t * 1.6 * amp + seed_phase) * 0.04
			ox = sin(t * 1.6 * amp + seed_phase) * 2.0
		"rattle":
			ox = sin(t * 31.0 + seed_phase) * 0.9
			rot = sin(t * 2.0 + seed_phase) * 0.015
		"flap":
			oy = sin(t * 6.5 + seed_phase) * 9.0
			sy = 1.0 + 0.05 * sin(t * 13.0 + seed_phase)
			rot = sin(t * 3.2 + seed_phase) * 0.03
		"shudder":
			ox = sin(t * 41.0 + seed_phase) * 2.2 * amp
			oy = cos(t * 37.0 + seed_phase) * 1.4 * amp
			sx = 1.0 + 0.02 * sin(t * 9.0)
		"lurch":
			rot = sin(t * 1.3 + seed_phase) * 0.06
			ox = sin(t * 1.3 + seed_phase) * 5.0
			sy = 1.0 + 0.015 * sin(t * 2.6 + seed_phase)
		"bomb":
			var speed: float = 4.0 + float(3 - int(e.get("bomb_timer", 3))) * 4.0
			var pulse: float = sin(t * speed)
			sx = 1.0 + 0.045 * pulse
			sy = 1.0 + 0.045 * pulse
			var k: float = clampf(float(3 - int(e.get("bomb_timer", 3))) / 3.0, 0.0, 1.0)
			spr.self_modulate = Color(1.0, 1.0 - 0.4 * k * (0.5 + 0.5 * pulse), 1.0 - 0.45 * k * (0.5 + 0.5 * pulse))
	spr.scale = Vector2(float(b["sx"]) * sx, float(b["sy"]) * sy)
	spr.position = Vector2(float(b["px"]) + ox, float(b["py"]) + oy + float(b["h"]) * float(b["sy"]) * (1.0 - sy) * 0.5)
	spr.rotation = rot

# ───────────────────────── Загрузка спрайтов ─────────────────────────

## Грузит картинку моба. Если Godot её ещё не импортировал, читает файл напрямую.
func load_mob_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)

func texture_for(nm: String) -> Texture2D:
	var path: String = MobData.sprite_path(nm)
	if path == "":
		return null
	return load_mob_texture(path)
