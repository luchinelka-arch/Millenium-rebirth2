extends "res://scripts/core/game_module_base.gd"

## V81 «Карта в руке за курсором». Пока игрок тянет карту:
##   • настоящая карта в руке становится полупрозрачной (видно, откуда её взяли);
##   • над столом летит копия карты, плавно догоняет курсор и наклоняется по движению;
##   • от руки к курсору тянется светящаяся дуга-прицел; над живым врагом она краснеет,
##     карта увеличивается, а враг подсвечивается — отпусти, и карта сыграется по нему;
##   • карты без цели (блок, лечение, сила) подсвечивают Руни, когда их подняли над столом.
## Отпускание обрабатывает прежний _handle_card_drop: если цели нет — карта плавно
## возвращается в руку. Модуль ничего не меняет в правилах боя.

const LIFT_SCALE := 1.08
const AIM_SCALE := 1.18
const FOLLOW_SPEED := 18.0
const ARROW_POINTS := 24

var _ghost: Control = null
var _source: Control = null
var _arrow: Line2D = null
var _arrow_head: Polygon2D = null
var _index := -1
var _hover_enemy := -1
var _last_mouse := Vector2.ZERO
var _tilt := 0.0
var _drop_pos := Vector2(-1.0, -1.0)

func is_dragging() -> bool:
	return _ghost != null and is_instance_valid(_ghost)

## Вызывается из _process каждого кадра.
func update_drag(delta: float) -> void:
	var want: bool = bool(_game._drag_card_active) and int(_game._drag_card_index) >= 0 and int(_game._drag_card_index) < _game.hand.size()
	if want and not is_dragging():
		_begin(int(_game._drag_card_index))
	elif not want and is_dragging():
		# Перетаскивание прервали без броска (смена экрана, конец хода): копия плавно гаснет.
		_finish(false)
		return
	if not want:
		# Точка броска нужна только в том же кадре, где карту отпустили.
		_drop_pos = Vector2(-1.0, -1.0)
	if not is_dragging():
		return
	var mouse: Vector2 = _game.get_global_mouse_position()
	var card_size: Vector2 = _ghost.size * _ghost.scale
	var target_pos: Vector2 = mouse - Vector2(_ghost.size.x * 0.5, _ghost.size.y * 0.35)
	var k: float = clampf(delta * FOLLOW_SPEED, 0.0, 1.0)
	_ghost.global_position = _ghost.global_position.lerp(target_pos, k)
	# Наклон по горизонтальной скорости — карта «живая» в руке.
	var vx: float = (mouse.x - _last_mouse.x) / maxf(delta, 0.001)
	_tilt = lerpf(_tilt, clampf(vx * 0.00018, -0.22, 0.22), clampf(delta * 10.0, 0.0, 1.0))
	_ghost.rotation = _tilt
	_last_mouse = mouse
	var enemy_idx: int = _enemy_under(mouse)
	if enemy_idx != _hover_enemy:
		_set_enemy_highlight(_hover_enemy, false)
		_hover_enemy = enemy_idx
		_set_enemy_highlight(_hover_enemy, true)
	var aiming: bool = _hover_enemy >= 0
	var want_scale: float = AIM_SCALE if aiming else LIFT_SCALE
	_ghost.scale = _ghost.scale.lerp(Vector2.ONE * want_scale, clampf(delta * 12.0, 0.0, 1.0))
	_update_arrow(mouse, aiming, card_size)

func _begin(index: int) -> void:
	_index = index
	_source = _find_hand_button(index)
	if _source == null:
		return
	_ghost = _game._make_card_flight_ghost(index)
	if _ghost == null:
		return
	_ghost.name = "CardDragGhostV81"
	_ghost.pivot_offset = _ghost.size * 0.5
	_ghost.z_index = 240
	_ghost.modulate = Color(1.0, 1.0, 1.0, 0.96)
	_source.modulate.a = 0.28
	_last_mouse = _game.get_global_mouse_position()
	_tilt = 0.0
	_hover_enemy = -1
	_arrow = Line2D.new()
	_arrow.name = "CardAimArrowV81"
	_arrow.width = 7.0
	_arrow.default_color = Color(1.0, 0.86, 0.45, 0.85)
	_arrow.joint_mode = Line2D.LINE_JOINT_ROUND
	_arrow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_arrow.end_cap_mode = Line2D.LINE_CAP_ROUND
	_arrow.z_index = 235
	_arrow.z_as_relative = false
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
	_arrow.gradient = grad
	_game.add_child(_arrow)
	_arrow_head = Polygon2D.new()
	_arrow_head.name = "CardAimArrowHeadV81"
	_arrow_head.polygon = PackedVector2Array([Vector2(16, 0), Vector2(-10, -11), Vector2(-5, 0), Vector2(-10, 11)])
	_arrow_head.z_index = 236
	_arrow_head.z_as_relative = false
	_game.add_child(_arrow_head)
	_game.play_sfx(_game.sfx_card)

func _update_arrow(mouse: Vector2, aiming: bool, _card_size: Vector2) -> void:
	if _arrow == null or not is_instance_valid(_arrow):
		return
	var start: Vector2 = Vector2(_game.VW * 0.5, _game.VH - 150.0)
	if _source != null and is_instance_valid(_source):
		start = _source.global_position + Vector2(_source.size.x * 0.5, 8.0)
	var lift: float = clampf(start.distance_to(mouse) * 0.35, 40.0, 220.0)
	var ctrl: Vector2 = (start + mouse) * 0.5 + Vector2(0.0, -lift)
	var pts: PackedVector2Array = PackedVector2Array()
	for i in ARROW_POINTS + 1:
		var t: float = float(i) / float(ARROW_POINTS)
		var it: float = 1.0 - t
		pts.append(it * it * start + 2.0 * it * t * ctrl + t * t * mouse)
	_arrow.points = pts
	var col: Color = Color(1.0, 0.36, 0.30, 0.95) if aiming else Color(1.0, 0.86, 0.45, 0.80)
	if _card_unaffordable():
		col = Color(0.62, 0.62, 0.68, 0.70)
	_arrow.default_color = col
	_arrow.width = 9.0 if aiming else 6.0
	_arrow.visible = _card_needs_target() or aiming
	if _arrow_head != null and is_instance_valid(_arrow_head):
		_arrow_head.visible = _arrow.visible
		_arrow_head.color = col
		_arrow_head.position = mouse
		var dir: Vector2 = mouse - pts[maxi(0, pts.size() - 3)]
		_arrow_head.rotation = dir.angle() if dir.length() > 0.1 else -PI * 0.5

func _card_info() -> Dictionary:
	if _index < 0 or _index >= _game.hand.size():
		return {}
	return _game.card_info(str(_game.hand[_index]))

func _card_needs_target() -> bool:
	var info: Dictionary = _card_info()
	if info.is_empty():
		return false
	if bool(info.get("multi", false)):
		return false
	return info.has("dmg") or info.has("weaken_dmg") or info.has("vuln") or info.has("execute") or info.has("poison") or info.has("burn") or info.has("oil") or info.has("chill") or info.has("ignite_burst") or info.has("burn_mult")

func _card_unaffordable() -> bool:
	var info: Dictionary = _card_info()
	if info.is_empty():
		return false
	var cost: int = int(info.get("cost", 0))
	if bool(_game.all_cards_free) or bool(_game.next_card_free):
		cost = 0
	return cost > int(_game.energy)

## Индекс живого врага под точкой — ровно та же зона, что в _handle_card_drop.
## Зоны соседних врагов перекрываются, поэтому берём того, чей центр ближе к точке.
func enemy_at(point: Vector2) -> int:
	var best_index: int = -1
	var best_dist: float = INF
	for enemy_index in _game.enemies.size():
		var foe: Dictionary = _game.enemies[enemy_index]
		if int(foe.get("hp", 0)) <= 0 or not foe.has("visual") or not is_instance_valid(foe["visual"]):
			continue
		var foe_pos: Vector2 = foe["visual"].global_position
		var rect: Rect2 = Rect2(foe_pos + Vector2(-115.0, -250.0), Vector2(230.0, 280.0))
		var drop_btn = foe.get("target_button")
		if drop_btn is Control and is_instance_valid(drop_btn):
			rect = (drop_btn as Control).get_global_rect().grow(12.0)
		if rect.has_point(point):
			var dist: float = rect.get_center().distance_to(point)
			if dist < best_dist:
				best_dist = dist
				best_index = enemy_index
	return best_index

func _enemy_under(mouse: Vector2) -> int:
	return enemy_at(mouse)

func _set_enemy_highlight(enemy_index: int, on: bool) -> void:
	if enemy_index < 0 or enemy_index >= _game.enemies.size():
		return
	var foe: Dictionary = _game.enemies[enemy_index]
	if not foe.has("visual") or not is_instance_valid(foe["visual"]):
		return
	var v: CanvasItem = foe["visual"]
	v.modulate = Color(1.25, 0.92, 0.92, 1.0) if on else Color.WHITE

func _find_hand_button(index: int) -> Control:
	if _game.hand_strip == null or not is_instance_valid(_game.hand_strip):
		return null
	for child in _game.hand_strip.get_children():
		if child is Control and int(child.get_meta("hand_card_index", -1)) == index:
			return child as Control
	return null

## Убирает копию карты и прицел. played=true — карта ушла в розыгрыш (летит своя анимация).
func _finish(played: bool) -> void:
	_set_enemy_highlight(_hover_enemy, false)
	_hover_enemy = -1
	if _arrow != null and is_instance_valid(_arrow):
		_arrow.queue_free()
	_arrow = null
	if _arrow_head != null and is_instance_valid(_arrow_head):
		_arrow_head.queue_free()
	_arrow_head = null
	if _source != null and is_instance_valid(_source):
		_source.modulate.a = 1.0
	var ghost: Control = _ghost
	_ghost = null
	_source = null
	_index = -1
	if ghost == null or not is_instance_valid(ghost):
		return
	if played:
		ghost.queue_free()
		return
	# Карту отпустили мимо цели: копия плавно возвращается и исчезает.
	var back: Tween = _game.create_tween()
	back.tween_property(ghost, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	back.parallel().tween_property(ghost, "scale", Vector2.ONE * 0.92, 0.16)
	back.parallel().tween_property(ghost, "rotation", 0.0, 0.16)
	back.tween_callback(ghost.queue_free)

## Карту отпустили: запоминаем точку и убираем копию у курсора. Если карта не сыграется,
## рука перерисуется, и карта окажется на своём месте.
func release() -> void:
	_drop_pos = Vector2(-1.0, -1.0)
	if is_dragging():
		_drop_pos = _ghost.global_position
	_finish(true)

## Вызывается из play_card: точка, где отпустили карту (или (-1,-1), если карту не тащили).
func take_drop_position() -> Vector2:
	var pos: Vector2 = _drop_pos
	_drop_pos = Vector2(-1.0, -1.0)
	if is_dragging():
		pos = _ghost.global_position
		_finish(true)
	return pos

## Сброс при выходе из боя/перестройке экрана — без анимации.
func cancel() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	_finish(true)
