extends RefCounted

## Run state data model. Contains data only; no scene nodes.

var floor_num := 1

var starter_deck_seeded := false

var _traveling := false

var _encounter_return_pending := false

var enter_castle_anim := false

var run_finished := false

var difficulty := 1.0

var total_floor_damage := 0

var run_race_progress: Dictionary = {}
