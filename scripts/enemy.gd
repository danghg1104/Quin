extends CharacterBody2D
class_name QuinEnemy
## 1v1 AI Rival Fighter (Hắc Diễm — Ma Tôn / Hồn Sư Đối Thủ) for Quin Duel.

signal stats_changed(hp: int, max_hp: int, qi: float, max_qi: float)
signal died(enemy: QuinEnemy)
signal camera_shake_requested(strength: float, duration: float)
signal hitstop_requested(duration: float)
signal screen_flash_requested(color: Color, alpha: float, duration: float)

const GRAVITY: float = 1780.0
const MOVE_SPEED: float = 340.0
const DASH_SPEED: float = 920.0
const WORLD_MIN_X: float = -620.0
const WORLD_MAX_X: float = 620.0
const GROUND_Y: float = 560.0

var max_hp: int = 240
var hp: int = 240
var max_qi: float = 100.0
var qi: float = 60.0
var spirit_rings: int = 1
var is_guarding: bool = false
var can_act: bool = true

var _player: Node2D
var _facing: float = -1.0
var _hit_flash_timer: float = 0.0
var _anim_t: float = 0.0
var _is_dead: bool = false
var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _afterimage_timer: float = 0.0

var _decision_timer: float = 0.35
var _melee_cd: float = 0.65
var _skill_cd: float = 2.4
var _dash_cd: float = 1.6
var _guard_timer: float = 0.0
var _attack_lock_timer: float = 0.0
var _combo_step: int = 0
var _sword_angle: float = -0.45
var _sword_target_angle: float = -0.45
var _scarf_pts: Array[Vector2] = []


func setup(target_player: Node2D, start_pos: Vector2, hp_override: int = 240, rings: int = 1) -> void:
	_player = target_player
	global_position = start_pos
	max_hp = hp_override
	hp = hp_override
	spirit_rings = clampi(rings, 1, 5)


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 2
	collision_mask = 1
	z_index = 8

	var col := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 20.0
	cap.height = 84.0
	col.shape = cap
	col.position = Vector2(0, -42)
	add_child(col)

	for i in 7:
		_scarf_pts.append(global_position + Vector2(i * 12, -52))

	emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _physics_process(delta: float) -> void:
	_anim_t += delta
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
	if _attack_lock_timer > 0.0:
		_attack_lock_timer -= delta
	if _melee_cd > 0.0:
		_melee_cd -= delta
	if _skill_cd > 0.0:
		_skill_cd -= delta
	if _dash_cd > 0.0:
		_dash_cd -= delta
	if _guard_timer > 0.0:
		_guard_timer -= delta
		is_guarding = _guard_timer > 0.0
	else:
		is_guarding = false

	var old_qi := qi
	qi = minf(max_qi, qi + 7.5 * delta)
	if absf(qi - old_qi) > 0.05:
		emit_signal("stats_changed", hp, max_hp, qi, max_qi)

	if _is_dead or hp <= 0 or not can_act:
		is_guarding = false
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0.0, 2200.0 * delta)
		move_and_slide()
		_update_scarf(delta)
		queue_redraw()
		return

	if not is_on_floor() and not _is_dashing:
		velocity.y += GRAVITY * delta

	if _is_dashing:
		_dash_timer -= delta
		velocity.x = _facing * DASH_SPEED
		velocity.y = 0.0
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.04
			QuinVFX.spawn_afterimage(get_parent(), global_position, _facing, Color(1.0, 0.25, 0.35))
		if _dash_timer <= 0.0:
			_is_dashing = false
	elif is_instance_valid(_player):
		_run_ai(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)

	move_and_slide()
	global_position.x = clampf(global_position.x, WORLD_MIN_X, WORLD_MAX_X)
	_update_scarf(delta)

	if _attack_lock_timer <= 0.0:
		_sword_target_angle = -0.5 + sin(_anim_t * 3.6) * 0.1
	_sword_angle = lerpf(_sword_angle, _sword_target_angle, 20.0 * delta)
	queue_redraw()


func _run_ai(delta: float) -> void:
	var dx := _player.global_position.x - global_position.x
	var dist := absf(dx)
	if _attack_lock_timer <= 0.0:
		_facing = 1.0 if dx >= 0.0 else -1.0

	if is_guarding:
		velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
		return

	_decision_timer -= delta
	if _decision_timer <= 0.0:
		_decision_timer = randf_range(0.24, 0.55)
		var roll := randf()

		# Occasional defensive guard when Quin is close
		if dist < 170.0 and roll < 0.22 and _attack_lock_timer <= 0.0:
			_guard_timer = randf_range(0.35, 0.6)
			return

		# Use skills at mid/long range or when Qi is high
		if _skill_cd <= 0.0 and qi >= 25.0 and _attack_lock_timer <= 0.0:
			if qi >= 60.0 and hp <= max_hp * 0.65 and roll < 0.45:
				_cast_rival_ultimate()
				return
			elif dist > 160.0 and roll < 0.65:
				_cast_rival_wave()
				return
			elif roll < 0.5:
				_cast_rival_lightning()
				return

		# Dash in aggressively to close gap
		if dist > 260.0 and _dash_cd <= 0.0 and roll < 0.35:
			_is_dashing = true
			_dash_timer = 0.17
			_dash_cd = randf_range(1.6, 2.6)
			QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -40), Color(1.0, 0.26, 0.36), 1.6, 0.22)
			return

		# Occasional jump
		if is_on_floor() and roll < 0.14:
			velocity.y = -610.0

	if dist > 86.0:
		var spd := MOVE_SPEED * (0.55 if _attack_lock_timer > 0.0 else 1.0)
		velocity.x = move_toward(velocity.x, _facing * spd, 1800.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
		if _melee_cd <= 0.0 and _attack_lock_timer <= 0.0 and absf(_player.global_position.y - global_position.y) < 100.0:
			_do_melee_attack()


func _do_melee_attack() -> void:
	_combo_step = (_combo_step % 3) + 1
	_attack_lock_timer = 0.24 if _combo_step < 3 else 0.36
	_melee_cd = 0.36 if _combo_step < 3 else 1.05
	_sword_target_angle = 0.9 if _combo_step == 1 else (-1.2 if _combo_step == 2 else 1.45)

	var dmg := 12 if _combo_step < 3 else 20
	var col := Color(1.0, 0.26, 0.38) if _combo_step < 3 else Color(0.78, 0.28, 1.0)
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector2(_facing * 42.0, -46.0), _facing, col, 96.0 if _combo_step < 3 else 120.0, -14.0 if _combo_step == 1 else 22.0, 0.18)

	if is_instance_valid(_player):
		var hit_pos := global_position + Vector2(_facing * 64.0, -46.0)
		if hit_pos.distance_to(_player.global_position + Vector2(0, -46.0)) <= 122.0:
			if _player.has_method("take_damage"):
				_player.take_damage(dmg, _facing)


func _cast_rival_wave() -> void:
	qi = maxf(0.0, qi - 25.0)
	_skill_cd = randf_range(2.6, 3.8)
	_attack_lock_timer = 0.35
	_sword_target_angle = 0.0
	var crimson := Color(1.0, 0.22, 0.34)
	QuinVFX.spawn_magic_circle(get_parent(), global_position + Vector2(_facing * 26.0, -48.0), crimson, 76.0, 0.95, 0.45, -4.5)
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector2(_facing * 48.0, -46.0), _facing, crimson, 112.0, 0.0, 0.22)
	var proj := QuinProjectile.new()
	get_parent().add_child(proj)
	proj.setup(
		global_position + Vector2(_facing * 52.0, -48.0),
		Vector2(_facing * 760.0, 0.0),
		22,
		Vector2(220.0, -120.0),
		crimson,
		Vector2(1.45, 1.5),
		true,
		1.5,
		false,
		GROUND_Y,
		"player",
		self
	)
	emit_signal("camera_shake_requested", 6.0, 0.12)
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _cast_rival_lightning() -> void:
	qi = maxf(0.0, qi - 28.0)
	_skill_cd = randf_range(3.0, 4.4)
	_attack_lock_timer = 0.36
	var violet := Color(0.82, 0.28, 1.0)
	QuinVFX.spawn_magic_circle(get_parent(), global_position + Vector2(-_facing * 18.0, -56.0), violet, 90.0, 0.95, 0.58, 5.0)
	for i in 2:
		var delay := 0.12 + i * 0.14
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self) or _is_dead:
				return
			var start_p := global_position + Vector2(_facing * 36.0, -34.0 - i * 28.0)
			QuinVFX.spawn_lightning_bolt(get_parent(), global_position + Vector2(-_facing * 16.0, -56.0), start_p + Vector2(_facing * 120.0, 0.0), violet, 7, 22.0, 0.2)
			var proj := QuinProjectile.new()
			get_parent().add_child(proj)
			proj.setup(
				start_p,
				Vector2(_facing * 880.0, 0.0),
				18,
				Vector2(190.0, -90.0),
				violet,
				Vector2(1.2, 1.1),
				true,
				1.3,
				false,
				GROUND_Y,
				"player",
				self
			)
		)
	emit_signal("camera_shake_requested", 8.0, 0.14)
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _cast_rival_ultimate() -> void:
	qi = maxf(0.0, qi - 50.0)
	_skill_cd = 6.5
	_attack_lock_timer = 0.45
	var crimson := Color(1.0, 0.16, 0.28)
	emit_signal("screen_flash_requested", crimson, 0.22, 0.24)
	emit_signal("camera_shake_requested", 14.0, 0.3)
	QuinVFX.spawn_magic_circle(get_parent(), Vector2(global_position.x, GROUND_Y - 6.0), crimson, 190.0, 0.26, 1.1, -2.6)
	var target_x := _player.global_position.x if is_instance_valid(_player) else global_position.x + _facing * 200.0
	for i in 6:
		var delay := 0.22 + i * 0.08
		var x_pos := clampf(target_x + randf_range(-210.0, 210.0), WORLD_MIN_X + 20.0, WORLD_MAX_X - 20.0)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self) or _is_dead:
				return
			var proj := QuinProjectile.new()
			get_parent().add_child(proj)
			proj.setup(
				Vector2(x_pos, -40.0 - randf_range(0.0, 80.0)),
				Vector2(0.0, 1080.0),
				22,
				Vector2(140.0, -240.0),
				crimson,
				Vector2(1.3, 1.25),
				true,
				1.2,
				true,
				GROUND_Y,
				"player",
				self
			)
		)
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _update_scarf(delta: float) -> void:
	if _scarf_pts.is_empty():
		return
	_scarf_pts[0] = global_position + Vector2(-_facing * 10.0, -54.0)
	for i in range(1, _scarf_pts.size()):
		var prev := _scarf_pts[i - 1]
		var target := prev + Vector2(-_facing * 12.0, sin(_anim_t * 9.0 + i * 0.8) * 3.2 - 1.5)
		_scarf_pts[i] = _scarf_pts[i].lerp(target, clampf(22.0 * delta, 0.0, 1.0))


func _draw() -> void:
	var f := _facing
	var running := absf(velocity.x) > 25.0 and is_on_floor()
	var bob := sin(_anim_t * 14.0) * 3.5 if running else sin(_anim_t * 3.8) * 2.5
	var lean := (velocity.x / MOVE_SPEED) * 0.14 if not _is_dashing else f * 0.32
	var shadow := Color(0.95, 0.92, 0.95) if _hit_flash_timer > 0.0 else Color(0.09, 0.03, 0.07)
	var crimson := Color(1.0, 0.22, 0.32)

	# Contact shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2(0, 6), 28.0, Color(0.0, 0.0, 0.0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Rival Spirit Rings (crimson / black / violet)
	for r_idx in spirit_rings:
		var rc := crimson if r_idx % 2 == 0 else Color(0.75, 0.25, 1.0)
		var r_radius := 50.0 + r_idx * 16.0
		draw_set_transform(Vector2(0, -40 + bob), _anim_t * -0.22, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, r_radius, 0.0, TAU, 44, Color(rc.r, rc.g, rc.b, 0.85), 4.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Flowing crimson scarf
	if _scarf_pts.size() >= 2:
		var local_scarf := PackedVector2Array()
		for p in _scarf_pts:
			local_scarf.append(to_local(p))
		draw_polyline(local_scarf, Color(1.0, 0.2, 0.3, 0.85), 7.5, true)
		draw_polyline(local_scarf, Color(1.0, 0.72, 0.75, 0.55), 2.5, true)

	draw_set_transform(Vector2(0, bob), lean, Vector2.ONE)

	# Legs
	var stride := sin(_anim_t * 15.0) * 12.0 if running else (8.0 if not is_on_floor() else 0.0)
	draw_line(Vector2(-6, -24), Vector2(-8 - stride, -2), shadow, 8.0, true)
	draw_line(Vector2(6, -24), Vector2(8 + stride, -2), shadow, 8.0, true)

	# Silhouette demonic coat
	var robe := PackedVector2Array([
		Vector2(-15 * f, -56),
		Vector2(14 * f, -56),
		Vector2(22 * f, -16),
		Vector2(4 * f, -22),
		Vector2(-26 * f, -10),
	])
	draw_colored_polygon(robe, shadow)
	draw_polyline(PackedVector2Array([Vector2(-15 * f, -56), Vector2(-26 * f, -10), Vector2(4 * f, -22)]), Color(crimson.r, crimson.g, crimson.b, 0.72), 2.4, true)

	# Head & demonic horns
	draw_circle(Vector2(0, -68), 12.0, shadow)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -76), Vector2(-18, -102), Vector2(-1, -80)]), crimson)
	draw_colored_polygon(PackedVector2Array([Vector2(8, -76), Vector2(18, -102), Vector2(1, -80)]), crimson)
	draw_colored_polygon(PackedVector2Array([
		Vector2(2 * f, -70),
		Vector2(11 * f, -72),
		Vector2(10 * f, -66),
		Vector2(3 * f, -67),
	]), crimson)

	# Rival Crimson Spirit Blade
	draw_set_transform(Vector2(12 * f, -42 + bob), _sword_angle * f, Vector2(f, 1.0))
	draw_rect(Rect2(-3, -6, 12, 12), Color(0.85, 0.25, 0.35), true)
	draw_rect(Rect2(6, -12, 5, 24), Color(1.0, 0.8, 0.35), true)
	var blade := PackedVector2Array([
		Vector2(11, -5.0),
		Vector2(64, -4.0),
		Vector2(78, 0),
		Vector2(64, 4.0),
		Vector2(11, 5.0),
	])
	draw_colored_polygon(blade, crimson)
	draw_line(Vector2(12, 0), Vector2(73, 0), Color(1.0, 0.9, 0.9), 2.4, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Crimson guard shield dome
	if is_guarding:
		draw_arc(Vector2(8 * f, -44), 54.0, -PI * 0.65 if f > 0 else PI * 0.35, PI * 0.65 if f > 0 else PI * 1.65, 28, Color(1.0, 0.26, 0.36, 0.9), 5.0, true)


func take_damage(amount: int, kb: Vector2, spark_color: Color = Color(0.3, 0.96, 1.0)) -> void:
	if _is_dead:
		return
	if is_guarding:
		var blocked := maxi(1, int(amount * 0.22))
		hp = maxi(0, hp - blocked)
		velocity.x = kb.x * 0.45
		qi = minf(max_qi, qi + 4.0)
		QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(_facing * 26.0, -48.0), Color(1.0, 0.3, 0.4), 1.5, 0.2)
		QuinVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -102), blocked, Color(1.0, 0.72, 0.75))
		emit_signal("stats_changed", hp, max_hp, qi, max_qi)
		if is_instance_valid(_player) and _player.has_method("register_external_hit"):
			_player.register_external_hit()
		if hp <= 0:
			_die()
		return

	hp = maxi(0, hp - amount)
	velocity.x = kb.x
	velocity.y = minf(velocity.y, kb.y)
	_hit_flash_timer = 0.1

	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -48), spark_color, 9)
	QuinVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -102), amount, spark_color)
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)

	if is_instance_valid(_player) and _player.has_method("register_external_hit"):
		_player.register_external_hit()

	if hp <= 0:
		_die()


func reset_for_round(spawn_pos: Vector2, face_dir: float, rings: int) -> void:
	_is_dead = false
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_facing = face_dir
	spirit_rings = clampi(rings, 1, 5)
	hp = max_hp
	qi = 60.0
	is_guarding = false
	_is_dashing = false
	_combo_step = 0
	_attack_lock_timer = 0.0
	_melee_cd = 0.65
	_skill_cd = 2.0
	_scarf_pts.clear()
	for i in 7:
		_scarf_pts.append(global_position + Vector2(-_facing * i * 12, -52))
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)
	queue_redraw()


func _die() -> void:
	_is_dead = true
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -46), Color(1.0, 0.24, 0.34), 3.4, 0.42)
	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -48), Color(1.0, 0.42, 0.35), 18)
	emit_signal("died", self)
