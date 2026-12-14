#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Встраивает «Зал предков», обеты, архетипы «Азарт» и «Золото» в существующие файлы игры.

Что делает: точечно правит ~20 файлов проекта (подключает модули, вставляет вызовы в бой, награды,
магазин, выбор расы, меню, итоги забега) и дописывает новые записи в каталоги (карты, реликвии, расы,
достижения). Каждое место ищется по точному фрагменту; если фрагмент не найден или встречается не
один раз — установщик останавливается и ничего не пишет (откат). Повторный запуск безопасен.

Запуск (из папки Millennium_Rebirth_patch):
    python3 tools/apply_hooks.py --root /путь/к/репозиторию/game            # применить
    python3 tools/apply_hooks.py --root /путь/к/репозиторию/game --check    # только проверить
Новые файлы патча (game/scripts/..., game/assets/...) копируйте поверх проекта отдельно.
Нужен только стандартный Python 3.8+.
"""
import argparse
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PATCH_GAME = HERE.parent / "game"

CATALOG = "scripts/data/game_catalog_v55_3.gd"
F = {
    "catalog": CATALOG,
    "race_heritage": "assets/races/race_heritage_v43.gd",
    "portraits": "assets/races/race_portraits_v58.gd",
    "relic_icons": "assets/relics/relic_icons.gd",
    "heritage_icons": "scripts/data/heritage_icons.gd",
    "heritage": "scripts/systems/heritage_service.gd",
    "race": "scripts/systems/race_progression_service.gd",
    "relic_fx": "scripts/systems/relic_effects_service.gd",
    "room": "scripts/systems/room_action_service.gd",
    "deck": "scripts/systems/deck_system.gd",
    "combat": "scripts/systems/combat_system.gd",
    "reward": "scripts/systems/combat_reward_flow_service.gd",
    "heritage_ui": "scripts/ui/heritage_ui.gd",
    "art": "scripts/ui/game_icon_art_factory.gd",
    "bootstrap": "scripts/flow/game_bootstrap_service.gd",
    "flow": "scripts/flow/game_flow.gd",
    "persist": "scripts/services/run_persistence_service.gd",
}

T = "\t"


class PatchError(Exception):
    pass


# ---------------------------------------------------------------- вспомогательное

def replace_once(text: str, old: str, new: str, marker: str, label: str) -> str:
    """Заменяет ровно одно вхождение old на new. Если marker уже есть в тексте — правка уже сделана."""
    if marker in text:
        return text
    n = text.count(old)
    if n != 1:
        raise PatchError("%s: ожидалось ровно 1 вхождение фрагмента, найдено %d" % (label, n))
    return text.replace(old, new, 1)


def const_span(text: str, name: str, close: str = "}"):
    """(начало вставки, конец) для const NAME: позиция перед закрывающей скобкой в колонке 0."""
    m = re.search(r"^const %s\b[^\n]*\n" % re.escape(name), text, re.M)
    if not m:
        raise PatchError("не найдена константа %s" % name)
    close_at = text.find("\n" + close, m.end() - 1)
    if close_at < 0:
        raise PatchError("не найден конец константы %s" % name)
    return m.end(), close_at


def append_entries(text: str, name: str, lines, first_key: str, label: str,
                   close: str = "}", indent: str = T) -> str:
    """Дописывает строки-записи в конец словаря/массива константы. Идемпотентно по первому ключу."""
    if not lines:
        return text
    start, close_at = const_span(text, name, close)
    body = text[start:close_at]
    if first_key in body:
        return text
    prev = body.rstrip("\n")
    add = ""
    if prev.strip() and not prev.rstrip().endswith(",") and not prev.rstrip().endswith("{") and not prev.rstrip().endswith("["):
        add = ","
    out = [l if l.endswith(",") else l + "," for l in lines]
    return text[:start] + prev + add + "\n" + "\n".join(out) + text[close_at:]


def data_block(data: str, name: str, close: str = "}"):
    m = re.search(r"^const %s\b[^\n]*\n" % re.escape(name), data, re.M)
    if not m:
        raise PatchError("в meta_content_data.gd нет константы %s" % name)
    end = data.find("\n" + close, m.end() - 1)
    return [l for l in data[m.end():end].split("\n") if l.strip()]


def key_of(line: str) -> str:
    m = re.match(r'\s*"([^"]+)"', line)
    if not m:
        raise PatchError("строка без ключа: %r" % line[:60])
    return m.group(1)


# ---------------------------------------------------------------- правки

def patch_catalog(text: str, data: str) -> str:
    for name in ["CARDS", "RELICS", "RACES", "RACE_TREES", "ACHIEVEMENTS", "HERITAGE_CARD_SETS",
                 "HERITAGE_EXTRA_CARD_OWNERS", "RELIC_LORE", "CARD_UPGRADES"]:
        lines = data_block(data, name)
        start, close_at = const_span(text, name)
        body = text[start:close_at]
        keys = [key_of(l) for l in lines]
        if all(('"%s"' % k) in body for k in keys):
            continue
        clash = [k for k in keys if re.search(r'^\s*"%s"\s*:' % re.escape(k), body, re.M)]
        if clash:
            raise PatchError("%s: ключи уже есть в каталоге игры: %s" % (name, ", ".join(clash[:5])))
        text = append_entries(text, name, lines, '"%s"' % keys[0], name)
    return text


def patch_race_heritage(text: str) -> str:
    text = append_entries(text, "VALID_HERITAGES", [T + '"Наследие золота"', T + '"Наследие случая"'],
                          '"Наследие золота"', "VALID_HERITAGES", close="]")
    return append_entries(text, "RACE_TO_HERITAGE",
                          [T + '"Мидас": "Наследие золота"', T + '"Шулер": "Наследие случая"'],
                          '"Мидас"', "RACE_TO_HERITAGE")


def patch_portraits(text: str) -> str:
    text = append_entries(text, "FAMILY_TO_FILE", [
        T + '"midas": "assets/races/portraits_v58/race_portrait_25_midas.png"',
        T + '"gambler": "assets/races/portraits_v58/race_portrait_26_gambler.png"'], '"midas"', "FAMILY_TO_FILE")
    return append_entries(text, "RACE_TO_FAMILY", [T + '"Мидас": "midas"', T + '"Шулер": "gambler"'],
                          '"Мидас"', "RACE_TO_FAMILY")


def patch_relic_icons(text: str, data: str) -> str:
    files = re.findall(r'"([^"]+)":\s*"(relic_[\w]+\.png)"', "\n".join(data_block(data, "RELIC_ICON_FILES")))
    rar = {}
    for l in data_block(data, "RELICS"):
        m = re.match(r'\s*"([^"]+)":.*"rarity":\s*"(\w+)"', l)
        if m:
            rar[m.group(1)] = m.group(2)
    if not files:
        raise PatchError("RELIC_ICON_FILES пуст")
    ind = "    "
    text = append_entries(text, "ICON_BY_NAME", ['%s"%s": "%s"' % (ind, n, f) for n, f in files],
                          '"%s"' % files[0][0], "ICON_BY_NAME")
    return append_entries(text, "RARITY_BY_NAME", ['%s"%s": "%s"' % (ind, n, rar.get(n, "common")) for n, _ in files],
                          '"%s"' % files[0][0], "RARITY_BY_NAME")


def patch_heritage_icons(text: str, heritage_data: str) -> str:
    existing = dict(re.findall(r'"(\w+)":"(\w+)"', const_body(text, "NODE_ICONS")))
    ids = re.findall(r'"id":"((?:gld|chn)_\w+)"', heritage_data)
    lines = []
    for nid in ids:
        suffix = nid.split("_", 1)[1]
        if suffix == "root":
            continue
        src = existing.get("hum_" + suffix)
        if src:
            lines.append('%s"%s":"%s"' % (T, nid, src))
    if lines:
        text = append_entries(text, "NODE_ICONS", lines, '"%s"' % ids[1] if ids[0].endswith("_root") else '"%s"' % ids[0], "NODE_ICONS")
    return append_entries(text, "EMBLEMS", [T + '"Наследие золота":"emb_09"', T + '"Наследие случая":"emb_10"'],
                          '"Наследие золота"', "EMBLEMS")


def const_body(text: str, name: str) -> str:
    s, e = const_span(text, name)
    return text[s:e]


def patch_heritage(text: str) -> str:
    text = replace_once(
        text,
        T + '"Наследие монстров": {"eff": {"atk_poison": 1, "max_hp": 6}, "desc": "Дух стаи: +1 яда от атак и +6 к максимальному HP."},\n}\n',
        T + '"Наследие монстров": {"eff": {"atk_poison": 1, "max_hp": 6}, "desc": "Дух стаи: +1 яда от атак и +6 к максимальному HP."},\n'
        + T + '"Наследие золота": {"eff": {"gold_win_pct": 6, "gold_hit": 1}, "desc": "Дух золота: +6% золота за победы и +1 монета с каждой победы."},\n'
        + T + '"Наследие случая": {"eff": {"dice_plus": 1}, "desc": "Дух случая: +1 к результату каждого броска d6."},\n}\n',
        "Дух золота", "heritage: SIGNATURE")
    text = replace_once(
        text,
        'const CUSTOM_KEYS := ["gold_win_pct", "battle_block", "battle_heal_pct", "potion_pct", "shop_pct", "echo_pct", "run_revive"]',
        'const CUSTOM_KEYS := ["gold_win_pct", "battle_block", "battle_heal_pct", "potion_pct", "shop_pct", "echo_pct", "run_revive",\n'
        + T + '"gold_block", "gold_dmg", "gold_hit", "gold_interest", "dice_crit_pct", "dice_floor", "dice_plus", "dice_reroll"]',
        '"dice_reroll"]', "heritage: CUSTOM_KEYS")
    text = replace_once(
        text,
        T + 'if node.is_empty() or is_root(node):\n' + T + T + 'return "Узел не найден."\n',
        T + 'if node.is_empty() or is_root(node):\n' + T + T + 'return "Узел не найден."\n'
        + T + 'var hall_gate: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_gate != null and not hall_gate.heritage_open(hname):\n'
        + T + T + 'return "Это наследие закрыто: открой его в Зале предков."\n',
        "наследие закрыто", "heritage: buy_node")
    text = replace_once(
        text,
        T + T + '_game.player_block = int(_game.player_block) + block_gain\n' + T + 'stat("battles", 1)\n',
        T + T + '_game.player_block = int(_game.player_block) + block_gain\n' + T + 'stat("battles", 1)\n'
        + T + 'var hall_battle: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_battle != null: hall_battle.on_battle_start_player()\n',
        "hall_battle", "heritage: on_battle_start")
    text = replace_once(
        text,
        T + 'var pct: float = minf(bonus("shop_pct"), 40.0)\n' + T + 'if pct <= 0.0:\n' + T + T + 'return price\n'
        + T + 'return maxi(1, int(round(float(price) * (1.0 - pct / 100.0))))\n',
        T + 'var hall_shop: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_shop != null: price = hall_shop.price_mod(price)\n'
        + T + 'var pct: float = minf(bonus("shop_pct"), 40.0)\n' + T + 'if pct <= 0.0:\n' + T + T + 'return price\n'
        + T + 'return maxi(1, int(round(float(price) * (1.0 - pct / 100.0))))\n',
        "hall_shop", "heritage: shop_price")
    text = replace_once(
        text,
        'func bonus(key: String) -> float:\n',
        'func bonus(key: String) -> float:\n'
        + T + 'var hall_perk: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'var perk_extra: float = float(hall_perk.perk_bonus(key)) if hall_perk != null else 0.0\n'
        + T + 'return _bonus_tree(key) + perk_extra\n\n'
        + 'func _bonus_tree(key: String) -> float:\n',
        "_bonus_tree", "heritage: bonus")
    text = replace_once(
        text,
        T + 'var echo_mult: float = 1.0 + bonus("echo_pct") / 100.0\n',
        T + 'var hall_echo: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'var echo_mult: float = 1.0 + bonus("echo_pct") / 100.0\n'
        + T + 'if hall_echo != null: echo_mult += float(hall_echo.vow_echo_mult()) - 1.0\n',
        "hall_echo: Variant", "heritage: echo_mult")
    text = replace_once(
        text,
        T + 'st["summary_pending"] = true\n',
        T + 'if hall_echo != null: hall_echo.on_run_end(outcome, ending, race, rs)\n' + T + 'st["summary_pending"] = true\n',
        "hall_echo.on_run_end", "heritage: finish_run")
    return text


def patch_race(text: str) -> str:
    text = replace_once(
        text,
        T + 'var owner = _game._heritage_owner_for_card(card_name)\n' + T + 'if owner.is_empty() or _game.player_race == "":\n',
        T + 'var owner = _game._heritage_owner_for_card(card_name)\n'
        + T + 'var hall_card: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_card != null and not hall_card.card_unlocked(card_name): return false\n'
        + T + 'if owner.is_empty() or _game.player_race == "":\n',
        "hall_card", "race: card gate")
    text = replace_once(
        text,
        'func _roll_race_offers(excluded_races: Array = []) -> Array:\n' + T + 'var offers: Array = []\n',
        'func _roll_race_offers(excluded_races: Array = []) -> Array:\n' + T + 'var offers: Array = []\n'
        + T + 'var hall_gate: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_gate != null:\n'
        + T + T + 'excluded_races = excluded_races.duplicate()\n'
        + T + T + 'for locked_race in hall_gate.locked_races():\n'
        + T + T + T + 'if not locked_race in excluded_races: excluded_races.append(locked_race)\n',
        "hall_gate: Variant", "race: _roll_race_offers")
    text = replace_once(
        text,
        T + '_game.save_meta()\n' + T + '_game.save_run_file()\n' + T + '_game.update_ui()\n' + T + '_game._show_dialogue("Раса выбрана: "',
        T + 'var hall_start: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_start != null:\n' + T + T + 'await hall_start.apply_run_start()\n'
        + T + '_game.save_meta()\n' + T + '_game.save_run_file()\n' + T + '_game.update_ui()\n' + T + '_game._show_dialogue("Раса выбрана: "',
        "hall_start", "race: _pick_race")
    return text


def patch_relic_fx(text: str) -> str:
    return replace_once(
        text,
        T + T + 'if is_cursed_relic(str(relic_name)): continue\n' + T + T + 'pool.append(str(relic_name))\n',
        T + T + 'if is_cursed_relic(str(relic_name)): continue\n'
        + T + T + 'if not _game._architecture_modules["hall"].relic_open(str(relic_name)): continue\n'
        + T + T + 'pool.append(str(relic_name))\n',
        'relic_open(str(relic_name))', "relic_fx: reward pool")


def patch_room(text: str) -> str:
    text = replace_once(
        text,
        T + 'var camp_heal = maxi(10, int(ceil(float(_game.player_max_hp) * 0.30)))\n',
        T + 'var camp_heal = _game._architecture_modules["hall"].rest_mod(maxi(10, int(ceil(float(_game.player_max_hp) * 0.30))))\n',
        'rest_mod(', "room: camp_heal")
    return replace_once(
        text,
        T * 3 + 'if not relic_name in _game.relics: relic_pool.append(str(relic_name))\n',
        T * 3 + 'if not relic_name in _game.relics and _game._architecture_modules["hall"].relic_open(str(relic_name)): relic_pool.append(str(relic_name))\n',
        'relic_open(str(relic_name)): relic_pool.append', "room: chest relic pool")


def patch_deck(text: str) -> str:
    text = replace_once(
        text,
        T + 'if _game.player_weak > 0: bonus = int(bonus * 0.75)\n' + T + 'return bonus\n',
        T + 'var hall_atk: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_atk != null: bonus += int(hall_atk.attack_bonus_extra())\n'
        + T + 'if _game.player_weak > 0: bonus = int(bonus * 0.75)\n' + T + 'return bonus\n',
        "hall_atk", "deck: attack_bonus")
    return replace_once(
        text,
        T + '_game._animate_card_flight_ghost(card_flight_ghost, selected_target_index, info)\n',
        T + 'var hall_card_mod: Variant = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_card_mod != null and (info.has("roll") or str(info.get("arch", "")) == "gold"):\n'
        + T + T + 'info = await hall_card_mod.resolve_card(info)\n'
        + T + '_game._animate_card_flight_ghost(card_flight_ghost, selected_target_index, info)\n',
        "hall_card_mod", "deck: play_card")


def patch_combat(text: str) -> str:
    text = replace_once(
        text,
        T + 'if relic_battle_fx != null: relic_battle_fx.on_battle_start()\n',
        T + 'if relic_battle_fx != null: relic_battle_fx.on_battle_start()\n'
        + T + '_game._architecture_modules["hall"].on_battle_start_enemies(is_boss)\n',
        "on_battle_start_enemies", "combat: enemies")
    return replace_once(
        text,
        T + 'if turn_synergy != null: turn_synergy.on_turn_start()\n',
        T + 'if turn_synergy != null: turn_synergy.on_turn_start()\n'
        + T + '_game._architecture_modules["hall"].on_turn_start()\n',
        '["hall"].on_turn_start()', "combat: start_turn")


def patch_reward(text: str) -> str:
    return replace_once(
        text,
        T + 'var loot = randi_range(loot_min, loot_max)\n'
        + T + 'var heritage_gold: int = _game._architecture_modules["heritage"].on_victory(loot)\n'
        + T + '_game.gold += loot + heritage_gold + int(_game._equipment_bonus("gold_win"))\n',
        T + 'var loot = _game._architecture_modules["hall"].loot_mod(randi_range(loot_min, loot_max))\n'
        + T + 'var heritage_gold: int = _game._architecture_modules["heritage"].on_victory(loot)\n'
        + T + '_game.gold += loot + heritage_gold + int(_game._equipment_bonus("gold_win"))\n'
        + T + '_game.gold = maxi(0, _game.gold + int(_game._architecture_modules["hall"].victory_delta()))\n',
        "victory_delta", "reward: victory")


def patch_heritage_ui(text: str) -> str:
    text = replace_once(text, T + 'var w: float = 236.0\n',
                        T + 'var w: float = 236.0 if order.size() <= 7 else 200.0 # 9 вкладок наследий\n',
                        "9 вкладок наследий", "heritage_ui: tab width")
    return replace_once(text, 'col if sel else Color("a39bb8"), 26)',
                        'col if sel else Color("a39bb8"), 26 if order.size() <= 7 else 22)',
                        "26 if order.size() <= 7", "heritage_ui: tab font")


def patch_art(text: str, data: str) -> str:
    names = re.findall(r'"([^"]+)"', "\n".join(data_block(data, "DICE_CARD_NAMES", "]")))
    gold = re.findall(r'"([^"]+)"', "\n".join(data_block(data, "GOLD_CARD_NAMES", "]")))
    row = lambda arr, art: T * 2 + ", ".join('"%s": "%s"' % (n.lower(), art) for n in arr) + ","
    new = (T * 2 + "# Зал предков: арты архетипов «Азарт» (кости) и «Золото».\n" + row(names, "runi_dice") + "\n" + row(gold, "runi_gold") + "\n")
    return replace_once(text, T * 2 + "# V80: новые арты архетипов.\n", new + T * 2 + "# V80: новые арты архетипов.\n",
                        "runi_dice", "art: specific_card_art")


def patch_bootstrap(text: str) -> str:
    return replace_once(
        text,
        T + '"heritage_ui": preload("res://scripts/ui/heritage_ui.gd"),\n',
        T + '"heritage_ui": preload("res://scripts/ui/heritage_ui.gd"),\n'
        + T + '"hall": preload("res://scripts/systems/meta_hall_service.gd"),\n'
        + T + '"hall_ui": preload("res://scripts/ui/hall_ui.gd"),\n',
        "meta_hall_service", "bootstrap")


def patch_flow(text: str) -> str:
    text = replace_once(
        text,
        T + 'entries.append({"text": "ДРЕВО НАСЛЕДИЯ", "color": Color("f0cf8e"), "action": func() -> void: _game._architecture_modules["heritage_ui"].show_tree()})\n',
        T + 'entries.append({"text": "ДРЕВО НАСЛЕДИЯ", "color": Color("f0cf8e"), "action": func() -> void: _game._architecture_modules["heritage_ui"].show_tree()})\n'
        + T + 'entries.append({"text": "ЗАЛ ПРЕДКОВ", "color": Color("f0cf8e"), "action": func() -> void: _game._architecture_modules["hall_ui"].show_hall()})\n',
        "ЗАЛ ПРЕДКОВ", "flow: menu entry")
    return replace_once(text, T + 'var item_h = 64.0\n', T + 'var item_h = 58.0 # ЗАЛ ПРЕДКОВ: пунктов меню на один больше\n',
                        "ЗАЛ ПРЕДКОВ: пунктов", "flow: item_h")


def patch_persist(text: str) -> str:
    return replace_once(
        text,
        T + T + 'skins_hook.on_achievement(id)\n',
        T + T + 'skins_hook.on_achievement(id)\n'
        + T + 'var hall_hook = _game._architecture_modules.get("hall")\n'
        + T + 'if hall_hook != null and hall_hook.has_method("on_achievement"):\n'
        + T + T + 'hall_hook.on_achievement(id)\n',
        "hall_hook", "persist: unlock_achievement")


# ---------------------------------------------------------------- запуск

def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", required=True, help="папка проекта (где лежит project.godot)")
    ap.add_argument("--check", action="store_true", help="ничего не писать, только показать, что изменится")
    args = ap.parse_args()
    root = Path(args.root).resolve()
    if not (root / "project.godot").exists():
        print("В %s нет project.godot — укажите папку game/ проекта." % root)
        return 2
    data = (PATCH_GAME / "scripts/data/meta_content_data.gd").read_text(encoding="utf-8")
    hdata = (PATCH_GAME / "scripts/data/heritage_data.gd").read_text(encoding="utf-8")
    jobs = [
        ("catalog", lambda t: patch_catalog(t, data)),
        ("race_heritage", patch_race_heritage),
        ("portraits", patch_portraits),
        ("relic_icons", lambda t: patch_relic_icons(t, data)),
        ("heritage_icons", lambda t: patch_heritage_icons(t, hdata)),
        ("heritage", patch_heritage),
        ("race", patch_race),
        ("relic_fx", patch_relic_fx),
        ("room", patch_room),
        ("deck", patch_deck),
        ("combat", patch_combat),
        ("reward", patch_reward),
        ("heritage_ui", patch_heritage_ui),
        ("art", lambda t: patch_art(t, data)),
        ("bootstrap", patch_bootstrap),
        ("flow", patch_flow),
        ("persist", patch_persist),
    ]
    results = {}
    try:
        for key, fn in jobs:
            path = root / F[key]
            if not path.exists():
                raise PatchError("нет файла %s" % F[key])
            old = path.read_bytes().decode("utf-8")
            if "\r\n" in old:
                raise PatchError("%s: окончания строк CRLF — приведите файл к LF" % F[key])
            new = fn(old)
            results[key] = (path, old, new)
    except PatchError as e:
        print("ОСТАНОВЛЕНО, ничего не записано: %s" % e)
        return 1
    changed = [k for k, (_, o, n) in results.items() if o != n]
    for key, (path, old, new) in results.items():
        print("%-15s %s" % ("изменится" if old != new else "уже готово", F[key]))
    if args.check:
        print("\nПроверка: файлов к изменению — %d из %d." % (len(changed), len(results)))
        return 0
    for key in changed:
        path, _, new = results[key]
        path.write_bytes(new.encode("utf-8"))
    print("\nГотово: изменено файлов — %d, без изменений — %d." % (len(changed), len(results) - len(changed)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
