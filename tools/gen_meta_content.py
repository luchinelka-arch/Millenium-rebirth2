#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Генератор game/scripts/data/meta_content_data.gd из tools/meta_content_src.py.

Запуск из корня репозитория:
    python3 tools/gen_meta_content.py            # записать файл
    python3 tools/gen_meta_content.py --check    # только проверить, что файл актуален (код 1, если нет)

Скрипт также проверяет согласованность данных: ссылки на реликвии, карты, испытания, циклы в дереве,
повторы координат. При ошибке файл не пишется.
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import meta_content_src as M  # noqa: E402

DEFAULT_OUT = os.path.join(HERE, "..", "game", "scripts", "data", "meta_content_data.gd")


def gd(v, ind=0):
    """Python-значение -> литерал GDScript (стабильный порядок ключей = порядок вставки)."""
    if isinstance(v, M.Col):
        return 'Color("%s")' % str(v)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        s = repr(v)
        return s if ("." in s or "e" in s) else s + ".0"
    if isinstance(v, str):
        return '"%s"' % v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    if isinstance(v, (list, tuple)):
        return "[" + ", ".join(gd(x, ind) for x in v) + "]"
    if isinstance(v, dict):
        if not v:
            return "{}"
        return "{" + ", ".join("%s: %s" % (gd(k), gd(x, ind)) for k, x in v.items()) + "}"
    raise TypeError("нельзя записать %r" % (v,))


def const_dict(name, d, per_line=True):
    out = ["const %s := {" % name]
    items = list(d.items())
    for i, (k, v) in enumerate(items):
        out.append("\t%s: %s%s" % (gd(k), gd(v), "," if i < len(items) - 1 else ""))
    out.append("}")
    return "\n".join(out)


def const_list(name, lst):
    out = ["const %s := [" % name]
    for i, v in enumerate(lst):
        out.append("\t%s%s" % (gd(v), "," if i < len(lst) - 1 else ""))
    out.append("]")
    return "\n".join(out)


def _base_names():
    """Имена карт, реликвий и рас базового каталога (читаем game_catalog_v55_3.gd)."""
    import re
    path = os.path.join(HERE, "..", "game", "scripts", "data", "game_catalog_v55_3.gd")
    txt = open(path, encoding="utf-8").read()

    def block(name):
        i = txt.index("const %s" % name)
        j = txt.index("\n}\n", i)
        return txt[i:j]
    cards = set(re.findall(r'^\s*"([^"]+)"\s*:\s*\{', block("CARDS"), re.M))
    relics = set(re.findall(r'^\s*"([^"]+)"\s*:\s*\{', block("RELICS"), re.M))
    races = set(re.findall(r'^\s*"([^"]+)"\s*:\s*\{"rarity"', block("RACES"), re.M))
    return cards, relics, races


def validate():
    errs = []
    ids = [n["id"] for n in M.NODES]
    if len(ids) != len(set(ids)):
        errs.append("повторяются id узлов Зала")
    cells = {}
    for n in M.NODES:
        key = (n["br"], n["gx"], n["gy"])
        if key in cells:
            errs.append("узлы %s и %s в одной клетке %s" % (cells[key], n["id"], key))
        cells[key] = n["id"]
        for r in n["req"] + n["req_any"]:
            if r not in ids:
                errs.append("узел %s: нет требуемого %s" % (n["id"], r))
    chs = {c["id"] for c in M.CHALLENGES}
    allc = {}
    for dct in (M.DICE_CARDS, M.GOLD_CARDS, M.MIDAS_STARTERS, M.MIDAS_EXTRA, M.CHANCE_STARTERS, M.CHANCE_EXTRA):
        allc.update(dct)
    for n in M.NODES:
        if n["gate"] and n["gate"] not in chs:
            errs.append("узел %s: нет испытания %s" % (n["id"], n["gate"]))
        for r in n.get("relics", []):
            if r not in M.RELICS:
                errs.append("узел %s: нет реликвии %s" % (n["id"], r))
        for c in n.get("cards", []):
            if c not in allc:
                errs.append("узел %s: нет карты %s" % (n["id"], c))
        if n["kind"] == "heritage" and n["heritage"] not in ("Наследие эльфов", "Наследие ночи", "Наследие гор", "Наследие орды",
                                                              "Наследие драконов", "Наследие монстров", "Наследие золота", "Наследие случая"):
            errs.append("узел %s: неизвестное наследие" % n["id"])

    def has_cycle(i, seen=()):
        if i in seen:
            return True
        node = next(x for x in M.NODES if x["id"] == i)
        return any(has_cycle(r, seen + (i,)) for r in node["req"] + node["req_any"])

    for i in ids:
        if has_cycle(i):
            errs.append("цикл в дереве около %s" % i)
    for lst in (M.CHALLENGES,):
        for c in lst:
            for r in c["reward"].get("relics", []):
                if r not in M.RELICS:
                    errs.append("испытание %s: нет реликвии %s" % (c["id"], r))
    for a in M.ARCHIVE:
        for r in a["reward"].get("relics", []):
            if r not in M.RELICS:
                errs.append("Архив %s: нет реликвии %s" % (a["id"], r))
        for c in a["reward"].get("cards", []):
            if c not in allc:
                errs.append("Архив %s: нет карты %s" % (a["id"], c))
    base_cards, base_relics, base_races = _base_names()
    all_cards = set(allc) | base_cards
    all_relics = set(M.RELICS) | base_relics
    all_races = set(M.RACES) | base_races
    ach_ids = set(M.ACHIEVEMENTS)
    tids = set()
    for t in M.TRIALS:
        tid = t["id"]
        if tid in tids:
            errs.append("повтор id испытания %s" % tid)
        tids.add(tid)
        if t["race"] not in all_races:
            errs.append("испытание %s: нет расы %s" % (tid, t["race"]))
        if len(t["deck"]) != 10:
            errs.append("испытание %s: в колоде %d карт вместо 10" % (tid, len(t["deck"])))
        for c in t["deck"]:
            if c not in all_cards:
                errs.append("испытание %s: нет карты %s" % (tid, c))
        for r in t["relics"] + [t["start_relic"]]:
            if r not in all_relics:
                errs.append("испытание %s: нет реликвии %s" % (tid, r))
        for r in t["reward"].get("relics", []):
            if r not in all_relics:
                errs.append("испытание %s: нет награды-реликвии %s" % (tid, r))
        for c in t["reward"].get("cards", []):
            if c not in all_cards:
                errs.append("испытание %s: нет награды-карты %s" % (tid, c))
        if t["ach"] not in ach_ids:
            errs.append("испытание %s: нет достижения %s" % (tid, t["ach"]))
        for key in t["mods"]:
            if not any(v["effect"] == key for v in M.VOWS.values()):
                errs.append("испытание %s: неизвестное усложнение %s" % (tid, key))
        if not (1 <= t["bosses"] <= 8):
            errs.append("испытание %s: странное число боссов" % tid)
    if len(M.ECHO_RANK_CURVE) != 6 or M.ECHO_RANK_CURVE[0] != 0.0 or M.ECHO_RANK_CURVE[-1] != 1.0:
        errs.append("кривая Эха должна идти от 0.0 до 1.0 из 6 значений")
    if any(b < a for a, b in zip(M.ECHO_RANK_CURVE, M.ECHO_RANK_CURVE[1:])):
        errs.append("кривая Эха должна не убывать")
    for name, tree in M.RACE_TREES.items():
        cnt = sum(len(b["tiers"]) for b in tree["branches"])
        if cnt != 16:
            errs.append("расовое дерево %s: %d талантов вместо 16" % (name, cnt))
    for cname, c in allc.items():
        if not c["desc"]:
            errs.append("у карты %s пустое описание" % cname)
    return errs


def render():
    cards = {}
    for dct in (M.DICE_CARDS, M.GOLD_CARDS, M.MIDAS_STARTERS, M.MIDAS_EXTRA, M.CHANCE_STARTERS, M.CHANCE_EXTRA):
        for k, v in dct.items():
            cards[k] = v
    upgrades = {k: M.upgrade_for(v) for k, v in cards.items()}
    races = {}
    for k, v in M.RACES.items():
        r = dict(v)
        r["heritage"] = M.RACE_HERITAGE[k]
        r["portrait_key"] = M.RACE_PORTRAIT[k][0]
        r["portrait_path"] = M.RACE_PORTRAIT[k][1]
        races[k] = r
    out = []
    out.append("# ЭТОТ ФАЙЛ СОЗДАЁТ tools/gen_meta_content.py из tools/meta_content_src.py. Руками не правьте.")
    out.append("class_name MetaContentData")
    out.append("extends RefCounted")
    out.append("## Новый контент меты: карты «Азарт» (d6) и «Золото», реликвии, расы Мидас и Шулер,")
    out.append("## дары колеса, обеты, испытания, награды Архива и достижений.")
    out.append("")
    out.append(const_dict("CARDS", cards))
    out.append("")
    out.append(const_dict("CARD_UPGRADES", upgrades))
    out.append("")
    out.append(const_list("DICE_CARD_NAMES", list(M.ARCHETYPE_CARDS["dice"])))
    out.append("")
    out.append(const_list("GOLD_CARD_NAMES", list(M.ARCHETYPE_CARDS["gold"])))
    out.append("")
    out.append(const_dict("ARCHETYPES", M.ARCHETYPES))
    out.append("")
    out.append(const_dict("RELICS", {k: {kk: vv for kk, vv in v.items() if kk != "icon"} for k, v in M.RELICS.items()}))
    out.append("")
    out.append(const_dict("RELIC_ICON_FILES", {k: v["icon"] for k, v in M.RELICS.items()}))
    out.append("")
    out.append(const_dict("RELIC_LORE", M.RELIC_LORE))
    out.append("")
    out.append(const_list("LOCKED_RELICS", M.LOCKED_RELICS))
    out.append("")
    out.append(const_dict("RACES", races))
    out.append("")
    out.append(const_dict("HERITAGE_CARD_SETS", M.HERITAGE_CARD_SETS))
    out.append("")
    out.append(const_dict("HERITAGE_EXTRA_CARD_OWNERS", M.HERITAGE_EXTRA_CARD_OWNERS))
    out.append("")
    out.append(const_dict("RACE_TREES", M.RACE_TREES))
    out.append("")
    out.append(const_dict("ACHIEVEMENTS", M.ACHIEVEMENTS))
    out.append("")
    out.append(const_dict("ACH_REWARDS", M.ACH_REWARDS))
    out.append("")
    out.append(const_list("BRANCHES", M.BRANCHES))
    out.append("")
    out.append(const_list("NODES", M.NODES))
    out.append("")
    out.append(const_list("BOONS", M.BOONS))
    out.append("")
    out.append(const_dict("VOWS", M.VOWS))
    out.append("")
    out.append("const ECHO_PER_HEAT := %s" % gd(M.ECHO_PER_HEAT))
    out.append("const ECHO_RANK_CURVE := %s" % gd(M.ECHO_RANK_CURVE))
    out.append("const ECHO_FULL_PER_HEAT := %s" % gd(M.ECHO_FULL_PER_HEAT))
    out.append("const BASE_HEAT_CAP := %d" % M.BASE_HEAT_CAP)
    out.append("")
    out.append(const_list("CHALLENGES", M.CHALLENGES))
    out.append("")
    out.append(const_list("TRIALS", M.TRIALS))
    out.append("")
    out.append(const_list("ARCHIVE", M.ARCHIVE))
    out.append("")
    out.append(const_list("LOCKED_ARCHETYPES", M.LOCKED_ARCHETYPES))
    out.append(const_list("OPEN_HERITAGES", M.OPEN_HERITAGES))
    out.append(const_list("OPEN_RARITIES", M.OPEN_RARITIES))
    out.append("")
    return "\n".join(out)


def main():
    ap = argparse.ArgumentParser(description="Генератор meta_content_data.gd")
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    errs = validate()
    if errs:
        print("ОШИБКИ ДАННЫХ:")
        for e in errs:
            print(" -", e)
        return 2
    text = render()
    out = os.path.normpath(a.out)
    if a.check:
        cur = open(out, encoding="utf-8").read() if os.path.exists(out) else ""
        if cur != text:
            print("meta_content_data.gd устарел — запустите tools/gen_meta_content.py")
            return 1
        print("meta_content_data.gd актуален")
        return 0
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("записан", out, "(%d строк)" % (text.count("\n") + 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
