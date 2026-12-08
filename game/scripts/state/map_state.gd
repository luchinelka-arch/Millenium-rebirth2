extends RefCounted

## Map state data model. Contains data only; no scene nodes.

var _map_current_tier := 0

var map_force_elite := false

var biome_map := {"biome": -1, "tiers": [], "edges": []}

var map_taken: Array = []

var map_content_w := 1180.0

var map_content_h := 1460.0
