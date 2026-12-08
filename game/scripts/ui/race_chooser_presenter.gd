class_name RuniRaceChooserPresenter
extends RefCounted

## Race selection UI. Race data, rarity weights, starter effects and talent progression
## remain owned by the existing game data/services; this presenter only renders them.

const RACE_BACKGROUND: Texture2D = preload("res://assets/ui/runi_v55/race_castle_background.png")
# Amethyst portrait framing and quiet engraved details keep the selection screen cohesive.
const PORTRAIT_VIGNETTE: Texture2D = preload("res://assets/ui/race_arcane/portrait_vignette_v2.png")
const PORTRAIT_FEATHER_SHADER: Shader = preload("res://assets/ui/race_arcane/race_portrait_feather.gdshader")
const CORNER_TL: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament.png")
const CORNER_TR: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament_tr.png")
const CORNER_BL: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament_bl.png")
const CORNER_BR: Texture2D = preload("res://assets/ui/race_arcane/corner_ornament_br.png")
const RACE_NAMEPLATE: Texture2D = preload("res://assets/ui/race_arcane/race_nameplate.png")
const VELVET_DETAIL_SURFACE: Texture2D = preload("res://assets/ui/race_arcane/velvet_detail_surface_v3.png")
const MINI_RUNE_DIVIDER: Texture2D = preload("res://assets/ui/race_arcane/mini_rune_divider.png")
const BRANCH_VELVET_SURFACE: Texture2D = preload("res://assets/ui/race_arcane/branch_velvet_surface.png")
const DETAIL_SPINE: Texture2D = preload("res://assets/ui/race_arcane/detail_spine.png")
const ORNATE_DIVIDER: Texture2D = preload("res://assets/ui/race_arcane/ornate_divider.png")
const AMETHYST_GEM: Texture2D = preload("res://assets/ui/race_arcane/amethyst_gem.png")
const PORTRAIT_BACKDROP: Texture2D = preload("res://assets/ui/race_arcane/portrait_atmospheric_backdrop.png")
const VELVET_DETAIL_SURFACE_V5: Texture2D = preload("res://assets/ui/race_arcane/velvet_detail_surface_v6.png")
const SETTINGS_MEDALLION: Texture2D = preload("res://assets/ui/race_arcane/settings_medallion.png")
const SETTINGS_R_GEAR_ART: Texture2D = preload("res://assets/ui/map_v40_19/ui_settings_gear.png")
# Original amethyst button artwork generated for this interface; no yellow-gold plates.
const BUTTON_REROLL_ART: Texture2D = preload("res://assets/ui/race_arcane/race_button_reroll_generated.png")
const BUTTON_BOOK_ART: Texture2D = preload("res://assets/ui/race_arcane/race_button_book_generated.png")
const BUTTON_CONFIRM_ART: Texture2D = preload("res://assets/ui/race_arcane/race_button_confirm_generated.png")
const REROLL_AMETHYST_ICON: Texture2D = preload("res://assets/ui/race_arcane/icon_reroll_amethyst.svg")
const BOOK_AMETHYST_ICON: Texture2D = preload("res://assets/ui/race_arcane/icon_book_amethyst.svg")
const GENERIC_BONUS_ICON: Texture2D = preload("res://assets/ui/runi_v55/icons/bonus_rune.svg")

const DESIGN_SIZE := Vector2(1920.0, 1080.0)
const CARD_SIZE := Vector2(350.0, 580.0)
const CARD_ORIGINS := [Vector2(60.0, 224.0), Vector2(420.0, 224.0), Vector2(780.0, 224.0)]
const DETAIL_PANEL_POSITION := Vector2(1180.0, 210.0)
const DETAIL_PANEL_SIZE := Vector2(680.0, 620.0)
const RARITY_TITLES := {
	"common": "ОБЫЧНАЯ",
	"uncommon": "НЕОБЫЧНАЯ",
	"rare": "РЕДКАЯ",
	"epic": "ЭПИЧЕСКАЯ",
	"legendary": "ЛЕГЕНДАРНАЯ",
}
const RARITY_COLORS := {
	"common": Color("c8bdce"),
	"uncommon": Color("b7c1ad"),
	"rare": Color("aeb4d2"),
	"epic": Color("c0a3d8"),
	"legendary": Color("d5b987"),
}

var _game: Variant
var _overlay: Control
var _canvas: Control
var _selected_race := ""
var _race_buttons: Dictionary = {}
var _cards_root: Control
var _detail_root: Control
var _detail_dynamic: Control
var _reroll_button: Button
var _reroll_count_label: Label
var _transparent_texture: Texture2D
var _viewport_size := DESIGN_SIZE
var _global_settings_was_visible := true
var _selection_sweep_texture: Texture2D
var _selection_spark_texture: Texture2D
var _reroll_in_progress := false

func configure(game: Variant) -> void:
	_game = game

func _show_race_chooser_impl() -> void:
	_game.busy = true
	if _game.global_settings_button != null and is_instance_valid(_game.global_settings_button):
		_global_settings_was_visible = _game.global_settings_button.visible
		_game.global_settings_button.visible = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = true

	# The run lifecycle clears race_offers at the start of a new run. Roll only
	# when no valid three-offer set is already present (for example after restoring UI).
	if not _has_three_valid_offers():
		_game.race_offers = _game._roll_race_offers()

	_viewport_size = _game.get_viewport_rect().size
	_overlay = _game._create_modal_screen("RaceSelectionScreen", Color(0, 0, 0, 0), 180)
	_overlay.name = "RaceSelectionScreen"
	_overlay.set_meta("race_selection_screen", true)
	_overlay.set_meta("escape_closable", false)
	_overlay.set_meta("escape_action", Callable(_game, "_return_to_title_after_race_cancel"))
	_overlay.set_meta("runi_keep_legacy_skin", true)
	_game._mount_primary_ui_layer(_overlay)
	_game.settings_panel = _overlay
	_selected_race = str(_game.race_offers[0])
	_race_buttons.clear()
	_transparent_texture = _make_transparent_texture()

	var background := TextureRect.new()
	background.name = "RaceSelectionCastleBackground"
	background.texture = RACE_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(background)

	var background_tint := ColorRect.new()
	background_tint.name = "RaceSelectionReadabilityTint"
	background_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The castle remains atmospheric, but the art no longer competes with the text.
	background_tint.color = Color(0.010, 0.008, 0.026, 0.44)
	background_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(background_tint)

	_canvas = Control.new()
	_canvas.name = "RaceSelectionPCLayout"
	_canvas.size = DESIGN_SIZE
	_canvas.set_meta("runi_keep_legacy_skin", true)
	_overlay.add_child(_canvas)
	_apply_canvas_transform()
	_overlay.resized.connect(_apply_canvas_transform)

	_build_header()
	_build_race_cards()
	_build_detail_panel()
	_build_footer()
	_build_settings_button()

func _has_three_valid_offers() -> bool:
	if _game.race_offers.size() != 3:
		return false
	var seen: Array[String] = []
	for offer in _game.race_offers:
		var race_name := str(offer)
		if not _game.RACES.has(race_name) or seen.has(race_name):
			return false
		seen.append(race_name)
	return true

func _portrait_texture_for_race(race_name: String) -> Texture2D:
	return _game._race_art_texture(race_name)

func _make_transparent_texture() -> Texture2D:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(image)

func _apply_canvas_transform() -> void:
	if _canvas == null or not is_instance_valid(_canvas):
		return
	var viewport: Vector2 = _game.get_viewport_rect().size if _game != null else _viewport_size
	var scale_factor := minf(viewport.x / DESIGN_SIZE.x, viewport.y / DESIGN_SIZE.y)
	_canvas.scale = Vector2.ONE * scale_factor
	_canvas.position = Vector2((viewport.x - DESIGN_SIZE.x * scale_factor) * 0.5, (viewport.y - DESIGN_SIZE.y * scale_factor) * 0.5)

func _build_header() -> void:
	# Typography floats over the castle; only a fine engraved flourish anchors it.
	var title := _add_label(_canvas, "ВЫБОР РАСЫ", Rect2(560, 20, 800, 60), 44, Color("ead6b9"), HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, true)
	title.name = "RaceSelectionTitle"
	var subtitle := _add_label(_canvas, "ВЫБЕРИТЕ СВОЮ РАСУ И УЗНАЙТЕ ЕЁ ОСОБЕННОСТИ", Rect2(520, 79, 880, 28), 16, Color("d5c9df"), HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, false)
	subtitle.name = "RaceSelectionSubtitle"
	var ornament := _add_texture(_canvas, ORNATE_DIVIDER, Rect2(740, 111, 440, 22), -1)
	ornament.name = "RaceSelectionHeaderFiligree"
	# No floating crest above the title: the heading remains clean and readable.

func _build_race_cards() -> void:
	if _cards_root != null and is_instance_valid(_cards_root):
		_cards_root.free()
	_cards_root = Control.new()
	_cards_root.name = "ThreeRaceOfferCards"
	_cards_root.position = Vector2.ZERO
	_cards_root.size = Vector2(900.0, 810.0)
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards_root.z_index = 0
	_canvas.add_child(_cards_root)
	_race_buttons.clear()

	for index in range(3):
		var race_name := str(_game.race_offers[index])
		var race_data: Dictionary = _game.RACES[race_name]
		var rarity_key := str(race_data.get("rarity", "common"))
		var rarity_color: Color = RARITY_COLORS.get(rarity_key, RARITY_COLORS["common"])

		var card := TextureButton.new()
		card.name = "RaceOffer_%d" % (index + 1)
		card.position = CARD_ORIGINS[index]
		card.size = CARD_SIZE
		card.custom_minimum_size = CARD_SIZE
		card.ignore_texture_size = true
		card.stretch_mode = TextureButton.STRETCH_SCALE
		card.texture_normal = _transparent_texture
		card.texture_hover = _transparent_texture
		card.texture_pressed = _transparent_texture
		card.texture_disabled = _transparent_texture
		card.texture_focused = _transparent_texture
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.set_meta("runi_keep_legacy_skin", true)
		card.set_meta("race_name", race_name)
		card.tooltip_text = "%s\n%s\nРедкость: %s" % [race_name, str(race_data.get("desc", "")), str(RARITY_TITLES.get(rarity_key, "ОБЫЧНАЯ"))]
		card.add_theme_stylebox_override("normal", _card_stylebox(false, "normal"))
		card.add_theme_stylebox_override("hover", _card_stylebox(false, "hover"))
		card.add_theme_stylebox_override("pressed", _card_stylebox(false, "pressed"))
		card.add_theme_stylebox_override("disabled", _card_stylebox(false, "disabled"))
		card.add_theme_stylebox_override("focus", _card_stylebox(false, "hover"))
		card.pressed.connect(_on_race_card_pressed.bind(race_name))
		_cards_root.add_child(card)
		_race_buttons[race_name] = card

		# Quiet depth behind the artwork replaces the old frame stack.
		var shadow := Panel.new()
		shadow.name = "PortraitGlassShadow"
		shadow.position = Rect2(-2, -2, 354, 584).position
		shadow.size = Vector2(354, 584)
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shadow_style := StyleBoxFlat.new()
		shadow_style.bg_color = Color(0.018, 0.012, 0.035, 0.34)
		shadow_style.border_color = Color(0.68, 0.58, 0.76, 0.08)
		shadow_style.set_border_width_all(1)
		shadow_style.set_corner_radius_all(9)
		shadow_style.shadow_color = Color(0.01, 0.0, 0.025, 0.42)
		shadow_style.shadow_size = 6
		shadow_style.shadow_offset = Vector2(0, 5)
		shadow.add_theme_stylebox_override("panel", shadow_style)
		card.add_child(shadow)
		shadow.z_index = -6

		var portrait_clip := Control.new()
		portrait_clip.name = "PortraitClip"
		portrait_clip.position = Vector2(5, 5)
		portrait_clip.size = Vector2(340, 570)
		portrait_clip.clip_contents = true
		portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait_clip)

		var portrait := TextureRect.new()
		portrait.name = "RacePortrait"
		portrait.texture = _portrait_texture_for_race(race_name)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		var portrait_material := ShaderMaterial.new()
		portrait_material.shader = PORTRAIT_FEATHER_SHADER
		portrait.material = portrait_material
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_clip.add_child(portrait)

		var vignette := _add_texture(portrait_clip, PORTRAIT_VIGNETTE, Rect2(0, 462, 340, 108), 2)
		vignette.name = "PortraitBottomVignette"
		vignette.modulate = Color(0.78, 0.70, 0.88, 0.78)

		# Thin amethyst outline: it frames the artwork without covering the portrait.
		var outline := Panel.new()
		outline.name = "RaceCardOutline"
		outline.position = Vector2(2, 2)
		outline.size = CARD_SIZE - Vector2(4, 4)
		outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outline.z_index = 4
		var outline_style := StyleBoxFlat.new()
		outline_style.bg_color = Color(0, 0, 0, 0)
		outline_style.border_color = Color("c59bff", 0.88) if race_name == _selected_race else Color("aa9bbc", 0.34)
		outline_style.set_border_width_all(2 if race_name == _selected_race else 1)
		outline_style.set_corner_radius_all(8)
		outline_style.shadow_color = Color(0.55, 0.24, 0.88, 0.24 if race_name == _selected_race else 0.02)
		outline_style.shadow_size = 5 if race_name == _selected_race else 0
		outline.add_theme_stylebox_override("panel", outline_style)
		card.add_child(outline)
		var top_gem := _add_texture(card, AMETHYST_GEM, Rect2(164, -8, 22, 25), 9)
		top_gem.name = "RaceCardTopGem"
		top_gem.modulate = Color("e6c6ff", 0.95) if race_name == _selected_race else Color("b89bd8", 0.24)

		# A quiet, integrated caption replaces the old gold button-shaped nameplate.
		var nameplate := ColorRect.new()
		nameplate.name = "RaceNameplate"
		nameplate.position = Vector2(8, 492)
		nameplate.size = Vector2(324, 66)
		nameplate.color = Color(0.012, 0.008, 0.028, 0.34)
		nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nameplate)
		nameplate.z_index = 5
		var race_title := _add_label(card, race_name, Rect2(18, 495, 304, 28), 19, Color("f0e7ff") if race_name == _selected_race else Color("e4dbe9"), HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, true)
		race_title.name = "RaceName"
		race_title.z_index = 7
		race_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		race_title.clip_text = false
		_fit_single_line_label(race_title, race_name, 292, 15)

		var rarity_gem := _add_texture(card, AMETHYST_GEM, Rect2(116, 530, 9, 11), 6)
		rarity_gem.name = "RarityGem"
		rarity_gem.modulate = Color(rarity_color.r, rarity_color.g, rarity_color.b, 0.92)
		var rarity_label := _add_label(card, str(RARITY_TITLES.get(rarity_key, rarity_key.to_upper())), Rect2(132, 526, 168, 20), 11, rarity_color, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, false)
		rarity_label.name = "RaceRarity"
		rarity_label.z_index = 7
		rarity_label.clip_text = false

		_update_race_card_state(race_name, race_name == _selected_race)
		_animate_card_entrance(card, index)

func _build_detail_panel() -> void:
	_detail_root = Control.new()
	_detail_root.name = "SelectedRaceInformationPanel"
	_detail_root.position = DETAIL_PANEL_POSITION
	_detail_root.size = DETAIL_PANEL_SIZE
	_detail_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_detail_root)
	var velvet := TextureRect.new()
	velvet.name = "SelectedRaceVelvetTexture"
	velvet.texture = VELVET_DETAIL_SURFACE_V5
	velvet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velvet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	velvet.stretch_mode = TextureRect.STRETCH_SCALE
	velvet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	velvet.modulate = Color(0.82, 0.73, 0.96, 0.44)
	velvet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_root.add_child(velvet)

	var glass := Panel.new()
	glass.name = "SelectedRaceGlassSurface"
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass_style := _glass_panel_style(false, 18)
	glass_style.bg_color = Color(0.018, 0.012, 0.035, 0.47)
	glass_style.border_color = Color(0.66, 0.50, 0.90, 0.30)
	glass_style.shadow_color = Color(0.015, 0.004, 0.034, 0.46)
	glass_style.shadow_size = 11
	glass.add_theme_stylebox_override("panel", glass_style)
	_detail_root.add_child(glass)

	# The dossier stays almost frameless; content separators carry the hierarchy.
	_update_detail_panel()

func _update_detail_panel() -> void:
	if _detail_root == null or not is_instance_valid(_detail_root):
		return
	if _detail_dynamic != null and is_instance_valid(_detail_dynamic):
		_detail_dynamic.free()
	_detail_dynamic = Control.new()
	_detail_dynamic.name = "SelectedRaceDynamicDetails"
	_detail_dynamic.position = Vector2.ZERO
	_detail_dynamic.size = _detail_root.size
	_detail_dynamic.z_index = 2
	_detail_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_root.add_child(_detail_dynamic)

	var race_data: Dictionary = _game.RACES.get(_selected_race, {})
	var rarity_key := str(race_data.get("rarity", "common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity_key, RARITY_COLORS["common"])
	var heritage_name := _heritage_value(str(_game._race_heritage(_selected_race)))
	var crown: Dictionary = _game._race_crown_definition(_selected_race)
	var race_eff: Dictionary = race_data.get("eff", {})

	var title := _add_label(_detail_dynamic, _selected_race, Rect2(38, 24, 604, 50), 38, Color("ead4b4"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, true)
	title.name = "SelectedRaceTitle"
	title.clip_text = false
	_fit_single_line_label(title, _selected_race, 592, 23)

	var rarity_gem := _add_texture(_detail_dynamic, AMETHYST_GEM, Rect2(40, 78, 15, 18), 1)
	rarity_gem.name = "SelectedRaceRarityGem"
	rarity_gem.modulate = rarity_color
	var rarity_label := _add_label(_detail_dynamic, str(RARITY_TITLES.get(rarity_key, rarity_key.to_upper())), Rect2(66, 76, 250, 24), 15, rarity_color, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, true)
	rarity_label.name = "SelectedRaceRarity"

	_add_soft_divider(_detail_dynamic, "SelectedRaceDividerOne", 38, 112, 604)
	var heritage_heading := _add_label(_detail_dynamic, "НАСЛЕДИЕ", Rect2(40, 130, 580, 20), 13, Color("b9a7c7"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, true)
	heritage_heading.name = "SelectedRaceHeritageHeading"
	var heritage_label := _add_label(_detail_dynamic, heritage_name, Rect2(40, 152, 580, 34), 23, Color("eee2d5"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, true)
	heritage_label.name = "SelectedRaceHeritage"
	heritage_label.clip_text = false

	_add_soft_divider(_detail_dynamic, "SelectedRaceDividerTwo", 38, 200, 604)
	var passive_heading := _add_label(_detail_dynamic, "ПАССИВНАЯ ОСОБЕННОСТЬ", Rect2(40, 217, 580, 22), 14, Color("bca7d6"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, true)
	passive_heading.name = "SelectedRacePassiveHeading"
	var passive_name_text := str(crown.get("name", "Особенность наследия"))
	var passive_name := _add_label(_detail_dynamic, passive_name_text, Rect2(40, 243, 580, 30), 20, Color("eee2d5"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, true)
	passive_name.name = "SelectedRacePassiveName"
	passive_name.clip_text = false
	_fit_single_line_label(passive_name, passive_name_text, 570, 15)
	var passive_desc_text := str(crown.get("desc", ""))
	var passive_desc_display := _wrap_ui_text(passive_desc_text, 64)
	var passive_desc := _add_label(_detail_dynamic, passive_desc_display, Rect2(40, 279, 580, 78), 16, Color("d6cbdc"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, false)
	passive_desc.name = "SelectedRacePassiveDescription"
	passive_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	passive_desc.size = Vector2(580, 78)
	passive_desc.clip_text = true
	_fit_wrapped_label(passive_desc, passive_desc_display, 16, 13)

	_add_soft_divider(_detail_dynamic, "SelectedRaceDividerThree", 38, 375, 604)
	var bonus_heading := _add_label(_detail_dynamic, "СТАРТОВЫЙ БОНУС", Rect2(40, 392, 580, 22), 14, Color("bca7d6"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, true)
	bonus_heading.name = "SelectedRaceBonusHeading"
	var bonus_icon := TextureRect.new()
	bonus_icon.name = "SelectedRaceBonusIcon"
	bonus_icon.texture = _game.CUSTOM_COIN_ART if race_eff.has("gold") else GENERIC_BONUS_ICON
	bonus_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bonus_icon.position = Vector2(40, 429)
	bonus_icon.size = Vector2(30, 30)
	bonus_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bonus_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bonus_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_dynamic.add_child(bonus_icon)
	var bonus_text_value := str(race_data.get("desc", ""))
	var bonus_text_display := _wrap_ui_text(bonus_text_value, 56)
	var bonus_text := _add_label(_detail_dynamic, bonus_text_display, Rect2(80, 426, 540, 84), 16, Color("eee5db"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, false)
	bonus_text.name = "SelectedRaceStarterBonus"
	bonus_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bonus_text.size = Vector2(540, 84)
	bonus_text.clip_text = true
	_fit_wrapped_label(bonus_text, bonus_text_display, 16, 13)

	var talents := _make_ornate_plate_button(_detail_dynamic, "КНИГА ТАЛАНТОВ", Rect2(26, 520, 306, 74), false, 15, BOOK_AMETHYST_ICON)
	talents.name = "RaceTalentsDetailsButton"
	talents.tooltip_text = "Просмотреть все таланты этого наследия"
	talents.pressed.connect(func() -> void:
		if _game != null and is_instance_valid(_overlay):
			_show_race_talent_preview(_selected_race, _overlay))

func _build_footer() -> void:
	# One clean control replaces the detached seal + unframed text + remote counter.
	var reroll := Button.new()
	reroll.name = "RaceRerollButton"
	reroll.position = Vector2(54, 824)
	reroll.size = Vector2(348, 106)
	reroll.custom_minimum_size = reroll.size
	reroll.text = "ПЕРЕБРОС РАС"
	reroll.alignment = HORIZONTAL_ALIGNMENT_CENTER
	reroll.icon = REROLL_AMETHYST_ICON
	reroll.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	reroll.add_theme_constant_override("icon_max_width", 22)
	reroll.add_theme_constant_override("h_separation", 10)
	reroll.add_theme_font_size_override("font_size", 15)
	reroll.add_theme_color_override("font_color", Color("eee8ff"))
	reroll.add_theme_color_override("font_hover_color", Color("ffffff"))
	reroll.add_theme_color_override("font_pressed_color", Color("c8b7e7"))
	reroll.focus_mode = Control.FOCUS_ALL
	reroll.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reroll.tooltip_text = "Один раз за забег можно заменить все три предложенные расы"
	reroll.set_meta("runi_keep_legacy_skin", true)
	_apply_generated_button_style(reroll, BUTTON_REROLL_ART, false)
	_canvas.add_child(reroll)
	_attach_button_micro_interactions(reroll, false)
	_reroll_button = reroll
	reroll.pressed.connect(_reroll_races)

	_reroll_count_label = _add_label(_canvas, "ОСТАЛАСЬ 1 ПОПЫТКА", Rect2(78, 938, 300, 18), 12, Color("c9bfdc"), HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, false)
	_reroll_count_label.name = "RerollCountLabel"
	_update_reroll_button_state()

	var confirm := _make_textured_button("ВЫБРАТЬ РАСУ", Rect2(1380, 836, 478, 124), true, 21)
	confirm.name = "ConfirmRaceSelection"
	confirm.tooltip_text = "Подтвердить выбор: %s" % _selected_race
	confirm.pressed.connect(func() -> void:
		if not _selected_race.is_empty():
			_game._pick_race(_selected_race, _overlay))

	var keyboard_hint := _add_label(_canvas, "ENTER — ВЫБРАТЬ РАСУ     ·     ESC — ГЛАВНОЕ МЕНЮ", Rect2(560, 1003, 800, 25), 14, Color("cfc3d9"), HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, false)
	keyboard_hint.name = "RaceSelectionKeyboardHint"

func _make_textured_button(text_value: String, rect: Rect2, primary: bool, font_size: int, icon_texture: Texture2D = null) -> Button:
	return _make_ornate_plate_button(_canvas, text_value, rect, primary, font_size, icon_texture)

func _make_ornate_plate_button(parent: Control, text_value: String, rect: Rect2, primary: bool, font_size: int, icon_texture: Texture2D = null) -> Button:
	# Button artwork is a single generated amethyst asset with a transparent edge.
	# Text and icon remain native Godot controls, so localisation and hit areas stay live.
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.custom_minimum_size = rect.size
	button.text = text_value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.icon = icon_texture
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width", 22 if icon_texture != null else 0)
	button.add_theme_constant_override("h_separation", 10)
	button.add_theme_font_size_override("font_size", font_size)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.set_meta("runi_keep_legacy_skin", true)
	button.set_meta("button_primary", primary)
	button.set_meta("ui_text", text_value)
	button.set_meta("button_skin", "generated_amethyst_primary" if primary else "generated_amethyst_secondary")
	button.tooltip_text = text_value
	_apply_generated_button_style(button, BUTTON_CONFIRM_ART if primary else BUTTON_BOOK_ART, primary)
	parent.add_child(button)
	_attach_button_micro_interactions(button, primary)
	return button

func _apply_generated_button_style(button: Button, art: Texture2D, primary: bool) -> void:
	var state_tints := {
		"normal": Color(1.0, 1.0, 1.0, 1.0),
		"hover": Color(1.10, 1.07, 1.18, 1.0),
		"pressed": Color(0.78, 0.75, 0.90, 1.0),
		"hover_pressed": Color(0.82, 0.78, 0.94, 1.0),
		"focus": Color(1.08, 1.05, 1.15, 1.0),
		"disabled": Color(0.48, 0.46, 0.58, 0.76),
	}
	for state in state_tints.keys():
		var style := StyleBoxTexture.new()
		style.texture = art
		style.modulate_color = state_tints[state]
		style.draw_center = true
		style.texture_margin_left = 0.0
		style.texture_margin_right = 0.0
		style.texture_margin_top = 0.0
		style.texture_margin_bottom = 0.0
		style.content_margin_left = 34.0 if not primary else 44.0
		style.content_margin_right = 34.0 if not primary else 44.0
		style.content_margin_top = 8.0
		style.content_margin_bottom = 8.0
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Color("f0eaff"))
	button.add_theme_color_override("font_hover_color", Color("ffffff"))
	button.add_theme_color_override("font_pressed_color", Color("cbbce8"))
	button.add_theme_color_override("font_disabled_color", Color("aaa0ba"))
	button.add_theme_color_override("font_outline_color", Color(0.035, 0.018, 0.065, 0.92))
	button.add_theme_constant_override("outline_size", 2)

func _attach_button_micro_interactions(button: Button, primary: bool) -> void:
	button.pivot_offset = button.size * 0.5
	button.mouse_entered.connect(func() -> void:
		if is_instance_valid(button):
			var tween := button.create_tween()
			tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(button, "scale", Vector2.ONE * (1.025 if primary else 1.018), 0.14)
	)
	button.mouse_exited.connect(func() -> void:
		if is_instance_valid(button):
			var tween := button.create_tween()
			tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(button, "scale", Vector2.ONE, 0.16)
	)
	button.button_down.connect(func() -> void:
		if is_instance_valid(button):
			var tween := button.create_tween()
			tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(button, "scale", Vector2.ONE * 0.985, 0.06)
	)
	button.button_up.connect(func() -> void:
		if is_instance_valid(button):
			var tween := button.create_tween()
			tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(button, "scale", Vector2.ONE, 0.10)
	)

func _glass_stylebox(primary: bool, state: String, radius: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if primary:
		style.bg_color = Color(0.055, 0.018, 0.095, 0.94) if state == "normal" else (Color(0.095, 0.032, 0.16, 0.98) if state == "hover" else Color(0.028, 0.012, 0.055, 0.98))
		style.border_color = Color("b88cff", 0.76 if state == "normal" else 0.98)
		style.shadow_color = Color(0.45, 0.16, 0.78, 0.30 if state == "normal" else 0.14)
		style.shadow_size = 8 if state == "normal" else 3
	else:
		style.bg_color = Color(0.025, 0.018, 0.045, 0.88) if state == "normal" else (Color(0.05, 0.03, 0.075, 0.94) if state == "hover" else Color(0.018, 0.012, 0.032, 0.96))
		style.border_color = Color("9c83b9", 0.38 if state == "normal" else 0.72)
		style.shadow_color = Color(0.20, 0.08, 0.34, 0.15)
		style.shadow_size = 3 if state == "normal" else 1
	if state == "disabled":
		style.bg_color = Color(0.018, 0.014, 0.03, 0.66)
		style.border_color = Color("766887", 0.24)
	style.set_border_width_all(2 if primary else 1)
	style.set_corner_radius_all(radius)
	style.shadow_offset = Vector2(0, 2)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _apply_glass_button_style(button: Button, primary: bool, radius: int = 14) -> void:
	button.add_theme_stylebox_override("normal", _glass_stylebox(primary, "normal", radius))
	button.add_theme_stylebox_override("hover", _glass_stylebox(primary, "hover", radius))
	button.add_theme_stylebox_override("pressed", _glass_stylebox(primary, "pressed", radius))
	button.add_theme_stylebox_override("disabled", _glass_stylebox(false, "disabled", radius))
	button.add_theme_stylebox_override("focus", _glass_stylebox(primary, "hover", radius))
	button.add_theme_color_override("font_color", Color("e9dfd4"))
	button.add_theme_color_override("font_hover_color", Color("fff0d9"))
	button.add_theme_color_override("font_pressed_color", Color("d9c6b0"))
	button.add_theme_color_override("font_disabled_color", Color("908497"))

func _glass_panel_style(strong: bool = false, radius: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.032, 0.072, 0.86 if strong else 0.77)
	style.border_color = Color(0.64, 0.54, 0.72, 0.34 if strong else 0.26)
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.005, 0.0, 0.018, 0.40)
	style.shadow_size = 16 if strong else 12
	style.shadow_offset = Vector2(0, 6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	return style

func _add_soft_divider(parent: Control, node_name: String, x: float, y: float, width: float) -> ColorRect:
	var divider := ColorRect.new()
	divider.name = node_name
	divider.position = Vector2(x, y)
	divider.size = Vector2(width, 1.0)
	divider.color = Color(0.68, 0.56, 0.73, 0.24)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(divider)
	var motif := TextureRect.new()
	motif.name = node_name + "Filigree"
	motif.texture = MINI_RUNE_DIVIDER
	motif.position = Vector2(x + width * 0.5 - 56, y - 9)
	motif.size = Vector2(112, 18)
	motif.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	motif.stretch_mode = TextureRect.STRETCH_SCALE
	motif.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	motif.modulate = Color(0.72, 0.56, 0.92, 0.52)
	motif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(motif)
	return divider

func _build_settings_button() -> void:
	# Reuse the same pixel-art R gear already used by the in-run interface.
	var settings := TextureButton.new()
	settings.name = "RaceSelectionSettingsGear"
	settings.position = Vector2(1818, 14)
	settings.size = Vector2(76, 76)
	settings.custom_minimum_size = settings.size
	settings.ignore_texture_size = true
	settings.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	settings.texture_normal = SETTINGS_R_GEAR_ART
	settings.texture_hover = SETTINGS_R_GEAR_ART
	settings.texture_pressed = SETTINGS_R_GEAR_ART
	settings.texture_focused = SETTINGS_R_GEAR_ART
	settings.texture_disabled = SETTINGS_R_GEAR_ART
	settings.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	settings.tooltip_text = "Открыть настройки"
	settings.z_index = 32
	settings.focus_mode = Control.FOCUS_ALL
	settings.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	settings.set_meta("runi_keep_legacy_skin", true)
	_canvas.add_child(settings)
	settings.pressed.connect(func() -> void:
		if _game != null and is_instance_valid(_game):
			_game.toggle_settings())
	settings.mouse_entered.connect(func() -> void:
		if is_instance_valid(settings):
			var hover := settings.create_tween()
			hover.tween_property(settings, "scale", Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	settings.mouse_exited.connect(func() -> void:
		if is_instance_valid(settings):
			var rest := settings.create_tween()
			rest.tween_property(settings, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))

func _has_race(race_name: String) -> bool:
	return _game.RACES.has(race_name)

func _card_stylebox(selected: bool, state: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.018, 0.026, 0.06 if selected else 0.025)
	var border_alpha := 0.96 if selected else (0.52 if state == "hover" else 0.24)
	style.border_color = Color("cdb7ff", border_alpha) if selected else Color("a99bbf", border_alpha)
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0.42, 0.18, 0.82, 0.34 if selected else 0.015)
	style.shadow_size = 8 if selected else 0
	style.shadow_offset = Vector2(0, 3)
	return style

func _on_race_card_pressed(race_name: String) -> void:
	if not _has_race(race_name):
		return
	_selected_race = race_name
	for candidate in _race_buttons.keys():
		_update_race_card_state(str(candidate), str(candidate) == _selected_race)
	_update_detail_panel()
	var selected_card := _race_buttons.get(race_name) as TextureButton
	_play_race_selection_feedback(selected_card)

func _update_race_card_state(race_name: String, selected: bool) -> void:
	var card := _race_buttons.get(race_name) as TextureButton
	if card == null or not is_instance_valid(card):
		return
	card.add_theme_stylebox_override("normal", _card_stylebox(selected, "normal"))
	card.add_theme_stylebox_override("hover", _card_stylebox(selected, "hover"))
	card.add_theme_stylebox_override("pressed", _card_stylebox(selected, "pressed"))
	card.add_theme_stylebox_override("disabled", _card_stylebox(false, "disabled"))
	card.add_theme_stylebox_override("focus", _card_stylebox(selected, "hover"))
	var top_gem := card.get_node_or_null("RaceCardTopGem") as TextureRect
	if top_gem != null:
		top_gem.modulate = Color("e8dcff", 0.98) if selected else Color("b8a5da", 0.16)
	var outline := card.get_node_or_null("RaceCardOutline") as Panel
	if outline != null:
		var outline_style := StyleBoxFlat.new()
		outline_style.bg_color = Color(0, 0, 0, 0)
		outline_style.border_color = Color("cdb7ff", 0.96) if selected else Color("a99abb", 0.38)
		outline_style.set_border_width_all(2 if selected else 1)
		outline_style.set_corner_radius_all(4)
		outline_style.shadow_color = Color(0.74, 0.48, 0.20, 0.26 if selected else 0.0)
		outline_style.shadow_size = 8 if selected else 0
		outline.add_theme_stylebox_override("panel", outline_style)
	var name_label := card.get_node_or_null("RaceName") as Label
	if name_label != null:
		name_label.add_theme_color_override("font_color", Color("f2eaff") if selected else Color("e5ddec"))
	var caption := card.get_node_or_null("RaceNameplate") as ColorRect
	if caption != null:
		caption.color = Color(0.012, 0.008, 0.018, 0.25 if selected else 0.18)
	var portrait := card.get_node_or_null("PortraitClip/RacePortrait") as TextureRect
	if portrait != null:
		# Keep the portrait's real colours; selection is carried by the violet frame, not a colour wash.
		portrait.modulate = Color.WHITE if selected else Color(0.92, 0.92, 0.96, 1.0)

func _animate_card_entrance(card: TextureButton, index: int) -> void:
	if card == null or not is_instance_valid(card):
		return
	var final_position := card.position
	card.pivot_offset = card.size * 0.5
	card.position = final_position + Vector2(0, 22)
	card.scale = Vector2(0.965, 0.965)
	card.modulate = Color(1, 1, 1, 0)
	var tween := card.create_tween()
	tween.tween_interval(0.06 * float(index))
	tween.tween_property(card, "modulate:a", 1.0, 0.24)
	tween.parallel().tween_property(card, "position", final_position, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _make_selection_sweep_texture() -> Texture2D:
	if _selection_sweep_texture != null:
		return _selection_sweep_texture
	var image := Image.create(128, 256, false, Image.FORMAT_RGBA8)
	for x in range(128):
		var broad := pow(maxf(0.0, 1.0 - absf(float(x) - 62.0) / 62.0), 2.15) * 0.78
		var needle := exp(-pow((float(x) - 68.0) / 4.4, 2.0)) * 0.52
		var alpha := clampf(broad + needle, 0.0, 0.98)
		for y in range(256):
			var vertical := 0.78 + 0.22 * sin(PI * float(y) / 255.0)
			image.set_pixel(x, y, Color(0.86, 0.82, 1.0, alpha * vertical))
	_selection_sweep_texture = ImageTexture.create_from_image(image)
	return _selection_sweep_texture

func _make_selection_spark_texture() -> Texture2D:
	if _selection_spark_texture != null:
		return _selection_spark_texture
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var dx := absf(float(x) - 15.5) / 15.5
			var dy := absf(float(y) - 15.5) / 15.5
			var radial := exp(-((dx * dx + dy * dy) * 9.0)) * 0.46
			var horizontal := exp(-dy * 34.0) * maxf(0.0, 1.0 - dx) * 0.86
			var vertical := exp(-dx * 34.0) * maxf(0.0, 1.0 - dy) * 0.86
			var alpha := clampf(maxf(radial, maxf(horizontal, vertical)), 0.0, 1.0)
			image.set_pixel(x, y, Color(0.91, 0.86, 1.0, alpha))
	_selection_spark_texture = ImageTexture.create_from_image(image)
	return _selection_spark_texture

func _play_race_selection_feedback(card: TextureButton) -> void:
	if card == null or not is_instance_valid(card):
		return
	# Selection feedback must never translate the race card. Older position tweens
	# could stack after rapid clicks and leave the card displaced from its grid slot.
	var previous_motion: Tween = card.get_meta("race_selection_feedback_tween", null) as Tween
	if previous_motion != null:
		previous_motion.kill()
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2.ONE
	var motion := card.create_tween()
	card.set_meta("race_selection_feedback_tween", motion)
	# A compact scale pulse and rune flash communicate selection without any
	# upward flight, layout shift, or clipping beyond the card container.
	motion.tween_property(card, "scale", Vector2(1.035, 1.035), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_property(card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var top_gem := card.get_node_or_null("RaceCardTopGem") as TextureRect
	if top_gem != null:
		top_gem.pivot_offset = top_gem.size * 0.5
		top_gem.scale = Vector2(0.65, 0.65)
		top_gem.modulate = Color("f4edff", 1.0)
		var gem_tween := top_gem.create_tween()
		gem_tween.tween_property(top_gem, "scale", Vector2(1.55, 1.55), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		gem_tween.tween_property(top_gem, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var outline := card.get_node_or_null("RaceCardOutline") as Panel
	if outline != null:
		outline.modulate = Color(1.45, 1.30, 1.70, 1.0)
		var outline_tween := outline.create_tween()
		outline_tween.tween_property(outline, "modulate", Color.WHITE, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# A narrow icy-lilac crystal glint crosses the portrait without washing out its natural colours.
	var sweep := TextureRect.new()
	sweep.name = "RaceSelectionLightSweep"
	sweep.texture = _make_selection_sweep_texture()
	sweep.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sweep.stretch_mode = TextureRect.STRETCH_SCALE
	sweep.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sweep.material = additive
	sweep.position = Vector2(-104, -10)
	sweep.size = Vector2(92, card.size.y + 20)
	sweep.rotation = deg_to_rad(9.0)
	sweep.modulate.a = 0.0
	sweep.z_index = 20
	sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(sweep)
	var glint := card.create_tween()
	glint.tween_property(sweep, "modulate:a", 0.92, 0.12)
	glint.parallel().tween_property(sweep, "position:x", card.size.x + 104.0, 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	glint.tween_property(sweep, "modulate:a", 0.0, 0.18)
	var sweep_ref: WeakRef = weakref(sweep)
	glint.finished.connect(func() -> void:
		var sweep_node := sweep_ref.get_ref() as TextureRect
		if sweep_node != null and is_instance_valid(sweep_node):
			sweep_node.queue_free())

	# Bright star-like sparks burst from the upper edge and arc away from the frame.
	var sparks := CPUParticles2D.new()
	sparks.name = "RaceSelectionSparkBurst"
	sparks.position = Vector2(card.size.x * 0.5, card.size.y * 0.14)
	sparks.texture = _make_selection_spark_texture()
	sparks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 36
	sparks.lifetime = 1.05
	sparks.explosiveness = 0.98
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(card.size.x * 0.40, 4.0)
	sparks.direction = Vector2(0.0, -1.0)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 42.0
	sparks.initial_velocity_max = 118.0
	sparks.gravity = Vector2(0.0, 24.0)
	sparks.scale_amount_min = 0.58
	sparks.scale_amount_max = 1.42
	sparks.color = Color("e6d9ff")
	sparks.z_index = 22
	card.add_child(sparks)
	sparks.emitting = true
	var spark_lifetime: SceneTreeTimer = _game.get_tree().create_timer(1.20)
	var sparks_ref: WeakRef = weakref(sparks)
	spark_lifetime.timeout.connect(func() -> void:
		var sparks_node := sparks_ref.get_ref() as CPUParticles2D
		if sparks_node != null and is_instance_valid(sparks_node):
			sparks_node.queue_free())

func _heritage_value(value: String) -> String:
	var normalized := value.strip_edges()
	var upper := normalized.to_upper()
	if upper.begins_with("НАСЛЕДИЕ · "):
		return normalized.substr("НАСЛЕДИЕ · ".length()).strip_edges()
	if upper.begins_with("НАСЛЕДИЕ "):
		return normalized.substr("НАСЛЕДИЕ ".length()).strip_edges()
	return normalized
func _format_heritage_label(value: String) -> String:
	var normalized := value.strip_edges().to_upper()
	if normalized.begins_with("НАСЛЕДИЕ "):
		normalized = normalized.trim_prefix("НАСЛЕДИЕ ")
	elif normalized.begins_with("НАСЛЕДИЕ · "):
		normalized = normalized.trim_prefix("НАСЛЕДИЕ · ")
	return "НАСЛЕДИЕ: %s" % normalized

func _fit_wrapped_label(label: Label, value: String, preferred_size: int, minimum_size: int) -> void:
	var font := label.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return
	var size := preferred_size
	while size > minimum_size:
		var estimated_lines := _estimate_wrapped_line_count(value, font, size, label.size.x)
		if float(estimated_lines * font.get_height(size)) <= label.size.y + 1.0:
			break
		size -= 1
	label.add_theme_font_size_override("font_size", size)

func _estimate_wrapped_line_count(value: String, font: Font, font_size: int, max_width: float) -> int:
	var total_lines := 0
	for paragraph in value.split("\n", true):
		var words := paragraph.split(" ", false)
		if words.is_empty():
			total_lines += 1
			continue
		var line := ""
		for word in words:
			var candidate := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
				total_lines += 1
				line = word
			else:
				line = candidate
		total_lines += 1
	return maxi(1, total_lines)

func _fit_single_line_label(label: Label, value: String, max_width: float, minimum_size: int) -> void:
	var font := label.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return
	var size := label.get_theme_font_size("font_size")
	while size > minimum_size and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
		size -= 1
	label.add_theme_font_size_override("font_size", size)

func _fit_body_font(text_value: String, preferred: int, max_lines: int, minimum: int) -> int:
	var lines := text_value.split("\n", false).size()
	return maxi(minimum, preferred - maxi(0, lines - max_lines) * 2)

func _refresh_offers_after_reroll() -> void:
	_selected_race = str(_game.race_offers[0])
	_build_race_cards()
	_update_detail_panel()
	_update_reroll_button_state()

func _reroll_races() -> void:
	if bool(_game.race_rerolled) or _reroll_in_progress:
		return
	_reroll_in_progress = true
	if _reroll_button != null and is_instance_valid(_reroll_button):
		_reroll_button.disabled = true
	# A brief violet fade lets the old offers dissolve before the new portraits arrive.
	var transition: Tween = _game.create_tween()
	for race_value in _race_buttons.keys():
		var card := _race_buttons.get(race_value) as TextureButton
		if card != null and is_instance_valid(card):
			transition.parallel().tween_property(card, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	transition.tween_interval(0.04)
	transition.finished.connect(func() -> void:
		if _game == null or not is_instance_valid(_game) or not is_instance_valid(_overlay):
			_reroll_in_progress = false
			return
		var previous_offers: Array = _game.race_offers.duplicate()
		_game.race_offers = _game._roll_race_offers(previous_offers)
		_game.race_rerolled = true
		_reroll_in_progress = false
		_refresh_offers_after_reroll())

func _update_reroll_button_state() -> void:
	if _reroll_button == null or not is_instance_valid(_reroll_button):
		return
	var used := bool(_game.race_rerolled)
	_reroll_button.disabled = used or _reroll_in_progress
	_reroll_button.text = "ПОПЫТКА ИСПОЛЬЗОВАНА" if used else "ПЕРЕБРОС РАС"
	if _reroll_count_label != null and is_instance_valid(_reroll_count_label):
		_reroll_count_label.text = "ПОПЫТКА ИСПОЛЬЗОВАНА" if used else "ОСТАЛАСЬ 1 ПОПЫТКА"
		_reroll_count_label.add_theme_color_override("font_color", Color("887f9b") if used else Color("c9bfdc"))
	_reroll_button.tooltip_text = "Переброс уже использован" if used else "Осталась одна попытка заменить все три предложения"

func _add_texture(parent: Control, texture: Texture2D, rect: Rect2, z: int = 0) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.texture = texture
	node.position = rect.position
	node.size = rect.size
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.z_index = z
	parent.add_child(node)
	return node

func _add_label(parent: Control, text_value: String, rect: Rect2, font_size: int, color: Color, h_align: int = HORIZONTAL_ALIGNMENT_LEFT, v_align: int = VERTICAL_ALIGNMENT_CENTER, emphasize: bool = false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = h_align
	label.vertical_alignment = v_align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("090713", 0.96))
	label.add_theme_constant_override("outline_size", 2 if emphasize else 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _wrap_ui_text(value: String, max_chars: int) -> String:
	var words := value.split(" ", false)
	var lines: Array[String] = []
	var current := ""
	for word in words:
		var candidate := word if current.is_empty() else current + " " + word
		if not current.is_empty() and candidate.length() > max_chars:
			lines.append(current)
			current = word
		else:
			current = candidate
	if not current.is_empty():
		lines.append(current)
	return "\n".join(lines)

func restore_global_settings_button() -> void:
	if _game != null and _game.global_settings_button != null and is_instance_valid(_game.global_settings_button):
		_game.global_settings_button.visible = _global_settings_was_visible

func _show_race_talent_preview(rname: String, owner_overlay: Control) -> void:
	# Use the exact same talent-tree renderer and data as the in-run Codex.
	# Preview mode is read-only: it does not create progress or spend points.
	if _game == null or not is_instance_valid(_game):
		return
	if owner_overlay == null or not is_instance_valid(owner_overlay):
		return
	if not _game.RACES.has(rname):
		return
	_game.show_talent_tree(rname, true, owner_overlay)

func _muted_branch_color(index: int) -> Color:
	match index:
		0: return Color("c9b486")
		1: return Color("c49da6")
		_: return Color("a7abc4")

