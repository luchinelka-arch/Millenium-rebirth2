extends RefCounted

## Creates and wires the modular systems while keeping node_2d.gd as the stable facade.

const MODULE_SCRIPTS := {
	"flow": preload("res://scripts/flow/game_flow.gd"),
	"events_v2": preload("res://scripts/systems/event_service_v2.gd"),
	"quest_board": preload("res://scripts/systems/quest_board_service.gd"),
	"help_codex": preload("res://scripts/ui/help_codex_ui.gd"),
	"achievements_v2": preload("res://scripts/systems/achievements_v2_service.gd"),
	"persistence": preload("res://scripts/services/run_persistence_service.gd"),
	"map_generation": preload("res://scripts/systems/map_generator.gd"),
	"map_navigation": preload("res://scripts/systems/map_navigation_service.gd"),
	"combat": preload("res://scripts/systems/combat_system.gd"),
	"mobs": preload("res://scripts/systems/mob_system.gd"),
	"battle_ui": preload("res://scripts/ui/battle_hud_presenter.gd"),
	"rewards": preload("res://scripts/systems/combat_reward_flow_service.gd"),
	"rooms": preload("res://scripts/systems/room_action_service.gd"),
	"deck": preload("res://scripts/systems/deck_system.gd"),
	"synergy": preload("res://scripts/systems/card_synergy_system.gd"),
	"card_drag": preload("res://scripts/ui/card_drag_presenter.gd"),
	"inventory": preload("res://scripts/systems/inventory_system.gd"),
	"race": preload("res://scripts/systems/race_progression_service.gd"),
	"quests": preload("res://scripts/systems/quest_system.gd"),
	"settings": preload("res://scripts/services/settings_service.gd"),
	"audio": preload("res://scripts/audio/audio_manager.gd"),
	"art": preload("res://scripts/ui/game_icon_art_factory.gd"),
	"ui": preload("res://scripts/ui/fantasy_ui_factory.gd"),
	"visual": preload("res://scripts/systems/visual_feedback_service.gd"),
	"story": preload("res://scripts/systems/story_flow_service.gd"),
	"heritage": preload("res://scripts/systems/heritage_service.gd"),
	"ornate": preload("res://scripts/ui/ornate_ui.gd"),
	"heritage_ui": preload("res://scripts/ui/heritage_ui.gd"),
	"hall": preload("res://scripts/systems/meta_hall_service.gd"),
	"hall_ui": preload("res://scripts/ui/hall_ui.gd"),
	"vow_gate_ui": preload("res://scripts/ui/vow_gate_ui.gd"),
	"unlock_ui": preload("res://scripts/ui/unlock_ui.gd"),
	"compendium": preload("res://scripts/ui/card_compendium_ui.gd"),
	"player_stats": preload("res://scripts/ui/player_stats_ui.gd"),
	"run_summary": preload("res://scripts/ui/run_summary_ui.gd"),
	"relic_fx": preload("res://scripts/systems/relic_effects_service.gd"),
	"dark_shop": preload("res://scripts/systems/dark_shop_service.gd"),
	"quest_rewards": preload("res://scripts/systems/quest_reward_picker.gd"),
	"ui_notices": preload("res://scripts/ui/ui_notices.gd"),
	"ambient_fx": preload("res://scripts/ui/ambient_fx.gd"),
	"card_burn_fx": preload("res://scripts/ui/card_burn_fx.gd"),
	"battle_ambience": preload("res://scripts/audio/battle_ambience.gd"),
	"fx_warmup": preload("res://scripts/ui/warmup_service.gd"),
	"runi_skins": preload("res://scripts/ui/runi_skins.gd"),
	"coop_lobby": preload("res://scripts/ui/coop_lobby_ui.gd"),
}

var _game: Variant = null

func configure(game: Variant) -> void:
	_game = game

func initialize() -> void:
	if _game == null:
		push_error("GameBootstrapService: GameRoot is missing")
		return
	var created: Dictionary = {}
	for module_key in MODULE_SCRIPTS.keys():
		var module_script: Script = MODULE_SCRIPTS[module_key]
		var module: Variant = module_script.new()
		module.configure(_game)
		created[module_key] = module
	_game._architecture_modules = created
