extends "res://scripts/core/game_module_base.gd"

## V85: атмосферные частицы для локаций — дым тёмной лавки, искры и дым костра,
## пылинки и пепел в бою. Всё на CPUParticles2D (работает и на слабых ПК, и в
## Compatibility-рендере). Частицы рисуются ПОД интерфейсом и не ловят мышь.
## Позиции заданы в долях экрана, т.к. фоны растягиваются на весь экран.

var _soft_tex: Texture2D = null
var _puff_tex: Texture2D = null

func _soft_texture() -> Texture2D:
	if _soft_tex != null:
		return _soft_tex
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in range(8):
		for x in range(8):
			var d := Vector2(float(x) - 3.5, float(y) - 3.5).length()
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d / 4.0, 0.0, 1.0)))
	_soft_tex = ImageTexture.create_from_image(img)
	return _soft_tex

## Мягкое «облачко» 64×64 для дыма: радиальный спад прозрачности.
func _puff_texture() -> Texture2D:
	if _puff_tex != null:
		return _puff_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := float(n - 1) * 0.5
	for y in range(n):
		for x in range(n):
			var d := Vector2(float(x) - c, float(y) - c).length() / c
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * 0.55))
	_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex

func _gradient(colors: Array) -> Gradient:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / float(maxi(1, colors.size() - 1)))
		cols.append(colors[i])
	g.offsets = offsets
	g.colors = cols
	return g

func _base(parent: Node, fx_name: String, pos: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = fx_name
	p.position = pos
	p.local_coords = false
	p.z_index = 0
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(p)
	return p

func _vw() -> float:
	return float(_game.VW)

func _vh() -> float:
	return float(_game.VH)

## Поднимающиеся искры (костёр, свечи).
func sparks(parent: Node, pos: Vector2, width: float, amount: int = 36, col: Color = Color("ffb04a")) -> CPUParticles2D:
	var p := _base(parent, "FxSparks", pos)
	p.texture = _soft_texture()
	p.amount = amount
	p.lifetime = 2.2
	p.preprocess = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width * 0.5, 6.0)
	p.direction = Vector2(0, -1)
	p.spread = 22.0
	p.gravity = Vector2(0, -38.0)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.orbit_velocity_min = -0.02
	p.orbit_velocity_max = 0.02
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.95
	p.color_ramp = _gradient([Color(1.0, 0.95, 0.7, 1.0), col, Color(col.r, col.g * 0.4, 0.05, 0.0)])
	p.emitting = true
	return p

## Медленный клубящийся дым.
func smoke(parent: Node, pos: Vector2, width: float, amount: int = 14, tint: Color = Color(0.55, 0.45, 0.65), rise: float = 26.0, size_scale: float = 1.0) -> CPUParticles2D:
	var p := _base(parent, "FxSmoke", pos)
	p.texture = _puff_texture()
	p.amount = amount
	p.lifetime = 6.5
	p.preprocess = 6.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width * 0.5, 10.0)
	p.direction = Vector2(0.15, -1)
	p.spread = 18.0
	p.gravity = Vector2(4.0, -rise * 0.25)
	p.initial_velocity_min = rise * 0.6
	p.initial_velocity_max = rise
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	p.scale_amount_min = 1.4 * size_scale
	p.scale_amount_max = 3.2 * size_scale
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.35))
	curve.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = curve
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.32), Color(tint.r, tint.g, tint.b, 0.0)])
	p.emitting = true
	return p

## Низкий стелющийся туман по полу.
func floor_mist(parent: Node, y: float, tint: Color, amount: int = 10) -> CPUParticles2D:
	var p := _base(parent, "FxMist", Vector2(_vw() * 0.5, y))
	p.texture = _puff_texture()
	p.amount = amount
	p.lifetime = 12.0
	p.preprocess = 10.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(_vw() * 0.55, 30.0)
	p.direction = Vector2(1, 0)
	p.spread = 10.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 22.0
	p.scale_amount_min = 5.0
	p.scale_amount_max = 9.0
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.22), Color(tint.r, tint.g, tint.b, 0.0)])
	p.emitting = true
	return p

## Пылинки/пепел, плавающие по всему экрану.
func motes(parent: Node, tint: Color, amount: int = 40, falling: bool = false) -> CPUParticles2D:
	var p := _base(parent, "FxMotes", Vector2(_vw() * 0.5, _vh() * 0.5))
	p.texture = _soft_texture()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(_vw() * 0.5, _vh() * 0.5)
	p.direction = Vector2(0.3, 1.0) if falling else Vector2(0.2, -1.0)
	p.spread = 40.0
	p.gravity = Vector2(3.0, 6.0) if falling else Vector2(2.0, -3.0)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 16.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.7
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.75), Color(tint.r, tint.g, tint.b, 0.0)])
	p.emitting = true
	return p

## Мерцающий тёплый ореол источника света (плавная пульсация, не ColorRect-квадрат).
func glow(parent: Node, pos: Vector2, radius: float, col: Color, strength: float = 0.28) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "FxGlow"
	s.texture = _puff_texture()
	s.position = pos
	s.scale = Vector2.ONE * (radius / 32.0)
	s.modulate = Color(col.r, col.g, col.b, strength)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = mat
	parent.add_child(s)
	var tw: Tween = s.create_tween().set_loops()
	tw.tween_property(s, "modulate:a", strength * 1.45, randf_range(0.35, 0.7)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "modulate:a", strength * 0.75, randf_range(0.35, 0.7)).set_trans(Tween.TRANS_SINE)
	return s

## Слой эффектов: Node2D сразу после фона, чтобы частицы были под кнопками и текстом.
func _layer(overlay: Control, after_index: int) -> Node2D:
	var layer := Node2D.new()
	layer.name = "AmbientFxLayer"
	overlay.add_child(layer)
	if after_index >= 0 and after_index < overlay.get_child_count():
		overlay.move_child(layer, mini(after_index + 1, overlay.get_child_count() - 1))
	return layer

## Тёмная лавка: дым у пола справа, курильница, мерцание свечей и зелёный «ядовитый» дымок.
func decorate_dark_shop(overlay: Control) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	var layer := _layer(overlay, 2)
	var vw := _vw()
	var vh := _vh()
	floor_mist(layer, vh * 0.86, Color(0.55, 0.30, 0.75), 12)
	smoke(layer, Vector2(vw * 0.66, vh * 0.92), vw * 0.18, 12, Color(0.55, 0.32, 0.72), 22.0, 1.6)
	smoke(layer, Vector2(vw * 0.06, vh * 0.50), 26.0, 8, Color(0.75, 0.62, 0.85), 30.0, 0.7)   # курильница
	smoke(layer, Vector2(vw * 0.47, vh * 0.27), 14.0, 6, Color(0.45, 0.85, 0.45), 24.0, 0.45)  # зелёные свечи
	for c in [Vector2(0.025, 0.07), Vector2(0.06, 0.07), Vector2(0.455, 0.29), Vector2(0.483, 0.31), Vector2(0.51, 0.45), Vector2(0.045, 0.33)]:
		var cp := Vector2(vw * c.x, vh * c.y)
		var col: Color = Color("6dff7a") if (c.x > 0.44 and c.x < 0.49) else Color("c57bff")
		glow(layer, cp, 46.0, col, 0.30)
	glow(layer, Vector2(vw * 0.125, vh * 0.52), 70.0, Color("b368ff"), 0.34)  # хрустальный шар
	motes(layer, Color("d6a8ff"), 26)

## Костёр: искры, дым, тёплый ореол, светлячки-угольки по площади.
func decorate_campfire(overlay: Control) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	var layer := _layer(overlay, 1)
	var vw := _vw()
	var vh := _vh()
	var fire := Vector2(vw * 0.505, vh * 0.74)
	glow(layer, fire + Vector2(0, -20), 220.0, Color("ff8a2a"), 0.30)
	glow(layer, fire + Vector2(0, -10), 110.0, Color("ffd27a"), 0.32)
	smoke(layer, fire + Vector2(0, -90), 60.0, 14, Color(0.42, 0.36, 0.48), 34.0, 1.3)
	sparks(layer, fire + Vector2(0, -24), 90.0, 44, Color("ff9a3a"))
	# Фонари на стене.
	for lp in [Vector2(0.162, 0.33), Vector2(0.363, 0.555)]:
		glow(layer, Vector2(vw * lp.x, vh * lp.y), 60.0, Color("ffb35a"), 0.26)
	motes(layer, Color("ffcf8a"), 22)

## Бой: медленный пепел и пылинки + лёгкий туман у пола. Цвет — по биому.
func decorate_battle(parent: Node) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var old: Node = parent.get_node_or_null("AmbientFxLayer")
	if old != null:
		return
	var layer := Node2D.new()
	layer.name = "AmbientFxLayer"
	layer.z_index = -5
	parent.add_child(layer)
	var tint := Color("cdb8ff")
	var biome: int = int(_game.biome_index()) if _game.has_method("biome_index") else 0
	match biome % 4:
		1: tint = Color("ffb27a")
		2: tint = Color("9fe0ff")
		3: tint = Color("ff7a9a")
	motes(layer, tint, 34, biome % 2 == 1)
	floor_mist(layer, _vh() * 0.62, Color(tint.r * 0.6, tint.g * 0.55, tint.b * 0.75), 8)
