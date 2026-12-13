extends "res://scripts/core/game_module_base.gd"

## Новое окно событий: свиток, анимации появления, интерактивный бросок d20.
## Модуль не хранит состояния: все эффекты выполняет _game.event_resolve().

const COL_BG := Color(0.025, 0.020, 0.045, 0.97)
const COL_GOLD := Color("e0bd79")
const COL_GOLD_LIGHT := Color("f0d7a4")
const COL_PURPLE := Color("9874c8")
const COL_PURPLE_LIGHT := Color("c4a4ef")
const COL_BLOOD := Color("df8b9b")
const COL_GOOD := Color("7fbf7a")
const COL_BAD := Color("c8554f")

func show_event(ev: Dictionary, overlay: Control) -> void:
	var vw: float = float(_game.VW)
	var vh: float = float(_game.VH)
	var panel_w: float = 1000.0
	var panel_h: float = 720.0
	var px: float = (vw - panel_w) * 0.5
	var py: float = (vh - panel_h) * 0.5

	var ev_type: String = str(ev.get("type", "neutral"))
	var has_dice: bool = _event_has_dice(ev)

	# Свиток: тёмная панель с золотой рамкой, скруглением и тенью.
	var scroll: Panel = Panel.new()
	scroll.name = "EventScroll"
	scroll.position = Vector2(px, py)
	scroll.size = Vector2(panel_w, panel_h)
	scroll.pivot_offset = scroll.size * 0.5
	scroll.add_theme_stylebox_override("panel", _panel_style(COL_BG, COL_GOLD, 3, 14, true))
	overlay.add_child(scroll)

	# Валики свитка (верхний и нижний).
	var roll_top: Panel = _roller(Vector2(px - 26.0, py - 14.0), Vector2(panel_w + 52.0, 26.0))
	var roll_bot: Panel = _roller(Vector2(px - 26.0, py + panel_h - 12.0), Vector2(panel_w + 52.0, 26.0))
	overlay.add_child(roll_top)
	overlay.add_child(roll_bot)

	# Ромбы-уголки.
	for corner in [Vector2(px, py), Vector2(px + panel_w, py), Vector2(px, py + panel_h), Vector2(px + panel_w, py + panel_h)]:
		var d: ColorRect = ColorRect.new()
		d.color = COL_GOLD_LIGHT
		d.size = Vector2(14, 14)
		d.pivot_offset = Vector2(7, 7)
		d.position = corner - Vector2(7, 7)
		d.rotation = PI / 4.0
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(d)

	# Плашка типа события.
	var badge_text: String = "ТАЙНА"
	var badge_col: Color = COL_PURPLE_LIGHT
	if has_dice:
		badge_text = "ИСПЫТАНИЕ СУДЬБЫ"
		badge_col = COL_GOLD_LIGHT
	elif ev_type == "good":
		badge_text = "БЛАГО"
		badge_col = COL_GOOD
	elif ev_type == "bad":
		badge_text = "ОПАСНОСТЬ"
		badge_col = COL_BAD
	var badge: Panel = Panel.new()
	badge.size = Vector2(260, 34)
	badge.position = Vector2(px + (panel_w - 260.0) * 0.5, py - 20.0)
	badge.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.05, 0.09), badge_col, 2, 10, false))
	overlay.add_child(badge)
	var badge_lbl: Label = Label.new()
	badge_lbl.text = badge_text
	badge_lbl.position = Vector2(0, 4)
	badge_lbl.size = Vector2(260, 26)
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 16)
	badge_lbl.add_theme_color_override("font_color", badge_col)
	badge.add_child(badge_lbl)

	# Заголовок.
	var title: Label = Label.new()
	title.text = str(ev.get("title", "Событие"))
	title.position = Vector2(px + 40.0, py + 34.0)
	title.size = Vector2(panel_w - 80.0, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COL_GOLD)
	overlay.add_child(title)

	# Описание.
	var desc: Label = Label.new()
	desc.text = str(ev.get("desc", ""))
	desc.position = Vector2(px + 60.0, py + 96.0)
	desc.size = Vector2(panel_w - 120.0, 110)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", COL_PURPLE_LIGHT)
	overlay.add_child(desc)

	# Разделитель-орнамент.
	var orn_y: float = py + 214.0
	var orn_l: ColorRect = ColorRect.new()
	orn_l.color = COL_GOLD
	orn_l.position = Vector2(px + 120.0, orn_y)
	orn_l.size = Vector2(340, 2)
	orn_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(orn_l)
	var orn_r: ColorRect = ColorRect.new()
	orn_r.color = COL_GOLD
	orn_r.position = Vector2(px + panel_w - 460.0, orn_y)
	orn_r.size = Vector2(340, 2)
	orn_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(orn_r)
	var orn_c: ColorRect = ColorRect.new()
	orn_c.color = COL_GOLD_LIGHT
	orn_c.position = Vector2(px + panel_w * 0.5 - 7.0, orn_y - 6.0)
	orn_c.size = Vector2(14, 14)
	orn_c.pivot_offset = Vector2(7, 7)
	orn_c.rotation = PI / 4.0
	orn_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(orn_c)

	# Кнопки выбора.
	var choices: Array = ev.get("choices", [])
	if choices.is_empty():
		choices = [{"text": "Продолжить", "eff": {}}]
	var btn_w: float = 820.0
	var btn_h: float = 64.0
	var btn_x: float = px + (panel_w - btn_w) * 0.5
	var y0: float = py + 236.0
	var gap: float = 12.0
	var buttons: Array = []
	for i in range(choices.size()):
		var ch: Dictionary = choices[i]
		var eff: Dictionary = ch.get("eff", {})
		var by: float = y0 + float(i) * (btn_h + gap + 18.0)
		var btn: Button = Button.new()
		btn.name = "EventChoice%d" % i
		btn.text = str(ch.get("text", "..."))
		btn.position = Vector2(btn_x, by + 40.0)
		btn.size = Vector2(btn_w, btn_h)
		btn.pivot_offset = Vector2(btn_w * 0.5, btn_h * 0.5)
		btn.add_theme_font_size_override("font_size", 20)
		_game._style_clean_gothic_button(btn, _choice_color(eff))
		overlay.add_child(btn)
		var hint: Label = Label.new()
		hint.text = _risk_hint(eff)
		hint.position = Vector2(btn_x, by + 40.0 + btn_h + 2.0)
		hint.size = Vector2(btn_w, 18)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 13)
		hint.add_theme_color_override("font_color", COL_BLOOD if _risk_hint(eff) != "" else COL_PURPLE)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(hint)
		buttons.append(btn)

		# Выезд снизу с задержкой.
		var final_y: float = btn.position.y
		btn.position.y = final_y + 60.0
		btn.modulate.a = 0.0
		var t_in: Tween = overlay.create_tween()
		t_in.tween_interval(0.25 + 0.08 * float(i))
		t_in.set_parallel(true)
		t_in.tween_property(btn, "position:y", final_y, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t_in.tween_property(btn, "modulate:a", 1.0, 0.35)
		hint.modulate.a = 0.0
		var t_hint: Tween = overlay.create_tween()
		t_hint.tween_interval(0.35 + 0.08 * float(i))
		t_hint.tween_property(hint, "modulate:a", 1.0, 0.25)

		# Ховер: scale 1.03.
		btn.mouse_entered.connect(func() -> void:
			var th: Tween = btn.create_tween()
			th.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.12))
		btn.mouse_exited.connect(func() -> void:
			var tu: Tween = btn.create_tween()
			tu.tween_property(btn, "scale", Vector2.ONE, 0.12))

		# Нажатие.
		var captured_eff: Dictionary = eff
		if _eff_has_dice(captured_eff):
			btn.pressed.connect(func() -> void:
				_show_dice(ev, captured_eff["dice"], overlay))
		else:
			btn.pressed.connect(func() -> void:
				_game.event_resolve(captured_eff, overlay, ev_type))

	# Вход панели: scale 0.85 → 1, alpha 0 → 1 за 0.35с.
	scroll.scale = Vector2(0.85, 0.85)
	scroll.modulate.a = 0.0
	var t_panel: Tween = overlay.create_tween()
	t_panel.set_parallel(true)
	t_panel.tween_property(scroll, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t_panel.tween_property(scroll, "modulate:a", 1.0, 0.35)

	# Искры.
	_spawn_sparks(overlay, Vector2(px, py), Vector2(panel_w, panel_h), 14)

func _panel_style(bg: Color, border: Color, bw: int, radius: int, shadow: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.6)
		sb.shadow_size = 22
		sb.shadow_offset = Vector2(0, 8)
	return sb

func _roller(pos: Vector2, size_v: Vector2) -> Panel:
	var r: Panel = Panel.new()
	r.position = pos
	r.size = size_v
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = _panel_style(Color(0.20, 0.14, 0.06), COL_GOLD, 2, 12, true)
	sb.bg_color = Color(0.32, 0.23, 0.10)
	r.add_theme_stylebox_override("panel", sb)
	return r

func _spawn_sparks(overlay: Control, origin: Vector2, area: Vector2, count: int) -> void:
	for i in range(count):
		var s: ColorRect = ColorRect.new()
		s.size = Vector2(3, 3)
		s.color = COL_GOLD_LIGHT if i % 2 == 0 else COL_PURPLE_LIGHT
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sx: float = origin.x + randf() * area.x
		var sy: float = origin.y + area.y - randf() * 40.0
		s.position = Vector2(sx, sy)
		overlay.add_child(s)
		var t: Tween = overlay.create_tween()
		t.set_loops()
		t.tween_property(s, "position:y", sy - 180.0 - randf() * 120.0, 2.2 + randf() * 1.6).from(sy)
		t.parallel().tween_property(s, "modulate:a", 0.0, 2.4).from(1.0)

func _event_has_dice(ev: Dictionary) -> bool:
	for ch in ev.get("choices", []):
		if ch is Dictionary and _eff_has_dice(ch.get("eff", {})):
			return true
	return false

func _eff_has_dice(eff: Variant) -> bool:
	return eff is Dictionary and (eff as Dictionary).has("dice")

func _choice_color(eff: Dictionary) -> Color:
	if _eff_has_dice(eff):
		return COL_GOLD
	if eff.has("curse") or eff.has("curse_count") or eff.has("self_damage"):
		return COL_BLOOD
	if eff.has("start_battle"):
		return COL_BAD
	return COL_PURPLE

func _risk_hint(eff: Dictionary) -> String:
	var parts: Array = []
	if eff.has("curse") or eff.has("curse_count"):
		parts.append("Цена: проклятие")
	if eff.has("self_damage"):
		parts.append("Цена: %d HP" % int(eff["self_damage"]))
	var g: int = int(eff.get("gold", 0))
	if g < 0:
		parts.append("Цена: %d золота" % (-g))
	if _eff_has_dice(eff):
		parts.append("Риск: бросок d20")
	if eff.has("start_battle"):
		parts.append("Бой!")
	return " · ".join(parts)

func _show_dice(ev: Dictionary, dice: Dictionary, overlay: Control) -> void:
	var sides: int = maxi(2, int(dice.get("sides", 20)))
	var bonus_per_curse: int = int(dice.get("bonus_per_curse", 0))
	var outcomes: Array = dice.get("outcomes", [])
	var ev_type: String = str(ev.get("type", "neutral"))
	var vw: float = float(_game.VW)
	var vh: float = float(_game.VH)

	var curse_n: int = 0
	var syn = _game._architecture_modules.get("synergy")
	if syn != null:
		curse_n = int(syn.curse_count())
	var bonus: int = bonus_per_curse * curse_n

	var layer: Control = Control.new()
	layer.name = "DiceLayer"
	layer.position = Vector2.ZERO
	layer.size = Vector2(vw, vh)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(layer)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(vw, vh)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)

	var win_w: float = 1000.0
	var win_h: float = 620.0
	var wx: float = (vw - win_w) * 0.5
	var wy: float = (vh - win_h) * 0.5
	var win: Panel = Panel.new()
	win.position = Vector2(wx, wy)
	win.size = Vector2(win_w, win_h)
	win.pivot_offset = win.size * 0.5
	win.add_theme_stylebox_override("panel", _panel_style(COL_BG, COL_GOLD, 3, 14, true))
	layer.add_child(win)
	win.scale = Vector2(0.85, 0.85)
	win.modulate.a = 0.0
	var t_win: Tween = layer.create_tween()
	t_win.set_parallel(true)
	t_win.tween_property(win, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t_win.tween_property(win, "modulate:a", 1.0, 0.35)

	var head: Label = Label.new()
	head.text = "Бросок d%d" % sides
	head.position = Vector2(40, 24)
	head.size = Vector2(win_w - 80, 40)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 28)
	head.add_theme_color_override("font_color", COL_GOLD)
	win.add_child(head)

	# Кубик слева.
	var die: Panel = Panel.new()
	die.size = Vector2(200, 200)
	die.position = Vector2(90, 150)
	die.pivot_offset = Vector2(100, 100)
	var die_sb: StyleBoxFlat = _panel_style(Color(0.10, 0.07, 0.16), COL_GOLD, 3, 30, true)
	die.add_theme_stylebox_override("panel", die_sb)
	win.add_child(die)
	var num: Label = Label.new()
	num.text = "?"
	num.size = Vector2(200, 200)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.add_theme_font_size_override("font_size", 72)
	num.add_theme_color_override("font_color", COL_GOLD_LIGHT)
	die.add_child(num)
	var flash: ColorRect = ColorRect.new()
	flash.color = Color(1, 1, 1, 0.0)
	flash.size = Vector2(200, 200)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	die.add_child(flash)

	# Таблица исходов справа.
	var rows: Array = []
	var table_x: float = 340.0
	var table_y: float = 130.0
	for i in range(outcomes.size()):
		var oc: Dictionary = outcomes[i]
		var row: Panel = Panel.new()
		row.position = Vector2(table_x, table_y + float(i) * 58.0)
		row.size = Vector2(620, 52)
		row.pivot_offset = Vector2(310, 26)
		row.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.06, 0.12), Color(0.35, 0.27, 0.12), 1, 8, false))
		win.add_child(row)
		var rl: Label = Label.new()
		rl.text = "%d–%d: %s" % [int(oc.get("min", 1)), int(oc.get("max", sides)), str(oc.get("text", ""))]
		rl.position = Vector2(12, 4)
		rl.size = Vector2(596, 44)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rl.add_theme_font_size_override("font_size", 16)
		rl.add_theme_color_override("font_color", COL_PURPLE_LIGHT)
		row.add_child(rl)
		rows.append(row)

	var bonus_lbl: Label = Label.new()
	if bonus_per_curse > 0:
		bonus_lbl.text = "+%d за каждое проклятие: +%d (проклятий: %d)" % [bonus_per_curse, bonus, curse_n]
	else:
		bonus_lbl.text = ""
	bonus_lbl.position = Vector2(340, table_y + float(outcomes.size()) * 58.0 + 6.0)
	bonus_lbl.size = Vector2(620, 26)
	bonus_lbl.add_theme_font_size_override("font_size", 16)
	bonus_lbl.add_theme_color_override("font_color", COL_BLOOD)
	win.add_child(bonus_lbl)

	var res_lbl: Label = Label.new()
	res_lbl.text = ""
	res_lbl.position = Vector2(40, 400)
	res_lbl.size = Vector2(win_w - 80, 60)
	res_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res_lbl.add_theme_font_size_override("font_size", 22)
	res_lbl.add_theme_color_override("font_color", COL_GOLD_LIGHT)
	win.add_child(res_lbl)

	var roll_btn: Button = Button.new()
	roll_btn.text = "БРОСИТЬ КОСТИ"
	roll_btn.position = Vector2(win_w * 0.5 - 170.0, win_h - 92.0)
	roll_btn.size = Vector2(340, 60)
	roll_btn.add_theme_font_size_override("font_size", 22)
	_game._style_clean_gothic_button(roll_btn, COL_GOLD)
	win.add_child(roll_btn)

	var accept_btn: Button = Button.new()
	accept_btn.text = "ПРИНЯТЬ СУДЬБУ"
	accept_btn.position = Vector2(win_w * 0.5 - 170.0, win_h - 92.0)
	accept_btn.size = Vector2(340, 60)
	accept_btn.add_theme_font_size_override("font_size", 22)
	accept_btn.visible = false
	_game._style_clean_gothic_button(accept_btn, COL_PURPLE)
	win.add_child(accept_btn)

	# Состояние броска: лямбды захватывают Dictionary по ссылке.
	var state: Dictionary = {"roll_raw": 0, "total": 0, "outcome": {}}
	var cur_ev_type: String = ev_type
	var choice_eff_out: Array = []

	roll_btn.pressed.connect(func() -> void:
		roll_btn.disabled = true
		var raw: int = randi_range(1, sides)
		state["roll_raw"] = raw
		var total: int = clampi(raw + bonus, 1, sides)
		state["total"] = total
		var found: Dictionary = {}
		for oc in outcomes:
			if total >= int(oc.get("min", 1)) and total <= int(oc.get("max", sides)):
				found = oc
				break
		state["outcome"] = found
		_roll_animation(layer, die, num, flash, rows, res_lbl, raw, sides, total, outcomes, win, accept_btn, roll_btn, state))

	accept_btn.pressed.connect(func() -> void:
		var oc: Dictionary = state.get("outcome", {})
		var eff_out: Dictionary = oc.get("eff", {})
		_game.event_resolve(eff_out, overlay, cur_ev_type))

func _roll_animation(layer: Control, die: Panel, num: Label, flash: ColorRect, rows: Array, res_lbl: Label, raw: int, sides: int, total: int, outcomes: Array, win: Panel, accept_btn: Button, roll_btn: Button, state: Dictionary) -> void:
	var t: Tween = layer.create_tween()
	var steps: int = 20
	for i in range(steps):
		var delay: float = 0.03 + 0.09 * float(i) / float(steps - 1)
		t.tween_callback(func() -> void:
			num.text = str(randi_range(1, sides)))
		t.tween_interval(delay)
	var spin: Tween = layer.create_tween()
	spin.set_parallel(true)
	spin.tween_property(die, "rotation", TAU * 3.0, 1.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	spin.tween_property(die, "position:y", die.position.y - 26.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	spin.chain().tween_property(die, "position:y", die.position.y, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		die.rotation = 0.0
		num.text = str(raw)
		_on_roll_finished(layer, die, num, flash, rows, res_lbl, raw, sides, total, outcomes, win, accept_btn, roll_btn))

func _on_roll_finished(layer: Control, die: Panel, num: Label, flash: ColorRect, rows: Array, res_lbl: Label, raw: int, sides: int, total: int, outcomes: Array, win: Panel, accept_btn: Button, roll_btn: Button) -> void:
	# Вспышка на кубике.
	var tf: Tween = layer.create_tween()
	flash.color = Color(1, 1, 1, 1.0)
	tf.tween_property(flash, "color:a", 0.0, 0.45)

	# Подсветка строки исхода.
	for i in range(rows.size()):
		var oc: Dictionary = outcomes[i]
		var row: Panel = rows[i]
		if total >= int(oc.get("min", 1)) and total <= int(oc.get("max", sides)):
			row.add_theme_stylebox_override("panel", _panel_style(Color(0.55, 0.42, 0.14), COL_GOLD_LIGHT, 2, 8, false))
			var tp: Tween = layer.create_tween()
			tp.set_loops(3)
			tp.tween_property(row, "scale", Vector2(1.04, 1.04), 0.25)
			tp.tween_property(row, "scale", Vector2.ONE, 0.25)

	var sb_die: StyleBoxFlat = _panel_style(Color(0.10, 0.07, 0.16), COL_GOLD, 3, 30, true)
	var text: String = ""
	if raw == sides:
		sb_die.border_color = COL_GOLD_LIGHT
		sb_die.set_border_width_all(6)
		text = "КРИТИЧЕСКИЙ УСПЕХ!"
		_spawn_burst(win, Vector2(win.size.x * 0.5, win.size.y * 0.5), 24)
	elif raw == 1:
		sb_die.border_color = COL_BAD
		sb_die.set_border_width_all(6)
		text = "КРИТИЧЕСКИЙ ПРОВАЛ"
		var tsh: Tween = layer.create_tween()
		var base_x: float = die.position.x
		for k in range(8):
			tsh.tween_property(die, "position:x", base_x + (8.0 if k % 2 == 0 else -8.0), 0.05)
		tsh.tween_property(die, "position:x", base_x, 0.05)
	die.add_theme_stylebox_override("panel", sb_die)

	var found: Dictionary = {}
	for oc in outcomes:
		if total >= int(oc.get("min", 1)) and total <= int(oc.get("max", sides)):
			found = oc
			break
	var outcome_text: String = str(found.get("text", ""))
	res_lbl.text = (text + "\n" if text != "" else "") + outcome_text
	res_lbl.modulate.a = 0.0
	var tr: Tween = layer.create_tween()
	tr.tween_property(res_lbl, "modulate:a", 1.0, 0.3)

	roll_btn.visible = false
	accept_btn.visible = true
	accept_btn.modulate.a = 0.0
	var ta: Tween = layer.create_tween()
	ta.tween_property(accept_btn, "modulate:a", 1.0, 0.3)

	var ach = _game._architecture_modules.get("achievements_v2")
	if ach != null:
		ach.on_dice(raw, sides)

func _spawn_burst(parent: Control, center: Vector2, count: int) -> void:
	for i in range(count):
		var s: ColorRect = ColorRect.new()
		s.size = Vector2(4, 4)
		s.color = COL_GOLD_LIGHT if i % 2 == 0 else COL_PURPLE_LIGHT
		s.position = center
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(s)
		var ang: float = TAU * float(i) / float(count)
		var dist: float = 180.0 + randf() * 120.0
		var target: Vector2 = center + Vector2(cos(ang), sin(ang)) * dist
		var tb: Tween = parent.create_tween()
		tb.set_parallel(true)
		tb.tween_property(s, "position", target, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tb.tween_property(s, "modulate:a", 0.0, 0.9)
