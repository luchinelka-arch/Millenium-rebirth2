extends RefCounted

## Millennium Rebirth asset catalog. Original declarations are kept verbatim.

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

const CUSTOM_COIN_ART: Texture2D = preload("res://assets/ui/custom/coin.png")

const CUSTOM_HP_ART: Texture2D = preload("res://assets/ui/custom/hp_heart.png")

const HUD_HEART_ART: Texture2D = preload("res://assets/ui/custom/hud_heart.png")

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

const BATTLE_HAND_TABLE_V512: Texture2D = preload("res://assets/ui/custom/battle_hand_table_v512.png")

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
}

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
	"cleanse": preload("res://assets/ui/camp/cleanse.png")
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

const ADDITIONAL_ENEMY_SPRITES := {
	"Кристальный червь": "res://assets/enemies/01_crystal_worm.png",
	"Площадной призрак": "res://assets/enemies/02_plaschadny_ghost.png",
	"Костяной маг": "res://assets/enemies/03_bone_mage.png",
	"Чумная крыса": "res://assets/enemies/04_plague_rat.png",
	"Обсидиановый голем": "res://assets/enemies/05_obsidian_golem.png",
	"Призрачный рыцарь": "res://assets/enemies/06_ghost_knight.png",
	"Грибной великан": "res://assets/enemies/07_mushroom_giant.png",
	"Болотный слизень": "res://assets/enemies/08_swamp_slime.png",
	"Ледяной лучник": "res://assets/enemies/09_ice_archer.png",
	"Чумной доктор": "res://assets/enemies/10_plague_doctor.png",
	"Песчаный страж": "res://assets/enemies/11_sand_guard.png",
	"Осколок пустоты": "res://assets/enemies/12_void_shard.png",
	"Пламенный элементаль": "res://assets/enemies/13_flame_elemental.png",
	"Морозный маг": "res://assets/enemies/14_frost_mage.png",
	"Теневой убийца": "res://assets/enemies/15_shadow_assassin.png",
	"Шипастый энт": "res://assets/enemies/16_thorn_ent.png",
	"Проклятый рыцарь": "res://assets/enemies/17_cursed_knight.png",
	"Призрачное дерево": "res://assets/enemies/18_ghost_tree.png",
	"Кровавый культист": "res://assets/enemies/19_blood_cultist.png",
	"Каменная гаргулья": "res://assets/enemies/20_stone_gargoyle.png",
	"Некротический лич": "res://assets/enemies/21_necrotic_lich.png",
	"Кристальный голем": "res://assets/enemies/22_crystal_golem.png",
	"Бездная тварь": "res://assets/enemies/23_abyss_beast.png",
	"Проклятая статуя": "res://assets/enemies/24_cursed_statue.png",
	"Крыса-тень": "res://assets/enemies/01_shadow_rat.png",
	"Костяной страж": "res://assets/enemies/02_bone_guardian.png",
	"Око бездны": "res://assets/enemies/03_abyss_eye.png",
	"Грибной ползун": "res://assets/enemies/04_mushroom_crawler.png",
	"Спорный призрак": "res://assets/enemies/05_spore_ghost.png",
	"Ядовитая жаба": "res://assets/enemies/06_poison_toad.png",
	"Морозный волк": "res://assets/enemies/07_frost_wolf.png",
	"Ледяной шаман": "res://assets/enemies/08_ice_shaman.png",
	"Кристальный паук": "res://assets/enemies/09_crystal_spider.png",
	"Служитель кузни": "res://assets/enemies/10_forge_servant.png",
	"Пепельный голем": "res://assets/enemies/11_ash_golem.png",
	"Кристальный страж": "res://assets/enemies/12_crystal_guardian.png",
	"Шахтёр-призрак": "res://assets/enemies/13_miner_ghost.png",
	"Страж гранёных глубин": "res://assets/enemies/14_faceted_depths_guardian.png",
	"Шахтный паук": "res://assets/enemies/15_mine_spider.png",
	"Болотный утопленник": "res://assets/enemies/16_swamp_drowned.png",
	"Ведьма болот": "res://assets/enemies/17_swamp_witch.png",
	"Болотная жаба": "res://assets/enemies/18_swamp_toad.png",
	"Небесный рыцарь": "res://assets/enemies/19_sky_knight.png",
	"Ангел смерти": "res://assets/enemies/20_angel_of_death.png",
	"Грифон": "res://assets/enemies/21_griffin.png",
	"Страж обители": "res://assets/enemies/22_sanctuary_guardian.png",
	"Жрица света": "res://assets/enemies/23_light_priestess.png",
	"Херувим": "res://assets/enemies/24_cherub.png",
	"Хронолог": "res://assets/enemies/25_chronologist.png",
	"Эхо стража": "res://assets/enemies/26_echo_guardian.png",
	"Отражение": "res://assets/enemies/27_reflection.png",
	"Тёмный страж": "res://assets/enemies/28_dark_guardian.png",
	"Эхо бездны": "res://assets/enemies/29_abyss_echo.png",
	"Аватар бездны": "res://assets/enemies/30_abyss_avatar.png",
	"Смотритель катакомб": "res://assets/enemies/31_catacomb_overseer.png",
	"Хозяин бездны": "res://assets/enemies/32_abyss_master.png",
	"Древний спор": "res://assets/enemies/33_ancient_spore.png",
	"Ледяной титан": "res://assets/enemies/34_ice_titan.png",
	"Кузненный идол": "res://assets/enemies/35_forge_idol.png",
	"Кристальный страж-исполин": "res://assets/enemies/36_crystal_guardian_colossus.png",
	"Ведьма-королева": "res://assets/enemies/37_witch_queen.png",
	"Серафим-хранитель": "res://assets/enemies/38_seraph_guardian.png",
	"Око Творца": "res://assets/enemies/39_creator_eye.png",
	"Владыка времени": "res://assets/enemies/40_lord_of_time.png",
	"Хозяин Бездны": "res://assets/enemies/41_abyss_lord.png",
}

const BIOME_MAP_ART := BIOME_BATTLE_ART_PATHS
