extends "res://scripts/core/game_module_base.gd"

## «Зал предков» — общая мета-прогрессия поверх «Древа наследия».
##  • Общее дерево из 60 узлов: открывает наследия (расы), редкость рас, архетипы карт, реликвии,
##    стартовые дары, «Колесо предков» и обеты.
##  • Обеты (как «Договор наказаний»): добровольные усложнения → «тяжесть» → множитель Эха предков.
##  • Испытания и награды Архива открывают контент.
##  • Архетип «Азарт» (бросок d6) и «Золото» (сила от кошелька) — боевая часть здесь же.
## Всё состояние хранится в meta["heritage"]["hall"] (этот словарь гарантированно сохраняется).

const Content = preload("res://scripts/data/meta_content_data.gd")
const DieScript = preload("res://scripts/ui/d6_die.gd")
const BigDieScript = preload("res://scripts/ui/poly_die.gd")

const RARITY_RANK := {"common": 0, "uncommon": 0, "rare": 1, "epic": 2, "legendary": 3}
const GOLD_HERITAGES := ["Наследие золота", "Наследие случая"]
const IMMEDIATE_KEYS := ["gold", "potion", "max_hp", "flat_dmg", "stone", "regen", "draw", "energy_turn", "crit", "dodge", "thorns"]
const HUMAN_HERITAGE := "Кровь людей"
const ARCH_RU := {"dice": "Азарт", "gold": "Золото", "ice": "Лёд", "blood": "Кровь", "burn": "Пепел", "discard": "Отголоски", "curse": "Скверна", "poison": "Яд", "guard": "Страж", "strength": "Сила", "fire": "Огонь"}
const TRIAL_KIND_RU := {"heritage": "Наследие", "rarity": "Редкость рас", "archetype": "Архетип", "relics": "Реликвии", "cards": "Карты", "vows": "Обеты", "heat_cap": "Тяжесть обетов", "wheel_pick": "Колесо судьбы", "perk": "Дар предков", "relic_gift": "Дар предков", "card_gift": "Дар предков", "forge_gift": "Дар предков"}
const TRIAL_PENDING_SEC := 60.0

var _node_index: Dictionary = {}
var _battle: Dictionary = {}

# ------------------------------------------------------------------ состояние

func _hs() -> Variant:
	return _game._architecture_modules["heritage"]

func state() -> Dictionary:
	var hs: Dictionary = _hs().state()
	if not (hs.get("hall", null) is Dictionary):
		hs["hall"] = {}
	var st: Dictionary = hs["hall"]
	for key in ["nodes", "chall", "arch", "relics", "cards", "archive", "win_heritages", "notices"]:
		if not (st.get(key, null) is Array):
			st[key] = []
	if not (st.get("unlock_q", null) is Array):
		st["unlock_q"] = []
	if not (st.get("trials", null) is Dictionary):
		st["trials"] = {}
	for key2 in ["vows", "counters"]:
		if not (st.get(key2, null) is Dictionary):
			st[key2] = {}
	st["heat_best"] = maxi(0, int(st.get("heat_best", 0)))
	if not bool(st.get("migrated", false)):
		_migrate_legacy(st)
	return st

func _has(arr_key: String, value: String) -> bool:
	var arr: Array = state()[arr_key]
	return value in arr

func _add_unique(arr_key: String, value: String) -> void:
	var arr: Array = state()[arr_key]
	if not (value in arr):
		arr.append(value)

func counter(key: String) -> int:
	return int(state()["counters"].get(key, 0))

func counter_add(key: String, amount: int = 1) -> void:
	var c: Dictionary = state()["counters"]
	c[key] = int(c.get(key, 0)) + amount

# Старые сохранения: наследия, кроме людей, теперь закрыты. Вложенное в них Эхо возвращается на счёт.
func _migrate_legacy(st: Dictionary) -> void:
	st["migrated"] = true
	var hs: Dictionary = _hs().state()
	var refund := 0
	var by_heritage: Dictionary = hs.get("nodes", {}) if hs.get("nodes", {}) is Dictionary else {}
	for hname in by_heritage.keys():
		if str(hname) == HUMAN_HERITAGE:
			continue
		var owned_list: Variant = by_heritage[hname]
		if not (owned_list is Array) or (owned_list as Array).is_empty():
			continue
		var tree: Dictionary = _hs().trees().get(str(hname), {})
		if tree.is_empty():
			continue
		for n in tree["nodes"]:
			if str(n["id"]) in owned_list:
				refund += int(_hs().node_cost(n))
		by_heritage[hname] = []
	var crowns: Dictionary = hs.get("crowns", {}) if hs.get("crowns", {}) is Dictionary else {}
	for rname in crowns.keys():
		if not bool(crowns[rname]):
			continue
		if str(_game._race_heritage(str(rname))) == HUMAN_HERITAGE:
			continue
		refund += int(_hs().crown_cost(str(rname)))
		crowns[rname] = false
	if refund > 0:
		hs["echo"] = int(hs.get("echo", 0)) + refund
		st["refund"] = refund
		(st["notices"] as Array).append("Зал предков открыт заново: наследия, кроме людей, теперь закрыты. Возвращено Эха предков: %d." % refund)

# ------------------------------------------------------------------ дерево Зала

func node_index() -> Dictionary:
	if _node_index.is_empty():
		for n in Content.NODES:
			_node_index[str(n["id"])] = n
	return _node_index

func node_def(node_id: String) -> Dictionary:
	return node_index().get(node_id, {})

func owned(node_id: String) -> bool:
	return node_id in state()["nodes"]

func owned_count() -> int:
	return (state()["nodes"] as Array).size()

func challenge_def(cid: String) -> Dictionary:
	for c in Content.CHALLENGES:
		if str(c["id"]) == cid:
			return c
	return {}

func challenge_done(cid: String) -> bool:
	return cid in state()["chall"]

func gate_met(node: Dictionary) -> bool:
	var gate: String = str(node.get("gate", ""))
	return gate == "" or challenge_done(gate)

func req_met(node: Dictionary) -> bool:
	for r in node.get("req", []):
		if not owned(str(r)):
			return false
	var any_list: Array = node.get("req_any", [])
	if any_list.is_empty():
		return true
	for r2 in any_list:
		if owned(str(r2)):
			return true
	return false

## "owned" · "available" · "gated" (нужно испытание) · "locked" (нужен соседний узел)
func node_state(node: Dictionary) -> String:
	if owned(str(node["id"])):
		return "owned"
	if not req_met(node):
		return "locked"
	if not gate_met(node):
		return "gated"
	return "available"

func node_cost(node: Dictionary) -> int:
	return int(node.get("cost", 0))

func buy_node(node_id: String) -> String:
	var node: Dictionary = node_def(node_id)
	if node.is_empty():
		return "Узел не найден."
	match node_state(node):
		"owned": return "Уже изучено."
		"locked": return "Сначала изучи соседний узел."
		"gated": return "Нужно свершение: «%s»." % str(challenge_def(str(node["gate"])).get("name", "?"))
	if _hs().in_combat_now():
		return "Во время боя изучать узлы нельзя."
	var cost: int = node_cost(node)
	var hs: Dictionary = _hs().state()
	if int(hs["echo"]) < cost:
		return "Не хватает Эха предков: нужно %d." % cost
	hs["echo"] = int(hs["echo"]) - cost
	(state()["nodes"] as Array).append(node_id)
	var nkind: String = str(node.get("kind", ""))
	push_unlock("node", str(node["n"]), str(TRIAL_KIND_RU.get(nkind, "Зал предков")), str(node.get("d", "")), str(Content.BRANCHES[int(node["br"])]["color"]), str(node["n"]), "res://assets/ui/hall_nodes/%s.png" % str(node["id"]))
	_game.unlock_achievement("hall_first")
	if owned_count() >= Content.NODES.size():
		_game.unlock_achievement("hall_all_nodes")
	_check_arch_all()
	if owned_count() >= 20:
		_game.unlock_achievement("hall_20")
	if _all_heritages_open():
		_game.unlock_achievement("hall_all_heritage")
	_game.save_meta()
	return ""

func _all_heritages_open() -> bool:
	for h in _hs().heritage_order():
		if not heritage_open(str(h)):
			return false
	return true

# ------------------------------------------------------------------ что открыто

func heritage_open(hname: String) -> bool:
	if hname in Content.OPEN_HERITAGES:
		return true
	for n in Content.NODES:
		if str(n["kind"]) == "heritage" and str(n["heritage"]) == hname and owned(str(n["id"])):
			return true
	return false

func rarity_open(rarity: String) -> bool:
	if RARITY_RANK.get(rarity, 0) == 0:
		return true
	for n in Content.NODES:
		if str(n["kind"]) == "rarity" and owned(str(n["id"])):
			if int(RARITY_RANK.get(str(n["rarity"]), 9)) >= int(RARITY_RANK.get(rarity, 0)):
				return true
	return false

func race_allowed(rname: String) -> bool:
	var hname: String = str(_game._race_heritage(rname))
	if not heritage_open(hname):
		return false
	if hname in GOLD_HERITAGES:
		return true
	return rarity_open(str(_game.RACES.get(rname, {}).get("rarity", "common")))

## Расы, доступные в выборе. Люди с обычной редкостью открыты всегда, так что список не бывает пустым.
func allowed_races() -> Array:
	var out: Array = []
	for rn in _game.RACES.keys():
		if race_allowed(str(rn)):
			out.append(str(rn))
	if out.is_empty():
		out.append("Человек")
	return out

func locked_races() -> Array:
	var out: Array = []
	for rn in _game.RACES.keys():
		if not race_allowed(str(rn)):
			out.append(str(rn))
	return out

## Архетипы, которые навсегда открывает прохождение своего испытания (Азарт и Золото).
const TRIAL_OPENS := ["dice", "gold"]

## Внутри испытания его архетипы и реликвии доступны сразу; после первого прохождения
## Азарт и Золото открываются и в обычном забеге (замки Зала предков остаются для остальных).
func _trial_opens(field: String, value: String) -> bool:
	var t: Dictionary = active_trial()
	if not t.is_empty() and value in (t.get(field, []) as Array):
		return true
	if not (value in TRIAL_OPENS):
		return false
	for trial_row in Content.TRIALS:
		if value in (trial_row.get(field, []) as Array) and trial_done(str(trial_row["id"])):
			return true
	return false

func archetype_open(arch: String) -> bool:
	if not (arch in Content.LOCKED_ARCHETYPES):
		return true
	if _has("arch", arch):
		return true
	if _trial_opens("pool_arch", arch):
		return true
	for n in Content.NODES:
		if str(n["kind"]) == "archetype" and str(n["archetype"]) == arch and owned(str(n["id"])):
			return true
	return false

func _late_card_names() -> Array:
	var out: Array = []
	for n in Content.NODES:
		if str(n["kind"]) == "cards":
			for c in n["cards"]:
				out.append(str(c))
	return out

## Карта входит в набор текущего испытания (все карты его архетипов + явные pool_cards).
## Внутри испытания такие карты открыты всегда: замки Зала предков на них не действуют.
func trial_owns_card(card_name: String) -> bool:
	var t: Dictionary = active_trial()
	if t.is_empty():
		return false
	var base: String = card_name.trim_suffix("+")
	if base in (t["pool_cards"] as Array):
		return true
	if not _game.CARDS.has(base):
		return false
	var info: Dictionary = _game.CARDS[base]
	if bool(info.get("curse", false)):
		return false
	return str(info.get("arch", "")) in (t["pool_arch"] as Array)

func card_unlocked(card_name: String) -> bool:
	var base: String = card_name.trim_suffix("+")
	if trial_owns_card(base):
		return true
	if base in _late_card_names():
		if _has("cards", base):
			return true
		for n in Content.NODES:
			if str(n["kind"]) == "cards" and base in n["cards"] and owned(str(n["id"])):
				return true
		return false
	if not _game.CARDS.has(base):
		return true
	# Стартовые наборы и карты наследий отдаются расой, а не архетипом.
	if str(_game._heritage_owner_for_card(base)) != "":
		return true
	var arch: String = str(_game.CARDS[base].get("arch", ""))
	return archetype_open(arch)

func relic_open(relic_name: String) -> bool:
	if _game.RELICS.has(relic_name) and bool(_game.RELICS[relic_name].get("coop", false)) and not NetSession.coop_active():
		return false
	if not trial_relic_allowed(relic_name):
		return false
	# В испытании реликвии его архетипов и его собственные реликвии открыты всегда (замки Зала не действуют).
	if trial_owns_relic(relic_name):
		return true
	if not (relic_name in Content.LOCKED_RELICS):
		return true
	if _has("relics", relic_name):
		return true
	if _game.RELICS.has(relic_name) and _trial_opens("relic_arch", str(_game.RELICS[relic_name].get("arch", ""))):
		return true
	if relic_name in ((active_trial().get("relics", []) as Array) if not active_trial().is_empty() else []):
		return true
	for n in Content.NODES:
		if str(n["kind"]) == "relics" and relic_name in n["relics"] and owned(str(n["id"])):
			return true
	return false

# ------------------------------------------------------------------ награды

func _notice(text: String) -> void:
	(state()["notices"] as Array).append(text)
	if _game.player_visual != null and is_instance_valid(_game.player_visual):
		_game.float_text(Vector2(_game.VW * 0.5 - 220.0, _game.VH * 0.24), text, Color("f0cf8e"))

func grant_reward(reward: Dictionary, source: String) -> void:
	var parts: Array = []
	if int(reward.get("echo", 0)) > 0:
		var hs: Dictionary = _hs().state()
		hs["echo"] = int(hs["echo"]) + int(reward["echo"])
		parts.append("+%d Эха" % int(reward["echo"]))
		push_unlock("echo", "+%d Эха предков" % int(reward["echo"]), "Эхо предков", source, "f2c53d", "")
	for r in reward.get("relics", []):
		_add_unique("relics", str(r))
		parts.append("реликвия «%s»" % str(r))
		var rd: Dictionary = _game.RELICS.get(str(r), {})
		var rcol: Color = _game.RARITY_COLORS.get(str(rd.get("rarity", "common")), Color("b45adf"))
		push_unlock("relic", str(r), "Реликвия", str(rd.get("desc", "")), rcol.to_html(false), str(r))
	for a in reward.get("archetypes", []):
		_add_unique("arch", str(a))
		var atitle: String = str(ARCH_RU.get(str(a), a))
		parts.append("архетип «%s»" % atitle)
		push_unlock("archetype", atitle, "Архетип", "В наградах и магазинах появятся карты этой школы.", "b57cff", atitle)
	for c in reward.get("cards", []):
		_add_unique("cards", str(c))
		parts.append("карта «%s»" % str(c))
		var cd: Dictionary = _game.CARDS.get(str(c), {})
		var ccol: Color = _game.RARITY_COLORS.get(str(cd.get("rarity", "common")), Color("b45adf"))
		push_unlock("card", str(c), "Карта", str(cd.get("desc", "")), ccol.to_html(false), str(c))
	if not parts.is_empty():
		_notice("%s: %s" % [source, ", ".join(parts)])
	_check_arch_all()

## Очередь окна «Открыто новое»: элементы хранятся в сохранении и показываются при ближайшей возможности.
func push_unlock(kind: String, title: String, sub: String, desc: String, color: String, icon: String, pic: String = "") -> void:
	var view: Variant = _game._architecture_modules.get("hall_ui")
	var banners: Variant = _game._architecture_modules.get("ui_notices")
	if banners != null and (view == null or not view.is_open()) and not is_instance_valid(_game.title_screen_layer):
		banners.show_banner(title, "✦  " + (sub if not sub.is_empty() and sub.length() < 40 else "Новое открытие"))
		return
	(state()["unlock_q"] as Array).append({"kind": kind, "title": title, "sub": sub, "desc": desc, "color": color, "icon": icon, "pic": pic})

func pop_unlocks() -> Array:
	var q: Array = state()["unlock_q"]
	var out: Array = q.duplicate(true)
	if not q.is_empty():
		q.clear()
		_game.save_meta()
	return out

func _check_arch_all() -> void:
	for a in Content.LOCKED_ARCHETYPES:
		if not archetype_open(str(a)):
			return
	_game.unlock_achievement("arch_all")

func on_achievement(ach_id: String) -> void:
	if Content.ACH_REWARDS.has(ach_id):
		grant_reward(Content.ACH_REWARDS[ach_id], "Достижение")
	evaluate_challenges()

func evaluate_challenges() -> void:
	for c in Content.CHALLENGES:
		var cid: String = str(c["id"])
		if challenge_done(cid):
			continue
		var ok := false
		match str(c["kind"]):
			"ach": ok = _game.has_achievement(str(c["ach"]))
			"counter": ok = counter(str(c["stat"])) >= int(c["target"])
		if ok:
			_complete_challenge(c)
	check_archive()

func _complete_challenge(c: Dictionary) -> void:
	(state()["chall"] as Array).append(str(c["id"]))
	push_unlock("feat", str(c["name"]), "Свершение", str(c.get("desc", "")), "f2c53d", str(c["name"]), "res://assets/ui/feats/%s.png" % str(c["id"]))
	grant_reward(c["reward"], "Свершение «%s»" % str(c["name"]))
	var done: int = (state()["chall"] as Array).size()
	if done >= 5:
		_game.unlock_achievement("feat_5")
	if done >= Content.CHALLENGES.size():
		_game.unlock_achievement("feat_all")
	_game.save_meta()

func archive_count(src: String) -> int:
	match src:
		"cards": return (_game.meta.get("cards_seen", []) as Array).size()
		"relics": return (_game.meta.get("relics_seen", []) as Array).size()
		"enemies": return (_game.meta.get("enemies_seen", []) as Array).size()
	return 0

func check_archive() -> void:
	var changed := false
	for a in Content.ARCHIVE:
		var aid: String = str(a["id"])
		if aid in state()["archive"]:
			continue
		if archive_count(str(a["src"])) >= int(a["count"]):
			(state()["archive"] as Array).append(aid)
			grant_reward(a["reward"], "Архив")
			changed = true
	if changed and (state()["archive"] as Array).size() >= Content.ARCHIVE.size():
		_game.unlock_achievement("archive_full")

# ------------------------------------------------------------------ обеты

func vow_available(vid: String) -> bool:
	var v: Dictionary = Content.VOWS.get(vid, {})
	if v.is_empty():
		return false
	var pack: int = int(v["pack"])
	if pack == 0:
		return true
	for n in Content.NODES:
		if str(n["kind"]) == "vows" and int(n["vow_pack"]) == pack:
			return owned(str(n["id"]))
	return false

func heat_cap() -> int:
	var cap: int = int(Content.BASE_HEAT_CAP)
	for n in Content.NODES:
		if str(n["kind"]) == "heat_cap" and owned(str(n["id"])):
			cap = maxi(cap, int(n["cap"]))
	return cap

func vow_rank(vid: String) -> int:
	return clampi(int(state()["vows"].get(vid, 0)), 0, int(Content.VOWS.get(vid, {}).get("max", 0)))

func heat_of(vows: Dictionary) -> int:
	var total := 0
	for vid in vows.keys():
		var v: Dictionary = Content.VOWS.get(str(vid), {})
		if v.is_empty():
			continue
		total += clampi(int(vows[vid]), 0, int(v["max"])) * int(v["heat"])
	return total

func heat() -> int:
	return heat_of(state()["vows"])

func echo_mult_for(h: int) -> float:
	if h == heat():
		return 1.0 + echo_total_pct() / 100.0
	return 1.0 + float(h) * float(Content.ECHO_PER_HEAT)

func set_vow(vid: String, rank: int) -> String:
	if _game.player_race != "" and not _hs().run_is_over():
		return "Обеты меняются только в главном меню."
	var v: Dictionary = Content.VOWS.get(vid, {})
	if v.is_empty() or not vow_available(vid):
		return "Этот обет ещё закрыт."
	rank = clampi(rank, 0, int(v["max"]))
	var vows: Dictionary = state()["vows"]
	var test: Dictionary = vows.duplicate()
	test[vid] = rank
	if heat_of(test) > heat_cap():
		return "Предел тяжести: %d." % heat_cap()
	vows[vid] = rank
	if rank == 0:
		vows.erase(vid)
	_game.save_meta()
	return ""

func clear_vows() -> void:
	state()["vows"] = {}
	_game.save_meta()

## Обеты ТЕКУЩЕГО забега (снимок, сделанный на старте).
func run_vows() -> Dictionary:
	var raw: Variant = _game.run_stats.get("vows", {})
	var out: Dictionary = {}
	if raw is Dictionary:
		for k in (raw as Dictionary).keys():
			if Content.VOWS.has(str(k)):
				out[str(k)] = clampi(int(raw[k]), 0, int(Content.VOWS[str(k)]["max"]))
	return out

func _vow_value(effect: String) -> int:
	var total := 0
	var rv: Dictionary = run_vows()
	for vid in rv.keys():
		var v: Dictionary = Content.VOWS[str(vid)]
		if str(v["effect"]) == effect:
			total += int(rv[vid]) * int(v["per"])
	return total + trial_mod(effect)

func run_heat() -> int:
	return heat_of(run_vows())

func vow_echo_mult() -> float:
	return 1.0 + _echo_pct_of(run_vows()) / 100.0

## Доля полного бонуса обета для ранга rank из max_rank (кривая из Content.ECHO_RANK_CURVE, 0..1).
func _curve_at(rank: int, max_rank: int) -> float:
	var curve: Array = Content.ECHO_RANK_CURVE
	if max_rank <= 0 or curve.size() < 2:
		return 0.0
	var pos: float = clampf(float(rank) / float(max_rank), 0.0, 1.0) * float(curve.size() - 1)
	var lo: int = clampi(int(floor(pos)), 0, curve.size() - 1)
	var hi: int = mini(lo + 1, curve.size() - 1)
	return lerpf(float(curve[lo]), float(curve[hi]), pos - float(lo))

## Процент Эха, который даёт обет vid на ранге rank. Низкие ранги дают мало, последние — много.
func vow_echo_pct(vid: String, rank: int) -> float:
	var v: Dictionary = Content.VOWS.get(vid, {})
	if v.is_empty() or rank <= 0:
		return 0.0
	var full: float = float(int(v["heat"]) * int(v["max"])) * float(Content.ECHO_FULL_PER_HEAT)
	return full * _curve_at(clampi(rank, 0, int(v["max"])), int(v["max"]))

## Для экрана обетов: total_pct — бонус текущего ранга, next_pct — прибавка за следующий ранг.
func vow_echo_info(vid: String, rank: int) -> Dictionary:
	var v: Dictionary = Content.VOWS.get(vid, {})
	if v.is_empty():
		return {"total_pct": 0.0, "next_pct": 0.0}
	var cur: float = vow_echo_pct(vid, rank)
	var nxt: float = 0.0
	if rank < int(v["max"]):
		nxt = vow_echo_pct(vid, rank + 1) - cur
	return {"total_pct": cur, "next_pct": nxt}

func _echo_pct_of(vows: Dictionary) -> float:
	var total := 0.0
	for vid in vows.keys():
		total += vow_echo_pct(str(vid), int(vows[vid]))
	return total

## Суммарная прибавка к Эху (в процентах) от обетов, выбранных сейчас в меню.
func echo_total_pct() -> float:
	return _echo_pct_of(state()["vows"])

func perk_bonus(key: String) -> float:
	var total := 0.0
	for n in Content.NODES:
		if str(n["kind"]) == "perk" and owned(str(n["id"])) and (n["eff"] as Dictionary).has(key):
			total += float(n["eff"][key])
	return total

# ------------------------------------------------------------------ старт забега

func field_notes() -> int:
	var seen: Variant = _game.meta.get("enemies_seen",[])
	if not (seen is Array): return 0
	var kinds := {}
	for record in _game._architecture_modules["quests"]._enemy_catalog():
		var species := str(record.get("name",""))
		if not species.is_empty() and species in seen: kinds[species] = true
	return kinds.size()

func apply_run_start() -> void:
	var contract := str(state().get("next_pact",""))
	if contract not in ["pact_1","pact_2","pact_3"] or not owned(contract): contract = ""
	_game.run_stats["seven_pact"] = contract
	_game.run_stats["seven_seen"] = field_notes()
	if owned("legacy_4"): _game.gold += 12
	if owned("legacy_5"):
		_game.player_max_hp += 2
		_game.player_hp = mini(_game.player_max_hp, _game.player_hp + 2)
	if contract != "" and owned("bond_5"): _game.gold += 15
	if owned("legacy_1"):
		if _game._hero_title() == "ЭЙРА": _game.gold += 24
		else:
			_game.player_max_hp += 4
			_game.player_hp = mini(_game.player_max_hp,_game.player_hp+4)
	if contract == "pact_2":
		_game.gold += 100
		_game.player_max_hp = maxi(1,_game.player_max_hp-8)
		_game.player_hp = mini(_game.player_hp,_game.player_max_hp)
	if contract != "": _game._architecture_modules["ui_notices"].show_banner(str(node_def(contract)["n"]),"Договор на весь забег")
	if owned("watch_0"): _game.gold += 10
	var st: Dictionary = state()
	var vows: Dictionary = {}
	for vid in (st["vows"] as Dictionary).keys():
		if vow_available(str(vid)) and Content.VOWS.has(str(vid)):
			vows[str(vid)] = vow_rank(str(vid))
	while heat_of(vows) > heat_cap() and not vows.is_empty():
		vows.erase(vows.keys()[0])
	_game.run_stats["vows"] = vows
	_game.run_stats["heat"] = heat_of(vows)
	_game.run_stats["race_rarity"] = str(_game.RACES.get(_game.player_race, {}).get("rarity", ""))
	_battle = {}
	for n in Content.NODES:
		if not owned(str(n["id"])):
			continue
		match str(n["kind"]):
			"perk": _hs()._apply_effect(n["eff"])
			"relic_gift": await _grant_relic_gift(n)
			"card_gift": _grant_card_gift(n)
			"forge_gift": _grant_forge_gift()
	await _spin_wheel()
	_apply_vows_at_start(vows)
	if heat_of(vows) > 0:
		_game.unlock_achievement("vow_first")
	for vid2 in vows.keys():
		if int(vows[vid2]) >= int(Content.VOWS[str(vid2)]["max"]):
			_game.unlock_achievement("vow_max_rank")
	_game.update_ui()

func _relic_candidates(max_rank: int, school: bool) -> Array:
	var pool: Array = []
	var want: String = ""
	if school:
		var hname: String = str(_game._race_heritage(_game.player_race))
		if hname == "Наследие золота": want = "gold"
		elif hname == "Наследие случая": want = "dice"
		else:
			var syn: Variant = _game._architecture_modules.get("synergy")
			if syn != null: want = str(syn.dominant_archetype())
	for rn in _game.RELICS.keys():
		var rname: String = str(rn)
		if rname in _game.relics or not relic_open(rname):
			continue
		if bool(_game.RELICS[rname].get("cursed", false)):
			continue
		if int(RARITY_RANK.get(str(_game.RELICS[rname].get("rarity", "common")), 0)) > max_rank:
			continue
		pool.append(rname)
	if school and want != "":
		var filtered: Array = pool.filter(func(r): return str(_game.RELICS[r].get("arch", "")) == want)
		if not filtered.is_empty():
			return filtered
	return pool

func _grant_relic_gift(n: Dictionary) -> void:
	var pool: Array = _relic_candidates(int(RARITY_RANK.get(str(n["rarity_max"]), 0)), bool(n.get("school", false)))
	if pool.is_empty():
		return
	pool.shuffle()
	var pick: int = int(n.get("pick", 1))
	if pick <= 1:
		_game._obtain_relic(str(pool[0]))
		return
	var options: Array = []
	for i in mini(pick, pool.size()):
		var rd: Dictionary = _game.RELICS[str(pool[i])]
		options.append({"name": str(pool[i]), "desc": str(rd.get("desc", "")), "rarity": str(rd.get("rarity", "common"))})
	var chosen: int = await _game._architecture_modules["hall_ui"].pick_one("ВЫБОР ПРЕДКА", "Выбери реликвию, которая начнёт этот забег.", options, false)
	_game._obtain_relic(str(options[clampi(chosen, 0, options.size() - 1)]["name"]))

func _grant_card_gift(n: Dictionary) -> void:
	var pool: Array = []
	for k in _game.CARDS.keys():
		var info: Dictionary = _game.CARDS[k]
		if bool(info.get("curse", false)) or str(info.get("rarity", "")) != str(n.get("rarity", "rare")):
			continue
		if not _game._card_allowed_for_selected_heritage(str(k)):
			continue
		pool.append(str(k))
	if pool.is_empty():
		return
	var card_name: String = str(pool[randi() % pool.size()])
	_game.deck.append(card_name)
	_notice("Дар предков: в колоду добавлена карта «%s»." % card_name)

func _grant_forge_gift() -> void:
	var idxs: Array = []
	for i in _game.deck.size():
		var cname: String = str(_game.deck[i])
		if cname.ends_with("+") or bool(_game.card_info(cname).get("curse", false)):
			continue
		idxs.append(i)
	if idxs.is_empty():
		return
	var at: int = int(idxs[randi() % idxs.size()])
	var old: String = str(_game.deck[at])
	_game.deck[at] = _game.upgrade_card(old)
	_notice("Предковая ковка: «%s» улучшена." % old)

# ------------------------------------------------------------------ колесо предков

func _wheel_level() -> int:
	var lv := 0
	for n in Content.NODES:
		if str(n["kind"]) == "wheel" and owned(str(n["id"])):
			lv = maxi(lv, int(n["level"]))
	return lv

func _wheel_count() -> int:
	var cnt := 1
	for n in Content.NODES:
		if str(n["kind"]) == "wheel_count" and owned(str(n["id"])):
			cnt = maxi(cnt, int(n["count"]))
	return cnt

func _draw_boons(count: int, level: int) -> Array:
	var pool: Array = []
	for b in Content.BOONS:
		if int(b["tier"]) <= level:
			pool.append(b)
	var out: Array = []
	var reserved: Array = []
	var available_slots: int = maxi(0, _game.MAX_POTIONS - _game.potions.size())
	var guard := 0
	while out.size() < count and not pool.is_empty() and guard < 100:
		guard += 1
		var total := 0
		for b2 in pool: total += int(b2["w"])
		var roll: int = randi() % maxi(1, total)
		var acc := 0
		for b3 in pool:
			acc += int(b3["w"])
			if roll < acc:
				var final_boon := _resolve_gift(b3, reserved, available_slots)
				if not final_boon.is_empty():
					out.append(final_boon)
					if not owned("w_pick"):
						available_slots -= int(final_boon.get("bottles", []).size())
					if final_boon.has("relic_name"): reserved.append(final_boon["relic_name"])
				pool.erase(b3)
				break
	return out

func _resolve_gift(raw: Dictionary, reserved: Array, free_slots: int) -> Dictionary:
	var gift: Dictionary = raw.duplicate(true)
	var pool: Array = []
	match str(gift["kind"]):
		"card":
			for k in _game.CARDS:
				var info: Dictionary = _game.CARDS[k]
				if not info.get("curse",false) and info.get("rarity", "") == gift["rarity"] and _game._card_allowed_for_selected_heritage(str(k)): pool.append(k)
			if pool.is_empty(): return {}
			gift["card_name"] = pool.pick_random()
			gift["desc"] = "В колоду: «%s»." % gift["card_name"]
		"relic":
			pool = _relic_candidates(int(RARITY_RANK.get(str(gift["rarity_max"]),0)), false)
			for taken in reserved: pool.erase(taken)
			if pool.is_empty(): return {}
			gift["relic_name"] = pool.pick_random()
			gift["desc"] = "Реликвия: «%s»." % gift["relic_name"]
		"upgrade":
			for i in _game.deck.size():
				var card: String = str(_game.deck[i])
				if not card.ends_with("+") and not _game.card_info(card).get("curse",false): pool.append(i)
			if pool.is_empty(): return {}
			gift["upgrade_at"] = pool.pick_random()
			gift["desc"] = "Улучшить: «%s» → «%s+»." % [_game.deck[gift["upgrade_at"]],_game.deck[gift["upgrade_at"]]]
		"eff":
			var amount: int = int(gift["eff"].get("potion",0))
			if amount > 0:
				if free_slots < amount: return {}
				pool = _game._architecture_modules["relic_fx"].reward_potion_pool()
				if pool.is_empty(): return {}
				var bottles: Array[String] = []
				for i in amount: bottles.append(str(pool.pick_random()))
				gift["bottles"] = bottles
				gift["desc"] = "В сумку: " + ", ".join(bottles) + "."
	return gift

func _spin_wheel() -> void:
	var level: int = _wheel_level()
	if level <= 0:
		return
	var has_pick: bool = owned("w_pick")
	var count: int = 3 if has_pick else _wheel_count()
	var boons: Array = _draw_boons(count, level)
	if boons.is_empty():
		return
	var can_reroll: bool = owned("w_reroll")
	var options: Array = []
	for b in boons:
		options.append({"id": b["id"], "name": str(b["name"]), "desc": str(b["desc"]), "rarity": ["common", "rare", "epic"][clampi(int(b["tier"]) - 1, 0, 2)]})
	var ui: Variant = _game._architecture_modules["hall_ui"]
	var chosen: int = -1
	if has_pick:
		var res: Dictionary = await ui.pick_one_ex("КОЛЕСО ПРЕДКОВ", "Колесо остановилось. Выбери один дар.", options, can_reroll)
		if bool(res.get("reroll", false)):
			boons = _draw_boons(count, level)
			options.clear()
			for b2 in boons:
				options.append({"id": b2["id"], "name": str(b2["name"]), "desc": str(b2["desc"]), "rarity": ["common", "rare", "epic"][clampi(int(b2["tier"]) - 1, 0, 2)]})
			res = await ui.pick_one_ex("КОЛЕСО ПРЕДКОВ", "Новый расклад. Выбери один дар.", options, false)
		chosen = int(res.get("index", 0))
		_apply_boon(boons[clampi(chosen, 0, boons.size() - 1)])
		return
	var accept: Dictionary = await ui.show_wheel_result("КОЛЕСО ПРЕДКОВ", options, can_reroll)
	if bool(accept.get("reroll", false)):
		boons = _draw_boons(count, level)
		options.clear()
		for b3 in boons:
			options.append({"id": b3["id"], "name": str(b3["name"]), "desc": str(b3["desc"]), "rarity": ["common", "rare", "epic"][clampi(int(b3["tier"]) - 1, 0, 2)]})
		await ui.show_wheel_result("КОЛЕСО ПРЕДКОВ", options, false)
	for b4 in boons:
		_apply_boon(b4)

func _apply_boon(b: Dictionary) -> void:
	if b.has("bottles"):
		for bottle in b["bottles"]:
			if _game.potions.size() < _game.MAX_POTIONS: _game.potions.append(str(bottle))
	elif b.has("card_name"):
		_game.deck.append(str(b["card_name"]))
	elif b.has("relic_name"):
		_game._obtain_relic(str(b["relic_name"]))
	elif b.has("upgrade_at"):
		var at: int = int(b["upgrade_at"])
		if at >= 0 and at < _game.deck.size(): _game.deck[at] = _game.upgrade_card(str(_game.deck[at]))
	elif b.get("kind", "") == "eff":
		_hs()._apply_effect(b["eff"])

func _apply_vows_at_start(vows: Dictionary) -> void:
	var poor: int = _vow_value("poor")
	if poor > 0:
		_game.gold = maxi(0, int(_game.gold) - poor)
	var curses: int = _vow_value("curse_cards")
	for i in curses:
		_game.deck.append("Проклятие")
	var frail: int = _vow_value("frail")
	if frail > 0:
		_game.player_max_hp = maxi(10, int(round(float(_game.player_max_hp) * (1.0 - float(frail) / 100.0))))
		_game.player_hp = mini(_game.player_hp, _game.player_max_hp)

# ------------------------------------------------------------------ бой: игрок

func _ensure_battle() -> void:
	if _battle.is_empty():
		_battle = {"turn": 0, "rerolls": _reroll_pool(), "last_pips": 0, "dice_turn": -1, "aura": 0}

func _reroll_pool() -> int:
	var n: int = int(_hs().bonus("dice_reroll")) + int(_game._relic_value("dice_reroll"))
	if str(_game.player_race) == "Шулер":
		n += 1
	return n

func on_battle_start_player() -> void:
	_battle = {"turn": 0, "rerolls": _reroll_pool(), "last_pips": 0, "dice_turn": -1, "aura": 0}
	var gold_units: int = int(_game.gold) / 25
	var block := 2 if owned("watch_1") else 0
	if owned("watch_2") and _game.player_hp * 3 <= _game.player_max_hp: block += 4
	var known := int(_game.run_stats.get("seven_seen",0))
	var book: Variant = _game.run_stats.get("seven_forge", {})
	var forged: int = book.size() if book is Dictionary else 0
	var rooms := int(_game.run_stats.get("seven_room", 0))
	if forged >= 1 and owned("forge_4"): block += 2
	if forged >= 1 and owned("forge_5"): _game.player_thorns += 1
	if forged >= 2 and owned("forge_6"): _game.battle_strength += 1
	if rooms >= 1 and owned("secret_4"): block += 2
	if rooms >= 2 and owned("secret_5"): _game.player_thorns += 1
	if rooms >= 3 and owned("secret_6"): _game.battle_strength += 1
	if known >= 10 and owned("hunt_4"): block += 2
	if known >= 20 and owned("hunt_5"): _game.player_thorns += 1
	if known >= 40 and owned("hunt_6"): block += 4
	if owned("legacy_6"):
		if _game._hero_title() == "ЭЙРА": block += 3
		else: _game.player_thorns += 2
	if _game.run_stats.get("seven_pact", "") != "":
		if owned("bond_4"): block += 2
		if owned("bond_6"): _game.player_thorns += 2
	if _game.player_hp * 2 <= _game.player_max_hp and owned("fate_4"): block += 3
	if _game.player_hp == _game.player_max_hp and owned("fate_5"): block += 2
	if _game.player_hp * 4 <= _game.player_max_hp and owned("fate_6"): _game.battle_strength += 1
	if known >= 5 and owned("hunt_1"): block += 2
	if known >= 15 and owned("hunt_2"): _game.player_thorns += 2
	if known >= 30 and owned("hunt_3"): _game.battle_strength += 1
	if owned("legacy_2"):
		if _game._hero_title() == "ЭЙРА": _game.battle_strength += 1
		else: block += 4
	if _game.run_stats.get("seven_pact","") == "pact_1": _game.battle_strength += 2
	var hk: int = int(_hs().bonus("gold_block"))
	if hk > 0:
		block += mini(gold_units * hk, 8 * hk)
	var ra: int = int(_game._relic_value("gold_armor"))
	if ra > 0:
		block += mini(gold_units * ra, 10)
	if block > 0:
		_game.player_block = int(_game.player_block) + block
	var weak: int = _vow_value("weak")
	if weak > 0:
		_game.player_weak = maxi(int(_game.player_weak), weak)

func on_turn_start() -> void:
	_ensure_battle()
	_battle["turn"] = int(_battle["turn"]) + 1
	if int(_battle["turn"]) == 1:
		if owned("legacy_3"):
			if _game._hero_title() == "ЭЙРА": _game.energy += 1
			else: _game.player_thorns += 3
		if owned("fate_3") and _game.player_hp * 2 <= _game.player_max_hp: _game.energy += 1
	var contract := str(_game.run_stats.get("seven_pact",""))
	if contract == "pact_3": _game.energy += 1
	var wound: int = _vow_value("wound") + (2 if contract == "pact_3" else (1 if contract == "pact_1" else 0))
	if wound > 0:
		_game.player_hp = maxi(1, int(_game.player_hp) - wound)
	var tired: int = _vow_value("tired")
	if tired > 0 and int(_battle["turn"]) >= 2:
		_game.energy = maxi(0, int(_game.energy) - tired)

# ------------------------------------------------------------------ бой: враги

func on_battle_start_enemies(is_boss: bool) -> void:
	# Игра не ведёт список увиденных врагов — заводим его сами, он нужен наградам Архива.
	var seen: Array = _game.meta.get("enemies_seen", []) if _game.meta.get("enemies_seen", []) is Array else []
	for en in _game.enemies:
		var en_name: String = str(en.get("name", ""))
		if en_name != "" and not (en_name in seen):
			seen.append(en_name)
	_game.meta["enemies_seen"] = seen
	check_archive()
	var hp_pct: int = _vow_value("enemy_hp") + (_vow_value("boss_hp") if is_boss else 0)
	var dmg_pct: int = _vow_value("enemy_dmg")
	var block: int = _vow_value("enemy_block")
	for i in _game.enemies.size():
		var e: Dictionary = _game.enemies[i]
		if hp_pct > 0:
			e["max_hp"] = maxi(1, int(round(float(e["max_hp"]) * (1.0 + float(hp_pct) / 100.0))))
			e["hp"] = e["max_hp"]
		if dmg_pct > 0:
			e["dmg"] = maxi(1, int(round(float(e["dmg"]) * (1.0 + float(dmg_pct) / 100.0))))
		if block > 0:
			e["block"] = int(e.get("block", 0)) + block
		_game.enemies[i] = e
	var chance: int = _vow_value("reinforce")
	if chance > 0 and not is_boss and _game.enemies.size() < 4 and randi() % 100 < chance:
		var first: Dictionary = _game.enemies[0]
		if first.has("name"):
			var extra: Dictionary = _game._make_enemy_from_name(str(first["name"]))
			extra["max_hp"] = maxi(1, int(float(extra["max_hp"]) * 0.6))
			extra["hp"] = extra["max_hp"]
			extra["dmg"] = maxi(1, int(float(extra["dmg"]) * 0.7))
			_game.enemies.append(extra)

# ------------------------------------------------------------------ победа, лагерь, цены

func loot_mod(loot: int) -> int:
	var cut: int = _vow_value("loot")
	if cut <= 0:
		return loot
	return maxi(1, int(round(float(loot) * (1.0 - float(cut) / 100.0))))

func rest_mod(heal: int) -> int:
	var cut: int = _vow_value("rest")
	if cut <= 0:
		return heal
	return maxi(1, int(round(float(heal) * (1.0 - float(cut) / 100.0))))

func price_mod(price: int) -> int:
	var up: int = _vow_value("shop_price")
	if up <= 0:
		return price
	return int(round(float(price) * (1.0 + float(up) / 100.0)))

## Золото и потери после победы (вызывается после начисления добычи). Возвращает изменение кошелька.
func victory_delta() -> int:
	var delta := 0
	delta += int(_hs().bonus("gold_hit")) + int(_game._relic_value("gold_victory"))
	if int(_game._relic_value("gold_card_pct")) > 0:
		delta += 8
	var pct: int = int(_hs().bonus("gold_interest"))
	if pct > 0:
		delta += mini(12, int(float(_game.gold) * float(pct) / 100.0))
	var rpct: int = int(_game._relic_value("gold_interest_relic"))
	if rpct > 0:
		delta += mini(10, int(float(_game.gold) * float(rpct) / 100.0))
	var tax: int = _vow_value("tax")
	if tax > 0:
		delta -= int(float(_game.gold + maxi(0, delta)) * float(tax) / 100.0)
	var bleed: int = _vow_value("bleed_after")
	if bleed > 0:
		_game.player_hp = maxi(1, int(_game.player_hp) - bleed)
	return maxi(delta, -int(_game.gold))

func attack_bonus_extra() -> int:
	var units: int = int(_game.gold) / 25
	var bonus := 0
	var k: int = int(_hs().bonus("gold_dmg"))
	if k > 0:
		bonus += mini(units * k, 8 + 4 * (k - 1))
	var rk: int = int(_game._relic_value("gold_atk"))
	if rk > 0:
		bonus += mini(int(_game.gold) / 50 * rk, 6)
	return bonus

# ------------------------------------------------------------------ карты «Азарт» и «Золото»

func _gold_pct() -> int:
	var pct: int = int(_game._relic_value("gold_card_pct"))
	if str(_game.player_race) == "Мидас":
		pct += 25
	return pct

## Вызывается из play_card после списания карты. Возвращает инфо с доброшенными числами.
func resolve_card(info: Dictionary) -> Dictionary:
	_ensure_battle()
	var out: Dictionary = info.duplicate(true)
	var aura: int = int(_battle.get("aura", 0))
	if aura > 0:
		_game.gold = int(_game.gold) + aura
	var arch: String = str(out.get("arch", ""))
	if out.has("roll"):
		counter_add("dice_cards")
		await _resolve_dice(out)
		evaluate_challenges()
	elif arch == "gold":
		counter_add("gold_cards")
		_resolve_gold(out)
		if counter("gold_cards") >= 30:
			_game.unlock_achievement("gold_cards_30")
		evaluate_challenges()
	return out

## Порог «N+ на d6» переводится на любой кубик: на d20 пятёрка d6 — это 17+, на d100 — 84+.
func _scaled_thr(thr: int, sides: int) -> int:
	return int(ceil(float(thr) * float(sides) / 6.0))

## Очки броска: d6 и d20 считаются по грани, d100 — десятками (1–10), чтобы числа не взрывались.
func _face_pips(face: int, sides: int) -> int:
	if sides >= 100:
		return int(ceil(float(face) / 10.0))
	return face

func _resolve_dice(out: Dictionary) -> void:
	var sides: int = clampi(int(out.get("roll", 6)), 2, 100)
	if sides != 6 and sides != 20 and sides != 100:
		sides = 6
	var rolls: int = int(out.get("rolls", 1))
	if int(_battle["dice_turn"]) != int(_battle["turn"]):
		_battle["dice_turn"] = int(_battle["turn"])
		rolls += int(_game._relic_value("dice_extra"))
	rolls = clampi(rolls, 1, 4)
	var floor_v: int = clampi(int(_hs().bonus("dice_floor")) + int(_game._relic_value("dice_floor")), 1, 5)
	# Минимальная грань растёт пропорционально размеру кубика.
	var floor_s: int = int(ceil(float(floor_v - 1) * float(sides) / 6.0)) + 1
	var plus: int = int(_hs().bonus("dice_plus")) + int(_game._relic_value("dice_plus"))
	var star_pct: float = (_hs().bonus("dice_crit_pct") + float(_game._relic_value("dice_crit_pct"))) / 100.0
	var force_star: bool = bool(out.get("force_star", false))
	var seqs: Array = []
	var pips := 0
	var best := 0
	var faces: Array = []
	var low_cut: int = maxi(1, int(floor(float(sides) / 3.0)))   # d6: 1–2, d20: 1–6, d100: 1–33
	for i in rolls:
		var seq: Array = []
		var r: Dictionary = _roll_die(floor_s, star_pct, force_star, sides)
		seq.append(r)
		if int(r["face"]) <= low_cut and int(_battle["rerolls"]) > 0:
			_battle["rerolls"] = int(_battle["rerolls"]) - 1
			r = _roll_die(floor_s, star_pct, force_star, sides)
			seq.append(r)
		seqs.append(seq)
		var face: int = int(r["face"])
		faces.append(face)
		best = maxi(best, face)
		var p: int = _face_pips(face, sides) + plus
		if bool(r["star"]):
			p *= 2
		pips += p
		if sides == 6:
			counter_add("d6_rolls")
			if face == 6:
				counter_add("d6_six")
		elif sides == 20:
			counter_add("d20_rolls")
			if face == 20:
				counter_add("d20_nat20")
		else:
			counter_add("d100_rolls")
			if face == 100:
				counter_add("d100_max")
	if counter("d6_rolls") >= 50: _game.unlock_achievement("d6_rolls_50")
	if counter("d6_six") >= 10: _game.unlock_achievement("d6_six_10")
	if counter("d20_nat20") >= 3: _game.unlock_achievement("d20_nat20_3")
	if counter("d100_max") >= 1: _game.unlock_achievement("d100_max_1")
	await _animate_dice(seqs, sides)
	if int(_game._relic_value("dice_heal")) > 0:
		_game.player_hp = mini(int(_game.player_max_hp), int(_game.player_hp) + int(_game._relic_value("dice_heal")) * rolls)
	var last: int = int(_battle["last_pips"])
	_battle["last_pips"] = pips
	_fold_pips(out, pips, faces, best, last, sides)
	_game.float_text(Vector2(_game.VW * 0.5 - 60.0, _game.VH * 0.26), "d%d: %s  →  %d" % [sides, " + ".join(faces.map(func(f): return str(f))), pips], Color("e8d4ff"))

func _roll_die(floor_v: int, star_pct: float, force_star: bool, sides: int = 6) -> Dictionary:
	var face: int = maxi(randi_range(1, sides), floor_v)
	face = mini(face, sides)
	var star: bool = face == sides and (force_star or randf() < star_pct)
	return {"face": face, "star": star}

func _fold_pips(out: Dictionary, pips: int, faces: Array, best: int, last_pips: int, sides: int = 6) -> void:
	if int(out.get("dmg_pip", 0)) > 0: out["dmg"] = int(out.get("dmg", 0)) + int(out["dmg_pip"]) * pips
	if int(out.get("block_pip", 0)) > 0: out["block"] = int(out.get("block", 0)) + int(out["block_pip"]) * pips
	if int(out.get("heal_pip", 0)) > 0: out["heal"] = int(out.get("heal", 0)) + int(out["heal_pip"]) * pips
	if int(out.get("poison_pip", 0)) > 0: out["poison"] = int(out.get("poison", 0)) + int(out["poison_pip"]) * pips
	if int(out.get("gold_pip", 0)) > 0: _game.gold = int(_game.gold) + int(out["gold_pip"]) * pips
	if int(out.get("dmg_per_last_roll", 0)) > 0: out["dmg"] = int(out.get("dmg", 0)) + int(out["dmg_per_last_roll"]) * last_pips
	if int(out.get("on6_dmg", 0)) > 0 and best >= sides: out["dmg"] = int(out.get("dmg", 0)) + int(out["on6_dmg"])
	if int(out.get("double_bonus_dmg", 0)) > 0 and faces.size() >= 2 and faces.all(func(f): return int(f) == int(faces[0])):
		out["dmg"] = int(out.get("dmg", 0)) + int(out["double_bonus_dmg"])
	# d20: «натуральная 20» и «провал» (1) — отдельные эффекты карт.
	if int(out.get("nat20_dmg", 0)) > 0 and faces.has(20): out["dmg"] = int(out.get("dmg", 0)) + int(out["nat20_dmg"])
	if int(out.get("nat1_block", 0)) > 0 and faces.has(1): out["block"] = int(out.get("block", 0)) + int(out["nat1_block"])
	# d100: «куш» (96+) и «осечка» (≤10).
	if int(out.get("jackpot_gold", 0)) > 0 and best >= 96: _game.gold = int(_game.gold) + int(out["jackpot_gold"])
	if int(out.get("jackpot_dmg", 0)) > 0 and best >= 96: out["dmg"] = int(out.get("dmg", 0)) + int(out["jackpot_dmg"])
	if int(out.get("miss_block", 0)) > 0 and best <= 10: out["block"] = int(out.get("block", 0)) + int(out["miss_block"])
	if int(out.get("energy_if", 0)) > 0 and best >= _scaled_thr(int(out["energy_if"]), sides): _game.energy = int(_game.energy) + 1
	if int(out.get("draw_if", 0)) > 0 and best >= _scaled_thr(int(out["draw_if"]), sides): out["draw"] = int(out.get("draw", 0)) + int(out.get("draw_if_n", 1))
	if int(out.get("reroll_gain", 0)) > 0: _battle["rerolls"] = int(_battle["rerolls"]) + int(out["reroll_gain"])
	for k in ["roll", "rolls", "dmg_pip", "block_pip", "heal_pip", "poison_pip", "gold_pip", "nat20_dmg", "nat1_block", "jackpot_gold", "jackpot_dmg", "miss_block"]:
		out.erase(k)

func _animate_dice(seqs: Array, sides: int = 6) -> void:
	if _game == null or not (_game is Node) or not _game.is_inside_tree():
		return
	var layer := Control.new()
	layer.name = "D6RollLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 260
	layer.z_as_relative = false
	_game.add_child(layer)
	var n: int = seqs.size()
	var die_size := 124.0 if sides == 6 else 150.0
	var gap := 22.0
	var x0: float = (_game.VW - (float(n) * die_size + float(n - 1) * gap)) * 0.5
	var dice: Array = []
	for i in n:
		var d: Control = DieScript.new() if sides == 6 else BigDieScript.new()
		if sides != 6:
			d.set("sides", sides)
		d.size = Vector2(die_size, die_size)
		d.position = Vector2(x0 + float(i) * (die_size + gap), _game.VH * 0.30)
		layer.add_child(d)
		dice.append(d)
	var steps := 0
	for s in seqs:
		steps = maxi(steps, (s as Array).size())
	for step in steps:
		for i2 in n:
			var seq: Array = seqs[i2]
			if step < seq.size():
				(dice[i2] as Control).call("roll_to", int(seq[step]["face"]), _game.dice_time(0.5 + 0.1 * float(i2)))
		await _game.get_tree().create_timer(_game.dice_time(0.62 + 0.1 * float(n))).timeout
		for i3 in n:
			var seq3: Array = seqs[i3]
			if step < seq3.size() and bool(seq3[step]["star"]):
				(dice[i3] as Control).call("set_rim", Color("fff1a0"), 7.0)
				(dice[i3] as Control).call("set_glow", 1.0)
		if step + 1 < steps:
			await _game.get_tree().create_timer(_game.dice_time(0.35)).timeout
	await _game.get_tree().create_timer(_game.dice_time(0.38)).timeout
	if is_instance_valid(layer):
		layer.queue_free()

func _resolve_gold(out: Dictionary) -> void:
	var gold: int = int(_game.gold)
	var cap: int = int(out.get("gold_cap", 8))
	var units: int = mini(gold / 25, cap)
	var spent := 0
	if int(out.get("spend", 0)) > 0:
		spent = mini(int(out["spend"]), gold)
		_game.gold = gold - spent
	var units5: int = spent / 5
	var mult: float = 1.0 + float(_gold_pct()) / 100.0
	var dmg: int = int(out.get("dmg", 0)) + int(out.get("dmg_per_gold", 0)) * units + int(out.get("dmg_per_spent", 0)) * units5
	var block: int = int(out.get("block", 0)) + int(out.get("block_per_gold", 0)) * units + int(out.get("block_per_spent", 0)) * units5
	var heal: int = int(out.get("heal", 0)) + int(out.get("heal_per_gold", 0)) * units + int(out.get("heal_per_spent", 0)) * units5
	if out.has("dmg") or int(out.get("dmg_per_gold", 0)) > 0:
		out["dmg"] = int(ceil(float(dmg) * mult))
	if block > 0:
		out["block"] = int(ceil(float(block) * mult))
	if heal > 0:
		out["heal"] = int(ceil(float(heal) * mult))
	if int(out.get("gold_gain", 0)) > 0:
		_game.gold = int(_game.gold) + int(out["gold_gain"])
	if int(out.get("interest", 0)) > 0:
		_game.gold = int(_game.gold) + mini(15, int(float(_game.gold) * float(out["interest"]) / 100.0))
	if int(out.get("gold_aura", 0)) > 0:
		_battle["aura"] = int(_battle.get("aura", 0)) + int(out["gold_aura"])
	for k in ["dmg_per_gold", "block_per_gold", "heal_per_gold", "spend", "dmg_per_spent", "block_per_spent", "heal_per_spent", "gold_gain", "interest", "gold_aura", "gold_cap"]:
		out.erase(k)


# ------------------------------------------------------------------ испытания (бесплатные забеги)

func trial_defs() -> Array:
	return Content.TRIALS

func trial_def(tid: String) -> Dictionary:
	for t in Content.TRIALS:
		if str(t["id"]) == tid:
			return t
	return {}

func trial_stat(tid: String) -> Dictionary:
	var row: Variant = state()["trials"].get(tid, {})
	if not (row is Dictionary):
		return {"wins": 0, "best_floor": 0}
	return {"wins": int(row.get("wins", 0)), "best_floor": int(row.get("best_floor", 0))}

func trial_done(tid: String) -> bool:
	return int(trial_stat(tid)["wins"]) > 0

func trials_done_count() -> int:
	var n := 0
	for t in Content.TRIALS:
		if trial_done(str(t["id"])):
			n += 1
	return n

## Идёт ли сейчас испытание (его id записан в статистике забега). Пусто — обычный забег.
func active_trial_id() -> String:
	return str(_game.run_stats.get("trial", ""))

func active_trial() -> Dictionary:
	var tid: String = active_trial_id()
	return trial_def(tid) if tid != "" else {}

func can_start_trial() -> String:
	if _game.player_race != "" and not _hs().run_is_over():
		return "Сначала закончите текущий забег."
	return ""

## Запоминает выбранное испытание. Забег начнёт экран через _game._leave_title_and_start(true),
## а apply_trial_start() подхватит метку, как только игра создаст пустой забег.
func start_trial(tid: String) -> String:
	var err: String = can_start_trial()
	if err != "":
		return err
	if trial_def(tid).is_empty():
		return "Испытание не найдено."
	state()["pending_trial"] = {"id": tid, "stamp": Time.get_unix_time_from_system()}
	_game.save_meta()
	return ""

## Кооператив: хозяин уже выбрал испытание, новый забег стартует прямо сейчас у обоих игроков.
## Старый забег всё равно будет стёрт (_leave_title_and_start(true)), поэтому проверка
## «сначала закончите текущий забег» тут не нужна: из-за неё испытание молча терялось,
## если игрок вышел в лобби из незавершённого забега (player_race оставался заполненным).
## tid == "" — обычный кооп-забег: старая метка испытания (например, из одиночной игры) снимается.
func start_trial_for_coop(tid: String) -> String:
	if tid == "":
		cancel_pending_trial()
		return ""
	if trial_def(tid).is_empty():
		cancel_pending_trial()
		return "Испытание не найдено (у игроков разные версии игры?)."
	state()["pending_trial"] = {"id": tid, "stamp": Time.get_unix_time_from_system()}
	_game.save_meta()
	return ""

## Метка ожидающего испытания (снимается при старте забега или по таймауту).
func pending_trial_id() -> String:
	var p: Variant = state().get("pending_trial", null)
	if not (p is Dictionary):
		return ""
	if Time.get_unix_time_from_system() - float(p.get("stamp", 0.0)) > TRIAL_PENDING_SEC:
		state().erase("pending_trial")
		return ""
	return str(p.get("id", ""))

func cancel_pending_trial() -> void:
	if state().has("pending_trial"):
		state().erase("pending_trial")
		_game.save_meta()

## Вызывается вместо выбора расы, если запущено испытание. Возвращает true, если испытание применено.
func apply_trial_start() -> bool:
	var tid: String = pending_trial_id()
	if tid == "":
		return false
	var t: Dictionary = trial_def(tid)
	state().erase("pending_trial")
	if t.is_empty():
		return false
	_game.run_stats["trial"] = tid
	_game.run_stats["vows"] = {}
	_game.run_stats["heat"] = 0
	var rname: String = str(t["race"])
	_game.player_race = rname
	_game.deck = (t["deck"] as Array).duplicate()
	_game.hand.clear()
	_game.discard.clear()
	_game.exhaust_pile.clear()
	_game.starter_deck_seeded = true
	_game._apply_race(rname)
	var progress: Dictionary = _game._ensure_race_progress(rname)
	progress["points"] = int(progress.get("points", 0)) + 1
	_game._store_race_progress(rname, progress)
	_game._apply_saved_race_progress()
	_game._architecture_modules["heritage"].apply_all()
	var mods: Dictionary = t.get("mods", {})
	var curses: int = int(mods.get("curse_cards", 0))
	for i in curses:
		_game.deck.append("Проклятие")
	var sr: String = str(t.get("start_relic", ""))
	if sr != "" and _game.RELICS.has(sr) and not (sr in _game.relics):
		_game._obtain_relic(sr)
	_battle = {}
	return true

## Значение усложнения испытания (те же ключи, что у эффектов обетов).
func trial_mod(effect: String) -> int:
	var t: Dictionary = active_trial()
	if t.is_empty():
		return 0
	return int((t["mods"] as Dictionary).get(effect, 0))

## Разрешена ли карта наградами текущего испытания. Вне испытания всегда true.
func trial_card_allowed(card_name: String) -> bool:
	var t: Dictionary = active_trial()
	if t.is_empty():
		return true
	var base: String = card_name.trim_suffix("+")
	if base in (t["pool_cards"] as Array):
		return true
	if not _game.CARDS.has(base):
		return false
	var info: Dictionary = _game.CARDS[base]
	if bool(info.get("curse", false)):
		return false
	return str(info.get("arch", "")) in (t["pool_arch"] as Array)

## Реликвия принадлежит набору текущего испытания (её архетип или явный список).
func trial_owns_relic(relic_name: String) -> bool:
	var t: Dictionary = active_trial()
	if t.is_empty():
		return false
	if relic_name in (t["relics"] as Array):
		return true
	if not _game.RELICS.has(relic_name):
		return false
	return str(_game.RELICS[relic_name].get("arch", "")) in (t["relic_arch"] as Array)

## Разрешена ли реликвия наградами текущего испытания.
func trial_relic_allowed(relic_name: String) -> bool:
	var t: Dictionary = active_trial()
	if t.is_empty():
		return true
	if relic_name in (t["relics"] as Array):
		return true
	if not _game.RELICS.has(relic_name):
		return false
	return str(_game.RELICS[relic_name].get("arch", "")) in (t["relic_arch"] as Array)

## Этаж, на котором засчитывается испытание: дойти до конца 50-го этажа (победа) или погибнуть на нём/позже.
const TRIAL_FLOOR := 50

## Проверяется после каждой победы в бою. Испытание засчитывается, когда пройден 50-й этаж;
## забег при этом НЕ обрывается — игра продолжается дальше как обычно. Всегда возвращает false.
func finish_trial_if_done() -> bool:
	var t: Dictionary = active_trial()
	if t.is_empty() or _game.run_finished:
		return false
	if bool(_game.run_stats.get("trial_awarded", false)):
		return false
	if int(_game.floor_num) - 1 < TRIAL_FLOOR:
		return false
	_award_trial(t)
	_game._show_dialogue("Испытание «%s» пройдено! Награда получена — забег продолжается." % str(t["name"]), 4.0)
	return false

## Выдаёт награду испытания (один раз за забег и один раз за первое прохождение).
func _award_trial(t: Dictionary) -> bool:
	if bool(_game.run_stats.get("trial_awarded", false)):
		return false
	_game.run_stats["trial_awarded"] = true
	var tid: String = str(t["id"])
	var row: Dictionary = {"wins": int(trial_stat(tid)["wins"]), "best_floor": int(trial_stat(tid)["best_floor"])}
	var first: bool = int(row["wins"]) == 0
	row["wins"] = int(row["wins"]) + 1
	state()["trials"][tid] = row
	if first:
		push_unlock("trial", str(t["name"]), "Испытание пройдено", "Первое прохождение: награда получена.", str(t["color"]), str(t["name"]), "res://assets/ui/trials/%s.png" % str(t.get("emblem", "")))
		grant_reward(t["reward"], "Испытание «%s»" % str(t["name"]))
		_game.unlock_achievement("trial_first")
		_game.unlock_achievement(str(t["ach"]))
		var n: int = trials_done_count()
		if n >= 3:
			_game.unlock_achievement("trial_3")
		if n >= Content.TRIALS.size():
			_game.unlock_achievement("trial_all")
	evaluate_challenges()
	_game.save_meta()
	return first

## Итог забега-испытания. Победа засчитывается, если забег дошёл до 50-го этажа:
## пройден 50-й этаж, пройдена вся игра или игрок погиб на 50-м этаже и позже.
func on_trial_end(outcome: String, rs: Dictionary) -> Dictionary:
	var t: Dictionary = active_trial()
	if t.is_empty():
		return {}
	var tid: String = str(t["id"])
	var cleared: int = clampi(int(_game.floor_num) - 1, 0, int(_game.MAX_FLOORS))
	var reached: int = clampi(int(_game.floor_num), 0, int(_game.MAX_FLOORS))
	var already: bool = bool(_game.run_stats.get("trial_awarded", false))
	var won: bool = already or outcome == "win" or reached >= TRIAL_FLOOR
	var first := false
	if won and not already:
		first = _award_trial(t)
	var row: Dictionary = {"wins": int(trial_stat(tid)["wins"]), "best_floor": int(trial_stat(tid)["best_floor"])}
	row["best_floor"] = maxi(int(row["best_floor"]), cleared)
	state()["trials"][tid] = row
	evaluate_challenges()
	_game.save_meta()
	return {"won": won, "first": first, "floor": reached, "need": TRIAL_FLOOR}

# ------------------------------------------------------------------ конец забега

func on_run_end(outcome: String, ending: String, race: String, rs: Dictionary) -> void:
	var st: Dictionary = state()
	if active_trial_id() != "":
		on_trial_end(outcome, rs)
		_game.save_meta()
		return
	var h: int = int(rs.get("heat", 0))
	if h > int(st["heat_best"]):
		st["heat_best"] = h
	if outcome == "win":
		var hname: String = str(_game._race_heritage(race)) if race != "" else ""
		if hname != "" and not (hname in st["win_heritages"]):
			(st["win_heritages"] as Array).append(hname)
		if h >= 10:
			_game.unlock_achievement("vow_heat_10")
		var rv_pct: float = _echo_pct_of(rs.get("vows", {}) if rs.get("vows", {}) is Dictionary else {})
		if rv_pct >= 50.0:
			_game.unlock_achievement("vow_echo_50")
		if race == "Мидас": _game.unlock_achievement("midas_win")
		if race == "Шулер": _game.unlock_achievement("gambler_win")
	for c in Content.CHALLENGES:
		var cid: String = str(c["id"])
		if challenge_done(cid) or str(c["kind"]) != "run":
			continue
		if str(c.get("outcome", "")) != outcome:
			continue
		if h < int(c.get("min_heat", 0)):
			continue
		if c.has("race") and str(c["race"]) != race:
			continue
		if c.has("heritages") and (st["win_heritages"] as Array).size() < int(c["heritages"]):
			continue
		_complete_challenge(c)
	evaluate_challenges()
	_game.save_meta()

func next_vault() -> int:
	var step := clampi(int(_game.run_stats.get("seven_room",0)),0,3) + 1
	if step > 3 or not owned("secret_"+str(step)): return 0
	_game.run_stats["seven_room"] = step
	return step
