extends "res://scripts/core/game_module_base.gd"

## Extracted ui responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func build_ui() -> void:
	_game.hud_icons.clear()
	_game.battle_nav_buttons.clear()
	_game.bg_rect = TextureRect.new()
	_game.bg_rect.texture = _game._battle_background_texture()
	if _game.bg_rect.texture == null:
		_game.bg_rect.texture = _game.make_cave_texture()
	_game.bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR # масштаб 1024→1920 нецелый: NEAREST давал рябь «пикселей»
	_game.bg_rect.modulate = _game._battle_background_modulate()
	_game.bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game.bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_game.bg_rect.position = Vector2.ZERO
	_game.bg_rect.size = Vector2(_game.VW, _game.VH)
	_game.bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.add_child(_game.bg_rect)
	_game._build_battle_atmosphere()
	# Осветляем именно оригинальную нижнюю часть арта биома, не рисуя поверх неё новый пол.
	_game._build_battle_floor(_game._battle_ground_y())
	var b: Dictionary = _game.biome()
	for pos in [Vector2(0.30 * _game.VW, 0.22 * _game.VH), Vector2(0.68 * _game.VW, 0.22 * _game.VH)]:
		var glow = Polygon2D.new()
		glow.polygon = _game.circle(70)
		glow.position = pos
		glow.color = b["glow"]
		_game.add_child(glow)
		_game.torch_glows.append(glow)
	var ground = _game._battle_ground_y()
	var pshadow = Polygon2D.new()
	pshadow.polygon = _game.circle(56)
	pshadow.add_to_group("battle_scene_backdrop")
	pshadow.position = Vector2(0.24 * _game.VW, ground + 6)
	pshadow.scale = Vector2(2.1, 0.34)
	pshadow.color = Color(0, 0, 0, 0.45)
	_game.add_child(pshadow)
	_game.player_visual = Node2D.new()
	_game.player_visual.position = Vector2(0.24 * _game.VW, ground)
	_game.player_visual.scale = Vector2.ONE
	_game.base_player_pos = _game.player_visual.position
	_game._get_runi_hero_texture() # Сохраняем исходный арт для портретов и слоёв экипировки.
	var runi_frames = _game._build_runi_pixel_sprite_frames()
	if runi_frames != null:
		_game.runi_battle_sprite = AnimatedSprite2D.new()
		_game.runi_battle_sprite.name = "RuniBattleAnimation"
		_game.runi_battle_sprite.sprite_frames = runi_frames
		_game.runi_battle_sprite.animation = "idle"
		_game.runi_battle_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# V68: масштаб и якорь по линии ног нового Руни (кадр 500x320, ноги на y=313).
		var is_v68_runi: bool = runi_frames.has_animation("guard")
		var runi_k: float = 0.74 if is_v68_runi else 0.68
		_game.runi_battle_sprite.scale = Vector2(runi_k, runi_k)
		_game.runi_battle_sprite.position = Vector2(0, -(313.0 - 160.0) * runi_k) if is_v68_runi else Vector2(0, -116)
		_game.runi_battle_sprite.animation_finished.connect(_game._on_runi_animation_finished)
		_game.player_visual.add_child(_game.runi_battle_sprite)
		_game.runi_battle_sprite.play("idle")
	else:
		_game.runi_battle_sprite = null
		var hspr = Sprite2D.new()
		hspr.name = "RuniStaticSprite"
		hspr.texture = _game._get_runi_hero_texture()
		if _game.runi_hero_texture != null:
			hspr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			hspr.scale = Vector2(0.48, 0.48)
			hspr.position = Vector2(0, -185)
		else:
			hspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hspr.scale = Vector2(6.7, 6.7)
			hspr.position = Vector2(0, -104)
			_game.add_eye_glow(hspr, -0.5, -8.5, 4.0)
		_game.player_visual.add_child(hspr)
	_game.player_block_aura = Line2D.new()
	_game.player_block_aura.name = "RuniBlockShieldAuraV520"
	var shield_aura_points = PackedVector2Array()
	for point_index in range(49):
		var aura_angle = TAU * float(point_index) / 48.0
		shield_aura_points.append(Vector2(cos(aura_angle) * 84.0, sin(aura_angle) * 128.0))
	_game.player_block_aura.points = shield_aura_points
	_game.player_block_aura.closed = true
	_game.player_block_aura.width = 3.5
	_game.player_block_aura.default_color = Color("73baff", 0.52)
	_game.player_block_aura.position = Vector2(0.0, -112.0)
	_game.player_block_aura.modulate.a = 0.0
	_game.player_block_aura.visible = false
	_game.player_block_aura.z_index = 1
	_game.player_visual.add_child(_game.player_block_aura)
	# V77: цветной овал за Руни (цвет расы, в бою выглядел синим кругом) убран по просьбе игроков.
	# Тень под ногами (pshadow) остаётся — Руни по-прежнему стоит на земле.
	_game.add_child(_game.player_visual)
	_game.refresh_hero_look()
	# V51.2: цельная панель Руни — характеристики, здоровье, эффекты и энергия в одном блоке.
	_game.player_stats_panel = Panel.new()
	_game.player_stats_panel.name = "RuniBattleStatsPanelV512"
	_game.player_stats_panel.position = Vector2(26.0, 214.0) # V68: ниже списка реликвий
	_game.player_stats_panel.size = Vector2(352.0, 150.0)
	_game.player_stats_panel.clip_contents = false
	var player_hud_style = StyleBoxFlat.new()
	player_hud_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	player_hud_style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	player_hud_style.set_border_width_all(0)
	player_hud_style.set_corner_radius_all(0)
	player_hud_style.shadow_size = 0
	player_hud_style.content_margin_left = 12.0
	player_hud_style.content_margin_right = 12.0
	_game.player_stats_panel.add_theme_stylebox_override("panel", player_hud_style)
	_game.player_stats_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.player_stats_panel.tooltip_text = ""
	_game.player_stats_panel.z_index = 70
	_game.player_stats_panel.z_as_relative = false
	_game.add_child(_game.player_stats_panel)
	# V69: единый стиль HUD — тёмная панель с фиолетовой рамкой и акцентной полосой вместо старой готической текстуры.
	var player_hud_frame = Panel.new()
	player_hud_frame.name = "RuniBattleStatsFrameV524"
	player_hud_frame.position = Vector2(0.0, 6.0)
	player_hud_frame.size = Vector2(_game.player_stats_panel.size.x - 20.0, _game.player_stats_panel.size.y - 12.0)
	player_hud_frame.add_theme_stylebox_override("panel", _make_v69_plate_style(Color("a984d9")))
	player_hud_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_hud_frame.z_index = -1
	_game.player_stats_panel.add_child(player_hud_frame)
	_game.hp_label = Label.new()
	_game.hp_label.name = "RuniCombatDataLineV512"
	_game.hp_label.text = "%d/%d" % [_game.player_hp, _game.player_max_hp]
	var hero_name_label = Label.new()
	hero_name_label.name = "RuniBattleName"
	hero_name_label.text = "РУНИ"
	hero_name_label.position = Vector2(78.0, 16.0)
	hero_name_label.size = Vector2(340.0, 22.0)
	hero_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hero_name_label.add_theme_font_size_override("font_size", 13)
	hero_name_label.add_theme_color_override("font_color", Color("d9c8ef"))
	hero_name_label.add_theme_color_override("font_outline_color", Color("090711", 0.98))
	hero_name_label.add_theme_constant_override("outline_size", 3)
	hero_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.player_stats_panel.add_child(hero_name_label)
	var hero_hp_icon = TextureRect.new()
	hero_hp_icon.name = "HeroHealthHeartIcon"
	hero_hp_icon.texture = _game.HUD_HEART_ART
	hero_hp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_hp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_hp_icon.custom_minimum_size = Vector2.ZERO
	hero_hp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero_hp_icon.modulate = Color(1.18, 1.12, 1.22, 1.0)
	hero_hp_icon.position = Vector2(52.0, 60.0)
	hero_hp_icon.size = Vector2(28.0, 28.0)
	hero_hp_icon.z_index = 80
	hero_hp_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_hp_icon.tooltip_text = "Здоровье Руни"
	_game.hp_label.position = Vector2(110.0, 63.0)
	_game.hp_label.size = Vector2(210.0, 22.0)
	_game.hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game.hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_game.hp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_game.hp_label.clip_text = true
	_game.hp_label.z_index = 30
	_game.hp_label.add_theme_font_size_override("font_size", 14)
	_game.hp_label.add_theme_color_override("font_color", Color("fff0df"))
	_game.hp_label.add_theme_color_override("font_outline_color", Color("090711", 0.98))
	_game.hp_label.add_theme_constant_override("outline_size", 3)
	_game.hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.hp_label.tooltip_text = ""
	_game.player_stats_panel.add_child(_game.hp_label)
	var hp_track = ColorRect.new()
	hp_track.name = "RuniHealthTrackV524"
	hp_track.position = Vector2(110.0, 62.0)
	hp_track.size = Vector2(210.0, 24.0)
	hp_track.color = Color("171321", 0.98)
	hp_track.clip_contents = true
	hp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.player_stats_panel.add_child(hp_track)
	_game.player_hp_trail = ColorRect.new()
	_game.player_hp_trail.name = "RuniHealthDamageTrailV521"
	_game.player_hp_trail.position = Vector2.ZERO
	_game.player_hp_trail.size = Vector2(210.0, 20.0)
	_game.player_hp_trail.color = Color("8f2838", 0.96)
	_game.player_hp_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(_game.player_hp_trail)
	var hero_hp_gradient = Gradient.new()
	hero_hp_gradient.set_color(0, Color("5c498f"))
	hero_hp_gradient.set_color(1, Color("aa83df"))
	var hero_hp_gradient_texture = GradientTexture2D.new()
	hero_hp_gradient_texture.gradient = hero_hp_gradient
	hero_hp_gradient_texture.width = 256
	hero_hp_gradient_texture.height = 20
	hero_hp_gradient_texture.fill_from = Vector2(0.0, 0.0)
	hero_hp_gradient_texture.fill_to = Vector2(1.0, 0.0)
	_game.player_bar = TextureRect.new()
	_game.player_bar.name = "RuniHealthFillV521"
	_game.player_bar.texture = hero_hp_gradient_texture
	_game.player_bar.position = Vector2.ZERO
	_game.player_bar.size = Vector2(210.0, 20.0)
	_game.player_bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game.player_bar.stretch_mode = TextureRect.STRETCH_SCALE
	_game.player_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game.player_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(_game.player_bar)
	_game.player_hp_flash = ColorRect.new()
	_game.player_hp_flash.name = "RuniHealthInstantFlashV521"
	_game.player_hp_flash.position = Vector2.ZERO
	_game.player_hp_flash.size = Vector2(210.0, 20.0)
	_game.player_hp_flash.color = Color(1.0, 0.93, 0.88, 0.0)
	_game.player_hp_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(_game.player_hp_flash)
	# Деления каждые 8 HP; они обрезаются вместе с полоской внутри рамки.
	for hp_tick in range(8, _game.player_max_hp, 8):
		var tick_mark = ColorRect.new()
		tick_mark.name = "RuniHealthEightPointTick_%d" % hp_tick
		tick_mark.position = Vector2(210.0 * float(hp_tick) / maxf(1.0, float(_game.player_max_hp)) - 1.0, 0.0)
		tick_mark.size = Vector2(1.0, 20.0)
		tick_mark.color = Color("241724", 0.72)
		tick_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_track.add_child(tick_mark)
	_game.player_block_bar = ColorRect.new()
	_game.player_block_bar.name = "RuniBlockFillV512"
	_game.player_block_bar.position = Vector2(0.0, 18.0)
	_game.player_block_bar.size = Vector2(0.0, 4.0)
	_game.player_block_bar.color = Color("56b8ff", 0.98)
	_game.player_block_bar.visible = false
	_game.player_block_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(_game.player_block_bar)
	_game.strength_label = null
	_game.armor_label = null
	_game.player_status_strip = HBoxContainer.new()
	_game.player_status_strip.name = "RuniStatusEffectsV512"
	_game.armor_label = Label.new()
	_game.armor_label.name = "RuniBlockValueV55"
	_game.armor_label.text = str(maxi(0, _game.player_block + _game.stone_armor + _game.armor_per_turn()))
	_game.armor_label.position = Vector2(132.0, 88.0)
	_game.armor_label.size = Vector2(64.0, 18.0)
	_game.armor_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game.armor_label.add_theme_font_size_override("font_size", 12)
	_game.armor_label.add_theme_color_override("font_color", Color("9ed5ff"))
	_game.armor_label.add_theme_color_override("font_outline_color", Color("090711", 0.96))
	_game.armor_label.add_theme_constant_override("outline_size", 2)
	_game.armor_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.armor_label.tooltip_text = "Блок и постоянная броня"
	var shield_icon = TextureRect.new()
	shield_icon.name = "RuniBlockShieldIconV55"
	shield_icon.texture = _game.HUD_SHIELD_ART
	shield_icon.position = Vector2(110.0, 87.0)
	shield_icon.size = Vector2(18.0, 18.0)
	shield_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shield_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shield_icon.tooltip_text = "Текущий блок и постоянная броня"
	shield_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.player_stats_panel.add_child(shield_icon)
	_game.player_stats_panel.add_child(_game.armor_label)
	_game.player_status_strip.position = Vector2(110.0, 112.0)
	_game.player_status_strip.size = Vector2(210.0, 30.0)
	_game.player_status_strip.add_theme_constant_override("separation", 6)
	_game.player_status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.player_stats_panel.add_child(_game.player_status_strip)
	# Draw the supplied heart sprite last so the gothic frame and HP fill cannot cover it.
	_game.player_stats_panel.add_child(hero_hp_icon)
	# Compact Runi portrait with a race/class-tinted pixel frame and a dark drop shadow.
	var mini_portrait_frame := Panel.new()
	mini_portrait_frame.name = "RuniMiniPortraitClassFrame"
	mini_portrait_frame.position = Vector2(16.0, 101.0)
	mini_portrait_frame.size = Vector2(38.0, 38.0)
	var mini_frame_style := StyleBoxFlat.new()
	mini_frame_style.bg_color = Color("100c1b", 0.98)
	mini_frame_style.border_color = _runi_class_tint(_game.player_race)
	mini_frame_style.set_border_width_all(2)
	mini_frame_style.set_corner_radius_all(4)
	mini_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	mini_frame_style.shadow_size = 5
	mini_portrait_frame.add_theme_stylebox_override("panel", mini_frame_style)
	mini_portrait_frame.clip_contents = true
	mini_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# V72: в медальоне — настоящая иконка расы, а не обрезанный угол спрайта героя.
	var mini_portrait_texture: Texture2D = null
	if _game.player_race != "":
		mini_portrait_texture = _game.RaceIconLibrary.get_race_icon(_game.player_race)
	if mini_portrait_texture == null:
		mini_portrait_texture = _game.make_game_icon_art("Руни", "race", _runi_class_tint(_game.player_race), "runi")
	var mini_portrait_scale := 0.5
	if mini_portrait_texture != null:
		var portrait_size := mini_portrait_texture.get_size()
		mini_portrait_scale = minf(34.0 / maxf(1.0, portrait_size.x), 34.0 / maxf(1.0, portrait_size.y))
	var mini_portrait := Sprite2D.new()
	mini_portrait.name = "RuniMiniPortrait"
	mini_portrait.texture = mini_portrait_texture
	mini_portrait.position = Vector2(19.0, 19.0)
	mini_portrait.scale = Vector2.ONE * mini_portrait_scale
	mini_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_portrait.centered = true
	mini_portrait.z_index = 2
	mini_portrait_frame.add_child(mini_portrait)
	_game.player_stats_panel.add_child(mini_portrait_frame)
	# Старые отдельные подписи скрыты, чтобы не дублировать данные в HUD.
	# Legacy detached enemy HP bar removed; each enemy owns its own anchored mini bar after damage.
	_game.enemy_bar = null
	_game.enemy_label = _game.make_label(Vector2(0.76 * _game.VW - 220, ground - 320), "", 15, Color(1, 0.75, 0.75))
	_game.enemy_label.size = Vector2(460, 150)
	# Индивидуальные подписи над каждым врагом содержат HP/блок/эффекты/намерение.
	# Общий текстовый блок в той же зоне дублировал их и перекрывал спрайты.
	_game.enemy_label.visible = false
	# Энергия вынесена в компактную HUD-панель сверху: поле и карты остаются свободными.
	_game.energy_panel = Panel.new()
	_game.energy_panel.name = "RuniEnergyInsetV512"
	var epsb = StyleBoxFlat.new()
	epsb.bg_color = Color("120d20", 0.98)
	epsb.border_color = Color("a984d9", 0.92)
	epsb.set_border_width_all(2)
	epsb.set_corner_radius_all(3)
	epsb.shadow_color = Color("4d2b7c", 0.40)
	epsb.shadow_size = 5
	_game.energy_panel.add_theme_stylebox_override("panel", epsb)
	_game.energy_panel.position = Vector2(24.0, _game.VH - 290.0)
	_game.energy_panel.size = Vector2(148.0, 78.0)
	_add_rune_frame_diamonds(_game.energy_panel, Color("b18be5"))
	_game.energy_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_game.energy_panel.z_index = 47
	_game.energy_panel.z_as_relative = false
	_game.energy_panel.tooltip_text = "Энергия тратится на розыгрыш карт. Каждый светящийся кристалл — 1 единица энергии."
	_game.add_child(_game.energy_panel)
	_game.energy_pips.clear()
	_game.energy_orb = Sprite2D.new()
	_game.energy_orb.texture = _game.make_energy_orb_texture()
	_game.energy_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game.energy_orb.scale = Vector2(0.18, 0.18)
	_game.energy_orb.position = Vector2(20.0, 53.0)
	_game.energy_panel.add_child(_game.energy_orb)
	_game.energy_pips.append(_game.energy_orb)
	for pip_index in range(1, 4):
		var pip = Sprite2D.new()
		pip.name = "EnergyCrystalPip_%d" % (pip_index + 1)
		pip.texture = _game.energy_orb.texture
		pip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pip.scale = Vector2(0.18, 0.18)
		pip.position = Vector2(20.0 + 32.0 * float(pip_index), 53.0)
		_game.energy_panel.add_child(pip)
		_game.energy_pips.append(pip)
	_game.energy_label = Label.new()
	_game.energy_label.text = "ЭНЕРГИЯ %d/%d" % [_game.energy, _game._energy_capacity()]
	_game.energy_label.position = Vector2(7.0, 6.0)
	_game.energy_label.size = Vector2(134.0, 27.0)
	_game.energy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game.energy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_game.energy_label.add_theme_font_size_override("font_size", 13)
	_game.energy_label.add_theme_color_override("font_color", Color("ead9ff"))
	_game.energy_label.add_theme_color_override("font_outline_color", Color("0b0714"))
	_game.energy_label.add_theme_constant_override("outline_size", 2)
	_game.energy_panel.add_child(_game.energy_label)
	_game.floor_label = _game.make_label(Vector2(20, 14), "", 15, Color(0.65, 0.7, 0.9))
	_game.floor_label.size = Vector2(300, 26)
	_game.biome_label = _game.make_label(Vector2(20, 46), "", 13, Color(0.55, 0.62, 0.85))
	_game.biome_label.size = Vector2(360, 26)
	_game.gold_label = _game.make_label(Vector2(_game.VW - 232, 14), "", 16, Color(1, 0.85, 0.3))
	_game.gold_label.size = Vector2(170, 30)
	_game.gold_label.tooltip_text = "Золото — валюта забега. Используется для покупок и некоторых событий."
	var gold_icon = TextureRect.new()
	gold_icon.name = "HudGoldIcon"
	gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_icon.texture = _game.CUSTOM_COIN_ART
	gold_icon.position = Vector2(_game.VW - 262, 15)
	gold_icon.size = Vector2(24, 24)
	gold_icon.tooltip_text = "Золото — валюта забега. Используется для покупок и некоторых событий."
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gold_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.add_child(gold_icon)
	_game.hud_icons.append(gold_icon)
	_game.equip_label = _game.make_label(Vector2(20, 78), "", 11, Color(0.6, 0.8, 0.9))
	_game.equip_label.size = Vector2(300, 80)
	_game.equip_label.clip_text = true
	_game.equip_label.visible = false
	_game.race_icon_ui = TextureRect.new()
	_game.race_icon_ui.name = "RuniRaceMedallionV512"
	_game.race_icon_ui.position = Vector2(42.0, 213.0)
	_game.race_icon_ui.size = Vector2(60.0, 60.0)
	_game.race_icon_ui.visible = false
	_game.race_icon_ui.z_index = 85
	_game.race_icon_ui.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game.race_icon_ui.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game.race_icon_ui.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_game.add_child(_game.race_icon_ui)
	# Зелья хранятся в сумке алхимика; отдельные флаконы появляются только внутри сумки.
	_game.potion_shelf_backdrop = null
	_game.potion_field_title = Label.new()
	_game.potion_field_title.name = "BattlePotionQuickTitle"
	_game.potion_field_title.text = ""
	_game.potion_field_title.visible = false
	_game.potion_field_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.add_child(_game.potion_field_title)
	_game.potion_box = GridContainer.new()
	_game.potion_box.name = "BattlePotionQuickSlots"
	_game.potion_box.columns = _game.MAX_POTIONS
	_game.potion_box.position = Vector2(20.0, _game.VH - 402.0)
	_game.potion_box.size = Vector2(300.0, 54.0)
	_game.potion_box.visible = false
	_game.potion_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.add_child(_game.potion_box)
	_game.potion_bag_button = Button.new()
	_game.potion_bag_button.name = "BattlePotionBagButton"
	_game.potion_bag_button.position = Vector2(24.0, _game.VH - 188.0)
	_game.potion_bag_button.size = Vector2(198.0, 72.0)
	_game.potion_bag_button.z_index = 45
	_game.potion_bag_button.z_as_relative = false
	_game.potion_bag_button.focus_mode = Control.FOCUS_NONE
	_game.potion_bag_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bag_normal = StyleBoxFlat.new()
	bag_normal.bg_color = Color("171126", 0.96)
	bag_normal.border_color = Color("8b70bc", 0.88)
	bag_normal.set_border_width_all(2)
	bag_normal.set_corner_radius_all(3)
	bag_normal.shadow_color = Color("10071f", 0.55)
	bag_normal.shadow_size = 6
	_game.potion_bag_button.add_theme_stylebox_override("normal", bag_normal)
	var bag_hover = bag_normal.duplicate() as StyleBoxFlat
	bag_hover.bg_color = Color("2b1d42", 0.99)
	bag_hover.border_color = Color("c59bff", 0.98)
	bag_hover.set_border_width_all(2)
	_game.potion_bag_button.add_theme_stylebox_override("hover", bag_hover)
	_game.potion_bag_button.add_theme_stylebox_override("focus", bag_hover)
	_game.potion_bag_button.add_theme_stylebox_override("pressed", bag_hover)
	var bag_art = TextureRect.new()
	bag_art.name = "AlchemistSatchelIcon"
	bag_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bag_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bag_art.custom_minimum_size = Vector2.ZERO
	bag_art.position = Vector2(7.0, 6.0)
	bag_art.size = Vector2(60.0, 60.0)
	bag_art.texture = _game.BATTLE_POTION_BAG_ART
	bag_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bag_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.potion_bag_button.add_child(bag_art)
	bag_art.size = Vector2(60.0, 60.0)
	var bag_title = Label.new()
	bag_title.name = "BattlePotionBagTitle"
	bag_title.text = "СУМКА АЛХИМИКА"
	bag_title.position = Vector2(72.0, 10.0)
	bag_title.size = Vector2(118.0, 22.0)
	bag_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bag_title.add_theme_font_size_override("font_size", 12)
	bag_title.add_theme_color_override("font_color", Color("f0d7ff"))
	bag_title.add_theme_color_override("font_outline_color", Color("090713"))
	bag_title.add_theme_constant_override("outline_size", 3)
	bag_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.potion_bag_button.add_child(bag_title)
	_game.potion_bag_count_label = Label.new()
	_game.potion_bag_count_label.name = "BattlePotionBagCount"
	_game.potion_bag_count_label.text = "%d / %d" % [_game.potions.size(), _game.MAX_POTIONS]
	_game.potion_bag_count_label.position = Vector2(73.0, 37.0)
	_game.potion_bag_count_label.size = Vector2(112.0, 20.0)
	_game.potion_bag_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game.potion_bag_count_label.add_theme_font_size_override("font_size", 11)
	_game.potion_bag_count_label.add_theme_color_override("font_color", Color("c5b5df"))
	_game.potion_bag_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.potion_bag_button.add_child(_game.potion_bag_count_label)
	_add_rune_frame_diamonds(_game.potion_bag_button, Color("b18be5"))
	_game.potion_bag_button.pressed.connect(_game._toggle_battle_potion_bag)
	_game.add_child(_game.potion_bag_button)
	_game.hand_panel = Panel.new()
	_game.hand_panel.name = "BattleStoneAltarV512"
	_game.hand_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_game.hand_panel.position = Vector2(0.0, _game.VH - 310.0)
	_game.hand_panel.size = Vector2(_game.VW, 310.0)
	_game.hand_panel.clip_contents = false
	_game.hand_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.hand_panel.z_index = 18
	_game.hand_panel.z_as_relative = false
	_game.add_child(_game.hand_panel)
	# V52.1: вместо чужеродной глянцевой каменной текстуры — единый нейтральный
	# тёмно-синий градиент. Верхняя часть полупрозрачна и растворяется в арене;
	# к нижнему краю он становится почти чёрным. Никаких текстурных швов/свечения.
	var hand_fade_gradient = Gradient.new()
	hand_fade_gradient.set_color(0, Color(0.010, 0.018, 0.040, 0.04))
	hand_fade_gradient.set_color(1, Color(0.003, 0.005, 0.014, 0.985))
	hand_fade_gradient.add_point(0.18, Color(0.010, 0.018, 0.040, 0.16))
	hand_fade_gradient.add_point(0.40, Color(0.008, 0.014, 0.034, 0.48))
	hand_fade_gradient.add_point(0.68, Color(0.005, 0.009, 0.024, 0.82))
	var hand_fade_texture = GradientTexture2D.new()
	hand_fade_texture.gradient = hand_fade_gradient
	hand_fade_texture.width = 2
	hand_fade_texture.height = 512
	hand_fade_texture.fill_from = Vector2(0.0, 0.0)
	hand_fade_texture.fill_to = Vector2(0.0, 1.0)
	var hand_fade_art = TextureRect.new()
	hand_fade_art.name = "BattleHandDarkFadeV521"
	hand_fade_art.texture = hand_fade_texture
	hand_fade_art.position = Vector2(0.0, -176.0)
	hand_fade_art.size = Vector2(_game.VW, 486.0)
	hand_fade_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hand_fade_art.stretch_mode = TextureRect.STRETCH_SCALE
	hand_fade_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hand_fade_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.hand_panel.add_child(hand_fade_art)
	var hand_scroll = ScrollContainer.new()
	hand_scroll.name = "BattleHandViewportV512"
	var initial_hand_view_h = minf(340.0, maxf(250.0, _game.VH - 320.0))
	var initial_hand_view_w = maxf(320.0, _game.VW - 300.0)
	hand_scroll.position = Vector2(maxf(24.0, (_game.VW - initial_hand_view_w) * 0.5), _game.VH - initial_hand_view_h - 18.0)
	hand_scroll.size = Vector2(initial_hand_view_w, initial_hand_view_h)
	hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand_scroll.clip_contents = true
	hand_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_game.hand_box = hand_scroll
	_game.hand_strip = Control.new()
	_game.hand_strip.custom_minimum_size = Vector2(initial_hand_view_w, initial_hand_view_h)
	_game.hand_strip.size = Vector2(initial_hand_view_w, initial_hand_view_h)
	_game.hand_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	hand_scroll.add_child(_game.hand_strip)
	_game.add_child(hand_scroll)
	hand_scroll.z_index = 35
	hand_scroll.z_as_relative = false
	# Invisible drop target preserves drag-to-discard without a visible СБРОС button.
	_game.discard_zone_panel = Panel.new()
	_game.discard_zone_panel.name = "BattleDiscardDropTargetInvisible"
	_game.discard_zone_panel.position = Vector2(_game.VW - 178.0, _game.VH - 222.0)
	_game.discard_zone_panel.size = Vector2(112.0, 42.0)
	_game.discard_zone_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_game.discard_zone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.discard_zone_panel.z_index = 36
	_game.discard_zone_panel.z_as_relative = false
	_game.add_child(_game.discard_zone_panel)
	# potion_box is created and added above; do not attach it twice.
	_game.end_btn = Button.new()
	_game.end_btn.name = "EndTurnAltarButtonV512"
	_game.end_btn.text = "ЗАВЕРШИТЬ ХОД  ▶"
	# V68: кнопка хода крупнее, выше линии карт и пульсирует — её сложно не заметить.
	_game.end_btn.position = Vector2(_game.VW - 290.0, _game.VH - 246.0)
	_game.end_btn.size = Vector2(262.0, 92.0)
	_game.end_btn.add_theme_font_size_override("font_size", 22)
	_game.end_btn.add_theme_color_override("font_color", Color("fff0ff"))
	_game.end_btn.add_theme_color_override("font_outline_color", Color("180d26"))
	_game.end_btn.add_theme_constant_override("outline_size", 3)
	_game.end_btn.z_index = 46
	_game.end_btn.z_as_relative = false
	_game.style_button(_game.end_btn, Color("a77bdd"), true, true)
	_game.end_btn.pressed.connect(_game._on_end_turn)
	_game.end_btn.tooltip_text = "Завершить ход · ПРОБЕЛ"
	_game.end_btn.mouse_entered.connect(func() -> void:
		for foe in _game.enemies:
			if foe is Dictionary and int(foe.get("hp", 0)) > 0:
				var forecast = _game._intent_text_single(foe)
				_game.end_btn.tooltip_text = "Завершить ход · ПРОБЕЛ\nСледующее действие: %s" % forecast
				return
		_game.end_btn.tooltip_text = "Завершить ход · ПРОБЕЛ"
	)
	_game.add_child(_game.end_btn)
	var end_pulse = _game.end_btn.create_tween().set_loops()
	end_pulse.tween_property(_game.end_btn, "self_modulate", Color(1.18, 1.12, 1.3, 1.0), 0.9).set_trans(Tween.TRANS_SINE)
	end_pulse.tween_property(_game.end_btn, "self_modulate", Color(1, 1, 1, 1), 0.9).set_trans(Tween.TRANS_SINE)
	# V69: счётчики стопок как в Slay the Spire — «Колода» (слева внизу) и «Сброс» (справа внизу), клик открывает состав колоды.
	# V80: третья стопка — «СОЖЖЕНО» (левее сброса): карты, убранные из боя до его конца.
	for pile_def in [["PileDrawV69", "КОЛОДА", Vector2(24.0, _game.VH - 104.0)], ["PileDiscardV69", "СБРОС", Vector2(_game.VW - 124.0, _game.VH - 74.0)], ["PileExhaustV80", "СОЖЖЕНО", Vector2(_game.VW - 234.0, _game.VH - 74.0)]]:
		var pile_btn = Button.new()
		pile_btn.name = str(pile_def[0])
		pile_btn.position = pile_def[2]
		pile_btn.size = Vector2(100.0, 66.0)
		pile_btn.focus_mode = Control.FOCUS_NONE
		pile_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pile_btn.z_index = 45
		pile_btn.z_as_relative = false
		var pile_style = StyleBoxFlat.new()
		pile_style.bg_color = Color("151020", 0.95)
		pile_style.border_color = Color("6f5890", 0.95)
		pile_style.set_border_width_all(2)
		pile_style.set_corner_radius_all(10)
		pile_style.shadow_color = Color(0, 0, 0, 0.45)
		pile_style.shadow_size = 4
		var pile_hover = pile_style.duplicate() as StyleBoxFlat
		pile_hover.border_color = Color("e0b25a", 1.0)
		pile_hover.bg_color = Color("2b1c3c", 0.99)
		pile_btn.add_theme_stylebox_override("normal", pile_style)
		pile_btn.add_theme_stylebox_override("hover", pile_hover)
		pile_btn.add_theme_stylebox_override("pressed", pile_hover)
		pile_btn.add_theme_stylebox_override("focus", pile_hover)
		var pile_title = Label.new()
		pile_title.name = "Title"
		pile_title.text = str(pile_def[1])
		pile_title.position = Vector2(0.0, 6.0)
		pile_title.size = Vector2(100.0, 18.0)
		pile_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pile_title.add_theme_font_size_override("font_size", 12)
		pile_title.add_theme_color_override("font_color", Color("c9b3f0"))
		pile_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pile_btn.add_child(pile_title)
		var pile_count = Label.new()
		pile_count.name = "Count"
		pile_count.text = "0"
		pile_count.position = Vector2(0.0, 24.0)
		pile_count.size = Vector2(100.0, 38.0)
		pile_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pile_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pile_count.add_theme_font_size_override("font_size", 28)
		pile_count.add_theme_color_override("font_color", Color("fff0df"))
		pile_count.add_theme_color_override("font_outline_color", Color("090713"))
		pile_count.add_theme_constant_override("outline_size", 5)
		pile_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pile_btn.add_child(pile_count)
		pile_btn.pressed.connect(func() -> void: _game.show_deck_panel())
		pile_btn.add_to_group("battle_overlay_hide")
		_game.add_child(pile_btn)
	_game.quick_reset_hint = Label.new()
	_game.quick_reset_hint.name = "QuickResetHint"
	_game.quick_reset_hint.position = Vector2(_game.VW - 570.0, _game.VH - 36.0)
	_game.quick_reset_hint.size = Vector2(545.0, 30.0)
	_game.quick_reset_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_game.quick_reset_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game.quick_reset_hint.add_theme_font_size_override("font_size", 12)
	_game.quick_reset_hint.add_theme_color_override("font_color", Color("d5c6e8", 0.92))
	_game.quick_reset_hint.add_theme_color_override("font_outline_color", Color("080711"))
	_game.quick_reset_hint.add_theme_constant_override("outline_size", 3)
	_game.quick_reset_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.quick_reset_hint.z_index = 120
	_game.add_child(_game.quick_reset_hint)
	_game.dialogue_panel = Panel.new()
	var dsb = StyleBoxFlat.new()
	dsb.bg_color = Color(0.05, 0.05, 0.1, 0.9)
	dsb.border_color = Color("5aa8d8")
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(8)
	_game.dialogue_panel.add_theme_stylebox_override("panel", dsb)
	_game.dialogue_panel.position = Vector2(_game.VW / 2.0 - 300, _game.VH * 0.15)
	_game.dialogue_panel.size = Vector2(600, 86)
	_game.dialogue_panel.visible = false
	_game.add_child(_game.dialogue_panel)
	var dl = Label.new()
	dl.name = "DialogueLabel"
	dl.position = Vector2(10, 10)
	dl.size = Vector2(580, 66)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.clip_text = false
	dl.add_theme_font_size_override("font_size", 15)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dl.add_theme_font_size_override("font_size", 18)
	dl.add_theme_color_override("font_color", Color(0.9, 0.9, 1.0))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game.dialogue_panel.add_child(dl)
	# Навигация: порядок соответствует присланному набору пиксельных иконок.
	_game.quest_btn = _game._mk_top_btn("ЖУРНАЛ", 0.0, "Журнал и задания", func() -> void: _game.show_quests_panel(), "journal")
	_game.talent_btn = _game._mk_top_btn("ТАЛАНТЫ", 0.0, "Древо талантов", func() -> void: _game.show_talent_tree(), "talents")
	_game.inv_btn = _game._mk_top_btn("ИНВЕНТАРЬ", 0.0, "Снаряжение и предметы", func() -> void: _game.show_inventory(), "inventory")
	_game.relic_btn = _game._mk_top_btn("РЕЛИКВИИ", 0.0, "Собранные реликвии", func() -> void: _game.show_relics_panel(), "relics")
	_game.deck_btn = _game._mk_top_btn("КОЛОДА", 0.0, "Колода карт", func() -> void: _game.show_deck_panel(), "deck")
	# V80: вкладка «Зелья» убрана с экрана боя — для зелий есть «Сумка алхимика».
	# Кнопка создаётся скрытой и не попадает в навигацию, чтобы старый код не падал на null.
	_game.potion_btn = _game._mk_top_btn("ЗЕЛЬЯ", 0.0, "Зелья и расходники", func() -> void: _game.show_potions_panel(), "potions")
	_game.battle_nav_buttons.erase(_game.potion_btn)
	_game.potion_btn.visible = false
	_game.potion_btn.set_meta("v80_removed", true)
	_game.companion_btn = _game._mk_top_btn("СПУТНИКИ", 0.0, "Твой отряд и способности спутников", func() -> void: _game.show_companions_panel(), "companions")
	_game.journal_btn = _game._mk_top_btn("БЕСТИАРИЙ", 0.0, "Бестиарий и кодекс существ", func() -> void: _game.show_bestiary_panel(), "bestiary")
	_game.ach_btn = _game._mk_top_btn("ДОСТИЖЕНИЯ", 0.0, "Достижения забега", func() -> void: _game.show_achievements(), "achievements")
	_game._layout_battle_navigation()
	_game._ensure_global_settings_button()
	_game._register_battle_overlay_nodes()
func _style_fantasy_panel(panel: Panel, fill: Color = Color("111522"), edge: Color = Color("8c7141"), radius: int = 14, light: bool = false) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	# V60: рамка стала легче. Внутренние панели (light = true) получают только тонкую линию без угловых
	# украшений, а большие окна — узкую рамку с маленькими уголками, чтобы текст не накладывался на декор.
	var sb = StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge.darkened(0.10) if light else edge
	sb.set_border_width_all(1 if light else 2)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.34 if light else 0.50)
	sb.shadow_size = 6 if light else 12
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", sb)
	if light:
		# Внутренняя панель: никаких накладываемых текстур.
		var old_frame := panel.get_node_or_null("GothicMetalFrame")
		if old_frame != null:
			old_frame.queue_free()
		panel.set_meta("gothic_frame_added", true)
		return
	# Лёгкая рамка с уголками: 9-slice, поля 40 px вместо прежних 58, центр прозрачный.
	if not panel.has_meta("gothic_frame_added"):
		var frame = NinePatchRect.new()
		frame.name = "GothicMetalFrame"
		frame.texture = _game.UI_PANEL_FRAME_LIGHT_ART
		frame.patch_margin_left = 40
		frame.patch_margin_right = 40
		frame.patch_margin_top = 40
		frame.patch_margin_bottom = 40
		frame.draw_center = false
		frame.anchor_left = 0.0
		frame.anchor_top = 0.0
		frame.anchor_right = 1.0
		frame.anchor_bottom = 1.0
		frame.offset_left = 0.0
		frame.offset_top = 0.0
		frame.offset_right = 0.0
		frame.offset_bottom = 0.0
		frame.visible = panel.size.x >= 240.0 and panel.size.y >= 160.0
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(frame)
		panel.move_child(frame, 0)
		panel.resized.connect(func() -> void:
			if is_instance_valid(frame):
				frame.visible = panel.size.x >= 240.0 and panel.size.y >= 160.0
		)
		panel.set_meta("gothic_frame_added", true)

func _runi_class_tint(race_name: String = "") -> Color:
	var selected_race := race_name if not race_name.is_empty() else str(_game.player_race)
	if not _game.RACES.has(selected_race):
		return Color("b18be5")
	var race_def: Dictionary = _game.RACES[selected_race]
	var effects: Dictionary = race_def.get("eff", {})
	if not effects.get("curse_cards", []).is_empty():
		return Color("bd79e8")
	if int(effects.get("atk_poison", 0)) > 0:
		return Color("65c98f")
	if int(effects.get("atk_burn", 0)) > 0:
		return Color("ed9b59")
	if float(effects.get("crit", 0.0)) > 0.0:
		return Color("8d9be9")
	if float(effects.get("dodge", 0.0)) > 0.0:
		return Color("68bfd8")
	if int(effects.get("thorns", 0)) > 0:
		return Color("a8b8d5")
	if int(effects.get("regen", 0)) > 0 or int(effects.get("lifesteal", 0)) > 0:
		return Color("83cda9")
	return Color("b18be5")

func _add_rune_frame_diamonds(target: Control, tint: Color) -> void:
	if target == null or not is_instance_valid(target) or target.has_meta("rune_frame_diamonds_added"):
		return
	target.set_meta("rune_frame_diamonds_added", true)
	# V60: лёгкая 9-slice рамка с прозрачным центром; текст и фон панели она не закрывает.
	# Маленькие элементы (энергия, сумка зелий) остаются без текстурной рамки: им хватает границы и ромбиков.
	if _game.UI_PANEL_FRAME_LIGHT_ART != null and minf(target.size.x, target.size.y) >= 120.0:
		var rune_frame := NinePatchRect.new()
		rune_frame.name = "ReusableRuneNineSliceFrame"
		rune_frame.texture = _game.UI_PANEL_FRAME_LIGHT_ART
		rune_frame.patch_margin_left = 40
		rune_frame.patch_margin_right = 40
		rune_frame.patch_margin_top = 40
		rune_frame.patch_margin_bottom = 40
		rune_frame.draw_center = false
		rune_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rune_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rune_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rune_frame.modulate = Color(0.92, 0.84, 1.0, 0.85)
		target.add_child(rune_frame)
		target.move_child(rune_frame, 0)
	var points := [
		Vector2(7.0, 7.0),
		Vector2(target.size.x - 7.0, 7.0),
		Vector2(7.0, target.size.y - 7.0),
		Vector2(target.size.x - 7.0, target.size.y - 7.0)
	]
	for index in points.size():
		var gem := Polygon2D.new()
		gem.name = "RuneFrameCornerGem_%d" % index
		gem.polygon = PackedVector2Array([
			Vector2(0.0, -4.0), Vector2(4.0, 0.0),
			Vector2(0.0, 4.0), Vector2(-4.0, 0.0)
		])
		gem.position = points[index]
		gem.color = tint
		gem.z_index = 2
		target.add_child(gem)

func _add_title_logo_glow(parent: Control) -> void:
	# Совместимость: прежнее имя ведёт на новый логотип в левом верхнем углу.
	_add_title_logo_corner(parent)

func _add_title_logo_corner(parent: Control) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var logo_size = Vector2(780.0, 780.0 * float(_game.TITLE_LOGO_MARK_ART.get_height()) / float(_game.TITLE_LOGO_MARK_ART.get_width()))
	var logo_pos = Vector2(-14.0, -12.0)
	var glow = TextureRect.new()
	glow.name = "TitleLogoCornerGlow"
	glow.texture = _game.TITLE_LOGO_MARK_GLOW_ART
	glow.position = logo_pos
	glow.size = logo_size
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.modulate.a = 0.0
	glow.z_index = 2
	parent.add_child(glow)
	var mark = TextureRect.new()
	mark.name = "TitleLogoCornerMark"
	mark.texture = _game.TITLE_LOGO_MARK_ART
	mark.position = logo_pos + Vector2(0.0, 26.0)
	mark.size = logo_size
	mark.pivot_offset = Vector2(logo_size.x * 0.30, logo_size.y * 0.5)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_SCALE
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.modulate = Color(1.0, 1.0, 1.0, 0.0)
	mark.scale = Vector2(0.94, 0.94)
	mark.z_index = 3
	mark.set_meta("base_y", logo_pos.y)
	mark.set_meta("revealed", false)
	parent.add_child(mark)
	# Появление: логотип выплывает сверху-слева, затем включается постоянное «дыхание» из _process.
	var tween = mark.create_tween()
	tween.tween_property(mark, "position", logo_pos, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(mark, "modulate:a", 1.0, 0.9)
	tween.parallel().tween_property(mark, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mark):
			mark.set_meta("revealed", true))

func _make_title_menu_item(text_value: String, tint: Color, pos: Vector2, item_size: Vector2) -> Button:
	# Пункт главного меню: только надпись (без рамки). Состояния:
	#  - наведение/фокус: надпись светлеет, сдвигается вправо, слева загорается руна-ромб и линия;
	#  - нажатие: надпись «вдавливается» и вспыхивает, играет звук выбора.
	var btn = Button.new()
	btn.name = "TitleMenuItem"
	btn.text = ""
	btn.position = pos
	btn.size = item_size
	btn.flat = true
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty = StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(state, empty)
	btn.set_meta("title_menu_label", text_value)

	var holder = Control.new()
	holder.name = "MenuItemHolder"
	holder.position = Vector2.ZERO
	holder.size = item_size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(holder)

	var underline = ColorRect.new()
	underline.name = "MenuItemUnderline"
	underline.position = Vector2(54.0, item_size.y - 14.0)
	underline.size = Vector2(0.0, 2.0)
	underline.color = Color(tint.r, tint.g, tint.b, 0.85)
	underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(underline)

	var gem = Polygon2D.new()
	gem.name = "MenuItemGem"
	gem.polygon = PackedVector2Array([Vector2(0, -9), Vector2(9, 0), Vector2(0, 9), Vector2(-9, 0)])
	gem.position = Vector2(26.0, item_size.y * 0.5 - 6.0)
	gem.color = Color(tint.r, tint.g, tint.b, 1.0)
	gem.scale = Vector2.ZERO
	gem.modulate.a = 0.0
	holder.add_child(gem)

	var label = Label.new()
	label.name = "MenuItemLabel"
	label.text = text_value
	label.position = Vector2(54.0, 0.0)
	label.size = Vector2(item_size.x - 54.0, item_size.y - 8.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font_res = load(_game.TITLE_MENU_FONT_PATH) as Font
	if font_res != null:
		label.add_theme_font_override("font", font_res)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.07, 0.95))
	label.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.82))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.pivot_offset = Vector2(0.0, label.size.y * 0.5)
	holder.add_child(label)

	btn.mouse_entered.connect(_title_menu_set_active.bind(btn, true, tint, true))
	btn.mouse_exited.connect(_title_menu_set_active.bind(btn, false, tint, false))
	btn.focus_entered.connect(_title_menu_set_active.bind(btn, true, tint, true))
	btn.focus_exited.connect(_title_menu_set_active.bind(btn, false, tint, false))
	btn.button_down.connect(_title_menu_press.bind(btn, tint, true))
	btn.button_up.connect(_title_menu_press.bind(btn, tint, false))
	return btn

func _title_menu_set_active(btn: Button, active: bool, tint: Color, with_sound: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var holder = btn.get_node_or_null("MenuItemHolder") as Control
	var label = holder.get_node_or_null("MenuItemLabel") as Label if holder != null else null
	var gem = holder.get_node_or_null("MenuItemGem") as Polygon2D if holder != null else null
	var underline = holder.get_node_or_null("MenuItemUnderline") as ColorRect if holder != null else null
	if label == null or gem == null or underline == null:
		return
	if active and with_sound and not bool(btn.get_meta("title_menu_active", false)):
		_game._play_ui_hover()
	btn.set_meta("title_menu_active", active)
	var previous = btn.get_meta("title_menu_tween") if btn.has_meta("title_menu_tween") else null
	if previous is Tween and previous.is_running():
		previous.kill()
	var tween = btn.create_tween()
	btn.set_meta("title_menu_tween", tween)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var duration = 0.22
	var bright = Color(minf(tint.r + 0.18, 1.0), minf(tint.g + 0.18, 1.0), minf(tint.b + 0.18, 1.0), 1.0)
	if active:
		tween.tween_property(label, "position:x", 76.0, duration)
		tween.tween_property(label, "scale", Vector2(1.07, 1.07), duration)
		tween.tween_property(label, "theme_override_colors/font_color", bright, duration)
		tween.tween_property(gem, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK)
		tween.tween_property(gem, "modulate:a", 1.0, duration)
		tween.tween_property(underline, "size:x", minf(btn.size.x - 130.0, 360.0), duration + 0.1)
		tween.tween_property(underline, "position:x", 76.0, duration)
	else:
		tween.tween_property(label, "position:x", 54.0, duration)
		tween.tween_property(label, "scale", Vector2.ONE, duration)
		tween.tween_property(label, "theme_override_colors/font_color", Color(tint.r, tint.g, tint.b, 0.82), duration)
		tween.tween_property(gem, "scale", Vector2.ZERO, duration)
		tween.tween_property(gem, "modulate:a", 0.0, duration)
		tween.tween_property(underline, "size:x", 0.0, duration)
		tween.tween_property(underline, "position:x", 54.0, duration)

func _title_menu_press(btn: Button, tint: Color, down: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var holder = btn.get_node_or_null("MenuItemHolder") as Control
	var label = holder.get_node_or_null("MenuItemLabel") as Label if holder != null else null
	var gem = holder.get_node_or_null("MenuItemGem") as Polygon2D if holder != null else null
	if label == null or gem == null:
		return
	var previous = btn.get_meta("title_menu_press_tween") if btn.has_meta("title_menu_press_tween") else null
	if previous is Tween and previous.is_running():
		previous.kill()
	var tween = btn.create_tween()
	btn.set_meta("title_menu_press_tween", tween)
	tween.set_parallel(true)
	if down:
		_game._play_ui_select()
		tween.tween_property(label, "scale", Vector2(0.96, 0.96), 0.07)
		tween.tween_property(label, "theme_override_colors/font_color", Color(1.0, 0.97, 0.88, 1.0), 0.07)
		tween.tween_property(gem, "scale", Vector2(1.6, 1.6), 0.07)
	else:
		var hovered = btn.is_hovered() or btn.has_focus()
		tween.tween_property(label, "scale", Vector2(1.07, 1.07) if hovered else Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(gem, "scale", Vector2.ONE if hovered else Vector2.ZERO, 0.16)

func _reveal_title_button(button: Control, delay: float = 0.0) -> void:
	if button == null or not is_instance_valid(button):
		return
	var final_position = button.position
	button.position = final_position + Vector2(0.0, 12.0)
	button.modulate.a = 0.0
	var tween = button.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(button, "modulate:a", 1.0, 0.22)
	tween.parallel().tween_property(button, "position", final_position, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _attach_runi_button_feedback(button: BaseButton) -> void:
	if button == null or not is_instance_valid(button) or button.has_meta("runi_feedback_attached"):
		return
	button.set_meta("runi_feedback_attached", true)
	button.set_meta("runi_feedback_base_modulate", button.modulate)
	button.mouse_entered.connect(_game._on_runi_button_mouse_entered.bind(button))
	button.mouse_exited.connect(_game._on_runi_button_mouse_exited.bind(button))
	button.button_down.connect(_game._on_runi_button_down.bind(button))
	button.button_up.connect(_game._on_runi_button_up.bind(button))
	button.focus_entered.connect(_game._on_runi_button_focus_entered.bind(button))
	button.focus_exited.connect(_game._on_runi_button_focus_exited.bind(button))

func _runi_feedback_tint(base: Color, strength: float) -> Color:
	# Color.lightened() cannot brighten pure white, which is the base tint for most buttons.
	# Multiplicative lift keeps the hover response visible on every button skin.
	var lift = 1.0 + strength
	return Color(minf(base.r * lift, 1.35), minf(base.g * lift, 1.32), minf(base.b * (lift + 0.035), 1.42), base.a)

func _animate_runi_button(button: BaseButton, target_scale: Vector2, target_modulate: Color, duration: float = 0.11) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.pivot_offset = button.size * 0.5
	var previous = button.get_meta("runi_feedback_tween") if button.has_meta("runi_feedback_tween") else null
	if previous is Tween and previous.is_running():
		previous.kill()
	var tween = button.create_tween()
	button.set_meta("runi_feedback_tween", tween)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(button, "scale", target_scale, duration)
	tween.parallel().tween_property(button, "modulate", target_modulate, duration)

func _on_runi_button_mouse_entered(button: BaseButton) -> void:
	if button == null or not is_instance_valid(button) or button.disabled:
		return
	button.set_meta("runi_feedback_hovered", true)
	var base: Color = button.get_meta("runi_feedback_base_modulate", Color.WHITE)
	var target = Vector2(1.028, 1.028) if button.size.x >= 150.0 or button.size.y >= 120.0 else Vector2(1.045, 1.045)
	_game._animate_runi_button(button, target, _game._runi_feedback_tint(base, 0.13), 0.13)

func _on_runi_button_mouse_exited(button: BaseButton) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.set_meta("runi_feedback_hovered", false)
	var base: Color = button.get_meta("runi_feedback_base_modulate", Color.WHITE)
	_game._animate_runi_button(button, Vector2.ONE, base, 0.14)

func _on_runi_button_down(button: BaseButton) -> void:
	if button == null or not is_instance_valid(button) or button.disabled:
		return
	var base: Color = button.get_meta("runi_feedback_base_modulate", Color.WHITE)
	_game._animate_runi_button(button, Vector2(0.965, 0.965), Color(base.r * 0.80, base.g * 0.78, base.b * 0.88, base.a), 0.07)

func _on_runi_button_up(button: BaseButton) -> void:
	if button == null or not is_instance_valid(button) or button.disabled:
		return
	var base: Color = button.get_meta("runi_feedback_base_modulate", Color.WHITE)
	if bool(button.get_meta("runi_feedback_hovered", false)):
		var target = Vector2(1.028, 1.028) if button.size.x >= 150.0 or button.size.y >= 120.0 else Vector2(1.045, 1.045)
		_game._animate_runi_button(button, target, _game._runi_feedback_tint(base, 0.13), 0.10)
	else:
		_game._animate_runi_button(button, Vector2.ONE, base, 0.12)

func _on_runi_button_focus_entered(button: BaseButton) -> void:
	if button == null or not is_instance_valid(button) or button.disabled:
		return
	var base: Color = button.get_meta("runi_feedback_base_modulate", Color.WHITE)
	_game._animate_runi_button(button, Vector2(1.028, 1.028), _game._runi_feedback_tint(base, 0.13), 0.12)

func _on_runi_button_focus_exited(button: BaseButton) -> void:
	if button == null or not is_instance_valid(button):
		return
	var base: Color = button.get_meta("runi_feedback_base_modulate", Color.WHITE)
	_game._animate_runi_button(button, Vector2.ONE, base, 0.12)

func _rarity_card_frame_texture(rarity: String) -> Texture2D:
	match rarity.to_lower():
		"common": return _game.ITEM_FRAME_COMMON
		"rare": return _game.ITEM_FRAME_RARE
		"epic": return _game.ITEM_FRAME_EPIC
		"legendary": return _game.ITEM_FRAME_LEGENDARY
	return _game.ITEM_FRAME_RARE

func _add_runi_card_frame(button: Control, tint: Color = Color.WHITE, rarity: String = "rare") -> void:
	if button == null or not is_instance_valid(button) or button.has_meta("runi_card_frame_added"):
		return
	var frame = NinePatchRect.new()
	frame.name = "RuniRarityFrameOverlay"
	frame.texture = _game._rarity_card_frame_texture(rarity)
	frame.patch_margin_left = 34
	frame.patch_margin_right = 34
	frame.patch_margin_top = 38
	frame.patch_margin_bottom = 38
	frame.draw_center = false
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.modulate = Color.WHITE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The transparent metalwork belongs between the card surface and its contents.
	# Appending it at a high z-index used to paint the corner ornaments over titles,
	# effects and the lower price/slot labels.
	frame.z_index = 0
	button.add_child(frame)
	button.move_child(frame, 0)
	button.set_meta("runi_card_frame_added", true)
	button.set_meta("runi_card_frame", frame)
	button.set_meta("runi_card_frame_rarity", rarity)
	button.mouse_entered.connect(func() -> void:
		if is_instance_valid(frame): frame.modulate = Color(1.12, 1.10, 1.18, 1.0))
	button.mouse_exited.connect(func() -> void:
		if is_instance_valid(frame): frame.modulate = Color.WHITE)

func _rarity_archive_frame_texture(rarity: String) -> Texture2D:
	match rarity.to_lower():
		"common": return _game.ITEM_ARCHIVE_FRAME_COMMON
		"rare": return _game.ITEM_ARCHIVE_FRAME_RARE
		"epic": return _game.ITEM_ARCHIVE_FRAME_EPIC
		"legendary": return _game.ITEM_ARCHIVE_FRAME_LEGENDARY
	return _game.ITEM_ARCHIVE_FRAME_COMMON

func _add_runi_relic_archive_frame(cell: Control, rarity: String) -> void:
	if cell == null or not is_instance_valid(cell): return
	var frame = NinePatchRect.new()
	frame.name = "RuniRelicArchiveFrame"
	frame.texture = _game._rarity_archive_frame_texture(rarity)
	frame.patch_margin_left = 30
	frame.patch_margin_right = 30
	frame.patch_margin_top = 28
	frame.patch_margin_bottom = 28
	frame.draw_center = false
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_index = 20
	cell.add_child(frame)

func _animate_modal_entrance(control: Control, delay: float = 0.0) -> void:
	if control == null or not is_instance_valid(control):
		return
	var final_scale = control.scale
	var final_alpha = control.modulate.a
	control.pivot_offset = control.size * 0.5
	control.scale = final_scale * 0.965
	control.modulate.a = 0.0
	var tween = control.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(control, "modulate:a", final_alpha, 0.20)
	tween.parallel().tween_property(control, "scale", final_scale, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# V69: общий стиль плашек боя (панель Руни, панели врагов): тёмный фон, мягкая рамка, тень.
func _make_v69_plate_style(accent: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.055, 0.045, 0.100, 0.90)
	st.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	st.set_border_width_all(2)
	st.border_width_left = 5
	st.set_corner_radius_all(10)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	st.shadow_size = 8
	return st

func _style_clean_gothic_button(btn: Button, accent: Color = Color("a98bdb")) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	_game.style_button(btn, accent, false, false)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _set_button_art(button: Button, art_texture: Texture2D) -> void:
	if button == null or not is_instance_valid(button) or art_texture == null:
		return
	button.text = ""
	button.clip_contents = true
	var empty = StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, empty)
	var art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture = art_texture
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)

func _add_scene_backdrop(parent: Control, art_texture: Texture2D, shade_alpha: float = 0.56) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if art_texture != null:
		var art = TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.texture = art_texture
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(art)
	var shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.012, 0.014, 0.026, clampf(shade_alpha, 0.0, 0.9))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shade)

func _mk_top_btn(txt: String, bx: float, tooltip: String, cb: Callable, icon_key: String = "") -> Button:
	# V69: кнопка верхней панели — иконка сверху и ПОДПИСЬ снизу (как «Колода / Реликвии» в Slay the Spire), в углу — горячая клавиша.
	var b = Button.new()
	b.text = ""
	b.position = Vector2(bx, 44.0)
	b.size = Vector2(88.0, 78.0)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var hotkeys = {"ЖУРНАЛ":"Q", "ТАЛАНТЫ":"T", "ИНВЕНТАРЬ":"I", "РЕЛИКВИИ":"L", "КОЛОДА":"C", "ЗЕЛЬЯ":"P", "СПУТНИКИ":"K", "БЕСТИАРИЙ":"B", "ДОСТИЖЕНИЯ":"O"}
	var short_names = {"ЖУРНАЛ":"Журнал", "ТАЛАНТЫ":"Таланты", "ИНВЕНТАРЬ":"Рюкзак", "РЕЛИКВИИ":"Реликвии", "КОЛОДА":"Колода", "ЗЕЛЬЯ":"Зелья", "СПУТНИКИ":"Спутники", "БЕСТИАРИЙ":"Бестиарий", "ДОСТИЖЕНИЯ":"Достижения"}
	b.tooltip_text = "%s\nГорячая клавиша: %s" % [tooltip, str(hotkeys.get(txt, "—"))]
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("151020", 0.94)
	normal.border_color = Color("59456f", 0.90)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	normal.shadow_size = 3
	var hover = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("2b1c3c", 0.99)
	hover.border_color = Color("e0b25a", 1.0)
	hover.set_border_width_all(2)
	var pressed = hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("3b2852", 1.0)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	var icon_tex = _game.NAV_ICON_ART.get(icon_key) as Texture2D
	if icon_tex != null:
		var icon_rect = TextureRect.new()
		icon_rect.name = "NavigationIcon"
		icon_rect.texture = icon_tex
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.position = Vector2(22.0, 5.0)
		icon_rect.size = Vector2(44.0, 44.0)
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon_rect)
	var caption = Label.new()
	caption.name = "NavCaption"
	caption.text = str(short_names.get(txt, txt.capitalize()))
	caption.position = Vector2(0.0, 52.0)
	caption.size = Vector2(88.0, 22.0)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# «Достижения» — самое длинное слово панели: шрифт чуть меньше, чтобы подпись не вылезала за кнопку 88 px.
	caption.add_theme_font_size_override("font_size", 12 if caption.text.length() > 9 else 13)
	caption.clip_text = true
	caption.add_theme_color_override("font_color", Color("efe3ff"))
	caption.add_theme_color_override("font_outline_color", Color("090713"))
	caption.add_theme_constant_override("outline_size", 3)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caption)
	var key_label = Label.new()
	key_label.name = "NavHotkey"
	key_label.text = str(hotkeys.get(txt, ""))
	key_label.position = Vector2(5.0, 2.0)
	key_label.size = Vector2(18.0, 16.0)
	key_label.add_theme_font_size_override("font_size", 11)
	key_label.add_theme_color_override("font_color", Color("e0b25a", 0.95))
	key_label.add_theme_color_override("font_outline_color", Color("090713"))
	key_label.add_theme_constant_override("outline_size", 3)
	key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(key_label)
	if icon_key == "talents":
		var notify_dot = ColorRect.new()
		notify_dot.name = "NavNotificationDot"
		notify_dot.position = Vector2(72.0, 5.0)
		notify_dot.size = Vector2(10.0, 10.0)
		notify_dot.color = Color("ffd36e")
		notify_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		notify_dot.visible = false
		b.add_child(notify_dot)
	b.pressed.connect(cb)
	_game.battle_nav_buttons.append(b)
	_game.add_child(b)
	return b

func make_energy_orb_texture() -> Texture2D:
	return _game.CUSTOM_ENERGY_ART

func make_bar(pos: Vector2, color: Color) -> ColorRect:
	var bg = ColorRect.new()
	bg.position = pos
	bg.size = Vector2(140, 12)
	bg.color = Color("0c0c14")
	_game.add_child(bg)
	var fill = ColorRect.new()
	fill.position = Vector2(2, 2)
	fill.size = Vector2(0, 8)
	fill.color = color
	bg.add_child(fill)
	return fill
func make_label(pos: Vector2, text: String, size: int, color := Color.WHITE) -> Label:
	var l = Label.new()
	l.position = pos
	l.text = text
	l.size = Vector2(400, 90)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0,0,0,0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	_game.add_child(l)
	return l
func circle(r: float, n := 24) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n: pts.append(Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	return pts
func _add_button_frame_ornaments(btn: Button, color: Color) -> void:
	if btn.has_meta("fantasy_frame_ornaments"):
		return
	btn.set_meta("fantasy_frame_ornaments", true)
	var button_w = maxf(btn.size.x, btn.custom_minimum_size.x)
	var button_h = maxf(btn.size.y, btn.custom_minimum_size.y)
	if button_w < 28.0 or button_h < 24.0:
		return
	# Тонкая внутренняя гравировка создаёт двойной металлический контур.
	if button_w >= 76.0 and button_h >= 34.0:
		var inset = Panel.new()
		inset.position = Vector2(4, 4)
		inset.size = Vector2(button_w - 8.0, button_h - 8.0)
		var inset_style = StyleBoxFlat.new()
		inset_style.bg_color = Color(0, 0, 0, 0)
		inset_style.border_color = Color(color.r, color.g, color.b, 0.38)
		inset_style.set_border_width_all(1)
		inset_style.set_corner_radius_all(3)
		inset.add_theme_stylebox_override("panel", inset_style)
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(inset)
	var top_glint = ColorRect.new()
	top_glint.position = Vector2(11, 3)
	top_glint.size = Vector2(maxf(4.0, button_w - 22.0), 1.5)
	top_glint.color = Color(color.r, color.g, color.b, 0.72)
	top_glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(top_glint)
	var lower_edge = ColorRect.new()
	lower_edge.position = Vector2(11, button_h - 4.0)
	lower_edge.size = Vector2(maxf(4.0, button_w - 22.0), 1.0)
	lower_edge.color = Color(0.02, 0.025, 0.05, 0.82)
	lower_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lower_edge)
	for gem_pos in [Vector2(7, 6), Vector2(button_w - 11, 6), Vector2(7, button_h - 11), Vector2(button_w - 11, button_h - 11)]:
		var gem = ColorRect.new()
		gem.position = gem_pos
		gem.size = Vector2(4, 4)
		gem.rotation = PI * 0.25
		gem.color = color.lightened(0.28)
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(gem)
	# На крупных действиях — центральные камни, как на декоративных панелях.
	if button_w >= 112.0 and button_h >= 42.0:
		for gem_y in [2.0, button_h - 8.0]:
			var center_gem = ColorRect.new()
			center_gem.position = Vector2(button_w * 0.5 - 3.0, gem_y)
			center_gem.size = Vector2(6, 6)
			center_gem.rotation = PI * 0.25
			center_gem.color = color.lightened(0.34)
			center_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(center_gem)

func _button_style_texture(state: String, asset_folder: String = "buttons") -> StyleBoxTexture:
	# Wide production plate: pre-fitted to a 450x54 control and built from the approved
	# gothic button artwork. Only the plain middle rail stretches; both ornate ends stay intact.
	var style_cache_key = "generated_gothic_button_frame_wide"
	if _game.visual_texture_cache.has(style_cache_key):
		return _game.visual_texture_cache[style_cache_key] as StyleBoxTexture
	var button_texture: Texture2D = _game._load_pixel_png("res://assets/ui/buttons/dark_fantasy_button_wide.png")
	if button_texture == null:
		button_texture = _game.UI_BUTTON_FRAME_ART
	if button_texture == null:
		return null
	var style = StyleBoxTexture.new()
	style.texture = button_texture
	style.texture_margin_left = 52.0
	style.texture_margin_right = 52.0
	style.texture_margin_top = 0.0
	style.texture_margin_bottom = 0.0
	style.content_margin_left = 25.0
	style.content_margin_right = 25.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	style.draw_center = true
	_game.visual_texture_cache[style_cache_key] = style
	return style

func style_button(btn: Button, color: Color, add_ornaments: bool = true, legacy_skin: bool = false, semantic_colors: bool = true) -> void:
	# Позитивные действия могут быть зелёными, отрицательные — красными.
	# Навигационные кнопки (включая «Квесты») сохраняют единый нейтральный цвет.
	var action_text = btn.text.strip_edges().to_lower()
	var semantic_action = false
	var negative_words = ["отменить", "отмена", "убрать", "удалить", "отказаться", "отклонить", "покинуть", "уйти", "сбросить", "продать"]
	var positive_words = ["взять", "получить", "принять", "купить", "улучшить", "восстановить", "подтвердить", "сохранить", "продолжить", "выбрать", "обновить"]
	if semantic_colors:
		for word in negative_words:
			if action_text.contains(word):
				color = Color("d85c68")
				semantic_action = true
				break
		if not semantic_action and not action_text.is_empty():
			for word in positive_words:
				if action_text.contains(word):
					color = Color("55bd78")
					semantic_action = true
					break
	# One visual language for every non-combat control: portrait cards, square tiles and bars.
	# Combat HUD calls this with legacy_skin=true and keeps the previous V18 textures.
	var button_width = maxf(btn.size.x, btn.custom_minimum_size.x)
	var button_height = maxf(btn.size.y, btn.custom_minimum_size.y)
	var is_portrait_card = button_width >= 120.0 and button_height >= 160.0 and button_height > button_width * 1.15
	var compact_skin = not is_portrait_card and button_width > 0.0 and (button_width < 80.0 or (button_width < 110.0 and button_height >= 50.0))
	var square_skin = not is_portrait_card and not compact_skin and button_width >= 120.0 and button_height >= 120.0 and absf(button_width - button_height) <= maxf(button_width, button_height) * 0.30
	var short_skin = not is_portrait_card and not compact_skin and not square_skin and button_width >= 80.0 and button_height > 0.0 and button_height < 50.0
	var skin_prefix = "card_" if is_portrait_card else ("small_" if compact_skin else ("square_" if square_skin else ("short_" if short_skin else "")))
	# Обычные текстовые кнопки — орнаментные надписи в стиле титульного экрана (без плашек).
	if not legacy_skin and not is_portrait_card and not compact_skin and not square_skin and not btn.has_meta("runi_keep_legacy_skin") and btn.icon == null and btn.text.strip_edges() != "":
		_game._architecture_modules["ornate"].style_button(btn, Color("c9b3f0").lerp(color, 0.85 if semantic_action else 0.25))
		_game._attach_runi_button_feedback(btn)
		return
	var asset_folder = "buttons_legacy" if legacy_skin else "buttons"
	var use_horizontal_plate = not is_portrait_card and not square_skin and not compact_skin
	var normal_style: StyleBoxTexture = _game._button_style_texture(skin_prefix + "normal", asset_folder) if use_horizontal_plate else null
	if normal_style != null:
		var accent_tint = Color("c4b1e6").lerp(color, 0.78 if semantic_action else (0.38 if legacy_skin else 0.18))
		var normal_variant = normal_style.duplicate() as StyleBoxTexture
		# The source plate is 1925x465 while most controls are only 42–56 px tall.
		# Original 34px top/bottom margins exceeded the destination height and caused
		# Godot to collapse the nine-slice centre, leaving only bare text on screen.
		var safe_vertical_margin = 0.0
		var safe_horizontal_margin = minf(52.0, maxf(8.0, button_width * 0.115))
		normal_variant.texture_margin_left = safe_horizontal_margin
		normal_variant.texture_margin_right = safe_horizontal_margin
		normal_variant.texture_margin_top = safe_vertical_margin
		normal_variant.texture_margin_bottom = safe_vertical_margin
		normal_variant.modulate_color = accent_tint
		# Keep identical nine-slice geometry in every interaction state. Older hover
		# textures had different transparent margins and could make labels appear to
		# jump/disappear when the pointer entered a button.
		var hover_variant = normal_variant.duplicate() as StyleBoxTexture
		hover_variant.modulate_color = accent_tint.lightened(0.22)
		var pressed_variant = normal_variant.duplicate() as StyleBoxTexture
		pressed_variant.modulate_color = accent_tint.darkened(0.18)
		var disabled_variant = normal_variant.duplicate() as StyleBoxTexture
		disabled_variant.modulate_color = Color("858398")
		btn.add_theme_stylebox_override("normal", normal_variant)
		btn.add_theme_stylebox_override("hover", hover_variant)
		btn.add_theme_stylebox_override("pressed", pressed_variant)
		btn.add_theme_stylebox_override("disabled", disabled_variant)
		btn.add_theme_stylebox_override("focus", hover_variant)
	else:
		# Карточки и компактные слоты сохраняют правильную форму; у них нет горизонтальной растяжки.
		var fallback = StyleBoxFlat.new()
		fallback.bg_color = Color(0.055, 0.060, 0.095, 0.90) if not is_portrait_card else Color(0.015, 0.018, 0.03, 0.10)
		fallback.border_color = Color(color.r, color.g, color.b, 0.74) if not is_portrait_card else Color(color.r, color.g, color.b, 0.30)
		fallback.set_border_width_all(1 if compact_skin or square_skin else 2)
		fallback.set_corner_radius_all(10 if compact_skin or square_skin else 5)
		fallback.shadow_color = Color(0, 0, 0, 0.42)
		fallback.shadow_size = 3 if compact_skin or square_skin else 5
		btn.add_theme_stylebox_override("normal", fallback)
		var hover_fallback = fallback.duplicate() as StyleBoxFlat
		hover_fallback.bg_color = Color(0.09, 0.08, 0.14, 0.96)
		hover_fallback.border_color = color.lightened(0.22)
		btn.add_theme_stylebox_override("hover", hover_fallback)
		btn.add_theme_stylebox_override("pressed", fallback)
		btn.add_theme_stylebox_override("disabled", fallback)
		btn.add_theme_stylebox_override("focus", hover_fallback)
	btn.add_theme_color_override("font_color", Color("f4edff"))
	btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("dfd2f3"))
	btn.add_theme_color_override("font_disabled_color", Color("8b8798"))
	btn.add_theme_color_override("font_outline_color", Color("090713"))
	btn.add_theme_constant_override("outline_size", 2)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if add_ornaments and normal_style == null:
		_game._add_button_frame_ornaments(btn, color)
	_game._attach_runi_button_feedback(btn)
func _create_modal_screen(screen_name: String, background_color: Color = Color(0, 0, 0, 0), layer: int = 180) -> Control:
	var modal = ColorRect.new()
	modal.name = screen_name
	modal.color = background_color
	modal.position = Vector2.ZERO
	modal.size = _game.get_viewport_rect().size
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.z_index = layer
	modal.z_as_relative = false
	return modal

func _mount_primary_ui_layer(modal: Control) -> void:
	if modal == null or not is_instance_valid(modal):
		return
	if not modal.is_inside_tree():
		_game.add_child(modal)

func show_help() -> void:
	if _game.settings_panel and is_instance_valid(_game.settings_panel):
		return
	var dim = ColorRect.new()
	dim.name = "HelpModal"
	dim.size = Vector2(_game.VW, _game.VH)
	dim.color = Color(0, 0, 0, 0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.z_index = 240
	dim.z_as_relative = false
	_game.add_child(dim)
	_game.settings_panel = dim
	dim.set_meta("escape_closable", true)
	_game._add_scene_backdrop(dim, _game.TITLE_BACKGROUND_ART, 0.72)

	var panel = Panel.new()
	panel.clip_contents = true
	panel.position = Vector2(_game.VW * 0.5 - 780.0, _game.VH * 0.5 - 465.0)
	panel.size = Vector2(1560.0, 930.0)
	_game._style_fantasy_panel(panel, Color(0.018, 0.022, 0.048, 0.97), Color("9b7ac9"), 16)
	dim.add_child(panel)

	var header = Panel.new()
	header.position = Vector2(26.0, 18.0)
	header.size = Vector2(1508.0, 58.0)
	var header_style = StyleBoxFlat.new()
	header_style.bg_color = Color(0.035, 0.020, 0.065, 0.96)
	header_style.border_color = Color("7655a8", 0.92)
	header_style.set_border_width_all(1)
	header_style.set_corner_radius_all(8)
	header.add_theme_stylebox_override("panel", header_style)
	panel.add_child(header)
	var title = Label.new()
	title.text = "АРХИВ ЗНАНИЙ · ПРАВИЛА, РАСЫ И КАРТЫ"
	title.position = Vector2(18.0, 6.0)
	title.size = Vector2(1472.0, 28.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("eadcff"))
	title.add_theme_color_override("font_outline_color", Color("080611"))
	title.add_theme_constant_override("outline_size", 3)
	header.add_child(title)
	var subtitle = Label.new()
	subtitle.text = "Путеводитель по наследиям, боевой системе и устройству забега"
	subtitle.position = Vector2(18.0, 32.0)
	subtitle.size = Vector2(1472.0, 20.0)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("b9a7d7"))
	header.add_child(subtitle)

	var tabs = TabContainer.new()
	tabs.name = "HelpTabs"
	tabs.position = Vector2(30.0, 92.0)
	tabs.size = Vector2(1500.0, 758.0)
	var tab_selected = StyleBoxFlat.new()
	tab_selected.bg_color = Color("382450", 0.98)
	tab_selected.border_color = Color("b18ce0")
	tab_selected.set_border_width_all(2)
	tab_selected.set_corner_radius_all(7)
	tab_selected.content_margin_left = 22
	tab_selected.content_margin_right = 22
	tab_selected.content_margin_top = 8
	tab_selected.content_margin_bottom = 8
	var tab_idle = StyleBoxFlat.new()
	tab_idle.bg_color = Color("171427", 0.96)
	tab_idle.border_color = Color("594577")
	tab_idle.set_border_width_all(1)
	tab_idle.set_corner_radius_all(7)
	tab_idle.content_margin_left = 22
	tab_idle.content_margin_right = 22
	tab_idle.content_margin_top = 8
	tab_idle.content_margin_bottom = 8
	tabs.add_theme_stylebox_override("tab_selected", tab_selected)
	tabs.add_theme_stylebox_override("tab_unselected", tab_idle)
	tabs.add_theme_stylebox_override("tab_hovered", tab_selected)
	tabs.add_theme_color_override("font_selected_color", Color("f1e4ff"))
	tabs.add_theme_color_override("font_unselected_color", Color("bba8da"))
	tabs.add_theme_color_override("font_hovered_color", Color("ffffff"))
	var tabs_panel_style = StyleBoxFlat.new()
	tabs_panel_style.bg_color = Color(0.012, 0.016, 0.035, 0.94)
	tabs_panel_style.border_color = Color("574477", 0.85)
	tabs_panel_style.set_border_width_all(1)
	tabs_panel_style.set_corner_radius_all(9)
	tabs.add_theme_stylebox_override("panel", tabs_panel_style)
	panel.add_child(tabs)

	var basics_scroll = ScrollContainer.new()
	basics_scroll.name = "Основы"
	basics_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	basics_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	basics_scroll.position = Vector2(12, 48)
	basics_scroll.size = Vector2(1474, 698)
	basics_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	basics_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tabs.add_child(basics_scroll)
	var basics = Label.new()
	basics.text = "ОСНОВЫ ЗАБЕГА\n\nЦель — пройти 100 этажей: 10 биомов по 10 этажей. На каждом 10-м этаже — босс биома. Энергия сбрасывается до максимума в начале каждого боя и восстанавливается по правилам карт и реликвий в начале хода. Стоимость каждой карты показана в круглой ячейке в верхнем левом углу.\n\nКАРТЫ И СИНЕРГИЯ\nКарты объединены в классы: Воин, Страж, Кровь, Маг и Природа. Разыгрывание подряд карт одного класса усиливает следующую карту серии. Карты со сбросом позволяют выбрать карту вручную. Улучшение карты меняет её реальные характеристики и отображаемое описание. Во время забега колоду можно открыть кнопкой «Колода» на карте.\n\nКАРТА ПУТИ И РАЗВИЛКИ\nМаршрут состоит из связанных развилок: у каждого узла 1–2 продолжения, и выбор меняет доступные следующие точки. До босса гарантированы три обычных боя; элита встречается как необязательная рискованная развилка. Между боями чаще доступны события, сундуки, магазины и костры. Девятый этаж — обязательный костёр перед боссом десятого этажа. На карте доступны таланты, инвентарь, квесты, реликвии, колода и зелья. Иконки обозначают тип узла; линии показывают доступные переходы.\n\nКОСТЁР, СУНДУКИ И НАХОДКИ\nКостёр восстанавливает 30% максимального HP (минимум 10), улучшает карту или позволяет удалить проклятие. Проклятие можно удалить только у костра; за один визит удаляется одна карта. Проклятое снаряжение в магазине встречается не чаще одного предмета. В сундуке можно выбрать карту, взять зелье, принять реликвию либо отказаться от неё. В событиях найденный предмет можно принять или отклонить. Неизученные реликвии остаются загадкой до принятия и открытия в архиве.\n\nБОИ И ВРАГИ\nНад врагом показываются HP, текущий блок и намерение. Значок щита и текст «Защищается» означают, что враг добавит указанный блок в свой ход; у босса защита — отдельная часть его тактики. Яд и поджог наносят периодический урон. Энергия — ресурс хода: если её не хватает, карту разыграть нельзя.\n\nКОНЦОВКИ И ИХ УСЛОВИЯ\nСветлая: завершить 100 этажей без проклятых карт и собрать не менее 2 спутников. Истинная: завершить 100 этажей без проклятий, с 3 спутниками и победами над 8 боссами. Нейтральная: завершить путь, не выполнив условия светлой/истинной и не приняв тьму. Тёмная: победить на вершине с 5 или более проклятыми картами. Падение: погибнуть до завершения пути; при 3+ проклятиях смерть отмечается как тёмное падение. В итогах показывается только достигнутая концовка; остальные можно посмотреть здесь.\n\nУПРАВЛЕНИЕ И НАСТРОЙКИ\nШестерёнка в правом верхнем углу доступна во время забега и боя. Клавиша F10 также открывает настройки. Колесо мыши прокручивает карту и длинные списки."
	basics.custom_minimum_size = Vector2(1400, 0)
	basics.add_theme_font_size_override("font_size", 17)
	basics.add_theme_color_override("font_color", Color("e5def1"))
	basics.add_theme_color_override("font_outline_color", Color("080611"))
	basics.add_theme_constant_override("outline_size", 1)
	basics.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	basics.clip_text = false
	basics_scroll.add_child(basics)

	var races_root = VBoxContainer.new()
	races_root.name = "Расы"
	races_root.add_theme_constant_override("separation", 12)
	tabs.add_child(races_root)
	var race_search = LineEdit.new()
	race_search.placeholder_text = "Поиск расы по названию или расовому бонусу…"
	race_search.custom_minimum_size = Vector2(1400, 44)
	race_search.add_theme_font_size_override("font_size", 16)
	race_search.add_theme_color_override("font_color", Color("f0e5ff"))
	race_search.add_theme_color_override("font_placeholder_color", Color("a493bf"))
	var search_style = StyleBoxFlat.new()
	search_style.bg_color = Color("100d1e")
	search_style.border_color = Color("725494")
	search_style.set_border_width_all(1)
	search_style.set_corner_radius_all(7)
	race_search.add_theme_stylebox_override("normal", search_style)
	race_search.add_theme_stylebox_override("focus", tab_selected)
	races_root.add_child(race_search)
	var race_option = OptionButton.new()
	race_option.name = "HelpRaceDropdown"
	race_option.custom_minimum_size = Vector2(320, 44)
	race_option.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	race_option.add_theme_font_size_override("font_size", 15)
	_game._settings_style_option_button(race_option)
	var race_popup = race_option.get_popup()
	race_popup.min_size = Vector2i(280, 0)
	race_popup.max_size = Vector2i(340, int(_game.VH * 0.68))
	race_popup.add_theme_color_override("font_color", Color("e5d7f0"))
	race_popup.about_to_popup.connect(func() -> void:
		_game._decorate_race_dropdown_checkmark(race_option))
	races_root.add_child(race_option)
	var race_scroll = ScrollContainer.new()
	race_scroll.custom_minimum_size = Vector2(1400, 590)
	race_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	race_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	race_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	races_root.add_child(race_scroll)
	var race_detail = Label.new()
	race_detail.custom_minimum_size = Vector2(1360, 0)
	race_detail.add_theme_font_size_override("font_size", 16)
	race_detail.add_theme_color_override("font_color", Color("e5def1"))
	race_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	race_detail.clip_text = false
	race_scroll.add_child(race_detail)
	race_search.text_changed.connect(func(value: String) -> void: _game._filter_help_races(value, race_option, race_detail))
	race_option.item_selected.connect(func(_selected_idx: int) -> void:
		_game._update_help_race_detail(race_option, race_detail))
	_game._filter_help_races("", race_option, race_detail)

	var cards_scroll = ScrollContainer.new()
	cards_scroll.name = "Карты наследий"
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tabs.add_child(cards_scroll)
	var cards_label = Label.new()
	cards_label.custom_minimum_size = Vector2(1400, 0)
	cards_label.add_theme_font_size_override("font_size", 16)
	cards_label.add_theme_color_override("font_color", Color("e5def1"))
	cards_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cards_label.clip_text = false
	var card_lines: Array[String] = ["КАРТЫ НАСЛЕДИЙ · ПЯТЬ УНИКАЛЬНЫХ КАРТ В СТАРТОВОЙ КОЛОДЕ\n"]
	for heritage_name in _game.HERITAGE_CARD_SETS.keys():
		card_lines.append("\n%s" % str(heritage_name).to_upper())
		for card_name in _game.HERITAGE_CARD_SETS[heritage_name]:
			var info: Dictionary = _game.card_info(str(card_name))
			card_lines.append("• %s — %s" % [str(card_name), str(info.get("desc", ""))])
		for extra_card_name in _game.HERITAGE_EXTRA_CARD_OWNERS.keys():
			if str(_game.HERITAGE_EXTRA_CARD_OWNERS[extra_card_name]) == str(heritage_name):
				var extra_info: Dictionary = _game.card_info(str(extra_card_name))
				card_lines.append("• %s — %s (дополнительная карта)" % [str(extra_card_name), str(extra_info.get("desc", ""))])
	cards_label.text = "\n".join(card_lines)
	cards_scroll.add_child(cards_label)

	var close = Button.new()
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(1300.0, 866.0)
	close.size = Vector2(206.0, 48.0)
	close.add_theme_font_size_override("font_size", 14)
	_game.style_button(close, Color("9275bd"), true, false, false)
	close.pressed.connect(func() -> void:
		dim.queue_free()
		_game.settings_panel = null
		_game._set_settings_background_controls_hidden(false))
	panel.add_child(close)
