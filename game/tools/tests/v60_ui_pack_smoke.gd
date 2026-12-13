extends SceneTree

const GameCatalog = preload("res://scripts/data/game_catalog.gd")

func _check_texture(path: String, expected_size: Vector2i, label: String) -> int:
	if not ResourceLoader.exists(path):
		push_error("%s resource is missing: %s" % [label, path])
		return 1
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("%s resource did not load: %s" % [label, path])
		return 1
	if texture.get_width() != expected_size.x or texture.get_height() != expected_size.y:
		push_error("%s has wrong dimensions %dx%d (expected %dx%d): %s" % [label, texture.get_width(), texture.get_height(), expected_size.x, expected_size.y, path])
		return 1
	return 0

func _initialize() -> void:
	var failed := 0
	var unique_slugs: Dictionary = {}
	var achievement_ids: Dictionary = GameCatalog.ACHIEVEMENTS
	for achievement_id in achievement_ids.keys():
		var slug := "friend" if str(achievement_id) == "companion_1" else str(achievement_id)
		unique_slugs[slug] = true
	# V84: медальоны лежат в двух наборах — V60 (первые 44) и V82 (новые).
	# Игра ищет сначала V82, потом V60, поэтому и проверка смотрит туда же.
	for slug in unique_slugs.keys():
		var path82 := "res://assets/ui/v82/achievement_icons/achievement_%s.png" % str(slug)
		var path60 := "res://assets/ui/v60/achievement_icons/achievement_%s.png" % str(slug)
		var path := path82 if ResourceLoader.exists(path82) else path60
		failed += _check_texture(path, Vector2i(128, 128), "Achievement emblem")
	for slot in ["weapon", "armor", "amulet", "ring", "rune"]:
		var path := "res://assets/ui/v60/inventory_v60/empty_%s.png" % slot
		failed += _check_texture(path, Vector2i(64, 64), "Empty equipment slot")
	failed += _check_texture("res://assets/ui/v60/inventory_v60/inventory_background.png", Vector2i(1920, 1080), "Inventory background")
	failed += _check_texture("res://assets/ui/v60/inventory_v60/runi_inventory.png", Vector2i(360, 630), "Runi portrait")
	var decor_names := [
		"bracket_set.png", "corner_gold_tl.png", "corner_gold_tr.png",
		"corner_violet_tl.png", "corner_violet_tr.png", "divider_gold_short.png",
		"divider_silver_center.png", "divider_violet_center.png", "gem_medallions.png",
		"rune_gems_small.png", "vertical_ornament_left.png", "vertical_ornament_right.png"
	]
	for decor_name in decor_names:
		var decor_path := "res://assets/ui/v60/decor_v60/%s" % decor_name
		if not ResourceLoader.exists(decor_path) or load(decor_path) == null:
			push_error("V60 decoration did not load: " + decor_path)
			failed += 1
	# Число достижений растёт с версиями: проверяем, что их не меньше базовых 44
	# и что лишь companion_1 делит иконку с friend.
	if achievement_ids.size() < 44 or unique_slugs.size() != achievement_ids.size() - 1:
		push_error("V60 achievement ID/slug count mismatch: %d IDs, %d unique slugs" % [achievement_ids.size(), unique_slugs.size()])
		failed += 1
	if failed == 0:
		print("V60_UI_PACK_SMOKE_SUMMARY passed=1 achievement_ids=%d unique_icons=%d empty_slots=5 decorations=%d" % [achievement_ids.size(), unique_slugs.size(), decor_names.size()])
	else:
		push_error("V60_UI_PACK_SMOKE_SUMMARY passed=0 failed=%d" % failed)
	quit(0 if failed == 0 else 1)
