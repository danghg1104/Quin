extends CharacterBody2D
class_name QuinEnemy
## 2D Shadow demonic cultivation puppet (Ma Tu) with glowing crimson eyes and horns.

signal died(enemy: QuinEnemy)

const GRAVITY: float = 1650.0
const WORLD_MIN_X: float = -1200.0
const WORLD_MAX_X: float = 1200.0

var max_hp: int = 85
var hp: int = 85
var move_speed: float = 175.0
var contact_damage: int = 12

var _player: Node2D
var _facing: float = -1.0
var _hit_flash_timer: float = 0.0
var _attack_cd: float = 1.0
var _anim_t: float = 0.0
var _is_dead: bool = false


func setup(target_player: Node2D, start_pos: Vector2, hp_override: int = 85) -> void:
	_player = target_player
	global_position = start_pos
	max_hp = hp_override
	hp = hp_override


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 2
	collision_mask = 1
	z_index = 7

	var col := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 22.0
	cap.height = 84.0
	col.shape = cap
	col.position = Vector2(0, -42)
	add_child(col)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_anim_t += delta
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	if _attack_cd > 0.0:
		_attack_cd -= delta
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta

	if is_instance_valid(_player):
		var dx := _player.global_position.x - global_position.x
		var dist := absf(dx)
		_facing = 1.0 if dx >= 0.0 else -1.0
		if dist > 62.0:
			velocity.x = move_toward(velocity.x, _facing * move_speed, 900.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
			if _attack_cd <= 0.0 and absf(_player.global_position.y - global_position.y) < 88.0:
				_attack_cd = 1.25
				if _player.has_method("take_damage"):
					_player.take_damage(contact_damage, _facing)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)

	move_and_slide()
	global_position.x = clampf(global_position.x, WORLD_MIN_X, WORLD_MAX_X)
	queue_redraw()


func _draw() -> void:
	var f := _facing
	var bob := sin(_anim_t * 4.2) * 4.0
	var body_col := Color(0.95, 0.95, 1.0) if _hit_flash_timer > 0.0 else Color(0.08, 0.03, 0.07)
	var red := Color(1.0, 0.22, 0.28)

	# Shadow on ground
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2(0, 6), 28.0, Color(0.0, 0.0, 0.0, 0.45))
	draw_set_transform(Vector2(0, bob), 0.0, Vector2.ONE)

	# Floating ragged shadow body
	var body := PackedVector2Array([
		Vector2(-18, -62),
		Vector2(18, -62),
		Vector2(24, -14),
		Vector2(10, -2),
		Vector2(0, -14),
		Vector2(-12, -2),
		Vector2(-24, -18),
	])
	draw_colored_polygon(body, body_col)
	draw_polyline(PackedVector2Array([Vector2(-18, -62), Vector2(-24, -18), Vector2(-12, -2)]), Color(red.r, red.g, red.b, 0.48), 2.0, true)

	# Head & glowing horns
	draw_circle(Vector2(0, -72), 14.0, body_col)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -82), Vector2(-18, -104), Vector2(-2, -84)]), red)
	draw_colored_polygon(PackedVector2Array([Vector2(10, -82), Vector2(18, -104), Vector2(2, -84)]), red)

	# Fierce red eye
	draw_colored_polygon(PackedVector2Array([
		Vector2(3 * f, -74),
		Vector2(12 * f, -77),
		Vector2(11 * f, -70),
		Vector2(4 * f, -71),
	]), red)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Clean HP bar above head
	var bar_w := 56.0
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(Rect2(-bar_w * 0.5, -118, bar_w, 7), Color(0.05, 0.03, 0.06, 0.85), true)
	draw_rect(Rect2(-bar_w * 0.5 + 1, -117, (bar_w - 2) * ratio, 5), red, true)


func take_damage(amount: int, kb: Vector2, spark_color: Color = Color(0.3, 0.96, 1.0)) -> void:
	if _is_dead:
		return
	hp = maxi(0, hp - amount)
	velocity.x = kb.x
	velocity.y = minf(velocity.y, kb.y)
	_hit_flash_timer = 0.1

	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -48), spark_color, 8)
	QuinVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -102), amount, spark_color)

	if is_instance_valid(_player) and _player.has_method("register_external_hit"):
		_player.register_external_hit()

	if hp <= 0:
		_die()


func _die() -> void:
	_is_dead = true
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -46), Color(1.0, 0.28, 0.34), 2.3, 0.32)
	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -48), Color(1.0, 0.42, 0.35), 14)
	emit_signal("died", self)
	queue_free()
