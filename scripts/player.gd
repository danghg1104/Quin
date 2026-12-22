extends CharacterBody2D
class_name QuinPlayer
## 2D Shadow Knight x Xianxia hero with silhouette art, flowing scarf physics, orbiting spirit swords, and 4 combo skills.

signal stats_changed(hp: int, max_hp: int, qi: float, max_qi: float)
signal combo_changed(combo: int)
signal skill_cooldown_updated(index: int, remaining: float, total: float)
signal camera_shake_requested(strength: float, duration: float)
signal hitstop_requested(duration: float)
signal spirit_ring_changed(count: int, tier_label: String)
signal screen_flash_requested(color: Color, alpha: float, duration: float)
signal sky_darken_requested(duration: float)
signal player_died

const GRAVITY: float = 1780.0
const MOVE_SPEED: float = 430.0
const JUMP_VELOCITY: float = -670.0
const DOUBLE_JUMP_VELOCITY: float = -610.0
const DASH_SPEED: float = 1040.0
const DASH_DURATION: float = 0.18
const DASH_COOLDOWN: float = 0.52
const WORLD_MIN_X: float = -1200.0
const WORLD_MAX_X: float = 1200.0
const GROUND_Y: float = 560.0

const SKILL_COOLDOWNS: Array[float] = [2.2, 4.5, 5.0, 10.0]
const SKILL_QI_COST: Array[float] = [15.0, 25.0, 25.0, 45.0]
const SPIRIT_RING_COLORS: Array[Color] = [
	Color(1.0, 0.9, 0.25),   # 100 năm - Vàng (Bách Niên)
	Color(0.72, 0.32, 1.0),  # 1.000 năm - Tím (Thiên Niên)
	Color(0.16, 0.18, 0.26), # 10.000 năm - Đen (Vạn Niên)
	Color(1.0, 0.18, 0.24),  # 100.000 năm - Đỏ (Thập Vạn Niên)
	Color(1.0, 0.78, 0.18),  # 1.000.000 năm - Vàng Kim (Bách Vạn Niên)
]
const SPIRIT_RING_LABELS: Array[String] = [
	"Bách Niên (Vàng)",
	"Thiên Niên (Tím)",
	"Vạn Niên (Đen)",
	"Thập Vạn Niên (Đỏ)",
	"Bách Vạn Niên (Vàng Kim)",
]

var max_hp: int = 240
var hp: int = 240
var max_qi: float = 100.0
var qi: float = 100.0
var facing: float = 1.0
var spirit_rings: int = 1
var is_guarding: bool = false
var can_act: bool = true

var _jumps_left: int = 2
var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _afterimage_timer: float = 0.0
var _invuln_timer: float = 0.0

var _attack_combo_step: int = 0
var _attack_reset_timer: float = 0.0
var _attack_lock_timer: float = 0.0
var _combo_count: int = 0
var _combo_fade_timer: float = 0.0

var _skill_cd: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _anim_t: float = 0.0
var _sword_angle: float = -0.45
var _sword_target_angle: float = -0.45
var _scarf_pts: Array[Vector2] = []


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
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
		_scarf_pts.append(global_position + Vector2(-i * 12, -52))

	emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _physics_process(delta: float) -> void:
	_anim_t += delta
	_update_timers(delta)

	if hp <= 0 or not can_act:
		is_guarding = false
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
		move_and_slide()
		_update_scarf(delta)
		queue_redraw()
		return

	if not is_on_floor() and not _is_dashing:
		velocity.y += GRAVITY * delta
	elif is_on_floor():
		_jumps_left = 2

	is_guarding = Input.is_action_pressed("guard") and is_on_floor() and not _is_dashing and _attack_lock_timer <= 0.0

	var move_dir := Input.get_axis("move_left", "move_right")
	if _is_dashing:
		velocity.x = facing * DASH_SPEED
		velocity.y = 0.0
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.038
			QuinVFX.spawn_afterimage(get_parent(), global_position, facing, Color(0.28, 0.94, 1.0))
	elif is_guarding:
		velocity.x = move_toward(velocity.x, 0.0, 3200.0 * delta)
		if move_dir != 0.0:
			facing = 1.0 if move_dir > 0.0 else -1.0
	else:
		if move_dir != 0.0:
			facing = 1.0 if move_dir > 0.0 else -1.0
		var speed_mult := 0.55 if _attack_lock_timer > 0.0 else 1.0
		velocity.x = move_toward(velocity.x, move_dir * MOVE_SPEED * speed_mult, 2900.0 * delta)

	if not is_guarding:
		if Input.is_action_just_pressed("jump") and not _is_dashing:
			_do_jump()
		if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0 and not _is_dashing:
			_do_dash()
		if Input.is_action_just_pressed("attack") and _attack_lock_timer <= 0.0:
			_do_normal_attack()

		if Input.is_action_just_pressed("skill_1"):
			_try_skill(0)
		elif Input.is_action_just_pressed("skill_2"):
			_try_skill(1)
		elif Input.is_action_just_pressed("skill_3"):
			_try_skill(2)
		elif Input.is_action_just_pressed("skill_4"):
			_try_skill(3)

	move_and_slide()
	global_position.x = clampf(global_position.x, WORLD_MIN_X, WORLD_MAX_X)

	_update_scarf(delta)
	if _attack_lock_timer <= 0.0:
		_sword_target_angle = -0.52 + sin(_anim_t * 3.8) * 0.1
	_sword_angle = lerpf(_sword_angle, _sword_target_angle, 22.0 * delta)
	queue_redraw()


func _update_scarf(delta: float) -> void:
	if _scarf_pts.is_empty():
		return
	_scarf_pts[0] = global_position + Vector2(-facing * 10.0, -54.0)
	for i in range(1, _scarf_pts.size()):
		var prev := _scarf_pts[i - 1]
		var target := prev + Vector2(-facing * 12.0, sin(_anim_t * 9.0 + i * 0.8) * 3.2 - 1.5)
		_scarf_pts[i] = _scarf_pts[i].lerp(target, clampf(22.0 * delta, 0.0, 1.0))


func _draw() -> void:
	var f := facing
	var running := absf(velocity.x) > 25.0 and is_on_floor()
	var bob := sin(_anim_t * 14.0) * 3.5 if running else sin(_anim_t * 3.8) * 2.5
	var lean := (velocity.x / MOVE_SPEED) * 0.14 if not _is_dashing else f * 0.32

	# Contact shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2(0, 6), 28.0, Color(0.0, 0.0, 0.0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Douluo Dalu Spirit Rings (Hồn Hoàn) orbiting around Quin
	for r_idx in spirit_rings:
		var r_col: Color = SPIRIT_RING_COLORS[r_idx]
		var r_radius := 52.0 + r_idx * 17.0
		var r_pulse := sin(_anim_t * 2.8 + r_idx * 0.9) * 3.5
		draw_set_transform(Vector2(0, -40 + bob + r_pulse * 0.4), _anim_t * 0.18 * (1 if r_idx % 2 == 0 else -1), Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, r_radius, 0.0, TAU, 48, Color(r_col.r, r_col.g, r_col.b, 0.92), 5.5 if r_idx == 4 else 4.2, true)
		if r_idx == 2:
			# Black 10,000-year ring gets a crisp violet-white outer sheen so it pops against dark sky
			draw_arc(Vector2.ZERO, r_radius + 3.0, 0.0, TAU, 48, Color(0.68, 0.45, 1.0, 0.65), 1.8, true)
		else:
			draw_arc(Vector2.ZERO, r_radius - 2.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.45), 1.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Flowing glowing scarf & silver-white hair ribbon (Tiên Nghịch vibe)
	if _scarf_pts.size() >= 2:
		var local_scarf := PackedVector2Array()
		var hair_ribbon := PackedVector2Array()
		for i in _scarf_pts.size():
			var lp := to_local(_scarf_pts[i])
			local_scarf.append(lp)
			hair_ribbon.append(lp + Vector2(0, -14.0 + sin(_anim_t * 7.0 + i) * 2.5))
		draw_polyline(hair_ribbon, Color(0.92, 0.96, 1.0, 0.85), 4.5, true)
		draw_polyline(local_scarf, Color(0.18, 0.86, 0.96, 0.88), 7.5, true)
		draw_polyline(local_scarf, Color(0.75, 1.0, 1.0, 0.6), 2.5, true)

	# Orbiting halo of 3 tiny emerald bamboo spirit swords (Phàm Nhân Tu Tiên vibe)
	var halo_center := Vector2(-f * 16.0, -56.0 + bob)
	for i in 3:
		var ang := _anim_t * 1.9 + i * TAU / 3.0
		var sp := halo_center + Vector2(cos(ang) * 34.0, sin(ang) * 22.0)
		draw_set_transform(sp, ang + PI * 0.5, Vector2.ONE)
		draw_rect(Rect2(-2.2, -16, 4.4, 32), Color(0.22, 0.96, 0.68, 0.92), true)
		draw_rect(Rect2(-1.0, -14, 2.0, 26), Color.WHITE, true)
		draw_rect(Rect2(-5.5, 8, 11.0, 3.0), Color(1.0, 0.85, 0.32), true)
	draw_set_transform(Vector2(0, bob), lean, Vector2.ONE)

	var shadow := Color(0.04, 0.06, 0.1)
	var rim := Color(0.22, 0.9, 0.98)

	# Animated legs
	var stride := sin(_anim_t * 15.0) * 12.0 if running else (8.0 if not is_on_floor() else 0.0)
	draw_line(Vector2(-6, -24), Vector2(-8 - stride, -2), shadow, 8.0, true)
	draw_line(Vector2(6, -24), Vector2(8 + stride, -2), shadow, 8.0, true)

	# Silhouette cultivation robe / cloak
	var robe := PackedVector2Array([
		Vector2(-15 * f, -56),
		Vector2(14 * f, -56),
		Vector2(20 * f, -16),
		Vector2(4 * f, -22),
		Vector2(-26 * f, -10),
	])
	draw_colored_polygon(robe, shadow)
	# Glowing jade trim on robe edge
	draw_polyline(PackedVector2Array([Vector2(-15 * f, -56), Vector2(-26 * f, -10), Vector2(4 * f, -22)]), Color(rim.r, rim.g, rim.b, 0.72), 2.4, true)
	# Gold belt sash
	draw_rect(Rect2(-15, -36, 30, 5), Color(0.95, 0.78, 0.32), true)

	# Head
	draw_circle(Vector2(0, -68), 11.5, shadow)
	# Fierce glowing cyan eye
	var eye := PackedVector2Array([
		Vector2(2 * f, -70),
		Vector2(10 * f, -71),
		Vector2(9 * f, -66),
		Vector2(3 * f, -67),
	])
	draw_colored_polygon(eye, Color(0.42, 1.0, 1.0))

	# Conical immortal bamboo hat (nón trúc tu tiên)
	var hat := PackedVector2Array([
		Vector2(-32 * f, -74),
		Vector2(0, -92),
		Vector2(32 * f, -74),
	])
	draw_colored_polygon(hat, shadow)
	draw_line(Vector2(-33 * f, -74), Vector2(33 * f, -74), rim, 2.8, true)

	# Main Spirit Sword
	draw_set_transform(Vector2(12 * f, -42 + bob), _sword_angle * f, Vector2(f, 1.0))
	draw_rect(Rect2(-3, -6, 12, 12), Color(0.95, 0.78, 0.32), true)
	draw_rect(Rect2(6, -12, 5, 24), Color(0.95, 0.78, 0.32), true)
	var blade := PackedVector2Array([
		Vector2(11, -4.5),
		Vector2(62, -3.5),
		Vector2(76, 0),
		Vector2(62, 3.5),
		Vector2(11, 4.5),
	])
	draw_colored_polygon(blade, Color(0.28, 0.96, 1.0))
	draw_line(Vector2(12, 0), Vector2(72, 0), Color.WHITE, 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Glowing Spirit Shield dome when guarding (S / Down)
	if is_guarding:
		draw_arc(Vector2(8 * f, -44), 54.0, -PI * 0.65 if f > 0 else PI * 0.35, PI * 0.65 if f > 0 else PI * 1.65, 28, Color(0.28, 0.96, 1.0, 0.9), 5.0, true)
		draw_arc(Vector2(8 * f, -44), 48.0, -PI * 0.6 if f > 0 else PI * 0.4, PI * 0.6 if f > 0 else PI * 1.6, 24, Color(1.0, 0.95, 0.65, 0.65), 2.5, true)


func _update_timers(delta: float) -> void:
	if _dash_cd > 0.0:
		_dash_cd = maxf(0.0, _dash_cd - delta)
	if _dash_timer > 0.0:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_is_dashing = false
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if _attack_lock_timer > 0.0:
		_attack_lock_timer -= delta
	if _attack_reset_timer > 0.0:
		_attack_reset_timer -= delta
		if _attack_reset_timer <= 0.0:
			_attack_combo_step = 0
	if _combo_fade_timer > 0.0:
		_combo_fade_timer -= delta
		if _combo_fade_timer <= 0.0 and _combo_count > 0:
			_combo_count = 0
			emit_signal("combo_changed", _combo_count)

	for i in 4:
		if _skill_cd[i] > 0.0:
			_skill_cd[i] = maxf(0.0, _skill_cd[i] - delta)
			emit_signal("skill_cooldown_updated", i, _skill_cd[i], SKILL_COOLDOWNS[i])

	var old_qi := qi
	qi = minf(max_qi, qi + 9.5 * delta)
	if absf(qi - old_qi) > 0.01:
		emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _do_jump() -> void:
	if _jumps_left <= 0:
		return
	if _jumps_left == 2:
		velocity.y = JUMP_VELOCITY
	else:
		velocity.y = DOUBLE_JUMP_VELOCITY
		QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -10), Color(0.32, 0.96, 1.0), 1.8, 0.25)
	_jumps_left -= 1


func _do_dash() -> void:
	_is_dashing = true
	_dash_timer = DASH_DURATION
	_dash_cd = DASH_COOLDOWN
	_invuln_timer = DASH_DURATION + 0.09
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -40), Color(0.32, 0.96, 1.0), 1.5, 0.22)


func _do_normal_attack() -> void:
	_attack_combo_step = (_attack_combo_step % 3) + 1
	_attack_reset_timer = 0.85
	_attack_lock_timer = 0.18 if _attack_combo_step < 3 else 0.26

	var dmg := 14 if _attack_combo_step == 1 else (18 if _attack_combo_step == 2 else 30)
	var kb := Vector2(180.0, -90.0) if _attack_combo_step < 3 else Vector2(360.0, -240.0)
	var color := Color(0.28, 0.96, 1.0) if _attack_combo_step == 1 else (Color(0.55, 1.0, 0.85) if _attack_combo_step == 2 else Color(1.0, 0.85, 0.32))
	var tilt := -14.0 if _attack_combo_step == 1 else (24.0 if _attack_combo_step == 2 else 4.0)
	var radius := 88.0 if _attack_combo_step < 3 else 118.0

	_sword_target_angle = 0.85 if _attack_combo_step == 1 else (-1.25 if _attack_combo_step == 2 else 1.45)
	velocity.x += facing * (130.0 if _attack_combo_step < 3 else 220.0)

	QuinVFX.spawn_slash_arc(
		get_parent(),
		global_position + Vector2(facing * 40.0, -46.0),
		facing,
		color,
		radius,
		tilt,
		0.15 if _attack_combo_step < 3 else 0.22
	)
	var hits := _melee_hit_enemies(Vector2(facing * 68.0, -46.0), 115.0 if _attack_combo_step < 3 else 148.0, dmg, kb, color)
	if hits > 0:
		qi = minf(max_qi, qi + hits * 6.0)
		emit_signal("stats_changed", hp, max_hp, qi, max_qi)
		if _attack_combo_step == 3:
			emit_signal("camera_shake_requested", 10.0, 0.16)
			emit_signal("hitstop_requested", 0.045)


func _try_skill(index: int) -> void:
	if _skill_cd[index] > 0.0 or qi < SKILL_QI_COST[index]:
		return
	qi -= SKILL_QI_COST[index]
	_skill_cd[index] = SKILL_COOLDOWNS[index]
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)
	emit_signal("skill_cooldown_updated", index, _skill_cd[index], SKILL_COOLDOWNS[index])

	match index:
		0:
			_skill_kiem_khi()
		1:
			_skill_phi_kiem()
		2:
			_skill_pha_khong()
		3:
			_skill_van_kiem_quy_tong()


func _skill_kiem_khi() -> void:
	# Skill 1 (Phàm Nhân Tu Tiên): Thanh Trúc Kiếm Khí — massive jade crescent + comet sword wave + bamboo ring
	_attack_lock_timer = 0.2
	_sword_target_angle = 0.0
	var emerald := Color(0.22, 0.96, 0.68)
	var dmg := int(30 * (1.0 + (spirit_rings - 1) * 0.12))
	QuinVFX.spawn_magic_circle(get_parent(), global_position + Vector2(facing * 24.0, -48.0), emerald, 78.0, 0.95, 0.46, 4.5)
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector2(facing * 46.0, -46.0), facing, emerald, 118.0, 0.0, 0.22)
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector2(facing * 62.0, -46.0), facing, Color(0.75, 1.0, 0.9), 86.0, -10.0, 0.18)
	var proj := QuinProjectile.new()
	get_parent().add_child(proj)
	proj.setup(
		global_position + Vector2(facing * 56.0, -48.0),
		Vector2(facing * 980.0, 0.0),
		dmg,
		Vector2(290.0, -110.0),
		emerald,
		Vector2(1.6, 1.75),
		true,
		1.3
	)
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(facing * 52.0, -48.0), emerald, 2.2, 0.25)
	emit_signal("camera_shake_requested", 7.0, 0.12)
	emit_signal("screen_flash_requested", emerald, 0.12, 0.14)


func _skill_phi_kiem() -> void:
	# Skill 2 (Tiên Nghịch): Cổ Thần Phi Kiếm — crimson-silver lightning formation + 3 thunder swords!
	_attack_lock_timer = 0.18
	_sword_target_angle = -0.9
	var crimson := Color(1.0, 0.28, 0.38)
	var dmg := int(22 * (1.0 + (spirit_rings - 1) * 0.12))
	QuinVFX.spawn_magic_circle(get_parent(), global_position + Vector2(-facing * 18.0, -56.0), crimson, 96.0, 0.95, 0.62, -5.0)
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -52), crimson, 2.6, 0.3)
	emit_signal("screen_flash_requested", crimson, 0.16, 0.18)
	for i in 3:
		var delay := i * 0.085
		var y_off := -28.0 - i * 30.0
		var col := crimson if i != 1 else Color(0.92, 0.96, 1.0)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self):
				return
			var start_p := global_position + Vector2(facing * 36.0, y_off)
			QuinVFX.spawn_lightning_bolt(get_parent(), global_position + Vector2(-facing * 18.0, -56.0), start_p + Vector2(facing * 120.0, 0.0), col, 8, 22.0, 0.22)
			var proj := QuinProjectile.new()
			get_parent().add_child(proj)
			proj.setup(
				start_p,
				Vector2(facing * 1160.0, 0.0),
				dmg,
				Vector2(240.0, -90.0),
				col,
				Vector2(1.25, 1.15),
				true,
				1.25
			)
		)
	emit_signal("camera_shake_requested", 10.0, 0.16)


func _skill_pha_khong() -> void:
	# Skill 3 (Đấu La Đại Lục): Hồn Kỹ Phá Không — soaring Spirit Ring beam + formation + double slash launcher!
	_attack_lock_timer = 0.26
	_sword_target_angle = -1.45
	velocity.y = -590.0
	velocity.x = facing * 310.0
	var ring_col: Color = SPIRIT_RING_COLORS[mini(spirit_rings - 1, SPIRIT_RING_COLORS.size() - 1)]
	var dmg := int(38 * (1.0 + (spirit_rings - 1) * 0.12))
	QuinVFX.spawn_magic_circle(get_parent(), Vector2(global_position.x, GROUND_Y - 6.0), ring_col, 155.0, 0.28, 0.85, 3.2)
	QuinVFX.spawn_pillar_beam(get_parent(), Vector2(global_position.x + facing * 36.0, GROUND_Y), ring_col, 110.0, 680.0, 0.34)
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector2(facing * 42.0, -64.0), facing, ring_col, 142.0, -62.0, 0.28)
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector2(facing * 42.0, -64.0), facing, Color.WHITE, 108.0, -52.0, 0.2)
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -18), ring_col, 3.4, 0.34)
	_melee_hit_enemies(Vector2(facing * 58.0, -64.0), 175.0, dmg, Vector2(140.0, -570.0), ring_col)
	emit_signal("camera_shake_requested", 14.0, 0.22)
	emit_signal("hitstop_requested", 0.055)
	emit_signal("screen_flash_requested", ring_col, 0.22, 0.22)


func _skill_van_kiem_quy_tong() -> void:
	# Skill 4 (Luyện Khí 10 Vạn Năm): Vạn Kiếm Quy Tông — sky-darkening ultimate golden sword rain!
	_attack_lock_timer = 0.34
	_invuln_timer = 0.95
	_sword_target_angle = -1.55
	var gold := Color(1.0, 0.86, 0.3)
	var dmg := int(34 * (1.0 + (spirit_rings - 1) * 0.12))
	emit_signal("sky_darken_requested", 1.35)
	emit_signal("screen_flash_requested", gold, 0.3, 0.28)
	QuinVFX.spawn_magic_circle(get_parent(), Vector2(global_position.x, GROUND_Y - 6.0), gold, 240.0, 0.26, 1.35, 2.2)
	QuinVFX.spawn_magic_circle(get_parent(), Vector2(global_position.x, 90.0), gold, 210.0, 0.22, 1.25, -2.8)
	QuinVFX.spawn_pillar_beam(get_parent(), Vector2(global_position.x, GROUND_Y), gold, 130.0, 740.0, 0.42)
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -52), gold, 5.4, 0.48)
	emit_signal("camera_shake_requested", 18.0, 0.4)
	emit_signal("hitstop_requested", 0.07)

	var center_x := global_position.x
	for i in 16:
		var delay := i * 0.048
		var x_pos := center_x + randf_range(-380.0, 380.0)
		var color := gold if i % 2 == 0 else Color(0.95, 0.98, 1.0)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self):
				return
			var proj := QuinProjectile.new()
			get_parent().add_child(proj)
			proj.setup(
				Vector2(x_pos, -40.0 - randf_range(0.0, 120.0)),
				Vector2(facing * 90.0, 1280.0),
				dmg,
				Vector2(140.0, -300.0),
				color,
				Vector2(1.45, 1.35),
				true,
				1.2,
				true,
				GROUND_Y
			)
		)


func get_spirit_ring_label() -> String:
	return SPIRIT_RING_LABELS[clampi(spirit_rings - 1, 0, SPIRIT_RING_LABELS.size() - 1)]


func unlock_next_spirit_ring() -> void:
	if spirit_rings >= SPIRIT_RING_COLORS.size():
		return
	spirit_rings += 1
	var col: Color = SPIRIT_RING_COLORS[spirit_rings - 1]
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -48), col, 4.2, 0.5)
	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -48), col, 14)
	emit_signal("camera_shake_requested", 12.0, 0.22)
	emit_signal("spirit_ring_changed", spirit_rings, get_spirit_ring_label())


func _melee_hit_enemies(offset: Vector2, radius: float, dmg: int, kb: Vector2, color: Color) -> int:
	var hit_pos := global_position + offset
	var hits := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node2D):
			continue
		var enemy := node as Node2D
		if hit_pos.distance_to(enemy.global_position + Vector2(0, -46)) <= radius and enemy.has_method("take_damage"):
			enemy.take_damage(dmg, Vector2(kb.x * facing, kb.y), color)
			hits += 1
	if hits > 0:
		_register_combo_hit(hits)
	return hits


func register_external_hit() -> void:
	_register_combo_hit(1)
	qi = minf(max_qi, qi + 3.0)
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _register_combo_hit(amount: int) -> void:
	_combo_count += amount
	_combo_fade_timer = 2.6
	emit_signal("combo_changed", _combo_count)


func take_damage(amount: int, knockback_x: float) -> void:
	if _invuln_timer > 0.0 or hp <= 0:
		return
	if is_guarding:
		var blocked_dmg := maxi(1, int(amount * 0.2))
		hp = maxi(0, hp - blocked_dmg)
		qi = minf(max_qi, qi + 5.0)
		velocity.x = knockback_x * 160.0
		_invuln_timer = 0.22
		emit_signal("stats_changed", hp, max_hp, qi, max_qi)
		emit_signal("camera_shake_requested", 5.0, 0.09)
		QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector2(facing * 28.0, -48.0), Color(0.32, 0.98, 1.0), 1.6, 0.2)
		QuinVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -96), blocked_dmg, Color(0.6, 0.95, 1.0))
		if hp <= 0:
			emit_signal("player_died")
		return
	hp = maxi(0, hp - amount)
	_invuln_timer = 0.42
	velocity.x = knockback_x * 300.0
	velocity.y = -240.0
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)
	emit_signal("camera_shake_requested", 10.0, 0.15)
	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -48), Color(1.0, 0.3, 0.35), 10)
	QuinVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -96), amount, Color(1.0, 0.35, 0.35))
	if hp <= 0:
		emit_signal("player_died")


func reset_for_round(spawn_pos: Vector2, face_dir: float) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	facing = face_dir
	hp = max_hp
	qi = max_qi
	is_guarding = false
	_is_dashing = false
	_invuln_timer = 0.2
	_attack_combo_step = 0
	_attack_lock_timer = 0.0
	_combo_count = 0
	for i in 4:
		_skill_cd[i] = 0.0
		emit_signal("skill_cooldown_updated", i, 0.0, SKILL_COOLDOWNS[i])
	_scarf_pts.clear()
	for i in 7:
		_scarf_pts.append(global_position + Vector2(-facing * i * 12, -52))
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)
	emit_signal("combo_changed", 0)
	queue_redraw()


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)
