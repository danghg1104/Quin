extends Area2D
class_name QuinProjectile
## Additive-glowing 2D spiritual sword / sword qi wave with dynamic comet trail and impact lightning pillars.

var velocity: Vector2 = Vector2(900.0, 0.0)
var damage: int = 24
var knockback: Vector2 = Vector2(260.0, -140.0)
var lifetime: float = 1.4
var pierce: bool = true
var glow_color: Color = Color(0.28, 0.96, 1.0)
var is_rain_sword: bool = false
var ground_y: float = 560.0
var target_group: String = "enemies"
var owner_node: Node = null
var _hit_ids: Dictionary = {}
var _elapsed: float = 0.0
var _trail: Line2D
var _trail_pts: PackedVector2Array = PackedVector2Array()
var _spark_timer: float = 0.0


func setup(
	start_pos: Vector2,
	vel: Vector2,
	dmg: int,
	kb: Vector2,
	color: Color,
	sword_scale: Vector2 = Vector2.ONE,
	can_pierce: bool = true,
	life: float = 1.4,
	rain_mode: bool = false,
	floor_y: float = 560.0,
	tgt_group: String = "enemies",
	src_owner: Node = null
) -> void:
	global_position = start_pos
	velocity = vel
	damage = dmg
	knockback = kb
	glow_color = color
	pierce = can_pierce
	lifetime = life
	is_rain_sword = rain_mode
	ground_y = floor_y
	target_group = tgt_group
	owner_node = src_owner
	scale = sword_scale
	rotation = vel.angle()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	z_index = 12
	material = QuinVFX.get_additive_material()
	body_entered.connect(_on_body_entered)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(88.0, 32.0)
	col.shape = rect
	add_child(col)

	# Dynamic comet trail in parent space
	_trail = Line2D.new()
	_trail.material = QuinVFX.get_additive_material()
	_trail.width = 16.0 if is_rain_sword else 14.0
	_trail.default_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.55)
	_trail.z_index = 10
	var grad := Gradient.new()
	grad.set_color(0, Color(glow_color.r, glow_color.g, glow_color.b, 0.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.9))
	_trail.gradient = grad
	get_parent().add_child(_trail)


func _draw() -> void:
	# Wide soft additive aura bloom
	var bloom := PackedVector2Array([
		Vector2(-58, -16),
		Vector2(28, -18),
		Vector2(66, 0),
		Vector2(28, 18),
		Vector2(-58, 16),
	])
	draw_colored_polygon(bloom, Color(glow_color.r, glow_color.g, glow_color.b, 0.28))

	# Outer sharp energy aura
	var aura := PackedVector2Array([
		Vector2(-48, -9),
		Vector2(30, -11),
		Vector2(58, 0),
		Vector2(30, 11),
		Vector2(-48, 9),
	])
	draw_colored_polygon(aura, Color(glow_color.r, glow_color.g, glow_color.b, 0.58))

	# Crisp sword blade
	var blade := PackedVector2Array([
		Vector2(-34, -4.5),
		Vector2(30, -5.5),
		Vector2(52, 0),
		Vector2(30, 5.5),
		Vector2(-34, 4.5),
	])
	draw_colored_polygon(blade, glow_color)

	# White-hot energy core
	var core := PackedVector2Array([
		Vector2(-24, -2.0),
		Vector2(32, -2.4),
		Vector2(47, 0),
		Vector2(32, 2.4),
		Vector2(-24, 2.0),
	])
	draw_colored_polygon(core, Color.WHITE)

	# Golden glowing crossguard
	draw_rect(Rect2(-36, -13, 6.5, 26), Color(1.0, 0.88, 0.35), true)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	global_position += velocity * delta

	if is_instance_valid(_trail):
		_trail_pts.append(global_position)
		if _trail_pts.size() > 8:
			_trail_pts.remove_at(0)
		_trail.points = _trail_pts

	_spark_timer -= delta
	if _spark_timer <= 0.0:
		_spark_timer = 0.045
		QuinVFX.spawn_hit_sparks(get_parent(), global_position, glow_color, 1)

	if is_rain_sword and global_position.y >= ground_y:
		var impact_pos := Vector2(global_position.x, ground_y)
		QuinVFX.spawn_pillar_beam(get_parent(), impact_pos, glow_color, 58.0, 660.0, 0.28)
		QuinVFX.spawn_hit_sparks(get_parent(), impact_pos, glow_color, 11)
		QuinVFX.spawn_ring_burst(get_parent(), impact_pos, glow_color, 2.1, 0.28)
		QuinVFX.spawn_lightning_bolt(get_parent(), impact_pos + Vector2(randf_range(-40, 40), -520), impact_pos, glow_color, 7, 22.0, 0.18)
		_cleanup()
		return

	if _elapsed >= lifetime:
		_cleanup()


func _cleanup() -> void:
	if is_instance_valid(_trail):
		var old_trail := _trail
		var tw := old_trail.create_tween()
		tw.tween_property(old_trail, "modulate:a", 0.0, 0.16)
		tw.chain().tween_callback(old_trail.queue_free)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(target_group):
		return
	var bid := body.get_instance_id()
	if _hit_ids.has(bid):
		return
	_hit_ids[bid] = true
	if body.has_method("take_damage"):
		var dir_x := 1.0 if velocity.x >= 0.0 else -1.0
		if target_group == "player":
			body.take_damage(damage, dir_x)
		else:
			body.take_damage(damage, Vector2(knockback.x * dir_x, knockback.y), glow_color)
	if is_instance_valid(owner_node) and owner_node.has_method("register_external_hit"):
		owner_node.register_external_hit()
	if not pierce:
		_cleanup()
