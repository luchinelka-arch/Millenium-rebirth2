extends RefCounted

# Usage from the game script:
# const PotionArt = preload("res://potion_art_library.gd")
# PotionArt.apply_to(texture_rect, potion_info)
const ART_DIR := "res://assets/potions/"

const ICON_TO_ART := {
	"poison": "potion_poison",
	"bolt": "potion_energy",
	"heart": "potion_healing",
	"rage": "potion_strength",
	"weak": "potion_smoke",
	"shield": "potion_shield",
	"shield2": "potion_shield2",
	"dagger": "potion_dagger",
	"flame": "potion_fire",
	"sword": "potion_sword",
	"ice": "potion_ice",
	"pierce": "potion_pierce",
}

static func get_art_path(potion_info: Dictionary) -> String:
	var icon_key := str(potion_info.get("icon", "heart"))
	var art_file := str(ICON_TO_ART.get(icon_key, "potion_healing"))
	return ART_DIR + art_file + ".png"

static var _texture_cache: Dictionary = {}

static func get_texture(potion_info: Dictionary) -> Texture2D:
	var path := get_art_path(potion_info)
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		push_warning("Potion illustration not found: " + path)
		return null
	var loaded_texture := load(path) as Texture2D
	if loaded_texture != null:
		_texture_cache[path] = loaded_texture
	return loaded_texture

static func apply_to(target: TextureRect, potion_info: Dictionary) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var tex := get_texture(potion_info)
	if tex == null:
		return false
	target.texture = tex
	target.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	target.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	target.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return true
