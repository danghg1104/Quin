extends Node
class_name QuinVFX
## High-impact additive-blended 2D Donghua VFX engine (slashes, lightning, formations, pillars, shockwaves, numbers).

static var _add_mat: CanvasItemMaterial


static func get_additive_material() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


class SlashArc2D extends Node2D:
	var radius: float = 95.0
	var arc_span: float = 2.25
	var thickness: float = 34.0
	var color: Color = Color(0.28, 0.96, 1.0)
	var facing: float = 1.0

	func _ready() -> void:
		material = QuinVFX.get_additive_material()

	func _draw() -> void:
		var start_ang := -arc_span * 0.5
		var end_ang := arc_span * 0.5
		var outer_pts := PackedVector2Array()
		var inner_pts := PackedVector2Array()
		var core_pts := PackedVector2Array()
		var glow_pts := PackedVector2Array()
		var steps := 22
		for i in steps + 1:
			var t := float(i) / float(steps)
			var ang := lerpf(start_ang, end_ang, t)
			var taper := pow(sin(t * PI), 0.78)
			var r_out := radius * (0.95 + 0.08 * taper)
			var r_in := radius - thickness * taper
			outer_pts.append(Vector2(cos(ang) * r_out * facing, sin(ang) * r_out))
			inner_pts.append(Vector2(cos(ang) * r_in * facing, sin(ang) * r_in))
			core_pts.append(Vector2(cos(ang) * (r_out - thickness * 0.25 * taper) * facing, sin(ang) * (r_out - thickness * 0.25 * taper)))
			glow_pts.append(Vector2(cos(ang) * (r_out + 8.0 * taper) * facing, sin(ang) * (r_out + 8.0 * taper)))

		# Outer bloom ribbon
		draw_polyline(glow_pts, Color(color.r, color.g, color.b, 0.35), 22.0, true)

		var poly := PackedVector2Array()
		poly.append_array(outer_pts)
		for i in range(inner_pts.size() - 1, -1, -1):
			poly.append(inner_pts[i])
		if poly.size() >= 3:
			draw_colored_polygon(poly, Color(color.r, color.g, color.b, 0.78))

		# White-hot inner edge
		draw_polyline(core_pts, Color(color.r, color.g, color.b, 0.65), 10.0, true)
		draw_polyline(outer_pts, Color(1.0, 1.0, 1.0, 0.98), 4.5, true)


class RingBurst2D extends Node2D:
	var radius: float = 34.0
	var width: float = 8.0
	var color: Color = Color(0.35, 0.96, 1.0)

	func _ready() -> void:
		material = QuinVFX.get_additive_material()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 44, Color(color.r, color.g, color.b, 0.35), width * 2.4, true)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 44, color, width, true)
		draw_arc(Vector2.ZERO, radius * 0.88, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.72), width * 0.38, true)


class MagicCircle2D extends Node2D:
	var radius: float = 115.0
	var color: Color = Color(1.0, 0.85, 0.32)
	var spin_speed: float = 2.4
	var sides: int = 8

	func _ready() -> void:
		material = QuinVFX.get_additive_material()

	func _process(delta: float) -> void:
		rotation += spin_speed * delta

	func _draw() -> void:
		# Outer concentric spirit rings
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(color.r, color.g, color.b, 0.42), 14.0, true)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, color, 4.0, true)
		draw_arc(Vector2.ZERO, radius * 0.76, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.7), 2.5, true)

		# Inscribed geometric cultivation star polygon
		var pts_a := PackedVector2Array()
		var pts_b := PackedVector2Array()
		for i in sides + 1:
			var a := float(i) * TAU / float(sides)
			pts_a.append(Vector2(cos(a), sin(a)) * radius * 0.96)
			pts_b.append(Vector2(cos(a + PI / float(sides)), sin(a + PI / float(sides))) * radius * 0.74)
		draw_polyline(pts_a, Color(color.r, color.g, color.b, 0.78), 3.0, true)
		draw_polyline(pts_b, Color(1.0, 1.0, 1.0, 0.52), 2.0, true)

		# Radial rune tick marks
		for i in sides * 2:
			var a := float(i) * TAU / float(sides * 2)
			var p1 := Vector2(cos(a), sin(a)) * (radius * 0.78)
			var p2 := Vector2(cos(a), sin(a)) * (radius * 0.98)
			draw_line(p1, p2, Color(1.0, 1.0, 1.0, 0.8), 2.2, true)


class PillarBeam2D extends Node2D:
	var beam_width: float = 72.0
	var beam_height: float = 680.0
	var color: Color = Color(1.0, 0.86, 0.35)

	func _ready() -> void:
		material = QuinVFX.get_additive_material()

	func _draw() -> void:
		draw_rect(Rect2(-beam_width * 0.7, -beam_height, beam_width * 1.4, beam_height), Color(color.r, color.g, color.b, 0.25), true)
		draw_rect(Rect2(-beam_width * 0.38, -beam_height, beam_width * 0.76, beam_height), Color(color.r, color.g, color.b, 0.65), true)
		draw_rect(Rect2(-beam_width * 0.14, -beam_height, beam_width * 0.28, beam_height), Color(1.0, 1.0, 1.0, 0.95), true)


class Afterimage2D extends Node2D:
	var color: Color = Color(0.25, 0.92, 1.0)
	var facing: float = 1.0

	func _ready() -> void:
		material = QuinVFX.get_additive_material()

	func _draw() -> void:
		var c := color
		var cloak := PackedVector2Array([
			Vector2(-24 * facing, -38),
			Vector2(18 * facing, -38),
			Vector2(28 * facing, 2),
			Vector2(-32 * facing, 2),
		])
		draw_colored_polygon(cloak, c)
		draw_circle(Vector2(0, -52), 13.0, c)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-36 * facing, -58),
			Vector2(0, -76),
			Vector2(36 * facing, -58),
		]), c)


static func spawn_slash_arc(
	parent: Node,
	pos: Vector2,
	facing: float,
	color: Color = Color(0.28, 0.96, 1.0),
	radius: float = 98.0,
	tilt_deg: float = 0.0,
	duration: float = 0.18
) -> void:
	var arc := SlashArc2D.new()
	arc.radius = radius
	arc.color = color
	arc.facing = facing
	arc.position = pos
	arc.rotation_degrees = tilt_deg * facing
	arc.z_index = 14
	parent.add_child(arc)

	var tween := arc.create_tween()
	tween.set_parallel(true)
	tween.tween_property(arc, "scale", Vector2(1.36, 1.36), duration)
	tween.tween_property(arc, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(arc.queue_free)


static func spawn_hit_sparks(parent: Node, pos: Vector2, color: Color = Color(0.4, 1.0, 0.95), count: int = 12) -> void:
	for i in count:
		var line := Line2D.new()
		line.material = get_additive_material()
		line.width = randf_range(3.0, 6.0)
		line.default_color = color if i % 3 != 0 else Color.WHITE
		line.points = PackedVector2Array([Vector2(-16, 0), Vector2(20, 0)])
		line.position = pos
		var ang := randf() * TAU
		line.rotation = ang
		line.z_index = 15
		parent.add_child(line)

		var dist := randf_range(50.0, 145.0)
		var target := pos + Vector2(cos(ang), sin(ang)) * dist
		var tween := line.create_tween()
		tween.set_parallel(true)
		tween.tween_property(line, "position", target, 0.24)
		tween.tween_property(line, "modulate:a", 0.0, 0.24)
		tween.tween_property(line, "scale", Vector2(0.2, 0.2), 0.24)
		tween.chain().tween_callback(line.queue_free)


static func spawn_afterimage(parent: Node, pos: Vector2, facing: float, color: Color = Color(0.25, 0.92, 1.0)) -> void:
	var ghost := Afterimage2D.new()
	ghost.color = Color(color.r, color.g, color.b, 0.5)
	ghost.facing = facing
	ghost.position = pos
	ghost.z_index = 4
	parent.add_child(ghost)

	var tween := ghost.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.24)
	tween.tween_property(ghost, "scale", Vector2(0.92, 1.08), 0.24)
	tween.chain().tween_callback(ghost.queue_free)


static func spawn_ring_burst(
	parent: Node,
	pos: Vector2,
	color: Color = Color(0.35, 0.96, 1.0),
	target_scale: float = 2.8,
	duration: float = 0.3
) -> void:
	var ring := RingBurst2D.new()
	ring.color = color
	ring.position = pos
	ring.z_index = 12
	parent.add_child(ring)

	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(target_scale, target_scale * 0.55), duration)
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(ring.queue_free)


static func spawn_magic_circle(
	parent: Node,
	pos: Vector2,
	color: Color,
	radius: float = 120.0,
	flat_y: float = 0.35,
	duration: float = 0.72,
	spin: float = 2.6
) -> void:
	var circle := MagicCircle2D.new()
	circle.radius = radius
	circle.color = color
	circle.spin_speed = spin
	circle.position = pos
	circle.scale = Vector2(0.35, 0.35 * flat_y)
	circle.z_index = 6
	parent.add_child(circle)

	var tween := circle.create_tween()
	tween.tween_property(circle, "scale", Vector2(1.15, 1.15 * flat_y), 0.16)
	tween.parallel().tween_property(circle, "modulate:a", 1.0, 0.12)
	tween.tween_interval(maxf(0.05, duration - 0.38))
	tween.tween_property(circle, "modulate:a", 0.0, 0.22)
	tween.parallel().tween_property(circle, "scale", Vector2(1.45, 1.45 * flat_y), 0.22)
	tween.chain().tween_callback(circle.queue_free)


static func spawn_pillar_beam(
	parent: Node,
	ground_pos: Vector2,
	color: Color,
	width: float = 76.0,
	height: float = 720.0,
	duration: float = 0.36
) -> void:
	var beam := PillarBeam2D.new()
	beam.beam_width = width
	beam.beam_height = height
	beam.color = color
	beam.position = ground_pos
	beam.z_index = 9
	parent.add_child(beam)

	var tween := beam.create_tween()
	tween.set_parallel(true)
	tween.tween_property(beam, "scale:x", 0.08, duration)
	tween.tween_property(beam, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(beam.queue_free)


static func spawn_lightning_bolt(
	parent: Node,
	from_pos: Vector2,
	to_pos: Vector2,
	color: Color = Color(1.0, 0.35, 0.45),
	segments: int = 8,
	jitter: float = 28.0,
	duration: float = 0.22
) -> void:
	var pts := PackedVector2Array()
	var dir := (to_pos - from_pos).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for i in segments + 1:
		var t := float(i) / float(segments)
		var p := from_pos.lerp(to_pos, t)
		if i > 0 and i < segments:
			p += perp * randf_range(-jitter, jitter)
		pts.append(p)

	var outer := Line2D.new()
	outer.material = get_additive_material()
	outer.width = 12.0
	outer.default_color = Color(color.r, color.g, color.b, 0.65)
	outer.points = pts
	outer.z_index = 15
	parent.add_child(outer)

	var core := Line2D.new()
	core.material = get_additive_material()
	core.width = 4.0
	core.default_color = Color(1.0, 1.0, 1.0, 0.96)
	core.points = pts
	core.z_index = 16
	parent.add_child(core)

	var t_out := outer.create_tween()
	t_out.tween_property(outer, "modulate:a", 0.0, duration)
	t_out.chain().tween_callback(outer.queue_free)

	var t_core := core.create_tween()
	t_core.tween_property(core, "modulate:a", 0.0, duration * 0.85)
	t_core.chain().tween_callback(core.queue_free)


static func spawn_damage_number(parent: Node, pos: Vector2, amount: int, color: Color = Color(0.95, 0.98, 1.0)) -> void:
	var lbl := Label.new()
	lbl.text = str(amount)
	lbl.position = pos + Vector2(randf_range(-20.0, 20.0), -18.0)
	lbl.z_index = 22
	lbl.add_theme_font_size_override("font_size", 24 if amount >= 28 else 18)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	parent.add_child(lbl)

	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position:y", lbl.position.y - 62.0, 0.55)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tween.chain().tween_callback(lbl.queue_free)
