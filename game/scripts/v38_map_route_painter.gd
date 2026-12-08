extends Node2D

var routes: Array = []

func set_routes(next_routes: Array) -> void:
	routes = next_routes.duplicate(true)
	queue_redraw()

func _bezier_point(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * (u * u * u) + b * (3.0 * u * u * t) + c * (3.0 * u * t * t) + d * (t * t * t)

func _draw() -> void:
	for route in routes:
		if not (route is Dictionary):
			continue
		var from_point: Vector2 = route.get("from", Vector2.ZERO)
		var to_point: Vector2 = route.get("to", Vector2.ZERO)
		var color: Color = route.get("color", Color("80674f"))
		var width: float = float(route.get("width", 4.0))
		if from_point.distance_to(to_point) <= 1.0:
			continue
		# Плавный боковой изгиб следует нормали линии, чтобы маршрут
		# выглядел как органичная тропа, а не как набор прямых отрезков.
		var sway := clampf(float(route.get("sway", 0.0)), -46.0, 46.0)
		var direction := (to_point - from_point).normalized()
		var normal := Vector2(-direction.y, direction.x)
		var p1 := from_point.lerp(to_point, 0.32) + normal * sway * 0.72
		var p2 := from_point.lerp(to_point, 0.70) + normal * sway
		var points := PackedVector2Array()
		for step in range(25):
			points.append(_bezier_point(from_point, p1, p2, to_point, float(step) / 24.0))
		var dashed := bool(route.get("dashed", false))
		if dashed:
			# Short, rounded rune-dashes create a readable trail without drawing
			# one rigid line across the parchment. The halo is subtle, not a tube.
			var dash_width := maxf(2.0, width)
			var halo := Color(color.r, color.g, color.b, color.a * 0.20)
			for point_i in range(0, points.size() - 2, 3):
				var dash_a := points[point_i]
				var dash_b := points[point_i + 1]
				var dash_mid := dash_a.lerp(dash_b, 0.5)
				draw_line(dash_a, dash_b, halo, dash_width + 2.4, true)
				draw_line(dash_a, dash_b, color, dash_width, true)
				draw_circle(dash_mid, dash_width * 0.52, color, true, -1.0, true)
		else:
			# Retain a continuous fallback for any future special route effects.
			var shadow := Color("271a2b", color.a * 0.28)
			var glow := Color(color.r, color.g, color.b, color.a * 0.13)
			draw_polyline(points, shadow, width + 1.6, true)
			draw_polyline(points, glow, width + 2.6, true)
			draw_polyline(points, color, width, true)
