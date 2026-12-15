extends "res://scripts/core/game_module_base.gd"
## V92: прогрев «тяжёлых» эффектов, чтобы первый бросок кубиков и первое сжигание не подтормаживали.
## Причина рывка: при первом показе движок грузит текстуры граней, собирает 3D-сцену кубика
## и компилирует шейдеры (3D-материалы, огонь сжигания, частицы). Здесь это делается заранее —
## один раз за запуск, в начале первого боя, невидимо (почти нулевая прозрачность за краем экрана).

const DieScript = preload("res://scripts/ui/d6_die.gd")
var _done: bool = false
var _running: bool = false

func warm_up() -> void:
	if _done or _running:
		return
	if _game == null or not (_game is Node) or not _game.is_inside_tree():
		return
	_running = true
	var holder := Control.new()
	holder.name = "FxWarmup"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# За краем экрана и почти прозрачный: на рендер попадает, игрок не видит.
	holder.position = Vector2(-600.0, -600.0)
	holder.modulate = Color(1, 1, 1, 0.01)
	holder.z_index = -100
	_game.add_child(holder)
	# 1) Кубик D6: текстуры граней, 3D-сцена, материалы, свет — компилируются сейчас.
	var die: Control = DieScript.new()
	die.size = Vector2(124.0, 124.0)
	holder.add_child(die)
	# 2) Огонь сжигания: шейдер растворения + частицы угольков и пепла.
	var bfx: Variant = _game._architecture_modules.get("card_burn_fx")
	if bfx != null:
		var dummy := ColorRect.new()
		dummy.color = Color(0.3, 0.2, 0.4, 1.0)
		dummy.size = Vector2(186.0, 260.0)
		dummy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(dummy)
		bfx.prepare()
		bfx.burn(dummy, Color("ff8a2a"), true)
	# 3) Круглая маска иконок (выбор предка, Колесо предков).
	var hall: Variant = _game._architecture_modules.get("hall_ui")
	if hall != null and hall.has_method("circle_shader"):
		var ic := TextureRect.new()
		ic.texture = _game._make_radial_texture(16, Color.WHITE, Color.WHITE) if _game.has_method("_make_radial_texture") else null
		var sm := ShaderMaterial.new()
		sm.shader = hall.circle_shader()
		ic.material = sm
		ic.size = Vector2(16, 16)
		holder.add_child(ic)
	# 4) Звуки: файл горения и фон текущей локации — в память заранее.
	var amb: Variant = _game._architecture_modules.get("battle_ambience")
	if amb != null and _game.has_method("biome_index"):
		amb.preload_biome(int(_game.biome_index()))
	# Даём движку отрисовать несколько кадров, затем убираем.
	for _f in 6:
		await _game.get_tree().process_frame
	if is_instance_valid(die):
		die.call("roll_to", 3, 0.2)
	for _f2 in 30:
		await _game.get_tree().process_frame
	if is_instance_valid(holder):
		holder.queue_free()
	_done = true
	_running = false
