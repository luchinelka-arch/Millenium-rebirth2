extends "res://scripts/core/game_module_base.gd"
## V91: эффект сжигания карты — край пламени «прожигает» карту снизу вверх (шейдер растворения),
## по кромке летят угольки, сверху поднимается пепел и дымок; играет звук горения.

const BURN_SHADER_LINES := [
	"shader_type canvas_item;",
	"uniform float progress : hint_range(0.0, 1.0) = 0.0;",
	"uniform float edge = 0.08;",
	"uniform vec4 edge_color : source_color = vec4(1.0, 0.55, 0.12, 1.0);",
	"uniform vec4 char_color : source_color = vec4(0.18, 0.06, 0.02, 1.0);",
	"float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }",
	"float noise(vec2 p) {",
	"\tvec2 i = floor(p); vec2 f = fract(p);",
	"\tvec2 u = f * f * (3.0 - 2.0 * f);",
	"\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);",
	"}",
	"void fragment() {",
	"\tvec4 c = texture(TEXTURE, UV) * COLOR;",
	"\tfloat n = noise(UV * 9.0) * 0.55 + noise(UV * 23.0) * 0.25;",
	"\tfloat h = (1.0 - UV.y) * 0.75 + n * 0.45;       // горит снизу вверх с рваным краем",
	"\tfloat t = progress * 1.35 - 0.1;",
	"\tif (h < t) { discard; }",
	"\tfloat d = h - t;",
	"\tif (d < edge) {",
	"\t\tfloat k = d / edge;",
	"\t\tc.rgb = mix(edge_color.rgb * 1.6, mix(char_color.rgb, c.rgb, 0.4), k);",
	"\t} else if (d < edge * 2.5) {",
	"\t\tc.rgb = mix(char_color.rgb, c.rgb, (d - edge) / (edge * 1.5));",
	"\t}",
	"\tCOLOR = c;",
	"}",
]

var _shader: Shader = null
var _sfx: AudioStreamWAV = null

func _burn_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = "\n".join(PackedStringArray(BURN_SHADER_LINES))
	return _shader

## Треск и шипение огня ~0.9 с (шум с огибающей + щелчки).
func burn_sound() -> AudioStreamWAV:
	if _sfx != null:
		return _sfx
	var sr := 22050
	var n := int(sr * 0.95)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lp := 0.0
	for i in n:
		var tt: float = float(i) / float(sr)
		var env: float = minf(1.0, tt * 14.0) * exp(-2.6 * tt)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.82 + white * 0.18                          # «шипение» — мягкий шум
		var whoosh: float = lp * 0.55 * env
		var crack := 0.0
		if rng.randf() < 0.0035:
			crack = rng.randf_range(0.5, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0)
		var tone: float = 0.10 * sin(TAU * (140.0 + 60.0 * tt) * tt) * env   # низкий гул пламени
		out[i] = whoosh + tone + crack * exp(-1.5 * tt)
	# Щелчки коротко затухают.
	for i in range(1, n):
		if absf(out[i]) > 0.45:
			for k in range(1, 30):
				if i + k < n:
					out[i + k] += out[i] * exp(-float(k) * 0.25) * 0.5
	_sfx = _game.wav_from_samples(out)
	return _sfx

## Сжигание: ghost — копия карты (Control). Возвращает сразу; узел сам удалится.
func burn(ghost: Control, tint: Color = Color("ff8a2a")) -> void:
	if ghost == null or not is_instance_valid(ghost):
		return
	_game.play_sfx(burn_sound(), 2.0)
	_last_flash_ms = Time.get_ticks_msec()
	var mat := ShaderMaterial.new()
	mat.shader = _burn_shader()
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("edge_color", Color(tint.r, tint.g * 0.8, tint.b * 0.4, 1.0))
	_apply_material(ghost, mat)
	var sz: Vector2 = ghost.size * ghost.scale
	# Угольки по кромке пламени.
	var embers := CPUParticles2D.new()
	embers.texture = _dot()
	embers.amount = 46
	embers.lifetime = 0.9
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(sz.x * 0.5, 4.0)
	embers.direction = Vector2(0, -1)
	embers.spread = 35.0
	embers.gravity = Vector2(0, -60)
	embers.initial_velocity_min = 30.0
	embers.initial_velocity_max = 110.0
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.2
	embers.color_ramp = _ramp([Color(1, 0.95, 0.6, 1), Color(1.0, 0.45, 0.1, 1), Color(0.6, 0.08, 0.02, 0)])
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	embers.material = add
	embers.local_coords = false
	embers.position = Vector2(ghost.size.x * 0.5, ghost.size.y)
	ghost.add_child(embers)
	embers.use_parent_material = false
	# Пепел и дымок сверху.
	var ash := CPUParticles2D.new()
	ash.texture = _dot()
	ash.amount = 26
	ash.lifetime = 1.4
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ash.emission_rect_extents = Vector2(sz.x * 0.45, 6.0)
	ash.direction = Vector2(0.2, -1)
	ash.spread = 40.0
	ash.gravity = Vector2(10, -25)
	ash.initial_velocity_min = 15.0
	ash.initial_velocity_max = 45.0
	ash.scale_amount_min = 0.8
	ash.scale_amount_max = 1.8
	ash.color_ramp = _ramp([Color(0.35, 0.3, 0.3, 0.0), Color(0.3, 0.26, 0.26, 0.75), Color(0.2, 0.18, 0.2, 0.0)])
	ash.local_coords = false
	ash.position = Vector2(ghost.size.x * 0.5, ghost.size.y)
	ghost.add_child(ash)
	ash.use_parent_material = false
	var glow := ColorRect.new()
	glow.color = Color(1.0, 0.5, 0.15, 0.0)
	glow.size = ghost.size
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.use_parent_material = false
	ghost.add_child(glow)
	var tw: Tween = ghost.create_tween()
	tw.tween_property(ghost, "scale", ghost.scale * 1.08, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(glow, "color:a", 0.22, 0.12)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("progress", v)
		# угольки и пепел едут вверх вместе с краем пламени
		var y: float = ghost.size.y * (1.0 - clampf(v * 1.15, 0.0, 1.0))
		embers.position.y = y
		ash.position.y = y, 0.0, 1.0, 0.85).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(glow, "color:a", 0.0, 0.85)
	tw.parallel().tween_property(ghost, "position:y", ghost.position.y - 26.0, 0.85).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		embers.emitting = false
		ash.emitting = false)
	tw.tween_interval(1.2)
	tw.tween_callback(ghost.queue_free)

## Сгоревшая без показа карта (из колоды/сброса): тихий треск, не чаще раза в 0.25 с.
var _last_flash_ms: int = 0
func mark_shown() -> void:
	_last_flash_ms = Time.get_ticks_msec()

func pile_flash() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_flash_ms < 250:
		return
	_last_flash_ms = now
	_game.play_sfx(burn_sound(), -4.0)

func _apply_material(node: Node, mat: Material) -> void:
	if node is CanvasItem:
		(node as CanvasItem).material = mat
	for c in node.get_children():
		if c is CanvasItem:
			(c as CanvasItem).use_parent_material = true
		_apply_material_children(c)

func _apply_material_children(node: Node) -> void:
	for c in node.get_children():
		if c is CanvasItem:
			(c as CanvasItem).use_parent_material = true
		_apply_material_children(c)

var _dot_tex: Texture2D = null
func _dot() -> Texture2D:
	if _dot_tex == null:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 8:
				var d := Vector2(float(x) - 3.5, float(y) - 3.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d / 4.0, 0.0, 1.0)))
		_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex

func _ramp(cols: Array) -> Gradient:
	var g := Gradient.new()
	var pc := PackedColorArray()
	var po := PackedFloat32Array()
	for i in cols.size():
		pc.append(cols[i])
		po.append(float(i) / float(maxi(1, cols.size() - 1)))
	g.colors = pc
	g.offsets = po
	return g
