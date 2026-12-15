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

const BURN_OGG := "res://assets/audio/ambient/card_burn.ogg"
const BURN_SOFT_OGG := "res://assets/audio/ambient/card_burn_soft.ogg"
var _ogg: AudioStream = null
var _ogg_soft: AudioStream = null
var _burn_player: AudioStreamPlayer = null

## V92: заранее загрузить звук и шейдер (вызывает прогрев в начале боя).
func prepare() -> void:
	_burn_shader()
	if _ogg == null and ResourceLoader.exists(BURN_OGG):
		_ogg = load(BURN_OGG) as AudioStream
	if _ogg_soft == null and ResourceLoader.exists(BURN_SOFT_OGG):
		_ogg_soft = load(BURN_SOFT_OGG) as AudioStream
	if _ogg == null:
		burn_sound()

## V92: звук горения играет собственный плеер — его не обрезает лимит общих звуков,
## а новое сжигание мягко перезапускает звук, а не обрывает его.
func _play_burn(soft: bool) -> void:
	if not _game.sfx_on:
		return
	prepare()
	var s: AudioStream = (_ogg_soft if soft else _ogg)
	if s == null:
		_game.play_sfx(burn_sound(), -4.0 if soft else 2.0)
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Master"
	p.volume_db = float(_game.sfx_vol) + (-5.0 if soft else 1.0)
	_game.add_child(p)
	p.finished.connect(func() -> void:
		if is_instance_valid(p): p.queue_free())
	p.play()
	# предыдущий треск не рвём, а быстро уводим в тишину
	if _burn_player != null and is_instance_valid(_burn_player) and _burn_player.playing:
		var old_p: AudioStreamPlayer = _burn_player
		var tw: Tween = old_p.create_tween()
		tw.tween_property(old_p, "volume_db", -40.0, 0.35)
		tw.tween_callback(func() -> void:
			if is_instance_valid(old_p): old_p.queue_free())
	_burn_player = p

## Треск и шипение огня (запасной синтез, если файла нет).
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
func burn(ghost: Control, tint: Color = Color("ff8a2a"), silent: bool = false) -> void:
	if ghost == null or not is_instance_valid(ghost):
		return
	if not silent:
		_play_burn(false)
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
	_play_burn(true)

## V92: карта, сожжённая ДРУГОЙ картой или эффектом (из руки или с колоды):
## показываем её горящую копию — из руки на её месте, с колоды — у стопки колоды.
## Вызывать ДО того, как карту уберут из руки (чтобы найти её на экране).
var _queue_delay: float = 0.0
var _queue_reset_ms: int = 0
func burn_card_visual(card_name: String, hand_index: int = -1) -> void:
	if _game == null or not _game.is_inside_tree():
		return
	var ghost: Control = null
	if hand_index >= 0 and _game.has_method("_make_card_flight_ghost"):
		ghost = _game._make_card_flight_ghost(hand_index)
	if ghost == null:
		ghost = _pile_card(card_name)
	if ghost == null:
		pile_flash()
		return
	# Несколько карт подряд горят «волной», а не все разом.
	var now: int = Time.get_ticks_msec()
	if now - _queue_reset_ms > 600:
		_queue_delay = 0.0
	_queue_reset_ms = now
	var delay: float = _queue_delay
	_queue_delay = minf(_queue_delay + 0.14, 0.7)
	if delay <= 0.0:
		burn(ghost, Color("ff8a2a"), false)
	else:
		ghost.modulate.a = 0.0
		var tw: Tween = ghost.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(ghost, "modulate:a", 1.0, 0.08)
		tw.tween_callback(func() -> void:
			if is_instance_valid(ghost):
				burn(ghost, Color("ff8a2a"), delay > 0.3))

## Копия карты у стопки колоды (для сожжённых «с верха колоды»): рубашка-силуэт карты
## с картинкой карты, появляется над стопкой «КОЛОДА» и сгорает.
func _pile_card(card_name: String) -> Control:
	var info: Dictionary = _game.card_info(card_name) if _game.has_method("card_info") else {}
	var tex: Texture2D = null
	if _game.has_method("_card_art_texture"):
		tex = _game._card_art_texture(info, card_name)
	var card := Panel.new()
	card.size = Vector2(150.0, 210.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 220
	card.z_as_relative = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.14, 1.0)
	sb.border_color = Color("c9a45c")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	card.add_theme_stylebox_override("panel", sb)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.position = Vector2(8.0, 8.0)
		var tsz := Vector2(maxf(1.0, float(tex.get_width())), maxf(1.0, float(tex.get_height())))
		tr.scale = Vector2(134.0 / tsz.x, 150.0 / tsz.y)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(tr)
	var lb := Label.new()
	lb.text = card_name
	lb.position = Vector2(6.0, 164.0)
	lb.size = Vector2(138.0, 40.0)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", 14)
	lb.add_theme_color_override("font_color", Color("f3e3c0"))
	card.add_child(lb)
	var anchor := Vector2(24.0, float(_game.VH) - 104.0 - 230.0)
	for n in _game.get_children():
		if n is Control and str(n.name).begins_with("PileDrawV69"):
			anchor = (n as Control).global_position + Vector2(0.0, -230.0)
			break
	card.position = anchor + Vector2(randf_range(-8.0, 30.0), randf_range(-10.0, 0.0))
	_game.add_child(card)
	return card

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
