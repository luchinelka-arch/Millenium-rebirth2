extends SceneTree
const Catalog = preload("res://scripts/data/game_catalog_v55_3.gd")
func _initialize() -> void:
	var count := 0
	var failures := 0
	for key in Catalog.CARDS:
		var info: Dictionary = Catalog.CARDS[key]
		if not info.get("coop", false): continue
		count += 1
		var upgrade: Dictionary = Catalog.CARD_UPGRADES.get(key, {})
		var better := false
		for effect in upgrade:
			if effect == "up_desc" or effect == "cost": continue
			if int(upgrade[effect]) > int(info.get(effect, 0)): better = true
		if not better or int(upgrade.get("cost", info["cost"])) > int(info["cost"]):
			push_error(str(key))
			failures += 1
	for i in 48:
		if load("res://assets/ui/oath/seal_%02d.png" % i) == null: failures += 1
	for i in 33:
		if load("res://dark_fantasy_card_pack/illustrations/oath_%02d.png" % i) == null: failures += 1
	for chapter in ["prologue", "ending"]:
		for i in range(1,6):
			if load("res://assets/story_comics/coop/%s/page_%02d.png" % [chapter,i]) == null: failures += 1
	for i in 40:
		var art := "res://dark_fantasy_card_pack/illustrations/duo_%02d.png" % i
		if not ResourceLoader.exists(art) or load(art) == null: failures += 1
	for k in ["journal", "talents", "inventory", "relics", "deck", "potions", "companions", "bestiary", "achievements"]:
		if load("res://assets/ui/duo/%s.png" % k) == null: failures += 1
	var factory := preload("res://scripts/ui/game_icon_art_factory.gd").new()
	var assets := {}
	for key in Catalog.CARDS:
		var file := factory._card_art_file(Catalog.CARDS[key],str(key))
		var path := ("res://assets/ember/%s.webp" if file.begins_with("glyph_") else "res://dark_fantasy_card_pack/illustrations/%s.png") % file
		if file == "" or not ResourceLoader.exists(path) or assets.has(file):
			push_error("Карта: %s, рисунок: %s" % [key, file])
			failures += 1
		assets[file] = true
	if assets.size() != Catalog.CARDS.size(): failures += 1
	if count != 48: failures += 1
	print("DUO cards=", count, " failures=", failures)
	quit(0 if failures == 0 else 1)
