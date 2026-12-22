extends CharacterBody3D
class_name QuinPlayer
## 2.5D Xianxia sword-cultivation hero (3D model on Z=0 action plane).

signal stats_changed(hp: int, max_hp: int, qi: float, max_qi: float)
signal combo_changed(combo: int)
signal skill_cooldown_updated(index: int, remaining: float, total: float)
signal camera_shake_requested(strength: float, duration: float)
signal hitstop_requested(duration: float)
signal player_died

const GRAVITY: float = 30.0
const MOVE_SPEED: float = 9.2
const JUMP_VELOCITY: float = 12.8
const DOUBLE_JUMP_VELOCITY: float = 11.6
const DASH_SPEED: float = 24.0
const DASH_DURATION: float = 0.19
const DASH_COOLDOWN: float = 0.55

const SKILL_COOLDOWNS: Array[float] = [2.2, 4.5, 5.0, 10.0]
const SKILL_QI_COST: Array[float] = [15.0, 25.0, 25.0, 45.0]

var max_hp: int = 120
var hp: int = 120
var max_qi: float = 100.0
var qi: float = 100.0
var facing: float = 1.0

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
var _anim_time: float = 0.0
var _sword_target_rot: Vector3 = Vector3(0.0, 0.0, -28.0)

# Visual nodes (procedural 3D Xianxia model — swap with .glb later if desired)
var _visual: Node3D
var _cape: MeshInstance3D
var _sword_pivot: Node3D
var _orbit_ring: Node3D
var _body_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1
	_setup_collider()
	_build_model()
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _setup_collider() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.85
	col.shape = cap
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)


func _build_model() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual3D"
	add_child(_visual)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.07, 0.1, 0.16)
	_body_mat.roughness = 0.42
	_body_mat.metallic = 0.25

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.18, 0.85, 0.92)
	trim_mat.emission_enabled = true
	trim_mat.emission = Color(0.15, 0.88, 0.98)
	trim_mat.emission_energy_multiplier = 1.6

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.92, 0.76, 0.32)
	gold_mat.metallic = 0.85
	gold_mat.roughness = 0.25

	# Robe / lower body
	var robe := MeshInstance3D.new()
	var robe_mesh := CylinderMesh.new()
	robe_mesh.top_radius = 0.3
	robe_mesh.bottom_radius = 0.56
	robe_mesh.height = 1.05
	robe.mesh = robe_mesh
	robe.position = Vector3(0.0, 0.55, 0.0)
	robe.material_override = _body_mat
	_visual.add_child(robe)

	# Upper torso
	var torso := MeshInstance3D.new()
	var torso_mesh := CylinderMesh.new()
	torso_mesh.top_radius = 0.34
	torso_mesh.bottom_radius = 0.28
	torso_mesh.height = 0.65
	torso.mesh = torso_mesh
	torso.position = Vector3(0.0, 1.24, 0.0)
	torso.material_override = _body_mat
	_visual.add_child(torso)

	# Jade belt sash
	var belt := MeshInstance3D.new()
	var belt_mesh := CylinderMesh.new()
	belt_mesh.top_radius = 0.31
	belt_mesh.bottom_radius = 0.33
	belt_mesh.height = 0.16
	belt.mesh = belt_mesh
	belt.position = Vector3(0.0, 0.98, 0.0)
	belt.material_override = gold_mat
	_visual.add_child(belt)

	# Head
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.26
	head_mesh.height = 0.52
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.78, 0.0)
	head.material_override = _body_mat
	_visual.add_child(head)

	# Glowing cultivation eyes
	for z_off in [-0.09, 0.09]:
		var eye := MeshInstance3D.new()
		var eye_mesh := BoxMesh.new()
		eye_mesh.size = Vector3(0.09, 0.045, 0.06)
		eye.mesh = eye_mesh
		eye.position = Vector3(0.22, 1.81, z_off)
		eye.material_override = QuinVFX.make_glow_material(Color(0.35, 0.98, 1.0), 4.5, 1.0)
		_visual.add_child(eye)

	# Immortal bamboo hat (nón tu tiên)
	var hat := MeshInstance3D.new()
	var hat_mesh := CylinderMesh.new()
	hat_mesh.top_radius = 0.04
	hat_mesh.bottom_radius = 0.68
	hat_mesh.height = 0.26
	hat.mesh = hat_mesh
	hat.position = Vector3(0.0, 2.08, 0.0)
	hat.material_override = _body_mat
	_visual.add_child(hat)

	var hat_rim := MeshInstance3D.new()
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 0.62
	rim_mesh.outer_radius = 0.69
	hat_rim.mesh = rim_mesh
	hat_rim.position = Vector3(0.0, 1.96, 0.0)
	hat_rim.material_override = trim_mat
	_visual.add_child(hat_rim)

	# Flowing spirit cape / ribbon
	_cape = MeshInstance3D.new()
	var cape_mesh := BoxMesh.new()
	cape_mesh.size = Vector3(0.14, 1.25, 0.56)
	_cape.mesh = cape_mesh
	_cape.position = Vector3(-0.34, 1.05, 0.0)
	_cape.rotation_degrees = Vector3(0.0, 0.0, 18.0)
	_cape.material_override = trim_mat
	_visual.add_child(_cape)

	# Orbiting halo of 3 spiritual swords behind back
	_orbit_ring = Node3D.new()
	_orbit_ring.position = Vector3(-0.38, 1.38, -0.35)
	_visual.add_child(_orbit_ring)
	for i in 3:
		var ang := i * TAU / 3.0
		var mini := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(0.07, 0.72, 0.05)
		mini.mesh = mb
		mini.position = Vector3(cos(ang) * 0.75, sin(ang) * 0.75, 0.0)
		mini.rotation.z = ang + PI * 0.5
		mini.material_override = QuinVFX.make_glow_material(Color(0.3, 0.95, 1.0), 3.6, 0.9)
		_orbit_ring.add_child(mini)

	# Main Spirit Sword pivot
	_sword_pivot = Node3D.new()
	_sword_pivot.position = Vector3(0.3, 1.22, 0.25)
	_visual.add_child(_sword_pivot)

	var hilt := MeshInstance3D.new()
	var hilt_mesh := CylinderMesh.new()
	hilt_mesh.top_radius = 0.045
	hilt_mesh.bottom_radius = 0.045
	hilt_mesh.height = 0.36
	hilt.mesh = hilt_mesh
	hilt.position = Vector3(0.0, -0.18, 0.0)
	hilt.material_override = gold_mat
	_sword_pivot.add_child(hilt)

	var guard := MeshInstance3D.new()
	var guard_mesh := BoxMesh.new()
	guard_mesh.size = Vector3(0.42, 0.08, 0.14)
	guard.mesh = guard_mesh
	guard.material_override = gold_mat
	_sword_pivot.add_child(guard)

	var blade := MeshInstance3D.new()
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.12, 1.65, 0.05)
	blade.mesh = blade_mesh
	blade.position = Vector3(0.0, 0.85, 0.0)
	blade.material_override = QuinVFX.make_glow_material(Color(0.35, 0.98, 1.0), 3.8, 0.96)
	_sword_pivot.add_child(blade)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_update_timers(delta)

	if hp <= 0:
		return

	# Gravity
	if not is_on_floor() and not _is_dashing:
		velocity.y -= GRAVITY * delta
	elif is_on_floor():
		_jumps_left = 2

	# Horizontal input
	var move_dir := Input.get_axis("move_left", "move_right")
	if _is_dashing:
		velocity.x = facing * DASH_SPEED
		velocity.y = 0.0
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.045
			QuinVFX.spawn_afterimage(get_parent(), global_position, Color(0.25, 0.92, 1.0))
	else:
		if move_dir != 0.0:
			facing = 1.0 if move_dir > 0.0 else -1.0
		var speed_mult := 0.55 if _attack_lock_timer > 0.0 else 1.0
		velocity.x = move_toward(velocity.x, move_dir * MOVE_SPEED * speed_mult, 65.0 * delta)

	# Actions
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
	# Keep strictly on 2D gameplay plane (Z = 0)
	global_position.z = 0.0
	global_position.x = clampf(global_position.x, -26.0, 26.0)

	_update_visuals(delta, move_dir)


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
	qi = minf(max_qi, qi + 9.0 * delta)
	if absf(qi - old_qi) > 0.01:
		emit_signal("stats_changed", hp, max_hp, qi, max_qi)


func _update_visuals(delta: float, move_dir: float) -> void:
	# Face left/right cleanly in 3D space
	var target_yaw := 0.0 if facing > 0.0 else PI
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 18.0 * delta)

	# Breathing / run tilt
	var bob := sin(_anim_time * 4.5) * 0.04 if absf(move_dir) < 0.1 else sin(_anim_time * 13.0) * 0.06
	_visual.position.y = bob
	_visual.rotation.z = lerpf(_visual.rotation.z, -move_dir * 0.12 if not _is_dashing else -facing * 0.35, 14.0 * delta)

	# Flowing cape
	_cape.rotation_degrees.z = 16.0 + absf(velocity.x) * 3.2 + sin(_anim_time * 7.0) * 6.0

	# Orbiting halo swords spin continuously
	_orbit_ring.rotation.z += delta * 1.45

	# Smoothly settle sword angle back to idle pose
	if _attack_lock_timer <= 0.0:
		_sword_target_rot = Vector3(0.0, 0.0, -32.0 + sin(_anim_time * 3.2) * 5.0)
	_sword_pivot.rotation_degrees = _sword_pivot.rotation_degrees.lerp(_sword_target_rot, 18.0 * delta)


func _do_jump() -> void:
	if _jumps_left <= 0:
		return
	if _jumps_left == 2:
		velocity.y = JUMP_VELOCITY
	else:
		velocity.y = DOUBLE_JUMP_VELOCITY
		QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector3(0.0, 0.2, 0.0), Color(0.3, 0.95, 1.0), 1.3, 0.25)
	_jumps_left -= 1


func _do_dash() -> void:
	_is_dashing = true
	_dash_timer = DASH_DURATION
	_dash_cd = DASH_COOLDOWN
	_invuln_timer = DASH_DURATION + 0.08
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector3(0.0, 0.9, 0.0), Color(0.3, 0.95, 1.0), 1.15, 0.22)


func _do_normal_attack() -> void:
	_attack_combo_step = (_attack_combo_step % 3) + 1
	_attack_reset_timer = 0.85
	_attack_lock_timer = 0.19 if _attack_combo_step < 3 else 0.27

	var dmg := 14 if _attack_combo_step == 1 else (18 if _attack_combo_step == 2 else 28)
	var kb := Vector2(3.5, 1.4) if _attack_combo_step < 3 else Vector2(7.5, 4.2)
	var color := Color(0.28, 0.95, 1.0) if _attack_combo_step == 1 else (Color(0.55, 1.0, 0.85) if _attack_combo_step == 2 else Color(1.0, 0.85, 0.35))
	var tilt := -14.0 if _attack_combo_step == 1 else (22.0 if _attack_combo_step == 2 else 5.0)
	var radius := 1.75 if _attack_combo_step < 3 else 2.25

	_sword_target_rot = Vector3(0.0, 0.0, -125.0 if _attack_combo_step == 1 else (45.0 if _attack_combo_step == 2 else -155.0))
	velocity.x += facing * (2.6 if _attack_combo_step < 3 else 4.2)

	QuinVFX.spawn_slash_arc(
		get_parent(),
		global_position + Vector3(facing * 1.1, 1.1, 0.0),
		facing,
		color,
		radius,
		tilt,
		0.17 if _attack_combo_step < 3 else 0.23
	)
	var hits := _melee_hit_enemies(Vector3(facing * 1.45, 1.0, 0.0), 2.5 if _attack_combo_step < 3 else 3.1, dmg, kb, color)
	if hits > 0:
		qi = minf(max_qi, qi + hits * 6.0)
		emit_signal("stats_changed", hp, max_hp, qi, max_qi)
		if _attack_combo_step == 3:
			emit_signal("camera_shake_requested", 0.28, 0.16)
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
	# Skill 1: Kiếm Khí — piercing cyan horizontal sword wave
	_attack_lock_timer = 0.22
	_sword_target_rot = Vector3(0.0, 0.0, -90.0)
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector3(facing * 1.2, 1.1, 0.0), facing, Color(0.2, 0.96, 1.0), 2.0, 0.0, 0.22)
	var proj := QuinProjectile.new()
	get_parent().add_child(proj)
	proj.setup(
		global_position + Vector3(facing * 1.15, 1.1, 0.0),
		Vector3(facing * 19.0, 0.0, 0.0),
		28,
		Vector2(6.5, 2.2),
		Color(0.2, 0.96, 1.0),
		Vector3(1.35, 1.65, 1.15),
		true,
		1.4
	)
	emit_signal("camera_shake_requested", 0.16, 0.1)


func _skill_phi_kiem() -> void:
	# Skill 2: Phi Kiếm — summon 3 flying spirit swords in a staggered volley
	_attack_lock_timer = 0.2
	_sword_target_rot = Vector3(0.0, 0.0, 35.0)
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector3(0.0, 1.25, 0.0), Color(0.45, 0.95, 1.0), 1.8, 0.28)
	for i in 3:
		var delay := i * 0.09
		var y_off := 0.75 + i * 0.55
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self):
				return
			var proj := QuinProjectile.new()
			get_parent().add_child(proj)
			proj.setup(
				global_position + Vector3(facing * 0.65, y_off, 0.0),
				Vector3(facing * 23.0, 0.0, 0.0),
				22,
				Vector2(5.0, 1.8),
				Color(0.6, 1.0, 0.85),
				Vector3(1.15, 1.0, 1.0),
				true,
				1.3
			)
		)
	emit_signal("camera_shake_requested", 0.22, 0.14)


func _skill_pha_khong() -> void:
	# Skill 3: Phá Không Trảm — rising crescent launcher for air combos!
	_attack_lock_timer = 0.28
	_sword_target_rot = Vector3(0.0, 0.0, 15.0)
	velocity.y = 11.2
	velocity.x = facing * 6.5
	QuinVFX.spawn_slash_arc(get_parent(), global_position + Vector3(facing * 1.1, 1.45, 0.0), facing, Color(0.85, 0.45, 1.0), 2.35, 65.0, 0.26)
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector3(0.0, 0.4, 0.0), Color(0.85, 0.45, 1.0), 2.1, 0.3)
	_melee_hit_enemies(Vector3(facing * 1.35, 1.45, 0.0), 3.3, 36, Vector2(3.0, 10.5), Color(0.88, 0.48, 1.0))
	emit_signal("camera_shake_requested", 0.32, 0.18)
	emit_signal("hitstop_requested", 0.05)


func _skill_van_kiem_quy_tong() -> void:
	# Skill 4: Vạn Kiếm Quy Tông — Ultimate golden/cyan spiritual sword rain!
	_attack_lock_timer = 0.38
	_invuln_timer = 0.8
	_sword_target_rot = Vector3(0.0, 0.0, 0.0)
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector3(0.0, 1.2, 0.0), Color(1.0, 0.84, 0.3), 4.2, 0.48)
	emit_signal("camera_shake_requested", 0.45, 0.35)
	emit_signal("hitstop_requested", 0.065)

	var center_x := global_position.x
	for i in 12:
		var delay := i * 0.055
		var x_pos := center_x + randf_range(-7.5, 7.5)
		var color := Color(1.0, 0.86, 0.32) if i % 2 == 0 else Color(0.28, 0.96, 1.0)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self):
				return
			var proj := QuinProjectile.new()
			get_parent().add_child(proj)
			proj.setup(
				Vector3(x_pos, 11.5 + randf_range(0.0, 2.5), 0.0),
				Vector3(facing * 1.8, -24.0, 0.0),
				30,
				Vector2(2.5, 5.2),
				color,
				Vector3(1.4, 1.25, 1.15),
				true,
				0.9,
				true
			)
		)


func _melee_hit_enemies(offset: Vector3, radius: float, dmg: int, kb: Vector2, color: Color) -> int:
	var hit_pos := global_position + offset
	var hits := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D):
			continue
		var enemy := node as Node3D
		var dist := hit_pos.distance_to(enemy.global_position + Vector3(0.0, 1.0, 0.0))
		if dist <= radius and enemy.has_method("take_damage"):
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
	hp = maxi(0, hp - amount)
	_invuln_timer = 0.55
	velocity.x = knockback_x * 6.5
	velocity.y = 5.0
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)
	emit_signal("camera_shake_requested", 0.3, 0.16)
	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.3, 0.35), 9)
	if hp <= 0:
		emit_signal("player_died")


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	emit_signal("stats_changed", hp, max_hp, qi, max_qi)
