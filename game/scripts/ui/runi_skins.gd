extends "res://scripts/core/game_module_base.gd"

## V85: облики (скины) Руни. Каждый открывается за свою концовку и хранится в meta:
##   meta["runi_skins"]   — открытые облики (Array[String]),
##   meta["runi_skin"]    — выбранный облик (String, "default" — исходный).
## Кадры обликов лежат в res://assets/hero/skins/<id>/runi_<anim>_<n>.png и повторяют
## раскладку V68 (холст 500×320, ноги на y=313), поэтому позиционирование спрайта не меняется.

const SKINS := [
	{"id": "default", "name": "Последний страж", "desc": "Исходный облик Руни: фиолетовый плащ стражей Миллениума.", "ending": "", "unlock": "Открыт с самого начала", "color": Color("b48cff")},
	{"id": "dawn_guardian", "name": "Страж рассвета", "desc": "Золотой нимб с лучами, сияющие глаза и золотая кайма капюшона. Свет, которым Руни спасла своих.", "ending": "good", "unlock": "Хорошая или истинная концовка", "color": Color("f0cf6a")},
	{"id": "frost_wanderer", "name": "Морозная странница", "desc": "Ледяные кристаллы на капюшоне, иней на плечах и сосульки на подоле. Путь, пройденный без победы и без поражения.", "ending": "neutral", "unlock": "Нейтральная концовка", "color": Color("8fd8ff")},
	{"id": "wayfarer", "name": "Путница пепелищ", "desc": "Треснувший серый нимб, траурная лента, черепа на плаще и рваный подол. Помнит каждое падение.", "ending": "bad", "unlock": "Плохая концовка (гибель Руни)", "color": Color("9fd08a")},
	{"id": "shadow_queen", "name": "Владычица теней", "desc": "Рога, багровая корона и алые глаза. Тьма приняла Руни как свою королеву.", "ending": "dark", "unlock": "Тёмная концовка (5+ проклятий в колоде)", "color": Color("e0384e")},
	# V86: облики за достижения (открываются сразу при получении достижения).
	{"id": "ember_slayer", "name": "Палач углей", "desc": "Пламя над капюшоном, тлеющая кромка плаща, лавовые трещины и раскалённый ореол. Удар слышно через весь замок.", "ending": "", "achievement": "hit_100", "unlock": "Достижение «Удар титана»: 100 урона одним ударом", "color": Color("e8803a")},
	{"id": "emerald_alchemist", "name": "Изумрудная алхимица", "desc": "Латунные очки алхимика, связка колб с зельем на перевязи и пузырьки над капюшоном. Знак мастера флаконов.", "ending": "", "achievement": "potion_25", "unlock": "Достижение «Алхимик»: выпить 25 зелий", "color": Color("4fd08a")},
	{"id": "silver_unscathed", "name": "Серебряная невредимая", "desc": "Серебряный обруч с самоцветом на лбу, сияющая кромка капюшона и блики чистого металла. Босс не оставил ни царапины.", "ending": "", "achievement": "full_hp_boss", "unlock": "Достижение «Ни царапины»: победить босса без потери HP", "color": Color("d6dbe8")},
	{"id": "rose_brotherhood", "name": "Роза братства", "desc": "Розы на капюшоне и ожерелье из пяти самоцветов — по одному на каждого спутника. Руни больше не идёт одна.", "ending": "", "achievement": "companion_5", "unlock": "Достижение «Братство»: собрать всех 5 спутников", "color": Color("ff7fb5")},
	{"id": "gilded_treasurer", "name": "Златой казначей", "desc": "Золотой монокль с цепочкой, цепь с большой монетой на груди и парящие монеты. Тысяча Я-коинов за один забег.", "ending": "", "achievement": "gold_1000", "unlock": "Достижение «Казначей»: накопить 1000 Я-коинов за забег", "color": Color("f0c040")},
	# Облики Эйры (второй герой кооператива). Кадры: res://assets/hero/eira/<id>/eira_<anim>_<n>.png.
	{"id": "eira_default", "hero": "eira", "name": "Эйра, рыцарь двух фонарей", "desc": "Исходный облик Эйры: серебро доспехов, синий плащ с золотыми лилиями и холодный фонарь, что светит ровно, как лунный камень.", "ending": "", "unlock": "Открыт с самого начала", "color": Color("6aa8e8")},
	{"id": "eira_dawn", "hero": "eira", "name": "Эйра рассвета", "desc": "Плащ цвета утреннего золота и тёплый свет в фонаре. Так выглядит заря над Замком Тысячелетия.", "ending": "", "achievement": "coop_win", "unlock": "Достижение «Два фонаря»: дойти до финала кооператива", "color": Color("f0cf6a")},
	{"id": "eira_frost", "hero": "eira", "name": "Эйра морозной ночи", "desc": "Ледяная бирюза плаща и белое пламя фонаря. Холод, который не пугает, пока рядом друг.", "ending": "", "achievement": "coop_tower", "unlock": "Достижение «Башня двоих»: дойти до 25 этажа в кооперативе", "color": Color("7fd6c2")},
	{"id": "eira_ember", "hero": "eira", "name": "Эйра углей", "desc": "Багряный плащ и огонь в фонаре. Для тех, кто выстоял в самом жарком бою.", "ending": "", "achievement": "coop_boss", "unlock": "Достижение «Падение хозяина»: победить босса в кооперативе", "color": Color("e8803a")},
	{"id": "eira_rose", "hero": "eira", "name": "Эйра роз", "desc": "Розовый плащ и тёплый свет заботы. Знак тех, кто не оставил павшего напарника.", "ending": "", "achievement": "coop_revive", "unlock": "Достижение «Рука помощи»: воскресить напарника у костра", "color": Color("ff8fb8")},
	{"id": "eira_shadow", "hero": "eira", "name": "Эйра чёрной лилии", "desc": "Тёмный фиолетовый плащ и тихий свет. Облик того, кто уверенно играет в кости с судьбой.", "ending": "", "achievement": "coop_dice", "unlock": "Достижение «Двойной бросок»: удачно пройти кубиковое кооп-событие", "color": Color("a47ad9")},
]
## Какие облики открывает каждая концовка («истинная» дарит и рассвет).
const ENDING_UNLOCKS := {
	"coop": ["dawn_guardian"],
	"good": ["dawn_guardian"],
	"true": ["dawn_guardian"],
	"neutral": ["frost_wanderer"],
	"bad": ["wayfarer"],
	"dark": ["shadow_queen"],
}
const ANIMS := {
	"idle": {"count": 4, "fps": 4.0, "loop": true},
	"walk": {"count": 4, "fps": 8.0, "loop": true},
	"attack": {"count": 4, "fps": 14.0, "loop": false},
	"hurt": {"count": 2, "fps": 8.0, "loop": false},
	"guard": {"count": 2, "fps": 3.0, "loop": true},
}

var _layer: Control = null
var _frames_cache: Dictionary = {}

## Облик принадлежит Эйре (иначе — Руни).
static func is_eira(skin_id: String) -> bool:
	return skin_id.begins_with("eira_")

## Путь к кадру облика (Руни: assets/hero/skins/<id>/runi_*, Эйра: assets/hero/eira/<id>/eira_*).
static func frame_path(skin_id: String, anim_name: String, i: int) -> String:
	if is_eira(skin_id):
		return "res://assets/hero/eira/%s/eira_%s_%d.png" % [skin_id, anim_name, i]
	return "res://assets/hero/skins/%s/runi_%s_%d.png" % [skin_id, anim_name, i]

## Герой, которым играет локальный игрок (по выбранному в кооп-лобби), — "runi" или "eira".
func my_hero() -> String:
	return NetSession.my_hero() if NetSession.coop_active() else "runi"

## Облики, доступные выбранному герою.
func skins_for(hero: String) -> Array:
	var out: Array = []
	for sd in SKINS:
		if str(sd.get("hero", "runi")) == hero:
			out.append(sd)
	return out

func skin_def(skin_id: String) -> Dictionary:
	for s in SKINS:
		if str(s["id"]) == skin_id:
			return s
	return SKINS[0]

const COOP_RUNI := {
	"coop_win": "dawn_guardian", "coop_tower": "frost_wanderer",
	"coop_boss": "ember_slayer", "coop_revive": "rose_brotherhood", "coop_dice": "shadow_queen"
}

func unlocked() -> Array:
	var raw: Variant = _game.meta.get("runi_skins", [])
	var out: Array = ["default", "eira_default"]
	var done: Variant = _game.meta.get("achievements", [])
	if done is Array:
		for key in COOP_RUNI:
			if done.has(key): out.append(COOP_RUNI[key])
	if raw is Array:
		for v in raw:
			if not out.has(str(v)) and _known(str(v)):
				out.append(str(v))
	return out

func _known(skin_id: String) -> bool:
	for s in SKINS:
		if str(s["id"]) == skin_id:
			return true
	return false

func current() -> String:
	# Эйра хранит свой выбранный облик отдельно от Руни.
	if my_hero() == "eira":
		var esel := str(_game.meta.get("eira_skin", "eira_default"))
		return esel if (unlocked().has(esel) and is_eira(esel)) else "eira_default"
	var sel := str(_game.meta.get("runi_skin", "default"))
	return sel if (unlocked().has(sel) and not is_eira(sel)) else "default"

func is_unlocked(skin_id: String) -> bool:
	return unlocked().has(skin_id)

## Вызывается при любой концовке. Возвращает список НОВЫХ обликов (для уведомления).
func on_ending(ending: String) -> Array:
	var fresh: Array = []
	var have: Array = unlocked()
	for sid in ENDING_UNLOCKS.get(ending, []):
		if not have.has(str(sid)):
			have.append(str(sid))
			fresh.append(str(sid))
	if not fresh.is_empty():
		var store: Array = []
		for sid2 in have:
			if str(sid2) != "default" and str(sid2) != "eira_default":
				store.append(str(sid2))
		_game.meta["runi_skins"] = store
		_game.meta["runi_skin_new"] = fresh
		_game.save_meta()
	return fresh

## V86: достижение может открывать облик. Вызывается из unlock_achievement().
func on_achievement(achievement_id: String) -> void:
	if COOP_RUNI.has(achievement_id):
		var bonus: String = COOP_RUNI[achievement_id]
		var saved: Variant = _game.meta.get("runi_skins", [])
		if not (saved is Array): saved = []
		if not saved.has(bonus):
			saved.append(bonus)
			_game.meta["runi_skins"] = saved
			var news: Variant = _game.meta.get("runi_skin_new", [])
			if not (news is Array): news = []
			if not news.has(bonus): news.append(bonus)
			_game.meta["runi_skin_new"] = news
			_game.save_meta()
	for sd in SKINS:
		if str(sd.get("achievement", "")) != achievement_id:
			continue
		var sid := str(sd["id"])
		if is_unlocked(sid):
			return
		var store: Array = []
		var raw: Variant = _game.meta.get("runi_skins", [])
		if raw is Array:
			for v in raw:
				store.append(str(v))
		store.append(sid)
		_game.meta["runi_skins"] = store
		var fresh: Array = _game.meta.get("runi_skin_new", []) if _game.meta.get("runi_skin_new", []) is Array else []
		fresh.append(sid)
		_game.meta["runi_skin_new"] = fresh
		_game.save_meta()
		var notices = _game._architecture_modules.get("ui_notices")
		if notices != null and notices.has_method("show_banner"):
			notices.show_banner("Новый облик %s: %s — загляните в гардероб" % ["Эйры" if is_eira(sid) else "Руни", str(sd["name"])])
		return

func select(skin_id: String) -> void:
	if not is_unlocked(skin_id):
		return
	if is_eira(skin_id):
		_game.meta["eira_skin"] = skin_id
	else:
		_game.meta["runi_skin"] = skin_id
	_game.save_meta()
	_apply_to_live_sprites()

## SpriteFrames для выбранного облика или null (тогда игра строит исходные кадры V68).
func sprite_frames_for(skin_id: String) -> SpriteFrames:
	if skin_id == "" or skin_id == "default":
		return null
	if _frames_cache.has(skin_id):
		return _frames_cache[skin_id]
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for anim_name in ANIMS.keys():
		var def: Dictionary = ANIMS[anim_name]
		frames.add_animation(str(anim_name))
		frames.set_animation_speed(str(anim_name), 1.67 if is_eira(skin_id) and anim_name == "idle" else float(def["fps"]))
		frames.set_animation_loop(str(anim_name), bool(def["loop"]))
		for i in int(def["count"]):
			var tex = _game._load_pixel_png(frame_path(skin_id, str(anim_name), i))
			if tex == null:
				return null
			frames.add_frame(str(anim_name), tex)
	_frames_cache[skin_id] = frames
	return frames

func preview_texture(skin_id: String) -> Texture2D:
	if skin_id == "default":
		return _game._load_pixel_png("res://assets/hero/v68/runi_idle_0.png")
	return _game._load_pixel_png(frame_path(skin_id, "idle", 0))

## Выбранный облик конкретного героя (для гардероба, где кооп ещё не идёт).
func current_for(hero: String) -> String:
	if hero == "eira":
		var esel := str(_game.meta.get("eira_skin", "eira_default"))
		return esel if (unlocked().has(esel) and is_eira(esel)) else "eira_default"
	var sel := str(_game.meta.get("runi_skin", "default"))
	return sel if (unlocked().has(sel) and not is_eira(sel)) else "default"

func _apply_to_live_sprites() -> void:
	var spr = _game.get("runi_battle_sprite")
	if spr != null and is_instance_valid(spr):
		var anim: String = str(spr.animation)
		spr.sprite_frames = _game._build_runi_pixel_sprite_frames()
		if spr.sprite_frames != null and spr.sprite_frames.has_animation(anim):
			spr.play(anim)
		RuniFx.attach(spr, current())

# ---------------------------------------------------------------- окно «Гардероб Руни»

## Подпись с автоподбором размера шрифта: текст переносится по словам и всегда помещается в рамку.
func _fit_label(text: String, pos: Vector2, box: Vector2, max_font: int, min_font: int, colour: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = box
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color("070510"))
	l.add_theme_constant_override("outline_size", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = ThemeDB.fallback_font
	var fs := max_font
	while fs > min_font:
		var sz: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.x, fs)
		if sz.y <= box.y:
			break
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)
	return l


func show_wardrobe(hero: String = "") -> void:
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	if hero == "":
		hero = str(_game.meta.get("coop_hero", "runi"))
	if hero != "eira":
		hero = "runi"
	var list: Array = skins_for(hero)
	var Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
	var vw := float(_game.VW)
	var vh := float(_game.VH)
	var layer := Control.new()
	layer.name = "RuniWardrobe"
	layer.size = Vector2(vw, vh)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.z_index = 200
	layer.z_as_relative = false
	_game.add_child(layer)
	_layer = layer
	_game.settings_panel = layer
	layer.set_meta("escape_closable", true)
	layer.set_meta("escape_action", Callable(self, "close_wardrobe"))
	layer.tree_exiting.connect(func() -> void:
		if _game.settings_panel == layer:
			_game.settings_panel = null)
	var shade := ColorRect.new()
	shade.size = layer.size
	shade.color = Color(0.01, 0.0, 0.03, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	var pw := 1500.0
	var ph := 860.0
	var win: Panel = Kit.make_window(layer, Vector2((vw - pw) * 0.5, (vh - ph) * 0.5), Vector2(pw, ph), "violet")
	Kit.ribbon(win, "ГАРДЕРОБ ЭЙРЫ" if hero == "eira" else "ГАРДЕРОБ РУНИ", pw * 0.5, -19.0, 360.0, Kit.GOLD_LIGHT, 18)
	var have: Array = unlocked()
	var sel: String = current_for(hero)
	var open_n := 0
	for sd0 in list:
		if have.has(str(sd0["id"])):
			open_n += 1
	# Переключатель героя: Руни / Эйра (Эйра играется в кооперативе).
	var other: String = "runi" if hero == "eira" else "eira"
	var sw := Button.new()
	sw.text = "← РУНИ" if hero == "eira" else "ЭЙРА →"
	sw.position = Vector2(pw - 250.0, 24.0)
	sw.size = Vector2(200.0, 40.0)
	sw.add_theme_font_size_override("font_size", 16)
	sw.focus_mode = Control.FOCUS_NONE
	_game._style_clean_gothic_button(sw, Color("6aa8e8") if other == "eira" else Color("b79bff"))
	sw.pressed.connect(func() -> void:
		_game.play_sfx(_game.sfx_card)
		show_wardrobe(other))
	win.add_child(sw)
	win.add_child(_fit_label("Облики открываются за концовки и достижения. Открыто: %d из %d  ·  листайте колесом мыши или стрелками" % [open_n, list.size()], Vector2(40, 34), Vector2(pw - 340.0, 30), 18, 13, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var fresh: Array = _game.meta.get("runi_skin_new", []) if _game.meta.get("runi_skin_new", []) is Array else []
	var card_w := 262.0
	var gap := 22.0
	var total := float(list.size()) * card_w + float(list.size() - 1) * gap
	var x0 := 14.0
	# Облик выбран один раз — он остаётся в meta и подхватывается каждым новым забегом.
	var hscroll := ScrollContainer.new()
	hscroll.name = "WardrobeScroll"
	hscroll.position = Vector2(30.0, 74.0)
	hscroll.size = Vector2(pw - 60.0, 660.0)
	hscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	win.add_child(hscroll)
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(maxf(pw - 60.0, total + 28.0), 650.0)
	hscroll.add_child(strip)
	for i in list.size():
		var sd: Dictionary = list[i]
		var sid := str(sd["id"])
		var open := have.has(sid)
		var col: Color = sd["color"]
		var card := Panel.new()
		card.position = Vector2(x0 + float(i) * (card_w + gap), 14.0)
		card.size = Vector2(card_w, 640.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.03, 0.08, 0.96)
		sb.border_color = col if sid == sel else Color(col.r, col.g, col.b, 0.45 if open else 0.18)
		sb.set_border_width_all(4 if sid == sel else 2)
		sb.set_corner_radius_all(10)
		sb.shadow_color = Color(col.r, col.g, col.b, 0.45 if sid == sel else 0.0)
		sb.shadow_size = 18
		card.add_theme_stylebox_override("panel", sb)
		strip.add_child(card)
		# Портрет облика (тёмный силуэт, если закрыт).
		var pic := TextureRect.new()
		pic.position = Vector2(-70.0, 14.0)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.size = Vector2(card_w + 140.0, 340.0)
		pic.texture = preview_texture(sid)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not open:
			pic.modulate = Color(0.05, 0.03, 0.08, 0.95)
		card.clip_contents = true
		card.add_child(pic)
		if open and sid == sel:
			var bob: Tween = pic.create_tween().set_loops()
			bob.tween_property(pic, "position:y", 8.0, 1.2).set_trans(Tween.TRANS_SINE)
			bob.tween_property(pic, "position:y", 14.0, 1.2).set_trans(Tween.TRANS_SINE)
		# Тексты подгоняются под отведённое место: длинные названия и описания уменьшают шрифт, но не вылезают за карточку.
		card.add_child(_fit_label(str(sd["name"]) if open else "???", Vector2(12, 352), Vector2(card_w - 24.0, 56), 20, 14, col if open else Color(0.6, 0.55, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
		card.add_child(_fit_label(str(sd["desc"]) if open else "Облик скрыт во тьме.", Vector2(16, 412), Vector2(card_w - 32.0, 112), 15, 11, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		var cond_text: String = ("✦ " + str(sd["unlock"])) if open else ("Как открыть: " + str(sd["unlock"]))
		if not open:
			var alt: Variant = COOP_RUNI.find_key(sid)
			if alt != null: cond_text += " или «%s»" % _game.ACHIEVEMENTS[alt]["name"]
		card.add_child(_fit_label(cond_text, Vector2(14, 526), Vector2(card_w - 28.0, 52), 14, 10, Color(0.78, 0.72, 0.88) if open else Color(0.7, 0.62, 0.82), HORIZONTAL_ALIGNMENT_CENTER))
		if fresh.has(sid):
			var nb: Label = Kit.label("НОВЫЙ!", Vector2(card_w - 92.0, 10), Vector2(80, 24), 14, Color("7dff9a"), HORIZONTAL_ALIGNMENT_CENTER, false)
			card.add_child(nb)
			var nt: Tween = nb.create_tween().set_loops()
			nt.tween_property(nb, "modulate:a", 0.35, 0.5)
			nt.tween_property(nb, "modulate:a", 1.0, 0.5)
		var btn := Button.new()
		btn.position = Vector2(20.0, 584.0)
		btn.size = Vector2(card_w - 40.0, 44.0)
		btn.add_theme_font_size_override("font_size", 16)
		btn.focus_mode = Control.FOCUS_NONE
		if not open:
			btn.text = "ЗАКРЫТ"
			btn.disabled = true
		elif sid == sel:
			btn.text = "ВЫБРАН"
			btn.disabled = true
		else:
			btn.text = "НАДЕТЬ"
		_game._style_clean_gothic_button(btn, col)
		var sid_c := sid
		btn.pressed.connect(func() -> void:
			select(sid_c)
			_game.play_sfx(_game.sfx_card)
			show_wardrobe(hero))
		card.add_child(btn)
	# Метапрогрессия: сводка концовок и прогресса наследия.
	var endings: Array = _game.meta.get("endings_seen", []) if _game.meta.get("endings_seen", []) is Array else []
	var names := {"good": "Хорошая", "neutral": "Нейтральная", "bad": "Плохая", "true": "Истинная", "dark": "Тёмная"}
	var parts: Array[String] = []
	for k in ["good", "true", "neutral", "bad", "dark"]:
		parts.append(("✦ " if endings.has(k) else "· ") + str(names[k]))
	win.add_child(Kit.label("Концовки:  " + "    ".join(parts), Vector2(40, 744), Vector2(pw - 80.0, 28), 16, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var close := Button.new()
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(pw * 0.5 - 140.0, ph - 70.0)
	close.size = Vector2(280.0, 50.0)
	close.add_theme_font_size_override("font_size", 18)
	close.focus_mode = Control.FOCUS_NONE
	_game._style_clean_gothic_button(close, Color("bd6878"))
	close.pressed.connect(close_wardrobe)
	win.add_child(close)
	if not fresh.is_empty():
		_game.meta["runi_skin_new"] = []
		_game.save_meta()

func close_wardrobe() -> void:
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
