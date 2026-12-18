# -*- coding: utf-8 -*-
"""Источник правды для нового контента: карты «Азарт» (d6) и «Золото», реликвии, расы Мидас и Шулер,
дерево «Зал предков», обеты, испытания, награды Архива, дары старта.

Правьте ЭТОТ файл и запускайте tools/gen_meta_content.py — он пишет
game/scripts/data/meta_content_data.gd и game/scripts/data/hall_data.gd.
"""


class Col(str):
    """Цвет в формате hex — в GDScript превращается в Color("hex")."""


# ----------------------------------------------------------------------------------------------
# ОПИСАНИЯ КАРТ (собираются из чисел, чтобы текст не расходился с механикой)
# ----------------------------------------------------------------------------------------------

def _pips(n):
    return "за очко"


def _common_tail(f, parts):
    """Общие эффекты (основной обработчик карт): уязвимость, ослабление, энергия, вампиризм, броня, шипы, сила."""
    if f.get("hits", 1) > 1:
        parts.append("Бьёт %d раза." % f["hits"])
    if f.get("vuln"):
        parts.append("Уязвимость %d." % f["vuln"])
    if f.get("weaken_dmg"):
        parts.append("Урон врага −%d." % f["weaken_dmg"])
    if f.get("energy_gain"):
        parts.append("+%d энергии." % f["energy_gain"])
    if f.get("lifesteal"):
        parts.append("Вампиризм +%d." % f["lifesteal"])
    if f.get("stone"):
        parts.append("+%d блока в начале хода." % f["stone"])
    if f.get("thorns"):
        parts.append("Шипы +%d." % f["thorns"])


def dice_desc(f):
    parts = []
    rolls = int(f.get("rolls", 1))
    sides = int(f.get("roll", 6))
    dn = "d%d" % sides
    if rolls == 1:
        parts.append("Брось %s." % dn)
    else:
        parts.append("Брось %d кости %s." % (rolls, dn) if rolls < 5 else "Брось %d костей %s." % (rolls, dn))
    if sides == 100:
        parts.append("Очки — десятки выпавшего числа (1–10).")
    tgt = " всем врагам" if f.get("multi") else ""
    if f.get("dmg_pip"):
        base = int(f.get("dmg", 0))
        parts.append(("%d урона%s +%d за очко." % (base, tgt, f["dmg_pip"])) if base > 0
                     else ("%d урона%s за очко." % (f["dmg_pip"], tgt)))
    elif f.get("dmg"):
        parts.append("%d урона%s." % (f["dmg"], tgt))
    if f.get("dmg_per_last_roll"):
        parts.append("%d урона +%d за очко последнего броска." % (f.get("dmg", 0), f["dmg_per_last_roll"]))
    if f.get("block_pip"):
        base = int(f.get("block", 0))
        parts.append(("%d блока +%d за очко." % (base, f["block_pip"])) if base > 0 else ("%d блока за очко." % f["block_pip"]))
    elif f.get("block"):
        parts.append("%d блока." % f["block"])
    if f.get("heal_pip"):
        parts.append("Лечение: %d за очко." % f["heal_pip"])
    if f.get("gold_pip"):
        parts.append("%d монет за очко." % f["gold_pip"])
    if f.get("poison_pip"):
        parts.append("%d яда за очко." % f["poison_pip"])
    if f.get("on6_dmg"):
        parts.append(("Шестёрка: +%d урона." if sides == 6 else "Максимум на кубике: +%d урона.") % f["on6_dmg"])
    if f.get("nat20_dmg"):
        parts.append("Выпало 20: +%d урона." % f["nat20_dmg"])
    if f.get("nat1_block"):
        parts.append("Выпало 1: +%d блока." % f["nat1_block"])
    if f.get("jackpot_dmg"):
        parts.append("96–100: +%d урона." % f["jackpot_dmg"])
    if f.get("jackpot_gold"):
        parts.append("96–100: +%d монет." % f["jackpot_gold"])
    if f.get("miss_block"):
        parts.append("1–10: +%d блока." % f["miss_block"])
    if f.get("double_bonus_dmg"):
        parts.append("Дубль: +%d урона." % f["double_bonus_dmg"])
    if f.get("energy_if"):
        parts.append("%d+: +1 энергии." % -(-int(f["energy_if"]) * sides // 6))
    if f.get("draw_if"):
        parts.append("%d+: добор %d." % (-(-int(f["draw_if"]) * sides // 6), f.get("draw_if_n", 1)))
    if f.get("reroll_gain"):
        parts.append("+%d перебросок кости в этом бою." % f["reroll_gain"])
    if f.get("force_star"):
        parts.append("Шестёрка всегда «звёздная»." if sides == 6 else "Максимум на кубике всегда «звёздный».")
    if f.get("strength"):
        parts.append("Сила +%d." % f["strength"])
    _common_tail(f, parts)
    if f.get("draw"):
        parts.append("Добор %d." % f["draw"])
    if f.get("exhaust"):
        parts.append("Сжигается.")
    return " ".join(parts)


def gold_desc(f):
    parts = []
    tgt = " всем врагам" if f.get("multi") else ""
    cap = int(f.get("gold_cap", 8))
    if f.get("dmg"):
        parts.append("%d урона%s." % (f["dmg"], tgt))
    if f.get("dmg_per_gold"):
        parts.append("+%d урона за каждые 25 монет (до +%d)." % (f["dmg_per_gold"], f["dmg_per_gold"] * cap))
    if f.get("block"):
        parts.append("%d блока." % f["block"])
    if f.get("block_per_gold"):
        parts.append("+%d блока за каждые 25 монет (до +%d)." % (f["block_per_gold"], f["block_per_gold"] * cap))
    if f.get("heal"):
        parts.append("Лечение %d." % f["heal"])
    if f.get("heal_per_gold"):
        parts.append("+%d лечения за каждые 25 монет (до +%d)." % (f["heal_per_gold"], f["heal_per_gold"] * cap))
    if f.get("spend"):
        parts.append("Потрать до %d монет." % f["spend"])
    if f.get("dmg_per_spent"):
        parts.append("+%d урона за каждые 5 потраченных монет." % f["dmg_per_spent"])
    if f.get("block_per_spent"):
        parts.append("+%d блока за каждые 5 потраченных монет." % f["block_per_spent"])
    if f.get("heal_per_spent"):
        parts.append("+%d лечения за каждые 5 потраченных монет." % f["heal_per_spent"])
    if f.get("gold_gain"):
        parts.append("+%d монет." % f["gold_gain"])
    if f.get("interest"):
        parts.append("Кошелёк +%d%% (не больше 15 монет)." % f["interest"])
    if f.get("gold_aura"):
        parts.append("До конца боя каждая сыгранная карта даёт +%d монет." % f["gold_aura"])
    if f.get("strength"):
        parts.append("Сила +%d." % f["strength"])
    _common_tail(f, parts)
    if f.get("draw"):
        parts.append("Добор %d." % f["draw"])
    if f.get("exhaust"):
        parts.append("Сжигается.")
    return " ".join(parts)


def _card(kind, cost, rarity, color, icon, **f):
    d = {"cost": cost}
    d.update(f)
    d["arch"] = kind
    d["rarity"] = rarity
    d["color"] = Col(color)
    d["icon"] = icon
    d["desc"] = dice_desc(f) if kind == "dice" else gold_desc(f)
    return d


VIOLET = "b57cff"
GOLD = "f2c53d"

# ---------------------------- Архетип «Азарт» (кубики d6) ----------------------------
DICE_CARDS = {
    # обычные
    "Бросок кости": _card("dice", 1, "common", VIOLET, "vortex", roll=6, dmg=2, dmg_pip=2),
    "Щит удачи": _card("dice", 1, "common", "7e7bd8", "shield", roll=6, block=2, block_pip=2),
    "Костяной град": _card("dice", 1, "common", VIOLET, "double", roll=6, rolls=2, dmg=1, dmg_pip=1),
    "Ставка": _card("dice", 0, "common", GOLD, "potion", roll=6, gold_pip=3, draw=1, exhaust=True),
    "Счастливый выпад": _card("dice", 1, "common", "d8b25a", "sword", roll=6, dmg=4, dmg_pip=1, on6_dmg=8),
    # редкие
    "Двойной риск": _card("dice", 2, "rare", VIOLET, "vortex", roll=6, rolls=2, dmg=2, dmg_pip=2),
    "Игра на опережение": _card("dice", 1, "rare", "9b8cff", "bolt", roll=6, block=2, block_pip=2, draw_if=4, draw_if_n=2),
    "Кубок судьбы": _card("dice", 2, "rare", "c8a0ff", "heart", roll=6, heal=2, heal_pip=2, energy_if=5),
    "Слепой случай": _card("dice", 1, "rare", "6fcf4a", "poison", roll=6, dmg=2, poison_pip=2),
    "Удар по очкам": _card("dice", 2, "rare", "e85b4f", "hammer", dmg=4, dmg_per_last_roll=3),
    "Перетасовка судьбы": _card("dice", 1, "rare", "8fd0ff", "weak", roll=6, block=3, block_pip=1, reroll_gain=1),
    # эпические
    "Шулерская рука": _card("dice", 2, "epic", "c85adf", "dagger", roll=6, dmg=4, dmg_pip=4, force_star=True),
    "Всё или ничего": _card("dice", 3, "epic", "ff5a2a", "meteor", roll=6, rolls=3, dmg=3, dmg_pip=2, multi=True),
    "Золотая кость": _card("dice", 2, "epic", GOLD, "vortex", roll=6, dmg=3, dmg_pip=3, gold_pip=3),
    # легендарная
    "Кости Бездны": _card("dice", 3, "legendary", "ff3a6a", "meteor", roll=6, rolls=2, dmg=4, dmg_pip=5, double_bonus_dmg=15),
    # --- V90: новые карты Азарта — усилители, защита и движок перебросов ---
    "Пригоршня костей": _card("dice", 1, "common", VIOLET, "double", roll=6, rolls=3, dmg_pip=1),
    "Ставка втёмную": _card("dice", 1, "common", "8a6adf", "weak", roll=6, block=3, block_pip=1, weaken_dmg=2),
    "Меченая кость": _card("dice", 1, "common", "c85adf", "dagger", roll=6, dmg=3, dmg_pip=1, vuln=2),
    "Удачный расклад": _card("dice", 0, "common", "9b8cff", "bolt", roll=6, draw_if=4, draw_if_n=2, reroll_gain=1, exhaust=True),
    "Кураж игрока": _card("dice", 1, "rare", "ff9a5a", "rage", roll=6, dmg=2, dmg_pip=1, strength=1),
    "Шулерский кон": _card("dice", 1, "rare", GOLD, "potion", roll=6, gold_pip=2, energy_if=4, draw=1),
    "Костяная стена": _card("dice", 2, "rare", "7e7bd8", "shield2", roll=6, rolls=2, block=4, block_pip=1, thorns=2),
    "Кровь на костях": _card("dice", 2, "rare", "d8405e", "heart", roll=6, dmg=3, dmg_pip=2, lifesteal=1),
    "Рука удачи": _card("dice", 2, "epic", "c8a0ff", "vortex", roll=6, rolls=2, reroll_gain=2, block=4, block_pip=1, draw=1),
    "Звёздный дождь": _card("dice", 3, "epic", "fff1a0", "meteor", roll=6, rolls=3, dmg=2, dmg_pip=2, multi=True, force_star=True),
    "Судьба в руках": _card("dice", 2, "legendary", "ff5ad8", "crown", roll=6, rolls=2, dmg=5, dmg_pip=3, energy_if=6, double_bonus_dmg=10, reroll_gain=1),
}

# --- V93: кубики побольше. d20 — крупные числа и «натуральная 20»; d100 — рискованный «куш» на 96–100 ---
DICE_CARDS.update({
    "Двадцатигранник": _card("dice", 1, "common", "5ab8ff", "vortex", roll=20, dmg=1, dmg_pip=1),
    "Щит двадцатки": _card("dice", 1, "common", "5ab8ff", "shield", roll=20, block=2, block_pip=1),
    "Критический бросок": _card("dice", 2, "rare", "ffcf5a", "sword", roll=20, dmg=3, dmg_pip=1, nat20_dmg=20),
    "Пакт с везением": _card("dice", 1, "rare", "5ab8ff", "bolt", roll=20, block=2, block_pip=1, nat1_block=12, draw_if=4, draw_if_n=1),
    "Двойная двадцатка": _card("dice", 2, "epic", "5ad8ff", "double", roll=20, rolls=2, dmg=2, dmg_pip=1, nat20_dmg=15, multi=True),
    "Рука бога случая": _card("dice", 3, "legendary", "ffe08a", "crown", roll=20, rolls=2, dmg=6, dmg_pip=2, nat20_dmg=30, energy_if=6, reroll_gain=1),
    "Столбик процентов": _card("dice", 1, "common", "ff8a5a", "potion", roll=100, gold_pip=2, jackpot_gold=30, draw=1, exhaust=True),
    "Сотня на кону": _card("dice", 1, "rare", "ff5a8a", "meteor", roll=100, dmg=2, dmg_pip=2, jackpot_dmg=25, miss_block=6),
    "Игра по-крупному": _card("dice", 2, "epic", "ff3a6a", "hammer", roll=100, dmg=4, dmg_pip=3, jackpot_dmg=40, miss_block=10, force_star=True),
    "Колесо сотни": _card("dice", 3, "legendary", "ff5ad8", "vortex", roll=100, rolls=2, dmg=6, dmg_pip=3, jackpot_dmg=60, jackpot_gold=50, reroll_gain=1),
})
# Часть старых карт переведена на крупные кубики (в Зале предков остаются открытыми теми же узлами).
for _name, _sides, _extra in (
    ("Счастливый выпад", 20, dict(dmg=3, dmg_pip=1, on6_dmg=10)),
    ("Кубок судьбы", 20, dict(heal=2, heal_pip=1, energy_if=5)),
    ("Кровь на костях", 20, dict(dmg=3, dmg_pip=1, lifesteal=1)),
    ("Золотая кость", 100, dict(dmg=3, dmg_pip=2, gold_pip=3, jackpot_gold=40)),
    ("Кости Бездны", 100, dict(rolls=2, dmg=4, dmg_pip=4, jackpot_dmg=50)),
):
    _old = DICE_CARDS[_name]
    DICE_CARDS[_name] = _card("dice", _old["cost"], _old["rarity"], str(_old["color"]), _old["icon"], roll=_sides, **_extra)
DICE_LATE = ["Шулерская рука", "Всё или ничего", "Золотая кость", "Кости Бездны", "Рука удачи", "Звёздный дождь", "Судьба в руках",
             "Двойная двадцатка", "Рука бога случая", "Игра по-крупному", "Колесо сотни"]

# Карты, закреплённые за расой Шулер (наследие случая): 5 стартовых + 2 дополнительные.
CHANCE_STARTERS = {
    "Кость наудачу": _card("dice", 1, "common", VIOLET, "vortex", roll=6, dmg=3, dmg_pip=1),
    "Прикрытие игрока": _card("dice", 1, "common", "7e7bd8", "shield", roll=6, block=3, block_pip=1),
    "Метнуть пару": _card("dice", 1, "common", VIOLET, "double", roll=6, rolls=2, dmg=1, dmg_pip=1),
    "Ставка на тень": _card("dice", 0, "common", GOLD, "potion", roll=6, gold_pip=2, draw=1, exhaust=True),
    "Лёгкая рука": _card("dice", 1, "common", "d8b25a", "dagger", roll=6, dmg=3, dmg_pip=1, on6_dmg=6),
}
CHANCE_EXTRA = {
    "Крапленая колода": _card("dice", 2, "rare", "9b8cff", "bolt", roll=6, rolls=2, block=2, block_pip=1, draw_if=4, draw_if_n=1, reroll_gain=1),
    "Верная кость": _card("dice", 2, "rare", "c85adf", "sword", roll=6, dmg=5, dmg_pip=3, force_star=True),
}

# ---------------------------- Архетип «Золото» ----------------------------
GOLD_CARDS = {
    "Звонкая монета": _card("gold", 1, "common", GOLD, "sword", dmg=4, gold_gain=3),
    "Тяжёлый удар кошелём": _card("gold", 1, "common", "d8a83a", "hammer", dmg=3, dmg_per_gold=1),
    "Монетный щит": _card("gold", 1, "common", "d8b25a", "shield", block=4, block_per_gold=1),
    "Медный залог": _card("gold", 0, "common", "b87333", "potion", gold_gain=8, draw=1, exhaust=True),
    "Взятка": _card("gold", 1, "common", "c9a24a", "shield2", spend=10, block=5, block_per_spent=1),
    "Золотой удар": _card("gold", 2, "rare", GOLD, "bolt", dmg=6, dmg_per_gold=2),
    "Процент": _card("gold", 1, "rare", "e8c85a", "potion", interest=10, draw=1, exhaust=True),
    "Расплата золотом": _card("gold", 2, "rare", "e85b4f", "meteor", spend=30, dmg=4, dmg_per_spent=1),
    "Золотая жила": _card("gold", 2, "rare", "d8a83a", "shield2", gold_gain=12, block=8),
    "Купеческая выручка": _card("gold", 1, "rare", "e8c85a", "heart", heal=4, heal_per_gold=1),
    "Король монет": _card("gold", 2, "epic", GOLD, "vortex", dmg=8, dmg_per_gold=1, multi=True),
    "Золотой дождь": _card("gold", 2, "epic", "ffd84a", "meteor", gold_gain=20, dmg=6, multi=True),
    "Алхимия золота": _card("gold", 1, "epic", "ffe08a", "potion", gold_aura=2, exhaust=True),
    "Прикосновение Мидаса": _card("gold", 3, "legendary", "fff0a0", "hammer", dmg=14, dmg_per_gold=2, gold_cap=12, strength=2, exhaust=True),
    # --- V90: новые карты Золота — экономика, защита и финишеры ---
    "Мешочек серебра": _card("gold", 1, "common", "c9c9d6", "shield", block=3, block_per_gold=1, gold_gain=3),
    "Подкуп стражи": _card("gold", 1, "common", "c9a24a", "weak", spend=12, weaken_dmg=3, block=3, block_per_spent=1),
    "Звонкий град": _card("gold", 1, "common", GOLD, "double", dmg=2, hits=2, dmg_per_gold=1, gold_cap=4),
    "Сделка": _card("gold", 0, "common", "e8c85a", "bolt", spend=15, energy_gain=1, draw=1, exhaust=True),
    "Золотая клятва": _card("gold", 1, "rare", "ff9a5a", "rage", spend=20, strength=2, exhaust=True),
    "Бронзовый доспех": _card("gold", 2, "rare", "b87333", "shield2", stone=2, block=6, block_per_gold=1),
    "Рыночная метка": _card("gold", 1, "rare", "d8a83a", "dagger", dmg=4, vuln=2, gold_gain=6),
    "Долговая яма": _card("gold", 2, "rare", "e85b4f", "hammer", spend=40, dmg=6, dmg_per_spent=2),
    "Королевская казна": _card("gold", 2, "epic", "ffe08a", "crown", gold_gain=15, interest=10, block=8),
    "Золотые шипы": _card("gold", 2, "epic", "ffd84a", "shield", thorns=3, block=5, block_per_gold=1, gold_cap=10),
    "Длань Мидаса": _card("gold", 3, "legendary", "fff0a0", "meteor", dmg=10, dmg_per_gold=2, gold_cap=10, multi=True, gold_gain=10),
}
GOLD_LATE = ["Король монет", "Золотой дождь", "Алхимия золота", "Прикосновение Мидаса", "Королевская казна", "Золотые шипы", "Длань Мидаса"]

MIDAS_STARTERS = {
    "Золотая пыль": _card("gold", 1, "common", GOLD, "sword", dmg=5, gold_gain=2),
    "Позолоченный щит": _card("gold", 1, "common", "d8b25a", "shield", block=6, block_per_gold=1),
    "Звон монет": _card("gold", 1, "common", "d8a83a", "hammer", dmg=3, dmg_per_gold=1),
    "Откуп": _card("gold", 1, "common", "c9a24a", "shield2", spend=8, block=4, block_per_spent=1, draw=1),
    "Блеск богатства": _card("gold", 1, "common", "e8c85a", "potion", gold_gain=6, draw=1),
}
MIDAS_EXTRA = {
    "Касание золота": _card("gold", 2, "rare", "ffd84a", "bolt", dmg=8, dmg_per_gold=1, gold_gain=5),
    "Королевский откуп": _card("gold", 2, "rare", "e8c85a", "heart", spend=20, heal=3, heal_per_spent=1, dmg=4, dmg_per_spent=1),
}


def upgrade_for(card):
    """Улучшение карты «+»: числа растут, текст пересобирается из тех же шаблонов."""
    up = {}
    for key, inc in (("dmg", 3), ("block", 3), ("heal", 2), ("dmg_pip", 1), ("block_pip", 1), ("heal_pip", 1),
                     ("gold_pip", 1), ("poison_pip", 1), ("dmg_per_gold", 1), ("block_per_gold", 1),
                     ("heal_per_gold", 1), ("gold_gain", 5), ("dmg_per_spent", 1), ("block_per_spent", 1),
                     ("heal_per_spent", 1), ("on6_dmg", 4), ("double_bonus_dmg", 5), ("dmg_per_last_roll", 1),
                     ("interest", 5), ("gold_aura", 1)):
        if key in card and card[key]:
            if key in ("dmg", "block", "heal") and card.get("rarity") in ("epic", "legendary"):
                up[key] = card[key] + inc + 1
            else:
                up[key] = card[key] + inc
            break
    if not up:
        up["cost"] = max(0, card["cost"] - 1) if card["cost"] > 0 else 0
        if card["cost"] == 0:
            up["draw"] = int(card.get("draw", 0)) + 1
    merged = {k: v for k, v in card.items() if k not in ("desc", "color")}
    merged.update(up)
    up["up_desc"] = dice_desc(merged) if card["arch"] == "dice" else gold_desc(merged)
    return up


# ----------------------------------------------------------------------------------------------
# РЕЛИКВИИ
# ----------------------------------------------------------------------------------------------
RELICS = {
    # --- кости ---
    "Кость предка": {"desc": "+1 очко к каждому броску кости (d6, d20 и d100).", "rarity": "common", "eff": "dice_plus", "val": 1, "obtain": "Свершения", "arch": "dice", "icon": "relic_d6_bone.png"},
    "Стакан шулера": {"desc": "+1 бесплатный перебросок кости за бой.", "rarity": "rare", "eff": "dice_reroll", "val": 1, "obtain": "Свершения, Зал предков", "arch": "dice", "icon": "relic_d6_cup.png"},
    "Тяжёлая кость": {"desc": "Минимальная грань кубика — 2 из 6 (на d20 — 5, на d100 — 18).", "rarity": "rare", "eff": "dice_floor", "val": 2, "obtain": "Зал предков", "arch": "dice", "icon": "relic_d6_ring.png"},
    "Кубок Азарта": {"desc": "+15% к шансу «звёздного» броска: максимальная грань кости считается дважды.", "rarity": "epic", "eff": "dice_crit_pct", "val": 15, "obtain": "Свершения", "arch": "dice", "icon": "relic_d6_ruby.png"},
    "Сердце игрока": {"desc": "Каждый бросок кости (d6, d20 или d100) лечит 1 HP.", "rarity": "epic", "eff": "dice_heal", "val": 1, "obtain": "Архив", "arch": "dice", "icon": "relic_d6_hourglass.png"},
    "Серебряный кубок": {"desc": "Первая карта-бросок каждого хода бросает на одну кость больше.", "rarity": "legendary", "eff": "dice_extra", "val": 1, "obtain": "Свершения", "arch": "dice", "icon": "relic_d6_chalice.png"},
    # --- золото ---
    "Золотой зуб": {"desc": "+6 монет после каждой победы в бою.", "rarity": "common", "eff": "gold_victory", "val": 6, "obtain": "Свершения", "arch": "gold", "icon": "relic_gold_pendant.png"},
    "Тяжёлый кошель": {"desc": "+1 к урону атак за каждые 50 монет в кошельке (не больше +6).", "rarity": "common", "eff": "gold_atk", "val": 1, "obtain": "Свершения", "arch": "gold", "icon": "relic_gold_purse.png"},
    "Копилка Мидаса": {"desc": "После боя кошелёк прирастает на 5% (не больше 10 монет).", "rarity": "rare", "eff": "gold_interest_relic", "val": 5, "obtain": "Свершения", "arch": "gold", "icon": "relic_gold_chest.png"},
    "Печать торговца": {"desc": "Цены в магазинах ниже на 10%.", "rarity": "rare", "eff": "shop_discount", "val": 10, "obtain": "Свершения", "arch": "gold", "icon": "relic_gold_shield.png"},
    "Золотая броня": {"desc": "+1 блока в начале боя за каждые 25 монет (не больше +10).", "rarity": "epic", "eff": "gold_armor", "val": 1, "obtain": "Архив", "arch": "gold", "icon": "relic_gold_gauntlet.png"},
    "Венец Мидаса": {"desc": "Карты Золота на 25% сильнее. +8 монет после победы.", "rarity": "legendary", "eff": "gold_card_pct", "val": 25, "obtain": "Свершения", "arch": "gold", "icon": "relic_gold_crown.png"},
    # --- прочие школы (используют уже существующие эффекты) ---
    "Зимний осколок": {"desc": "+12% к шансу заморозить врага атакой.", "rarity": "rare", "eff": "freeze_chance", "val": 12, "obtain": "Свершения", "arch": "ice", "icon": "relic_ice_key.png"},
    "Сердце стужи": {"desc": "+8% к уклонению.", "rarity": "epic", "eff": "dodge", "val": 8, "obtain": "Свершения", "arch": "ice", "icon": "relic_ice_mask.png"},
    "Кубок силы": {"desc": "+2 к урону оружия.", "rarity": "rare", "eff": "weapon_dmg", "val": 2, "obtain": "Свершения", "arch": "strength", "icon": "relic_str_scale.png"},
    "Пояс гиганта": {"desc": "+14 к максимальному HP.", "rarity": "epic", "eff": "max_hp", "val": 14, "obtain": "Архив", "arch": "strength", "icon": "relic_str_ledger.png"},
}
LOCKED_RELICS = list(RELICS.keys())  # все новые реликвии закрыты, пока их не откроет Зал предков

RELIC_LORE = {
    "Кость предка": "Старая игральная кость, стёртая тысячей бросков. Грани её помнят удачу рода.",
    "Стакан шулера": "Медный стакан с выбитой лилией. В нём всегда застревает одна лишняя попытка.",
    "Тяжёлая кость": "Кость, залитая свинцом с одного угла. Единица на ней не выпадает никогда.",
    "Кубок Азарта": "Рубиновые точки на костяной грани горят, когда судьба склоняется на твою сторону.",
    "Сердце игрока": "Песок в нём течёт только пока кости катятся. Азарт согревает лучше огня.",
    "Серебряный кубок": "Кубок, в котором кости бросают сами себя. Одна из них всегда лишняя.",
    "Золотой зуб": "Улыбка менялы. Каждая победа отзывается звоном в кармане.",
    "Тяжёлый кошель": "Чем туже он набит, тем крепче бьёт рука, которая его держит.",
    "Копилка Мидаса": "Сундучок, где монеты размножаются, пока владелец спит.",
    "Печать торговца": "Оттиск гильдии на воске. Лавочники сбавляют цену, едва его завидев.",
    "Золотая броня": "Латная перчатка из литых монет. Звенит громче, чем бьёт, но защищает надёжно.",
    "Венец Мидаса": "Корона, от которой всё вокруг становится золотом. Остаётся лишь научиться этим пользоваться.",
    "Зимний осколок": "Ключ из вечного льда. Всё, что он коснётся, медленно замирает.",
    "Сердце стужи": "Маска, под которой лицо не дрогнет ни от страха, ни от клинка.",
    "Кубок силы": "Весы силы: чем тяжелее ноша, тем тяжелее удар.",
    "Пояс гиганта": "Пояс из учётной книги великанов: каждая запись в ней — ещё один шрам, переживший битву.",
}

# ----------------------------------------------------------------------------------------------
# РАСЫ, НАСЛЕДИЯ, ТАЛАНТЫ ЗАБЕГА
# ----------------------------------------------------------------------------------------------
RACES = {
    "Мидас": {"rarity": "epic", "desc": "+35 золота, +1 урона, −4 макс HP. Пассив: карты Золота на 25% сильнее", "eff": {"gold": 35, "flat_dmg": 1, "max_hp": -4}},
    "Шулер": {"rarity": "rare", "desc": "+15 золота, +5% крита. Пассив: +1 бесплатный перебросок кости за бой", "eff": {"gold": 15, "crit": 0.05}},
}
RACE_HERITAGE = {"Мидас": "Наследие золота", "Шулер": "Наследие случая"}
RACE_PORTRAIT = {
    "Мидас": ("midas", "assets/races/portraits_v58/race_portrait_25_midas.png"),
    "Шулер": ("gambler", "assets/races/portraits_v58/race_portrait_26_gambler.png"),
}
HERITAGE_CARD_SETS = {
    "Наследие золота": list(MIDAS_STARTERS.keys()),
    "Наследие случая": list(CHANCE_STARTERS.keys()),
}
HERITAGE_EXTRA_CARD_OWNERS = {}
for _n in MIDAS_EXTRA:
    HERITAGE_EXTRA_CARD_OWNERS[_n] = "Наследие золота"
for _n in CHANCE_EXTRA:
    HERITAGE_EXTRA_CARD_OWNERS[_n] = "Наследие случая"

ARCHETYPES = {
    "dice": {"title": "Азарт (кости d6, d20, d100)", "color": Col(VIOLET),
             "hint": "Карты бросают d6, d20 или d100: результат даёт урон, блок, лечение или монеты. Бесплатные перебросы, минимальная грань и «звёздные» шестёрки делают броски надёжнее."},
    "gold": {"title": "Золото", "color": Col(GOLD),
             "hint": "Кошелёк — оружие: карты бьют и защищают за каждые 25 монет, а часть монет можно потратить прямо в бою ради мощного эффекта."},
}


def _tree(slug, color, branches):
    out = []
    for bi, (key, name, sub, col, tiers) in enumerate(branches):
        out.append({"key": key, "name": name, "subtitle": sub, "color": Col(col),
                    "tiers": [{"id": "%s_rt_%s%d" % (slug, key, ti + 1), "name": t[0], "desc": t[1], "cost": cost, "eff": t[2]}
                              for ti, (t, cost) in enumerate(zip(tiers, (1, 2, 3, 5)))]})
    return {"color": Col(color), "branches": out}


RACE_TREES = {
    "Наследие золота": _tree("gld", GOLD, [
        ("purse", "Кошелёк", "Монеты в начале пути", "d8a83a", [
            ("Тугой кошель", "+25 золота", {"gold": 25}), ("Закалка", "+6 к максимальному HP", {"max_hp": 6}),
            ("Золотой запас", "+40 золота", {"gold": 40}), ("Крепкий сундук", "+8 к максимальному HP", {"max_hp": 8})]),
        ("hand", "Золотая рука", "Урон и критические удары", "e85b4f", [
            ("Монетный удар", "+1 к урону атак", {"flat_dmg": 1}), ("Точный счёт", "+5% к шансу критического удара", {"crit": 0.05}),
            ("Тяжёлая рука", "Ещё +2 к урону атак", {"flat_dmg": 2}), ("Расчётливый удар", "Ещё +8% к критическому удару", {"crit": 0.08})]),
        ("armor", "Золотой панцирь", "Блок и шипы", "5aa8d8", [
            ("Позолота", "+1 блока в начале хода", {"stone": 1}), ("Острые края", "+2 шипов", {"thorns": 2}),
            ("Монетная броня", "+2 блока в начале хода", {"stone": 2}), ("Золотая кожа", "Получаемый удар не превышает 30", {"damage_cap": 30})]),
        ("trade", "Торговый дар", "Зелья и добор", "f2c53d", [
            ("Лавка алхимика", "+1 зелье", {"potion": 1}), ("Выручка", "+30 золота", {"gold": 30}),
            ("Спокойная торговля", "+1 HP в начале хода", {"regen": 1}), ("Деловая хватка", "+1 карта добора за ход", {"draw": 1})]),
    ]),
    "Наследие случая": _tree("chn", "b57cff", [
        ("bones", "Верные кости", "Урон и критические удары", "b57cff", [
            ("Горячая рука", "+1 к урону атак", {"flat_dmg": 1}), ("Азарт", "+5% к шансу критического удара", {"crit": 0.05}),
            ("Всё на кон", "Ещё +2 к урону атак", {"flat_dmg": 2}), ("Звёздный час", "Ещё +8% к критическому удару", {"crit": 0.08})]),
        ("luck", "Игра на удачу", "Уклонение и энергия", "e85b4f", [
            ("Везучая рубашка", "+4% уклонения", {"dodge": 0.04}), ("Быстрые пальцы", "+1 карта добора за ход", {"draw": 1}),
            ("Фарт", "Ещё +5% уклонения", {"dodge": 0.05}), ("Любимец судьбы", "+1 энергия в начале хода", {"energy_turn": 1})]),
        ("guard", "Запас на проигрыш", "Блок и жизнь", "5aa8d8", [
            ("Стойка игрока", "+1 блока в начале хода", {"stone": 1}), ("Крепкие нервы", "+6 к максимальному HP", {"max_hp": 6}),
            ("Второе дыхание", "+1 HP в начале хода", {"regen": 1}), ("Железные нервы", "+10 к максимальному HP", {"max_hp": 10})]),
        ("jackpot", "Азартный куш", "Золото и зелья", "d8a83a", [
            ("Карманные деньги", "+20 золота", {"gold": 20}), ("Зелье удачи", "+1 зелье", {"potion": 1}),
            ("Выигрыш", "+30 золота", {"gold": 30}), ("Куш", "+1 зелье и +20 золота", {"potion": 1, "gold": 20})]),
    ]),
}

# Дополнительные знаки для сводки в Архиве карт: какие карты считаются «азартом» и «золотом»
ARCHETYPE_CARDS = {
    "dice": list(DICE_CARDS.keys()) + list(CHANCE_STARTERS.keys()) + list(CHANCE_EXTRA.keys()),
    "gold": list(GOLD_CARDS.keys()) + list(MIDAS_STARTERS.keys()) + list(MIDAS_EXTRA.keys()),
}

ACHIEVEMENTS = {
    "hall_first": {"name": "Первый шаг рода", "desc": "Изучить первый узел Зала предков"},
    "hall_20": {"name": "Корни и ветви", "desc": "Изучить 20 узлов Зала предков"},
    "hall_all_heritage": {"name": "Все наследия", "desc": "Открыть все наследия в Зале предков"},
    "vow_first": {"name": "Данный обет", "desc": "Начать забег хотя бы с одним обетом"},
    "vow_heat_10": {"name": "Тяжесть клятвы", "desc": "Победить в забеге с тяжестью обетов 10 и выше"},
    "d6_rolls_50": {"name": "Кости летят", "desc": "Бросить d6 картами 50 раз за всё время"},
    "d6_six_10": {"name": "Шестёрка за шестёркой", "desc": "Выбросить шестёрку на d6 десять раз"},
    "d20_nat20_3": {"name": "Двадцатка!", "desc": "Выбросить 20 на d20 картами три раза за всё время"},
    "d100_max_1": {"name": "Сотка судьбы", "desc": "Выбросить 100 на d100 картой Азарта"},
    "gold_cards_30": {"name": "Золото в деле", "desc": "Сыграть 30 карт Золота за всё время"},
    "midas_win": {"name": "Всё обращается в золото", "desc": "Победить в забеге за Мидаса"},
    "gambler_win": {"name": "Рука фортуны", "desc": "Победить в забеге за Шулера"},
    "archive_full": {"name": "Хранитель Архива", "desc": "Получить все награды Архива"},
    "vow_max_rank": {"name": "Предел клятвы", "desc": "Начать забег с обетом, взятым на высший ранг"},
    "vow_echo_50": {"name": "Эхо веков", "desc": "Победить в забеге, где обеты дали не меньше +50% к Эху предков"},
    "feat_5": {"name": "Пять свершений", "desc": "Выполнить 5 свершений"},
    "feat_all": {"name": "Все свершения", "desc": "Выполнить все свершения"},
    "hall_all_nodes": {"name": "Род без пробелов", "desc": "Изучить все узлы Зала предков"},
    "arch_all": {"name": "Все школы", "desc": "Открыть все архетипы карт"},
    "trial_first": {"name": "Первое испытание", "desc": "Пройти любое испытание"},
    "trial_3": {"name": "Закалённый", "desc": "Пройти 3 разных испытания"},
    "trial_all": {"name": "Мастер испытаний", "desc": "Пройти все испытания"},
    "tr_gambler": {"name": "Шулерская рулетка", "desc": "Пройти испытание «Шулерская рулетка»"},
    "tr_midas": {"name": "Прикосновение Мидаса", "desc": "Пройти испытание «Прикосновение Мидаса»"},
    "tr_blood": {"name": "Кровавый пакт", "desc": "Пройти испытание «Кровавый пакт»"},
    "tr_forge": {"name": "Кузнец Титанов", "desc": "Пройти испытание «Кузнец Титанов»"},
    "tr_ember": {"name": "Пепельный путь", "desc": "Пройти испытание «Пепельный путь»"},
    "tr_venom": {"name": "Туман отравителя", "desc": "Пройти испытание «Туман отравителя»"},
    "tr_abyss": {"name": "Зов Бездны", "desc": "Пройти испытание «Зов Бездны»"},
    "tr_shadow": {"name": "Пляска теней", "desc": "Пройти испытание «Пляска теней»"},
}

# ----------------------------------------------------------------------------------------------
# ЗАЛ ПРЕДКОВ: общее дерево
# ----------------------------------------------------------------------------------------------
BRANCHES = [
    {"key": "roots", "name": "Корни рода", "sub": "Наследия и редкость рас", "color": "d8a83a", "emblem": "hall_blood"},
    {"key": "arsenal", "name": "Арсенал", "sub": "Архетипы карт и реликвии", "color": "e85b4f", "emblem": "hall_arsenal"},
    {"key": "gifts", "name": "Дары предков", "sub": "Что у героя в начале забега", "color": "5aa8d8", "emblem": "hall_gifts"},
    {"key": "wheel", "name": "Колесо судьбы", "sub": "Случайные дары на старте", "color": "b57cff", "emblem": "hall_perks"},
    {"key": "vows", "name": "Слава и обеты", "sub": "Тяжесть, Эхо, вторая жизнь", "color": "f2c53d", "emblem": "hall_vows"},
]


def N(i, name, desc, br, gx, gy, cost, kind, req=None, req_any=None, gate=None, **payload):
    d = {"id": i, "n": name, "d": desc, "br": br, "gx": gx, "gy": gy, "cost": cost, "kind": kind,
         "req": req or [], "req_any": req_any or [], "gate": gate or ""}
    d.update(payload)
    return d


NODES = [
    # --- Корни рода ---
    N("h_elf", "Дозор леса", "Открывает наследие эльфов: лесные народы появляются в выборе расы.", 0, 0, 0, 60, "heritage", heritage="Наследие эльфов"),
    N("h_mnt", "Горный завет", "Открывает наследие гор: гномы и дварфы появляются в выборе расы.", 0, 0, 2, 60, "heritage", heritage="Наследие гор"),
    N("h_nig", "Ночные тропы", "Открывает наследие ночи: вампиры, баньши, скелеты.", 0, 1, 0, 140, "heritage", req=["h_elf"], heritage="Наследие ночи"),
    N("h_hrd", "Зов орды", "Открывает наследие орды: орки, гоблины, тролли.", 0, 1, 2, 90, "heritage", req=["h_mnt"], heritage="Наследие орды"),
    N("rr_rare", "Редкие предки", "В выборе рас появляются редкие расы открытых наследий.", 0, 1, 1, 150, "rarity", req_any=["h_elf", "h_mnt"], rarity="rare"),
    N("h_mon", "Глубинные твари", "Открывает наследие монстров: чудовищные народы.", 0, 2, 2, 180, "heritage", req=["h_hrd"], heritage="Наследие монстров"),
    N("h_drg", "Драконья кровь", "Открывает наследие драконов.", 0, 2, 1, 240, "heritage", req=["h_nig", "h_hrd"], heritage="Наследие драконов"),
    N("rr_epic", "Эпические предки", "Эпические расы открытых наследий появляются в выборе.", 0, 2, 0, 320, "rarity", req=["rr_rare"], rarity="epic"),
    N("rr_leg", "Легенды крови", "Легендарные расы открытых наследий появляются в выборе.", 0, 3, 0, 600, "rarity", req=["rr_epic", "h_drg"], gate="ch_clans", rarity="legendary"),
    N("h_chn", "Кости судьбы", "Открывает наследие случая: раса Шулер и её наследие на 20 узлов. Нужно свершение «Игрок в кости».", 0, 0, 3, 240, "heritage", gate="ch_fate", heritage="Наследие случая"),
    N("h_gld", "Рука Мидаса", "Открывает наследие золота: раса Мидас и её наследие на 20 узлов. Нужно свершение «Золотая лихорадка II».", 0, 0, 4, 280, "heritage", gate="ch_gold2", heritage="Наследие золота"),
    # --- Арсенал ---
    N("a_burn", "Пепел", "Открывает карты архетипа «Пепел» (сожжение).", 1, 0, 0, 80, "archetype", archetype="burn"),
    N("a_disc", "Эхо сброса", "Открывает карты архетипа «Отголоски» (сброс).", 1, 0, 1, 80, "archetype", archetype="discard"),
    N("a_ice", "Иней", "Открывает карты архетипа «Лёд».", 1, 0, 2, 100, "archetype", archetype="ice"),
    N("a_blood", "Школа крови", "Открывает карты архетипа «Кровь».", 1, 1, 1, 120, "archetype", req_any=["a_burn", "a_disc"], archetype="blood"),
    N("a_curse", "Скверна", "Открывает карты архетипа «Скверна» (проклятия).", 1, 2, 1, 170, "archetype", req=["a_blood"], archetype="curse"),
    N("a_dice", "Азарт: кости", "Открывает архетип «Азарт»: карты с броском d6. Нужно свершение «Игрок в кости».", 1, 0, 3, 150, "archetype", gate="ch_fate", archetype="dice"),
    N("a_dice2", "Азартные игры", "Открывает эпические и легендарные карты Азарта.", 1, 1, 3, 300, "cards", req=["a_dice"], gate="ch_dice_play", cards=DICE_LATE),
    N("ar_dice", "Тайник костей", "Открывает реликвии костей: «Тяжёлая кость» и «Стакан шулера».", 1, 2, 3, 180, "relics", req=["a_dice"], relics=["Тяжёлая кость", "Стакан шулера"]),
    N("a_gold", "Золотая школа", "Открывает архетип «Золото»: карты, чья сила растёт вместе с кошельком. Нужно свершение «Золотая лихорадка I».", 1, 0, 4, 150, "archetype", gate="ch_gold", archetype="gold"),
    N("a_gold2", "Королевская казна", "Открывает эпические и легендарные карты Золота.", 1, 1, 4, 300, "cards", req=["a_gold"], gate="ch_gold_play", cards=GOLD_LATE),
    N("ar_gold", "Тайник монет", "Открывает реликвии золота: «Золотой зуб» и «Тяжёлый кошель».", 1, 2, 4, 180, "relics", req=["a_gold"], relics=["Золотой зуб", "Тяжёлый кошель"]),
    # --- Дары предков ---
    N("g_gold1", "Лёгкая ноша", "+30 монет в начале каждого забега.", 2, 0, 0, 40, "perk", eff={"gold": 30}),
    N("g_gold2", "Кошель странника", "Ещё +40 монет в начале забега.", 2, 1, 0, 110, "perk", req=["g_gold1"], eff={"gold": 40}),
    N("g_gold3", "Наследный капитал", "Ещё +60 монет в начале забега.", 2, 2, 0, 260, "perk", req=["g_gold2"], eff={"gold": 60}),
    N("g_pot1", "Фляга зелий", "+1 случайное зелье в начале забега.", 2, 0, 1, 50, "perk", eff={"potion": 1}),
    N("g_pot2", "Дорожная аптечка", "Ещё +1 зелье и +4% HP после каждого боя.", 2, 1, 1, 130, "perk", req=["g_pot1"], eff={"potion": 1, "battle_heal_pct": 4}),
    N("g_hp1", "Закалка рода", "+5 к максимальному HP.", 2, 0, 2, 70, "perk", eff={"max_hp": 5}),
    N("g_hp2", "Сталь предков", "Ещё +8 к максимальному HP.", 2, 1, 2, 170, "perk", req=["g_hp1"], eff={"max_hp": 8}),
    N("g_hp3", "Несокрушимый дух", "Ещё +12 к максимальному HP.", 2, 2, 2, 360, "perk", req=["g_hp2"], eff={"max_hp": 12}),
    N("g_atk", "Первый удар", "+1 к урону атак.", 2, 0, 3, 150, "perk", eff={"flat_dmg": 1}),
    N("g_blk", "Железная привычка", "+3 блока в начале каждого боя.", 2, 1, 3, 120, "perk", req=["g_atk"], eff={"battle_block": 3}),
    N("g_rel1", "Находка", "В начале забега — случайная обычная реликвия.", 2, 0, 4, 120, "relic_gift", rarity_max="common", pick=1),
    N("g_rel2", "Наследная вещь", "Случайная реликвия до редкой включительно.", 2, 1, 4, 260, "relic_gift", req=["g_rel1"], rarity_max="rare", pick=1),
    N("g_rel3", "Тайник предков", "Случайная реликвия до эпической включительно.", 2, 2, 4, 520, "relic_gift", req=["g_rel2"], rarity_max="epic", pick=1),
    N("g_relS", "Реликвия школы", "Случайная реликвия школы, к которой тянется ваша стартовая колода.", 2, 2, 3, 340, "relic_gift", req=["g_rel2"], rarity_max="epic", pick=1, school=True),
    N("g_rel4", "Выбор предка", "Выберите 1 реликвию из трёх случайных (до эпических).", 2, 3, 4, 700, "relic_gift", req=["g_rel3"], rarity_max="epic", pick=3),
    N("g_card", "Тайная карта", "В начале забега в колоду добавляется случайная редкая карта.", 2, 3, 1, 200, "card_gift", req=["g_pot2"], rarity="rare"),
    N("g_forge", "Предковая ковка", "Одна случайная стартовая карта сразу улучшена.", 2, 3, 2, 180, "forge_gift", req=["g_hp2"]),
    # --- Колесо судьбы ---
    N("w_wheel", "Колесо предков", "В начале каждого забега выпадает случайный дар из обычных.", 3, 0, 0, 150, "wheel", level=1),
    N("w_reroll", "Переброс колеса", "Один бесплатный перебросок выпавшего дара.", 3, 1, 1, 220, "wheel_reroll", req=["w_wheel"]),
    N("w_wheel2", "Широкое колесо", "В колесо добавляются редкие дары.", 3, 1, 0, 300, "wheel", req=["w_wheel"], level=2),
    N("w_wheel3", "Золотое колесо", "В колесо добавляются эпические дары.", 3, 2, 0, 600, "wheel", req=["w_wheel2"], level=3),
    N("w_two", "Второе деление", "Выпадает два дара вместо одного.", 3, 2, 1, 450, "wheel_count", req=["w_wheel2"], count=2),
    N("w_pick", "Рука судьбы", "Выпадает три дара — один из них можно выбрать.", 3, 3, 0, 800, "wheel_pick", req=["w_wheel3", "w_two"]),
    # --- Слава и обеты ---
    N("v_pack1", "Обеты ярости", "Открывает обеты: «Каменные шкуры», «Подкрепление», «Вызов босса».", 4, 0, 0, 90, "vows", vow_pack=1),
    N("v_pack2", "Обеты нужды", "Открывает обеты: «Тревожный сон», «Хрупкие кости», «Пустой кошель».", 4, 0, 1, 90, "vows", vow_pack=2),
    N("v_pack3", "Обеты тьмы", "Открывает обеты: «Проклятая колода», «Слабость героя», «Кровоточащие раны».", 4, 1, 0, 180, "vows", req=["v_pack1"], vow_pack=3),
    N("v_pack4", "Обеты рока", "Открывает обеты: «Дань мытарям», «Цена победы», «Утомление». Нужно свершение «Первый обет».", 4, 1, 1, 180, "vows", req=["v_pack2"], gate="ch_heat5", vow_pack=4),
    N("v_heat1", "Тяжесть 20", "Предел тяжести обетов поднимается с 12 до 20.", 4, 2, 0, 200, "heat_cap", req_any=["v_pack1", "v_pack2"], cap=20),
    N("v_heat2", "Тяжесть 30", "Предел тяжести обетов — 30.", 4, 3, 0, 400, "heat_cap", req=["v_heat1"], cap=30),
    N("v_heat3", "Тяжесть 40", "Предел тяжести обетов — 40. Нужно свершение «Тяжесть обетов».", 4, 4, 0, 800, "heat_cap", req=["v_heat2"], gate="ch_heat15", cap=40),
    N("e_echo1", "Эхо рода I", "+5% Эха предков за каждый забег.", 4, 0, 2, 100, "perk", eff={"echo_pct": 5}),
    N("e_echo2", "Эхо рода II", "Ещё +8% Эха предков за забег.", 4, 1, 2, 260, "perk", req=["e_echo1"], eff={"echo_pct": 8}),
    N("e_echo3", "Эхо рода III", "Ещё +12% Эха предков за забег.", 4, 2, 2, 520, "perk", req=["e_echo2"], eff={"echo_pct": 12}),
    N("e_rev", "Вторая жизнь", "Один раз за забег смертельный удар возвращает вас к жизни с 25% HP.", 4, 3, 2, 600, "perk", req=["e_echo2"], eff={"run_revive": 25}),
    N("e_shop1", "Торговая вольность", "Цены в магазинах ниже на 5%.", 4, 0, 3, 120, "perk", eff={"shop_pct": 5}),
    N("e_shop2", "Купеческая дружба", "Ещё −7% к ценам в магазинах.", 4, 1, 3, 300, "perk", req=["e_shop1"], eff={"shop_pct": 7}),
    N("e_win1", "Щедрая добыча", "+6% золота за победы в боях.", 4, 0, 4, 140, "perk", eff={"gold_win_pct": 6}),
    N("e_win2", "Трофейные права", "Ещё +8% золота за победы в боях.", 4, 1, 4, 340, "perk", req=["e_win1"], eff={"gold_win_pct": 8}),
]

# ----------------------------------------------------------------------------------------------
# ДАРЫ КОЛЕСА (случайные бонусы на старте)
# ----------------------------------------------------------------------------------------------
# kind: eff (эффект как у таланта), relic (случайная реликвия до rarity_max), card (случайная карта), upgrade, curse_free
BOONS = [
    {"id": "b_gold", "name": "Звонкий кошель", "desc": "+35 монет.", "tier": 1, "w": 10, "kind": "eff", "eff": {"gold": 35}},
    {"id": "b_potion", "name": "Фляга из тайника", "desc": "+1 случайное зелье.", "tier": 1, "w": 10, "kind": "eff", "eff": {"potion": 1}},
    {"id": "b_hp", "name": "Закалка", "desc": "+6 к максимальному HP.", "tier": 1, "w": 10, "kind": "eff", "eff": {"max_hp": 6}},
    {"id": "b_atk", "name": "Острый клинок", "desc": "+1 к урону атак.", "tier": 1, "w": 8, "kind": "eff", "eff": {"flat_dmg": 1}},
    {"id": "b_block", "name": "Крепкая стойка", "desc": "+1 блока в начале хода.", "tier": 1, "w": 8, "kind": "eff", "eff": {"stone": 1}},
    {"id": "b_relic_c", "name": "Дедовская вещь", "desc": "Случайная обычная реликвия.", "tier": 1, "w": 9, "kind": "relic", "rarity_max": "common"},
    {"id": "b_upgrade", "name": "Кузнец предков", "desc": "Одна случайная карта улучшена.", "tier": 1, "w": 8, "kind": "upgrade"},
    {"id": "b_regen", "name": "Тёплый очаг", "desc": "+1 HP в начале хода.", "tier": 1, "w": 6, "kind": "eff", "eff": {"regen": 1}},
    {"id": "b_gold2", "name": "Забытый клад", "desc": "+80 монет.", "tier": 2, "w": 8, "kind": "eff", "eff": {"gold": 80}},
    {"id": "b_hp2", "name": "Сердце рода", "desc": "+12 к максимальному HP.", "tier": 2, "w": 8, "kind": "eff", "eff": {"max_hp": 12}},
    {"id": "b_relic_r", "name": "Наследная реликвия", "desc": "Случайная реликвия до редкой.", "tier": 2, "w": 8, "kind": "relic", "rarity_max": "rare"},
    {"id": "b_card_r", "name": "Тайный свиток", "desc": "В колоду добавлена случайная редкая карта.", "tier": 2, "w": 8, "kind": "card", "rarity": "rare"},
    {"id": "b_crit", "name": "Глаз охотника", "desc": "+8% к шансу критического удара.", "tier": 2, "w": 6, "kind": "eff", "eff": {"crit": 0.08}},
    {"id": "b_potion2", "name": "Алхимический набор", "desc": "+2 случайных зелья.", "tier": 2, "w": 6, "kind": "eff", "eff": {"potion": 2}},
    {"id": "b_relic_e", "name": "Реликвия предков", "desc": "Случайная реликвия до эпической.", "tier": 3, "w": 7, "kind": "relic", "rarity_max": "epic"},
    {"id": "b_card_e", "name": "Печать мастера", "desc": "В колоду добавлена случайная эпическая карта.", "tier": 3, "w": 6, "kind": "card", "rarity": "epic"},
    {"id": "b_draw", "name": "Ясный ум", "desc": "+1 карта добора за ход.", "tier": 3, "w": 5, "kind": "eff", "eff": {"draw": 1}},
    {"id": "b_energy", "name": "Искра предков", "desc": "+1 энергия в начале хода.", "tier": 3, "w": 4, "kind": "eff", "eff": {"energy_turn": 1}},
]

# ----------------------------------------------------------------------------------------------
# ОБЕТЫ (добровольные усложнения в духе «Договора наказаний» Hades 2)
# ----------------------------------------------------------------------------------------------
# effect: что делает; per — сколько на ранг; heat — тяжесть за ранг. pack: 0 — открыты сразу.
VOWS = {
    "v_hp": {"name": "Жажда плоти", "pack": 0, "max": 5, "heat": 1, "effect": "enemy_hp", "per": 10, "desc": "Враги получают +%d%% к здоровью за ранг."},
    "v_dmg": {"name": "Острые клыки", "pack": 0, "max": 5, "heat": 1, "effect": "enemy_dmg", "per": 8, "desc": "Враги бьют сильнее на %d%% за ранг."},
    "v_price": {"name": "Скупой тракт", "pack": 0, "max": 4, "heat": 1, "effect": "shop_price", "per": 12, "desc": "Цены в магазинах выше на %d%% за ранг."},
    "v_loot": {"name": "Тощая добыча", "pack": 0, "max": 4, "heat": 1, "effect": "loot", "per": 12, "desc": "Золото за победы меньше на %d%% за ранг."},
    "v_block": {"name": "Каменные шкуры", "pack": 1, "max": 5, "heat": 1, "effect": "enemy_block", "per": 4, "desc": "Враги начинают бой с +%d блока за ранг."},
    "v_add": {"name": "Подкрепление", "pack": 1, "max": 4, "heat": 2, "effect": "reinforce", "per": 25, "desc": "С шансом %d%% за ранг в обычный бой приходит ещё один, ослабленный враг."},
    "v_boss": {"name": "Вызов босса", "pack": 1, "max": 4, "heat": 1, "effect": "boss_hp", "per": 15, "desc": "Боссы получают +%d%% к здоровью за ранг."},
    "v_rest": {"name": "Тревожный сон", "pack": 2, "max": 3, "heat": 1, "effect": "rest", "per": 20, "desc": "Отдых у костра лечит на %d%% меньше за ранг."},
    "v_frail": {"name": "Хрупкие кости", "pack": 2, "max": 4, "heat": 1, "effect": "frail", "per": 8, "desc": "Максимальное здоровье героя меньше на %d%% за ранг."},
    "v_poor": {"name": "Пустой кошель", "pack": 2, "max": 3, "heat": 1, "effect": "poor", "per": 10, "desc": "Стартовое золото меньше на %d монет за ранг."},
    "v_curse": {"name": "Проклятая колода", "pack": 3, "max": 4, "heat": 2, "effect": "curse_cards", "per": 1, "desc": "В колоду в начале забега добавляется %d Проклятие за ранг."},
    "v_weak": {"name": "Слабость героя", "pack": 3, "max": 2, "heat": 2, "effect": "weak", "per": 1, "desc": "Каждый бой начинается с ослаблением героя (%d за ранг)."},
    "v_wound": {"name": "Кровоточащие раны", "pack": 3, "max": 3, "heat": 2, "effect": "wound", "per": 1, "desc": "В начале каждого хода герой теряет %d HP за ранг (но не умирает от этого)."},
    "v_tax": {"name": "Дань мытарям", "pack": 4, "max": 3, "heat": 1, "effect": "tax", "per": 6, "desc": "После каждой победы вы отдаёте %d%% кошелька за ранг."},
    "v_price2": {"name": "Цена победы", "pack": 4, "max": 4, "heat": 1, "effect": "bleed_after", "per": 2, "desc": "После каждой победы герой теряет %d HP за ранг (но не умирает от этого)."},
    "v_tired": {"name": "Утомление", "pack": 4, "max": 1, "heat": 3, "effect": "tired", "per": 1, "desc": "Со 2-го хода боя в начале хода на %d энергии меньше."},
}
ECHO_PER_HEAT = 0.025   # запасной расчёт для старых экранов: +2.5% Эха за единицу тяжести
# Нелинейная награда: доля от «полного» бонуса обета по его заполненности (0..5 пятых от максимального ранга).
# Низкие ранги дают мало, последние — непропорционально много: ранг 1 из 5 даёт 6%, ранг 5 — 100%.
ECHO_RANK_CURVE = [0.0, 0.06, 0.16, 0.34, 0.62, 1.0]
ECHO_FULL_PER_HEAT = 5.0   # %Эха за единицу тяжести у полностью заполненного обета
BASE_HEAT_CAP = 12

# ----------------------------------------------------------------------------------------------
# СВЕРШЕНИЯ (бывшие «испытания»: цели, открывающие карты, архетипы и реликвии)
# ----------------------------------------------------------------------------------------------
# kind: ach — открыть достижение; counter — счётчик события; run — условие по итогам забега
CHALLENGES = [
    {"id": "ch_fate", "name": "Игрок в кости", "desc": "Бросьте кубик судьбы (d20 в событиях) 10 раз.", "kind": "ach", "ach": "dice_10",
     "reward": {"echo": 40}, "opens": "Открывает в Зале предков: «Азарт: кости» и «Кости судьбы» (раса Шулер)."},
    {"id": "ch_lucky", "name": "Благосклонность судьбы", "desc": "Выбросьте 20 на кубике судьбы.", "kind": "ach", "ach": "dice_crit",
     "reward": {"echo": 40, "relics": ["Кость предка"]}, "opens": "Реликвия «Кость предка»."},
    {"id": "ch_gold", "name": "Золотая лихорадка I", "desc": "Накопите 300 Я-коинов в одном забеге.", "kind": "ach", "ach": "rich",
     "reward": {"echo": 40}, "opens": "Открывает в Зале предков: «Золотая школа»."},
    {"id": "ch_gold2", "name": "Золотая лихорадка II", "desc": "Накопите 1000 Я-коинов в одном забеге.", "kind": "ach", "ach": "gold_1000",
     "reward": {"echo": 80, "relics": ["Золотой зуб"]}, "opens": "Открывает «Руку Мидаса» (раса Мидас) и реликвию «Золотой зуб»."},
    {"id": "ch_spender", "name": "Транжира", "desc": "Потратьте 3000 Я-коинов за всё время.", "kind": "ach", "ach": "spender",
     "reward": {"echo": 60, "relics": ["Тяжёлый кошель"]}, "opens": "Реликвия «Тяжёлый кошель»."},
    {"id": "ch_dice_play", "name": "Мастер костей", "desc": "Сыграйте 30 карт Азарта (с броском d6).", "kind": "counter", "stat": "dice_cards", "target": 30,
     "reward": {"echo": 100, "relics": ["Стакан шулера"]}, "opens": "Открывает «Азартные игры» (эпические карты костей)."},
    {"id": "ch_gold_play", "name": "Мастер золота", "desc": "Сыграйте 30 карт Золота.", "kind": "counter", "stat": "gold_cards", "target": 30,
     "reward": {"echo": 100, "relics": ["Копилка Мидаса"]}, "opens": "Открывает «Королевскую казну» (эпические карты золота)."},
    {"id": "ch_boss1", "name": "Первая победа над боссом", "desc": "Победите первого босса.", "kind": "ach", "ach": "boss_slayer",
     "reward": {"echo": 50, "archetypes": ["discard"]}, "opens": "Архетип «Отголоски» открыт."},
    {"id": "ch_boss3", "name": "Гроза бездны", "desc": "Победите трёх боссов.", "kind": "ach", "ach": "boss_x3",
     "reward": {"echo": 80, "relics": ["Сердце стужи"]}, "opens": "Реликвия «Сердце стужи»."},
    {"id": "ch_elite", "name": "Охотник на элиту", "desc": "Победите 10 элитных врагов за всё время.", "kind": "ach", "ach": "elite_10",
     "reward": {"echo": 70, "relics": ["Кубок силы"]}, "opens": "Реликвия «Кубок силы»."},
    {"id": "ch_win", "name": "Первый триумф", "desc": "Победите в забеге.", "kind": "run", "outcome": "win",
     "reward": {"echo": 100, "relics": ["Зимний осколок"]}, "opens": "Реликвия «Зимний осколок»."},
    {"id": "ch_heat5", "name": "Первый обет", "desc": "Победите в забеге с тяжестью обетов 5 и выше.", "kind": "run", "outcome": "win", "min_heat": 5,
     "reward": {"echo": 120, "relics": ["Печать торговца"]}, "opens": "Открывает «Обеты рока» и реликвию «Печать торговца»."},
    {"id": "ch_heat15", "name": "Тяжесть обетов", "desc": "Победите в забеге с тяжестью обетов 15 и выше.", "kind": "run", "outcome": "win", "min_heat": 15,
     "reward": {"echo": 300, "relics": ["Серебряный кубок"]}, "opens": "Открывает «Тяжесть 40» и реликвию «Серебряный кубок»."},
    {"id": "ch_clans", "name": "Многоликий род", "desc": "Победите в забегах за три разных наследия.", "kind": "run", "outcome": "win", "heritages": 3,
     "reward": {"echo": 200}, "opens": "Открывает «Легенды крови»."},
    {"id": "ch_pauper", "name": "Аскет", "desc": "Победите босса, имея 12 карт или меньше.", "kind": "ach", "ach": "deck_thin",
     "reward": {"echo": 90, "archetypes": ["ice"]}, "opens": "Архетип «Лёд» открыт."},
    {"id": "ch_midas", "name": "Всё обращается в золото", "desc": "Победите в забеге за Мидаса.", "kind": "run", "outcome": "win", "race": "Мидас",
     "reward": {"echo": 250, "relics": ["Венец Мидаса"]}, "opens": "Реликвия «Венец Мидаса»."},
    {"id": "ch_gambler", "name": "Рука фортуны", "desc": "Победите в забеге за Шулера.", "kind": "run", "outcome": "win", "race": "Шулер",
     "reward": {"echo": 250, "relics": ["Кубок Азарта"]}, "opens": "Реликвия «Кубок Азарта»."},
]


# ----------------------------------------------------------------------------------------------
# ИСПЫТАНИЯ (бесплатные забеги-челленджи в духе The Binding of Isaac)
# ----------------------------------------------------------------------------------------------
# race — заранее заданная раса; deck — фиксированная стартовая колода; pool_arch / pool_cards — из каких карт
# собираются награды; relic_arch / relics — пул реликвий; start_relic — стартовая реликвия; bosses — сколько
# боссов победить; mods — усложнения (те же ключи, что у эффектов обетов). Эхо за забег НЕ начисляется,
# награда выдаётся один раз — за первое прохождение.
TRIALS = [
    {"id": "t_gambler", "name": "Шулерская рулетка", "tagline": "Все кости на стол", "color": "b57cff", "emblem": "trial_dice",
     "desc": "Колода из одних костей: броски, перебросы и звёздные шестёрки. Другого оружия у вас нет.",
     "race": "Шулер", "race_desc": "Шулер: лишний перебросок кости за бой, +5% к криту.",
     "rules": ["Награды — только карты Азарта (кости d6).", "В наградах и сундуках — только реликвии Азарта.", "Враги бьют на 10% сильнее.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Кость наудачу", "Прикрытие игрока", "Метнуть пару", "Ставка на тень", "Лёгкая рука", "Бросок кости", "Щит удачи", "Костяной град", "Щит", "Удар щитом"],
     "pool_arch": ["dice"], "pool_cards": [], "relic_arch": ["dice"], "relics": [], "start_relic": "Стакан шулера", "bosses": 2,
     "mods": {"enemy_dmg": 10}, "reward": {"echo": 150, "relics": ["Тяжёлая кость"]}, "ach": "tr_gambler"},
    {"id": "t_midas", "name": "Прикосновение Мидаса", "tagline": "Золото решает всё", "color": "f2c53d", "emblem": "trial_gold",
     "desc": "Кошелёк — ваше оружие. Копите монеты и обращайте их в урон, блок и исцеление.",
     "race": "Мидас", "race_desc": "Мидас: +35 золота, карты Золота на 25% сильнее, но на 4 меньше здоровья.",
     "rules": ["Награды — только карты Золота.", "В наградах и сундуках — только реликвии Золота.", "Отдых у костра лечит вдвое слабее.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Золотая пыль", "Позолоченный щит", "Звон монет", "Откуп", "Блеск богатства", "Звонкая монета", "Монетный щит", "Медный залог", "Щит", "Удар щитом"],
     "pool_arch": ["gold"], "pool_cards": [], "relic_arch": ["gold"], "relics": [], "start_relic": "Тяжёлый кошель", "bosses": 2,
     "mods": {"rest": 50}, "reward": {"echo": 150, "cards": ["Золотая жила"]}, "ach": "tr_midas"},
    {"id": "t_blood", "name": "Кровавый пакт", "tagline": "Платите здоровьем", "color": "e85b4f", "emblem": "trial_blood",
     "desc": "Каждая карта требует жертвы. Пока течёт кровь — вы сильнее; остановитесь — и вы покойник.",
     "race": "Мясник", "race_desc": "Мясник: каждая атака возвращает 1 HP.",
     "rules": ["Награды — только карты Крови.", "В наградах и сундуках — только реликвии Крови.", "Враги получают +15% к здоровью.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Удар когтями", "Удар когтями", "Кровавый надрез", "Кровожадность", "Кровопускание", "Алая жертва", "Топор", "Град клинков", "Щит", "Удар щитом"],
     "pool_arch": ["blood"], "pool_cards": [], "relic_arch": ["blood"], "relics": [], "start_relic": "Маска кровопийцы", "bosses": 3,
     "mods": {"enemy_hp": 15}, "reward": {"echo": 200, "archetypes": ["blood"]}, "ach": "tr_blood"},
    {"id": "t_forge", "name": "Кузнец Титанов", "tagline": "Броня и сила", "color": "5aa8d8", "emblem": "trial_forge",
     "desc": "Медленно, надёжно, неотвратимо. Копите блок и силу, а затем обрушивайте всё на врага разом.",
     "race": "Каменщик", "race_desc": "Каменщик: +1 шип.",
     "rules": ["Награды — только карты Стража и Силы.", "В наградах и сундуках — только реликвии Стража и Силы.", "Враги начинают бой с +6 блока.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Укрепление", "Щит-башня", "Толстая кожа", "Стальная воля", "Таран щитом", "Стена клинков", "Гнев", "Боевой клич", "Копьё", "Удар щитом"],
     "pool_arch": ["guard", "strength"], "pool_cards": [], "relic_arch": ["guard", "strength"], "relics": [], "start_relic": "Медное зеркало", "bosses": 3,
     "mods": {"enemy_block": 6}, "reward": {"echo": 200, "relics": ["Пояс гиганта"]}, "ach": "tr_forge"},
    {"id": "t_ember", "name": "Пепельный путь", "tagline": "Сжигайте и возрождайтесь", "color": "ff8a3c", "emblem": "trial_ember",
     "desc": "Жгите карты ради силы, поджигайте врагов и возвращайте сожжённое из пепла.",
     "race": "Угольщик", "race_desc": "Угольщик: атаки поджигают на 1.",
     "rules": ["Награды — только карты Пепла и Огня.", "В наградах и сундуках — только реликвии Пепла и Огня.", "Враги получают +10% к здоровью.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Концентрация", "Ритуал пепла", "Тлеющая искра", "Пепельный клинок", "Тлеющий щит", "Кувшин масла", "Запальный болт", "Последний уголёк", "Щит", "Удар щитом"],
     "pool_arch": ["burn", "fire"], "pool_cards": [], "relic_arch": ["burn", "fire"], "relics": [], "start_relic": "Масляная лампа", "bosses": 3,
     "mods": {"enemy_hp": 10}, "reward": {"echo": 200, "archetypes": ["burn"]}, "ach": "tr_ember"},
    {"id": "t_venom", "name": "Туман отравителя", "tagline": "Время работает на вас", "color": "7bd05a", "emblem": "trial_venom",
     "desc": "Накладывайте яд, множьте его и ждите. Враги умирают сами — если вы доживёте.",
     "race": "Травник", "race_desc": "Травник: атаки накладывают 1 яд.",
     "rules": ["Награды — только карты Яда.", "В наградах и сундуках — только реликвии Яда.", "Иногда в обычный бой приходит подкрепление.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Ядовитая игла", "Ядовитая игла", "Отрава", "Отрава", "Гнилостный туман", "Гнилостный туман", "Копьё", "Щит", "Щит", "Удар щитом"],
     "pool_arch": ["poison"], "pool_cards": [], "relic_arch": ["poison"], "relics": [], "start_relic": "Чумной фонарь", "bosses": 3,
     "mods": {"reinforce": 20}, "reward": {"echo": 200, "relics": ["Зимний осколок"]}, "ach": "tr_venom"},
    {"id": "t_abyss", "name": "Зов Бездны", "tagline": "Проклятия — ваша сила", "color": "9a4bd1", "emblem": "trial_abyss",
     "desc": "Проклятия в колоде обычно мешают. Здесь они — топливо. Чем больше скверны, тем страшнее удар.",
     "race": "Тифлинг", "race_desc": "Тифлинг: атаки поджигают на 2, но в колоде есть клеймо.",
     "rules": ["Награды — только карты Скверны.", "В наградах и сундуках — только реликвии Скверны.", "В начале забега в колоду добавляются 2 Проклятия.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Клеймо Бездны", "Порченая кровь", "Шёпот бездны", "Тёмный договор", "Клеймо Бездны", "Порченая кровь", "Шёпот бездны", "Тёмный договор", "Щит", "Удар щитом"],
     "pool_arch": ["curse"], "pool_cards": [], "relic_arch": ["curse"], "relics": [], "start_relic": "Кровь Бездны", "bosses": 3,
     "mods": {"curse_cards": 2}, "reward": {"echo": 250, "archetypes": ["curse"]}, "ach": "tr_abyss"},
    {"id": "t_shadow", "name": "Пляска теней", "tagline": "Сбрасывайте и повторяйте", "color": "6fd0c4", "emblem": "trial_shadow",
     "desc": "Сбрасывайте карты, чтобы они срабатывали вдвое: отголоски, быстрый добор и бесконечный поток карт.",
     "race": "Уличный вор", "race_desc": "Уличный вор: +4% к уклонению, но кошелёк пуст.",
     "rules": ["Награды — только карты Отголосков.", "В наградах и сундуках — реликвии Отголосков и удачи.", "Враги бьют на 15% сильнее.", "Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится."],
     "deck": ["Клинок ветра", "Клинок ветра", "Рывок", "Смекалка", "Хитрость", "Ловкость рук", "Отголосок клинка", "Перетасовка", "Щит", "Удар щитом"],
     "pool_arch": ["discard"], "pool_cards": [], "relic_arch": ["discard"], "relics": ["Нить судьбы", "Плащ теней"], "start_relic": "Перчатка шулера", "bosses": 3,
     "mods": {"enemy_dmg": 15}, "reward": {"echo": 250, "archetypes": ["discard"]}, "ach": "tr_shadow"},
]

# ----------------------------------------------------------------------------------------------
# НАГРАДЫ АРХИВА (по числу открытых карт / реликвий / врагов)
# ----------------------------------------------------------------------------------------------
ARCHIVE = [
    {"id": "ar_c25", "src": "cards", "count": 25, "reward": {"echo": 40}},
    {"id": "ar_c60", "src": "cards", "count": 60, "reward": {"archetypes": ["ice"]}},
    {"id": "ar_c100", "src": "cards", "count": 100, "reward": {"archetypes": ["blood"]}},
    {"id": "ar_c150", "src": "cards", "count": 150, "reward": {"echo": 100, "relics": ["Пояс гиганта"]}},
    {"id": "ar_r5", "src": "relics", "count": 5, "reward": {"echo": 40}},
    {"id": "ar_r10", "src": "relics", "count": 10, "reward": {"relics": ["Сердце игрока"]}},
    {"id": "ar_r15", "src": "relics", "count": 15, "reward": {"archetypes": ["burn"]}},
    {"id": "ar_r25", "src": "relics", "count": 25, "reward": {"echo": 100, "relics": ["Золотая броня"]}},
    {"id": "ar_e10", "src": "enemies", "count": 10, "reward": {"echo": 40}},
    {"id": "ar_e25", "src": "enemies", "count": 25, "reward": {"archetypes": ["discard"]}},
    {"id": "ar_e45", "src": "enemies", "count": 45, "reward": {"archetypes": ["curse"]}},
    {"id": "ar_e70", "src": "enemies", "count": 70, "reward": {"echo": 150, "cards": ["Золотая жила"]}},
]

# ----------------------------------------------------------------------------------------------
# НАГРАДЫ ЗА ДОСТИЖЕНИЯ (достижение → открытие контента)
# ----------------------------------------------------------------------------------------------
ACH_REWARDS = {
    "first_blood": {"echo": 20},
    "upgrader": {"echo": 20},
    "cursed": {"echo": 30},
    "survivor": {"echo": 50},
    "no_damage": {"echo": 60},
    "floor_20": {"echo": 120},
    "legendary_5": {"cards": ["Король монет"], "echo": 60},
    "legendary_1": {"cards": ["Шулерская рука"], "echo": 40},
    "relic_10": {"archetypes": ["burn"]},
    "hall_first": {"echo": 25},
    "hall_20": {"echo": 120},
    "hall_all_heritage": {"echo": 200},
    "vow_first": {"echo": 20},
    "vow_heat_10": {"echo": 150},
    "vow_max_rank": {"echo": 80},
    "vow_echo_50": {"echo": 200},
    "feat_5": {"echo": 60},
    "feat_all": {"echo": 250},
    "hall_all_nodes": {"echo": 300},
    "arch_all": {"echo": 150},
}

# Архетипы, закрытые на старте новой меты (и стартовый набор открытых рас)
LOCKED_ARCHETYPES = ["dice", "gold", "curse", "burn", "discard", "blood", "ice"]
OPEN_HERITAGES = ["Кровь людей"]
OPEN_RARITIES = ["common", "uncommon"]


# Семь путей и дозор. ID уже купленных узлов неизменны.
BRANCHES.extend([
    {'key': 'soul', 'name': 'Узы душ', 'sub': 'Вдвоём • каждый герой усиливает свои карты помощи', 'color': '61dccc', 'emblem': 'seven_soul'},
    {'key': 'forge', 'name': 'Кузница предков', 'sub': 'Костёр • выберите закалку перед ковкой', 'color': 'eeae53', 'emblem': 'seven_forge'},
    {'key': 'secret', 'name': 'Тайны замка', 'sub': 'Тайные комнаты • в паре доступ определяет хозяин', 'color': 'c98afb', 'emblem': 'seven_secret'},
    {'key': 'hunt', 'name': 'Искусство охоты', 'sub': 'Бестиарий • учитываются записи до начала забега', 'color': '93d771', 'emblem': 'seven_hunt'},
    {'key': 'legacy', 'name': 'Наследие героев', 'sub': 'Стартовые способности • зависят от выбранного героя', 'color': '89bff2', 'emblem': 'seven_legacy'},
    {'key': 'pact', 'name': 'Проклятые дары', 'sub': 'Выберите один договор для будущих забегов. Можно снять в Зале.', 'color': 'ff7378', 'emblem': 'seven_pact'},
    {'key': 'fate', 'name': 'Нити судьбы', 'sub': 'Новые пути, выбор наград и правило первого хода', 'color': 'f3ce75', 'emblem': 'seven_fate'},
])
NODES[:0] = [
    {'id': 'soul_1', 'n': 'Рядом', 'd': 'Первая карта помощи за ход даёт напарнику ещё 3 блока.', 'br': 5, 'gx': 0, 'gy': 0, 'cost': 90, 'kind': 'seven', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'soul_2', 'n': 'Общий ритм', 'd': 'Вторая карта помощи за ход даёт напарнику 1 энергию.', 'br': 5, 'gx': 1, 'gy': 1, 'cost': 180, 'kind': 'seven', 'req': ['soul_1'], 'req_any': [], 'gate': ''},
    {'id': 'soul_3', 'n': 'Два фонаря', 'd': 'Первая карта помощи в бою лечит обоих героев на 3 здоровья.', 'br': 5, 'gx': 2, 'gy': 0, 'cost': 340, 'kind': 'seven', 'req': ['soul_2'], 'req_any': [], 'gate': ''},
    {'id': 'forge_1', 'n': 'Латы', 'd': 'Вместо обычной ковки: исходная карта получает 5 блока. Одна закалка на название до конца забега. Уже улучшенные копии нельзя перековать.', 'br': 6, 'gx': 0, 'gy': 0, 'cost': 90, 'kind': 'seven', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'forge_2', 'n': 'Искра', 'd': 'Вместо обычной ковки: исходная карта добирает ещё 1 карту. Одна закалка на название до конца забега. Уже улучшенные копии нельзя перековать.', 'br': 6, 'gx': 1, 'gy': 1, 'cost': 180, 'kind': 'seven', 'req': ['forge_1'], 'req_any': [], 'gate': ''},
    {'id': 'forge_3', 'n': 'Лёгкий сплав', 'd': 'Вместо обычной ковки: стоимость исходной карты ниже на 1. Для карт от 1 энергии. Одна закалка на название до конца забега. Уже улучшенные копии нельзя перековать.', 'br': 6, 'gx': 2, 'gy': 0, 'cost': 340, 'kind': 'seven', 'req': ['forge_2'], 'req_any': [], 'gate': ''},
    {'id': 'secret_1', 'n': 'Чёрный архив', 'd': 'Первая комната событий открывает секретный архив. В паре решите загадку.', 'br': 7, 'gx': 0, 'gy': 0, 'cost': 90, 'kind': 'seven', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'secret_2', 'n': 'Медный ключ', 'd': 'Во второй комнате событий можно разбудить Звонаря. В паре нужны два согласия.', 'br': 7, 'gx': 1, 'gy': 1, 'cost': 180, 'kind': 'seven', 'req': ['secret_1'], 'req_any': [], 'gate': ''},
    {'id': 'secret_3', 'n': 'Карта затмения', 'd': 'В третьей комнате событий можно вызвать Картографа ночи. В паре нужны два согласия.', 'br': 7, 'gx': 2, 'gy': 0, 'cost': 340, 'kind': 'seven', 'req': ['secret_2'], 'req_any': [], 'gate': ''},
    {'id': 'hunt_1', 'n': 'Читающий след', 'd': 'При 5 изученных видах начинаете каждый бой с 2 дополнительными единицами блока.', 'br': 8, 'gx': 0, 'gy': 0, 'cost': 90, 'kind': 'seven', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'hunt_2', 'n': 'Ловчие сети', 'd': 'При 15 изученных видах получите ещё 2 шипа на бой.', 'br': 8, 'gx': 1, 'gy': 1, 'cost': 180, 'kind': 'seven', 'req': ['hunt_1'], 'req_any': [], 'gate': ''},
    {'id': 'hunt_3', 'n': 'Верный глаз', 'd': 'При 30 изученных видах получите 1 силу на бой.', 'br': 8, 'gx': 2, 'gy': 0, 'cost': 340, 'kind': 'seven', 'req': ['hunt_2'], 'req_any': [], 'gate': ''},
    {'id': 'legacy_1', 'n': 'Знак дома', 'd': 'В начале забега Руни получает 4 максимума здоровья и 4 здоровья, Эйра — 24 золота.', 'br': 9, 'gx': 0, 'gy': 0, 'cost': 90, 'kind': 'seven', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'legacy_2', 'n': 'Боевая выучка', 'd': 'В каждом бою Руни начинает с 4 блока, Эйра — с 1 силы.', 'br': 9, 'gx': 1, 'gy': 1, 'cost': 180, 'kind': 'seven', 'req': ['legacy_1'], 'req_any': [], 'gate': ''},
    {'id': 'legacy_3', 'n': 'Первый шаг', 'd': 'В первый ход каждого боя Руни получает 3 шипа до конца боя, Эйра — 1 энергию на этот ход.', 'br': 9, 'gx': 2, 'gy': 0, 'cost': 340, 'kind': 'seven', 'req': ['legacy_2'], 'req_any': [], 'gate': ''},
    {'id': 'pact_1', 'n': 'Красное перо', 'd': 'Каждый бой: +2 силы, но в начале каждого хода теряете 1 здоровье. Не убивает. После покупки нажмите «Заключить». Замена действует со следующего забега.', 'br': 10, 'gx': 0, 'gy': 0, 'cost': 90, 'kind': 'seven', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'pact_2', 'n': 'Цена короны', 'd': 'В начале забега +100 золота, но максимум здоровья снижен на 8 до конца забега (не ниже 1). После покупки нажмите «Заключить». Замена действует со следующего забега.', 'br': 10, 'gx': 1, 'gy': 1, 'cost': 180, 'kind': 'seven', 'req': ['pact_1'], 'req_any': [], 'gate': ''},
    {'id': 'pact_3', 'n': 'Печать голода', 'd': 'Каждый ход +1 энергия, но теряете 2 здоровья в начале хода. Не убивает. После покупки нажмите «Заключить». Замена действует со следующего забега.', 'br': 10, 'gx': 2, 'gy': 0, 'cost': 340, 'kind': 'seven', 'req': ['pact_2'], 'req_any': [], 'gate': ''},
    {'id': 'fate_1', 'n': 'Поперечная нить', 'd': 'На новой карте из 2-го в 3-й и из 6-го в 7-й ряд можно идти в любую точку следующего ряда. В паре важна покупка хозяина.', 'br': 11, 'gx': 0, 'gy': 0, 'cost': 90, 'kind': 'seven', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'fate_2', 'n': 'Запасной жребий', 'd': 'После боя на выбор предлагается до 4 карт вместо 3. Забрать можно одну.', 'br': 11, 'gx': 1, 'gy': 1, 'cost': 180, 'kind': 'seven', 'req': ['fate_1'], 'req_any': [], 'gate': ''},
    {'id': 'fate_3', 'n': 'Второе дыхание', 'd': 'Если к первому ходу боя осталось не больше половины здоровья, получите 1 энергию на этот ход.', 'br': 11, 'gx': 2, 'gy': 0, 'cost': 340, 'kind': 'seven', 'req': ['fate_2'], 'req_any': [], 'gate': ''},
] + [
    {'id': 'soul_4', 'n': 'Плечом к плечу', 'd': 'Первая помощь за ход даёт союзнику ещё 2 блока.', 'br': 5, 'gx': 2, 'gy': 2, 'cost': 260, 'kind': 'seven', 'req': ['soul_2'], 'req_any': [], 'gate': ''},
    {'id': 'soul_5', 'n': 'Тёплая искра', 'd': 'Вторая помощь за ход лечит союзника на 1.', 'br': 5, 'gx': 3, 'gy': 1, 'cost': 390, 'kind': 'seven', 'req': ['soul_3'], 'req_any': [], 'gate': ''},
    {'id': 'soul_6', 'n': 'Передышка', 'd': 'Третья помощь за ход даёт союзнику 1 карту.', 'br': 5, 'gx': 4, 'gy': 1, 'cost': 550, 'kind': 'seven', 'req': ['soul_4', 'soul_5'], 'req_any': [], 'gate': ''},
    {'id': 'forge_4', 'n': 'Подкладка', 'd': 'С закалённой картой: +2 блока в начале боя.', 'br': 6, 'gx': 2, 'gy': 2, 'cost': 260, 'kind': 'seven', 'req': ['forge_2'], 'req_any': [], 'gate': ''},
    {'id': 'forge_5', 'n': 'Зазубрины', 'd': 'С закалённой картой: +1 шип в начале боя.', 'br': 6, 'gx': 3, 'gy': 1, 'cost': 390, 'kind': 'seven', 'req': ['forge_3'], 'req_any': [], 'gate': ''},
    {'id': 'forge_6', 'n': 'Дамасская сталь', 'd': 'С двумя закалками: +1 к силе на бой.', 'br': 6, 'gx': 4, 'gy': 1, 'cost': 550, 'kind': 'seven', 'req': ['forge_4', 'forge_5'], 'req_any': [], 'gate': ''},
    {'id': 'secret_4', 'n': 'Пыль архива', 'd': 'После первой тайной комнаты: +2 блока в начале боя.', 'br': 7, 'gx': 2, 'gy': 2, 'cost': 260, 'kind': 'seven', 'req': ['secret_2'], 'req_any': [], 'gate': ''},
    {'id': 'secret_5', 'n': 'Осколки зеркала', 'd': 'После второй тайной комнаты: +1 шип в начале боя.', 'br': 7, 'gx': 3, 'gy': 1, 'cost': 390, 'kind': 'seven', 'req': ['secret_3'], 'req_any': [], 'gate': ''},
    {'id': 'secret_6', 'n': 'Сторож порога', 'd': 'После третьей тайной комнаты: +1 к силе на бой.', 'br': 7, 'gx': 4, 'gy': 1, 'cost': 550, 'kind': 'seven', 'req': ['secret_4', 'secret_5'], 'req_any': [], 'gate': ''},
    {'id': 'hunt_4', 'n': 'Слух охотника', 'd': 'От 10 видов в бестиарии: +2 блока в начале боя.', 'br': 8, 'gx': 2, 'gy': 2, 'cost': 260, 'kind': 'seven', 'req': ['hunt_2'], 'req_any': [], 'gate': ''},
    {'id': 'hunt_5', 'n': 'Колючий силок', 'd': 'От 20 видов: +1 шип в начале боя.', 'br': 8, 'gx': 3, 'gy': 1, 'cost': 390, 'kind': 'seven', 'req': ['hunt_3'], 'req_any': [], 'gate': ''},
    {'id': 'hunt_6', 'n': 'Знание повадок', 'd': 'От 40 видов: +4 блока в начале боя.', 'br': 8, 'gx': 4, 'gy': 1, 'cost': 550, 'kind': 'seven', 'req': ['hunt_4', 'hunt_5'], 'req_any': [], 'gate': ''},
    {'id': 'legacy_4', 'n': 'Старая сумка', 'd': 'В начале забега +12 золота.', 'br': 9, 'gx': 2, 'gy': 2, 'cost': 260, 'kind': 'seven', 'req': ['legacy_2'], 'req_any': [], 'gate': ''},
    {'id': 'legacy_5', 'n': 'Память крови', 'd': 'В начале забега +2 к текущему и максимальному здоровью.', 'br': 9, 'gx': 3, 'gy': 1, 'cost': 390, 'kind': 'seven', 'req': ['legacy_3'], 'req_any': [], 'gate': ''},
    {'id': 'legacy_6', 'n': 'Родовой щит', 'd': 'В начале боя Эйра получает 3 блока, Руни — 2 шипа.', 'br': 9, 'gx': 4, 'gy': 1, 'cost': 550, 'kind': 'seven', 'req': ['legacy_4', 'legacy_5'], 'req_any': [], 'gate': ''},
    {'id': 'bond_4', 'n': 'Мелкий шрифт', 'd': 'При договоре: +2 блока в начале боя.', 'br': 10, 'gx': 2, 'gy': 2, 'cost': 260, 'kind': 'seven', 'req': ['pact_2'], 'req_any': [], 'gate': ''},
    {'id': 'bond_5', 'n': 'Залог', 'd': 'При договоре: +15 золота в начале забега.', 'br': 10, 'gx': 3, 'gy': 1, 'cost': 390, 'kind': 'seven', 'req': ['pact_3'], 'req_any': [], 'gate': ''},
    {'id': 'bond_6', 'n': 'Оговорка', 'd': 'При договоре: +2 шипа в начале боя.', 'br': 10, 'gx': 4, 'gy': 1, 'cost': 550, 'kind': 'seven', 'req': ['bond_4', 'bond_5'], 'req_any': [], 'gate': ''},
    {'id': 'fate_4', 'n': 'Тонкая нить', 'd': 'При здоровье не выше половины: +3 блока в начале боя.', 'br': 11, 'gx': 2, 'gy': 2, 'cost': 260, 'kind': 'seven', 'req': ['fate_2'], 'req_any': [], 'gate': ''},
    {'id': 'fate_5', 'n': 'Узел удачи', 'd': 'При полном здоровье: +2 блока в начале боя.', 'br': 11, 'gx': 3, 'gy': 1, 'cost': 390, 'kind': 'seven', 'req': ['fate_3'], 'req_any': [], 'gate': ''},
    {'id': 'fate_6', 'n': 'По краю', 'd': 'При здоровье не выше четверти: +1 к силе на бой.', 'br': 11, 'gx': 4, 'gy': 1, 'cost': 550, 'kind': 'seven', 'req': ['fate_4', 'fate_5'], 'req_any': [], 'gate': ''},
] + [
    {'id': 'watch_0', 'n': 'Дорожный запас', 'd': 'В начале забега получите ещё 10 золотых.', 'br': 2, 'gx': 0, 'gy': 5, 'cost': 90, 'kind': 'watch', 'req': [], 'req_any': [], 'gate': ''},
    {'id': 'watch_1', 'n': 'Страж ворот', 'd': 'Начинайте каждый бой с 2 дополнительными единицами блока.', 'br': 2, 'gx': 1, 'gy': 5, 'cost': 200, 'kind': 'watch', 'req': ['watch_0'], 'req_any': [], 'gate': ''},
    {'id': 'watch_2', 'n': 'Последний дозор', 'd': 'Если к началу боя осталось не больше трети здоровья, получите ещё 4 блока.', 'br': 2, 'gx': 2, 'gy': 5, 'cost': 360, 'kind': 'watch', 'req': ['watch_1'], 'req_any': [], 'gate': ''},
]
TRIALS[:2] = [
    {'id': 't_gambler', 'name': 'Шулерская рулетка', 'tagline': 'Все кости на стол', 'color': 'b57cff', 'emblem': 'trial_dice', 'desc': 'Колода из одних костей: броски, перебросы и звёздные шестёрки. Другого оружия у вас нет.', 'race': 'Шулер', 'race_desc': 'Шулер: лишний перебросок кости за бой, +5% к криту.', 'rules': ['Награды — только карты Азарта (кости d6).', 'После первого прохождения карты и реликвии Азарта попадаются и в обычном забеге.', 'В наградах и сундуках — только реликвии Азарта.', 'Враги бьют на 10% сильнее.', 'Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится.'], 'deck': ['Кость наудачу', 'Прикрытие игрока', 'Метнуть пару', 'Ставка на тень', 'Лёгкая рука', 'Бросок кости', 'Щит удачи', 'Костяной град', 'Щит', 'Удар щитом'], 'pool_arch': ['dice'], 'pool_cards': [], 'relic_arch': ['dice'], 'relics': [], 'start_relic': 'Стакан шулера', 'bosses': 2, 'mods': {'enemy_dmg': 10}, 'reward': {'echo': 150, 'relics': ['Тяжёлая кость']}, 'ach': 'tr_gambler'},
    {'id': 't_midas', 'name': 'Прикосновение Мидаса', 'tagline': 'Золото решает всё', 'color': 'f2c53d', 'emblem': 'trial_gold', 'desc': 'Кошелёк — ваше оружие. Копите монеты и обращайте их в урон, блок и исцеление.', 'race': 'Мидас', 'race_desc': 'Мидас: +35 золота, карты Золота на 25% сильнее, но на 4 меньше здоровья.', 'rules': ['Награды — только карты Золота.', 'После первого прохождения карты и реликвии Золота попадаются и в обычном забеге.', 'В наградах и сундуках — только реликвии Золота.', 'Отдых у костра лечит вдвое слабее.', 'Пройдите 50-й этаж или погибните на нём: испытание засчитано, забег продолжится.'], 'deck': ['Золотая пыль', 'Позолоченный щит', 'Звон монет', 'Откуп', 'Блеск богатства', 'Звонкая монета', 'Монетный щит', 'Медный залог', 'Щит', 'Удар щитом'], 'pool_arch': ['gold'], 'pool_cards': [], 'relic_arch': ['gold'], 'relics': [], 'start_relic': 'Тяжёлый кошель', 'bosses': 2, 'mods': {'rest': 50}, 'reward': {'echo': 150, 'cards': ['Золотая жила']}, 'ach': 'tr_midas'},
]
