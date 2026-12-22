extends Node2D
## Main 2D 1v1 Xianxia Duel Fighting Game (Shinobi Dual style) arena controller for Quin.

const GROUND_Y: float = 560.0
const ROUND_TIME: float = 99.0

var _player: QuinPlayer
var _rival: QuinEnemy
var _hud: QuinHUD
var _camera: Camera2D

var _round_num: int = 1
var _p1_wins: int = 0
var _p2_wins: int = 0
var _round_timer: float = ROUND_TIME
var _round_active: bool = false
var _match_over: bool = false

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
	_build_fighters_and_camera()
	_build_hud()
	_build_fx_overlay()
	_start_round()


func _build_ground() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	add_child(floor_body)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(2000.0, 200.0)
	col.shape = rect
	col.position = Vector2(0.0, GROUND_Y + 100.0)
	floor_body.add_child(col)


func _init_embers() -> void:
	for i in 44:
		_embers.append({
			"pos": Vector2(randf_range(-800.0, 800.0), randf_range(40.0, GROUND_Y)),
			"speed": randf_range(16.0, 44.0),
			"size": randf_range(1.6, 3.6),
			"drift": randf_range(0.0, TAU),
			"color": Color(0.32, 0.96, 1.0, randf_range(0.25, 0.65)) if i % 3 != 0 else Color(1.0, 0.86, 0.4, randf_range(0.2, 0.55)),
		})


func _build_fighters_and_camera() -> void:
	_player = QuinPlayer.new()
	_player.position = Vector2(-240.0, GROUND_Y)
	add_child(_player)

	_rival = QuinEnemy.new()
	_rival.setup(_player, Vector2(240.0, GROUND_Y), 240, 1)
	add_child(_rival)

	_camera = Camera2D.new()
	_camera.position = Vector2(0.0, 355.0)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	add_child(_camera)

	_player.camera_shake_requested.connect(_on_camera_shake)
	_player.hitstop_requested.connect(_on_hitstop)
	_player.screen_flash_requested.connect(_on_screen_flash)
	_player.sky_darken_requested.connect(_on_sky_darken)
	_player.player_died.connect(_on_player_ko)

	_rival.camera_shake_requested.connect(_on_camera_shake)
	_rival.hitstop_requested.connect(_on_hitstop)
	_rival.screen_flash_requested.connect(_on_screen_flash)
	_rival.died.connect(_on_rival_ko)


func _build_hud() -> void:
	_hud = QuinHUD.new()
	add_child(_hud)
	_player.stats_changed.connect(_hud.update_stats)
	_player.combo_changed.connect(_hud.update_combo)
	_player.skill_cooldown_updated.connect(_hud.update_skill_cd)
	_player.spirit_ring_changed.connect(_hud.update_spirit_rings)
	_rival.stats_changed.connect(_hud.update_rival_stats)
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())

	_hud.update_stats(_player.hp, _player.max_hp, _player.qi, _player.max_qi)
	_hud.update_rival_stats(_rival.hp, _rival.max_hp, _rival.qi, _rival.max_qi)
	_hud.update_spirit_rings(_player.spirit_rings, _player.get_spirit_ring_label())
	_hud.update_round_info(_round_num, _p1_wins, _p2_wins)


func _build_fx_overlay() -> void:
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 5
	add_child(fx_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	fx_layer.add_child(_flash_rect)


func _start_round() -> void:
	_round_active = false
	_round_timer = ROUND_TIME
	_player.can_act = false
	_rival.can_act = false
	_player.reset_for_round(Vector2(-240.0, GROUND_Y), 1.0)
	_rival.reset_for_round(Vector2(240.0, GROUND_Y), -1.0, _round_num)
	_hud.update_round_info(_round_num, _p1_wins, _p2_wins)
	_hud.update_timer(_round_timer)
	_hud.show_banner("HIỆP %d" % _round_num, Color(1.0, 0.9, 0.36), 0.75)

	get_tree().create_timer(0.95).timeout.connect(func() -> void:
		if not is_instance_valid(self) or _match_over:
			return
		_hud.show_banner("CHIẾN!", Color(0.35, 0.98, 1.0), 0.5)
		_player.can_act = true
		_rival.can_act = true
		_round_active = true
	)


func _on_rival_ko(_enemy: QuinEnemy) -> void:
	if not _round_active:
		return
	_end_round(true)


func _on_player_ko() -> void:
	if not _round_active:
		return
	_end_round(false)


func _end_round(p1_won: bool) -> void:
	_round_active = false
	_player.can_act = false
	_rival.can_act = false
	_on_hitstop(0.18)
	_on_camera_shake(18.0, 0.38)
	_on_screen_flash(Color(1.0, 0.9, 0.4) if p1_won else Color(1.0, 0.25, 0.35), 0.28, 0.32)

	if p1_won:
		_p1_wins += 1
		_player.unlock_next_spirit_ring()
	else:
		_p2_wins += 1

	_hud.update_round_info(_round_num, _p1_wins, _p2_wins)
	_hud.show_banner("K.O.!", Color(1.0, 0.85, 0.25), 1.1)

	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if not is_instance_valid(self):
			return
		if _p1_wins >= 2:
			_match_over = true
			_hud.show_match_over("QUIN CHIẾN THẮNG!", Color(0.35, 0.98, 1.0))
		elif _p2_wins >= 2:
			_match_over = true
			_hud.show_match_over("HẮC DIỄM THẮNG!", Color(1.0, 0.32, 0.42))
		else:
			_round_num += 1
			_start_round()
	)


func _on_screen_flash(color: Color, alpha: float, duration: float) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = Color(color.r, color.g, color.b, alpha)
	var tw := _flash_rect.create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, duration)


func _on_sky_darken(duration: float) -> void:
	_darken_timer = maxf(_darken_timer, duration)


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

	if _round_active:
		_round_timer = maxf(0.0, _round_timer - delta)
		_hud.update_timer(_round_timer)
		if _round_timer <= 0.0:
			_end_round(_player.hp >= _rival.hp)

	for e in _embers:
		e["pos"].y -= e["speed"] * delta
		e["pos"].x += sin(Time.get_ticks_msec() * 0.001 + e["drift"]) * 12.0 * delta
		if e["pos"].y < -20.0:
			e["pos"].y = GROUND_Y - 10.0
			e["pos"].x = randf_range(-740.0, 740.0)

	# Dynamic Fighting Camera tracking midpoint & distance zoom
	if is_instance_valid(_player) and is_instance_valid(_rival):
		var mid_x := (_player.global_position.x + _rival.global_position.x) * 0.5
		var dist := absf(_player.global_position.x - _rival.global_position.x)
		var target_zoom := clampf(1.08 - (dist - 360.0) * 0.00038, 0.88, 1.12)
		_camera.position.x = clampf(mid_x, -260.0, 260.0)
		_camera.position.y = 355.0
		_camera.zoom = _camera.zoom.lerp(Vector2(target_zoom, target_zoom), 4.5 * delta)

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

	# Giant celestial moon centered behind the duel arena
	var moon_pos := Vector2(cam_x * 0.72, 200.0)
	draw_circle(moon_pos, 185.0, Color(0.28, 0.85, 0.96, 0.07))
	draw_circle(moon_pos, 142.0, Color(0.72, 0.92, 1.0, 0.92))
	draw_arc(moon_pos, 172.0, 0.0, TAU, 64, Color(0.32, 0.92, 1.0, 0.52), 4.0, true)

	# Distant mountain range
	var far_x := cam_x * 0.55
	draw_colored_polygon(PackedVector2Array([
		Vector2(far_x - 1100, GROUND_Y),
		Vector2(far_x - 760, 280),
		Vector2(far_x - 520, 410),
		Vector2(far_x - 240, 230),
		Vector2(far_x + 40, 390),
		Vector2(far_x + 310, 250),
		Vector2(far_x + 610, 380),
		Vector2(far_x + 880, 270),
		Vector2(far_x + 1150, GROUND_Y),
	]), Color(0.035, 0.068, 0.12))

	# Mid mountain silhouettes
	var mid_x := cam_x * 0.28
	draw_colored_polygon(PackedVector2Array([
		Vector2(mid_x - 1200, GROUND_Y),
		Vector2(mid_x - 860, 360),
		Vector2(mid_x - 580, 460),
		Vector2(mid_x - 320, 310),
		Vector2(mid_x - 20, 445),
		Vector2(mid_x + 260, 330),
		Vector2(mid_x + 540, 455),
		Vector2(mid_x + 840, 345),
		Vector2(mid_x + 1250, GROUND_Y),
	]), Color(0.048, 0.088, 0.145))

	# Soft mist band above arena floor
	draw_rect(Rect2(cam_x - 1200, GROUND_Y - 120, 2400, 120), Color(0.16, 0.55, 0.68, 0.08), true)

	# Arena boundary pillars & lanterns marking the 1v1 duel stage
	for x in [-640.0, -320.0, 0.0, 320.0, 640.0]:
		var is_edge := absf(x) >= 600.0
		var col := Color(0.95, 0.28, 0.36) if is_edge else Color(0.32, 0.96, 1.0)
		draw_rect(Rect2(x - 20, GROUND_Y - 250, 40, 250), Color(0.05, 0.072, 0.115), true)
		draw_rect(Rect2(x - 26, GROUND_Y - 262, 52, 14), Color(0.08, 0.12, 0.18), true)
		draw_circle(Vector2(x, GROUND_Y - 280), 28.0, Color(col.r, col.g, col.b, 0.18))
		draw_circle(Vector2(x, GROUND_Y - 280), 10.0, col.lightened(0.35))

	# Floating spirit embers
	for e in _embers:
		draw_circle(e["pos"], e["size"], e["color"])

	# Ground stone platform with glowing jade edge
	draw_rect(Rect2(-1200, GROUND_Y, 2400, 320), Color(0.032, 0.048, 0.078), true)
	draw_line(Vector2(-650, GROUND_Y), Vector2(650, GROUND_Y), Color(0.28, 0.96, 1.0, 0.85), 4.0, true)
	draw_line(Vector2(-650, GROUND_Y + 4), Vector2(650, GROUND_Y + 4), Color(0.2, 0.85, 0.95, 0.25), 10.0, true)

	# Cinematic darkening veil during ultimate (Vạn Kiếm Quy Tông)
	if _darken_timer > 0.0:
		var veil_a := clampf(_darken_timer * 0.7, 0.0, 0.62)
		draw_rect(Rect2(cam_x - 1600, -400, 3200, 1400), Color(0.0, 0.0, 0.02, veil_a), true)
