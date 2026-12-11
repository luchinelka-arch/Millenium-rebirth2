extends RefCounted

## Данные мобов V66 + V67: роли, способности, готовые связки по биомам и стадии боссов.
## V67: старая фауна удалена полностью; добавлено 33 новых моба (assets/enemies/v67) и новые боссы с тремя стадиями.
## Здесь нет логики — только описания. Логика живёт в scripts/systems/mob_system.gd.

const SPRITE_DIR := "res://assets/enemies/v66/"
const SPRITE_DIR_V67 := "res://assets/enemies/v67/"

# Картинки боссов (V67). Ключ — имя босса из BIOMES.
const BOSS_SPRITES := {
	"Смотритель катакомб": "boss_overseer", "Древний спор": "boss_spore", "Ледяной титан": "boss_ice_titan",
	"Кузненный идол": "boss_forge_idol", "Кристальный страж-исполин": "boss_crystal_colossus", "Ведьма-королева": "boss_witch_queen",
	"Серафим-хранитель": "boss_seraph", "Око Творца": "boss_creator_eye", "Владыка времени": "boss_lord_of_time", "Хозяин Бездны": "boss_abyss_lord",
}

# Роли в связке: tank — на нём стоит цель, пока жив; dd — бьёт; healer — лечит; support — баффы/дебаффы; thief — крадёт.
# map/style — запасные значения для старой отрисовки, если спрайта нет.
# abil — ключ способности (см. mob_system.gd), desc — короткое описание для подсказки.
const MOBS := {
	"Слизень-матка": {"sprite": "slime_mother", "hp": 18, "dmg": 3, "style": "fast", "map": "toad", "role": "dd",
		"abil": "split_on_death", "split_name": "Слизнёнок", "split_count": 2,
		"desc": "Когда её убивают, разваливается на 2 слизнят"},
	"Слизнёнок": {"sprite": "slime_small", "hp": 7, "dmg": 2, "style": "fast", "map": "toad", "role": "dd",
		"abil": "none", "desc": "Мелкий слизень. Быстро умирает", "hidden": true},
	"Гнойный слизень": {"sprite": "slime_pustule", "hp": 14, "dmg": 3, "style": "fast", "map": "toad", "role": "support",
		"abil": "burst_on_death", "split_name": "Слизнёнок", "split_count": 1,
		"desc": "При смерти лопается: 4 яда игроку и 1 слизнёнок"},
	"Алый скарабей": {"sprite": "scarab_red", "hp": 12, "dmg": 3, "style": "fast", "map": "spider", "role": "dd",
		"abil": "curl_up", "desc": "Первый удар по нему даёт ему блок и он сворачивается"},
	"Ядовитый скарабей": {"sprite": "scarab_green", "hp": 12, "dmg": 3, "style": "fast", "map": "spider", "role": "support",
		"abil": "venom_bite", "desc": "Каждый 2-й ход кусает: яд 3"},
	"Бешеный гремлин": {"sprite": "gremlin_mad", "hp": 10, "dmg": 3, "style": "fast", "map": "toad", "role": "dd",
		"abil": "enrage_on_hit", "desc": "Злее с каждого удара по нему: +1 к урону"},
	"Гремлин-щитовик": {"sprite": "gremlin_shield", "hp": 12, "dmg": 2, "style": "fast", "map": "skel", "role": "tank",
		"abil": "shield_ally", "desc": "ТАНК. Пока жив — цель только он. Даёт блок союзникам"},
	"Толстый гремлин": {"sprite": "gremlin_fat", "hp": 16, "dmg": 4, "style": "fast", "map": "golem", "role": "dd",
		"abil": "heavy_swing", "desc": "Каждый 3-й ход бьёт очень больно и накладывает слабость"},
	"Гремлин-маг": {"sprite": "gremlin_wizard", "hp": 10, "dmg": 3, "style": "fast", "map": "shaman", "role": "support",
		"abil": "charge_blast", "desc": "Копит заряд 1 ход, потом бьёт залпом ×2,5"},
	"Цепной надсмотрщик": {"sprite": "slaver_chain", "hp": 15, "dmg": 3, "style": "fast", "map": "golem", "role": "tank",
		"abil": "entangle", "desc": "ТАНК. Опутывает цепями: игрок не может атаковать в след. ход"},
	"Ледяной надсмотрщик": {"sprite": "slaver_frost", "hp": 12, "dmg": 3, "style": "fast", "map": "shaman", "role": "support",
		"abil": "weaken_whip", "desc": "Хлыстом вешает слабость на 2 хода"},
	"Могильный вор": {"sprite": "thief", "hp": 12, "dmg": 3, "style": "fast", "map": "rat", "role": "thief",
		"abil": "steal_gold", "desc": "Крадёт золото, потом набирает блок и убегает. Убейте до побега — золото вернётся"},
	"Костяной лекарь": {"sprite": "bone_healer", "hp": 10, "dmg": 2, "style": "fast", "map": "skel", "role": "healer",
		"abil": "heal_ally", "desc": "ХИЛЛЕР. Каждый 2-й ход лечит самого раненого союзника"},
	"Грибной шаман": {"sprite": "shroom_healer", "hp": 10, "dmg": 2, "style": "fast", "map": "shroom", "role": "healer",
		"abil": "spore_heal", "desc": "ХИЛЛЕР. Лечит союзников спорами и травит игрока"},
	"Падший ангел-целитель": {"sprite": "angel_healer", "hp": 16, "dmg": 3, "style": "fast", "map": "angel", "role": "healer",
		"abil": "resurrect", "desc": "ХИЛЛЕР. Один раз за бой воскрешает павшего союзника"},
	"Привратник": {"sprite": "gatekeeper", "hp": 18, "dmg": 3, "style": "fast", "map": "golem", "role": "tank",
		"abil": "bulwark", "desc": "ТАНК. Пока жив — цель только он. Каждый ход копит броню"},
	"Знаменосец": {"sprite": "banner_bearer", "hp": 13, "dmg": 3, "style": "fast", "map": "skel", "role": "support",
		"abil": "rally", "desc": "Знамя даёт всем союзникам +2 к урону. Убейте знаменосца — бонус исчезнет"},
	"Тик": {"sprite": "clock_tick", "hp": 12, "dmg": 3, "style": "fast", "map": "golem", "role": "dd",
		"abil": "twin", "twin": "Так", "desc": "Близнец. Если Так жив — Тик неуязвим наполовину (урон −50%)"},
	"Так": {"sprite": "clock_tock", "hp": 12, "dmg": 3, "style": "fast", "map": "golem", "role": "dd",
		"abil": "twin", "twin": "Тик", "desc": "Близнец. Когда погибает Тик — впадает в ярость (+3 урона)"},
	"Огненный подрывник": {"sprite": "forge_bomber", "hp": 9, "dmg": 3, "style": "fast", "map": "golem", "role": "dd",
		"abil": "bomb", "desc": "Через 3 хода взрывается: тройной урон героя. Убейте его раньше — взрыва не будет"},
	"Ледяной тотем": {"sprite": "ice_totem", "hp": 16, "dmg": 3, "style": "fast", "map": "golem", "role": "tank",
		"abil": "totem", "desc": "ТАНК. Не бьёт: каждый ход даёт союзникам блок и вешает слабость на игрока"},
	"Теневой клинок": {"sprite": "shadow_assassin", "hp": 8, "dmg": 3, "style": "fast", "map": "rat", "role": "dd",
		"abil": "glass_cannon", "desc": "Стеклянная пушка: рывок на +70% урона, но почти не держит удар"},
	"Кукловод": {"sprite": "puppeteer", "hp": 14, "dmg": 3, "style": "fast", "map": "skel", "role": "support",
		"abil": "puppets", "desc": "Каждый 3-й ход собирает марионетку-скелета (до 2 за бой)"},
	"Склепная гончая": {"sprite": "crypt_hound", "hp": 11, "dmg": 3, "style": "fast", "map": "wolf", "role": "dd",
		"abil": "pack_hunter", "desc": "Охотится стаей: +1 к урону за каждую живую гончую рядом"},
	"Марионетка": {"sprite": "marionette", "dir": "v67", "hp": 5, "dmg": 2, "style": "fast", "map": "skel", "role": "dd",
		"abil": "none", "desc": "Скелет на ниточках", "hidden": true},
	# ───── V67: новые мобы (картинки в assets/enemies/v67) ─────
	# Катакомбы
	"Могильщик": {"sprite": "grave_digger", "dir": "v67", "hp": 18, "dmg": 3, "style": "fast", "map": "golem", "role": "tank",
		"abil": "iron_hide", "desc": "ТАНК. Железная лопата гасит 3 урона от каждого удара (но не меньше 1): мелкие карты почти бесполезны"},
	"Восковой призрак": {"sprite": "wax_ghost", "dir": "v67", "hp": 11, "dmg": 3, "style": "fast", "map": "skel", "role": "support",
		"abil": "candle", "desc": "Каждый 2-й ход бьёт горящей свечой: ожог 2"},
	"Кровавый нетопырь": {"sprite": "blood_bat", "dir": "v67", "hp": 9, "dmg": 3, "style": "fast", "map": "wolf", "role": "dd",
		"abil": "vampire", "desc": "Пьёт кровь: после каждого укуса лечится"},
	# Грибные гроты
	"Грибная черепаха": {"sprite": "mushroom_tortoise", "dir": "v67", "hp": 20, "dmg": 3, "style": "fast", "map": "shroom", "role": "tank",
		"abil": "cap_spores", "desc": "ТАНК. Каждый 2-й ход выпускает споры: яд 2 герою и лечение всем союзникам"},
	"Поганка-попрыгун": {"sprite": "toadstool_hopper", "dir": "v67", "hp": 8, "dmg": 3, "style": "fast", "map": "shroom", "role": "dd",
		"abil": "bounce", "desc": "Прыгает: удар ×2, а следом лежит оглушённая — в этот ход по ней бьют на 50% сильнее"},
	"Споротканка": {"sprite": "spore_weaver", "dir": "v67", "hp": 12, "dmg": 2, "style": "fast", "map": "spider", "role": "support",
		"abil": "web_snare", "desc": "Каждый 2-й ход оплетает паутиной: слабость 2 и уязвимость 1"},
	# Ледяные пещеры
	"Ловец-морозник": {"sprite": "frost_trapper", "dir": "v67", "hp": 13, "dmg": 3, "style": "fast", "map": "shaman", "role": "dd",
		"abil": "crossbow", "desc": "Каждый 2-й ход стреляет бронебойным болтом: урон мимо блока"},
	"Ледяной дикобраз": {"sprite": "ice_porcupine", "dir": "v67", "hp": 17, "dmg": 3, "style": "fast", "map": "wolf", "role": "tank",
		"abil": "quills", "desc": "ТАНК. Ледяные иглы: каждый удар по нему ранит героя на 2"},
	"Ледяная паучиха": {"sprite": "spider_queen", "dir": "v67", "hp": 18, "dmg": 3, "style": "fast", "map": "spider", "role": "support",
		"abil": "brood", "desc": "Каждый 3-й ход откладывает кладку: Паучьи яйца (до 2 за бой)"},
	"Паучьи яйца": {"sprite": "spider_eggs", "dir": "v67", "hp": 6, "dmg": 1, "style": "fast", "map": "spider", "role": "support",
		"abil": "hatch", "split_name": "Паучонок", "split_count": 1, "desc": "Не бьёт. Через 2 хода вылупится Паучонок — разбейте кладку раньше", "hidden": true},
	"Паучонок": {"sprite": "spiderling", "dir": "v67", "hp": 6, "dmg": 2, "style": "fast", "map": "spider", "role": "dd",
		"abil": "grow", "desc": "Быстро растёт: с каждым ходом бьёт сильнее", "hidden": true},
	"Йети": {"sprite": "yeti", "dir": "v67", "hp": 22, "dmg": 4, "style": "fast", "map": "golem", "role": "dd",
		"abil": "frenzy", "desc": "Ниже половины здоровья впадает в ярость: +4 к урону и слабость"},
	# Кузня бездны
	"Кузнечный демон": {"sprite": "forge_demon", "dir": "v67", "hp": 20, "dmg": 4, "style": "fast", "map": "golem", "role": "tank",
		"abil": "anvil", "desc": "ТАНК. Каждый 3-й ход бьёт молотом по наковальне: удар ×2 и ожог 3"},
	"Шлаковый ползун": {"sprite": "slag_crawler", "dir": "v67", "hp": 14, "dmg": 3, "style": "fast", "map": "toad", "role": "dd",
		"abil": "slag_armor", "desc": "Остывающий шлак: после каждой атаки наращивает +4 блока"},
	"Плавильщик": {"sprite": "melter", "dir": "v67", "hp": 12, "dmg": 3, "style": "fast", "map": "shaman", "role": "support",
		"abil": "armor_melt", "desc": "Каждый 2-й ход плещет кислотой: растворяет ВЕСЬ блок героя"},
	# Кристальные шахты
	"Звонарь шахты": {"sprite": "bell_ringer", "dir": "v67", "hp": 13, "dmg": 2, "style": "fast", "map": "skel", "role": "support",
		"abil": "alarm", "desc": "Каждый 2-й ход бьёт в набат: союзники +4 блока и +1 к урону навсегда (до 3 раз)"},
	"Крот-копатель": {"sprite": "mole_digger", "dir": "v67", "hp": 14, "dmg": 3, "style": "fast", "map": "rat", "role": "dd",
		"abil": "burrow", "desc": "Зарывается: на ходу под землёй неуязвим, затем вылезает и бьёт ×2"},
	"Резчик самоцветов": {"sprite": "gem_cutter", "dir": "v67", "hp": 12, "dmg": 2, "style": "fast", "map": "shaman", "role": "healer",
		"abil": "gem_heal", "desc": "ХИЛЛЕР. Каждый 2-й ход лечит союзника и вставляет в него самоцвет: блок +5"},
	# Проклятое болото
	"Блуждающий огонёк": {"sprite": "wisp", "dir": "v67", "hp": 8, "dmg": 3, "style": "fast", "map": "eye", "role": "dd",
		"abil": "phase_dodge", "desc": "Первый удар в каждом ходу проходит сквозь него"},
	"Болотный охотник": {"sprite": "swamp_hunter", "dir": "v67", "hp": 14, "dmg": 4, "style": "fast", "map": "shaman", "role": "dd",
		"abil": "poison_dart", "desc": "Дротики с ядом (+1 яд). Если герой уже отравлен — удар на 2 сильнее"},
	"Старый энт": {"sprite": "treant", "dir": "v67", "hp": 22, "dmg": 3, "style": "fast", "map": "golem", "role": "tank",
		"abil": "regrow", "desc": "ТАНК. Корни лечат его на 4 HP каждый ход — бейте быстро"},
	# Небесная крепость
	"Громовая птица": {"sprite": "thunderbird", "dir": "v67", "hp": 12, "dmg": 4, "style": "fast", "map": "wolf", "role": "dd",
		"abil": "double_strike", "desc": "Каждый 2-й ход бьёт дважды подряд: блок съедается первым ударом"},
	"Небесный палач": {"sprite": "sky_executioner", "dir": "v67", "hp": 18, "dmg": 5, "style": "fast", "map": "angel", "role": "dd",
		"abil": "execute", "desc": "Казнь: если у героя меньше 40% здоровья, удар ×2"},
	"Фанатик-смертник": {"sprite": "fanatic", "dir": "v67", "hp": 9, "dmg": 3, "style": "fast", "map": "skel", "role": "dd",
		"abil": "martyr", "desc": "Погибая, взрывается: удар по герою мимо блока"},
	# Обитель богов
	"Страж храма": {"sprite": "temple_guardian", "dir": "v67", "hp": 22, "dmg": 4, "style": "fast", "map": "golem", "role": "tank",
		"abil": "holy_guard", "desc": "ТАНК. Каждый 2-й ход прикрывает самого раненого союзника: ему блок +8, себе +4"},
	"Кадильный монах": {"sprite": "censer_monk", "dir": "v67", "hp": 12, "dmg": 2, "style": "fast", "map": "shaman", "role": "healer",
		"abil": "incense", "desc": "ХИЛЛЕР. Каждый 2-й ход кадит: лечит ВСЕХ союзников сразу"},
	"Каратель света": {"sprite": "light_punisher", "dir": "v67", "hp": 16, "dmg": 4, "style": "fast", "map": "angel", "role": "dd",
		"abil": "light_spear", "desc": "Каждый 2-й ход копьё света срезает половину блока героя и бьёт на 2 сильнее"},
	# Временной разлом
	"Зеркальный страж": {"sprite": "mirror_guard", "dir": "v67", "hp": 22, "dmg": 4, "style": "fast", "map": "golem", "role": "tank",
		"abil": "mirror", "desc": "ТАНК. Зеркальный щит возвращает герою 30% урона от каждого удара (первые 5 ударов)"},
	"Хранитель часов": {"sprite": "hourglass_keeper", "dir": "v67", "hp": 14, "dmg": 2, "style": "fast", "map": "shaman", "role": "healer",
		"abil": "rewind_ally", "desc": "ХИЛЛЕР. Каждый 3-й ход отматывает время: союзники возвращают здоровье, потерянное за ход"},
	"Эхо-убийца": {"sprite": "echo_assassin", "dir": "v67", "hp": 10, "dmg": 3, "style": "fast", "map": "rat", "role": "dd",
		"abil": "afterimage", "desc": "Каждый 2-й удар по нему попадает в эхо и пролетает мимо"},
	# Трон бездны
	"Падальщик бездны": {"sprite": "abyss_scavenger", "dir": "v67", "hp": 14, "dmg": 4, "style": "fast", "map": "horror", "role": "dd",
		"abil": "soul_feast", "desc": "Когда погибает любой моб, он лечится на 5 и бьёт на 2 сильнее"},
	"Жрец рока": {"sprite": "doom_priest", "dir": "v67", "hp": 14, "dmg": 3, "style": "fast", "map": "shaman", "role": "support",
		"abil": "doom", "desc": "Каждый 3-й ход ставит Метку рока: уязвимость 2 и слабость на героя"},
	"Страж пустоты": {"sprite": "void_sentinel", "dir": "v67", "hp": 26, "dmg": 4, "style": "fast", "map": "golem", "role": "tank",
		"abil": "void_cap", "desc": "ТАНК. Пустота поглощает всё, что сильнее 8 урона за удар"},
}

# Готовые связки по биомам. Каждая связка — отдельная «пачка» с понятными ролями.
# Порядок внутри связки = порядок на экране слева направо.
# Тип связки: "normal" (обычный бой). Ничего случайного — только сами связки и выбор следующей по кругу.
const PACKS := {
	0: [
		{"id": "cat_graveyard", "title": "Погост", "mobs": ["Могильщик", "Кровавый нетопырь", "Восковой призрак"]},
		{"id": "cat_bats", "title": "Стая нетопырей", "mobs": ["Могильщик", "Кровавый нетопырь", "Кровавый нетопырь"]},
		{"id": "cat_slime", "title": "Слизистый выводок", "mobs": ["Слизень-матка"]},
		{"id": "cat_hound_pair", "title": "Стая склепа", "mobs": ["Склепная гончая", "Склепная гончая", "Костяной лекарь"]},
		{"id": "cat_thief", "title": "Налёт воров", "mobs": ["Могильный вор", "Кровавый нетопырь"]},
	],
	1: [
		{"id": "shr_patrol", "title": "Грибной патруль", "mobs": ["Грибная черепаха", "Поганка-попрыгун", "Споротканка"]},
		{"id": "shr_hoppers", "title": "Прыгучая рать", "mobs": ["Грибная черепаха", "Поганка-попрыгун", "Поганка-попрыгун"]},
		{"id": "shr_pustule", "title": "Гнойники", "mobs": ["Гнойный слизень", "Слизнёнок", "Слизнёнок"]},
		{"id": "shr_scarabs", "title": "Скарабеи гнили", "mobs": ["Алый скарабей", "Ядовитый скарабей"]},
		{"id": "shr_weaver_circle", "title": "Паутинный круг", "mobs": ["Привратник", "Грибной шаман", "Споротканка"]},
	],
	2: [
		{"id": "ice_brood", "title": "Логово паучихи", "mobs": ["Ледяной дикобраз", "Ледяная паучиха", "Ловец-морозник"]},
		{"id": "ice_yeti", "title": "Охота на йети", "mobs": ["Ледяной тотем", "Йети", "Ловец-морозник"]},
		{"id": "ice_quills", "title": "Иглы и капканы", "mobs": ["Ледяной дикобраз", "Ловец-морозник", "Ловец-морозник"]},
		{"id": "ice_slavers", "title": "Охотники за рабами", "mobs": ["Цепной надсмотрщик", "Ледяной надсмотрщик"]},
	],
	3: [
		{"id": "for_foundry", "title": "Литейный цех", "mobs": ["Кузнечный демон", "Плавильщик", "Шлаковый ползун"]},
		{"id": "for_slag", "title": "Раскалённые", "mobs": ["Привратник", "Шлаковый ползун", "Огненный подрывник"]},
		{"id": "for_melters", "title": "Плавильня", "mobs": ["Кузнечный демон", "Плавильщик", "Плавильщик"]},
		{"id": "for_twins", "title": "Часовщики", "mobs": ["Тик", "Так"]},
	],
	4: [
		{"id": "min_shift", "title": "Рудничная смена", "mobs": ["Цепной надсмотрщик", "Крот-копатель", "Резчик самоцветов"]},
		{"id": "min_alarm", "title": "Набат", "mobs": ["Гремлин-щитовик", "Звонарь шахты", "Крот-копатель"]},
		{"id": "min_gems", "title": "Огранщики", "mobs": ["Привратник", "Резчик самоцветов", "Звонарь шахты"]},
		{"id": "min_gremlins", "title": "Шахтные гремлины", "mobs": ["Звонарь шахты", "Бешеный гремлин", "Гремлин-маг"]},
		{"id": "min_scarab", "title": "Рой скарабеев", "mobs": ["Алый скарабей", "Ядовитый скарабей", "Резчик самоцветов"]},
	],
	5: [
		{"id": "swa_marsh", "title": "Топь", "mobs": ["Старый энт", "Болотный охотник", "Блуждающий огонёк"]},
		{"id": "swa_lights", "title": "Огни трясины", "mobs": ["Старый энт", "Блуждающий огонёк", "Блуждающий огонёк"]},
		{"id": "swa_mother", "title": "Болотный выводок", "mobs": ["Слизень-матка", "Гнойный слизень"]},
		{"id": "swa_puppets", "title": "Болотный театр", "mobs": ["Кукловод", "Цепной надсмотрщик"]},
	],
	6: [
		{"id": "sky_execution", "title": "Небесная казнь", "mobs": ["Привратник", "Небесный палач", "Фанатик-смертник"]},
		{"id": "sky_storm", "title": "Грозовой клин", "mobs": ["Громовая птица", "Громовая птица", "Падший ангел-целитель"]},
		{"id": "sky_zealots", "title": "Смертники", "mobs": ["Гремлин-щитовик", "Фанатик-смертник", "Фанатик-смертник"]},
		{"id": "sky_fat", "title": "Грузчики небес", "mobs": ["Небесный палач", "Толстый гремлин", "Гремлин-маг"]},
		{"id": "sky_banner", "title": "Небесное знамя", "mobs": ["Привратник", "Знаменосец", "Теневой клинок"]},
	],
	7: [
		{"id": "div_service", "title": "Служба", "mobs": ["Страж храма", "Кадильный монах", "Каратель света"]},
		{"id": "div_pilgrims", "title": "Паломники", "mobs": ["Страж храма", "Фанатик-смертник", "Кадильный монах"]},
		{"id": "div_punish", "title": "Карающий свет", "mobs": ["Ледяной тотем", "Каратель света", "Каратель света"]},
		{"id": "div_chain", "title": "Кандалы богов", "mobs": ["Цепной надсмотрщик", "Знаменосец", "Костяной лекарь"]},
	],
	8: [
		{"id": "tim_mirror", "title": "Зазеркалье", "mobs": ["Зеркальный страж", "Хранитель часов", "Эхо-убийца"]},
		{"id": "tim_doubles", "title": "Двойники", "mobs": ["Зеркальный страж", "Эхо-убийца", "Эхо-убийца"]},
		{"id": "tim_twins", "title": "Время тикает", "mobs": ["Тик", "Так", "Хранитель часов"]},
		{"id": "tim_bomb", "title": "Часовая бомба", "mobs": ["Привратник", "Огненный подрывник", "Хранитель часов"]},
	],
	9: [
		{"id": "abs_doom", "title": "Свита рока", "mobs": ["Страж пустоты", "Жрец рока", "Падальщик бездны"]},
		{"id": "abs_carrion", "title": "Падаль бездны", "mobs": ["Страж пустоты", "Падальщик бездны", "Падальщик бездны"]},
		{"id": "abs_priests", "title": "Круг жрецов", "mobs": ["Страж пустоты", "Жрец рока", "Кукловод"]},
		{"id": "abs_mother", "title": "Бездонный выводок", "mobs": ["Слизень-матка", "Слизень-матка"]},
	],
}

# Стадии боссов: порог HP (доля) → что происходит. Стадии идут по убыванию порога.
# Каждый босс получает 3 стадии с разной механикой. Ключ — имя босса из BIOMES.
# effect: summon (призыв), enrage (ярость), heal (лечение), shield (броня), burn_field (поджог), freeze (заморозка), rewind (откат HP), curse (проклятия), swap (смена роли)
const BOSS_PHASES := {
	"Смотритель катакомб": [
		{"at": 0.70, "title": "Звон ключей", "effect": "summon", "mob": "Кровавый нетопырь", "count": 2, "line": "Ключи звенят — из тьмы вылетают нетопыри!", "color": "d8d0b8"},
		{"at": 0.40, "title": "Кандалы", "effect": "chain", "val": 1, "line": "Смотритель накидывает цепи: следующий ход вы скованы!", "color": "c8c8d8"},
		{"at": 0.15, "title": "Последний обход", "effect": "rage_shield", "val": 3, "shield": 12, "line": "Последний обход: Смотритель бьёт без жалости!", "color": "ff9a7a"},
	],
	"Древний спор": [
		{"at": 0.70, "title": "Споровая туча", "effect": "poison_cloud", "val": 4, "line": "Туча спор оседает на героя.", "color": "9aff9a"},
		{"at": 0.40, "title": "Грибной выводок", "effect": "summon", "mob": "Поганка-попрыгун", "count": 2, "line": "Спор роняет споры — прыгучие грибы вылезают из земли!", "color": "7ad8c0"},
		{"at": 0.15, "title": "Мицелий", "effect": "rewind", "val": 15, "line": "Мицелий затягивает раны гиганта.", "color": "b0ffd8"},
	],
	"Ледяной титан": [
		{"at": 0.70, "title": "Ледяная броня", "effect": "shield", "val": 20, "line": "Лёд нарастает на титане — броня +20.", "color": "9ad8ff"},
		{"at": 0.40, "title": "Вечная мерзлота", "effect": "freeze_player", "val": 1, "line": "Вечная мерзлота сковывает героя.", "color": "bfe8ff"},
		{"at": 0.15, "title": "Раскол льда", "effect": "strip_rage", "val": 5, "line": "Лёд трескается: титан крушит всё на пути!", "color": "e0f4ff"},
	],
	"Кузненный идол": [
		{"at": 0.70, "title": "Раскалённый горн", "effect": "burn_field", "val": 3, "line": "Горн раскалился — игрок горит.", "color": "ff9a4a"},
		{"at": 0.40, "title": "Литьё", "effect": "summon", "mob": "Шлаковый ползун", "count": 2, "line": "Идол разливает расплав — оживают шлаковые ползуны!", "color": "ffb060"},
		{"at": 0.15, "title": "Расплав", "effect": "strip_rage", "val": 4, "line": "Расплав срывает вашу защиту!", "color": "ff7a30"},
	],
	"Кристальный страж-исполин": [
		{"at": 0.70, "title": "Огранка", "effect": "shield", "val": 20, "line": "Грани стража сияют — броня +20.", "color": "d8b0ff"},
		{"at": 0.40, "title": "Резонанс", "effect": "summon", "mob": "Резчик самоцветов", "count": 1, "line": "Кристаллы поют — приходит огранщик!", "color": "e0a0ff"},
		{"at": 0.15, "title": "Осколки", "effect": "enrage", "val": 4, "line": "Осколки режут сильнее.", "color": "f0c0ff"},
	],
	"Ведьма-королева": [
		{"at": 0.70, "title": "Шабаш огней", "effect": "summon", "mob": "Блуждающий огонёк", "count": 2, "line": "Ведьма зовёт болотные огни.", "color": "b0f080"},
		{"at": 0.40, "title": "Проклятие королевы", "effect": "curse", "val": 3, "line": "Проклятие: слабость и яд на героя!", "color": "c0ff60"},
		{"at": 0.15, "title": "Корни топи", "effect": "summon", "mob": "Старый энт", "count": 1, "line": "Из трясины встаёт древний энт!", "color": "90d860"},
	],
	"Серафим-хранитель": [
		{"at": 0.70, "title": "Священный щит", "effect": "shield", "val": 20, "line": "Серафим укрывается светом.", "color": "fff0a0"},
		{"at": 0.40, "title": "Карающий хор", "effect": "summon", "mob": "Каратель света", "count": 1, "line": "Хор зовёт карателя!", "color": "ffe890"},
		{"at": 0.15, "title": "Небесный суд", "effect": "smite", "val": 10, "line": "Свет судит вас напрямую!", "color": "ffffb0"},
	],
	"Око Творца": [
		{"at": 0.70, "title": "Раскрытый взор", "effect": "enrage", "val": 3, "line": "Око раскрывается шире.", "color": "ffd0d0"},
		{"at": 0.40, "title": "Прозрение", "effect": "mark", "val": 2, "line": "Око видит ваши слабости: уязвимость и слабость!", "color": "ffc0a0"},
		{"at": 0.15, "title": "Око бури", "effect": "burn_field", "val": 4, "line": "Взгляд обжигает героя.", "color": "ffa0a0"},
	],
	"Владыка времени": [
		{"at": 0.70, "title": "Часовые близнецы", "effect": "summon_twins", "line": "Время раздваивается: Тик и Так!", "color": "d0b0ff"},
		{"at": 0.40, "title": "Откат", "effect": "rewind", "val": 25, "line": "Время откатывается — HP возвращаются.", "color": "e0c0ff"},
		{"at": 0.15, "title": "Остановка времени", "effect": "time_stop", "val": 3, "line": "Время замерло: вы теряете энергию!", "color": "f0d8ff"},
	],
	"Хозяин Бездны": [
		{"at": 0.70, "title": "Свита тьмы", "effect": "summon", "mob": "Падальщик бездны", "count": 2, "line": "Тьма выпускает падальщиков.", "color": "ff8080"},
		{"at": 0.45, "title": "Бездонный голод", "effect": "curse", "val": 3, "line": "Бездна тянет силы героя.", "color": "ff6060"},
		{"at": 0.25, "title": "Метка рока", "effect": "mark", "val": 2, "line": "Хозяин ставит на вас метку рока!", "color": "ff5050"},
		{"at": 0.10, "title": "Последний рывок", "effect": "enrage", "val": 5, "line": "Хозяин бездны в отчаянии!", "color": "ff4040"},
	],
}


# Размер на экране: small / medium / large (по умолчанию игра сама решает по имени).
const SIZES := {
	"Слизень-матка": "large", "Слизнёнок": "small", "Гнойный слизень": "medium", "Алый скарабей": "small", "Ядовитый скарабей": "small",
	"Бешеный гремлин": "medium", "Гремлин-щитовик": "medium", "Толстый гремлин": "large", "Гремлин-маг": "medium",
	"Цепной надсмотрщик": "large", "Ледяной надсмотрщик": "medium", "Могильный вор": "medium",
	"Костяной лекарь": "medium", "Грибной шаман": "medium", "Падший ангел-целитель": "large", "Привратник": "large",
	"Знаменосец": "medium", "Тик": "medium", "Так": "medium", "Огненный подрывник": "medium", "Ледяной тотем": "large",
	"Теневой клинок": "medium", "Кукловод": "medium", "Склепная гончая": "small", "Марионетка": "small",
	# V67
	"Могильщик": "large", "Восковой призрак": "medium", "Кровавый нетопырь": "medium", "Грибная черепаха": "large",
	"Поганка-попрыгун": "small", "Споротканка": "medium", "Ловец-морозник": "medium", "Ледяной дикобраз": "medium",
	"Ледяная паучиха": "large", "Паучьи яйца": "small", "Паучонок": "small", "Йети": "large",
	"Кузнечный демон": "large", "Шлаковый ползун": "medium", "Плавильщик": "medium", "Звонарь шахты": "medium",
	"Крот-копатель": "medium", "Резчик самоцветов": "medium", "Блуждающий огонёк": "small", "Болотный охотник": "medium",
	"Старый энт": "large", "Громовая птица": "medium", "Небесный палач": "large", "Фанатик-смертник": "medium",
	"Страж храма": "large", "Кадильный монах": "medium", "Каратель света": "medium", "Зеркальный страж": "large",
	"Хранитель часов": "medium", "Эхо-убийца": "medium", "Падальщик бездны": "medium", "Жрец рока": "medium", "Страж пустоты": "large",
}

# Профили анимации в покое: squash (желе дышит), skitter (дрожит и шмыгает), hop (подпрыгивает), heavy (тяжело дышит),
# float (парит), tick (дёргается как стрелка), sway (покачивается), rattle (костяная дрожь), bomb (пульсирует всё быстрее),
# flap (взмахи крыльев), shudder (злая дрожь всем телом), lurch (качается взад-вперёд, как пьяный).
const ANIMS := {
	"Слизень-матка": "squash", "Слизнёнок": "squash", "Гнойный слизень": "squash", "Алый скарабей": "skitter", "Ядовитый скарабей": "skitter",
	"Бешеный гремлин": "hop", "Гремлин-щитовик": "heavy", "Толстый гремлин": "heavy", "Гремлин-маг": "sway",
	"Цепной надсмотрщик": "heavy", "Ледяной надсмотрщик": "sway", "Могильный вор": "skitter",
	"Костяной лекарь": "float", "Грибной шаман": "sway", "Падший ангел-целитель": "float", "Привратник": "heavy",
	"Знаменосец": "rattle", "Тик": "tick", "Так": "tick", "Огненный подрывник": "bomb", "Ледяной тотем": "heavy",
	"Теневой клинок": "skitter", "Кукловод": "sway", "Склепная гончая": "skitter", "Марионетка": "rattle",
	# V67
	"Могильщик": "lurch", "Восковой призрак": "float", "Кровавый нетопырь": "flap", "Грибная черепаха": "heavy",
	"Поганка-попрыгун": "hop", "Споротканка": "skitter", "Ловец-морозник": "sway", "Ледяной дикобраз": "rattle",
	"Ледяная паучиха": "sway", "Паучьи яйца": "squash", "Паучонок": "skitter", "Йети": "heavy",
	"Кузнечный демон": "heavy", "Шлаковый ползун": "squash", "Плавильщик": "lurch", "Звонарь шахты": "sway",
	"Крот-копатель": "skitter", "Резчик самоцветов": "float", "Блуждающий огонёк": "float", "Болотный охотник": "lurch",
	"Старый энт": "sway", "Громовая птица": "flap", "Небесный палач": "heavy", "Фанатик-смертник": "shudder",
	"Страж храма": "heavy", "Кадильный монах": "sway", "Каратель света": "float", "Зеркальный страж": "heavy",
	"Хранитель часов": "tick", "Эхо-убийца": "skitter", "Падальщик бездны": "lurch", "Жрец рока": "sway", "Страж пустоты": "heavy",
}
const MAP_ANIMS := {"rat": "skitter", "wolf": "skitter", "spider": "skitter", "golem": "heavy", "eye": "float", "shroom": "squash",
	"toad": "squash", "shaman": "sway", "witch": "sway", "skel": "rattle", "angel": "float", "horror": "float"}

# Анимации боссов по стадиям (0 = в начале боя, дальше — после каждой стадии). Профили те же, что у мобов.
const BOSS_ANIMS := {
	"Смотритель катакомб": ["heavy", "rattle", "shudder", "shudder"],
	"Древний спор": ["squash", "sway", "squash", "shudder"],
	"Ледяной титан": ["heavy", "heavy", "tick", "shudder"],
	"Кузненный идол": ["heavy", "bomb", "bomb", "shudder"],
	"Кристальный страж-исполин": ["float", "float", "tick", "shudder"],
	"Ведьма-королева": ["sway", "sway", "lurch", "shudder"],
	"Серафим-хранитель": ["float", "float", "flap", "shudder"],
	"Око Творца": ["float", "float", "tick", "shudder"],
	"Владыка времени": ["tick", "float", "tick", "shudder"],
	"Хозяин Бездны": ["heavy", "sway", "lurch", "shudder", "shudder"],
}

# V67: старая фауна удалена. Словарь оставлен пустым, чтобы код, который к нему обращается, не ломался.
const LEGACY := {}

# Босс на экране рисуется по-разному в зависимости от стадии: цвет подсветки меняется.
const PHASE_TINTS := [Color(1.0, 1.0, 1.0), Color(1.0, 0.88, 0.82), Color(1.0, 0.74, 0.68), Color(1.0, 0.60, 0.56), Color(0.95, 0.48, 0.52)]

static func mob_names() -> Array:
	return MOBS.keys()

static func has_mob(nm: String) -> bool:
	return MOBS.has(nm)

static func sprite_path(nm: String) -> String:
	if BOSS_SPRITES.has(nm):
		return SPRITE_DIR_V67 + str(BOSS_SPRITES[nm]) + ".png"
	if not MOBS.has(nm):
		return ""
	var dir_v: String = SPRITE_DIR_V67 if str(MOBS[nm].get("dir", "")) == "v67" else SPRITE_DIR
	return dir_v + str(MOBS[nm].get("sprite", "")) + ".png"
