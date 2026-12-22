extends Node
class_name QuinVFX
## Procedural 3D VFX helpers for Xianxia sword qi, slashes, sparks, and dash trails.

static func make_glow_material(color: Color, energy: float = 3.0, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func spawn_slash_arc(
	parent: Node,
	pos: Vector3,
	facing: float,
	color: Color = Color(0.25, 0.95, 1.0),
	radius: float = 1.75,
	tilt_deg: float = 0.0,
	duration: float = 0.16
) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation_degrees = Vector3(0.0, 0.0, tilt_deg * facing)

	var mesh_inst := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.72
	torus.outer_radius = radius
	torus.rings = 18
	torus.ring_segments = 6
	mesh_inst.mesh = torus
	mesh_inst.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	mesh_inst.scale = Vector3(1.15, 0.35, 0.9)
	mesh_inst.material_override = make_glow_material(color, 4.2, 0.88)
	root.add_child(mesh_inst)

	var tween := root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "scale", Vector3(1.38, 1.38, 1.38), duration)
	var mat := mesh_inst.material_override as StandardMaterial3D
	tween.tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(root.queue_free)


static func spawn_hit_sparks(parent: Node, pos: Vector3, color: Color = Color(0.4, 1.0, 0.95), count: int = 8) -> void:
	for i in count:
		var spark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.08, 0.08, 0.38)
		spark.mesh = box
		spark.material_override = make_glow_material(color, 5.0, 1.0)
		parent.add_child(spark)
		spark.global_position = pos

		var angle := randf() * TAU
		var speed := randf_range(2.2, 5.5)
		var target := pos + Vector3(cos(angle) * speed * 0.22, sin(angle) * speed * 0.22, randf_range(-0.35, 0.35))
		spark.rotation = Vector3(randf() * PI, randf() * PI, angle)

		var tween := spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "global_position", target, 0.22)
		tween.tween_property(spark, "scale", Vector3.ZERO, 0.22)
		tween.chain().tween_callback(spark.queue_free)


static func spawn_afterimage(parent: Node, pos: Vector3, color: Color = Color(0.2, 0.85, 1.0)) -> void:
	var ghost := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 1.65
	ghost.mesh = cap
	var mat := make_glow_material(color, 2.5, 0.45)
	ghost.material_override = mat
	parent.add_child(ghost)
	ghost.global_position = pos + Vector3(0.0, 0.9, 0.0)

	var tween := ghost.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.tween_property(ghost, "scale", Vector3(0.75, 1.08, 0.75), 0.22)
	tween.chain().tween_callback(ghost.queue_free)


static func spawn_ring_burst(parent: Node, pos: Vector3, color: Color = Color(0.95, 0.82, 0.32), radius: float = 2.6, duration: float = 0.35) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.2
	torus.outer_radius = 0.45
	ring.mesh = torus
	var mat := make_glow_material(color, 4.5, 0.9)
	ring.material_override = mat
	parent.add_child(ring)
	ring.global_position = pos
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)

	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(radius * 2.2, 1.0, radius * 2.2), duration)
	tween.tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(ring.queue_free)
