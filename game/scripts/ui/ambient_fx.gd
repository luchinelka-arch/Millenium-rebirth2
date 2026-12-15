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

## V91: мелкие круглые красно-оранжевые угольки (не спрайты-иконки) — для костра и кузни.
func embers(parent: Node, pos: Vector2, width: float, amount: int = 40) -> CPUParticles2D:
	var p := _base(parent, "FxEmbers", pos)
	p.texture = _soft_texture()
	p.amount = amount
	p.lifetime = 2.8
	p.preprocess = 2.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width * 0.5, 8.0)
	p.direction = Vector2(0, -1)
	p.spread = 16.0
	p.gravity = Vector2(6.0, -30.0)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.orbit_velocity_min = -0.015
	p.orbit_velocity_max = 0.015
	p.scale_amount_min = 0.40
	p.scale_amount_max = 0.85
	p.color_ramp = _gradient([Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.32, 0.10, 0.95), Color(0.75, 0.08, 0.04, 0.0)])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.emitting = true
	return p

## Медленный клубящийся дым.
func smoke(parent: Node, pos: Vector2, width: float, amount: int = 14, tint: Color = Color(0.55, 0.45, 0.65), rise: float = 26.0, size_scale: float = 1.0, density: float = 0.32, glow_add: bool = false) -> CPUParticles2D:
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
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, density), Color(tint.r, tint.g, tint.b, 0.0)])
	if glow_add:
		# V92: подсвеченный дым (сложение цвета) — заметен даже на очень тёмном фоне.
		p.material = _additive()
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
	_enrich(layer, "dark_shop")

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
	embers(layer, fire + Vector2(0, -30), 110.0, 46)
	# Фонари на стене.
	for lp in [Vector2(0.162, 0.33), Vector2(0.363, 0.555)]:
		glow(layer, Vector2(vw * lp.x, vh * lp.y), 60.0, Color("ffb35a"), 0.26)
	_enrich(layer, "campfire")

## Бой: общий слой (пепел/пылинки + туман) и ОТДЕЛЬНЫЙ набор эффектов для каждого биома.
## V86: биомы 0..9 — катакомбы, грибные гроты, ледяные пещеры, кузня, кристаллы, болото,
## небесная крепость, обитель богов, временной разлом, трон бездны.
func decorate_battle(parent: Node) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var old: Node = parent.get_node_or_null("AmbientFxLayer")
	if old != null:
		old.queue_free()
	var layer := Node2D.new()
	layer.name = "AmbientFxLayer"
	# V91: z_index = 0 — держатель уже стоит в дереве сразу после фона и виньетки; прежний −5
	# прятал все эффекты боя ПОД фоновой картинкой, поэтому в бою «ничего не было».
	layer.z_index = 0
	parent.add_child(layer)
	var biome: int = int(_game.biome_index()) if _game.has_method("biome_index") else 0
	var tint := Color("cdb8ff")
	match biome % 10:
		1: tint = Color("8fffc0")
		2: tint = Color("bfe8ff")
		3: tint = Color("ffa860")
		4: tint = Color("d9a8ff")
		5: tint = Color("b8ff7a")
		6: tint = Color("f0f4ff")
		7: tint = Color("ffe9a0")
		8: tint = Color("f0b0ff")
		9: tint = Color("ff7a7a")
	motes(layer, tint, 30, biome % 3 == 1)
	floor_mist(layer, _vh() * 0.62, Color(tint.r * 0.6, tint.g * 0.55, tint.b * 0.75), 8)
	_biome_effects(layer, biome % 10)
	_enrich_battle(layer, biome % 10)

func _biome_effects(layer: Node2D, biome: int) -> void:
	var vw := _vw()
	var vh := _vh()
	match biome:
		0:  # Катакомбы: капли с потолка, холодный дымок и мерцание факелов.
			drips(layer, Color("8fb6e8"), 16)
			glow(layer, Vector2(vw * 0.30, vh * 0.22), 90.0, Color("ffb060"), 0.26)
			glow(layer, Vector2(vw * 0.68, vh * 0.22), 90.0, Color("ffb060"), 0.26)
			# V92: дым в глубине коридора (там, где на арте синее свечение) и у пола.
			smoke(layer, Vector2(vw * 0.5, vh * 0.50), vw * 0.26, 12, Color(0.35, 0.55, 0.95), 10.0, 2.2, 0.20, true)
			smoke(layer, Vector2(vw * 0.5, vh * 0.66), vw * 0.70, 14, Color(0.62, 0.66, 0.80), 12.0, 2.6, 0.30)
			glow(layer, Vector2(vw * 0.5, vh * 0.40), 200.0, Color("4a7dff"), 0.16)
		1:  # Грибные гроты: плывущие споры и светящиеся огоньки.
			spores(layer, Color("9affc8"), 34)
			glow(layer, Vector2(vw * 0.22, vh * 0.55), 120.0, Color("4affb0"), 0.20)
			glow(layer, Vector2(vw * 0.82, vh * 0.50), 120.0, Color("4affb0"), 0.20)
		2:  # Ледяные пещеры: падающие сосульки-осколки, снег, холодный блик.
			snow(layer, 70)
			falling_shards(layer, Color("bfe8ff"), 7)
			glow(layer, Vector2(vw * 0.5, vh * 0.30), 260.0, Color("8fd0ff"), 0.14)
		3:  # Кузня бездны: стекает лава, искры и жар.
			lava_drips(layer, 12)
			sparks(layer, Vector2(vw * 0.5, vh * 0.80), vw * 0.9, 40, Color("ff7a2a"))
			glow(layer, Vector2(vw * 0.5, vh * 0.78), 360.0, Color("ff5a1a"), 0.18)
			smoke(layer, Vector2(vw * 0.5, vh * 0.75), vw * 0.8, 10, Color(0.25, 0.2, 0.2), 26.0, 1.8)
		4:  # Кристальные шахты: мерцающие блики и плывущая пыль самоцветов.
			twinkles(layer, Color("e8c8ff"), 26)
			glow(layer, Vector2(vw * 0.25, vh * 0.35), 110.0, Color("b070ff"), 0.20)
			glow(layer, Vector2(vw * 0.78, vh * 0.30), 110.0, Color("70a8ff"), 0.20)
		5:  # Проклятое болото: пузыри, болотные огни и густой зелёный туман.
			bubbles(layer, Color("b8ff7a"), 16)
			glow(layer, Vector2(vw * 0.35, vh * 0.58), 70.0, Color("a0ff50"), 0.30)
			glow(layer, Vector2(vw * 0.74, vh * 0.52), 70.0, Color("a0ff50"), 0.30)
			floor_mist(layer, vh * 0.70, Color(0.35, 0.55, 0.2), 14)
		6:  # Небесная крепость: плывущие облака и редкие молнии-вспышки.
			smoke(layer, Vector2(vw * 0.2, vh * 0.35), vw * 0.5, 7, Color(0.95, 0.97, 1.0), 12.0, 2.4)
			lightning_flash(layer, Color(0.8, 0.9, 1.0))
		7:  # Обитель богов: золотые лучи света и парящие пылинки.
			twinkles(layer, Color("ffe08a"), 30)
			glow(layer, Vector2(vw * 0.5, vh * 0.12), 420.0, Color("ffd870"), 0.22)
		8:  # Временной разлом: дрейфующие осколки времени и пульсирующие порталы.
			twinkles(layer, Color("f0b0ff"), 28)
			glow(layer, Vector2(vw * 0.5, vh * 0.40), 300.0, Color("c070ff"), 0.20)
			falling_shards(layer, Color("e0a0ff"), 6)
		9:  # Трон бездны: тлеющие угли, багровое свечение и кровавый дым.
			sparks(layer, Vector2(vw * 0.5, vh * 0.86), vw * 0.8, 34, Color("ff3a3a"))
			glow(layer, Vector2(vw * 0.5, vh * 0.55), 380.0, Color("ff2a2a"), 0.16)
			smoke(layer, Vector2(vw * 0.5, vh * 0.8), vw * 0.7, 9, Color(0.5, 0.05, 0.08), 22.0, 1.8)

## Капли, падающие с «потолка».
func drips(parent: Node, tint: Color, amount: int = 14) -> CPUParticles2D:
	var p := _base(parent, "FxDrips", Vector2(_vw() * 0.5, _vh() * 0.02))
	p.texture = _soft_texture()
	p.amount = amount
	p.lifetime = 2.4
	p.preprocess = 2.4
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(_vw() * 0.5, 4.0)
	p.direction = Vector2(0, 1)
	p.spread = 2.0
	p.gravity = Vector2(0, 260.0)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 30.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.9
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.85), Color(tint.r, tint.g, tint.b, 0.0)])
	p.emitting = true
	return p

## Стекающая лава: тяжёлые оранжевые капли с ярким хвостом.
func lava_drips(parent: Node, amount: int = 12) -> CPUParticles2D:
	var p := drips(parent, Color("ff7a1a"), amount)
	p.name = "FxLavaDrips"
	p.lifetime = 3.2
	p.preprocess = 3.2
	p.gravity = Vector2(0, 150.0)
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.7
	p.color_ramp = _gradient([Color(1.0, 0.85, 0.3, 0.0), Color(1.0, 0.55, 0.12, 0.95), Color(0.8, 0.12, 0.02, 0.0)])
	return p

## Падающие ледяные осколки/сосульки.
func falling_shards(parent: Node, tint: Color, amount: int = 7) -> CPUParticles2D:
	var p := drips(parent, tint, amount)
	p.name = "FxShards"
	p.lifetime = 2.8
	p.preprocess = 2.8
	p.gravity = Vector2(0, 420.0)
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.2
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.9), Color(1, 1, 1, 0.0)])
	return p

## Снег: медленно падает и сносится ветром.
func snow(parent: Node, amount: int = 60) -> CPUParticles2D:
	var p := _base(parent, "FxSnow", Vector2(_vw() * 0.5, -10.0))
	p.texture = _soft_texture()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(_vw() * 0.55, 4.0)
	p.direction = Vector2(0.25, 1.0)
	p.spread = 16.0
	p.gravity = Vector2(8.0, 12.0)
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 48.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color_ramp = _gradient([Color(1, 1, 1, 0.0), Color(0.92, 0.97, 1.0, 0.85), Color(1, 1, 1, 0.0)])
	p.emitting = true
	return p

## Плывущие споры (мягкий покачивающийся дрейф вверх).
func spores(parent: Node, tint: Color, amount: int = 30) -> CPUParticles2D:
	var p := motes(parent, tint, amount, false)
	p.name = "FxSpores"
	p.lifetime = 11.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector2(4.0, -8.0)
	return p

## Пузыри, поднимающиеся со дна болота.
func bubbles(parent: Node, tint: Color, amount: int = 14) -> CPUParticles2D:
	var p := _base(parent, "FxBubbles", Vector2(_vw() * 0.5, _vh() * 0.78))
	p.texture = _soft_texture()
	p.amount = amount
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(_vw() * 0.5, 20.0)
	p.direction = Vector2(0, -1)
	p.spread = 10.0
	p.gravity = Vector2(0, -8.0)
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 34.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.9
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.55), Color(tint.r, tint.g, tint.b, 0.0)])
	p.emitting = true
	return p

## Мерцающие точки: кристаллы, звёзды, осколки времени.
func twinkles(parent: Node, tint: Color, amount: int = 24) -> CPUParticles2D:
	var p := motes(parent, tint, amount, false)
	p.name = "FxTwinkles"
	p.lifetime = 3.2
	p.preprocess = 3.2
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 6.0
	p.scale_amount_min = 0.9
	p.scale_amount_max = 2.0
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(1, 1, 1, 0.95), Color(tint.r, tint.g, tint.b, 0.0)])
	return p

## Редкая вспышка молнии на всём экране (небесная крепость).
func lightning_flash(parent: Node, tint: Color) -> void:
	var flash := ColorRect.new()
	flash.name = "FxLightning"
	flash.size = Vector2(_vw(), _vh() * 0.7)
	flash.color = Color(tint.r, tint.g, tint.b, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Node2D.new()
	holder.add_child(flash)
	parent.add_child(holder)
	var tw: Tween = flash.create_tween().set_loops()
	tw.tween_interval(randf_range(4.0, 8.0))
	tw.tween_property(flash, "color:a", 0.28, 0.05)
	tw.tween_property(flash, "color:a", 0.04, 0.08)
	tw.tween_property(flash, "color:a", 0.20, 0.04)
	tw.tween_property(flash, "color:a", 0.0, 0.35)

## Дыхание и свет для спрайтов: лёгкая «пульсация» масштаба, чтобы статичные существа казались живыми.
func breathe(node: CanvasItem, amount: float = 0.018, period: float = 2.6) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_meta("fx_breathing"):
		return
	node.set_meta("fx_breathing", true)
	var base_scale: Vector2 = node.get("scale") if node.get("scale") != null else Vector2.ONE
	var tw: Tween = node.create_tween().set_loops()
	tw.tween_property(node, "scale", base_scale * Vector2(1.0 - amount * 0.5, 1.0 + amount), period * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "scale", base_scale, period * 0.5).set_trans(Tween.TRANS_SINE)

## Лёгкое парение предмета/значка: вверх-вниз.
func hover(node: CanvasItem, amplitude: float = 4.0, period: float = 2.2) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_meta("fx_hovering"):
		return
	node.set_meta("fx_hovering", true)
	var base_y: float = float(node.position.y)
	var tw: Tween = node.create_tween().set_loops()
	tw.tween_property(node, "position:y", base_y - amplitude, period * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:y", base_y, period * 0.5).set_trans(Tween.TRANS_SINE)

## Тёплый мерцающий свет возле объекта (фонарь, свеча, сундук).
func add_light(parent: Node, pos: Vector2, radius: float, col: Color, strength: float = 0.3) -> Sprite2D:
	return glow(parent, pos, radius, col, strength)

## Лавка странника: тёплый свет ламп, пылинки в лучах и лёгкий дым трубки.
func decorate_shop(overlay: Control) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	var layer := _layer(overlay, 1)
	var vw := _vw()
	var vh := _vh()
	# V91: без лучей — тёплый свет ламп и стелющийся табачный/ладанный дым.
	glow(layer, Vector2(vw * 0.18, vh * 0.30), 150.0, Color("ffc070"), 0.22)
	glow(layer, Vector2(vw * 0.36, vh * 0.20), 110.0, Color("ffb050"), 0.18)
	smoke(layer, Vector2(vw * 0.22, vh * 0.56), 50.0, 9, Color(0.72, 0.66, 0.62), 22.0, 1.1)   # трубка торговца
	smoke(layer, Vector2(vw * 0.80, vh * 0.70), 90.0, 8, Color(0.62, 0.56, 0.60), 16.0, 1.4)   # курильница
	floor_mist(layer, vh * 0.86, Color(0.55, 0.48, 0.46), 10)
	_enrich(layer, "shop")

## Сундук/сокровищница: золотое сияние, поднимающиеся искры.
func decorate_chest(overlay: Control) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	var layer := _layer(overlay, 1)
	var vw := _vw()
	var vh := _vh()
	glow(layer, Vector2(vw * 0.5, vh * 0.62), 300.0, Color("ffd060"), 0.24)
	sparks(layer, Vector2(vw * 0.5, vh * 0.66), 220.0, 30, Color("ffd45a"))
	twinkles(layer, Color("fff0b0"), 22)
	_enrich(layer, "chest")

## Событие: пыль и мерцание свечей/лучей над свитком.
func decorate_event(overlay: Control) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	var layer := _layer(overlay, 1)
	glow(layer, Vector2(_vw() * 0.5, _vh() * 0.5), 460.0, Color("a070ff"), 0.10)
	motes(layer, Color("d6b8ff"), 22)
	_enrich(layer, "event")

## Карта мира: дрейф пылинок и мягкий свет по цвету биома.
func decorate_map(map_layer: Control) -> void:
	if map_layer == null or not is_instance_valid(map_layer):
		return
	if map_layer.get_node_or_null("AmbientFxLayer") != null:
		return
	var layer := Node2D.new()
	layer.name = "AmbientFxLayer"
	map_layer.add_child(layer)
	# Вызывается отложенно: фон карты уже добавлен, ставим частицы сразу над ним (под узлами и текстом).
	if map_layer.get_child_count() > 2:
		map_layer.move_child(layer, 1)
	var biome: int = int(_game.biome_index()) if _game.has_method("biome_index") else 0
	var tint := Color("d6b8ff")
	match biome % 10:
		1: tint = Color("8fffc0")
		2: tint = Color("bfe8ff")
		3: tint = Color("ffa860")
		4: tint = Color("e0b0ff")
		5: tint = Color("b8ff7a")
		6: tint = Color("f0f4ff")
		7: tint = Color("ffe9a0")
		8: tint = Color("f0b0ff")
		9: tint = Color("ff7a7a")
	motes(layer, tint, 26, biome % 3 == 1)
	_enrich(layer, "map")
	if biome % 10 == 2:
		snow(layer, 40)
	elif biome % 10 == 3:
		sparks(layer, Vector2(_vw() * 0.5, _vh() * 0.98), _vw() * 0.8, 24, Color("ff7a2a"))


# ======================================================================
# V90: «живые сцены» — эффекты на рисованных текстурах (assets/ui/fx/):
# угольки, светлячки, руны, звёзды, пепел, блуждающие огни, кровавые искры, иней,
# дрейфующий туман и лучи света. Всё аддитивно, под интерфейсом, мышь не ловит.
# ======================================================================
const FX_DIR := "res://assets/ui/fx/"
var _fx_cache: Dictionary = {}
var _add_mat: CanvasItemMaterial = null

func _fx_tex(fx_name: String) -> Texture2D:
	if _fx_cache.has(fx_name):
		return _fx_cache[fx_name]
	var path := FX_DIR + fx_name + ".png"
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_fx_cache[fx_name] = t
	return t

func _additive() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat

## Рисованные частицы по всей области: kind — ember/firefly/wisp/rune/star/ash/willo/blood/frost.
## dir: "up" — поднимаются, "down" — падают, "drift" — парят и мерцают.
func art_particles(parent: Node, kind: String, rect: Rect2, amount: int = 18, dir: String = "drift", size_k: float = 1.0, tint: Color = Color.WHITE) -> CPUParticles2D:
	var tex := _fx_tex("p_" + kind)
	var p := _base(parent, "FxArt_" + kind, rect.get_center())
	p.texture = tex if tex != null else _soft_texture()
	p.material = _additive()
	p.amount = amount
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	match dir:
		"up":
			p.lifetime = 5.0
			p.direction = Vector2(0.1, -1)
			p.spread = 25.0
			p.gravity = Vector2(4.0, -14.0)
			p.initial_velocity_min = 14.0
			p.initial_velocity_max = 46.0
		"down":
			p.lifetime = 8.0
			p.direction = Vector2(0.25, 1)
			p.spread = 20.0
			p.gravity = Vector2(6.0, 10.0)
			p.initial_velocity_min = 12.0
			p.initial_velocity_max = 36.0
			p.angular_velocity_min = -60.0
			p.angular_velocity_max = 60.0
		_:
			p.lifetime = 7.0
			p.direction = Vector2(1, -0.3)
			p.spread = 180.0
			p.gravity = Vector2(0, -2.0)
			p.initial_velocity_min = 3.0
			p.initial_velocity_max = 14.0
	p.preprocess = p.lifetime
	p.scale_amount_min = 0.22 * size_k
	p.scale_amount_max = 0.55 * size_k
	p.color_ramp = _gradient([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.95), Color(tint.r, tint.g, tint.b, 0.85), Color(tint.r, tint.g, tint.b, 0.0)])
	p.emitting = true
	return p

## Дрейфующая полоса тумана: два спрайта бесшовно едут по горизонтали.
func fog_drift(parent: Node, y: float, tint: Color, alpha: float = 0.35, speed: float = 18.0, height: float = 0.0) -> Node2D:
	var tex := _fx_tex("fog_band")
	var holder := Node2D.new()
	holder.name = "FxFogDrift"
	parent.add_child(holder)
	if tex == null:
		return holder
	var w := _vw() * 1.2
	var h := height if height > 0.0 else _vh() * 0.38
	var sc := Vector2(w / float(tex.get_width()), h / float(tex.get_height()))
	for i in range(2):
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.material = _additive()
		s.scale = sc
		s.modulate = Color(tint.r, tint.g, tint.b, alpha)
		s.position = Vector2(-_vw() * 0.1 + float(i) * w, y - h * 0.5)
		if i == 1:
			s.flip_h = true
		holder.add_child(s)
	var dur: float = w / maxf(speed, 1.0)
	var tw: Tween = holder.create_tween().set_loops()
	tw.tween_property(holder, "position:x", -w, dur).from(0.0)
	# лёгкое «дыхание» плотности
	var tw2: Tween = holder.create_tween().set_loops()
	tw2.tween_property(holder, "modulate:a", 0.7, randf_range(3.0, 5.0)).set_trans(Tween.TRANS_SINE)
	tw2.tween_property(holder, "modulate:a", 1.0, randf_range(3.0, 5.0)).set_trans(Tween.TRANS_SINE)
	return holder

## Лучи света сверху (окна, разломы, божественный свет): медленно пульсируют и чуть качаются.
func god_rays(parent: Node, pos: Vector2, width: float, tint: Color, strength: float = 0.35, flip: bool = false) -> Sprite2D:
	var tex := _fx_tex("god_rays")
	var s := Sprite2D.new()
	s.name = "FxGodRays"
	if tex == null:
		return s
	s.texture = tex
	s.centered = false
	s.flip_h = flip
	s.material = _additive()
	var k := width / float(tex.get_width())
	s.scale = Vector2(k, k)
	s.position = pos
	s.modulate = Color(tint.r, tint.g, tint.b, strength)
	parent.add_child(s)
	var tw: Tween = s.create_tween().set_loops()
	tw.tween_property(s, "modulate:a", strength * 0.55, randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "modulate:a", strength, randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)
	var tw2: Tween = s.create_tween().set_loops()
	tw2.tween_property(s, "skew", 0.04, 6.0).set_trans(Tween.TRANS_SINE)
	tw2.tween_property(s, "skew", -0.04, 6.0).set_trans(Tween.TRANS_SINE)
	return s

## Виньетка-«дыхание»: края экрана медленно темнеют и светлеют (живой свет факела).
func breathing_vignette(parent: Node, tint: Color = Color(0.05, 0.02, 0.08), strength: float = 0.35) -> void:
	var tex := _puff_texture()
	for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var s := Sprite2D.new()
		s.texture = tex
		s.position = Vector2(_vw() * corner.x, _vh() * corner.y)
		s.scale = Vector2.ONE * (_vh() * 0.9 / 32.0)
		s.modulate = Color(tint.r, tint.g, tint.b, strength)
		parent.add_child(s)
		var tw: Tween = s.create_tween().set_loops()
		tw.tween_property(s, "modulate:a", strength * 0.6, randf_range(2.0, 3.5)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", strength, randf_range(2.0, 3.5)).set_trans(Tween.TRANS_SINE)

func _full_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(_vw(), _vh()))

## Общие пресеты для экранов меню: title, hall, archive, vows, trials, summary.
func decorate_screen(overlay: Node, preset: String = "title", after_index: int = 0) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	if overlay.get_node_or_null("AmbientFxScreen") != null:
		return
	var layer := Node2D.new()
	layer.name = "AmbientFxScreen"
	overlay.add_child(layer)
	# Сразу над фоном: after_index — номер ребёнка-фона (−1 — поверх всего, для модалок без фона).
	if after_index >= 0 and after_index + 1 < overlay.get_child_count():
		overlay.move_child(layer, after_index + 1)
	var vw := _vw()
	var vh := _vh()
	var full := _full_rect()
	match preset:
		"title":
			god_rays(layer, Vector2(-vw * 0.05, -vh * 0.05), vw * 0.75, Color("ffd890"), 0.30)
			fog_drift(layer, vh * 0.86, Color("b8a0e0"), 0.40, 16.0)
			fog_drift(layer, vh * 0.70, Color("8a70c0"), 0.22, 9.0)
			art_particles(layer, "ember", Rect2(0, vh * 0.75, vw, vh * 0.25), 22, "up", 0.9)
			art_particles(layer, "firefly", full, 14, "drift", 0.8)
			art_particles(layer, "rune", Rect2(vw * 0.1, vh * 0.2, vw * 0.8, vh * 0.6), 5, "drift", 0.7, Color(1, 1, 1, 0.7))
		"hall":
			fog_drift(layer, vh * 0.92, Color("a088d0"), 0.30, 10.0)
			art_particles(layer, "firefly", full, 18, "drift", 0.8)
			art_particles(layer, "rune", full, 6, "drift", 0.6, Color(1, 1, 1, 0.6))
		"archive":
			art_particles(layer, "ash", full, 16, "down", 0.7, Color(1, 1, 1, 0.6))
			art_particles(layer, "firefly", full, 8, "drift", 0.6)
		"vows":
			fog_drift(layer, vh * 0.88, Color("c060a0"), 0.30, 12.0)
			art_particles(layer, "blood", Rect2(0, vh * 0.6, vw, vh * 0.4), 14, "up", 0.8)
			art_particles(layer, "rune", full, 7, "drift", 0.7, Color(1, 0.7, 0.8, 0.7))
		"trials":
			fog_drift(layer, vh * 0.9, Color("9070d0"), 0.32, 14.0)
			art_particles(layer, "wisp", full, 10, "drift", 0.8)
			art_particles(layer, "star", full, 12, "drift", 0.6)
		"summary":
			art_particles(layer, "ember", Rect2(0, vh * 0.7, vw, vh * 0.3), 18, "up", 0.8)
			art_particles(layer, "ash", full, 14, "down", 0.7, Color(1, 1, 1, 0.6))
			fog_drift(layer, vh * 0.9, Color("806090"), 0.28, 10.0)
		_:
			art_particles(layer, "firefly", full, 12, "drift", 0.7)

## Дополнительный слой для сцен локаций (вызывается из decorate_* выше): туман + рисованные частицы.
func _enrich(layer: Node, preset: String) -> void:
	var vw := _vw()
	var vh := _vh()
	var full := _full_rect()
	match preset:
		"shop":
			fog_drift(layer, vh * 0.90, Color("b09a88"), 0.30, 6.0, vh * 0.22)
			fog_drift(layer, vh * 0.62, Color("9a8a80"), 0.14, 4.0, vh * 0.30)
		"dark_shop":
			fog_drift(layer, vh * 0.90, Color("9050c0"), 0.34, 11.0)
			art_particles(layer, "willo", Rect2(0, vh * 0.3, vw, vh * 0.6), 7, "drift", 0.8)
			art_particles(layer, "wisp", full, 8, "drift", 0.7)
		"campfire":
			# V91: только дым у земли — никаких рисованных «огоньков»-спрайтов.
			fog_drift(layer, vh * 0.92, Color("806070"), 0.22, 7.0)
		"chest":
			god_rays(layer, Vector2(vw * 0.2, -vh * 0.1), vw * 0.6, Color("ffd060"), 0.30)
			art_particles(layer, "star", Rect2(vw * 0.3, vh * 0.4, vw * 0.4, vh * 0.4), 14, "drift", 0.7, Color("ffe8a0"))
		"event":
			god_rays(layer, Vector2(vw * 0.2, -vh * 0.12), vw * 0.65, Color("c8a8ff"), 0.18)
			fog_drift(layer, vh * 0.9, Color("8a70c0"), 0.26, 10.0)
			art_particles(layer, "rune", full, 5, "drift", 0.6, Color(1, 1, 1, 0.6))
			art_particles(layer, "firefly", full, 8, "drift", 0.6)
		"map":
			fog_drift(layer, vh * 0.85, Color("8a78b0"), 0.22, 8.0)
			fog_drift(layer, vh * 0.25, Color("6a5890"), 0.14, 5.0)
			art_particles(layer, "firefly", full, 10, "drift", 0.6)

## Бой: к частицам биома добавляем туман, лучи и «свои» рисованные частицы.
func _enrich_battle(layer: Node, biome: int) -> void:
	# V91: свой дым/туман и «свои» частицы у каждой локации; огня нет там, где ему не место.
	var vw := _vw()
	var vh := _vh()
	var full := _full_rect()
	var fog_tint := Color("8a78b0")
	var kind := "ash"
	var kdir := "down"
	var rays := Color(0, 0, 0, 0)
	var smoke_tint := Color(0.45, 0.42, 0.55)
	var embers_on := false
	match biome:
		0: fog_tint = Color("7a8098"); kind = "ash"; smoke_tint = Color(0.42, 0.42, 0.50)                 # катакомбы: пыль и сырой дым
		1: fog_tint = Color("50b080"); kind = "willo"; kdir = "drift"; smoke_tint = Color(0.35, 0.60, 0.45) # грибные гроты: споровый туман
		2: fog_tint = Color("a0c8f0"); kind = "frost"; smoke_tint = Color(0.70, 0.82, 0.95)                 # лёд: морозная дымка, без огня
		3: fog_tint = Color("905040"); kind = "ember"; kdir = "up"; smoke_tint = Color(0.40, 0.30, 0.30); embers_on = true # кузня
		4: fog_tint = Color("9070d0"); kind = "star"; kdir = "drift"; smoke_tint = Color(0.55, 0.45, 0.80)
		5: fog_tint = Color("60a040"); kind = "willo"; kdir = "drift"; smoke_tint = Color(0.40, 0.55, 0.35) # болото: гнилой туман
		6: fog_tint = Color("e0e8ff"); kind = "star"; kdir = "drift"; rays = Color("f0f4ff"); smoke_tint = Color(0.85, 0.88, 0.95) # облака
		7: fog_tint = Color("f0d890"); kind = "firefly"; kdir = "drift"; rays = Color("ffe090"); smoke_tint = Color(0.85, 0.78, 0.60)
		8: fog_tint = Color("b070e0"); kind = "wisp"; kdir = "drift"; smoke_tint = Color(0.60, 0.45, 0.80)
		9: fog_tint = Color("a03040"); kind = "blood"; kdir = "up"; smoke_tint = Color(0.45, 0.20, 0.25); embers_on = true
	if rays.a > 0.0:
		god_rays(layer, Vector2(vw * 0.1, -vh * 0.1), vw * 0.7, rays, 0.16)
	# Два слоя клубящегося дыма у пола по краям арены (не закрывают врагов в центре).
	smoke(layer, Vector2(vw * 0.12, vh * 0.66), vw * 0.24, 12, smoke_tint, 14.0, 2.4, 0.38)
	smoke(layer, Vector2(vw * 0.88, vh * 0.66), vw * 0.24, 12, smoke_tint, 14.0, 2.4, 0.38)
	fog_drift(layer, vh * 0.70, fog_tint, 0.30, 12.0, vh * 0.30)
	fog_drift(layer, vh * 0.48, fog_tint, 0.12, 6.0, vh * 0.25)
	art_particles(layer, kind, full, 16, kdir, 0.75)
	if biome == 2:
		snow(layer, 70)
	if embers_on:
		embers(layer, Vector2(vw * 0.5, vh * 0.78), vw * 0.9, 30)
