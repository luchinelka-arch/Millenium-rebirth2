extends "res://scripts/core/game_module_base.gd"

## Extracted story responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _show_dialogue(text: String, duration: float = 3.0, color := Color(0.9, 0.9, 1.0)) -> void:
	if not _game.dialogue_panel or not is_instance_valid(_game.dialogue_panel): return
	var lbl = _game.dialogue_panel.get_node_or_null("DialogueLabel")
	if not lbl: return
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.clip_text = true
	lbl.add_theme_color_override("font_color", color)
	_game.dialogue_panel.visible = true
	_game.dialogue_panel.modulate.a = 1.0
	_game._dialogue_serial += 1
	var my_serial = _game._dialogue_serial
	await _game.get_tree().create_timer(duration).timeout
	# Если за это время показана более новая реплика — старый таймер её не скрывает.
	if my_serial != _game._dialogue_serial:
		return
	if is_instance_valid(_game.dialogue_panel):
		var tw = _game.create_tween()
		tw.tween_property(_game.dialogue_panel, "modulate:a", 0.0, 0.5)
		tw.tween_callback(func(): _game.dialogue_panel.visible = false)

## Кооператив показывает СВОИ комиксы (два героя: Руни и Эйра); одиночные остаются только в одиночной игре.
const COOP_COMICS_DIR := "res://assets/story_comics/coop/"
const COOP_ENDING_IDS := ["bad", "dark", "good", "neutral", "true"]
## Названия коопных концовок для заголовка книги.
const COOP_ENDING_TITLES := {
	"good": "ДВА ОГНЯ",
	"neutral": "ПРИОТКРЫТАЯ ДВЕРЬ",
	"bad": "ПОГАСШИЕ ОГНИ",
	"dark": "СТРАЖ ТРОНА",
	"true": "ВСЕ ИМЕНА",
}

func _is_coop() -> bool:
	return NetSession.coop_active()

## Пять страниц коопного комикса: пролог или одна из пяти концовок.
func _coop_pages(folder: String) -> Array:
	var pages: Array = []
	for i in range(1, 6):
		pages.append(COOP_COMICS_DIR + folder + "/page_%02d.png" % i)
	return pages

func _prologue_pages() -> Array:
	return _coop_pages("prologue") if _is_coop() else _game.PROLOGUE_MANGA_PAGES

## Идентификатор коопной концовки имеет вид "coop_good", "coop_bad" и т. д.
func _ending_pages(ending_id: String) -> Array:
	if ending_id.begins_with("coop_"):
		return _coop_pages(ending_id.substr(5))
	return _game.ENDING_MANGA_PAGES.get(ending_id, [])

func show_ending_comic(ending: String) -> void:
	_game.run_finished = true
	_game._set_battle_hud_visible(false)
	_game._play_ending_theme()
	if _game.potion_box != null and is_instance_valid(_game.potion_box):
		_game.potions.clear()
		for potion_child in _game.potion_box.get_children(): potion_child.queue_free()
		_game.potion_box.visible = false
	if _game.energy_panel != null and is_instance_valid(_game.energy_panel): _game.energy_panel.visible = false
	if _game.hand_box != null and is_instance_valid(_game.hand_box): _game.hand_box.visible = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn): _game.end_btn.visible = false
	if _game.quick_reset_hint != null and is_instance_valid(_game.quick_reset_hint): _game.quick_reset_hint.visible = false
	var safe_ending = ending if _game.ENDING_MANGA_PAGES.has(ending) else "neutral"
	if _is_coop():
		# В кооперативе у каждой концовки свой комикс с Руни и Эйрой.
		safe_ending = "coop_" + (ending if ending in COOP_ENDING_IDS else "neutral")
	_game.ending_comic_id = safe_ending
	_game.ending_comic_page = 0
	# V85: учёт увиденных концовок и открытие обликов Руни в гардеробе.
	var seen: Array = _game.meta.get("endings_seen", []) if _game.meta.get("endings_seen", []) is Array else []
	if not safe_ending.begins_with("coop_") and not seen.has(safe_ending):
		seen.append(safe_ending)
		_game.meta["endings_seen"] = seen
		_game.save_meta()
	var skins_mod = _game._architecture_modules.get("runi_skins")
	if skins_mod != null:
		# Облики, как и раньше: победные кооп-концовки дают «Рассвет стража» (ключ "coop"), поражение — «bad».
		var skin_key: String = safe_ending
		if safe_ending.begins_with("coop_"):
			skin_key = "bad" if safe_ending == "coop_bad" else "coop"
		var fresh_skins: Array = skins_mod.on_ending(skin_key)
		var notices = _game._architecture_modules.get("ui_notices")
		if not fresh_skins.is_empty() and notices != null and notices.has_method("show_banner"):
			notices.show_banner("Новый облик Руни: " + str(skins_mod.skin_def(str(fresh_skins[0]))["name"]) + " — загляните в гардероб")
	if _game.ending_comic_layer and is_instance_valid(_game.ending_comic_layer):
		_game.ending_comic_layer.queue_free()
	var root = Control.new()
	root.name = "EndingMangaBook_" + safe_ending
	root.position = Vector2.ZERO
	root.size = Vector2(_game.VW, _game.VH)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(root)
	_game.ending_comic_layer = root
	root.add_to_group("reading_book")
	_game._render_ending_comic_page()

func _change_ending_comic_page(step: int) -> void:
	if _game.ending_comic_layer == null or not is_instance_valid(_game.ending_comic_layer):
		return
	var pages: Array = _ending_pages(_game.ending_comic_id)
	if pages.is_empty():
		return
	_game.ending_comic_page = clampi(_game.ending_comic_page + step, 0, pages.size() - 1)
	_game._render_ending_comic_page()

func _load_story_page_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var resource = load(path)
	return resource as Texture2D if resource is Texture2D else null

func _add_story_book_background(root: Control, accent: Color) -> void:
	var background = ColorRect.new()
	background.position = Vector2.ZERO
	background.size = Vector2(_game.VW, _game.VH)
	background.color = Color("090a14")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	var upper_haze = ColorRect.new()
	upper_haze.position = Vector2(0, 0)
	upper_haze.size = Vector2(_game.VW, 70)
	upper_haze.color = Color(0.055, 0.045, 0.09, 0.72)
	upper_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(upper_haze)
	var lower_haze = ColorRect.new()
	lower_haze.position = Vector2(0, _game.VH - 88.0)
	lower_haze.size = Vector2(_game.VW, 88.0)
	lower_haze.color = Color(0.025, 0.022, 0.045, 0.94)
	lower_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(lower_haze)
	var top_rule = ColorRect.new()
	top_rule.position = Vector2(72, 59)
	top_rule.size = Vector2(_game.VW - 144.0, 2.0)
	top_rule.color = Color(accent, 0.68)
	top_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_rule)

func _add_story_book_header(root: Control, title_text: String, page_index: int, total_pages: int, accent: Color) -> void:
	var title = Label.new()
	title.text = title_text
	title.position = Vector2(32.0, 16.0)
	title.size = Vector2(maxf(220.0, _game.VW * 0.52), 32.0)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", accent)
	title.add_theme_color_override("font_outline_color", Color("090713"))
	title.add_theme_constant_override("outline_size", 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)
	var page_mark = Label.new()
	page_mark.name = "StoryBookPageMark"
	page_mark.text = "СТРАНИЦА %02d / %02d" % [page_index + 1, total_pages]
	# Счётчик страниц не должен попадать под глобальную кнопку настроек.
	# Оставляем ему отдельную область в верхней полосе с безопасным отступом справа.
	page_mark.position = Vector2(maxf(720.0, _game.VW - 520.0), 16.0)
	page_mark.size = Vector2(minf(240.0, maxf(190.0, _game.VW - 800.0)), 32.0)
	page_mark.add_theme_font_size_override("font_size", 14)
	page_mark.add_theme_color_override("font_color", Color("e8decf"))
	page_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(page_mark)

func _add_story_book_page(root: Control, page_path: String, accent: Color, top_offset: float = 72.0, bottom_reserved: float = 96.0) -> bool:
	var texture = _game._load_story_page_texture(page_path)
	if texture == null:
		var missing = Label.new()
		missing.text = "Страница не найдена: %s" % page_path.get_file()
		missing.position = Vector2(40, top_offset + 20.0)
		missing.size = Vector2(_game.VW - 80.0, 90)
		missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		missing.add_theme_font_size_override("font_size", 20)
		missing.add_theme_color_override("font_color", Color("f0d6b1"))
		root.add_child(missing)
		return false
	# Комикс всегда рисуется целиком в пропорции 2:3. Если страница выше доступного
	# окна, её можно прокрутить внутри ScrollContainer — ни одна панель не обрезается.
	var page_width = minf(940.0, maxf(280.0, _game.VW - 432.0))
	var ratio: float = float(texture.get_height()) / maxf(1.0, float(texture.get_width()))
	var page_height: float = page_width * ratio
	var viewport_height = maxf(220.0, _game.VH - top_offset - bottom_reserved)
	var page_view_size = Vector2(page_width + 16.0, viewport_height)
	var page_view_pos = Vector2((_game.VW - page_view_size.x) * 0.5, top_offset)
	var frame = Panel.new()
	frame.name = "StoryBookScrollFrame"
	frame.position = page_view_pos - Vector2(5.0, 5.0)
	frame.size = page_view_size + Vector2(10.0, 10.0)
	var frame_style = StyleBoxFlat.new()
	frame_style.bg_color = Color("080a14")
	frame_style.border_color = accent.darkened(0.1)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(4)
	frame_style.shadow_color = Color(0, 0, 0, 0.76)
	frame_style.shadow_size = 18
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	var scroll = ScrollContainer.new()
	scroll.name = "StoryBookScroll"
	scroll.position = page_view_pos
	scroll.size = page_view_size
	scroll.clip_contents = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.focus_mode = Control.FOCUS_ALL
	root.add_child(scroll)
	var page = TextureRect.new()
	page.name = "StoryBookPageTexture"
	page.custom_minimum_size = Vector2(page_width, page_height)
	page.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	page.texture = texture
	page.size = Vector2(page_width, page_height)
	page.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(page)
	var zoom := Button.new()
	zoom.name = "StoryZoom"
	zoom.text = "Страница целиком"
	zoom.toggle_mode = true
	zoom.position = Vector2(page_view_pos.x + page_view_size.x + 14.0, top_offset + 12.0)
	zoom.size = Vector2(180, 40)
	zoom.toggled.connect(func(fit: bool) -> void:
		page.custom_minimum_size = Vector2(page_width, minf(page_height, viewport_height) if fit else page_height)
		page.size = page.custom_minimum_size
		scroll.scroll_vertical = 0
		zoom.text = "Читать крупно" if fit else "Страница целиком")
	root.add_child(zoom)
	return true

func _render_ending_comic_page() -> void:
	if _game.ending_comic_layer == null or not is_instance_valid(_game.ending_comic_layer):
		return
	for child in _game.ending_comic_layer.get_children():
		child.queue_free()
	var pages: Array = _ending_pages(_game.ending_comic_id)
	if pages.is_empty():
		var fallback = Label.new()
		fallback.text = "Комикс этой концовки не найден. Можно вернуться в главное меню."
		fallback.position = Vector2(40, 420)
		fallback.size = Vector2(_game.VW - 80.0, 120)
		fallback.add_theme_font_size_override("font_size", 24)
		fallback.add_theme_color_override("font_color", Color("f0e5d2"))
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_game.ending_comic_layer.add_child(fallback)
		var fallback_menu = Button.new()
		fallback_menu.text = "ГЛАВНОЕ МЕНЮ"
		fallback_menu.position = Vector2(_game.VW * 0.5 - 150, _game.VH - 72)
		fallback_menu.size = Vector2(300, 52)
		_game._style_clean_gothic_button(fallback_menu, Color("75658f"))
		fallback_menu.pressed.connect(_game._return_to_title_after_ending)
		_game.ending_comic_layer.add_child(fallback_menu)
		return
	var page_index = clampi(_game.ending_comic_page, 0, pages.size() - 1)
	var accent = Color("d8b46c")
	_game._add_story_book_background(_game.ending_comic_layer, accent)
	_game._add_story_book_header(_game.ending_comic_layer, "КОНЦОВКА · " + (("КООП · " + str(COOP_ENDING_TITLES.get(_game.ending_comic_id.substr(5), "ДВА ФОНАРЯ"))) if _game.ending_comic_id.begins_with("coop_") else str(_game.ENDING_MANGA_TITLES.get(_game.ending_comic_id, "ЭПИЛОГ"))), page_index, pages.size(), accent)
	# Навигация внизу одна; индикатор страниц расположен в заголовке книги.
	_game._add_story_book_page(_game.ending_comic_layer, str(pages[page_index]), accent, 104.0, 144.0)
	var button_width = minf(280.0, (_game.VW - 96.0) * 0.5)
	var button_gap = 18.0
	var row_width = button_width * 2.0 + button_gap
	var row_x = (_game.VW - row_width) * 0.5
	var next_button = Button.new()
	next_button.text = "НАЧАТЬ НОВЫЙ ЗАБЕГ" if page_index == pages.size() - 1 else "ДАЛЕЕ  →"
	var nav_back = Panel.new()
	nav_back.name = "ComicNavigationFrame"
	nav_back.position = Vector2(row_x - 14.0, _game.VH - 112.0)
	nav_back.size = Vector2(row_width + 28.0, 72.0)
	var nav_style = StyleBoxFlat.new()
	nav_style.bg_color = Color("090814", 0.96)
	nav_style.border_color = Color(accent, 0.92)
	nav_style.set_border_width_all(2)
	nav_style.set_corner_radius_all(9)
	nav_style.shadow_color = Color(0, 0, 0, 0.72)
	nav_style.shadow_size = 12
	nav_back.add_theme_stylebox_override("panel", nav_style)
	nav_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_back.z_index = 220
	nav_back.z_as_relative = false
	_game.ending_comic_layer.add_child(nav_back)
	nav_back.name = "ComicNavigationFrame"
	nav_back.set_meta("ui_role", "comic_navigation_frame")
	next_button.position = Vector2(row_x, _game.VH - 102.0)
	next_button.size = Vector2(button_width, 52.0)
	next_button.z_index = 230
	next_button.z_as_relative = false
	next_button.add_theme_font_size_override("font_size", 15)
	_game.style_button(next_button, Color("9b83c5"), true, false, false)
	if page_index == pages.size() - 1:
		next_button.pressed.connect(_game._finish_ending_comic.bind(true))
	else:
		next_button.pressed.connect(_game._change_ending_comic_page.bind(1))
	_game.ending_comic_layer.add_child(next_button)
	var skip_button = Button.new()
	skip_button.text = "ГЛАВНОЕ МЕНЮ" if page_index == pages.size() - 1 else "ПРОПУСТИТЬ"
	skip_button.position = Vector2(row_x + button_width + button_gap, _game.VH - 102.0)
	skip_button.size = Vector2(button_width, 52.0)
	skip_button.z_index = 230
	skip_button.z_as_relative = false
	skip_button.add_theme_font_size_override("font_size", 15)
	_game.style_button(skip_button, Color("75658f"))
	skip_button.pressed.connect(_game._finish_ending_comic.bind(false))
	_game.ending_comic_layer.add_child(skip_button)

func _restore_player_music_after_ending() -> void:
	_game.radio_mode_active = _game._radio_mode_before_ending
	_game.current_music_key = ""
	if _game.music_player != null and is_instance_valid(_game.music_player):
		_game.music_player.stop()
		_game.music_player.queue_free()
	_game.music_player = null
	if _game.music_on:
		if _game.radio_mode_active:
			_game._play_radio_track(_game.radio_track_index)
		else:
			_game.ensure_music()

func _finish_ending_comic(start_new_run: bool) -> void:
	var summary: Variant = _game._architecture_modules["run_summary"]
	if summary.has_pending():
		summary.show_summary(func() -> void: _finish_ending_comic_now(start_new_run))
		return
	_finish_ending_comic_now(start_new_run)

func _finish_ending_comic_now(start_new_run: bool) -> void:
	if start_new_run:
		# Возвращаем выбранный режим ДО старта нового забега: start_run сам
		# поднимет правильный радио-трек, а не процедурную заглушку.
		_game.radio_mode_active = _game._radio_mode_before_ending
		_game.current_music_key = ""
		_game.full_restart()
	else:
		_game._return_to_title_after_ending()

func _return_to_title_after_ending() -> void:
	_game.delete_save_file()
	_game.run_race_progress.clear()
	_game.radio_mode_active = _game._radio_mode_before_ending
	if _game.music_player != null and is_instance_valid(_game.music_player):
		_game.music_player.stop()
	_game.music_player = null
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
	var pending_summary: Variant = _game._architecture_modules["run_summary"]
	if pending_summary.has_pending():
		pending_summary.show_summary()

func show_ending() -> void:
	_game.busy = true
	if _game.end_btn and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = true
	var curses = 0
	for card_name in _game.deck:
		if _game.CARDS.has(card_name) and bool(_game.CARDS[card_name].get("curse", false)):
			curses += 1

	var ending = "neutral"
	var run_bosses = int(_game.quest_counters.get("boss_kills", 0))
	if curses >= 5:
		ending = "dark"
	elif curses == 0 and _game.companions.size() >= 3 and run_bosses >= 8:
		ending = "true"
	elif curses == 0 and _game.companions.size() >= 2:
		ending = "good"

	_game.meta["ending"] = ending
	_game.meta["ending_by_death"] = false
	_game.save_meta()
	match ending:
		"good":
			_game.unlock_achievement("ending_good")
		"dark":
			_game.unlock_achievement("ending_dark")
		"true":
			_game.unlock_achievement("ending_true")
		_:
			_game.unlock_achievement("ending_neutral")
	if NetSession.coop_active():
		_game.unlock_achievement("coop_win")
	# Победный сейв не должен предлагать продолжить уже завершённый забег.
	_game.delete_save_file()
	_game._architecture_modules["heritage"].finish_run("win", ending)
	_game.show_ending_comic(ending)


func show_intro() -> void:
	_game.busy = true
	# Комикс-пролог занимает весь экран: боевой интерфейс, рука и панели под ним скрыты.
	_game._set_battle_hud_visible(false)
	if _game.potion_box != null and is_instance_valid(_game.potion_box): _game.potion_box.visible = false
	if _game.energy_panel != null and is_instance_valid(_game.energy_panel): _game.energy_panel.visible = false
	if _game.hand_box != null and is_instance_valid(_game.hand_box): _game.hand_box.visible = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn): _game.end_btn.visible = false
	if _game.quick_reset_hint != null and is_instance_valid(_game.quick_reset_hint): _game.quick_reset_hint.visible = false
	if _game.dialogue_panel != null and is_instance_valid(_game.dialogue_panel): _game.dialogue_panel.visible = false
	if _game.end_btn and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = true
	if _game.intro_overlay and is_instance_valid(_game.intro_overlay):
		_game.intro_overlay.queue_free()
	_game.intro_scene_index = 0
	_game.intro_overlay = Control.new()
	_game.intro_overlay.name = "RuniPrologueBook"
	_game.intro_overlay.add_to_group("reading_book")
	_game.intro_overlay.position = Vector2.ZERO
	_game.intro_overlay.size = Vector2(_game.VW, _game.VH)
	_game.intro_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(_game.intro_overlay)
	_game._render_intro_scene()

func _change_intro_page(step: int) -> void:
	if _game.intro_overlay == null or not is_instance_valid(_game.intro_overlay):
		return
	_game.intro_scene_index = clampi(_game.intro_scene_index + step, 0, _prologue_pages().size() - 1)
	_game._render_intro_scene()

func _render_intro_scene() -> void:
	if _game.intro_overlay == null or not is_instance_valid(_game.intro_overlay):
		return
	for child in _game.intro_overlay.get_children():
		child.queue_free()
	var page_index = clampi(_game.intro_scene_index, 0, _prologue_pages().size() - 1)
	var accent = Color("c4a8f4")
	_game._add_story_book_background(_game.intro_overlay, accent)
	_game._add_story_book_header(_game.intro_overlay, ("ПРОЛОГ · ДВА ФОНАРЯ" if _is_coop() else "ПРОЛОГ · РУНИ — ПОСЛЕДНИЙ СТРАЖ"), page_index, _prologue_pages().size(), accent)
	_game._add_story_book_page(_game.intro_overlay, str(_prologue_pages()[page_index]), accent, 72.0, 144.0)
	var button_width = minf(280.0, (_game.VW - 96.0) * 0.5)
	var button_gap = 18.0
	var row_width = button_width * 2.0 + button_gap
	var row_x = (_game.VW - row_width) * 0.5
	var next_button = Button.new()
	next_button.text = "НАЧАТЬ ЗАБЕГ" if page_index == _prologue_pages().size() - 1 else "ДАЛЕЕ  →"
	var nav_back = Panel.new()
	nav_back.name = "ComicNavigationFrame"
	nav_back.position = Vector2(row_x - 14.0, _game.VH - 112.0)
	nav_back.size = Vector2(row_width + 28.0, 72.0)
	var nav_style = StyleBoxFlat.new()
	nav_style.bg_color = Color("090814", 0.96)
	nav_style.border_color = Color(accent, 0.92)
	nav_style.set_border_width_all(2)
	nav_style.set_corner_radius_all(9)
	nav_style.shadow_color = Color(0, 0, 0, 0.72)
	nav_style.shadow_size = 12
	nav_back.add_theme_stylebox_override("panel", nav_style)
	nav_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_back.z_index = 220
	nav_back.z_as_relative = false
	_game.intro_overlay.add_child(nav_back)
	nav_back.name = "ComicNavigationFrame"
	nav_back.set_meta("ui_role", "comic_navigation_frame")
	next_button.position = Vector2(row_x, _game.VH - 102.0)
	next_button.size = Vector2(button_width, 52.0)
	next_button.z_index = 230
	next_button.z_as_relative = false
	next_button.add_theme_font_size_override("font_size", 16)
	# Кнопка старта — обычный нейтральный цвет интерфейса, не зелёный статус действия.
	_game.style_button(next_button, Color("9b83c5"), true, false, false)
	if page_index == _prologue_pages().size() - 1:
		next_button.pressed.connect(_game._finish_intro_and_open_map)
	else:
		next_button.pressed.connect(_game._change_intro_page.bind(1))
	_game.intro_overlay.add_child(next_button)
	var skip_button = Button.new()
	skip_button.text = "ПРОПУСТИТЬ"
	skip_button.position = Vector2(row_x + button_width + button_gap, _game.VH - 102.0)
	skip_button.size = Vector2(button_width, 52.0)
	skip_button.z_index = 230
	skip_button.z_as_relative = false
	skip_button.add_theme_font_size_override("font_size", 16)
	_game.style_button(skip_button, Color("9b83c5"), true, false, false)
	skip_button.pressed.connect(_game._finish_intro_and_open_map)
	_game.intro_overlay.add_child(skip_button)

func _finish_intro_and_open_map() -> void:
	if _game.intro_overlay and is_instance_valid(_game.intro_overlay):
		_game.intro_overlay.queue_free()
	_game.intro_overlay = null
	_game.busy = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn): _game.end_btn.visible = true
	if _game.hand_box != null and is_instance_valid(_game.hand_box): _game.hand_box.visible = true
	if _game.energy_panel != null and is_instance_valid(_game.energy_panel): _game.energy_panel.visible = true
	_game.show_map()
func show_boss_dialogue() -> void:
	_game.busy = true
	if _game.end_btn: _game.end_btn.disabled = true
	var b: Dictionary = _game.biome()
	var bname = str(b["boss"])
	var dlg: Dictionary = _game.BOSS_DIALOGUES.get(bname, {})
	var boss_owner = str(_game.BIOME_OWNERS[clampi(_game.biome_index(), 0, _game.BIOME_OWNERS.size() - 1)])
	var overlay = ColorRect.new()
	overlay.name = "BossDialogueModal"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0.02, 0.015, 0.04, 0.98)
	_game.add_child(overlay)
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null)
	overlay.set_meta("escape_action", Callable(self, "_escape_boss_dialogue").bind(overlay, ""))
	var boss = Sprite2D.new()
	var boss_color: Color = _game.BOSS_COLORS[_game.biome_index() % _game.BOSS_COLORS.size()]["G"]
	var boss_art = _game._additional_enemy_texture(bname)
	boss.texture = boss_art if boss_art != null else _game.make_game_icon_art(bname, "enemy", boss_color, "biome_boss")
	boss.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if boss_art != null:
		boss.scale = Vector2.ONE * (330.0 / maxf(1.0, float(boss_art.get_height())))
	else:
		boss.scale = Vector2(6.0, 6.0)
	boss.position = Vector2(_game.VW / 2.0, _game.VH * 0.21)
	boss.modulate = Color(1, 1, 1, 0)
	overlay.add_child(boss)
	_game.create_tween().tween_property(boss, "modulate:a", 1.0, 0.8)
	var boss_text = ""
	if dlg.has("lines"):
		for ln in dlg["lines"]: boss_text += str(ln) + "\n"
	if boss_text.is_empty(): boss_text = bname + "\n«Тьма... зовёт...»"
	boss_text = boss_owner + " — хранитель яруса.\n" + boss_text
	var l = Label.new()
	l.text = boss_text
	l.position = Vector2(_game.VW / 2.0 - 340, _game.VH * 0.36)
	l.size = Vector2(680, 150)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(1, 0.6, 0.6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay.add_child(l)
	var ab: Dictionary = _game.BOSS_ABILITIES.get(bname, {})
	if not ab.is_empty():
		var al = Label.new()
		al.text = "Способность: %s — %s" % [ab["name"], ab["desc"]]
		al.position = Vector2(_game.VW / 2.0 - 320, _game.VH * 0.52)
		al.size = Vector2(640, 40)
		al.add_theme_font_size_override("font_size", 14)
		al.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		overlay.add_child(al)
	# Выбора перед боссом больше нет: после реплик сразу «В бой!» без бонусов и штрафов.
	var go = Button.new()
	go.text = "В бой!"
	go.position = Vector2(_game.VW / 2.0 - 120, _game.VH * 0.66)
	go.size = Vector2(240, 60)
	go.add_theme_font_size_override("font_size", 22)
	_game.style_button(go, Color("d8a83a"))
	go.pressed.connect(func() -> void:
		_escape_boss_dialogue(overlay, ""))
	overlay.add_child(go)

func _boss_reply(eff: String, reply: String, overlay: Control, player_line: String) -> void:
	for c in overlay.get_children():
		if c is Button or c is Label: c.queue_free()
	var l = Label.new()
	l.text = player_line + "\n\n" + reply
	l.position = Vector2(_game.VW / 2.0 - 340, _game.VH * 0.30)
	l.size = Vector2(680, 220)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.9, 0.85, 1.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay.add_child(l)
	var go = Button.new()
	go.text = "В бой!"
	go.position = Vector2(_game.VW / 2.0 - 100, _game.VH * 0.72)
	go.size = Vector2(200, 52)
	go.add_theme_font_size_override("font_size", 20)
	_game.style_button(go, Color("d8a83a"))
	go.pressed.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
		_game.new_enemy()
		_game._apply_boss_choice(eff)
		_game.start_turn())
	overlay.set_meta("escape_action", Callable(self, "_escape_boss_dialogue").bind(overlay, eff))
	overlay.add_child(go)

func _escape_boss_dialogue(overlay: Control, selected_effect: String = "") -> void:
	# Escape skips the remaining dialogue and enters the mandatory boss battle.
	# A previously selected response is retained; no bonus is granted before a choice.
	if overlay != null and is_instance_valid(overlay):
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
	_game.new_enemy()
	if not selected_effect.is_empty():
		_game._apply_boss_choice(selected_effect)
	_game.start_turn()
	_game.busy = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn) and _game.player_frozen <= 0:
		_game.end_btn.visible = true
		_game.end_btn.disabled = false
	_game.update_ui()

func _apply_boss_choice(eff: String) -> void:
	match eff:
		"BOSS_A":
			_game.player_block += 8
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "+8 блок", Color(0.6, 0.8, 1))
		"BOSS_B":
			for e in _game.enemies: e["vuln"] = 3
		"BOSS_C":
			_game.player_strength += 3
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "Сила +3", Color(1, 0.7, 0.3))
		"BOSS_SILENCE":
			_game.boss_ability_disabled = true
			_game._show_dialogue("Способность босса приглушена!", 2.5, Color(0.7, 0.5, 1.0))
		"BOSS_POISON":
			for e in _game.enemies: e["poison"] = int(e.get("poison", 0)) + 5
		"BOSS_HEAL":
			_game.player_hp = mini(_game.player_hp + 15, _game.player_max_hp)
			_game.float_text(_game.player_visual.position + Vector2(-50, -150), "+15 HP", Color(0.5, 1, 0.5))
	_game.update_ui()

func game_over() -> void:
	var coop_end: Node = NetSession.battle()
	# Кооп: если напарник жив, герой становится «призраком» до победы, забег не заканчивается.
	if coop_end != null and coop_end.intercept_death(): return
	if _game.run_finished: return
	_game.run_finished = true
	if coop_end != null: coop_end.on_game_over()
	_game.busy = true
	_game._set_battle_hud_visible(false)
	# Не оставляем боевые зелья и панели поверх комикса поражения.
	_game.potions.clear()
	if _game.potion_box != null and is_instance_valid(_game.potion_box):
		for potion_child in _game.potion_box.get_children(): potion_child.queue_free()
		_game.potion_box.visible = false
	if _game.energy_panel != null and is_instance_valid(_game.energy_panel): _game.energy_panel.visible = false
	if _game.hand_box != null and is_instance_valid(_game.hand_box): _game.hand_box.visible = false
	if _game.end_btn != null and is_instance_valid(_game.end_btn): _game.end_btn.visible = false
	_game.play_sfx(_game.sfx_death, -1.0)
	Engine.time_scale = 1.0
	_game._restore_battle_baseline()
	# Смерть с 3+ проклятиями — отдельная тёмная ветвь; иначе это «Падение».
	var curses = 0
	for card_name in _game.deck:
		if _game.CARDS.has(card_name) and bool(_game.CARDS[card_name].get("curse", false)):
			curses += 1
	var dark_death = curses >= 3
	var ending = "dark" if dark_death else "bad"
	_game.meta["ending"] = ending
	_game.meta["ending_by_death"] = true
	_game.meta["ending_floor"] = _game.floor_num
	_game.meta["ending_curses"] = curses
	_game.save_meta()
	_game.unlock_achievement("ending_bad" if not dark_death else "ending_dark")
	_game.delete_save_file()
	_game._architecture_modules["heritage"].finish_run("defeat", ending)
	_game.show_ending_comic(ending)
