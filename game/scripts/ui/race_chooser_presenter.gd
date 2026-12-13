class_name RuniRaceChooserPresenter
extends RefCounted

## Экран выбора расы (V64): тёмная «галерея» из трёх портретов, эмблемы наследий,
## надписи вместо кнопок, шестерёнка настроек — та же круглая, что и в забеге.
## Данные рас, редкости, стартовые эффекты и таланты принадлежат прежним сервисам игры;
## здесь они только отрисовываются.

const HeritageData = preload("res://scripts/data/heritage_data.gd")
const HeritageIcons = preload("res://scripts/data/heritage_icons.gd")
const RACE_BACKGROUND: Texture2D = preload("res://assets/ui/runi_v55/race_castle_background.png")
const PORTRAIT_VIGNETTE: Texture2D = preload("res://assets/ui/race_arcane/portrait_vignette_v2.png")
const PORTRAIT_FEATHER_SHADER: Shader = preload("res://assets/ui/race_arcane/race_portrait_feather.gdshader")
const GENERIC_BONUS_ICON: Texture2D = preload("res://assets/ui/runi_v55/icons/bonus_rune.svg")
const ICON_DIR := "res://assets/heritage_icons/"

const DESIGN_SIZE := Vector2(1920.0, 1080.0)
const CARD_SIZE := Vector2(380.0, 660.0)
const CARD_ORIGINS := [Vector2(60.0, 192.0), Vector2(460.0, 192.0), Vector2(860.0, 192.0)]
const DETAIL_POSITION := Vector2(1290.0, 192.0)
const DETAIL_SIZE := Vector2(570.0, 660.0)
const GOLD := Color("f0d9a0")
const SOFT := Color("d9cdea")
const MUTED := Color("a99fbd")
const RARITY_TITLES := {
	"common": "ОБЫЧНАЯ",
	"uncommon": "НЕОБЫЧНАЯ",
	"rare": "РЕДКАЯ",
	"epic": "ЭПИЧЕСКАЯ",
	"legendary": "ЛЕГЕНДАРНАЯ",
}
const RARITY_COLORS := {
	"common": Color("d2c8dc"),
	"uncommon": Color("b9d2a8"),
	"rare": Color("a9bdf0"),
	"epic": Color("cfa6f2"),
	"legendary": Color("f0cf8e"),
}

var _game: Variant
var _overlay: Control
var _canvas: Control
var _selected_race := ""
var _race_buttons: Dictionary = {}
var _card_fx: Dictionary = {}
var _cards_root: Control
var _detail_root: Control
var _detail_dynamic: Control
var _reroll_button: Button
var _reroll_count_label: Label
var _confirm_button: Button
var _transparent_texture: Texture2D
var _glow_texture: Texture2D
var _viewport_size := DESIGN_SIZE
var _global_settings_was_visible := true
var _reroll_in_progress := false
var _font: Font = null
var _icon_cache: Dictionary = {}

func configure(game: Variant) -> void:
	_game = game

# ------------------------------------------------------------------ вход

func _show_race_chooser_impl() -> void:
	_game.busy = true
	# Шестерёнку настроек не прячем и не рисуем заново: остаётся та же круглая кнопка, что и в бою.
	_game._ensure_global_settings_button()
	_global_settings_was_visible = true
	if _game.global_settings_button != null and is_instance_valid(_game.global_settings_button):
		_game.global_settings_button.visible = true
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = true

	if not _has_three_valid_offers():
		_game.race_offers = _game._roll_race_offers()

	_viewport_size = _game.get_viewport_rect().size
	_overlay = _game._create_modal_screen("RaceSelectionScreen", Color(0.01, 0.006, 0.02, 1.0), 180)
	_overlay.name = "RaceSelectionScreen"
	_overlay.set_meta("race_selection_screen", true)
	_overlay.set_meta("escape_closable", false)
	_overlay.set_meta("escape_action", Callable(_game, "_return_to_title_after_race_cancel"))
	_overlay.set_meta("runi_keep_legacy_skin", true)
	_game._mount_primary_ui_layer(_overlay)
	_game.settings_panel = _overlay
	_selected_race = str(_game.race_offers[0])
	_race_buttons.clear()
	_card_fx.clear()
	_transparent_texture = _make_transparent_texture()
	_glow_texture = _make_glow_texture()
	var font_path: String = str(_game.TITLE_MENU_FONT_PATH)
	if ResourceLoader.exists(font_path):
		_font = load(font_path) as Font

	_build_backdrop()
	_canvas = Control.new()
	_canvas.name = "RaceSelectionPCLayout"
	_canvas.size = DESIGN_SIZE
	_canvas.set_meta("runi_keep_legacy_skin", true)
	_overlay.add_child(_canvas)
	_apply_canvas_transform()
	_overlay.resized.connect(_apply_canvas_transform)

	_build_embers()
	_build_header()
	_build_race_cards()
	_build_detail_panel()
	_build_footer()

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

func _make_transparent_texture() -> Texture2D:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(image)

func _make_glow_texture() -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var dx := (float(x) - 15.5) / 15.5
			var dy := (float(y) - 15.5) / 15.5
			var a := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(image)

func _apply_canvas_transform() -> void:
	if _canvas == null or not is_instance_valid(_canvas):
		return
	var viewport: Vector2 = _game.get_viewport_rect().size if _game != null else _viewport_size
	var scale_factor := minf(viewport.x / DESIGN_SIZE.x, viewport.y / DESIGN_SIZE.y)
	_canvas.scale = Vector2.ONE * scale_factor
	_canvas.position = Vector2((viewport.x - DESIGN_SIZE.x * scale_factor) * 0.5, (viewport.y - DESIGN_SIZE.y * scale_factor) * 0.5)

# ------------------------------------------------------------------ фон и заголовок

func _build_backdrop() -> void:
	var background := TextureRect.new()
	background.name = "RaceSelectionCastleBackground"
	background.texture = RACE_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background.modulate = Color(0.46, 0.42, 0.58, 1.0)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(background)

	var shade := ColorRect.new()
	shade.name = "RaceSelectionDarkShade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.005, 0.02, 0.66)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(shade)

	var gradient := Gradient.new()
	gradient.set_offset(0, 0.38)
	gradient.set_offset(1, 1.0)
	gradient.set_color(0, Color(0, 0, 0, 0.0))
	gradient.set_color(1, Color(0, 0, 0, 0.92))
	var vignette_tex := GradientTexture2D.new()
	vignette_tex.gradient = gradient
	vignette_tex.fill = GradientTexture2D.FILL_RADIAL
	vignette_tex.fill_from = Vector2(0.5, 0.5)
	vignette_tex.fill_to = Vector2(1.0, 0.5)
	vignette_tex.width = 256
	vignette_tex.height = 256
	var vignette := TextureRect.new()
	vignette.name = "RaceSelectionVignette"
	vignette.texture = vignette_tex
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(vignette)

func _build_embers() -> void:
	var embers := CPUParticles2D.new()
	embers.name = "RaceSelectionEmbers"
	embers.position = Vector2(DESIGN_SIZE.x * 0.5, DESIGN_SIZE.y + 10.0)
	embers.texture = _glow_texture
	embers.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	embers.amount = 46
	embers.lifetime = 13.0
	embers.preprocess = 12.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(DESIGN_SIZE.x * 0.5, 8.0)
	embers.direction = Vector2(0.0, -1.0)
	embers.spread = 14.0
	embers.gravity = Vector2.ZERO
	embers.initial_velocity_min = 22.0
	embers.initial_velocity_max = 58.0
	embers.scale_amount_min = 0.10
	embers.scale_amount_max = 0.34
	embers.color = Color(0.78, 0.64, 1.0, 0.30)
	embers.z_index = 1
	_canvas_or_overlay().add_child(embers)

func _canvas_or_overlay() -> Control:
	return _canvas if _canvas != null and is_instance_valid(_canvas) else _overlay

func _build_header() -> void:
	var title := _label("ВЫБОР РАСЫ", Rect2(360, 26, 1200, 76), 62, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true, true)
	title.name = "RaceSelectionTitle"
	var subtitle := _label("Кем ты станешь в этом походе?  Судьба предлагает троих.", Rect2(360, 104, 1200, 34), 25, SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
	subtitle.name = "RaceSelectionSubtitle"
	_canvas.add_child(title)
	_canvas.add_child(subtitle)
	_add_rule(_canvas, Vector2(960.0, 156.0), 560.0, GOLD)
	for node in [title, subtitle]:
		node.modulate.a = 0.0
		var tw: Tween = node.create_tween()
		tw.tween_property(node, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# ------------------------------------------------------------------ три карточки

func _heritage_color(heritage: String) -> Color:
	var tree: Dictionary = HeritageData.TREES.get(heritage, {})
	return tree.get("color", Color("c9b3f0"))

func _icon(icon_name: String) -> Texture2D:
	if icon_name == "":
		return null
	if _icon_cache.has(icon_name):
		return _icon_cache[icon_name]
	var path: String = ICON_DIR + icon_name + ".png"
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_icon_cache[icon_name] = tex
	return tex

func _emblem_for(race_name: String) -> Texture2D:
	var heritage := str(_game._race_heritage(race_name))
	return _icon(str(HeritageIcons.EMBLEMS.get(heritage, "")))

func _build_race_cards() -> void:
	if _cards_root != null and is_instance_valid(_cards_root):
		_cards_root.free()
	_cards_root = Control.new()
	_cards_root.name = "ThreeRaceOfferCards"
	_cards_root.size = DESIGN_SIZE
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_cards_root)
	_race_buttons.clear()
	_card_fx.clear()
	for index in range(3):
		_build_one_card(index)
	for race_value in _race_buttons.keys():
		_set_card_selected(str(race_value), str(race_value) == _selected_race, false)

func _build_one_card(index: int) -> void:
	var race_name := str(_game.race_offers[index])
	var race_data: Dictionary = _game.RACES[race_name]
	var rarity_key := str(race_data.get("rarity", "common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity_key, RARITY_COLORS["common"])
	var heritage := str(_game._race_heritage(race_name))
	var accent: Color = _heritage_color(heritage)

	var card := TextureButton.new()
	card.name = "RaceOffer_%d" % (index + 1)
	card.position = CARD_ORIGINS[index]
	card.size = CARD_SIZE
	card.custom_minimum_size = CARD_SIZE
	card.pivot_offset = CARD_SIZE * 0.5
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
	card.pressed.connect(_on_race_card_pressed.bind(race_name))
	card.mouse_entered.connect(_on_card_hover.bind(race_name, true))
	card.mouse_exited.connect(_on_card_hover.bind(race_name, false))
	_cards_root.add_child(card)
	_race_buttons[race_name] = card

	var fx := {"sel": 0.0, "hover": 0.0, "pulse": -1.0, "drawer": null}
	_card_fx[race_name] = fx

	var clip := Control.new()
	clip.name = "PortraitClip"
	clip.size = Vector2(CARD_SIZE.x, 570.0)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(clip)

	var portrait := TextureRect.new()
	portrait.name = "RacePortrait"
	portrait.texture = _game._race_art_texture(race_name)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var portrait_material := ShaderMaterial.new()
	portrait_material.shader = PORTRAIT_FEATHER_SHADER
	portrait.material = portrait_material
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(portrait)

	var vignette := TextureRect.new()
	vignette.name = "PortraitBottomVignette"
	vignette.texture = PORTRAIT_VIGNETTE
	vignette.position = Vector2(0.0, 410.0)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.size = Vector2(CARD_SIZE.x, 160.0)
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.modulate = Color(0.55, 0.50, 0.66, 0.92)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(vignette)

	var base := ColorRect.new()
	base.name = "RaceNamePlateShade"
	base.position = Vector2(0.0, 566.0)
	base.size = Vector2(CARD_SIZE.x, CARD_SIZE.y - 566.0)
	base.color = Color(0.012, 0.008, 0.026, 0.70)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(base)

	var emblem_tex := _emblem_for(race_name)
	if emblem_tex != null:
		var emblem := TextureRect.new()
		emblem.name = "HeritageEmblem"
		emblem.texture = emblem_tex
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		emblem.size = Vector2(112.0, 112.0)
		emblem.position = Vector2((CARD_SIZE.x - 112.0) * 0.5, 480.0)
		emblem.pivot_offset = emblem.size * 0.5
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emblem.z_index = 4
		card.add_child(emblem)

	var name_label := _label(race_name, Rect2(10, 596, CARD_SIZE.x - 20.0, 42), 36, Color("efe6f7"), HORIZONTAL_ALIGNMENT_CENTER, true, true)
	name_label.name = "RaceName"
	name_label.z_index = 5
	_fit_single_line_label(name_label, race_name, CARD_SIZE.x - 28.0, 22)
	card.add_child(name_label)
	var rarity_label := _label(str(RARITY_TITLES.get(rarity_key, rarity_key.to_upper())), Rect2(10, 632, CARD_SIZE.x - 20.0, 24), 19, rarity_color, HORIZONTAL_ALIGNMENT_CENTER, true)
	rarity_label.name = "RaceRarity"
	rarity_label.z_index = 5
	card.add_child(rarity_label)

	var drawer := Control.new()
	drawer.name = "FrameFx"
	drawer.size = CARD_SIZE
	drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer.z_index = 6
	drawer.draw.connect(_draw_card_frame.bind(drawer, fx, accent))
	card.add_child(drawer)
	fx["drawer"] = drawer

	# Появление: тёмная карточка поднимается и проявляется, по очереди.
	var final_position: Vector2 = CARD_ORIGINS[index]
	card.position = final_position + Vector2(0.0, 34.0)
	card.modulate = Color(1, 1, 1, 0)
	var tween: Tween = card.create_tween()
	tween.tween_interval(0.12 * float(index) + 0.10)
	tween.tween_property(card, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card, "position", final_position, 0.6).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

func _draw_card_frame(drawer: Control, fx: Dictionary, accent: Color) -> void:
	if drawer == null or not is_instance_valid(drawer):
		return
	var sz: Vector2 = drawer.size
	var sel: float = float(fx.get("sel", 0.0))
	var hov: float = float(fx.get("hover", 0.0))
	var lit: float = maxf(sel, hov * 0.55)
	var line_col := Color(accent.r, accent.g, accent.b, lerpf(0.22, 0.95, lit)).lerp(GOLD, sel * 0.35)
	# Тонкая рамка и мягкая подсветка снизу у выбранной карточки.
	drawer.draw_rect(Rect2(Vector2.ZERO, sz), Color(accent.r, accent.g, accent.b, lerpf(0.16, 0.45, lit)), false, 1.0)
	if sel > 0.01:
		drawer.draw_rect(Rect2(0.0, sz.y - 200.0, sz.x, 200.0), Color(accent.r, accent.g, accent.b, 0.09 * sel))
	# Уголки: у выбранной — длиннее и прижаты к краю.
	var inset: float = lerpf(12.0, 0.0, sel)
	var length: float = lerpf(24.0, 62.0, sel)
	var width: float = lerpf(2.0, 3.5, sel)
	var corners := [
		[Vector2(inset, inset), Vector2(1, 1)],
		[Vector2(sz.x - inset, inset), Vector2(-1, 1)],
		[Vector2(inset, sz.y - inset), Vector2(1, -1)],
		[Vector2(sz.x - inset, sz.y - inset), Vector2(-1, -1)],
	]
	for corner in corners:
		var p: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		drawer.draw_line(p, p + Vector2(length * d.x, 0.0), line_col, width, true)
		drawer.draw_line(p, p + Vector2(0.0, length * d.y), line_col, width, true)
	# Ромбы на середине верхней и нижней кромки.
	if sel > 0.01:
		for y_pos in [0.0, sz.y]:
			var c := Vector2(sz.x * 0.5, y_pos)
			var r: float = 7.0 * sel
			drawer.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), Color(GOLD.r, GOLD.g, GOLD.b, sel))
	# Круг-вспышка вокруг эмблемы при выборе.
	var pulse: float = float(fx.get("pulse", -1.0))
	if pulse >= 0.0:
		var centre := Vector2(sz.x * 0.5, 536.0)
		var radius: float = lerpf(40.0, 250.0, pulse)
		drawer.draw_arc(centre, radius, 0.0, TAU, 72, Color(GOLD.r, GOLD.g, GOLD.b, (1.0 - pulse) * 0.85), 3.0, true)
		drawer.draw_arc(centre, radius * 0.72, 0.0, TAU, 72, Color(accent.r, accent.g, accent.b, (1.0 - pulse) * 0.55), 2.0, true)

func _fx_apply(value: float, fx: Dictionary, key: String) -> void:
	fx[key] = value
	var drawer: Variant = fx.get("drawer")
	if drawer != null and is_instance_valid(drawer):
		(drawer as Control).queue_redraw()

func _portrait_tint(sel: float, hov: float) -> Color:
	var dim := Color(0.46, 0.45, 0.56, 1.0)
	var lit := Color(0.74, 0.73, 0.84, 1.0)
	var base: Color = dim.lerp(lit, hov)
	return base.lerp(Color.WHITE, sel)

func _on_card_hover(race_name: String, inside: bool) -> void:
	var card := _race_buttons.get(race_name) as TextureButton
	var fx: Dictionary = _card_fx.get(race_name, {})
	if card == null or not is_instance_valid(card) or fx.is_empty():
		return
	var tw: Tween = card.create_tween()
	tw.set_parallel(true)
	tw.tween_method(_fx_apply.bind(fx, "hover"), float(fx["hover"]), 1.0 if inside else 0.0, 0.18)
	var portrait := card.get_node_or_null("PortraitClip/RacePortrait") as TextureRect
	if portrait != null:
		tw.tween_property(portrait, "modulate", _portrait_tint(float(fx["sel"]), 1.0 if inside else 0.0), 0.18)

func _set_card_selected(race_name: String, selected: bool, animate: bool) -> void:
	var card := _race_buttons.get(race_name) as TextureButton
	var fx: Dictionary = _card_fx.get(race_name, {})
	if card == null or not is_instance_valid(card) or fx.is_empty():
		return
	var target: float = 1.0 if selected else 0.0
	var portrait := card.get_node_or_null("PortraitClip/RacePortrait") as TextureRect
	var name_label := card.get_node_or_null("RaceName") as Label
	var emblem := card.get_node_or_null("HeritageEmblem") as TextureRect
	var previous: Tween = card.get_meta("select_tween", null) as Tween
	if previous != null:
		previous.kill()
	if not animate:
		fx["sel"] = target
		fx["pulse"] = -1.0
		_fx_apply(target, fx, "sel")
		card.scale = Vector2.ONE * (1.025 if selected else 1.0)
		if portrait != null:
			portrait.modulate = _portrait_tint(target, 0.0)
		if name_label != null:
			name_label.add_theme_color_override("font_color", GOLD if selected else Color("cfc6d9"))
		if emblem != null:
			emblem.modulate = Color.WHITE if selected else Color(0.62, 0.60, 0.70, 0.85)
		return
	var tw: Tween = card.create_tween()
	card.set_meta("select_tween", tw)
	tw.set_parallel(true)
	tw.tween_method(_fx_apply.bind(fx, "sel"), float(fx["sel"]), target, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE * (1.025 if selected else 1.0), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if portrait != null:
		tw.tween_property(portrait, "modulate", _portrait_tint(target, 0.0), 0.40)
	if name_label != null:
		tw.tween_property(name_label, "theme_override_colors/font_color", GOLD if selected else Color("cfc6d9"), 0.30)
	if emblem != null:
		tw.tween_property(emblem, "modulate", Color.WHITE if selected else Color(0.62, 0.60, 0.70, 0.85), 0.30)
	if selected:
		# Новая анимация выбора: эмблема «вспыхивает», по карточке расходятся два круга-руны,
		# уголки рамки смыкаются к краям. Сама карточка с места не двигается.
		fx["pulse"] = 0.0
		tw.tween_method(_fx_apply.bind(fx, "pulse"), 0.0, 1.0, 0.85).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(_fx_apply.bind(-1.0, fx, "pulse"))
		if emblem != null:
			emblem.scale = Vector2(0.55, 0.55)
			emblem.rotation = deg_to_rad(-14.0)
			var pop: Tween = emblem.create_tween()
			pop.set_parallel(true)
			pop.tween_property(emblem, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pop.tween_property(emblem, "rotation", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _on_race_card_pressed(race_name: String) -> void:
	if not _game.RACES.has(race_name) or race_name == _selected_race:
		return
	_selected_race = race_name
	for candidate in _race_buttons.keys():
		_set_card_selected(str(candidate), str(candidate) == _selected_race, true)
	_update_detail_panel(true)
	if _confirm_button != null and is_instance_valid(_confirm_button):
		_confirm_button.tooltip_text = "Подтвердить выбор: %s" % _selected_race

# ------------------------------------------------------------------ правая панель

func _build_detail_panel() -> void:
	_detail_root = Control.new()
	_detail_root.name = "SelectedRaceInformationPanel"
	_detail_root.position = DETAIL_POSITION
	_detail_root.size = DETAIL_SIZE
	_detail_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_detail_root)

	var glass := Panel.new()
	glass.name = "SelectedRaceGlassSurface"
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.014, 0.010, 0.030, 0.80)
	style.border_color = Color(0.62, 0.52, 0.80, 0.34)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 18
	glass.add_theme_stylebox_override("panel", style)
	_detail_root.add_child(glass)
	_update_detail_panel(false)

func _update_detail_panel(animate: bool) -> void:
	if _detail_root == null or not is_instance_valid(_detail_root):
		return
	if _detail_dynamic != null and is_instance_valid(_detail_dynamic):
		_detail_dynamic.free()
	_detail_dynamic = Control.new()
	_detail_dynamic.name = "SelectedRaceDynamicDetails"
	_detail_dynamic.size = _detail_root.size
	_detail_dynamic.z_index = 2
	_detail_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_root.add_child(_detail_dynamic)

	var race_data: Dictionary = _game.RACES.get(_selected_race, {})
	var rarity_key := str(race_data.get("rarity", "common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity_key, RARITY_COLORS["common"])
	var heritage_name := _heritage_value(str(_game._race_heritage(_selected_race)))
	var heritage_raw := str(_game._race_heritage(_selected_race))
	var accent: Color = _heritage_color(heritage_raw)
	var crown: Dictionary = _game._race_crown_definition(_selected_race)
	var race_eff: Dictionary = race_data.get("eff", {})
	var d := _detail_dynamic

	var emblem_tex := _emblem_for(_selected_race)
	if emblem_tex != null:
		var emblem := TextureRect.new()
		emblem.texture = emblem_tex
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		emblem.position = Vector2(30.0, 26.0)
		emblem.size = Vector2(116.0, 116.0)
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.add_child(emblem)

	var title := _label(_selected_race, Rect2(166, 34, 380, 60), 46, GOLD, HORIZONTAL_ALIGNMENT_LEFT, true, true)
	title.name = "SelectedRaceTitle"
	_fit_single_line_label(title, _selected_race, 376.0, 24)
	d.add_child(title)
	var rarity := _label(str(RARITY_TITLES.get(rarity_key, rarity_key.to_upper())), Rect2(168, 98, 360, 32), 24, rarity_color, HORIZONTAL_ALIGNMENT_LEFT, true)
	rarity.name = "SelectedRaceRarity"
	d.add_child(rarity)
	_add_rule(d, Vector2(DETAIL_SIZE.x * 0.5, 164.0), 490.0, accent)

	d.add_child(_label("НАСЛЕДИЕ", Rect2(36, 182, 500, 26), 21, MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var heritage_label := _label(heritage_name, Rect2(36, 208, 500, 44), 34, Color("f3ead9"), HORIZONTAL_ALIGNMENT_LEFT, true, true)
	heritage_label.name = "SelectedRaceHeritage"
	_fit_single_line_label(heritage_label, heritage_name, 496.0, 22)
	d.add_child(heritage_label)

	d.add_child(_label("ПАССИВНАЯ ОСОБЕННОСТЬ", Rect2(36, 278, 500, 26), 21, MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var passive_name_text := str(crown.get("name", "Особенность наследия"))
	var passive_name := _label(passive_name_text, Rect2(36, 304, 500, 40), 30, Color("f3ead9"), HORIZONTAL_ALIGNMENT_LEFT, true, true)
	passive_name.name = "SelectedRacePassiveName"
	_fit_single_line_label(passive_name, passive_name_text, 496.0, 20)
	d.add_child(passive_name)
	var passive_desc_text := str(crown.get("desc", ""))
	var passive_desc := _label(passive_desc_text, Rect2(36, 348, 500, 100), 22, SOFT, HORIZONTAL_ALIGNMENT_LEFT, false, false, true)
	passive_desc.name = "SelectedRacePassiveDescription"
	_fit_wrapped_label(passive_desc, passive_desc_text, 22, 16)
	d.add_child(passive_desc)

	d.add_child(_label("СТАРТОВЫЙ БОНУС", Rect2(36, 462, 500, 26), 21, MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var bonus_icon := TextureRect.new()
	bonus_icon.name = "SelectedRaceBonusIcon"
	bonus_icon.texture = _game.CUSTOM_COIN_ART if race_eff.has("gold") else GENERIC_BONUS_ICON
	bonus_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bonus_icon.position = Vector2(36.0, 502.0)
	bonus_icon.size = Vector2(34.0, 34.0)
	bonus_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bonus_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bonus_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(bonus_icon)
	var bonus_text_value := str(race_data.get("desc", ""))
	var bonus_text := _label(bonus_text_value, Rect2(82, 494, 456, 76), 22, Color("efe6f4"), HORIZONTAL_ALIGNMENT_LEFT, false, false, true)
	bonus_text.name = "SelectedRaceStarterBonus"
	_fit_wrapped_label(bonus_text, bonus_text_value, 22, 16)
	d.add_child(bonus_text)

	var talents := _text_button("ДРЕВО НАСЛЕДИЯ", Rect2(60, 590, 450, 58), accent.lerp(GOLD, 0.5), 30)
	talents.name = "RaceTalentsDetailsButton"
	talents.tooltip_text = "Посмотреть все таланты этого наследия"
	talents.pressed.connect(func() -> void:
		if _game != null and is_instance_valid(_overlay):
			_show_race_talent_preview(_selected_race, _overlay))
	d.add_child(talents)

	if animate:
		d.modulate.a = 0.0
		d.position = Vector2(26.0, 0.0)
		var tw: Tween = d.create_tween()
		tw.set_parallel(true)
		tw.tween_property(d, "modulate:a", 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "position", Vector2.ZERO, 0.42).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

# ------------------------------------------------------------------ нижняя полоса

func _build_footer() -> void:
	var reroll := _text_button("ПЕРЕБРОСИТЬ СУДЬБУ", Rect2(60, 892, 520, 66), Color("cdbdf2"), 32)
	reroll.name = "RaceRerollButton"
	reroll.tooltip_text = "Один раз за забег можно заменить все три предложенные расы"
	reroll.pressed.connect(_reroll_races)
	_canvas.add_child(reroll)
	_reroll_button = reroll
	_reroll_count_label = _label("ОСТАЛАСЬ 1 ПОПЫТКА", Rect2(60, 958, 520, 30), 20, MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
	_reroll_count_label.name = "RerollCountLabel"
	_canvas.add_child(_reroll_count_label)
	_update_reroll_button_state()

	var confirm := _text_button("НАЧАТЬ ПУТЬ", Rect2(1230, 880, 630, 100), GOLD, 56)
	confirm.name = "ConfirmRaceSelection"
	confirm.tooltip_text = "Подтвердить выбор: %s" % _selected_race
	confirm.focus_mode = Control.FOCUS_ALL
	confirm.pressed.connect(func() -> void:
		if not _selected_race.is_empty():
			_game._pick_race(_selected_race, _overlay))
	_canvas.add_child(confirm)
	_confirm_button = confirm
	confirm.call_deferred("grab_focus")

	var hint := _label("Enter — начать путь   ·   Esc — в главное меню", Rect2(460, 1020, 1000, 34), 21, MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
	hint.name = "RaceSelectionKeyboardHint"
	_canvas.add_child(hint)

func _text_button(text_value: String, rect: Rect2, accent: Color, font_size: int) -> Button:
	var ornate: Variant = _game._architecture_modules.get("ornate") if _game != null else null
	var button: Button = null
	if ornate != null:
		button = ornate.make_button(text_value, rect, accent, font_size)
	else:
		button = Button.new()
		button.text = text_value
		button.position = rect.position
		button.size = rect.size
		button.flat = true
		button.add_theme_font_size_override("font_size", font_size)
		button.add_theme_color_override("font_color", accent)
		button.add_theme_color_override("font_hover_color", accent.lightened(0.3))
		button.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.07, 0.95))
		button.add_theme_constant_override("outline_size", 4)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.set_meta("runi_keep_legacy_skin", true)
	return button

func _update_reroll_button_state() -> void:
	if _reroll_button == null or not is_instance_valid(_reroll_button):
		return
	var used := bool(_game.race_rerolled)
	_reroll_button.disabled = used or _reroll_in_progress
	_reroll_button.text = "ПОПЫТКА ИСПОЛЬЗОВАНА" if used else "ПЕРЕБРОСИТЬ СУДЬБУ"
	if _reroll_count_label != null and is_instance_valid(_reroll_count_label):
		_reroll_count_label.text = "ПЕРЕБРОС УЖЕ ИСПОЛЬЗОВАН" if used else "ОСТАЛАСЬ 1 ПОПЫТКА"
		_reroll_count_label.add_theme_color_override("font_color", Color("857c99") if used else MUTED)
	_reroll_button.tooltip_text = "Переброс уже использован" if used else "Осталась одна попытка заменить все три предложения"

func _refresh_offers_after_reroll() -> void:
	_selected_race = str(_game.race_offers[0])
	_build_race_cards()
	_update_detail_panel(true)
	_update_reroll_button_state()
	if _confirm_button != null and is_instance_valid(_confirm_button):
		_confirm_button.tooltip_text = "Подтвердить выбор: %s" % _selected_race

func _reroll_races() -> void:
	if bool(_game.race_rerolled) or _reroll_in_progress:
		return
	_reroll_in_progress = true
	if _reroll_button != null and is_instance_valid(_reroll_button):
		_reroll_button.disabled = true
	# Старые карточки гаснут, затем появляются новые.
	var transition: Tween = _game.create_tween()
	for race_value in _race_buttons.keys():
		var card := _race_buttons.get(race_value) as TextureButton
		if card != null and is_instance_valid(card):
			transition.parallel().tween_property(card, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	transition.tween_interval(0.05)
	transition.finished.connect(func() -> void:
		if _game == null or not is_instance_valid(_game) or not is_instance_valid(_overlay):
			_reroll_in_progress = false
			return
		var previous_offers: Array = _game.race_offers.duplicate()
		_game.race_offers = _game._roll_race_offers(previous_offers)
		_game.race_rerolled = true
		_reroll_in_progress = false
		_refresh_offers_after_reroll())

# ------------------------------------------------------------------ мелкие помощники

func _label(text_value: String, rect: Rect2, font_size: int, color: Color, h_align: int = HORIZONTAL_ALIGNMENT_LEFT, use_font: bool = false, heavy: bool = false, wrap: bool = false) -> Label:
	var label := Label.new()
	# Порядок важен: сначала перенос строк, потом текст, и только в конце размер —
	# иначе Godot растянет подпись на всю длину одной строки.
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(rect.size.x, 0.0)
	label.text = text_value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = h_align
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP if wrap else VERTICAL_ALIGNMENT_CENTER
	label.clip_text = false
	if use_font and _font != null:
		label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.07, 0.95))
	label.add_theme_constant_override("outline_size", 5 if heavy else 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _add_rule(parent: Control, center: Vector2, width: float, color: Color) -> void:
	var half: float = width * 0.5
	for side in [-1.0, 1.0]:
		var line := ColorRect.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.color = Color(color.r, color.g, color.b, 0.55)
		line.size = Vector2(half - 26.0, 1.0)
		line.position = Vector2(center.x - half if side < 0.0 else center.x + 26.0, center.y)
		parent.add_child(line)
		var small := _gem(color, 4.0, 0.8)
		small.position = Vector2(center.x + side * 18.0, center.y + 0.5)
		parent.add_child(small)
	var big := _gem(color, 8.0, 1.0)
	big.position = Vector2(center.x, center.y + 0.5)
	parent.add_child(big)

func _gem(color: Color, radius: float, alpha: float) -> Polygon2D:
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([Vector2(0, -radius), Vector2(radius, 0), Vector2(0, radius), Vector2(-radius, 0)])
	gem.color = Color(color.r, color.g, color.b, alpha)
	return gem

func _heritage_value(value: String) -> String:
	var normalized := value.strip_edges()
	var upper := normalized.to_upper()
	if upper.begins_with("НАСЛЕДИЕ · "):
		return normalized.substr("НАСЛЕДИЕ · ".length()).strip_edges()
	if upper.begins_with("НАСЛЕДИЕ "):
		return normalized.substr("НАСЛЕДИЕ ".length()).strip_edges()
	return normalized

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
			var candidate: String = word if line.is_empty() else line + " " + word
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

func restore_global_settings_button() -> void:
	if _game != null and _game.global_settings_button != null and is_instance_valid(_game.global_settings_button):
		_game.global_settings_button.visible = _global_settings_was_visible

func _show_race_talent_preview(rname: String, owner_overlay: Control) -> void:
	# Открывает экран «Древо наследия» в режиме просмотра: ничего не покупается и не сохраняется.
	if _game == null or not is_instance_valid(_game):
		return
	if owner_overlay == null or not is_instance_valid(owner_overlay):
		return
	if not _game.RACES.has(rname):
		return
	_game.show_talent_tree(rname, true, owner_overlay)
