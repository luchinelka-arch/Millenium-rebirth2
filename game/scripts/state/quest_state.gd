extends RefCounted

## Quest state data model. Contains data only; no scene nodes.

var active_quests := {}

var available_quests: Array = []

var quest_counters := {"kills":0,"boss_kills":0,"gold":0,"deck_size":0,"equip_count":0,"relic_count":0,"companion_count":0,"potion_count":0,"no_dmg_floors":0,"dmg_dealt":0,"heal_total":0,"upgrades":0,"purchases":0,"events_done":0,"chests":0,"elites":0,"companion_quests":0,"clean_run":0,"max_floor":0}

var floor_no_damage := true

var companion_quests_done := {}
