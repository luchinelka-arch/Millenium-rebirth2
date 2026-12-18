extends "res://scripts/core/game_module_base.gd"

## Extracted art responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

const MobData = preload("res://scripts/data/mob_data.gd")

func _equipment_art_texture(display_name: String, slot: String) -> Texture2D:
	# Prefer the user's supplied item-specific PNG dictionary; keep procedural fallback for unmapped items.
	var supplied_icon: Texture2D = _game.EquipmentIconLibrary.get_equipment_icon(display_name)
	if supplied_icon != null:
		return supplied_icon
	var lower_name = display_name.to_lower()
	var art_path = ""
	if slot == "weapon" and (lower_name.contains("посох") or lower_name.contains("жезл") or lower_name.contains("магический")):
		art_path = "res://assets/maps_races_equipment_relics/equip_mage_staff.png"
	elif slot == "weapon" and (lower_name.contains("щит") or lower_name.contains("меч") or lower_name.contains("клинок")):
		art_path = "res://assets/maps_races_equipment_relics/equip_sword_shield.png"
	elif slot == "armor" and (lower_name.contains("брон") or lower_name.contains("досп") or lower_name.contains("панц")):
		art_path = "res://assets/maps_races_equipment_relics/equip_armor.png"
	if art_path != "":
		var supplied = _game._load_pixel_png(art_path)
		if supplied != null:
			return supplied
	return _game.make_game_icon_art(display_name, "equipment", _game.EQUIP_COLORS.get(slot, Color("a8a8b8")), slot)

func _race_emblem_path(rname: String) -> String:
	# Большие портреты V58 используются первыми; старые 128px спрайты остаются fallback.
	return _game.RaceIconLibrary.get_race_portrait_path(rname)

func _race_art_texture(rname: String) -> Texture2D:
	# Русалка и ламия имеют собственные иллюстрации, а не общий портрет наги/русалочьего народа.
	var race_path = _game._race_emblem_path(rname)
	var supplied = load(race_path) as Texture2D if not race_path.is_empty() and ResourceLoader.exists(race_path) else null
	if supplied != null:
		return supplied
	return _game.make_game_icon_art(rname, "race", Color("d8a83a"), _game._race_heritage(rname))

func _relic_art_texture(display_name: String, rarity: String) -> Texture2D:
	# Все 50 реликвий сопоставлены с оригинальными PNG; для неизвестных записей остаётся fallback.
	var supplied = _game.RelicIconLibrary.get_relic_icon(display_name)
	if supplied != null:
		return supplied
	if display_name == "Сердце бездны":
		var crystal = _game._load_pixel_png("res://assets/maps_races_equipment_relics/relic_crystal.png")
		if crystal != null: return crystal
	return _game.make_game_icon_art(display_name, "relic", _game.RARITY_COLORS.get(rarity, Color("d8a83a")), "artifact")

func _fit_ui_icon_texture(texture: Texture2D, max_size: Vector2i = Vector2i(64, 64)) -> Texture2D:
	# Нормализуем любое исходное PNG в прозрачный квадрат, чтобы UI никогда не показывал
	# предмет в его исходном размере или с выходом за пределы карточки/слота.
	if texture == null:
		return null
	var path_key = texture.resource_path if not texture.resource_path.is_empty() else str(texture.get_instance_id())
	var cache_key = "ui_icon_fit:%s:%d:%d" % [path_key, max_size.x, max_size.y]
	if _game.visual_texture_cache.has(cache_key):
		return _game.visual_texture_cache[cache_key] as Texture2D
	var source = texture.get_image()
	if source == null or source.is_empty():
		return texture
	var source_w = maxi(1, source.get_width())
	var source_h = maxi(1, source.get_height())
	var fit_scale = minf(float(max_size.x) / float(source_w), float(max_size.y) / float(source_h))
	var fitted_w = maxi(1, roundi(float(source_w) * fit_scale))
	var fitted_h = maxi(1, roundi(float(source_h) * fit_scale))
	source.convert(Image.FORMAT_RGBA8)
	source.resize(fitted_w, fitted_h, Image.INTERPOLATE_NEAREST)
	var canvas = Image.create(max_size.x, max_size.y, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	canvas.blit_rect(source, Rect2i(0, 0, fitted_w, fitted_h), Vector2i((max_size.x - fitted_w) / 2, (max_size.y - fitted_h) / 2))
	var fitted = ImageTexture.create_from_image(canvas)
	_game.visual_texture_cache[cache_key] = fitted
	return fitted

func _get_runi_hero_texture() -> Texture2D:
	if _game.runi_hero_texture == null and FileAccess.file_exists("res://Runi_hero.png"):
		_game.runi_hero_texture = load("res://Runi_hero.png") as Texture2D
	if _game.runi_hero_texture != null:
		return _game.runi_hero_texture
	# Резервный спрайт встроен в скрипт: игра не падает, если PNG не скопировали.
	return _game.pixel_texture(_game.HERO_MAP, _game.HERO_COLORS)

## V68: кадры нового Руни лежат отдельными PNG (assets/hero/v68). Холст 500x320, ноги на линии y=313.
const RUNI_V68_ANIMS := {
	"idle": {"count": 4, "fps": 4.0, "loop": true},
	"walk": {"count": 4, "fps": 8.0, "loop": true},
	"attack": {"count": 4, "fps": 14.0, "loop": false},
	"hurt": {"count": 2, "fps": 8.0, "loop": false},
	"guard": {"count": 2, "fps": 3.0, "loop": true},
}
const RUNI_V68_SCALE := 0.74
const RUNI_V68_FEET_Y := 313.0
const RUNI_V68_HEIGHT := 320.0

var _base_animation_frames: SpriteFrames
func _build_runi_v68_sprite_frames() -> SpriteFrames:
	if _base_animation_frames != null: return _base_animation_frames
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for anim_name in RUNI_V68_ANIMS.keys():
		var def: Dictionary = RUNI_V68_ANIMS[anim_name]
		frames.add_animation(str(anim_name))
		frames.set_animation_speed(str(anim_name), float(def["fps"]))
		frames.set_animation_loop(str(anim_name), bool(def["loop"]))
		for i in int(def["count"]):
			var tex = _game._load_pixel_png("res://assets/hero/v68/runi_%s_%d.png" % [str(anim_name), i])
			if tex == null:
				return null
			frames.add_frame(str(anim_name), tex)
	_base_animation_frames = frames
	return frames

func _build_runi_pixel_sprite_frames() -> SpriteFrames:
	# V85: выбранный облик Руни (гардероб) — кадры той же раскладки V68.
	var skins_mod = _game._architecture_modules.get("runi_skins")
	if skins_mod != null:
		var skin_frames: SpriteFrames = skins_mod.sprite_frames_for(skins_mod.current())
		if skin_frames != null:
			return skin_frames
	var v68_frames: SpriteFrames = _build_runi_v68_sprite_frames()
	if v68_frames != null:
		return v68_frames
	var atlas = _game._load_pixel_png("res://assets/hero/runi_pixel_animation_atlas.png")
	if atlas == null:
		return null
	var frames = SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	var animation_defs = {
		# A single anchored idle frame prevents the character from bobbing or
		# drifting between cells during a turn-based battle.
		"idle": {"row": 0, "fps": 1.0, "loop": true},
		"walk": {"row": 1, "fps": 8.0, "loop": true},
		"attack": {"row": 2, "fps": 12.0, "loop": false},
		"hurt": {"row": 3, "fps": 10.0, "loop": false}
	}
	for animation_name in animation_defs.keys():
		var definition: Dictionary = animation_defs[animation_name]
		frames.add_animation(str(animation_name))
		frames.set_animation_speed(str(animation_name), float(definition["fps"]))
		frames.set_animation_loop(str(animation_name), bool(definition["loop"]))
		var frame_columns = [1] if animation_name == "idle" else [0, 1, 2, 3]
		for column in frame_columns:
			var frame_texture = AtlasTexture.new()
			frame_texture.atlas = atlas
			frame_texture.region = Rect2(float(column * 256), float(int(definition["row"]) * 384), 256.0, 384.0)
			frames.add_frame(str(animation_name), frame_texture)
	return frames

## Идентификатор выбранного облика Руни ("default", если гардероб недоступен).
func _runi_skin_id() -> String:
	var skins_mod = _game._architecture_modules.get("runi_skins")
	if skins_mod != null:
		return str(skins_mod.current())
	return "default"

## Играет ли локальный игрок Эйрой (выбор в кооп-лобби).
func _is_eira_hero() -> bool:
	var skins_mod = _game._architecture_modules.get("runi_skins")
	return skins_mod != null and str(skins_mod.my_hero()) == "eira"

## Имя героя для подписей: «РУНИ» или «ЭЙРА».
func _hero_title() -> String:
	return "ЭЙРА" if _is_eira_hero() else "РУНИ"

func _set_runi_animation(animation_name: String) -> void:
	if _game.runi_battle_sprite == null or not is_instance_valid(_game.runi_battle_sprite):
		return
	if _game.runi_battle_sprite.sprite_frames == null:
		return
	# Боевой Руни стоит в боевой стойке; рывок передан коротким смещением,
	# а цикл бега применяется только на карте пути.
	var safe_animation = "idle" if animation_name in ["walk", "run", "move"] else animation_name
	if safe_animation == "attack" and _game.runi_battle_sprite.sprite_frames.has_animation("guard"):
		_spawn_slash_effect()
	if not _game.runi_battle_sprite.sprite_frames.has_animation(safe_animation):
		return
	_game.runi_battle_sprite.play(safe_animation)
	# Кооператив: напарник видит, как его друг бьёт, получает урон и закрывается щитом.
	if safe_animation in ["attack", "hurt", "guard"] and NetSession.coop_active():
		var cx: Node = NetSession.extras()
		if cx != null:
			cx.broadcast_action(safe_animation)

func _on_runi_animation_finished() -> void:
	if _game.runi_battle_sprite == null or not is_instance_valid(_game.runi_battle_sprite):
		return
	if _game.runi_battle_sprite.animation in ["attack", "hurt"]:
		# V68: пока есть броня — возвращаемся в позу защиты, иначе в обычную стойку.
		var has_block: bool = (_game.player_block + _game.stone_armor) > 0 and _game.runi_battle_sprite.sprite_frames.has_animation("guard")
		_game._set_runi_animation("guard" if has_block else "idle")

func _equipment_item_tint(display_name: String, slot: String) -> Color:
	var n = display_name.to_lower()
	if n.contains("огн") or n.contains("плам") or n.contains("пеп") or n.contains("горн"):
		return Color("f28a36")
	if n.contains("лёд") or n.contains("лед") or n.contains("мороз") or n.contains("иней"):
		return Color("81d7f0")
	if n.contains("кров") or n.contains("алый") or n.contains("руб"):
		return Color("cc486b")
	if n.contains("тень") or n.contains("тьм") or n.contains("бездна") or n.contains("ноч"):
		return Color("a47ad9")
	if n.contains("дракон") or n.contains("чеш"):
		return Color("d9a14c")
	if n.contains("свет") or n.contains("бог") or n.contains("экскалибур") or n.contains("корол"):
		return Color("e4c879")
	return _game.EQUIP_COLORS.get(slot, Color("b8a7d8"))

func make_worn_equipment_art(display_name: String, slot: String, tint: Color) -> ImageTexture:
	# Без круглой подложки: это не иконка интерфейса, а визуальная деталь,
	# закреплённая непосредственно на соответствующей части одежды.
	var img = Image.create(48, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var light = tint.lightened(0.42)
	var dark = tint.darkened(0.42)
	var name_l = display_name.to_lower()
	match slot:
		"weapon":
			if name_l.contains("топор"):
				_game._art_line(img, Vector2i(34, 8), Vector2i(16, 54), Color("9b754a"), 2)
				_game._art_line(img, Vector2i(33, 10), Vector2i(44, 8), light, 3)
				_game._art_line(img, Vector2i(33, 10), Vector2i(28, 23), tint, 3)
				_game._art_line(img, Vector2i(44, 8), Vector2i(40, 23), dark, 2)
			elif name_l.contains("коса"):
				_game._art_line(img, Vector2i(34, 56), Vector2i(15, 8), Color("9b754a"), 2)
				_game._art_line(img, Vector2i(15, 8), Vector2i(5, 5), light, 3)
				_game._art_line(img, Vector2i(15, 8), Vector2i(23, 3), tint, 2)
			elif name_l.contains("посох"):
				_game._art_line(img, Vector2i(30, 8), Vector2i(18, 58), Color("9b754a"), 2)
				_game._art_circle(img, 31, 8, 6, tint)
				_game._art_circle(img, 31, 8, 3, light)
			else:
				_game._art_line(img, Vector2i(37, 5), Vector2i(12, 51), light, 2)
				_game._art_line(img, Vector2i(32, 14), Vector2i(42, 20), Color("c9a76b"), 2)
				_game._art_line(img, Vector2i(8, 47), Vector2i(18, 55), Color("8c6744"), 3)
				_game._art_line(img, Vector2i(9, 43), Vector2i(21, 54), dark, 1)
		"armor":
			# Небольшие наплечники и нагрудная пластина поверх плаща.
			_game._art_line(img, Vector2i(10, 18), Vector2i(18, 10), light, 3)
			_game._art_line(img, Vector2i(18, 10), Vector2i(30, 10), light, 3)
			_game._art_line(img, Vector2i(30, 10), Vector2i(38, 18), light, 3)
			_game._art_rect(img, 11, 19, 26, 25, dark)
			_game._art_rect(img, 14, 20, 20, 21, tint)
			_game._art_line(img, Vector2i(15, 23), Vector2i(32, 23), light, 1)
			_game._art_line(img, Vector2i(24, 22), Vector2i(24, 42), Color("d3c7b1"), 1)
			_game._art_line(img, Vector2i(14, 42), Vector2i(34, 42), dark, 2)
		"amulet":
			_game._art_line(img, Vector2i(9, 4), Vector2i(24, 25), Color("bdad86"), 1)
			_game._art_line(img, Vector2i(39, 4), Vector2i(24, 25), Color("bdad86"), 1)
			_game._art_line(img, Vector2i(9, 4), Vector2i(39, 4), Color("bdad86"), 1)
			_game._art_line(img, Vector2i(24, 22), Vector2i(24, 30), light, 1)
			_game._art_line(img, Vector2i(24, 28), Vector2i(32, 38), tint, 3)
			_game._art_line(img, Vector2i(32, 38), Vector2i(24, 49), light, 2)
			_game._art_line(img, Vector2i(24, 49), Vector2i(16, 38), tint, 3)
			_game._art_line(img, Vector2i(16, 38), Vector2i(24, 28), light, 2)
			_game._art_circle(img, 24, 38, 4, Color("fff0b0"))
		"ring":
			_game._art_circle(img, 24, 34, 12, Color("d7b86e"), 3)
			_game._art_circle(img, 24, 20, 5, tint)
			_game._art_circle(img, 24, 20, 2, light)
		"rune":
			_game._art_line(img, Vector2i(24, 6), Vector2i(41, 22), light, 2)
			_game._art_line(img, Vector2i(41, 22), Vector2i(33, 49), tint, 2)
			_game._art_line(img, Vector2i(33, 49), Vector2i(15, 49), light, 2)
			_game._art_line(img, Vector2i(15, 49), Vector2i(7, 22), tint, 2)
			_game._art_line(img, Vector2i(7, 22), Vector2i(24, 6), light, 2)
			_game._art_line(img, Vector2i(24, 14), Vector2i(24, 41), Color("f6f1ff"), 2)
			_game._art_line(img, Vector2i(15, 28), Vector2i(33, 28), light, 1)
	return ImageTexture.create_from_image(img)

func _add_worn_equipment_layers(target: Node2D, hero_anchor: Vector2, visual_scale: float) -> Array:
	var result: Array = []
	var slot_order = ["armor", "amulet", "rune", "ring", "weapon"]
	var concept_style = _game.runi_hero_texture != null
	var scale_factor = 1.0
	var offsets = {
		"armor": Vector2(-28, -10),
		"amulet": Vector2(0, -22),
		"rune": Vector2(-40, 54),
		"ring": Vector2(48, 48),
		"weapon": Vector2(54, 46)
	}
	if not concept_style:
		scale_factor = visual_scale / 6.0
		offsets = {
			"armor": Vector2(0, 28),
			"amulet": Vector2(-2, -3),
			"rune": Vector2(-34, 52),
			"ring": Vector2(34, 48),
			"weapon": Vector2(43, 41)
		}
	for slot_value in slot_order:
		var slot: String = str(slot_value)
		if not _game.equipment.has(slot): continue
		var ename = str(_game.equipment[slot])
		var color: Color = _game._equipment_item_tint(ename, slot)
		var worn = Sprite2D.new()
		worn.texture = _game.make_worn_equipment_art(ename, slot, color)
		worn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Отдельный масштаб самого предмета; scale_factor выше отвечает за смещение относительно героя.
		var item_scale_factor: float = visual_scale / 6.0
		var item_scale = 0.78
		if slot in ["ring", "rune"]: item_scale = 0.34
		if slot == "amulet": item_scale = 0.42
		if concept_style:
			item_scale = 0.52
			if slot == "amulet": item_scale = 0.34
			if slot in ["ring", "rune"]: item_scale = 0.25
		worn.scale = Vector2.ONE * item_scale * item_scale_factor
		var slot_offset: Vector2 = offsets[slot]
		worn.position = hero_anchor + slot_offset * scale_factor
		worn.z_index = 5 if slot == "weapon" else (4 if slot in ["amulet", "ring", "rune"] else 2)
		target.add_child(worn)
		result.append(worn)
	return result

func refresh_hero_look() -> void:
	if _game.race_icon_ui and is_instance_valid(_game.race_icon_ui):
		_game.race_icon_ui.texture = _game._fit_ui_icon_texture(_game._race_art_texture(_game.player_race), Vector2i(52, 52)) if _game.player_race != "" else null
	if not _game.player_visual or not is_instance_valid(_game.player_visual): return
	if _game.runi_battle_sprite != null and is_instance_valid(_game.runi_battle_sprite):
		# Руни остаётся чистым чёрным силуэтом: никаких внешних жёлтых шейдеров/обводок.
		_game.runi_battle_sprite.material = null
		_game.runi_battle_sprite.self_modulate = Color.WHITE
		# V68: ноги Руни стоят на линии земли (0), масштаб подобран к размеру мобов.
		var runi_scale: float = RUNI_V68_SCALE if _game.runi_battle_sprite.sprite_frames != null and _game.runi_battle_sprite.sprite_frames.has_animation("guard") else 0.68
		_game.runi_battle_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_game.runi_battle_sprite.position = Vector2(0, -(RUNI_V68_FEET_Y - RUNI_V68_HEIGHT * 0.5) * runi_scale) if runi_scale == RUNI_V68_SCALE else Vector2(0, -116)
		_game.runi_battle_sprite.scale = Vector2(runi_scale, runi_scale)
		if _game.runi_battle_sprite.sprite_frames == null:
			_game.runi_battle_sprite.sprite_frames = _game._build_runi_pixel_sprite_frames()
		if _game.runi_battle_sprite.sprite_frames != null and _game.runi_battle_sprite.animation == "":
			_game.runi_battle_sprite.play("idle")
		for old_layer in _game.equipment_wear_sprites:
			if is_instance_valid(old_layer): old_layer.queue_free()
		_game.equipment_wear_sprites.clear()
		# V68: новый Руни уже в броне и с клинком — накладки предметов поверх него не рисуем.
		if runi_scale != RUNI_V68_SCALE:
			_game.equipment_wear_sprites = _game._add_worn_equipment_layers(_game.player_visual, _game.runi_battle_sprite.position, 0.68)
		return
	if _game.player_visual.get_child_count() == 0: return
	var spr = _game.player_visual.get_node_or_null("RuniStaticSprite") as Sprite2D
	if spr == null: return
	spr.texture = _game._get_runi_hero_texture()
	if _game.runi_hero_texture != null:
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		spr.position = Vector2(0, -185)
		spr.scale = Vector2(0.48, 0.48)
	else:
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.position = Vector2(0, -104)
		spr.scale = Vector2(6.7, 6.7)
	for old_layer in _game.equipment_wear_sprites:
		if is_instance_valid(old_layer): old_layer.queue_free()
	_game.equipment_wear_sprites.clear()
	_game.equipment_wear_sprites = _game._add_worn_equipment_layers(_game.player_visual, spr.position, 0.48 if _game.runi_hero_texture != null else 6.7)
var _pixel_pool: Dictionary = {}
func _load_pixel_png(path: String) -> Texture2D:
	if path.is_empty(): return null
	if _pixel_pool.has(path): return _pixel_pool[path]
	if not ResourceLoader.exists(path): return null
	var resource = load(path)
	if resource is Texture2D:
		if _pixel_pool.size() >= 96: _pixel_pool.erase(_pixel_pool.keys()[0])
		_pixel_pool[path] = resource
		return resource
	return null

func _additional_enemy_texture(enemy_name: String) -> Texture2D:
	var clean_name = enemy_name.strip_edges()
	if clean_name == "Медный Звонарь": return preload("res://assets/seven/bell.png")
	if clean_name == "Картограф ночи": return preload("res://assets/seven/chart.png")
	clean_name = clean_name.replace("Элитный ", "").replace("Мутировавший ", "")
	for mutation_key in _game.MUTATION_DEFS.keys():
		var mutation_title = str(_game.MUTATION_DEFS[mutation_key].get("title", "")) + " "
		# V68: не срезаем префикс, если это часть настоящего имени моба («Ядовитый скарабей»).
		if clean_name.begins_with(mutation_title) and not MobData.MOBS.has(clean_name): clean_name = clean_name.trim_prefix(mutation_title)
	var v66_texture = _game._architecture_modules["mobs"].texture_for(clean_name)
	if v66_texture != null: return v66_texture
	# Other supplied enemy sprites keep exact-name lookup after mutation normalization.
	if _game.ADDITIONAL_ENEMY_SPRITES.has(clean_name):
		return _game._load_pixel_png(str(_game.ADDITIONAL_ENEMY_SPRITES[clean_name]))
	return null

# V69: высота спутника на экране (px) и нижняя граница рисунка (px от верха PNG) — чтобы ноги стояли на земле.
const COMPANION_LOOK := {
	"Лира": {"height": 150.0, "feet": 499.0, "tex_h": 506.0},
	"Бром": {"height": 168.0, "feet": 529.0, "tex_h": 529.0},
	"Ная": {"height": 154.0, "feet": 529.0, "tex_h": 536.0},
	"Тор": {"height": 160.0, "feet": 467.0, "tex_h": 475.0},
	"Элира": {"height": 152.0, "feet": 467.0, "tex_h": 475.0},
}
# Слоты вокруг Руни: ближний к Руни, затем дальше и на второй план (мелкая перспектива).
const COMPANION_SLOTS := [Vector2(-168.0, 0.0), Vector2(-292.0, -10.0), Vector2(-96.0, -34.0), Vector2(-232.0, -44.0), Vector2(-356.0, -30.0)]

func refresh_companions_visual() -> void:
	for s in _game.companion_sprites:
		if is_instance_valid(s): s.queue_free()
	_game.companion_sprites.clear()
	if NetSession.in_run:
		# Кооп: вместо спутников рядом с героем стоит второй игрок.
		var coop_fig: Node = NetSession.extras()
		if coop_fig != null: coop_fig.refresh_figure()
		return
	if not _game.player_visual or not is_instance_valid(_game.player_visual): return
	for i in _game.companions.size():
		var npc: String = _game.companions[i]
		if not _game.NPC_DEFS.has(npc): continue
		var def: Dictionary = _game.NPC_DEFS[npc]
		var companion_texture = _game._load_pixel_png(str(_game.COMPANION_SPRITES.get(npc, "")))
		# Корень спутника: тень + спрайт. Корень стоит на земле, внутри спрайт «дышит» и двигается.
		var root := Node2D.new()
		root.name = "V69_Companion_%s" % npc
		var slot: Vector2 = COMPANION_SLOTS[mini(i, COMPANION_SLOTS.size() - 1)]
		root.position = slot
		# Ниже по списку — на заднем плане, но ВСЕГДА выше фона (раньше z_index=-1 прятал спутников под ним).
		var shadow := Polygon2D.new()
		shadow.polygon = _game.circle(40, 20)
		shadow.scale = Vector2(1.5, 0.28)
		shadow.position = Vector2(0, 4)
		shadow.color = Color(0, 0, 0, 0.42)
		root.add_child(shadow)
		var spr := Sprite2D.new()
		spr.name = "Body"
		if companion_texture != null:
			var look: Dictionary = COMPANION_LOOK.get(npc, {"height": 150.0, "feet": float(companion_texture.get_height()), "tex_h": float(companion_texture.get_height())})
			var k: float = float(look["height"]) / float(look["feet"])
			spr.texture = companion_texture
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			spr.scale = Vector2(k, k)
			spr.position = Vector2(0, -(float(look["feet"]) - float(look["tex_h"]) * 0.5) * k)
		else:
			spr.texture = _game.pixel_texture(_game.COMPANION_MAP, def["colors"])
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.scale = Vector2(5.2, 5.2)
			spr.position = Vector2(0, -80)
		root.add_child(spr)
		_game.player_visual.add_child(root)
		# Под Руни по слою: спутники — позади героя, поэтому ставим их первыми детьми.
		_game.player_visual.move_child(root, 0)
		_game.companion_sprites.append(root)
		_animate_companion(spr, str(def.get("eff", "")), i)

func add_eye_glow(spr: Sprite2D, ox: float, oy: float, r: float) -> void:
	var halo = Polygon2D.new()
	halo.polygon = _game.circle(r, 20)
	halo.position = Vector2(ox, oy)
	halo.color = Color(0.7, 0.8, 1.0, 0.18)
	spr.add_child(halo)
# ПУНКТ 6: Возвращаем уютные фоны
func make_cave_texture() -> ImageTexture:
	var W = 288
	var H = 162
	var wall_h = 118
	var img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 777 + _game.floor_num * 31
	var b = _game.biome_index()
	var pal: Color = _game.BIOMES[b]["wall"]
	for by in range(0, wall_h, 8):
		var off = 0 if by % 16 == 0 else 8
		for bx in range(-16, W, 16):
			var shade = 0.07 + rng.randf() * 0.05
			for y in range(by, by + 7):
				for x in range(bx + off, bx + off + 15):
					if x < 0 or x >= W: continue
					var n = rng.randf() * 0.02
					img.set_pixel(x, y, Color(pal.r * shade * 4.0 + n, pal.g * shade * 4.0 + n, pal.b * shade * 4.0 + n))
	for y in range(wall_h, H):
		for x in W:
			var s = 0.10 + rng.randf() * 0.03
			img.set_pixel(x, y, Color(s * pal.r * 3.0 + 0.02, s * pal.g * 3.0 + 0.02, s * pal.b * 3.0 + 0.04))
	match b:
		0:
			for tx in [90, 200]:
				for y in range(46, 58):
					for x in range(tx, tx + 2): img.set_pixel(x, y, Color(0.28, 0.16, 0.07))
				for y in range(40, 46):
					for x in range(tx, tx + 2): img.set_pixel(x, y, Color(0.95, 0.55, 0.15))
				_game.warm_light(img, Vector2i(tx + 1, 42))
		1:
			for i in 12:
				var gx = rng.randi_range(6, W - 6); var gy := rng.randi_range(30, H - 8)
				for dx in 2:
					for dy in 2:
						if gy + dy < H: img.set_pixel(gx + dx, gy + dy, Color(0.35, 0.95, 0.6))
		2:
			for i in 30:
				var ix = rng.randi_range(0, W - 1); var il := rng.randi_range(8, 30)
				for y in range(10, 10 + il):
					if y < H: img.set_pixel(ix, y, Color(0.7, 0.9, 1.0, 0.8))
		3:
			for i in 50:
				var fx = rng.randi_range(0, W - 1); var fy := rng.randi_range(H - 50, H - 1)
				img.set_pixel(fx, fy, Color(1.0, 0.5, 0.15))
		4:
			for i in 20:
				var cx = rng.randi_range(0, W - 1); var cy := rng.randi_range(20, H - 20)
				for dy in 4:
					if cy + dy < H: img.set_pixel(cx, cy + dy, Color(0.7, 0.4, 1.0))
		5:
			for i in 40:
				var bx2 = rng.randi_range(0, W - 1); var by2 := rng.randi_range(wall_h - 20, H - 1)
				img.set_pixel(bx2, by2, Color(0.3, 0.6, 0.2))
		6:
			for i in 6:
				var wx = rng.randi_range(20, W - 30); var wy := rng.randi_range(20, 80)
				for dx in 8:
					for dy in 14:
						if wx + dx < W and wy + dy < H: img.set_pixel(wx + dx, wy + dy, Color(0.6, 0.75, 1.0, 0.7))
		7:
			for i in 10:
				var gx2 = rng.randi_range(10, W - 10)
				for y in range(0, wall_h): img.set_pixel(gx2, y, Color(1.0, 0.9, 0.5))
		8:
			for i in 80:
				var tx2 = rng.randi_range(0, W - 1); var ty2 := rng.randi_range(0, H - 1)
				img.set_pixel(tx2, ty2, Color(0.9, 0.5, 1.0))
		9:
			for i in 30:
				var rx2 = rng.randi_range(0, W - 1); var ry2 := rng.randi_range(0, H - 1)
				img.set_pixel(rx2, ry2, Color(1.0, 0.2, 0.3))
	_game._draw_biome_landmarks(img, b, rng)
	for y in H:
		for x in W:
			var d2 = Vector2(x - W / 2.0, y - H / 2.0).length() / (W * 0.55)
			if d2 > 0.7:
				var k = clampf((d2 - 0.7) / 0.6, 0.0, 1.0) * 0.55
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color.BLACK, k))
	return ImageTexture.create_from_image(img)
func _cave_rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(maxi(0, y), mini(img.get_height(), y + h)):
		for px in range(maxi(0, x), mini(img.get_width(), x + w)):
			img.set_pixel(px, py, color)

func _draw_biome_landmarks(img: Image, biome_id: int, rng: RandomNumberGenerator) -> void:
	# Крупные силуэты по краям кадра дают биомам разные архитектурные подписи,
	# но оставляют центральную область свободной для героя и врагов.
	var stone = Color(0.045, 0.055, 0.09)
	var edge = Color(0.16, 0.19, 0.29)
	match biome_id:
		0: # Катакомбы — колонны и костяные арки.
			for x in [18, 252]:
				_game._cave_rect(img, x, 20, 9, 98, stone)
				_game._cave_rect(img, x - 3, 20, 15, 5, edge)
				for y in range(34, 112, 16): _game._cave_rect(img, x - 2, y, 13, 2, edge)
			_game._art_line(img, Vector2i(38, 92), Vector2i(52, 80), Color("777b88"), 1)
			_game._art_line(img, Vector2i(52, 80), Vector2i(64, 92), Color("777b88"), 1)
		1: # Грибные гроты — шляпки грибов по краям.
			for x in [22, 254]:
				_game._art_line(img, Vector2i(x + 5, 112), Vector2i(x + 5, 75), Color("496b4f"), 2)
				_game._art_line(img, Vector2i(x - 5, 80), Vector2i(x + 15, 80), Color("789b63"), 4)
				_game._art_circle(img, x + 5, 76, 11, Color("426c54"))
				for dot in range(3): _game._art_circle(img, x - 1 + dot * 6, 76, 1, Color("c5dc91"))
		2: # Лёд — длинные сталактиты и кристаллы.
			for x in [28, 72, 226, 264]:
				_game._art_line(img, Vector2i(x, 8), Vector2i(x + 4, 34 + rng.randi_range(0, 18)), Color("8abdd9"), 2)
				_game._art_line(img, Vector2i(x + 4, 34), Vector2i(x + 9, 51), Color("d9f6ff"), 1)
			_game._art_line(img, Vector2i(24, 120), Vector2i(38, 92), Color("7fc7ef"), 2)
		3: # Кузня — печи и зубчатые балки.
			for x in [16, 252]:
				_game._cave_rect(img, x, 58, 15, 60, Color("21120f"))
				_game._cave_rect(img, x + 3, 72, 9, 35, Color("7a3217"))
				_game._cave_rect(img, x + 5, 83, 5, 17, Color("ff7a28"))
				_game._art_line(img, Vector2i(x - 2, 58), Vector2i(x + 7, 42), Color("76513c"), 3)
			for k in range(12): _game._art_circle(img, rng.randi_range(8, 280), rng.randi_range(110, 150), 1, Color("ff8735"))
		4: # Кристальные шахты — большие грани в стенах.
			for x in [24, 252]:
				_game._art_line(img, Vector2i(x, 112), Vector2i(x + 7, 62), Color("8c68ce"), 3)
				_game._art_line(img, Vector2i(x + 7, 62), Vector2i(x + 15, 112), Color("b49aff"), 2)
				_game._art_line(img, Vector2i(x + 7, 62), Vector2i(x + 7, 112), Color("d8caff"), 1)
		5: # Болото — камыши, вода и светящиеся болотные огни.
			for x in [17, 36, 248, 269]:
				_game._art_line(img, Vector2i(x, 135), Vector2i(x + rng.randi_range(-5, 5), 74), Color("59784a"), 1)
				_game._art_line(img, Vector2i(x, 105), Vector2i(x + 9, 89), Color("9bb16a"), 1)
			for k in range(8): _game._art_circle(img, rng.randi_range(12, 276), rng.randi_range(105, 150), 2, Color("8dcf73", 0.65))
		6: # Небесная крепость — узкие витражные окна.
			for x in [22, 54, 232, 264]:
				_game._cave_rect(img, x, 28, 9, 62, Color("171c35"))
				_game._art_line(img, Vector2i(x, 43), Vector2i(x + 4, 25), Color("a9c5ee"), 1)
				_game._art_line(img, Vector2i(x + 8, 43), Vector2i(x + 4, 25), Color("a9c5ee"), 1)
				_game._art_line(img, Vector2i(x + 4, 26), Vector2i(x + 4, 88), Color("6c84bd"), 1)
		7: # Обитель богов — золотые колонны и нимбы.
			for x in [24, 250]:
				_game._cave_rect(img, x, 14, 7, 104, Color("5d4726"))
				_game._cave_rect(img, x - 4, 14, 15, 4, Color("b18c4c"))
				_game._art_circle(img, x + 3, 32, 13, Color("d8bc70", 0.55), 2)
		8: # Разлом времени — циферблаты и сломанные стрелки.
			for x in [28, 258]:
				_game._art_circle(img, x, 56, 21, Color("8555b7"), 2)
				_game._art_line(img, Vector2i(x, 56), Vector2i(x + 13, 42), Color("dec2ff"), 2)
				_game._art_line(img, Vector2i(x, 56), Vector2i(x - 4, 39), Color("b28bdc"), 1)
				for k in range(8):
					var ang = TAU * float(k) / 8.0
					_game._art_circle(img, x + int(cos(ang) * 16.0), 56 + int(sin(ang) * 16.0), 1, Color("d7b6ff"))
		9: # Трон бездны — силуэт короны/трона.
			_game._art_rect(img, 118, 54, 52, 66, Color("100a16"))
			_game._art_line(img, Vector2i(118, 57), Vector2i(126, 28), Color("8c3049"), 3)
			_game._art_line(img, Vector2i(126, 28), Vector2i(144, 48), Color("a7465f"), 3)
			_game._art_line(img, Vector2i(144, 48), Vector2i(162, 28), Color("a7465f"), 3)
			_game._art_line(img, Vector2i(162, 28), Vector2i(170, 57), Color("8c3049"), 3)

func warm_light(img: Image, tp: Vector2i) -> void:
	var W = img.get_width(); var H := img.get_height()
	for y in range(maxi(0, tp.y - 30), mini(H, tp.y + 30)):
		for x in range(maxi(0, tp.x - 30), mini(W, tp.x + 30)):
			var d = Vector2(x - tp.x, y - tp.y).length()
			if d < 28.0:
				var a = 1.0 - d / 28.0
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.9, 0.5, 0.15), a * 0.4))
# ПУНКТ 9: Атмосфера арены — параллакс, виньетка, частицы, линия пола, тени, темы зон
func _make_radial_texture(size_px: int, inner: Color, outer: Color) -> ImageTexture:
	var img = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var c = size_px / 2.0
	for y in size_px:
		for x in size_px:
			var d = Vector2(x - c, y - c).length() / c
			img.set_pixel(x, y, inner.lerp(outer, clampf(d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
func _make_fog_texture(w: int, h: int, tint: Color, seed_val: int) -> ImageTexture:
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in h:
		for x in w:
			var v = rng.randf()
			var a = 0.0
			if v > 0.80: a = (v - 0.80) * 2.0
			img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, a * 0.30))
	return ImageTexture.create_from_image(img)
func _build_battle_atmosphere() -> void:
	var b: Dictionary = _game.biome()
	# Убрана крупная случайная пиксельная дымка: она создавала шахматный шум
	# поверх стен и пола. Глубину сохраняют оригинальный арт, виньетка и пыль.
	# виньетка: радиальное затемнение по краям экрана
	var vig = TextureRect.new()
	vig.texture = _game._make_radial_texture(256, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.32))
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.size = Vector2(_game.VW, _game.VH)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.add_to_group("battle_scene_backdrop")
	_game.add_child(vig)
	# V85: живой эмбиент боя — пепел/пылинки и туман у пола (под врагами и интерфейсом).
	var amb = _game._architecture_modules.get("ambient_fx")
	if amb != null:
		var amb_holder := Node2D.new()
		amb_holder.name = "BattleAmbientHolder"
		amb_holder.add_to_group("battle_scene_backdrop")
		_game.add_child(amb_holder)
		amb_holder.set_meta("fx_biome", int(_game.biome_index()))
		amb.decorate_battle(amb_holder)
	# тема зоны: лёгкая цветовая вуаль цвета биома
	_game.zone_tint = ColorRect.new()
	_game.zone_tint.add_to_group("battle_scene_backdrop")
	_game.zone_tint.size = Vector2(_game.VW, _game.VH)
	_game.zone_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.add_child(_game.zone_tint)
	# Убрана отдельная светящаяся линия стыка: переход арены в руку создаётся только тёмным градиентом.
	_game.floor_line = null
	# частицы пыли/искр, витающие в воздухе арены
	var rng = RandomNumberGenerator.new()
	rng.seed = 555 + _game.biome_index()
	for i in 18:
		var pt = Polygon2D.new()
		pt.polygon = _game.circle(2.2)
		pt.position = Vector2(rng.randf_range(0, _game.VW), rng.randf_range(_game.VH - 380.0, _game.VH - 140.0))
		var col: Color = b["glow"]
		pt.color = Color(col.r, col.g, col.b, 0.5)
		pt.add_to_group("battle_scene_backdrop")
		_game.add_child(pt)
		_game.dust_particles.append({"node": pt, "base": pt.position, "spd": rng.randf_range(8.0, 22.0), "sway": rng.randf_range(0.5, 1.5), "off": rng.randf_range(0, 260.0)})
	_game._refresh_zone_theme()
func _refresh_zone_theme() -> void:
	var b: Dictionary = _game.biome()
	if _game.zone_tint and is_instance_valid(_game.zone_tint):
		_game.zone_tint.color = Color(b["wall"].r, b["wall"].g, b["wall"].b, 0.065)
	# Не рисуем контрастную линию пола: она создавала шов между фоном и рукой.
func pixel_texture(map: Array, colors: Dictionary) -> ImageTexture:
	var h = map.size()
	var w = (map[0] as String).length()
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: String = map[y]
		for x in w:
			if colors.has(row[x]): img.set_pixel(x, y, colors[row[x]])
	return ImageTexture.create_from_image(img)

func _current_biome_scene_texture() -> Texture2D:
	var biome_index = clampi(int((maxi(1, _game.floor_num) - 1) / _game.FLOORS_PER_BIOME), 0, _game.BIOME_BATTLE_ART_PATHS.size() - 1)
	var art = _game._load_pixel_png(str(_game.BIOME_BATTLE_ART_PATHS[biome_index]))
	return art if art != null else _game.EVENT_RUINS_ART

func _art_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), col)

func _art_circle(img: Image, cx: int, cy: int, radius: int, col: Color, inner_radius: int = -1) -> void:
	for py in range(maxi(0, cy - radius), mini(img.get_height(), cy + radius + 1)):
		for px in range(maxi(0, cx - radius), mini(img.get_width(), cx + radius + 1)):
			var d2 = (px - cx) * (px - cx) + (py - cy) * (py - cy)
			if d2 <= radius * radius and (inner_radius < 0 or d2 >= inner_radius * inner_radius): img.set_pixel(px, py, col)

func _art_line(img: Image, a: Vector2i, b: Vector2i, col: Color, thickness: int = 1) -> void:
	var steps = maxi(abs(b.x - a.x), abs(b.y - a.y))
	if steps <= 0:
		_game._art_circle(img, a.x, a.y, thickness, col)
		return
	for step in range(steps + 1):
		var px = roundi(lerpf(float(a.x), float(b.x), float(step) / float(steps)))
		var py = roundi(lerpf(float(a.y), float(b.y), float(step) / float(steps)))
		_game._art_circle(img, px, py, thickness, col)

func make_game_icon_art(display_name: String, category: String, tint: Color, variant: String = "") -> Texture2D:
	# Reuse the supplied art everywhere the HUD, map, shop, inventory or event UI asks for these symbols.
	if variant == "coin":
		return _game.CUSTOM_COIN_ART
	if variant == "heart":
		return _game.CUSTOM_HP_ART
	var key = category + ":" + display_name + ":" + variant + ":" + tint.to_html(true)
	if _game.visual_texture_cache.has(key): return _game.visual_texture_cache[key]
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var seed_value = absi(hash(display_name + variant))
	var light = tint.lightened(0.35)
	var dark = tint.darkened(0.48)
	_game._art_circle(img, 32, 32, 29, Color(tint.r, tint.g, tint.b, 0.13))
	_game._art_circle(img, 32, 32, 25, dark)
	_game._art_circle(img, 32, 32, 22, Color("191925"))
	match category:
		"equipment":
			if variant == "weapon":
				# A weapon's silhouette depends on its actual name: axe, staff, scythe, spear or blade.
				if display_name.to_lower().contains("топор"):
					_game._art_line(img, Vector2i(31, 12), Vector2i(31, 53), Color("9a7046"), 2)
					_game._art_rect(img, 16, 10, 20, 15, light)
					_game._art_rect(img, 16, 10, 6, 11, tint)
				elif display_name.to_lower().contains("посох"):
					_game._art_line(img, Vector2i(30, 15), Vector2i(35, 54), Color("b88a50"), 2)
					_game._art_circle(img, 28, 13, 9, tint)
					_game._art_circle(img, 28, 13, 5, light)
				elif display_name.to_lower().contains("коса"):
					_game._art_line(img, Vector2i(22, 52), Vector2i(44, 12), Color("b88a50"), 2)
					_game._art_line(img, Vector2i(44, 12), Vector2i(55, 9), light, 3)
					_game._art_line(img, Vector2i(44, 12), Vector2i(35, 5), light, 2)
				else:
					_game._art_line(img, Vector2i(19, 48), Vector2i(45, 13), light, 2)
					_game._art_line(img, Vector2i(14, 43), Vector2i(24, 51), Color("d9b16b"), 2)
					_game._art_line(img, Vector2i(15, 54), Vector2i(30, 39), Color("b88a50"), 2)
			elif variant == "armor":
				_game._art_rect(img, 20, 15, 24, 7, light)
				_game._art_rect(img, 15, 22, 34, 23, tint)
				_game._art_rect(img, 20, 45, 8, 8, dark)
				_game._art_rect(img, 36, 45, 8, 8, dark)
				_game._art_rect(img, 29, 26, 6, 15, light)
			elif variant == "amulet":
				_game._art_line(img, Vector2i(18, 12), Vector2i(32, 31), light, 1)
				_game._art_line(img, Vector2i(46, 12), Vector2i(32, 31), light, 1)
				_game._art_circle(img, 32, 39, 12, tint)
				_game._art_circle(img, 32, 39, 7, light)
				_game._art_circle(img, 32, 39, 3, Color("fff0b0"))
			elif variant == "ring":
				_game._art_circle(img, 32, 36, 17, Color("d4b56d"), 11)
				_game._art_circle(img, 32, 18, 8, tint)
				_game._art_circle(img, 32, 18, 4, light)
			else:
				# glowing elemental rune: fire, frost and blood each uses its own tint
				_game._art_line(img, Vector2i(32, 8), Vector2i(51, 24), light, 2)
				_game._art_line(img, Vector2i(51, 24), Vector2i(43, 49), tint, 2)
				_game._art_line(img, Vector2i(43, 49), Vector2i(20, 49), light, 2)
				_game._art_line(img, Vector2i(20, 49), Vector2i(13, 24), tint, 2)
				_game._art_line(img, Vector2i(13, 24), Vector2i(32, 8), light, 2)
				_game._art_circle(img, 32, 30, 9, tint)
				_game._art_circle(img, 32, 30, 4, light)
		"potion":
			_game._art_rect(img, 26, 8, 12, 8, light)
			_game._art_rect(img, 22, 16, 20, 5, Color("9b875f"))
			_game._art_rect(img, 18, 21, 28, 31, Color("c4d7df"))
			_game._art_rect(img, 20, 33, 24, 17, tint)
			_game._art_rect(img, 24, 24, 5, 7, Color(1, 1, 1, 0.65))
			_game._art_rect(img, 18, 52, 28, 4, light)
		"relic":
			var lname = display_name.to_lower()
			if lname.contains("око"):
				_game._art_circle(img, 32, 32, 20, light)
				_game._art_circle(img, 32, 32, 15, Color("eee8d8"))
				_game._art_circle(img, 32, 32, 9, tint)
				_game._art_circle(img, 32, 32, 4, Color("17121e"))
			elif lname.contains("грааль") or lname.contains("чаша"):
				_game._art_rect(img, 18, 15, 28, 5, light)
				_game._art_rect(img, 20, 20, 24, 18, Color("c5a66a"))
				_game._art_rect(img, 22, 38, 20, 4, light)
				_game._art_rect(img, 29, 42, 6, 8, Color("c5a66a"))
				_game._art_rect(img, 22, 50, 20, 4, light)
			elif lname.contains("пепел") or lname.contains("феникс"):
				_game._art_circle(img, 31, 39, 13, Color("df5b23"))
				_game._art_line(img, Vector2i(31, 49), Vector2i(22, 20), Color("ffbd48"), 4)
				_game._art_line(img, Vector2i(31, 49), Vector2i(43, 17), Color("ff7628"), 4)
				_game._art_circle(img, 31, 17, 7, Color("ffdf75"))
			elif lname.contains("меч") or lname.contains("экскалибур"):
				_game._art_line(img, Vector2i(18, 48), Vector2i(46, 15), light, 3)
				_game._art_line(img, Vector2i(14, 43), Vector2i(25, 54), Color("d9b16b"), 3)
				_game._art_line(img, Vector2i(20, 57), Vector2i(31, 46), Color("b88a50"), 2)
			elif lname.contains("серд"):
				_game._art_circle(img, 24, 27, 11, tint)
				_game._art_circle(img, 40, 27, 11, tint)
				_game._art_line(img, Vector2i(15, 30), Vector2i(32, 52), light, 3)
				_game._art_line(img, Vector2i(49, 30), Vector2i(32, 52), tint, 3)
			elif lname.contains("корон") or lname.contains("венец"):
				_game._art_line(img, Vector2i(13, 42), Vector2i(18, 18), light, 3)
				_game._art_line(img, Vector2i(18, 18), Vector2i(29, 34), tint, 3)
				_game._art_line(img, Vector2i(29, 34), Vector2i(43, 15), light, 3)
				_game._art_line(img, Vector2i(43, 15), Vector2i(51, 42), tint, 3)
				_game._art_rect(img, 13, 43, 38, 7, light)
			elif lname.contains("книг") or lname.contains("фолиант"):
				_game._art_rect(img, 14, 14, 36, 38, Color("6b3e2c"))
				_game._art_rect(img, 19, 17, 26, 32, Color("e2d1a2"))
				_game._art_line(img, Vector2i(32, 17), Vector2i(32, 48), tint, 2)
			elif lname.contains("монет") or lname.contains("кольц"):
				_game._art_circle(img, 32, 32, 19, Color("c9a347"))
				_game._art_circle(img, 32, 32, 13, tint, 3)
				_game._art_circle(img, 32, 32, 4, light)
			elif lname.contains("зерк"):
				_game._art_rect(img, 20, 10, 24, 44, Color("b18bd0"))
				_game._art_rect(img, 24, 14, 16, 36, Color("ccecff"))
				_game._art_line(img, Vector2i(25, 42), Vector2i(38, 22), Color("ffffff"), 3)
			else:
				_game._art_rect(img, 19, 17, 26, 30, tint)
				_game._art_rect(img, 24, 11, 16, 6, light)
				_game._art_line(img, Vector2i(20, 43), Vector2i(44, 22), light, 2)
		"achievement":
			var emblem_name := display_name.to_lower()
			if emblem_name.contains("check"):
				_game._art_line(img, Vector2i(12, 34), Vector2i(25, 47), light, 5)
				_game._art_line(img, Vector2i(25, 47), Vector2i(53, 14), light, 5)
				_game._art_line(img, Vector2i(11, 34), Vector2i(25, 48), tint, 2)
			elif emblem_name.contains("trash"):
				_game._art_rect(img, 17, 18, 30, 36, Color("70485b"))
				_game._art_rect(img, 20, 22, 24, 28, Color("b56f83"))
				_game._art_rect(img, 14, 14, 36, 5, light)
				_game._art_rect(img, 24, 9, 16, 5, tint)
				_game._art_line(img, Vector2i(26, 27), Vector2i(26, 44), dark, 3)
				_game._art_line(img, Vector2i(38, 27), Vector2i(38, 44), dark, 3)
			elif emblem_name.contains("sword") or emblem_name.contains("blade"):
				_game._art_line(img, Vector2i(16, 49), Vector2i(47, 12), light, 4)
				_game._art_line(img, Vector2i(11, 42), Vector2i(25, 55), Color("d8b36a"), 3)
				_game._art_line(img, Vector2i(22, 57), Vector2i(32, 46), dark, 3)
				if emblem_name.contains("blood"):
					_game._art_circle(img, 47, 48, 7, Color("df526d"))
					_game._art_line(img, Vector2i(47, 51), Vector2i(47, 59), Color("df526d"), 3)
			elif emblem_name.contains("skull"):
				_game._art_circle(img, 32, 28, 17, Color("d7d0c4"))
				_game._art_rect(img, 20, 39, 24, 12, Color("c0b7ad"))
				_game._art_rect(img, 23, 27, 7, 7, dark)
				_game._art_rect(img, 35, 27, 7, 7, dark)
				_game._art_rect(img, 28, 39, 8, 8, dark)
				if emblem_name.contains("three") or emblem_name.contains("four") or emblem_name.contains("five"):
					_game._art_circle(img, 12, 49, 7, light)
					_game._art_circle(img, 52, 49, 7, light)
			elif emblem_name.contains("wallet") or emblem_name.contains("coin"):
				_game._art_rect(img, 13, 23, 38, 29, Color("865b36"))
				_game._art_rect(img, 16, 27, 32, 21, Color("b88643"))
				_game._art_rect(img, 36, 31, 16, 11, dark)
				_game._art_circle(img, 31, 38, 7, Color("f6d46f"))
			elif emblem_name.contains("chest") or emblem_name.contains("armory"):
				_game._art_rect(img, 11, 28, 42, 25, Color("80512c"))
				_game._art_rect(img, 14, 20, 36, 13, light)
				_game._art_rect(img, 27, 31, 10, 13, Color("f0c55e"))
				_game._art_line(img, Vector2i(13, 52), Vector2i(51, 52), dark, 3)
			elif emblem_name.contains("companion") or emblem_name.contains("figures"):
				_game._art_circle(img, 22, 23, 10, light)
				_game._art_circle(img, 42, 23, 10, tint)
				_game._art_rect(img, 13, 34, 18, 19, tint)
				_game._art_rect(img, 33, 34, 18, 19, light)
				if emblem_name.contains("three") or emblem_name.contains("five"):
					_game._art_circle(img, 32, 14, 8, Color("f5e5bb"))
			elif emblem_name.contains("hammer"):
				_game._art_rect(img, 12, 13, 29, 13, light)
				_game._art_rect(img, 18, 23, 18, 7, tint)
				_game._art_line(img, Vector2i(29, 29), Vector2i(42, 54), Color("a8794b"), 5)
			elif emblem_name.contains("shield") or emblem_name.contains("armor") or emblem_name.contains("helmet"):
				_game._art_line(img, Vector2i(14, 16), Vector2i(50, 16), light, 4)
				_game._art_line(img, Vector2i(14, 16), Vector2i(18, 43), tint, 4)
				_game._art_line(img, Vector2i(50, 16), Vector2i(46, 43), tint, 4)
				_game._art_line(img, Vector2i(18, 43), Vector2i(32, 56), light, 4)
				_game._art_line(img, Vector2i(46, 43), Vector2i(32, 56), tint, 4)
			elif emblem_name.contains("heart"):
				_game._art_circle(img, 23, 25, 12, tint)
				_game._art_circle(img, 41, 25, 12, tint)
				_game._art_line(img, Vector2i(12, 28), Vector2i(32, 55), light, 4)
				_game._art_line(img, Vector2i(52, 28), Vector2i(32, 55), light, 4)
			elif emblem_name.contains("lantern"):
				_game._art_line(img, Vector2i(23, 10), Vector2i(41, 10), light, 3)
				_game._art_line(img, Vector2i(25, 12), Vector2i(25, 18), tint, 2)
				_game._art_line(img, Vector2i(39, 12), Vector2i(39, 18), tint, 2)
				_game._art_rect(img, 18, 18, 28, 35, dark)
				_game._art_rect(img, 23, 23, 18, 24, Color("e4a948"))
				_game._art_line(img, Vector2i(32, 27), Vector2i(32, 44), Color("fff0a1"), 3)
			elif emblem_name.contains("crown") or emblem_name.contains("tower"):
				_game._art_line(img, Vector2i(12, 42), Vector2i(17, 18), light, 3)
				_game._art_line(img, Vector2i(17, 18), Vector2i(29, 33), tint, 3)
				_game._art_line(img, Vector2i(29, 33), Vector2i(44, 15), light, 3)
				_game._art_line(img, Vector2i(44, 15), Vector2i(52, 42), tint, 3)
				_game._art_rect(img, 12, 43, 40, 8, light)
				if emblem_name.contains("tower"):
					_game._art_rect(img, 23, 12, 18, 43, tint)
					_game._art_rect(img, 27, 21, 4, 6, light)
					_game._art_rect(img, 34, 21, 4, 6, light)
			elif emblem_name.contains("eye") or emblem_name.contains("abyss"):
				_game._art_circle(img, 32, 32, 21, light)
				_game._art_circle(img, 32, 32, 14, Color("e9e2ef"))
				_game._art_circle(img, 32, 32, 9, tint)
				_game._art_circle(img, 32, 32, 4, dark)
			elif emblem_name.contains("book") or emblem_name.contains("scroll") or emblem_name.contains("codex"):
				_game._art_rect(img, 13, 15, 38, 38, Color("724d39"))
				_game._art_rect(img, 18, 18, 28, 31, Color("ddc994"))
				_game._art_line(img, Vector2i(32, 18), Vector2i(32, 49), tint, 2)
				_game._art_line(img, Vector2i(22, 26), Vector2i(28, 26), dark, 1)
				_game._art_line(img, Vector2i(36, 26), Vector2i(42, 26), dark, 1)
			elif emblem_name.contains("card"):
				_game._art_rect(img, 12, 17, 25, 34, Color("d8d1c8"))
				_game._art_rect(img, 21, 13, 29, 38, light)
				_game._art_rect(img, 25, 19, 21, 25, tint)
				_game._art_circle(img, 35, 30, 7, Color("fff0b0"))
			elif emblem_name.contains("tree") or emblem_name.contains("sprout"):
				_game._art_line(img, Vector2i(32, 28), Vector2i(32, 55), Color("8b6846"), 4)
				_game._art_circle(img, 23, 24, 12, Color("4b9b67"))
				_game._art_circle(img, 41, 24, 12, light)
				_game._art_circle(img, 32, 13, 10, tint)
			elif emblem_name.contains("lightning") or emblem_name.contains("sun") or emblem_name.contains("true_light"):
				_game._art_line(img, Vector2i(37, 5), Vector2i(24, 30), light, 4)
				_game._art_line(img, Vector2i(24, 30), Vector2i(37, 30), tint, 3)
				_game._art_line(img, Vector2i(37, 30), Vector2i(22, 58), light, 4)
				_game._art_circle(img, 45, 16, 5, Color("fff2a1"))
			elif emblem_name.contains("ladder") or emblem_name.contains("mountain"):
				_game._art_line(img, Vector2i(19, 9), Vector2i(19, 55), light, 3)
				_game._art_line(img, Vector2i(45, 9), Vector2i(45, 55), tint, 3)
				for step_i in range(5):
					_game._art_line(img, Vector2i(19, 15 + step_i * 8), Vector2i(45, 15 + step_i * 8), light, 2)
			else:
				_game._art_circle(img, 32, 32, 16, light)
				_game._art_line(img, Vector2i(15, 32), Vector2i(49, 32), tint, 3)
				_game._art_line(img, Vector2i(32, 15), Vector2i(32, 49), tint, 3)
			for glint_i in range(3):
				var glint_x := 7 + int((seed_value >> (glint_i * 5)) % 50)
				var glint_y := 7 + int((seed_value >> (glint_i * 6 + 2)) % 50)
				_game._art_rect(img, glint_x, glint_y, 2, 2, Color(1.0, 0.92, 0.72, 0.86))
		"race":
			# silhouette portrait with lineage-specific ears/horns and a distinct crown accent
			_game._art_circle(img, 32, 27, 15, light)
			_game._art_rect(img, 18, 39, 28, 18, tint)
			_game._art_rect(img, 23, 27, 4, 4, Color("201925"))
			_game._art_rect(img, 37, 27, 4, 4, Color("201925"))
			_game._art_rect(img, 27, 35, 10, 2, dark)
			var race_l = display_name.to_lower()
			if race_l.contains("эльф") or race_l.contains("дроу") or race_l.contains("фея"):
				_game._art_line(img, Vector2i(18, 22), Vector2i(5, 8), light, 3)
				_game._art_line(img, Vector2i(46, 22), Vector2i(59, 8), light, 3)
			elif race_l.contains("орк") or race_l.contains("гоблин") or race_l.contains("огр") or race_l.contains("тролл"):
				_game._art_line(img, Vector2i(22, 17), Vector2i(18, 5), Color("e9d9ad"), 2)
				_game._art_line(img, Vector2i(42, 17), Vector2i(46, 5), Color("e9d9ad"), 2)
				_game._art_line(img, Vector2i(22, 37), Vector2i(25, 43), Color("f4e3bf"), 2)
				_game._art_line(img, Vector2i(42, 37), Vector2i(39, 43), Color("f4e3bf"), 2)
			elif race_l.contains("дракон") or race_l.contains("драко") or race_l.contains("виверн") or race_l.contains("феникс"):
				_game._art_line(img, Vector2i(22, 17), Vector2i(14, 4), light, 3)
				_game._art_line(img, Vector2i(42, 17), Vector2i(50, 4), light, 3)
				_game._art_line(img, Vector2i(17, 44), Vector2i(8, 55), tint, 3)
				_game._art_line(img, Vector2i(47, 44), Vector2i(56, 55), tint, 3)
				_game._art_line(img, Vector2i(23, 47), Vector2i(32, 54), light, 2)
				_game._art_line(img, Vector2i(41, 47), Vector2i(32, 54), light, 2)
			elif race_l.contains("гарпи") or race_l.contains("грифон"):
				# Птичье наследие: расправленные пиксельные крылья и клюв.
				_game._art_line(img, Vector2i(18, 30), Vector2i(3, 18), light, 3)
				_game._art_line(img, Vector2i(3, 18), Vector2i(8, 38), light, 2)
				_game._art_line(img, Vector2i(46, 30), Vector2i(61, 18), light, 3)
				_game._art_line(img, Vector2i(61, 18), Vector2i(56, 38), light, 2)
				_game._art_line(img, Vector2i(29, 29), Vector2i(35, 29), Color("f0c66a"), 2)
			elif race_l.contains("нагр") or race_l.contains("лам") or race_l.contains("ящер") or race_l.contains("змее"):
				# Змеиное тело вместо человеческого торса.
				_game._art_rect(img, 22, 40, 20, 7, tint)
				_game._art_line(img, Vector2i(32, 43), Vector2i(42, 51), light, 4)
				_game._art_line(img, Vector2i(42, 51), Vector2i(25, 58), tint, 4)
				_game._art_rect(img, 25, 25, 14, 3, Color("c4e6a0"))
			elif race_l.contains("минотавр") or race_l.contains("бык"):
				_game._art_line(img, Vector2i(20, 20), Vector2i(8, 8), light, 3)
				_game._art_line(img, Vector2i(44, 20), Vector2i(56, 8), light, 3)
				_game._art_line(img, Vector2i(22, 36), Vector2i(27, 44), Color("efe0c4"), 3)
				_game._art_line(img, Vector2i(42, 36), Vector2i(37, 44), Color("efe0c4"), 3)
			elif race_l.contains("голем") or race_l.contains("титан") or race_l.contains("камен"):
				_game._art_rect(img, 14, 16, 36, 34, dark)
				_game._art_rect(img, 20, 22, 24, 21, tint)
				_game._art_rect(img, 24, 27, 5, 5, light)
				_game._art_rect(img, 36, 27, 5, 5, light)
				_game._art_line(img, Vector2i(19, 50), Vector2i(45, 50), Color("8b91a8"), 2)
			elif race_l.contains("вамп") or race_l.contains("кров") or race_l.contains("упыр"):
				_game._art_line(img, Vector2i(23, 35), Vector2i(27, 44), Color("fff0e3"), 2)
				_game._art_line(img, Vector2i(41, 35), Vector2i(37, 44), Color("fff0e3"), 2)
				_game._art_rect(img, 24, 48, 16, 5, Color("8c263e"))
			else:
				_game._art_line(img, Vector2i(25, 14), Vector2i(22, 3), light, 2)
				_game._art_line(img, Vector2i(39, 14), Vector2i(42, 3), light, 2)
		"enemy":
			var enemy_name_l = display_name.to_lower()
			if enemy_name_l.contains("око бездны"):
				# Глаз, подвешенный в костяной оправе.
				_game._art_circle(img, 32, 31, 25, dark, 3)
				_game._art_circle(img, 32, 31, 19, Color("b5b0d1"))
				_game._art_line(img, Vector2i(10, 31), Vector2i(32, 18), light, 2)
				_game._art_line(img, Vector2i(32, 18), Vector2i(54, 31), light, 2)
				_game._art_line(img, Vector2i(54, 31), Vector2i(32, 44), light, 2)
				_game._art_line(img, Vector2i(32, 44), Vector2i(10, 31), light, 2)
				_game._art_circle(img, 32, 31, 10, tint)
				_game._art_circle(img, 32, 31, 5, Color("ffdf9a"))
			elif enemy_name_l.contains("ядовитая жаба"):
				# Пухлая ядовитая жаба с кислотными мешками за щеками.
				_game._art_circle(img, 32, 37, 21, Color("28543b"))
				_game._art_circle(img, 19, 25, 10, Color("91b94b"))
				_game._art_circle(img, 45, 25, 10, Color("91b94b"))
				_game._art_circle(img, 19, 25, 5, Color("e6f4a1"))
				_game._art_circle(img, 45, 25, 5, Color("e6f4a1"))
				_game._art_circle(img, 19, 25, 2, dark)
				_game._art_circle(img, 45, 25, 2, dark)
				_game._art_line(img, Vector2i(23, 45), Vector2i(32, 52), Color("a9d85d"), 2)
				_game._art_line(img, Vector2i(32, 52), Vector2i(41, 45), Color("a9d85d"), 2)
				_game._art_circle(img, 9, 40, 4, Color("c0ed5c"))
				_game._art_circle(img, 55, 40, 4, Color("c0ed5c"))
			elif enemy_name_l.contains("болотная жаба"):
				# Панцирная жаба болота с мхом и широкими перепончатыми лапами.
				_game._art_circle(img, 32, 35, 20, Color("315345"))
				_game._art_rect(img, 13, 30, 38, 21, tint)
				_game._art_line(img, Vector2i(15, 33), Vector2i(21, 17), light, 3)
				_game._art_line(img, Vector2i(21, 17), Vector2i(30, 29), light, 3)
				_game._art_line(img, Vector2i(30, 29), Vector2i(40, 16), light, 3)
				_game._art_line(img, Vector2i(40, 16), Vector2i(49, 33), light, 3)
				_game._art_circle(img, 22, 24, 5, Color("d3e2a0"))
				_game._art_circle(img, 42, 24, 5, Color("d3e2a0"))
				_game._art_circle(img, 22, 24, 2, dark)
				_game._art_circle(img, 42, 24, 2, dark)
				_game._art_line(img, Vector2i(16, 48), Vector2i(5, 57), tint, 4)
				_game._art_line(img, Vector2i(48, 48), Vector2i(59, 57), tint, 4)
			elif enemy_name_l.contains("болотный утопленник"):
				# Высокий утопленник с водорослями и каплями воды, не похожий на жабу.
				_game._art_line(img, Vector2i(15, 18), Vector2i(8, 4), Color("6b9574"), 3)
				_game._art_line(img, Vector2i(49, 18), Vector2i(56, 4), Color("6b9574"), 3)
				_game._art_circle(img, 32, 24, 14, Color("355a50"))
				_game._art_rect(img, 20, 36, 24, 22, dark)
				_game._art_rect(img, 24, 27, 5, 4, Color("a8efb9"))
				_game._art_rect(img, 36, 27, 5, 4, Color("a8efb9"))
				_game._art_line(img, Vector2i(20, 39), Vector2i(6, 52), tint, 3)
				_game._art_line(img, Vector2i(44, 39), Vector2i(58, 52), tint, 3)
				_game._art_line(img, Vector2i(8, 59), Vector2i(56, 59), Color("78aaa0"), 2)
				_game._art_circle(img, 15, 11, 3, Color("9ce9d5"))
				_game._art_circle(img, 48, 8, 2, Color("9ce9d5"))
			elif enemy_name_l.contains("спорный призрак"):
				# Парящий призрачный силуэт с хвостом тумана и спорами.
				_game._art_circle(img, 32, 24, 15, Color("c3e3b2"))
				_game._art_circle(img, 32, 26, 10, tint)
				_game._art_rect(img, 23, 22, 5, 4, Color("f5ffd8"))
				_game._art_rect(img, 36, 22, 5, 4, Color("f5ffd8"))
				_game._art_line(img, Vector2i(18, 35), Vector2i(14, 53), light, 3)
				_game._art_line(img, Vector2i(14, 53), Vector2i(24, 46), tint, 2)
				_game._art_line(img, Vector2i(32, 37), Vector2i(32, 59), light, 3)
				_game._art_line(img, Vector2i(46, 35), Vector2i(50, 53), tint, 3)
				for spore_i in range(5):
					_game._art_circle(img, 7 + spore_i * 12, 8 + (spore_i % 2) * 7, 2, Color("d8f6a7"))
			elif enemy_name_l.contains("ледяной шаман"):
				_game._art_line(img, Vector2i(49, 10), Vector2i(49, 58), Color("9bc9ef"), 3)
				_game._art_line(img, Vector2i(49, 10), Vector2i(42, 18), light, 2)
				_game._art_line(img, Vector2i(49, 10), Vector2i(56, 18), light, 2)
				_game._art_rect(img, 16, 22, 31, 34, tint)
				_game._art_circle(img, 32, 19, 13, dark)
				_game._art_rect(img, 24, 17, 5, 3, Color("e9faff"))
				_game._art_rect(img, 36, 17, 5, 3, Color("e9faff"))
				_game._art_line(img, Vector2i(17, 31), Vector2i(8, 40), light, 2)
				_game._art_circle(img, 49, 8, 6, Color("c9f3ff"))
			elif enemy_name_l.contains("морозный волк"):
				_game._art_line(img, Vector2i(13, 31), Vector2i(24, 17), light, 3)
				_game._art_line(img, Vector2i(24, 17), Vector2i(39, 20), tint, 3)
				_game._art_line(img, Vector2i(39, 20), Vector2i(53, 12), light, 3)
				_game._art_line(img, Vector2i(53, 12), Vector2i(49, 29), tint, 3)
				_game._art_circle(img, 30, 36, 16, tint)
				_game._art_line(img, Vector2i(19, 25), Vector2i(13, 9), Color("c9f6ff"), 3)
				_game._art_line(img, Vector2i(37, 23), Vector2i(44, 7), Color("c9f6ff"), 3)
				_game._art_circle(img, 45, 29, 3, Color("fff3c4"))
				_game._art_line(img, Vector2i(20, 46), Vector2i(12, 58), dark, 3)
				_game._art_line(img, Vector2i(40, 46), Vector2i(48, 58), dark, 3)
			elif enemy_name_l.contains("кристальный паук"):
				_game._art_circle(img, 32, 34, 11, Color("563a83"))
				_game._art_circle(img, 32, 20, 7, Color("d5c6ff"))
				for leg_i in range(4):
					var leg_y = 20 + leg_i * 7
					_game._art_line(img, Vector2i(23, leg_y), Vector2i(5, leg_y - 10), light, 2)
					_game._art_line(img, Vector2i(41, leg_y), Vector2i(59, leg_y - 10), tint, 2)
				_game._art_line(img, Vector2i(32, 4), Vector2i(24, 17), Color("e6d9ff"), 2)
				_game._art_line(img, Vector2i(32, 4), Vector2i(40, 17), Color("e6d9ff"), 2)
			elif enemy_name_l.contains("шахтный паук"):
				_game._art_circle(img, 32, 36, 12, Color("3b2e2b"))
				_game._art_circle(img, 32, 23, 9, Color("9a6948"))
				for leg_i in range(4):
					_game._art_line(img, Vector2i(23, 29 + leg_i * 4), Vector2i(4, 17 + leg_i * 9), Color("bd8a58"), 2)
					_game._art_line(img, Vector2i(41, 29 + leg_i * 4), Vector2i(60, 17 + leg_i * 9), Color("bd8a58"), 2)
				_game._art_rect(img, 28, 19, 3, 3, Color("fff0ba"))
				_game._art_rect(img, 35, 19, 3, 3, Color("fff0ba"))
			elif enemy_name_l.contains("страж гранёных глубин"):
				_game._art_line(img, Vector2i(32, 2), Vector2i(12, 25), light, 4)
				_game._art_line(img, Vector2i(12, 25), Vector2i(32, 61), tint, 4)
				_game._art_line(img, Vector2i(32, 2), Vector2i(52, 25), Color("f2e7ff"), 4)
				_game._art_line(img, Vector2i(52, 25), Vector2i(32, 61), tint, 4)
				_game._art_line(img, Vector2i(12, 25), Vector2i(52, 25), light, 2)
				_game._art_circle(img, 32, 30, 7, Color("f7f0ff"))
			elif enemy_name_l.contains("небесный рыцарь"):
				_game._art_line(img, Vector2i(18, 29), Vector2i(4, 7), Color("e6e9f8"), 4)
				_game._art_line(img, Vector2i(4, 7), Vector2i(15, 48), tint, 3)
				_game._art_line(img, Vector2i(46, 29), Vector2i(60, 7), Color("e6e9f8"), 4)
				_game._art_line(img, Vector2i(60, 7), Vector2i(49, 48), tint, 3)
				_game._art_rect(img, 18, 17, 28, 39, dark)
				_game._art_rect(img, 22, 21, 20, 27, tint)
				_game._art_line(img, Vector2i(32, 9), Vector2i(32, 20), light, 2)
				_game._art_rect(img, 24, 30, 5, 4, Color("fff2ce"))
				_game._art_rect(img, 35, 30, 5, 4, Color("fff2ce"))
			elif enemy_name_l.contains("страж обители"):
				_game._art_rect(img, 18, 16, 28, 40, Color("87662d"))
				_game._art_rect(img, 22, 20, 20, 31, tint)
				_game._art_circle(img, 32, 14, 12, Color("f0d283"), 3)
				_game._art_rect(img, 25, 28, 5, 4, Color("fff5d5"))
				_game._art_rect(img, 36, 28, 5, 4, Color("fff5d5"))
				_game._art_rect(img, 5, 29, 10, 25, light)
				_game._art_rect(img, 49, 29, 10, 25, light)
			elif enemy_name_l.contains("жрица света"):
				_game._art_line(img, Vector2i(49, 12), Vector2i(49, 58), Color("e7d19a"), 2)
				_game._art_circle(img, 49, 9, 6, Color("fff0b0"))
				_game._art_line(img, Vector2i(18, 22), Vector2i(32, 9), Color("eee3cb"), 3)
				_game._art_line(img, Vector2i(32, 9), Vector2i(46, 22), Color("eee3cb"), 3)
				_game._art_circle(img, 32, 25, 12, Color("f2e6d2"))
				_game._art_rect(img, 24, 24, 5, 3, Color("51435d"))
				_game._art_rect(img, 36, 24, 5, 3, Color("51435d"))
				_game._art_rect(img, 18, 39, 28, 19, tint)
			elif enemy_name_l.contains("херувим"):
				_game._art_line(img, Vector2i(21, 29), Vector2i(5, 13), light, 4)
				_game._art_line(img, Vector2i(5, 13), Vector2i(10, 39), tint, 3)
				_game._art_line(img, Vector2i(43, 29), Vector2i(59, 13), light, 4)
				_game._art_line(img, Vector2i(59, 13), Vector2i(54, 39), tint, 3)
				_game._art_circle(img, 32, 24, 12, Color("ffe6bd"))
				_game._art_circle(img, 32, 7, 9, Color("f4d18c"), 2)
				_game._art_rect(img, 22, 37, 20, 17, tint)
			elif enemy_name_l.contains("ангел смерти"):
				_game._art_line(img, Vector2i(20, 27), Vector2i(3, 5), Color("adb4d0"), 4)
				_game._art_line(img, Vector2i(3, 5), Vector2i(14, 48), dark, 3)
				_game._art_line(img, Vector2i(44, 27), Vector2i(61, 5), Color("adb4d0"), 4)
				_game._art_line(img, Vector2i(61, 5), Vector2i(50, 48), dark, 3)
				_game._art_circle(img, 32, 24, 13, Color("d5d7e3"))
				_game._art_circle(img, 32, 24, 8, dark)
				_game._art_rect(img, 22, 22, 7, 4, Color("fcf4da"))
				_game._art_rect(img, 35, 22, 7, 4, Color("fcf4da"))
				_game._art_rect(img, 18, 40, 28, 16, tint)
			elif enemy_name_l.contains("эхо стража"):
				_game._art_rect(img, 18, 15, 28, 41, Color("65789b"))
				_game._art_rect(img, 23, 20, 18, 30, tint)
				_game._art_rect(img, 25, 27, 5, 4, Color("f4f6ff"))
				_game._art_rect(img, 35, 27, 5, 4, Color("f4f6ff"))
				_game._art_line(img, Vector2i(14, 23), Vector2i(4, 11), light, 3)
				_game._art_line(img, Vector2i(50, 23), Vector2i(60, 11), light, 3)
				_game._art_line(img, Vector2i(21, 51), Vector2i(13, 61), tint, 2)
				_game._art_line(img, Vector2i(43, 51), Vector2i(51, 61), tint, 2)
			elif enemy_name_l.contains("эхо бездны"):
				_game._art_circle(img, 32, 30, 22, Color("322047"))
				_game._art_circle(img, 32, 30, 16, Color("090610"))
				_game._art_rect(img, 21, 27, 7, 4, Color("ff4a77"))
				_game._art_rect(img, 36, 27, 7, 4, Color("ff4a77"))
				_game._art_line(img, Vector2i(16, 43), Vector2i(8, 59), tint, 3)
				_game._art_line(img, Vector2i(48, 43), Vector2i(56, 59), light, 3)
			elif enemy_name_l.contains("отражение"):
				_game._art_line(img, Vector2i(32, 3), Vector2i(8, 30), Color("e8eeff"), 2)
				_game._art_line(img, Vector2i(8, 30), Vector2i(32, 60), tint, 3)
				_game._art_line(img, Vector2i(32, 3), Vector2i(56, 30), Color("e8eeff"), 2)
				_game._art_line(img, Vector2i(56, 30), Vector2i(32, 60), light, 3)
				_game._art_rect(img, 23, 25, 6, 4, Color("ffffff"))
				_game._art_rect(img, 35, 25, 6, 4, Color("ffffff"))
			elif enemy_name_l.contains("тёмный страж"):
				_game._art_rect(img, 17, 16, 30, 42, Color("1a1628"))
				_game._art_rect(img, 21, 21, 22, 31, tint)
				_game._art_line(img, Vector2i(14, 23), Vector2i(5, 8), light, 4)
				_game._art_line(img, Vector2i(50, 23), Vector2i(59, 8), light, 4)
				_game._art_rect(img, 24, 27, 5, 4, Color("e94d6b"))
				_game._art_rect(img, 36, 27, 5, 4, Color("e94d6b"))
				_game._art_rect(img, 12, 39, 9, 17, dark)
				_game._art_rect(img, 43, 39, 9, 17, dark)
			elif enemy_name_l.contains("аватар бездны"):
				_game._art_circle(img, 32, 32, 25, Color("21112d"))
				_game._art_circle(img, 32, 30, 18, tint)
				_game._art_circle(img, 32, 30, 10, Color("06040d"))
				for tendril_i in range(6):
					var tendril_x = 7 + tendril_i * 10
					_game._art_line(img, Vector2i(32, 42), Vector2i(tendril_x, 60), light, 2)
				_game._art_rect(img, 23, 27, 7, 4, Color("ff456e"))
				_game._art_rect(img, 35, 27, 7, 4, Color("ff456e"))
			elif enemy_name_l.contains("смотритель катакомб"):
				# Костяной смотритель в старой мантии, с ключом-скипетром и костяной короной.
				_game._art_line(img, Vector2i(16, 20), Vector2i(9, 4), Color("c9c4b8"), 3)
				_game._art_line(img, Vector2i(48, 20), Vector2i(55, 4), Color("c9c4b8"), 3)
				_game._art_circle(img, 32, 25, 16, Color("d7d0bc"))
				_game._art_circle(img, 23, 24, 4, dark)
				_game._art_circle(img, 41, 24, 4, dark)
				_game._art_rect(img, 17, 40, 30, 18, tint)
				_game._art_line(img, Vector2i(11, 45), Vector2i(8, 8), Color("a88958"), 2)
				_game._art_circle(img, 8, 7, 5, Color("f0d48b"), 2)
				_game._art_line(img, Vector2i(20, 7), Vector2i(25, 13), light, 2)
				_game._art_line(img, Vector2i(25, 13), Vector2i(32, 5), light, 2)
				_game._art_line(img, Vector2i(32, 5), Vector2i(39, 13), light, 2)
				_game._art_line(img, Vector2i(39, 13), Vector2i(44, 7), light, 2)
			elif enemy_name_l.contains("кузненный идол"):
				# Босс кузни: монументальная наковальня, корона раскалённых шипов и руническое ядро.
				_game._art_rect(img, 9, 20, 46, 37, dark)
				_game._art_rect(img, 14, 17, 36, 34, tint)
				_game._art_rect(img, 18, 30, 28, 12, Color("ff6a25"))
				_game._art_rect(img, 25, 33, 14, 6, Color("fff0a0"))
				for spike in range(5):
					_game._art_line(img, Vector2i(12 + spike * 10, 20), Vector2i(8 + spike * 10, 4), light, 2)
				_game._art_line(img, Vector2i(15, 49), Vector2i(32, 58), Color("ff9b35"), 3)
				_game._art_line(img, Vector2i(49, 49), Vector2i(32, 58), Color("ff9b35"), 3)
			elif enemy_name_l.contains("древний спор"):
				# Босс грибных гротов: огромная многослойная шляпка и облако спор.
				_game._art_circle(img, 32, 27, 24, Color("4a7c58"))
				_game._art_circle(img, 32, 23, 18, tint)
				_game._art_circle(img, 17, 18, 7, light)
				_game._art_circle(img, 47, 18, 7, light)
				_game._art_rect(img, 18, 31, 28, 22, dark)
				_game._art_rect(img, 23, 36, 6, 5, Color("eff6c0"))
				_game._art_rect(img, 35, 36, 6, 5, Color("eff6c0"))
				for spore_i in range(9):
					_game._art_circle(img, 6 + (spore_i * 13) % 52, 5 + (spore_i * 7) % 16, 2, Color("d1f6a0"))
			elif enemy_name_l.contains("серафим-хранитель"):
				_game._art_line(img, Vector2i(20, 27), Vector2i(3, 5), Color("f4e3b4"), 4)
				_game._art_line(img, Vector2i(3, 5), Vector2i(12, 46), tint, 3)
				_game._art_line(img, Vector2i(44, 27), Vector2i(61, 5), Color("f4e3b4"), 4)
				_game._art_line(img, Vector2i(61, 5), Vector2i(52, 46), tint, 3)
				_game._art_circle(img, 32, 25, 17, Color("e7d9bb"))
				_game._art_circle(img, 32, 25, 11, dark)
				_game._art_rect(img, 22, 23, 7, 4, Color("fff7d4"))
				_game._art_rect(img, 35, 23, 7, 4, Color("fff7d4"))
				_game._art_circle(img, 32, 7, 13, Color("f2cf79"), 2)
				_game._art_line(img, Vector2i(32, 39), Vector2i(32, 61), light, 3)
			elif enemy_name_l.contains("владыка времени"):
				_game._art_circle(img, 32, 31, 25, Color("9b70d3"), 3)
				_game._art_circle(img, 32, 31, 17, dark, 2)
				_game._art_circle(img, 32, 31, 8, Color("f6d28a"))
				for clock_i in range(12):
					var clock_ang = TAU * float(clock_i) / 12.0
					_game._art_circle(img, 32 + int(cos(clock_ang) * 21.0), 31 + int(sin(clock_ang) * 21.0), 2, light)
				_game._art_line(img, Vector2i(32, 31), Vector2i(32, 10), Color("fff3c0"), 2)
				_game._art_line(img, Vector2i(32, 31), Vector2i(46, 39), Color("fff3c0"), 2)
			elif enemy_name_l.contains("служитель кузни"):
				# Закованный кузнечный служитель с наковальней-молотом и жаром в груди.
				_game._art_rect(img, 15, 15, 18, 36, dark)
				_game._art_rect(img, 18, 18, 22, 28, tint)
				_game._art_rect(img, 23, 24, 10, 9, Color("ff9b35"))
				_game._art_circle(img, 28, 28, 4, Color("fff0a0"))
				_game._art_line(img, Vector2i(15, 30), Vector2i(5, 45), light, 3)
				_game._art_line(img, Vector2i(5, 45), Vector2i(13, 53), Color("9b754a"), 3)
				_game._art_rect(img, 34, 8, 16, 7, light)
				_game._art_line(img, Vector2i(40, 14), Vector2i(40, 47), Color("9b754a"), 3)
			elif enemy_name_l.contains("пепельный голем") or enemy_name_l.contains("кузненный идол"):
				_game._art_rect(img, 10, 17, 44, 35, dark)
				_game._art_rect(img, 14, 12, 36, 38, tint)
				_game._art_rect(img, 21, 24, 7, 5, Color("fff0b0"))
				_game._art_rect(img, 36, 24, 7, 5, Color("fff0b0"))
				_game._art_line(img, Vector2i(18, 38), Vector2i(27, 44), Color("ff722c"), 3)
				_game._art_line(img, Vector2i(27, 44), Vector2i(38, 36), Color("ffb23e"), 3)
				_game._art_line(img, Vector2i(14, 16), Vector2i(4, 5), light, 4)
				_game._art_line(img, Vector2i(50, 16), Vector2i(60, 5), light, 4)
			elif enemy_name_l.contains("страж гран") or (enemy_name_l.contains("кристальный страж") and not enemy_name_l.contains("исполин")):
				_game._art_line(img, Vector2i(32, 5), Vector2i(12, 18), light, 3)
				_game._art_line(img, Vector2i(12, 18), Vector2i(17, 48), tint, 3)
				_game._art_line(img, Vector2i(32, 5), Vector2i(52, 18), light, 3)
				_game._art_line(img, Vector2i(52, 18), Vector2i(47, 48), tint, 3)
				_game._art_rect(img, 18, 18, 28, 32, dark)
				_game._art_rect(img, 22, 20, 20, 25, tint)
				_game._art_rect(img, 24, 26, 5, 4, Color("ecfdff"))
				_game._art_rect(img, 35, 26, 5, 4, Color("ecfdff"))
				_game._art_line(img, Vector2i(12, 35), Vector2i(4, 55), light, 3)
				_game._art_line(img, Vector2i(36, 48), Vector2i(59, 35), light, 3)
			elif enemy_name_l.contains("шахтёр-призрак"):
				_game._art_line(img, Vector2i(13, 54), Vector2i(25, 16), light, 3)
				_game._art_line(img, Vector2i(25, 16), Vector2i(36, 9), Color("c6d9ed"), 3)
				_game._art_circle(img, 30, 27, 16, Color("bfd5eb"))
				_game._art_rect(img, 18, 20, 26, 21, tint)
				_game._art_rect(img, 23, 26, 5, 4, Color("f6f7ff"))
				_game._art_rect(img, 35, 26, 5, 4, Color("f6f7ff"))
				_game._art_circle(img, 46, 45, 7, Color("ffcf72"))
			elif enemy_name_l.contains("болотный утопленник") or enemy_name_l.contains("болотная жаба"):
				_game._art_circle(img, 32, 32, 20, Color("1e463c"))
				_game._art_rect(img, 16, 28, 32, 20, tint)
				_game._art_circle(img, 22, 23, 6, Color("b7d77c"))
				_game._art_circle(img, 42, 23, 6, Color("b7d77c"))
				_game._art_circle(img, 22, 23, 2, dark)
				_game._art_circle(img, 42, 23, 2, dark)
				_game._art_line(img, Vector2i(18, 48), Vector2i(8, 57), light, 2)
				_game._art_line(img, Vector2i(46, 48), Vector2i(56, 57), light, 2)
				for bubble_i in range(3):
					_game._art_circle(img, 10 + bubble_i * 15, 10 + (bubble_i % 2) * 7, 2, Color("a5e9c5"))
			elif enemy_name_l.contains("небесный рыцарь") or enemy_name_l.contains("страж обители"):
				_game._art_line(img, Vector2i(18, 25), Vector2i(5, 8), light, 3)
				_game._art_line(img, Vector2i(5, 8), Vector2i(12, 42), tint, 3)
				_game._art_line(img, Vector2i(46, 25), Vector2i(59, 8), light, 3)
				_game._art_line(img, Vector2i(59, 8), Vector2i(52, 42), tint, 3)
				_game._art_rect(img, 20, 14, 24, 38, dark)
				_game._art_rect(img, 23, 18, 18, 26, tint)
				_game._art_rect(img, 24, 25, 6, 4, Color("fff0b0"))
				_game._art_rect(img, 35, 25, 6, 4, Color("fff0b0"))
				_game._art_line(img, Vector2i(32, 5), Vector2i(32, 12), Color("ffe6a0"), 2)
				_game._art_circle(img, 32, 6, 5, Color("ffe6a0"), 2)
			elif enemy_name_l.contains("ангел смерти") or enemy_name_l.contains("серафим"):
				_game._art_line(img, Vector2i(22, 26), Vector2i(3, 10), Color("d5d9ef"), 4)
				_game._art_line(img, Vector2i(3, 10), Vector2i(12, 44), tint, 3)
				_game._art_line(img, Vector2i(42, 26), Vector2i(61, 10), Color("d5d9ef"), 4)
				_game._art_line(img, Vector2i(61, 10), Vector2i(52, 44), tint, 3)
				_game._art_circle(img, 32, 23, 12, dark)
				_game._art_circle(img, 32, 23, 8, tint)
				_game._art_rect(img, 24, 21, 5, 3, Color("fff4d0"))
				_game._art_rect(img, 35, 21, 5, 3, Color("fff4d0"))
				_game._art_circle(img, 32, 8, 10, Color("efcf8b"), 2)
			elif enemy_name_l.contains("грифон"):
				_game._art_line(img, Vector2i(21, 30), Vector2i(3, 8), light, 4)
				_game._art_line(img, Vector2i(3, 8), Vector2i(12, 48), tint, 3)
				_game._art_line(img, Vector2i(43, 30), Vector2i(61, 8), light, 4)
				_game._art_line(img, Vector2i(61, 8), Vector2i(52, 48), tint, 3)
				_game._art_circle(img, 32, 34, 17, tint)
				_game._art_circle(img, 32, 21, 11, dark)
				_game._art_line(img, Vector2i(31, 26), Vector2i(45, 32), Color("e3b46b"), 3)
				_game._art_line(img, Vector2i(45, 32), Vector2i(34, 37), Color("e3b46b"), 2)
				_game._art_rect(img, 25, 17, 4, 4, Color("fff4be"))
			elif enemy_name_l.contains("жрица света") or enemy_name_l.contains("херувим"):
				_game._art_line(img, Vector2i(17, 32), Vector2i(5, 14), light, 3)
				_game._art_line(img, Vector2i(5, 14), Vector2i(9, 50), tint, 2)
				_game._art_line(img, Vector2i(47, 32), Vector2i(59, 14), light, 3)
				_game._art_line(img, Vector2i(59, 14), Vector2i(55, 50), tint, 2)
				_game._art_circle(img, 32, 25, 12, Color("f4dfbb"))
				_game._art_rect(img, 24, 24, 5, 3, Color("5b4a75"))
				_game._art_rect(img, 35, 24, 5, 3, Color("5b4a75"))
				_game._art_line(img, Vector2i(32, 38), Vector2i(32, 58), tint, 4)
				_game._art_circle(img, 32, 9, 9, Color("ffe9a8"), 2)
			elif enemy_name_l.contains("хронолог") or enemy_name_l.contains("владыка времени"):
				_game._art_circle(img, 32, 30, 23, tint, 3)
				_game._art_circle(img, 32, 30, 16, dark, 2)
				_game._art_line(img, Vector2i(32, 13), Vector2i(32, 31), light, 2)
				_game._art_line(img, Vector2i(32, 31), Vector2i(43, 39), light, 2)
				_game._art_circle(img, 32, 30, 5, Color("fff0af"))
				_game._art_line(img, Vector2i(18, 5), Vector2i(12, 17), light, 3)
				_game._art_line(img, Vector2i(46, 5), Vector2i(52, 17), tint, 3)
			elif enemy_name_l.contains("эхо") or enemy_name_l.contains("отражение"):
				_game._art_line(img, Vector2i(15, 16), Vector2i(32, 5), light, 3)
				_game._art_line(img, Vector2i(32, 5), Vector2i(49, 16), tint, 3)
				_game._art_circle(img, 32, 30, 18, Color("c2d1ed"))
				_game._art_circle(img, 32, 30, 13, tint)
				_game._art_rect(img, 22, 27, 5, 4, Color("ffffff"))
				_game._art_rect(img, 36, 27, 5, 4, Color("ffffff"))
				_game._art_line(img, Vector2i(19, 47), Vector2i(25, 57), light, 2)
				_game._art_line(img, Vector2i(32, 45), Vector2i(32, 60), tint, 2)
				_game._art_line(img, Vector2i(45, 47), Vector2i(39, 57), light, 2)
			elif enemy_name_l.contains("тёмный страж") or enemy_name_l.contains("аватар бездны"):
				_game._art_line(img, Vector2i(14, 23), Vector2i(6, 8), light, 4)
				_game._art_line(img, Vector2i(50, 23), Vector2i(58, 8), light, 4)
				_game._art_rect(img, 13, 20, 35, 39, dark)
				_game._art_rect(img, 19, 14, 23, 33, tint)
				_game._art_circle(img, 31, 26, 9, Color("06040d"))
				_game._art_rect(img, 24, 25, 5, 3, Color("ff526e"))
				_game._art_rect(img, 35, 25, 5, 3, Color("ff526e"))
				_game._art_line(img, Vector2i(15, 45), Vector2i(4, 59), tint, 3)
				_game._art_line(img, Vector2i(47, 45), Vector2i(60, 59), light, 3)
			elif enemy_name_l.contains("древний спор") or enemy_name_l.contains("грибной ползун"):
				_game._art_rect(img, 17, 31, 30, 20, tint)
				_game._art_circle(img, 32, 22, 19, light)
				_game._art_circle(img, 32, 22, 12, tint)
				_game._art_rect(img, 24, 29, 5, 4, Color("fff2c0"))
				_game._art_rect(img, 36, 29, 5, 4, Color("fff2c0"))
				_game._art_line(img, Vector2i(18, 46), Vector2i(9, 57), dark, 3)
				_game._art_line(img, Vector2i(46, 46), Vector2i(55, 57), dark, 3)
			elif enemy_name_l.contains("ведьма-королева"):
				_game._art_line(img, Vector2i(11, 50), Vector2i(18, 18), tint, 4)
				_game._art_line(img, Vector2i(18, 18), Vector2i(32, 7), light, 3)
				_game._art_line(img, Vector2i(32, 7), Vector2i(45, 18), tint, 3)
				_game._art_circle(img, 32, 26, 13, dark)
				_game._art_rect(img, 24, 27, 5, 3, Color("d5ffb2"))
				_game._art_rect(img, 35, 27, 5, 3, Color("d5ffb2"))
				_game._art_rect(img, 17, 40, 30, 18, tint)
			elif enemy_name_l.contains("око творца"):
				_game._art_circle(img, 32, 31, 24, light)
				_game._art_circle(img, 32, 31, 19, tint)
				_game._art_circle(img, 32, 31, 12, dark)
				_game._art_circle(img, 32, 31, 6, Color("fff4bd"))
				_game._art_line(img, Vector2i(32, 4), Vector2i(32, 58), light, 1)
			elif enemy_name_l.contains("ледяной титан"):
				_game._art_line(img, Vector2i(15, 23), Vector2i(6, 6), light, 4)
				_game._art_line(img, Vector2i(49, 23), Vector2i(58, 6), light, 4)
				_game._art_rect(img, 12, 18, 36, 38, tint)
				_game._art_rect(img, 20, 25, 8, 5, Color("edffff"))
				_game._art_rect(img, 36, 25, 8, 5, Color("edffff"))
				_game._art_line(img, Vector2i(17, 42), Vector2i(32, 51), light, 3)
				_game._art_line(img, Vector2i(47, 42), Vector2i(32, 51), light, 3)
				_game._art_circle(img, 32, 8, 10, Color("e9ffff"), 2)
			elif enemy_name_l.contains("кристальный страж-исполин"):
				_game._art_line(img, Vector2i(32, 2), Vector2i(9, 18), light, 4)
				_game._art_line(img, Vector2i(9, 18), Vector2i(15, 59), tint, 4)
				_game._art_line(img, Vector2i(32, 2), Vector2i(55, 18), light, 4)
				_game._art_line(img, Vector2i(55, 18), Vector2i(49, 59), tint, 4)
				_game._art_rect(img, 13, 13, 35, 45, dark)
				_game._art_rect(img, 19, 20, 23, 29, tint)
				_game._art_circle(img, 31, 34, 8, Color("f0edff"))
			elif enemy_name_l.contains("хозяин бездны"):
				_game._art_line(img, Vector2i(10, 23), Vector2i(2, 3), light, 4)
				_game._art_line(img, Vector2i(38, 23), Vector2i(60, 3), light, 4)
				_game._art_circle(img, 32, 32, 25, dark)
				_game._art_circle(img, 32, 28, 18, tint)
				_game._art_circle(img, 32, 28, 11, Color("08040d"))
				_game._art_rect(img, 21, 28, 8, 4, Color("ff456a"))
				_game._art_rect(img, 35, 28, 8, 4, Color("ff456a"))
				_game._art_line(img, Vector2i(14, 50), Vector2i(32, 59), light, 3)
				_game._art_line(img, Vector2i(50, 50), Vector2i(32, 59), tint, 3)
			elif enemy_name_l.contains("голем") or enemy_name_l.contains("титан") or enemy_name_l.contains("идол"):
				# Каменные враги — широкие тяжёлые силуэты с пластинами и ядром.
				_game._art_rect(img, 11, 18, 42, 34, dark)
				_game._art_rect(img, 15, 13, 34, 34, tint)
				_game._art_rect(img, 20, 22, 8, 6, Color("fff0c0"))
				_game._art_rect(img, 36, 22, 8, 6, Color("fff0c0"))
				_game._art_rect(img, 24, 35, 16, 10, light)
				_game._art_line(img, Vector2i(14, 15), Vector2i(7, 5), light, 3)
				_game._art_line(img, Vector2i(50, 15), Vector2i(57, 5), light, 3)
			elif enemy_name_l.contains("дракон") or enemy_name_l.contains("виверн"):
				# Драконы отличаются крыльями, рогами и длинной мордой.
				_game._art_line(img, Vector2i(25, 26), Vector2i(4, 9), light, 3)
				_game._art_line(img, Vector2i(4, 9), Vector2i(13, 42), tint, 3)
				_game._art_line(img, Vector2i(39, 26), Vector2i(60, 9), light, 3)
				_game._art_line(img, Vector2i(60, 9), Vector2i(51, 42), tint, 3)
				_game._art_circle(img, 32, 31, 17, tint)
				_game._art_line(img, Vector2i(22, 20), Vector2i(17, 5), light, 3)
				_game._art_line(img, Vector2i(42, 20), Vector2i(47, 5), light, 3)
				_game._art_rect(img, 25, 30, 6, 4, Color("fff0c0"))
				_game._art_rect(img, 35, 30, 6, 4, Color("fff0c0"))
			elif enemy_name_l.contains("скелет") or enemy_name_l.contains("лич") or enemy_name_l.contains("нежит"):
				_game._art_circle(img, 32, 29, 20, Color("d8d0b8"))
				_game._art_circle(img, 23, 28, 5, dark)
				_game._art_circle(img, 41, 28, 5, dark)
				_game._art_rect(img, 25, 42, 14, 5, Color("675c66"))
				for tooth in range(4): _game._art_rect(img, 26 + tooth * 4, 42, 2, 5, Color("f6e8c8"))
			elif enemy_name_l.contains("паук"):
				_game._art_circle(img, 32, 34, 15, tint)
				_game._art_circle(img, 32, 20, 10, dark)
				for leg in range(4):
					_game._art_line(img, Vector2i(20, 28 + leg * 3), Vector2i(5, 18 + leg * 8), light, 1)
					_game._art_line(img, Vector2i(44, 28 + leg * 3), Vector2i(59, 18 + leg * 8), light, 1)
			elif enemy_name_l.contains("волк") or enemy_name_l.contains("крыса") or enemy_name_l.contains("звер"):
				_game._art_circle(img, 32, 32, 18, tint)
				_game._art_line(img, Vector2i(21, 20), Vector2i(17, 5), light, 4)
				_game._art_line(img, Vector2i(43, 20), Vector2i(47, 5), light, 4)
				_game._art_line(img, Vector2i(25, 38), Vector2i(32, 46), dark, 3)
				_game._art_line(img, Vector2i(39, 38), Vector2i(32, 46), dark, 3)
			elif enemy_name_l.contains("маг") or enemy_name_l.contains("ведьм") or enemy_name_l.contains("колдун"):
				_game._art_line(img, Vector2i(32, 7), Vector2i(9, 54), tint, 5)
				_game._art_line(img, Vector2i(32, 7), Vector2i(55, 54), tint, 5)
				_game._art_circle(img, 32, 25, 14, light)
				_game._art_circle(img, 32, 25, 7, dark)
				_game._art_circle(img, 32, 8, 6, Color("fff0a0"))
			else:
				_game._art_circle(img, 32, 31, 20, tint.darkened(0.3))
				_game._art_circle(img, 32, 30, 16, tint)
				_game._art_rect(img, 22, 29, 7, 5, Color("fff0c0"))
				_game._art_rect(img, 35, 29, 7, 5, Color("fff0c0"))
				_game._art_rect(img, 24, 39, 16, 4, dark)
				_game._art_line(img, Vector2i(23, 17), Vector2i(18, 6), light, 2)
				_game._art_line(img, Vector2i(41, 17), Vector2i(46, 6), light, 2)
		"card":
			var icon_kind = variant.to_lower()
			var card_name_l = display_name.to_lower()
			if icon_kind.contains("bolt") or card_name_l.contains("молни") or card_name_l.contains("гром"):
				# Молния — собственый яркий зигзаг.
				_game._art_line(img, Vector2i(37, 5), Vector2i(23, 29), Color("fff2a1"), 4)
				_game._art_line(img, Vector2i(23, 29), Vector2i(36, 29), tint, 3)
				_game._art_line(img, Vector2i(36, 29), Vector2i(22, 58), light, 4)
				_game._art_circle(img, 47, 14, 4, Color("fff2a1"))
			elif icon_kind.contains("ice") or card_name_l.contains("лед"):
				# Лёд — снежинка с кристаллическим центром.
				_game._art_line(img, Vector2i(32, 6), Vector2i(32, 58), light, 2)
				_game._art_line(img, Vector2i(9, 19), Vector2i(55, 45), tint, 2)
				_game._art_line(img, Vector2i(9, 45), Vector2i(55, 19), light, 2)
				_game._art_line(img, Vector2i(32, 6), Vector2i(23, 17), Color("e8fcff"), 2)
				_game._art_line(img, Vector2i(32, 6), Vector2i(41, 17), Color("e8fcff"), 2)
				_game._art_circle(img, 32, 32, 6, Color("e2faff"))
			elif icon_kind.contains("flame") or icon_kind.contains("meteor") or card_name_l.contains("огн") or card_name_l.contains("дракон"):
				# Огонь — многоцветное пламя.
				_game._art_circle(img, 31, 40, 14, Color("e84a25"))
				_game._art_line(img, Vector2i(31, 53), Vector2i(19, 26), Color("ff9d32"), 4)
				_game._art_line(img, Vector2i(31, 53), Vector2i(42, 18), Color("ffe078"), 4)
				_game._art_line(img, Vector2i(25, 30), Vector2i(31, 10), Color("fff2a2"), 3)
				_game._art_circle(img, 31, 14, 5, Color("fff2a2"))
			elif icon_kind.contains("poison") or card_name_l.contains("яд") or card_name_l.contains("кров") or card_name_l.contains("проклят"):
				# Яд/проклятие — токсичная капля с раздвоенным хвостом.
				_game._art_circle(img, 32, 25, 10, light)
				_game._art_line(img, Vector2i(32, 23), Vector2i(17, 47), tint, 5)
				_game._art_line(img, Vector2i(32, 23), Vector2i(47, 47), tint, 5)
				_game._art_line(img, Vector2i(17, 47), Vector2i(32, 58), light, 3)
				_game._art_line(img, Vector2i(47, 47), Vector2i(32, 58), light, 3)
			elif icon_kind.contains("rage") or card_name_l.contains("ярост") or card_name_l.contains("гнев") or card_name_l.contains("берсерк"):
				# Сила — кулак и вспышка.
				_game._art_rect(img, 19, 25, 26, 22, tint)
				_game._art_rect(img, 15, 20, 10, 18, light)
				_game._art_rect(img, 39, 20, 10, 18, light)
				_game._art_line(img, Vector2i(18, 19), Vector2i(32, 8), Color("fff0ad"), 3)
				_game._art_line(img, Vector2i(46, 19), Vector2i(32, 8), Color("fff0ad"), 3)
			elif icon_kind.contains("vortex") or card_name_l.contains("смерч") or card_name_l.contains("вихр"):
				# Вихрь — два концентрических потока.
				_game._art_circle(img, 32, 32, 22, tint, 15)
				_game._art_circle(img, 32, 32, 12, light, 7)
				_game._art_circle(img, 32, 32, 4, Color("fff0b0"))
			elif icon_kind.contains("shield") or card_name_l.contains("защит") or card_name_l.contains("барьер"):
				# Защита — щит, с дополнительным ореолом у высших карт.
				_game._art_line(img, Vector2i(16, 15), Vector2i(48, 15), light, 3)
				_game._art_line(img, Vector2i(16, 15), Vector2i(20, 42), tint, 3)
				_game._art_line(img, Vector2i(48, 15), Vector2i(44, 42), tint, 3)
				_game._art_line(img, Vector2i(20, 42), Vector2i(32, 54), light, 3)
				_game._art_line(img, Vector2i(44, 42), Vector2i(32, 54), tint, 3)
				if card_name_l.contains("абсолют") or card_name_l.contains("возмезд"):
					_game._art_circle(img, 32, 32, 27, Color(light.r, light.g, light.b, 0.48), 24)
			elif icon_kind.contains("heart") or card_name_l.contains("жизн") or card_name_l.contains("леч") or card_name_l.contains("вамп"):
				_game._art_circle(img, 24, 26, 12, tint)
				_game._art_circle(img, 40, 26, 12, tint)
				_game._art_line(img, Vector2i(14, 28), Vector2i(32, 53), light, 3)
				_game._art_line(img, Vector2i(50, 28), Vector2i(32, 53), light, 3)
			elif icon_kind.contains("pierce") or card_name_l.contains("копь") or card_name_l.contains("стрел"):
				_game._art_line(img, Vector2i(15, 51), Vector2i(49, 13), Color("b88a50"), 2)
				_game._art_line(img, Vector2i(49, 13), Vector2i(43, 26), light, 3)
				_game._art_line(img, Vector2i(49, 13), Vector2i(36, 18), light, 3)
			elif icon_kind.contains("potion"):
				_game._art_rect(img, 26, 9, 12, 8, light)
				_game._art_rect(img, 21, 17, 22, 34, Color("d4e4ee"))
				_game._art_rect(img, 23, 32, 18, 16, tint)
				_game._art_rect(img, 26, 21, 4, 8, Color("ffffff"))
			elif icon_kind.contains("dagger"):
				_game._art_line(img, Vector2i(18, 51), Vector2i(44, 12), light, 3)
				_game._art_line(img, Vector2i(14, 43), Vector2i(28, 52), Color("d8b36a"), 2)
				_game._art_circle(img, 44, 12, 4, Color("fff2a2"))
			elif icon_kind.contains("double"):
				_game._art_line(img, Vector2i(12, 48), Vector2i(39, 12), light, 3)
				_game._art_line(img, Vector2i(25, 53), Vector2i(52, 17), tint, 3)
				_game._art_line(img, Vector2i(10, 41), Vector2i(24, 53), Color("d8b36a"), 2)
			else:
				if card_name_l.contains("топор"):
					_game._art_line(img, Vector2i(32, 18), Vector2i(32, 54), Color("b88a50"), 3)
					_game._art_rect(img, 13, 10, 25, 15, light)
				elif card_name_l.contains("коса"):
					_game._art_line(img, Vector2i(22, 53), Vector2i(44, 10), Color("b88a50"), 2)
					_game._art_line(img, Vector2i(44, 10), Vector2i(58, 8), light, 3)
				else:
					_game._art_line(img, Vector2i(20, 49), Vector2i(45, 14), light, 3)
					_game._art_line(img, Vector2i(15, 43), Vector2i(27, 54), Color("d8b36a"), 2)
					_game._art_line(img, Vector2i(23, 52), Vector2i(35, 40), tint, 2)
			# Небольшой знак на каждой карте имеет собственную позицию по её ID/имени.
			var mark_col = Color(1.0, 0.9, 0.62)
			for mark_i in range(3):
				var mark_x = 12 + int((seed_value >> (mark_i * 4)) % 40)
				var mark_y = 12 + int((seed_value >> (mark_i * 6 + 1)) % 40)
				_game._art_circle(img, mark_x, mark_y, 2 + mark_i, mark_col)
		_:
			_game._art_circle(img, 32, 32, 15, tint)
			_game._art_circle(img, 32, 32, 8, light)
	var texture = ImageTexture.create_from_image(img)
	_game.visual_texture_cache[key] = texture
	return texture

## Иллюстрации кооп-карт (файлы лежат в dark_fantasy_card_pack/illustrations/).
const COOP_SEALS := {"прикрыть товарища": 0, "перевязка двоих": 1, "клич союзников": 2, "совместный удар": 3, "общий рывок": 4, "щит над двоими": 5, "узел судьбы": 6, "кровная связь": 7, "передача искры": 8, "второй клинок": 9, "зов охоты": 10, "зелёная грамота": 11, "огненный таран": 12, "терновый дозор": 13, "знамя сумерек": 14, "общий фитиль": 15, "масляная кромка": 16, "вихрь фонарей": 17, "змеиная клятва": 18, "едкое оперение": 19, "маска лекаря": 20, "щит побратима": 21, "таран караула": 22, "круг бастиона": 23, "цепь должника": 24, "книга изгнанных": 25, "врата безмолвия": 26, "письмо в огонь": 27, "пепельный дозор": 28, "крылья углей": 29, "сброс балласта": 30, "обратная дуга": 31, "буря писем": 32, "багровый прилив": 33, "клинки сестёр": 34, "весы жизни": 35, "полярный сигнал": 36, "снежный купол": 37, "ледолом": 38, "кулак стражи": 39, "молот союза": 40, "два штандарта": 41, "кость дозорного": 42, "парный риск": 43, "грань согласия": 44, "общая выручка": 45, "щит казначея": 46, "венец на двоих": 47}
const EIRA_COOP_ART := {
	"общий фитиль": "oath_00",
	"масляная кромка": "oath_01",
	"вихрь фонарей": "oath_02",
	"змеиная клятва": "oath_03",
	"едкое оперение": "oath_04",
	"маска лекаря": "oath_05",
	"щит побратима": "oath_06",
	"таран караула": "oath_07",
	"круг бастиона": "oath_08",
	"цепь должника": "oath_09",
	"книга изгнанных": "oath_10",
	"врата безмолвия": "oath_11",
	"письмо в огонь": "oath_12",
	"пепельный дозор": "oath_13",
	"крылья углей": "oath_14",
	"сброс балласта": "oath_15",
	"обратная дуга": "oath_16",
	"буря писем": "oath_17",
	"багровый прилив": "oath_18",
	"клинки сестёр": "oath_19",
	"весы жизни": "oath_20",
	"полярный сигнал": "oath_21",
	"снежный купол": "oath_22",
	"ледолом": "oath_23",
	"кулак стражи": "oath_24",
	"молот союза": "oath_25",
	"два штандарта": "oath_26",
	"кость дозорного": "oath_27",
	"парный риск": "oath_28",
	"грань согласия": "oath_29",
	"общая выручка": "oath_30",
	"щит казначея": "oath_31",
	"венец на двоих": "oath_32",

	"прикрыть товарища": "eira_coop_shield",
	"перевязка двоих": "eira_coop_heal",
	"клич союзников": "eira_coop_rage",
	"совместный удар": "eira_coop_strike",
	"общий рывок": "eira_coop_dash",
	"щит над двоими": "eira_coop_dome",
	"узел судьбы": "eira_coop_knot",
}

const UNIQUE_CORE := {
		"верность караула": "duo_30",
		"стойкость крови": "duo_31",
		"кровная связь": "duo_32",
		"передача искры": "duo_33",
		"второй клинок": "duo_34",
		"зов охоты": "duo_35",
		"зелёная грамота": "duo_36",
		"огненный таран": "duo_37",
		"терновый дозор": "duo_38",
		"знамя сумерек": "duo_39",
		# Зал предков: арты архетипов «Азарт» (кости) и «Золото».
		# V90: у каждой карты Азарта и Золота — своя иллюстрация.
		"бросок кости": "runi_dice_brosok_kosti", "щит удачи": "runi_dice_schit_udachi", "костяной град": "runi_dice_kostyanoy_grad", "ставка": "runi_dice_stavka", "счастливый выпад": "runi_dice_schastlivyy_vypad", "двойной риск": "runi_dice_dvoynoy_risk", "игра на опережение": "runi_dice_igra_na_operezhenie", "кубок судьбы": "runi_dice_kubok_sudby", "слепой случай": "runi_dice_slepoy_sluchay", "удар по очкам": "runi_dice_udar_po_ochkam", "перетасовка судьбы": "runi_dice_peretasovka_sudby", "шулерская рука": "runi_dice_shulerskaya_ruka", "всё или ничего": "runi_dice_vse_ili_nichego", "золотая кость": "runi_dice_zolotaya_kost", "кости бездны": "runi_dice_kosti_bezdny", "пригоршня костей": "runi_dice_prigorshnya_kostey", "ставка втёмную": "runi_dice_stavka_vtemnuyu", "меченая кость": "runi_dice_mechenaya_kost", "удачный расклад": "runi_dice_udachnyy_rasklad", "кураж игрока": "runi_dice_kurazh_igroka", "шулерский кон": "runi_dice_shulerskiy_kon", "костяная стена": "runi_dice_kostyanaya_stena", "кровь на костях": "runi_dice_krov_na_kostyah", "рука удачи": "runi_dice_ruka_udachi", "звёздный дождь": "runi_dice_zvezdnyy_dozhd", "судьба в руках": "runi_dice_sudba_v_rukah", "кость наудачу": "runi_dice_kost_naudachu", "прикрытие игрока": "runi_dice_prikrytie_igroka", "метнуть пару": "runi_dice_metnut_paru", "ставка на тень": "runi_dice_stavka_na_ten", "лёгкая рука": "runi_dice_legkaya_ruka", "крапленая колода": "runi_dice_kraplenaya_koloda", "верная кость": "runi_dice_vernaya_kost",
		# V93: арты карт d20 и d100.
		"двадцатигранник": "runi_dice_d20_dvadtsatigrannik", "щит двадцатки": "runi_dice_d20_schit", "критический бросок": "runi_dice_d20_krit", "пакт с везением": "runi_dice_d20_pakt", "двойная двадцатка": "runi_dice_d20_dvoynaya", "рука бога случая": "runi_dice_d20_ruka_boga",
		"столбик процентов": "runi_dice_d100_stolbik", "сотня на кону": "runi_dice_d100_sotnya", "игра по-крупному": "runi_dice_d100_krupno", "колесо сотни": "runi_dice_d100_koleso",
		"звонкая монета": "runi_gold_zvonkaya_moneta", "тяжёлый удар кошелём": "runi_gold_tyazhelyy_udar_koshelem", "монетный щит": "runi_gold_monetnyy_schit", "медный залог": "runi_gold_mednyy_zalog", "взятка": "runi_gold_vzyatka", "золотой удар": "runi_gold_zolotoy_udar", "процент": "runi_gold_protsent", "расплата золотом": "runi_gold_rasplata_zolotom", "золотая жила": "runi_gold_zolotaya_zhila", "купеческая выручка": "runi_gold_kupecheskaya_vyruchka", "король монет": "runi_gold_korol_monet", "золотой дождь": "runi_gold_zolotoy_dozhd", "алхимия золота": "runi_gold_alhimiya_zolota", "прикосновение мидаса": "runi_gold_prikosnovenie_midasa", "мешочек серебра": "runi_gold_meshochek_serebra", "подкуп стражи": "runi_gold_podkup_strazhi", "звонкий град": "runi_gold_zvonkiy_grad", "сделка": "runi_gold_sdelka", "золотая клятва": "runi_gold_zolotaya_klyatva", "бронзовый доспех": "runi_gold_bronzovyy_dospeh", "рыночная метка": "runi_gold_rynochnaya_metka", "долговая яма": "runi_gold_dolgovaya_yama", "королевская казна": "runi_gold_korolevskaya_kazna", "золотые шипы": "runi_gold_zolotye_shipy", "длань мидаса": "runi_gold_dlan_midasa", "золотая пыль": "runi_gold_zolotaya_pyl", "позолоченный щит": "runi_gold_pozolochennyy_schit", "звон монет": "runi_gold_zvon_monet", "откуп": "runi_gold_otkup", "блеск богатства": "runi_gold_blesk_bogatstva", "касание золота": "runi_gold_kasanie_zolota", "королевский откуп": "runi_gold_korolevskiy_otkup",
		# V80: новые арты архетипов.
		"кувшин масла": "runi_oil_jug", "масляный разлив": "duo_00", "запальный болт": "duo_01",
		"вспышка": "runi_ignite_burst", "огненный котёл": "duo_02", "раздуть пламя": "duo_03", "пылающая душа": "duo_04",
		"катализатор": "runi_catalyst", "нарыв": "duo_05", "ядовитая игла": "duo_06", "ядовитая железа": "duo_07",
		"эпидемия": "runi_epidemic", "гнилостный туман": "duo_08", "чумная пандемия": "duo_09",
		"таран щитом": "runi_shield_ram", "стена клинков": "duo_10", "сокрушающий бастион": "duo_11",
		"бастион": "runi_bastion", "удвоение брони": "duo_12", "клятва стража": "duo_13",
		"пир скверны": "runi_curse_feast", "тёмный договор": "duo_14", "покров тьмы": "duo_15", "жатва проклятых": "duo_16",
		"пасть бездны": "runi_abyss_maw", "клеймо бездны": "duo_17",
		"ритуал пепла": "runi_ash_ritual", "пепельный клинок": "duo_18", "погребальный костёр": "duo_19", "тлеющая искра": "duo_20", "пепельная броня": "duo_21",
		"феникс": "runi_phoenix", "восставший из пепла": "duo_22",
		"отголосок клинка": "runi_echo_knives", "шквал ножей": "duo_23", "отголосок теней": "duo_24", "ловкость рук": "duo_25",
		"перетасовка": "runi_card_storm", "возврат из сброса": "duo_26", "мастер отголосков": "duo_27", "новая колода": "duo_28", "отражённый ураган": "duo_29",
		"копьё": "runi_spear_cast",
		"топор": "runi_axe_cleave",
		"стрела": "runi_piercing_arrow",
		"казнь": "runi_execution",
		"коса смерти": "runi_death_scythe",
		"метеор": "runi_meteor_fall",
		"землетрясение": "runi_earthquake",
		"снежная буря": "runi_blizzard",
		"цепная молния": "runi_chain_lightning",
		"чумной туман": "runi_plague_fog",
		"лечение": "runi_mending_light",
		"перевязка": "runi_field_medic",
		"неуязвимость": "runi_invulnerable_rune",
		"возмездие": "runi_retribution",
		"разведка": "runi_scout",
		"время": "runi_timeweaver",
		"демоническая форма": "runi_demon_form",
		"ангельская защита": "runi_angel_guard",
		"регенерация": "runi_regeneration",
		"божественность": "runi_divine_power",
		# V40.3 — 40 отдельных артов, каждый закреплён за одной картой по точному имени.
		"удар": "runi_basic_strike",
		"огненный шар": "runi_fireball_cast",
		"двойной удар": "runi_double_strike",
		"вихрь клинков": "runi_blade_vortex",
		"взрывная волна": "runi_explosive_wave",
		"молния": "runi_lightning_spell",
		"гроза": "runi_thunderstorm",
		"ледяная игла": "runi_ice_needle",
		"пробивание": "runi_piercing_thrust",
		"щит": "runi_guard_shield",
		"большой щит": "runi_tower_shield",
		"каменная кожа": "runi_stone_skin",
		"второе дыхание": "runi_second_breath",
		"зелье": "runi_health_potion",
		"кража жизни": "runi_life_drain",
		"ядовитый клинок": "runi_venom_blade",
		"кровавый договор": "runi_blood_oath",
		"тренировка": "runi_strength_training",
		"ослабление": "runi_weaken_mark",
		"ярость": "runi_rage_surge",
		"пинок": "runi_kick_strike",
		"порез": "runi_bleeding_slash",
		"тычок": "runi_quick_jab",
		"серия": "runi_combo_series",
		"удар щитом": "runi_shield_bash",
		"дробящий": "runi_crushing_blow",
		"гвоздь": "runi_nail_dart",
		"клинок ветра": "runi_wind_blade",
		"удар в спину": "runi_backstab",
		"рывок": "runi_dash_attack",
		"отсечение": "runi_severing_strike",
		"смертельный удар": "runi_deadly_blow",
		"рассечение": "runi_cleave",
		"танец клинков": "runi_blade_dance",
		"ядовитый укус": "runi_venom_bite",
		"огненный вихрь": "runi_fire_whirl",
		"кровавый ритуал": "runi_blood_ritual",
		"разлом": "runi_spatial_rift",
		"удар грома": "runi_thunder_strike",
		"адское пламя": "runi_hellfire",
	}
const UNIQUE_GLYPHS := {"теневой клинок": "glyph_000", "проклятие": "glyph_001", "тяжкое проклятие": "glyph_002", "быстрый удар": "glyph_003", "ледяной шип": "glyph_004", "удар судьбы": "glyph_005", "смерч": "glyph_006", "молния богов": "glyph_007", "разрушение": "glyph_008", "удар вампира": "glyph_009", "сокрушение": "glyph_010", "армагеддон": "glyph_011", "удар богов": "glyph_012", "клинок судьбы": "glyph_013", "взрыв сверхновой": "glyph_014", "ярость дракона": "glyph_015", "уклонение": "glyph_016", "стойка": "glyph_017", "парирование": "glyph_018", "укрепление": "glyph_019", "концентрация": "glyph_020", "подготовка": "glyph_021", "щит-башня": "glyph_022", "тактика": "glyph_023", "защита": "glyph_024", "второй шанс": "glyph_025", "вдохновение": "glyph_026", "прицел": "glyph_027", "медитация": "glyph_028", "интуиция": "glyph_029", "барьер": "glyph_030", "готовность": "glyph_031", "исцеление": "glyph_032", "ускорение": "glyph_033", "анализ": "glyph_034", "просветление": "glyph_035", "абсолютная защита": "glyph_036", "божественное исц": "glyph_037", "мастерство": "glyph_038", "предвидение": "glyph_039", "дар жизни": "glyph_040", "бессмертие": "glyph_041", "совершенство": "glyph_042", "дар богов": "glyph_043", "гнев": "glyph_044", "стойкость": "glyph_045", "толстая кожа": "glyph_046", "кровожадность": "glyph_047", "отрава": "glyph_048", "укрепление силы": "glyph_049", "прилив": "glyph_050", "стальная воля": "glyph_051", "ученик клинка": "glyph_052", "несокрушимость": "glyph_053", "берсерк": "glyph_054", "ядовитый клинок+": "glyph_055", "ледяная аура": "glyph_056", "огненная аура": "glyph_057", "мастер клинка": "glyph_058", "кровавый пакт": "glyph_059", "вампиризм": "glyph_060", "божественная сила": "glyph_061", "барьер душ": "glyph_062", "абсолютная мощь": "glyph_063", "владыка": "glyph_064", "взгляд": "glyph_065", "смекалка": "glyph_066", "дар": "glyph_067", "хитрость": "glyph_068", "сосредоточение": "glyph_069", "мудрость": "glyph_070", "озарение": "glyph_071", "талант": "glyph_072", "изучение": "glyph_073", "проклятие боли": "glyph_074", "проклятие слабости": "glyph_075", "проклятие тьмы": "glyph_076", "проклятие крови": "glyph_077", "проклятие хаоса": "glyph_078", "проклятие жажды": "glyph_079", "проклятие ржавчины": "glyph_080", "проклятие истощения": "glyph_081", "проклятие клейма": "glyph_082", "проклятие шепота": "glyph_083", "проклятие расплаты": "glyph_084", "проклятие забвения": "glyph_085", "проклятие пепла": "glyph_086", "проклятие цепей": "glyph_087", "проклятие пустоты": "glyph_088", "проклятие эха": "glyph_089", "град клинков": "glyph_090", "кольцо огня": "glyph_091", "ледяное эхо": "glyph_092", "шквал стрел": "glyph_093", "песчаный вихрь": "glyph_094", "огненный шторм": "glyph_095", "морозный взрыв": "glyph_096", "грозовой фронт": "glyph_097", "кислотный дождь": "glyph_098", "камнепад": "glyph_099", "клинковая метель": "glyph_100", "стихия хаоса": "glyph_101", "метеоритный дождь": "glyph_102", "пепельный шквал": "glyph_103", "разлом мира": "glyph_104", "когти ночи": "glyph_105", "лесной залп": "glyph_106", "удар когтями": "glyph_107", "горный заслон": "glyph_108", "пламя дракона": "glyph_109", "страж рубежа": "glyph_110", "солдатский выпад": "glyph_111", "последний приказ": "glyph_112", "стрела ядовитых листьев": "glyph_113", "шаг между ветвей": "glyph_114", "зелёный заслон": "glyph_115", "корни-ловушка": "glyph_116", "охотничий обет": "glyph_117", "пир кровавой луны": "glyph_118", "шёпот могилы": "glyph_119", "кровавая жатва": "glyph_120", "тень бессмертия": "glyph_121", "голодный клинок": "glyph_122", "рёв орды": "glyph_123", "крушитель костей": "glyph_124", "боевой натиск": "glyph_125", "бешеный разгон": "glyph_126", "грубая стойка": "glyph_127", "каменный отклик": "glyph_128", "горный обвал": "glyph_129", "скальный панцирь": "glyph_130", "резонанс руды": "glyph_131", "несокрушимый уступ": "glyph_132", "чешуя пламени": "glyph_133", "крылья катастрофы": "glyph_134", "сердце дракона": "glyph_135", "пепельный вздох": "glyph_136", "драконья чешуя": "glyph_137", "клыки хищника": "glyph_138", "живучая плоть": "glyph_139", "рывок чудовища": "glyph_140", "рёв из глубин": "glyph_141", "звериная ярость": "glyph_142", "кровавый надрез": "glyph_143", "багровый ритуал": "glyph_144", "жажда крови": "glyph_145", "последняя капля": "glyph_146", "кровавый фонтан": "glyph_147", "цена силы": "glyph_148", "ледяная стрела": "glyph_149", "раскол": "glyph_150", "ледяной панцирь": "glyph_151", "вьюга": "glyph_152", "иней на клинке": "glyph_153", "морозная хрупкость": "glyph_154", "термический шок": "glyph_155", "ледяной яд": "glyph_156", "боевой клич": "glyph_157", "шквал ударов": "glyph_158", "удар титана": "glyph_159", "закалка": "glyph_160", "багровый обет": "glyph_161", "шрамы ярости": "glyph_162", "кровопускание": "glyph_163", "алая жертва": "glyph_164", "сердце мученика": "glyph_165", "река крови": "glyph_166", "голос проклятых": "glyph_167", "порченая кровь": "glyph_168", "чёрная клятва": "glyph_169", "шёпот бездны": "glyph_170", "метка порчи": "glyph_171", "владыка скверны": "glyph_172", "пламя жертвенника": "glyph_173", "тлеющий щит": "glyph_174", "огненная жатва": "glyph_175", "последний уголёк": "glyph_176", "пепельный вихрь": "glyph_177", "сердце вулкана": "glyph_178"}

func _card_art_file(info: Dictionary, title_text: String) -> String:
	# Девять общих иллюстраций с Руни распределяются по реальным свойствам карт.
	# Стоимость, редкость и игровые эффекты здесь не меняются.
	var card_name = title_text.strip_edges().to_lower().trim_suffix("+")
	if info.has("attack_poison") and card_name.begins_with("ядовитый клинок"): card_name = "ядовитый клинок+"
	if UNIQUE_GLYPHS.has(card_name): return str(UNIQUE_GLYPHS[card_name])	
	var icon_name = str(info.get("icon", "sword"))

	# Кооп-карты: на всех иллюстрациях изображена Эйра.
	var eira_card: String = str(EIRA_COOP_ART.get(card_name, ""))
	if eira_card != "":
		return eira_card

	# У этих 20 карт есть собственные сюжетные арты; проверяем имя до общей группировки эффектов.

	if UNIQUE_CORE.has(card_name):
		return str(UNIQUE_CORE[card_name])

	# Проклятия получают отдельные сюжетные иллюстрации с постепенным превращением Руни.
	# Выбор основан на конкретном названии проклятия; игровые параметры не меняются.
	if bool(info.get("curse", false)) or card_name.contains("проклят") or card_name.contains("пустот"):
		if card_name.contains("клейм"):
			return "runi_curse_seal"
		if card_name.contains("цеп") or card_name.contains("слаб") or card_name.contains("ржав"):
			return "runi_curse_chains"
		if card_name.contains("кров") or card_name.contains("боли") or card_name.contains("жажд"):
			return "runi_curse_blood_pact"
		if card_name.contains("шепот") or card_name.contains("хаос") or card_name.contains("эх"):
			return "runi_curse_whispers"
		if card_name.contains("истощ") or card_name.contains("пустот"):
			return "runi_curse_soul_orb"
		if card_name.contains("забвен"):
			return "runi_curse_shadow"
		if card_name.contains("тьм"):
			return "runi_curse_transformation"
		if card_name.contains("расплат") or card_name.contains("пеп"):
			return "runi_curse_demon_crown"
		if card_name.contains("тяжк"):
			return "runi_curse_corruption"
		return "runi_curse_awakening"

	# Стихийные эффекты имеют приоритет над общим типом атаки.
	if int(info.get("burn", 0)) > 0 or int(info.get("attack_burn", 0)) > 0 or icon_name == "flame" or card_name.contains("огн") or card_name.contains("плам") or card_name.contains("метеор") or card_name.contains("пепел"):
		return "runi_fire"
	if bool(info.get("freeze", false)) or float(info.get("freeze_chance", 0.0)) > 0.0 or icon_name == "ice" or card_name.contains("ледян") or card_name.contains("мороз") or card_name.contains("снеж"):
		return "runi_ice"
	if int(info.get("poison", 0)) > 0 or int(info.get("attack_poison", 0)) > 0 or icon_name == "poison" or card_name.contains("яд") or card_name.contains("отрав") or card_name.contains("чум"):
		return "runi_poison"

	# Кровотечение, вампиризм и лечение собраны в группу жизненной силы.
	if int(info.get("bleed", 0)) > 0 or int(info.get("heal", 0)) > 0 or bool(info.get("heal_full", false)) or int(info.get("regen", 0)) > 0 or int(info.get("lifesteal", 0)) > 0 or int(info.get("hp_drain", 0)) > 0 or int(info.get("blood_pact", 0)) > 0 or int(info.get("self_damage", 0)) > 0 or icon_name in ["heart", "potion"]:
		return "runi_heart"

	# Защитные эффекты получают собственную сцену с руническим щитом.
	if int(info.get("block", 0)) > 0 or int(info.get("stone", 0)) > 0 or int(info.get("thorns", 0)) > 0 or int(info.get("block_next", 0)) > 0 or int(info.get("retaliate", 0)) > 0 or int(info.get("damage_cap", 0)) > 0 or icon_name in ["shield", "shield2"]:
		return "runi_guard"

	# Метеоры и обрушение огня остаются в огненной группе даже при ударе по всем целям.
	if icon_name == "meteor" or card_name.contains("метеор") or card_name.contains("армагеддон"):
		return "runi_fire"

	# Групповые, многократные и пробивающие удары.
	if bool(info.get("multi", false)) or int(info.get("hits", 1)) > 1 or bool(info.get("pierce", false)) or icon_name in ["double", "pierce"]:
		return "runi_shards"

	# Молнии и оглушения — отдельная электрическая группа.
	if icon_name == "bolt" and (info.has("dmg") or bool(info.get("breaks_block", false)) or int(info.get("stun", 0)) > 0):
		return "runi_storm"
	if int(info.get("stun", 0)) > 0 or card_name.contains("молни") or card_name.contains("гроз") or card_name.contains("гром") or card_name.contains("шторм"):
		return "runi_storm"

	# Усиления и магический темп — орбита энергии; это не меняет свойства карты.
	if int(info.get("energy_gain", 0)) > 0 or int(info.get("energy_per_turn", 0)) > 0 or int(info.get("max_energy", 0)) > 0 or int(info.get("draw", 0)) > 0 or int(info.get("draw_per_turn", 0)) > 0 or int(info.get("discard", 0)) > 0 or bool(info.get("free_next", false)) or bool(info.get("free_hand", false)) or bool(info.get("chaos", false)):
		return "runi_void"

	# Усиление силы, критов и обычные атаки.
	if int(info.get("strength", 0)) > 0 or float(info.get("crit", 0.0)) > 0.0 or bool(info.get("double_dmg", false)):
		return "runi_shards"
	if icon_name == "vortex" or icon_name == "weak" or int(info.get("vuln", 0)) > 0 or int(info.get("weaken_dmg", 0)) > 0:
		return "runi_void"
	if icon_name == "meteor":
		return "runi_fire"
	if icon_name == "bolt":
		return "runi_void"
	if icon_name in ["sword", "dagger", "rage", "hammer"] or info.has("dmg") or info.has("execute"):
		return "runi_melee"
	return "runi_void"

func _card_art_texture(info: Dictionary, title_text: String) -> Texture2D:
	var art_file = _game._card_art_file(info, title_text)
	if _game.card_art_texture_cache.has(art_file):
		return _game.card_art_texture_cache[art_file] as Texture2D
	var art_path = "res://dark_fantasy_card_pack/illustrations/%s.png" % art_file
	if str(art_file).begins_with("glyph_"): art_path = "res://assets/ember/%s.webp" % art_file
	var loaded_art: Texture2D = null
	if ResourceLoader.exists(art_path):
		loaded_art = load(art_path) as Texture2D
	if loaded_art != null:
		_game.card_art_texture_cache[art_file] = loaded_art
	return loaded_art

func _card_frame_texture(rarity: String) -> Texture2D:
	var safe_rarity = rarity if rarity in ["common", "rare", "epic", "legendary"] else "common"
	var cache_key = "frame_" + safe_rarity
	if _game.card_art_texture_cache.has(cache_key):
		return _game.card_art_texture_cache[cache_key] as Texture2D
	var frame_path = "res://dark_fantasy_card_pack/frames/%s.png" % safe_rarity
	var loaded_frame: Texture2D = null
	if ResourceLoader.exists(frame_path):
		loaded_frame = load(frame_path) as Texture2D
	if loaded_frame != null:
		_game.card_art_texture_cache[cache_key] = loaded_frame
	return loaded_frame

func make_card_frame(info: Dictionary, title_text: String, show_affordability: bool = false, requested_size: Vector2 = Vector2(186, 260)) -> Button:
	var btn = Button.new()
	# Все элементы создаются в единой базовой сетке 186x260.
	# При любом размере масштабируется вся карта целиком.
	var base_card_size = Vector2(186, 260)
	var card_size = Vector2(maxf(90.0, requested_size.x), maxf(126.0, requested_size.y))
	btn.custom_minimum_size = card_size
	btn.size = card_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_contents = true
	btn.text = ""
	btn.pivot_offset = card_size * 0.5

	var face = Control.new()
	face.name = "CardFace"
	face.position = Vector2.ZERO
	face.size = base_card_size
	face.scale = Vector2(card_size.x / base_card_size.x, card_size.y / base_card_size.y)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.clip_contents = true
	btn.add_child(face)

	var is_upgraded = bool(info.get("is_up", false)) or title_text.ends_with("+")
	var rar = str(info.get("rarity", "common"))
	if not rar in ["common", "rare", "epic", "legendary"]:
		rar = "common"
	var rcol: Color = _game.RARITY_COLORS.get(rar, _game.RARITY_COLORS["common"])
	var card_cost = int(info.get("cost", 0))
	var is_curse = bool(info.get("curse", false))
	var can_afford = card_cost <= _game.energy and not is_curse

	# V80: у кнопки карты больше нет тёмного прямоугольника и тени под рамкой —
	# раньше он торчал из-за скруглённых углов PNG-рамки. Кнопка полностью прозрачна,
	# видно только саму карту (рамка + арт). Подсветка при наведении — мягкое свечение рамки.
	var sb = StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		btn.add_theme_stylebox_override(state, sb)

	# Иллюстрация сначала вписывается в клип-окно по принципу cover,
	# а затем рамка накладывается сверху. Масштаб равномерный — без деформации.
	var art_clip = Control.new()
	art_clip.name = "CardArtClip"
	art_clip.position = Vector2(32, 52)
	art_clip.size = Vector2(122, 129)
	art_clip.clip_contents = true
	art_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(art_clip)
	var art_texture: Texture2D = _game._card_art_texture(info, title_text)
	if art_texture == null:
		art_texture = _game.make_game_icon_art(title_text, "card", info.get("color", rcol), str(info.get("icon", "sword")))
	if art_texture != null:
		var art = Sprite2D.new()
		art.name = "CardIllustration"
		art.texture = art_texture
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.centered = false
		var cover_scale = maxf(art_clip.size.x / float(art_texture.get_width()), art_clip.size.y / float(art_texture.get_height()))
		art.scale = Vector2(cover_scale, cover_scale)
		var drawn_size = Vector2(art_texture.get_size()) * cover_scale
		art.position = Vector2((art_clip.size.x - drawn_size.x) * 0.5, (art_clip.size.y - drawn_size.y) * 0.5)
		art_clip.add_child(art)
	var seal_name := title_text.strip_edges().trim_suffix("+").to_lower()
	if COOP_SEALS.has(seal_name):
		var seal := TextureRect.new()
		seal.name = "CoopSeal"
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.position = Vector2(86, 93)
		seal.size = Vector2(31, 31)
		seal.texture = load("res://assets/ui/oath/seal_%02d.png" % int(COOP_SEALS[seal_name])) as Texture2D
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_clip.add_child(seal)

	# Рамка поверх арта: пиксельные края полностью закрывают стыки иллюстрации.
	var frame_texture: Texture2D = _game._card_frame_texture(rar)
	if frame_texture != null:
		var frame = Sprite2D.new()
		frame.name = "CardRarityFrame"
		frame.texture = frame_texture
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.centered = false
		frame.position = Vector2.ZERO
		frame.scale = Vector2(base_card_size.x / float(frame_texture.get_width()), base_card_size.y / float(frame_texture.get_height()))
		frame.z_index = 2
		face.add_child(frame)
	# Свечение рамки при наведении вместо прежней тёмной тени-прямоугольника.
	var hover_glow = Panel.new()
	hover_glow.name = "CardHoverGlow"
	hover_glow.position = Vector2(4, 4)
	hover_glow.size = base_card_size - Vector2(8, 8)
	var glow_sb := StyleBoxFlat.new()
	glow_sb.bg_color = Color(0, 0, 0, 0)
	glow_sb.set_corner_radius_all(10)
	glow_sb.shadow_color = Color(rcol.r, rcol.g, rcol.b, 0.55)
	glow_sb.shadow_size = 9
	hover_glow.add_theme_stylebox_override("panel", glow_sb)
	hover_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_glow.z_index = -1
	hover_glow.visible = false
	face.add_child(hover_glow)
	btn.mouse_entered.connect(func():
		if is_instance_valid(hover_glow):
			hover_glow.visible = true
	)
	btn.mouse_exited.connect(func():
		if is_instance_valid(hover_glow):
			hover_glow.visible = false
	)

	# V80: крупный значок-кристалл редкости убран — он перекрывал арт и выглядел как обрезка.
	# Редкость и так видна по цвету рамки.

	# Энергия — только цифра, без второго круга поверх рамки.
	# Центрированная по настоящему круглому гнезду (центр около 34x30 в сетке 186x260).
	var cost_label = Label.new()
	cost_label.name = "CardEnergyCostValue"
	cost_label.z_index = 8
	cost_label.text = str(card_cost)
	cost_label.position = Vector2(20, 16)
	cost_label.size = Vector2(28, 29)
	cost_label.add_theme_font_size_override("font_size", 20 if card_cost < 10 else 16)
	cost_label.add_theme_color_override("font_color", Color("fffaff") if not show_affordability or can_afford else Color("ffaaaa"))
	cost_label.add_theme_color_override("font_outline_color", Color("160d24"))
	cost_label.add_theme_constant_override("outline_size", 3)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_label.tooltip_text = "Стоимость энергии: %d" % card_cost
	face.add_child(cost_label)

	# Название находится строго внутри верхней плашки. RichTextLabel сохраняет заданную ширину
	# и переносит длинные названия, не расширяя карточку.
	var display_name = title_text
	if display_name.ends_with("+"):
		display_name = display_name.trim_suffix("+") + " ✦"
	var title = RichTextLabel.new()
	title.name = "CardTitle"
	title.position = Vector2(54, 20)
	title.size = Vector2(99, 28)
	title.fit_content = false
	title.scroll_active = false
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.bbcode_enabled = false
	title.text = display_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Для коротких названий используем 11 px, длинные — 10 px.
	# Оба размера проходят проверку по всем 205 названиям и остаются в плашке.
	var title_size = 11 if display_name.length() <= 14 else 10
	title.add_theme_font_size_override("normal_font_size", title_size)
	title.add_theme_color_override("default_color", Color("fff0d6"))
	title.add_theme_color_override("font_outline_color", Color("17101f"))
	title.add_theme_constant_override("outline_size", 2)
	title.add_theme_constant_override("line_separation", -2)
	title.clip_contents = true
	title.z_index = 8
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(title)

	# Полный оригинальный эффект из CARDS. Никаких сокращений, замены слов или отдельного
	# динамического текста поверх него. Фиксированный RichTextLabel переносит строки внутри плашки.
	var full_card_desc = str(info.get("desc", "")).strip_edges()
	full_card_desc = full_card_desc.replace("; ", "\n").replace(" · ", "\n")
	if full_card_desc.contains(" — "):
		full_card_desc = full_card_desc.replace(" — ", "\nУСЛОВИЕ: ")
	var desc = RichTextLabel.new()
	desc.name = "CardDescriptionText"
	desc.position = Vector2(25, 187)
	desc.size = Vector2(136, 51)
	desc.fit_content = false
	desc.scroll_active = false
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# V80: в руке числа урона/блока актуальные (с силой и снаряжением) и подсвечены цветом.
	var live_desc := str(info.get("desc_bbcode", ""))
	if bool(info.get("exhaust", false)):
		if not full_card_desc.to_lower().contains("сжигается"):
			full_card_desc = "Сжигается. " + full_card_desc
		if live_desc != "" and not live_desc.to_lower().contains("сжигается"):
			live_desc = "Сжигается. " + live_desc
	if live_desc != "":
		desc.bbcode_enabled = true
		var live_text: String = live_desc.strip_edges().replace("; ", "\n").replace(" · ", "\n")
		if live_text.contains(" — "):
			live_text = live_text.replace(" — ", "\nУСЛОВИЕ: ")
		desc.text = live_text
	else:
		desc.bbcode_enabled = false
		desc.text = full_card_desc
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# 12 px — основной читаемый размер. Только 5 самых длинных описаний
	# (свыше 54 символов) используют 10 px, чтобы сохранить полный оригинальный текст.
	var desc_size = 11 if full_card_desc.length() <= 54 and full_card_desc.count("\n") <= 1 else 10
	desc.add_theme_font_size_override("normal_font_size", desc_size)
	desc.add_theme_color_override("default_color", Color("fff8ff"))
	desc.add_theme_color_override("font_outline_color", Color("140d20"))
	desc.add_theme_constant_override("outline_size", 2)
	desc.add_theme_constant_override("line_separation", -2)
	desc.clip_contents = true
	desc.z_index = 8
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(desc)

	if is_upgraded:
		var upgraded_label = Label.new()
		upgraded_label.name = "CardUpgradeMark"
		upgraded_label.text = "✦"
		upgraded_label.position = Vector2(145, 183)
		upgraded_label.size = Vector2(16, 14)
		upgraded_label.z_index = 9
		upgraded_label.add_theme_font_size_override("font_size", 12)
		upgraded_label.add_theme_color_override("font_color", Color("c7f5de"))
		upgraded_label.add_theme_color_override("font_outline_color", Color("17101f"))
		upgraded_label.add_theme_constant_override("outline_size", 2)
		upgraded_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(upgraded_label)

	if show_affordability and not can_afford:
		btn.modulate = Color(0.78, 0.78, 0.82, 1.0)

	btn.tooltip_text = "%s%s\n%s\nРедкость: %s · Стоимость: %d%s" % [
		("✦ УЛУЧШЕНО\n" if is_upgraded else ""),
		title_text,
		str(info.get("desc", "")),
		str(_game.RARITY_NAMES.get(rar, "Обычная")),
		card_cost,
		" · Недостаточно энергии" if show_affordability and not can_afford and not is_curse else (" · Проклятие" if is_curse else "")
	]
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			var hover_tint = Color(0.97, 0.97, 0.94, 1.0) if bool(btn.get_meta("hand_dimmed", false)) else Color(1.08, 1.06, 1.02, 1.0)
			btn.z_index = 100
			var hover_tween = _game.create_tween().set_parallel(true)
			hover_tween.tween_property(btn, "modulate", hover_tint, 0.10)
			hover_tween.tween_property(btn, "scale", Vector2(1.07, 1.07), 0.12)
	)
	btn.mouse_exited.connect(func() -> void:
		var hand_tint = Color(0.68, 0.68, 0.74, 1.0) if bool(btn.get_meta("hand_unaffordable", false)) else Color(0.86, 0.87, 0.91, 1.0)
		var base_tint = hand_tint if bool(btn.get_meta("hand_dimmed", false)) else (Color(0.68, 0.68, 0.74, 1.0) if show_affordability and not can_afford else Color.WHITE)
		btn.z_index = int(btn.get_meta("hand_base_z", 2))
		var restore_tween = _game.create_tween().set_parallel(true)
		restore_tween.tween_property(btn, "modulate", base_tint, 0.12)
		restore_tween.tween_property(btn, "scale", Vector2.ONE, 0.12)
	)
	return btn

func make_achievement_emblem_texture(achievement_id: String) -> Texture2D:
	var icon_name := "rune_medallion"
	var icon_tint := Color("b39bd1")
	if achievement_id == "first_blood":
		icon_name = "blood_sword"; icon_tint = Color("e45d70")
	elif achievement_id == "boss_slayer":
		icon_name = "skull_blade"; icon_tint = Color("c6b6d8")
	elif achievement_id == "boss_x3":
		icon_name = "three_skulls"; icon_tint = Color("c18be9")
	elif achievement_id == "rich":
		icon_name = "coin_purse"; icon_tint = Color("e3bd5c")
	elif achievement_id == "cursed":
		icon_name = "cursed_rune"; icon_tint = Color("bb6ddb")
	elif achievement_id == "collector":
		icon_name = "treasure_chest"; icon_tint = Color("d7a65a")
	elif achievement_id == "friend" or achievement_id == "companion_1":
		icon_name = "single_companion"; icon_tint = Color("e8bf87")
	elif achievement_id == "upgrader":
		icon_name = "blacksmith_hammer"; icon_tint = Color("a9bde2")
	elif achievement_id == "survivor":
		icon_name = "shield"; icon_tint = Color("75b8e4")
	elif achievement_id == "clean":
		icon_name = "clean_heart"; icon_tint = Color("e6d6bc")
	elif achievement_id == "story_start":
		icon_name = "lantern"; icon_tint = Color("e4b85e")
	elif achievement_id == "boss_2":
		icon_name = "crossed_blades"; icon_tint = Color("a8c6f0")
	elif achievement_id == "boss_4":
		icon_name = "four_skulls"; icon_tint = Color("b9a6d7")
	elif achievement_id == "boss_8":
		icon_name = "crown_skull"; icon_tint = Color("e2bd73")
	elif achievement_id == "floor_100":
		icon_name = "castle_tower"; icon_tint = Color("b5a0e8")
	elif achievement_id == "ending_good":
		icon_name = "sun_crown"; icon_tint = Color("f0d47a")
	elif achievement_id == "ending_true":
		icon_name = "true_light"; icon_tint = Color("f2e6ff")
	elif achievement_id == "ending_neutral":
		icon_name = "balance_scales"; icon_tint = Color("b7bdd0")
	elif achievement_id == "ending_bad":
		icon_name = "broken_crown"; icon_tint = Color("bb8294")
	elif achievement_id == "ending_dark":
		icon_name = "abyss_eye"; icon_tint = Color("a66bd1")
	elif achievement_id == "relic_5":
		icon_name = "relic_chest"; icon_tint = Color("c8a56a")
	elif achievement_id == "relic_10":
		icon_name = "relic_gem"; icon_tint = Color("74c4e8")
	elif achievement_id == "relic_20":
		icon_name = "relic_crown"; icon_tint = Color("d9b4f2")
	elif achievement_id == "companion_3":
		icon_name = "three_companions"; icon_tint = Color("91c69d")
	elif achievement_id == "companion_5":
		icon_name = "five_companions"; icon_tint = Color("b5a1df")
	elif achievement_id == "quest_done":
		icon_name = "sealed_scroll"; icon_tint = Color("c8a66d")
	elif achievement_id == "quest_3":
		icon_name = "three_scrolls"; icon_tint = Color("d6b87d")
	elif achievement_id == "quest_all":
		icon_name = "open_codex"; icon_tint = Color("b9a3df")
	elif achievement_id == "cards_50":
		icon_name = "single_card"; icon_tint = Color("8caee8")
	elif achievement_id == "cards_100":
		icon_name = "twin_cards"; icon_tint = Color("ad91e0")
	elif achievement_id == "cards_200":
		icon_name = "card_stack"; icon_tint = Color("d3b8f4")
	elif achievement_id == "equip_10":
		icon_name = "helmet"; icon_tint = Color("9eb5d7")
	elif achievement_id == "equip_30":
		icon_name = "armor"; icon_tint = Color("a6a4c8")
	elif achievement_id == "equip_54":
		icon_name = "armory"; icon_tint = Color("d6b47a")
	elif achievement_id == "legendary_1":
		icon_name = "gold_card"; icon_tint = Color("f0d078")
	elif achievement_id == "legendary_5":
		icon_name = "five_gold_cards"; icon_tint = Color("f3c45f")
	elif achievement_id == "talent_1":
		icon_name = "sprout"; icon_tint = Color("82c78b")
	elif achievement_id == "talent_all":
		icon_name = "tree_of_paths"; icon_tint = Color("a4d49b")
	elif achievement_id == "floor_15":
		icon_name = "stone_ladder"; icon_tint = Color("8eb6d9")
	elif achievement_id == "floor_20":
		icon_name = "mountain_peak"; icon_tint = Color("9daddf")
	elif achievement_id == "floor_50":
		icon_name = "high_tower"; icon_tint = Color("b9a0e6")
	elif achievement_id == "no_damage":
		icon_name = "crystal_heart"; icon_tint = Color("7bd7d1")
	elif achievement_id == "one_turn":
		icon_name = "lightning_bolt"; icon_tint = Color("eacb68")
	return make_game_icon_art(icon_name, "achievement", icon_tint, "achievement_" + achievement_id)

func _potion_art_texture(potion_info: Dictionary) -> Texture2D:
	# First ask the art library for the exact bottle PNG; the preload map is a safe fallback.
	var art_texture = _game.PotionArt.get_texture(potion_info)
	if art_texture != null:
		return art_texture
	var icon_key = str(potion_info.get("icon", "heart"))
	var preloaded_texture = _game.POTION_ICON_TEXTURES.get(icon_key)
	if preloaded_texture is Texture2D:
		return preloaded_texture as Texture2D
	return _game.make_game_icon_art("Зелье", "potion", Color(potion_info.get("color", Color("b48ada"))), icon_key)

func _potion_pixel_icon_texture(potion_info: Dictionary) -> Texture2D:
	var icon_key = str(potion_info.get("icon", "potion"))
	if not _game.ICON_MAPS.has(icon_key):
		icon_key = "potion"
	var tint: Color = potion_info.get("color", Color("d8d2bb"))
	var cache_key = "potion_pixel:%s:%s" % [icon_key, tint.to_html()]
	if _game.visual_texture_cache.has(cache_key):
		return _game.visual_texture_cache[cache_key] as Texture2D
	var texture = _game.pixel_texture(_game.ICON_MAPS[icon_key], {"X": tint})
	_game.visual_texture_cache[cache_key] = texture
	return texture


## V68: дуга удара перед Руни (картинка slash.png, если её нет — просто ничего не рисуем).
func _spawn_slash_effect() -> void:
	if _game.player_visual == null or not is_instance_valid(_game.player_visual):
		return
	var tex = _game._load_pixel_png("res://assets/fx/v68/slash.png")
	if tex == null:
		return
	var fx := Sprite2D.new()
	fx.texture = tex
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var k: float = 170.0 / maxf(1.0, float(tex.get_height()))
	fx.scale = Vector2(k * 0.6, k * 0.6)
	fx.position = Vector2(150, -120)
	fx.modulate = Color(1, 1, 1, 0.0)
	fx.z_index = 4
	_game.player_visual.add_child(fx)
	var tw = _game.create_tween()
	tw.tween_property(fx, "modulate:a", 1.0, 0.05)
	tw.parallel().tween_property(fx, "scale", Vector2(k, k), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.14)
	tw.tween_callback(fx.queue_free)


## V68: спутники больше не «картинка рядом» — у каждого своя живая анимация по роли.
## Дыхание (масштаб), покачивание вверх-вниз и лёгкий наклон; у каждого свой темп и сдвиг по фазе.
func _animate_companion(spr: Sprite2D, role: String, idx: int) -> void:
	if spr == null or not is_instance_valid(spr):
		return
	var base_pos: Vector2 = spr.position
	var base_scale: Vector2 = spr.scale
	var period: float = 1.5 + float(idx) * 0.17
	var bob: float = 5.0
	var tilt: float = 0.03
	match role:
		"atk": period = 1.2 + float(idx) * 0.15; bob = 7.0; tilt = 0.05      # лучница: порхающая, лёгкая
		"block": period = 2.0 + float(idx) * 0.15; bob = 3.0; tilt = 0.015  # щитоносец: тяжёлое дыхание
		"heal": period = 1.7 + float(idx) * 0.15; bob = 6.0; tilt = 0.04    # целительница: плавное парение
		"rage": period = 1.0 + float(idx) * 0.15; bob = 4.0; tilt = 0.07     # берсерк: нервное покачивание
		"energy": period = 1.4 + float(idx) * 0.15; bob = 8.0; tilt = 0.03   # магичка: парит выше
	var tw := spr.create_tween().set_loops()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(spr, "position:y", base_pos.y - bob, period * 0.5)
	tw.parallel().tween_property(spr, "scale", base_scale * Vector2(1.0, 1.04), period * 0.5)
	tw.parallel().tween_property(spr, "rotation", tilt, period * 0.5)
	tw.tween_property(spr, "position:y", base_pos.y, period * 0.5)
	tw.parallel().tween_property(spr, "scale", base_scale, period * 0.5)
	tw.parallel().tween_property(spr, "rotation", -tilt, period * 0.5)

## Анимация спутника в момент применения способности (вызывается из combat_system).
## role — тип способности (atk/block/heal/rage/energy); target_x — куда смотрит стрела/удар.
func pulse_companion(index: int, role: String = "") -> void:
	if index < 0 or index >= _game.companion_sprites.size():
		return
	var root = _game.companion_sprites[index]
	if root == null or not is_instance_valid(root):
		return
	var body := root.get_node_or_null("Body") as Sprite2D
	if body == null:
		return
	var base_x: float = root.position.x
	var base_y: float = root.position.y
	# Прыжок-подбадривание и яркая вспышка в цвет способности.
	var tint := Color(1.5, 1.5, 1.3, 1.0)
	var ring_color := Color(1.0, 1.0, 1.0, 0.55)
	match role:
		"atk": tint = Color(1.6, 1.4, 0.9, 1.0); ring_color = Color(1.0, 0.82, 0.35, 0.65)
		"block": tint = Color(1.0, 1.25, 1.7, 1.0); ring_color = Color(0.45, 0.75, 1.0, 0.65)
		"heal": tint = Color(1.0, 1.6, 1.15, 1.0); ring_color = Color(0.45, 1.0, 0.6, 0.65)
		"rage": tint = Color(1.8, 0.95, 0.85, 1.0); ring_color = Color(1.0, 0.35, 0.25, 0.65)
		"energy": tint = Color(1.35, 1.1, 1.8, 1.0); ring_color = Color(0.75, 0.55, 1.0, 0.65)
	var tw = _game.create_tween()
	if role == "atk" or role == "rage":
		# Рывок вперёд (к врагам) и возврат.
		tw.tween_property(root, "position:x", base_x + 34.0, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "position:x", base_x, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(root, "position:y", base_y - 16.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "position:y", base_y, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var flash = _game.create_tween()
	flash.tween_property(body, "modulate", tint, 0.08)
	flash.tween_property(body, "modulate", Color(1, 1, 1, 1), 0.30)
	# Кольцо энергии у ног: расширяется и гаснет.
	var ring := Polygon2D.new()
	ring.polygon = _game.circle(30, 24)
	ring.scale = Vector2(0.6, 0.16)
	ring.position = Vector2(0, 2)
	ring.color = ring_color
	root.add_child(ring)
	var rtw = _game.create_tween()
	rtw.tween_property(ring, "scale", Vector2(2.6, 0.7), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rtw.parallel().tween_property(ring, "modulate:a", 0.0, 0.45)
	rtw.tween_callback(ring.queue_free)
	# Снаряд лучницы: быстрая стрела летит вправо, к врагам.
	if role == "atk":
		var arrow := Line2D.new()
		arrow.width = 4.0
		arrow.default_color = Color(1.0, 0.9, 0.5, 0.95)
		arrow.points = PackedVector2Array([Vector2(0, 0), Vector2(26, 0)])
		arrow.position = Vector2(20, -92)
		root.add_child(arrow)
		var atw = _game.create_tween()
		atw.tween_property(arrow, "position:x", 520.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		atw.parallel().tween_property(arrow, "modulate:a", 0.0, 0.28)
		atw.tween_callback(arrow.queue_free)
	# Целительница/магичка: всплывают искры вверх.
	if role == "heal" or role == "energy":
		for n in 4:
			var spark := Polygon2D.new()
			spark.polygon = _game.circle(4, 8)
			spark.color = Color(ring_color.r, ring_color.g, ring_color.b, 0.9)
			spark.position = Vector2(-30.0 + 20.0 * float(n), -60.0 - 10.0 * float(n % 2))
			root.add_child(spark)
			var stw = _game.create_tween()
			stw.tween_property(spark, "position:y", spark.position.y - 70.0, 0.7).set_delay(0.06 * float(n))
			stw.parallel().tween_property(spark, "modulate:a", 0.0, 0.7).set_delay(0.06 * float(n))
			stw.tween_callback(spark.queue_free)
