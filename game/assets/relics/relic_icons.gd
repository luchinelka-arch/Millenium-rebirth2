extends RefCounted
class_name RelicIcons

const RELIC_PATH := "res://assets/relics/relics/"
const MAP_PATH := "res://assets/relics/map/"

const ICON_BY_NAME := {
    "Сердце бездны": "relic_01.png",
    "Кровавый камень": "relic_02.png",
    "Проклятая монета": "relic_03.png",
    "Амулет охотника": "relic_04.png",
    "Пепел феникса": "relic_05.png",
    "Око бездны": "relic_06.png",
    "Клинок жертвы": "relic_07.png",
    "Зеркало душ": "relic_08.png",
    "Корона мученика": "relic_09.png",
    "Сердце дракона": "relic_10.png",
    "Слеза богини": "relic_11.png",
    "Кольцо власти": "relic_12.png",
    "Книга тайн": "relic_13.png",
    "Меч короля Артура": "relic_14.png",
    "Грааль": "relic_15.png",
    "Венец тьмы": "relic_16.png",
    "Скипетр богов": "relic_17.png",
    "Щит Ахиллеса": "relic_18.png",
    "Перчатка титана": "relic_19.png",
    "Ключ вселенной": "relic_20.png",
    "Сердце лесного духа": "relic_21.png",
    "Маска кровопийцы": "relic_22.png",
    "Плащ теней": "relic_23.png",
    "Знак охотника": "relic_04.png",
    "Клык отравителя": "relic_24.png",
    "Угольный оберег": "relic_25.png",
    "Каменная печать": "relic_26.png",
    "Глаз сокола": "relic_27.png",
    "Склянка ярости": "relic_29.png",
    "Жетон кладоискателя": "relic_03.png",
    "Чаша прилива": "relic_11.png",
    "Лист вечности": "relic_27.png",
    "Рог ярости": "relic_28.png",
    "Зуб титана": "relic_19.png",
    "Сапфировая мантия": "relic_23.png",
    "Звёздный компас": "relic_12.png",
    "Аккумулятор древних": "relic_17.png",
    "Камень хранителя": "relic_26.png",
    "Медное зеркало": "relic_08.png",
    "Пламенное сердце": "relic_01.png",
    "Нить судьбы": "relic_09.png",
    "Крыло гарпии": "relic_05.png",
    "Печать голема": "relic_18.png",
    "Рунный генератор": "relic_17.png",
    "Книга эха": "relic_13.png",
    "Жемчуг глубин": "relic_02.png",
    "Осколок бездны": "relic_07.png",
    "Кровавый договор": "relic_22.png",
    "Позолоченный зуб": "relic_30.png",
    "Лампа судьи": "relic_27.png",
}

const RARITY_BY_NAME := {
    "Сердце бездны": "common",
    "Кровавый камень": "common",
    "Проклятая монета": "common",
    "Амулет охотника": "common",
    "Сердце лесного духа": "common",
    "Знак охотника": "common",
    "Каменная печать": "common",
    "Глаз сокола": "uncommon",
    "Склянка ярости": "uncommon",
    "Жетон кладоискателя": "uncommon",
    "Позолоченный зуб": "uncommon",
    "Пепел феникса": "rare",
    "Око бездны": "rare",
    "Клинок жертвы": "rare",
    "Зеркало душ": "rare",
    "Маска кровопийцы": "rare",
    "Плащ теней": "rare",
    "Клык отравителя": "rare",
    "Угольный оберег": "rare",
    "Чаша прилива": "rare",
    "Лист вечности": "rare",
    "Рог ярости": "rare",
    "Зуб титана": "rare",
    "Камень хранителя": "rare",
    "Медное зеркало": "rare",
    "Крыло гарпии": "rare",
    "Корона мученика": "epic",
    "Сердце дракона": "epic",
    "Слеза богини": "epic",
    "Кольцо власти": "epic",
    "Книга тайн": "epic",
    "Пламенное сердце": "epic",
    "Звёздный компас": "epic",
    "Аккумулятор древних": "epic",
    "Кровавый договор": "epic",
    "Печать голема": "epic",
    "Рунный генератор": "epic",
    "Книга эха": "epic",
    "Жемчуг глубин": "epic",
    "Нить судьбы": "epic",
    "Меч короля Артура": "legendary",
    "Грааль": "legendary",
    "Венец тьмы": "legendary",
    "Скипетр богов": "legendary",
    "Щит Ахиллеса": "legendary",
    "Перчатка титана": "legendary",
    "Ключ вселенной": "legendary",
    "Осколок бездны": "legendary",
    "Лампа судьи": "legendary",
}

static func get_relic_icon(relic_name: String) -> Texture2D:
    var file_name: String = ICON_BY_NAME.get(relic_name, "relic_01.png")
    return load(RELIC_PATH + file_name) as Texture2D

static func get_map_icon(icon_name: String) -> Texture2D:
    var allowed := ["chest", "question", "elite", "battle"]
    if not allowed.has(icon_name):
        return null
    return load(MAP_PATH + icon_name + ".png") as Texture2D

static func get_relic_rarity(relic_name: String) -> String:
    return RARITY_BY_NAME.get(relic_name, "common")
