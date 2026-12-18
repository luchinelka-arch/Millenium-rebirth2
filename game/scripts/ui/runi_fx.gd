class_name RuniFx
extends Node2D
## V93: живые эффекты облика Руни. Крепится ребёнком к AnimatedSprite2D героя (бой, карта, инвентарь) и
## следует за кадром анимации: светящиеся глаза (положение берётся из таблицы по кадру), мягкий ореол
## и частицы своего облика (нимб, иней, угли, пузырьки, лепестки, монеты…). Только процедурные мягкие
## частицы — никаких нарисованных «огоньков».

## Координаты глаз в кадре 500×320 (левый, правый) — измерены по всем кадрам анимаций.
const EYES := {
	"idle_0": [Vector2(259.9, 64.1), Vector2(274.1, 64.6)],
	"idle_1": [Vector2(259.9, 61.1), Vector2(274.1, 61.6)],
	"idle_2": [Vector2(259.9, 59.1), Vector2(274.1, 59.6)],
	"idle_3": [Vector2(259.9, 61.1), Vector2(274.1, 61.6)],
	"walk_0": [Vector2(259.9, 64.1), Vector2(274.1, 64.6)],
	"walk_1": [Vector2(251.4, 58.8), Vector2(265.6, 58.9)],
	"walk_2": [Vector2(259.9, 64.1), Vector2(274.1, 64.6)],
	"walk_3": [Vector2(268.4, 59.6), Vector2(282.8, 60.2)],
	"attack_0": [Vector2(252.9, 67.9), Vector2(267.2, 68.5)],
	"attack_1": [Vector2(325.2, 105.5), Vector2(338.4, 106.2)],
	"attack_2": [Vector2(342.2, 105.5), Vector2(355.4, 106.2)],
	"attack_3": [Vector2(333.2, 105.5), Vector2(346.4, 106.2)],
	"hurt_1": [Vector2(252.7, 64.2), Vector2(267.1, 64.6)],
	"guard_0": [Vector2(288.9, 129.7), Vector2(302.5, 130.7)],
	"guard_1": [Vector2(288.8, 127.4), Vector2(302.4, 128.3)],
}
## Цвет свечения глаз и частиц облика: [глаза, частицы, тип частиц, сила ореола].
const STYLES := {
	"default": [Color(0.86, 0.80, 1.0), Color(0.72, 0.52, 1.0), "motes", 0.10],
	"dawn_guardian": [Color(1.0, 0.88, 0.45), Color(1.0, 0.86, 0.45), "rays", 0.20],
	"frost_wanderer": [Color(0.55, 0.88, 1.0), Color(0.80, 0.93, 1.0), "snow", 0.16],
	"wayfarer": [Color(0.72, 1.0, 0.70), Color(0.62, 0.66, 0.62), "ash", 0.12],
	"shadow_queen": [Color(1.0, 0.18, 0.22), Color(0.62, 0.10, 0.28), "shadow", 0.24],
	"ember_slayer": [Color(1.0, 0.66, 0.18), Color(1.0, 0.50, 0.12), "embers", 0.24],
	"emerald_alchemist": [Color(0.50, 1.0, 0.72), Color(0.40, 1.0, 0.62), "bubbles", 0.16],
	"silver_unscathed": [Color(0.86, 0.94, 1.0), Color(0.90, 0.95, 1.0), "glints", 0.16],
	"rose_brotherhood": [Color(1.0, 0.55, 0.72), Color(1.0, 0.45, 0.62), "petals", 0.16],
	"gilded_treasurer": [Color(1.0, 0.86, 0.35), Color(1.0, 0.82, 0.30), "coins", 0.18],
	# Эйра: глаз под капюшоном нет, поэтому светятся только ореол и частицы цвета фонаря.
	"eira_default": [Color(0.55, 0.75, 1.0), Color(0.45, 0.70, 1.0), "motes", 0.10],
	"eira_dawn": [Color(1.0, 0.88, 0.45), Color(1.0, 0.86, 0.45), "rays", 0.16],
	"eira_frost": [Color(0.55, 0.95, 0.90), Color(0.75, 0.95, 1.0), "snow", 0.14],
	"eira_ember": [Color(1.0, 0.50, 0.25), Color(1.0, 0.45, 0.15), "embers", 0.18],
	"eira_rose": [Color(1.0, 0.55, 0.72), Color(1.0, 0.45, 0.62), "petals", 0.14],
	"eira_shadow": [Color(0.70, 0.45, 1.0), Color(0.62, 0.35, 0.95), "shadow", 0.16],
}
## Откуда идут частицы (центр капюшона / плечи) в координатах кадра.
const HEAD := Vector2(267.0, 62.0)
const BODY := Vector2(240.0, 170.0)

var _sprite: AnimatedSprite2D = null
var _skin := "default"
var _eye_l: Sprite2D = null
var _eye_r: Sprite2D = null
var _halo_l: Sprite2D = null
var _halo_r: Sprite2D = null
var _aura: Sprite2D = null
var _emitters: Array = []
var _dot: Texture2D = null
var _t := 0.0
var _blink_in := 3.0
var _blink := 0.0
var _duo_anim := ""
var _duo_age := 1.0

## Создаёт и привязывает эффекты к спрайту. Возвращает узел (или null, если спрайт не нашёл кадры).
static func attach(spr: AnimatedSprite2D, skin_id: String, eyes_on: bool = true) -> RuniFx:
	if spr == null or not is_instance_valid(spr):
		return null
	var old: Node = spr.get_node_or_null("RuniFx")
	if old != null:
		old.queue_free()
	var fx := RuniFx.new()
	fx.name = "RuniFx"
	fx.add_to_group("hero_embers")
	fx._sprite = spr
	fx._skin = skin_id if STYLES.has(skin_id) else "default"
	fx.z_index = 1
	spr.add_child(fx)
	# У Эйры нет светящихся глаз: рисуем только ореол и частицы.
	fx._build(eyes_on and not skin_id.begins_with("eira_"))
	return fx

static func _soft_dot() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := float(n - 1) * 0.5
	for y in range(n):
		for x in range(n):
			var d := Vector2(float(x) - c, float(y) - c).length() / c
			img.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 2.0)))
	return ImageTexture.create_from_image(img)

func _additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

func _build(eyes_on: bool) -> void:
	_dot = _soft_dot()
	var st: Array = STYLES[_skin]
	var eye_col: Color = st[0]
	if eyes_on:
		_aura = _mk(_dot, Color(eye_col.r, eye_col.g, eye_col.b, 0.0), 0.0, _additive())
		_halo_l = _mk(_dot, Color(eye_col.r, eye_col.g, eye_col.b, 0.5), 0.55, _additive())
		_halo_r = _mk(_dot, Color(eye_col.r, eye_col.g, eye_col.b, 0.5), 0.55, _additive())
		_eye_l = _mk(_dot, Color(1, 1, 1, 0.95), 0.20, _additive())
		_eye_r = _mk(_dot, Color(1, 1, 1, 0.95), 0.20, _additive())
	# Мягкий ореол облика вокруг головы.
	var halo_a: float = float(st[3])
	if halo_a > 0.0:
		_aura = _mk(_dot, Color(st[1].r, st[1].g, st[1].b, halo_a), 3.2, _additive())
	_build_particles(str(st[2]), st[1])
	_place()
	set_process(true)

func _mk(tex: Texture2D, col: Color, scl: float, mat: Material) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.modulate = col
	s.scale = Vector2.ONE * scl
	s.material = mat
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(s)
	return s

func _emitter(pos: Vector2, rect: Vector2, amount: int, life: float, vel: Vector2, grav: Vector2, col: Color, sc: float, spread: float = 40.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _dot
	p.material = _additive()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.lifetime_randomness = 0.5
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect
	p.direction = vel.normalized() if vel != Vector2.ZERO else Vector2(0, -1)
	p.spread = spread
	p.initial_velocity_min = vel.length() * 0.5
	p.initial_velocity_max = vel.length() * 1.3
	p.gravity = grav
	p.scale_amount_min = sc * 0.6
	p.scale_amount_max = sc * 1.5
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.3)); cv.add_point(Vector2(0.3, 1.0)); cv.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = cv
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.85), Color(col.r, col.g, col.b, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	p.color_ramp = g
	p.emitting = true
	add_child(p)
	_emitters.append(p)
	return p

func _build_particles(kind: String, col: Color) -> void:
	match kind:
		"motes":
			_emitter(Vector2(0, -90), Vector2(40, 60), 8, 4.0, Vector2(0, -12), Vector2(0, -2), col, 0.10, 180.0)
		"rays":
			_emitter(Vector2(10, -118), Vector2(26, 6), 12, 3.0, Vector2(0, -26), Vector2(0, -4), col, 0.12, 25.0)
		"snow":
			_emitter(Vector2(10, -130), Vector2(52, 8), 16, 4.5, Vector2(0, 22), Vector2(0, 8), col, 0.11, 25.0)
		"ash":
			_emitter(Vector2(0, -110), Vector2(50, 40), 14, 4.0, Vector2(6, 18), Vector2(3, 6), col, 0.10, 60.0)
		"shadow":
			_emitter(Vector2(0, -20), Vector2(48, 70), 20, 3.5, Vector2(0, -22), Vector2(0, -3), col, 0.22, 45.0)
		"embers":
			_emitter(Vector2(10, -120), Vector2(30, 8), 16, 2.6, Vector2(0, -38), Vector2(0, -12), col, 0.12, 30.0)
			_emitter(Vector2(0, 20), Vector2(50, 30), 8, 2.2, Vector2(0, -28), Vector2(0, -6), Color(1.0, 0.35, 0.08), 0.10, 40.0)
		"bubbles":
			_emitter(Vector2(10, -128), Vector2(30, 6), 10, 3.5, Vector2(0, -22), Vector2(0, -4), col, 0.12, 25.0)
		"glints":
			_emitter(Vector2(0, -60), Vector2(54, 80), 8, 2.0, Vector2(0, -5), Vector2.ZERO, col, 0.13, 180.0)
		"petals":
			_emitter(Vector2(10, -128), Vector2(36, 6), 10, 5.0, Vector2(6, 18), Vector2(4, 6), col, 0.13, 40.0)
		"coins":
			_emitter(Vector2(0, -50), Vector2(60, 70), 9, 3.0, Vector2(0, -10), Vector2(0, -2), col, 0.12, 180.0)
		_:
			pass

func _place() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var key := "%s_%d" % [str(_sprite.animation), _sprite.frame]
	var pts = EYES.get(key, null)
	var tex: Texture2D = _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	var sz := tex.get_size() if tex != null else Vector2(500, 320)
	var origin := -sz * 0.5 if _sprite.centered else Vector2.ZERO
	var visible_eyes: bool = pts != null
	# Красный кадр «получил урон»: глаза гасим.
	if key == "hurt_0":
		visible_eyes = false
	for s in [_eye_l, _eye_r, _halo_l, _halo_r]:
		if s != null:
			s.visible = visible_eyes
	if visible_eyes and _eye_l != null:
		_eye_l.position = origin + pts[0]
		_eye_r.position = origin + pts[1]
		_halo_l.position = _eye_l.position
		_halo_r.position = _eye_r.position
		if _aura != null:
			_aura.position = origin + (pts[0] + pts[1]) * 0.5
	elif _aura != null:
		_aura.position = origin + HEAD

func _process(delta: float) -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		return
	visible = _sprite.is_visible_in_tree() and not get_tree().has_group("reading_book")
	if not visible: return
	_t += delta
	if _sprite.is_visible_in_tree():
		if _duo_anim != str(_sprite.animation):
			_duo_anim = str(_sprite.animation)
			_duo_age = 0.0
		if _duo_age < 0.5 or (_duo_anim == "walk" and not _skin.begins_with("eira_")):
			_duo_age += delta
			queue_redraw()
	_place()
	# Моргание: глаза на мгновение гаснут.
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 0.14
		_blink_in = randf_range(2.5, 5.5)
	if _blink > 0.0:
		_blink -= delta
	var pulse := 0.85 + 0.15 * sin(_t * 3.1 + 0.6) + 0.05 * sin(_t * 9.0)
	var open := 0.0 if _blink > 0.0 else 1.0
	if _eye_l != null:
		_eye_l.modulate.a = 0.95 * open
		_eye_r.modulate.a = 0.95 * open
		_halo_l.modulate.a = 0.5 * pulse * open
		_halo_r.modulate.a = 0.5 * pulse * open
		var hs := 0.55 * (0.92 + 0.12 * sin(_t * 2.4))
		_halo_l.scale = Vector2.ONE * hs
		_halo_r.scale = Vector2.ONE * hs
	if _aura != null and _skin != "default":
		var st: Array = STYLES[_skin]
		_aura.modulate.a = float(st[3]) * (0.8 + 0.25 * sin(_t * 1.7))


func _draw() -> void:
	if not is_instance_valid(_sprite): return
	if not _skin.begins_with("eira_"):
		_runi_traces()
		return
	if _duo_age >= 0.46: return
	if not _duo_anim in ["guard", "attack", "hurt", "cast"]: return
	var t := _duo_age / 0.46
	var center := BODY - (Vector2(250, 160) if _sprite.centered else Vector2.ZERO)
	var tint: Color = STYLES[_skin][1]
	tint.a = 0.82 * (1.0 - t)
	var sign_x := -1.0 if _sprite.flip_h else 1.0
	var start := PI if _sprite.flip_h else 0.0
	if _duo_anim == "guard":
		draw_arc(center, 98.0 + t * 28.0, start - 1.35, start + 1.35, 32, tint, 6.0, true)
	elif _duo_anim == "hurt":
		draw_arc(center, 26.0 + 112.0 * t, 0, TAU, 36, tint, 3.0, true)
	else:
		var angle := start + sign_x * (2.2 * t - 1.45)
		draw_arc(center, 128.0, angle - 0.68, angle + 0.68, 30, tint, 7.0, true)
	var count: int = int({"eira_dawn": 12, "eira_frost": 6, "eira_ember": 9, "eira_rose": 5, "eira_shadow": 7}.get(_skin, 4))
	for j in count:
		var dir := Vector2.RIGHT.rotated(TAU * j / count + t * sign_x)
		var q := center + dir * (59 + t * 95)
		if _skin in ["eira_frost", "eira_dawn"]:
			draw_line(q, q + dir * (20 - 14 * t), tint, 3.0, true)
		else:
			draw_circle(q, 5.0 * (1.0 - t), tint)


func _runi_traces() -> void:
	var pos := BODY - (Vector2(250,160) if _sprite.centered else Vector2.ZERO)
	var col: Color = STYLES[_skin][1]
	var kind: String = str(STYLES[_skin][2])
	var side := -1.0 if _sprite.flip_h else 1.0
	if _duo_anim == "walk":
		for i in 5:
			var phase := fposmod(_t * 1.8 + i * 0.2, 1.0)
			col.a = (1.0 - phase) * 0.7
			var foot := pos + Vector2(-side * (16 + phase * 98), 119 - phase * 24 + sin(i * 4.0) * 6)
			draw_circle(foot, 4.5 - phase * 3, col)
		return
	if _duo_age >= 0.46 or _duo_anim not in ["guard", "attack", "cast", "hurt"]: return
	var t := _duo_age / 0.46
	var angle := 0.0 if side > 0 else PI
	col.a = 0.85 * (1.0 - t)
	match _duo_anim:
		"guard":
			for r in [99.0,112.0]:
				draw_arc(pos, float(r) + 14*t, angle-1.32, angle+1.32, 12, col, 4.0, true)
		"hurt":
			draw_arc(pos, 115.0 - t*73.0, 0.0, TAU, 32, col, 4.0, true)
		_:
			for j in 3:
				var a := angle + side * (t * 2.35 - 1.2 - j * 0.19)
				draw_arc(pos, 134.0 - 8*j, a-0.74, a+0.74, 26, col, 6.0 - 2*j, true)
	var count := 6 if kind == "snow" else 10
	for j in count:
		var dir := Vector2.from_angle(TAU * j / count + side * t * 0.8)
		var q := pos + dir * (52 + 103*t)
		match kind:
			"snow", "glints", "rays":
				draw_line(q-dir*9, q+dir*13, col, 3.0, true)
				draw_line(q-dir.orthogonal()*6, q+dir.orthogonal()*6, col, 2.0, true)
			"bubbles", "coins":
				draw_arc(q, 6.0 + (j%3), 0, TAU, 14, col, 2.5, true)
				if kind == "coins": draw_line(q-Vector2(0,4),q+Vector2(0,4),col,2.0)
			"embers", "ash":
				draw_line(q, q+Vector2(4,-18*t), col, 4.0, true)
			"petals", "shadow":
				draw_arc(q, 8.0, dir.angle(), dir.angle()+PI, 8, col, 5.0, true)
			_:
				draw_circle(q, 5.0 * (1.0-t), col)
