extends "res://scripts/core/game_module_base.gd"

## V85: подсказки интерфейса, которые живут поверх любых экранов.
## 1) Зелёный бейдж с цифрой на кнопках «Журнал» (бой) и «Разделы»/«Квесты» (карта):
##    показывает, сколько поручений выполнено и ждут награды. Мигает, пока награду не забрали.
## 2) Баннер «Поручение выполнено» — всплывает сверху на 3,5 с, когда квест закрылся.
## Обновление — раз в 0,4 с из GameFlow._process (дёшево: только подсчёт словаря и пара узлов).

const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
const BADGE_NAME := "QuestReadyBadge"
const GREEN := Color("49d17a")
const GREEN_DARK := Color("0f3a1f")

var _acc: float = 0.0
var _last_count: int = -1
var _banner_queue: Array = []
var _banner_busy: bool = false

## Сколько поручений выполнено, но награда не забрана.
func ready_count() -> int:
	var n: int = 0
	var board_mod = _game._architecture_modules.get("quest_board")
	for key in _game.active_quests.keys():
		var qid: String = str(key)
		var st = _game.active_quests[key]
		if not (st is Dictionary) or not bool(st.get("done", false)) or bool(st.get("claimed", false)):
			continue
		# Считаем только поручения, которые журнал действительно умеет показать и выдать.
		var known: bool = _game.NPC_QUESTS.has(qid.substr(3)) if qid.begins_with("cq_") else (board_mod != null and not board_mod.find_def(qid).is_empty())
		if known:
			n += 1
	return n

func tick(delta: float) -> void:
	_acc += delta
	if _acc < 0.4:
		_pulse_existing()
		return
	_acc = 0.0
	var n: int = ready_count()
	for host in _hosts():
		_apply_badge(host, n)
	_last_count = n
	_pulse_existing()

## Кнопки, к которым крепится бейдж.
func _hosts() -> Array:
	var out: Array = []
	var qb = _game.quest_btn
	if qb != null and is_instance_valid(qb) and qb.is_inside_tree():
		out.append(qb)
	var toggle = _game.get("_map_quick_menu_toggle")
	if toggle != null and is_instance_valid(toggle) and toggle.is_inside_tree():
		out.append(toggle)
	var popup = _game.get("_map_quick_menu_panel")
	if popup != null and is_instance_valid(popup) and popup.is_inside_tree():
		var qrow: Control = popup.get_node_or_null("V40_20_Menu_Квесты") as Control
		if qrow != null:
			out.append(qrow)
	return out

func _apply_badge(host: Control, n: int) -> void:
	var badge: Panel = host.get_node_or_null(BADGE_NAME) as Panel
	if n <= 0:
		if badge != null:
			badge.queue_free()
		return
	if badge == null:
		badge = Panel.new()
		badge.name = BADGE_NAME
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size = Vector2(28, 28)
		badge.pivot_offset = Vector2(14, 14)
		badge.z_index = 5
		var sb := StyleBoxFlat.new()
		sb.bg_color = GREEN
		sb.border_color = GREEN_DARK
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(GREEN.r, GREEN.g, GREEN.b, 0.65)
		sb.shadow_size = 8
		badge.add_theme_stylebox_override("panel", sb)
		var lbl := Label.new()
		lbl.name = "Num"
		lbl.size = badge.size
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.add_theme_color_override("font_outline_color", GREEN_DARK)
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(lbl)
		host.add_child(badge)
		# Появление: «хлопок».
		badge.scale = Vector2(0.2, 0.2)
		badge.create_tween().tween_property(badge, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	badge.position = Vector2(host.size.x - 20.0, -8.0)
	var num: Label = badge.get_node_or_null("Num") as Label
	if num != null:
		var txt: String = str(n) if n < 10 else "9+"
		if num.text != txt:
			num.text = txt
			badge.scale = Vector2(1.35, 1.35)
			badge.create_tween().tween_property(badge, "scale", Vector2.ONE, 0.22)
	host.tooltip_text = _strip_ready_line(host.tooltip_text) + "\nГотово к награде: %d" % n

func _strip_ready_line(t: String) -> String:
	var i: int = t.find("\nГотово к награде:")
	return t if i < 0 else t.substr(0, i)

## Мягкое зелёное мигание бейджа и самой кнопки.
func _pulse_existing() -> void:
	var k: float = 0.5 + 0.5 * sin(float(_game.t) * 5.0)
	for host in _hosts():
		var badge: Panel = host.get_node_or_null(BADGE_NAME) as Panel
		if badge != null:
			badge.modulate = Color(1.0, 1.0, 1.0, 0.75 + 0.25 * k)
			host.self_modulate = Color(1.0 - 0.18 * k, 1.0 + 0.10 * k, 1.0 - 0.18 * k, 1.0)
		else:
			host.self_modulate = Color.WHITE

## Баннер сверху экрана. Очередь — чтобы два квеста подряд не перекрыли друг друга.
func quest_done_banner(quest_name: String) -> void:
	_banner_queue.append({"title": "✔  ПОРУЧЕНИЕ ВЫПОЛНЕНО", "text": "«%s» — награда ждёт во вкладке «Квесты» (Q)" % quest_name})
	if not _banner_busy:
		_next_banner()

## V85: общий баннер (например, «открыт новый облик Руни»).
func show_banner(text: String, title: String = "✦  НОВОЕ ОТКРЫТИЕ") -> void:
	_banner_queue.append({"title": title, "text": text})
	if not _banner_busy:
		_next_banner()

func _next_banner() -> void:
	if _banner_queue.is_empty():
		_banner_busy = false
		return
	_banner_busy = true
	var entry: Variant = _banner_queue.pop_front()
	var b_title: String = str(entry.get("title", "")) if entry is Dictionary else "✔  ПОРУЧЕНИЕ ВЫПОЛНЕНО"
	var b_text: String = str(entry.get("text", "")) if entry is Dictionary else str(entry)
	var w: float = 620.0
	var h: float = 86.0
	var root := Panel.new()
	root.name = "QuestDoneBanner"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(w, h)
	root.position = Vector2((float(_game.VW) - w) * 0.5, -h - 10.0)
	root.z_index = 950
	root.z_as_relative = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.10, 0.06, 0.96)
	sb.border_color = GREEN
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(GREEN.r, GREEN.g, GREEN.b, 0.45)
	sb.shadow_size = 16
	root.add_theme_stylebox_override("panel", sb)
	_game.add_child(root)
	root.add_child(Kit.label(b_title, Vector2(0, 10), Vector2(w, 30), 22, Color("9af0b8"), HORIZONTAL_ALIGNMENT_CENTER, false))
	root.add_child(Kit.label(b_text, Vector2(16, 46), Vector2(w - 32.0, 28), 16, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var tw: Tween = root.create_tween()
	tw.tween_property(root, "position:y", 18.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.2)
	tw.tween_property(root, "position:y", -h - 10.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.finished.connect(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
		_next_banner())
	if _game.has_method("play_sfx") and _game.get("sfx_chest") != null:
		_game.play_sfx(_game.sfx_chest)
