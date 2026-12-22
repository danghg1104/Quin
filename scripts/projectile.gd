extends Area3D
class_name QuinProjectile
## 3D glowing sword qi wave or flying spiritual sword projectile.

var velocity: Vector3 = Vector3(16.0, 0.0, 0.0)
var damage: int = 24
var knockback: Vector2 = Vector2(5.5, 2.5)
var lifetime: float = 1.6
var pierce: bool = true
var glow_color: Color = Color(0.25, 0.95, 1.0)
var is_rain_sword: bool = false
var _hit_ids: Dictionary = {}
var _elapsed: float = 0.0


func setup(
	start_pos: Vector3,
	vel: Vector3,
	dmg: int,
	kb: Vector2,
	color: Color,
	sword_scale: Vector3 = Vector3(1.0, 1.0, 1.0),
	can_pierce: bool = true,
	life: float = 1.6,
	rain_mode: bool = false
) -> void:
	global_position = start_pos
	velocity = vel
	damage = dmg
	knockback = kb
	glow_color = color
	pierce = can_pierce
	lifetime = life
	is_rain_sword = rain_mode
	scale = sword_scale
	rotation.z = atan2(vel.y, vel.x)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 0.55, 0.9)
	shape_node.shape = box
	add_child(shape_node)

	var blade := MeshInstance3D.new()
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(1.55, 0.14, 0.18)
	blade.mesh = blade_mesh
	blade.material_override = QuinVFX.make_glow_material(glow_color, 5.2, 0.95)
	add_child(blade)

	var tip := MeshInstance3D.new()
	var tip_mesh := CylinderMesh.new()
	tip_mesh.top_radius = 0.0
	tip_mesh.bottom_radius = 0.13
	tip_mesh.height = 0.48
	tip.mesh = tip_mesh
	tip.position = Vector3(0.95, 0.0, 0.0)
	tip.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	tip.material_override = QuinVFX.make_glow_material(Color(1.0, 1.0, 1.0), 4.0, 0.98)
	add_child(tip)

	var guard := MeshInstance3D.new()
	var guard_mesh := BoxMesh.new()
	guard_mesh.size = Vector3(0.14, 0.5, 0.22)
	guard.mesh = guard_mesh
	guard.position = Vector3(-0.45, 0.0, 0.0)
	guard.material_override = QuinVFX.make_glow_material(Color(1.0, 0.85, 0.35), 3.0, 1.0)
	add_child(guard)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	global_position += velocity * delta
	global_position.z = 0.0

	if is_rain_sword and global_position.y <= 0.15:
		QuinVFX.spawn_hit_sparks(get_parent(), global_position, glow_color, 6)
		QuinVFX.spawn_ring_burst(get_parent(), Vector3(global_position.x, 0.1, 0.0), glow_color, 1.1, 0.24)
		queue_free()
		return

	if _elapsed >= lifetime:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("enemies"):
		return
	var bid := body.get_instance_id()
	if _hit_ids.has(bid):
		return
	_hit_ids[bid] = true
	if body.has_method("take_damage"):
		var dir_x := 1.0 if velocity.x >= 0.0 else -1.0
		body.take_damage(damage, Vector2(knockback.x * dir_x, knockback.y), glow_color)
	if not pierce:
		queue_free()
