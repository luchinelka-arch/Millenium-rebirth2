#!/usr/bin/env python3
"""Собирает файл мета-сохранения «100%» для игры Millennium Rebirth.

Читает идентификаторы прямо из файлов игры (каталог, деревья наследий, данные Зала предков),
поэтому сейв всегда совпадает с версией игры. Запуск из корня репозитория игры:
    python3 tools/make_full_save.py [папка_game] [выходной_файл]
Результат: JSON под именем runi_meta.save (его META_PATH = user://runi_meta.save).
"""
import json
import re
import sys
from pathlib import Path

GAME = Path(sys.argv[1] if len(sys.argv) > 1 else "game")
OUT = Path(sys.argv[2] if len(sys.argv) > 2 else "runi_meta.save")
ECHO = 99999


def read(rel: str) -> str:
    return (GAME / rel).read_text(encoding="utf-8")


def block(txt: str, name: str) -> str:
    i = txt.index("const %s" % name)
    ends = [txt.find(e, i) for e in ("\n}\n", "\n]\n")]
    j = min(e for e in ends if e != -1)
    return txt[i:j]


cat = read("scripts/data/game_catalog_v55_3.gd")
mc = read("scripts/data/meta_content_data.gd")
hd = read("scripts/data/heritage_data.gd")

cards = re.findall(r'^\t?"([^"]+)"\s*:\s*\{', block(cat, "CARDS"), re.M)
relics = re.findall(r'^\t?"([^"]+)"\s*:\s*\{', block(cat, "RELICS"), re.M)
equip = re.findall(r'^"([^"]+)":\{', block(cat, "EQUIP_DEFS"), re.M)
achs = re.findall(r'^"([^"]+)":\{"name"', block(cat, "ACHIEVEMENTS"), re.M)
races = re.findall(r'^\t"([^"]+)":\{"rarity"', block(cat, "RACES"), re.M)
endings = re.findall(r'^\t"([^"]+)":', block(cat, "ENDING_MANGA_TITLES"), re.M)
companions = re.findall(r'^\t"([^"]+)": "res://assets/companions', cat, re.M)
i = cat.index("const ENEMY_DEFS")
enemies = re.findall(r'\{"name":"([^"]+)"', cat[i:cat.index("\n]\n", i)])
# враги из встреч (по биомам) и боссы
i = cat.index("const ENCOUNTERS")
enemies += re.findall(r'"([^"]+)"', cat[i:cat.index("\n}\n", i)])
enemies = sorted(set(enemies))

order = re.search(r"const ORDER := \[(.*?)\]", hd).group(1)
heritages = re.findall(r'"([^"]+)"', order)
# узлы наследий: у каждого дерева блок "nodes":[{"id":..,"b":..}]; корни (b == -1) покупать не нужно
nodes_by_heritage = {}
for k, h in enumerate(heritages):
    start = hd.index('\t"%s": {"slug"' % h)
    end = hd.index('\t"%s": {"slug"' % heritages[k + 1]) if k + 1 < len(heritages) else len(hd)
    seg = hd[start:end]
    ids = re.findall(r'\{"id":"([^"]+)","n":"[^"]*","d":"[^"]*","b":(-?\d+)', seg)
    nodes_by_heritage[h] = [nid for nid, b in ids if int(b) != -1]

hall_nodes = re.findall(r'\{"id": "([^"]+)", "n":', mc)
challenges = re.findall(r'\{"id": "(ch_[^"]+)"', mc)
archive = re.findall(r'\{"id": "(ar_[^"]+)"', mc)
trials = re.findall(r'\{"id": "(t_[^"]+)"', mc)
arch_locked = re.findall(r'"([a-z_]+)"', block(mc, "LOCKED_ARCHETYPES"))
vows = re.findall(r'^\t"(v_[^"]+)":', block(mc, "VOWS"), re.M)
heritages_open = re.findall(r'"([^"]+)"', block(mc, "OPEN_HERITAGES"))

trial_stats = {t: {"wins": 1, "best_floor": 20} for t in trials}
life = {"runs": 120, "wins": 60, "deaths": 60, "kills": 4000, "bosses": 240, "elites": 400, "echo_total": ECHO,
        "best_floor": 20, "best_win_streak": 10, "win_streak": 3, "play_sec": 360000}

meta = {
    "heritage": {
        "echo": ECHO,
        "nodes": nodes_by_heritage,
        "crowns": {r: True for r in races},
        "life": life,
        "hall": {
            "nodes": hall_nodes,
            "chall": challenges,
            "arch": arch_locked,
            "relics": relics,
            "cards": cards,
            "archive": archive,
            "win_heritages": heritages,
            "notices": [],
            "unlock_q": [],
            "trials": trial_stats,
            "vows": {v: 0 for v in vows},
            "counters": {},
            "heat_best": 12,
            "migrated": True,
        },
    },
    "boss_kills": 240, "achievements": achs, "best_floor": 20, "runs": 120, "bonus": "",
    "talents": [], "talent_points": 0,
    "relics_seen": relics, "cards_seen": cards, "companions_seen": companions,
    "quests_done": [], "pending_quest_rewards": [], "enemies_seen": enemies, "equip_seen": equip,
    "enemy_mutations_seen": {}, "ending": "good", "endings_seen": endings,
    "runi_skins": [], "runi_skin": "default", "runi_skin_new": [],
    "ending_by_death": False, "ending_floor": 20, "ending_curses": 0,
}

OUT.write_text(json.dumps(meta, ensure_ascii=False), encoding="utf-8")
print("Записан", OUT)
for k, v in [("карт", cards), ("реликвий", relics), ("достижений", achs), ("рас (корон)", races),
             ("узлов Зала", hall_nodes), ("свершений", challenges), ("наград Архива", archive),
             ("испытаний", trials), ("архетипов", arch_locked), ("снаряжения", equip),
             ("врагов", enemies), ("спутников", companions), ("концовок", endings)]:
    print("  %-14s %d" % (k, len(v)))
print("  узлов наследий:", {h[:12]: len(v) for h, v in nodes_by_heritage.items()})
