extends Area2D
class_name QuinProjectile
## 2D glowing spiritual sword / sword qi wave projectile.

var velocity: Vector2 = Vector2(900.0, 0.0)
var damage: int = 24
var knockback: Vector2 = Vector2(260.0, -140.0)
var lifetime: float = 1.4
var pierce: bool = true
var glow_color: Color = Color(0.28, 0.96, 1.0)
var is_rain_sword: bool = false
var ground_y: float = 560.0
var _hit_ids: Dictionary = {}
var _elapsed: float = 0.0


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
	floor_y: float = 560.0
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
	scale = sword_scale
	rotation = vel.angle()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	z_index = 11
	body_entered.connect(_on_body_entered)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(76.0, 26.0)
	col.shape = rect
	add_child(col)


func _draw() -> void:
	# Outer aura glow
	var aura := PackedVector2Array([
		Vector2(-48, -9),
		Vector2(28, -11),
		Vector2(54, 0),
		Vector2(28, 11),
		Vector2(-48, 9),
	])
	draw_colored_polygon(aura, Color(glow_color.r, glow_color.g, glow_color.b, 0.38))

	# Crisp sword blade
	var blade := PackedVector2Array([
		Vector2(-32, -4),
		Vector2(28, -5),
		Vector2(48, 0),
		Vector2(28, 5),
		Vector2(-32, 4),
	])
	draw_colored_polygon(blade, glow_color)

	# Hot white center core
	var core := PackedVector2Array([
		Vector2(-24, -1.8),
		Vector2(30, -2),
		Vector2(44, 0),
		Vector2(30, 2),
		Vector2(-24, 1.8),
	])
	draw_colored_polygon(core, Color.WHITE)

	# Golden crossguard
	draw_rect(Rect2(-34, -12, 6, 24), Color(1.0, 0.85, 0.35), true)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	global_position += velocity * delta

	if is_rain_sword and global_position.y >= ground_y:
		QuinVFX.spawn_hit_sparks(get_parent(), global_position, glow_color, 7)
		QuinVFX.spawn_ring_burst(get_parent(), Vector2(global_position.x, ground_y), glow_color, 1.35, 0.24)
		queue_free()
		return

	if _elapsed >= lifetime:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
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
