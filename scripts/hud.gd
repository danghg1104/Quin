extends CanvasLayer
class_name QuinHUD
## Xianxia-styled HUD with HP, Qi, Combo counter, and built-in PC/Android touch controls.

signal restart_requested

var _hp_bar: ProgressBar
var _qi_bar: ProgressBar
var _hp_label: Label
var _qi_label: Label
var _combo_label: Label
var _wave_label: Label
var _ring_label: Label
var _game_over_panel: PanelContainer
var _skill_buttons: Array[Button] = []
var _skill_base_names: Array[String] = ["Q\nThanh Trúc", "E\nTiên Nghịch", "R\nHồn Kỹ", "F\nVạn Kiếm"]
var _skill_colors: Array[Color] = [
	Color(0.14, 0.72, 0.54, 0.76), # Phàm Nhân Tu Tiên - Thanh Trúc
	Color(0.84, 0.24, 0.34, 0.76), # Tiên Nghịch - Đỏ/Bạc
	Color(0.66, 0.32, 0.92, 0.76), # Đấu La Đại Lục - Hồn Kỹ
	Color(0.92, 0.72, 0.2, 0.8),   # Luyện Khí 10 Vạn Năm - Vàng Kim
]


func _ready() -> void:
	_build_top_bars()
	_build_combo_and_wave()
	_build_touch_controls()
	_build_game_over_panel()


func _make_bar_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb


func _build_top_bars() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(24, 20)
	box.size = Vector2(300, 90)
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	var title := Label.new()
	title.text = "QUIN — Kiếm Tiên"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	box.add_child(title)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(280, 22)
	_hp_bar.show_percentage = false
	_hp_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.08, 0.06, 0.09, 0.8), Color(0.45, 0.18, 0.22)))
	_hp_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.86, 0.22, 0.28, 0.95), Color(1.0, 0.55, 0.55)))
	box.add_child(_hp_bar)

	_hp_label = Label.new()
	_hp_label.text = "HP: 120 / 120"
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label.add_theme_font_size_override("font_size", 13)
	_hp_bar.add_child(_hp_label)

	_qi_bar = ProgressBar.new()
	_qi_bar.custom_minimum_size = Vector2(250, 18)
	_qi_bar.show_percentage = false
	_qi_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.05, 0.08, 0.12, 0.8), Color(0.15, 0.55, 0.65)))
	_qi_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.18, 0.88, 0.98, 0.95), Color(0.75, 1.0, 1.0)))
	box.add_child(_qi_bar)

	_qi_label = Label.new()
	_qi_label.text = "Linh Lực: 100 / 100"
	_qi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qi_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_qi_label.add_theme_font_size_override("font_size", 12)
	_qi_bar.add_child(_qi_label)

	var hint := Label.new()
	hint.text = "PC: A/D di chuyển • Space nhảy x2 • Shift dash • J chém • Q/E/R/F 4 chiêu"
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -280
	hint.offset_right = 280
	hint.offset_top = -28
	hint.offset_bottom = -6
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96, 0.72))
	add_child(hint)


func _build_combo_and_wave() -> void:
	_wave_label = Label.new()
	_wave_label.text = "Đợt 1 • Đã trảm: 0"
	_wave_label.anchor_left = 1.0
	_wave_label.anchor_right = 1.0
	_wave_label.offset_left = -280
	_wave_label.offset_right = -24
	_wave_label.offset_top = 20
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wave_label.add_theme_font_size_override("font_size", 20)
	_wave_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.45))
	add_child(_wave_label)

	_ring_label = Label.new()
	_ring_label.text = "Hồn Hoàn 1/5 • Bách Niên (Vàng)"
	_ring_label.anchor_left = 1.0
	_ring_label.anchor_right = 1.0
	_ring_label.offset_left = -360
	_ring_label.offset_right = -24
	_ring_label.offset_top = 48
	_ring_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ring_label.add_theme_font_size_override("font_size", 14)
	_ring_label.add_theme_color_override("font_color", Color(0.96, 0.9, 0.55))
	add_child(_ring_label)

	_combo_label = Label.new()
	_combo_label.text = ""
	_combo_label.anchor_left = 1.0
	_combo_label.anchor_right = 1.0
	_combo_label.offset_left = -280
	_combo_label.offset_right = -24
	_combo_label.offset_top = 74
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.add_theme_font_size_override("font_size", 32)
	_combo_label.add_theme_color_override("font_color", Color(0.35, 0.98, 1.0))
	add_child(_combo_label)


func _make_touch_button(label_text: String, action_name: String, btn_size: Vector2, bg_color: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = btn_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))

	var normal := _make_bar_style(bg_color, Color(0.75, 0.92, 1.0, 0.6))
	normal.set_corner_radius_all(18)
	var pressed := _make_bar_style(bg_color.lightened(0.25), Color(1.0, 1.0, 1.0, 0.9))
	pressed.set_corner_radius_all(18)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", normal)
	btn.add_theme_stylebox_override("pressed", pressed)

	btn.button_down.connect(func() -> void: Input.action_press(action_name))
	btn.button_up.connect(func() -> void: Input.action_release(action_name))
	return btn


func _build_touch_controls() -> void:
	# Left movement pad (bottom-left)
	var move_row := HBoxContainer.new()
	move_row.anchor_top = 1.0
	move_row.anchor_bottom = 1.0
	move_row.offset_left = 28
	move_row.offset_top = -110
	move_row.offset_bottom = -28
	move_row.add_theme_constant_override("separation", 14)
	add_child(move_row)

	move_row.add_child(_make_touch_button("◀", "move_left", Vector2(78, 72), Color(0.08, 0.14, 0.22, 0.65)))
	move_row.add_child(_make_touch_button("▶", "move_right", Vector2(78, 72), Color(0.08, 0.14, 0.22, 0.65)))

	# Right combat cluster (bottom-right)
	var right_root := Control.new()
	right_root.anchor_left = 1.0
	right_root.anchor_right = 1.0
	right_root.anchor_top = 1.0
	right_root.anchor_bottom = 1.0
	right_root.offset_left = -430
	right_root.offset_right = -24
	right_root.offset_top = -210
	right_root.offset_bottom = -20
	add_child(right_root)

	# 4 skill buttons arc row
	var skill_row := HBoxContainer.new()
	skill_row.position = Vector2(0, 0)
	skill_row.add_theme_constant_override("separation", 10)
	right_root.add_child(skill_row)
	for i in 4:
		var action := "skill_%d" % (i + 1)
		var btn := _make_touch_button(_skill_base_names[i], action, Vector2(90, 62), _skill_colors[i])
		skill_row.add_child(btn)
		_skill_buttons.append(btn)

	# Action row: Dash, Jump, Attack
	var action_row := HBoxContainer.new()
	action_row.position = Vector2(36, 86)
	action_row.add_theme_constant_override("separation", 14)
	right_root.add_child(action_row)
	action_row.add_child(_make_touch_button("Dash\n(Shift)", "dash", Vector2(92, 74), Color(0.12, 0.35, 0.45, 0.72)))
	action_row.add_child(_make_touch_button("Nhảy\n(Space)", "jump", Vector2(92, 74), Color(0.16, 0.28, 0.48, 0.72)))
	action_row.add_child(_make_touch_button("Chém\n(J)", "attack", Vector2(114, 82), Color(0.85, 0.28, 0.24, 0.78)))


func _build_game_over_panel() -> void:
	_game_over_panel = PanelContainer.new()
	_game_over_panel.visible = false
	_game_over_panel.anchor_left = 0.5
	_game_over_panel.anchor_right = 0.5
	_game_over_panel.anchor_top = 0.5
	_game_over_panel.anchor_bottom = 0.5
	_game_over_panel.offset_left = -180
	_game_over_panel.offset_right = 180
	_game_over_panel.offset_top = -90
	_game_over_panel.offset_bottom = 90
	add_child(_game_over_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	_game_over_panel.add_child(vbox)

	var lbl := Label.new()
	lbl.text = "BẠI TRẬN — Tái Chiến?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 24)
	vbox.add_child(lbl)

	var btn := Button.new()
	btn.text = "Hồi Sinh"
	btn.custom_minimum_size = Vector2(160, 44)
	btn.pressed.connect(func() -> void: emit_signal("restart_requested"))
	vbox.add_child(btn)


func update_stats(hp: int, max_hp: int, qi: float, max_qi: float) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_label.text = "HP: %d / %d" % [hp, max_hp]
	_qi_bar.max_value = max_qi
	_qi_bar.value = qi
	_qi_label.text = "Linh Lực: %d / %d" % [int(qi), int(max_qi)]


func update_combo(combo: int) -> void:
	_combo_label.text = ("%d LIÊN TRẢM!" % combo) if combo > 0 else ""


func update_wave(wave: int, kills: int) -> void:
	_wave_label.text = "Đợt %d • Đã trảm: %d" % [wave, kills]


func update_spirit_rings(count: int, tier_label: String) -> void:
	if _ring_label != null:
		_ring_label.text = "Hồn Hoàn %d/5 • %s" % [count, tier_label]


func update_skill_cd(index: int, remaining: float, _total: float) -> void:
	if index < 0 or index >= _skill_buttons.size():
		return
	var btn := _skill_buttons[index]
	if remaining > 0.05:
		btn.text = "%s\n%.1fs" % [_skill_base_names[index].split("\n")[1], remaining]
		btn.modulate = Color(0.6, 0.65, 0.72, 0.75)
	else:
		btn.text = _skill_base_names[index]
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0)


func show_game_over() -> void:
	_game_over_panel.visible = true
