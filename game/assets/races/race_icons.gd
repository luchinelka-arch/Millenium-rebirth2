extends RefCounted
class_name RaceIcons

const BASE_PATH := "res://assets/races/"
const PORTRAIT_REGISTRY = preload("res://assets/races/race_portraits_v58.gd")
const RACE_ICON := {
	"Человек": "human.png",
	"Полурослик": "halfling.png",
	"Гном-рудокоп": "gnome.png",
	"Кочевник": "ravenfolk.png",
	"Полевой фермер": "human_female.png",
	"Гоблин-изгой": "goblin.png",
	"Орк-наёмник": "orc.png",
	"Лесоруб": "orc.png",
	"Пастух": "halfling.png",
	"Трактирщик": "human_female.png",
	"Уличный вор": "dark_elf.png",
	"Мясник": "human.png",
	"Каменщик": "human.png",
	"Травник": "human.png",
	"Угольщик": "human.png",
	"Ювелир": "human.png",
	"Городской страж": "human.png",
	"Пловец": "human.png",
	"Овцевод": "human.png",
	"Знахарка": "human.png",
	"Носильщик": "human.png",
	"Полукровка": "human.png",
	"Голубятник": "ravenfolk.png",
	"Солевар": "human.png",
	"Мельник": "human.png",
	"Часовщик": "human.png",
	"Свечник": "human.png",
	"Грибник": "human.png",
	"Пекарь": "human.png",
	"Кожевник": "human.png",
	"Дровокол": "human.png",
	"Рудознатец": "dwarf_miner.png",
	"Ткачиха": "human.png",
	"Подмастерье кузнеца": "human.png",
	"Охотник": "human.png",
	"Речной рыбак": "human.png",
	"Городской шут": "human.png",
	"Подмастерье алхимика": "human.png",
	"Сын мельника": "human.png",
	"Крепостной лучник": "human.png",
	"Горный гном": "dwarf_miner.png",
	"Лесной эльф": "wood_elf.png",
	"Высший эльф": "forest_elf.png",
	"Полуорк": "orc.png",
	"Дварф-воин": "dwarf_warrior.png",
	"Тифлинг": "tiefling.png",
	"Аасимар": "aasimar.png",
	"Полуэльф": "forest_elf.png",
	"Гоблин-шаман": "goblin.png",
	"Кобольд": "goblin.png",
	"Хоббит": "halfling.png",
	"Ящеролюд": "lizardfolk.png",
	"Минотавр": "minotaur.png",
	"Сатир": "satyr.png",
	"Дриада": "dryad.png",
	"Нага": "naga.png",
	"Вороний народ": "ravenfolk.png",
	"Леший": "dryad.png",
	"Русалка": "merfolk.png",
	"Огр": "orc.png",
	"Грифоний всадник": "gryphon_rider.png",
	"Пепельный житель": "dragonborn.png",
	"Ледяной уроженец": "human.png",
	"Болотный тролль": "orc.png",
	"Каменный великан": "ogre.png",
	"Дроу": "dark_elf.png",
	"Драконорождённый": "dragonborn.png",
	"Лунный эльф": "forest_elf.png",
	"Гигант": "ogre.png",
	"Фея": "human_female.png",
	"Вампир": "human_female.png",
	"Оборотень": "human.png",
	"Голем": "ogre.png",
	"Огненный дух": "dragonborn.png",
	"Скелет-воин": "human.png",
	"Химера": "dragonborn.png",
	"Баньши": "ravenfolk.png",
	"Тролль-регенератор": "orc.png",
	"Гарпия": "ravenfolk.png",
	"Песчаный джинн": "human.png",
	"Ламия": "naga.png",
	"Виверна": "dragonborn.png",
	"Кракен-отпрыск": "lizardfolk.png",
	"Теневой житель": "dark_elf.png",
	"Штормовой элементаль": "dragonborn.png",
	"Павший ангел": "aasimar.png",
	"Древний драконид": "dragonborn.png",
	"Королевский вампир": "human_female.png",
	"Титан": "ogre.png",
	"Полудемон": "tiefling.png",
	"Архонт": "aasimar.png",
	"Хранитель печатей": "leshy.png",
	"Тёмный пророк": "dark_elf.png",
	"Глубинный ужас": "leshy.png",
	"Звёздный странник": "dark_elf.png",
	"Кровавый барон": "human_female.png",
	"Механический аватар": "ogre.png",
	"Драколич": "dragonborn.png",
	"Полубог": "aasimar.png",
	"Древний феникс": "dragonborn.png",
}

static func get_race_portrait_path(race_name: String) -> String:
	# V58 large portrait art is the primary source; keep legacy sprites as a safe fallback.
	var portrait_path := PORTRAIT_REGISTRY.portrait_path(race_name)
	if not portrait_path.is_empty() and ResourceLoader.exists(portrait_path):
		return portrait_path
	var file_name := str(RACE_ICON.get(race_name, ""))
	if file_name.is_empty():
		return ""
	var legacy_path := BASE_PATH + file_name
	return legacy_path if ResourceLoader.exists(legacy_path) else ""

static func get_race_icon(race_name: String) -> Texture2D:
	var texture_path := get_race_portrait_path(race_name)
	if texture_path.is_empty():
		return null
	return load(texture_path) as Texture2D
