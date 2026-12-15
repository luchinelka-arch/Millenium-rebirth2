extends RefCounted

## Settings data data model. Contains data only; no scene nodes.

var music_on := true

var sfx_on := true

var music_vol := -12.0

var sfx_vol := -8.0

var resolution_index := 2

var fullscreen_enabled := true

# V90: скорость анимации бросков костей (d6 и d20): 1.0 — обычная, 2.0 — быстрая, 4.0 — мгновенная.
var dice_speed := 1.0

var _radio_mode_before_ending := true

var current_music_biome := -1

var music_mode := "explore" # ПУНКТ 12: explore / calm / battle

var current_music_key := ""

var radio_mode_active := true

var radio_track_index := 1

# false — повторять выбранный трек; true — подряд по списку и по кругу.
var radio_playlist_mode := false
