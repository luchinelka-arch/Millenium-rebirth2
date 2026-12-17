extends "res://scripts/core/game_module_base.gd"

## Extracted settings responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _ensure_global_settings_button() -> void:
	if _game.global_settings_layer != null and is_instance_valid(_game.global_settings_layer):
		if _game.global_settings_button != null and is_instance_valid(_game.global_settings_button):
			return
	else:
		_game.global_settings_layer = CanvasLayer.new()
		_game.global_settings_layer.name = "PersistentSettingsLayer"
		_game.global_settings_layer.layer = 100
		_game.add_child(_game.global_settings_layer)
	_game.global_settings_button = Button.new()
	_game.global_settings_button.name = "PersistentSettingsButton"
	_game.global_settings_button.text = ""
	_game.global_settings_button.tooltip_text = "Настройки (доступны в любой момент)"
	_game.global_settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_game.global_settings_button.offset_left = -58.0
	_game.global_settings_button.offset_top = 8.0
	_game.global_settings_button.offset_right = -10.0
	_game.global_settings_button.offset_bottom = 56.0
	_game.global_settings_button.focus_mode = Control.FOCUS_NONE
	_game.global_settings_button.z_index = 100
	var gear_style = StyleBoxFlat.new()
	gear_style.bg_color = Color(0.055, 0.035, 0.08, 0.88)
	gear_style.set_border_width_all(0)
	gear_style.set_corner_radius_all(24)
	gear_style.shadow_color = Color(0.45, 0.25, 0.72, 0.32)
	gear_style.shadow_size = 6
	var gear_hover: StyleBoxFlat = gear_style.duplicate()
	gear_hover.bg_color = Color(0.18, 0.10, 0.25, 0.98)
	gear_hover.shadow_color = Color(0.68, 0.42, 0.92, 0.48)
	gear_hover.shadow_size = 9
	_game.global_settings_button.add_theme_stylebox_override("normal", gear_style)
	_game.global_settings_button.add_theme_stylebox_override("hover", gear_hover)
	_game.global_settings_button.add_theme_stylebox_override("pressed", gear_hover)
	_game.global_settings_button.add_theme_stylebox_override("focus", gear_hover)
	var gear_icon = TextureRect.new()
	gear_icon.name = "SettingsGearPixelIcon"
	gear_icon.custom_minimum_size = Vector2.ZERO
	gear_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gear_icon.texture = _game.MAP_SETTINGS_GEAR_ART
	gear_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gear_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gear_icon.modulate = Color("e3c4f4")
	gear_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.global_settings_button.add_child(gear_icon)
	# Set geometry after parenting: TextureRect must not keep the source sheet's
	# native 192px dimensions and leak beyond the top-right button.
	gear_icon.position = Vector2(6, 6)
	gear_icon.size = Vector2(36, 36)
	_game.global_settings_button.pressed.connect(_game.toggle_settings)
	_game.global_settings_layer.add_child(_game.global_settings_button)

func _make_settings_label(text_value: String, font_size: int = 14, color: Color = Color("d8d1e6")) -> Label:
	var label = Label.new()
	label.text = text_value
	var effective_font = _game._settings_font_size(font_size)
	label.add_theme_font_size_override("font_size", effective_font)
	label.add_theme_color_override("font_color", color)
	label.custom_minimum_size = Vector2(0, maxf(30.0, float(effective_font) * 1.42))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _make_settings_action_button(text_value: String, accent: Color, minimum_height: float = 60.0) -> Button:
	var button = Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, minimum_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", _game._settings_font_size(15))
	_game.style_button(button, accent)
	return button

func _close_settings_navigation() -> void:
	# Settings hide title-screen controls while open; help must not leave them hidden.
	_game._set_settings_background_controls_hidden(false)
	if _game.settings_window_layer != null and is_instance_valid(_game.settings_window_layer):
		_game.settings_window_layer.queue_free()
	_game.settings_window_layer = null
	if _game.settings_canvas_layer != null and is_instance_valid(_game.settings_canvas_layer):
		_game.settings_canvas_layer.queue_free()
	_game.settings_canvas_layer = null
	if _game.settings_previous_panel != null and is_instance_valid(_game.settings_previous_panel):
		_game.settings_previous_panel.queue_free()
	_game.settings_previous_panel = null
	_game.settings_panel = null

func _set_settings_background_controls_hidden(hidden: bool) -> void:
	if hidden:
		_game._settings_hidden_title_controls.clear()
		if _game.title_screen_layer != null and is_instance_valid(_game.title_screen_layer):
			for child in _game.title_screen_layer.get_children():
				if child is Button and child.visible:
					_game._settings_hidden_title_controls.append(child)
					child.visible = false
		_game._settings_global_button_was_visible = _game.global_settings_button != null and is_instance_valid(_game.global_settings_button) and _game.global_settings_button.visible
		if _game._settings_global_button_was_visible and _game.global_settings_button != null and is_instance_valid(_game.global_settings_button):
			_game.global_settings_button.visible = false
	else:
		for control in _game._settings_hidden_title_controls:
			if control != null and is_instance_valid(control):
				control.visible = true
		_game._settings_hidden_title_controls.clear()
		if _game._settings_global_button_was_visible and _game.global_settings_button != null and is_instance_valid(_game.global_settings_button):
			_game.global_settings_button.visible = true
		_game._settings_global_button_was_visible = false

func _style_settings_audio_toggle(toggle: CheckBox, accent: Color = Color("9878d3")) -> void:
	if toggle == null or not is_instance_valid(toggle): return
	toggle.modulate = Color.WHITE
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("171326", 1.0)
	normal.border_color = accent.darkened(0.14)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 14.0
	normal.content_margin_right = 14.0
	var hover = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("211a36", 1.0)
	hover.border_color = accent.lightened(0.24)
	var pressed = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("2b2144", 1.0)
	pressed.border_color = accent.lightened(0.30)
	var disabled = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("171326", 0.92)
	disabled.border_color = Color("625a70", 0.88)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var style: StyleBox = normal
		if state in ["hover", "focus"]: style = hover
		elif state in ["pressed", "hover_pressed"]: style = pressed
		elif state == "disabled": style = disabled
		toggle.add_theme_stylebox_override(state, style)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		toggle.add_theme_color_override(color_name, Color("f3eaff"))
	toggle.add_theme_color_override("font_disabled_color", Color("9b91ab"))
	toggle.add_theme_font_size_override("font_size", 17)

func _settings_font_size(base_size: int) -> int:
	# Settings are authored on the game's 1920x1080 logical canvas.
	# canvas_items stretch shrinks the rendered font with the real window, so
	# compensate against BOTH axes. This keeps small 900x470 windows readable.
	var window_size = DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0:
		return base_size
	var scale_x = 1920.0 / float(window_size.x)
	var scale_y = 1080.0 / float(window_size.y)
	var scale = clampf(maxf(scale_x, scale_y) * 1.12, 1.12, 2.45)
	return maxi(base_size, roundi(float(base_size) * scale))

func _settings_empty_style() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()

func _settings_soft_button_style(fill: Color, radius: int = 18) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(0)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

func _settings_glass_card_style(fill: Color = Color(0.18, 0.13, 0.27, 0.26), radius: int = 18, glow: float = 0.10) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(0)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.48, 0.31, 0.68, glow)
	style.shadow_size = 7 if glow > 0.0 else 0
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	return style

func _settings_button_palette(profile: String) -> Dictionary:
	# Amethyst glass: calm translucent materials, soft light, no PNG button frames.
	match profile:
		"primary_gold", "action_gold":
			return {"fill": Color(0.34, 0.27, 0.43, 0.42), "hover": Color(0.49, 0.38, 0.58, 0.58), "pressed": Color(0.24, 0.18, 0.33, 0.68), "accent": Color("dfc18d"), "muted": Color("8b775e"), "radius": 16, "shadow": Color(0.62, 0.44, 0.78, 0.18)}
		"danger_crimson":
			return {"fill": Color(0.34, 0.15, 0.23, 0.42), "hover": Color(0.48, 0.20, 0.31, 0.58), "pressed": Color(0.24, 0.10, 0.18, 0.68), "accent": Color("d58d9e"), "muted": Color("7a4e61"), "radius": 16, "shadow": Color(0.66, 0.24, 0.38, 0.16)}
		"nav_active":
			return {"fill": Color(0.42, 0.31, 0.57, 0.42), "hover": Color(0.48, 0.36, 0.64, 0.48), "pressed": Color(0.32, 0.22, 0.46, 0.62), "accent": Color("e4d3f5"), "muted": Color("87749e"), "radius": 16, "shadow": Color(0.57, 0.37, 0.78, 0.24)}
		"nav_idle":
			return {"fill": Color(0.15, 0.12, 0.23, 0.08), "hover": Color(0.34, 0.26, 0.47, 0.24), "pressed": Color(0.28, 0.20, 0.40, 0.36), "accent": Color("c4a9e3"), "muted": Color("817392"), "radius": 15, "shadow": Color(0.45, 0.29, 0.64, 0.12)}
		"selector_violet":
			return {"fill": Color(0.30, 0.22, 0.45, 0.34), "hover": Color(0.45, 0.32, 0.61, 0.50), "pressed": Color(0.22, 0.15, 0.36, 0.62), "accent": Color("d4b8ef"), "muted": Color("78658f"), "radius": 14, "shadow": Color(0.55, 0.34, 0.75, 0.18)}
		"close_medallion":
			return {"fill": Color(0.17, 0.13, 0.25, 0.26), "hover": Color(0.42, 0.29, 0.58, 0.46), "pressed": Color(0.24, 0.16, 0.36, 0.58), "accent": Color("e6d6f5"), "muted": Color("80718f"), "radius": 999, "shadow": Color(0.52, 0.33, 0.74, 0.18)}
		_:
			return {"fill": Color(0.20, 0.16, 0.29, 0.20), "hover": Color(0.34, 0.26, 0.46, 0.34), "pressed": Color(0.24, 0.18, 0.36, 0.48), "accent": Color("cfc0dd"), "muted": Color("776c85"), "radius": 15, "shadow": Color(0.42, 0.29, 0.58, 0.13)}

func _settings_texture_difficulty_frame(_profile: String) -> Texture2D:
	# Keep the authored medallions used for difficulty emblems; the surrounding choice is glass.
	return _game.V40_21_MAP_NODE_MEDALLION_ART

func _settings_button_frame(profile: String, tint: Color = Color.WHITE, state: String = "normal") -> StyleBoxFlat:
	var palette = _game._settings_button_palette(profile)
	var style = StyleBoxFlat.new()
	match state:
		"hover", "focus":
			style.bg_color = palette["hover"]
			style.shadow_size = 7
		"pressed", "hover_pressed":
			style.bg_color = palette["pressed"]
			style.shadow_size = 2
		"disabled":
			style.bg_color = Color(0.12, 0.10, 0.17, 0.12)
			style.shadow_size = 0
		_:
			style.bg_color = palette["fill"]
			style.shadow_size = 3
	style.set_border_width_all(0)
	style.set_corner_radius_all(int(palette["radius"]))
	style.shadow_color = palette["shadow"]
	style.shadow_offset = Vector2(0, 3 if state != "pressed" else 1)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	style.bg_color = Color(style.bg_color.r * tint.r, style.bg_color.g * tint.g, style.bg_color.b * tint.b, style.bg_color.a * tint.a)
	style.shadow_color = Color(style.shadow_color.r * tint.r, style.shadow_color.g * tint.g, style.shadow_color.b * tint.b, style.shadow_color.a * tint.a)
	return style

func _settings_difficulty_frame(profile: String, tint: Color = Color.WHITE) -> StyleBoxFlat:
	var style = _game._settings_button_frame(profile, tint)
	style.set_corner_radius_all(18)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	style.shadow_size = 8 if profile == "nav_active" else 3
	return style

func _settings_apply_button_frame(button: Button, profile: String = "secondary_silver") -> void:
	if button == null: return
	var hover_profile = "nav_active" if profile == "nav_idle" else profile
	button.add_theme_stylebox_override("normal", _game._settings_button_frame(profile, Color.WHITE, "normal"))
	button.add_theme_stylebox_override("hover", _game._settings_button_frame(hover_profile, Color.WHITE, "hover"))
	button.add_theme_stylebox_override("pressed", _game._settings_button_frame(hover_profile, Color.WHITE, "pressed"))
	button.add_theme_stylebox_override("hover_pressed", _game._settings_button_frame(hover_profile, Color.WHITE, "pressed"))
	button.add_theme_stylebox_override("focus", _game._settings_button_frame(hover_profile, Color.WHITE, "hover"))
	button.add_theme_stylebox_override("disabled", _game._settings_button_frame(profile, Color.WHITE, "disabled"))
	button.add_theme_constant_override("h_separation", 10)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _settings_apply_round_button_frame(button: Button, accent: Color = Color("b895e2")) -> void:
	if button == null: return
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("21162f", 0.78)
	normal.set_border_width_all(0)
	normal.set_corner_radius_all(999)
	normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.20)
	normal.shadow_size = 3
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color("3a2850", 0.96)
	hover.shadow_color = Color(accent.r, accent.g, accent.b, 0.38)
	hover.shadow_size = 6
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color("4a2d5a", 0.98)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", _game._settings_soft_button_style(Color("21162f", 0.35), 999))

func _settings_style_text_button(button: Button, color: Color = Color("d9c8ee"), font_size: int = 15, profile: String = "secondary_silver") -> void:
	if button == null: return
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", _game._settings_font_size(font_size))
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", color.lightened(0.22))
	button.add_theme_color_override("font_pressed_color", Color("fff0d4"))
	button.add_theme_color_override("font_disabled_color", Color("82798d"))
	_game._settings_apply_button_frame(button, profile)

func _settings_style_checkbox(toggle: CheckBox, accent: Color = Color("b995e4")) -> void:
	if toggle == null: return
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle.add_theme_font_size_override("font_size", _game._settings_font_size(16))
	toggle.add_theme_color_override("font_color", Color("f1eaf8"))
	toggle.add_theme_color_override("font_hover_color", Color("fff4df"))
	toggle.add_theme_color_override("font_pressed_color", Color("fff0d4"))
	toggle.add_theme_color_override("font_disabled_color", Color("81778f"))
	toggle.add_theme_constant_override("h_separation", 12)
	var normal = _game._settings_button_frame("nav_idle", Color.WHITE, "normal")
	var hover = _game._settings_button_frame("nav_active", Color.WHITE, "hover")
	var pressed = _game._settings_button_frame("nav_active", Color.WHITE, "pressed")
	var disabled = _game._settings_button_frame("nav_idle", Color.WHITE, "disabled")
	for style in [normal, hover, pressed, disabled]:
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 5.0
		style.content_margin_bottom = 5.0
	toggle.add_theme_stylebox_override("normal", normal)
	toggle.add_theme_stylebox_override("hover", hover)
	toggle.add_theme_stylebox_override("pressed", pressed)
	toggle.add_theme_stylebox_override("hover_pressed", pressed)
	toggle.add_theme_stylebox_override("focus", hover)
	toggle.add_theme_stylebox_override("disabled", disabled)

func _settings_style_slider(slider: HSlider, accent: Color = Color("b38cda")) -> void:
	if slider == null: return
	slider.focus_mode = Control.FOCUS_NONE
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var track = StyleBoxFlat.new()
	track.bg_color = Color("51445f", 0.90)
	track.set_corner_radius_all(8)
	track.content_margin_top = 2.0
	track.content_margin_bottom = 2.0
	var active = StyleBoxFlat.new()
	active.bg_color = accent
	active.set_corner_radius_all(8)
	active.content_margin_top = 2.0
	active.content_margin_bottom = 2.0
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", active)
	slider.add_theme_stylebox_override("grabber_area_highlight", active)

func _settings_add_page_heading(parent: VBoxContainer, title_text: String, subtitle_text: String) -> void:
	var title = Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", _game._settings_font_size(28))
	title.add_theme_color_override("font_color", Color("f1e8f8"))
	title.add_theme_color_override("font_shadow_color", Color(0.35, 0.21, 0.52, 0.34))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.custom_minimum_size = Vector2(0, float(_game._settings_font_size(28)) * 1.20)
	parent.add_child(title)
	var subtitle = Label.new()
	subtitle.text = subtitle_text
	subtitle.add_theme_font_size_override("font_size", _game._settings_font_size(13))
	subtitle.add_theme_color_override("font_color", Color("bdb0ce"))
	subtitle.custom_minimum_size = Vector2(0, float(_game._settings_font_size(13)) * 1.28)
	parent.add_child(subtitle)
	_game._settings_add_rune_separator(parent)

func _settings_add_rune_separator(parent: VBoxContainer) -> void:
	var row = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rune = Label.new()
	rune.text = "✧"
	rune.custom_minimum_size = Vector2(24, 16)
	rune.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rune.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rune.add_theme_font_size_override("font_size", _game._settings_font_size(13))
	rune.add_theme_color_override("font_color", Color("c4a4e7", 0.72))
	rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rune)
	parent.add_child(row)


func _settings_add_volume_row(parent: VBoxContainer, title_text: String, initial_db: float, changed: Callable) -> HSlider:
	var row = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 38)
	row.add_theme_constant_override("separation", 14)
	var title = Label.new()
	title.text = title_text
	title.custom_minimum_size = Vector2(110, 0)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", _game._settings_font_size(13))
	title.add_theme_color_override("font_color", Color("c9bdd7"))
	row.add_child(title)
	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = clampf((initial_db + 34.0) / 0.34, 0.0, 100.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 26)
	_game._settings_style_slider(slider)
	var value_label = Label.new()
	value_label.text = "%d%%" % int(round(slider.value))
	value_label.custom_minimum_size = Vector2(48, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", _game._settings_font_size(14))
	value_label.add_theme_color_override("font_color", Color("dfc49a"))
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d%%" % int(round(value))
		if changed.is_valid(): changed.call(value))
	row.add_child(slider)
	row.add_child(value_label)
	parent.add_child(row)
	return slider

func _settings_make_category_button(key: String, title_text: String, group: ButtonGroup) -> Button:
	var button = Button.new()
	button.name = "SettingsTab_" + key
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size = Vector2(0, 54)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_color_override("font_color", Color("d8cde4"))
	button.add_theme_color_override("font_hover_color", Color("fff1dc"))
	button.add_theme_color_override("font_pressed_color", Color("f5e4c4"))
	button.add_theme_color_override("font_disabled_color", Color("837a90"))
	button.add_theme_stylebox_override("normal", _game._settings_button_frame("nav_idle", Color.WHITE, "normal"))
	button.add_theme_stylebox_override("disabled", _game._settings_button_frame("nav_idle", Color.WHITE, "disabled"))
	button.add_theme_stylebox_override("focus", _game._settings_button_frame("nav_active", Color.WHITE, "hover"))
	button.add_theme_stylebox_override("hover", _game._settings_button_frame("nav_active", Color.WHITE, "hover"))
	button.add_theme_stylebox_override("pressed", _game._settings_button_frame("nav_active", Color.WHITE, "pressed"))
	button.add_theme_stylebox_override("hover_pressed", _game._settings_button_frame("nav_active", Color.WHITE, "pressed"))
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var row = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12.0
	row.offset_right = -10.0
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var marker = ColorRect.new()
	marker.name = "ActiveMarker"
	marker.custom_minimum_size = Vector2(3, 24)
	marker.color = Color("d9b8f4")
	marker.visible = false
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(marker)
	var icon_paths = {
		"sound":"res://assets/ui/settings_archive/nav/nav_sound.svg",
		"video":"res://assets/ui/settings_archive/nav/nav_video.svg",
		"game":"res://assets/ui/settings_archive/nav/nav_game.svg",
		"progress":"res://assets/ui/settings_archive/nav/nav_progress.svg",
		"help":"res://assets/ui/settings_archive/nav/nav_help.svg"
	}
	var icon_rect = TextureRect.new()
	icon_rect.name = "SettingsTabIcon"
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.texture = load(str(icon_paths.get(key, ""))) as Texture2D
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.custom_minimum_size = Vector2(22, 22)
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon_rect.modulate = Color("bfa6dc")
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_rect)
	var label = Label.new()
	label.name = "SettingsTabLabel"
	label.text = title_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _game._settings_font_size(16))
	label.add_theme_color_override("font_color", Color("d8cde4"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	button.add_child(row)
	button.toggled.connect(func(active: bool) -> void:
		marker.visible = active
		icon_rect.modulate = Color("f3d9aa") if active else Color("bfa6dc")
		label.add_theme_color_override("font_color", Color("fff0d4") if active else Color("d8cde4")))	
	return button

func _settings_clear_radio_widgets() -> void:
	_game.radio_option = null
	_game.radio_track_label = null

func _settings_render_category(category: String, scroll: ScrollContainer) -> void:
	if scroll == null or not is_instance_valid(scroll): return
	_game._settings_current_category = category
	var content = scroll.get_node_or_null("SettingsContent") as VBoxContainer
	if content == null:
		content = VBoxContainer.new()
		content.name = "SettingsContent"
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_theme_constant_override("separation", 15)
		scroll.add_child(content)
	content.custom_minimum_size.x = maxf(0.0, scroll.size.x - 18.0)
	content.add_theme_constant_override("separation", 15)
	for child in content.get_children():
		child.queue_free()
	_game._settings_clear_radio_widgets()
	match category:
		"sound": _game._settings_build_sound_page(content)
		"video": _game._settings_build_video_page(content)
		"game": _game._settings_build_game_page(content)
		"progress": _game._settings_build_progress_page(content)
		"help": _game._settings_build_help_page(content)
		_: _game._settings_build_sound_page(content)

func _settings_build_sound_page(content: VBoxContainer) -> void:
	_game._settings_add_page_heading(content, "Звуковая среда", "Музыка мира, радиостанция и звуковые эффекты")
	var audio_columns = HBoxContainer.new()
	audio_columns.name = "SettingsAudioColumns"
	audio_columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	audio_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_columns.custom_minimum_size = Vector2(0, 168)
	audio_columns.add_theme_constant_override("separation", 24)
	var music_card = PanelContainer.new()
	music_card.name = "SettingsMusicGlassCard"
	music_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_card.custom_minimum_size = Vector2(0, 168)
	music_card.add_theme_stylebox_override("panel", _game._settings_glass_card_style(Color(0.20, 0.15, 0.30, 0.32), 20, 0.10))
	var music_block = VBoxContainer.new()
	music_block.name = "SettingsMusicColumn"
	music_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	music_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_block.add_theme_constant_override("separation", 9)
	music_card.add_child(music_block)
	var music_header = HBoxContainer.new()
	music_header.add_theme_constant_override("separation", 12)
	var music_toggle = CheckBox.new()
	music_toggle.name = "SettingsMusicToggle"
	music_toggle.text = "♫   МУЗЫКА"
	music_toggle.button_pressed = _game.music_on
	music_toggle.custom_minimum_size = Vector2(198, 44)
	music_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_game._settings_style_checkbox(music_toggle)
	var music_state = Label.new()
	music_state.text = "ВКЛЮЧЕНА" if _game.music_on else "ВЫКЛЮЧЕНА"
	music_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	music_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	music_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	music_state.add_theme_font_size_override("font_size", _game._settings_font_size(12))
	music_state.add_theme_color_override("font_color", Color("d0a9eb"))
	music_toggle.toggled.connect(func(on: bool) -> void:
		_game.music_on = on
		music_state.text = "ВКЛЮЧЕНА" if on else "ВЫКЛЮЧЕНА"
		_game.apply_audio_settings())
	music_header.add_child(music_toggle)
	music_header.add_child(music_state)
	music_block.add_child(music_header)
	var music_note = _game._make_settings_label("Музыка мира и атмосфера забега", 11, Color("b7a9c8"))
	music_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	music_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	music_note.custom_minimum_size.y = float(_game._settings_font_size(11)) * 1.25
	music_block.add_child(music_note)
	_game._settings_add_volume_row(music_block, "ГРОМКОСТЬ", _game.music_vol, func(value: float) -> void:
		_game.music_vol = -34.0 + value * 0.34
		_game.apply_audio_settings())

	var sfx_card = PanelContainer.new()
	sfx_card.name = "SettingsEffectsGlassCard"
	sfx_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_card.custom_minimum_size = Vector2(0, 168)
	sfx_card.add_theme_stylebox_override("panel", _game._settings_glass_card_style(Color(0.20, 0.15, 0.30, 0.32), 20, 0.10))
	var sfx_block = VBoxContainer.new()
	sfx_block.name = "SettingsEffectsColumn"
	sfx_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sfx_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_block.add_theme_constant_override("separation", 9)
	sfx_card.add_child(sfx_block)
	var sound_header = HBoxContainer.new()
	sound_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sound_header.add_theme_constant_override("separation", 10)
	var sound_toggle = CheckBox.new()
	sound_toggle.name = "SettingsSoundToggle"
	sound_toggle.text = "◈   ЭФФЕКТЫ"
	sound_toggle.button_pressed = _game.sfx_on
	sound_toggle.custom_minimum_size = Vector2(192, 44)
	sound_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_game._settings_style_checkbox(sound_toggle)
	var sound_state = Label.new()
	sound_state.text = "ВКЛЮЧЕНЫ" if _game.sfx_on else "ВЫКЛЮЧЕНЫ"
	sound_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sound_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sound_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sound_state.add_theme_font_size_override("font_size", _game._settings_font_size(12))
	sound_state.add_theme_color_override("font_color", Color("d0a9eb"))
	sound_toggle.toggled.connect(func(on: bool) -> void:
		_game.sfx_on = on
		var amb_snd = _game._architecture_modules.get("battle_ambience")
		if amb_snd != null:
			if on and _game.bg_rect != null and is_instance_valid(_game.bg_rect) and _game.bg_rect.visible:
				amb_snd.set_battle_active(true)
			else:
				amb_snd.refresh_volume()
		sound_state.text = "ВКЛЮЧЕНЫ" if on else "ВЫКЛЮЧЕНЫ"
		_game._save_radio_preferences())
	sound_header.add_child(sound_toggle)
	sound_header.add_child(sound_state)
	sfx_block.add_child(sound_header)
	var sfx_note = _game._make_settings_label("Звуки мира, событий и сражений", 11, Color("b7a9c8"))
	sfx_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sfx_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sfx_note.custom_minimum_size.y = float(_game._settings_font_size(11)) * 1.25
	sfx_block.add_child(sfx_note)
	_game._settings_add_volume_row(sfx_block, "ГРОМКОСТЬ", _game.sfx_vol, func(value: float) -> void:
		_game.sfx_vol = -34.0 + value * 0.34
		var amb_snd = _game._architecture_modules.get("battle_ambience")
		if amb_snd != null: amb_snd.refresh_volume()
		_game._save_radio_preferences())
	audio_columns.add_child(music_card)
	audio_columns.add_child(sfx_card)
	content.add_child(audio_columns)
	_game._settings_add_rune_separator(content)
	content.add_child(_game._make_settings_label("РАДИО · МУЗЫКАЛЬНАЯ ТЕМА", 11, Color("e0c28f")))
	var radio_row = HBoxContainer.new()
	radio_row.alignment = BoxContainer.ALIGNMENT_CENTER
	radio_row.custom_minimum_size = Vector2(0, 44)
	radio_row.add_theme_constant_override("separation", 16)
	var radio_prev = Button.new()
	radio_prev.name = "SettingsRadioPrevious"
	radio_prev.text = "‹"
	radio_prev.custom_minimum_size = Vector2(38, 34)
	_game._settings_style_text_button(radio_prev, Color("e9d8fa"), 18, "selector_violet")
	_game._settings_apply_round_button_frame(radio_prev, Color("b99add"))
	radio_prev.pressed.connect(func() -> void: _game._cycle_radio_track(-1))
	radio_row.add_child(radio_prev)
	_game.radio_track_label = Label.new()
	_game.radio_track_label.name = "SettingsRadioTrackName"
	_game.radio_track_label.text = str(_game.RADIO_TRACKS[clampi(_game.radio_track_index, 0, _game.RADIO_TRACKS.size() - 1)]["name"]) if not _game.RADIO_TRACKS.is_empty() else "Нет доступных треков"
	_game.radio_track_label.custom_minimum_size = Vector2(270, 0)
	_game.radio_track_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_game.radio_track_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game.radio_track_label.add_theme_font_size_override("font_size", _game._settings_font_size(16))
	_game.radio_track_label.add_theme_color_override("font_color", Color("f0ddbd"))
	radio_row.add_child(_game.radio_track_label)
	var radio_next = Button.new()
	radio_next.name = "SettingsRadioNext"
	radio_next.text = "›"
	radio_next.custom_minimum_size = Vector2(38, 34)
	_game._settings_style_text_button(radio_next, Color("e9d8fa"), 18, "selector_violet")
	_game._settings_apply_round_button_frame(radio_next, Color("b99add"))
	radio_next.pressed.connect(func() -> void: _game._cycle_radio_track(1))
	radio_row.add_child(radio_next)
	content.add_child(radio_row)
	_game._settings_add_radio_mode_row(content)
	# Keep the legacy OptionButton node hidden for compatibility with existing preference code.
	_game.radio_option = OptionButton.new()
	_game.radio_option.name = "SettingsRadioTrackSource"
	_game.radio_option.visible = false
	for track in _game.RADIO_TRACKS:
		_game.radio_option.add_item(str(track["name"]))
	_game.radio_option.select(clampi(_game.radio_track_index, 0, maxi(0, _game.RADIO_TRACKS.size() - 1)))
	content.add_child(_game.radio_option)

func _settings_add_radio_mode_row(content: VBoxContainer) -> void:
	# Два режима радио: «Один трек» повторяет выбранную песню, «Подряд» играет список
	# по очереди и после последнего трека возвращается к первому.
	content.add_child(_game._make_settings_label("РЕЖИМ РАДИО", 11, Color("e0c28f")))
	var mode_row = HBoxContainer.new()
	mode_row.name = "SettingsRadioModeRow"
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.custom_minimum_size = Vector2(0, 48)
	mode_row.add_theme_constant_override("separation", 14)
	var group = ButtonGroup.new()
	var single_btn = Button.new()
	single_btn.name = "SettingsRadioModeSingle"
	single_btn.text = "ОДИН ТРЕК ПО КРУГУ"
	var chain_btn = Button.new()
	chain_btn.name = "SettingsRadioModePlaylist"
	chain_btn.text = "ПОДРЯД ПО СПИСКУ"
	var mode_note = _game._make_settings_label("", 11, Color("b7a9c8"))
	mode_note.name = "SettingsRadioModeNote"
	mode_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for pair in [[single_btn, false], [chain_btn, true]]:
		var btn: Button = pair[0]
		btn.toggle_mode = true
		btn.button_group = group
		btn.custom_minimum_size = Vector2(250, 40)
		btn.button_pressed = (bool(pair[1]) == _game.radio_playlist_mode)
		_game._settings_style_text_button(btn, Color("f0e4fa"), 18, "nav_idle")
		mode_row.add_child(btn)
	var refresh = func() -> void:
		for pair in [[single_btn, false], [chain_btn, true]]:
			var b: Button = pair[0]
			var active = bool(pair[1]) == _game.radio_playlist_mode
			_game._settings_apply_button_frame(b, "nav_active" if active else "nav_idle")
			b.add_theme_color_override("font_color", Color("fff0d4") if active else Color("cbb9de"))
		mode_note.text = "Песни идут одна за другой; после последней снова играет первая." if _game.radio_playlist_mode else "Играет выбранная песня и повторяется, пока вы не выберете другую."
	single_btn.pressed.connect(func() -> void:
		_game._set_radio_playlist_mode(false)
		refresh.call())
	chain_btn.pressed.connect(func() -> void:
		_game._set_radio_playlist_mode(true)
		refresh.call())
	refresh.call()
	content.add_child(mode_row)
	content.add_child(mode_note)

func _settings_style_option_button(option: OptionButton) -> void:
	if option == null: return
	option.focus_mode = Control.FOCUS_NONE
	option.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	option.add_theme_font_size_override("font_size", _game._settings_font_size(17))
	option.add_theme_color_override("font_color", Color("f0dfc2"))
	option.add_theme_color_override("font_hover_color", Color("fff0d2"))
	option.add_theme_color_override("font_pressed_color", Color("fff0d2"))
	var selector_normal = _game._settings_button_frame("selector_violet", Color.WHITE, "normal")
	var selector_hover = _game._settings_button_frame("selector_violet", Color.WHITE, "hover")
	var selector_pressed = _game._settings_button_frame("selector_violet", Color.WHITE, "pressed")
	var selector_disabled = _game._settings_button_frame("selector_violet", Color.WHITE, "disabled")
	for selector_style in [selector_normal, selector_hover, selector_pressed, selector_disabled]:
		selector_style.content_margin_left = 18.0
		selector_style.content_margin_right = 18.0
	option.add_theme_stylebox_override("normal", selector_normal)
	option.add_theme_stylebox_override("hover", selector_hover)
	option.add_theme_stylebox_override("pressed", selector_pressed)
	option.add_theme_stylebox_override("focus", selector_hover)
	option.add_theme_stylebox_override("disabled", selector_disabled)
	option.add_theme_constant_override("h_separation", 12)
	var popup = option.get_popup()
	var popup_style = _game._settings_soft_button_style(Color("171225", 0.99), 10)
	popup_style.set_border_width_all(0)
	popup_style.shadow_color = Color(0.32, 0.17, 0.48, 0.28)
	popup_style.shadow_size = 6
	popup.add_theme_stylebox_override("panel", popup_style)
	var popup_hover_style = _game._settings_soft_button_style(Color("35254d", 0.99), 7)
	popup_hover_style.border_color = Color("b18be5", 0.92)
	popup_hover_style.set_border_width_all(1)
	popup_hover_style.content_margin_left = 12.0
	popup_hover_style.content_margin_right = 12.0
	popup_hover_style.content_margin_top = 6.0
	popup_hover_style.content_margin_bottom = 6.0
	popup.add_theme_stylebox_override("hover", popup_hover_style)
	popup.add_theme_stylebox_override("pressed", popup_hover_style)
	popup.add_theme_constant_override("v_separation", 8)
	popup.add_theme_constant_override("item_start_padding", 12)
	popup.add_theme_constant_override("item_end_padding", 12)
	popup.add_theme_font_size_override("font_size", 16)
	popup.add_theme_color_override("font_color", Color("e5d7f0"))
	popup.add_theme_color_override("font_hover_color", Color("fff0d2"))
	popup.add_theme_color_override("font_selected_color", Color("f3d9a8"))

func _settings_build_video_page(content: VBoxContainer) -> void:
	_game._settings_add_page_heading(content, "Экран и изображение", "Выбери удобный режим отображения мира Runi")
	content.add_child(_game._make_settings_label("РАЗРЕШЕНИЕ ОКНА", 13, Color("d3b98e")))
	var resolution_row = HBoxContainer.new()
	resolution_row.custom_minimum_size = Vector2(0, 62)
	resolution_row.alignment = BoxContainer.ALIGNMENT_CENTER
	resolution_row.add_theme_constant_override("separation", 16)
	var resolution_option = OptionButton.new()
	resolution_option.name = "SettingsResolutionOption"
	resolution_option.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resolution_option.custom_minimum_size = Vector2(270, 52)
	_game._settings_style_option_button(resolution_option)
	var screen_size = DisplayServer.screen_get_size()
	for resolution_def in _game.DISPLAY_RESOLUTIONS:
		var resolution_size: Vector2i = resolution_def["size"]
		resolution_option.add_item(str(resolution_def["label"]))
		resolution_option.set_item_disabled(resolution_option.item_count - 1, resolution_size.x > screen_size.x or resolution_size.y > screen_size.y)
	_game.resolution_index = clampi(_game.resolution_index, 0, _game.DISPLAY_RESOLUTIONS.size() - 1)
	resolution_option.select(_game.resolution_index)
	resolution_option.item_selected.connect(func(index: int) -> void:
		_game.resolution_index = clampi(index, 0, _game.DISPLAY_RESOLUTIONS.size() - 1)
		_game._apply_display_preferences()
		_game._save_radio_preferences())
	resolution_row.add_child(resolution_option)
	var fullscreen_box = CheckBox.new()
	fullscreen_box.name = "SettingsFullscreenToggle"
	fullscreen_box.text = "Полный экран"
	fullscreen_box.button_pressed = _game.fullscreen_enabled
	# Fullscreen uses the monitor-native mode, so window resolution must start disabled too.
	resolution_option.disabled = _game.fullscreen_enabled
	fullscreen_box.custom_minimum_size = Vector2(260, 76)
	_game._settings_style_checkbox(fullscreen_box)
	fullscreen_box.toggled.connect(func(enabled: bool) -> void:
		_game.fullscreen_enabled = enabled
		resolution_option.disabled = enabled
		_game._apply_display_preferences()
		_game._save_radio_preferences())
	resolution_row.add_child(fullscreen_box)
	content.add_child(resolution_row)
	var note = _game._make_settings_label("В оконном режиме можно выбрать размер окна. В полноэкранном режиме используется разрешение монитора.", 12, Color("a99bbd"))
	note.custom_minimum_size = Vector2(0, 42)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(note)
	_game._settings_add_rune_separator(content)
	content.add_child(_game._make_settings_label("КАЧЕСТВО ИЗОБРАЖЕНИЯ", 13, Color("d3b98e")))
	var quality_note = _game._make_settings_label("Пиксельная графика использует чёткую фильтрацию без размытия. Масштабирование сохраняет пропорции игрового поля.", 14, Color("d9cce6"))
	quality_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quality_note.custom_minimum_size = Vector2(0, 46)
	content.add_child(quality_note)

func _settings_build_game_page(content: VBoxContainer) -> void:
	_game._settings_add_page_heading(content, "Правила испытания", "Выбери темп и суровость своего путешествия")
	content.add_child(_game._make_settings_label("УРОВЕНЬ СЛОЖНОСТИ", 17, Color("e4c78f")))
	var difficulty_row = HBoxContainer.new()
	difficulty_row.name = "SettingsDifficultyChoices"
	difficulty_row.custom_minimum_size = Vector2(0, 132)
	difficulty_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	difficulty_row.add_theme_constant_override("separation", 12)
	var difficulty_group = ButtonGroup.new()
	var difficulty_halo = load("res://assets/ui/settings_archive/difficulty/difficulty_halo.png") as Texture2D
	var difficulties = [
		{"name":"Лошпедус", "value":0.35, "icon":"res://assets/ui/settings_archive/difficulty/difficulty_loshpedus_crescent.png", "desc":"Очень спокойный режим для знакомства с игрой."},
		{"name":"Легко", "value":0.8, "icon":"res://assets/ui/settings_archive/difficulty/difficulty_easy_compass.png", "desc":"Более мягкие противники и прощающий темп."},
		{"name":"Норма", "value":1.0, "icon":"res://assets/ui/settings_archive/difficulty/difficulty_normal_crystal.png", "desc":"Задуманный баланс испытания."},
		{"name":"Сложно", "value":1.3, "icon":"res://assets/ui/settings_archive/difficulty/difficulty_hard_thorn_crown.png", "desc":"Более опасные сражения и высокая цена ошибки."}
	]
	var difficulty_widgets: Array[Dictionary] = []
	var difficulty_description = Label.new()
	difficulty_description.name = "SettingsDifficultyDescription"
	difficulty_description.add_theme_font_size_override("font_size", _game._settings_font_size(17))
	difficulty_description.add_theme_color_override("font_color", Color("e1d3eb"))
	difficulty_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	difficulty_description.custom_minimum_size = Vector2(0, float(_game._settings_font_size(17)) * 1.55)
	for difficulty_def in difficulties:
		var difficulty_button = Button.new()
		difficulty_button.name = "SettingsDifficulty_" + str(difficulty_def["name"])
		difficulty_button.text = ""
		difficulty_button.tooltip_text = str(difficulty_def["desc"])
		difficulty_button.toggle_mode = true
		difficulty_button.button_group = difficulty_group
		difficulty_button.button_pressed = is_equal_approx(_game.difficulty, float(difficulty_def["value"]))
		difficulty_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		difficulty_button.custom_minimum_size = Vector2(0, 138)
		difficulty_button.add_theme_stylebox_override("normal", _game._settings_difficulty_frame("secondary_silver"))
		difficulty_button.add_theme_stylebox_override("hover", _game._settings_difficulty_frame("selector_violet"))
		difficulty_button.add_theme_stylebox_override("pressed", _game._settings_difficulty_frame("nav_active"))
		difficulty_button.add_theme_stylebox_override("hover_pressed", _game._settings_difficulty_frame("nav_active"))
		difficulty_button.add_theme_stylebox_override("focus", _game._settings_difficulty_frame("selector_violet"))
		difficulty_button.add_theme_stylebox_override("disabled", _game._settings_difficulty_frame("secondary_silver"))
		difficulty_button.focus_mode = Control.FOCUS_NONE
		difficulty_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var column = VBoxContainer.new()
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		column.offset_left = 4.0
		column.offset_right = -4.0
		column.offset_top = 4.0
		column.offset_bottom = -4.0
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 2)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon_holder = Control.new()
		icon_holder.custom_minimum_size = Vector2(0, 92)
		icon_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var halo = TextureRect.new()
		halo.name = "DifficultyHalo"
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.texture = difficulty_halo
		halo.stretch_mode = TextureRect.STRETCH_SCALE
		halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		halo.modulate = Color(1, 1, 1, 0.0)
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_holder.add_child(halo)
		var difficulty_frame = TextureRect.new()
		difficulty_frame.name = "DifficultyFrame"
		difficulty_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		difficulty_frame.texture = _game._settings_texture_difficulty_frame("selected" if difficulty_button.button_pressed else "normal")
		difficulty_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		difficulty_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		difficulty_frame.set_anchors_preset(Control.PRESET_CENTER)
		difficulty_frame.offset_left = -52.0
		difficulty_frame.offset_top = -52.0
		difficulty_frame.offset_right = 52.0
		difficulty_frame.offset_bottom = 52.0
		difficulty_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		difficulty_frame.modulate = Color("fff0d4") if difficulty_button.button_pressed else Color("c4b8d5")
		icon_holder.add_child(difficulty_frame)
		var icon_rect = TextureRect.new()
		icon_rect.name = "DifficultyEmblem"
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.texture = load(str(difficulty_def["icon"])) as Texture2D
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(70, 70)
		icon_rect.set_anchors_preset(Control.PRESET_CENTER)
		icon_rect.offset_left = -35.0
		icon_rect.offset_top = -35.0
		icon_rect.offset_right = 35.0
		icon_rect.offset_bottom = 35.0
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_holder.add_child(icon_rect)
		column.add_child(icon_holder)
		var name_label = Label.new()
		name_label.name = "DifficultyName"
		name_label.text = str(difficulty_def["name"])
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", _game._settings_font_size(16))
		name_label.add_theme_color_override("font_color", Color("e7d8bd"))
		name_label.custom_minimum_size = Vector2(0, 28)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(name_label)
		difficulty_button.add_child(column)
		var selected_value = float(difficulty_def["value"])
		var selected_desc = str(difficulty_def["desc"])
		var icon_info = {"button": difficulty_button, "halo": halo, "icon": icon_rect, "label": name_label, "frame": difficulty_frame}
		difficulty_widgets.append(icon_info)
		var difficulty_locked: bool = _difficulty_locked()
		if difficulty_locked:
			difficulty_button.tooltip_text = "Сложность меняется только в главном меню, когда нет начатого забега."
		difficulty_button.pressed.connect(func() -> void:
			if _difficulty_locked():
				_game._show_dialogue("Сложность нельзя менять во время забега. Сделайте это в главном меню, пока нет начатого забега.", 3.2, Color("f2ce7e"))
				difficulty_button.button_pressed = is_equal_approx(_game.difficulty, selected_value)
				return
			_game.difficulty = selected_value
			difficulty_description.text = selected_desc
			_game._save_radio_preferences()
			for widget in difficulty_widgets:
				var selected: bool = widget["button"] == difficulty_button
				(widget["frame"] as TextureRect).texture = _game._settings_texture_difficulty_frame("selected" if selected else "normal")
				(widget["frame"] as TextureRect).modulate = Color("fff0d4") if selected else Color("c4b8d5")
				(widget["halo"] as TextureRect).modulate = Color(1, 1, 1, 1.0 if selected else 0.0)
				(widget["icon"] as TextureRect).modulate = Color.WHITE if selected else Color(0.84, 0.80, 0.92, 0.92)
				(widget["label"] as Label).add_theme_color_override("font_color", Color("f4dba9") if selected else Color("c8bdd5")))
		difficulty_button.mouse_entered.connect(func() -> void:
			if not difficulty_button.button_pressed:
				difficulty_frame.texture = _game._settings_texture_difficulty_frame("hover")
				difficulty_frame.modulate = Color("f3dcff")
				halo.modulate = Color(1, 1, 1, 0.42)
				icon_rect.modulate = Color(1.0, 0.97, 1.0, 1.0))
		difficulty_button.mouse_exited.connect(func() -> void:
			if not difficulty_button.button_pressed:
				difficulty_frame.texture = _game._settings_texture_difficulty_frame("normal")
				difficulty_frame.modulate = Color("c4b8d5")
				halo.modulate = Color(1, 1, 1, 0.0)
				icon_rect.modulate = Color(0.84, 0.80, 0.92, 0.92))
		difficulty_row.add_child(difficulty_button)
		if is_equal_approx(_game.difficulty, selected_value):
			difficulty_description.text = selected_desc
	content.add_child(difficulty_row)
	for widget in difficulty_widgets:
		var selected_button = widget["button"] as Button
		var selected: bool = selected_button.button_pressed
		(widget["frame"] as TextureRect).texture = _game._settings_texture_difficulty_frame("selected" if selected else "normal")
		(widget["frame"] as TextureRect).modulate = Color("fff0d4") if selected else Color("c4b8d5")
		(widget["halo"] as TextureRect).modulate = Color(1, 1, 1, 1.0 if selected else 0.0)
		(widget["icon"] as TextureRect).modulate = Color.WHITE if selected else Color(0.84, 0.80, 0.92, 0.92)
		(widget["label"] as Label).add_theme_color_override("font_color", Color("f4dba9") if selected else Color("c8bdd5"))
	content.add_child(difficulty_description)
	_game._settings_add_rune_separator(content)
	var info_text = "Сложность применяется при следующем расчёте противников."
	if _difficulty_locked():
		info_text = "🔒 Забег уже начат: сложность можно менять только в главном меню, когда нет начатого забега."
	var info = _game._make_settings_label(info_text, 13, Color("f2ce7e") if _difficulty_locked() else Color("c7bbd5"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.y = float(_game._settings_font_size(13)) * 1.35
	content.add_child(info)
	# V90: скорость анимации бросков d6 и d20 — чтобы не ждать каждый бросок.
	_game._settings_add_rune_separator(content)
	content.add_child(_game._make_settings_label("СКОРОСТЬ БРОСКОВ КОСТЕЙ", 17, Color("e4c78f")))
	var speed_row = HBoxContainer.new()
	speed_row.name = "SettingsDiceSpeedChoices"
	speed_row.custom_minimum_size = Vector2(0, 64)
	speed_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_row.add_theme_constant_override("separation", 12)
	var speed_group = ButtonGroup.new()
	var speeds = [
		{"name": "Обычная", "value": 1.0, "desc": "Кости кувыркаются в полную силу — как задумано."},
		{"name": "Быстрая ×2", "value": 2.0, "desc": "Броски вдвое быстрее, анимация сохраняется."},
		{"name": "Мгновенная ×4", "value": 4.0, "desc": "Почти без ожидания: результат виден сразу."},
	]
	var speed_desc = _game._make_settings_label("", 14, Color("c7bbd5"))
	speed_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speed_desc.custom_minimum_size = Vector2(0, 30)
	for speed_def in speeds:
		var sb = Button.new()
		sb.toggle_mode = true
		sb.button_group = speed_group
		sb.text = str(speed_def["name"])
		sb.custom_minimum_size = Vector2(0, 56)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.clip_text = true
		_game._settings_style_text_button(sb, Color("e7d8bd"), 16, "secondary_silver")
		var sval: float = float(speed_def["value"])
		var sdesc: String = str(speed_def["desc"])
		sb.button_pressed = is_equal_approx(float(_game.dice_speed), sval)
		if sb.button_pressed:
			speed_desc.text = sdesc
		sb.pressed.connect(func() -> void:
			_game.dice_speed = sval
			speed_desc.text = sdesc
			_game._save_radio_preferences())
		speed_row.add_child(sb)
	content.add_child(speed_row)
	content.add_child(speed_desc)

func _settings_add_progress_action(parent: VBoxContainer, glyph: String, title_text: String, description: String, button_text: String, accent: Color, action: Callable) -> void:
	var card = PanelContainer.new()
	card.name = "SettingsProgressGlassCard"
	card.custom_minimum_size = Vector2(0, 102)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _game._settings_glass_card_style(Color(0.20, 0.14, 0.27, 0.28), 18, 0.08))
	var row = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 76)
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var emblem = Label.new()
	emblem.text = glyph
	emblem.custom_minimum_size = Vector2(46, 0)
	emblem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_font_size_override("font_size", _game._settings_font_size(24))
	emblem.add_theme_color_override("font_color", accent)
	row.add_child(emblem)
	var text_column = VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.alignment = BoxContainer.ALIGNMENT_CENTER
	text_column.add_theme_constant_override("separation", 4)
	var title = _game._make_settings_label(title_text, 17, Color("f0e8f6"))
	text_column.add_child(title)
	var desc = _game._make_settings_label(description, 12, Color("bdb0cd"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(0, 34)
	text_column.add_child(desc)
	row.add_child(text_column)
	var action_button = Button.new()
	action_button.text = button_text
	action_button.custom_minimum_size = Vector2(190, 54)
	_game._settings_style_text_button(action_button, accent.lightened(0.22), 18, "danger_crimson")
	action_button.pressed.connect(func() -> void: action.call())
	row.add_child(action_button)
	parent.add_child(card)

func _settings_build_progress_page(content: VBoxContainer) -> void:
	_game._settings_add_page_heading(content, "Хранение прогресса", "Управление текущим путешествием и сохранёнными открытиями")
	content.add_child(_game._make_settings_label("ОСТОРОЖНО · ЭТИ ДЕЙСТВИЯ НЕЛЬЗЯ ОТМЕНИТЬ", 12, Color("d78d9b")))
	_game._settings_add_progress_action(content, "⚠", "Сбросить текущий забег", "Текущий персонаж и его путешествие будут удалены. Открытия и достижения останутся.", "СБРОСИТЬ", Color("d58b98"), func() -> void:
		_game._show_settings_confirmation("Сбросить текущий забег?", "Текущий забег будет удалён. Открытые достижения и коллекция останутся без изменений.", "СБРОСИТЬ ЗАБЕГ", func() -> void: _game.full_restart()))
	_game._settings_add_rune_separator(content)
	_game._settings_add_progress_action(content, "✥", "Сбросить весь прогресс", "Удалятся достижения, рекорды, найденные предметы и история концовок. Это действие необратимо.", "УДАЛИТЬ ВСЁ", Color("c66d85"), func() -> void:
		_game._show_settings_confirmation("Удалить весь прогресс?", "Будут удалены все достижения, открытия, рекорды и сохранённая история. Вернуть их будет невозможно.", "УДАЛИТЬ ВСЁ", func() -> void:
			if FileAccess.file_exists(_game.META_PATH):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(_game.META_PATH))
			_game.meta = {"boss_kills":0,"achievements":[],"best_floor":0,"runs":0,"bonus":"","talents":[],"talent_points":0,"relics_seen":[],"cards_seen":[],"companions_seen":[],"quests_done":[],"pending_quest_rewards":[],"enemies_seen":[],"enemy_mutations_seen":{},"ending":"","endings_seen":[],"runi_skins":[],"runi_skin":"default","runi_skin_new":[]}
			_game.save_meta()
			_game.full_restart()))

func _settings_build_help_page(content: VBoxContainer) -> void:
	_game._settings_add_page_heading(content, "Архив знаний", "Правила мира, устройство забега и условия концовок")
	var intro = _game._make_settings_label("Здесь собраны подсказки по боевой системе, картам, развилкам, расам и секретным финалам. Открой архив, чтобы прочитать полное руководство.", 16, Color("d9cce6"))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(0, 68)
	content.add_child(intro)
	var open_help = Button.new()
	open_help.name = "SettingsOpenHelpArchive"
	open_help.text = "ОТКРЫТЬ АРХИВ ЗНАНИЙ"
	open_help.custom_minimum_size = Vector2(330, 58)
	_game._settings_style_text_button(open_help, Color("fff0d4"), 20, "primary_gold")
	open_help.pressed.connect(func() -> void:
		_game._close_settings_navigation()
		_game.show_help())
	content.add_child(open_help)

func _show_settings_confirmation(title_text: String, body_text: String, confirm_text: String, action: Callable) -> void:
	if _game.settings_window_layer == null or not is_instance_valid(_game.settings_window_layer): return
	var previous = _game.settings_window_layer.get_node_or_null("SettingsConfirmOverlay")
	if previous != null: previous.queue_free()
	var overlay = Control.new()
	overlay.name = "SettingsConfirmOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.settings_window_layer.add_child(overlay)
	var shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.006, 0.018, 0.76)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	var glass = Panel.new()
	glass.name = "SettingsConfirmGlass"
	glass.anchor_left = 0.5
	glass.anchor_top = 0.5
	glass.anchor_right = 0.5
	glass.anchor_bottom = 0.5
	glass.offset_left = -310.0
	glass.offset_top = -178.0
	glass.offset_right = 310.0
	glass.offset_bottom = 178.0
	var glass_style = _game._settings_glass_card_style(Color(0.075, 0.052, 0.12, 0.97), 26, 0.30)
	glass_style.set_border_width_all(1)
	glass_style.border_color = Color(0.68, 0.54, 0.84, 0.20)
	glass.add_theme_stylebox_override("panel", glass_style)
	overlay.add_child(glass)
	var box = VBoxContainer.new()
	box.name = "SettingsConfirmContent"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 36.0
	box.offset_top = 30.0
	box.offset_right = -36.0
	box.offset_bottom = -30.0
	box.add_theme_constant_override("separation", 16)
	glass.add_child(box)
	var title = Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", _game._settings_font_size(23))
	title.add_theme_color_override("font_color", Color("f1e6f4"))
	box.add_child(title)
	var body = Label.new()
	body.text = body_text
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(0, 104)
	body.add_theme_font_size_override("font_size", _game._settings_font_size(15))
	body.add_theme_color_override("font_color", Color("d1c5df"))
	box.add_child(body)
	var actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 18)
	box.add_child(actions)
	var cancel = Button.new()
	cancel.text = "ОТМЕНА"
	cancel.custom_minimum_size = Vector2(190, 56)
	_game._settings_style_text_button(cancel, Color("f0e8f8"), 19, "secondary_silver")
	cancel.pressed.connect(func() -> void: overlay.queue_free())
	actions.add_child(cancel)
	var confirm = Button.new()
	confirm.text = confirm_text
	confirm.custom_minimum_size = Vector2(240, 56)
	_game._settings_style_text_button(confirm, Color("fff0ee"), 19, "danger_crimson")
	confirm.pressed.connect(func() -> void:
		overlay.queue_free()
		if action.is_valid(): action.call())
	actions.add_child(confirm)

func toggle_settings() -> void:
	if _game.settings_window_layer != null and is_instance_valid(_game.settings_window_layer):
		var closing_layer = _game.settings_window_layer
		closing_layer.queue_free()
		_game.settings_window_layer = null
		if _game.settings_canvas_layer != null and is_instance_valid(_game.settings_canvas_layer):
			_game.settings_canvas_layer.queue_free()
		_game.settings_canvas_layer = null
		if _game.settings_panel == closing_layer:
			_game.settings_panel = _game.settings_previous_panel if _game.settings_previous_panel != null and is_instance_valid(_game.settings_previous_panel) else null
		_game.settings_previous_panel = null
		_game._settings_clear_radio_widgets()
		_game._set_settings_background_controls_hidden(false)
		return
	_game._set_settings_background_controls_hidden(true)
	_game.settings_previous_panel = _game.settings_panel if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else null
	_game.settings_canvas_layer = CanvasLayer.new()
	_game.settings_canvas_layer.name = "SettingsOverlayLayer"
	_game.settings_canvas_layer.layer = 300
	_game.add_child(_game.settings_canvas_layer)
	var dim = ColorRect.new()
	dim.name = "SettingsDimmer"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.006, 0.006, 0.018, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.settings_canvas_layer.add_child(dim)
	var settings_backdrop = load("res://assets/scene_art/event_ruins_violet.png") as Texture2D
	_game._add_scene_backdrop(dim, settings_backdrop, 0.50)
	_game.settings_panel = dim
	_game.settings_window_layer = dim
	dim.tree_exiting.connect(func() -> void: _game.call_deferred("_sync_modal_battle_overlay"))
	_game._sync_modal_battle_overlay()

	var viewport_size = _game.get_viewport_rect().size
	var settings_vw = maxf(480.0, viewport_size.x)
	var settings_vh = maxf(360.0, viewport_size.y)
	var panel_width = minf(1500.0, settings_vw - 40.0)
	var panel_height = minf(880.0, settings_vh - 40.0)
	var panel = Panel.new()
	panel.name = "SettingsPanel"
	panel.position = Vector2((settings_vw - panel_width) * 0.5, (settings_vh - panel_height) * 0.5)
	panel.size = Vector2(panel_width, panel_height)
	panel.clip_contents = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _game._settings_empty_style())
	dim.add_child(panel)

	var sidebar_width = clampf(panel_width * 0.17, 150.0, 236.0)
	var workspace_x = sidebar_width + 16.0
	var workspace_y = clampf(panel_height * 0.10, 62.0, 92.0)
	if panel_height < 650.0:
		workspace_y = 82.0
	var workspace_width = panel_width - workspace_x - 14.0
	var workspace_height = panel_height - workspace_y - 92.0

	# The workspace is a single translucent amethyst-glass plane, not a decorative frame.
	var workspace_surface = Panel.new()
	workspace_surface.name = "SettingsWorkspaceSurface"
	workspace_surface.position = Vector2(workspace_x, workspace_y)
	workspace_surface.size = Vector2(workspace_width, workspace_height)
	workspace_surface.clip_contents = true
	workspace_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass_style = StyleBoxFlat.new()
	glass_style.bg_color = Color(0.045, 0.032, 0.080, 0.88)
	glass_style.set_border_width_all(1)
	glass_style.border_color = Color(0.72, 0.60, 0.88, 0.17)
	glass_style.set_corner_radius_all(28)
	glass_style.shadow_color = Color(0.34, 0.20, 0.56, 0.34)
	glass_style.shadow_size = 30
	glass_style.shadow_offset = Vector2(0, 8)
	workspace_surface.add_theme_stylebox_override("panel", glass_style)
	panel.add_child(workspace_surface)
	var sheen = TextureRect.new()
	sheen.name = "SettingsGlassSheen"
	sheen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheen.texture = load("res://assets/ui/settings_archive/settings_glass_sheen.png") as Texture2D
	sheen.stretch_mode = TextureRect.STRETCH_SCALE
	sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheen.modulate = Color(1.0, 1.0, 1.0, 0.92)
	workspace_surface.add_child(sheen)

	# Official game logo, scaled to the left navigation rail.
	var brand_logo = TextureRect.new()
	brand_logo.name = "SettingsBrandLogo"
	brand_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	brand_logo.texture = load("res://assets/ui/logo_millenium_rebirth.png") as Texture2D
	brand_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brand_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo_width = minf(196.0, sidebar_width - 18.0)
	var logo_height = logo_width / 2.70
	brand_logo.position = Vector2((sidebar_width - logo_width) * 0.5, 12.0)
	brand_logo.size = Vector2(logo_width, logo_height)
	panel.add_child(brand_logo)
	var brand_caption = Label.new()
	brand_caption.name = "SettingsBrandCaption"
	brand_caption.text = "ПАРАМЕТРЫ МИРА"
	brand_caption.position = Vector2(14.0, logo_height + 24.0)
	brand_caption.size = Vector2(sidebar_width - 28.0, 20.0)
	brand_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_caption.add_theme_font_size_override("font_size", _game._settings_font_size(10))
	brand_caption.add_theme_color_override("font_color", Color("b8a4d0"))
	panel.add_child(brand_caption)

	var title = Label.new()
	title.name = "SettingsArchiveTitle"
	title.text = "НАСТРОЙКИ"
	title.position = Vector2(workspace_x + 30.0, 0.0)
	title.size = Vector2(workspace_width - 90.0, 46.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", _game._settings_font_size(27))
	title.add_theme_color_override("font_color", Color("f0e7f7"))
	panel.add_child(title)
	var subtitle = Label.new()
	subtitle.name = "SettingsTopSubtitle"
	subtitle.text = "MILLENIUM REBIRTH  ·  ПУТЕШЕСТВИЕ НАЧИНАЕТСЯ С ТВОЕГО ВЫБОРА"
	subtitle.position = Vector2(workspace_x + 32.0, 49.0)
	subtitle.size = Vector2(workspace_width - 120.0, 18.0)
	subtitle.add_theme_font_size_override("font_size", _game._settings_font_size(10))
	subtitle.add_theme_color_override("font_color", Color("b9a9cb"))
	panel.add_child(subtitle)

	var close_glyph = Button.new()
	close_glyph.name = "SettingsCloseGlyph"
	close_glyph.text = "×"
	close_glyph.tooltip_text = "Закрыть настройки"
	close_glyph.position = Vector2(panel_width - 54.0, 18.0)
	close_glyph.size = Vector2(36.0, 36.0)
	_game._settings_style_text_button(close_glyph, Color("eadcf6"), 21, "close_medallion")
	close_glyph.pressed.connect(_game.toggle_settings)
	panel.add_child(close_glyph)

	var nav_group = ButtonGroup.new()
	var nav_items = [
		{"key":"sound", "title":"Звук"},
		{"key":"video", "title":"Видео"},
		{"key":"game", "title":"Игра"},
		{"key":"progress", "title":"Прогресс"},
		{"key":"help", "title":"Помощь"}
	]
	var nav_label = Label.new()
	nav_label.name = "SettingsNavLabel"
	nav_label.text = "РАЗДЕЛЫ"
	nav_label.position = Vector2(18.0, logo_height + 51.0)
	nav_label.size = Vector2(sidebar_width - 36.0, 18.0)
	nav_label.add_theme_font_size_override("font_size", _game._settings_font_size(10))
	nav_label.add_theme_color_override("font_color", Color("8f7da8"))
	panel.add_child(nav_label)
	var nav_button_height = clampf(panel_height * 0.062, 34.0, 54.0)
	var nav_gap = clampf(panel_height * 0.012, 5.0, 11.0)
	var nav_y = logo_height + 76.0
	var scroll = ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.position = Vector2(workspace_x + 34.0, workspace_y + 26.0)
	scroll.size = Vector2(workspace_width - 68.0, workspace_height - 52.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(scroll)
	var settings_scrollbar = scroll.get_v_scroll_bar()
	settings_scrollbar.custom_minimum_size.x = 5.0
	settings_scrollbar.modulate = Color(0.78, 0.66, 0.92, 0.42)
	for item in nav_items:
		var key = str(item["key"])
		var nav_button = _game._settings_make_category_button(key, str(item["title"]), nav_group)
		nav_button.position = Vector2(10.0, nav_y)
		nav_button.size = Vector2(sidebar_width - 20.0, nav_button_height)
		nav_button.button_pressed = key == "sound"
		nav_button.pressed.connect(func() -> void: _game._settings_render_category(key, scroll))
		panel.add_child(nav_button)
		nav_y += nav_button_height + nav_gap

	var content = VBoxContainer.new()
	content.name = "SettingsContent"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size.x = maxf(0.0, scroll.size.x - 18.0)
	content.add_theme_constant_override("separation", 15)
	scroll.add_child(content)
	_game._settings_render_category("sound", scroll)

	var menu_button = Button.new()
	menu_button.name = "SettingsMainMenuButton"
	menu_button.text = "←  ГЛАВНОЕ МЕНЮ"
	menu_button.position = Vector2(10.0, panel_height - 60.0)
	menu_button.size = Vector2(maxf(128.0, sidebar_width - 20.0), 46.0)
	_game._settings_style_text_button(menu_button, Color("f0e4fa"), 16, "secondary_silver")
	menu_button.pressed.connect(_game._return_to_title_preserve_progress)
	panel.add_child(menu_button)
	if NetSession.in_run:
		# Кооп: сохранить общий забег и выйти в лобби (напарника уводим туда же).
		menu_button.size = Vector2(maxf(128.0, sidebar_width - 20.0), 46.0)
		var lobby_button = Button.new()
		lobby_button.name = "SettingsCoopLobbyButton"
		lobby_button.text = "ВЫЙТИ В ЛОББИ С СОХРАНЕНИЕМ"
		lobby_button.position = Vector2(sidebar_width + 16.0, panel_height - 60.0)
		lobby_button.size = Vector2(360.0, 46.0)
		_game._settings_style_text_button(lobby_button, Color("b8f0c8"), 15, "secondary_silver")
		lobby_button.pressed.connect(func() -> void:
			_game._set_settings_background_controls_hidden(false)
			NetSession.leave_to_lobby_saving())
		panel.add_child(lobby_button)
	var footer_close = Button.new()
	footer_close.name = "SettingsCloseButton"
	footer_close.text = "ЗАКРЫТЬ"
	footer_close.position = Vector2(panel_width - 220.0, panel_height - 60.0)
	footer_close.size = Vector2(200.0, 46.0)
	_game._settings_style_text_button(footer_close, Color("fff0d4"), 19, "selector_violet")
	footer_close.pressed.connect(_game.toggle_settings)
	panel.add_child(footer_close)

	# Recalculate the floating layout when the user changes window resolution while settings are open.
	if not _game.get_viewport().size_changed.is_connected(_game._settings_relayout_overlay):
		_game.get_viewport().size_changed.connect(_game._settings_relayout_overlay)
	dim.tree_exiting.connect(func() -> void:
		if _game.get_viewport().size_changed.is_connected(_game._settings_relayout_overlay):
			_game.get_viewport().size_changed.disconnect(_game._settings_relayout_overlay))

func _settings_relayout_overlay() -> void:
	if _game.settings_window_layer == null or not is_instance_valid(_game.settings_window_layer): return
	var panel = _game.settings_window_layer.find_child("SettingsPanel", true, false) as Control
	if panel == null: return
	var viewport_size = _game.get_viewport_rect().size
	var panel_width = minf(1500.0, viewport_size.x - 40.0)
	var panel_height = minf(880.0, viewport_size.y - 40.0)
	panel.position = Vector2((viewport_size.x - panel_width) * 0.5, (viewport_size.y - panel_height) * 0.5)
	panel.size = Vector2(panel_width, panel_height)
	var sidebar_width = clampf(panel_width * 0.17, 150.0, 236.0)
	var workspace_x = sidebar_width + 16.0
	var workspace_y = clampf(panel_height * 0.10, 62.0, 92.0)
	if panel_height < 650.0:
		workspace_y = 82.0
	var workspace_width = panel_width - workspace_x - 14.0
	var workspace_height = panel_height - workspace_y - 92.0
	var workspace = panel.find_child("SettingsWorkspaceSurface", true, false) as Control
	if workspace != null:
		workspace.position = Vector2(workspace_x, workspace_y)
		workspace.size = Vector2(workspace_width, workspace_height)
	var logo = panel.find_child("SettingsBrandLogo", true, false) as Control
	var logo_width = minf(196.0, sidebar_width - 18.0)
	var logo_height = logo_width / 2.70
	if logo != null:
		logo.position = Vector2((sidebar_width - logo_width) * 0.5, 12.0)
		logo.size = Vector2(logo_width, logo_height)
	var caption = panel.find_child("SettingsBrandCaption", true, false) as Control
	if caption != null:
		caption.position = Vector2(14.0, logo_height + 24.0)
		caption.size = Vector2(sidebar_width - 28.0, 20.0)
	var nav_label = panel.find_child("SettingsNavLabel", true, false) as Control
	if nav_label != null:
		nav_label.position = Vector2(18.0, logo_height + 51.0)
		nav_label.size = Vector2(sidebar_width - 36.0, 18.0)
	var title = panel.find_child("SettingsArchiveTitle", true, false) as Control
	if title != null:
		title.position = Vector2(workspace_x + 30.0, 0.0)
		title.size = Vector2(workspace_width - 90.0, 46.0)
	var subtitle = panel.find_child("SettingsTopSubtitle", true, false) as Control
	if subtitle != null:
		subtitle.position = Vector2(workspace_x + 32.0, 49.0)
		subtitle.size = Vector2(workspace_width - 120.0, 18.0)
	var close_glyph = panel.find_child("SettingsCloseGlyph", true, false) as Control
	if close_glyph != null:
		close_glyph.position = Vector2(panel_width - 54.0, 18.0)
		close_glyph.size = Vector2(36.0, 36.0)
	var scroll = panel.find_child("SettingsScroll", true, false) as ScrollContainer
	if scroll != null:
		scroll.position = Vector2(workspace_x + 34.0, workspace_y + 26.0)
		scroll.size = Vector2(workspace_width - 68.0, workspace_height - 52.0)
		var content = scroll.get_node_or_null("SettingsContent") as VBoxContainer
		if content != null: content.custom_minimum_size.x = maxf(0.0, scroll.size.x - 18.0)
	var nav_button_height = clampf(panel_height * 0.062, 34.0, 54.0)
	var nav_gap = clampf(panel_height * 0.012, 5.0, 11.0)
	var nav_y = logo_height + 76.0
	for key in ["sound", "video", "game", "progress", "help"]:
		var nav_button = panel.find_child("SettingsTab_" + key, true, false) as Control
		if nav_button != null:
			nav_button.position = Vector2(10.0, nav_y)
			nav_button.size = Vector2(sidebar_width - 20.0, nav_button_height)
		nav_y += nav_button_height + nav_gap
	var menu_button = panel.find_child("SettingsMainMenuButton", true, false) as Control
	if menu_button != null:
		menu_button.position = Vector2(10.0, panel_height - 60.0)
		menu_button.size = Vector2(maxf(128.0, sidebar_width - 20.0), 46.0)
	var coop_lobby_btn = panel.find_child("SettingsCoopLobbyButton", true, false) as Control
	if coop_lobby_btn != null:
		coop_lobby_btn.position = Vector2(sidebar_width + 16.0, panel_height - 60.0)
	var footer_close = panel.find_child("SettingsCloseButton", true, false) as Control
	if footer_close != null:
		footer_close.position = Vector2(panel_width - 220.0, panel_height - 60.0)
		footer_close.size = Vector2(200.0, 46.0)

# Забег считается начатым, если выбрана раса и он не закончен, либо есть сохранение забега.
func _difficulty_locked() -> bool:
	var title_is_open = _game.title_screen_layer != null and is_instance_valid(_game.title_screen_layer)
	var run_active: bool = _game.player_race != "" and not _game.run_finished and not title_is_open
	var saved_run: bool = FileAccess.file_exists(_game.RUN_PATH)
	return run_active or (saved_run and not _game.run_finished)

func _return_to_title_preserve_progress() -> void:
	# Настройки могут открываться поверх любой вкладки. Сохраняем только активный
	# забег, но не создаём старый RUN_PATH поверх титульного экрана или концовки.
	_game._set_settings_background_controls_hidden(false)
	var title_is_open = _game.title_screen_layer != null and is_instance_valid(_game.title_screen_layer)
	var ending_is_open = _game.ending_comic_layer != null and is_instance_valid(_game.ending_comic_layer)
	if _game.player_race != "" and not title_is_open and not ending_is_open:
		_game.save_run_file()
	_game.save_meta()
	if _game.music_player != null and is_instance_valid(_game.music_player):
		_game.music_player.stop()
	_game.music_player = null
	_game.campfire_ambience_player = null
	_game.current_music_key = ""
	_game.sfx_players.clear()
	for child in _game.get_children():
		if child == _game.camera:
			continue
		_game.remove_child(child)
		child.queue_free()
	_game.settings_panel = null
	_game.settings_window_layer = null
	_game.settings_canvas_layer = null
	_game.settings_previous_panel = null
	_game.global_settings_layer = null
	_game.global_settings_button = null
	_game.map_layer = null
	_game.enemy_visual = null
	_game.player_visual = null
	_game.ending_comic_layer = null
	_game.ending_comic_id = ""
	_game.ending_comic_page = 0
	_game.intro_overlay = null
	_game.title_screen_layer = null
	_game.busy = false
	_game.show_title_screen()
	_game._ensure_global_settings_button()
	_game.ensure_music()

func _apply_display_preferences() -> void:
	var current_screen = DisplayServer.window_get_current_screen()
	var screen_size = DisplayServer.screen_get_size(current_screen)
	if _game.fullscreen_enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		DisplayServer.window_set_size(screen_size)
		# Fullscreen always uses the monitor's native mode.
		_game.call_deferred("_refresh_window_canvas_metrics")
		return
	var safe_index = clampi(_game.resolution_index, 0, _game.DISPLAY_RESOLUTIONS.size() - 1)
	var desired_size: Vector2i = _game.DISPLAY_RESOLUTIONS[safe_index]["size"]
	if desired_size.x > screen_size.x or desired_size.y > screen_size.y:
		desired_size = Vector2i(1280, 720)		
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(desired_size)
	var screen_origin = DisplayServer.screen_get_position(current_screen)
	DisplayServer.window_set_position(screen_origin + (screen_size - desired_size) / 2)
	_game.call_deferred("_refresh_window_canvas_metrics")

func _refresh_window_canvas_metrics() -> void:
	if not _game.is_inside_tree(): return
	var viewport_size = _game.get_viewport_rect().size
	if viewport_size.x < 1.0 or viewport_size.y < 1.0:
		return
	# Do not force 1920×1080 onto high-resolution monitors; use the actual logical
	# viewport after fullscreen/maximised mode has settled.
	_game.VW = viewport_size.x
	_game.VH = viewport_size.y
	if _game.camera != null and is_instance_valid(_game.camera):
		_game.camera.position = Vector2(_game.VW * 0.5, _game.VH * 0.5)
	if _game.map_layer != null and is_instance_valid(_game.map_layer):
		_game.map_layer.size = Vector2(_game.VW, _game.VH)
		if _game.map_layer.has_node("V40_7_GothicVerticalMapBackground"):
			var map_bg = _game.map_layer.get_node("V40_7_GothicVerticalMapBackground") as TextureRect
			map_bg.size = Vector2(_game.VW, _game.VH)
			if not _game._traveling:
				_game.call_deferred("show_map")
		if _game.map_layer.has_node("V38_WeatheredParchment"):
			var legacy_map_bg = _game.map_layer.get_node("V38_WeatheredParchment") as TextureRect
			legacy_map_bg.size = Vector2(_game.VW, _game.VH)
	if _game.player_stats_panel != null and is_instance_valid(_game.player_stats_panel):
		_game.player_stats_panel.position = Vector2(26.0, 214.0)
		_game.player_stats_panel.size = Vector2(450.0, 150.0)
		var player_frame = _game.player_stats_panel.get_node_or_null("RuniBattleStatsFrameV524") as TextureRect
		if player_frame != null:
			player_frame.size = _game.player_stats_panel.size
	if _game.race_icon_ui != null and is_instance_valid(_game.race_icon_ui):
		_game.race_icon_ui.position = Vector2(42.0, 213.0)
		_game.race_icon_ui.size = Vector2(60.0, 60.0)
		_game.race_icon_ui.visible = false
	if _game.hand_panel != null and is_instance_valid(_game.hand_panel):
		_game.hand_panel.position = Vector2(0.0, _game.VH - 310.0)
		_game.hand_panel.size = Vector2(_game.VW, 310.0)
		var hand_fade = _game.hand_panel.get_node_or_null("BattleHandDarkFadeV521") as TextureRect
		if hand_fade != null:
			hand_fade.position = Vector2(0.0, -176.0)
			hand_fade.size = Vector2(_game.VW, 486.0)
	if _game.hand_box != null and is_instance_valid(_game.hand_box):
		var hand_view_h = minf(340.0, maxf(250.0, _game.VH - 320.0))
		var hand_view_w = maxf(320.0, _game.VW - 300.0)
		_game.hand_box.position = Vector2(maxf(24.0, (_game.VW - hand_view_w) * 0.5), _game.VH - hand_view_h - 18.0)
		_game.hand_box.size = Vector2(hand_view_w, hand_view_h)
		_game.call_deferred("refresh_hand")
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.position = Vector2(_game.VW - 242.0, _game.VH - 170.0)
	if _game.quick_reset_hint != null and is_instance_valid(_game.quick_reset_hint):
		_game.quick_reset_hint.position = Vector2(_game.VW - 570.0, _game.VH - 36.0)
	_game._layout_battle_navigation()
	if _game.potion_field_title != null and is_instance_valid(_game.potion_field_title):
		_game.potion_field_title.position = Vector2(24.0, _game.VH - 425.0)
	if _game.potion_box != null and is_instance_valid(_game.potion_box):
		_game.potion_box.position = Vector2(20.0, _game.VH - 402.0)
	if _game.potion_bag_button != null and is_instance_valid(_game.potion_bag_button):
		_game.potion_bag_button.position = Vector2(24.0, _game.VH - 188.0)
	if _game.energy_panel != null and is_instance_valid(_game.energy_panel):
		_game.energy_panel.position = Vector2(24.0, _game.VH - 290.0)
	if _game.discard_zone_panel != null and is_instance_valid(_game.discard_zone_panel):
		_game.discard_zone_panel.position = Vector2(_game.VW - 178.0, _game.VH - 222.0)
	if _game.potion_bag_popup != null and is_instance_valid(_game.potion_bag_popup):
		_game.potion_bag_popup.size = Vector2(_game.VW, _game.VH)
		var bag_shade = _game.potion_bag_popup.get_node_or_null("BattlePotionBagOutsideDismiss") as ColorRect
		if bag_shade != null:
			bag_shade.size = Vector2(_game.VW, _game.VH)
		var bag_panel = _game.potion_bag_popup.get_node_or_null("BattlePotionBagPanel") as Panel
		if bag_panel != null:
			var bag_scale = maxf(1.0, bag_panel.scale.x)
			bag_panel.position = Vector2(maxf(18.0, (_game.VW - bag_panel.size.x * bag_scale) * 0.5), maxf(18.0, (_game.VH - bag_panel.size.y * bag_scale) * 0.5 - 12.0 * bag_scale))
func apply_audio_settings() -> void:
	if _game.music_player and is_instance_valid(_game.music_player):
		_game.music_player.volume_db = _game.music_vol
		_game.music_player.stream_paused = not _game.music_on
	elif _game.music_on:
		_game.ensure_music()
	_game._save_radio_preferences()
