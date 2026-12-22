extends Node2D
## Main 2D Shadow Knight x Xianxia arena, parallax atmosphere, camera, wave spawner, and HUD wiring.

const GROUND_Y: float = 560.0

var _player: QuinPlayer
var _hud: QuinHUD
var _camera: Camera2D

var _wave: int = 1
var _kills: int = 0
var _enemies_alive: int = 0

var _shake_strength: float = 0.0
var _shake_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _darken_timer: float = 0.0
var _embers: Array[Dictionary] = []
var _flash_rect: ColorRect


func _ready() -> void:
	Engine.max_fps = 30
	_build_ground()
	_init_embers()
	_build_player_and_camera()
	_build_hud()
	_build_fx_overlay()
	_spawn_wave(_wave)


func _build_ground() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	add_child(floor_body)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(3200.0, 200.0)
	col.shape = rect
	col.position = Vector2(0.0, GROUND_Y + 100.0)
	floor_body.add_child(col)


func _init_embers() -> void:
	for i in 48:
		_embers.append({
			"pos": Vector2(randf_range(-1300.0, 1300.0), randf_range(40.0, GROUND_Y)),
			"speed": randf_range(16.0, 44.0),
			"size": randf_range(1.6, 3.6),
			"drift": randf_range(0.0, TAU),
			"color": Color(0.32, 0.96, 1.0, randf_range(0.25, 0.65)) if i % 3 != 0 else Color(1.0, 0.86, 0.4, randf_range(0.2, 0.55)),
		})


func _build_player_and_camera() -> void:
	_player = QuinPlayer.new()
	_player.position = Vector2(-140.0, GROUND_Y)
	add_child(_player)

	_camera = Camera2D.new()
	_camera.position = Vector2(0.0, 360.0)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 7.0
	add_child(_camera)

	_player.camera_shake_requested.connect(_on_camera_shake)
	_player.hitstop_requested.connect(_on_hitstop)


func _build_hud() -> void:
	_hud = QuinHUD.new()
	add_child(_hud)
	_player.stats_changed.connect(_hud.update_stats)
	_player.combo_changed.connect(_hud.update_combo)
	_player.skill_cooldown_updated.connect(_hud.update_skill_cd)
	_player.player_died.connect(_hud.show_game_over)
	_player.spirit_ring_changed.connect(_hud.update_spirit_rings)
	_player.screen_flash_requested.connect(_on_screen_flash)
	_player.sky_darken_requested.connect(_on_sky_darken)
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	_hud.update_stats(_player.hp, _player.max_hp, _player.qi, _player.max_qi)
	_hud.update_wave(_wave, _kills)
	_hud.update_spirit_rings(_player.spirit_rings, _player.get_spirit_ring_label())


func _build_fx_overlay() -> void:
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 5
	add_child(fx_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	fx_layer.add_child(_flash_rect)


func _on_screen_flash(color: Color, alpha: float, duration: float) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = Color(color.r, color.g, color.b, alpha)
	var tw := _flash_rect.create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, duration)


func _on_sky_darken(duration: float) -> void:
	_darken_timer = maxf(_darken_timer, duration)


func _spawn_wave(wave_num: int) -> void:
	var count := 2 + mini(wave_num, 5)
	_enemies_alive = count
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var spawn_x := clampf(_player.global_position.x + side * (360.0 + i * 110.0), -1080.0, 1080.0)
		var enemy := QuinEnemy.new()
		add_child(enemy)
		enemy.setup(_player, Vector2(spawn_x, GROUND_Y), 75 + wave_num * 18)
		enemy.died.connect(_on_enemy_died)


func _on_enemy_died(_enemy: QuinEnemy) -> void:
	_kills += 1
	_enemies_alive = maxi(0, _enemies_alive - 1)
	_hud.update_wave(_wave, _kills)
	if _enemies_alive == 0:
		_wave += 1
		_player.heal(18)
		_player.unlock_next_spirit_ring()
		_hud.update_wave(_wave, _kills)
		get_tree().create_timer(1.25).timeout.connect(func() -> void:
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
	if _darken_timer > 0.0:
		_darken_timer = maxf(0.0, _darken_timer - delta)

	for e in _embers:
		e["pos"].y -= e["speed"] * delta
		e["pos"].x += sin(Time.get_ticks_msec() * 0.001 + e["drift"]) * 12.0 * delta
		if e["pos"].y < -20.0:
			e["pos"].y = GROUND_Y - 10.0
			e["pos"].x = _camera.position.x + randf_range(-780.0, 780.0)

	if is_instance_valid(_player):
		_camera.position.x = clampf(_player.global_position.x, -760.0, 760.0)
		_camera.position.y = lerpf(_camera.position.y, clampf(_player.global_position.y * 0.25 + 225.0, 280.0, 380.0), 6.0 * delta)

	if _shake_timer > 0.0:
		_shake_timer -= delta
		_camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		if _shake_timer <= 0.0:
			_shake_strength = 0.0
			_camera.offset = Vector2.ZERO

	queue_redraw()


func _draw() -> void:
	var cam_x := _camera.position.x if is_instance_valid(_camera) else 0.0

	# Deep midnight cultivation sky backdrop
	draw_rect(Rect2(cam_x - 1600, -400, 3200, 1400), Color(0.025, 0.042, 0.082), true)

	# Giant celestial moon with subtle parallax
	var moon_pos := Vector2(cam_x * 0.72, 200.0)
	draw_circle(moon_pos, 185.0, Color(0.28, 0.85, 0.96, 0.07))
	draw_circle(moon_pos, 142.0, Color(0.72, 0.92, 1.0, 0.92))
	draw_arc(moon_pos, 172.0, 0.0, TAU, 64, Color(0.32, 0.92, 1.0, 0.52), 4.0, true)

	# Distant mountain range (slow parallax)
	var far_x := cam_x * 0.55
	var far_peaks := PackedVector2Array([
		Vector2(far_x - 1100, GROUND_Y),
		Vector2(far_x - 760, 280),
		Vector2(far_x - 520, 410),
		Vector2(far_x - 240, 230),
		Vector2(far_x + 40, 390),
		Vector2(far_x + 310, 250),
		Vector2(far_x + 610, 380),
		Vector2(far_x + 880, 270),
		Vector2(far_x + 1150, GROUND_Y),
	])
	draw_colored_polygon(far_peaks, Color(0.035, 0.068, 0.12))

	# Mid mountain silhouettes (medium parallax)
	var mid_x := cam_x * 0.28
	var mid_peaks := PackedVector2Array([
		Vector2(mid_x - 1200, GROUND_Y),
		Vector2(mid_x - 860, 360),
		Vector2(mid_x - 580, 460),
		Vector2(mid_x - 320, 310),
		Vector2(mid_x - 20, 445),
		Vector2(mid_x + 260, 330),
		Vector2(mid_x + 540, 455),
		Vector2(mid_x + 840, 345),
		Vector2(mid_x + 1250, GROUND_Y),
	])
	draw_colored_polygon(mid_peaks, Color(0.048, 0.088, 0.145))

	# Soft misty band above the ground
	draw_rect(Rect2(cam_x - 1200, GROUND_Y - 120, 2400, 120), Color(0.16, 0.55, 0.68, 0.08), true)

	# Courtyard stone pillars & glowing jade lanterns
	for x in [-920.0, -460.0, 0.0, 460.0, 920.0]:
		draw_rect(Rect2(x - 22, GROUND_Y - 240, 44, 240), Color(0.05, 0.072, 0.115), true)
		draw_rect(Rect2(x - 28, GROUND_Y - 252, 56, 14), Color(0.08, 0.12, 0.18), true)
		draw_circle(Vector2(x, GROUND_Y - 270), 28.0, Color(0.28, 0.94, 1.0, 0.16))
		draw_circle(Vector2(x, GROUND_Y - 270), 10.0, Color(0.55, 1.0, 1.0))

	# Floating spirit embers
	for e in _embers:
		draw_circle(e["pos"], e["size"], e["color"])

	# Ground stone platform with glowing jade edge
	draw_rect(Rect2(-1500, GROUND_Y, 3000, 320), Color(0.032, 0.048, 0.078), true)
	draw_line(Vector2(-1500, GROUND_Y), Vector2(1500, GROUND_Y), Color(0.28, 0.96, 1.0, 0.85), 4.0, true)
	draw_line(Vector2(-1500, GROUND_Y + 4), Vector2(1500, GROUND_Y + 4), Color(0.2, 0.85, 0.95, 0.25), 10.0, true)

	# Cinematic darkening veil during ultimate (Vạn Kiếm Quy Tông)
	if _darken_timer > 0.0:
		var veil_a := clampf(_darken_timer * 0.7, 0.0, 0.62)
		draw_rect(Rect2(cam_x - 1600, -400, 3200, 1400), Color(0.0, 0.0, 0.02, veil_a), true)
