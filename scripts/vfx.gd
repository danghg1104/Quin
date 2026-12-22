extends Node
class_name QuinVFX
## Procedural 2D Shadow Knight x Xianxia VFX helpers (crescent slashes, sparks, afterimages, damage numbers).


class SlashArc2D extends Node2D:
	var radius: float = 95.0
	var arc_span: float = 2.15
	var thickness: float = 28.0
	var color: Color = Color(0.28, 0.96, 1.0)
	var facing: float = 1.0

	func _draw() -> void:
		var start_ang := -arc_span * 0.5
		var end_ang := arc_span * 0.5
		var outer_pts := PackedVector2Array()
		var inner_pts := PackedVector2Array()
		var core_pts := PackedVector2Array()
		var steps := 18
		for i in steps + 1:
			var t := float(i) / float(steps)
			var ang := lerpf(start_ang, end_ang, t)
			var taper := sin(t * PI)
			var r_out := radius * (0.94 + 0.08 * taper)
			var r_in := radius - thickness * taper
			outer_pts.append(Vector2(cos(ang) * r_out * facing, sin(ang) * r_out))
			inner_pts.append(Vector2(cos(ang) * r_in * facing, sin(ang) * r_in))
			var r_mid := r_out - thickness * 0.35 * taper
			core_pts.append(Vector2(cos(ang) * r_mid * facing, sin(ang) * r_mid))

		var poly := PackedVector2Array()
		poly.append_array(outer_pts)
		for i in range(inner_pts.size() - 1, -1, -1):
			poly.append(inner_pts[i])
		if poly.size() >= 3:
			draw_colored_polygon(poly, Color(color.r, color.g, color.b, 0.85))
		draw_polyline(outer_pts, Color(1.0, 1.0, 1.0, 0.95), 4.5, true)
		draw_polyline(core_pts, Color(color.r, color.g, color.b, 0.55), 8.0, true)


class RingBurst2D extends Node2D:
	var radius: float = 28.0
	var width: float = 6.0
	var color: Color = Color(0.35, 0.96, 1.0)

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, color, width, true)
		draw_arc(Vector2.ZERO, radius * 0.85, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, color.a * 0.65), width * 0.35, true)


class Afterimage2D extends Node2D:
	var color: Color = Color(0.25, 0.92, 1.0)
	var facing: float = 1.0

	func _draw() -> void:
		var c := color
		# Shadow silhouette torso + cloak + bamboo hat
		var cloak := PackedVector2Array([
			Vector2(-24 * facing, -38),
			Vector2(18 * facing, -38),
			Vector2(28 * facing, 2),
			Vector2(-32 * facing, 2),
		])
		draw_colored_polygon(cloak, c)
		draw_circle(Vector2(0, -52), 13.0, c)
		var hat := PackedVector2Array([
			Vector2(-36 * facing, -58),
			Vector2(0, -76),
			Vector2(36 * facing, -58),
		])
		draw_colored_polygon(hat, c)


static func spawn_slash_arc(
	parent: Node,
	pos: Vector2,
	facing: float,
	color: Color = Color(0.28, 0.96, 1.0),
	radius: float = 95.0,
	tilt_deg: float = 0.0,
	duration: float = 0.16
) -> void:
	var arc := SlashArc2D.new()
	arc.radius = radius
	arc.color = color
	arc.facing = facing
	arc.position = pos
	arc.rotation_degrees = tilt_deg * facing
	arc.z_index = 12
	parent.add_child(arc)

	var tween := arc.create_tween()
	tween.set_parallel(true)
	tween.tween_property(arc, "scale", Vector2(1.28, 1.28), duration)
	tween.tween_property(arc, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(arc.queue_free)


static func spawn_hit_sparks(parent: Node, pos: Vector2, color: Color = Color(0.4, 1.0, 0.95), count: int = 9) -> void:
	for i in count:
		var line := Line2D.new()
		line.width = randf_range(2.5, 4.5)
		line.default_color = color if i % 3 != 0 else Color.WHITE
		line.points = PackedVector2Array([Vector2(-10, 0), Vector2(14, 0)])
		line.position = pos
		var ang := randf() * TAU
		line.rotation = ang
		line.z_index = 14
		parent.add_child(line)

		var dist := randf_range(38.0, 110.0)
		var target := pos + Vector2(cos(ang), sin(ang)) * dist
		var tween := line.create_tween()
		tween.set_parallel(true)
		tween.tween_property(line, "position", target, 0.22)
		tween.tween_property(line, "modulate:a", 0.0, 0.22)
		tween.tween_property(line, "scale", Vector2(0.3, 0.3), 0.22)
		tween.chain().tween_callback(line.queue_free)


static func spawn_afterimage(parent: Node, pos: Vector2, facing: float, color: Color = Color(0.25, 0.92, 1.0)) -> void:
	var ghost := Afterimage2D.new()
	ghost.color = Color(color.r, color.g, color.b, 0.42)
	ghost.facing = facing
	ghost.position = pos
	ghost.z_index = 4
	parent.add_child(ghost)

	var tween := ghost.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tween.tween_property(ghost, "scale", Vector2(0.92, 1.05), 0.22)
	tween.chain().tween_callback(ghost.queue_free)


static func spawn_ring_burst(
	parent: Node,
	pos: Vector2,
	color: Color = Color(0.35, 0.96, 1.0),
	target_scale: float = 2.6,
	duration: float = 0.28
) -> void:
	var ring := RingBurst2D.new()
	ring.color = color
	ring.position = pos
	ring.z_index = 10
	parent.add_child(ring)

	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(target_scale, target_scale * 0.65), duration)
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(ring.queue_free)


static func spawn_damage_number(parent: Node, pos: Vector2, amount: int, color: Color = Color(0.95, 0.98, 1.0)) -> void:
	var lbl := Label.new()
	lbl.text = str(amount)
	lbl.position = pos + Vector2(randf_range(-18.0, 18.0), -18.0)
	lbl.z_index = 20
	lbl.add_theme_font_size_override("font_size", 22 if amount >= 28 else 18)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)
	parent.add_child(lbl)

	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position:y", lbl.position.y - 54.0, 0.55)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tween.chain().tween_callback(lbl.queue_free)
