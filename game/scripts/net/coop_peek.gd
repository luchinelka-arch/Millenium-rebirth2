extends Node

## Кооп: что делает напарник и что у него в сумке.
##  • карта, которую он разыграл в бою, и её цель — всплывающая плашка с миниатюрой карты;
##  • его выбор пути на карте — значок над выбранной точкой;
##  • окно «Друг»: колода, реликвии, зелья и экипировка напарника (кнопка «Друг» в углу).
## Данные уходят по сети маленькими пакетами; хозяина и гостя модуль не различает.

const MARKER_ICON := "res://assets/ui/coop_partner_marker.png"
const BTN_POS := Vector2(10.0, 92.0)

var _layer: CanvasLayer = null
var _root: Control = null
var _play_box: PanelContainer = null
var _play_title: Label = null
var _play_target: Label = null
var _play_thumb: TextureRect = null
var _play_tween: Tween = null
var _friend_btn: Button = null
var _window: Control = null
var _marker: TextureRect = null
var _marker_label: Label = null
var _partner_vote := {}            # {"kind": String, "tier": int, "idx": int} или пусто
var _snapshot := {}                # последний полученный набор данных друга
var _poll := 0.0
var _marker_t := 0.0


func _g() -> Variant:
	return NetSession._main()


func _on() -> bool:
	return NetSession.coop_active()


func _partner_name() -> String:
	var me: int = NetSession.my_id()
	for id in NetSession.players:
		if int(id) != me:
			return str(NetSession.players[id].get("name", "Напарник"))
	return "Напарник"


# ------------------------------------------------------------------ построение

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 96
	add_child(_layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)

	# плашка «напарник разыграл карту»
	_play_box = PanelContainer.new()
	_play_box.position = Vector2(10.0, 130.0)
	_play_box.custom_minimum_size = Vector2(250.0, 0.0)
	_play_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.12, 0.92)
	sb.border_color = Color("e0bd79")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_play_box.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_box.add_child(row)
	_play_thumb = TextureRect.new()
	_play_thumb.custom_minimum_size = Vector2(46.0, 46.0)
	_play_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_play_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_play_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_thumb.texture = _marker_texture()
	row.add_child(_play_thumb)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_play_title = _mk_label(15, Color("fff1c7"))
	_play_target = _mk_label(13, Color("9fd4ff"))
	col.add_child(_play_title)
	col.add_child(_play_target)
	_play_box.visible = false
	_root.add_child(_play_box)

	# значок выбора напарника на карте
	_marker = TextureRect.new()
	_marker.custom_minimum_size = Vector2(64.0, 64.0)
	_marker.size = Vector2(64.0, 64.0)
	_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_marker.texture = _marker_texture()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.visible = false
	_root.add_child(_marker)
	_marker_label = _mk_label(14, Color("ffd88a"))
	_marker_label.visible = false
	_root.add_child(_marker_label)

	# кнопка «Друг»
	_friend_btn = Button.new()
	_friend_btn.text = "ДРУГ: КОЛОДА И СУМКА"
	_friend_btn.position = BTN_POS
	_friend_btn.size = Vector2(250.0, 30.0)
	_friend_btn.focus_mode = Control.FOCUS_NONE
	_friend_btn.add_theme_font_size_override("font_size", 13)
	var nb := StyleBoxFlat.new()
	nb.bg_color = Color(0.10, 0.06, 0.20, 0.9)
	nb.border_color = Color("a984d9")
	nb.set_border_width_all(1)
	nb.set_corner_radius_all(8)
	_friend_btn.add_theme_stylebox_override("normal", nb)
	var hb: StyleBoxFlat = nb.duplicate()
	hb.bg_color = Color(0.18, 0.10, 0.32, 0.95)
	_friend_btn.add_theme_stylebox_override("hover", hb)
	_friend_btn.add_theme_stylebox_override("pressed", hb)
	_friend_btn.add_theme_color_override("font_color", Color("f0e4fa"))
	_friend_btn.pressed.connect(open_friend_window)
	_friend_btn.visible = false
	_root.add_child(_friend_btn)


func _mk_label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("050711"))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _marker_texture() -> Texture2D:
	if ResourceLoader.exists(MARKER_ICON):
		return load(MARKER_ICON) as Texture2D
	return null


# ------------------------------------------------------------------ жизненный цикл

func on_reset() -> void:
	_partner_vote = {}
	_snapshot = {}
	_hide_play()
	_close_window()


func _process(delta: float) -> void:
	_poll += delta
	_marker_t += delta
	if _marker != null and _marker.visible:
		# значок мягко «дышит», чтобы его было видно на карте
		_marker.position.y = _marker_base.y + sin(_marker_t * 3.0) * 4.0
		_marker_label.position = Vector2(_marker.position.x - 40.0, _marker.position.y + 62.0)
	if _poll < 0.25:
		return
	_poll = 0.0
	var show_btn: bool = _on() and NetSession.in_run
	if _friend_btn != null:
		_friend_btn.visible = show_btn
	if not show_btn:
		_marker.visible = false
		_marker_label.visible = false
		return
	_refresh_marker()


# ------------------------------------------------------------------ разыгранные карты

## Вызывается из play_card: моя карта и цель уходят напарнику.
func announce_card(card: String, target_name: String) -> void:
	if not _on():
		return
	rpc("_rpc_card", card, target_name)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_card(card: String, target_name: String) -> void:
	if not _on():
		return
	var g: Variant = _g()
	if g == null:
		return
	var info: Dictionary = g.card_info(card) if g.CARDS.has(card) else {}
	_play_title.text = "%s: %s" % [_partner_name(), card]
	_play_target.text = ("Цель: %s" % target_name) if target_name != "" else _describe_card(info)
	var tex: Texture2D = null
	if not info.is_empty():
		tex = g._card_art_texture(info, card)
	_play_thumb.texture = g._fit_ui_icon_texture(tex, Vector2i(46, 46)) if tex != null else _marker_texture()
	_play_box.visible = true
	_play_box.modulate = Color.WHITE
	if _play_tween != null and _play_tween.is_valid():
		_play_tween.kill()
	_play_tween = create_tween()
	_play_tween.tween_interval(3.4)
	_play_tween.tween_property(_play_box, "modulate:a", 0.0, 0.5)
	_play_tween.tween_callback(_hide_play)


func _describe_card(info: Dictionary) -> String:
	if info.has("dmg"):
		return "урон по врагам"
	if info.has("block"):
		return "защита"
	if info.has("heal"):
		return "лечение"
	return "эффект на себя"


func _hide_play() -> void:
	if _play_box != null:
		_play_box.visible = false


# ------------------------------------------------------------------ выбор пути

var _marker_base := Vector2.ZERO


## Вызывается, когда я или напарник выбрал точку на карте (см. NetSession).
func set_partner_vote(kind: String, tier: int, idx: int) -> void:
	_partner_vote = {"kind": kind, "tier": tier, "idx": idx}
	_refresh_marker()


func clear_votes() -> void:
	_partner_vote = {}
	if _marker != null:
		_marker.visible = false
		_marker_label.visible = false


func _refresh_marker() -> void:
	if _marker == null:
		return
	var g: Variant = _g()
	if _partner_vote.is_empty() or g == null or g.map_layer == null or not is_instance_valid(g.map_layer):
		_marker.visible = false
		_marker_label.visible = false
		return
	var tier: int = int(_partner_vote["tier"])
	var idx: int = int(_partner_vote["idx"])
	var pos: Vector2 = g._map_boss_pos() if tier >= 9 else g._map_node_pos(tier, idx)
	# координаты карты — в виртуальном экране 1920×1080, слой же рисуется в окне: переводим
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var k: Vector2 = Vector2(vp.x / maxf(1.0, float(g.VW)), vp.y / maxf(1.0, float(g.VH)))
	_marker_base = Vector2(pos.x * k.x - 32.0, pos.y * k.y - 118.0)
	if not _marker.visible:
		_marker.position = _marker_base
	_marker.visible = true
	_marker_label.text = "%s: %s" % [_partner_name(), g._map_kind_title(str(_partner_vote["kind"]))]
	_marker_label.visible = true


# ------------------------------------------------------------------ колода и сумка друга

## Свой набор данных (небольшой, уходит по запросу друга).
func _my_snapshot() -> Dictionary:
	var g: Variant = _g()
	if g == null:
		return {}
	var all_cards: Array = []
	for c in g.deck:
		all_cards.append(str(c))
	for c in g.hand:
		all_cards.append(str(c))
	for c in g.discard:
		all_cards.append(str(c))
	for c in g.exhaust_pile:
		all_cards.append(str(c))
	var counts: Dictionary = {}
	for c in all_cards:
		counts[c] = int(counts.get(c, 0)) + 1
	var equip: Dictionary = {}
	for slot in g.equipment:
		equip[str(slot)] = str(g.equipment[slot])
	return {
		"race": str(g.player_race),
		"hp": int(g.player_hp), "max_hp": int(g.player_max_hp),
		"gold": int(g.gold), "floor": int(g.floor_num),
		"cards": counts,
		"relics": g.relics.duplicate(),
		"potions": g.potions.duplicate(),
		"equip": equip,
		"strength": int(g.player_strength),
		"thorns": int(g.player_thorns),
	}


## Попросить друга прислать колоду и сумку.
func request_friend() -> void:
	if not _on():
		return
	rpc("_rpc_request")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request() -> void:
	if not _on():
		return
	rpc("_rpc_data", _my_snapshot())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_data(data: Dictionary) -> void:
	_snapshot = data
	if _window != null and is_instance_valid(_window):
		_build_window_content()


func open_friend_window() -> void:
	if _window != null and is_instance_valid(_window):
		_close_window()
		return
	var g: Variant = _g()
	if g == null:
		return
	_window = Control.new()
	_window.name = "CoopFriendWindow"
	_window.set_anchors_preset(Control.PRESET_FULL_RECT)
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.02, 0.72)
	_window.add_child(dim)
	_root.add_child(_window)
	_build_window_content()
	request_friend()


func _close_window() -> void:
	if _window != null and is_instance_valid(_window):
		_window.queue_free()
	_window = null


func _build_window_content() -> void:
	if _window == null or not is_instance_valid(_window):
		return
	var g: Variant = _g()
	if g == null:
		return
	var old: Node = _window.get_node_or_null("Body")
	if old != null:
		old.queue_free()
	var body := Panel.new()
	body.name = "Body"
	body.set_anchors_preset(Control.PRESET_CENTER)
	body.custom_minimum_size = Vector2(980.0, 640.0)
	body.size = Vector2(980.0, 640.0)
	body.position = Vector2(-490.0, -320.0)
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.05, 0.03, 0.11, 0.98)
	bs.border_color = Color("b18b5c")
	bs.set_border_width_all(3)
	bs.set_corner_radius_all(14)
	body.add_theme_stylebox_override("panel", bs)
	_window.add_child(body)

	var title := _mk_label(26, Color("f0d7a4"))
	title.text = "СУМКА И КОЛОДА: %s" % _partner_name().to_upper()
	title.position = Vector2(24.0, 14.0)
	body.add_child(title)

	var close := Button.new()
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(820.0, 14.0)
	close.size = Vector2(140.0, 38.0)
	close.pressed.connect(_close_window)
	body.add_child(close)

	if _snapshot.is_empty():
		var wait := _mk_label(20, Color("cdbfe0"))
		wait.text = "Запрашиваем данные у напарника…"
		wait.position = Vector2(24.0, 80.0)
		body.add_child(wait)
		return

	var head := _mk_label(16, Color("cdbfe0"))
	head.text = "%s · HP %d/%d · золото %d · этаж %d · сила %d · шипы %d" % [
		str(_snapshot.get("race", "")), int(_snapshot.get("hp", 0)), int(_snapshot.get("max_hp", 0)),
		int(_snapshot.get("gold", 0)), int(_snapshot.get("floor", 0)),
		int(_snapshot.get("strength", 0)), int(_snapshot.get("thorns", 0))]
	head.position = Vector2(24.0, 54.0)
	body.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24.0, 90.0)
	scroll.size = Vector2(932.0, 530.0)
	body.add_child(scroll)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(900.0, 0.0)
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)

	_section(col, "ЭКИПИРОВКА", _equip_lines())
	_section(col, "РЕЛИКВИИ", _list_lines(_snapshot.get("relics", []), g.RELICS))
	_section(col, "ЗЕЛЬЯ", _list_lines(_snapshot.get("potions", []), g.POTION_DEFS))

	var cards: Dictionary = _snapshot.get("cards", {})
	var total := 0
	for k in cards:
		total += int(cards[k])
	var lines: Array = []
	var names: Array = cards.keys()
	names.sort()
	for k in names:
		var cname: String = str(k)
		var info: Dictionary = g.card_info(cname) if g.CARDS.has(cname) else {}
		var cost: String = str(info.get("cost", "?"))
		var desc: String = str(info.get("desc", ""))
		lines.append("%d× %s  (энергия %s)  %s" % [int(cards[k]), cname, cost, desc])
	_section(col, "КОЛОДА (%d карт)" % total, lines)


func _section(parent: VBoxContainer, title: String, lines: Array) -> void:
	var t := _mk_label(18, Color("e0bd79"))
	t.text = title
	parent.add_child(t)
	if lines.is_empty():
		var empty := _mk_label(14, Color("8d86a6"))
		empty.text = "— пусто —"
		parent.add_child(empty)
		return
	for line in lines:
		var l := _mk_label(14, Color("e9e2f2"))
		l.text = str(line)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(880.0, 0.0)
		parent.add_child(l)


func _equip_lines() -> Array:
	var out: Array = []
	var eq: Dictionary = _snapshot.get("equip", {})
	var g: Variant = _g()
	for slot in g.EQUIP_SLOTS_ORDER:
		if eq.has(slot):
			var ename: String = str(eq[slot])
			var desc: String = str(g.EQUIP_DEFS.get(ename, {}).get("desc", ""))
			out.append("%s — %s %s" % [str(slot).capitalize(), ename, desc])
	return out


func _list_lines(items: Array, defs: Dictionary) -> Array:
	var out: Array = []
	for it in items:
		var n: String = str(it)
		var desc: String = str(defs.get(n, {}).get("desc", ""))
		out.append("%s — %s" % [n, desc] if desc != "" else n)
	return out
