extends RefCounted

## Combat state data model. Contains data only; no scene nodes.

var player_block := 0

var player_block_next := 0

var energy := 3

var max_energy := 3

var next_card_free := false

var all_cards_free := false

var revive_used := false

var relics_static_done: Array = []

var first_attack_done := false

var last_card_class := ""

var class_combo := 0

var battle_strength := 0

var enemy_burn := 0

var enemy_bleed := 0

var enemy_name := ""

var enemy_hp := 0

var enemy_max_hp := 0

var enemy_dmg := 0

var enemy_next := 0

var enemy_style := "fast"

var enemy_turn := 0

var enemy_block := 0

var enemy_poison := 0

var enemy_frozen := 0

var enemy_intent_block := false

var enemy_intent_heal := false

var enemies: Array = []

var busy := false

var _target_selection_active := false

var _target_selection_card_name := ""

var event_battle_active := false

var resume_battle_on_continue := false

var player_block_damage := 0

var player_pierce_charges := 0

var player_hp_drain_per_turn := 0

var boss_ability_disabled := false

var boss_turn_counter := 0

var player_frozen := 0

var player_freeze_resist_turns := 0

var player_freeze_resist_pending := false

var player_freeze_skip_turn_pending := false

var _battle_baseline := {}

var _resume_battle_baseline_pending := false

var _resume_battle_base_max_hp := -1
