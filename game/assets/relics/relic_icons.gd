extends RefCounted
class_name RelicIcons

## V81: новый атлас реликвий — 41 уникальная иконка 160×160 (RGBA, прозрачный фон).

const RELIC_PATH := "res://assets/relics/relics/"
const MAP_PATH := "res://assets/relics/map/"

const ICON_BY_NAME := {
    "Шестерня Фёдора": "relic_01.png",
    "Сердце дракона": "relic_02.png",
    "Кровавый камень": "relic_03.png",
    "Грааль": "relic_04.png",
    "Пепел феникса": "relic_05.png",
    "Книга тайн": "relic_06.png",
    "Песочные часы": "relic_07.png",
    "Скипетр рассвета": "relic_08.png",
    "Ключ вселенной": "relic_09.png",
    "Жетон кладоискателя": "relic_10.png",
    "Купеческая печать": "relic_11.png",
    "Лампа судьи": "relic_12.png",
    "Сапфировая мантия": "relic_13.png",
    "Плащ теней": "relic_14.png",
    "Нить судьбы": "relic_15.png",
    "Меч короля Артура": "relic_16.png",
    "Пламенное сердце": "relic_17.png",
    "Ледяное сердце": "relic_18.png",
    "Рог берсерка": "relic_19.png",
    "Маска кровопийцы": "relic_20.png",
    "Кровавый шип": "relic_21.png",
    "Щит Ахиллеса": "relic_22.png",
    "Медное зеркало": "relic_23.png",
    "Печать бастиона": "relic_24.png",
    "Наруч стража": "relic_25.png",
    "Клык отравителя": "relic_26.png",
    "Чумной фонарь": "relic_27.png",
    "Реторта алхимика": "relic_28.png",
    "Угольный оберег": "relic_29.png",
    "Масляная лампа": "relic_30.png",
    "Кузнечный горн": "relic_31.png",
    "Погребальная урна": "relic_32.png",
    "Пепельное перо": "relic_33.png",
    "Перчатка шулера": "relic_34.png",
    "Кость фокусника": "relic_35.png",
    "Венец тьмы": "relic_36.png",
    "Клинок жертвы": "relic_37.png",
    "Корона мученика": "relic_38.png",
    "Чёрный ковчег": "relic_39.png",
    "Кровь Бездны": "relic_40.png",
    "Проклятая монета": "relic_41.png",
}

const RARITY_BY_NAME := {
    "Шестерня Фёдора": "epic",
    "Сердце дракона": "rare",
    "Кровавый камень": "common",
    "Грааль": "legendary",
    "Пепел феникса": "rare",
    "Книга тайн": "epic",
    "Песочные часы": "common",
    "Скипетр рассвета": "rare",
    "Ключ вселенной": "legendary",
    "Жетон кладоискателя": "common",
    "Купеческая печать": "rare",
    "Лампа судьи": "common",
    "Сапфировая мантия": "epic",
    "Плащ теней": "rare",
    "Нить судьбы": "rare",
    "Меч короля Артура": "legendary",
    "Пламенное сердце": "epic",
    "Ледяное сердце": "rare",
    "Рог берсерка": "rare",
    "Маска кровопийцы": "rare",
    "Кровавый шип": "rare",
    "Щит Ахиллеса": "legendary",
    "Медное зеркало": "common",
    "Печать бастиона": "epic",
    "Наруч стража": "rare",
    "Клык отравителя": "rare",
    "Чумной фонарь": "common",
    "Реторта алхимика": "epic",
    "Угольный оберег": "rare",
    "Масляная лампа": "common",
    "Кузнечный горн": "epic",
    "Погребальная урна": "rare",
    "Пепельное перо": "epic",
    "Перчатка шулера": "rare",
    "Кость фокусника": "epic",
    "Венец тьмы": "legendary",
    "Клинок жертвы": "rare",
    "Корона мученика": "epic",
    "Чёрный ковчег": "epic",
    "Кровь Бездны": "rare",
    "Проклятая монета": "rare",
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
