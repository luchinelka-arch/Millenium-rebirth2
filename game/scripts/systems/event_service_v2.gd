extends "res://scripts/core/game_module_base.gd"

## Новое окно событий: свиток, анимации появления, интерактивный бросок d20.
## Модуль не хранит состояния: все эффекты выполняет _game.event_resolve().

const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
const D20Die = preload("res://scripts/ui/d20_die.gd")
const COL_BG := Color(0.025, 0.020, 0.045, 0.97)
const COL_GOLD := Color("e0bd79")
const COL_GOLD_LIGHT := Color("f0d7a4")
const COL_PURPLE := Color("9874c8")
const COL_PURPLE_LIGHT := Color("c4a4ef")
const COL_BLOOD := Color("df8b9b")
const COL_GOOD := Color("7fbf7a")
const COL_BAD := Color("c8554f")

func show_event(ev_in: Dictionary, overlay: Control) -> void:
	var ev: Dictionary = _with_auto_dice(ev_in)
	var vw: float = float(_game.VW)
	var vh: float = float(_game.VH)
	var panel_w: float = 1000.0
	var panel_h: float = 720.0
	var px: float = (vw - panel_w) * 0.5
	var py: float = (vh - panel_h) * 0.5

	var ev_type: String = str(ev.get("type", "neutral"))
	var has_dice: bool = _event_has_dice(ev)

	# V84: окно в стиле игры — тёмная панель, пиксельные уголки и разделители,
	# лента-заголовок, а под каждым выбором — строка наград с настоящими иконками.
	var accent: String = "gold" if (has_dice or ev_type == "good") else "violet"
	var scroll: Panel = Kit.make_window(overlay, Vector2(px, py), Vector2(panel_w, panel_h), accent)
	scroll.name = "EventScroll"
	Kit.crest(scroll, "journal" if not has_dice else "relics", Vector2(46,41))
	scroll.pivot_offset = scroll.size * 0.5

	var badge_text: String = "ТАЙНА"
	var badge_col: Color = Kit.VIOLET_LIGHT
	var gem_index: int = 2
	if has_dice:
		badge_text = "ИСПЫТАНИЕ СУДЬБЫ"
		badge_col = Kit.GOLD_LIGHT
		gem_index = 3
	elif ev_type == "good":
		badge_text = "БЛАГО"
		badge_col = Kit.GOOD
		gem_index = 1
	elif ev_type == "bad":
		badge_text = "ОПАСНОСТЬ"
		badge_col = Kit.BAD
		gem_index = 0
	Kit.ribbon(scroll, badge_text, panel_w * 0.5, -19.0, 300.0, badge_col, 16)
	Kit.gem(scroll, Vector2(64.0, 64.0), 54.0, gem_index)
	Kit.gem(scroll, Vector2(panel_w - 64.0, 64.0), 54.0, gem_index)

	scroll.add_child(Kit.label(str(ev.get("title", "Событие")), Vector2(100, 34), Vector2(panel_w - 200.0, 50), 32, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var desc: Label = Kit.label(str(ev.get("desc", "")), Vector2(70, 92), Vector2(panel_w - 140.0, 104), 18, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Kit.readable(scroll, desc)
	Kit.divider(scroll, 206.0, 640.0, accent)

	# Кнопки выбора.
	var choices: Array = ev.get("choices", [])
	if choices.is_empty():
		choices = [{"text": "Продолжить", "eff": {}}]
	var btn_w: float = 820.0
	var btn_h: float = 60.0
	var btn_x: float = (panel_w - btn_w) * 0.5
	var step: float = 140.0 if choices.size() <= 3 else 112.0
	var y0: float = 8.0
	var options := ScrollContainer.new()
	options.name = "EventOptions"
	options.position = Vector2(0, 222)
	options.size = Vector2(panel_w, panel_h - 256.0)
	options.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(options)
	var surface := Control.new()
	surface.custom_minimum_size = Vector2(panel_w - 22, 12 + step * choices.size())
	options.add_child(surface)
	var buttons: Array = []
	for i in range(choices.size()):
		var ch: Dictionary = choices[i]
		var eff: Dictionary = ch.get("eff", {})
		var by: float = y0 + float(i) * step
		var btn: Button = Button.new()
		btn.name = "EventChoice%d" % i
		btn.text = _game.event_choice_text(str(ch.get("text", "Продолжить")), eff, ev_type) if not _eff_has_dice(eff) else str(ch.get("text", "Продолжить"))
		btn.position = Vector2(btn_x, by)
		btn.size = Vector2(btn_w, btn_h)
		btn.pivot_offset = Vector2(btn_w * 0.5, btn_h * 0.5)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.tooltip_text = btn.text
		btn.add_theme_font_size_override("font_size", 16 if btn.text.length() > 58 else 20)
		_game._style_clean_gothic_button(btn, _choice_color(eff))
		surface.add_child(btn)

		# Что даёт выбор: иконки наград и цены. Пустой выбор — «ничего не происходит».
		var info := Control.new()
		info.position = Vector2(btn_x, by + btn_h + 6.0)
		info.size = Vector2(btn_w, 34)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		surface.add_child(info)
		var chips: Array = Kit.effect_chips(_game.event_effect_preview(eff, ev_type))
		if _eff_has_dice(eff):
			chips = [{"key": "dice", "text": "бросок d20: исход решит судьба", "good": true}]
		if chips.is_empty():
			info.add_child(Kit.label("Ничего не меняется", Vector2(0, 6), Vector2(btn_w, 22), 14, Color(Kit.VIOLET_LIGHT.r, Kit.VIOLET_LIGHT.g, Kit.VIOLET_LIGHT.b, 0.7), HORIZONTAL_ALIGNMENT_CENTER, false))
		else:
			Kit.chip_row(info, chips.slice(0, 5), Vector2.ZERO, btn_w, 26.0, 15)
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
		info.modulate.a = 0.0
		var t_hint: Tween = overlay.create_tween()
		t_hint.tween_interval(0.35 + 0.08 * float(i))
		t_hint.tween_property(info, "modulate:a", 1.0, 0.25)

		btn.mouse_entered.connect(func() -> void:
			if is_instance_valid(btn):
				btn.create_tween().tween_property(btn, "scale", Vector2(1.03, 1.03), 0.12))
		btn.mouse_exited.connect(func() -> void:
			if is_instance_valid(btn):
				btn.create_tween().tween_property(btn, "scale", Vector2.ONE, 0.12))

		# Нажатие: защита от двойного клика, иначе награда выдавалась дважды.
		var captured_eff: Dictionary = eff
		if _eff_has_dice(captured_eff):
			btn.pressed.connect(func() -> void:
				if overlay.has_meta("event_choice_locked"):
					return
				_show_dice(ev, captured_eff["dice"], overlay))
		else:
			btn.pressed.connect(func() -> void:
				if overlay.has_meta("event_choice_locked"):
					return
				overlay.set_meta("event_choice_locked", true)
				for other in buttons:
					if is_instance_valid(other):
						(other as Button).disabled = true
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
		parts.append("Цена: %d Я-коинов" % (-g))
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
	var win_h: float = 660.0
	# V85: шаг строк зависит от числа исходов, чтобы таблица не наезжала на итог.
	var row_step: float = 58.0 if outcomes.size() <= 4 else 52.0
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

	# Кубик слева: детализированный d20 (scripts/ui/d20_die.gd).
	var die: Control = Control.new()
	die.set_script(D20Die)
	die.size = Vector2(220, 240)
	die.position = Vector2(80, 130)
	die.pivot_offset = Vector2(110, 120)
	win.add_child(die)
	var num: Label = die.get("_label") as Label
	if num == null:
		num = Label.new()
		die.add_child(num)
	# Вспышка при остановке — теперь через свечение кубика, а не квадрат поверх него.
	var flash: ColorRect = ColorRect.new()
	flash.size = Vector2.ZERO
	flash.color = Color(1, 1, 1, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	die.add_child(flash)

	# Таблица исходов справа.
	var rows: Array = []
	var table_x: float = 340.0
	var table_y: float = 130.0
	for i in range(outcomes.size()):
		var oc: Dictionary = outcomes[i]
		var row: Panel = Panel.new()
		row.position = Vector2(table_x, table_y + float(i) * row_step)
		row.size = Vector2(620, row_step - 6.0)
		row.pivot_offset = Vector2(310, (row_step - 6.0) * 0.5)
		row.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.06, 0.12), Color(0.35, 0.27, 0.12), 1, 8, false))
		win.add_child(row)
		var rl: Label = Label.new()
		rl.text = "%d–%d: %s" % [int(oc.get("min", 1)), int(oc.get("max", sides)), str(oc.get("text", ""))]
		rl.position = Vector2(12, 2)
		rl.size = Vector2(596, row_step - 10.0)
		rl.clip_text = false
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
	bonus_lbl.position = Vector2(340, table_y + float(outcomes.size()) * row_step + 6.0)
	bonus_lbl.size = Vector2(620, 26)
	bonus_lbl.add_theme_font_size_override("font_size", 16)
	bonus_lbl.add_theme_color_override("font_color", COL_BLOOD)
	win.add_child(bonus_lbl)

	var res_lbl: Label = Label.new()
	res_lbl.text = ""
	res_lbl.position = Vector2(40, table_y + float(outcomes.size()) * row_step + 36.0)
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
		var eff_out: Dictionary = (oc.get("eff", {}) as Dictionary).duplicate(true)
		if bool(dice.get("auto", false)):
			eff_out["_dice"] = true
		_game.event_resolve(eff_out, overlay, cur_ev_type))

func _roll_animation(layer: Control, die: Control, num: Label, flash: ColorRect, rows: Array, res_lbl: Label, raw: int, sides: int, total: int, outcomes: Array, win: Panel, accept_btn: Button, roll_btn: Button, state: Dictionary) -> void:
	var t: Tween = layer.create_tween()
	# V90: настройка «Скорость бросков» ускоряет кувырок d20.
	var sp: float = maxf(1.0, float(_game.dice_speed))
	t.set_speed_scale(sp)
	var steps: int = 20
	for i in range(steps):
		var delay: float = 0.03 + 0.09 * float(i) / float(steps - 1)
		t.tween_callback(func() -> void:
			num.text = str(randi_range(1, sides)))
		t.tween_interval(delay)
	var spin: Tween = layer.create_tween()
	spin.set_speed_scale(sp)
	spin.set_parallel(true)
	spin.tween_property(die, "rotation", TAU * 3.0, 1.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	spin.tween_property(die, "position:y", die.position.y - 26.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	spin.chain().tween_property(die, "position:y", die.position.y, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		die.rotation = 0.0
		num.text = str(raw)
		_on_roll_finished(layer, die, num, flash, rows, res_lbl, raw, sides, total, outcomes, win, accept_btn, roll_btn))

func _on_roll_finished(layer: Control, die: Control, num: Label, flash: ColorRect, rows: Array, res_lbl: Label, raw: int, sides: int, total: int, outcomes: Array, win: Panel, accept_btn: Button, roll_btn: Button) -> void:
	# V87: сначала открываем кнопку «Принять судьбу» и пишем исход — что бы ни случилось с украшениями ниже,
	# игрок не останется в тупике (раньше падение в скрипте кубика оставляло экран без кнопки).
	var found: Dictionary = {}
	for oc0 in outcomes:
		if total >= int(oc0.get("min", 1)) and total <= int(oc0.get("max", sides)):
			found = oc0
			break
	var text: String = ""
	if raw == sides:
		text = "КРИТИЧЕСКИЙ УСПЕХ!"
	elif raw == 1:
		text = "КРИТИЧЕСКИЙ ПРОВАЛ"
	var outcome_text: String = str(found.get("text", ""))
	res_lbl.text = (text + "\n" if text != "" else "") + outcome_text
	res_lbl.modulate.a = 1.0
	roll_btn.visible = false
	accept_btn.visible = true
	accept_btn.disabled = false
	accept_btn.modulate.a = 1.0

	var ach = _game._architecture_modules.get("achievements_v2")
	if ach != null:
		ach.on_dice(raw, sides)

	# Украшения: подсветка кубика и строки исхода, критические эффекты.
	if is_instance_valid(die) and die.has_method("set_glow"):
		die.call("set_glow", 1.0)
		var tf: Tween = layer.create_tween()
		tf.tween_method(func(v: float) -> void:
			if is_instance_valid(die): die.call("set_glow", v), 1.0, 0.3, 0.7)
	for i in range(mini(rows.size(), outcomes.size())):
		var oc: Dictionary = outcomes[i]
		var row: Panel = rows[i]
		if total >= int(oc.get("min", 1)) and total <= int(oc.get("max", sides)):
			row.add_theme_stylebox_override("panel", _panel_style(Color(0.55, 0.42, 0.14), COL_GOLD_LIGHT, 2, 8, false))
			var tp: Tween = layer.create_tween()
			tp.set_loops(3)
			tp.tween_property(row, "scale", Vector2(1.04, 1.04), 0.25)
			tp.tween_property(row, "scale", Vector2.ONE, 0.25)
	if raw == sides:
		if die.has_method("set_rim"): die.call("set_rim", COL_GOLD_LIGHT, 6.0)
		_spawn_burst(win, Vector2(win.size.x * 0.5, win.size.y * 0.5), 24)
	elif raw == 1:
		if die.has_method("set_rim"): die.call("set_rim", COL_BAD, 6.0)
		var tsh: Tween = layer.create_tween()
		var base_x: float = die.position.x
		for k in range(8):
			tsh.tween_property(die, "position:x", base_x + (8.0 if k % 2 == 0 else -8.0), 0.05)
		tsh.tween_property(die, "position:x", base_x, 0.05)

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

# ---------------------------------------------------------------- V85: автоброски d20
## Большинство событий «цена + награда» теперь решаются броском d20 (каталог не трогаем —
## кубик строится из самого выбора). Исходы:
##  1     — критический провал: двойная цена, награды нет;
##  2–7   — неудача: цена есть, награды нет;
##  8–14  — как написано: цена и награда;
##  15–19 — удача: цена снимается, награда остаётся;
##  20    — критический успех: награды без цены и сверху ещё одна (реликвия / редкая карта).
## Удача (статы, реликвии) не учитывается специально — честная 1/20 на каждый край.
const DICE_COST_KEYS := ["self_damage", "curse", "poison_player", "curse_count", "remove_random_card"]
const DICE_SKIP_KEYS := ["start_battle", "quest", "random_effect", "dice", "companion"]

func _auto_dice_eff(eff: Dictionary) -> Dictionary:
	if eff.is_empty():
		return {}
	for k in DICE_SKIP_KEYS:
		if eff.has(k):
			return {}
	var cost: Dictionary = {}
	var reward: Dictionary = {}
	for k in eff.keys():
		var v: Variant = eff[k]
		if DICE_COST_KEYS.has(str(k)):
			cost[k] = v
		elif str(k) == "gold" and int(v) < 0:
			cost[k] = v
		elif (str(k) == "max_hp" or str(k) == "strength") and int(v) < 0:
			cost[k] = v
		else:
			reward[k] = v
	if cost.is_empty() or reward.is_empty():
		return {}
	# Я-коины — цена, которую нельзя «не заплатить» при неудаче, если их не хватает: event_resolve сам
	# ограничит до нуля, поэтому здесь ничего особого не нужно.
	var double_cost: Dictionary = {}
	for k in cost.keys():
		var cv: Variant = cost[k]
		if cv is bool:
			double_cost[k] = cv
			if str(k) == "curse":
				double_cost["curse_count"] = 2
				double_cost.erase("curse")
		else:
			double_cost[k] = int(cv) * 2
	var jackpot: Dictionary = reward.duplicate(true)
	if jackpot.has("relic_random"):
		jackpot["card_random"] = "legendary"
	else:
		jackpot["relic_random"] = true
	var mixed: Dictionary = cost.duplicate(true)
	for k in reward.keys():
		mixed[k] = reward[k]
	var cost_txt: String = _dice_text(cost)
	var rew_txt: String = _dice_text(reward)
	return {"dice": {"sides": 20, "bonus_per_curse": 0, "auto": true, "outcomes": [
		{"min": 1, "max": 1, "text": "Критический провал: %s, награды нет" % _dice_text(double_cost), "eff": double_cost},
		{"min": 2, "max": 7, "text": "Неудача: %s, награды нет" % cost_txt, "eff": cost.duplicate(true)},
		{"min": 8, "max": 14, "text": "Как уговорено: %s → %s" % [cost_txt, rew_txt], "eff": mixed},
		{"min": 15, "max": 19, "text": "Удача: %s без платы" % rew_txt, "eff": reward.duplicate(true)},
		{"min": 20, "max": 20, "text": "КРИТ: %s + %s" % [rew_txt, ("легендарная карта" if reward.has("relic_random") else "реликвия")], "eff": jackpot},
	]}}

func _dice_text(eff: Dictionary) -> String:
	var parts: Array[String] = []
	for k in eff.keys():
		var v: Variant = eff[k]
		match str(k):
			"self_damage": parts.append("−%d HP" % int(v))
			"curse": parts.append("проклятие навсегда")
			"curse_count": parts.append("%d проклятия навсегда" % int(v))
			"poison_player": parts.append("%d яда" % int(v))
			"remove_random_card": parts.append("потеря карты")
			"gold": parts.append(("%+d Я-коинов" % int(v)))
			"heal": parts.append("+%d HP" % int(v))
			"heal_full": parts.append("полное лечение")
			"max_hp": parts.append("%+d макс. HP" % int(v))
			"strength": parts.append("%+d силы" % int(v))
			"card_random": parts.append({"rare": "редкая карта", "epic": "эпическая карта", "legendary": "легендарная карта"}.get(str(v), "карта"))
			"relic_random": parts.append("реликвия")
			"potion_random": parts.append("зелье")
			"equip_random": parts.append("снаряжение")
			"upgrade_random_card": parts.append("улучшение карты")
			"energy_per_turn": parts.append("+%d энергии/ход" % int(v))
			"max_energy": parts.append("+%d макс. энергии" % int(v))
			"draw_per_turn": parts.append("+%d добора/ход" % int(v))
			"regen": parts.append("+%d реген." % int(v))
			"block": parts.append("+%d блока" % int(v))
			"stone": parts.append("+%d камня" % int(v))
			"thorns": parts.append("+%d шипов" % int(v))
			"flat_dmg": parts.append("+%d к урону" % int(v))
			_: pass
	return ", ".join(parts) if not parts.is_empty() else "эффект"

## Возвращает копию события, где подходящие выборы заменены броском d20.
func _with_auto_dice(ev: Dictionary) -> Dictionary:
	if ev.get("seven",false) or _event_has_dice(ev):
		return ev
	var out: Dictionary = ev.duplicate(true)
	var choices: Array = out.get("choices", [])
	var changed := false
	var has_safe_exit := false
	for c0 in choices:
		if c0 is Dictionary and ((c0 as Dictionary).get("eff", {}) as Dictionary).is_empty():
			has_safe_exit = true
	for i in range(choices.size()):
		var ch: Variant = choices[i]
		if not (ch is Dictionary):
			continue
		var ch_eff: Dictionary = (ch as Dictionary).get("eff", {})
		var d: Dictionary = _auto_dice_eff(ch_eff)
		# Находка решается кубиком, только если рядом есть «уйти» — иначе игрок не может отказаться от риска.
		if d.is_empty() and has_safe_exit:
			d = _auto_dice_find(ch_eff)
		if d.is_empty():
			continue
		var nch: Dictionary = (ch as Dictionary).duplicate(true)
		nch["eff"] = d
		var t: String = str(nch.get("text", ""))
		if t.find("d20") < 0:
			nch["text"] = t + "  ·  бросок d20"
		choices[i] = nch
		changed = true
	if changed:
		out["choices"] = choices
	return out

## V85: чистая находка («Открыть / Уйти») тоже решается броском — так события живее:
##  1–3   — ловушка: урон (зависит от глубины), находка рассыпается;
##  4–9   — половина: часть награды (Я-коины/HP/блок урезаны, предметы остаются);
##  10–17 — находка как есть;
##  18–20 — удача: находка и сверху Я-коины + зелье.
func _auto_dice_find(eff: Dictionary) -> Dictionary:
	if eff.is_empty():
		return {}
	for k in DICE_SKIP_KEYS:
		if eff.has(k):
			return {}
	for k in eff.keys():
		if DICE_COST_KEYS.has(str(k)):
			return {}
		var v: Variant = eff[k]
		if (v is int or v is float) and float(v) < 0.0:
			return {}
	var trap_dmg: int = 6 + 2 * int(_game.biome_index())
	var half: Dictionary = {}
	for k in eff.keys():
		var v2: Variant = eff[k]
		if str(k) in ["gold", "heal", "block", "max_hp"] and (v2 is int or v2 is float):
			half[k] = maxi(1, int(ceil(float(v2) * 0.5)))
		elif str(k) == "card_random" and str(v2) in ["epic", "legendary"]:
			half[k] = "rare" if str(v2) == "epic" else "epic"
		else:
			half[k] = v2
	var lucky: Dictionary = eff.duplicate(true)
	lucky["gold"] = int(lucky.get("gold", 0)) + 15
	lucky["potion_random"] = true
	var rew_txt: String = _dice_text(eff)
	return {"dice": {"sides": 20, "bonus_per_curse": 0, "auto": true, "outcomes": [
		{"min": 1, "max": 3, "text": "Ловушка: −%d HP, находка рассыпалась" % trap_dmg, "eff": {"self_damage": trap_dmg}},
		{"min": 4, "max": 9, "text": "Повезло наполовину: %s" % _dice_text(half), "eff": half},
		{"min": 10, "max": 17, "text": "Находка: %s" % rew_txt, "eff": eff.duplicate(true)},
		{"min": 18, "max": 20, "text": "Удача: %s, +15 Я-коинов и зелье" % rew_txt, "eff": lucky},
	]}}
