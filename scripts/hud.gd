extends CanvasLayer
class_name QuinHUD
## Classic 2D Fighting Game (Shinobi Dual style) HUD for Quin 1v1 Duel (PC & Android).

signal restart_requested

var _p1_hp_bar: ProgressBar
var _p1_qi_bar: ProgressBar
var _p1_hp_label: Label
var _p1_ring_label: Label
var _p1_wins_label: Label

var _p2_hp_bar: ProgressBar
var _p2_qi_bar: ProgressBar
var _p2_hp_label: Label
var _p2_wins_label: Label

var _timer_label: Label
var _round_label: Label
var _combo_label: Label
var _banner_label: Label
var _match_over_panel: PanelContainer
var _match_over_label: Label

var _skill_buttons: Array[Button] = []
var _skill_base_names: Array[String] = ["Q\nThanh Trúc", "E\nTiên Nghịch", "R\nHồn Kỹ", "F\nVạn Kiếm"]
var _skill_colors: Array[Color] = [
	Color(0.14, 0.72, 0.54, 0.76), # Phàm Nhân Tu Tiên - Thanh Trúc
	Color(0.84, 0.24, 0.34, 0.76), # Tiên Nghịch - Đỏ/Bạc
	Color(0.66, 0.32, 0.92, 0.76), # Đấu La Đại Lục - Hồn Kỹ
	Color(0.92, 0.72, 0.2, 0.8),   # Luyện Khí 10 Vạn Năm - Vàng Kim
]


func _ready() -> void:
	_build_fighting_header()
	_build_combo_and_banner()
	_build_touch_controls()
	_build_match_over_panel()


func _make_bar_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb


func _build_fighting_header() -> void:
	# --- Player 1 (QUIN) top-left ---
	var p1_box := VBoxContainer.new()
	p1_box.position = Vector2(24, 16)
	p1_box.size = Vector2(460, 100)
	p1_box.add_theme_constant_override("separation", 5)
	add_child(p1_box)

	var p1_top := HBoxContainer.new()
	p1_top.add_theme_constant_override("separation", 12)
	p1_box.add_child(p1_top)

	var p1_name := Label.new()
	p1_name.text = "QUIN"
	p1_name.add_theme_font_size_override("font_size", 22)
	p1_name.add_theme_color_override("font_color", Color(0.42, 0.98, 1.0))
	p1_top.add_child(p1_name)

	_p1_wins_label = Label.new()
	_p1_wins_label.text = "○○"
	_p1_wins_label.add_theme_font_size_override("font_size", 20)
	_p1_wins_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	p1_top.add_child(_p1_wins_label)

	_p1_ring_label = Label.new()
	_p1_ring_label.text = "Hồn Hoàn 1/5 • Bách Niên"
	_p1_ring_label.add_theme_font_size_override("font_size", 13)
	_p1_ring_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.55))
	p1_top.add_child(_p1_ring_label)

	_p1_hp_bar = ProgressBar.new()
	_p1_hp_bar.custom_minimum_size = Vector2(450, 24)
	_p1_hp_bar.show_percentage = false
	_p1_hp_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.08, 0.06, 0.1, 0.85), Color(0.2, 0.65, 0.78)))
	_p1_hp_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.18, 0.88, 0.96, 0.95), Color(0.8, 1.0, 1.0)))
	p1_box.add_child(_p1_hp_bar)

	_p1_hp_label = Label.new()
	_p1_hp_label.text = "240 / 240"
	_p1_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p1_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_p1_hp_label.add_theme_font_size_override("font_size", 13)
	_p1_hp_bar.add_child(_p1_hp_label)

	_p1_qi_bar = ProgressBar.new()
	_p1_qi_bar.custom_minimum_size = Vector2(360, 14)
	_p1_qi_bar.show_percentage = false
	_p1_qi_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.06, 0.08, 0.12, 0.85), Color(0.85, 0.68, 0.2)))
	_p1_qi_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(1.0, 0.82, 0.24, 0.95), Color(1.0, 0.96, 0.75)))
	p1_box.add_child(_p1_qi_bar)

	# --- Center Match Timer & Round ---
	var center_box := VBoxContainer.new()
	center_box.anchor_left = 0.5
	center_box.anchor_right = 0.5
	center_box.offset_left = -80
	center_box.offset_right = 80
	center_box.offset_top = 12
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(center_box)

	_timer_label = Label.new()
	_timer_label.text = "99"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 40)
	_timer_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
	_timer_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.95))
	_timer_label.add_theme_constant_override("outline_size", 6)
	center_box.add_child(_timer_label)

	_round_label = Label.new()
	_round_label.text = "HIỆP 1"
	_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_label.add_theme_font_size_override("font_size", 14)
	_round_label.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	center_box.add_child(_round_label)

	# --- Player 2 (HẮC DIỄM Rival) top-right ---
	var p2_box := VBoxContainer.new()
	p2_box.anchor_left = 1.0
	p2_box.anchor_right = 1.0
	p2_box.offset_left = -484
	p2_box.offset_right = -24
	p2_box.offset_top = 16
	p2_box.add_theme_constant_override("separation", 5)
	add_child(p2_box)

	var p2_top := HBoxContainer.new()
	p2_top.alignment = BoxContainer.ALIGNMENT_END
	p2_top.add_theme_constant_override("separation", 12)
	p2_box.add_child(p2_top)

	_p2_wins_label = Label.new()
	_p2_wins_label.text = "○○"
	_p2_wins_label.add_theme_font_size_override("font_size", 20)
	_p2_wins_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.45))
	p2_top.add_child(_p2_wins_label)

	var p2_name := Label.new()
	p2_name.text = "HẮC DIỄM"
	p2_name.add_theme_font_size_override("font_size", 22)
	p2_name.add_theme_color_override("font_color", Color(1.0, 0.34, 0.42))
	p2_top.add_child(p2_name)

	_p2_hp_bar = ProgressBar.new()
	_p2_hp_bar.custom_minimum_size = Vector2(450, 24)
	_p2_hp_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	_p2_hp_bar.show_percentage = false
	_p2_hp_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.08, 0.06, 0.1, 0.85), Color(0.72, 0.18, 0.28)))
	_p2_hp_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.95, 0.22, 0.32, 0.95), Color(1.0, 0.65, 0.65)))
	p2_box.add_child(_p2_hp_bar)

	_p2_hp_label = Label.new()
	_p2_hp_label.text = "240 / 240"
	_p2_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p2_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_p2_hp_label.add_theme_font_size_override("font_size", 13)
	_p2_hp_bar.add_child(_p2_hp_label)

	var p2_qi_wrap := HBoxContainer.new()
	p2_qi_wrap.alignment = BoxContainer.ALIGNMENT_END
	p2_box.add_child(p2_qi_wrap)

	_p2_qi_bar = ProgressBar.new()
	_p2_qi_bar.custom_minimum_size = Vector2(360, 14)
	_p2_qi_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	_p2_qi_bar.show_percentage = false
	_p2_qi_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.08, 0.06, 0.12, 0.85), Color(0.68, 0.25, 0.88)))
	_p2_qi_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.78, 0.32, 1.0, 0.95), Color(0.95, 0.8, 1.0)))
	p2_qi_wrap.add_child(_p2_qi_bar)

	var hint := Label.new()
	hint.text = "PC: A/D di chuyển • S/↓ đỡ đòn • Space nhảy x2 • Shift dash • J chém • Q/E/R/F 4 chiêu"
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -330
	hint.offset_right = 330
	hint.offset_top = -26
	hint.offset_bottom = -4
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96, 0.72))
	add_child(hint)


func _build_combo_and_banner() -> void:
	_combo_label = Label.new()
	_combo_label.text = ""
	_combo_label.position = Vector2(28, 128)
	_combo_label.add_theme_font_size_override("font_size", 32)
	_combo_label.add_theme_color_override("font_color", Color(0.35, 0.98, 1.0))
	_combo_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.95))
	_combo_label.add_theme_constant_override("outline_size", 5)
	add_child(_combo_label)

	_banner_label = Label.new()
	_banner_label.text = ""
	_banner_label.anchor_left = 0.5
	_banner_label.anchor_right = 0.5
	_banner_label.anchor_top = 0.36
	_banner_label.anchor_bottom = 0.36
	_banner_label.offset_left = -320
	_banner_label.offset_right = 320
	_banner_label.offset_top = -48
	_banner_label.offset_bottom = 48
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 58)
	_banner_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	_banner_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.08, 0.96))
	_banner_label.add_theme_constant_override("outline_size", 8)
	add_child(_banner_label)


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
	# Left movement + guard pad
	var move_row := HBoxContainer.new()
	move_row.anchor_top = 1.0
	move_row.anchor_bottom = 1.0
	move_row.offset_left = 24
	move_row.offset_top = -112
	move_row.offset_bottom = -32
	move_row.add_theme_constant_override("separation", 12)
	add_child(move_row)

	move_row.add_child(_make_touch_button("◀", "move_left", Vector2(74, 70), Color(0.08, 0.14, 0.22, 0.65)))
	move_row.add_child(_make_touch_button("Thủ\n(S)", "guard", Vector2(74, 70), Color(0.12, 0.34, 0.42, 0.72)))
	move_row.add_child(_make_touch_button("▶", "move_right", Vector2(74, 70), Color(0.08, 0.14, 0.22, 0.65)))

	# Right combat cluster
	var right_root := Control.new()
	right_root.anchor_left = 1.0
	right_root.anchor_right = 1.0
	right_root.anchor_top = 1.0
	right_root.anchor_bottom = 1.0
	right_root.offset_left = -430
	right_root.offset_right = -24
	right_root.offset_top = -212
	right_root.offset_bottom = -22
	add_child(right_root)

	var skill_row := HBoxContainer.new()
	skill_row.position = Vector2(0, 0)
	skill_row.add_theme_constant_override("separation", 10)
	right_root.add_child(skill_row)
	for i in 4:
		var action := "skill_%d" % (i + 1)
		var btn := _make_touch_button(_skill_base_names[i], action, Vector2(90, 62), _skill_colors[i])
		skill_row.add_child(btn)
		_skill_buttons.append(btn)

	var action_row := HBoxContainer.new()
	action_row.position = Vector2(36, 84)
	action_row.add_theme_constant_override("separation", 14)
	right_root.add_child(action_row)
	action_row.add_child(_make_touch_button("Dash\n(Shift)", "dash", Vector2(92, 74), Color(0.12, 0.35, 0.45, 0.72)))
	action_row.add_child(_make_touch_button("Nhảy\n(Space)", "jump", Vector2(92, 74), Color(0.16, 0.28, 0.48, 0.72)))
	action_row.add_child(_make_touch_button("Chém\n(J)", "attack", Vector2(114, 82), Color(0.85, 0.28, 0.24, 0.78)))


func _build_match_over_panel() -> void:
	_match_over_panel = PanelContainer.new()
	_match_over_panel.visible = false
	_match_over_panel.anchor_left = 0.5
	_match_over_panel.anchor_right = 0.5
	_match_over_panel.anchor_top = 0.5
	_match_over_panel.anchor_bottom = 0.5
	_match_over_panel.offset_left = -210
	_match_over_panel.offset_right = 210
	_match_over_panel.offset_top = -95
	_match_over_panel.offset_bottom = 95
	add_child(_match_over_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	_match_over_panel.add_child(vbox)

	_match_over_label = Label.new()
	_match_over_label.text = "QUIN CHIẾN THẮNG!"
	_match_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_match_over_label.add_theme_font_size_override("font_size", 28)
	vbox.add_child(_match_over_label)

	var btn := Button.new()
	btn.text = "Đấu Lại (Best of 3)"
	btn.custom_minimum_size = Vector2(190, 46)
	btn.pressed.connect(func() -> void: emit_signal("restart_requested"))
	vbox.add_child(btn)


func update_stats(hp: int, max_hp: int, qi: float, max_qi: float) -> void:
	_p1_hp_bar.max_value = max_hp
	_p1_hp_bar.value = hp
	_p1_hp_label.text = "%d / %d" % [hp, max_hp]
	_p1_qi_bar.max_value = max_qi
	_p1_qi_bar.value = qi


func update_rival_stats(hp: int, max_hp: int, qi: float, max_qi: float) -> void:
	_p2_hp_bar.max_value = max_hp
	_p2_hp_bar.value = hp
	_p2_hp_label.text = "%d / %d" % [hp, max_hp]
	_p2_qi_bar.max_value = max_qi
	_p2_qi_bar.value = qi


func update_combo(combo: int) -> void:
	_combo_label.text = ("%d LIÊN TRẢM!" % combo) if combo > 0 else ""


func update_spirit_rings(count: int, tier_label: String) -> void:
	if _p1_ring_label != null:
		_p1_ring_label.text = "Hồn Hoàn %d/5 • %s" % [count, tier_label]


func update_round_info(round_num: int, p1_wins: int, p2_wins: int) -> void:
	_round_label.text = "HIỆP %d" % round_num
	_p1_wins_label.text = ("●" if p1_wins >= 1 else "○") + ("●" if p1_wins >= 2 else "○")
	_p2_wins_label.text = ("●" if p2_wins >= 1 else "○") + ("●" if p2_wins >= 2 else "○")


func update_timer(seconds_left: float) -> void:
	_timer_label.text = "%02d" % maxi(0, int(ceil(seconds_left)))


func show_banner(text: String, color: Color = Color(1.0, 0.88, 0.34), duration: float = 0.9) -> void:
	_banner_label.text = text
	_banner_label.modulate.a = 1.0
	_banner_label.scale = Vector2(1.2, 1.2)
	_banner_label.add_theme_color_override("font_color", color)
	var tw := _banner_label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_banner_label, "scale", Vector2.ONE, 0.18)
	tw.tween_interval(duration)
	tw.chain().tween_property(_banner_label, "modulate:a", 0.0, 0.25)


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


func show_match_over(winner_text: String, color: Color) -> void:
	_match_over_label.text = winner_text
	_match_over_label.add_theme_color_override("font_color", color)
	_match_over_panel.visible = true
