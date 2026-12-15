extends Node2D



## Compatibility/state base for the Millennium Rebirth project.

## Declarations below preserve the original gameplay contract. State data and catalogs are separated into dedicated layers.



const GameAssetCatalog = preload("res://scripts/data/game_catalog_v55_3.gd")

const GameCatalog = preload("res://scripts/data/game_catalog_v55_3.gd")

const PlayerStateScript = preload("res://scripts/state/player_state.gd")

const RunStateScript = preload("res://scripts/state/run_state.gd")

const InventoryStateScript = preload("res://scripts/state/inventory_state.gd")

const DeckStateScript = preload("res://scripts/state/deck_state.gd")

const CombatStateScript = preload("res://scripts/state/combat_state.gd")

const MapStateScript = preload("res://scripts/state/map_state.gd")

const QuestStateScript = preload("res://scripts/state/quest_state.gd")

const ShopStateScript = preload("res://scripts/state/shop_state.gd")

const MetaProgressScript = preload("res://scripts/state/meta_progress.gd")

const SettingsDataScript = preload("res://scripts/state/settings_data.gd")



signal discard_selection_done

signal enemy_target_selected(index: int)

const EquipmentIconLibrary = GameAssetCatalog.EquipmentIconLibrary

const RaceIconLibrary = GameAssetCatalog.RaceIconLibrary

const RaceHeritageRegistry = GameAssetCatalog.RaceHeritageRegistry

const RaceChooserPresenterScript = GameAssetCatalog.RaceChooserPresenterScript

const RelicIconLibrary = GameAssetCatalog.RelicIconLibrary

const PotionArt = GameAssetCatalog.PotionArt

const BATTLE_ARENA_ART = GameAssetCatalog.BATTLE_ARENA_ART

const EVENT_RUINS_ART = GameAssetCatalog.EVENT_RUINS_ART

const EVENT_BANNER_PORTRAIT_ART = GameAssetCatalog.EVENT_BANNER_PORTRAIT_ART

const CAMPFIRE_REFUGE_ART = GameAssetCatalog.CAMPFIRE_REFUGE_ART

const SHOP_BACKGROUND_ART = GameAssetCatalog.SHOP_BACKGROUND_ART

const TITLE_BACKGROUND_ART = GameAssetCatalog.TITLE_BACKGROUND_ART

const TITLE_LOGO_GLOW_SOFT_ART: Texture2D = GameAssetCatalog.TITLE_LOGO_GLOW_SOFT_ART

const TITLE_LOGO_GLOW_CORE_ART: Texture2D = GameAssetCatalog.TITLE_LOGO_GLOW_CORE_ART

const CUSTOM_COIN_ART: Texture2D = GameAssetCatalog.CUSTOM_COIN_ART

const CUSTOM_HP_ART: Texture2D = GameAssetCatalog.CUSTOM_HP_ART

const HUD_HEART_ART: Texture2D = GameAssetCatalog.HUD_HEART_ART

const HUD_SHIELD_ART: Texture2D = GameAssetCatalog.HUD_SHIELD_ART

const HUD_SWORD_ART: Texture2D = GameAssetCatalog.HUD_SWORD_ART

const CUSTOM_ENERGY_ART: Texture2D = GameAssetCatalog.CUSTOM_ENERGY_ART

const MAP_SETTINGS_GEAR_ART: Texture2D = GameAssetCatalog.MAP_SETTINGS_GEAR_ART

const MAP_RARITY_ICON_ART = GameAssetCatalog.MAP_RARITY_ICON_ART

const MAP_PROGRESS_CHECK_ART: Texture2D = GameAssetCatalog.MAP_PROGRESS_CHECK_ART

const NAV_ICON_ART = GameAssetCatalog.NAV_ICON_ART

const CUSTOM_TALENT_TREE_ART: Texture2D = GameAssetCatalog.CUSTOM_TALENT_TREE_ART

const TALENT_TREE_CORNER_TL: Texture2D = GameAssetCatalog.TALENT_TREE_CORNER_TL

const TALENT_TREE_CORNER_TR: Texture2D = GameAssetCatalog.TALENT_TREE_CORNER_TR

const TALENT_TREE_CORNER_BL: Texture2D = GameAssetCatalog.TALENT_TREE_CORNER_BL

const TALENT_TREE_CORNER_BR: Texture2D = GameAssetCatalog.TALENT_TREE_CORNER_BR

const TALENT_TREE_ORNATE_DIVIDER: Texture2D = GameAssetCatalog.TALENT_TREE_ORNATE_DIVIDER

const TALENT_TREE_MINI_DIVIDER: Texture2D = GameAssetCatalog.TALENT_TREE_MINI_DIVIDER

const TALENT_TREE_PORTRAIT_VIGNETTE: Texture2D = GameAssetCatalog.TALENT_TREE_PORTRAIT_VIGNETTE

const TALENT_TREE_DETAIL_SURFACE: Texture2D = GameAssetCatalog.TALENT_TREE_DETAIL_SURFACE

const TALENT_TREE_BACKDROP_ART: Texture2D = GameAssetCatalog.TALENT_TREE_BACKDROP_ART

const CUSTOM_CHEST_ART: Texture2D = GameAssetCatalog.CUSTOM_CHEST_ART

const CUSTOM_CHEST_BACKGROUND_ART: Texture2D = GameAssetCatalog.CUSTOM_CHEST_BACKGROUND_ART

const CUSTOM_UPGRADE_BUTTON_ART: Texture2D = GameAssetCatalog.CUSTOM_UPGRADE_BUTTON_ART

const CUSTOM_REMOVE_BUTTON_ART: Texture2D = GameAssetCatalog.CUSTOM_REMOVE_BUTTON_ART

const RACE_CHOICE_FRAME_ART = GameAssetCatalog.RACE_CHOICE_FRAME_ART

const AUDIO_NEED_MORE_GOLD_PATH = GameAssetCatalog.AUDIO_NEED_MORE_GOLD_PATH

const AUDIO_FEDOR_READY_PATH = GameAssetCatalog.AUDIO_FEDOR_READY_PATH

const AUDIO_FEDOR_AGAIN_PATH = GameAssetCatalog.AUDIO_FEDOR_AGAIN_PATH

const AUDIO_ENDING_THEME_PATH = GameAssetCatalog.AUDIO_ENDING_THEME_PATH

const AUDIO_UI_HOVER_PATH = GameAssetCatalog.AUDIO_UI_HOVER_PATH

const AUDIO_UI_SELECT_PATH = GameAssetCatalog.AUDIO_UI_SELECT_PATH

const AUDIO_SHOP_ENTER_PATH = GameAssetCatalog.AUDIO_SHOP_ENTER_PATH

const AUDIO_SHOP_PURCHASE_PATH = GameAssetCatalog.AUDIO_SHOP_PURCHASE_PATH

const AUDIO_CAMPFIRE_LOOP_PATH = GameAssetCatalog.AUDIO_CAMPFIRE_LOOP_PATH

const TITLE_LOGO_MARK_ART: Texture2D = GameAssetCatalog.TITLE_LOGO_MARK_ART

const TITLE_LOGO_MARK_GLOW_ART: Texture2D = GameAssetCatalog.TITLE_LOGO_MARK_GLOW_ART

const TITLE_MENU_FONT_PATH = GameAssetCatalog.TITLE_MENU_FONT_PATH

const PROLOGUE_MANGA_PAGES = GameAssetCatalog.PROLOGUE_MANGA_PAGES

const ENDING_MANGA_PAGES = GameAssetCatalog.ENDING_MANGA_PAGES

const ENDING_MANGA_TITLES = GameCatalog.ENDING_MANGA_TITLES

const POTION_ICON_TEXTURES = GameAssetCatalog.POTION_ICON_TEXTURES

const BATTLE_POTION_BAG_ART: Texture2D = GameAssetCatalog.BATTLE_POTION_BAG_ART

const BATTLE_HUD_FRAME_V512: Texture2D = GameAssetCatalog.BATTLE_HUD_FRAME_V512

const BATTLE_HAND_TABLE_V512: Texture2D = GameAssetCatalog.BATTLE_HAND_TABLE_V512

const STATUS_EFFECT_ICON_TEXTURES = GameAssetCatalog.STATUS_EFFECT_ICON_TEXTURES

const MUSIC_SETTINGS_PATH = GameCatalog.MUSIC_SETTINGS_PATH

const DISPLAY_RESOLUTIONS = GameCatalog.DISPLAY_RESOLUTIONS

const RADIO_TRACKS = GameAssetCatalog.RADIO_TRACKS

const CAMP_ACTION_ICONS = GameAssetCatalog.CAMP_ACTION_ICONS

const UI_PANEL_FRAME_ART = GameAssetCatalog.UI_PANEL_FRAME_ART
const UI_PANEL_FRAME_LIGHT_ART = GameAssetCatalog.UI_PANEL_FRAME_LIGHT_ART

const ITEM_FRAME_COMMON: Texture2D = GameAssetCatalog.ITEM_FRAME_COMMON

const ITEM_FRAME_RARE: Texture2D = GameAssetCatalog.ITEM_FRAME_RARE

const ITEM_FRAME_EPIC: Texture2D = GameAssetCatalog.ITEM_FRAME_EPIC

const ITEM_FRAME_LEGENDARY: Texture2D = GameAssetCatalog.ITEM_FRAME_LEGENDARY

const ITEM_ARCHIVE_FRAME_COMMON: Texture2D = GameAssetCatalog.ITEM_ARCHIVE_FRAME_COMMON

const ITEM_ARCHIVE_FRAME_RARE: Texture2D = GameAssetCatalog.ITEM_ARCHIVE_FRAME_RARE

const ITEM_ARCHIVE_FRAME_EPIC: Texture2D = GameAssetCatalog.ITEM_ARCHIVE_FRAME_EPIC

const ITEM_ARCHIVE_FRAME_LEGENDARY: Texture2D = GameAssetCatalog.ITEM_ARCHIVE_FRAME_LEGENDARY

const UI_BUTTON_FRAME_ART = GameAssetCatalog.UI_BUTTON_FRAME_ART

const SHOPKEEPER_ART = GameAssetCatalog.SHOPKEEPER_ART

const POTIONS_BACKGROUND_ART = GameAssetCatalog.POTIONS_BACKGROUND_ART

const POTIONS_PANEL_FRAME_ART: Texture2D = GameAssetCatalog.POTIONS_PANEL_FRAME_ART

const V38_MAP_BACKGROUND_ART: Texture2D = GameAssetCatalog.V38_MAP_BACKGROUND_ART

const V40_7_VERTICAL_MAP_BACKGROUND_ART: Texture2D = GameAssetCatalog.V40_7_VERTICAL_MAP_BACKGROUND_ART

const V40_19_MAP_SIDEBAR_ART: Texture2D = GameAssetCatalog.V40_19_MAP_SIDEBAR_ART

const V40_19_MAP_NODE_AURA_ART: Texture2D = GameAssetCatalog.V40_19_MAP_NODE_AURA_ART

const V40_19_MAP_STORY_ART: Texture2D = GameAssetCatalog.V40_19_MAP_STORY_ART

const V40_19_MAP_PORTAL_ART: Texture2D = GameAssetCatalog.V40_19_MAP_PORTAL_ART

const V40_21_MAP_NODE_MEDALLION_ART: Texture2D = GameAssetCatalog.V40_21_MAP_NODE_MEDALLION_ART

const V40_6_RUNI_MAP_HERO_ART: Texture2D = GameAssetCatalog.V40_6_RUNI_MAP_HERO_ART

const V38_POTION_SHELF_ART: Texture2D = GameAssetCatalog.V38_POTION_SHELF_ART

const V38_MAP_NODE_ART = GameAssetCatalog.V38_MAP_NODE_ART

const SETTINGS_CLOSE_MEDALLION_ART: Texture2D = GameAssetCatalog.SETTINGS_CLOSE_MEDALLION_ART

const V38_PATH_CLEARED_BADGE: Texture2D = GameAssetCatalog.V38_PATH_CLEARED_BADGE

const V38_MAP_ROUTE_PAINTER_SCRIPT: Script = GameAssetCatalog.V38_MAP_ROUTE_PAINTER_SCRIPT

const BIOME_BATTLE_ART_PATHS = GameAssetCatalog.BIOME_BATTLE_ART_PATHS

const CARDS = GameCatalog.CARDS

const HERITAGE_CARD_SETS = GameCatalog.HERITAGE_CARD_SETS

const HERITAGE_EXTRA_CARD_OWNERS = GameCatalog.HERITAGE_EXTRA_CARD_OWNERS

const FREEZE_RESISTANCE_TURNS = GameCatalog.FREEZE_RESISTANCE_TURNS

const BOSS_FROST_DAMAGE_REDUCTION = GameCatalog.BOSS_FROST_DAMAGE_REDUCTION

const MUTATION_DEFS = GameCatalog.MUTATION_DEFS

const CARD_UPGRADES = GameCatalog.CARD_UPGRADES

const EQUIP_DEFS = GameCatalog.EQUIP_DEFS

const EQUIP_COLORS = GameCatalog.EQUIP_COLORS

const RARITY_COLORS = GameCatalog.RARITY_COLORS

const RARITY_NAMES = GameCatalog.RARITY_NAMES

const RUNE_ICONS = GameCatalog.RUNE_ICONS

const EQUIP_PASSIVES = GameCatalog.EQUIP_PASSIVES

const EQUIP_SLOTS_ORDER = GameCatalog.EQUIP_SLOTS_ORDER

const EQUIP_SLOT_NAMES = GameCatalog.EQUIP_SLOT_NAMES

const POTION_DEFS = GameCatalog.POTION_DEFS

const MAX_POTIONS = GameCatalog.MAX_POTIONS

const RELICS = GameCatalog.RELICS

const ACHIEVEMENTS = GameCatalog.ACHIEVEMENTS

const BOSS_BONUSES = GameCatalog.BOSS_BONUSES

const WANDERERS = GameCatalog.WANDERERS

const STORY_INTRO_SCENES = GameCatalog.STORY_INTRO_SCENES

const STORY_ARCS = GameCatalog.STORY_ARCS

const BIOME_OWNERS = GameCatalog.BIOME_OWNERS

const EVENT_STORY_LINES = GameCatalog.EVENT_STORY_LINES

const RELIC_LORE = GameCatalog.RELIC_LORE
const RELIC_RENAMES = GameCatalog.RELIC_RENAMES

const COMPANION_ARCS = GameCatalog.COMPANION_ARCS

const COMPANION_BIOME_BANTER = GameCatalog.COMPANION_BIOME_BANTER

const ENDING_COMIC_COMPANION_FALLBACKS = GameCatalog.ENDING_COMIC_COMPANION_FALLBACKS

const BIOMES = GameCatalog.BIOMES

const BOSS_ABILITIES = GameCatalog.BOSS_ABILITIES

const BIOME_RUNI_LINES = GameCatalog.BIOME_RUNI_LINES

const ELITE_RUNI_LINES = GameCatalog.ELITE_RUNI_LINES

const BOSS_RUNI_LINE = GameCatalog.BOSS_RUNI_LINE

const EVENT_RUNI_LINES = GameCatalog.EVENT_RUNI_LINES

const EXTRA_BIOME_LINES = GameCatalog.EXTRA_BIOME_LINES

const RACES = GameCatalog.RACES

const RACE_RARITY_W = GameCatalog.RACE_RARITY_W

const RACE_TREES = GameCatalog.RACE_TREES

const BOSS_DIALOGUES = GameCatalog.BOSS_DIALOGUES

const ENDING_GOOD = GameCatalog.ENDING_GOOD

const ENDING_NEUTRAL = GameCatalog.ENDING_NEUTRAL

const ENDING_BAD = GameCatalog.ENDING_BAD

const ENDING_TRUE = GameCatalog.ENDING_TRUE

const ENDING_DARK = GameCatalog.ENDING_DARK

const ENDING_HINTS = GameCatalog.ENDING_HINTS

const NPC_DEFS = GameCatalog.NPC_DEFS

const HERO_BATTLE_LINES = GameAssetCatalog.HERO_BATTLE_LINES

const COMPANION_SPRITES = GameAssetCatalog.COMPANION_SPRITES

const WANDERER_SPRITES = GameAssetCatalog.WANDERER_SPRITES

const ADDITIONAL_ENEMY_SPRITES = GameAssetCatalog.ADDITIONAL_ENEMY_SPRITES

const ADDITIONAL_ENEMIES = GameCatalog.ADDITIONAL_ENEMIES

const BIOME_MAP_ART = GameAssetCatalog.BIOME_MAP_ART

const COMPANION_MAP = GameCatalog.COMPANION_MAP

const ICON_MAPS = GameCatalog.ICON_MAPS

const TALENT_TREE_ICON_MAP = GameCatalog.TALENT_TREE_ICON_MAP

const TALENT_TREE_ICON_COLORS = GameCatalog.TALENT_TREE_ICON_COLORS

const HERO_MAP = GameCatalog.HERO_MAP

const HERO_COLORS = GameCatalog.HERO_COLORS

const SWORD_MAP = GameCatalog.SWORD_MAP

const SWORD_COLORS = GameCatalog.SWORD_COLORS

const RAT_MAP = GameCatalog.RAT_MAP

const RAT_COLORS = GameCatalog.RAT_COLORS

const SKEL_MAP = GameCatalog.SKEL_MAP

const SKEL_COLORS = GameCatalog.SKEL_COLORS

const EYE_MAP = GameCatalog.EYE_MAP

const EYE_COLORS = GameCatalog.EYE_COLORS

const GOLEM_MAP = GameCatalog.GOLEM_MAP

const GOLEM_COLORS = GameCatalog.GOLEM_COLORS

const SHROOM_MAP = GameCatalog.SHROOM_MAP

const SHROOM_COLORS = GameCatalog.SHROOM_COLORS

const SHAMAN_MAP = GameCatalog.SHAMAN_MAP

const SHAMAN_COLORS = GameCatalog.SHAMAN_COLORS

const WOLF_MAP = GameCatalog.WOLF_MAP

const WOLF_COLORS = GameCatalog.WOLF_COLORS

const ANGEL_MAP = GameCatalog.ANGEL_MAP

const ANGEL_COLORS = GameCatalog.ANGEL_COLORS

const HORROR_MAP = GameCatalog.HORROR_MAP

const HORROR_COLORS = GameCatalog.HORROR_COLORS

const WITCH_MAP = GameCatalog.WITCH_MAP

const WITCH_COLORS = GameCatalog.WITCH_COLORS

const TOAD_MAP = GameCatalog.TOAD_MAP

const TOAD_COLORS = GameCatalog.TOAD_COLORS

const SPIDER_MAP = GameCatalog.SPIDER_MAP

const SPIDER_COLORS = GameCatalog.SPIDER_COLORS

const ENEMY_ART = GameCatalog.ENEMY_ART

const ENEMY_ELITE_COLORS = GameCatalog.ENEMY_ELITE_COLORS

const BOSS_COLORS = GameCatalog.BOSS_COLORS

const CHEST_MAP = GameCatalog.CHEST_MAP

const CHEST_COLORS = GameCatalog.CHEST_COLORS

const CASTLE_MAP = GameCatalog.CASTLE_MAP

const CASTLE_COLORS = GameCatalog.CASTLE_COLORS

const CHORD_SETS = GameCatalog.CHORD_SETS

const BEATS = GameCatalog.BEATS

const CARD_CLASSES = GameCatalog.CARD_CLASSES

const MAP_TITLES = GameCatalog.MAP_TITLES

const BIOME_TONES = GameCatalog.BIOME_TONES

const COIN_MAP = GameCatalog.COIN_MAP

const QMARK_MAP = GameCatalog.QMARK_MAP

const CROWN_MAP = GameCatalog.CROWN_MAP

const YA_GRAF = GameCatalog.YA_GRAF

const ENEMY_DEFS = GameCatalog.ENEMY_DEFS

const ENCOUNTERS = GameCatalog.ENCOUNTERS

const EVENTS = GameCatalog.EVENTS

const QUESTS = GameCatalog.QUESTS

const META_PATH = GameCatalog.META_PATH

const RUN_PATH = GameCatalog.RUN_PATH

const MAX_FLOORS = GameCatalog.MAX_FLOORS

const FLOORS_PER_BIOME = GameCatalog.FLOORS_PER_BIOME

var VW := 1920.0

var VH := 1080.0

var target_prompt_label: Label = null
var locked_enemy_index: int = -1
var target_marker: Control = null

var target_cancel_button: Button = null

var player_visual: Node2D

var enemy_visual: Node2D

var intent_spr: Sprite2D

var equipment_wear_sprites: Array = []

var runi_hero_texture: Texture2D = null

var runi_battle_sprite: AnimatedSprite2D = null

var _visual_flash_tweens: Dictionary = {}

var _visual_flash_base_scales: Dictionary = {}

var _visual_recoil_tweens: Dictionary = {}

var _visual_recoil_base_positions: Dictionary = {}

var bg_rect: TextureRect

var inv_btn: Button

var ach_btn: Button

var help_btn: Button

var potion_btn: Button

var talent_btn: Button

var relic_btn: Button

var quest_btn: Button

var journal_btn: Button

var deck_btn: Button

var battle_nav_buttons: Array[Button] = []

var relic_discovery_layer: CanvasLayer = null

var _settings_hidden_title_controls: Array = []

var _settings_global_button_was_visible := false

var _modal_battle_visibility_snapshot: Array[Dictionary] = []

var settings_panel: Control = null:
	set(value):
		settings_panel = value
		if is_inside_tree():
			_sync_modal_battle_overlay()

var settings_window_layer: Control = null

var race_talent_preview_layer: Control = null

var talent_tree_preview_mode := false

var talent_tree_preview_race := ""

var _map_route_batch: Array = []

var settings_canvas_layer: CanvasLayer = null

var settings_previous_panel: Control = null

var enemy_label: Label

var energy_label: Label

var energy_orb: Sprite2D

var energy_panel: Panel

var _last_energy := 0

var enemy_ui_layer: Control

var race_chooser_presenter: Variant = null

var floor_label: Label

var biome_label: Label

var gold_label: Label

var equip_label: Label

var hud_icons: Array[TextureRect] = []

var hand_box: Control

var hand_strip: Control

var potion_box: GridContainer

var potion_shelf_backdrop: TextureRect

var potion_field_title: Label = null

var potion_bag_button: Button = null

var potion_bag_count_label: Label = null

var potion_bag_popup: Control = null

var player_status_strip: HBoxContainer = null

var player_stats_panel: Panel = null

var end_btn: Button

var quick_reset_hint: Label = null

var _quick_reset_held := false

var _quick_reset_elapsed := 0.0

var _quick_reset_triggered := false

var player_bar: TextureRect

var player_block_bar: ColorRect

var enemy_bar: ColorRect

var torch_glows: Array = []

var music_streams := {}

var music_player: AudioStreamPlayer

var radio_option: OptionButton

var radio_track_label: Label = null

var _settings_current_category := "sound"

var intent_tex_attack: ImageTexture

var intent_tex_block: ImageTexture

var intent_tex_ice: ImageTexture

var intent_tex_heal: ImageTexture

var sfx_hit: AudioStreamWAV

var sfx_card: AudioStreamWAV

var sfx_heal: AudioStreamWAV

var sfx_chest: AudioStreamWAV

var sfx_hurt: AudioStreamWAV

var sfx_victory: AudioStreamWAV

var sfx_death: AudioStreamWAV

var sfx_players: Array = []

var global_settings_layer: CanvasLayer

var global_settings_button: Button

var base_player_pos := Vector2.ZERO

var base_enemy_pos := Vector2.ZERO

var dust_timer := 0.0

var t := 0.0

var hp_label: Label

var armor_label: Label

var strength_label: Label = null

var map_layer: Control

var _map_route_painter: Node2D = null

var _map_runi_sprite: AnimatedSprite2D = null

var _map_runi_idle_tween: Tween = null

var _map_runi_idle_base_y := 0.0

var _map_side_node_title: Label = null

var _map_side_kind_icon: TextureRect = null

var _map_side_status: Label = null

var _map_side_desc: Label = null

var _map_side_reward: Label = null

var _map_side_next: Label = null

var _map_quick_menu_panel: Panel = null

var _map_quick_menu_toggle: Button = null

var _map_node_controls: Dictionary = {}

var _map_preview_node := Vector2i(-1, -1)

var visual_texture_cache: Dictionary = {}

var card_art_texture_cache: Dictionary = {}

var race_icon_ui: TextureRect

var camera: Camera2D

var companion_sprites: Array = []

var custom_audio_cache: Dictionary = {}

var dialogue_panel: Panel

var title_screen_layer: Control = null

var intro_overlay: Control = null

var intro_scene_index := 0

var ending_comic_layer: Control = null

var ending_comic_id := ""

var ending_comic_page := 0

var talent_detail_icon: TextureRect

var talent_detail_name: Label

var talent_detail_desc: Label

var talent_detail_state: Label

var talent_detail_cost: Label

var talent_detail_purchase: Button
# ПУНКТ 4: Дебаффы на игроке

const NPC_QUESTS = GameCatalog.NPC_QUESTS

var parallax_layers: Array = []

var dust_particles: Array = []

var zone_tint: ColorRect

var floor_line: ColorRect

var hand_panel: Panel

var talent_page := 0



## Typed runtime state models; compatibility properties below retain all legacy field names.

var player_state: Variant = PlayerStateScript.new()

var run_state: Variant = RunStateScript.new()

var inventory_state: Variant = InventoryStateScript.new()

var deck_state: Variant = DeckStateScript.new()

var combat_state: Variant = CombatStateScript.new()

var map_state: Variant = MapStateScript.new()

var quest_state: Variant = QuestStateScript.new()

var shop_state: Variant = ShopStateScript.new()

var meta_progress: Variant = MetaProgressScript.new()

var settings_data: Variant = SettingsDataScript.new()



var player_hp: int:

	get:

		return player_state.player_hp

	set(value):

		player_state.player_hp = value



var player_max_hp: int:

	get:

		return player_state.player_max_hp

	set(value):

		player_state.player_max_hp = value



var stone_armor: int:

	get:

		return player_state.stone_armor

	set(value):

		player_state.stone_armor = value



var player_strength: int:

	get:

		return player_state.player_strength

	set(value):

		player_state.player_strength = value



var player_thorns: int:

	get:

		return player_state.player_thorns

	set(value):

		player_state.player_thorns = value



var player_regen: int:

	get:

		return player_state.player_regen

	set(value):

		player_state.player_regen = value



var player_lifesteal: int:

	get:

		return player_state.player_lifesteal

	set(value):

		player_state.player_lifesteal = value



var player_attack_poison: int:

	get:

		return player_state.player_attack_poison

	set(value):

		player_state.player_attack_poison = value



var player_attack_burn: int:

	get:

		return player_state.player_attack_burn

	set(value):

		player_state.player_attack_burn = value



var player_freeze_chance: float:

	get:

		return player_state.player_freeze_chance

	set(value):

		player_state.player_freeze_chance = value



var player_flat_dmg: int:

	get:

		return player_state.player_flat_dmg

	set(value):

		player_state.player_flat_dmg = value



var player_double_dmg: bool:

	get:

		return player_state.player_double_dmg

	set(value):

		player_state.player_double_dmg = value



var player_energy_per_turn: int:

	get:

		return player_state.player_energy_per_turn

	set(value):

		player_state.player_energy_per_turn = value



var player_draw_per_turn: int:

	get:

		return player_state.player_draw_per_turn

	set(value):

		player_state.player_draw_per_turn = value



var player_dodge: float:

	get:

		return player_state.player_dodge

	set(value):

		player_state.player_dodge = value



var player_damage_cap: int:

	get:

		return player_state.player_damage_cap

	set(value):

		player_state.player_damage_cap = value



var player_berserk: float:

	get:

		return player_state.player_berserk

	set(value):

		player_state.player_berserk = value



var player_crit_chance: float:

	get:

		return player_state.player_crit_chance

	set(value):

		player_state.player_crit_chance = value



var player_race: String:

	get:

		return player_state.player_race

	set(value):

		player_state.player_race = value



var player_crown_kill_heal: int:

	get:

		return player_state.player_crown_kill_heal

	set(value):

		player_state.player_crown_kill_heal = value



var player_crown_first_card_free: bool:

	get:

		return player_state.player_crown_first_card_free

	set(value):

		player_state.player_crown_first_card_free = value



var player_crown_first_lethal: bool:

	get:

		return player_state.player_crown_first_lethal

	set(value):

		player_state.player_crown_first_lethal = value



var player_crown_revive: bool:

	get:

		return player_state.player_crown_revive

	set(value):

		player_state.player_crown_revive = value



var race_crown_card_used: bool:

	get:

		return player_state.race_crown_card_used

	set(value):

		player_state.race_crown_card_used = value



var race_crown_guard_used: bool:

	get:

		return player_state.race_crown_guard_used

	set(value):

		player_state.race_crown_guard_used = value



var race_crown_revive_used: bool:

	get:

		return player_state.race_crown_revive_used

	set(value):

		player_state.race_crown_revive_used = value



var race_offers: Array:

	get:

		return player_state.race_offers

	set(value):

		player_state.race_offers = value



var race_rerolled: bool:

	get:

		return player_state.race_rerolled

	set(value):

		player_state.race_rerolled = value



var player_poison: int:

	get:

		return player_state.player_poison

	set(value):

		player_state.player_poison = value



var player_burn: int:

	get:

		return player_state.player_burn

	set(value):

		player_state.player_burn = value



var player_weak: int:

	get:

		return player_state.player_weak

	set(value):

		player_state.player_weak = value



var player_vuln: int:

	get:

		return player_state.player_vuln

	set(value):

		player_state.player_vuln = value



var floor_num: int:

	get:

		return run_state.floor_num

	set(value):

		run_state.floor_num = value



var starter_deck_seeded: bool:

	get:

		return run_state.starter_deck_seeded

	set(value):

		run_state.starter_deck_seeded = value



var _traveling: bool:

	get:

		return run_state._traveling

	set(value):

		run_state._traveling = value



var _encounter_return_pending: bool:

	get:

		return run_state._encounter_return_pending

	set(value):

		run_state._encounter_return_pending = value



var enter_castle_anim: bool:

	get:

		return run_state.enter_castle_anim

	set(value):

		run_state.enter_castle_anim = value



var run_finished: bool:

	get:

		return run_state.run_finished

	set(value):

		run_state.run_finished = value



var difficulty: float:

	get:

		return run_state.difficulty

	set(value):

		run_state.difficulty = value



var total_floor_damage: int:

	get:

		return run_state.total_floor_damage

	set(value):

		run_state.total_floor_damage = value



var run_race_progress: Dictionary:

	get:

		return run_state.run_race_progress

	set(value):

		run_state.run_race_progress = value



var gold: int:

	get:

		return inventory_state.gold

	set(value):

		inventory_state.gold = value



var equipment: Dictionary:

	get:

		return inventory_state.equipment

	set(value):

		inventory_state.equipment = value



var relics: Array:

	get:

		return inventory_state.relics

	set(value):

		inventory_state.relics = value



var potions: Array:

	get:

		return inventory_state.potions

	set(value):

		inventory_state.potions = value



var companions: Array:

	get:

		return inventory_state.companions

	set(value):

		inventory_state.companions = value



var deck: Array:

	get:

		return deck_state.deck

	set(value):

		deck_state.deck = value



var hand: Array:

	get:

		return deck_state.hand

	set(value):

		deck_state.hand = value



var discard: Array:

	get:

		return deck_state.discard

	set(value):

		deck_state.discard = value



var exhaust_pile: Array:

	get:

		return deck_state.exhaust_pile

	set(value):

		deck_state.exhaust_pile = value



var auto_upgrades: Dictionary:

	get:

		return deck_state.auto_upgrades

	set(value):

		deck_state.auto_upgrades = value



var player_block: int:

	get:

		return combat_state.player_block

	set(value):

		combat_state.player_block = value



var player_block_next: int:

	get:

		return combat_state.player_block_next

	set(value):

		combat_state.player_block_next = value



var energy: int:

	get:

		return combat_state.energy

	set(value):

		combat_state.energy = value



var max_energy: int:

	get:

		return combat_state.max_energy

	set(value):

		combat_state.max_energy = value



var next_card_free: bool:

	get:

		return combat_state.next_card_free

	set(value):

		combat_state.next_card_free = value



var all_cards_free: bool:

	get:

		return combat_state.all_cards_free

	set(value):

		combat_state.all_cards_free = value



var revive_used: bool:

	get:

		return combat_state.revive_used

	set(value):

		combat_state.revive_used = value



var relics_static_done: Array:

	get:

		return combat_state.relics_static_done

	set(value):

		combat_state.relics_static_done = value



var first_attack_done: bool:

	get:

		return combat_state.first_attack_done

	set(value):

		combat_state.first_attack_done = value



var last_card_class: String:

	get:

		return combat_state.last_card_class

	set(value):

		combat_state.last_card_class = value



var class_combo: int:

	get:

		return combat_state.class_combo

	set(value):

		combat_state.class_combo = value



var battle_strength: int:

	get:

		return combat_state.battle_strength

	set(value):

		combat_state.battle_strength = value



var enemy_burn: int:

	get:

		return combat_state.enemy_burn

	set(value):

		combat_state.enemy_burn = value



var enemy_bleed: int:

	get:

		return combat_state.enemy_bleed

	set(value):

		combat_state.enemy_bleed = value



var enemy_name: String:

	get:

		return combat_state.enemy_name

	set(value):

		combat_state.enemy_name = value



var enemy_hp: int:

	get:

		return combat_state.enemy_hp

	set(value):

		combat_state.enemy_hp = value



var enemy_max_hp: int:

	get:

		return combat_state.enemy_max_hp

	set(value):

		combat_state.enemy_max_hp = value



var enemy_dmg: int:

	get:

		return combat_state.enemy_dmg

	set(value):

		combat_state.enemy_dmg = value



var enemy_next: int:

	get:

		return combat_state.enemy_next

	set(value):

		combat_state.enemy_next = value



var enemy_style: String:

	get:

		return combat_state.enemy_style

	set(value):

		combat_state.enemy_style = value



var enemy_turn: int:

	get:

		return combat_state.enemy_turn

	set(value):

		combat_state.enemy_turn = value



var enemy_block: int:

	get:

		return combat_state.enemy_block

	set(value):

		combat_state.enemy_block = value



var enemy_poison: int:

	get:

		return combat_state.enemy_poison

	set(value):

		combat_state.enemy_poison = value



var enemy_frozen: int:

	get:

		return combat_state.enemy_frozen

	set(value):

		combat_state.enemy_frozen = value



var enemy_intent_block: bool:

	get:

		return combat_state.enemy_intent_block

	set(value):

		combat_state.enemy_intent_block = value



var enemy_intent_heal: bool:

	get:

		return combat_state.enemy_intent_heal

	set(value):

		combat_state.enemy_intent_heal = value



var enemies: Array:

	get:

		return combat_state.enemies

	set(value):

		combat_state.enemies = value



var busy: bool:

	get:

		return combat_state.busy

	set(value):

		combat_state.busy = value



var _target_selection_active: bool:

	get:

		return combat_state._target_selection_active

	set(value):

		combat_state._target_selection_active = value



var _target_selection_card_name: String:

	get:

		return combat_state._target_selection_card_name

	set(value):

		combat_state._target_selection_card_name = value



var event_battle_active: bool:

	get:

		return combat_state.event_battle_active

	set(value):

		combat_state.event_battle_active = value



var resume_battle_on_continue: bool:

	get:

		return combat_state.resume_battle_on_continue

	set(value):

		combat_state.resume_battle_on_continue = value



var player_block_damage: int:

	get:

		return combat_state.player_block_damage

	set(value):

		combat_state.player_block_damage = value



var player_pierce_charges: int:

	get:

		return combat_state.player_pierce_charges

	set(value):

		combat_state.player_pierce_charges = value



var player_hp_drain_per_turn: int:

	get:

		return combat_state.player_hp_drain_per_turn

	set(value):

		combat_state.player_hp_drain_per_turn = value



var boss_ability_disabled: bool:

	get:

		return combat_state.boss_ability_disabled

	set(value):

		combat_state.boss_ability_disabled = value



var boss_turn_counter: int:

	get:

		return combat_state.boss_turn_counter

	set(value):

		combat_state.boss_turn_counter = value



var player_frozen: int:

	get:

		return combat_state.player_frozen

	set(value):

		combat_state.player_frozen = value



var player_freeze_resist_turns: int:

	get:

		return combat_state.player_freeze_resist_turns

	set(value):

		combat_state.player_freeze_resist_turns = value



var player_freeze_resist_pending: bool:

	get:

		return combat_state.player_freeze_resist_pending

	set(value):

		combat_state.player_freeze_resist_pending = value



var player_freeze_skip_turn_pending: bool:

	get:

		return combat_state.player_freeze_skip_turn_pending

	set(value):

		combat_state.player_freeze_skip_turn_pending = value



var _battle_baseline: Dictionary:

	get:

		return combat_state._battle_baseline

	set(value):

		combat_state._battle_baseline = value



var _resume_battle_baseline_pending: bool:

	get:

		return combat_state._resume_battle_baseline_pending

	set(value):

		combat_state._resume_battle_baseline_pending = value



var _resume_battle_base_max_hp: int:

	get:

		return combat_state._resume_battle_base_max_hp

	set(value):

		combat_state._resume_battle_base_max_hp = value



var _map_current_tier: int:

	get:

		return map_state._map_current_tier

	set(value):

		map_state._map_current_tier = value



var map_force_elite: bool:

	get:

		return map_state.map_force_elite

	set(value):

		map_state.map_force_elite = value



var biome_map: Dictionary:

	get:

		return map_state.biome_map

	set(value):

		map_state.biome_map = value



var map_taken: Array:

	get:

		return map_state.map_taken

	set(value):

		map_state.map_taken = value



var map_content_w: float:

	get:

		return map_state.map_content_w

	set(value):

		map_state.map_content_w = value



var map_content_h: float:

	get:

		return map_state.map_content_h

	set(value):

		map_state.map_content_h = value



var active_quests: Dictionary:

	get:

		return quest_state.active_quests

	set(value):

		quest_state.active_quests = value



var available_quests: Array:

	get:

		return quest_state.available_quests

	set(value):

		quest_state.available_quests = value



var quest_counters: Dictionary:

	get:

		return quest_state.quest_counters

	set(value):

		quest_state.quest_counters = value



var floor_no_damage: bool:

	get:

		return quest_state.floor_no_damage

	set(value):

		quest_state.floor_no_damage = value



var companion_quests_done: Dictionary:

	get:

		return quest_state.companion_quests_done

	set(value):

		quest_state.companion_quests_done = value



var shop_cards: Array:

	get:

		return shop_state.shop_cards

	set(value):

		shop_state.shop_cards = value



var shop_items: Array:

	get:

		return shop_state.shop_items

	set(value):

		shop_state.shop_items = value



var shop_potions: Array:

	get:

		return shop_state.shop_potions

	set(value):

		shop_state.shop_potions = value



var dark_shop_stock: Dictionary:

	get:

		return shop_state.dark_shop_stock

	set(value):

		shop_state.dark_shop_stock = value



var shop_heal_bought: bool:

	get:

		return shop_state.shop_heal_bought

	set(value):

		shop_state.shop_heal_bought = value



var shop_quest_bought: bool:

	get:

		return shop_state.shop_quest_bought

	set(value):

		shop_state.shop_quest_bought = value



var shop_reroll_count: int:

	get:

		return shop_state.shop_reroll_count

	set(value):

		shop_state.shop_reroll_count = value



var shop_joke_for_visit: Dictionary:

	get:

		return shop_state.shop_joke_for_visit

	set(value):

		shop_state.shop_joke_for_visit = value



var meta: Dictionary:

	get:

		return meta_progress.meta

	set(value):

		meta_progress.meta = value



var music_on: bool:

	get:

		return settings_data.music_on

	set(value):

		settings_data.music_on = value



var sfx_on: bool:

	get:

		return settings_data.sfx_on

	set(value):

		settings_data.sfx_on = value



var music_vol: float:

	get:

		return settings_data.music_vol

	set(value):

		settings_data.music_vol = value



var sfx_vol: float:

	get:

		return settings_data.sfx_vol

	set(value):

		settings_data.sfx_vol = value



var resolution_index: int:

	get:

		return settings_data.resolution_index

	set(value):

		settings_data.resolution_index = value



var dice_speed: float:

	get:

		return settings_data.dice_speed

	set(value):

		settings_data.dice_speed = clampf(value, 1.0, 4.0)


## Длительность анимации броска с учётом настройки «Скорость бросков».
func dice_time(base: float) -> float:
	return base / maxf(1.0, settings_data.dice_speed)



var fullscreen_enabled: bool:

	get:

		return settings_data.fullscreen_enabled

	set(value):

		settings_data.fullscreen_enabled = value



var _radio_mode_before_ending: bool:

	get:

		return settings_data._radio_mode_before_ending

	set(value):

		settings_data._radio_mode_before_ending = value



var current_music_biome: int:

	get:

		return settings_data.current_music_biome

	set(value):

		settings_data.current_music_biome = value



var music_mode: String:

	get:

		return settings_data.music_mode

	set(value):

		settings_data.music_mode = value



var current_music_key: String:

	get:

		return settings_data.current_music_key

	set(value):

		settings_data.current_music_key = value



var radio_mode_active: bool:

	get:

		return settings_data.radio_mode_active

	set(value):

		settings_data.radio_mode_active = value



var radio_track_index: int:

	get:

		return settings_data.radio_track_index

	set(value):

		settings_data.radio_track_index = value


var radio_playlist_mode: bool:

	get:

		return settings_data.radio_playlist_mode

	set(value):

		settings_data.radio_playlist_mode = value

# Живой звук костра: один проигрыватель на всё время пребывания у костра.
var campfire_ambience_player: AudioStreamPlayer = null





## V55.3 transient UI/controller fields kept on GameRoot for facade compatibility.
var _drag_card_index := -1
var _drag_card_origin := Vector2.ZERO
var _drag_card_active := false
var _suppress_card_click := false
var _hovered_enemy_index := -1
var discard_zone_panel: Panel = null
var player_block_aura: Line2D = null
var companion_btn: Button
var energy_pips: Array[Sprite2D] = []
var player_hp_trail: ColorRect
var player_hp_flash: ColorRect
var _dialogue_serial: int = 0
var _floor_won_guard: bool = false

## Internal composition root for the modular runtime.

func _sync_modal_battle_overlay() -> void:

	pass



var _architecture_modules: Dictionary = {}

## Статистика текущего забега (см. heritage_service.gd).
var run_stats: Dictionary = {}

var _bootstrap_service: Variant = null


func _exit_tree() -> void:
	# Stop and release the background player before the root scene is destroyed.
	# queue_free() is deferred and can leave an MP3 playback resource alive at shutdown.
	if music_player != null and is_instance_valid(music_player):
		var player_to_release: AudioStreamPlayer = music_player
		music_player = null
		player_to_release.stop()
		player_to_release.stream = null
		player_to_release.free()
	music_streams.clear()
	custom_audio_cache.clear()
