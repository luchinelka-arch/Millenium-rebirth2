#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Генератор game/scripts/data/heritage_data.gd — деревьев наследий («Эхо предков»).

Зачем: шапка heritage_data.gd говорит «АВТОГЕНЕРАЦИЯ… см. gen_heritage.py», но самого скрипта
в репозитории не было, поэтому новые деревья приходилось бы править руками. Этот скрипт его заменяет.

Источник правды — tools/heritage_src.json (названия, описания, эффекты узлов).
Всё остальное (id, координаты, ступени, цены, связи, ключевые узлы, подписи ветвей, COMPAT)
считает сам генератор по раскладке (layout).

Раскладки:
  cross45 — классическая: 4 ветви × 11 узлов + корень (45 узлов), ступени 1..6.
  cross20 — компактная:   4 ветви × 5 узлов + корень (20 изучаемых узлов), ступени 1..4.

Запуск (из корня репозитория, зависимостей нет, нужен только Python 3.8+):
  python tools/gen_heritage.py                 # перезаписать game/scripts/data/heritage_data.gd
  python tools/gen_heritage.py --check         # ничего не писать; код 1, если файл отличается от результата генерации
  python tools/gen_heritage.py --src X.json --out Y.gd

Как добавить новое наследие: добавьте блок в "trees" и имя в "order" файла heritage_src.json,
запустите генератор, закоммитьте оба файла. Руками heritage_data.gd не правим.
"""
import argparse
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DEFAULT_SRC = os.path.join(HERE, "heritage_src.json")
DEFAULT_OUT = os.path.join(ROOT, "game", "scripts", "data", "heritage_data.gd")

LETTERS = "wnes"  # ветви 0..3: слева, сверху, справа, снизу

# Ключи эффектов, которые умеет применять игра (heritage_service + _apply_race_talent_effect)
# и новые ключи мета-системы (meta_hall_service). Неизвестный ключ — ошибка генерации.
ENGINE_KEYS = {
    "max_hp", "heal", "flat_dmg", "crit", "dodge", "atk_poison", "atk_burn", "lifesteal", "regen",
    "draw", "energy_turn", "max_energy", "stone", "thorns", "damage_cap", "freeze", "gold", "potion",
    "kill_heal", "first_card_free", "first_lethal", "revive", "berserk",
    "gold_win_pct", "battle_block", "battle_heal_pct", "potion_pct", "shop_pct", "echo_pct", "run_revive",
}
META_KEYS = {
    # архетип «Азарт» (кубики d6)
    "dice_plus",      # +N к результату каждого броска d6 (не выше 6)
    "dice_floor",     # минимальная выпавшая грань
    "dice_reroll",    # бесплатные перебросы за бой
    "dice_crit_pct",  # шанс «звёздного» броска (шестёрка считается дважды), %
    # архетип «Золото»
    "gold_dmg",       # +1 урона атак за каждые 25 монет в кошельке × значение
    "gold_block",     # +N блока в начале боя за каждые 25 монет
    "gold_interest",  # % от кошелька после боя (не больше 12 монет за раз)
    "gold_hit",       # +N монет за каждую победу в бою
}
ALLOWED = ENGINE_KEYS | META_KEYS

LAYOUTS = {
    "cross45": {
        "tier_cost": {1: 12, 2: 18, 3: 28, 4: 42, 5: 64, 6: 110},
        # (ступень, поперечное смещение, индексы требований; 0 = корень)
        "slots": [
            (1, 0, [0]), (2, -65, [1]), (2, 65, [1]), (3, -130, [2]), (3, 0, [2, 3]), (3, 130, [3]),
            (4, -95, [4, 5]), (4, 95, [6, 5]), (5, -65, [7]), (5, 65, [8]), (6, 0, [9, 10]),
        ],
        "step": 95.0,
        "label_dist": {0: 800.0, 1: 665.0, 2: 800.0, 3: 665.0},
        "root_desc": "Корень наследия. Отсюда расходятся четыре ветви развития.",
        "count": 44,
    },
    "cross20": {
        "tier_cost": {1: 14, 2: 24, 3: 44, 4: 96},
        "slots": [
            (1, 0, [0]), (2, -65, [1]), (2, 65, [1]), (3, 0, [2, 3]), (4, 0, [4]),
        ],
        "step": 95.0,
        "label_dist": {0: 620.0, 1: 480.0, 2: 620.0, 3: 480.0},
        "root_desc": "Корень наследия. Отсюда расходятся четыре короткие ветви.",
        "count": 20,
    },
}


def jd(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def num(v):
    v = float(v) + 0.0  # убирает -0.0
    return jd(v)


def color(hexstr):
    return 'Color("%s")' % hexstr


def build_tree(name, src):
    layout = LAYOUTS[src["layout"]]
    slug = src["slug"]
    body = src["nodes"]
    if len(body) != layout["count"]:
        raise ValueError("%s: узлов %d, раскладка %s требует %d" % (name, len(body), src["layout"], layout["count"]))
    if len(src["branches"]) != 4:
        raise ValueError("%s: нужно ровно 4 ветви" % name)
    per_branch = len(layout["slots"])
    nodes = [{
        "id": slug + "_root", "n": src["root_name"], "d": src.get("root_desc", layout["root_desc"]),
        "b": -1, "t": 0, "c": 0, "x": 0.0, "y": 0.0, "r": [], "e": {}, "k": False,
    }]
    max_tier = max(s[0] for s in layout["slots"])
    for b in range(4):
        ids = [slug + "_root"] + ["%s_%s%d" % (slug, LETTERS[b], k + 1) for k in range(per_branch)]
        for k, (tier, lat, reqs) in enumerate(layout["slots"]):
            raw = body[b * per_branch + k]
            along = layout["step"] * tier
            if b == 0:
                x, y = -along, float(lat)
            elif b == 1:
                x, y = float(lat), -along
            elif b == 2:
                x, y = along, float(lat)
            else:
                x, y = float(lat), along
            nodes.append({
                "id": ids[k + 1], "n": raw["n"], "d": raw["d"], "b": b, "t": tier,
                "c": layout["tier_cost"][tier], "x": x, "y": y,
                "r": [ids[i] for i in reqs], "e": raw["e"], "k": tier == max_tier,
            })
    labels = []
    for b, br in enumerate(src["branches"]):
        dist = layout["label_dist"][b]
        lx, ly = [(-dist, 0.0), (0.0, -dist), (dist, 0.0), (0.0, dist)][b]
        labels.append({"t": br["label"], "s": br["sub"], "x": lx, "y": ly, "b": b})
    return nodes, labels


def validate(order, trees_src, built):
    errors = []
    if sorted(order) != sorted(trees_src.keys()):
        errors.append("order и trees не совпадают по составу")
    seen_ids, seen_slugs, seen_tabs = set(), set(), set()
    for name in order:
        src = trees_src[name]
        if src["slug"] in seen_slugs:
            errors.append("%s: повтор slug %s" % (name, src["slug"]))
        seen_slugs.add(src["slug"])
        if src["tab"] in seen_tabs:
            errors.append("%s: повтор подписи вкладки %s" % (name, src["tab"]))
        seen_tabs.add(src["tab"])
        nodes, _ = built[name]
        by_id = {n["id"]: n for n in nodes}
        for n in nodes:
            if n["id"] in seen_ids:
                errors.append("повтор id %s" % n["id"])
            seen_ids.add(n["id"])
            for key in n["e"]:
                if key not in ALLOWED:
                    errors.append("%s: неизвестный ключ эффекта '%s'" % (n["id"], key))
            if n["b"] >= 0 and not n["e"]:
                errors.append("%s: у узла нет эффекта" % n["id"])
            if n["b"] >= 0 and not n["d"].strip():
                errors.append("%s: пустое описание" % n["id"])
            for r in n["r"]:
                if r not in by_id:
                    errors.append("%s: связь на несуществующий %s" % (n["id"], r))
        # достижимость: любой узел можно открыть, двигаясь от корня (достаточно одного соседа)
        reach = {slug_root for slug_root in [src["slug"] + "_root"]}
        changed = True
        while changed:
            changed = False
            for n in nodes:
                if n["id"] not in reach and (not n["r"] or any(r in reach for r in n["r"])):
                    reach.add(n["id"])
                    changed = True
        for n in nodes:
            if n["id"] not in reach:
                errors.append("%s: недостижим от корня" % n["id"])
    return errors


def node_line(n, last):
    s = '\t\t{"id":%s,"n":%s,"d":%s,"b":%d,"t":%d,"c":%d,"x":%s,"y":%s,"r":%s,"e":%s,"k":%s}' % (
        jd(n["id"]), jd(n["n"]), jd(n["d"]), n["b"], n["t"], n["c"], num(n["x"]), num(n["y"]),
        jd(n["r"]), jd(n["e"]), "true" if n["k"] else "false")
    return s if last else s + ","


def render(data):
    order = data["order"]
    built = {name: build_tree(name, data["trees"][name]) for name in order}
    errors = validate(order, data["trees"], built)
    if errors:
        raise ValueError("Ошибки данных:\n  " + "\n  ".join(errors))
    out = []
    out.append("extends RefCounted")
    out.append("")
    out.extend(data["header"])
    out.append("")
    out.append("const ORDER := " + jd(order))
    out.append("")
    out.append("const TREES := {")
    for ti, name in enumerate(order):
        src = data["trees"][name]
        nodes, labels = built[name]
        out.append('\t%s: {"slug":%s,"color":%s,"tab":%s,' % (jd(name), jd(src["slug"]), color(src["color"]), jd(src["tab"])))
        br = ",".join('{"name":%s,"sub":%s,"color":%s}' % (jd(b["name"]), jd(b["sub"]), color(b["color"])) for b in src["branches"])
        out.append('\t"branches":[%s],' % br)
        lb = ",".join('{"t":%s,"s":%s,"x":%s,"y":%s,"b":%d}' % (jd(l["t"]), jd(l["s"]), num(l["x"]), num(l["y"]), l["b"]) for l in labels)
        out.append('\t"labels":[%s],' % lb)
        out.append('\t"nodes":[')
        for i, n in enumerate(nodes):
            out.append(node_line(n, i == len(nodes) - 1))
        out.append("\t]}," if ti < len(order) - 1 else "\t]}")
    out.append("}")
    out.append("")
    out.append("## Совместимость со старым форматом RACE_TREES (первые 4 узла каждой ветви).")
    out.append("const COMPAT := {")
    for ti, name in enumerate(order):
        src = data["trees"][name]
        nodes, _ = built[name]
        branches = []
        for b in range(4):
            tiers = [n for n in nodes if n["b"] == b][:4]
            tj = ",".join('{"id":%s,"name":%s,"desc":%s,"cost":%d,"eff":%s}' % (jd(n["id"]), jd(n["n"]), jd(n["d"]), n["c"], jd(n["e"])) for n in tiers)
            bs = src["branches"][b]
            branches.append('{"key":"b%d","name":%s,"subtitle":%s,"color":%s,"tiers":[%s]}' % (b, jd(bs["name"]), jd(bs["sub"]), color(bs["color"]), tj))
        line = '\t%s: {"color":%s,"branches":[%s]}' % (jd(name), color(src["color"]), ",".join(branches))
        out.append(line + ("," if ti < len(order) - 1 else ""))
    out.append("}")
    out.append("")
    out.append("static func trees() -> Dictionary:")
    out.append("\treturn TREES")
    out.append("")
    out.append("static func order() -> Array:")
    out.append("\treturn ORDER")
    return "\n".join(out) + data.get("eof", "\n"), built


def main():
    ap = argparse.ArgumentParser(description="Генератор heritage_data.gd")
    ap.add_argument("--src", default=DEFAULT_SRC)
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--check", action="store_true", help="не писать файл; код 1, если он отличается")
    args = ap.parse_args()
    with open(args.src, encoding="utf-8") as f:
        data = json.load(f)
    try:
        text, built = render(data)
    except ValueError as err:
        print(err, file=sys.stderr)
        return 2
    if args.check:
        cur = ""
        if os.path.exists(args.out):
            with open(args.out, encoding="utf-8", newline="") as f:
                cur = f.read()
        if cur == text:
            print("OK: %s совпадает с результатом генерации (%d деревьев)" % (args.out, len(built)))
            return 0
        print("РАЗЛИЧИЯ: %s не совпадает с результатом генерации. Запустите без --check." % args.out, file=sys.stderr)
        return 1
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    total = sum(len(b[0]) - 1 for b in built.values())
    print("Записано %s: %d деревьев, %d изучаемых узлов" % (args.out, len(built), total))
    return 0


if __name__ == "__main__":
    sys.exit(main())
