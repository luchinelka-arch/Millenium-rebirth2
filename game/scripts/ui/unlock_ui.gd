extends "res://scripts/core/game_module_base.gd"

## Окно «ОТКРЫТО НОВОЕ»: показывает очередь разблокировок Зала (hall.pop_unlocks()) по одной.
## Карточка: затемнение, вспышка, вращающиеся лучи, пульсирующее свечение, вылет искр.
## Закрытие: кнопка «ДАЛЕЕ», клик по фону, Enter или Space. Дизайн-холст 1920x1080, масштаб k = min(vp.x/1920, vp.y/1080), центровка.

const GOLD := Color("f0cf8e")
const TEXT := Color("e8dcc4")
const DESIGN := Vector2(1920.0, 1080.0)
const CENTER := Vector2(960.0, 540.0)
const CARD_SIZE := Vector2(640.0, 760.0)
const CARD_POS := Vector2(640.0, 160.0)
const MAX_SHOWN := 6
const SPARK_COUNT := 24
const RAY_COUNT := 12
const DEFAULT_COLOR := "f2c53d"
const TYPE_LABELS := {
	"relic": "Реликвия",
	"relics": "Реликвии",
	"card": "Карта",
	"cards": "Карты",
	"archetype": "Архетип",
	"heritage": "Наследие",
	"rarity": "Раса",
	"vows": "Обет",
	"echo": "Эхо предков",
	"trial": "Испытание",
	"feat": "Свершение",
}

signal _card_closed

var _overlay: Control = null
var _button: Button = null
var _breath: Tween = null
var _busy: bool = false
var _closing: bool = false
var _remaining: int = 0
var _skip_all: bool = false     # игрок нажал «ПРОПУСТИТЬ ВСЕ»: остаток очереди не показываем
var _emitted: bool = false      # сигнал закрытия текущей карточки уже отправлен
const ARCH_PICS := {"dice": "a_dice", "gold": "a_gold", "ice": "a_ice", "blood": "a_blood", "burn": "a_burn", "curse": "a_curse", "discard": "a_disc"}

func _ornate() -> Variant:
	return _game._architecture_modules["ornate"]

func _hall() -> Variant:
	return _game._architecture_modules.get("hall")

func is_open() -> bool:
	return _overlay != null and is_instance_valid(_overlay)

# ------------------------------------------------------------------ очередь

func show_pending() -> void:
	if _busy:
		return
	var hall: Variant = _hall()
	if hall == null or not hall.has_method("pop_unlocks"):
		return
	var items: Array = hall.pop_unlocks()
	if items.is_empty():
		return
	_busy = true
	_skip_all = false
	var queue: Array = _split_queue(items)
	for i in queue.size():
		if _skip_all:
			break
		_remaining = queue.size() - i - 1
		await show_one(queue[i])
	_remaining = 0
	_skip_all = false
	_busy = false

func _split_queue(items: Array) -> Array:
	if items.size() <= MAX_SHOWN:
		return items.duplicate()
	var out: Array = []
	var names: PackedStringArray = PackedStringArray()
	for i in items.size():
		if i < 5:
			out.append(items[i])
		else:
			names.append(str(items[i].get("title", "")))
	var desc: String = ", ".join(names)
	if desc.length() > 160:
		desc = desc.substr(0, 157) + "..."
	out.append({
		"kind": "echo",
		"title": "и ещё %d открытий" % (items.size() - 5),
		"sub": "Всё сразу",
		"desc": desc,
		"color": DEFAULT_COLOR,
		"icon": "",
	})
	return out

# ------------------------------------------------------------------ одна карточка

func show_one(item: Dictionary) -> void:
	if is_open():
		await _card_closed
	_closing = false
	var col: Color = _item_color(item)
	var vp_size: Vector2 = _game.get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(_game.VW, _game.VH)

	var ov := ColorRect.new()
	ov.name = "UnlockOverlay"
	ov.color = Color(0.010, 0.006, 0.025, 0.82)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.focus_mode = Control.FOCUS_ALL
	ov.z_index = 2000
	ov.z_as_relative = false
	ov.size = vp_size
	ov.modulate.a = 0.0
	ov.gui_input.connect(_on_overlay_input)
	_game.add_child(ov)
	_overlay = ov
	_emitted = false
	# Страховка от софт-лока: если оверлей убрали снаружи (смена сцены, старт забега, перезапуск),
	# очередь всё равно продолжится, а не повиснет навсегда.
	ov.tree_exited.connect(_on_overlay_gone.bind(ov))

	var k: float = minf(vp_size.x / DESIGN.x, vp_size.y / DESIGN.y)
	var stage := Control.new()
	stage.name = "UnlockStage"
	stage.size = DESIGN
	stage.scale = Vector2(k, k)
	stage.position = (vp_size - DESIGN * k) * 0.5
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(stage)

	_add_rays(stage, col)
	_add_glow(stage, col)
	var sparks := _add_sparks(stage, col)

	var ui: Variant = _ornate()
	var card: Panel = ui.make_panel(Rect2(CARD_POS, CARD_SIZE), col, Color(0.025, 0.018, 0.05, 0.96))
	card.name = "UnlockCard"
	card.pivot_offset = CARD_SIZE * 0.5
	card.scale = Vector2(0.6, 0.6)
	card.rotation = deg_to_rad(-4.0)
	stage.add_child(card)
	_build_card(card, item, col, _remaining)

	var flash := ColorRect.new()
	flash.name = "UnlockFlash"
	flash.color = Color(1.0, 1.0, 1.0, 0.8)
	flash.size = vp_size
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(flash)
	var flash_tw: Tween = flash.create_tween()
	flash_tw.tween_property(flash, "color:a", 0.0, 0.35)
	flash_tw.finished.connect(flash.queue_free)

	var fade: Tween = ov.create_tween()
	fade.tween_property(ov, "modulate:a", 1.0, 0.3)

	var appear: Tween = card.create_tween().set_parallel(true)
	appear.tween_property(card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	appear.tween_property(card, "rotation", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	appear.finished.connect(_start_breath.bind(card))

	var spark_tw: Tween = sparks.create_tween().set_parallel(true)
	for sp in sparks.get_children():
		var dir: Vector2 = Vector2.from_angle(randf() * TAU)
		spark_tw.tween_property(sp, "position", dir * randf_range(220.0, 620.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		spark_tw.tween_property(sp, "modulate:a", 0.0, 0.9)

	if _game.sfx_victory != null:
		_game.play_sfx(_game.sfx_victory, -6.0)
	if _button != null and is_instance_valid(_button):
		_button.grab_focus()
	if not _emitted:
		await _card_closed

func _add_rays(stage: Control, col: Color) -> void:
	var rays := Control.new()
	rays.name = "UnlockRays"
	rays.position = CENTER
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(rays)
	for i in RAY_COUNT:
		var a: float = TAU * float(i) / float(RAY_COUNT)
		var ray := Polygon2D.new()
		ray.polygon = PackedVector2Array([
			Vector2.ZERO,
			Vector2.from_angle(a - 0.1) * 1500.0,
			Vector2.from_angle(a + 0.1) * 1500.0,
		])
		ray.color = Color(col.r, col.g, col.b, 0.25)
		rays.add_child(ray)
	var spin: Tween = rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 30.0).from(0.0)

func _add_glow(stage: Control, col: Color) -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.9), Color(col.r, col.g, col.b, 0.0)])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 900
	gtex.height = 900
	var glow := TextureRect.new()
	glow.name = "UnlockGlow"
	glow.texture = gtex
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.size = Vector2(900.0, 900.0)
	glow.position = CENTER - Vector2(450.0, 450.0)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(glow)
	var pulse: Tween = glow.create_tween().set_loops()
	pulse.tween_property(glow, "modulate:a", 0.45, 1.2).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)

func _add_sparks(stage: Control, col: Color) -> Control:
	var sparks := Control.new()
	sparks.name = "UnlockSparks"
	sparks.position = CENTER
	sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(sparks)
	for i in SPARK_COUNT:
		sparks.add_child(_diamond(Vector2.ZERO, randf_range(4.0, 9.0), col))
	return sparks

func _start_breath(card: Control) -> void:
	if not is_open() or not is_instance_valid(card):
		return
	_breath = card.create_tween().set_loops()
	_breath.tween_property(card, "scale", Vector2(1.02, 1.02), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_breath.tween_property(card, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _build_card(card: Panel, item: Dictionary, col: Color, remaining: int) -> void:
	var ui: Variant = _ornate()
	var kind: String = str(item.get("kind", ""))
	var title: String = str(item.get("title", ""))
	var icon_name: String = str(item.get("icon", ""))

	var frame := Panel.new()
	frame.position = Vector2(12.0, 12.0)
	frame.size = CARD_SIZE - Vector2(24.0, 24.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fst := StyleBoxFlat.new()
	fst.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	fst.border_color = col
	fst.set_border_width_all(3)
	fst.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", fst)
	card.add_child(frame)

	card.add_child(ui.make_title(_spaced("ОТКРЫТО НОВОЕ"), 22, GOLD, Rect2(0.0, 30.0, 640.0, 32.0)))
	ui.add_rule(card, Vector2(320.0, 80.0), 420.0, GOLD)

	var ring := Panel.new()
	ring.position = Vector2(220.0, 106.0)
	ring.size = Vector2(200.0, 200.0)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.02, 0.012, 0.05, 0.9)
	rst.border_color = col
	rst.set_border_width_all(3)
	rst.set_corner_radius_all(100)
	rst.shadow_color = Color(col.r, col.g, col.b, 0.5)
	rst.shadow_size = 14
	ring.add_theme_stylebox_override("panel", rst)
	card.add_child(ring)

	var tex: Texture2D = _icon_texture(kind, icon_name, title, col, str(item.get("pic", "")))
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.position = Vector2(238.0, 124.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.size = Vector2(164.0, 164.0)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon)

	var type_text: String = str(TYPE_LABELS.get(kind, str(item.get("sub", ""))))
	card.add_child(ui.make_title(type_text, 24, col, Rect2(20.0, 316.0, 600.0, 30.0)))
	var title_size: int = 40 if title.length() <= 22 else 32
	card.add_child(ui.make_title(title, title_size, TEXT, Rect2(20.0, 352.0, 600.0, 60.0)))
	ui.add_rule(card, Vector2(320.0, 436.0), 360.0, col)
	card.add_child(ui.make_text(str(item.get("desc", "")), 22, TEXT, Rect2(60.0, 460.0, 520.0, 190.0), HORIZONTAL_ALIGNMENT_CENTER, true))

	var btn_text: String = "ДАЛЕЕ" if remaining <= 0 else "ДАЛЕЕ (осталось %d)" % remaining
	if remaining > 0:
		_button = ui.make_button(btn_text, Rect2(40.0, 668.0, 330.0, 62.0), col, 24)
		var skip_btn: Button = ui.make_button("ПРОПУСТИТЬ ВСЕ", Rect2(390.0, 668.0, 210.0, 62.0), Color("8a7fa8"), 20)
		skip_btn.pressed.connect(_skip_everything)
		skip_btn.gui_input.connect(_on_button_key)
		card.add_child(skip_btn)
	else:
		_button = ui.make_button(btn_text, Rect2(130.0, 668.0, 380.0, 62.0), col, 26)
	_button.pressed.connect(_close)
	_button.gui_input.connect(_on_button_key)
	card.add_child(_button)

# ------------------------------------------------------------------ закрытие и ввод

func _skip_everything() -> void:
	_skip_all = true
	_close()

func _close() -> void:
	if not is_open() or _closing:
		return
	_closing = true
	if _breath != null and _breath.is_valid():
		_breath.kill()
	_breath = null
	var ov: Control = _overlay
	var fade: Tween = ov.create_tween()
	fade.tween_property(ov, "modulate:a", 0.0, 0.2)
	# Не ждём окончания твина вечно: оверлей мог исчезнуть, пока шла анимация.
	var guard: SceneTreeTimer = _game.get_tree().create_timer(0.5)
	guard.timeout.connect(_finish_close.bind(ov))
	fade.finished.connect(_finish_close.bind(ov))

func _finish_close(ov: Control) -> void:
	if _overlay != null and _overlay != ov:
		return
	_overlay = null
	_button = null
	if is_instance_valid(ov):
		ov.queue_free()
	_closing = false
	_emit_closed()

func _on_overlay_gone(ov: Control) -> void:
	if _overlay == ov:
		_overlay = null
		_button = null
		_closing = false
		_skip_all = true  # сцена сменилась — остаток очереди не навязываем
	_emit_closed()

func _emit_closed() -> void:
	if _emitted:
		return
	_emitted = true
	_card_closed.emit()

func _on_button_key(event: InputEvent) -> void:
	var kv := event as InputEventKey
	if kv != null and kv.pressed and not kv.echo and kv.keycode == KEY_ESCAPE:
		_skip_everything()
		if _game != null and _game.get_viewport() != null:
			_game.get_viewport().set_input_as_handled()

func _on_overlay_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_close()
		return
	var kv := event as InputEventKey
	if kv != null and kv.pressed and not kv.echo and (kv.keycode == KEY_ENTER or kv.keycode == KEY_KP_ENTER or kv.keycode == KEY_SPACE):
		_close()
	elif kv != null and kv.pressed and not kv.echo and kv.keycode == KEY_ESCAPE:
		_skip_everything()

# ------------------------------------------------------------------ помощники

func _item_color(item: Dictionary) -> Color:
	var hex: String = str(item.get("color", "")).strip_edges().trim_prefix("#")
	if hex == "":
		hex = DEFAULT_COLOR
	return Color(hex)

func _icon_texture(kind: String, icon_name: String, title: String, col: Color, pic: String = "") -> Texture2D:
	# 1) Явно указанная картинка (узел, свершение, испытание, эхо).
	if pic != "" and ResourceLoader.exists(pic):
		var pt: Variant = load(pic)
		if pt is Texture2D:
			return pt
	var key: String = icon_name if icon_name != "" else title
	match kind:
		"relic":
			var rel: Variant = _game.RelicIconLibrary.get_relic_icon(icon_name)
			if rel is Texture2D:
				return rel
		"card":
			var info: Dictionary = _game.CARDS.get(icon_name, {})
			if not info.is_empty():
				var art: Variant = _game._card_art_texture(info, icon_name)
				if art is Texture2D:
					return art
		"archetype":
			var ap: String = _archetype_pic(title)
			if ap != "" and ResourceLoader.exists(ap):
				return load(ap) as Texture2D
		"echo":
			var ep: String = "res://assets/ui/hall_nodes/e_echo2.png"
			if ResourceLoader.exists(ep):
				return load(ep) as Texture2D
	return _game.make_game_icon_art(key, "talent", col, title)

## Название архетипа (по-русски) -> картинка из assets/ui/hall_nodes.
func _archetype_pic(title: String) -> String:
	var hall: Variant = _hall()
	if hall == null:
		return ""
	var ru: Dictionary = hall.ARCH_RU
	for k in ru.keys():
		if str(ru[k]) == title and ARCH_PICS.has(str(k)):
			return "res://assets/ui/hall_nodes/%s.png" % str(ARCH_PICS[str(k)])
	return ""

func _spaced(text_value: String) -> String:
	var out: String = ""
	for ch in text_value.split(""):
		out += "   " if ch == " " else ch + " "
	return out.strip_edges()

func _diamond(center: Vector2, r: float, col: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.7, 0.0),
		center + Vector2(0.0, r),
		center + Vector2(-r * 0.7, 0.0),
	])
	p.color = col
	return p
