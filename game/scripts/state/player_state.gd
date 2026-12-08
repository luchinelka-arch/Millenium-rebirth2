extends RefCounted

## Player state data model. Contains data only; no scene nodes.

var player_hp := 40

var player_max_hp := 40

var stone_armor := 0

var player_strength := 0

var player_thorns := 0

var player_regen := 0

var player_lifesteal := 0

var player_attack_poison := 0

var player_attack_burn := 0

var player_freeze_chance := 0.0

var player_flat_dmg := 0

var player_double_dmg := false

var player_energy_per_turn := 0

var player_draw_per_turn := 0

var player_dodge := 0.0

var player_damage_cap := 0

var player_berserk := 0.0

var player_crit_chance := 0.0

var player_race := ""

var player_crown_kill_heal := 0

var player_crown_first_card_free := false

var player_crown_first_lethal := false

var player_crown_revive := false

var race_crown_card_used := false

var race_crown_guard_used := false

var race_crown_revive_used := false

var race_offers: Array = []

var race_rerolled := false

var player_poison := 0

var player_burn := 0

var player_weak := 0

var player_vuln := 0
