extends RefCounted

## Unified V55.3 content and asset catalogue.
## All values originate from the V55.3 monolith; only legacy architecture compatibility constants are appended.

const EquipmentIconLibrary = preload("res://assets/equipment/equipment_icons.gd")

const RaceIconLibrary = preload("res://assets/races/race_icons.gd")

const RaceHeritageRegistry = preload("res://assets/races/race_heritage_v43.gd")

const RaceChooserPresenterScript = preload("res://scripts/ui/race_chooser_presenter.gd")

const RelicIconLibrary = preload("res://assets/relics/relic_icons.gd")

const PotionArt = preload("res://potion_art_library.gd")

const BATTLE_ARENA_ART = preload("res://assets/scene_art/battle_arena.png")

const EVENT_RUINS_ART = preload("res://assets/scene_art/event_ruins_violet.png")

const EVENT_BANNER_PORTRAIT_ART = preload("res://assets/scene_art/event_banner_portrait.png")

const CAMPFIRE_REFUGE_ART = preload("res://assets/scene_art/campfire_refuge.png")

const SHOP_BACKGROUND_ART = preload("res://assets/scene_art/shopkeeper_market.png")

const TITLE_BACKGROUND_ART = preload("res://assets/scene_art/title_millenium_rebirth.png")

const TITLE_LOGO_GLOW_SOFT_ART: Texture2D = preload("res://assets/scene_art/title_logo_glow_soft.png")

const TITLE_LOGO_GLOW_CORE_ART: Texture2D = preload("res://assets/scene_art/title_logo_glow_core.png")

const CUSTOM_COIN_ART: Texture2D = preload("res://assets/ui/custom/coin_asset_sheet.png")

const CUSTOM_HP_ART: Texture2D = preload("res://assets/ui/custom/hp_heart_ui.png")

const HUD_HEART_ART: Texture2D = preload("res://assets/ui/custom/hp_heart_ui.png")

const HUD_SHIELD_ART: Texture2D = preload("res://assets/ui/custom/hud_shield.png")

const HUD_SWORD_ART: Texture2D = preload("res://assets/ui/custom/hud_sword.png")

const CUSTOM_ENERGY_ART: Texture2D = preload("res://assets/ui/map_v40_19/ui_energy_crystal.png")

const MAP_SETTINGS_GEAR_ART: Texture2D = preload("res://assets/ui/map_v40_19/ui_settings_gear.png")

const MAP_RARITY_ICON_ART := {
	"common": preload("res://assets/ui/map_v40_19/rarity_common.png"),
	"rare": preload("res://assets/ui/map_v40_19/rarity_rare.png"),
	"epic": preload("res://assets/ui/map_v40_19/rarity_epic.png"),
	"legendary": preload("res://assets/ui/map_v40_19/rarity_legendary.png")
}

const CUSTOM_TALENT_TREE_ART: Texture2D = preload("res://assets/ui/custom/talent_tree.png")

const TALENT_TREE_CORNER_TL: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament.png")

const TALENT_TREE_CORNER_TR: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament_tr.png")

const TALENT_TREE_CORNER_BL: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament_bl.png")

const TALENT_TREE_CORNER_BR: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament_br.png")

const TALENT_TREE_ORNATE_DIVIDER: Texture2D = preload("res://assets/ui/race_arcane/ornate_divider.png")

const TALENT_TREE_MINI_DIVIDER: Texture2D = preload("res://assets/ui/race_arcane/mini_rune_divider.png")

const TALENT_TREE_PORTRAIT_VIGNETTE: Texture2D = preload("res://assets/ui/race_arcane/portrait_vignette_v2.png")

const TALENT_TREE_DETAIL_SURFACE: Texture2D = preload("res://assets/ui/race_arcane/velvet_detail_surface_v6.png")

const TALENT_TREE_BACKDROP_ART: Texture2D = preload("res://assets/ui/runi_v55/race_castle_background.png")

const CUSTOM_CHEST_ART: Texture2D = preload("res://assets/ui/custom/treasure_chest.png")

const CUSTOM_CHEST_BACKGROUND_ART: Texture2D = preload("res://assets/ui/custom/chest_background.png")

const CUSTOM_UPGRADE_BUTTON_ART: Texture2D = preload("res://assets/ui/custom/button_upgrade.png")

const CUSTOM_REMOVE_BUTTON_ART: Texture2D = preload("res://assets/ui/custom/button_remove.png")

const RACE_CHOICE_FRAME_ART = preload("res://assets/races/race_choice_frame.png")

const AUDIO_NEED_MORE_GOLD_PATH := "res://assets/audio/need_more_gold.mp3"

const AUDIO_FEDOR_READY_PATH := "res://assets/audio/fedor_ready_work.mp3"

const AUDIO_FEDOR_AGAIN_PATH := "res://assets/audio/fedor_again_work.mp3"

const AUDIO_ENDING_THEME_PATH := "res://assets/audio/ending_theme.mp3"

const AUDIO_UI_HOVER_PATH := "res://assets/audio/ui_hover.ogg"

const AUDIO_UI_SELECT_PATH := "res://assets/audio/ui_select.ogg"

const AUDIO_SHOP_ENTER_PATH := "res://assets/audio/shop_enter.mp3"

const AUDIO_SHOP_PURCHASE_PATH := "res://assets/audio/shop_purchase.mp3"

const AUDIO_CAMPFIRE_LOOP_PATH := "res://assets/audio/campfire_crackle.ogg"

const TITLE_LOGO_MARK_ART: Texture2D = preload("res://assets/scene_art/title_logo_mark.png")

const TITLE_LOGO_MARK_GLOW_ART: Texture2D = preload("res://assets/scene_art/title_logo_mark_glow.png")

const TITLE_MENU_FONT_PATH := "res://assets/fonts/CormorantSC-Bold.ttf"

const PROLOGUE_MANGA_PAGES := [
	"res://assets/story_comics/prologue/page_01.png",
	"res://assets/story_comics/prologue/page_02.png",
	"res://assets/story_comics/prologue/page_03.png",
	"res://assets/story_comics/prologue/page_04.png",
	"res://assets/story_comics/prologue/page_05.png",
]

const ENDING_MANGA_PAGES := {
	"good": [
		"res://assets/story_comics/endings/good/page_01.png",
		"res://assets/story_comics/endings/good/page_02.png",
		"res://assets/story_comics/endings/good/page_03.png",
		"res://assets/story_comics/endings/good/page_04.png",
		"res://assets/story_comics/endings/good/page_05.png",
	],
	"neutral": [
		"res://assets/story_comics/endings/neutral/page_01.png",
		"res://assets/story_comics/endings/neutral/page_02.png",
		"res://assets/story_comics/endings/neutral/page_03.png",
		"res://assets/story_comics/endings/neutral/page_04.png",
		"res://assets/story_comics/endings/neutral/page_05.png",
	],
	"bad": [
		"res://assets/story_comics/endings/bad/page_01.png",
		"res://assets/story_comics/endings/bad/page_02.png",
		"res://assets/story_comics/endings/bad/page_03.png",
		"res://assets/story_comics/endings/bad/page_04.png",
		"res://assets/story_comics/endings/bad/page_05.png",
	],
	"true": [
		"res://assets/story_comics/endings/true/page_01.png",
		"res://assets/story_comics/endings/true/page_02.png",
		"res://assets/story_comics/endings/true/page_03.png",
		"res://assets/story_comics/endings/true/page_04.png",
		"res://assets/story_comics/endings/true/page_05.png",
	],
	"dark": [
		"res://assets/story_comics/endings/dark/page_01.png",
		"res://assets/story_comics/endings/dark/page_02.png",
		"res://assets/story_comics/endings/dark/page_03.png",
		"res://assets/story_comics/endings/dark/page_04.png",
		"res://assets/story_comics/endings/dark/page_05.png",
	],
}

const ENDING_MANGA_TITLES := {
	"good": "СВЕТ ВО ТЬМЕ",
	"neutral": "ТЕНЬ НА ГРАНИ",
	"bad": "ПАДЕНИЕ ЗАМКА",
	"true": "ИСТИННОЕ СИЯНИЕ ЗАМКА",
	"dark": "ПУЧИНА ТЬМЫ",
}

const POTION_ICON_TEXTURES := {
	"poison": preload("res://assets/potions/potion_poison.png"),
	"bolt": preload("res://assets/potions/potion_energy.png"),
	"heart": preload("res://assets/potions/potion_healing.png"),
	"rage": preload("res://assets/potions/potion_strength.png"),
	"weak": preload("res://assets/potions/potion_smoke.png"),
	"shield": preload("res://assets/potions/potion_shield.png"),
	"shield2": preload("res://assets/potions/potion_shield2.png"),
	"dagger": preload("res://assets/potions/potion_dagger.png"),
	"flame": preload("res://assets/potions/potion_fire.png"),
	"sword": preload("res://assets/potions/potion_sword.png"),
	"ice": preload("res://assets/potions/potion_ice.png"),
	"pierce": preload("res://assets/potions/potion_pierce.png"),
}

const BATTLE_POTION_BAG_ART: Texture2D = preload("res://assets/ui/status_effects/alchemist_satchel_icon.png")

const BATTLE_HUD_FRAME_V512: Texture2D = preload("res://assets/ui/custom/battle_hud_frame_v512.png")

const NAV_ICON_ART := {
    "journal": preload("res://assets/ui/nav_icons/journal.png"),
    "talents": preload("res://assets/ui/nav_icons/talents.png"),
    "inventory": preload("res://assets/ui/nav_icons/inventory.png"),
    "relics": preload("res://assets/ui/nav_icons/relics.png"),
    "deck": preload("res://assets/ui/nav_icons/deck.png"),
    "potions": preload("res://assets/ui/nav_icons/potions.png"),
    "companions": preload("res://assets/ui/nav_icons/companions.png"),
    "bestiary": preload("res://assets/ui/nav_icons/bestiary.png"),
    "achievements": preload("res://assets/ui/achievements/achievement_01.png")
}

const MAP_PROGRESS_CHECK_ART: Texture2D = preload("res://assets/ui/runi_v55/icons/check.svg")

const STATUS_EFFECT_ICON_TEXTURES := {
	"poison": preload("res://assets/ui/status_effects/poison.png"),
	"burn": preload("res://assets/ui/status_effects/burn.png"),
	"bleed": preload("res://assets/ui/status_effects/bleed.png"),
	"weakness": preload("res://assets/ui/status_effects/weakness.png"),
	"vulnerability": preload("res://assets/ui/status_effects/vulnerability.png"),
	"frozen": preload("res://assets/ui/status_effects/frozen.png"),
	"freeze_resistance": preload("res://assets/ui/status_effects/freeze_resistance.png"),
	"boss_frost_weakening": preload("res://assets/ui/status_effects/boss_frost_weakening.png"),
	"block": preload("res://assets/ui/status_effects/block.png"),
	"next_turn_block": preload("res://assets/ui/status_effects/next_turn_block.png"),
	"battle_strength": preload("res://assets/ui/status_effects/battle_strength.png"),
	"regeneration": preload("res://assets/ui/status_effects/regeneration.png"),
	"thorns": preload("res://assets/ui/status_effects/thorns.png"),
	"abyss_mutation": preload("res://assets/ui/status_effects/abyss_mutation.png"),
	"elite_ambush": preload("res://assets/ui/status_effects/elite_ambush.png"),
	"elite_bastion": preload("res://assets/ui/status_effects/elite_bastion.png"),
	"elite_corruption": preload("res://assets/ui/status_effects/elite_corruption.png"),
	"elite_spores": preload("res://assets/ui/status_effects/elite_spores.png"),
	"oil": preload("res://assets/ui/status_effects/oil.png"),
	"exhaust_pile": preload("res://assets/ui/status_effects/exhaust_pile.png"),
	"discard_pile": preload("res://assets/ui/status_effects/discard_pile.png"),
}

const MUSIC_SETTINGS_PATH := "user://music_preferences.cfg"

const DISPLAY_RESOLUTIONS := [
    {"label":"1280 × 720 · HD", "size":Vector2i(1280, 720)},
    {"label":"1600 × 900", "size":Vector2i(1600, 900)},
    {"label":"1920 × 1080 · Full HD", "size":Vector2i(1920, 1080)},
    {"label":"2560 × 1440 · QHD", "size":Vector2i(2560, 1440)}
]

const RADIO_TRACKS := [
	{"name":"Колыбель Угасающих Звёзд", "path":"res://assets/music/calm_jingle.mp3"},
	{"name":"Эхо Забытого Королевства", "path":"res://assets/music/ambient.mp3"},
	{"name":"Огонь Последнего Привала", "path":"res://assets/music/campfire_shop.mp3"},
	{"name":"Гимн Павших Героев", "path":"res://assets/music/epic.mp3"},
	{"name":"Зов Кровавой Битвы", "path":"res://assets/music/fight.mp3"},
	{"name":"Пульс Древнего Ритуала", "path":"res://assets/music/ritual_pulse.mp3"},
	{"name":"Вальс скелетов", "path":"res://assets/music/waltz_of_skeletons.mp3"}
]

const CAMP_ACTION_ICONS := {
	"rest": preload("res://assets/ui/camp/rest.png"),
	"meditate": preload("res://assets/ui/camp/meditate.png"),
	"forge": preload("res://assets/ui/camp/forge.png"),
	"cleanse": preload("res://assets/ui/camp/cleanse.png"),
	"gift": preload("res://assets/ui/camp/gift.png"),
	"revive": preload("res://assets/ui/camp/revive.png"),
	"leave": preload("res://assets/ui/camp/leave.png")
}

const UI_PANEL_FRAME_ART = preload("res://assets/ui/panels/gothic_frame.png")

const UI_PANEL_FRAME_LIGHT_ART = preload("res://assets/ui/v60/panels/frame_light.png")

const ITEM_FRAME_COMMON: Texture2D = preload("res://assets/ui/item_frames/common.png")

const ITEM_FRAME_RARE: Texture2D = preload("res://assets/ui/item_frames/rare.png")

const ITEM_FRAME_EPIC: Texture2D = preload("res://assets/ui/item_frames/epic.png")

const ITEM_FRAME_LEGENDARY: Texture2D = preload("res://assets/ui/item_frames/legendary.png")

const ITEM_ARCHIVE_FRAME_COMMON: Texture2D = preload("res://assets/ui/item_frames/archive_common.png")

const ITEM_ARCHIVE_FRAME_RARE: Texture2D = preload("res://assets/ui/item_frames/archive_rare.png")

const ITEM_ARCHIVE_FRAME_EPIC: Texture2D = preload("res://assets/ui/item_frames/archive_epic.png")

const ITEM_ARCHIVE_FRAME_LEGENDARY: Texture2D = preload("res://assets/ui/item_frames/archive_legendary.png")

const UI_BUTTON_FRAME_ART = preload("res://assets/ui/buttons/dark_fantasy_button.png")

const SHOPKEEPER_ART = preload("res://assets/scene_art/shopkeeper_interior.png")

const POTIONS_BACKGROUND_ART = preload("res://assets/scene_art/potions_scene_backdrop.png")

const POTIONS_PANEL_FRAME_ART: Texture2D = preload("res://assets/ui/custom/potions_panel_bg.png")

const V38_MAP_BACKGROUND_ART: Texture2D = preload("res://assets/ui/map_v38/parchment_map_background.png")

const V40_7_VERTICAL_MAP_BACKGROUND_ART: Texture2D = preload("res://assets/ui/map_v40_19/map_background_gothic_parchment.png")

const V40_19_MAP_SIDEBAR_ART: Texture2D = preload("res://assets/ui/map_v40_19/map_sidebar_velvet.png")

const V40_19_MAP_NODE_AURA_ART: Texture2D = preload("res://assets/ui/map_v40_19/node_available_aura.png")

const V40_19_MAP_STORY_ART: Texture2D = preload("res://assets/ui/map_v40_19/room_story.png")

const V40_19_MAP_PORTAL_ART: Texture2D = preload("res://assets/ui/map_v40_19/room_portal.png")

const V40_21_MAP_NODE_MEDALLION_ART: Texture2D = preload("res://assets/ui/map_v40_21/map_node_medallion.png")

const V40_6_RUNI_MAP_HERO_ART: Texture2D = preload("res://Runi_hero.png")

const V38_POTION_SHELF_ART: Texture2D = preload("res://assets/ui/potions_v38/gothic_potion_shelf.png")

const V38_MAP_NODE_ART := {
    # Room icons use the nine sprites from the user's labeled pixel-art sheet.
    "battle": preload("res://assets/ui/map_v40_19/room_battle.png"),
    "elite": preload("res://assets/ui/map_v40_19/room_elite.png"),
    "chest": preload("res://assets/ui/map_v40_19/room_treasure.png"),
    "fire": preload("res://assets/ui/map_v40_19/room_campfire.png"),
    "shop": preload("res://assets/ui/map_v40_19/room_shop.png"),
    "event": preload("res://assets/ui/map_v40_19/room_event.png"),
    "boss": preload("res://assets/ui/map_v40_19/room_boss.png"),
    "start": preload("res://assets/ui/map_v40_19/room_portal.png"),
    "battle_hover": preload("res://assets/ui/map_v40_19/room_battle.png"),
    "battle_disabled": preload("res://assets/ui/map_v40_19/room_battle.png"),
    "cleared": preload("res://assets/ui/map_v38/node_cleared.png")
}

const SETTINGS_CLOSE_MEDALLION_ART: Texture2D = preload("res://assets/ui/settings_archive/buttons/button_close_medallion_clean.png")

const V38_PATH_CLEARED_BADGE: Texture2D = preload("res://assets/ui/map_v38/path_cleared_badge.png")

const V38_MAP_ROUTE_PAINTER_SCRIPT: Script = preload("res://scripts/v38_map_route_painter.gd")

const BIOME_BATTLE_ART_PATHS := [
	"res://assets/scene_art/biomes/00_catacombs.png",
	"res://assets/scene_art/biomes/01_fungal_grottos.png",
	"res://assets/scene_art/biomes/02_ice_caves.png",
	"res://assets/scene_art/biomes/03_abyss_forge.png",
	"res://assets/scene_art/biomes/04_crystal_mines.png",
	"res://assets/scene_art/biomes/05_cursed_swamp.png",
	"res://assets/scene_art/biomes/06_sky_fortress.png",
	"res://assets/scene_art/biomes/07_divine_sanctuary.png",
	"res://assets/scene_art/biomes/08_time_rift.png",
	"res://assets/scene_art/biomes/09_abyss_throne.png",
]
# RUNI 2.0 — V37 баланс маршрута, героя и карточной энергии
# =============================== КАРТЫ ===============================

const CARDS := {
"Удар":{"cost":1,"desc":"5 урона","dmg":5,"rarity":"common","color":Color("d84438"),"icon":"sword"},
"Теневой клинок":{"cost":1,"desc":"7 урона","dmg":7,"rarity":"common","color":Color("9a5adf"),"icon":"dagger"},
"Огненный шар":{"cost":2,"desc":"12 урона","dmg":12,"rarity":"rare","color":Color("ff8c3a"),"icon":"flame"},
"Двойной удар":{"cost":1,"desc":"4 урона дважды","dmg":4,"hits":2,"rarity":"common","color":Color("e0705a"),"icon":"double"},
"Вихрь клинков":{"cost":2,"desc":"3 удара по 3","dmg":3,"hits":3,"rarity":"rare","color":Color("c85adf"),"icon":"vortex"},
"Метеор":{"cost":3,"desc":"20 урона","dmg":20,"rarity":"epic","color":Color("ff5a2a"),"icon":"meteor"},
"Молния":{"cost":2,"desc":"8 урона, ломает блок","dmg":8,"breaks_block":true,"rarity":"rare","color":Color("f2e14a"),"icon":"bolt"},
"Гроза":{"cost":2,"desc":"9 урона, снимает блок","dmg":9,"breaks_block":true,"rarity":"rare","color":Color("ffd84a"),"icon":"bolt"},
"Ледяная игла":{"cost":1,"desc":"4 урона; обычная цель пропускает 1 ход, босс ослабляется","dmg":4,"freeze":true,"rarity":"rare","color":Color("6fd8ff"),"icon":"ice"},
"Пробивание":{"cost":1,"desc":"5 урона, игнор. блок","dmg":5,"pierce":true,"rarity":"common","color":Color("c8a850"),"icon":"pierce"},
"Щит":{"cost":1,"desc":"7 блока","block":7,"rarity":"common","color":Color("5aa8d8"),"icon":"shield"},
"Большой щит":{"cost":2,"desc":"14 блока","block":14,"rarity":"rare","color":Color("3f7fb8"),"icon":"shield2"},
"Каменная кожа":{"cost":1,"desc":"+4 блока/ход","stone":4,"rarity":"rare","color":Color("9a9aa8"),"icon":"shield2"},
"Второе дыхание":{"cost":1,"desc":"+8 HP и +4 блока","heal":8,"block":4,"rarity":"common","color":Color("3fbf7f"),"icon":"heart"},
"Зелье":{"cost":1,"desc":"+6 здоровья","heal":6,"rarity":"common","color":Color("5ec27a"),"icon":"potion"},
"Кража жизни":{"cost":2,"desc":"6 урона и +4 HP","dmg":6,"heal":4,"rarity":"rare","color":Color("c24a8a"),"icon":"heart"},
"Ядовитый клинок":{"cost":1,"desc":"3 урона и 3 яда","dmg":3,"poison":3,"rarity":"common","color":Color("7ac74f"),"icon":"poison"},
"Кровавый договор":{"cost":0,"desc":"+1 энергии, −3 HP","energy_gain":1,"self_damage":3,"rarity":"rare","color":Color("c22a4a"),"icon":"poison"},
"Тренировка":{"cost":1,"desc":"+2 силы","strength":2,"rarity":"common","color":Color("e8a03a"),"icon":"rage"},
"Ослабление":{"cost":1,"desc":"+50% урона врагу (3 х.)","vuln":3,"rarity":"common","color":Color("b8b83a"),"icon":"weak"},
"Ярость":{"cost":0,"desc":"Сжигается. +1 энергии","energy_gain":1,"exhaust":true,"rarity":"common","color":Color("e8483f"),"icon":"rage"},
"Проклятие":{"cost":0,"desc":"Нельзя разыграть","curse":true,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Тяжкое проклятие":{"cost":0,"desc":"Нельзя. −1 HP при доборе","curse":true,"draw_damage":1,"rarity":"common","color":Color("2a0410"),"icon":"poison"},
"Быстрый удар":{"cost":0,"desc":"3 урона. Добор 1.","dmg":3,"draw":1,"rarity":"common","color":Color("b04030"),"icon":"sword"},
"Пинок":{"cost":1,"dmg":6,"weaken_dmg":1,"desc":"6 урона, враг слабее на 1.","rarity":"common","color":Color("b04030"),"icon":"sword"},
"Порез":{"cost":1,"desc":"4 урона и 2 кровотечения.","dmg":4,"bleed":2,"rarity":"common","color":Color("b04030"),"icon":"dagger"},
"Тычок":{"cost":1,"desc":"5 урона. Добор 1.","dmg":5,"draw":1,"rarity":"common","color":Color("b04030"),"icon":"dagger"},
"Серия":{"cost":1,"desc":"3 урона дважды.","dmg":3,"hits":2,"rarity":"common","color":Color("b04030"),"icon":"double"},
"Копьё":{"cost":1,"dmg":7,"pierce":true,"desc":"7 урона, пробивает блок.","arch":"strength","rarity":"common","color":Color("b04030"),"icon":"pierce"},
"Топор":{"cost":2,"dmg":10,"bleed":3,"desc":"10 урона и 3 кровотечения.","arch":"blood","rarity":"common","color":Color("b04030"),"icon":"sword"},
"Стрела":{"cost":1,"dmg":6,"pierce":true,"draw":1,"desc":"6 урона сквозь блок. Добор 1.","rarity":"common","color":Color("b04030"),"icon":"pierce"},
"Удар щитом":{"cost":1,"desc":"5 урона и 3 блока.","dmg":5,"block":3,"rarity":"common","color":Color("b04030"),"icon":"shield"},
"Дробящий":{"cost":1,"desc":"6 урона и 1 уязв.","dmg":6,"vuln":1,"rarity":"common","color":Color("b04030"),"icon":"weak"},
"Гвоздь":{"cost":0,"desc":"2 урона. Добор 1.","dmg":2,"draw":1,"rarity":"common","color":Color("b04030"),"icon":"dagger"},
"Клинок ветра":{"cost":1,"dmg":3,"hits":2,"draw":1,"desc":"2 удара по 3 урона. Добор 1.","arch":"discard","rarity":"common","color":Color("b04030"),"icon":"double"},
"Удар в спину":{"cost":1,"dmg":8,"crit":0.25,"desc":"8 урона, шанс крита 25%.","arch":"strength","rarity":"common","color":Color("b04030"),"icon":"dagger"},
"Рывок":{"cost":1,"dmg":5,"draw":1,"discard":1,"desc":"5 урона. Добор 1, затем сбрось 1.","arch":"discard","rarity":"common","color":Color("b04030"),"icon":"sword"},
"Отсечение":{"cost":2,"dmg":12,"vuln":2,"desc":"12 урона и уязвимость 2 х.","arch":"strength","rarity":"common","color":Color("b04030"),"icon":"sword"},
"Смертельный удар":{"cost":2,"dmg":14,"execute":0.15,"desc":"14 урона. Добивает врага ниже 15% HP.","arch":"strength","rarity":"rare","color":Color("5aa8ff"),"icon":"sword"},
"Рассечение":{"cost":2,"desc":"6 урона дважды.","dmg":6,"hits":2,"rarity":"rare","color":Color("5aa8ff"),"icon":"double"},
"Казнь":{"cost":3,"desc":"20 урона, добив. HP<20%.","dmg":20,"execute":0.2,"rarity":"rare","color":Color("5aa8ff"),"icon":"sword"},
"Танец клинков":{"cost":2,"desc":"4 урона трижды.","dmg":4,"hits":3,"rarity":"rare","color":Color("5aa8ff"),"icon":"vortex"},
"Ядовитый укус":{"cost":1,"desc":"3 урона и 5 яда.","dmg":3,"poison":5,"rarity":"rare","color":Color("5aa8ff"),"icon":"poison"},
"Огненный вихрь":{"cost":1,"desc":"6 урона и 4 поджога.","dmg":6,"burn":4,"rarity":"rare","color":Color("5aa8ff"),"icon":"flame"},
"Ледяной шип":{"cost":1,"desc":"5 урона, 25% шанс заморозить обычную цель на 1 ход; боссу ослабляет атаку","dmg":5,"stun":0.25,"rarity":"rare","color":Color("5aa8ff"),"icon":"ice"},
"Кровавый ритуал":{"cost":0,"desc":"8 урона. −3 HP.","dmg":8,"self_damage":3,"rarity":"rare","color":Color("5aa8ff"),"icon":"heart"},
"Разлом":{"cost":2,"desc":"8 урона, игнор. блок.","dmg":8,"pierce":true,"rarity":"rare","color":Color("5aa8ff"),"icon":"pierce"},
"Удар грома":{"cost":2,"desc":"10 урона, 15% оглушить.","dmg":10,"stun":0.15,"rarity":"rare","color":Color("5aa8ff"),"icon":"bolt"},
"Адское пламя":{"cost":3,"desc":"24 урона и 6 поджога.","dmg":24,"burn":6,"rarity":"epic","color":Color("c45adf"),"icon":"flame"},
"Удар судьбы":{"cost":2,"desc":"18 урона. Крит 50%.","dmg":18,"crit":0.5,"rarity":"epic","color":Color("c45adf"),"icon":"sword"},
"Смерч":{"cost":3,"desc":"5 урона четырежды.","dmg":5,"hits":4,"rarity":"epic","color":Color("c45adf"),"icon":"vortex"},
"Коса смерти":{"cost":3,"desc":"20 урона, +5 HP<50%.","dmg":20,"scaling":5,"rarity":"epic","color":Color("c45adf"),"icon":"dagger"},
"Молния богов":{"cost":3,"desc":"15 урона, игнор. блок.","dmg":15,"pierce":true,"rarity":"epic","color":Color("c45adf"),"icon":"bolt"},
"Разрушение":{"cost":3,"desc":"25 урона, −3 урона врага.","dmg":25,"weaken_dmg":3,"rarity":"epic","color":Color("c45adf"),"icon":"sword"},
"Удар вампира":{"cost":2,"desc":"10 урона и +5 HP.","dmg":10,"heal":5,"rarity":"epic","color":Color("c45adf"),"icon":"heart"},
"Сокрушение":{"cost":4,"desc":"30 урона.","dmg":30,"rarity":"epic","color":Color("c45adf"),"icon":"sword"},
"Армагеддон":{"cost":5,"desc":"40 урона всем.","dmg":40,"multi":true,"rarity":"legendary","color":Color("ffa030"),"icon":"meteor"},
"Удар богов":{"cost":4,"desc":"30 урона. Крит 100%.","dmg":30,"crit":1.0,"rarity":"legendary","color":Color("ffa030"),"icon":"sword"},
"Клинок судьбы":{"cost":4,"desc":"20 урона, добив. HP<25%.","dmg":20,"execute":0.25,"rarity":"legendary","color":Color("ffa030"),"icon":"dagger"},
"Взрыв сверхновой":{"cost":4,"desc":"15 урона дважды, игнор. блок.","dmg":15,"hits":2,"pierce":true,"rarity":"legendary","color":Color("ffa030"),"icon":"flame"},
"Ярость дракона":{"cost":3,"desc":"15 урона, +15 при HP<50%.","dmg":15,"scaling":15,"rarity":"legendary","color":Color("ffa030"),"icon":"flame"},
"Уклонение":{"cost":1,"desc":"5 блока. Добор 1.","block":5,"draw":1,"rarity":"common","color":Color("5aa8d8"),"icon":"shield"},
"Стойка":{"cost":1,"desc":"8 блока.","block":8,"rarity":"common","color":Color("5aa8d8"),"icon":"shield"},
"Парирование":{"cost":1,"desc":"6 блока. −3 урона врага.","block":6,"weaken_dmg":3,"rarity":"common","color":Color("5aa8d8"),"icon":"shield"},
"Укрепление":{"cost":2,"block":10,"stone":2,"desc":"10 блока и +2 блока каждый ход.","arch":"guard","rarity":"common","color":Color("5aa8d8"),"icon":"shield2"},
"Разведка":{"cost":1,"desc":"Добор 2.","draw":2,"rarity":"common","color":Color("5aa8d8"),"icon":"sword"},
"Концентрация":{"cost":0,"energy_gain":1,"draw":1,"exhaust":true,"desc":"+1 энергия и добор 1. Сжигается.","arch":"burn","rarity":"common","color":Color("5aa8d8"),"icon":"bolt"},
"Подготовка":{"cost":1,"desc":"Добор 2. Сброс 1.","draw":2,"discard":1,"rarity":"common","color":Color("5aa8d8"),"icon":"sword"},
"Щит-башня":{"cost":2,"block":15,"thorns":2,"desc":"15 блока и 2 шипа.","arch":"guard","rarity":"common","color":Color("5aa8d8"),"icon":"shield2"},
"Лечение":{"cost":1,"desc":"+8 HP.","heal":8,"rarity":"common","color":Color("5aa8d8"),"icon":"heart"},
"Перевязка":{"cost":1,"desc":"+5 HP и 3 блока.","heal":5,"block":3,"rarity":"common","color":Color("5aa8d8"),"icon":"heart"},
"Тактика":{"cost":2,"desc":"Добор 3.","draw":3,"rarity":"common","color":Color("5aa8d8"),"icon":"sword"},
"Защита":{"cost":1,"desc":"7 блока и 1 шип.","block":7,"thorns":1,"rarity":"common","color":Color("5aa8d8"),"icon":"shield"},
"Второй шанс":{"cost":0,"desc":"+4 HP.","heal":4,"rarity":"common","color":Color("5aa8d8"),"icon":"heart"},
"Вдохновение":{"cost":0,"energy_gain":2,"self_damage":3,"exhaust":true,"desc":"+2 энергии за 3 HP. Сжигается.","arch":"blood","rarity":"rare","color":Color("5aa8d8"),"icon":"bolt"},
"Прицел":{"cost":1,"desc":"+3 силы.","strength":3,"rarity":"common","color":Color("5aa8d8"),"icon":"rage"},
"Неуязвимость":{"cost":2,"desc":"10 сейчас и 10 в след.","block":10,"block_next":10,"rarity":"rare","color":Color("5aa8ff"),"icon":"shield2"},
"Медитация":{"cost":1,"heal":7,"draw":1,"desc":"+7 HP. Добор 1.","rarity":"rare","color":Color("5aa8ff"),"icon":"heart"},
"Интуиция":{"cost":1,"draw":2,"energy_gain":1,"exhaust":true,"desc":"Добор 2, +1 энергия. Сжигается.","arch":"burn","rarity":"rare","color":Color("5aa8ff"),"icon":"sword"},
"Барьер":{"cost":2,"desc":"12 блока и +3 блока/ход.","block":12,"stone":3,"rarity":"rare","color":Color("5aa8ff"),"icon":"shield2"},
"Готовность":{"cost":1,"desc":"Сжигается. +2 энергии. Добор 1.","energy_gain":2,"draw":1,"exhaust":true,"rarity":"rare","color":Color("5aa8ff"),"icon":"bolt"},
"Исцеление":{"cost":2,"desc":"+15 HP.","heal":15,"rarity":"rare","color":Color("5aa8ff"),"icon":"heart"},
"Ускорение":{"cost":2,"desc":"+1 энергии/ход.","energy_per_turn":1,"rarity":"rare","color":Color("5aa8ff"),"icon":"bolt"},
"Анализ":{"cost":0,"desc":"Добор 2. След. карта 0.","draw":2,"free_next":true,"rarity":"rare","color":Color("5aa8ff"),"icon":"sword"},
"Возмездие":{"cost":2,"desc":"8 блока + урон блока.","block":8,"retaliate":true,"rarity":"rare","color":Color("5aa8ff"),"icon":"shield"},
"Просветление":{"cost":3,"desc":"Сжигается. Добор 4 и +2 энергии.","draw":4,"energy_gain":2,"exhaust":true,"rarity":"rare","color":Color("5aa8ff"),"icon":"bolt"},
"Абсолютная защита":{"cost":3,"desc":"25 блока.","block":25,"rarity":"epic","color":Color("c45adf"),"icon":"shield2"},
"Божественное исц":{"cost":3,"desc":"+30 HP.","heal":30,"rarity":"epic","color":Color("c45adf"),"icon":"heart"},
"Мастерство":{"cost":2,"energy_per_turn":1,"strength":1,"desc":"Энергия +1 каждый ход и сила +1.","arch":"strength","rarity":"epic","color":Color("c45adf"),"icon":"bolt"},
"Предвидение":{"cost":2,"desc":"Добор 5.","draw":5,"rarity":"epic","color":Color("c45adf"),"icon":"sword"},
"Дар жизни":{"cost":4,"desc":"+20 HP и +20 макс. HP до конца боя.","heal":20,"battle_max_hp":20,"rarity":"epic","color":Color("c45adf"),"icon":"heart"},
"Бессмертие":{"cost":5,"desc":"Сжигается. Полное лечение.","heal_full":true,"rarity":"legendary","color":Color("ffa030"),"icon":"heart","exhaust":true},
"Время":{"cost":4,"desc":"Сжигается. +3 энергии и добор 3.","energy_gain":3,"draw":3,"exhaust":true,"rarity":"legendary","color":Color("ffa030"),"icon":"bolt"},
"Совершенство":{"cost":3,"desc":"Сжигается. Карты в руке 0.","free_hand":true,"rarity":"legendary","color":Color("ffa030"),"icon":"sword","exhaust":true},
"Дар богов":{"cost":4,"desc":"+5 силы и +5 блока/ход.","strength":5,"stone":5,"rarity":"legendary","color":Color("ffa030"),"icon":"rage"},
"Гнев":{"cost":1,"strength":2,"dmg":4,"desc":"4 урона. Сила +2 до конца боя.","arch":"strength","rarity":"common","color":Color("e8a03a"),"icon":"rage"},
"Стойкость":{"cost":1,"desc":"+5 к максимальному HP до конца текущего боя.","battle_max_hp":5,"rarity":"common","color":Color("e8a03a"),"icon":"heart"},
"Толстая кожа":{"cost":1,"stone":3,"thorns":1,"desc":"+3 блока каждый ход и 1 шип.","arch":"guard","rarity":"common","color":Color("e8a03a"),"icon":"shield2"},
"Кровожадность":{"cost":1,"lifesteal":1,"bleed":3,"desc":"3 кровотечения. Вампиризм +1.","arch":"blood","rarity":"common","color":Color("e8a03a"),"icon":"heart"},
"Отрава":{"cost":1,"attack_poison":1,"poison":3,"desc":"3 яда. Каждая атака +1 яд до конца боя.","arch":"poison","rarity":"common","color":Color("e8a03a"),"icon":"poison"},
"Укрепление силы":{"cost":1,"strength":2,"block":5,"desc":"5 блока. Сила +2 до конца боя.","arch":"strength","rarity":"common","color":Color("e8a03a"),"icon":"rage"},
"Прилив":{"cost":2,"energy_per_turn":1,"draw":1,"desc":"Энергия +1 каждый ход. Добор 1.","rarity":"common","color":Color("e8a03a"),"icon":"bolt"},
"Стальная воля":{"cost":1,"battle_max_hp":6,"block":4,"desc":"+6 макс. HP в бою и 4 блока.","arch":"guard","rarity":"common","color":Color("e8a03a"),"icon":"heart"},
"Ученик клинка":{"cost":2,"strength":2,"hits":2,"dmg":3,"desc":"2 удара по 3 урона. Сила +2.","arch":"strength","rarity":"common","color":Color("e8a03a"),"icon":"rage"},
"Несокрушимость":{"cost":2,"stone":4,"retain_block":true,"desc":"+4 блока каждый ход; блок не сгорает.","arch":"guard","rarity":"rare","color":Color("5aa8ff"),"icon":"shield2"},
"Берсерк":{"cost":2,"desc":"+4 силы, −3 HP/ход.","strength":4,"hp_drain":3,"rarity":"rare","color":Color("5aa8ff"),"icon":"rage"},
"Регенерация":{"cost":2,"desc":"+3 HP/ход.","regen":3,"rarity":"rare","color":Color("5aa8ff"),"icon":"heart"},
"Ядовитый клинок+":{"cost":2,"desc":"Атаки +3 яда.","attack_poison":3,"rarity":"rare","color":Color("5aa8ff"),"icon":"poison"},
"Ледяная аура":{"cost":2,"desc":"20% шанс заморозить обычную цель на 1 ход; на босса действует как ослабление","freeze_chance":0.2,"rarity":"rare","color":Color("5aa8ff"),"icon":"ice"},
"Огненная аура":{"cost":2,"desc":"Атаки +3 поджога.","attack_burn":3,"rarity":"rare","color":Color("5aa8ff"),"icon":"flame"},
"Мастер клинка":{"cost":2,"desc":"+3 силы и +1 урона.","strength":3,"flat_dmg":1,"rarity":"rare","color":Color("5aa8ff"),"icon":"rage"},
"Кровавый пакт":{"cost":1,"desc":"Атаки +5, −1 HP.","blood_pact":5,"rarity":"rare","color":Color("5aa8ff"),"icon":"heart"},
"Демоническая форма":{"cost":3,"desc":"+8 силы, −2 HP/ход.","strength":8,"hp_drain":2,"rarity":"epic","color":Color("c45adf"),"icon":"rage"},
"Ангельская защита":{"cost":3,"desc":"+8 блока/ход.","stone":8,"rarity":"epic","color":Color("c45adf"),"icon":"shield2"},
"Вампиризм":{"cost":3,"desc":"Атаки лечат 3 HP.","lifesteal":3,"rarity":"epic","color":Color("c45adf"),"icon":"heart"},
"Божественная сила":{"cost":3,"desc":"+6 силы.","strength":6,"rarity":"epic","color":Color("c45adf"),"icon":"rage"},
"Барьер душ":{"cost":3,"desc":"+4 блока и +3 HP/ход.","stone":4,"regen":3,"rarity":"epic","color":Color("c45adf"),"icon":"shield2"},
"Божественность":{"cost":5,"desc":"+10 силы и +10 блока/ход.","strength":10,"stone":10,"rarity":"legendary","color":Color("ffa030"),"icon":"rage"},
"Абсолютная мощь":{"cost":4,"desc":"Двойной урон атак.","double_dmg":true,"rarity":"legendary","color":Color("ffa030"),"icon":"sword"},
"Владыка":{"cost":4,"desc":"+1 энергии и +3 силы/ход.","energy_per_turn":1,"strength":3,"rarity":"legendary","color":Color("ffa030"),"icon":"bolt"},
"Взгляд":{"cost":0,"draw":1,"vuln":1,"desc":"Добор 1. Уязвимость цели 1 х.","rarity":"common","color":Color("7ac74f"),"icon":"sword"},
"Смекалка":{"cost":1,"draw":3,"discard":1,"desc":"Добор 3, затем сбрось 1.","arch":"discard","rarity":"common","color":Color("7ac74f"),"icon":"sword"},
"Дар":{"cost":0,"desc":"Сжигается. +1 энергии и добор 1.","energy_gain":1,"draw":1,"exhaust":true,"rarity":"common","color":Color("7ac74f"),"icon":"bolt"},
"Хитрость":{"cost":0,"draw":2,"discard":1,"exhaust":true,"desc":"Добор 2, затем сбрось 1. Сжигается.","arch":"discard","rarity":"common","color":Color("7ac74f"),"icon":"bolt"},
"Сосредоточение":{"cost":2,"draw":3,"block":6,"desc":"Добор 3 и 6 блока.","arch":"guard","rarity":"common","color":Color("7ac74f"),"icon":"sword"},
"Мудрость":{"cost":1,"desc":"Сжигается. +1 энергии и добор 2.","energy_gain":1,"draw":2,"exhaust":true,"rarity":"rare","color":Color("5aa8ff"),"icon":"bolt"},
"Озарение":{"cost":1,"desc":"Добор 3, сброс 1.","draw":3,"discard":1,"rarity":"rare","color":Color("5aa8ff"),"icon":"sword"},
"Талант":{"cost":0,"desc":"Сжигается. +2 энергии.","energy_gain":2,"exhaust":true,"rarity":"rare","color":Color("5aa8ff"),"icon":"bolt"},
"Изучение":{"cost":0,"desc":"Добор 2. Сброс 1.","draw":2,"discard":1,"rarity":"rare","color":Color("5aa8ff"),"icon":"sword"},
"Проклятие боли":{"cost":0,"desc":"−1 HP/ход.","curse":true,"curse_hp_per_turn":1,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие слабости":{"cost":0,"desc":"−1 силы/ход.","curse":true,"curse_str_per_turn":1,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие тьмы":{"cost":0,"desc":"−1 энергии/ход.","curse":true,"curse_energy_per_turn":1,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие крови":{"cost":0,"desc":"−2 HP при доборе.","curse":true,"draw_damage":2,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие хаоса":{"cost":0,"desc":"Случайный негатив при доборе.","curse":true,"chaos":true,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие жажды":{"cost":0,"desc":"−2 HP в начале каждого хода.","curse":true,"curse_hp_per_turn":2,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие ржавчины":{"cost":0,"desc":"−2 силы в начале каждого хода.","curse":true,"curse_str_per_turn":2,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие истощения":{"cost":0,"desc":"−2 энергии каждый ход.","curse":true,"curse_energy_per_turn":2,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие клейма":{"cost":0,"desc":"−3 HP при доборе.","curse":true,"draw_damage":3,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие шепота":{"cost":0,"desc":"Случайный негатив при доборе.","curse":true,"chaos":true,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие расплаты":{"cost":0,"desc":"−1 HP и −1 энергия в начале хода.","curse":true,"curse_hp_per_turn":1,"curse_energy_per_turn":1,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие забвения":{"cost":0,"desc":"−1 силы и −1 HP при доборе.","curse":true,"curse_str_per_turn":1,"draw_damage":1,"rarity":"common","color":Color("4a0a1a"),"icon":"poison"},
"Проклятие пепла":{"cost":0,"desc":"−1 HP и −1 энергия в начале хода.","curse":true,"curse_hp_per_turn":1,"curse_energy_per_turn":1,"rarity":"common","color":Color("3a1c17"),"icon":"flame"},
"Проклятие цепей":{"cost":0,"desc":"−1 сила и −1 HP в начале хода.","curse":true,"curse_str_per_turn":1,"curse_hp_per_turn":1,"rarity":"common","color":Color("2b2535"),"icon":"shield2"},
"Проклятие пустоты":{"cost":0,"desc":"−2 энергии в начале хода.","curse":true,"curse_energy_per_turn":2,"rarity":"common","color":Color("17172e"),"icon":"vortex"},
"Проклятие эха":{"cost":0,"desc":"−2 HP при доборе и случайный негативный эффект.","curse":true,"draw_damage":2,"chaos":true,"rarity":"common","color":Color("302039"),"icon":"poison"},
# --- 20 новых карт массового урона (multi: урон всем врагам) ---
"Землетрясение":{"cost":2,"desc":"6 урона всем","dmg":6,"multi":true,"rarity":"common","color":Color("9a8a6a"),"icon":"shield2"},
"Снежная буря":{"cost":2,"desc":"5 урона всем; 15% шанс заморозить обычную цель на 1 ход, босса ослабляет","dmg":5,"multi":true,"stun":0.15,"rarity":"common","color":Color("8fd8ff"),"icon":"ice"},
"Град клинков":{"cost":2,"dmg":4,"multi":true,"bleed":2,"desc":"4 урона и 2 кровотечения всем.","arch":"blood","rarity":"common","color":Color("c8d0e0"),"icon":"double"},
"Цепная молния":{"cost":1,"desc":"5 урона всем","dmg":5,"multi":true,"rarity":"common","color":Color("f2e14a"),"icon":"bolt"},
"Кольцо огня":{"cost":2,"desc":"7 урона всем","dmg":7,"multi":true,"rarity":"common","color":Color("ff8c3a"),"icon":"flame"},
"Взрывная волна":{"cost":2,"desc":"6 урона всем, ломает блок","dmg":6,"multi":true,"breaks_block":true,"rarity":"common","color":Color("ffa050"),"icon":"vortex"},
"Чумной туман":{"cost":1,"desc":"3 урона всем и 3 яда","dmg":3,"poison":3,"multi":true,"rarity":"common","color":Color("7ac74f"),"icon":"poison"},
"Ледяное эхо":{"cost":1,"dmg":3,"chill":2,"multi":true,"stun":0.25,"desc":"3 урона всем и Иней 2 всем (+25% любого урона). Шанс заморозки 25%.","arch":"ice","rarity":"common","color":Color("aef2ff"),"icon":"ice"},
"Шквал стрел":{"cost":1,"desc":"3 урона всем","dmg":3,"multi":true,"rarity":"common","color":Color("d8c8a0"),"icon":"pierce"},
"Песчаный вихрь":{"cost":1,"dmg":3,"multi":true,"weaken_dmg":2,"desc":"3 урона всем, враги слабее на 2.","rarity":"common","color":Color("d8b878"),"icon":"vortex"},
"Огненный шторм":{"cost":2,"desc":"10 урона всем и 4 поджога всем.","dmg":10,"burn":4,"multi":true,"rarity":"rare","color":Color("ff6a2a"),"icon":"flame"},
"Морозный взрыв":{"cost":2,"desc":"9 урона всем; 25% шанс заморозить обычную цель на 1 ход, босса ослабляет","dmg":9,"stun":0.25,"multi":true,"rarity":"rare","color":Color("6fd8ff"),"icon":"ice"},
"Грозовой фронт":{"cost":3,"desc":"11 урона всем","dmg":11,"multi":true,"rarity":"rare","color":Color("ffd84a"),"icon":"bolt"},
"Кислотный дождь":{"cost":2,"desc":"8 урона всем и 4 яда","dmg":8,"poison":4,"multi":true,"rarity":"rare","color":Color("9adf4f"),"icon":"poison"},
"Камнепад":{"cost":3,"desc":"12 урона всем","dmg":12,"multi":true,"rarity":"rare","color":Color("8a8a9a"),"icon":"meteor"},
"Клинковая метель":{"cost":3,"desc":"10 урона всем","dmg":10,"multi":true,"rarity":"rare","color":Color("c85adf"),"icon":"vortex"},
"Стихия хаоса":{"cost":4,"desc":"18 урона всем","dmg":18,"multi":true,"rarity":"epic","color":Color("c45adf"),"icon":"vortex"},
"Метеоритный дождь":{"cost":4,"desc":"20 урона всем","dmg":20,"multi":true,"rarity":"epic","color":Color("ff5a2a"),"icon":"meteor"},
"Пепельный шквал":{"cost":3,"desc":"15 урона всем","dmg":15,"multi":true,"rarity":"epic","color":Color("b09080"),"icon":"flame"},
"Разлом мира":{"cost":4,"desc":"25 урона всем","dmg":25,"multi":true,"rarity":"legendary","color":Color("ffa030"),"icon":"meteor"},

"Когти ночи":{"cost":1,"desc":"6 урона и 3 яда. Карта Наследия ночи.","dmg":6,"poison":3,"rarity":"rare","color":Color("7854a8"),"icon":"poison"},
"Лесной залп":{"cost":1,"dmg":4,"poison":2,"multi":true,"desc":"4 урона и 2 яда всем врагам.","arch":"poison","rarity":"rare","color":Color("4d9b6b"),"icon":"pierce"},
"Удар когтями":{"cost":1,"dmg":5,"bleed":3,"desc":"5 урона и 3 кровотечения.","arch":"blood","rarity":"common","color":Color("bb633e"),"icon":"dagger"},
"Горный заслон":{"cost":1,"desc":"8 блока и 2 шипа. Карта Наследия гор.","block":8,"thorns":2,"rarity":"rare","color":Color("9a9588"),"icon":"shield2"},
"Пламя дракона":{"cost":1,"desc":"8 урона и 5 поджога. Карта Наследия драконов.","dmg":8,"burn":5,"rarity":"rare","color":Color("df7437"),"icon":"flame"},
"Стойкость крови":{"cost":1,"desc":"6 блока и +4 HP. Карта человеческого наследия.","block":6,"heal":4,"rarity":"common","color":Color("b95055"),"icon":"heart"},
"Страж рубежа":{"cost":1,"desc":"9 блока и 3 шипа. Карта Крови людей.","block":9,"thorns":3,"rarity":"rare","color":Color("b95055"),"icon":"shield2"},
"Солдатский выпад":{"cost":1,"desc":"8 урона и 3 блока. Карта Крови людей.","dmg":8,"block":3,"rarity":"common","color":Color("b95055"),"icon":"sword"},
"Верность караула":{"cost":1,"desc":"5 блока и 5 лечения. Карта Крови людей.","block":5,"heal":5,"rarity":"rare","color":Color("b95055"),"icon":"heart"},
"Последний приказ":{"cost":2,"desc":"14 урона, игнорирует блок. Карта Крови людей.","dmg":14,"pierce":true,"rarity":"epic","color":Color("b95055"),"icon":"sword"},
"Стрела ядовитых листьев":{"cost":1,"desc":"6 урона и 4 яда. Карта Наследия эльфов.","dmg":6,"poison":4,"rarity":"rare","color":Color("4d9b6b"),"icon":"poison"},
"Шаг между ветвей":{"cost":0,"desc":"4 урона и добор 2. Карта Наследия эльфов.","dmg":4,"draw":2,"rarity":"common","color":Color("4d9b6b"),"icon":"pierce"},
"Зелёный заслон":{"cost":1,"desc":"8 блока и 2 HP/ход в этом бою. Карта Наследия эльфов.","block":8,"regen":2,"rarity":"rare","color":Color("4d9b6b"),"icon":"heart"},
"Корни-ловушка":{"cost":1,"desc":"5 урона и уязвимость 2. Карта Наследия эльфов.","dmg":5,"vuln":2,"rarity":"rare","color":Color("4d9b6b"),"icon":"vortex"},
"Охотничий обет":{"cost":2,"desc":"10 урона и добор 1. Карта Наследия эльфов.","dmg":10,"draw":1,"rarity":"epic","color":Color("4d9b6b"),"icon":"pierce"},
"Пир кровавой луны":{"cost":1,"desc":"7 урона и лечение 5. Карта Наследия ночи.","dmg":7,"heal":5,"rarity":"rare","color":Color("7854a8"),"icon":"heart"},
"Шёпот могилы":{"cost":1,"desc":"6 блока и 2 вампиризма в этом бою. Карта Наследия ночи.","block":6,"lifesteal":2,"rarity":"rare","color":Color("7854a8"),"icon":"poison"},
"Кровавая жатва":{"cost":2,"desc":"10 урона и 3 кровотечения. Карта Наследия ночи.","dmg":10,"bleed":3,"rarity":"epic","color":Color("7854a8"),"icon":"dagger"},
"Тень бессмертия":{"cost":2,"desc":"8 лечения и 5 блока. Карта Наследия ночи.","heal":8,"block":5,"rarity":"rare","color":Color("7854a8"),"icon":"heart"},
"Голодный клинок":{"cost":1,"desc":"8 урона и 2 лечения за атаку. Карта Наследия ночи.","dmg":8,"lifesteal":2,"rarity":"rare","color":Color("7854a8"),"icon":"dagger"},
"Рёв орды":{"cost":1,"desc":"9 урона и +2 силы в этом бою. Карта Наследия орды.","dmg":9,"strength":2,"rarity":"rare","color":Color("bb633e"),"icon":"rage"},
"Крушитель костей":{"cost":2,"dmg":12,"breaks_block":true,"desc":"12 урона, ломает блок врага.","arch":"strength","rarity":"rare","color":Color("bb633e"),"icon":"hammer"},
"Боевой натиск":{"cost":1,"desc":"Два удара по 5 урона. Карта Наследия орды.","dmg":5,"hits":2,"rarity":"common","color":Color("bb633e"),"icon":"double"},
"Бешеный разгон":{"cost":2,"desc":"10 урона и +3 силы в этом бою. Карта Наследия орды.","dmg":10,"strength":3,"rarity":"epic","color":Color("bb633e"),"icon":"rage"},
"Грубая стойка":{"cost":1,"block":9,"dmg_from_block":0.3,"dmg":0,"desc":"9 блока, удар на 30% от блока.","arch":"guard","rarity":"rare","color":Color("bb633e"),"icon":"shield2"},
"Каменный отклик":{"cost":1,"desc":"9 блока и 3 блока/ход в этом бою. Карта Наследия гор.","block":9,"stone":3,"rarity":"rare","color":Color("9a9588"),"icon":"shield2"},
"Горный обвал":{"cost":2,"desc":"14 урона всем врагам. Карта Наследия гор.","dmg":14,"multi":true,"rarity":"epic","color":Color("9a9588"),"icon":"meteor"},
"Скальный панцирь":{"cost":1,"desc":"10 блока и 2 шипа. Карта Наследия гор.","block":10,"thorns":2,"rarity":"rare","color":Color("9a9588"),"icon":"shield2"},
"Резонанс руды":{"cost":1,"desc":"7 урона и добор 1. Карта Наследия гор.","dmg":7,"draw":1,"rarity":"common","color":Color("9a9588"),"icon":"meteor"},
"Несокрушимый уступ":{"cost":2,"block":16,"block_next":6,"desc":"16 блока и 6 блока в начале след. хода.","arch":"guard","rarity":"epic","color":Color("9a9588"),"icon":"shield2"},
"Чешуя пламени":{"cost":1,"desc":"7 урона и 5 поджога. Карта Наследия драконов.","dmg":7,"burn":5,"rarity":"rare","color":Color("df7437"),"icon":"flame"},
"Крылья катастрофы":{"cost":2,"desc":"12 урона всем врагам. Карта Наследия драконов.","dmg":12,"multi":true,"rarity":"epic","color":Color("df7437"),"icon":"flame"},
"Сердце дракона":{"cost":2,"desc":"8 лечения и +3 силы в этом бою. Карта Наследия драконов.","heal":8,"strength":3,"rarity":"epic","color":Color("df7437"),"icon":"heart"},
"Пепельный вздох":{"cost":1,"desc":"5 урона и 4 поджога всем врагам. Карта Наследия драконов.","dmg":5,"burn":4,"multi":true,"rarity":"rare","color":Color("df7437"),"icon":"flame"},
"Драконья чешуя":{"cost":1,"block":8,"burn":3,"thorns":1,"desc":"8 блока, 1 шип и 3 поджога врагу.","arch":"fire","rarity":"rare","color":Color("df7437"),"icon":"shield2"},
"Клыки хищника":{"cost":1,"desc":"8 урона и 2 кровотечения. Карта Наследия монстров.","dmg":8,"bleed":2,"rarity":"rare","color":Color("bb633e"),"icon":"dagger"},
"Живучая плоть":{"cost":1,"desc":"7 лечения и 4 блока. Карта Наследия монстров.","heal":7,"block":4,"rarity":"common","color":Color("bb633e"),"icon":"heart"},
"Рывок чудовища":{"cost":1,"desc":"Два удара по 6 урона. Карта Наследия монстров.","dmg":6,"hits":2,"rarity":"rare","color":Color("bb633e"),"icon":"double"},
"Рёв из глубин":{"cost":2,"desc":"11 урона и 2 яда. Карта Наследия монстров.","dmg":11,"poison":2,"rarity":"epic","color":Color("bb633e"),"icon":"poison"},
"Звериная ярость":{"cost":2,"desc":"+4 силы и 4 шипа в этом бою. Карта Наследия монстров.","strength":4,"thorns":4,"rarity":"epic","color":Color("bb633e"),"icon":"rage"},
# --- V80: АРХЕТИПЫ. Каждая карта помечена "arch" — награды чаще предлагают карты того архетипа, который ты уже собираешь.
# Пламя и масло
"Кувшин масла":{"cost":0,"desc":"3 урона и 3 масла. Масло: каждый тик поджога сильнее на 3.","dmg":3,"oil":3,"arch":"fire","rarity":"common","color":Color("d8b25a"),"icon":"flame"},
"Запальный болт":{"cost":1,"desc":"6 урона и 6 поджога.","dmg":6,"burn":6,"arch":"fire","rarity":"common","color":Color("ff8a3d"),"icon":"flame"},
"Масляный разлив":{"cost":1,"desc":"3 масла и 4 поджога всем врагам.","oil":3,"burn":4,"multi":true,"arch":"fire","rarity":"rare","color":Color("d8b25a"),"icon":"flame"},
"Вспышка":{"cost":1,"desc":"Подрыв: мгновенно наносит ×2 урона тика поджога цели (поджог + масло). Половина поджога остаётся.","ignite_burst":2.0,"arch":"fire","rarity":"rare","color":Color("ffb347"),"icon":"meteor"},
"Раздуть пламя":{"cost":0,"desc":"Поджог цели +2, затем ×2.","burn":2,"burn_mult":2,"arch":"fire","rarity":"rare","color":Color("ff6a2a"),"icon":"flame"},
"Пылающая душа":{"cost":1,"desc":"Сила боя: каждый тик поджога +3 урона. Атаки накладывают +2 поджога.","oil_aura":3,"attack_burn":2,"arch":"fire","rarity":"epic","color":Color("ff6a2a"),"icon":"flame"},
"Огненный котёл":{"cost":2,"desc":"Подрыв всех врагов: ×2 урона тика поджога (поджог + масло), поджог остаётся.","ignite_burst":2.0,"keep_burn":true,"multi":true,"arch":"fire","rarity":"legendary","color":Color("ffa030"),"icon":"meteor"},
# Яды
"Ядовитая игла":{"cost":0,"desc":"2 урона и 3 яда.","dmg":2,"poison":3,"arch":"poison","rarity":"common","color":Color("7ac74f"),"icon":"poison"},
"Гнилостный туман":{"cost":1,"desc":"4 яда всем врагам.","poison":4,"multi":true,"arch":"poison","rarity":"common","color":Color("7ac74f"),"icon":"poison"},
"Катализатор":{"cost":1,"desc":"Яд цели ×2.","poison_mult":2,"arch":"poison","rarity":"rare","color":Color("9adf4f"),"icon":"poison"},
"Нарыв":{"cost":1,"desc":"Яд цели срабатывает сразу ещё 2 раза.","poison_tick":2,"arch":"poison","rarity":"rare","color":Color("9adf4f"),"icon":"poison"},
"Эпидемия":{"cost":2,"desc":"Самый сильный яд на поле получают все враги.","poison_spread":1,"arch":"poison","rarity":"rare","color":Color("6fcf4a"),"icon":"vortex"},
"Ядовитая железа":{"cost":2,"desc":"Сила боя: каждый тик яда +2 урона, атаки +2 яда.","venom_aura":2,"poison_on_attack_bonus":2,"arch":"poison","rarity":"epic","color":Color("6fcf4a"),"icon":"poison"},
"Чумная пандемия":{"cost":3,"desc":"8 яда всем, затем яд ×2.","poison":8,"poison_mult":2,"multi":true,"arch":"poison","rarity":"legendary","color":Color("ffa030"),"icon":"poison"},
# Страж
"Таран щитом":{"cost":1,"desc":"Урон, равный твоему блоку.","dmg":0,"dmg_from_block":1.0,"arch":"guard","rarity":"common","color":Color("63b9ff"),"icon":"shield"},
"Стена клинков":{"cost":1,"desc":"8 блока и 3 урона + половина блока.","block":8,"dmg":3,"dmg_from_block":0.5,"arch":"guard","rarity":"common","color":Color("63b9ff"),"icon":"shield2"},
"Бастион":{"cost":2,"desc":"12 блока. До конца боя блок не сгорает между ходами.","block":12,"retain_block":true,"arch":"guard","rarity":"rare","color":Color("4f9fd8"),"icon":"shield2"},
"Удвоение брони":{"cost":2,"desc":"Блок ×2.","block_mult":2,"arch":"guard","rarity":"epic","color":Color("4f9fd8"),"icon":"shield2"},
"Клятва стража":{"cost":1,"desc":"6 блока. Сила боя: каждая защитная карта даёт ещё +3 блока.","block":6,"guard_echo":3,"arch":"guard","rarity":"rare","color":Color("63b9ff"),"icon":"shield"},
"Сокрушающий бастион":{"cost":3,"desc":"20 блока, затем удар уроном ×1.5 от блока.","block":20,"dmg":0,"dmg_from_block":1.5,"arch":"guard","rarity":"legendary","color":Color("ffa030"),"icon":"shield2"},
# Скверна (проклятия, демон)
"Клеймо Бездны":{"cost":1,"desc":"5 урона, +3 за каждое проклятие в колоде.","dmg":5,"dmg_per_curse":3,"arch":"curse","rarity":"common","color":Color("b44ad8"),"icon":"dagger"},
"Тёмный договор":{"cost":0,"desc":"Добор 2. Навсегда добавляет 1 проклятие в колоду (пока его не снимут у костра или в лавке).","add_curse":1,"draw":2,"arch":"curse","rarity":"common","color":Color("7a2a9a"),"icon":"poison"},
"Пир скверны":{"cost":1,"desc":"Сожги все проклятия в руке: +4 HP и +1 сила за каждое.","consume_curses":true,"heal_per_eaten":4,"strength_per_eaten":1,"arch":"curse","rarity":"rare","color":Color("b44ad8"),"icon":"heart"},
"Покров тьмы":{"cost":1,"desc":"4 блока, +2 за каждое проклятие.","block":4,"block_per_curse":2,"arch":"curse","rarity":"rare","color":Color("7a2a9a"),"icon":"shield2"},
"Жатва проклятых":{"cost":2,"desc":"+1 энергия за каждые 2 проклятия (до 4) и +1 сила за каждое.","energy_per_curse":1,"curses_per_energy":2,"strength_per_curse":1,"arch":"curse","rarity":"epic","color":Color("b44ad8"),"icon":"rage"},
"Пасть Бездны":{"cost":3,"desc":"10 урона всем, +4 за каждое проклятие.","dmg":10,"dmg_per_curse":4,"multi":true,"arch":"curse","rarity":"legendary","color":Color("ffa030"),"icon":"vortex"},
# Пепел (сожжение)
"Ритуал пепла":{"cost":0,"desc":"Сожги 1 карту из руки. +1 энергия, добор 1.","burn_from_hand":1,"energy_gain":1,"draw":1,"arch":"burn","rarity":"common","color":Color("ffb347"),"icon":"flame"},
"Пепельный клинок":{"cost":1,"desc":"6 урона, +3 за каждую карту, сожжённую в этом бою.","dmg":6,"dmg_per_burned":3,"arch":"burn","rarity":"common","color":Color("ffb347"),"icon":"sword"},
"Восставший из пепла":{"cost":1,"desc":"Сжигается. Верни 1 сожжённую карту в руку, она стоит 0.","return_burned":1,"returned_free":true,"exhaust":true,"no_return":true,"arch":"burn","rarity":"rare","color":Color("ffd88a"),"icon":"heart"},
"Погребальный костёр":{"cost":1,"desc":"Сожги 2 верхние карты колоды. 4 блока за каждую сожжённую в бою.","burn_top_deck":2,"block":0,"block_per_burned":4,"arch":"burn","rarity":"rare","color":Color("ffb347"),"icon":"shield2"},
"Тлеющая искра":{"cost":0,"desc":"3 урона. Сжигается. Когда сгорает — 4 урона всем.","dmg":3,"exhaust":true,"on_burn_dmg":4,"arch":"burn","rarity":"common","color":Color("ffb347"),"icon":"flame"},
"Пепельная броня":{"cost":2,"desc":"Сила боя: каждое сожжение даёт 4 блока и 3 урона всем.","ash_block":4,"ash_dmg":3,"arch":"burn","rarity":"epic","color":Color("ffb347"),"icon":"shield2"},
"Феникс":{"cost":2,"desc":"Сжигается. Верни 2 сожжённые карты в руку. Добор 1.","return_burned":2,"draw":1,"exhaust":true,"no_return":true,"arch":"burn","rarity":"legendary","color":Color("ffa030"),"icon":"flame"},
# Отголоски (сброс)
"Ловкость рук":{"cost":0,"desc":"Добор 2, затем сбрось 1.","draw":2,"discard":1,"arch":"discard","rarity":"common","color":Color("9fc8e8"),"icon":"sword"},
"Отголосок клинка":{"cost":1,"desc":"5 урона. Отголосок: если сбросить — 6 урона случайному врагу.","dmg":5,"on_discard_dmg":6,"arch":"discard","rarity":"common","color":Color("9fc8e8"),"icon":"dagger"},
"Отголосок теней":{"cost":1,"desc":"5 блока. Отголосок: если сбросить — +1 энергия и добор 1.","block":5,"on_discard_energy":1,"on_discard_draw":1,"arch":"discard","rarity":"rare","color":Color("9fc8e8"),"icon":"shield"},
"Шквал ножей":{"cost":1,"desc":"4 урона, +4 за каждую сброшенную в этот ход карту.","dmg":4,"dmg_per_discard":4,"arch":"discard","rarity":"rare","color":Color("9fc8e8"),"icon":"double"},
"Перетасовка":{"cost":1,"desc":"Сбрось 2 случайные карты, добор 3.","discard_random":2,"draw":3,"arch":"discard","rarity":"common","color":Color("9fc8e8"),"icon":"vortex"},
"Возврат из сброса":{"cost":1,"desc":"Возьми 2 случайные карты из сброса в руку.","draw_from_discard":2,"arch":"discard","rarity":"rare","color":Color("cfe8ff"),"icon":"sword"},
"Мастер отголосков":{"cost":2,"desc":"Сила боя: каждый сброс даёт 3 блока и 4 урона врагу.","discard_block":3,"discard_dmg":4,"arch":"discard","rarity":"epic","color":Color("9fc8e8"),"icon":"vortex"},
"Новая колода":{"cost":1,"desc":"Сброс сразу перемешивается в колоду. Добор 2.","shuffle_discard_now":true,"draw":2,"arch":"discard","rarity":"rare","color":Color("cfe8ff"),"icon":"vortex"},
"Отражённый ураган":{"cost":3,"desc":"Сбрось всю руку (до 6): 6 урона всем за каждую карту.","discard_random":6,"dmg":0,"dmg_per_discard":6,"multi":true,"arch":"discard","rarity":"legendary","color":Color("ffa030"),"icon":"vortex"},
# V81: новые карты групп «Кровь», «Лёд», «Сила и комбо»
"Кровавый надрез":{"cost":1,"dmg":4,"bleed":4,"desc":"4 урона и 4 кровотечения.","arch":"blood","rarity":"common","color":Color("b8304a"),"icon":"dagger"},
"Багровый ритуал":{"cost":1,"bleed_mult":2,"exhaust":true,"desc":"Удваивает кровотечение цели. Сжигается.","arch":"blood","rarity":"rare","color":Color("b8304a"),"icon":"heart"},
"Жажда крови":{"cost":1,"dmg":3,"bleed":2,"heal_per_bleeding":3,"desc":"3 урона, 2 кровотечения. +3 HP за каждого кровоточащего врага.","arch":"blood","rarity":"rare","color":Color("b8304a"),"icon":"heart"},
"Последняя капля":{"cost":2,"dmg":6,"dmg_per_missing_hp":2,"desc":"6 урона +2 за каждые 5 недостающих HP.","arch":"blood","rarity":"rare","color":Color("b8304a"),"icon":"sword"},
"Кровавый фонтан":{"cost":2,"bleed_burst":2,"multi":true,"exhaust":true,"desc":"Каждый враг получает урон: 2 × его кровотечение. Сжигается.","arch":"blood","rarity":"rare","color":Color("b8304a"),"icon":"vortex"},
"Цена силы":{"cost":0,"self_damage":4,"strength":2,"desc":"Потеряй 4 HP. Сила +2.","arch":"blood","rarity":"rare","color":Color("b8304a"),"icon":"rage"},
"Ледяная стрела":{"cost":1,"dmg":5,"chill":2,"stun":0.35,"desc":"5 урона и Иней 2 (цель получает +25% любого урона). Шанс заморозки 35%.","arch":"ice","rarity":"common","color":Color("7cc8f0"),"icon":"ice"},
"Раскол":{"cost":1,"dmg":4,"shatter":10,"desc":"4 урона. Если цель заморожена или в Инее: ещё 10 урона.","arch":"ice","rarity":"rare","color":Color("7cc8f0"),"icon":"ice"},
"Ледяной панцирь":{"cost":1,"block":6,"block_per_frozen":5,"desc":"6 блока +5 за каждого врага в Инее или заморозке.","arch":"ice","rarity":"common","color":Color("7cc8f0"),"icon":"shield"},
"Вьюга":{"cost":2,"dmg":5,"multi":true,"freeze_all":true,"exhaust":true,"desc":"5 урона всем и заморозка всех (каждый получает Иней 2). Сжигается.","arch":"ice","rarity":"rare","color":Color("7cc8f0"),"icon":"vortex"},
"Иней на клинке":{"cost":1,"dmg":6,"chill":1,"dmg_vs_frozen":8,"desc":"6 урона, +8 по цели в Инее или заморозке. Накладывает Иней 1.","arch":"ice","rarity":"rare","color":Color("7cc8f0"),"icon":"pierce"},
"Морозная хрупкость":{"cost":0,"chill":2,"vuln":1,"draw":1,"desc":"Иней 2 и 1 уязвимость цели. Добор 1. Готовит врага под удар любой колоды.","arch":"ice","rarity":"common","color":Color("aef2ff"),"icon":"ice"},
"Термический шок":{"cost":1,"dmg":4,"chill":2,"chill_burn":4,"desc":"4 урона и Иней 2. Если цель уже была в Инее — ещё 4 поджога (лёд трескается от жара).","arch":"ice","rarity":"rare","color":Color("ff9ad0"),"icon":"ice"},
"Ледяной яд":{"cost":1,"chill":2,"poison":3,"chill_poison":3,"desc":"3 яда и Иней 2. Если цель уже была в Инее — ещё 3 яда (холод замедляет противоядие).","arch":"ice","rarity":"rare","color":Color("8ff0c8"),"icon":"ice"},
"Боевой клич":{"cost":1,"strength":1,"draw":1,"block":4,"desc":"Сила +1, добор 1, 4 блока.","arch":"strength","rarity":"common","color":Color("e07a38"),"icon":"rage"},
"Шквал ударов":{"cost":2,"dmg":2,"hits":4,"dmg_per_strength":1,"desc":"4 удара по 2 урона (+сила за удар).","arch":"strength","rarity":"rare","color":Color("e07a38"),"icon":"double"},
"Удар титана":{"cost":2,"dmg":8,"dmg_per_strength":3,"desc":"8 урона +3 за каждую единицу силы.","arch":"strength","rarity":"rare","color":Color("e07a38"),"icon":"hammer"},
"Закалка":{"cost":1,"strength":3,"exhaust":true,"desc":"Сила +3 до конца боя. Сжигается.","arch":"strength","rarity":"rare","color":Color("e07a38"),"icon":"rage"},
# V82: новые карты Крови, Скверны и Пепла
"Багровый обет":{"cost":1,"desc":"Сила боя: каждый раз, когда ты сам теряешь HP, +1 сила до конца боя.","pain_strength":1,"arch":"blood","rarity":"epic","color":Color("d23a52"),"icon":"rage"},
"Шрамы ярости":{"cost":1,"desc":"Сила боя: потеря своего HP даёт 3 блока и 2 урона всем врагам.","pain_block":3,"pain_dmg":2,"arch":"blood","rarity":"rare","color":Color("b8304a"),"icon":"shield2"},
"Кровопускание":{"cost":0,"desc":"Потеряй 2 HP. 4 кровотечения цели, добор 1.","self_damage":2,"bleed":4,"draw":1,"arch":"blood","rarity":"common","color":Color("b8304a"),"icon":"dagger"},
"Алая жертва":{"cost":1,"desc":"Потеряй 5 HP. 14 урона.","self_damage":5,"dmg":14,"arch":"blood","rarity":"common","color":Color("c03048"),"icon":"sword"},
"Сердце мученика":{"cost":1,"desc":"Блок 5, +1 за каждые 2 HP, которые ты сам потерял в этом бою.","block":5,"block_per_self_dmg":2,"arch":"blood","rarity":"rare","color":Color("b8304a"),"icon":"heart"},
"Река крови":{"cost":2,"desc":"Потеряй 6 HP. 8 урона всем и 3 кровотечения всем. Вампиризм +1.","self_damage":6,"dmg":8,"bleed":3,"multi":true,"lifesteal":1,"arch":"blood","rarity":"legendary","color":Color("e04058"),"icon":"vortex"},
"Голос проклятых":{"cost":1,"desc":"Сила боя: каждое проклятие, пришедшее в руку, даёт 4 блока и 3 урона всем.","curse_draw_block":4,"curse_draw_dmg":3,"arch":"curse","rarity":"epic","color":Color("9a3ac8"),"icon":"vortex"},
"Порченая кровь":{"cost":1,"desc":"3 урона и 2 яда за каждое проклятие в колоде.","dmg":3,"dmg_per_curse":2,"poison":2,"arch":"curse","rarity":"common","color":Color("7a2a9a"),"icon":"poison"},
"Чёрная клятва":{"cost":0,"desc":"+2 энергии. Навсегда добавляет 2 проклятия в колоду (пока их не снимут). Сжигается.","add_curse":2,"energy_gain":2,"exhaust":true,"arch":"curse","rarity":"rare","color":Color("7a2a9a"),"icon":"bolt"},
"Шёпот бездны":{"cost":1,"desc":"Добор 2. +2 блока за каждое проклятие в колоде.","draw":2,"block":0,"block_per_curse":2,"arch":"curse","rarity":"common","color":Color("8a3ab0"),"icon":"shield2"},
"Метка порчи":{"cost":1,"desc":"3 уязвимости цели и 3 яда. Навсегда добавляет 1 проклятие в колоду.","vuln":3,"poison":3,"add_curse":1,"arch":"curse","rarity":"rare","color":Color("9a3ac8"),"icon":"dagger"},
"Владыка скверны":{"cost":3,"desc":"+2 силы за каждое проклятие в колоде. Сжигается.","strength_per_curse":2,"exhaust":true,"arch":"curse","rarity":"legendary","color":Color("ffa030"),"icon":"rage"},
"Пламя жертвенника":{"cost":1,"desc":"Сила боя: каждое сожжение даёт +1 силу до конца боя.","ash_strength":1,"arch":"burn","rarity":"epic","color":Color("ff8c3a"),"icon":"flame"},
"Тлеющий щит":{"cost":1,"desc":"Сожги 1 карту из руки. 9 блока.","burn_from_hand":1,"block":9,"arch":"burn","rarity":"common","color":Color("ffb347"),"icon":"shield2"},
"Огненная жатва":{"cost":2,"desc":"Сила боя: каждое сожжение даёт 2 блока. Поджог 4 всем.","ash_block":2,"burn":4,"multi":true,"arch":"burn","rarity":"rare","color":Color("ff8c3a"),"icon":"flame"},
"Последний уголёк":{"cost":0,"desc":"Добор 2. Сжигается. Когда сгорает — +1 энергия.","draw":2,"exhaust":true,"on_burn_energy":1,"arch":"burn","rarity":"common","color":Color("ffd88a"),"icon":"bolt"},
"Пепельный вихрь":{"cost":1,"desc":"Сожги 2 верхние карты колоды. 3 урона всем, +2 за каждую сожжённую в бою.","burn_top_deck":2,"dmg":3,"dmg_per_burned":2,"multi":true,"arch":"burn","rarity":"rare","color":Color("ffb347"),"icon":"vortex"},
"Сердце вулкана":{"cost":3,"desc":"Сжигается. Сожги 3 карты из руки. 8 урона всем, +3 за каждую сожжённую в бою.","burn_from_hand":3,"dmg":8,"dmg_per_burned":3,"multi":true,"exhaust":true,"arch":"burn","rarity":"legendary","color":Color("ffa030"),"icon":"flame"},
	"Бросок кости": {"cost": 1, "roll": 6, "dmg": 2, "dmg_pip": 2, "arch": "dice", "rarity": "common", "color": Color("b57cff"), "icon": "vortex", "desc": "Брось d6. 2 урона +2 за очко."},
	"Щит удачи": {"cost": 1, "roll": 6, "block": 2, "block_pip": 2, "arch": "dice", "rarity": "common", "color": Color("7e7bd8"), "icon": "shield", "desc": "Брось d6. 2 блока +2 за очко."},
	"Костяной град": {"cost": 1, "roll": 6, "rolls": 2, "dmg": 1, "dmg_pip": 1, "arch": "dice", "rarity": "common", "color": Color("b57cff"), "icon": "double", "desc": "Брось 2 кости d6. 1 урона +1 за очко."},
	"Ставка": {"cost": 0, "roll": 6, "gold_pip": 3, "draw": 1, "exhaust": true, "arch": "dice", "rarity": "common", "color": Color("f2c53d"), "icon": "potion", "desc": "Брось d6. 3 монет за очко. Добор 1. Сжигается."},
	"Счастливый выпад": {"cost": 1, "roll": 20, "dmg": 3, "dmg_pip": 1, "on6_dmg": 10, "arch": "dice", "rarity": "common", "color": Color("d8b25a"), "icon": "sword", "desc": "Брось d20. 3 урона +1 за очко. Максимум на кубике: +10 урона."},
	"Двойной риск": {"cost": 2, "roll": 6, "rolls": 2, "dmg": 2, "dmg_pip": 2, "arch": "dice", "rarity": "rare", "color": Color("b57cff"), "icon": "vortex", "desc": "Брось 2 кости d6. 2 урона +2 за очко."},
	"Игра на опережение": {"cost": 1, "roll": 6, "block": 2, "block_pip": 2, "draw_if": 4, "draw_if_n": 2, "arch": "dice", "rarity": "rare", "color": Color("9b8cff"), "icon": "bolt", "desc": "Брось d6. 2 блока +2 за очко. 4+: добор 2."},
	"Кубок судьбы": {"cost": 2, "roll": 20, "heal": 2, "heal_pip": 1, "energy_if": 5, "arch": "dice", "rarity": "rare", "color": Color("c8a0ff"), "icon": "heart", "desc": "Брось d20. Лечение: 1 за очко. 17+: +1 энергии."},
	"Слепой случай": {"cost": 1, "roll": 6, "dmg": 2, "poison_pip": 2, "arch": "dice", "rarity": "rare", "color": Color("6fcf4a"), "icon": "poison", "desc": "Брось d6. 2 урона. 2 яда за очко."},
	"Удар по очкам": {"cost": 2, "dmg": 4, "dmg_per_last_roll": 3, "arch": "dice", "rarity": "rare", "color": Color("e85b4f"), "icon": "hammer", "desc": "Брось d6. 4 урона. 4 урона +3 за очко последнего броска."},
	"Перетасовка судьбы": {"cost": 1, "roll": 6, "block": 3, "block_pip": 1, "reroll_gain": 1, "arch": "dice", "rarity": "rare", "color": Color("8fd0ff"), "icon": "weak", "desc": "Брось d6. 3 блока +1 за очко. +1 перебросок кости в этом бою."},
	"Шулерская рука": {"cost": 2, "roll": 6, "dmg": 4, "dmg_pip": 4, "force_star": true, "arch": "dice", "rarity": "epic", "color": Color("c85adf"), "icon": "dagger", "desc": "Брось d6. 4 урона +4 за очко. Шестёрка всегда «звёздная»."},
	"Всё или ничего": {"cost": 3, "roll": 6, "rolls": 3, "dmg": 3, "dmg_pip": 2, "multi": true, "arch": "dice", "rarity": "epic", "color": Color("ff5a2a"), "icon": "meteor", "desc": "Брось 3 кости d6. 3 урона всем врагам +2 за очко."},
	"Золотая кость": {"cost": 2, "roll": 100, "dmg": 3, "dmg_pip": 2, "gold_pip": 3, "jackpot_gold": 40, "arch": "dice", "rarity": "epic", "color": Color("f2c53d"), "icon": "vortex", "desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 3 урона +2 за очко. 3 монет за очко. 96–100: +40 монет."},
	"Кости Бездны": {"cost": 3, "roll": 100, "rolls": 2, "dmg": 4, "dmg_pip": 4, "jackpot_dmg": 50, "arch": "dice", "rarity": "legendary", "color": Color("ff3a6a"), "icon": "meteor", "desc": "Брось 2 кости d100. Очки — десятки выпавшего числа (1–10). 4 урона +4 за очко. 96–100: +50 урона."},
	"Пригоршня костей": {"cost": 1, "roll": 6, "rolls": 3, "dmg_pip": 1, "arch": "dice", "rarity": "common", "color": Color("b57cff"), "icon": "double", "desc": "Брось 3 кости d6. 1 урона за очко."},
	"Ставка втёмную": {"cost": 1, "roll": 6, "block": 3, "block_pip": 1, "weaken_dmg": 2, "arch": "dice", "rarity": "common", "color": Color("8a6adf"), "icon": "weak", "desc": "Брось d6. 3 блока +1 за очко. Урон врага −2."},
	"Меченая кость": {"cost": 1, "roll": 6, "dmg": 3, "dmg_pip": 1, "vuln": 2, "arch": "dice", "rarity": "common", "color": Color("c85adf"), "icon": "dagger", "desc": "Брось d6. 3 урона +1 за очко. Уязвимость 2."},
	"Удачный расклад": {"cost": 0, "roll": 6, "draw_if": 4, "draw_if_n": 2, "reroll_gain": 1, "exhaust": true, "arch": "dice", "rarity": "common", "color": Color("9b8cff"), "icon": "bolt", "desc": "Брось d6. 4+: добор 2. +1 перебросок кости в этом бою. Сжигается."},
	"Кураж игрока": {"cost": 1, "roll": 6, "dmg": 2, "dmg_pip": 1, "strength": 1, "arch": "dice", "rarity": "rare", "color": Color("ff9a5a"), "icon": "rage", "desc": "Брось d6. 2 урона +1 за очко. Сила +1."},
	"Шулерский кон": {"cost": 1, "roll": 6, "gold_pip": 2, "energy_if": 4, "draw": 1, "arch": "dice", "rarity": "rare", "color": Color("f2c53d"), "icon": "potion", "desc": "Брось d6. 2 монет за очко. 4+: +1 энергии. Добор 1."},
	"Костяная стена": {"cost": 2, "roll": 6, "rolls": 2, "block": 4, "block_pip": 1, "thorns": 2, "arch": "dice", "rarity": "rare", "color": Color("7e7bd8"), "icon": "shield2", "desc": "Брось 2 кости d6. 4 блока +1 за очко. Шипы +2."},
	"Кровь на костях": {"cost": 2, "roll": 20, "dmg": 3, "dmg_pip": 1, "lifesteal": 1, "arch": "dice", "rarity": "rare", "color": Color("d8405e"), "icon": "heart", "desc": "Брось d20. 3 урона +1 за очко. Вампиризм +1."},
	"Рука удачи": {"cost": 2, "roll": 6, "rolls": 2, "reroll_gain": 2, "block": 4, "block_pip": 1, "draw": 1, "arch": "dice", "rarity": "epic", "color": Color("c8a0ff"), "icon": "vortex", "desc": "Брось 2 кости d6. 4 блока +1 за очко. +2 перебросок кости в этом бою. Добор 1."},
	"Звёздный дождь": {"cost": 3, "roll": 6, "rolls": 3, "dmg": 2, "dmg_pip": 2, "multi": true, "force_star": true, "arch": "dice", "rarity": "epic", "color": Color("fff1a0"), "icon": "meteor", "desc": "Брось 3 кости d6. 2 урона всем врагам +2 за очко. Шестёрка всегда «звёздная»."},
	"Судьба в руках": {"cost": 2, "roll": 6, "rolls": 2, "dmg": 5, "dmg_pip": 3, "energy_if": 6, "double_bonus_dmg": 10, "reroll_gain": 1, "arch": "dice", "rarity": "legendary", "color": Color("ff5ad8"), "icon": "crown", "desc": "Брось 2 кости d6. 5 урона +3 за очко. Дубль: +10 урона. 6+: +1 энергии. +1 перебросок кости в этом бою."},
	"Звонкая монета": {"cost": 1, "dmg": 4, "gold_gain": 3, "arch": "gold", "rarity": "common", "color": Color("f2c53d"), "icon": "sword", "desc": "4 урона. +3 монет."},
	"Тяжёлый удар кошелём": {"cost": 1, "dmg": 3, "dmg_per_gold": 1, "arch": "gold", "rarity": "common", "color": Color("d8a83a"), "icon": "hammer", "desc": "3 урона. +1 урона за каждые 25 монет (до +8)."},
	"Монетный щит": {"cost": 1, "block": 4, "block_per_gold": 1, "arch": "gold", "rarity": "common", "color": Color("d8b25a"), "icon": "shield", "desc": "4 блока. +1 блока за каждые 25 монет (до +8)."},
	"Медный залог": {"cost": 0, "gold_gain": 8, "draw": 1, "exhaust": true, "arch": "gold", "rarity": "common", "color": Color("b87333"), "icon": "potion", "desc": "+8 монет. Добор 1. Сжигается."},
	"Взятка": {"cost": 1, "spend": 10, "block": 5, "block_per_spent": 1, "arch": "gold", "rarity": "common", "color": Color("c9a24a"), "icon": "shield2", "desc": "5 блока. Потрать до 10 монет. +1 блока за каждые 5 потраченных монет."},
	"Золотой удар": {"cost": 2, "dmg": 6, "dmg_per_gold": 2, "arch": "gold", "rarity": "rare", "color": Color("f2c53d"), "icon": "bolt", "desc": "6 урона. +2 урона за каждые 25 монет (до +16)."},
	"Процент": {"cost": 1, "interest": 10, "draw": 1, "exhaust": true, "arch": "gold", "rarity": "rare", "color": Color("e8c85a"), "icon": "potion", "desc": "Кошелёк +10% (не больше 15 монет). Добор 1. Сжигается."},
	"Расплата золотом": {"cost": 2, "spend": 30, "dmg": 4, "dmg_per_spent": 1, "arch": "gold", "rarity": "rare", "color": Color("e85b4f"), "icon": "meteor", "desc": "4 урона. Потрать до 30 монет. +1 урона за каждые 5 потраченных монет."},
	"Золотая жила": {"cost": 2, "gold_gain": 12, "block": 8, "arch": "gold", "rarity": "rare", "color": Color("d8a83a"), "icon": "shield2", "desc": "8 блока. +12 монет."},
	"Купеческая выручка": {"cost": 1, "heal": 4, "heal_per_gold": 1, "arch": "gold", "rarity": "rare", "color": Color("e8c85a"), "icon": "heart", "desc": "Лечение 4. +1 лечения за каждые 25 монет (до +8)."},
	"Король монет": {"cost": 2, "dmg": 8, "dmg_per_gold": 1, "multi": true, "arch": "gold", "rarity": "epic", "color": Color("f2c53d"), "icon": "vortex", "desc": "8 урона всем врагам. +1 урона за каждые 25 монет (до +8)."},
	"Золотой дождь": {"cost": 2, "gold_gain": 20, "dmg": 6, "multi": true, "arch": "gold", "rarity": "epic", "color": Color("ffd84a"), "icon": "meteor", "desc": "6 урона всем врагам. +20 монет."},
	"Алхимия золота": {"cost": 1, "gold_aura": 2, "exhaust": true, "arch": "gold", "rarity": "epic", "color": Color("ffe08a"), "icon": "potion", "desc": "До конца боя каждая сыгранная карта даёт +2 монет. Сжигается."},
	"Прикосновение Мидаса": {"cost": 3, "dmg": 14, "dmg_per_gold": 2, "gold_cap": 12, "strength": 2, "exhaust": true, "arch": "gold", "rarity": "legendary", "color": Color("fff0a0"), "icon": "hammer", "desc": "14 урона. +2 урона за каждые 25 монет (до +24). Сила +2. Сжигается."},
	"Мешочек серебра": {"cost": 1, "block": 3, "block_per_gold": 1, "gold_gain": 3, "arch": "gold", "rarity": "common", "color": Color("c9c9d6"), "icon": "shield", "desc": "3 блока. +1 блока за каждые 25 монет (до +8). +3 монет."},
	"Подкуп стражи": {"cost": 1, "spend": 12, "weaken_dmg": 3, "block": 3, "block_per_spent": 1, "arch": "gold", "rarity": "common", "color": Color("c9a24a"), "icon": "weak", "desc": "3 блока. Потрать до 12 монет. +1 блока за каждые 5 потраченных монет. Урон врага −3."},
	"Звонкий град": {"cost": 1, "dmg": 2, "hits": 2, "dmg_per_gold": 1, "gold_cap": 4, "arch": "gold", "rarity": "common", "color": Color("f2c53d"), "icon": "double", "desc": "2 урона. +1 урона за каждые 25 монет (до +4). Бьёт 2 раза."},
	"Сделка": {"cost": 0, "spend": 15, "energy_gain": 1, "draw": 1, "exhaust": true, "arch": "gold", "rarity": "common", "color": Color("e8c85a"), "icon": "bolt", "desc": "Потрать до 15 монет. +1 энергии. Добор 1. Сжигается."},
	"Золотая клятва": {"cost": 1, "spend": 20, "strength": 2, "exhaust": true, "arch": "gold", "rarity": "rare", "color": Color("ff9a5a"), "icon": "rage", "desc": "Потрать до 20 монет. Сила +2. Сжигается."},
	"Бронзовый доспех": {"cost": 2, "stone": 2, "block": 6, "block_per_gold": 1, "arch": "gold", "rarity": "rare", "color": Color("b87333"), "icon": "shield2", "desc": "6 блока. +1 блока за каждые 25 монет (до +8). +2 блока в начале хода."},
	"Рыночная метка": {"cost": 1, "dmg": 4, "vuln": 2, "gold_gain": 6, "arch": "gold", "rarity": "rare", "color": Color("d8a83a"), "icon": "dagger", "desc": "4 урона. +6 монет. Уязвимость 2."},
	"Долговая яма": {"cost": 2, "spend": 40, "dmg": 6, "dmg_per_spent": 2, "arch": "gold", "rarity": "rare", "color": Color("e85b4f"), "icon": "hammer", "desc": "6 урона. Потрать до 40 монет. +2 урона за каждые 5 потраченных монет."},
	"Королевская казна": {"cost": 2, "gold_gain": 15, "interest": 10, "block": 8, "arch": "gold", "rarity": "epic", "color": Color("ffe08a"), "icon": "crown", "desc": "8 блока. +15 монет. Кошелёк +10% (не больше 15 монет)."},
	"Золотые шипы": {"cost": 2, "thorns": 3, "block": 5, "block_per_gold": 1, "gold_cap": 10, "arch": "gold", "rarity": "epic", "color": Color("ffd84a"), "icon": "shield", "desc": "5 блока. +1 блока за каждые 25 монет (до +10). Шипы +3."},
	"Длань Мидаса": {"cost": 3, "dmg": 10, "dmg_per_gold": 2, "gold_cap": 10, "multi": true, "gold_gain": 10, "arch": "gold", "rarity": "legendary", "color": Color("fff0a0"), "icon": "meteor", "desc": "10 урона всем врагам. +2 урона за каждые 25 монет (до +20). +10 монет."},
	"Золотая пыль": {"cost": 1, "dmg": 5, "gold_gain": 2, "arch": "gold", "rarity": "common", "color": Color("f2c53d"), "icon": "sword", "desc": "5 урона. +2 монет."},
	"Позолоченный щит": {"cost": 1, "block": 6, "block_per_gold": 1, "arch": "gold", "rarity": "common", "color": Color("d8b25a"), "icon": "shield", "desc": "6 блока. +1 блока за каждые 25 монет (до +8)."},
	"Звон монет": {"cost": 1, "dmg": 3, "dmg_per_gold": 1, "arch": "gold", "rarity": "common", "color": Color("d8a83a"), "icon": "hammer", "desc": "3 урона. +1 урона за каждые 25 монет (до +8)."},
	"Откуп": {"cost": 1, "spend": 8, "block": 4, "block_per_spent": 1, "draw": 1, "arch": "gold", "rarity": "common", "color": Color("c9a24a"), "icon": "shield2", "desc": "4 блока. Потрать до 8 монет. +1 блока за каждые 5 потраченных монет. Добор 1."},
	"Блеск богатства": {"cost": 1, "gold_gain": 6, "draw": 1, "arch": "gold", "rarity": "common", "color": Color("e8c85a"), "icon": "potion", "desc": "+6 монет. Добор 1."},
	"Касание золота": {"cost": 2, "dmg": 8, "dmg_per_gold": 1, "gold_gain": 5, "arch": "gold", "rarity": "rare", "color": Color("ffd84a"), "icon": "bolt", "desc": "8 урона. +1 урона за каждые 25 монет (до +8). +5 монет."},
	"Королевский откуп": {"cost": 2, "spend": 20, "heal": 3, "heal_per_spent": 1, "dmg": 4, "dmg_per_spent": 1, "arch": "gold", "rarity": "rare", "color": Color("e8c85a"), "icon": "heart", "desc": "4 урона. Лечение 3. Потрать до 20 монет. +1 урона за каждые 5 потраченных монет. +1 лечения за каждые 5 потраченных монет."},
	"Кость наудачу": {"cost": 1, "roll": 6, "dmg": 3, "dmg_pip": 1, "arch": "dice", "rarity": "common", "color": Color("b57cff"), "icon": "vortex", "desc": "Брось d6. 3 урона +1 за очко."},
	"Прикрытие игрока": {"cost": 1, "roll": 6, "block": 3, "block_pip": 1, "arch": "dice", "rarity": "common", "color": Color("7e7bd8"), "icon": "shield", "desc": "Брось d6. 3 блока +1 за очко."},
	"Метнуть пару": {"cost": 1, "roll": 6, "rolls": 2, "dmg": 1, "dmg_pip": 1, "arch": "dice", "rarity": "common", "color": Color("b57cff"), "icon": "double", "desc": "Брось 2 кости d6. 1 урона +1 за очко."},
	"Ставка на тень": {"cost": 0, "roll": 6, "gold_pip": 2, "draw": 1, "exhaust": true, "arch": "dice", "rarity": "common", "color": Color("f2c53d"), "icon": "potion", "desc": "Брось d6. 2 монет за очко. Добор 1. Сжигается."},
	"Лёгкая рука": {"cost": 1, "roll": 6, "dmg": 3, "dmg_pip": 1, "on6_dmg": 6, "arch": "dice", "rarity": "common", "color": Color("d8b25a"), "icon": "dagger", "desc": "Брось d6. 3 урона +1 за очко. Шестёрка: +6 урона."},
	"Крапленая колода": {"cost": 2, "roll": 6, "rolls": 2, "block": 2, "block_pip": 1, "draw_if": 4, "draw_if_n": 1, "reroll_gain": 1, "arch": "dice", "rarity": "rare", "color": Color("9b8cff"), "icon": "bolt", "desc": "Брось 2 кости d6. 2 блока +1 за очко. 4+: добор 1. +1 перебросок кости в этом бою."},
	"Верная кость": {"cost": 2, "roll": 6, "dmg": 5, "dmg_pip": 3, "force_star": true, "arch": "dice", "rarity": "rare", "color": Color("c85adf"), "icon": "sword", "desc": "Брось d6. 5 урона +3 за очко. Шестёрка всегда «звёздная»."},
	"Двадцатигранник": {"cost": 1, "roll": 20, "dmg": 1, "dmg_pip": 1, "arch": "dice", "rarity": "common", "color": Color("5ab8ff"), "icon": "vortex", "desc": "Брось d20. 1 урона +1 за очко."},
	"Щит двадцатки": {"cost": 1, "roll": 20, "block": 2, "block_pip": 1, "arch": "dice", "rarity": "common", "color": Color("5ab8ff"), "icon": "shield", "desc": "Брось d20. 2 блока +1 за очко."},
	"Критический бросок": {"cost": 2, "roll": 20, "dmg": 3, "dmg_pip": 1, "nat20_dmg": 20, "arch": "dice", "rarity": "rare", "color": Color("ffcf5a"), "icon": "sword", "desc": "Брось d20. 3 урона +1 за очко. Выпало 20: +20 урона."},
	"Пакт с везением": {"cost": 1, "roll": 20, "block": 2, "block_pip": 1, "nat1_block": 12, "draw_if": 4, "draw_if_n": 1, "arch": "dice", "rarity": "rare", "color": Color("5ab8ff"), "icon": "bolt", "desc": "Брось d20. 2 блока +1 за очко. Выпало 1: +12 блока. 14+: добор 1."},
	"Двойная двадцатка": {"cost": 2, "roll": 20, "rolls": 2, "dmg": 2, "dmg_pip": 1, "nat20_dmg": 15, "multi": true, "arch": "dice", "rarity": "epic", "color": Color("5ad8ff"), "icon": "double", "desc": "Брось 2 кости d20. 2 урона всем врагам +1 за очко. Выпало 20: +15 урона."},
	"Рука бога случая": {"cost": 3, "roll": 20, "rolls": 2, "dmg": 6, "dmg_pip": 2, "nat20_dmg": 30, "energy_if": 6, "reroll_gain": 1, "arch": "dice", "rarity": "legendary", "color": Color("ffe08a"), "icon": "crown", "desc": "Брось 2 кости d20. 6 урона +2 за очко. Выпало 20: +30 урона. 20+: +1 энергии. +1 перебросок кости в этом бою."},
	"Столбик процентов": {"cost": 1, "roll": 100, "gold_pip": 2, "jackpot_gold": 30, "draw": 1, "exhaust": true, "arch": "dice", "rarity": "common", "color": Color("ff8a5a"), "icon": "potion", "desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 2 монет за очко. 96–100: +30 монет. Добор 1. Сжигается."},
	"Сотня на кону": {"cost": 1, "roll": 100, "dmg": 2, "dmg_pip": 2, "jackpot_dmg": 25, "miss_block": 6, "arch": "dice", "rarity": "rare", "color": Color("ff5a8a"), "icon": "meteor", "desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 2 урона +2 за очко. 96–100: +25 урона. 1–10: +6 блока."},
	"Игра по-крупному": {"cost": 2, "roll": 100, "dmg": 4, "dmg_pip": 3, "jackpot_dmg": 40, "miss_block": 10, "force_star": true, "arch": "dice", "rarity": "epic", "color": Color("ff3a6a"), "icon": "hammer", "desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 4 урона +3 за очко. 96–100: +40 урона. 1–10: +10 блока. Максимум на кубике всегда «звёздный»."},
	"Колесо сотни": {"cost": 3, "roll": 100, "rolls": 2, "dmg": 6, "dmg_pip": 3, "jackpot_dmg": 60, "jackpot_gold": 50, "reroll_gain": 1, "arch": "dice", "rarity": "legendary", "color": Color("ff5ad8"), "icon": "vortex", "desc": "Брось 2 кости d100. Очки — десятки выпавшего числа (1–10). 6 урона +3 за очко. 96–100: +60 урона. 96–100: +50 монет. +1 перебросок кости в этом бою."},
	# ---- КООП: карты, которые выпадают только в кооперативе (coop: true) ----
	"Прикрыть товарища": {"cost": 1, "block": 6, "ally_block": 6, "coop": true, "rarity": "common", "color": Color("5aa8d8"), "icon": "shield", "desc": "6 блока вам и 6 блока напарнику."},
	"Перевязка двоих": {"cost": 1, "heal": 4, "ally_heal": 4, "coop": true, "rarity": "common", "color": Color("5ec27a"), "icon": "heart", "desc": "Вы и напарник лечитесь на 4."},
	"Клич союзников": {"cost": 1, "strength": 1, "ally_strength": 1, "exhaust": true, "coop": true, "rarity": "rare", "color": Color("e8483f"), "icon": "rage", "desc": "+1 силы вам и напарнику на этот бой. Сжигается."},
	"Совместный удар": {"cost": 2, "dmg": 10, "ally_block": 5, "coop": true, "rarity": "common", "color": Color("d8a83a"), "icon": "sword", "desc": "10 урона. Напарник получает 5 блока."},
	"Общий рывок": {"cost": 1, "energy_gain": 1, "ally_energy": 1, "exhaust": true, "coop": true, "rarity": "rare", "color": Color("ffb43a"), "icon": "bolt", "desc": "+1 энергии вам и напарнику. Сжигается."},
	"Щит над двоими": {"cost": 2, "block": 10, "ally_block": 10, "ally_thorns": 2, "coop": true, "rarity": "rare", "color": Color("7fd6c2"), "icon": "shield2", "desc": "10 блока вам и напарнику. Напарник получает 2 шипа."},
	"Узел судьбы": {"cost": 1, "draw": 2, "ally_draw": 2, "exhaust": true, "coop": true, "rarity": "epic", "color": Color("b57cff"), "icon": "crown", "desc": "Вы и напарник берёте по 2 карты. Сжигается."},
	"Кровная связь": {"cost": 1, "block": 6, "ally_heal": 3, "coop": true, "rarity": "common", "icon": "heart", "exhaust": false, "desc": "Блок: 6. Союзник — лечение: 3.", "color": Color("b593ed")},
	"Передача искры": {"cost": 1, "draw": 1, "ally_energy": 1, "coop": true, "rarity": "rare", "icon": "bolt", "exhaust": true, "desc": "Добор: 1. Союзник — энергия: 1. Сжигается.", "color": Color("b593ed")},
	"Второй клинок": {"cost": 1, "dmg": 7, "ally_draw": 1, "coop": true, "rarity": "common", "icon": "sword", "exhaust": false, "desc": "Урон: 7. Союзник — добор: 1.", "color": Color("b593ed")},
	"Зов охоты": {"cost": 2, "dmg": 12, "ally_strength": 1, "coop": true, "rarity": "rare", "icon": "sword", "exhaust": true, "desc": "Урон: 12. Союзник — сила в бою: 1. Сжигается.", "color": Color("b593ed")},
	"Зелёная грамота": {"cost": 1, "heal": 4, "ally_draw": 1, "coop": true, "rarity": "rare", "icon": "heart", "exhaust": true, "desc": "Лечение: 4. Союзник — добор: 1. Сжигается.", "color": Color("b593ed")},
	"Огненный таран": {"cost": 2, "dmg": 13, "ally_energy": 1, "coop": true, "rarity": "rare", "icon": "hammer", "exhaust": true, "desc": "Урон: 13. Союзник — энергия: 1. Сжигается.", "color": Color("b593ed")},
	"Терновый дозор": {"cost": 1, "block": 7, "ally_thorns": 2, "coop": true, "rarity": "rare", "icon": "shield", "exhaust": true, "desc": "Блок: 7. Союзник — шипы: 2. Сжигается.", "color": Color("b593ed")},
	"Знамя сумерек": {"cost": 2, "strength": 2, "ally_draw": 2, "coop": true, "rarity": "epic", "icon": "rage", "exhaust": true, "desc": "Сила в бою: 2. Союзник — добор: 2. Сжигается.", "color": Color("b593ed")},
	"Общий фитиль": {"cost": 1, "dmg": 4, "ally_block": 4, "burn": 3, "coop": true, "arch": "fire", "rarity": "common", "icon": "sword", "desc": "4 урона, поджог 3. Союзник: блок +4.", "color": Color("ff783d")},
	"Масляная кромка": {"cost": 1, "dmg": 6, "ally_draw": 1, "oil": 3, "coop": true, "arch": "fire", "rarity": "rare", "icon": "sword", "desc": "6 урона, масло 3. Союзник: добор +1.", "color": Color("ff783d")},
	"Вихрь фонарей": {"cost": 2, "burn": 5, "ally_energy": 1, "multi": true, "dmg": 3, "coop": true, "arch": "fire", "rarity": "epic", "icon": "sword", "desc": "Всем 3 урона и поджог 5. Союзник: энергия +1.", "color": Color("ff783d")},
	"Змеиная клятва": {"cost": 1, "poison": 4, "ally_heal": 2, "block": 3, "coop": true, "arch": "poison", "rarity": "common", "icon": "sword", "desc": "3 блока, яд 4. Союзник: HP +2.", "color": Color("7fd462")},
	"Едкое оперение": {"cost": 1, "dmg": 5, "ally_block": 5, "poison": 4, "coop": true, "arch": "poison", "rarity": "rare", "icon": "sword", "desc": "5 урона, яд 4. Союзник: блок +5.", "color": Color("7fd462")},
	"Маска лекаря": {"cost": 2, "poison": 5, "ally_heal": 5, "multi": true, "heal": 3, "exhaust": true, "coop": true, "arch": "poison", "rarity": "epic", "icon": "sword", "desc": "Яд 5 всем врагам. Вам 3 HP. Союзник: HP +5. Сжигается.", "color": Color("7fd462")},
	"Щит побратима": {"cost": 1, "block": 7, "ally_block": 5, "thorns": 1, "exhaust": true, "coop": true, "arch": "guard", "rarity": "common", "icon": "shield", "desc": "Блок 7, шипы 1. Союзник: блок +5. Сжигается.", "color": Color("6fc8ff")},
	"Таран караула": {"cost": 1, "dmg": 4, "ally_block": 5, "dmg_from_block": 0.5, "coop": true, "arch": "guard", "rarity": "rare", "icon": "sword", "desc": "4 урона + половина блока. Союзник: блок +5.", "color": Color("6fc8ff")},
	"Круг бастиона": {"cost": 2, "block": 13, "ally_thorns": 2, "thorns": 2, "exhaust": true, "coop": true, "arch": "guard", "rarity": "epic", "icon": "shield", "desc": "Блок 13, шипы 2. Союзник: шипы +2. Сжигается.", "color": Color("6fc8ff")},
	"Цепь должника": {"cost": 1, "dmg": 5, "ally_block": 4, "dmg_per_curse": 2, "coop": true, "arch": "curse", "rarity": "common", "icon": "sword", "desc": "5 урона +2 за проклятие. Союзник: блок +4.", "color": Color("c888ed")},
	"Книга изгнанных": {"cost": 1, "block": 5, "ally_draw": 1, "block_per_curse": 2, "coop": true, "arch": "curse", "rarity": "rare", "icon": "shield", "desc": "Блок 5 +2 за проклятие. Союзник: добор +1.", "color": Color("c888ed")},
	"Врата безмолвия": {"cost": 2, "dmg": 6, "ally_strength": 1, "multi": true, "dmg_per_curse": 3, "exhaust": true, "coop": true, "arch": "curse", "rarity": "epic", "icon": "sword", "desc": "Всем 6 урона +3 за проклятие. Союзник: сила +1. Сжигается.", "color": Color("c888ed")},
	"Письмо в огонь": {"cost": 1, "draw": 2, "ally_block": 5, "burn_top_deck": 1, "coop": true, "arch": "burn", "rarity": "common", "icon": "sword", "desc": "Сожги верх колоды. Добор 2. Союзник: блок +5.", "color": Color("f79957")},
	"Пепельный дозор": {"cost": 1, "block": 5, "ally_heal": 2, "block_per_burned": 2, "coop": true, "arch": "burn", "rarity": "rare", "icon": "shield", "desc": "Блок 5 +2 за сожжённую карту. Союзник: HP +2.", "color": Color("f79957")},
	"Крылья углей": {"cost": 2, "dmg": 8, "ally_draw": 2, "dmg_per_burned": 2, "multi": true, "exhaust": true, "coop": true, "arch": "burn", "rarity": "epic", "icon": "sword", "desc": "Всем 8 урона +2 за сожжённую карту. Союзник: добор +2. Сжигается.", "color": Color("f79957")},
	"Сброс балласта": {"cost": 1, "draw": 2, "ally_block": 4, "discard_random": 1, "coop": true, "arch": "discard", "rarity": "common", "icon": "sword", "desc": "Случайный сброс 1. Добор 2. Союзник: блок +4.", "color": Color("89cdfd")},
	"Обратная дуга": {"cost": 1, "dmg": 5, "ally_draw": 1, "dmg_per_discard": 3, "coop": true, "arch": "discard", "rarity": "rare", "icon": "sword", "desc": "5 урона +3 за сброс в этот ход. Союзник: добор +1.", "color": Color("89cdfd")},
	"Буря писем": {"cost": 2, "dmg": 6, "ally_energy": 1, "multi": true, "dmg_per_discard": 2, "coop": true, "arch": "discard", "rarity": "epic", "icon": "sword", "desc": "Всем 6 урона +2 за сброс в этот ход. Союзник: энергия +1.", "color": Color("89cdfd")},
	"Багровый прилив": {"cost": 1, "bleed": 3, "ally_heal": 2, "dmg": 4, "coop": true, "arch": "blood", "rarity": "common", "icon": "sword", "desc": "4 урона, кровотечение 3. Союзник: HP +2.", "color": Color("ff6782")},
	"Клинки сестёр": {"cost": 2, "dmg": 6, "ally_block": 6, "multi": true, "bleed": 3, "coop": true, "arch": "blood", "rarity": "rare", "icon": "sword", "desc": "Всем 6 урона и 3 кровотечения. Союзник: блок +6.", "color": Color("ff6782")},
	"Весы жизни": {"cost": 1, "block": 9, "ally_heal": 7, "self_damage": 3, "exhaust": true, "coop": true, "arch": "blood", "rarity": "epic", "icon": "shield", "desc": "Потеряй 3 HP. Блок 9. Союзник: HP +7. Сжигается.", "color": Color("ff6782")},
	"Полярный сигнал": {"cost": 1, "dmg": 5, "ally_block": 4, "chill": 2, "coop": true, "arch": "ice", "rarity": "common", "icon": "sword", "desc": "5 урона, иней 2. Союзник: блок +4.", "color": Color("97e4ff")},
	"Снежный купол": {"cost": 1, "block": 6, "ally_draw": 1, "chill": 1, "multi": true, "coop": true, "arch": "ice", "rarity": "rare", "icon": "shield", "desc": "Блок 6. Иней 1 всем врагам. Союзник: добор +1.", "color": Color("97e4ff")},
	"Ледолом": {"cost": 2, "dmg": 10, "ally_energy": 1, "dmg_vs_frozen": 9, "coop": true, "arch": "ice", "rarity": "epic", "icon": "sword", "desc": "10 урона, +9 по цели в инее или льду. Союзник: энергия +1.", "color": Color("97e4ff")},
	"Кулак стражи": {"cost": 1, "dmg": 6, "ally_block": 4, "dmg_per_strength": 1, "coop": true, "arch": "strength", "rarity": "common", "icon": "sword", "desc": "6 урона +1 за силу боя. Союзник: блок +4.", "color": Color("f2966a")},
	"Молот союза": {"cost": 2, "dmg": 10, "ally_strength": 1, "strength": 1, "exhaust": true, "coop": true, "arch": "strength", "rarity": "rare", "icon": "sword", "desc": "10 урона. Сила +1. Союзник: сила +1. Сжигается.", "color": Color("f2966a")},
	"Два штандарта": {"cost": 2, "strength": 2, "ally_block": 8, "block": 8, "exhaust": true, "coop": true, "arch": "strength", "rarity": "epic", "icon": "sword", "desc": "Блок 8. Сила +2. Союзник: блок +8. Сжигается.", "color": Color("f2966a")},
	"Кость дозорного": {"cost": 1, "block": 3, "ally_block": 4, "roll": 6, "block_pip": 1, "coop": true, "arch": "dice", "rarity": "common", "icon": "shield", "desc": "Блок 3 + результат d6. Союзник: блок +4.", "color": Color("bf8ef1")},
	"Парный риск": {"cost": 2, "dmg": 5, "ally_draw": 1, "roll": 6, "rolls": 2, "dmg_pip": 1, "coop": true, "arch": "dice", "rarity": "rare", "icon": "sword", "desc": "5 урона + сумма двух d6. Союзник: добор +1.", "color": Color("bf8ef1")},
	"Грань согласия": {"cost": 2, "dmg": 3, "ally_energy": 1, "roll": 20, "dmg_pip": 1, "exhaust": true, "coop": true, "arch": "dice", "rarity": "epic", "icon": "sword", "desc": "3 урона + результат d20. Союзник: энергия +1. Сжигается.", "color": Color("bf8ef1")},
	"Общая выручка": {"cost": 1, "dmg": 5, "ally_block": 5, "gold_gain": 4, "exhaust": true, "coop": true, "arch": "gold", "rarity": "common", "icon": "sword", "desc": "5 урона, +4 монеты. Союзник: блок +5. Сжигается.", "color": Color("ffd052")},
	"Щит казначея": {"cost": 1, "block": 4, "ally_draw": 1, "block_per_gold": 1, "gold_cap": 8, "coop": true, "arch": "gold", "rarity": "rare", "icon": "shield", "desc": "Блок 4 +1 за 25 монет (до +8). Союзник: добор +1.", "color": Color("ffd052")},
	"Венец на двоих": {"cost": 2, "dmg": 8, "ally_strength": 1, "dmg_per_gold": 2, "gold_cap": 6, "exhaust": true, "coop": true, "arch": "gold", "rarity": "epic", "icon": "sword", "desc": "8 урона +2 за 25 монет (до +12). Союзник: сила +1. Сжигается.", "color": Color("ffd052")},
}


const HERITAGE_CARD_SETS := {
	"Кровь людей": ["Стойкость крови", "Страж рубежа", "Солдатский выпад", "Верность караула", "Последний приказ"],
	"Наследие эльфов": ["Лесной залп", "Стрела ядовитых листьев", "Шаг между ветвей", "Зелёный заслон", "Корни-ловушка"],
	"Наследие ночи": ["Когти ночи", "Пир кровавой луны", "Шёпот могилы", "Кровавая жатва", "Тень бессмертия"],
	"Наследие орды": ["Рёв орды", "Крушитель костей", "Боевой натиск", "Бешеный разгон", "Грубая стойка"],
	"Наследие гор": ["Горный заслон", "Каменный отклик", "Горный обвал", "Скальный панцирь", "Резонанс руды"],
	"Наследие драконов": ["Пламя дракона", "Чешуя пламени", "Крылья катастрофы", "Сердце дракона", "Пепельный вздох"],
	"Наследие монстров": ["Удар когтями", "Клыки хищника", "Живучая плоть", "Рывок чудовища", "Рёв из глубин"],
	"Наследие золота": ["Золотая пыль", "Позолоченный щит", "Звон монет", "Откуп", "Блеск богатства"],
	"Наследие случая": ["Кость наудачу", "Прикрытие игрока", "Метнуть пару", "Ставка на тень", "Лёгкая рука"],
}
# Дополнительные наследственные карты не входят в стартовую пятёрку, но остаются эксклюзивными в наградах.

const HERITAGE_EXTRA_CARD_OWNERS := {
	"Охотничий обет": "Наследие эльфов",
	"Голодный клинок": "Наследие ночи",
	"Несокрушимый уступ": "Наследие гор",
	"Драконья чешуя": "Наследие драконов",
	"Звериная ярость": "Наследие монстров",
	"Касание золота": "Наследие золота",
	"Королевский откуп": "Наследие золота",
	"Крапленая колода": "Наследие случая",
	"Верная кость": "Наследие случая",
}

const FREEZE_RESISTANCE_TURNS := 2

const BOSS_FROST_DAMAGE_REDUCTION := 0.25

const MUTATION_DEFS := {
	"poison": {"title":"Ядовитый", "desc":"Удар накладывает 3 яда на героя."},
	"burn": {"title":"Пламенный", "desc":"Удар накладывает 3 поджога на героя."},
	"weak": {"title":"Истощающий", "desc":"Удар ослабляет силу героя на 2 хода."},
	"vuln": {"title":"Клеймёный", "desc":"Удар делает героя уязвимым на 2 хода."},
	"frost": {"title":"Обледенелый", "desc":"Удар может заморозить героя на 1 ход; после этого герой сопротивляется заморозке 2 хода."}
}

const CARD_UPGRADES := {
"Эпидемия":{"cost":1,"poison":3,"up_desc":"3 яда цели, затем самый сильный яд на поле получают все враги."},
"Ускорение":{"cost":1,"draw":1,"up_desc":"+1 энергии/ход. Добор 1."},
"Абсолютная мощь":{"cost":3,"draw":1,"strength":1,"up_desc":"Двойной урон атак. +1 сила атаки, добор 1."},
"Ледяной яд":{"poison":5,"chill_poison":5},
"Термический шок":{"dmg":6,"chill_burn":7},
"Морозная хрупкость":{"chill":3,"vuln":2},
"Иней на клинке":{"dmg":8,"dmg_vs_frozen":11,"chill":2},
"Вьюга":{"dmg":8,"cost":1},
"Ледяной панцирь":{"block":9,"block_per_frozen":7},
"Раскол":{"dmg":6,"shatter":15},
"Ледяное эхо":{"dmg":5,"stun":0.35,"chill":3},
"Ледяная стрела":{"dmg":7,"stun":0.5,"chill":3},
"Огненная жатва":{"ash_block":3,"burn":6},
"Адское пламя":{"dmg":32,"burn":9},
"Драконья чешуя":{"block":11,"burn":5,"thorns":2},
"Пепельный вздох":{"dmg":7,"burn":6},
"Чешуя пламени":{"dmg":9,"burn":8},
"Пламя дракона":{"dmg":11,"burn":7},
"Огненный шторм":{"dmg":14,"burn":6},
"Огненный вихрь":{"dmg":8,"burn":6},
"Пылающая душа":{"oil_aura":5,"attack_burn":3},
"Раздуть пламя":{"burn_mult":3,"burn":3},
"Масляный разлив":{"oil":5,"burn":6},
"Запальный болт":{"dmg":8,"burn":9},
# V80: пересмотренные улучшения. Правило: «+» усиливает то, ради чего карту берут.
"Удар":{"dmg":8},"Теневой клинок":{"dmg":10},"Огненный шар":{"dmg":16,"burn":3},"Двойной удар":{"dmg":6},
"Вихрь клинков":{"dmg":4,"hits":4},"Метеор":{"dmg":28},"Молния":{"dmg":11,"vuln":1},"Гроза":{"dmg":12,"vuln":2},
"Ледяная игла":{"dmg":7,"cost":0},"Пробивание":{"dmg":8},"Щит":{"block":11},"Большой щит":{"block":20,"thorns":2},
"Каменная кожа":{"stone":6},"Второе дыхание":{"heal":12,"block":7},"Зелье":{"heal":10},
"Кража жизни":{"dmg":9,"heal":6},"Ядовитый клинок":{"dmg":5,"poison":5},
"Кровавый договор":{"energy_gain":2,"self_damage":3},"Тренировка":{"strength":3},
"Ослабление":{"vuln":4,"cost":0,"draw":1,"up_desc":"+50% урона врагу (4 х.). Добор 1."},
"Тычок":{"dmg":7,"draw":2},"Серия":{"dmg":3,"hits":3,"up_desc":"3 урона трижды."},"Копьё":{"dmg":10},"Топор":{"dmg":15},"Стрела":{"dmg":8},
"Удар щитом":{"dmg":7,"block":6},"Смертельный удар":{"dmg":22},"Казнь":{"dmg":24,"execute":0.3},
"Танец клинков":{"dmg":5,"hits":4,"up_desc":"5 урона четыре раза."},"Удар судьбы":{"dmg":22,"crit":0.8},
"Армагеддон":{"dmg":50},"Удар богов":{"dmg":34,"cost":3},"Клинок судьбы":{"dmg":26,"execute":0.35},
"Мастерство":{"cost":1,"strength":2,"up_desc":"Энергия +1 каждый ход и сила +2."},
"Стойка":{"block":12},"Укрепление":{"block":15},"Щит-башня":{"block":21},"Лечение":{"heal":12},
"Медитация":{"heal":11,"draw":2},"Исцеление":{"heal":22},"Интуиция":{"draw":4},"Просветление":{"draw":5,"energy_gain":3},
"Предвидение":{"draw":6,"cost":1},"Гнев":{"strength":3},"Несокрушимость":{"stone":8},"Вампиризм":{"lifesteal":5},
"Абсолютная защита":{"block":34},
"Совершенство":{"cost":2,"retain":true,"draw":1,"up_desc":"Карты в руке стоят 0. Добор 1. Сохраняется в руке. Сжигается."},
"Время":{"energy_gain":4,"draw":4},"Ярость":{"energy_gain":2},"Концентрация":{"energy_gain":1,"exhaust":false},
"Берсерк":{"strength":6,"hp_drain":2},"Демоническая форма":{"strength":10,"hp_drain":1},"Кровавый ритуал":{"dmg":12,"self_damage":2},
# --- Архетипы V80
"Кувшин масла":{"dmg":5,"oil":5},
"Вспышка":{"ignite_burst":3.0,"up_desc":"Подрыв: мгновенно наносит ×3 урона тика поджога цели (поджог + масло). Половина поджога остаётся."},
"Огненный котёл":{"ignite_burst":3.0,"cost":1,"up_desc":"Подрыв всех врагов: ×3 урона тика поджога (поджог + масло), поджог остаётся."},
"Ядовитая игла":{"dmg":3,"poison":5},"Гнилостный туман":{"poison":6},"Катализатор":{"poison_mult":3},
"Нарыв":{"poison_tick":3},"Ядовитая железа":{"venom_aura":3,"poison_on_attack_bonus":3},
"Чумная пандемия":{"poison":11},
"Таран щитом":{"dmg_from_block":1.5,"up_desc":"Урон: 150% твоего блока."},"Стена клинков":{"block":11,"dmg_from_block":0.75,"up_desc":"11 блока и 3 урона + 75% блока."},"Бастион":{"block":18},
"Удвоение брони":{"cost":1,"block":4,"up_desc":"4 блока, затем блок ×2."},
"Клеймо Бездны":{"dmg":7,"dmg_per_curse":5},"Тёмный договор":{"draw":3},"Пир скверны":{"heal_per_eaten":7,"strength_per_eaten":2},
"Покров тьмы":{"block":6,"block_per_curse":3},"Жатва проклятых":{"strength_per_curse":2},"Пасть Бездны":{"dmg":14,"dmg_per_curse":6},
"Ритуал пепла":{"energy_gain":2},"Пепельный клинок":{"dmg":8,"dmg_per_burned":5},"Восставший из пепла":{"return_burned":2},
"Погребальный костёр":{"block_per_burned":6},"Тлеющая искра":{"dmg":5,"on_burn_dmg":8},"Пепельная броня":{"ash_block":6,"ash_dmg":5},
"Феникс":{"return_burned":3,"draw":2},
"Ловкость рук":{"draw":3},"Отголосок клинка":{"dmg":7,"on_discard_dmg":10},"Отголосок теней":{"block":8,"on_discard_energy":2},
"Шквал ножей":{"dmg":5,"dmg_per_discard":6},"Перетасовка":{"draw":4},"Возврат из сброса":{"draw_from_discard":3},
"Мастер отголосков":{"discard_block":5,"discard_dmg":6},"Новая колода":{"draw":3,"cost":0},"Отражённый ураган":{"dmg_per_discard":9},
	"Бросок кости": {"dmg": 5, "up_desc": "Брось d6. 5 урона +2 за очко."},
	"Щит удачи": {"block": 5, "up_desc": "Брось d6. 5 блока +2 за очко."},
	"Костяной град": {"dmg": 4, "up_desc": "Брось 2 кости d6. 4 урона +1 за очко."},
	"Ставка": {"gold_pip": 4, "up_desc": "Брось d6. 4 монет за очко. Добор 1. Сжигается."},
	"Счастливый выпад": {"dmg": 6, "up_desc": "Брось d20. 6 урона +1 за очко. Максимум на кубике: +10 урона."},
	"Двойной риск": {"dmg": 5, "up_desc": "Брось 2 кости d6. 5 урона +2 за очко."},
	"Игра на опережение": {"block": 5, "up_desc": "Брось d6. 5 блока +2 за очко. 4+: добор 2."},
	"Кубок судьбы": {"heal": 4, "up_desc": "Брось d20. Лечение: 1 за очко. 17+: +1 энергии."},
	"Слепой случай": {"dmg": 5, "up_desc": "Брось d6. 5 урона. 2 яда за очко."},
	"Удар по очкам": {"dmg": 7, "up_desc": "Брось d6. 7 урона. 7 урона +3 за очко последнего броска."},
	"Перетасовка судьбы": {"block": 6, "up_desc": "Брось d6. 6 блока +1 за очко. +1 перебросок кости в этом бою."},
	"Шулерская рука": {"dmg": 8, "up_desc": "Брось d6. 8 урона +4 за очко. Шестёрка всегда «звёздная»."},
	"Всё или ничего": {"dmg": 7, "up_desc": "Брось 3 кости d6. 7 урона всем врагам +2 за очко."},
	"Золотая кость": {"dmg": 7, "up_desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 7 урона +2 за очко. 3 монет за очко. 96–100: +40 монет."},
	"Кости Бездны": {"dmg": 8, "up_desc": "Брось 2 кости d100. Очки — десятки выпавшего числа (1–10). 8 урона +4 за очко. 96–100: +50 урона."},
	"Пригоршня костей": {"dmg_pip": 2, "up_desc": "Брось 3 кости d6. 2 урона за очко."},
	"Ставка втёмную": {"block": 6, "up_desc": "Брось d6. 6 блока +1 за очко. Урон врага −2."},
	"Меченая кость": {"dmg": 6, "up_desc": "Брось d6. 6 урона +1 за очко. Уязвимость 2."},
	"Удачный расклад": {"cost": 0, "draw": 1, "up_desc": "Брось d6. 4+: добор 2. +1 перебросок кости в этом бою. Добор 1. Сжигается."},
	"Кураж игрока": {"dmg": 5, "up_desc": "Брось d6. 5 урона +1 за очко. Сила +1."},
	"Шулерский кон": {"gold_pip": 3, "up_desc": "Брось d6. 3 монет за очко. 4+: +1 энергии. Добор 1."},
	"Костяная стена": {"block": 7, "up_desc": "Брось 2 кости d6. 7 блока +1 за очко. Шипы +2."},
	"Кровь на костях": {"dmg": 6, "up_desc": "Брось d20. 6 урона +1 за очко. Вампиризм +1."},
	"Рука удачи": {"block": 8, "up_desc": "Брось 2 кости d6. 8 блока +1 за очко. +2 перебросок кости в этом бою. Добор 1."},
	"Звёздный дождь": {"dmg": 6, "up_desc": "Брось 3 кости d6. 6 урона всем врагам +2 за очко. Шестёрка всегда «звёздная»."},
	"Судьба в руках": {"dmg": 9, "up_desc": "Брось 2 кости d6. 9 урона +3 за очко. Дубль: +10 урона. 6+: +1 энергии. +1 перебросок кости в этом бою."},
	"Звонкая монета": {"dmg": 7, "up_desc": "7 урона. +3 монет."},
	"Тяжёлый удар кошелём": {"dmg": 6, "up_desc": "6 урона. +1 урона за каждые 25 монет (до +8)."},
	"Монетный щит": {"block": 7, "up_desc": "7 блока. +1 блока за каждые 25 монет (до +8)."},
	"Медный залог": {"gold_gain": 13, "up_desc": "+13 монет. Добор 1. Сжигается."},
	"Взятка": {"block": 8, "up_desc": "8 блока. Потрать до 10 монет. +1 блока за каждые 5 потраченных монет."},
	"Золотой удар": {"dmg": 9, "up_desc": "9 урона. +2 урона за каждые 25 монет (до +16)."},
	"Процент": {"interest": 15, "up_desc": "Кошелёк +15% (не больше 15 монет). Добор 1. Сжигается."},
	"Расплата золотом": {"dmg": 7, "up_desc": "7 урона. Потрать до 30 монет. +1 урона за каждые 5 потраченных монет."},
	"Золотая жила": {"block": 11, "up_desc": "11 блока. +12 монет."},
	"Купеческая выручка": {"heal": 6, "up_desc": "Лечение 6. +1 лечения за каждые 25 монет (до +8)."},
	"Король монет": {"dmg": 12, "up_desc": "12 урона всем врагам. +1 урона за каждые 25 монет (до +8)."},
	"Золотой дождь": {"dmg": 10, "up_desc": "10 урона всем врагам. +20 монет."},
	"Алхимия золота": {"gold_aura": 3, "up_desc": "До конца боя каждая сыгранная карта даёт +3 монет. Сжигается."},
	"Прикосновение Мидаса": {"dmg": 18, "up_desc": "18 урона. +2 урона за каждые 25 монет (до +24). Сила +2. Сжигается."},
	"Мешочек серебра": {"block": 6, "up_desc": "6 блока. +1 блока за каждые 25 монет (до +8). +3 монет."},
	"Подкуп стражи": {"block": 6, "up_desc": "6 блока. Потрать до 12 монет. +1 блока за каждые 5 потраченных монет. Урон врага −3."},
	"Звонкий град": {"dmg": 5, "up_desc": "5 урона. +1 урона за каждые 25 монет (до +4). Бьёт 2 раза."},
	"Сделка": {"cost": 0, "draw": 2, "up_desc": "Потрать до 15 монет. +1 энергии. Добор 2. Сжигается."},
	"Золотая клятва": {"cost": 0, "up_desc": "Потрать до 20 монет. Сила +2. Сжигается."},
	"Бронзовый доспех": {"block": 9, "up_desc": "9 блока. +1 блока за каждые 25 монет (до +8). +2 блока в начале хода."},
	"Рыночная метка": {"dmg": 7, "up_desc": "7 урона. +6 монет. Уязвимость 2."},
	"Долговая яма": {"dmg": 9, "up_desc": "9 урона. Потрать до 40 монет. +2 урона за каждые 5 потраченных монет."},
	"Королевская казна": {"block": 12, "up_desc": "12 блока. +15 монет. Кошелёк +10% (не больше 15 монет)."},
	"Золотые шипы": {"block": 9, "up_desc": "9 блока. +1 блока за каждые 25 монет (до +10). Шипы +3."},
	"Длань Мидаса": {"dmg": 14, "up_desc": "14 урона всем врагам. +2 урона за каждые 25 монет (до +20). +10 монет."},
	"Золотая пыль": {"dmg": 8, "up_desc": "8 урона. +2 монет."},
	"Позолоченный щит": {"block": 9, "up_desc": "9 блока. +1 блока за каждые 25 монет (до +8)."},
	"Звон монет": {"dmg": 6, "up_desc": "6 урона. +1 урона за каждые 25 монет (до +8)."},
	"Откуп": {"block": 7, "up_desc": "7 блока. Потрать до 8 монет. +1 блока за каждые 5 потраченных монет. Добор 1."},
	"Блеск богатства": {"gold_gain": 11, "up_desc": "+11 монет. Добор 1."},
	"Касание золота": {"dmg": 11, "up_desc": "11 урона. +1 урона за каждые 25 монет (до +8). +5 монет."},
	"Королевский откуп": {"dmg": 7, "up_desc": "7 урона. Лечение 3. Потрать до 20 монет. +1 урона за каждые 5 потраченных монет. +1 лечения за каждые 5 потраченных монет."},
	"Кость наудачу": {"dmg": 6, "up_desc": "Брось d6. 6 урона +1 за очко."},
	"Прикрытие игрока": {"block": 6, "up_desc": "Брось d6. 6 блока +1 за очко."},
	"Метнуть пару": {"dmg": 4, "up_desc": "Брось 2 кости d6. 4 урона +1 за очко."},
	"Ставка на тень": {"gold_pip": 3, "up_desc": "Брось d6. 3 монет за очко. Добор 1. Сжигается."},
	"Лёгкая рука": {"dmg": 6, "up_desc": "Брось d6. 6 урона +1 за очко. Шестёрка: +6 урона."},
	"Крапленая колода": {"block": 5, "up_desc": "Брось 2 кости d6. 5 блока +1 за очко. 4+: добор 1. +1 перебросок кости в этом бою."},
	"Верная кость": {"dmg": 8, "up_desc": "Брось d6. 8 урона +3 за очко. Шестёрка всегда «звёздная»."},
	"Двадцатигранник": {"dmg": 4, "up_desc": "Брось d20. 4 урона +1 за очко."},
	"Щит двадцатки": {"block": 5, "up_desc": "Брось d20. 5 блока +1 за очко."},
	"Критический бросок": {"dmg": 6, "up_desc": "Брось d20. 6 урона +1 за очко. Выпало 20: +20 урона."},
	"Пакт с везением": {"block": 5, "up_desc": "Брось d20. 5 блока +1 за очко. Выпало 1: +12 блока. 14+: добор 1."},
	"Двойная двадцатка": {"dmg": 6, "up_desc": "Брось 2 кости d20. 6 урона всем врагам +1 за очко. Выпало 20: +15 урона."},
	"Рука бога случая": {"dmg": 10, "up_desc": "Брось 2 кости d20. 10 урона +2 за очко. Выпало 20: +30 урона. 20+: +1 энергии. +1 перебросок кости в этом бою."},
	"Столбик процентов": {"gold_pip": 3, "up_desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 3 монет за очко. 96–100: +30 монет. Добор 1. Сжигается."},
	"Сотня на кону": {"dmg": 5, "up_desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 5 урона +2 за очко. 96–100: +25 урона. 1–10: +6 блока."},
	"Игра по-крупному": {"dmg": 8, "up_desc": "Брось d100. Очки — десятки выпавшего числа (1–10). 8 урона +3 за очко. 96–100: +40 урона. 1–10: +10 блока. Максимум на кубике всегда «звёздный»."},
	"Колесо сотни": {"dmg": 10, "up_desc": "Брось 2 кости d100. Очки — десятки выпавшего числа (1–10). 10 урона +3 за очко. 96–100: +60 урона. 96–100: +50 монет. +1 перебросок кости в этом бою."},
	"Прикрыть товарища": {"cost": 1, "block": 9, "ally_block": 9, "up_desc": "9 блока вам и 9 блока напарнику."},
	"Перевязка двоих": {"cost": 1, "heal": 7, "ally_heal": 7, "up_desc": "Вы и напарник лечитесь на 7."},
	"Клич союзников": {"cost": 1, "strength": 2, "ally_strength": 2, "up_desc": "+2 силы вам и напарнику на этот бой. Сжигается."},
	"Совместный удар": {"cost": 2, "dmg": 14, "ally_block": 8, "up_desc": "14 урона. Напарник получает 8 блока."},
	"Общий рывок": {"cost": 0, "energy_gain": 1, "ally_energy": 2, "up_desc": "Вам +1 энергии, напарнику +2. Сжигается."},
	"Щит над двоими": {"cost": 2, "block": 14, "ally_block": 14, "ally_thorns": 3, "up_desc": "14 блока вам и напарнику. Напарник получает 3 шипа."},
	"Узел судьбы": {"cost": 1, "draw": 3, "ally_draw": 3, "up_desc": "Вы и напарник берёте по 3 карты. Сжигается."},
	"Кровная связь": {"cost": 1, "block": 9, "ally_heal": 5, "up_desc": "Блок: 9. Союзник — лечение: 5."},
	"Передача искры": {"cost": 1, "draw": 2, "ally_energy": 1, "up_desc": "Добор: 2. Союзник — энергия: 1. Сжигается."},
	"Второй клинок": {"cost": 1, "dmg": 10, "ally_draw": 1, "up_desc": "Урон: 10. Союзник — добор: 1."},
	"Зов охоты": {"cost": 2, "dmg": 16, "ally_strength": 2, "up_desc": "Урон: 16. Союзник — сила в бою: 2. Сжигается."},
	"Зелёная грамота": {"cost": 1, "heal": 6, "ally_draw": 2, "up_desc": "Лечение: 6. Союзник — добор: 2. Сжигается."},
	"Огненный таран": {"cost": 2, "dmg": 17, "ally_energy": 2, "up_desc": "Урон: 17. Союзник — энергия: 2. Сжигается."},
	"Терновый дозор": {"cost": 1, "block": 10, "ally_thorns": 3, "up_desc": "Блок: 10. Союзник — шипы: 3. Сжигается."},
	"Знамя сумерек": {"cost": 2, "strength": 3, "ally_draw": 3, "up_desc": "Сила в бою: 3. Союзник — добор: 3. Сжигается."},
	"Общий фитиль": {"dmg": 6, "ally_block": 6, "up_desc": "6 урона, поджог 3. Союзник: блок +6."},
	"Масляная кромка": {"dmg": 9, "ally_draw": 1, "up_desc": "9 урона, масло 3. Союзник: добор +1."},
	"Вихрь фонарей": {"burn": 7, "ally_energy": 1, "up_desc": "Всем 3 урона и поджог 7. Союзник: энергия +1."},
	"Змеиная клятва": {"poison": 6, "ally_heal": 3, "up_desc": "3 блока, яд 6. Союзник: HP +3."},
	"Едкое оперение": {"dmg": 8, "ally_block": 7, "up_desc": "8 урона, яд 4. Союзник: блок +7."},
	"Маска лекаря": {"poison": 7, "ally_heal": 7, "up_desc": "Яд 7 всем врагам. Вам 3 HP. Союзник: HP +7. Сжигается."},
	"Щит побратима": {"block": 10, "ally_block": 7, "up_desc": "Блок 10, шипы 1. Союзник: блок +7. Сжигается."},
	"Таран караула": {"dmg": 7, "ally_block": 7, "up_desc": "7 урона + половина блока. Союзник: блок +7."},
	"Круг бастиона": {"block": 17, "ally_thorns": 3, "up_desc": "Блок 17, шипы 2. Союзник: шипы +3. Сжигается."},
	"Цепь должника": {"dmg": 8, "ally_block": 6, "up_desc": "8 урона +2 за проклятие. Союзник: блок +6."},
	"Книга изгнанных": {"block": 8, "ally_draw": 1, "up_desc": "Блок 8 +2 за проклятие. Союзник: добор +1."},
	"Врата безмолвия": {"dmg": 9, "ally_strength": 2, "up_desc": "Всем 9 урона +3 за проклятие. Союзник: сила +2. Сжигается."},
	"Письмо в огонь": {"draw": 3, "ally_block": 7, "up_desc": "Сожги верх колоды. Добор 3. Союзник: блок +7."},
	"Пепельный дозор": {"block": 8, "ally_heal": 3, "up_desc": "Блок 8 +2 за сожжённую карту. Союзник: HP +3."},
	"Крылья углей": {"dmg": 12, "ally_draw": 2, "up_desc": "Всем 12 урона +2 за сожжённую карту. Союзник: добор +2. Сжигается."},
	"Сброс балласта": {"draw": 3, "ally_block": 6, "up_desc": "Случайный сброс 1. Добор 3. Союзник: блок +6."},
	"Обратная дуга": {"dmg": 8, "ally_draw": 1, "up_desc": "8 урона +3 за сброс в этот ход. Союзник: добор +1."},
	"Буря писем": {"dmg": 9, "ally_energy": 1, "up_desc": "Всем 9 урона +2 за сброс в этот ход. Союзник: энергия +1."},
	"Багровый прилив": {"bleed": 5, "ally_heal": 3, "up_desc": "4 урона, кровотечение 5. Союзник: HP +3."},
	"Клинки сестёр": {"dmg": 8, "ally_block": 9, "up_desc": "Всем 8 урона и 3 кровотечения. Союзник: блок +9."},
	"Весы жизни": {"block": 13, "ally_heal": 10, "up_desc": "Потеряй 3 HP. Блок 13. Союзник: HP +10. Сжигается."},
	"Полярный сигнал": {"dmg": 8, "ally_block": 6, "up_desc": "8 урона, иней 2. Союзник: блок +6."},
	"Снежный купол": {"block": 9, "ally_draw": 1, "up_desc": "Блок 9. Иней 1 всем врагам. Союзник: добор +1."},
	"Ледолом": {"dmg": 14, "ally_energy": 2, "up_desc": "14 урона, +9 по цели в инее или льду. Союзник: энергия +2."},
	"Кулак стражи": {"dmg": 9, "ally_block": 6, "up_desc": "9 урона +1 за силу боя. Союзник: блок +6."},
	"Молот союза": {"dmg": 14, "ally_strength": 1, "up_desc": "14 урона. Сила +1. Союзник: сила +1. Сжигается."},
	"Два штандарта": {"strength": 3, "ally_block": 12, "up_desc": "Блок 8. Сила +3. Союзник: блок +12. Сжигается."},
	"Кость дозорного": {"block": 5, "ally_block": 6, "up_desc": "Блок 5 + результат d6. Союзник: блок +6."},
	"Парный риск": {"dmg": 8, "ally_draw": 2, "up_desc": "8 урона + сумма двух d6. Союзник: добор +2."},
	"Грань согласия": {"dmg": 6, "ally_energy": 2, "up_desc": "6 урона + результат d20. Союзник: энергия +2. Сжигается."},
	"Общая выручка": {"dmg": 8, "ally_block": 7, "up_desc": "8 урона, +4 монеты. Союзник: блок +7. Сжигается."},
	"Щит казначея": {"block": 7, "ally_draw": 1, "up_desc": "Блок 7 +1 за 25 монет (до +8). Союзник: добор +1."},
	"Венец на двоих": {"dmg": 12, "ally_strength": 2, "up_desc": "12 урона +2 за 25 монет (до +12). Союзник: сила +2. Сжигается."},
}
# ============================ СНАРЯЖЕНИЕ ============================

const EQUIP_DEFS := {
"Меч бродяги":{"slot":"weapon","val":2,"desc":"+2 урона","rarity":"common"},
"Клинок бездны":{"slot":"weapon","val":4,"desc":"+4 урона","rarity":"epic"},
"Кольчуга":{"slot":"armor","val":3,"desc":"+3 блока/ход","rarity":"rare"},
"Рунная броня":{"slot":"armor","val":6,"desc":"+6 блока/ход","rarity":"epic"},
"Амулет жизни":{"slot":"amulet","val":10,"desc":"+10 макс. HP","rarity":"rare"},
"Кольцо ярости":{"slot":"ring","val":1,"desc":"+1 энергии каждый ход","rarity":"rare"},
"Руна огня":{"slot":"rune","val":1,"desc":"+1 урона","rarity":"common"},
"Руна льда":{"slot":"rune","val":20,"desc":"20% заморозки","rarity":"rare"},
"Руна крови":{"slot":"rune","val":1,"desc":"+1 HP/ход","rarity":"rare"},
"Руна мощи":{"slot":"rune","val":3,"desc":"+1 энергии каждый ход","rarity":"epic"},
"Ржавый меч":{"slot":"weapon","val":1,"desc":"+1 урона","rarity":"common"},
"Деревянный посох":{"slot":"weapon","val":1,"desc":"+1 урона и +1 блока","rarity":"common"},
"Кинжал":{"slot":"weapon","val":1,"desc":"+1 урона атаки","rarity":"common"},
"Стальной меч":{"slot":"weapon","val":2,"desc":"+2 урона","rarity":"rare"},
"Боевой топор":{"slot":"weapon","val":3,"desc":"+3 урона атаки","rarity":"rare"},
"Копьё охотника":{"slot":"weapon","val":2,"desc":"+2 урона, пробивает блок","rarity":"rare"},
"Посох огня":{"slot":"weapon","val":2,"desc":"+2 урона атаки и +2 поджога при попадании","rarity":"rare"},
"Меч короля":{"slot":"weapon","val":5,"desc":"+5 урона","rarity":"epic"},
"Коса жнеца":{"slot":"weapon","val":4,"desc":"+4 урона атаки и лечение на 2 HP при попадании","rarity":"epic"},
"Экскалибур":{"slot":"weapon","val":6,"desc":"+6 урона и +5 макс. HP","rarity":"legendary"},
"Клинок богов":{"slot":"weapon","val":6,"desc":"+6 урона, крит 12%","rarity":"legendary"},
"Кожаная куртка":{"slot":"armor","val":2,"desc":"+2 блока/ход","rarity":"common"},
"Тканевая роба":{"slot":"armor","val":1,"desc":"+1 блока и +1 добора","rarity":"common"},
"Чешуйчатый доспех":{"slot":"armor","val":4,"desc":"+4 блока/ход","rarity":"rare"},
"Мантия мага":{"slot":"armor","val":2,"desc":"+2 блока и +1 добора","rarity":"rare"},
"Доспех титана":{"slot":"armor","val":6,"desc":"+6 блока/ход","rarity":"epic"},
"Броня дракона":{"slot":"armor","val":6,"desc":"+6 блока и +2 макс. HP","rarity":"epic"},
"Броня богов":{"slot":"armor","val":8,"desc":"+8 блока и +5 макс. HP","rarity":"legendary"},
"Доспех абсолютной защиты":{"slot":"armor","val":9,"desc":"+9 блока/ход","rarity":"legendary"},
"Броня вечности":{"slot":"armor","val":6,"desc":"+6 блока и +1 HP/ход","rarity":"legendary"},
"Плащ тени":{"slot":"armor","val":3,"desc":"+3 блока и 10% уклонения","rarity":"rare"},
"Амулет удачи":{"slot":"amulet","val":1,"desc":"+1 золота за убийство","rarity":"common"},
"Оберег":{"slot":"amulet","val":2,"desc":"+2 макс. HP","rarity":"common"},
"Амулет силы":{"slot":"amulet","val":2,"desc":"+2 силы","rarity":"rare"},
"Амулет мудрости":{"slot":"amulet","val":1,"desc":"+1 добора/ход","rarity":"rare"},
"Амулет бессмертия":{"slot":"amulet","val":15,"desc":"+15 макс. HP","rarity":"epic"},
"Амулет ярости":{"slot":"amulet","val":3,"desc":"+3 силы","rarity":"epic"},
"Амулет провидца":{"slot":"amulet","val":1,"desc":"+1 добора/ход","rarity":"epic"},
"Амулет богов":{"slot":"amulet","val":15,"desc":"+15 макс. HP и +3 силы","rarity":"legendary"},
"Амулет Сердце бездны":{"slot":"amulet","val":1,"desc":"+1 энергии/ход","rarity":"legendary"},
"Медное кольцо":{"slot":"ring","val":1,"desc":"+1 золота за победу","rarity":"common"},
"Кольцо удачи":{"slot":"ring","val":5,"desc":"+5% крит","rarity":"common"},
"Кольцо силы":{"slot":"ring","val":2,"desc":"+2 силы","rarity":"rare"},
"Кольцо защиты":{"slot":"ring","val":2,"desc":"+2 блока/ход","rarity":"rare"},
"Кольцо мастера":{"slot":"ring","val":3,"desc":"+3 силы и +3 блока","rarity":"epic"},
"Кольцо жизни":{"slot":"ring","val":2,"desc":"+2 HP/ход","rarity":"epic"},
"Перстень огня":{"slot":"ring","val":3,"desc":"Атаки +3 поджога","rarity":"epic"},
"Кольцо богов":{"slot":"ring","val":5,"desc":"+5 силы","rarity":"legendary"},
"Кольцо вечности":{"slot":"ring","val":2,"desc":"+2 HP/ход и +1 энергии/ход","rarity":"legendary"},
"Руна земли":{"slot":"rune","val":1,"desc":"+1 блока/ход","rarity":"common"},
"Руна молнии":{"slot":"rune","val":2,"desc":"Критический урон ×2,25 вместо ×2","rarity":"rare"},
"Руна смерти":{"slot":"rune","val":5,"desc":"+5 урона по врагам с 25% HP или меньше","rarity":"epic"},
"Руна защиты":{"slot":"rune","val":3,"desc":"+3 блока/ход","rarity":"epic"},
"Руна богов":{"slot":"rune","val":5,"desc":"+5 урона и +5 блока","rarity":"legendary"},
"Руна вечности":{"slot":"rune","val":1,"desc":"+1 энергии/ход","rarity":"legendary"},
"Проклятый кинжал":{"slot":"weapon","val":4,"desc":"+4 к урону. Покупка навсегда добавляет в колоду случайное проклятие.","rarity":"epic","cursed":true},
"Клинок шепота":{"slot":"weapon","val":5,"desc":"+5 к урону. Покупка навсегда добавляет в колоду случайное проклятие.","rarity":"epic","cursed":true},
"Доспех пепла":{"slot":"armor","val":7,"desc":"+7 блока/ход. Покупка навсегда добавляет в колоду случайное проклятие.","rarity":"epic","cursed":true},
"Амулет забвения":{"slot":"amulet","val":12,"desc":"+12 макс. HP. Покупка навсегда добавляет в колоду случайное проклятие.","rarity":"epic","cursed":true},
"Кольцо голода":{"slot":"ring","val":4,"desc":"+4 силы. Покупка навсегда добавляет в колоду случайное проклятие.","rarity":"epic","cursed":true},
"Руна трещины":{"slot":"rune","val":4,"desc":"+4 к урону и +2 блока/ход. Покупка навсегда добавляет в колоду случайное проклятие.","rarity":"epic","cursed":true},
}

const EQUIP_COLORS := {"weapon":Color("e0563f"),"armor":Color("5aa8d8"),"amulet":Color("5ec27a"),"ring":Color("d8a83a"),"rune":Color("b45adf")}

const RARITY_COLORS := {"common":Color("a8a8a8"),"uncommon":Color("5ec27a"),"rare":Color("5aa8ff"),"epic":Color("c45adf"),"legendary":Color("ffa030")}

const RARITY_NAMES := {"common":"Обычная","uncommon":"Необычная","rare":"Редкая","epic":"Эпическая","legendary":"Легендарная"}

const RUNE_ICONS := {"Руна огня":"flame","Руна льда":"ice","Руна крови":"poison","Руна мощи":"bolt","Руна земли":"shield","Руна молнии":"bolt","Руна смерти":"sword","Руна защиты":"shield2","Руна богов":"flame","Руна вечности":"vortex"}

const EQUIP_PASSIVES := {
	"Меч бродяги":{"attack":2}, "Клинок бездны":{"attack":4}, "Ржавый меч":{"attack":1}, "Деревянный посох":{"attack":1,"block":1},
	"Кинжал":{"attack":1}, "Стальной меч":{"attack":2}, "Боевой топор":{"attack":3}, "Копьё охотника":{"attack":2,"pierce":1},
	"Посох огня":{"attack":2,"burn":2}, "Меч короля":{"attack":5}, "Коса жнеца":{"attack":4,"lifesteal":2}, "Экскалибур":{"attack":6,"max_hp":5}, "Клинок богов":{"attack":6,"crit":0.12},
	"Кольчуга":{"block":3}, "Рунная броня":{"block":6}, "Кожаная куртка":{"block":2}, "Тканевая роба":{"block":1,"draw":1},
	"Чешуйчатый доспех":{"block":4}, "Мантия мага":{"block":2,"draw":1}, "Доспех титана":{"block":6}, "Броня дракона":{"block":6,"max_hp":2},
	"Броня богов":{"block":8,"max_hp":5}, "Доспех абсолютной защиты":{"block":9}, "Броня вечности":{"block":6,"regen":1}, "Плащ тени":{"block":3,"dodge":0.10},
	"Амулет жизни":{"max_hp":10}, "Амулет удачи":{"gold_kill":1}, "Оберег":{"max_hp":2}, "Амулет силы":{"strength":2}, "Амулет мудрости":{"draw":1},
	"Амулет бессмертия":{"max_hp":15}, "Амулет ярости":{"strength":3}, "Амулет провидца":{"draw":1}, "Амулет богов":{"max_hp":15,"strength":3}, "Амулет Сердце бездны":{"energy":1},
	"Кольцо ярости":{"energy":1}, "Медное кольцо":{"gold_win":1}, "Кольцо удачи":{"crit":0.05}, "Кольцо силы":{"strength":2}, "Кольцо защиты":{"block":2},
	"Кольцо мастера":{"strength":3,"block":3}, "Кольцо жизни":{"regen":2}, "Перстень огня":{"burn":3}, "Кольцо богов":{"strength":5}, "Кольцо вечности":{"regen":2,"energy":1},
	"Руна огня":{"attack":1}, "Руна льда":{"freeze":0.20}, "Руна крови":{"regen":1}, "Руна мощи":{"energy":1}, "Руна земли":{"block":1},
	"Руна молнии":{"crit_damage":0.25}, "Руна смерти":{"execute":5}, "Руна защиты":{"block":3}, "Руна богов":{"attack":5,"block":5}, "Руна вечности":{"energy":1},
	"Проклятый кинжал":{"attack":4}, "Клинок шепота":{"attack":5}, "Доспех пепла":{"block":7},
	"Амулет забвения":{"max_hp":12}, "Кольцо голода":{"strength":4}, "Руна трещины":{"attack":4,"block":2}
}

const EQUIP_SLOTS_ORDER := ["weapon","armor","amulet","ring","rune"]

const EQUIP_SLOT_NAMES := {"weapon":"Оружие","armor":"Броня","amulet":"Амулет","ring":"Кольцо","rune":"Руна"}
# ============================ ЗЕЛЬЯ ============================

const POTION_DEFS := {
	"Ядовитая склянка":{"icon":"poison","color":Color("7ac74f"),"desc":"6 яда врагу","eff":"poison","val":6,"price":32},
	"«Я»-энергетик":{"icon":"bolt","color":Color("ffd84a"),"desc":"+2 энергии","eff":"energy","val":2,"price":45},
	"Эликсир второй жизни":{"icon":"heart","color":Color("ff5a8a"),"desc":"+20 HP","eff":"heal","val":20,"price":35},
	"Зелье силы":{"icon":"rage","color":Color("e8483f"),"desc":"+3 силы","eff":"strength","val":3,"price":40},
	"Дымовая бомба":{"icon":"weak","color":Color("9a9aa8"),"desc":"Обычные враги пропускают 1 ход; боссы ослабляются","eff":"freeze","val":1,"price":45},
	"Малое зелье жизни":{"icon":"heart","color":Color("e56b79"),"desc":"Восстановить 30% макс. HP","eff":"heal_percent","val":0.30,"price":35},
	"Большое зелье жизни":{"icon":"heart","color":Color("f08a9b"),"desc":"Восстановить 50% макс. HP","eff":"heal_percent","val":0.50,"price":60},
	"Каменная настойка":{"icon":"shield2","color":Color("9b9ba8"),"desc":"+15 блока в этом бою","eff":"block","val":15,"price":30},
	"Настой шипов":{"icon":"shield","color":Color("a9b36b"),"desc":"+5 шипов в этом бою","eff":"thorns","val":5,"price":32},
	"Слеза очищения":{"icon":"heart","color":Color("83d9d2"),"desc":"Снимает яд, ожог и слабость","eff":"cleanse","val":1,"price":30},
	"Бомба слизи":{"icon":"poison","color":Color("7ac74f"),"desc":"Наложить 8 яда всем врагам","eff":"poison_all","val":8,"price":45},
	"Огненная бомба":{"icon":"flame","color":Color("ff8c3a"),"desc":"Наложить 6 поджога всем врагам","eff":"burn_all","val":6,"price":42},
	"Кровавая игла":{"icon":"dagger","color":Color("bd405a"),"desc":"Наложить 6 кровотечения всем врагам","eff":"bleed_all","val":6,"price":42},
	"Эликсир концентрации":{"icon":"bolt","color":Color("ffd84a"),"desc":"Добрать 3 карты","eff":"draw","val":3,"price":38},
	"Зелье точности":{"icon":"rage","color":Color("d5b45a"),"desc":"+25% крит. шанса в этом бою","eff":"crit","val":0.25,"price":40},
	"Зелье тени":{"icon":"weak","color":Color("8984c8"),"desc":"+25% уклонения в этом бою","eff":"dodge","val":0.25,"price":45},
	"Эликсир вампира":{"icon":"heart","color":Color("b84e70"),"desc":"Атаки лечат 4 HP в этом бою","eff":"lifesteal","val":4,"price":48},
	"Настой регенерации":{"icon":"heart","color":Color("5ec27a"),"desc":"+5 HP в начале хода в этом бою","eff":"regen","val":5,"price":50},
	"Зелье ярости":{"icon":"rage","color":Color("e8483f"),"desc":"+6 силы в этом бою","eff":"strength","val":6,"price":60},
	"Эликсир разрушения":{"icon":"sword","color":Color("d66a4f"),"desc":"Двойной урон до конца боя","eff":"double_damage","val":1,"price":95},
	"Пыль уязвимости":{"icon":"weak","color":Color("b8b83a"),"desc":"Все враги получают уязвимость на 2 хода","eff":"vulnerability","val":2,"price":40},
	"Ледяная фляга":{"icon":"ice","color":Color("6fd8ff"),"desc":"Обычные враги пропускают 1 ход; боссы ослабляются","eff":"freeze","val":1,"price":45},
	"Слабительный дым":{"icon":"weak","color":Color("a3a3b6"),"desc":"Урон врагов -3 до конца боя","eff":"weaken","val":3,"price":45},
	"Кровавый эликсир":{"icon":"heart","color":Color("b33d55"),"desc":"+10 макс. HP и восстановить 10 HP","eff":"max_hp","val":10,"price":70},
	"Настой маны":{"icon":"bolt","color":Color("6db7ed"),"desc":"+2 энергии сейчас","eff":"energy","val":2,"price":40},
	"Зелье прорыва":{"icon":"pierce","color":Color("c8a850"),"desc":"Следующие 3 атаки игнорируют блок","eff":"pierce","val":3,"price":40},
	"Зелье охотника":{"icon":"dagger","color":Color("d27b54"),"desc":"Нанести 12 урона самому слабому врагу","eff":"execute","val":12,"price":38},
	"Эликсир выносливости":{"icon":"shield2","color":Color("8ba2b0"),"desc":"+1 максимальная энергия на этот бой","eff":"max_energy","val":1,"price":90},
	"Зелье отражения":{"icon":"shield","color":Color("82b6c8"),"desc":"+8 шипов в этом бою","eff":"thorns","val":8,"price":45},
	"Эликсир ясности":{"icon":"bolt","color":Color("c6d9f0"),"desc":"Сбросить слабость и добрать 2 карты","eff":"clarity","val":2,"price":35},
	"Гранатовый настой":{"icon":"flame","color":Color("bd7548"),"desc":"Наложить 4 поджога всем врагам и получить 4 блока","eff":"burn_block","val":4,"price":38},
	"Грозовая колба":{"icon":"bolt","color":Color("f2d85a"),"desc":"Нанести 8 урона всем врагам","eff":"damage_all","val":8,"price":50},
	"Настой бастиона":{"icon":"shield2","color":Color("8ba2b0"),"desc":"Получить 10 блока и 4 шипа","eff":"guard","val":10,"extra":4,"price":42},
	"Эликсир импульса":{"icon":"bolt","color":Color("75c8e8"),"desc":"Получить 2 энергии и добрать 2 карты","eff":"energy_draw","val":2,"price":60},
	"Зелье крепкой крови":{"icon":"heart","color":Color("a83d56"),"desc":"Восстановить 8 HP и получить 8 блока","eff":"fortify","val":8,"price":45},
	"Масло-растопка":{"icon":"flame","color":Color("d8a04a"),"desc":"Облить всех врагов маслом (1) и наложить 3 поджога","eff":"oil_burn","val":3,"oil":1,"arch":"fire","price":45},
	"Эссенция пепла":{"icon":"flame","color":Color("c98a52"),"desc":"Сжечь 2 верхние карты колоды: за каждую 7 урона случайному врагу","eff":"ash_burst","val":7,"count":2,"arch":"burn","price":50},
	"Эхо-эликсир":{"icon":"bolt","color":Color("9fc8e8"),"desc":"Вернуть 2 случайные карты из сброса в руку","eff":"echo_return","val":2,"arch":"discard","price":45},
	"Чумной катализатор":{"icon":"poison","color":Color("5fae3a"),"desc":"Удвоить яд на всех врагах","eff":"poison_double","val":2,"arch":"poison","price":70},
	"Броня гиганта":{"icon":"shield2","color":Color("6f8fb0"),"desc":"12 блока; блок не сгорает в конце этого хода","eff":"keep_block","val":12,"arch":"guard","price":55},
	"Кровь гарпии":{"icon":"heart","color":Color("c0405e"),"desc":"4 кровотечения всем врагам и +4 HP за каждого кровоточащего","eff":"bleed_heal","val":4,"arch":"blood","price":50},
	"Чёрная желчь":{"icon":"rage","color":Color("5a2a6e"),"desc":"+2 силы в этом бою за каждое проклятие в руке","eff":"curse_rage","val":2,"arch":"curse","cursed":true,"price":40},
	"Отвар отлучения":{"icon":"shield","color":Color("7a4a98"),"desc":"Сжечь все проклятия из руки: +6 блока за каждое","eff":"curse_purge","val":6,"arch":"curse","cursed":true,"price":40},
	"Слёзы Бездны":{"icon":"bolt","color":Color("8a3ac8"),"desc":"+3 энергии сейчас, но в колоду навсегда добавляется проклятие","eff":"abyss_energy","val":3,"arch":"curse","cursed":true,"price":35},
}

const MAX_POTIONS := 5

const RELICS := {
	"Шестерня Фёдора":{"desc":"В начале каждого хода +1 энергия и +4 блока. Шестерня наконец-то работает.","rarity":"epic","eff":"fedor_gear","val":1,"obtain":"Механик лифтов Фёдор"},
	"Сердце дракона":{"desc":"+15 к максимальному HP.","rarity":"rare","eff":"max_hp","val":15,"obtain":"Боссы и сундуки"},
	"Кровавый камень":{"desc":"Восстанавливает 6 HP после каждого боя.","rarity":"common","eff":"end_heal","val":6,"obtain":"События"},
	"Грааль":{"desc":"После победы над боссом восстанавливает 35% максимального HP.","rarity":"legendary","eff":"floor_heal","val":35,"obtain":"Боссы"},
	"Пепел феникса":{"desc":"1 раз за забег: при смерти возрождает с 50% HP.","rarity":"rare","eff":"revive","val":50,"obtain":"Элитные враги"},
	"Книга тайн":{"desc":"+1 карта в начале каждого хода.","rarity":"epic","eff":"draw","val":1,"obtain":"Боссы"},
	"Песочные часы":{"desc":"В первый ход каждого боя +2 карты.","rarity":"common","eff":"opening_draw","val":2,"obtain":"Сундуки"},
	"Скипетр рассвета":{"desc":"В первый ход каждого боя +2 энергии.","rarity":"rare","eff":"opening_energy","val":2,"obtain":"Элитные враги"},
	"Ключ вселенной":{"desc":"Раз за бой: в первый ход все карты стоят 0.","rarity":"legendary","eff":"free_turn","val":1,"obtain":"Секретное событие"},
	"Жетон кладоискателя":{"desc":"+10 Я-коинов за каждую победу.","rarity":"common","eff":"gold","val":10,"obtain":"События"},
	"Купеческая печать":{"desc":"Скидка 15% на всё в обычном магазине.","rarity":"rare","eff":"shop_discount","val":15,"obtain":"Магазин"},
	"Лампа судьи":{"desc":"Первый удар в каждом бою наносит +12 урона.","rarity":"common","eff":"first_hit","val":12,"obtain":"Обычные бои"},
	"Сапфировая мантия":{"desc":"Один удар врага не снимает больше 20 HP.","rarity":"epic","eff":"damage_cap","val":20,"obtain":"Боссы"},
	"Плащ теней":{"desc":"10% шанс уклониться от атаки.","rarity":"rare","eff":"dodge","val":10,"obtain":"Сундуки"},
	"Нить судьбы":{"desc":"+10% к шансу критического удара.","rarity":"rare","eff":"crit","val":10,"obtain":"Секретные события"},
	"Меч короля Артура":{"desc":"Атаки наносят +4 урона.","rarity":"legendary","eff":"weapon_dmg","val":4,"obtain":"Секретное событие"},
	"Пламенное сердце":{"desc":"+2 HP в начале каждого хода.","rarity":"epic","eff":"regen","val":2,"obtain":"Боссы"},
	"Ледяное сердце":{"desc":"Атаки с шансом 12% замораживают цель (босса — ослабляют).","rarity":"rare","eff":"freeze_chance","val":12,"obtain":"Ледяные пещеры"},
	"Рог берсерка":{"desc":"+1 сила до конца боя за каждого убитого врага.","rarity":"rare","eff":"kill_strength","val":1,"obtain":"Элитные враги","arch":"strength"},
	"Маска кровопийцы":{"desc":"Каждая атака лечит 2 HP.","rarity":"rare","eff":"lifesteal","val":2,"obtain":"Элитные враги","arch":"blood"},
	"Кровавый шип":{"desc":"Атаки накладывают +2 кровотечения.","rarity":"rare","eff":"atk_bleed","val":2,"obtain":"Алтари крови","arch":"blood"},
	"Щит Ахиллеса":{"desc":"+6 блока в начале каждого хода.","rarity":"legendary","eff":"stone","val":6,"obtain":"Финальный босс","arch":"guard"},
	"Медное зеркало":{"desc":"Возвращает 4 урона атакующему.","rarity":"common","eff":"thorns","val":4,"obtain":"Магазин","arch":"guard"},
	"Печать бастиона":{"desc":"В конце хода 30% неиспользованного блока переходит на следующий ход.","rarity":"epic","eff":"block_retain_pct","val":30,"obtain":"Боссы","arch":"guard"},
	"Наруч стража":{"desc":"Карты Стража дают +3 блока.","rarity":"rare","eff":"guard_bonus","val":3,"obtain":"Сундуки","arch":"guard"},
	"Клык отравителя":{"desc":"Атаки накладывают +2 яда.","rarity":"rare","eff":"atk_poison","val":2,"obtain":"События болот","arch":"poison"},
	"Чумной фонарь":{"desc":"В начале боя все враги получают 4 яда.","rarity":"common","eff":"battle_poison","val":4,"obtain":"Грибные гроты","arch":"poison"},
	"Реторта алхимика":{"desc":"Яд на врагах наносит +1 урона каждый ход.","rarity":"epic","eff":"poison_aura","val":1,"obtain":"Секретные комнаты","arch":"poison"},
	"Угольный оберег":{"desc":"Атаки накладывают +2 поджога.","rarity":"rare","eff":"atk_burn","val":2,"obtain":"Сундуки кузни","arch":"fire"},
	"Масляная лампа":{"desc":"В начале боя все враги облиты маслом (1 заряд).","rarity":"common","eff":"battle_oil","val":1,"obtain":"Кузня бездны","arch":"fire"},
	"Кузнечный горн":{"desc":"Поджог на врагах наносит +2 урона каждый ход.","rarity":"epic","eff":"burn_aura","val":2,"obtain":"Боссы","arch":"fire"},
	"Погребальная урна":{"desc":"Каждая сожжённая карта даёт +3 блока.","rarity":"rare","eff":"ash_block","val":3,"obtain":"Катакомбы","arch":"burn"},
	"Пепельное перо":{"desc":"Первая сожжённая за бой карта возвращается в руку.","rarity":"epic","eff":"ash_return","val":1,"obtain":"Элитные враги","arch":"burn"},
	"Перчатка шулера":{"desc":"Каждая сброшенная эффектом карта наносит 2 урона случайному врагу.","rarity":"rare","eff":"discard_dmg","val":2,"obtain":"События","arch":"discard"},
	"Кость фокусника":{"desc":"Первый сброс за ход даёт +1 энергию.","rarity":"epic","eff":"discard_energy","val":1,"obtain":"Секретные комнаты","arch":"discard"},
	"Венец тьмы":{"desc":"+4 силы навсегда, но −10 к максимальному HP.","rarity":"legendary","eff":"dark_crown","val":4,"obtain":"Тёмный Магазинчик","arch":"curse","cursed":true},
	"Клинок жертвы":{"desc":"Атаки +20% урона, но каждая отнимает 2 HP.","rarity":"rare","eff":"risk_dmg","val":20,"obtain":"Тёмный Магазинчик","arch":"curse","cursed":true},
	"Корона мученика":{"desc":"+1 энергия каждый ход, но −2 HP в начале хода.","rarity":"epic","eff":"risky_energy","val":1,"obtain":"Тёмный Магазинчик","arch":"curse","cursed":true},
	"Чёрный ковчег":{"desc":"В начале боя +1 сила за каждое проклятие в колоде (до +6).","rarity":"epic","eff":"curse_strength","val":6,"obtain":"Тёмный Магазинчик","arch":"curse","cursed":true},
	"Кровь Бездны":{"desc":"В начале хода +4 блока за каждое проклятие в руке.","rarity":"rare","eff":"curse_block","val":4,"obtain":"Тёмный Магазинчик","arch":"curse","cursed":true},
	"Проклятая монета":{"desc":"+18 Я-коинов за победу, но после каждого босса в колоду навсегда добавляется проклятие.","rarity":"rare","eff":"cursed_coin","val":18,"obtain":"Тёмный Магазинчик","arch":"curse","cursed":true},
	"Кость предка": {"desc": "+1 очко к каждому броску кости (d6, d20 и d100).", "rarity": "common", "eff": "dice_plus", "val": 1, "obtain": "Испытания", "arch": "dice"},
	"Стакан шулера": {"desc": "+1 бесплатный перебросок кости за бой.", "rarity": "rare", "eff": "dice_reroll", "val": 1, "obtain": "Испытания, Зал предков", "arch": "dice"},
	"Тяжёлая кость": {"desc": "Минимальная грань кубика — 2 из 6 (на d20 — 5, на d100 — 18).", "rarity": "rare", "eff": "dice_floor", "val": 2, "obtain": "Зал предков", "arch": "dice"},
	"Кубок Азарта": {"desc": "+15% к шансу «звёздного» броска: максимальная грань кости считается дважды.", "rarity": "epic", "eff": "dice_crit_pct", "val": 15, "obtain": "Испытания", "arch": "dice"},
	"Сердце игрока": {"desc": "Каждый бросок кости (d6, d20 или d100) лечит 1 HP.", "rarity": "epic", "eff": "dice_heal", "val": 1, "obtain": "Архив", "arch": "dice"},
	"Серебряный кубок": {"desc": "Первая карта-бросок каждого хода бросает на одну кость больше.", "rarity": "legendary", "eff": "dice_extra", "val": 1, "obtain": "Испытания", "arch": "dice"},
	"Золотой зуб": {"desc": "+6 монет после каждой победы в бою.", "rarity": "common", "eff": "gold_victory", "val": 6, "obtain": "Испытания", "arch": "gold"},
	"Тяжёлый кошель": {"desc": "+1 к урону атак за каждые 50 монет в кошельке (не больше +6).", "rarity": "common", "eff": "gold_atk", "val": 1, "obtain": "Испытания", "arch": "gold"},
	"Копилка Мидаса": {"desc": "После боя кошелёк прирастает на 5% (не больше 10 монет).", "rarity": "rare", "eff": "gold_interest_relic", "val": 5, "obtain": "Испытания", "arch": "gold"},
	"Печать торговца": {"desc": "Цены в магазинах ниже на 10%.", "rarity": "rare", "eff": "shop_discount", "val": 10, "obtain": "Испытания", "arch": "gold"},
	"Золотая броня": {"desc": "+1 блока в начале боя за каждые 25 монет (не больше +10).", "rarity": "epic", "eff": "gold_armor", "val": 1, "obtain": "Архив", "arch": "gold"},
	"Венец Мидаса": {"desc": "Карты Золота на 25% сильнее. +8 монет после победы.", "rarity": "legendary", "eff": "gold_card_pct", "val": 25, "obtain": "Испытания", "arch": "gold"},
	"Зимний осколок": {"desc": "+12% к шансу заморозить врага атакой.", "rarity": "rare", "eff": "freeze_chance", "val": 12, "obtain": "Испытания", "arch": "ice"},
	"Сердце стужи": {"desc": "+8% к уклонению.", "rarity": "epic", "eff": "dodge", "val": 8, "obtain": "Испытания", "arch": "ice"},
	"Кубок силы": {"desc": "+2 к урону оружия.", "rarity": "rare", "eff": "weapon_dmg", "val": 2, "obtain": "Испытания", "arch": "strength"},
	"Пояс гиганта": {"desc": "+14 к максимальному HP.", "rarity": "epic", "eff": "max_hp", "val": 14, "obtain": "Архив", "arch": "strength"},
	"Нить двоих": {"desc": "Кооп: каждая ваша карта с блоком даёт напарнику ещё +2 блока.", "rarity": "rare", "eff": "coop_thread", "val": 2, "obtain": "Только кооператив", "coop": true},
	"Кубок братства": {"desc": "Кооп: в начале каждого боя +1 силы вам и напарнику.", "rarity": "epic", "eff": "coop_goblet", "val": 1, "obtain": "Только кооператив", "coop": true},
	"Знамя союза": {"desc": "Кооп: каждый ход +3 блока вам и напарнику.", "rarity": "rare", "eff": "coop_banner", "val": 3, "obtain": "Только кооператив", "coop": true},
	"Походная фляга": {"desc": "Кооп: после каждого боя лечит вас и напарника на 4.", "rarity": "common", "eff": "coop_flask", "val": 4, "obtain": "Только кооператив", "coop": true},
	"Колокол павших": {"desc": "Кооп: воскрешение у костра дешевле на 50 Я-коинов; пока напарник пал, вы получаете +1 энергии каждый ход.", "rarity": "rare", "eff": "coop_bell", "val": 1, "obtain": "Только кооператив", "coop": true},
	"Кольца союза": {"desc": "Кооп: каждая карта, помогающая напарнику, даёт вам добор 1.", "rarity": "epic", "eff": "coop_rings", "val": 1, "obtain": "Только кооператив", "coop": true},
	"Щит побратимов": {"desc": "Кооп: +10 к максимальному здоровью; пока напарник жив, каждый ход +2 блока.", "rarity": "rare", "eff": "max_hp", "val": 10, "obtain": "Только кооператив", "coop": true},
}

const ACHIEVEMENTS := {
"first_blood":{"name":"Первая кровь","desc":"Одержать первую победу"},
"boss_slayer":{"name":"Убийца боссов","desc":"Победить первого босса"},
"boss_x3":{"name":"Гроза бездны","desc":"Победить 3-х боссов"},
"rich":{"name":"Богач","desc":"Накопить 300 Я-коинов"},
"cursed":{"name":"Проклятый","desc":"Впервые принять проклятие"},
"collector":{"name":"Коллекционер","desc":"Собрать полный комплект снаряжения"},
"friend":{"name":"Не один","desc":"Найти спутника"},
"upgrader":{"name":"Мастер клинка","desc":"Улучшить карту у костра"},
"survivor":{"name":"Выживший","desc":"Дойти до 10-го этажа"},
"clean":{"name":"Чистые руки","desc":"Победить без проклятий в колоде"},
"story_start":{"name":"Начало пути","desc":"Начать первый забег"},
"boss_2":{"name":"Второй шаг","desc":"Победить 2-х боссов"},
"boss_4":{"name":"Покоритель","desc":"Победить 4-х боссов"},
"boss_8":{"name":"Легенда","desc":"Победить 8 боссов"},
"floor_100":{"name":"На вершине","desc":"Дойти до 100-го этажа"},
"ending_good":{"name":"Светлый финал","desc":"Достичь хорошей концовки"},
"ending_true":{"name":"Истинное сияние","desc":"Открыть истинную концовку Замка Тысячелетия"},
"ending_neutral":{"name":"На грани","desc":"Достичь нейтральной концовки"},
"ending_bad":{"name":"Падение","desc":"Погибнуть в финале"},
"ending_dark":{"name":"Пучина тьмы","desc":"Погрязнуть в тьме: погибнуть или победить с 5+ проклятиями"},
"relic_5":{"name":"Собиратель реликвий","desc":"Собрать 5 реликвий"},
"relic_10":{"name":"Хранитель мощи","desc":"Собрать 10 реликвий"},
"relic_20":{"name":"Владыка реликвий","desc":"Собрать все 41 реликвию за один забег"},
"companion_1":{"name":"Первый друг","desc":"Найти первого спутника"},
"companion_3":{"name":"Отряд","desc":"Собрать 3-х спутников"},
"companion_5":{"name":"Братство","desc":"Собрать всех 5 спутников"},
"quest_done":{"name":"Верный союзник","desc":"Завершить квест спутника"},
"quest_3":{"name":"Наставник","desc":"Завершить 3 квеста"},
"quest_all":{"name":"Легендарный вождь","desc":"Выполнить 15 поручений и квестов спутников"},
"cards_50":{"name":"Картёжник","desc":"Собрать 50 разных карт"},
"cards_100":{"name":"Мастер карт","desc":"Собрать 100 разных карт"},
"cards_200":{"name":"Коллекционер карт","desc":"Собрать 200 разных карт"},
"equip_10":{"name":"Снаряжён","desc":"Собрать 10 предметов"},
"equip_30":{"name":"Арсенал","desc":"Собрать 30 предметов"},
"equip_54":{"name":"Оружейник","desc":"Найти все 61 предмет снаряжения"},
"legendary_1":{"name":"Легендарная карта","desc":"Получить первую легендарную карту"},
"legendary_5":{"name":"Легенды","desc":"Получить 5 легендарных карт"},
"talent_1":{"name":"Первый талант","desc":"Открыть первый талант"},
"talent_all":{"name":"Мастер путей","desc":"Открыть все таланты"},
"floor_15":{"name":"Глубже некуда","desc":"Дойти до 15-го этажа"},
"floor_20":{"name":"Покоритель глубин","desc":"Дойти до 20-го этажа"},
"floor_50":{"name":"Хозяин замка","desc":"Дойти до 50-го этажа"},
"no_damage":{"name":"Неуязвимый","desc":"Пройти этаж без урона"},
"one_turn":{"name":"Мгновение","desc":"Выиграть бой в первый же ход"},
# V82: новые достижения
"blood_oath":{"name":"Плата кровью","desc":"За один бой потерять 20 HP от собственных эффектов"},
"blood_lord":{"name":"Багровый владыка","desc":"За один бой потерять 50 HP от собственных эффектов и победить"},
"curse_5":{"name":"Носитель скверны","desc":"Иметь 5 проклятий в колоде одновременно"},
"curse_10":{"name":"Сосуд Бездны","desc":"Иметь 10 проклятий в колоде одновременно"},
"dark_client":{"name":"Клиент тьмы","desc":"Совершить покупку в Тёмном Магазинчике"},
"dark_regular":{"name":"Завсегдатай тьмы","desc":"Совершить 10 покупок в Тёмном Магазинчике за всё время"},
"dice_crit":{"name":"Благосклонность судьбы","desc":"Выбросить 20 на кубике судьбы"},
"dice_fail":{"name":"Насмешка судьбы","desc":"Выбросить 1 на кубике судьбы"},
"dice_10":{"name":"Игрок в кости","desc":"Бросить кубик судьбы 10 раз"},
"board_1":{"name":"Наёмник","desc":"Взять первое поручение с доски объявлений"},
"board_10":{"name":"Гроза поручений","desc":"Выполнить 10 поручений с доски"},
"hit_50":{"name":"Сокрушитель","desc":"Нанести 50 урона одним ударом"},
"hit_100":{"name":"Удар титана","desc":"Нанести 100 урона одним ударом"},
"hit_250":{"name":"Конец света","desc":"Нанести 250 урона одним ударом"},
"one_turn_boss":{"name":"Казнь","desc":"Победить босса за 3 хода или быстрее"},
"elite_10":{"name":"Охотник на элиту","desc":"Победить 10 элит за всё время"},
"potion_25":{"name":"Алхимик","desc":"Выпить 25 зелий за всё время"},
"burn_10":{"name":"Повелитель пепла","desc":"Сжечь 10 карт за один бой"},
"lowhp_win":{"name":"На волоске","desc":"Выиграть бой, имея 5 HP или меньше"},
"full_hp_boss":{"name":"Ни царапины","desc":"Победить босса, не потеряв ни одного HP в бою"},
"gold_1000":{"name":"Казначей","desc":"Накопить 1000 Я-коинов за один забег"},
"spender":{"name":"Транжира","desc":"Потратить 3000 Я-коинов за всё время"},
"deck_40":{"name":"Толстая колода","desc":"Иметь 40 карт в колоде"},
"deck_thin":{"name":"Аскет","desc":"Победить босса, имея 12 карт или меньше"},
"runs_10":{"name":"Упрямец","desc":"Начать 10 забегов"},
"runs_50":{"name":"Вечный странник","desc":"Начать 50 забегов"},
"win_3":{"name":"Триумфатор","desc":"Победить в забеге 3 раза"},
"streak_3":{"name":"Непобедимый","desc":"Победить 3 забега подряд"},
"races_5":{"name":"Многоликий","desc":"Победить за 5 разных рас"},
"endings_all":{"name":"Летописец","desc":"Увидеть все концовки"},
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
	# Кооператив (Руни и Эйра)
	"coop_first": {"name": "Два фонаря в ночи", "desc": "Кооператив: выиграть первый бой вдвоём"},
	"coop_revive": {"name": "Рука помощи", "desc": "Кооператив: воскресить павшего напарника"},
	"coop_duelists": {"name": "Щит и меч", "desc": "Кооператив: выиграть 10 боёв вдвоём"},
	"coop_dice": {"name": "Двойной бросок", "desc": "Кооператив: оба игрока бросили кубики и событие закончилось удачно"},
	"coop_campfire": {"name": "Совет у костра", "desc": "Кооператив: пройти 5 общих событий"},
	"coop_tower": {"name": "Башня двоих", "desc": "Кооператив: дойти до 25 этажа"},
	"coop_boss": {"name": "Падение хозяина", "desc": "Кооператив: победить босса вдвоём"},
	"coop_win": {"name": "Два фонаря", "desc": "Кооператив: дойти до конца и увидеть финал"},
}

const BOSS_BONUSES := {
"hp":{"name":"Стойкость","desc":"+8 макс. HP сейчас","color":Color("5ec27a")},
"energy":{"name":"Поток силы","desc":"+1 макс. энергии","color":Color("ffd84a")},
"gold":{"name":"Кошелёк","desc":"+25 Я-коинов","color":Color("d8a83a")},
"card":{"name":"Наследие","desc":"+Метеор в колоду","color":Color("ff5a2a")},
}
# НПС-СТРАННИКИ: герои на пути рассказывают истории о замке Тысячелетия

const WANDERERS := [
{"name":"Старый картограф Яша","map":"skel","story":["Яша: «Я рисовал карты замка Тысячелетия ещё при старом Мастере. Каждая лестница была подписана его рукой».","Яша: «Когда пришла Бездна, чернила на картах почернели. Но линии остались. Иди по ним, страж».","Яша: «Если карта покажется перевёрнутой — не паникуй. Возможно, это просто я держу её вверх ногами»."],"gift":{"gold":48}},
{"name":"Бывший стражник Гоша","map":"skel","story":["Гоша: «Я стоял на юго-западной башне. Приказ был: держать свет. Я... отвлёкся на ужин».","Гоша: «Замок простил меня. Я себя — нет. Возьми мой паёк, страж. Доведи дело до конца».","Гоша: «С тех пор я не пропускаю ни одной смены. Даже когда смена — это я сам и больше никого»."],"gift":{"heal":32,"gold":18}},
{"name":"Хранительница архива Ада","map":"shaman","story":["Ада: «В архивах замка хранились все письма, что когда-либо доходили до Замка. Бездна сожгла полки, но не слова».","Ада: «Я спрятала одну страницу под корнем гриба. Она ждёт того, кто дойдёт до трона».","Ада: «И, пожалуйста, не ставь книги на пол. Даже конец света не отменяет библиотечный порядок»."],"gift":{"card_random":"rare","gold":24}},
{"name":"Певица с крыш Лика","map":"angel","story":["Лика: «Я пела на крыше замка, пока не погасли Я-фонари. Последнюю песню я не допела».","Лика: «Допой её за меня, страж. На троне Бездны. Пусть тьма узнает, как звучит рассвет».","Лика: «Не волнуйся, если не попадёшь в ноты. Здесь даже стены давно поют фальшиво»."],"gift":{"gold":58}},
{"name":"Механик лифтов Фёдор","map":"golem","story":["Фёдор: «Я чинил лифты замка. Сто этажей вверх, сто вниз. Бездна застряла между этажами — я выключил свет, чтобы она не нашла кнопку».","Фёдор: «Возьми запасную шестерню. Где-то она заведёт то, что давно стоит».","Фёдор: «И не нажимай красную кнопку. Она не запускает лифт. Она вызывает меня на работу»."],"gift":{"relic":"Шестерня Фёдора","gold":32,"heal":18}},
]

const STORY_INTRO_SCENES := [
	{"title":"I. ЗАМОК ТЫСЯЧЕЛЕТИЯ","body":"Над землёй возвышается Замок Тысячелетия. Сто этажей, десятки залов и лестницы, ведущие туда, куда обычному человеку лучше не заглядывать. Когда-то здесь работали кузницы, архивы и караульные палаты. Замок был неприступен — по крайней мере, так считали.","dialogue":"Летописец: «Здесь каждый камень помнит чьи-то шаги».","location":"Пролог · Врата замка"},
	{"title":"II. ПАДЕНИЕ","body":"Никто не знает, когда появилась Бездна. Сначала пропали служащие, затем замолчали дозорные. На нижних этажах погас свет. Катакомбы наполнились мёртвыми, споры проросли сквозь стены, лёд остановил время, а в кузнях снова заработали молоты — хотя кузнецы давно перестали быть людьми.","dialogue":"Гоша: «Приказ был держать пост. Я думал, у нас ещё будет время».","location":"Пролог · Последние дни караула"},
	{"title":"III. РУНИ","body":"Ты — Руни, последний известный страж старого караула. Ты помнишь запах оружейной стали, шаги в караульной и голос, который однажды произнёс приказ. Лицо говорившего стёрлось из памяти. Остались только слова и старый фонарь.","dialogue":"Руни: «Держи свет. Даже если однажды забудешь, ради чего».","location":"Пролог · Караульная палата"},
	{"title":"IV. ДЕСЯТЬ ОБЛАСТЕЙ","body":"Впереди десять областей замка и десять хозяев. Каждый этаж хранит часть прошлого: голоса, имена, ошибки и обещания. Спутники могут помочь тебе, но у каждого своя причина подняться выше. Некоторые знают о Руни больше, чем должны.","dialogue":"Элира: «Не всякая дверь ведёт наружу. Иногда она ведёт к воспоминанию».","location":"Пролог · Карта ста этажей"},
	{"title":"V. ПОСЛЕДНИЕ СЛОВА","body":"На вершине находится Трон Бездны. Ты не знаешь, кто сидит на нём, кем был Мастер и почему старый караул исчез. Но теперь ты знаешь главное: ни одна история не должна закончиться тем, что её имя стёрли.","dialogue":"Руни: «Сто этажей… И ни одной нормальной лестницы. Ладно. Мастер, надеюсь, ты знал, что делаешь. Я иду».","location":"Пролог · Перед первым шагом"},
]

const STORY_ARCS := [
	{"name":"Катакомбы","owner":"Смотритель Сводов","desc":"Старый караул продолжает нести службу даже после смерти. На стенах проступает знак исчезнувшего отряда.","reveal":"Первая зацепка: Руни находит знак старого караула и понимает, что стражи не просто погибли — их память удерживает замок.","from":0,"to":0,"color":Color("667b9e")},
	{"name":"Грибные гроты","owner":"Мастер Спор","desc":"Споры сохраняют голоса погибших и повторяют слова людей, которых Руни не помнит.","reveal":"Первая подсказка о Мастере: среди спор слышен голос, произносящий приказ «Держи свет», но лицо говорившего остаётся скрытым.","from":1,"to":1,"color":Color("5b9b76")},
	{"name":"Ледяные пещеры","owner":"Часовщик Мороза","desc":"Лёд удерживает последние мгновения караула. Воспоминания Руни противоречат друг другу.","reveal":"Руни видит две версии одного события: в одной караул отступил, в другой — остался. Обе памяти кажутся настоящими.","from":2,"to":2,"color":Color("78b6d5")},
	{"name":"Кузня Бездны","owner":"Кузнец Пепла","desc":"Кузни продолжают создавать оружие для Бездны. На наковальнях лежат клейма прежних защитников.","reveal":"Часть чудовищ когда-то была стражами. Их броня и оружие всё ещё носят знаки старого караула.","from":3,"to":3,"color":Color("c36a42")},
	{"name":"Кристальные шахты","owner":"Сборщик Долгов","desc":"Кристаллы записывают голоса и воспоминания. Некоторые записи старше самой Бездны.","reveal":"Катастрофа началась задолго до появления Бездны: кристаллы хранят первые нарушенные обещания замка.","from":4,"to":4,"color":Color("9b78c7")},
	{"name":"Проклятое болото","owner":"Хозяйка Топей","desc":"Топь подменяет воспоминания и заставляет путников принимать чужие сожаления за собственные.","reveal":"Руни впервые не уверен, что все его воспоминания принадлежат ему. Болото показывает прошлое, которое он никогда не проживал.","from":5,"to":5,"color":Color("76934f")},
	{"name":"Небесная крепость","owner":"Командор Небесной Стражи","desc":"В небесных камерах удерживают пленников и пропавших стражей. Здесь переплетаются истории спутников.","reveal":"Следы старого караула ведут к пленникам. Судьба сестры Лиры и других исчезнувших становится частью истории замка.","from":6,"to":6,"color":Color("8da7d9")},
	{"name":"Обитель богов","owner":"Жрец Золотой Печати","desc":"Даже боги не смогли остановить распад. Под золотыми печатями скрыта часть настоящего имени замка.","reveal":"Элира получает ключ к запретной книге: имя замка нельзя присвоить — оно принадлежит всем, кто называл его домом.","from":7,"to":7,"color":Color("c5a45a")},
	{"name":"Временной разлом","owner":"Корректор Времени","desc":"Руни встречает отражения себя — тех, кто сделал другой выбор и пришёл к иным исходам.","reveal":"Каждое отражение помнит другой приказ Мастера. Ни одно не раскрывает его личности, но все помнят обещание о свете.","from":8,"to":8,"color":Color("9a73c8")},
	{"name":"Трон Бездны","owner":"Сам Замок Тысячелетия","desc":"На вершине раскрывается связь Бездны с забытыми обещаниями стражей. Последняя дверь ведёт к голосу, который Руни так и не может назвать.","reveal":"Бездна — не просто чудовище. Это забытые обещания стражей, включая обещание самого Руни. Истина о Мастере остаётся за последней дверью.","from":9,"to":9,"color":Color("b54e5c")},
]

const BIOME_OWNERS := [
	"Смотритель Сводов", "Мастер Спор", "Часовщик Мороза", "Кузнец Пепла", "Сборщик Долгов",
	"Хозяйка Топей", "Командор Небесной Стражи", "Жрец Золотой Печати", "Корректор Времени", "Сам Замок Тысячелетия"
]

const EVENT_STORY_LINES := {
	"торговец": ["Торговец: «Монеты здесь звенят громче молитв. Не спрашивай, чьи лица чеканят на них».", "Торговец: «На этом этаже даже сдача помнит прежнего владельца»."],
	"кузнец": ["Кузнец: «Я чинил двери, пока они не начали захлопываться на тех, кто внутри».", "Кузнец: «Металл честнее Замка. Он хотя бы показывает, где сломался»."],
	"алтарь": ["Алтарь: «Плата принята. Замок всегда берёт чуть больше, чем обещает».", "Алтарь: «Не проси благословения. Здесь даже боги числятся жильцами»."],
	"знамя": ["Знамя: «Под этими цветами когда-то шли целые отряды. Никто из них не вернулся»." , "Знамя: «Ткань пережила огонь, но помнит каждого, кто держал древко»."],
	"default": ["Стены шепчут: «Каждый выбор останется в Замке дольше, чем ты».", "Руни: «Это место меняет вывески, но никогда — цену»." ]
}

## Старые названия реликвий (до V81) → новые. Используется при загрузке сохранений.
const RELIC_RENAMES := {
	"Сердце бездны":"Сердце дракона",
	"Сердце лесного духа":"Сердце дракона",
	"Жемчуг глубин":"Сердце дракона",
	"Слеза богини":"Кровавый камень",
	"Чаша прилива":"Кровавый камень",
	"Лист вечности":"Кровавый камень",
	"Амулет охотника":"Лампа судьи",
	"Знак охотника":"Лампа судьи",
	"Око бездны":"Нить судьбы",
	"Глаз сокола":"Нить судьбы",
	"Зеркало душ":"Медное зеркало",
	"Кольцо власти":"Скипетр рассвета",
	"Скипетр богов":"Скипетр рассвета",
	"Аккумулятор древних":"Шестерня Фёдора",
	"Рунный генератор":"Шестерня Фёдора",
	"Звёздный компас":"Песочные часы",
	"Книга эха":"Книга тайн",
	"Перчатка титана":"Меч короля Артура",
	"Склянка ярости":"Рог берсерка",
	"Рог ярости":"Рог берсерка",
	"Осколок бездны":"Меч короля Артура",
	"Зуб титана":"Клинок жертвы",
	"Каменная печать":"Наруч стража",
	"Камень хранителя":"Щит Ахиллеса",
	"Крыло гарпии":"Плащ теней",
	"Печать голема":"Сапфировая мантия",
	"Кровавый договор":"Кровавый шип",
	"Позолоченный зуб":"Купеческая печать",
}

const RELIC_LORE := {
	"Шестерня Фёдора":"Зубчатое сердце старого лифта. Фёдор чинил его сорок лет и наконец заставил крутиться.",
	"Сердце дракона":"Тёплый камень из груди последнего дракона катакомб. Под ладонью он всё ещё бьётся.",
	"Кровавый камень":"Печать лекаря, лечившего стражей ценой собственной крови.",
	"Грааль":"Чаша, которую боги оставили победителю. Наполняется лишь после великой битвы.",
	"Пепел феникса":"Обломок крыла, сгоревшего над самой первой башней. Он помнит, как рождаться заново.",
	"Книга тайн":"Страницы перелистываются сами и всегда открываются на нужном приёме.",
	"Песочные часы":"Первые песчинки падают медленнее остальных — хватает времени собраться с мыслями.",
	"Скипетр рассвета":"Светится только с первым лучом боя, а затем гаснет до следующей схватки.",
	"Ключ вселенной":"Открывает любую дверь — но лишь однажды за бой.",
	"Жетон кладоискателя":"Медный жетон гильдии. Сам находит монеты в карманах поверженных.",
	"Купеческая печать":"Знак торговой гильдии Замка. Лавочники при виде её становятся сговорчивее.",
	"Лампа судьи":"Её свет первым падает на врага и показывает, куда бить.",
	"Сапфировая мантия":"Ткань из застывшей воды гасит самые страшные удары.",
	"Плащ теней":"Сшит из тени, которая не захотела оставаться на стене.",
	"Нить судьбы":"Тонкая золотая нить: если потянуть вовремя, удар найдёт слабое место.",
	"Меч короля Артура":"Рукоять тёплая, словно её только что выпустила рука короля.",
	"Пламенное сердце":"Горит внутри, не обжигая, и медленно затягивает раны.",
	"Ледяное сердце":"Осколок вечной мерзлоты. Холод передаётся каждому удару.",
	"Рог берсерка":"Трубит сам после каждой победы, и кровь закипает сильнее.",
	"Маска кровопийцы":"Маска старого вампира: каждый удар возвращает немного жизни.",
	"Кровавый шип":"Шип алтаря крови. Оставляет раны, которые не хотят закрываться.",
	"Щит Ахиллеса":"Щит героя, не знавшего поражений. Каждый ход сам встаёт между вами и ударом.",
	"Медное зеркало":"Отражает не только свет, но и чужую ярость.",
	"Печать бастиона":"Каменная печать крепости: стены не рушатся до конца, а ждут следующего штурма.",
	"Наруч стража":"Наруч гвардейца Замка. Каждая стойка становится крепче.",
	"Клык отравителя":"Клык болотного змея: яд сочится с каждого удара.",
	"Чумной фонарь":"Фонарь, в котором вместо огня тлеют споры. С ним враг заболевает ещё до первого удара.",
	"Реторта алхимика":"Колба, в которой яд крепчает сам по себе.",
	"Угольный оберег":"Тлеющий уголёк в железной оправе: каждый удар оставляет искру.",
	"Масляная лампа":"Разливает масло под ноги врагам в первую же секунду боя.",
	"Кузнечный горн":"Сердце кузни Бездны. Любой огонь рядом с ним разгорается сильнее.",
	"Погребальная урна":"Пепел сожжённых карт оседает в урне и становится бронёй.",
	"Пепельное перо":"Перо феникса: первое, что сгорело, возвращается из пепла.",
	"Перчатка шулера":"Каждая сброшенная карта летит в лицо противнику.",
	"Кость фокусника":"Кость с выцарапанным тузом. Первый ловкий трюк за ход заряжает силы.",
	"Венец тьмы":"Корона, которая дарит силу и забирает жизнь.",
	"Клинок жертвы":"Клинок пьёт кровь владельца — и бьёт за это сильнее.",
	"Корона мученика":"Даёт силы ценой постоянной боли.",
	"Чёрный ковчег":"Ларец, в котором шепчут проклятия. Чем их больше, тем сильнее владелец.",
	"Кровь Бездны":"Каждое проклятие в руке застывает тёмной бронёй.",
	"Проклятая монета":"Плата за сделку, которую Замок заключил сам с собой. Богатство всегда берёт своё.",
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
	"Нить двоих":"Алая нить, связавшая двух странников у одного костра. Порвать её не смог никто.",
	"Кубок братства":"Из этого кубка пьют двое — и силы прибавляется обоим.",
	"Знамя союза":"Потрёпанное знамя отряда, которого давно нет. Но под ним по-прежнему не страшно.",
	"Походная фляга":"Фляга с двумя ремнями: один для тебя, другой для того, кто рядом.",
	"Колокол павших":"Звонит тихо, когда один из двоих остаётся один. Второй слышит и торопится.",
	"Кольца союза":"Два кольца, выкованных вместе. Одно без другого холодное.",
	"Щит побратимов":"На щите две руки, сжатые так крепко, что их не разнять.",
}

const COMPANION_ARCS := {
	"Лира":{"why":"Лира ищет сестру, исчезнувшую в небесных покоях.","goal":"На вершине она хочет открыть двери камер, где Замок держит пропавших.","ending":"Если квест Лиры завершён, в светлом финале её сестра выводит освобождённых искателей через открытые врата."},
	"Бром":{"why":"Бром оставил деревню, чтобы тени больше не могли добраться до неё через Замок.","goal":"Ему нужно сломать механизм, посылающий чудовищ вниз по шахтам.","ending":"Если квест Брома завершён, он удерживает разрушенный лифт и даёт беженцам время уйти."},
	"Ная":{"why":"Ная ищет способ исцелить стражей, которых Замок превратил в живые печати.","goal":"На вершине она хочет вернуть им имена и свободу воли.","ending":"Если квест Наи завершён, исцелённые хранители помогают разрушить проклятые печати."},
	"Тор":{"why":"Тор пришёл за честным поединком с чемпионом, которого Замок забрал у него.","goal":"Он хочет доказать, что сила не обязана служить владельцу башни.","ending":"Если квест Тора завершён, он бросает вызов новому владельцу и не даёт ему править без сопротивления."},
	"Элира":{"why":"Элира ищет запретную книгу, где записано настоящее имя Замка.","goal":"Она хочет переписать последнюю страницу истории башни.","ending":"Если квест Элиры завершён, её знание раскрывает скрытый путь к истинной концовке."},
}

const COMPANION_BIOME_BANTER := {
	"Лира":[
		"Лира: «В этих катакомбах сестра оставила знак. Я узнаю её почерк даже на камне».",
		"Лира: «Споры цепляются к тетиве. Если лук начнёт чихать, стреляйте без меня».",
		"Лира: «Лёд хранит следы. Главное — не перепутать их с теми, что ведут в пропасть».",
		"Лира: «Я слышу звон кузни. Там делали кандалы для моего отряда».",
		"Лира: «Каждый кристалл отражает меня. Ни один не показывает, насколько я устала».",
		"Лира: «Туман врёт. Моя сестра всегда пела фальшиво — и это я точно помню».",
		"Лира: «Небесные камеры близко. Я не уйду, пока не открою каждую».",
		"Лира: «Если боги знают ответы, пусть хотя бы научатся говорить ясно».",
		"Лира: «Я вижу другие версии себя. Ни одна не бросила поиски».",
		"Лира: «В этот раз я не буду искать дверь одна. Мы откроем её вместе».",
	],
	"Бром":[
		"Бром: «Каменные своды напоминают мой дом. Только крыша у нас протекала меньше».",
		"Бром: «Не ешьте грибы. Особенно те, которые сами просят попробовать».",
		"Бром: «Я могу согреть отряд. Но растапливать целую пещеру — это уже не щит, а работа кузнеца».",
		"Бром: «Пахнет железом. Значит, здесь можно найти детали для моего щита».",
		"Бром: «Кристаллы звенят, когда рядом тени. Деревне пригодился бы такой колокол».",
		"Бром: «Топь хочет, чтобы мы остались. У меня дома и так дел хватает».",
		"Бром: «Держим строй. Внизу ждут люди, и я не собираюсь подвести их снова».",
		"Бром: «Если боги хотели помощи, могли бы прислать лестницу, а не загадку».",
		"Бром: «Я не доверяю времени. Оно всегда забирает больше, чем обещает вернуть».",
		"Бром: «Когда всё закончится, я построю ворота, которые нельзя будет закрыть изнутри».",
	],
	"Ная":[
		"Ная: «Даже мёртвые здесь не находят покоя. Я слышу их боль под камнем».",
		"Ная: «Споры сохраняют голоса. Возможно, они сохраняют и путь к исцелению».",
		"Ная: «Лёд остановил раны, но не вылечил их. Нам нужно вернуть этим людям движение».",
		"Ная: «Огонь кузни может очистить печать. Но сначала нужно понять, чья кровь в ней».",
		"Ная: «Кристаллы удерживают имена. Я попробую вернуть хотя бы одно».",
		"Ная: «Туман заставляет вспоминать чужую боль. Дышите ровно и держитесь рядом».",
		"Ная: «Здесь столько пленников. Я не позволю превратить их в ещё одну легенду о пропаже».",
		"Ная: «Святость не всегда означает милосердие. Я это поняла слишком поздно».",
		"Ная: «Временные раны тоже болят. Но, может быть, их можно исцелить памятью».",
		"Ная: «Я слышу имена. Они возвращаются — одно за другим».",
	],
	"Тор":[
		"Тор: «Кости под ногами — плохая публика. Ни разу не похвалили мой удар».",
		"Тор: «Если гриб хочет поединка, пусть сначала научится держать оружие».",
		"Тор: «Лёд скользкий. Отлично. Так победа будет выглядеть ещё эффектнее».",
		"Тор: «Эта кузня сделала много оружия. Ни одного достойного противника».",
		"Тор: «Кристальный гигант? Наконец-то кто-то моего роста. Почти».",
		"Тор: «Топь не умеет драться честно. Уже ненавижу её».",
		"Тор: «Небесный чемпион ждёт меня. На этот раз без уловок и хозяев».",
		"Тор: «Боги любят испытания. Я люблю, когда они сами выходят на арену».",
		"Тор: «Я видел себя, который отступил. Не понравился мне этот парень».",
		"Тор: «Последний бой. И пусть победитель сам убирает обломки трона».",
	],
	"Элира":[
		"Элира: «В катакомбах есть архивные метки. Кто-то очень старательно прятал их под пылью».",
		"Элира: «Споры повторяют фразы, но не понимают смысла. Похоже на некоторые заседания совета».",
		"Элира: «Лёд хранит мгновения. Это прекрасный архив и ужасное место для читателя».",
		"Элира: «Кузнечные клейма старше Бездны. Значит, история началась раньше, чем нам рассказывали».",
		"Элира: «Эти кристаллы записали голоса до катастрофы. Мы нашли первую страницу правды».",
		"Элира: «Болото подменяет память. Я буду записывать каждую мысль, пока она ещё моя».",
		"Элира: «Камеры устроены как главы книги. Ключ к пленникам должен быть в оглавлении».",
		"Элира: «Запретная книга здесь. Надеюсь, у неё есть индекс — иначе я откажусь считать это библиотекой».",
		"Элира: «В разломе есть версии истории, где я нашла имя замка раньше. Я запишу все различия».",
		"Элира: «Я знаю имя замка. Но имя того, кто отдал первый приказ, пока остаётся тайной».",
	],
}

const ENDING_COMIC_COMPANION_FALLBACKS := {
	"Лира":{"absent":{"speaker":"Освобождённая пленница","text":"«Двери небесных камер открыты. Мы выведем остальных сами, пока путь ещё свободен»."},"unfinished":{"speaker":"Лира","text":"«Я ещё не нашла сестру. Но теперь знаю, где искать, и не позволю замку стереть её след»."}},
	"Бром":{"absent":{"speaker":"Житель деревни","text":"«Шахтный механизм остановлен. Мы удержим проход и поможем людям выбраться»."},"unfinished":{"speaker":"Бром","text":"«Механизм ещё работает. Я останусь у прохода, пока люди не окажутся в безопасности»."}},
	"Ная":{"absent":{"speaker":"Освобождённый страж","text":"«Печать ослабла. Я вспомнил своё имя и помогу другим вернуть их память»."},"unfinished":{"speaker":"Ная","text":"«Я ещё не успела исцелить всех. Но хотя бы одно имя уже удалось вернуть»."}},
	"Тор":{"absent":{"speaker":"Бывший чемпион","text":"«Мой поединок окончен. Я больше не служу трону и сам выберу, за что сражаться»."},"unfinished":{"speaker":"Тор","text":"«Наш поединок ещё впереди. Но я не позволю этому долгу заставить нас бросить остальных»."}},
	"Элира":{"absent":{"speaker":"Ада","text":"«Запретная книга найдена. Настоящее имя замка больше не спрятать в архиве»."},"unfinished":{"speaker":"Элира","text":"«Книга ещё впереди. Я не успела прочесть её, но теперь знаю, что искать»."}},
}
# ПУНКТ 6: Вернул старые фоны (в make_cave_texture)

const BIOMES := [
{"name":"Катакомбы","wall":Color(0.10,0.11,0.22),"glow":Color(1.0,0.6,0.2,0.12),"enemies":["Могильщик","Восковой призрак","Кровавый нетопырь"],"boss":"Смотритель катакомб","boss_map":"skel","intro":["Катакомбы. Здесь начинался замок Тысячелетия."],"flavor":"Своды дрожат. Впереди — Грибные гроты."},
{"name":"Грибные гроты","wall":Color(0.06,0.16,0.12),"glow":Color(0.3,1.0,0.7,0.12),"enemies":["Грибная черепаха","Поганка-попрыгун","Споротканка"],"boss":"Древний спор","boss_map":"golem","intro":["Грибные гроты. Споры уже проросли сквозь стены замка."],"flavor":"Споры оседают. Дальше — Ледяные пещеры."},
{"name":"Ледяные пещеры","wall":Color(0.09,0.14,0.24),"glow":Color(0.5,0.8,1.0,0.14),"enemies":["Ловец-морозник","Ледяной дикобраз","Ледяная паучиха"],"boss":"Ледяной титан","boss_map":"golem","intro":["Ледяные пещеры. Лёд сковал даже время."],"flavor":"Лёд трещит под ногами. Впереди — Кузня бездны."},
{"name":"Кузня бездны","wall":Color(0.17,0.07,0.06),"glow":Color(1.0,0.4,0.1,0.14),"enemies":["Кузнечный демон","Шлаковый ползун","Плавильщик"],"boss":"Кузненный идол","boss_map":"golem","intro":["Кузня бездны. Здесь бьётся чёрное сердце замка."],"flavor":"Молоты стихают. Дальше — Кристальные шахты."},
{"name":"Кристальные шахты","wall":Color(0.14,0.08,0.20),"glow":Color(0.7,0.4,1.0,0.14),"enemies":["Звонарь шахты","Крот-копатель","Резчик самоцветов"],"boss":"Кристальный страж-исполин","boss_map":"golem","intro":["Кристальные шахты. Кристаллы помнят голоса тех, кто здесь погиб."],"flavor":"Кристаллы гаснут. Дальше — Проклятое болото."},
{"name":"Проклятое болото","wall":Color(0.10,0.14,0.08),"glow":Color(0.5,1.0,0.3,0.12),"enemies":["Блуждающий огонёк","Болотный охотник","Старый энт"],"boss":"Ведьма-королева","boss_map":"golem","intro":["Проклятое болото. Здесь утонули целые армии."],"flavor":"Туман рассеивается. Впереди — Небесная крепость."},
{"name":"Небесная крепость","wall":Color(0.16,0.16,0.24),"glow":Color(0.8,0.9,1.0,0.16),"enemies":["Громовая птица","Небесный палач","Фанатик-смертник"],"boss":"Серафим-хранитель","boss_map":"golem","intro":["Небесная крепость. Здесь решалась судьба замка."],"flavor":"Ветер стихает. Дальше — Обитель богов."},
{"name":"Обитель богов","wall":Color(0.20,0.12,0.06),"glow":Color(1.0,0.9,0.3,0.18),"enemies":["Страж храма","Кадильный монах","Каратель света"],"boss":"Око Творца","boss_map":"golem","intro":["Обитель богов. Последний рубеж."],"flavor":"Свет богов тускнеет. Впереди — Временной разлом."},
{"name":"Временной разлом","wall":Color(0.12,0.06,0.18),"glow":Color(0.9,0.5,1.0,0.16),"enemies":["Зеркальный страж","Хранитель часов","Эхо-убийца"],"boss":"Владыка времени","boss_map":"golem","intro":["Временной разлом. Здесь прошлое и будущее слились."],"flavor":"Разлом закрывается. Последний рубеж — Трон бездны."},
{"name":"Трон бездны","wall":Color(0.18,0.04,0.04),"glow":Color(1.0,0.3,0.3,0.20),"enemies":["Падальщик бездны","Жрец рока","Страж пустоты"],"boss":"Хозяин Бездны","boss_map":"golem","intro":["Трон бездны. Здесь всё началось. Здесь всё закончится."],"flavor":"Тьма отступает. Замок Тысячелетия ждёт своего стража."},
]

const BOSS_ABILITIES := {
"Смотритель катакомб":{"name":"Марш костей","desc":"Каждый 3-й ход призывает Кровавого нетопыря","eff":"bone_call"},
"Хозяин бездны":{"name":"Тёмный пир","desc":"Каждый 3-й ход лечится на 10 и даёт 3 яда","eff":"dark_feast"},
"Древний спор":{"name":"Спорное размножение","desc":"Каждый 4-й ход призывает Поганку-попрыгуна","eff":"summon_spore"},
"Ледяной титан":{"name":"Абсолютный ноль","desc":"Каждый 3-й ход пытается заморозить игрока на 1 ход; повторная заморозка блокируется сопротивлением на 2 хода","eff":"freeze_player"},
"Кузненный идол":{"name":"Горн","desc":"Каждый 2-й ход 6 урона + поджог 2","eff":"furnace"},
"Кристальный страж-исполин":{"name":"Кристальный щит","desc":"Каждый 2-й ход +12 блока","eff":"crystal_shield"},
"Ведьма-королева":{"name":"Проклятие плоти","desc":"Каждый 3-й ход: 3 яда и 3 прямого урона","eff":"witch_curse"},
"Серафим-хранитель":{"name":"Божественный суд","desc":"Каждый 3-й ход 12 прямого урона","eff":"divine_judgment"},
"Око Творца":{"name":"Всевидение","desc":"Каждый 4-й ход двойной удар","eff":"omniscient"},
"Владыка времени":{"name":"Откат","desc":"Каждый 5-й ход восстанавливает 20% HP","eff":"rewind"},
"Хозяин Бездны":{"name":"Абсолютная тьма","desc":"Каждый 3-й ход 10 урона и −1 энергия","eff":"absolute_dark"},
}

const BIOME_RUNI_LINES := {
		"Катакомбы":"Руни: Здесь я учился держать меч. Теперь — держать себя.",
		"Грибные гроты":"Руни: Споры шепчут. Лучше не слушать — но они знают имена.",
		"Ледяные пещеры":"Руни: Холод не злой. Холод просто ждёт, когда ты сдвинешься.",
		"Кузня бездны":"Руни: Здесь ковали стражей. Теперь куют тех, кто их убил.",
		"Кристальные шахты":"Руни: Кристаллы помнят голоса мёртвых. Один из них — мой.",
		"Проклятое болото":"Руни: Топь не тянет. Она просто предлагает остаться.",
		"Небесная крепость":"Руни: Отсюда свет последний раз уходил в тьму. Вернём его.",
		"Обитель богов":"Руни: Боги молчат уже сто лет. Спрошу с них за это.",
		"Временной разлом":"Руни: Я вижу здесь себя. Всех, кем я мог бы стать.",
		"Трон бездны":"Руни: Я не боюсь. Я просто устал бояться.",
	}

const ELITE_RUNI_LINES := [
		"Руни: Элита. Значит, кто-то держит здесь порядок. Сломаем.",
		"Руни: Такой противник не прощает ошибок. Я не ошибаюсь.",
		"Руни: Сердце колотится. Хорошо. Значит, я ещё жив.",
		"Руни: Эта тварь сильнее остальных. Тем слаще победа.",
	]

const BOSS_RUNI_LINE := "Руни: Вот он. Тот, ради кого мы шли. Не отступать."

const EVENT_RUNI_LINES := [
		"Руни: Странное место. Странные правила. Мне нравится.",
		"Руни: Осторожно, тут всё не то, чем кажется.",
		"Руни: Каждый выбор здесь что-то стоит. Выбираю осознанно.",
		"Руни: Тишина... Слишком тихо для подземелья.",
		"Руни: Чую историю. А где история — там и плата.",
	]

const EXTRA_BIOME_LINES := [
		"Руни: Новый горизонт. Ноги гудят, но путь только начинается.",
		"Руни: Глубже — темнее. Хорошо, что я не боюсь темноты.",
		"Руни: Ещё один рубеж. Считаю не этажи — считаю себя.",
	]

# ============================ РАСЫ (рандомайзер) ============================

const RACES := {
	"Человек":{"rarity":"common","desc":"+5 макс HP","eff":{"max_hp":5}},
	"Полурослик":{"rarity":"common","desc":"+5% уклонения","eff":{"dodge":0.05}},
	"Гном-рудокоп":{"rarity":"common","desc":"+10 золота","eff":{"gold":10}},
	"Кочевник":{"rarity":"common","desc":"+3 макс HP, +5 золота","eff":{"max_hp":3,"gold":5}},
	"Полевой фермер":{"rarity":"common","desc":"+1 HP/ход","eff":{"regen":1}},
	"Гоблин-изгой":{"rarity":"common","desc":"+8 золота, +1 яд на атаках","eff":{"gold":8,"atk_poison":1}},
	"Орк-наёмник":{"rarity":"common","desc":"+1 урона","eff":{"flat_dmg":1}},
	"Лесоруб":{"rarity":"common","desc":"+1 урона, -2 макс HP","eff":{"flat_dmg":1,"max_hp":-2}},
	"Пастух":{"rarity":"common","desc":"+1 HP/ход, -2 макс HP","eff":{"regen":1,"max_hp":-2}},
	"Трактирщик":{"rarity":"common","desc":"+12 золота","eff":{"gold":12}},
	"Уличный вор":{"rarity":"common","desc":"+4% уклонения, -10 золота","eff":{"dodge":0.04,"gold":-10}},
	"Мясник":{"rarity":"common","desc":"+1 HP за атаку","eff":{"lifesteal":1}},
	"Каменщик":{"rarity":"common","desc":"+1 шипов","eff":{"thorns":1}},
	"Травник":{"rarity":"common","desc":"+1 яд на атаках","eff":{"atk_poison":1}},
	"Угольщик":{"rarity":"common","desc":"+1 ожога на атаках","eff":{"atk_burn":1}},
	"Ювелир":{"rarity":"common","desc":"+15 золота, -3 макс HP","eff":{"gold":15,"max_hp":-3}},
	"Городской страж":{"rarity":"common","desc":"+1 шипов, +3 макс HP","eff":{"thorns":1,"max_hp":3}},
	"Пловец":{"rarity":"common","desc":"+3% уклонения, +2 макс HP","eff":{"dodge":0.03,"max_hp":2}},
	"Овцевод":{"rarity":"common","desc":"+1 HP/ход","eff":{"regen":1}},
	"Знахарка":{"rarity":"common","desc":"+1 HP/ход, +1 яд на атаках, -3 макс HP","eff":{"regen":1,"atk_poison":1,"max_hp":-3}},
	"Носильщик":{"rarity":"common","desc":"+6 макс HP, -3% уклонения","eff":{"max_hp":6,"dodge":-0.03}},
	"Полукровка":{"rarity":"common","desc":"+4 макс HP, +3 золота","eff":{"max_hp":4,"gold":3}},
	"Голубятник":{"rarity":"common","desc":"+5% уклонения, -2 макс HP","eff":{"dodge":0.05,"max_hp":-2}},
	"Солевар":{"rarity":"common","desc":"+1 шипов, +3 золота","eff":{"thorns":1,"gold":3}},
	"Мельник":{"rarity":"common","desc":"+4 макс HP","eff":{"max_hp":4}},
	"Часовщик":{"rarity":"common","desc":"+5% шанса крита","eff":{"crit":0.05}},
	"Свечник":{"rarity":"common","desc":"+1 ожога на атаках, -2 макс HP","eff":{"atk_burn":1,"max_hp":-2}},
	"Грибник":{"rarity":"common","desc":"+1 HP/ход, -5 золота","eff":{"regen":1,"gold":-5}},
	"Пекарь":{"rarity":"common","desc":"+5 макс HP, -2% уклонения","eff":{"max_hp":5,"dodge":-0.02}},
	"Кожевник":{"rarity":"common","desc":"+1 шипов, -2 макс HP","eff":{"thorns":1,"max_hp":-2}},
	"Дровокол":{"rarity":"common","desc":"+1 урона","eff":{"flat_dmg":1}},
	"Рудознатец":{"rarity":"common","desc":"+8 золота","eff":{"gold":8}},
	"Ткачиха":{"rarity":"common","desc":"+3% уклонения","eff":{"dodge":0.03}},
	"Подмастерье кузнеца":{"rarity":"common","desc":"+1 урона, +1 шипов, -4 макс HP","eff":{"flat_dmg":1,"thorns":1,"max_hp":-4}},
	"Охотник":{"rarity":"common","desc":"+4% шанса крита","eff":{"crit":0.04}},
	"Речной рыбак":{"rarity":"common","desc":"+1 HP/ход, +2% уклонения","eff":{"regen":1,"dodge":0.02}},
	"Городской шут":{"rarity":"common","desc":"+5% шанса крита, -3 макс HP","eff":{"crit":0.05,"max_hp":-3}},
	"Подмастерье алхимика":{"rarity":"common","desc":"+1 зелье, -2 макс HP","eff":{"potion":1,"max_hp":-2}},
	"Сын мельника":{"rarity":"common","desc":"+3 макс HP, +3 золота","eff":{"max_hp":3,"gold":3}},
	"Крепостной лучник":{"rarity":"common","desc":"+3% шанса крита, +1 урона","eff":{"crit":0.03,"flat_dmg":1}},
	"Горный гном":{"rarity":"uncommon","desc":"+2 шипов, +5 макс HP","eff":{"thorns":2,"max_hp":5}},
	"Лесной эльф":{"rarity":"uncommon","desc":"+8% уклонения","eff":{"dodge":0.08}},
	"Высший эльф":{"rarity":"uncommon","desc":"+8% шанса крита","eff":{"crit":0.08}},
	"Полуорк":{"rarity":"uncommon","desc":"+2 урона, -3 макс HP","eff":{"flat_dmg":2,"max_hp":-3}},
	"Дварф-воин":{"rarity":"uncommon","desc":"+8 макс HP, -4% уклонения","eff":{"max_hp":8,"dodge":-0.04}},
	"Тифлинг":{"rarity":"uncommon","desc":"+2 ожога на атаках, проклятие клейма","eff":{"atk_burn":2,"curse_cards":["Проклятие клейма"]}},
	"Аасимар":{"rarity":"uncommon","desc":"+2 HP/ход","eff":{"regen":2}},
	"Полуэльф":{"rarity":"uncommon","desc":"+5% уклонения, +3 макс HP","eff":{"dodge":0.05,"max_hp":3}},
	"Гоблин-шаман":{"rarity":"uncommon","desc":"+2 яд на атаках","eff":{"atk_poison":2}},
	"Кобольд":{"rarity":"uncommon","desc":"+6% уклонения, +5% шанса крита","eff":{"dodge":0.06,"crit":0.05}},
	"Хоббит":{"rarity":"uncommon","desc":"+7% уклонения, +5 золота","eff":{"dodge":0.07,"gold":5}},
	"Ящеролюд":{"rarity":"uncommon","desc":"+1 HP/ход, +1 яд на атаках","eff":{"regen":1,"atk_poison":1}},
	"Минотавр":{"rarity":"uncommon","desc":"+2 урона, +5 макс HP, -5% уклонения","eff":{"flat_dmg":2,"max_hp":5,"dodge":-0.05}},
	"Сатир":{"rarity":"uncommon","desc":"+1 добора карт, -4 макс HP","eff":{"draw_per_turn":1,"max_hp":-4}},
	"Дриада":{"rarity":"uncommon","desc":"+2 HP/ход, -10 золота","eff":{"regen":2,"gold":-10}},
	"Нага":{"rarity":"uncommon","desc":"+1 яд на атаках, +1 HP за атаку","eff":{"atk_poison":1,"lifesteal":1}},
	"Вороний народ":{"rarity":"uncommon","desc":"+7% шанса крита","eff":{"crit":0.07}},
	"Леший":{"rarity":"uncommon","desc":"+2 шипов, +1 HP/ход","eff":{"thorns":2,"regen":1}},
	"Русалка":{"rarity":"uncommon","desc":"+1 HP/ход, +4% уклонения","eff":{"regen":1,"dodge":0.04}},
	"Огр":{"rarity":"uncommon","desc":"+12 макс HP, -6% уклонения","eff":{"max_hp":12,"dodge":-0.06}},
	"Грифоний всадник":{"rarity":"uncommon","desc":"+6% уклонения, +1 урона","eff":{"dodge":0.06,"flat_dmg":1}},
	"Пепельный житель":{"rarity":"uncommon","desc":"+1 ожога на атаках, +4 макс HP","eff":{"atk_burn":1,"max_hp":4}},
	"Ледяной уроженец":{"rarity":"uncommon","desc":"+15% шанса заморозки","eff":{"freeze_chance":0.15}},
	"Болотный тролль":{"rarity":"uncommon","desc":"+2 HP/ход, -2 макс HP, -10 золота","eff":{"regen":2,"max_hp":-2,"gold":-10}},
	"Каменный великан":{"rarity":"uncommon","desc":"+10 макс HP, +1 шипов, -5% уклонения","eff":{"max_hp":10,"thorns":1,"dodge":-0.05}},
	"Дроу":{"rarity":"rare","desc":"+10% шанса крита, +1 яд на атаках, проклятие ржавчины","eff":{"crit":0.10,"atk_poison":1,"curse_cards":["Проклятие ржавчины"]}},
	"Драконорождённый":{"rarity":"rare","desc":"+2 ожога на атаках, +1 урона","eff":{"atk_burn":2,"flat_dmg":1}},
	"Лунный эльф":{"rarity":"rare","desc":"+9% уклонения, +1 HP/ход","eff":{"dodge":0.09,"regen":1}},
	"Гигант":{"rarity":"rare","desc":"+15 макс HP, -8% уклонения","eff":{"max_hp":15,"dodge":-0.08}},
	"Фея":{"rarity":"rare","desc":"+12% уклонения, -6 макс HP","eff":{"dodge":0.12,"max_hp":-6}},
	"Вампир":{"rarity":"rare","desc":"+2 HP за атаку, -4 макс HP","eff":{"lifesteal":2,"max_hp":-4}},
	"Оборотень":{"rarity":"rare","desc":"+2 урона, +1 HP за атаку, -3 макс HP","eff":{"flat_dmg":2,"lifesteal":1,"max_hp":-3}},
	"Голем":{"rarity":"rare","desc":"+12 макс HP, +2 шипов, -10% уклонения","eff":{"max_hp":12,"thorns":2,"dodge":-0.10}},
	"Огненный дух":{"rarity":"rare","desc":"+2 ожога на атаках, +1 HP/ход","eff":{"atk_burn":2,"regen":1}},
	"Скелет-воин":{"rarity":"rare","desc":"+6 макс HP, +1 урона, -15 золота","eff":{"max_hp":6,"flat_dmg":1,"gold":-15}},
	"Химера":{"rarity":"rare","desc":"+1 яд на атаках, +1 ожога на атаках, +1 урона","eff":{"atk_poison":1,"atk_burn":1,"flat_dmg":1}},
	"Баньши":{"rarity":"rare","desc":"+8% шанса крита, +5% уклонения","eff":{"crit":0.08,"dodge":0.05}},
	"Тролль-регенератор":{"rarity":"rare","desc":"+3 HP/ход, -4 макс HP","eff":{"regen":3,"max_hp":-4}},
	"Гарпия":{"rarity":"rare","desc":"+8% уклонения, +1 урона","eff":{"dodge":0.08,"flat_dmg":1}},
	"Песчаный джинн":{"rarity":"rare","desc":"+20 золота, +4% уклонения","eff":{"gold":20,"dodge":0.04}},
	"Ламия":{"rarity":"rare","desc":"+1 HP за атаку, +1 яд на атаках","eff":{"lifesteal":1,"atk_poison":1}},
	"Виверна":{"rarity":"rare","desc":"+1 ожога на атаках, +6% шанса крита","eff":{"atk_burn":1,"crit":0.06}},
	"Кракен-отпрыск":{"rarity":"rare","desc":"+2 шипов, +6 макс HP","eff":{"thorns":2,"max_hp":6}},
	"Теневой житель":{"rarity":"rare","desc":"+10% уклонения, -5 макс HP, проклятие забвения","eff":{"dodge":0.10,"max_hp":-5,"curse_cards":["Проклятие забвения"]}},
	"Штормовой элементаль":{"rarity":"rare","desc":"+20% шанса заморозки, +1 ожога на атаках","eff":{"freeze_chance":0.20,"atk_burn":1}},
	"Павший ангел":{"rarity":"epic","desc":"+2 HP/ход, +10 макс HP, -20 золота и проклятие тьмы","eff":{"regen":2,"max_hp":10,"gold":-20,"curse_cards":["Проклятие истощения"]}},
	"Древний драконид":{"rarity":"epic","desc":"+3 ожога на атаках, +2 урона","eff":{"atk_burn":3,"flat_dmg":2}},
	"Королевский вампир":{"rarity":"epic","desc":"+3 HP за атаку, -6 макс HP","eff":{"lifesteal":3,"max_hp":-6}},
	"Титан":{"rarity":"epic","desc":"+20 макс HP, -10% уклонения","eff":{"max_hp":20,"dodge":-0.10}},
	"Полудемон":{"rarity":"epic","desc":"+3 урона, +1 ожога на атаках, два проклятия в колоду","eff":{"flat_dmg":3,"atk_burn":1,"curse_cards":["Проклятие жажды","Проклятие шепота"]}},
	"Архонт":{"rarity":"epic","desc":"+1 энергии/ход, -5 макс HP","eff":{"energy_per_turn":1,"max_hp":-5}},
	"Хранитель печатей":{"rarity":"epic","desc":"+3 шипов, +8 макс HP","eff":{"thorns":3,"max_hp":8}},
	"Тёмный пророк":{"rarity":"epic","desc":"+12% шанса крита, +2 яд на атаках","eff":{"crit":0.12,"atk_poison":2}},
	"Глубинный ужас":{"rarity":"epic","desc":"+15 макс HP, +1 HP за атаку, -8% уклонения","eff":{"max_hp":15,"lifesteal":1,"dodge":-0.08}},
	"Звёздный странник":{"rarity":"epic","desc":"+1 добора карт, +5% уклонения","eff":{"draw_per_turn":1,"dodge":0.05}},
	"Кровавый барон":{"rarity":"epic","desc":"+2 HP за атаку, +2 урона, -8 макс HP","eff":{"lifesteal":2,"flat_dmg":2,"max_hp":-8}},
	"Механический аватар":{"rarity":"epic","desc":"+10 макс HP, +2 шипов, +1 HP/ход","eff":{"max_hp":10,"thorns":2,"regen":1}},
	"Драколич":{"rarity":"legendary","desc":"+2 ожога, +2 яд, +2 HP за атаку, -5 макс HP и проклятие крови","eff":{"atk_burn":2,"atk_poison":2,"lifesteal":2,"max_hp":-5,"curse_cards":["Проклятие крови"]}},
	"Полубог":{"rarity":"legendary","desc":"+15 макс HP, +2 HP/ход, +2 урона, -30 золота","eff":{"max_hp":15,"regen":2,"flat_dmg":2,"gold":-30}},
	"Древний феникс":{"rarity":"legendary","desc":"+3 HP/ход, +10 макс HP, +2 ожога на атаках","eff":{"regen":3,"max_hp":10,"atk_burn":2}},
	"Мидас": {"rarity": "epic", "desc": "+35 золота, +1 урона, −4 макс HP. Пассив: карты Золота на 25% сильнее", "eff": {"gold": 35, "flat_dmg": 1, "max_hp": -4}, "heritage": "Наследие золота", "portrait_key": "midas", "portrait_path": "assets/races/portraits_v58/race_portrait_25_midas.png"},
	"Шулер": {"rarity": "rare", "desc": "+15 золота, +5% крита. Пассив: +1 бесплатный перебросок кости за бой", "eff": {"gold": 15, "crit": 0.05}, "heritage": "Наследие случая", "portrait_key": "gambler", "portrait_path": "assets/races/portraits_v58/race_portrait_26_gambler.png"},
}

const RACE_RARITY_W := {"common":45,"uncommon":25,"rare":17,"epic":10,"legendary":3}

const RACE_TREES := {
	"Кровь людей": {"color":Color("d8a83a"),"branches":[
		{"key":"common","name":"Общее","subtitle":"Выживание и ресурс","color":Color("d8a83a"),"tiers":[
			{"id":"blood_common_1","name":"Закалка","desc":"+6 к максимальному HP","cost":1,"eff":{"max_hp":6}},
			{"id":"blood_common_2","name":"Второе дыхание","desc":"+1 HP в начале каждого хода","cost":2,"eff":{"regen":1}},
			{"id":"blood_common_3","name":"Быстрый ум","desc":"+1 карта добора за ход","cost":3,"eff":{"draw":1}},
			{"id":"blood_common_4","name":"Воля к победе","desc":"+1 энергия в начале хода","cost":5,"eff":{"energy_turn":1}}
		]},
		{"key":"attack","name":"Атака","subtitle":"Урон и критические удары","color":Color("e85b4f"),"tiers":[
			{"id":"blood_attack_1","name":"Точный удар","desc":"+2 к урону атак","cost":1,"eff":{"flat_dmg":2}},
			{"id":"blood_attack_2","name":"Верный глаз","desc":"+10% к шансу критического удара","cost":2,"eff":{"crit":0.10}},
			{"id":"blood_attack_3","name":"Сильная рука","desc":"Ещё +3 к урону атак","cost":3,"eff":{"flat_dmg":3}},
			{"id":"blood_attack_4","name":"Смертельная точность","desc":"Ещё +15% к шансу критического удара","cost":5,"eff":{"crit":0.15}}
		]},
		{"key":"defense","name":"Защита","subtitle":"Блок, шипы и стойкость","color":Color("5aa8d8"),"tiers":[
			{"id":"blood_defense_1","name":"Крепкий щит","desc":"+2 блока в начале хода","cost":1,"eff":{"stone":2}},
			{"id":"blood_defense_2","name":"Боевая реакция","desc":"+5% уклонения","cost":2,"eff":{"dodge":0.05}},
			{"id":"blood_defense_3","name":"Ответный удар","desc":"+3 шипов","cost":3,"eff":{"thorns":3}},
			{"id":"blood_defense_4","name":"Несгибаемость","desc":"Получаемый удар не превышает 15 HP","cost":5,"eff":{"damage_cap":15}}
		]}
	]},
	"Наследие эльфов": {"color":Color("5ec27a"),"branches":[
		{"key":"common","name":"Общее","subtitle":"Ловкость, здоровье и темп","color":Color("d8a83a"),"tiers":[
			{"id":"elves_common_1","name":"Лесная живучесть","desc":"+5 к максимальному HP","cost":1,"eff":{"max_hp":5}},
			{"id":"elves_common_2","name":"Лёгкий шаг","desc":"+8% уклонения","cost":2,"eff":{"dodge":0.08}},
			{"id":"elves_common_3","name":"Ветер в кронах","desc":"+1 карта добора за ход","cost":3,"eff":{"draw":1}},
			{"id":"elves_common_4","name":"Живой источник","desc":"+2 HP в начале каждого хода","cost":5,"eff":{"regen":2}}
		]},
		{"key":"attack","name":"Атака","subtitle":"Яды и частые точные удары","color":Color("7ac74f"),"tiers":[
			{"id":"elves_attack_1","name":"Отравленное лезвие","desc":"Атаки накладывают +1 яд","cost":1,"eff":{"atk_poison":1}},
			{"id":"elves_attack_2","name":"Смерть от порезов","desc":"Ещё +2 яда от каждой атаки","cost":2,"eff":{"atk_poison":2}},
			{"id":"elves_attack_3","name":"Меткий охотник","desc":"+10% к шансу критического удара","cost":3,"eff":{"crit":0.10}},
			{"id":"elves_attack_4","name":"Зелёная погибель","desc":"Ещё +3 яда от атак","cost":5,"eff":{"atk_poison":3}}
		]},
		{"key":"defense","name":"Защита","subtitle":"Уклонение и контроль противника","color":Color("5aa8d8"),"tiers":[
			{"id":"elves_defense_1","name":"Танец листьев","desc":"+10% уклонения","cost":1,"eff":{"dodge":0.10}},
			{"id":"elves_defense_2","name":"Тихая защита","desc":"+2 блока в начале хода","cost":2,"eff":{"stone":2}},
			{"id":"elves_defense_3","name":"Неуловимость","desc":"Ещё +12% уклонения","cost":3,"eff":{"dodge":0.12}},
			{"id":"elves_defense_4","name":"Живая преграда","desc":"+4 блока в начале хода и +5% уклонения","cost":5,"eff":{"stone":4,"dodge":0.05}}
		]}
	]},
	"Наследие ночи": {"color":Color("a84a8a"),"branches":[
		{"key":"common","name":"Общее","subtitle":"Регенерация и запас жизни","color":Color("d8a83a"),"tiers":[
			{"id":"night_common_1","name":"Холодная кровь","desc":"+6 к максимальному HP","cost":1,"eff":{"max_hp":6}},
			{"id":"night_common_2","name":"Ночное питание","desc":"+1 HP в начале каждого хода","cost":2,"eff":{"regen":1}},
			{"id":"night_common_3","name":"Живучая тьма","desc":"+1 HP за каждую атаку","cost":3,"eff":{"lifesteal":1}},
			{"id":"night_common_4","name":"Бессмертная плоть","desc":"Ещё +3 HP в начале каждого хода","cost":5,"eff":{"regen":3}}
		]},
		{"key":"attack","name":"Атака","subtitle":"Вампиризм и истощение врага","color":Color("c84c78"),"tiers":[
			{"id":"night_attack_1","name":"Кровавый укус","desc":"+2 HP за каждую атаку","cost":1,"eff":{"lifesteal":2}},
			{"id":"night_attack_2","name":"Проклятая рана","desc":"Атаки накладывают +2 яда","cost":2,"eff":{"atk_poison":2}},
			{"id":"night_attack_3","name":"Пир во тьме","desc":"Ещё +3 HP за каждую атаку","cost":3,"eff":{"lifesteal":3}},
			{"id":"night_attack_4","name":"Жажда вечности","desc":"Ещё +3 яда от атак","cost":5,"eff":{"atk_poison":3}}
		]},
		{"key":"defense","name":"Защита","subtitle":"Выживание за счёт боли врага","color":Color("5aa8d8"),"tiers":[
			{"id":"night_defense_1","name":"Костяной покров","desc":"+2 блока в начале хода","cost":1,"eff":{"stone":2}},
			{"id":"night_defense_2","name":"Шипы могилы","desc":"+3 шипов","cost":2,"eff":{"thorns":3}},
			{"id":"night_defense_3","name":"Тень ускользания","desc":"+10% уклонения","cost":3,"eff":{"dodge":0.10}},
			{"id":"night_defense_4","name":"Непробиваемая ночь","desc":"+5 блока в начале хода","cost":5,"eff":{"stone":5}}
		]}
	]},
	"Наследие гор": {"color":Color("b0a08a"),"branches":[
		{"key":"common","name":"Общее","subtitle":"Огромный запас здоровья","color":Color("d8a83a"),"tiers":[
			{"id":"mountain_common_1","name":"Каменная кровь","desc":"+10 к максимальному HP","cost":1,"eff":{"max_hp":10}},
			{"id":"mountain_common_2","name":"Глубокое дыхание","desc":"+1 HP в начале каждого хода","cost":2,"eff":{"regen":1}},
			{"id":"mountain_common_3","name":"Горный запас","desc":"Ещё +10 к максимальному HP","cost":3,"eff":{"max_hp":10}},
			{"id":"mountain_common_4","name":"Сердце скалы","desc":"+2 HP в начале хода и +10 к максимальному HP","cost":5,"eff":{"regen":2,"max_hp":10}}
		]},
		{"key":"attack","name":"Атака","subtitle":"Тяжёлые удары и шипы","color":Color("e85b4f"),"tiers":[
			{"id":"mountain_attack_1","name":"Молот глубин","desc":"+2 к урону атак","cost":1,"eff":{"flat_dmg":2}},
			{"id":"mountain_attack_2","name":"Каменные осколки","desc":"+3 шипов","cost":2,"eff":{"thorns":3}},
			{"id":"mountain_attack_3","name":"Сокрушитель","desc":"Ещё +3 к урону атак","cost":3,"eff":{"flat_dmg":3}},
			{"id":"mountain_attack_4","name":"Гнев титана","desc":"Ещё +5 к урону атак","cost":5,"eff":{"flat_dmg":5}}
		]},
		{"key":"defense","name":"Защита","subtitle":"Блок и снижение входящего урона","color":Color("5aa8d8"),"tiers":[
			{"id":"mountain_defense_1","name":"Гранитный панцирь","desc":"+3 блока в начале хода","cost":1,"eff":{"stone":3}},
			{"id":"mountain_defense_2","name":"Толстая кожа","desc":"Получаемый удар не превышает 20 HP","cost":2,"eff":{"damage_cap":20}},
			{"id":"mountain_defense_3","name":"Стена крепости","desc":"Ещё +5 блоков в начале хода","cost":3,"eff":{"stone":5}},
			{"id":"mountain_defense_4","name":"Неприступная гора","desc":"+8 блоков в начале хода","cost":5,"eff":{"stone":8}}
		]}
	]},
	"Наследие орды": {"color":Color("c36a43"),"branches":[
		{"key":"common","name":"Общее","subtitle":"Сила тела и запас HP","color":Color("d8a83a"),"tiers":[
			{"id":"horde_common_1","name":"Крепкий костяк","desc":"+10 к максимальному HP","cost":1,"eff":{"max_hp":10}},
			{"id":"horde_common_2","name":"Боевой дух","desc":"+1 HP в начале каждого хода","cost":2,"eff":{"regen":1}},
			{"id":"horde_common_3","name":"Закалённый воин","desc":"Ещё +10 к максимальному HP","cost":3,"eff":{"max_hp":10}},
			{"id":"horde_common_4","name":"Ярость выжившего","desc":"+1 энергия в начале каждого хода","cost":5,"eff":{"energy_turn":1}}
		]},
		{"key":"attack","name":"Атака","subtitle":"Прямой физический урон","color":Color("e85b4f"),"tiers":[
			{"id":"horde_attack_1","name":"Сокрушительный замах","desc":"+2 к урону атак","cost":1,"eff":{"flat_dmg":2}},
			{"id":"horde_attack_2","name":"Кровь берсерка","desc":"+10% к шансу критического удара","cost":2,"eff":{"crit":0.10}},
			{"id":"horde_attack_3","name":"Разбивающий удар","desc":"Ещё +3 к урону атак","cost":3,"eff":{"flat_dmg":3}},
			{"id":"horde_attack_4","name":"Неистовая сила","desc":"Ещё +5 к урону атак","cost":5,"eff":{"flat_dmg":5}}
		]},
		{"key":"defense","name":"Защита","subtitle":"Шипы и стойкость в бою","color":Color("5aa8d8"),"tiers":[
			{"id":"horde_defense_1","name":"Колючая броня","desc":"+2 шипов","cost":1,"eff":{"thorns":2}},
			{"id":"horde_defense_2","name":"Крепкая стойка","desc":"+3 блока в начале хода","cost":2,"eff":{"stone":3}},
			{"id":"horde_defense_3","name":"Ответная ярость","desc":"Ещё +4 шипов","cost":3,"eff":{"thorns":4}},
			{"id":"horde_defense_4","name":"Несокрушимая орда","desc":"Получаемый удар не превышает 20 HP","cost":5,"eff":{"damage_cap":20}}
		]}
	]},
	"Наследие драконов": {"color":Color("e58a3a"),"branches":[
		{"key":"common","name":"Общее","subtitle":"Регенерация и энергия","color":Color("d8a83a"),"tiers":[
			{"id":"dragons_common_1","name":"Чешуя жизни","desc":"+8 к максимальному HP","cost":1,"eff":{"max_hp":8}},
			{"id":"dragons_common_2","name":"Тлеющее сердце","desc":"+1 HP в начале каждого хода","cost":2,"eff":{"regen":1}},
			{"id":"dragons_common_3","name":"Древняя мощь","desc":"+1 энергия в начале каждого хода","cost":3,"eff":{"energy_turn":1}},
			{"id":"dragons_common_4","name":"Пульс дракона","desc":"Ещё +2 HP в начале каждого хода","cost":5,"eff":{"regen":2}}
		]},
		{"key":"attack","name":"Атака","subtitle":"Ожоги и разрушительная мощь","color":Color("e85b4f"),"tiers":[
			{"id":"dragons_attack_1","name":"Искра пламени","desc":"Атаки накладывают +1 поджог","cost":1,"eff":{"atk_burn":1}},
			{"id":"dragons_attack_2","name":"Драконья сила","desc":"+2 к урону атак","cost":2,"eff":{"flat_dmg":2}},
			{"id":"dragons_attack_3","name":"Пылающая кровь","desc":"Ещё +2 поджога от атак","cost":3,"eff":{"atk_burn":2}},
			{"id":"dragons_attack_4","name":"Пожиратель небес","desc":"+4 к урону атак и +10% критического удара","cost":5,"eff":{"flat_dmg":4,"crit":0.10}}
		]},
		{"key":"defense","name":"Защита","subtitle":"Чешуя, блок и контроль урона","color":Color("5aa8d8"),"tiers":[
			{"id":"dragons_defense_1","name":"Чешуя предков","desc":"+2 блока в начале хода","cost":1,"eff":{"stone":2}},
			{"id":"dragons_defense_2","name":"Дымовая завеса","desc":"+8% уклонения","cost":2,"eff":{"dodge":0.08}},
			{"id":"dragons_defense_3","name":"Панцирь прародителя","desc":"Ещё +4 блока в начале хода","cost":3,"eff":{"stone":4}},
			{"id":"dragons_defense_4","name":"Неуязвимая чешуя","desc":"Получаемый удар не превышает 15 HP","cost":5,"eff":{"damage_cap":15}}
		]}
	]},

	"Наследие монстров": {"color":Color("8c6c47"),"branches":[
		{"key":"common","name":"Инстинкт","subtitle":"Выживание, регенерация и добыча","color":Color("d8a83a"),"tiers":[
			{"id":"monster_common_1","name":"Звериная живучесть","desc":"+8 к максимальному HP","cost":1,"eff":{"max_hp":8}},
			{"id":"monster_common_2","name":"Дикая регенерация","desc":"+1 HP в начале каждого хода","cost":2,"eff":{"regen":1}},
			{"id":"monster_common_3","name":"Охотничий инстинкт","desc":"+1 карта в начале каждого хода","cost":3,"eff":{"draw":1}},
			{"id":"monster_common_4","name":"Стая не сдаётся","desc":"+2 HP в начале каждого хода","cost":5,"eff":{"regen":2}}
		]},
		{"key":"attack","name":"Хищник","subtitle":"Когти, яд и критические удары","color":Color("e85b4f"),"tiers":[
			{"id":"monster_attack_1","name":"Острые когти","desc":"+2 к урону атак","cost":1,"eff":{"flat_dmg":2}},
			{"id":"monster_attack_2","name":"Ядовитый укус","desc":"Атаки накладывают +1 яд","cost":2,"eff":{"atk_poison":1}},
			{"id":"monster_attack_3","name":"Разрывающий удар","desc":"+10% к шансу критического удара","cost":3,"eff":{"crit":0.10}},
			{"id":"monster_attack_4","name":"Вершинный хищник","desc":"+4 к урону атак и +1 яд","cost":5,"eff":{"flat_dmg":4,"atk_poison":1}}
		]},
		{"key":"defense","name":"Панцирь","subtitle":"Блок, уклонение и отражение урона","color":Color("5aa8d8"),"tiers":[
			{"id":"monster_defense_1","name":"Крепкая шкура","desc":"+3 блока в начале хода","cost":1,"eff":{"stone":3}},
			{"id":"monster_defense_2","name":"Рефлекс зверя","desc":"+8% уклонения","cost":2,"eff":{"dodge":0.08}},
			{"id":"monster_defense_3","name":"Шипастый панцирь","desc":"+3 шипов","cost":3,"eff":{"thorns":3}},
			{"id":"monster_defense_4","name":"Непробиваемая чешуя","desc":"Получаемый удар не превышает 18 HP","cost":5,"eff":{"damage_cap":18}}
		]}
	]},
	"Наследие золота": {"color": Color("f2c53d"), "branches": [{"key": "purse", "name": "Кошелёк", "subtitle": "Монеты в начале пути", "color": Color("d8a83a"), "tiers": [{"id": "gld_rt_purse1", "name": "Тугой кошель", "desc": "+25 золота", "cost": 1, "eff": {"gold": 25}}, {"id": "gld_rt_purse2", "name": "Закалка", "desc": "+6 к максимальному HP", "cost": 2, "eff": {"max_hp": 6}}, {"id": "gld_rt_purse3", "name": "Золотой запас", "desc": "+40 золота", "cost": 3, "eff": {"gold": 40}}, {"id": "gld_rt_purse4", "name": "Крепкий сундук", "desc": "+8 к максимальному HP", "cost": 5, "eff": {"max_hp": 8}}]}, {"key": "hand", "name": "Золотая рука", "subtitle": "Урон и критические удары", "color": Color("e85b4f"), "tiers": [{"id": "gld_rt_hand1", "name": "Монетный удар", "desc": "+1 к урону атак", "cost": 1, "eff": {"flat_dmg": 1}}, {"id": "gld_rt_hand2", "name": "Точный счёт", "desc": "+5% к шансу критического удара", "cost": 2, "eff": {"crit": 0.05}}, {"id": "gld_rt_hand3", "name": "Тяжёлая рука", "desc": "Ещё +2 к урону атак", "cost": 3, "eff": {"flat_dmg": 2}}, {"id": "gld_rt_hand4", "name": "Расчётливый удар", "desc": "Ещё +8% к критическому удару", "cost": 5, "eff": {"crit": 0.08}}]}, {"key": "armor", "name": "Золотой панцирь", "subtitle": "Блок и шипы", "color": Color("5aa8d8"), "tiers": [{"id": "gld_rt_armor1", "name": "Позолота", "desc": "+1 блока в начале хода", "cost": 1, "eff": {"stone": 1}}, {"id": "gld_rt_armor2", "name": "Острые края", "desc": "+2 шипов", "cost": 2, "eff": {"thorns": 2}}, {"id": "gld_rt_armor3", "name": "Монетная броня", "desc": "+2 блока в начале хода", "cost": 3, "eff": {"stone": 2}}, {"id": "gld_rt_armor4", "name": "Золотая кожа", "desc": "Получаемый удар не превышает 30", "cost": 5, "eff": {"damage_cap": 30}}]}, {"key": "trade", "name": "Торговый дар", "subtitle": "Зелья и добор", "color": Color("f2c53d"), "tiers": [{"id": "gld_rt_trade1", "name": "Лавка алхимика", "desc": "+1 зелье", "cost": 1, "eff": {"potion": 1}}, {"id": "gld_rt_trade2", "name": "Выручка", "desc": "+30 золота", "cost": 2, "eff": {"gold": 30}}, {"id": "gld_rt_trade3", "name": "Спокойная торговля", "desc": "+1 HP в начале хода", "cost": 3, "eff": {"regen": 1}}, {"id": "gld_rt_trade4", "name": "Деловая хватка", "desc": "+1 карта добора за ход", "cost": 5, "eff": {"draw": 1}}]}]},
	"Наследие случая": {"color": Color("b57cff"), "branches": [{"key": "bones", "name": "Верные кости", "subtitle": "Урон и критические удары", "color": Color("b57cff"), "tiers": [{"id": "chn_rt_bones1", "name": "Горячая рука", "desc": "+1 к урону атак", "cost": 1, "eff": {"flat_dmg": 1}}, {"id": "chn_rt_bones2", "name": "Азарт", "desc": "+5% к шансу критического удара", "cost": 2, "eff": {"crit": 0.05}}, {"id": "chn_rt_bones3", "name": "Всё на кон", "desc": "Ещё +2 к урону атак", "cost": 3, "eff": {"flat_dmg": 2}}, {"id": "chn_rt_bones4", "name": "Звёздный час", "desc": "Ещё +8% к критическому удару", "cost": 5, "eff": {"crit": 0.08}}]}, {"key": "luck", "name": "Игра на удачу", "subtitle": "Уклонение и энергия", "color": Color("e85b4f"), "tiers": [{"id": "chn_rt_luck1", "name": "Везучая рубашка", "desc": "+4% уклонения", "cost": 1, "eff": {"dodge": 0.04}}, {"id": "chn_rt_luck2", "name": "Быстрые пальцы", "desc": "+1 карта добора за ход", "cost": 2, "eff": {"draw": 1}}, {"id": "chn_rt_luck3", "name": "Фарт", "desc": "Ещё +5% уклонения", "cost": 3, "eff": {"dodge": 0.05}}, {"id": "chn_rt_luck4", "name": "Любимец судьбы", "desc": "+1 энергия в начале хода", "cost": 5, "eff": {"energy_turn": 1}}]}, {"key": "guard", "name": "Запас на проигрыш", "subtitle": "Блок и жизнь", "color": Color("5aa8d8"), "tiers": [{"id": "chn_rt_guard1", "name": "Стойка игрока", "desc": "+1 блока в начале хода", "cost": 1, "eff": {"stone": 1}}, {"id": "chn_rt_guard2", "name": "Крепкие нервы", "desc": "+6 к максимальному HP", "cost": 2, "eff": {"max_hp": 6}}, {"id": "chn_rt_guard3", "name": "Второе дыхание", "desc": "+1 HP в начале хода", "cost": 3, "eff": {"regen": 1}}, {"id": "chn_rt_guard4", "name": "Железные нервы", "desc": "+10 к максимальному HP", "cost": 5, "eff": {"max_hp": 10}}]}, {"key": "jackpot", "name": "Азартный куш", "subtitle": "Золото и зелья", "color": Color("d8a83a"), "tiers": [{"id": "chn_rt_jackpot1", "name": "Карманные деньги", "desc": "+20 золота", "cost": 1, "eff": {"gold": 20}}, {"id": "chn_rt_jackpot2", "name": "Зелье удачи", "desc": "+1 зелье", "cost": 2, "eff": {"potion": 1}}, {"id": "chn_rt_jackpot3", "name": "Выигрыш", "desc": "+30 золота", "cost": 3, "eff": {"gold": 30}}, {"id": "chn_rt_jackpot4", "name": "Куш", "desc": "+1 зелье и +20 золота", "cost": 5, "eff": {"potion": 1, "gold": 20}}]}]},
}


const BOSS_DIALOGUES := {
		"Смотритель катакомб":{"lines":["Смотритель катакомб: «Я считал шаги каждого, кто вошёл в Замок. Твои — уже последние?»","Смотритель катакомб: «Под каждым камнем лежит тот, кто тоже хотел увидеть вершину»."],"choices":[{"text":"«Я не останусь под камнем»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Смотритель катакомб: «Тогда я добавлю твой шаг в список»."},{"text":"«Покой мёртвых больше не будет твоим оружием»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Смотритель катакомб: «Тишина? Здесь её никогда не было»."},{"text":"«Я помню тех, кого ты забрал»","eff":"BOSS_A","hint":"+8 блока","color":Color("5aa8d8"),"reply":"Смотритель катакомб: «Память тяжелее брони. Посмотрим, удержишь ли»."}],"death":["Смотритель катакомб: «Ещё один шаг... и список... был бы полон...»"],"ability_line":"Смотритель катакомб: «ВСТАТЬ. ВСЕМ ВСТАТЬ»."},
		"Хозяин бездны":{"lines":["Хозяин бездны: «Ты пахнешь старым замком, страж. Он умер в моих лапах».","Хозяин бездны: «Катакомбы помнят каждого, кто сдавался. Каждого»."],"choices":[{"text":"«Мёртвые помнят меня. Я ещё здесь»","eff":"BOSS_B","hint":"враг ослаблен","color":Color("b8b83a"),"reply":"Хозяин бездны: «Тогда я вспорю эту память вместе с тобой»."},{"text":"«Замок стоял до тебя — простоит и после»","eff":"BOSS_A","hint":"+8 блока","color":Color("5aa8d8"),"reply":"Хозяин бездны: «Стены — это всего лишь задержка»."},{"text":"«Умри молча, как твои слуги»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Хозяин бездны: «Каждый, кто кричал это, теперь я»."}],"death":["Хозяин бездны: «Ты только убил тень... а тени не умирают...»"],"ability_line":"Хозяин бездны: «Пир начинается. Угощайся ядом»."},
		"Древний спор":{"lines":["Древний спор: «Мы—» «—думали—» «—за—» «—тебя».","Древний спор: «Спорами мы проросли сквозь мечты всего замка»."],"choices":[{"text":"«Замолчи, пока я не вырвал твой корень»","eff":"BOSS_POISON","hint":"враг отравлен","color":Color("7ac74f"),"reply":"Древний спор: «Споров больше, чем твоих ударов»."},{"text":"«Споры не выбирают, где расти»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Древний спор: «Мы... недослышали тебя. Мы—» «—подождём»."},{"text":"«Я иду через тебя, гриб»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Древний спор: «Спешка. Как вкусно. Как хрупко»."}],"death":["Древний спор: «Мы уносим тишину... и дарим её тебе»"],"ability_line":"Древний спор: «Один спор — сто спорщиков»."},
		"Ледяной титан":{"lines":["Ледяной титан: «...з-з-замок... б-был... тёп-плым...»","Ледяной титан: «Я с-сохраняю... в-всё... что перестало... д-двигаться»."],"choices":[{"text":"«Тогда сохраню тебя навсегда — в пыли»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Ледяной титан: «Х-хороший... с-страж... ломает... к-кристаллы»."},{"text":"«Замок ещё тёплый. Он дышит»","eff":"BOSS_A","hint":"+8 блока","color":Color("5aa8d8"),"reply":"Ледяной титан: «Т-тогда... я х-хочу у-услышать его... с-сердце»."},{"text":"«Твоя зима кончается со мной»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Ледяной титан: «Н-нельзя... остановить... т-то, что и так... м-медленно»."}],"death":["Ледяной титан: «Н-наконец... т-тепло...»"],"ability_line":"Ледяной титан: «А-абсолютный... н-ноль»."},
		"Кузненный идол":{"lines":["Кузненный идол: «Я выковал молотом первую стену замка».","Кузненный идол: «Из твоих костей выйдет добрый молот»."],"choices":[{"text":"«Ты ковал стены — я разбиваю их»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Кузненный идол: «Каждый удар по мне — удар по замку. Гордись»."},{"text":"«Твоя кузня погаснет сегодня»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Кузненный идол: «Горн не спрашивает разрешения. Как и я»."},{"text":"«Из тьмы не куётся свет»","eff":"BOSS_B","hint":"враг ослаблен","color":Color("b8b83a"),"reply":"Кузненный идол: «Я и не для света. Я для осколков»."}],"death":["Кузненный идол: «Молот... сломан... в последний раз...»"],"ability_line":"Кузненный идол: «ГОРН! Пылай!»"},
		"Кристальный страж-исполин":{"lines":["Страж-исполин: «В каждом кристалле — голос мёртвого стража».","Страж-исполин: «Твоё имя я замурую последним»."],"choices":[{"text":"«Замуруй — я буду кричать громче»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Страж-исполин: «Хорошо. Кристаллы любят громких»."},{"text":"«Их голоса пусть говорят за меня»","eff":"BOSS_A","hint":"+8 блока","color":Color("5aa8d8"),"reply":"Страж-исполин: «Они говорят только против живых»."},{"text":"«Осколок помнит удар. Повторю удар»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Страж-исполин: «Щит трещит... Никто не должен был это слышать»."}],"death":["Страж-исполин: «Все голоса... умолкли... даже твой...»"],"ability_line":"Страж-исполин: «Кристаллы. Встаньте в щит»."},
		"Ведьма-королева":{"lines":["Ведьма-королева: «Я утонула со своей армией. Она всё ещё держит меня за руки».","Ведьма-королева: «Топь любит смелых. Слабых она просто отпускает»."],"choices":[{"text":"«Отпусти мёртвых. Иди за ними»","eff":"BOSS_B","hint":"враг ослаблен","color":Color("b8b83a"),"reply":"Ведьма-королева: «Кто ты, чтобы отпускать? Топь? Топь — это я»."},{"text":"«Твои слуги — это твои оковы»","eff":"BOSS_POISON","hint":"враг отравлен","color":Color("7ac74f"),"reply":"Ведьма-королева: «Яд для меня — поцелуй. Для тебя — долгий сон»."},{"text":"«Я вытащу тебя из воды. Крюком меча»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Ведьма-королева: «Смелый. Смелые тонут вторыми»."}],"death":["Ведьма-королева: «Вода... наконец... тихая...»"],"ability_line":"Ведьма-королева: «Плоть, гний! Кровь, беги!»"},
		"Серафим-хранитель":{"lines":["Серафим-хранитель: «Я охранял свет замка. И не уберёг. Мне не прощают этого ангелы».","Серафим-хранитель: «Испытай меня, страж. Если пройдёшь — свет твой»."],"choices":[{"text":"«Я не боюсь падших крыльев»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Серафим-хранитель: «Уверенность — крылья, которые не поднимают. Суд начался»."},{"text":"«Свет не прощает. Но я прощаю тебя»","eff":"BOSS_HEAL","hint":"+15 HP","color":Color("5ec27a"),"reply":"Серафим-хранитель: «Прощение — редкий металл. Согрей им последнего стража»."},{"text":"«Суд твой — на себя»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Серафим-хранитель: «Замолчи, слово божественное. Замолчи суд»."}],"death":["Серафим-хранитель: «Свет... наконец-то... прости меня...»"],"ability_line":"Серафим-хранитель: «СУД! Склонись!»"},
		"Око Творца":{"lines":["Око Творца: «Я вижу каждый твой шаг до самого трона».","Око Творца: «Ты не победишь. Я видел сто стражей и сто поражений»."],"choices":[{"text":"«Стражей было сто. Я — один. Последний»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Око Творца: «Логика не спасает от веры. Что ж. Проверим веру»."},{"text":"«Тогда смотри и учись»","eff":"BOSS_B","hint":"враг ослаблен","color":Color("b8b83a"),"reply":"Око Творца: «Вижу. Как ты устанешь. Как ты ошибёшься. Как всё-таки пойдёшь дальше»."},{"text":"«Закрой глаз, бог»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Око Творца: «Моргнуть — единственная роскошь, которую я не могу себе позволить»."}],"death":["Око Творца: «Я... не видел... этого...»"],"ability_line":"Око Творца: «Всевидение. Двойной удар»."},
		"Владыка времени":{"lines":["Владыка времени: «Я прожил это мгновение миллион раз. Ты всегда умираешь».","Владыка времени: «Иногда на последнем этаже. Иногда раньше. Но всегда»."],"choices":[{"text":"«Значит, и это мгновение ты уже проиграл»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Владыка времени: «О. Впервые за миллион лет — новая реплика. Продолжай»."},{"text":"«Останови часы. Дай мне умереть иначе»","eff":"BOSS_HEAL","hint":"+15 HP","color":Color("5ec27a"),"reply":"Владыка времени: «Время любит лечить. Но время любит смотреть, как плачут»."},{"text":"«Отмотай. Я хочу начать битву заново»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Владыка времени: «Откат? Против меня? Ха. Ха. Прости. Миллион лет без смеющихся...»"}],"death":["Владыка времени: «Наконец... что-то... новое...»"],"ability_line":"Владыка времени: «ОТКАТ. Всё было. Всё вернётся»."},
		"Хозяин Бездны":{"lines":["Хозяин Бездны: «Привет, Руни. Наконец. Десять этажей, десять имён — всё это были я».","Хозяин Бездны: «Бездна — это не тьма. Это все забытые обещания стражей. Включая твоё».","Хозяин Бездны: «Ты обещал держать свет. Держи и меня»."],"choices":[{"text":"«Я — Руни. Я не обещание. Я человек»","eff":"BOSS_C","hint":"+3 урона","color":Color("e8483f"),"reply":"Хозяин Бездны: «Человек? Тогда ты умрёшь как человек. Мои любимые победы»."},{"text":"«Обещание я держу. Но не перед тобой»","eff":"BOSS_A","hint":"+8 блока","color":Color("5aa8d8"),"reply":"Хозяин Бездны: «Стена из обещаний. Смотри, как она рушится, как все»."},{"text":"«Забытые обещания выполняются последними»","eff":"BOSS_SILENCE","hint":"способность приглушена","color":Color("9a5adf"),"reply":"Хозяин Бездны: «Молчи? Ты? Здесь, где всё кричит? Ладно. Тишина — тоже тьма»."}],"death":["Хозяин Бездны: «Свет... значит, обещание сильнее тьмы... запомни... тьма — это просто свет, который устал...»"],"ability_line":"Хозяин Бездны: «Абсолютная тьма. Кланяйся»."},
}


const ENDING_GOOD := ["Хозяин Бездны пал. Свет замка Тысячелетия возвращается.","Ты — не просто страж. Ты — тот, кто вернул надежду.","Замок снова сияет.","КОНЕЦ: Светлый путь."]

const ENDING_NEUTRAL := ["Ты победил. Но цена... тьма касается твоей души.","Свет возвращается, но не полностью.","Ты — страж. Но как долго?","КОНЕЦ: Тень на грани."]

const ENDING_BAD := ["Ты пал. Бездна поглотила последнего стража.","Замок Тысячелетия больше никогда не увидит свет.","Но где-то далеко, может, есть ещё один страж.","КОНЕЦ: Падение."]

const ENDING_TRUE := ["Ты не только победил Бездну, но и очистил свою душу и нашел верных друзей.","Замок Тысячелетия восстал из пепла в былом величии. Свет, который ты вернул, теперь будет гореть вечно!","Ты стал легендой, о которой будут слагать песни. Последний страж стал вечным героем.","КОНЕЦ: Истинное сияние Замка."]

const ENDING_DARK := ["Тьма одолела тебя. Проклятия в твоей колоде стали твоей сутью.","Ты не пал — ты растворился в Бездне, став её голосом.","Замок Тысячелетия погас. Навсегда. И в темноте теперь шепчут твоим голосом.","КОНЕЦ: Пучина тьмы."]

const ENDING_HINTS := {
	"true": "Условия: победить Хозяина Бездны, имея 0 проклятий в колоде, 3+ спутников и 8+ убитых боссов за забег.",
	"good": "Условия: победить Хозяина Бездны с чистой колодой (0 проклятий) и 2+ спутниками.",
	"neutral": "Условия: победить Хозяина Бездны, но с проклятиями в колоде или в одиночку.",
	"bad": "Условия: погибнуть в бою. Замок Тысячелетия останется во тьме.",
	"dark": "Условия: погибнуть, неся в колоде 3+ проклятия — или победить Бездну с 5+ проклятиями, став её частью."
}

const NPC_DEFS := {
"Лира":{"title":"Странница-лучник","desc":"Стреляет каждый ход по самому раненому врагу: 4 урона +2 за каждую пройденную локацию. Добивает цель, если выстрела хватает","eff":"atk","val":3,"colors":{"H":Color("3a2a5a"),"D":Color("1a1024"),"E":Color("ffe48a")},"dialogs":["Лира: Я ищу сестру. Она ушла в катакомбы и не вернулась.","Лира: Я не прошу тебя спасать её вместо меня. Просто не дай замку скрыть ещё одну дверь."],"battle_lines":["Лира: Лови момент!","Лира: Я прикрою!","Лира: Ещё немного!"]},
"Бром":{"title":"Щитоносец","desc":"Щит каждый ход: +6 блока +3 за каждую пройденную локацию","eff":"block","val":6,"colors":{"H":Color("2a4a3a"),"D":Color("10241a"),"E":Color("aef2c0")},"dialogs":["Бром: Деревня у подножия замка. Её атакуют тени.","Бром: Я умею держать оборону. Но мне нужен кто-то, кто поможет закрыть источник теней."],"battle_lines":["Бром: За мной!","Бром: Щит выдержит!"]},
"Ная":{"title":"Целительница","desc":"Лечит каждый ход: 3 HP +2 за каждую пройденную локацию и полностью снимает яд и поджог","eff":"heal","val":3,"colors":{"H":Color("4a2a3a"),"D":Color("24101a"),"E":Color("ff9ace")},"dialogs":["Ная: Раненые повсюду.","Ная: Я ищу способ вернуть стражам их имена. Не все раны видны на теле."],"battle_lines":["Ная: Раны затянутся.","Ная: Дыши ровно."]},
"Тор":{"title":"Берсерк","desc":"+2 силы всегда (+1 за каждые 2 пройденные локации), ещё +5 силы при HP<50%","eff":"rage","val":5,"colors":{"H":Color("5a2a1a"),"D":Color("2a1010"),"E":Color("ffcc44")},"dialogs":["Тор: Я ищу достойного противника.","Тор: Замок отнял у меня чемпиона. Я верну себе право закончить поединок честно."],"battle_lines":["Тор: КРОВЬ!","Тор: Славно!"]},
"Элира":{"title":"Магичка","desc":"+1 энергии и +1 карта каждый ход, плюс блок 3 +1 за каждую пройденную локацию","eff":"energy","val":1,"colors":{"H":Color("3a1a4a"),"D":Color("1a0a24"),"E":Color("c8a0ff")},"dialogs":["Элира: Мне нужна запретная книга.","Элира: В ней записано настоящее имя замка. Без него мы будем сражаться только с его тенями."],"battle_lines":["Элира: Сила течёт!","Элира: Ещё заклинание!"]},
}

const HERO_BATTLE_LINES := [
	"Руни: За замок!",
	"Руни: Свет — это не украшение. Это броня.",
	"Руни: Ещё немного. Ещё один удар.",
	"Руни: Мастер, смотри — я всё ещё стою.",
	"Руни: Тьма — просто очень длинная ночь.",
	"Руни: Боль — доказательство, что я жив.",
	"Руни: Не сегодня, Бездна.",
	"Руни: Я — последний страж. И этого достаточно.",
	"Руни: Держись, сердце. Ещё один бой.",
	"Руни: Свет вернётся. Я это обещал.",
	"Руни: Ты хочешь тьму? Получи клинок в ответ.",
	"Руни: Каждый удар здесь — по памяти тех, кого не стало.",
]

# Подключаемые PNG-спрайты из папки res://assets (пиксельная фильтрация NEAREST).

const COMPANION_SPRITES := {
	"Лира": "res://assets/companions/01_lyra.png",
	"Бром": "res://assets/companions/02_brom.png",
	"Ная": "res://assets/companions/03_naya.png",
	"Тор": "res://assets/companions/04_thor.png",
	"Элира": "res://assets/companions/05_elira.png"
}

const WANDERER_SPRITES := {
	"Старый картограф Яша": "res://assets/npcs/01_yasha.png",
	"Бывший стражник Гоша": "res://assets/npcs/02_gosha.png",
	"Хранительница архива Ада": "res://assets/npcs/03_ada.png",
	"Певица с крыш Лика": "res://assets/npcs/04_lika.png",
	"Механик лифтов Фёдор": "res://assets/npcs/05_fedor.png"
}

# V67: старые картинки мобов удалены; спрайты новых мобов и боссов берутся из mob_data.gd (assets/enemies/v66 и v67).
const ADDITIONAL_ENEMY_SPRITES := {}

# V67: старые «дополнительные» мобы удалены; все мобы описаны в mob_data.gd.
const ADDITIONAL_ENEMIES := []

const BIOME_MAP_ART := BIOME_BATTLE_ART_PATHS

const COMPANION_MAP := ["..HHHH..",".HHHHHH.",".HE..EH.",".HHHHHH.",".HDDDDH.","HHHHHHHH","HDDDDDDH","HDDDDDDH",".HDDDDH.","..H..H..","..H..H..",".HH..HH."]
# ============================ ГРАФИКА ============================

const ICON_MAPS := {
"sword":[".......X","......XX",".....XX.","X...XX..","XX.XX...","XXXX....",".XX.....","X.XX...."],
"dagger":[".....XX.","....XXX.","....XX..","X..XX...",".XXXX...",".XXX....","..XX....",".X..X..."],
"flame":["....X...","...XX...","..XXX...",".XXXXX..",".XXXXX..","..XXX...",".XXXXX..","..XXX..."],
"bolt":["...XXX..","..XXX...",".XXXX...","...XX...","..XX....",".XXX....","..XX....",".X......"],
"ice":["...X....","...X....","..XXX...","...X....","...X....","..XXX...","...X....","...X...."],
"shield":["XXXXXXX.","XXXXXXX.","X..X..X.","X..X..X.",".X...X..",".XXXXX..","..XXX...","...X...."],
"shield2":["XXXXXXXX","X..XX..X","X..XX..X","X..XX..X","X......X",".X....X.",".XXXXXX.","..XXXX.."],
"potion":["...XXX..","...X.X..","....X...","...XXX..","..XXXXX.","..XXXXX.","..XXXXX.","...XXX.."],
"heart":[".XX..XX.","XXXXXXXX","XXXXXXXX","XXXXXXXX",".XXXXXX.","..XXXX..","...XX...","........"],
"poison":["....X...","...XXX..","..XXXXX.",".XXXXXXX",".XXXXXXX",".XXXXXX.","..XXXX..","...XX..."],
"rage":["X..X..X.",".X.X.X..","..XXX...","XXXXXXX.","XXXXXXX.","..XXX...",".X.X.X..","X..X..X."],
"double":["X.....X.","XX...XX.",".XX.XX..","..XXX...","XXXXXXX.","..XXX...",".XX.XX..","XX...XX."],
"pierce":["......X.",".....XX.","....XX..","XXXX....",".XXX....","..XX....",".XX.....","X......."],
"weak":["..XXXX..",".X....X.","X......X","X......X","X......X","X......X",".X....X.","..XXXX.."],
"meteor":["......XX",".....XX.","....XX..","...XX...","..XXXX..",".XXXXX..","XXXXXXX.",".XXXXX.."],
"vortex":["..XXXX..",".X....X.","X..XX..X","X.XX.X.X","X.XX.X.X","X..XX..X",".X....X.","..XXXX.."],
}

const TALENT_TREE_ICON_MAP := [
	".......DD.......",
	"......DGGD......",
	".....DGGGGD.....",
	"....DGGGGGGD....",
	"...DGGGLLGGGD...",
	"..DGGGLLGGGGGD..",
	".DGGGGGGGGGGGGD.",
	"DGGGGGGGGGGGGGGD",
	".DGGGGGGGGGGGGD.",
	"..DDGGGGGGGGDD..",
	"....DGGGGGGD....",
	"......DTTD......",
	"......DTTD......",
	"......DTTD......",
	".....DDTTDD.....",
	"......DRRD......",
]

const TALENT_TREE_ICON_COLORS := {
	"D": Color("203c32"),
	"G": Color("4d8c50"),
	"L": Color("a2d86c"),
	"T": Color("95633e"),
	"R": Color("d5b86b"),
}

const HERO_MAP := [
	"........BBBBBBBB........",
	"......BBHHHHHHHHBB......",
	".....BHHHHHHHHHHHHB.....",
	".....BBHHHHHHHHHHBB.....",
	".....BBHHHHHHHHHHBB.....",
	".....BHHHHHHHHHHHHB.....",
	".....BBHHHHHHHHHHBB.....",
	"....BBHHDDDDDDDDHHBB....",
	"...BBHHDDDEDDDEDDHHBB...",
	"...BBHHDDDEDDDEDDHHBB...",
	"....BBHHDDDDDDDDHHBB....",
	".....BBHHHHHHHHHHBB.....",
	"....BBCCCCCCCCCCCCBB....",
	"....BCCCCCCCCCCCCCCB....",
	"....BBCCCCCCCCCCCCBB....",
	"...BBCCCCCCWCCCCCCBB....",
	"..BBCCCCCCWWWCCCCCCBB...",
	"..BBCCCCCCWGWCCCCCCBB...",
	"..BBCCCCCCGGGCCCCCCBB...",
	"..BBCCCCCCGGGCCCCCCBB...",
	"...BBACCCCCCCCCCCABB....",
	"...BBAACCCCCCCCCCAABB...",
	"...BBAACCCCCCCCCCAABB...",
	"...BBAASCCCCCCCCSAABB...",
	"....BBAASCCCCCCSAABB....",
	".....BBSSCCCCCCSSBB.....",
	"..BBCCCCCCCCCCCCCCCCBB..",
	"....BBCCC......CCCBB....",
	".....BBCC......CCBB.....",
	".....DDDD......DDDD.....",
	"....DDDDDD....DDDDDD...."
]

const HERO_COLORS := {"H":Color("101522"),"B":Color("354a67"),"D":Color("03050b"),"E":Color("f4f7ff"),"C":Color("151b29"),"A":Color("2a3c55"),"S":Color("070a12"),"W":Color("8b9bb1"),"G":Color("9b784b")}

const SWORD_MAP := ["...WW","...WW","...WW","...WW","..WW.",".WW..","XXX..",".X...",".X..."]

const SWORD_COLORS := {"W":Color("d8e0f0"),"X":Color("b8862e")}

const RAT_MAP := ["..M..........M..","..MM........MM..","...MMmmmmmmMM...","..MmmmmmmmmmmM..","..Mm.RR..RR.mM..","..Mm.RR..RR.mM..","..MmmmmmmmmmmM..",".MMmmmmmmmmmmMM.",".MmmmmmmmmmmmmM.",".MmmmrmmmmrmmmM.",".MmMmMmMmMmMmMm.",".MmmmmmmmmmmmmM.","..MmmmmmmmmmmM..","..Mm.mm..mm.mM..","..Mm.mm..mm.mM..",".MM..MM..MM..MM."]

const RAT_COLORS := {"M":Color("0d0812"),"m":Color("2c1626"),"r":Color("452038"),"R":Color("ff4a4a")}

const SKEL_MAP := ["...WWWWWW...","..WWWWWWWW..","..WWEEEEWW..","..WWWWWWWW..","...WCCCCW...","..WWWWWWWW..",".WWWWWWWWWW.",".WW.SSSS.WW.",".WW.SSSS.WW.",".WW.SSSS.WW.","..W..WW..W..",".....WW.....","....WWWW....","...WW..WW...","...WW..WW...","..WWW..WWW.."]

const SKEL_COLORS := {"W":Color("cfc8b8"),"E":Color("5ad0ff"),"C":Color("1a1a24"),"S":Color("6a7484")}

const EYE_MAP := ["....MMMM....","..MMMMMMMM..",".MMttttttMM.",".MttRRRRttM.",".MttRwwRttM.",".MttRRRRttM.",".MMttttttMM.","..MMMMMMMM..","....MMMM....","..M..MM..M..",".M....M...M."]

const EYE_COLORS := {"M":Color("0d0a16"),"t":Color("3a1440"),"R":Color("cc2244"),"w":Color("ffd0d0")}

const GOLEM_MAP := ["..GGG......GGG..","..GGGG....GGGG..","...GGGGGGGGGG...","..GGGGGGGGGGGG..","..GGgRRggRRgGG..","..GGGGGGGGGGGG..",".GGGGGGGGGGGGGG.",".GGgGGGGGGGGgGG.",".GGGGGGGGGGGGGG.","..GGGGGGGGGGGG..","..GGG.GGGG.GGG..","..GG..GGGG..GG..",".GGG..GGGG..GGG.",".GG....GG....GG."]

const GOLEM_COLORS := {"G":Color("3a3a4c"),"g":Color("23233a"),"R":Color("ff8830")}

const SHROOM_MAP := ["....GGGGGG....","..GGGGGGGGGG..",".GGgGGGGGGgGG.",".GGGGGGGGGGGG.","..GGGGGGGGGG..","....GGGGGG....","....CCCCCC....","....CCEECC....","....CCEECC....","....CCCCCC....","...CC....CC...","..CCC....CCC.."]

const SHROOM_COLORS := {"G":Color("5a7a3f"),"g":Color("c8e8a0"),"C":Color("c8b89a"),"E":Color("ff4a4a")}

const SHAMAN_MAP := ["....IIII....","...IIIIII...","..IIIIIIII..","..IIEIIIEI..","..IIIIIIII..","...IIIIII...","..IIIIIIII..",".IIIIIIIIII.",".IIIooooIII.",".IIIIIIIIII.",".IIIIIIIIII.","..IIIIIIII..","..II....II..",".III....III."]

const SHAMAN_COLORS := {"I":Color("4a6a9a"),"E":Color("aef2ff"),"o":Color("cfefff")}

const WOLF_MAP := [".........MM...","........MMMM..",".MM....MMMEEM.",".MMM..MMMMMMM.",".MMMMMMMMMMMM.","..MMMMMMMMMM..","..MMMMMMMMM...","..MM.MMM.MM...","..MM.MM..MM...","..M...M...M..."]

const WOLF_COLORS := {"M":Color("6a7a9a"),"E":Color("8ef2ff")}

const ANGEL_MAP := [".....WW.....","....WWWW....","...WWEEWW...","...WWWWWW...",".WWWWWWWWWW.","WW.WWWWWW.WW","WW.WWWWWW.WW",".W.WWWWWW.W.",".W.WWWWWW.W.","...WWWWWW...","...WW..WW...","...WW..WW...","..WWW..WWW..","..WW....WW.."]

const ANGEL_COLORS := {"W":Color("f4f4ff"),"E":Color("ffdd44")}

const HORROR_MAP := ["..AAAAAA..",".AAAAAAAA.","AAAAAAAAAA","AAEEAAEEAA","AAAAAAAAAA","AA.AAAA.AA","A..AAAA..A",".A.AAAA.A.","..AAAAAA..","...AAAA...","..A....A..","..A....A.."]

const HORROR_COLORS := {"A":Color("2a0a3a"),"E":Color("ff2266")}

const WITCH_MAP := ["..hhhh..",".hHHHHh.",".hHHHHh.","hEHHHHEh","hHHHHHHh",".hHHHHh.",".d.HH.d.","..d..d.."]

const WITCH_COLORS := {"h":Color("3a5a2a"),"H":Color("5a8a3a"),"E":Color("ffe030"),"d":Color("2a1a10")}

const TOAD_MAP := ["........",".g....g.","..gggg..",".GGGGGG.","gGGGGGGg",".gGGGGg.",".g.GG.g.","..g..g.."]

const TOAD_COLORS := {"g":Color("4a7a2a"),"G":Color("7ab84a")}

const SPIDER_MAP := ["L....R..",".L..R...","..XXXX..",".XXXXXX.","LXEEEEXR",".XXXXXX.","..XXXX..",".L....R."]

const SPIDER_COLORS := {"X":Color("4a6ac8"),"E":Color("ff4040"),"L":Color("6a8ae8"),"R":Color("6a8ae8")}

const ENEMY_ART := {"witch":{"map":WITCH_MAP,"colors":WITCH_COLORS},"toad":{"map":TOAD_MAP,"colors":TOAD_COLORS},"spider":{"map":SPIDER_MAP,"colors":SPIDER_COLORS},"rat":{"map":RAT_MAP,"colors":RAT_COLORS},"skel":{"map":SKEL_MAP,"colors":SKEL_COLORS},"eye":{"map":EYE_MAP,"colors":EYE_COLORS},"golem":{"map":GOLEM_MAP,"colors":GOLEM_COLORS},"shroom":{"map":SHROOM_MAP,"colors":SHROOM_COLORS},"shaman":{"map":SHAMAN_MAP,"colors":SHAMAN_COLORS},"wolf":{"map":WOLF_MAP,"colors":WOLF_COLORS},"angel":{"map":ANGEL_MAP,"colors":ANGEL_COLORS},"horror":{"map":HORROR_MAP,"colors":HORROR_COLORS}}

const ENEMY_ELITE_COLORS := {"witch":{"h":Color("2a0a1a"),"H":Color("6a1a3a"),"E":Color("ff60c0")},"toad":{"g":Color("3a1a4a"),"G":Color("c060e0")},"spider":{"X":Color("5a1a5a"),"E":Color("ff5050"),"L":Color("a060e0"),"R":Color("a060e0")},"rat":{"M":Color("1a0a0a"),"m":Color("5a1a20"),"r":Color("7a2a30"),"R":Color("ff8844")},"skel":{"W":Color("e8d88a"),"E":Color("ffb84a"),"C":Color("2a1a08"),"S":Color("b8862e")},"eye":{"M":Color("14081e"),"t":Color("3a1450"),"R":Color("d844ff"),"w":Color("ffd0ff")},"shroom":{"G":Color("8a2a4a"),"g":Color("ffb0c8"),"C":Color("d8c0a0"),"E":Color("ff2a2a")},"wolf":{"M":Color("d8e8f2"),"E":Color("ff4a4a")},"shaman":{"I":Color("8a3a2a"),"E":Color("ffcc44"),"o":Color("ffb050")},"golem":{"G":Color("5a2a3a"),"g":Color("38182a"),"R":Color("ff4488")},"angel":{"W":Color("ffe4a0"),"E":Color("ff2222")},"horror":{"A":Color("5a1a1a"),"E":Color("ffaa00")}}

const BOSS_COLORS := [{"G":Color("3a3a4c"),"g":Color("23233a"),"R":Color("ff8830")},{"G":Color("3f5a35"),"g":Color("24301f"),"R":Color("c8ff60")},{"G":Color("6a8ab8"),"g":Color("3a4a6a"),"R":Color("aef2ff")},{"G":Color("7a3a2a"),"g":Color("4a2018"),"R":Color("ffb030")},{"G":Color("6a4a8a"),"g":Color("3a2050"),"R":Color("d8a0ff")},{"G":Color("3a5a2a"),"g":Color("1a3018"),"R":Color("a0ff70")},{"G":Color("8a8ac8"),"g":Color("4a4a7a"),"R":Color("ffff80")},{"G":Color("c8b060"),"g":Color("8a7030"),"R":Color("ffffe0")},{"G":Color("4a2a6a"),"g":Color("2a1040"),"R":Color("e080ff")},{"G":Color("6a0a1a"),"g":Color("3a040a"),"R":Color("ff2040")}]

const CHEST_MAP := ["..............","..WWWWWWWWWW..",".WWWWWWWWWWWW.",".WwwwwwwwwwwW.",".WGGGGGGGGGGW.",".WwwwwLLwwwwW.",".WWWWWWWWWWWW.",".WwwwwLLwwwwW.",".WWWWWWWWWWWW.","..WWWWWWWWWW.."]

const CHEST_COLORS := {"W":Color("3a2410"),"w":Color("7a4a22"),"G":Color("b8862e"),"L":Color("ffe97a")}

const CASTLE_MAP := ["..Y......Y..",".YY......YY.",".WWWWWWWWWW.",".W.W.WW.W.W.",".WWWWWWWWWW.",".W.W.WW.W.W.",".WWWWWWWWWW.",".WWWWYYWWWW.",".WWWWWWWWWW."]

const CASTLE_COLORS := {"W":Color("5a5a72"),"Y":Color("ffd84a")}

const CHORD_SETS := [[[110.0,220.0,261.63,329.63],[87.31,174.61,220.0,261.63],[65.41,130.81,196.0,329.63],[98.0,196.0,246.94,293.66]],[[146.83,293.66,349.23,440.0],[110.0,220.0,261.63,329.63],[130.81,261.63,329.63,392.0],[98.0,196.0,246.94,311.13]],[[174.61,349.23,440.0,523.25],[130.81,261.63,329.63,392.0],[146.83,293.66,349.23,440.0],[110.0,220.0,261.63,329.63]],[[82.41,164.81,207.65,261.63],[73.42,146.83,185.0,233.08],[61.74,123.47,155.56,196.0],[92.5,185.0,233.08,277.18]]]

const BEATS := [0.6,0.5,0.68,0.45,0.55,0.62,0.48,0.4,0.52,0.7]
# КЛАССЫ КАРТ: синергия — подряд две карты одного класса дают бонус

const CARD_CLASSES := {"rage":"Воин","sword":"Воин","dagger":"Воин","double":"Воин","pierce":"Воин","meteor":"Маг","vortex":"Воин","shield":"Страж","shield2":"Страж","heart":"Кровь","bolt":"Маг","ice":"Маг","flame":"Маг","weak":"Маг","poison":"Природа","potion":"Природа"}

const MAP_TITLES := {"run":"Этаж","battle":"Бой","elite":"Элита","chest":"Сундук","fire":"Костёр","campfire":"Костёр","rest":"Костёр","shop":"Магазин","event":"Событие","boss":"Босс","altar":"Алтарь","forge":"Наковальня","secret":"Секрет"}

const BIOME_TONES := {
	0: {"pitch": 1.000, "drum": 1.00, "lead": 1.00}, # Катакомбы — мрачный минор
	1: {"pitch": 1.189, "drum": 1.15, "lead": 1.20}, # Грибные гроты — выше и шепчет
	2: {"pitch": 0.794, "drum": 0.85, "lead": 1.35}, # Ледяные пещеры — низкий гул
	3: {"pitch": 1.335, "drum": 1.40, "lead": 1.50}, # Кузня бездны — жёстко и звонко
	4: {"pitch": 1.059, "drum": 1.00, "lead": 1.65}, # Кристальные шахты — хрустально
	5: {"pitch": 0.891, "drum": 0.80, "lead": 1.10}, # Проклятое болото — вязко
	6: {"pitch": 1.498, "drum": 1.20, "lead": 2.00}, # Небесная крепость — светло
	7: {"pitch": 1.122, "drum": 1.50, "lead": 1.80}, # Обитель богов — торжественно
	8: {"pitch": 0.944, "drum": 1.00, "lead": 1.40}, # Временной разлом — зыбко
	9: {"pitch": 0.667, "drum": 1.60, "lead": 0.90}, # Трон бездны — глубже некуда
}

const COIN_MAP := ["..XXXX..",".X....X.","X..XX..X","X..XX..X","X......X","X......X",".X....X.","..XXXX.."]

const QMARK_MAP := ["..XXXX..",".X....X.",".....XX.","....XX..","...XX...","...XX...","........","...XX..."]

const CROWN_MAP := ["X.X.X.X.","XXXXXXXX","XXXXXXXX",".XXXXXX.",".XXXXXX.",".XXXXXX.",".XXXXXX.","........"]

const YA_GRAF := [".XX.","X..X",".XX.","..X.",".X..","X..."]

# V67: запасной враг на случай ошибки в имени; реальные мобы живут в mob_data.gd.
const ENEMY_DEFS := [
{"name":"Могильщик","hp":18,"dmg":3,"style":"fast","map":"golem","biome":0},
]

const ENCOUNTERS := {
0:[["Могильщик"],["Кровавый нетопырь","Кровавый нетопырь"],["Могильщик","Восковой призрак"],["Восковой призрак","Кровавый нетопырь"]],
1:[["Грибная черепаха"],["Поганка-попрыгун","Поганка-попрыгун"],["Грибная черепаха","Споротканка"],["Споротканка","Поганка-попрыгун"]],
2:[["Ледяной дикобраз"],["Ловец-морозник","Ловец-морозник"],["Ледяная паучиха","Ледяной дикобраз"],["Ловец-морозник","Ледяная паучиха"]],
3:[["Кузнечный демон"],["Шлаковый ползун","Шлаковый ползун"],["Кузнечный демон","Плавильщик"],["Плавильщик","Шлаковый ползун"]],
4:[["Крот-копатель"],["Резчик самоцветов","Звонарь шахты"],["Звонарь шахты","Крот-копатель"],["Крот-копатель","Крот-копатель"]],
5:[["Старый энт"],["Блуждающий огонёк","Блуждающий огонёк"],["Болотный охотник","Старый энт"],["Болотный охотник","Блуждающий огонёк"]],
6:[["Небесный палач"],["Громовая птица","Громовая птица"],["Фанатик-смертник","Небесный палач"],["Громовая птица","Фанатик-смертник"]],
7:[["Страж храма"],["Каратель света","Каратель света"],["Страж храма","Кадильный монах"],["Кадильный монах","Каратель света"]],
8:[["Зеркальный страж"],["Эхо-убийца","Эхо-убийца"],["Зеркальный страж","Хранитель часов"],["Хранитель часов","Эхо-убийца"]],
9:[["Страж пустоты"],["Падальщик бездны","Падальщик бездны"],["Страж пустоты","Жрец рока"],["Жрец рока","Падальщик бездны"]],
}

const EVENTS := [
{"id":101,"type":"neutral","title":"Алтарь первородного сердца","desc":"Под каменной ладонью бьётся живое сердце, и от его ударов дрожит пол. Оно готово укрепить тело того, кто коснётся алтаря, но с радостью примет и подношение.","choices":[{"text":"Коснуться алтаря: +8 к макс. HP и +8 HP","eff":{"max_hp":8,"heal":8}},{"text":"Оставить подношение: +25 Я-коинов","eff":{"gold":25}}]},
{"id":1,"type":"good","title":"Забытый тайник","desc":"Под осевшей плитой проступает край старого сундука, окованного ржавым железом. Замок давно сгнил, а на крышке ещё виден знак забытого искателя кладов.","choices":[{"text":"Открыть","eff":{"card_random":"rare","gold":10}},{"text":"Уйти","eff":{}}]},
{"id":4,"type":"good","title":"Древний свиток","desc":"На каменной полке лежит свиток, перевязанный выцветшей лентой. Чернила на нём слабо светятся, будто заклинание всё ещё ждёт голоса, который его прочтёт.","choices":[{"text":"Прочесть","eff":{"card_random":"epic","gold":10}},{"text":"Оставить","eff":{}}]},
{"id":5,"type":"good","title":"Дух-хранитель","desc":"Из трещины в стене поднимается бледный дух-хранитель в истлевших доспехах. Он долго смотрит на тебя и протягивает ладонь, в которой тлеет древняя сила.","choices":[{"text":"Принять","eff":{"strength":3}},{"text":"Отказать","eff":{}}]},
{"id":6,"type":"good","title":"Кристалл жизни","desc":"В нише пульсирует алый кристалл, и каждый его удар отзывается теплом в груди. Его свет можно забрать с собой, а можно разбить камень и выпустить жизнь наружу.","choices":[{"text":"Взять","eff":{"max_hp":10}},{"text":"Разбить","eff":{"heal":20}}]},
{"id":7,"type":"good","title":"Рунический камень","desc":"На полу лежит плоский камень с вырезанной руной защиты. Стоит поднести к ней руку, как воздух густеет и холодный металл будто ложится тебе на плечи.","choices":[{"text":"Активировать","eff":{"stone":5}},{"text":"Уйти","eff":{}}]},
{"id":8,"type":"good","title":"Мудрый отшельник","desc":"У потухшего костра сидит седой отшельник в рваном плаще. Он говорит, что повидал сотни путников, и готов поделиться знанием с тем, кто умеет слушать.","choices":[{"text":"Слушать","eff":{"card_random":"rare"}},{"text":"Даровать монету","eff":{"gold":-10,"card_random":"epic"}}]},
{"id":10,"type":"good","title":"Родник","desc":"Сквозь камни катакомб пробивается родник с чистой холодной водой. Здесь не пахнет гнилью и тленом — редкое место, где можно перевести дух и наполнить флягу.","choices":[{"text":"Пить","eff":{"heal":20}},{"text":"Набрать","eff":{"heal":12,"block":8}}]},
{"id":11,"type":"good","title":"Статуя героя","desc":"В зале стоит статуя безымянного героя с отбитым щитом. Её взгляд устремлён вглубь подземелья, и кажется, что камень делится отвагой с каждым, кто склонит голову.","choices":[{"text":"Преклониться","eff":{"strength":2,"max_hp":5}},{"text":"Уйти","eff":{}}]},
{"id":12,"type":"good","title":"Пыльный фолиант","desc":"На пюпитре покоится пыльный фолиант с медными застёжками. Страницы шуршат сами по себе, словно книга торопится показать тебе одно-единственное заклинание.","choices":[{"text":"Прочесть","eff":{"energy_per_turn":1}},{"text":"Закрыть","eff":{}}]},
{"id":13,"type":"good","title":"Осколок звезды","desc":"В пепле лежит осколок упавшей звезды, тёплый, как живая ладонь. Его свет не гаснет даже здесь, в глубине катакомб, куда не заглядывает ни одна звезда.","choices":[{"text":"Взять","eff":{"card_random":"epic"}},{"text":"Оставить","eff":{}}]},
{"id":14,"type":"good","title":"Дар феи","desc":"Крошечная фея вспыхивает над твоей головой, звонко смеётся и растворяется в темноте. После неё в воздухе ещё кружит искра, которую можно успеть поймать.","choices":[{"text":"Поймать искру","eff":{"regen":3}},{"text":"Поклониться","eff":{"heal":15}}]},
{"id":15,"type":"good","title":"Тайная комната","desc":"Ты задеваешь выступ, и часть стены с глухим скрежетом уходит в сторону. За ней открывается тайная комната, в которую никто не входил много лет.","choices":[{"text":"Войти","eff":{"gold":20,"card_random":"rare"}},{"text":"Уйти","eff":{}}]},
{"id":16,"type":"good","title":"Колодец силы","desc":"Из глубины старого колодца поднимается тёплый пар, и от него по коже бегут мурашки силы. Вода в нём тяжёлая, тёмная и будто живая.","choices":[{"text":"Окунуться","eff":{"strength":4}},{"text":"Набрать воды","eff":{"heal":10}}]},
{"id":17,"type":"good","title":"Забытый доспех","desc":"На каменном постаменте стоит доспех, нетронутый ни ржавчиной, ни пылью. Кажется, прежний хозяин оставил его здесь для того, кто дойдёт так далеко.","choices":[{"text":"Взять","eff":{"equip_random":"armor"}},{"text":"Уйти","eff":{}}]},
{"id":18,"type":"good","title":"Меч в камне","desc":"Посреди зала из расколотого валуна торчит рукоять клинка. Многие пытались его вытащить — вокруг лежат их сломанные мечи и истлевшие перчатки.","choices":[{"text":"Вытащить","eff":{"equip_random":"weapon"}},{"text":"Уйти","eff":{}}]},
{"id":19,"type":"good","title":"Золотое кольцо","desc":"В грязи у стены блестит кольцо из тусклого золота. Оно лежит так, будто его обронили только что, хотя рядом нет ни следа, ни живой души.","choices":[{"text":"Взять","eff":{"equip_random":"ring"}},{"text":"Уйти","eff":{}}]},
{"id":20,"type":"good","title":"Светящийся амулет","desc":"На ржавом крюке висит амулет, и его камень мерно пульсирует в такт твоему сердцу. Он словно узнал тебя и тихо зовёт примерить его.","choices":[{"text":"Надеть","eff":{"equip_random":"amulet"}},{"text":"Уйти","eff":{}}]},
{"id":21,"type":"good","title":"Руна в стене","desc":"В кладке стены проступает руна, налитая мягким голубым светом. От неё веет древней магией, которая ждёт прикосновения живой руки.","choices":[{"text":"Коснуться","eff":{"equip_random":"rune"}},{"text":"Уйти","eff":{}}]},
{"id":22,"type":"good","title":"Духовный наставник","desc":"Из темноты доносится спокойный голос, который зовёт тебя по имени. Он не угрожает и не просит — лишь предлагает совет тому, кто готов слушать.","choices":[{"text":"Слушать","eff":{"flat_dmg":2}},{"text":"Ответить","eff":{"heal":20}}]},
{"id":23,"type":"good","title":"Фонтан бодрости","desc":"В нише журчит маленький фонтан, вода в нём искрится, словно в ней растворён свет. Даже одного глотка хватит, чтобы усталость отступила.","choices":[{"text":"Испить","eff":{"max_energy":1}},{"text":"Умыться","eff":{"heal":10}}]},
{"id":24,"type":"good","title":"Реликвия на алтаре","desc":"На алтаре, в кольце оплавленных свечей, лежит древняя реликвия. Пыль вокруг не тронута — никто не решался взять её до тебя.","choices":[{"text":"Взять","eff":{"relic_random":true}},{"text":"Оставить","eff":{}}]},
{"id":25,"type":"good","title":"Зелье на полу","desc":"Среди осколков на полу уцелел один пузырёк, и жидкость в нём медленно перетекает, будто дышит. Алхимик, оставивший его, явно знал своё дело.","choices":[{"text":"Выпить","eff":{"potion_random":true}},{"text":"Уйти","eff":{}}]},
{"id":26,"type":"good","title":"Волшебный гриб","desc":"Из трещины в полу растёт гриб с бледной светящейся шляпкой. Его мягкое сияние разгоняет тьму, а запах напоминает о летнем лесе наверху.","choices":[{"text":"Съесть","eff":{"heal":15,"regen":2}},{"text":"Взять","eff":{"heal":8}}]},
{"id":27,"type":"good","title":"Клад искателя","desc":"В конце узкой пещеры стоит сундук искателя кладов, придавленный камнем. Рядом лежит обрывок карты с крестиком — ты нашёл то самое место.","choices":[{"text":"Открыть","eff":{"gold":15,"potion_random":true}},{"text":"Уйти","eff":{}}]},
{"id":28,"type":"good","title":"Светлый дух","desc":"Тёплый светлый дух возникает рядом и обвивает тебя мягким сиянием. Он предлагает защиту на дальнейшем пути, не прося ничего взамен.","choices":[{"text":"Принять","eff":{"block":10,"thorns":2}},{"text":"Уйти","eff":{}}]},
{"id":29,"type":"good","title":"Карта в грязи","desc":"В грязи у порога лежит игральная карта, исписанная светящимися рунами. Она не размокла и не истёрлась — магия бережёт её для нового хозяина.","choices":[{"text":"Взять","eff":{"card_random":"rare"}},{"text":"Уйти","eff":{}}]},
{"id":30,"type":"good","title":"Кристалл маны","desc":"Под потолком висит кристалл, в котором медленно клубится синий свет маны. Его можно забрать целиком или выпить накопленную силу прямо сейчас.","choices":[{"text":"Взять","eff":{"energy_per_turn":1}},{"text":"Использовать","eff":{"heal_full":true}}]},
{"id":31,"type":"good","title":"Щит павшего","desc":"У стены лежит иссечённый щит павшего героя, а рядом — его кости, сложенные кем-то с уважением. Щит ещё крепок и мог бы послужить тебе.","choices":[{"text":"Взять","eff":{"equip_random":"armor"}},{"text":"Почтить","eff":{"block":15}}]},
{"id":32,"type":"good","title":"Чаша жизни","desc":"На каменном столе стоит чаша, из которой поднимается тёплый золотистый пар. От неё веет покоем и благом, какого не встретишь в катакомбах.","choices":[{"text":"Выпить","eff":{"max_hp":8,"heal":8}},{"text":"Уйти","eff":{}}]},
{"id":33,"type":"good","title":"Сокровищница","desc":"Ты попадаешь в сокровищницу забытого рода: монеты лежат грудами, кубки опрокинуты. Можно набрать полные руки, а можно действовать осторожно.","choices":[{"text":"Грести","eff":{"gold":30}},{"text":"Взять аккуратно","eff":{"gold":15,"card_random":"rare"}}]},
{"id":35,"type":"neutral","title":"Статуя с монетой","desc":"В нише стоит каменная статуя с протянутой ладонью, на которой блестят старые монеты. Говорят, брошенная ей монета приносит удачу в бою.","choices":[{"text":"Бросить","eff":{"gold":-10,"heal":15}},{"text":"Уйти","eff":{}}]},
{"id":36,"type":"neutral","title":"Кузнец-призрак","desc":"У холодного горна стоит полупрозрачный кузнец и молча стучит молотом по пустой наковальне. За плату он готов перековать одну из твоих карт.","choices":[{"text":"Заплатить 20","eff":{"gold":-20,"upgrade_random_card":true}},{"text":"Уйти","eff":{}}]},
{"id":37,"type":"neutral","title":"Гадалка","desc":"Гадалка в рваной шали раскладывает потёртые карты на перевёрнутом ящике. Она обещает рассказать о твоей судьбе — если ты готов заплатить.","choices":[{"text":"Спросить (10 монет)","eff":{"gold":-10,"card_random":"rare"}},{"text":"Уйти","eff":{}}]},
{"id":39,"type":"neutral","title":"Торговец-странник","desc":"Странник с огромным заплечным мешком машет тебе рукой. В мешке звякают склянки, и он клянётся, что его зелья лучшие во всех катакомбах.","choices":[{"text":"Купить зелье (20)","eff":{"gold":-20,"potion_random":true}},{"text":"Уйти","eff":{}}]},
{"id":41,"type":"neutral","title":"Дух войны","desc":"Перед тобой встаёт дух войны в рогатом шлеме и ударяет копьём о камень. Он хочет проверить, хватит ли тебе смелости принять его вызов.","choices":[{"text":"Принять вызов","eff":{"strength":2,"self_damage":5}},{"text":"Отступить","eff":{}}]},
{"id":42,"type":"neutral","title":"Загадка сфинкса","desc":"Каменный сфинкс преграждает путь, и его глаза горят тусклым светом. Он задаёт загадку и ждёт ответа, не сводя с тебя тяжёлого взгляда.","choices":[{"text":"Ответить","eff":{"card_random":"epic","self_damage":5}},{"text":"Промолчать","eff":{}}]},
{"id":45,"type":"neutral","title":"Грибной круг","desc":"Посреди зала кольцом растут бледные грибы, и воздух внутри круга тихо гудит. Встать в его центр — значит довериться магии, которую никто не понимает.","choices":[{"text":"Встать в центр","eff":{"max_hp":3,"self_damage":3}},{"text":"Обойти","eff":{}}]},
{"id":47,"type":"neutral","title":"Пьедестал с книгой","desc":"На пьедестале лежит раскрытая книга, и из её страниц доносится едва слышный шёпот. Он то обещает тайны, то предостерегает тебя.","choices":[{"text":"Взять","eff":{"card_random":"rare","curse":true}},{"text":"Уйти","eff":{}}]},
{"id":48,"type":"neutral","title":"Дух-советчик","desc":"Дух в капюшоне ждёт у развилки и обещает подсказать верный путь. Но его советы никогда не бывают бесплатными — он требует подношения.","choices":[{"text":"Заплатить 15","eff":{"gold":-15,"strength":3}},{"text":"Уйти","eff":{}}]},
{"id":54,"type":"neutral","title":"Колодец желаний","desc":"Старый колодец желаний зарос мхом, на дне поблёскивают тысячи монет. Говорят, если бросить свою, подземелье ответит на желание — так или иначе.","choices":[{"text":"Бросить (10)","eff":{"gold":-10,"random_effect":true}},{"text":"Уйти","eff":{}}]},
{"id":55,"type":"neutral","title":"Странный гриб","desc":"Под ногами растёт пятнистый гриб с фиолетовой шляпкой. Пахнет он странно: то ли мёдом, то ли кровью, — и никто не скажет, что будет, если его съесть.","choices":[{"text":"Съесть","eff":{"random_effect":true}},{"text":"Выбросить","eff":{}}]},
{"id":60,"type":"neutral","title":"Ледяная статуя","desc":"Изо льда вырезана статуя героя, и его застывшее лицо полно скорби. Холод от неё проникает под кожу, словно лёд помнит каждого, кто прошёл мимо.","choices":[{"text":"Преклониться","eff":{"strength":1}},{"text":"Разбить","eff":{"self_damage":5}}]},
{"id":61,"type":"neutral","title":"Мудрая сова","desc":"На сломанной балке сидит огромная сова и смотрит на тебя немигающими жёлтыми глазами. Кажется, она знает об этих катакомбах больше, чем кто-либо.","choices":[{"text":"Спросить","eff":{"draw_per_turn":1,"gold":-10}},{"text":"Уйти","eff":{}}]},
{"id":62,"type":"neutral","title":"Трон без короля","desc":"В пустом зале стоит трон из чёрного камня, а корона давно скатилась в пыль. Трон будто зовёт присесть и ощутить хоть каплю былой власти.","choices":[{"text":"Сесть","eff":{"max_energy":1,"self_damage":5}},{"text":"Уйти","eff":{}}]},
{"id":63,"type":"neutral","title":"Обелиск","desc":"Посреди зала высится древний обелиск, покрытый стёртыми письменами. Камень тёплый на ощупь, и под ладонью чувствуется слабое биение.","choices":[{"text":"Коснуться","eff":{"energy_per_turn":1,"self_damage":5}},{"text":"Уйти","eff":{}}]},
{"id":64,"type":"neutral","title":"Дух-меняла","desc":"Сутулый дух-меняла перебирает призрачные монеты на кривом прилавке. Он охотно меняет здоровье на монеты и, кажется, никогда не прогадывает.","choices":[{"text":"Обменять (10 HP → 15 Я-коинов)","eff":{"self_damage":10,"gold":15}},{"text":"Уйти","eff":{}}]},
{"id":65,"type":"neutral","title":"Странный алтарь","desc":"На алтаре лежат чужие карты, а в центре зияет пустое место. Алтарь готов взять одну из твоих карт и дать взамен другую — выбор за ним.","choices":[{"text":"Положить карту","eff":{"remove_random_card":true,"card_random":"rare"}},{"text":"Уйти","eff":{}}]},
{"id":66,"type":"neutral","title":"Свиток телепорта","desc":"На полу лежит свиток с печатью, от которой исходит голубое мерцание. Это заклинание перемещения, и никто не знает, куда оно тебя забросит.","choices":[{"text":"Прочесть","eff":{"heal":14,"draw_per_turn":1}},{"text":"Уйти","eff":{}}]},
{"id":67,"type":"neutral","title":"Кладбище","desc":"Ряды покосившихся надгробий тянутся во тьму, на камнях — имена павших искателей. Их можно почтить молчанием или поискать то, что они унесли с собой.","choices":[{"text":"Почтить","eff":{"heal":8}},{"text":"Обыскать","eff":{"gold":15,"self_damage":3}}]},
{"id":68,"type":"bad","title":"Тёмный алтарь","desc":"Чёрный алтарь покрыт засохшей кровью, и в его чаше пусто. Камень шепчет, что щедро вознаградит того, кто наполнит чашу хоть немного.","choices":[{"text":"Принести (5 HP → карта)","eff":{"self_damage":5,"card_random":"epic","curse":true}},{"text":"Уйти","eff":{}}]},
{"id":69,"type":"bad","title":"Ловушка","desc":"Под ногой что-то глухо щёлкает, и плита уходит вниз. Где-то в стенах скрипят механизмы — у тебя есть лишь миг, чтобы решить, что делать.","choices":[{"text":"Отпрыгнуть","eff":{"self_damage":8}},{"text":"Принять","eff":{"self_damage":15,"gold":15}}]},
{"id":70,"type":"bad","title":"Проклятый сундук","desc":"Сундук обвит чёрными цепями, и от него тянет холодом могилы. Внутри наверняка что-то ценное, но проклятие на замке не обещает ничего хорошего.","choices":[{"text":"Открыть","eff":{"gold":20,"curse":true}},{"text":"Уйти","eff":{}}]},
{"id":71,"type":"bad","title":"Засада","desc":"Из теней разом выходят враги, отрезая путь назад. Их оружие уже обнажено — можно принять бой или попытаться вырваться и бежать.","choices":[{"text":"Принять бой","eff":{"start_battle":true}},{"text":"Бежать","eff":{"self_damage":10}}]},
{"id":72,"type":"bad","title":"Шёпот тьмы","desc":"Тьма вокруг сгущается и начинает шептать тебе прямо в ухо. Её голос вкрадчив и обещает покой, если перестать сопротивляться.","choices":[{"text":"Бороться","eff":{"curse":true,"self_damage":5}},{"text":"Принять","eff":{"curse":true}}]},
{"id":73,"type":"bad","title":"Ядовитый туман","desc":"Коридор заполнен зеленоватым туманом, от которого щиплет глаза и першит в горле. Можно пройти напрямик или искать долгий обходной путь.","choices":[{"text":"Пройти","eff":{"poison_player":5}},{"text":"Обойти","eff":{"gold":-10}}]},
{"id":74,"type":"bad","title":"Огненная стена","desc":"Стена ревущего пламени преграждает дорогу, и жар опаляет брови. Пройти сквозь огонь быстро, но больно, обходной путь долог и тёмен.","choices":[{"text":"Прорваться","eff":{"self_damage":12}},{"text":"Обойти","eff":{"self_damage":5,"gold":-10}}]},
{"id":75,"type":"bad","title":"Демон-искуситель","desc":"Из серного дыма выступает демон с улыбкой торговца. Он предлагает силу, о которой ты и не мечтал, но его глаза не обещают ничего доброго.","choices":[{"text":"Принять","eff":{"strength":5,"curse":true}},{"text":"Отказать","eff":{"self_damage":5}}]},
{"id":76,"type":"bad","title":"Скелет-воин","desc":"Над грудой монет стоит скелет-воин в ржавой кольчуге. Его пустые глазницы следят за каждым шагом — клад он просто так не отдаст.","choices":[{"text":"Атаковать","eff":{"self_damage":8,"gold":20}},{"text":"Уйти","eff":{}}]},
{"id":78,"type":"bad","title":"Проклятие боли","desc":"Внезапная боль пронзает тело, словно в него вонзились невидимые иглы. Это древнее проклятие, и оно ищет, на кого перекинуться дальше.","choices":[{"text":"Терпеть","eff":{"self_damage":15}},{"text":"Проклясть","eff":{"curse":true,"self_damage":5}}]},
{"id":79,"type":"bad","title":"Древняя ловушка","desc":"Из щелей в стене с лязгом выдвигаются ржавые шипы. Они движутся всё быстрее — нужно увернуться или рвануться вперёд, пока не поздно.","choices":[{"text":"Увернуться","eff":{"self_damage":8}},{"text":"Рвануться","eff":{"self_damage":15,"card_random":"rare"}}]},
{"id":81,"type":"bad","title":"Вампир","desc":"Бледный вампир в истлевшем камзоле преграждает путь и облизывает клыки. Он голоден и готов либо сразиться, либо принять плату за проход.","choices":[{"text":"Сразиться","eff":{"self_damage":15,"gold":15}},{"text":"Заплатить","eff":{"gold":-30}}]},
{"id":82,"type":"bad","title":"Ледяной ветер","desc":"Из глубины тоннеля дует ледяной ветер, и кожа покрывается инеем. Можно пройти навстречу стуже или переждать её в тесной нише.","choices":[{"text":"Пройти","eff":{"self_damage":8}},{"text":"Спрятаться","eff":{"self_damage":3,"gold":-5}}]},
{"id":83,"type":"bad","title":"Проклятая монета","desc":"На камне лежит монета, холодная, как лёд, хотя вокруг тепло. На ней выбит чужой герб, и от неё тянет чем-то недобрым.","choices":[{"text":"Взять","eff":{"gold":20,"curse":true}},{"text":"Оставить","eff":{}}]},
{"id":84,"type":"bad","title":"Гнилая вода","desc":"Из трещины сочится мутная вода с запахом гнили. Жажда мучает, но здравый смысл подсказывает, что пить её — плохая затея.","choices":[{"text":"Пить","eff":{"poison_player":8}},{"text":"Уйти","eff":{}}]},
{"id":85,"type":"bad","title":"Ловец душ","desc":"В темноте вспыхивают бледные огни, и к тебе тянется ловец душ, сотканный из теней. Он уже чует твою жизнь и не намерен отпускать добычу.","choices":[{"text":"Бежать","eff":{"self_damage":10}},{"text":"Сразиться","eff":{"start_battle":true}}]},
{"id":86,"type":"bad","title":"Огненный демон","desc":"Из расплавленного камня поднимается огненный демон, и стены вокруг краснеют от жара. Он рычит и ищет, кого испепелить первым.","choices":[{"text":"Сразиться","eff":{"start_battle":true}},{"text":"Уйти","eff":{"self_damage":5}}]},
{"id":87,"type":"bad","title":"Ядовитый клинок","desc":"На каменной плите лежит клинок, лезвие которого покрыто зелёной маслянистой плёнкой. Яд опасен, но в бою такое оружие может решить исход.","choices":[{"text":"Взять","eff":{"equip_random":"weapon","curse":true}},{"text":"Уйти","eff":{}}]},
{"id":88,"type":"bad","title":"Ловушка-паутина","desc":"Ты влетаешь в липкую паутину, и нити тут же стягивают руки и ноги. Где-то наверху шуршат лапы — хозяин паутины уже спускается.","choices":[{"text":"Вырваться","eff":{"self_damage":8}},{"text":"Ждать","eff":{"self_damage":15,"gold":10}}]},
{"id":89,"type":"bad","title":"Проклятие слабости","desc":"Тьма вокруг начинает шептать о твоей слабости, о каждом проигранном бою. Её слова липнут к разуму и тянут силы из мышц.","choices":[{"text":"Слушать","eff":{"curse":true,"strength":-2}},{"text":"Заткнуть уши","eff":{"self_damage":5}}]},
{"id":90,"type":"bad","title":"Древний голем","desc":"Каменная фигура в углу вздрагивает, и в её груди загорается руна. Древний голем оживает, и путь дальше открыт лишь тому, кто его одолеет или откупится.","choices":[{"text":"Сразиться","eff":{"start_battle":true}},{"text":"Заплатить 40","eff":{"gold":-40}}]},
{"id":91,"type":"bad","title":"Обвал","desc":"Свод над головой трещит, и сверху сыплются камни. Через миг здесь будет завал — нужно бежать или искать укрытие.","choices":[{"text":"Бежать","eff":{"self_damage":12}},{"text":"Укрыться","eff":{"self_damage":5,"gold":-5}}]},
{"id":92,"type":"bad","title":"Призрак прошлого","desc":"Из стены выходит призрак в истлевшей одежде и тянет к тебе руки. В его глазах мольба, но прикосновение мёртвых редко обходится даром.","choices":[{"text":"Помочь","eff":{"self_damage":10,"heal":20}},{"text":"Отогнать","eff":{"curse":true}}]},
{"id":93,"type":"bad","title":"Жертвенный алтарь","desc":"Жертвенный алтарь покрыт старыми пятнами, а над ним выбита надпись о плате. Боги этого места примут кровь или монеты, но не уйдут ни с чем.","choices":[{"text":"Принести HP","eff":{"self_damage":15,"card_random":"epic"}},{"text":"Принести Я-коины","eff":{"gold":-30,"heal":10}}]},
{"id":94,"type":"bad","title":"Проклятое зеркало","desc":"В тёмном зеркале ты видишь своё отражение, но оно улыбается иначе. Стекло холодное, и за ним будто что-то шевелится.","choices":[{"text":"Коснуться","eff":{"curse":true,"max_hp":-5}},{"text":"Разбить","eff":{"self_damage":8}}]},
{"id":95,"type":"bad","title":"Страж-нежить","desc":"Из-под каменных плит поднимается страж-нежить и со скрежетом выпрямляется. Его меч всё ещё остёр, и он помнит свой долг.","choices":[{"text":"Сразиться","eff":{"start_battle":true}},{"text":"Уйти","eff":{"self_damage":5}}]},
{"id":96,"type":"bad","title":"Тёмный ритуал","desc":"Из соседнего зала доносится монотонное пение, и пол дрожит от тёмной магии. Кто-то проводит ритуал, и его можно прервать или подсмотреть.","choices":[{"text":"Прервать","eff":{"self_damage":8,"gold":15}},{"text":"Наблюдать","eff":{"curse":true,"card_random":"epic"}}]},
{"id":97,"type":"bad","title":"Ловушка с ядом","desc":"Из стены со свистом вылетает стрела с почерневшим наконечником. Яд на нём блестит в свете факела — времени почти нет.","choices":[{"text":"Увернуться","eff":{"poison_player":5}},{"text":"Принять","eff":{"poison_player":10,"gold":10}}]},
{"id":98,"type":"bad","title":"Проклятый доспех","desc":"На стойке висит доспех, по которому ползут чёрные прожилки тьмы. Он обещает защиту, но кажется, что сам металл чего-то ждёт от владельца.","choices":[{"text":"Надеть","eff":{"equip_random":"armor","curse":true}},{"text":"Уйти","eff":{}}]},
{"id":99,"type":"bad","title":"Гнев богов","desc":"Свод над головой темнеет, и где-то в вышине раскатывается гром, которого не может быть под землёй. Древние боги гневаются, и их взгляд обращён на тебя.","choices":[{"text":"Молиться","eff":{"self_damage":10}},{"text":"Бежать","eff":{"self_damage":5,"gold":-10}}]},
{"id":100,"type":"bad","title":"Око бездны","desc":"Посреди зала парит огромный глаз, и его зрачок медленно поворачивается к тебе. Око бездны смотрит прямо в душу и предлагает заглянуть в ответ.","choices":[{"text":"Заглянуть","eff":{"curse":true,"card_random":"legendary"}},{"text":"Отвернуться","eff":{"self_damage":8}}]},
{"id":110,"type":"good","title":"Табло объявлений","desc":"На стене приколоты пожелтевшие листы с просьбами о помощи, многие — с пятнами крови. Кто-то из тех, кто их писал, ещё может дождаться спасителя.","choices":[{"text":"Взять квест","eff":{"quest":true}},{"text":"Пройти мимо","eff":{}}]},
{"id":102,"type":"good","title":"Раненый путник","desc":"У стены сидит раненый путник, прижимая к груди окровавленную сумку. Он еле дышит и просит о помощи, обещая отблагодарить, если ты выполнишь его просьбу.","choices":[{"text":"Помочь и взять квест","eff":{"quest":true,"heal":5}},{"text":"Идти дальше","eff":{}}]},
{"id":103,"type":"bad","title":"Договор в пепле","desc":"На алтаре лежит договор, подписанный твоим почерком, хотя ты его не помнишь. Подпись ещё тёплая, а пепел вокруг шепчет о цене.","choices":[{"text":"Подписать: +25 Я-коинов и проклятие","eff":{"gold":25,"curse":true}},{"text":"Сжечь договор: потерять 6 HP","eff":{"self_damage":6}}]},
{"id":104,"type":"bad","title":"Демон-сборщик долгов","desc":"Демон-сборщик долгов раскрывает толстую книгу, где на одной из страниц стоит твоё имя. Он предлагает списать старый долг, но мелкие буквы в договоре шевелятся.","choices":[{"text":"Принять силу и проклятие","eff":{"strength":4,"curse":true}},{"text":"Отказаться","eff":{"self_damage":4}}]},
{"id":105,"type":"neutral","title":"Шепчущий колодец","desc":"Из глубины колодца шепчет голос, обещая редкую карту. Но эхо повторяет каждое слово дважды и просит оставить в колодце частицу себя.","choices":[{"text":"Взять карту и проклятие","eff":{"card_random":"rare","curse":true}},{"text":"Бросить монету","eff":{"gold":-12,"heal":8}}]},
{"id":106,"type":"bad","title":"Колокол под пеплом","desc":"Из-под слоя пепла глухо звонит колокол, и в его звоне слышится звон монет. Но каждый удар оставляет в памяти тяжёлый, неприятный след.","choices":[{"text":"Забрать 30 Я-коинов и проклятие пепла","eff":{"gold":30,"curse":true}},{"text":"Затушить звон: потерять 8 HP","eff":{"self_damage":8}}]},
{"id":107,"type":"bad","title":"Цепи смотрителя","desc":"Призрачный смотритель держит связку ржавых цепей и предлагает снять оковы с тела. Однако одну из цепей тебе придётся унести с собой.","choices":[{"text":"Получить +4 силы и проклятие цепей","eff":{"strength":4,"curse":true}},{"text":"Отказаться и потерять 5 Я-коинов","eff":{"gold":-5}}]},
{"id":108,"type":"neutral","title":"Пустая часовня","desc":"В пустой часовне не осталось ни алтаря, ни свечей, только гулкая тишина. Посреди пола стоит сосуд, в котором клубится чистая энергия.","choices":[{"text":"Взять энергию и проклятие пустоты","eff":{"energy_per_turn":1,"curse":true}},{"text":"Оставить сосуд и восстановить 10 HP","eff":{"heal":10}}]},
{"id":109,"type":"bad","title":"Эхо в колодце памяти","desc":"Эхо в колодце памяти возвращает забытое слово, а вместе с ним — давнюю боль. Слово сильное, но и рана, которую оно открывает, глубока.","choices":[{"text":"Взять редкую карту и проклятие эха","eff":{"card_random":"rare","curse":true}},{"text":"Закрыть колодец: потерять 10 HP","eff":{"self_damage":10}}]},
{"id":111,"type":"neutral","title":"Кости судьбы","desc":"Костяной стол усыпан знаками. Кости лежат ровно, будто ждут вашего слова. Один бросок решит, что примет судьба.","choices":[{"text":"Бросить d20 (риск: урон или джекпот)","eff":{"dice":{"sides":20,"bonus_per_curse":0,"outcomes":[{"min":1,"max":4,"text":"Кости треснули: 8 урона","eff":{"self_damage":8}},{"min":5,"max":10,"text":"Мелочь: 10 Я-коинов","eff":{"gold":10}},{"min":11,"max":15,"text":"Тёплый исход: лечение 12 HP","eff":{"heal":12}},{"min":16,"max":19,"text":"Редкая карта","eff":{"card_random":"rare"}},{"min":20,"max":20,"text":"ДЖЕКПОТ: легендарная карта и реликвия","eff":{"card_random":"legendary","relic_random":true}}]}}},{"text":"Уйти","eff":{}}]},
{"id":112,"type":"neutral","title":"Рулетка Безумного Шута","desc":"Шут сам раскручивает колесо из костей и хохочет. Колесо не знает пощады, но иногда дарит чудо.","choices":[{"text":"Крутить колесо d20 (риск: проклятие или зелье)","eff":{"dice":{"sides":20,"bonus_per_curse":0,"outcomes":[{"min":1,"max":5,"text":"Шут смеётся: проклятие в колоду","eff":{"curse":true}},{"min":6,"max":9,"text":"Пустышка: 5 урона","eff":{"self_damage":5}},{"min":10,"max":14,"text":"Монеты шута: 20 Я-коинов","eff":{"gold":20}},{"min":15,"max":18,"text":"Зелье из котла шута","eff":{"potion_random":true}},{"min":19,"max":20,"text":"Джекпот: реликвия и редкая карта","eff":{"relic_random":true,"card_random":"rare"}}]}}},{"text":"Прогнать шута","eff":{}}]},
{"id":113,"type":"bad","title":"Алтарь бездны","desc":"Алтарь дышит тьмой. Каждое ваше проклятие в колоде делает бросок опаснее, но и награда тяжелее.","choices":[{"text":"Бросить d20 (+1 к броску за каждое проклятие)","eff":{"dice":{"sides":20,"bonus_per_curse":1,"outcomes":[{"min":1,"max":4,"text":"Бездна поглощает 12 HP","eff":{"self_damage":12}},{"min":5,"max":9,"text":"Пустота: проклятие в колоду","eff":{"curse":true}},{"min":10,"max":14,"text":"Осколки: 25 Я-коинов","eff":{"gold":25}},{"min":15,"max":19,"text":"Тёмная награда: редкая карта","eff":{"card_random":"rare"}},{"min":20,"max":20,"text":"ДЖЕКПОТ: легендарная карта","eff":{"card_random":"legendary","max_hp":6}}]}}},{"text":"Отступить","eff":{}}]},
{"id":114,"type":"bad","title":"Провал в полу","desc":"Пол под ногами трещит, и в разломе зияет темнота. Оттуда тянет холодом и чем-то древним, а внизу, кажется, поблёскивает металл.","choices":[{"text":"Прыгнуть в трещину (d20)","eff":{"dice":{"sides":20,"bonus_per_curse":0,"outcomes":[{"min":1,"max":5,"text":"Удар о камень: 10 урона","eff":{"self_damage":10}},{"min":6,"max":10,"text":"Ушиб: 6 урона и 8 Я-коинов","eff":{"self_damage":6,"gold":8}},{"min":11,"max":15,"text":"Мешочек в глубине: 30 Я-коинов","eff":{"gold":30}},{"min":16,"max":19,"text":"Оружие павшего: случайная редкая карта","eff":{"card_random":"rare"}},{"min":20,"max":20,"text":"Сокровищница: легендарная карта и реликвия","eff":{"card_random":"legendary","relic_random":true}}]}}},{"text":"Обойти провал","eff":{}}]},
{"id":115,"type":"bad","title":"Сделка с тенью","desc":"Тень на стене отделяется от твоей и протягивает руку. Она обещает силу, если ты примешь её метку, но никто ещё не снял такую метку обратно.","choices":[{"text":"Принять метку: +2 силы и проклятие","eff":{"strength":2,"curse":true}},{"text":"Отказаться","eff":{}}]},
{"id":116,"type":"bad","title":"Древний договор","desc":"Пергамент пахнет гарью, а под строками договора уже проступает чьё-то имя. Подпись принесёт реликвию, но оставит на душе тёмный след.","choices":[{"text":"Подписать: реликвия и проклятие","eff":{"relic_random":true,"curse":true}},{"text":"Порвать пергамент","eff":{}}]},
{"id":117,"type":"bad","title":"Перо судьбы","desc":"Перо само поднимается в воздух и пишет имя прямо на твоей коже. Оно сулит легендарную карту, но оставляет шрам, который не заживёт.","choices":[{"text":"Принять: легендарная карта и проклятие","eff":{"card_random":"legendary","curse":true}},{"text":"Отложить перо","eff":{}}]},
{"id":118,"type":"bad","title":"Кровь за силу","desc":"В тёмной чаше дымится густое, как кровь, вино. Тот, кто выпьет его, станет сильнее, но тьма навсегда поселится в его колоде.","choices":[{"text":"Выпить: +1 макс. энергии и проклятие","eff":{"max_energy":1,"curse":true}},{"text":"Вылить вино","eff":{}}]},
{"id":119,"type":"bad","title":"Сердце колокола","desc":"Колокол звучит прямо внутри груди, и с каждым ударом сердце бьётся крепче. Его звон укрепляет тело, но оставляет на сердце клеймо.","choices":[{"text":"Принять звон: +12 макс. HP и проклятие","eff":{"max_hp":12,"curse":true}},{"text":"Заткнуть колокол","eff":{}}]},
{"id":120,"type":"bad","title":"Сундук лжеца","desc":"Сундук доверху набит монетами, и они так и манят запустить в них руки. Но замок обмотан чёрной нитью проклятия, а лжец никогда не дарит даром.","choices":[{"text":"Взять монеты: 40 Я-коинов и проклятие","eff":{"gold":40,"curse":true}},{"text":"Не трогать","eff":{}}]},
{"id":121,"type":"bad","title":"Шёпот мудреца","desc":"Голос мудреца шепчет из темноты и обещает знание, которое изменит твой путь. Но в этих катакомбах любое знание имеет свою цену.","choices":[{"text":"Слушать: редкая карта и проклятие","eff":{"card_random":"rare","curse":true}},{"text":"Закрыть уши","eff":{}}]},
{"id":122,"type":"bad","title":"Наследие проклятого короля","desc":"На полу лежит корона проклятого короля, и её зубцы покрыты ржавой кровью. Тот, кто наденет её, получит силу и тяжесть проклятого венца.","choices":[{"text":"Надеть: +3 силы и проклятие","eff":{"strength":3,"curse":true}},{"text":"Оставить корону","eff":{}}]},
{"id":123,"type":"bad","title":"Печать двух проклятий","desc":"На двери пульсирует печать, сплетённая из двух проклятий. За ней ждёт реликвия, но открыть дверь можно, лишь приняв обе тени сразу.","choices":[{"text":"Принять: реликвия и 2 проклятия","eff":{"relic_random":true,"curse_count":2}},{"text":"Сломать печать","eff":{}}]},
{"id":124,"type":"neutral","title":"Загадка каменного стража","desc":"Каменный страж шевелит губами и задаёт древнюю загадку о том, что растёт без корней. Ответов три, но верный лишь один.","choices":[{"text":"Ответить «Время» (редкая карта)","eff":{"card_random":"rare"}},{"text":"Ответить «Тень» (5 урона)","eff":{"self_damage":5}},{"text":"Промолчать (10 Я-коинов)","eff":{"gold":10}}]},
{"id":125,"type":"neutral","title":"Призрак-торговец","desc":"Полупрозрачный призрак-торговец раскладывает товар на крышке гроба. Он принимает монеты, но охотнее берёт плату кровью.","choices":[{"text":"Купить реликвию (30 Я-коинов)","eff":{"gold":-30,"relic_random":true}},{"text":"Отдать 6 HP за зелье","eff":{"self_damage":6,"potion_random":true}},{"text":"Уйти","eff":{}}]},
{"id":126,"type":"good","title":"Два сокровища","desc":"На двух пьедесталах лежат кольцо, налитое силой, и свиток мудрости. Едва ты протянешь руку к одному, второй рассыплется в пыль.","choices":[{"text":"Взять кольцо: +2 силы","eff":{"strength":2}},{"text":"Взять свиток: редкая карта","eff":{"card_random":"rare"}}]},
{"id":127,"type":"neutral","title":"Жертва плоти","desc":"Однорукий кузнец раздувает горн и говорит, что его сталь закаляется кровью. За каплю твоей жизни он улучшит одну из твоих карт.","choices":[{"text":"Отдать 8 HP: улучшить карту","eff":{"self_damage":8,"upgrade_random_card":true}},{"text":"Отказаться","eff":{}}]},
{"id":128,"type":"good","title":"Очищение колоды","desc":"Монахи в серых рясах сидят вокруг очищающего огня. Они предлагают сжечь одну карту из твоей колоды, чтобы освободить её от лишнего груза.","choices":[{"text":"Удалить карту","eff":{"remove_random_card":true}},{"text":"Оставить всё как есть","eff":{}}]},
{"id":129,"type":"neutral","title":"Кузнец-бродяга","desc":"Бродячий кузнец устроился у стены с переносной наковальней. За пару монет он берётся заточить любой клинок и улучшить карту.","choices":[{"text":"Заплатить 15: улучшить карту","eff":{"gold":-15,"upgrade_random_card":true}},{"text":"Пройти мимо","eff":{}}]},
{"id":130,"type":"bad","title":"Засада у моста","desc":"У старого моста сидят в засаде разбойники, и их ножи блестят в темноте. Если одолеть их, их добыча станет твоей.","choices":[{"text":"Принять бой (награда)","eff":{"start_battle":true,"gold":35,"potion_random":true}},{"text":"Отступить","eff":{}}]},
{"id":131,"type":"bad","title":"Дуэль с тенью","desc":"Твоя собственная тень отделяется от стены и обнажает призрачный клинок. Она вызывает тебя на дуэль, и в её руке поблёскивает реликвия.","choices":[{"text":"Драться (бой и реликвия)","eff":{"start_battle":true,"relic_random":true}},{"text":"Уйти в тень","eff":{"self_damage":3}}]},
{"id":132,"type":"good","title":"Колыбель трав","desc":"В нише растут мягкие травы, и среди них спит целебный корень. Его можно съесть сразу или сберечь, а потом выгодно продать.","choices":[{"text":"Съесть: 18 HP и регенерация 2","eff":{"heal":18,"regen":2}},{"text":"Сохранить: 15 Я-коинов","eff":{"gold":15}}]},
{"id":133,"type":"bad","title":"Призывный колокол","desc":"Над залом висит призывный колокол, который когда-то созывал героев. Его звон придаст тебе сил, но разбудит и того, кто дремлет поблизости.","choices":[{"text":"Звонить: +2 силы и бой","eff":{"strength":2,"start_battle":true}},{"text":"Промолчать","eff":{}}]},
{"id":134,"type":"good","title":"Мастерская рун","desc":"В мастерской рун мастер склонился над раскалённой пластиной. Он готов вложить руну в твоё снаряжение или прямо в твою ладонь.","choices":[{"text":"Вложить руну в броню","eff":{"equip_random":"armor"}},{"text":"Вложить руну в ладонь: 10 HP","eff":{"heal":10}}]},
{"id":135,"type":"neutral","title":"Путь через лабиринт","desc":"Лабиринт расходится двумя коридорами. Из первого веет целебной прохладой, из второго доносится звон монет и запах свежей крови.","choices":[{"text":"Лечащий коридор: 20 HP","eff":{"heal":20}},{"text":"Золотой коридор: 35 Я-коинов и 5 урона","eff":{"gold":35,"self_damage":5}}]},
{"id": 136, "type": "neutral", "scene": 2, "title": "Залог переписчика", "desc": "Писарь предлагает переписать технику меча. Чернила он собирает с кончика пальца заказчика.", "choices": [{"text": "Поставить подпись кровью", "eff": {"card_random": "rare", "self_damage": 4}}, {"text": "Помочь разобрать бумаги", "eff": {"gold": 9}}, {"text": "Пройти мимо", "eff": {}}]},
{"id": 137, "type": "neutral", "scene": 1, "title": "Остывшее горнило", "desc": "В золе видна печать старой гильдии. Под ней всё ещё краснеет металл.", "choices": [{"text": "Вытащить печать", "eff": {"gold": 37, "self_damage": 5}}, {"text": "Согреть руки", "eff": {"heal": 5}}, {"text": "Пройти мимо", "eff": {}}]},
{"id": 138, "type": "neutral", "scene": 3, "title": "Воронья пошлина", "desc": "На ветке висит мешок. Под ним ворон выложил из камешков силуэт путника. Не хватает только сердца.", "choices": [{"text": "Откупиться каплей крови", "eff": {"gold": 24, "self_damage": 3}}, {"text": "Оставить ворону мешок", "eff": {"heal": 4}}, {"text": "Пройти мимо", "eff": {}}]},
{"id": 139, "type": "neutral", "scene": 0, "title": "Тень водолаза", "desc": "Подо льдом кто-то держит лампу. Лёд отзывается на каждый удар, словно изнутри тоже стучат.", "choices": [{"text": "Разбить лёд и достать лампу", "eff": {"relic_random": true, "self_damage": 8}}, {"text": "Запомнить ритм ударов", "eff": {"card_random": "common"}}, {"text": "Пройти мимо", "eff": {}}]},
{"id": 140, "type": "neutral", "scene": 2, "title": "Книга будущих долгов", "desc": "На последней странице уже есть ваше имя. Если вырвать лист, оживут написанные на нём монеты.", "choices": [{"text": "Вырвать страницу", "eff": {"gold": 41, "self_damage": 6}}, {"text": "Прочесть поля", "eff": {"card_random": "common"}}, {"text": "Пройти мимо", "eff": {}}]},
{"id": 141, "type": "neutral", "scene": 1, "title": "Литейщик колоколов", "desc": "Глухой мастер обещает плату за помощь. Чтобы поднять колокол, придётся держать горячую цепь.", "choices": [{"text": "Взяться за цепь", "eff": {"card_random": "epic", "self_damage": 8}}, {"text": "Продать мастеру старую пряжку", "eff": {"gold": 11}}, {"text": "Пройти мимо", "eff": {}}]},
{"id": 142, "type": "neutral", "scene": 3, "title": "Мох на доспехах", "desc": "Из забрала пустого шлема растут белые цветы. У корней блестит серебро.", "choices": [{"text": "Собрать цветы для припарки", "eff": {"heal": 11}}, {"text": "Выкопать монеты", "eff": {"gold": 21}}, {"text": "Пройти мимо", "eff": {}}]},
{"id": 143, "type": "neutral", "scene": 0, "title": "Двойник у брода", "desc": "Отражение держит в одной руке свиток, в другой — чашу. Оно повторит только первое движение.", "choices": [{"text": "Протянуть руку к свитку", "eff": {"card_random": "rare"}}, {"text": "Указать на чашу", "eff": {"heal": 12}}, {"text": "Пройти мимо", "eff": {}}]}
]

const QUESTS := [
{"id":"rec_Бром","name":"Щит для деревни","desc":"Бром просит отбить 6 отрядов теней — тогда он поверит, что тебе можно доверить спину","type":"kills","goal":6,"difficulty":1,"companion":"Бром","reward":{"gold":20}},
{"id":"rec_Ная","name":"Травы для стражей","desc":"Ная просит восстановить 40 HP в бою или привале — так она поймёт, что ты бережёшь жизнь","type":"heal_total","goal":40,"difficulty":1,"companion":"Ная","reward":{"gold":20}},
{"id":"rec_Лира","name":"След сестры","desc":"Лира ищет метки сестры: пройди 3 события — в одном из них найдётся знак","type":"events_done","goal":3,"difficulty":2,"companion":"Лира","reward":{"gold":25}},
{"id":"rec_Тор","name":"Достойный соперник","desc":"Тор присоединится к тому, кто одолеет 2 элитных врагов","type":"elites","goal":2,"difficulty":2,"min_floor":2,"companion":"Тор","reward":{"gold":30}},
{"id":"rec_Элира","name":"Страницы запретной книги","desc":"Элира просит собрать 2 сундука — в них могут быть вырванные страницы","type":"chests","goal":2,"difficulty":2,"min_floor":3,"companion":"Элира","reward":{"gold":30}},
{"id":"b_hunt8","name":"Палач","desc":"Убей 8 врагов за 4 этажа","type":"kills","goal":8,"difficulty":1,"deadline_floors":4,"reward":{"gold":45}},
{"id":"b_hunt20","name":"Жатва","desc":"Убей 20 врагов","type":"kills","goal":20,"difficulty":2,"reward":{"gold":70,"potion_random":true}},
{"id":"b_elite1","name":"Охота на элиту","desc":"Победи элитного врага","type":"elites","goal":1,"difficulty":1,"deadline_floors":3,"reward":{"gold":50,"potion_random":true}},
{"id":"b_elite3","name":"Гроза чемпионов","desc":"Победи 3 элитных врагов","type":"elites","goal":3,"difficulty":3,"min_floor":2,"reward":{"gold":90,"relic_random":true}},
{"id":"b_boss1","name":"Убийца королей","desc":"Одолей босса","type":"boss_kills","goal":1,"difficulty":3,"reward":{"gold":120,"card_random":"epic"}},
{"id":"b_nodmg2","name":"Без царапины","desc":"Пройди 2 этажа, не получив урона","type":"no_dmg_floors","goal":2,"difficulty":3,"reward":{"gold":80,"max_hp":8}},
{"id":"b_floor3","name":"Вглубь подземелья","desc":"Спустись ещё на 3 этажа","type":"max_floor","goal":3,"difficulty":1,"reward":{"gold":40,"heal":15}},
{"id":"b_floor6","name":"Первопроходец","desc":"Спустись ещё на 6 этажей","type":"max_floor","goal":6,"difficulty":2,"reward":{"gold":75,"talent_points":1}},
{"id":"b_dmg400","name":"Сокрушитель","desc":"Нанеси 400 урона за 3 этажа","type":"dmg_dealt","goal":400,"difficulty":2,"deadline_floors":3,"reward":{"gold":60,"card_random":"rare"}},
{"id":"b_dmg1200","name":"Буря клинков","desc":"Нанеси 1200 урона","type":"dmg_dealt","goal":1200,"difficulty":3,"min_floor":2,"reward":{"gold":110,"relic_random":true}},
{"id":"b_gold120","name":"Золотая лихорадка","desc":"Собери 120 золота","type":"gold","goal":120,"difficulty":1,"reward":{"gold":40,"potion_random":true}},
{"id":"b_gold300","name":"Казначей","desc":"Собери 300 золота за 5 этажей","type":"gold","goal":300,"difficulty":3,"deadline_floors":5,"reward":{"relic_random":true,"max_hp":5}},
{"id":"b_buy3","name":"Добрый покупатель","desc":"Сделай 3 покупки в лавках","type":"purchases","goal":3,"difficulty":1,"reward":{"gold":55}},
{"id":"b_buy6","name":"Скупщик","desc":"Сделай 6 покупок","type":"purchases","goal":6,"difficulty":2,"reward":{"gold":60,"card_random":"rare"}},
{"id":"b_event2","name":"Испытай судьбу","desc":"Пройди 2 события","type":"events_done","goal":2,"difficulty":1,"deadline_floors":3,"reward":{"gold":45,"heal":10}},
{"id":"b_event4","name":"Искатель странного","desc":"Пройди 4 события","type":"events_done","goal":4,"difficulty":2,"reward":{"gold":60,"card_random":"rare"}},
{"id":"b_chest2","name":"Кладоискатель","desc":"Открой 2 сундука","type":"chests","goal":2,"difficulty":1,"reward":{"gold":50,"potion_random":true}},
{"id":"b_upg2","name":"Ювелир","desc":"Улучши 2 карты","type":"upgrades","goal":2,"difficulty":1,"reward":{"gold":45,"heal":12}},
{"id":"b_upg4","name":"Мастер-кузнец","desc":"Улучши 4 карты","type":"upgrades","goal":4,"difficulty":2,"reward":{"gold":70,"card_random":"epic"}},
{"id":"b_heal40","name":"Лекарь","desc":"Восстанови 40 HP","type":"heal_total","goal":40,"difficulty":1,"reward":{"gold":45,"max_hp":4}},
{"id":"b_heal100","name":"Живучий","desc":"Восстанови 100 HP","type":"heal_total","goal":100,"difficulty":2,"reward":{"gold":60,"max_hp":10}},
{"id":"b_pot2","name":"Алхимик","desc":"Выпей 2 зелья","type":"potions_drunk","goal":2,"difficulty":1,"reward":{"gold":40,"potion_random":true}},
{"id":"b_pot4","name":"Знаток настоек","desc":"Выпей 4 зелья за 4 этажа","type":"potions_drunk","goal":4,"difficulty":2,"deadline_floors":4,"reward":{"gold":70,"relic_random":true}},
{"id":"b_blood15","name":"Плата кровью","desc":"Нанеси себе 15 урона картами и эффектами","type":"self_damage","goal":15,"difficulty":2,"reward":{"gold":55,"max_hp":6}},
{"id":"b_blood40","name":"Кровавый обет","desc":"Нанеси себе 40 урона","type":"self_damage","goal":40,"difficulty":3,"min_floor":1,"reward":{"card_random":"epic","max_hp":8}},
{"id":"b_curse2","name":"Сделка с тьмой","desc":"Прими в колоду ещё 2 проклятия","type":"curses_in_deck","goal":2,"difficulty":2,"reward":{"gold":90,"card_random":"epic"}},
{"id":"b_purify1","name":"Очищение","desc":"Сними проклятие с колоды","type":"curses_removed","goal":1,"difficulty":1,"reward":{"gold":60,"heal":20}},
{"id":"b_kill12f2","name":"Жестокий спринт","desc":"Убей 12 врагов за 2 этажа","type":"kills","goal":12,"difficulty":3,"deadline_floors":2,"min_floor":1,"reward":{"gold":100,"relic_random":true}}
]
# ============================ СЕТТИНГИ ЗАБЕГА ============================

const META_PATH := "user://runi_meta.save"

const RUN_PATH  := "user://runi_run.save"

const MAX_FLOORS := 100

const FLOORS_PER_BIOME := 10

const NPC_QUESTS := {
"Лира":{"name":"Потерянная сестра","desc":"Найди сестру Лиры — она ждёт у входа в Небесную крепость","target_floor":26},
"Бром":{"name":"Защита деревни","desc":"Помоги Брому отбить нападение теней на деревню","target_floor":11},
"Ная":{"name":"Исцеление трёх","desc":"Помоги Нае исцелить трёх стражей","target_floor":21},
"Тор":{"name":"Поединок чести","desc":"Победи чемпиона бездны ради Тора","target_floor":36},
"Элира":{"name":"Запретная книга","desc":"Найди запретную книгу Элиры в Обители богов","target_floor":41},
}

# V51.2 compatibility resource retained for the architecture helper layer.
const BATTLE_HAND_TABLE_V512: Texture2D = preload("res://assets/ui/custom/battle_hand_table_v512.png")
