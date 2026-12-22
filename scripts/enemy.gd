extends CharacterBody3D
class_name QuinEnemy
## Shadow / demonic cultivation puppet (Ma Tu) built with 3D meshes.

signal died(enemy: QuinEnemy)

const GRAVITY: float = 28.0

var max_hp: int = 85
var hp: int = 85
var move_speed: float = 3.8
var contact_damage: int = 12

var _player: Node3D
var _visual: Node3D
var _body_mat: StandardMaterial3D
var _hp_bar_fill: MeshInstance3D
var _hit_flash_timer: float = 0.0
var _attack_cd: float = 1.0
var _anim_t: float = 0.0
var _is_dead: bool = false


func setup(target_player: Node3D, start_pos: Vector3, hp_override: int = 85) -> void:
	_player = target_player
	global_position = start_pos
	max_hp = hp_override
	hp = hp_override


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 2
	collision_mask = 1
	_setup_collider()
	_build_model()


func _setup_collider() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.48
	cap.height = 1.9
	col.shape = cap
	col.position = Vector3(0.0, 0.98, 0.0)
	add_child(col)


func _build_model() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.11, 0.05, 0.09)
	_body_mat.roughness = 0.55

	var core_mat := QuinVFX.make_glow_material(Color(1.0, 0.22, 0.28), 3.6, 1.0)

	# Shadow body
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.36
	cyl.bottom_radius = 0.58
	cyl.height = 1.55
	body.mesh = cyl
	body.position = Vector3(0.0, 0.85, 0.0)
	body.material_override = _body_mat
	_visual.add_child(body)

	# Floating demonic head
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.32
	sph.height = 0.64
	head.mesh = sph
	head.position = Vector3(0.0, 1.78, 0.0)
	head.material_override = _body_mat
	_visual.add_child(head)

	# Glowing red eyes
	for z_off in [-0.11, 0.11]:
		var eye := MeshInstance3D.new()
		var eb := BoxMesh.new()
		eb.size = Vector3(0.11, 0.06, 0.07)
		eye.mesh = eb
		eye.position = Vector3(0.25, 1.82, z_off)
		eye.material_override = core_mat
		_visual.add_child(eye)

	# Horns
	for z_side in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.0
		hm.bottom_radius = 0.08
		hm.height = 0.5
		horn.mesh = hm
		horn.position = Vector3(-0.02, 2.15, z_side * 0.22)
		horn.rotation_degrees = Vector3(z_side * -24.0, 0.0, 14.0)
		horn.material_override = core_mat
		_visual.add_child(horn)

	# Floating 3D HP bar above enemy
	var bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(1.15, 0.11, 0.04)
	bg.mesh = bgm
	bg.position = Vector3(0.0, 2.62, 0.0)
	bg.material_override = QuinVFX.make_glow_material(Color(0.08, 0.06, 0.1), 0.5, 0.8)
	add_child(bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.08, 0.07, 0.06)
	_hp_bar_fill.mesh = fm
	_hp_bar_fill.position = Vector3(0.0, 2.62, 0.01)
	_hp_bar_fill.material_override = core_mat
	add_child(_hp_bar_fill)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_anim_t += delta
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	if _attack_cd > 0.0:
		_attack_cd -= delta

	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			_body_mat.albedo_color = Color(0.11, 0.05, 0.09)
			_body_mat.emission_enabled = false

	if is_instance_valid(_player):
		var dx := _player.global_position.x - global_position.x
		var dist := absf(dx)
		var dir_x := 1.0 if dx >= 0.0 else -1.0
		_visual.rotation.y = lerp_angle(_visual.rotation.y, 0.0 if dir_x > 0.0 else PI, 10.0 * delta)

		if dist > 1.35:
			velocity.x = move_toward(velocity.x, dir_x * move_speed, 18.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			if _attack_cd <= 0.0 and absf(_player.global_position.y - global_position.y) < 1.8:
				_attack_cd = 1.25
				if _player.has_method("take_damage"):
					_player.take_damage(contact_damage, dir_x)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)

	_visual.position.y = sin(_anim_t * 3.8) * 0.07

	move_and_slide()
	global_position.z = 0.0
	global_position.x = clampf(global_position.x, -26.0, 26.0)


func take_damage(amount: int, kb: Vector2, spark_color: Color = Color(0.3, 0.96, 1.0)) -> void:
	if _is_dead:
		return
	hp = maxi(0, hp - amount)
	velocity.x = kb.x
	velocity.y = maxf(velocity.y, kb.y)

	_hit_flash_timer = 0.11
	_body_mat.albedo_color = Color(1.0, 0.95, 0.95)
	_body_mat.emission_enabled = true
	_body_mat.emission = spark_color
	_body_mat.emission_energy_multiplier = 2.4

	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	_hp_bar_fill.scale.x = maxf(0.001, ratio)
	_hp_bar_fill.position.x = -0.54 * (1.0 - ratio)

	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), spark_color, 7)

	if is_instance_valid(_player) and _player.has_method("register_external_hit"):
		_player.register_external_hit()

	if hp <= 0:
		_die()


func _die() -> void:
	_is_dead = true
	QuinVFX.spawn_ring_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.28, 0.32), 2.1, 0.32)
	QuinVFX.spawn_hit_sparks(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.45, 0.35), 14)
	emit_signal("died", self)
	queue_free()
