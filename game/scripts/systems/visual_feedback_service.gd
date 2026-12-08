extends "res://scripts/core/game_module_base.gd"

## Extracted visual responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func shake(amount := 6.0, dur := 0.14) -> void:
	if _game.camera == null or not is_instance_valid(_game.camera): return
	var tw = _game.create_tween()
	for i in 5:
		var off = Vector2(randf_range(-amount, amount), randf_range(-amount, amount)) * (1.0 - float(i)/5.0)
		tw.tween_property(_game.camera, "offset", off, dur/5.0)
	tw.tween_property(_game.camera, "offset", Vector2.ZERO, dur/5.0)
func hit_stop(dur := 0.05) -> void:
	if Engine.time_scale < 0.5: return
	Engine.time_scale = 0.08
	await _game.get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0
# ============================ КАРТА (ПУНКТ 3) ============================

func _spawn_runi_skill_vfx(info: Dictionary) -> void:
	if _game.player_visual == null or not is_instance_valid(_game.player_visual):
		return
	var accent = Color("a77aff")
	var tag = "СИЛА"
	if info.has("freeze") or info.has("stun") or info.has("freeze_chance"):
		accent = Color("83dfff")
		tag = "ЛЁД"
	elif info.has("burn") or info.has("attack_burn"):
		accent = Color("ff965d")
		tag = "ОГОНЬ"
	elif info.has("poison") or info.has("attack_poison"):
		accent = Color("9fe36f")
		tag = "ЯД"
	elif info.has("heal") or info.has("heal_full") or info.has("regen") or info.has("lifesteal"):
		accent = Color("91e5b4")
		tag = "ЛЕЧЕНИЕ"
	elif info.has("block") or info.has("stone") or info.has("block_next") or info.has("retaliate"):
		accent = Color("91bfff")
		tag = "БЛОК"
	elif info.has("strength") or info.has("flat_dmg") or info.has("double_dmg"):
		accent = Color("e4a0ff")
		tag = "АТАКА"
	elif info.has("energy_gain") or info.has("energy_per_turn") or info.has("draw"):
		accent = Color("c4a0ff")
		tag = "ЭНЕРГИЯ"
	var fx = Node2D.new()
	fx.name = "RuniSkillVFX"
	fx.position = _game.player_visual.position + Vector2(0, -166)
	fx.z_index = 9
	_game.add_child(fx)
	var ring = Line2D.new()
	var points = PackedVector2Array()
	for point_i in range(33):
		var angle = TAU * float(point_i) / 32.0
		points.append(Vector2(cos(angle) * 62.0, sin(angle) * 78.0))
	ring.points = points
	ring.width = 3.0
	ring.default_color = Color(accent.r, accent.g, accent.b, 0.74)
	ring.antialiased = false
	fx.add_child(ring)
	var rune_label = Label.new()
	rune_label.text = tag
	rune_label.position = Vector2(-16, -106)
	rune_label.size = Vector2(32, 32)
	rune_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rune_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rune_label.add_theme_font_size_override("font_size", 22)
	rune_label.add_theme_color_override("font_color", accent)
	rune_label.add_theme_color_override("font_outline_color", Color("090713"))
	rune_label.add_theme_constant_override("outline_size", 2)
	rune_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(rune_label)
	for particle_i in range(8):
		var shard = Polygon2D.new()
		shard.polygon = PackedVector2Array([Vector2(0, -5), Vector2(4, 0), Vector2(0, 5), Vector2(-4, 0)])
		shard.color = Color(accent.r, accent.g, accent.b, 0.92)
		var angle = TAU * float(particle_i) / 8.0
		shard.position = Vector2(cos(angle) * 48.0, sin(angle) * 58.0)
		fx.add_child(shard)
		var particle_tw = fx.create_tween()
		particle_tw.set_parallel(true)
		particle_tw.tween_property(shard, "position", shard.position * 1.65, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		particle_tw.tween_property(shard, "modulate:a", 0.0, 0.34)
	var fx_tw = fx.create_tween()
	fx_tw.set_parallel(true)
	fx_tw.tween_property(fx, "scale", Vector2(1.28, 1.18), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	fx_tw.tween_property(fx, "modulate:a", 0.0, 0.38)
	fx_tw.chain().tween_callback(fx.queue_free)
	if _game.runi_battle_sprite != null and is_instance_valid(_game.runi_battle_sprite) and not info.has("dmg"):
		_game.runi_battle_sprite.modulate = Color(accent.r, accent.g, accent.b, 1.0)
		var tint_tw = _game.runi_battle_sprite.create_tween()
		tint_tw.tween_property(_game.runi_battle_sprite, "modulate", Color.WHITE, 0.28)

func flash(node: Node2D, knock_dir := 0.0, scale_pulse := true) -> void:
	if node == null or not is_instance_valid(node): return
	var visual_id = node.get_instance_id()
	if not _game._visual_flash_base_scales.has(visual_id):
		_game._visual_flash_base_scales[visual_id] = node.scale
	var base_scale: Vector2 = _game._visual_flash_base_scales[visual_id]
	# Несколько попаданий подряд не должны принимать промежуточный scale за исходный.
	if _game._visual_flash_tweens.has(visual_id):
		var previous_tween: Tween = _game._visual_flash_tweens[visual_id]
		if is_instance_valid(previous_tween): previous_tween.kill()
	_game._visual_flash_tweens.erase(visual_id)
	node.scale = base_scale
	var orig = node.modulate
	node.modulate = Color(minf(1.25, orig.r * 1.18), minf(1.18, orig.g * 1.10), minf(1.18, orig.b * 1.10), orig.a)
	# Короткий белый силуэтный кадр поверх основного спрайта подчёркивает момент попадания.
	var flash_source: Sprite2D = null
	for visual_child in node.get_children():
		if visual_child is AnimatedSprite2D:
			var animated_child = visual_child as AnimatedSprite2D
			if animated_child.sprite_frames != null and animated_child.sprite_frames.has_animation(animated_child.animation):
				var animated_texture = animated_child.sprite_frames.get_frame_texture(animated_child.animation, animated_child.frame)
				if animated_texture != null:
					var animated_flash = Sprite2D.new()
					animated_flash.texture = animated_texture
					animated_flash.position = animated_child.position
					animated_flash.scale = animated_child.scale
					animated_flash.flip_h = animated_child.flip_h
					animated_flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					var white_shader = Shader.new()
					white_shader.code = "shader_type canvas_item; void fragment() { vec4 tex = texture(TEXTURE, UV); COLOR = vec4(1.0, 1.0, 1.0, tex.a); }"
					var white_material = ShaderMaterial.new()
					white_material.shader = white_shader
					animated_flash.material = white_material
					animated_flash.z_index = 80
					node.add_child(animated_flash)
					_game.get_tree().create_timer(0.055).timeout.connect(animated_flash.queue_free)
					break
		elif visual_child is Sprite2D:
			flash_source = visual_child as Sprite2D
			break
	if flash_source != null and flash_source.texture != null:
		var sprite_flash = Sprite2D.new()
		sprite_flash.texture = flash_source.texture
		sprite_flash.position = flash_source.position
		sprite_flash.scale = flash_source.scale
		sprite_flash.flip_h = flash_source.flip_h
		sprite_flash.centered = flash_source.centered
		sprite_flash.offset = flash_source.offset
		sprite_flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var white_shader = Shader.new()
		white_shader.code = "shader_type canvas_item; void fragment() { vec4 tex = texture(TEXTURE, UV); COLOR = vec4(1.0, 1.0, 1.0, tex.a); }"
		var white_material = ShaderMaterial.new()
		white_material.shader = white_shader
		sprite_flash.material = white_material
		sprite_flash.z_index = 80
		node.add_child(sprite_flash)
		_game.get_tree().create_timer(0.055).timeout.connect(sprite_flash.queue_free)
	var tw = _game.create_tween()
	_game._visual_flash_tweens[visual_id] = tw
	tw.set_parallel(true)
	tw.tween_property(node, "modulate", orig, 0.2)
	if scale_pulse:
		tw.tween_property(node, "scale", base_scale * 1.08, 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(node, "scale", base_scale, 0.14)
	else:
		node.scale = base_scale
	tw.finished.connect(_game._on_visual_flash_tween_finished.bind(visual_id, base_scale, tw))
	if knock_dir != 0.0:
		if not _game._visual_recoil_base_positions.has(visual_id):
			_game._visual_recoil_base_positions[visual_id] = node.position.x
		var ox = float(_game._visual_recoil_base_positions[visual_id])
		if _game._visual_recoil_tweens.has(visual_id):
			var previous_recoil: Tween = _game._visual_recoil_tweens[visual_id]
			if is_instance_valid(previous_recoil): previous_recoil.kill()
		_game._visual_recoil_tweens.erase(visual_id)
		node.position.x = ox
		var tw2 = _game.create_tween()
		_game._visual_recoil_tweens[visual_id] = tw2
		tw2.tween_property(node, "position:x", ox + knock_dir * 2.5, 0.06)
		tw2.tween_property(node, "position:x", ox, 0.16)
		tw2.finished.connect(_game._on_visual_recoil_tween_finished.bind(visual_id, ox, tw2))

func _on_visual_flash_tween_finished(visual_id: int, base_scale: Vector2, finished_tween: Tween) -> void:
	var visual_object = instance_from_id(visual_id)
	if visual_object is Node2D and is_instance_valid(visual_object):
		(visual_object as Node2D).scale = base_scale
	if _game._visual_flash_tweens.get(visual_id) == finished_tween:
		_game._visual_flash_tweens.erase(visual_id)

func _on_visual_recoil_tween_finished(visual_id: int, base_x: float, finished_tween: Tween) -> void:
	var visual_object = instance_from_id(visual_id)
	if visual_object is Node2D and is_instance_valid(visual_object):
		(visual_object as Node2D).position.x = base_x
	if _game._visual_recoil_tweens.get(visual_id) == finished_tween:
		_game._visual_recoil_tweens.erase(visual_id)

func float_text(pos: Vector2, text: String, color: Color) -> void:
	var l = Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(300, 44)
	l.pivot_offset = Vector2(150, 22)
	var fs = 20
	var digits = ""
	for ch in text:
		if ch >= "0" and ch <= "9": digits += ch
	if digits != "" and text.begins_with("-") and int(digits) >= 20: fs = 30
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	_game.add_child(l)
	l.scale = Vector2(0.3, 0.3)
	l.modulate.a = 0.0
	var tw = _game.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "modulate:a", 1.0, 0.08)
	tw.tween_property(l, "scale", Vector2(1.2, 1.2), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", pos.y - 28.0, 0.3)
	tw.chain().tween_property(l, "scale", Vector2(1.0, 1.0), 0.18)
	tw.tween_property(l, "position:y", pos.y - 64.0, 0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)
func spawn_dust() -> void:
	var d = Polygon2D.new()
	d.polygon = _game.circle(2.0, 6)
	var b: Dictionary = _game.biome()
	d.color = b["glow"]
	d.color.a = 0.12
	d.position = Vector2(randf_range(0, _game.VW), randf_range(_game.VH * 0.4, _game.VH * 0.9))
	_game.add_child(d)
	var tw = _game.create_tween()
	tw.set_parallel(true)
	tw.tween_property(d, "position:y", d.position.y - 40, randf_range(2.0, 4.0))
	tw.tween_property(d, "modulate:a", 0.0, randf_range(2.0, 4.0))
	tw.chain().tween_callback(d.queue_free)
