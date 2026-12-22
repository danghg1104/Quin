extends Node3D
## Main 2.5D Xianxia arena scene controller for Quin.

var _player: QuinPlayer
var _hud: QuinHUD
var _camera: Camera3D

var _wave: int = 1
var _kills: int = 0
var _enemies_alive: int = 0

var _shake_strength: float = 0.0
var _shake_timer: float = 0.0
var _hitstop_timer: float = 0.0


func _ready() -> void:
	_build_environment()
	_build_arena()
	_build_player_and_camera()
	_build_hud()
	_spawn_wave(_wave)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.055, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.42, 0.58)
	env.ambient_light_energy = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.25
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.12, 0.2)
	env.fog_density = 0.022
	we.environment = env
	add_child(we)

	var moon_light := DirectionalLight3D.new()
	moon_light.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	moon_light.light_color = Color(0.68, 0.88, 1.0)
	moon_light.light_energy = 1.45
	add_child(moon_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-18.0, 145.0, 0.0)
	rim_light.light_color = Color(0.32, 0.9, 0.96)
	rim_light.light_energy = 0.7
	add_child(rim_light)


func _build_arena() -> void:
	# Main stone cultivation courtyard floor
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	add_child(floor_body)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 2.0, 8.0)
	col.shape = box
	col.position = Vector3(0.0, -1.0, 0.0)
	floor_body.add_child(col)

	var floor_mesh := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(60.0, 2.0, 8.0)
	floor_mesh.mesh = fm
	floor_mesh.position = Vector3(0.0, -1.0, 0.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.08, 0.11, 0.16)
	floor_mat.roughness = 0.65
	floor_mat.metallic = 0.2
	floor_mesh.material_override = floor_mat
	floor_body.add_child(floor_mesh)

	# Glowing jade edge trim along courtyard floor
	var edge := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(58.0, 0.1, 0.14)
	edge.mesh = em
	edge.position = Vector3(0.0, 0.01, 2.4)
	edge.material_override = QuinVFX.make_glow_material(Color(0.2, 0.9, 0.95), 2.2, 0.8)
	add_child(edge)

	# Giant celestial moon behind distant mountains
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 6.5
	mm.height = 13.0
	moon.mesh = mm
	moon.position = Vector3(0.0, 12.5, -26.0)
	moon.material_override = QuinVFX.make_glow_material(Color(0.75, 0.93, 1.0), 1.65, 0.95)
	add_child(moon)

	var moon_ring := MeshInstance3D.new()
	var mr := TorusMesh.new()
	mr.inner_radius = 8.4
	mr.outer_radius = 8.9
	moon_ring.mesh = mr
	moon_ring.position = Vector3(0.0, 12.5, -25.5)
	moon_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	moon_ring.material_override = QuinVFX.make_glow_material(Color(0.32, 0.9, 0.98), 2.4, 0.65)
	add_child(moon_ring)

	# Distant mountain silhouettes (3D parallax depth!)
	var mtn_mat := StandardMaterial3D.new()
	mtn_mat.albedo_color = Color(0.04, 0.075, 0.13)
	mtn_mat.roughness = 0.9
	var mtn_positions := [
		Vector3(-22.0, 3.0, -18.0),
		Vector3(-11.0, 4.5, -21.0),
		Vector3(2.0, 2.2, -19.0),
		Vector3(14.0, 5.2, -22.0),
		Vector3(25.0, 3.2, -17.0),
	]
	for i in mtn_positions.size():
		var mtn := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.25
		cm.bottom_radius = 6.5 + (i % 3) * 1.4
		cm.height = 14.0 + (i % 2) * 5.0
		mtn.mesh = cm
		mtn.position = mtn_positions[i]
		mtn.material_override = mtn_mat
		add_child(mtn)

	# Stone pillars & glowing jade lanterns flanking the courtyard
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.11, 0.14, 0.2)
	pillar_mat.roughness = 0.55
	for x in [-18.0, -9.0, 0.0, 9.0, 18.0]:
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.1, 6.2, 1.1)
		pillar.mesh = pm
		pillar.position = Vector3(x, 3.1, -3.5)
		pillar.material_override = pillar_mat
		add_child(pillar)

		var lantern := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.28
		lm.height = 0.56
		lantern.mesh = lm
		lantern.position = Vector3(x, 6.55, -3.5)
		lantern.material_override = QuinVFX.make_glow_material(Color(0.32, 0.96, 1.0), 3.6, 1.0)
		add_child(lantern)

		var light := OmniLight3D.new()
		light.position = Vector3(x, 6.55, -2.5)
		light.light_color = Color(0.28, 0.92, 1.0)
		light.light_energy = 1.8
		light.omni_range = 10.0
		add_child(light)


func _build_player_and_camera() -> void:
	_player = QuinPlayer.new()
	_player.position = Vector3(-2.0, 0.2, 0.0)
	add_child(_player)

	_camera = Camera3D.new()
	_camera.fov = 48.0
	_camera.position = Vector3(-2.0, 4.2, 14.5)
	add_child(_camera)
	_camera.look_at(Vector3(-2.0, 2.0, 0.0), Vector3.UP)

	_player.camera_shake_requested.connect(_on_camera_shake)
	_player.hitstop_requested.connect(_on_hitstop)


func _build_hud() -> void:
	_hud = QuinHUD.new()
	add_child(_hud)
	_player.stats_changed.connect(_hud.update_stats)
	_player.combo_changed.connect(_hud.update_combo)
	_player.skill_cooldown_updated.connect(_hud.update_skill_cd)
	_player.player_died.connect(_hud.show_game_over)
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	_hud.update_stats(_player.hp, _player.max_hp, _player.qi, _player.max_qi)
	_hud.update_wave(_wave, _kills)


func _spawn_wave(wave_num: int) -> void:
	var count := 2 + mini(wave_num, 5)
	_enemies_alive = count
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var spawn_x := clampf(_player.global_position.x + side * (7.5 + i * 2.4), -22.0, 22.0)
		var enemy := QuinEnemy.new()
		add_child(enemy)
		enemy.setup(_player, Vector3(spawn_x, 0.2, 0.0), 75 + wave_num * 18)
		enemy.died.connect(_on_enemy_died)


func _on_enemy_died(_enemy: QuinEnemy) -> void:
	_kills += 1
	_enemies_alive = maxi(0, _enemies_alive - 1)
	_hud.update_wave(_wave, _kills)
	if _enemies_alive == 0:
		_wave += 1
		_player.heal(18)
		_hud.update_wave(_wave, _kills)
		get_tree().create_timer(1.4).timeout.connect(func() -> void:
			if is_instance_valid(self):
				_spawn_wave(_wave)
		)


func _on_camera_shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)


func _on_hitstop(duration: float) -> void:
	_hitstop_timer = maxf(_hitstop_timer, duration)
	Engine.time_scale = 0.08


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta / maxf(0.01, Engine.time_scale)
		if _hitstop_timer <= 0.0:
			Engine.time_scale = 1.0

	if not is_instance_valid(_player):
		return

	var target_pos := Vector3(
		clampf(_player.global_position.x, -16.0, 16.0),
		clampf(_player.global_position.y * 0.35 + 4.0, 3.6, 7.0),
		14.8
	)
	_camera.global_position = _camera.global_position.lerp(target_pos, 7.5 * delta)

	if _shake_timer > 0.0:
		_shake_timer -= delta
		_camera.global_position.x += randf_range(-_shake_strength, _shake_strength)
		_camera.global_position.y += randf_range(-_shake_strength, _shake_strength)
		if _shake_timer <= 0.0:
			_shake_strength = 0.0

	var look_target := Vector3(_camera.global_position.x, maxf(1.8, _player.global_position.y * 0.35 + 1.8), 0.0)
	_camera.look_at(look_target, Vector3.UP)
