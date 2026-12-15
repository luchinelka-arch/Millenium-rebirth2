extends "res://scripts/core/game_module_base.gd"

## Экран итогов забега: статистика, расчёт награды «Эхо предков» и переход к древу наследия.

const GOLD := Color("f0cf8e")
const GREEN := Color("9df2c0")
const RED := Color("f08a95")

var _overlay: Control = null
var _on_done: Callable = Callable()

func _o() -> Variant:
	return _game._architecture_modules["ornate"]

func _hs() -> Variant:
	return _game._architecture_modules["heritage"]

func is_open() -> bool:
	return _overlay != null and is_instance_valid(_overlay)

func has_pending() -> bool:
	var last: Variant = _hs().state().get("last_run", {})
	return bool(_hs().state().get("summary_pending", false)) and last is Dictionary and not last.is_empty()

func fmt_time(sec: int) -> String:
	var h: int = int(sec / 3600)
	var m: int = int((sec % 3600) / 60)
	var s: int = sec % 60
	if h > 0:
		return "%d ч %02d мин" % [h, m]
	return "%d мин %02d с" % [m, s]

func show_summary(on_done: Callable = Callable()) -> void:
	var st: Dictionary = _hs().state()
	var last: Variant = st.get("last_run", {})
	if not (last is Dictionary) or last.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	if is_open():
		return
	_on_done = on_done
	st["summary_pending"] = false
	_game.save_meta()
	var data: Dictionary = last
	var win: bool = str(data.get("outcome", "")) == "win"
	var echo: Dictionary = data.get("echo", {})
	var vp_size: Vector2 = _game.get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(_game.VW, _game.VH)
	var ui: Variant = _o()

	var ov := ColorRect.new()
	ov.name = "RunSummaryModal"
	ov.color = Color(0.01, 0.005, 0.025, 0.96)
	ov.size = vp_size
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.z_index = 950
	ov.z_as_relative = false
	_game.add_child(ov)
	_overlay = ov
	ov.tree_exited.connect(_on_gone.bind(ov))

	var canvas := Control.new()
	canvas.size = Vector2(1920.0, 1080.0)
	var k: float = minf(vp_size.x / 1920.0, vp_size.y / 1080.0)
	canvas.scale = Vector2.ONE * k
	canvas.position = Vector2((vp_size.x - 1920.0 * k) * 0.5, (vp_size.y - 1080.0 * k) * 0.5)
	ov.add_child(canvas)
	# V90: угольки, пепел и туман на экране итогов забега.
	var amb_sum = _game._architecture_modules.get("ambient_fx")
	if amb_sum != null:
		amb_sum.decorate_screen(canvas, "summary", -1)

	var head_color: Color = GOLD if win else Color("d9a8c0")
	var head: String = "ПОБЕДА" if win else "ЗАБЕГ ОКОНЧЕН"
	canvas.add_child(ui.make_title(head, 64, head_color, Rect2(0.0, 36.0, 1920.0, 80.0)))
	var race: String = str(data.get("race", ""))
	var sub: String = "%s · %s · сложность: %s" % [race if race != "" else "без расы", str(data.get("heritage", "")), str(data.get("difficulty", ""))]
	canvas.add_child(ui.make_title(sub, 24, Color("cfc3e6"), Rect2(0.0, 112.0, 1920.0, 34.0)))
	ui.add_rule(canvas, Vector2(960.0, 164.0), 760.0, head_color)

	# левая колонка: статистика забега
	canvas.add_child(ui.make_panel(Rect2(130.0, 196.0, 800.0, 690.0), Color("8f77c7")))
	canvas.add_child(ui.make_title("СТАТИСТИКА ЗАБЕГА", 30, GOLD, Rect2(130.0, 208.0, 800.0, 44.0)))
	var rows: Array = [
		["Пройдено этажей", "%d" % int(data.get("cleared", 0))],
		["Побеждено врагов", "%d" % int(data.get("kills", 0))],
		["Побеждено боссов", "%d" % int(data.get("bosses", 0))],
		["Побеждено элитных", "%d" % int(data.get("elites", 0))],
		["Собрано золота", "%d" % int(data.get("gold", 0))],
		["Нанесено урона", "%d" % int(data.get("dmg_dealt", 0))],
		["Получено урона", "%d" % int(data.get("dmg_taken", 0))],
		["Самый сильный удар", "%d" % int(data.get("best_hit", 0))],
		["Сыграно карт", "%d" % int(data.get("cards", 0))],
		["Выпито зелий", "%d" % int(data.get("potions", 0))],
		["Боёв / ходов", "%d / %d" % [int(data.get("battles", 0)), int(data.get("turns", 0))]],
		["Время забега", fmt_time(int(data.get("play_sec", 0)))],
	]
	var y: float = 268.0
	for row in rows:
		canvas.add_child(ui.make_text(str(row[0]), 24, Color("cfc3e6"), Rect2(170.0, y, 440.0, 40.0)))
		canvas.add_child(ui.make_text(str(row[1]), 26, Color("f3e6c4"), Rect2(610.0, y, 280.0, 40.0), HORIZONTAL_ALIGNMENT_RIGHT))
		y += 50.0

	# правая колонка: расчёт награды
	canvas.add_child(ui.make_panel(Rect2(990.0, 196.0, 800.0, 690.0), Color("c9a96a")))
	canvas.add_child(ui.make_title("НАГРАДА: ЭХО ПРЕДКОВ", 30, GOLD, Rect2(990.0, 208.0, 800.0, 44.0)))
	var erows: Array = [
		["За этажи", int(echo.get("floors", 0))],
		["За пройденные главы", int(echo.get("chapters", 0))],
		["За боссов", int(echo.get("bosses", 0))],
		["За элитных врагов", int(echo.get("elites", 0))],
		["За победы над врагами", int(echo.get("kills", 0))],
		["Бонусы забега", int(echo.get("bonus", 0))],
		["За финал истории", int(echo.get("ending", 0))],
	]
	y = 268.0
	for row in erows:
		canvas.add_child(ui.make_text(str(row[0]), 24, Color("cfc3e6"), Rect2(1030.0, y, 440.0, 40.0)))
		canvas.add_child(ui.make_text("+%d" % int(row[1]), 26, Color("f3e6c4"), Rect2(1470.0, y, 280.0, 40.0), HORIZONTAL_ALIGNMENT_RIGHT))
		y += 50.0
	ui.add_rule(canvas, Vector2(1390.0, y + 8.0), 700.0, GOLD)
	y += 24.0
	canvas.add_child(ui.make_text("Множитель сложности", 24, Color("cfc3e6"), Rect2(1030.0, y, 440.0, 40.0)))
	canvas.add_child(ui.make_text("×%.2f" % float(echo.get("diff_mult", 1.0)), 26, Color("f3e6c4"), Rect2(1470.0, y, 280.0, 40.0), HORIZONTAL_ALIGNMENT_RIGHT))
	y += 50.0
	if float(echo.get("echo_mult", 1.0)) > 1.001:
		canvas.add_child(ui.make_text("Бонус наследия", 24, Color("cfc3e6"), Rect2(1030.0, y, 440.0, 40.0)))
		canvas.add_child(ui.make_text("×%.2f" % float(echo.get("echo_mult", 1.0)), 26, Color("f3e6c4"), Rect2(1470.0, y, 280.0, 40.0), HORIZONTAL_ALIGNMENT_RIGHT))
		y += 50.0
	canvas.add_child(ui.make_title("ПОЛУЧЕНО: +%d" % int(echo.get("total", 0)), 46, GREEN, Rect2(990.0, 718.0, 800.0, 64.0)))
	canvas.add_child(ui.make_title("Всего Эха: %d" % int(data.get("echo_balance", 0)), 28, GOLD, Rect2(990.0, 786.0, 800.0, 40.0)))
	var life: Dictionary = data.get("life", {})
	canvas.add_child(ui.make_text("Всего забегов: %d · побед: %d · лучший этаж: %d" % [int(life.get("runs", 0)), int(life.get("wins", 0)), int(life.get("best_floor", 0))], 20, Color("a89fbf"), Rect2(990.0, 830.0, 800.0, 34.0), HORIZONTAL_ALIGNMENT_CENTER))

	var tree_btn: Button = ui.make_button("ПРОКАЧАТЬ НАСЛЕДИЕ", Rect2(430.0, 940.0, 520.0, 64.0), GOLD, 32)
	tree_btn.pressed.connect(_open_tree)
	canvas.add_child(tree_btn)
	var done_btn: Button = ui.make_button("ПРОДОЛЖИТЬ", Rect2(990.0, 940.0, 500.0, 64.0), Color("c9b3f0"), 32)
	done_btn.pressed.connect(_finish)
	canvas.add_child(done_btn)

func _open_tree() -> void:
	var tree_ui: Variant = _game._architecture_modules["heritage_ui"]
	tree_ui.show_tree()

func _finish() -> void:
	if is_open():
		_overlay.queue_free()
	_overlay = null
	var cb: Callable = _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call()

func _on_gone(ov: Control) -> void:
	if _overlay == ov:
		_overlay = null
