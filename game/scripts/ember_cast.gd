extends Node2D
const COLORS := {"fire":"ff832f","poison":"9edd49","ice":"75e4ff","guard":"b49bf7","strength":"ffbc7b","curse":"af67f8","discard":"92c6ff","burn":"ffa959","gold":"ffd454","blood":"ff3959","dice":"c29aff","hit":"fff1c4","heal":"5eedc2"}
var age := 0.0
var motif := "hit"
var origin := Vector2.ZERO
var sink := Vector2.ZERO

static func school(info: Dictionary) -> String:
	var key := str(info.get("arch",""))
	if COLORS.has(key): return key
	for pair in [["poison","poison"],["attack_poison","poison"],["burn","fire"],["oil","fire"],["chill","ice"],["bleed","blood"],["roll","dice"],["strength","strength"],["heal","heal"],["block","guard"],["ally_block","guard"],["discard","discard"]]:
		if info.has(pair[0]): return str(pair[1])
	return "hit" if info.has("dmg") else "discard"

func launch(source: Vector2, target: Vector2, key: String) -> void:
	origin = source
	sink = target
	motif = key
	z_index = 65
	z_as_relative = false

func _process(dt: float) -> void:
	age += dt
	if age >= 0.62 or get_tree().has_group("reading_book"):
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t := clampf(age / 0.62,0,1)
	var u := clampf((t-0.28)/0.72,0,1)
	var col := Color(str(COLORS.get(motif,"fff1c4")),1.0-u*u)
	var hot := col.lightened(0.61)
	var at := origin.lerp(sink,minf(t/0.32,1))
	if t < 0.36 and origin != sink:
		var tail := origin.lerp(sink,maxf(0.0,t/0.32-0.42))
		draw_line(tail,at,Color(col,0.24),13,true)
		draw_line(tail,at,hot,3,true)
		draw_circle(at,7,col)
	if t < 0.28: return
	var radius := 19.0 + 59.0 * (1.0-pow(1.0-u,3))
	if motif in ["guard","curse","heal"]:
		draw_arc(sink,radius,0,TAU,48,col,3,true)
		draw_arc(sink,radius*0.82,u*3,u*3+PI*1.55,36,hot,2,true)
	if motif in ["hit","blood","strength"]:
		var span := 89.0 if motif == "strength" else 67.0
		draw_arc(sink+Vector2(-27,-28),span,-1.8+u,1.64+u,24,col,10.0-8*u,true)
		draw_arc(sink+Vector2(-27,-28),span+4,-1.55+u,1.54+u,24,hot,2,true)
	for i in 9:
		var dir := Vector2.from_angle(TAU*i/9.0+0.42*u)
		var pos := sink+dir*radius*(0.65+0.17*(i%3))
		match motif:
			"fire", "burn":
				pos.y -= u*67
				var v := 7.0 if motif == "fire" else 3.0
				draw_colored_polygon(PackedVector2Array([pos-Vector2(v,0),pos+Vector2(v,1),pos+Vector2(sin(i+u*4)*9,-v*4)]),col)
				draw_circle(pos,2.4,hot)
			"poison":
				pos.y -= 39*u
				draw_circle(pos,4.0+i%5,Color(col,col.a*0.42))
				draw_arc(pos,4.0+i%5,0,TAU,14,hot,1.4)
			"ice", "guard":
				var side := dir.orthogonal()*5
				draw_colored_polygon(PackedVector2Array([pos+side,pos+dir*19,pos-side,pos-dir*7]),col)
				draw_line(pos,pos+dir*17,hot,2)
			"gold":
				draw_circle(pos,7,col)
				draw_line(pos-Vector2(0,4),pos+Vector2(0,4),hot,2)
			"dice","discard":
				var half := Vector2(7,7 if motif == "dice" else 11)
				draw_rect(Rect2(pos-half,half*2),col,false,2)
				for pip in range(i%3+1): draw_circle(pos+Vector2.ONE*(pip-i%3*0.5)*3,1.3,hot)
			"curse": draw_line(pos,sink+dir.rotated(TAU*4.0/9.0)*radius,col,1.8)
			"heal":
				draw_line(pos-Vector2(5,0),pos+Vector2(5,0),col,2)
				draw_line(pos-Vector2(0,5),pos+Vector2(0,5),col,2)
			_: draw_line(pos-dir*13,pos,col,3,true)
