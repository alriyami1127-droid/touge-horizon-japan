class_name ForzaHUD
extends Control

## Authentic Forza Horizon 6 Japan-inspired Vector HUD
## - Bottom-Right: Circular frosted-glass Tachometer with magenta redline, Gear, KM/H, Boost BAR, LC/STM/TCR/ABS
## - Bottom-Left: Rotating circular Minimap with live Hakone-Fuji touge circuit & compass N
## - Top-Center: Yellow/Charcoal Skill Chain & Drift Angle Banner (inspired by 028.jpg)
## - Top-Left: Horizon Touge Objective / Sector & Session Score badge
## - Top-Right: Quick Action Bar (Tune, Camera, Day/Sunset/Night, Touch, Reset)

signal toggle_tuning_requested()
signal cycle_camera_requested()
signal cycle_tod_requested()
signal toggle_touch_requested()
signal reset_car_requested()

var car: DriftCarPhysics
var track: TrackData
var scoring: DriftScoringSystem

var _font: Font
var _btn_tod: Button
var _btn_cam: Button
var _btn_touch: Button
var _toast_text: String = ""
var _toast_timer: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_build_quick_action_bar()


func bind(target_car: DriftCarPhysics, track_data: TrackData, score_sys: DriftScoringSystem) -> void:
	car = target_car
	track = track_data
	scoring = score_sys


func show_toast(msg: String) -> void:
	_toast_text = msg
	_toast_timer = 2.0


func update_button_labels(tod_name: String, cam_name: String, touch_on: bool) -> void:
	if is_instance_valid(_btn_tod):
		_btn_tod.text = tod_name
	if is_instance_valid(_btn_cam):
		_btn_cam.text = cam_name
	if is_instance_valid(_btn_touch):
		_btn_touch.text = "TOUCH: ON" if touch_on else "TOUCH: OFF"


func _build_quick_action_bar() -> void:
	var hbox := HBoxContainer.new()
	hbox.name = "QuickActionBar"
	hbox.anchor_left = 1.0
	hbox.anchor_right = 1.0
	hbox.anchor_top = 0.0
	hbox.anchor_bottom = 0.0
	hbox.offset_left = -635.0
	hbox.offset_right = -24.0
	hbox.offset_top = 20.0
	hbox.offset_bottom = 64.0
	hbox.alignment = BoxContainer.ALIGNMENT_END
	hbox.add_theme_constant_override("separation", 8)
	add_child(hbox)

	var btn_tune := _make_pill_button("TUNE [T]", Color(0.96, 0.78, 0.12))
	btn_tune.pressed.connect(func(): toggle_tuning_requested.emit())
	hbox.add_child(btn_tune)

	_btn_cam = _make_pill_button("FORZA CHASE", Color(0.92, 0.95, 1.0))
	_btn_cam.pressed.connect(func(): cycle_camera_requested.emit())
	hbox.add_child(_btn_cam)

	_btn_tod = _make_pill_button("HAKONE DAY", Color(0.60, 0.86, 1.0))
	_btn_tod.pressed.connect(func(): cycle_tod_requested.emit())
	hbox.add_child(_btn_tod)

	_btn_touch = _make_pill_button("TOUCH: OFF", Color(0.75, 0.95, 0.78))
	_btn_touch.pressed.connect(func(): toggle_touch_requested.emit())
	hbox.add_child(_btn_touch)

	var btn_reset := _make_pill_button("RESET [R]", Color(1.0, 0.56, 0.50))
	btn_reset.pressed.connect(func(): reset_car_requested.emit())
	hbox.add_child(btn_reset)


func _make_pill_button(label_text: String, accent: Color) -> Button:
	var b := Button.new()
	b.text = label_text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(106, 40)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", accent)
	b.add_theme_color_override("font_hover_color", Color.WHITE)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.72)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 11
	sb.content_margin_right = 11
	b.add_theme_stylebox_override("normal", sb)

	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.14, 0.18, 0.26, 0.88)
	sb_h.border_color = accent
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b


func _process(delta: float) -> void:
	_toast_timer = maxf(0.0, _toast_timer - delta)
	queue_redraw()


func _draw() -> void:
	if car == null or track == null or scoring == null:
		return
	var sz := get_viewport_rect().size
	_draw_top_left_sector_badge()
	_draw_top_center_drift_banner(sz)
	_draw_bottom_left_minimap(sz)
	_draw_bottom_right_tachometer(sz)
	if _toast_timer > 0.0:
		_draw_toast(sz)


func _draw_top_left_sector_badge() -> void:
	# Forza Horizon top-left objective / sector shield & touge drift score readout (matches 028.jpg!)
	var x0 := 28.0
	var y0 := 22.0

	# Glowing lime-yellow Horizon shield emblem
	var shield := PackedVector2Array([
		Vector2(x0, y0), Vector2(x0 + 30, y0), Vector2(x0 + 30, y0 + 24),
		Vector2(x0 + 15, y0 + 36), Vector2(x0, y0 + 24),
	])
	draw_colored_polygon(shield, Color(0.78, 0.96, 0.18, 0.95))
	draw_polyline(shield + PackedVector2Array([shield[0]]), Color(0.05, 0.08, 0.06, 0.9), 2.5, true)
	draw_string(_font, Vector2(x0 + 11, y0 + 24), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.06, 0.08, 0.06))

	# Sector Title + Total Drift Score + Lap Time
	draw_string(_font, Vector2(x0 + 42, y0 + 17), "TOUGE HORIZON · %s" % scoring.current_sector,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.04, 0.05, 0.08, 0.72))
	draw_string(_font, Vector2(x0 + 40, y0 + 15), "TOUGE HORIZON · %s" % scoring.current_sector,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.99, 1.0, 0.96))

	var mins := int(scoring.lap_time) / 60
	var secs := fmod(scoring.lap_time, 60.0)
	var sub_txt := "DRIFT TOTAL: %s   |   BEST CHAIN: %s   |   LAP %d  %02d:%04.1f" % [
		DriftScoringSystem._format_int(scoring.total_score),
		DriftScoringSystem._format_int(scoring.best_chain),
		scoring.lap_count, mins, secs,
	]
	draw_string(_font, Vector2(x0 + 41, y0 + 38), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.04, 0.05, 0.08, 0.75))
	draw_string(_font, Vector2(x0 + 40, y0 + 37), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.90, 0.94, 0.98, 0.92))


func _draw_top_center_drift_banner(sz: Vector2) -> void:
	# Sleek Forza-style Yellow/Dark Top-Center Skill Chain Banner (inspired directly by 028.jpg!)
	var cx := sz.x * 0.5
	var y_top := 22.0

	if scoring.chain_active or scoring.banked_flash_timer > 0.0 or scoring.chain_broken_timer > 0.0:
		var bar_w := 310.0
		var bar_h := 34.0
		var rect := Rect2(cx - bar_w * 0.5, y_top + 28.0, bar_w, bar_h)

		# Small animated drift wheel emblem above bar (nod to 028.jpg's yellow skill icon!)
		var icon_c := Vector2(cx, y_top + 12.0)
		var ring_col := Color(0.98, 0.28, 0.24) if scoring.chain_broken_timer > 0.0 else Color(0.98, 0.88, 0.14)
		draw_circle(icon_c, 13.0, Color(0.06, 0.08, 0.10, 0.85))
		draw_arc(icon_c, 11.0, 0.0, TAU, 24, ring_col, 3.0, true)
		draw_circle(icon_c, 4.0, ring_col)

		# Split Forza yellow-fill progress bar + dark translucent right half
		draw_rect(rect, Color(0.08, 0.10, 0.14, 0.78))
		var fill_frac := clampf(scoring.chain_grace_timer / 2.6, 0.0, 1.0) if scoring.chain_active else 1.0
		var fill_col := Color(0.96, 0.86, 0.14, 0.92) if scoring.chain_broken_timer <= 0.0 else Color(0.90, 0.20, 0.22, 0.90)
		if scoring.banked_flash_timer > 0.0 and not scoring.chain_active:
			fill_col = Color(0.24, 0.88, 0.52, 0.92)
		draw_rect(Rect2(rect.position, Vector2(bar_w * fill_frac, bar_h)), fill_col)
		draw_rect(rect, Color(1.0, 1.0, 1.0, 0.45), false, 1.5)

		var main_txt := ""
		if scoring.chain_active:
			main_txt = "%s  ×%.1f   |   %d° DRIFT" % [
				DriftScoringSystem._format_int(int(scoring.current_chain_points)),
				scoring.multiplier,
				int(absf(car.drift_angle_deg)),
			]
		elif scoring.banked_flash_timer > 0.0:
			main_txt = scoring.banked_flash_text
		else:
			main_txt = "CHAIN LOST!"

		draw_string(_font, Vector2(cx - bar_w * 0.5, rect.position.y + 24.0), main_txt,
			HORIZONTAL_ALIGNMENT_CENTER, bar_w, 19, Color(0.06, 0.07, 0.09, 0.96))

		if scoring.callout_timer > 0.0 and not scoring.active_callout.is_empty():
			draw_string(_font, Vector2(cx - 220.0, rect.end.y + 26.0), scoring.active_callout,
				HORIZONTAL_ALIGNMENT_CENTER, 440.0, 20, Color(0.04, 0.05, 0.08, 0.75))
			draw_string(_font, Vector2(cx - 221.0, rect.end.y + 25.0), scoring.active_callout,
				HORIZONTAL_ALIGNMENT_CENTER, 440.0, 20, Color(1.0, 0.92, 0.24, 0.98))
	else:
		# Subtle sleek Touge Ready badge when cruising straight
		var pill := Rect2(cx - 120.0, y_top, 240.0, 28.0)
		draw_rect(pill, Color(0.06, 0.08, 0.12, 0.58))
		draw_rect(Rect2(pill.position, Vector2(6.0, pill.size.y)), Color(0.96, 0.86, 0.14, 0.95))
		draw_string(_font, Vector2(pill.position.x + 12.0, pill.position.y + 20.0), "HAKONE FUJI TOUGE · DRIFT FREE",
			HORIZONTAL_ALIGNMENT_CENTER, pill.size.x - 16.0, 13, Color(0.94, 0.96, 0.99, 0.92))


func _draw_bottom_left_minimap(sz: Vector2) -> void:
	# Authentic Forza circular glass minimap centered on car & rotated to car heading!
	var radius := 98.0
	var center := Vector2(radius + 32.0, sz.y - radius - 34.0)

	# Frosted dark radial backdrop & crisp white outer ring
	draw_circle(center, radius, Color(0.06, 0.09, 0.13, 0.62))
	draw_arc(center, radius, 0.0, TAU, 56, Color(0.92, 0.96, 1.0, 0.52), 2.2, true)
	draw_arc(center, radius - 4.0, 0.0, TAU, 48, Color(0.92, 0.96, 1.0, 0.16), 1.0, true)

	# Compute heading rotation so car's forward direction always points UP on the minimap!
	var car_pos := car.global_position
	var fwd := -car.global_transform.basis.z
	var heading := atan2(fwd.x, -fwd.z) # 0 = North (-Z), +PI/2 = East (+X)
	var cos_h := cos(-heading)
	var sin_h := sin(-heading)
	var map_scale := 0.28 # pixels per meter (~350m visible radius)

	var pts := track.points
	var n := pts.size()
	var poly := PackedVector2Array()
	var prev_in := false

	for i in range(n + 1):
		var wp := pts[i % n]
		var dx := (wp.x - car_pos.x) * map_scale
		var dz := (wp.z - car_pos.z) * map_scale
		# Rotate into car-up screen coordinates (+X right, -Z up -> screen Y = +dz)
		var rx := dx * cos_h - dz * sin_h
		var ry := dx * sin_h + dz * cos_h
		var sp := center + Vector2(rx, ry)
		var inside := sp.distance_to(center) <= radius - 5.0
		if inside:
			poly.append(sp)
			prev_in = true
		else:
			if prev_in and poly.size() >= 2:
				draw_polyline(poly, Color(0.10, 0.12, 0.16, 0.85), 11.0, true)
				draw_polyline(poly, Color(0.86, 0.90, 0.94, 0.88), 6.5, true)
			poly.clear()
			prev_in = false
	if poly.size() >= 2:
		draw_polyline(poly, Color(0.10, 0.12, 0.16, 0.85), 11.0, true)
		draw_polyline(poly, Color(0.86, 0.90, 0.94, 0.88), 6.5, true)

	# Compass 'N' orbiting rim showing true North (-Z, direction toward Mount Fuji!)
	var north_dir := Vector2(-sin(-heading), -cos(-heading)).normalized()
	var n_pos := center + north_dir * (radius - 15.0)
	draw_circle(n_pos, 10.0, Color(0.06, 0.08, 0.12, 0.78))
	draw_string(_font, n_pos + Vector2(-5.5, 5.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.94, 0.82))

	# Crisp Forza white player arrow in center
	var arrow := PackedVector2Array([
		center + Vector2(0, -13),
		center + Vector2(9, 10),
		center + Vector2(0, 5),
		center + Vector2(-9, 10),
	])
	draw_colored_polygon(arrow, Color(1.0, 1.0, 1.0, 0.98))
	draw_polyline(arrow + PackedVector2Array([arrow[0]]), Color(0.08, 0.10, 0.14, 0.95), 2.0, true)

	# Subtle Mode Legend pill beneath minimap (just like Forza's ANNA | LINK bar in 028.jpg!)
	var mode_str := "MODE: %s   |   %s" % [
		"TOUGE DRIFT" if car.drift_assist_enabled else "PRO SIM",
		"MANUAL" if car.manual_transmission else "AUTO",
	]
	draw_string(_font, Vector2(center.x - 95.0, center.y + radius + 22.0), mode_str,
		HORIZONTAL_ALIGNMENT_CENTER, 190.0, 12, Color(0.95, 0.97, 1.0, 0.86))


func _draw_bottom_right_tachometer(sz: Vector2) -> void:
	# Authentic Forza Horizon 6 circular glass Tachometer (exact visual design from 028.jpg!)
	var r := 112.0
	var c := Vector2(sz.x - r - 38.0, sz.y - r - 34.0)

	# Smoked translucent circular dial backdrop
	draw_circle(c, r, Color(0.07, 0.09, 0.13, 0.68))
	draw_arc(c, r, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.18), 1.8, true)

	# Sweep angle from 140° (bottom-left = 0 RPM) clockwise to 380° (right = 9000 RPM)
	var a_start := deg_to_rad(140.0)
	var a_span := deg_to_rad(235.0)
	var max_rpm := 9000.0
	var redline_frac := 7200.0 / max_rpm
	var rpm_frac := clampf(car.engine_rpm / max_rpm, 0.0, 1.0)

	# Base grey gauge track + vivid Forza MAGENTA-PINK redline zone (exact color from 028.jpg!)
	draw_arc(c, r - 12.0, a_start, a_start + a_span * redline_frac, 44, Color(0.75, 0.80, 0.86, 0.25), 9.0, true)
	draw_arc(c, r - 12.0, a_start + a_span * redline_frac, a_start + a_span, 20, Color(0.98, 0.16, 0.56, 0.92), 10.0, true)

	# Active sweeping RPM fill arc (white-silver -> vibrant magenta-pink in redline!)
	if rpm_frac > 0.01:
		var normal_end := minf(rpm_frac, redline_frac)
		draw_arc(c, r - 12.0, a_start, a_start + a_span * normal_end, 40, Color(0.96, 0.98, 1.0, 0.92), 9.0, true)
		if rpm_frac > redline_frac:
			draw_arc(c, r - 12.0, a_start + a_span * redline_frac, a_start + a_span * rpm_frac, 16, Color(1.0, 0.24, 0.66, 1.0), 11.0, true)

	# Dial numbers 0..9 + crisp radial ticks
	for k in range(10):
		var kf := float(k) / 9.0
		var ang := a_start + a_span * kf
		var dir := Vector2(cos(ang), sin(ang))
		var tick_col := Color(1.0, 0.26, 0.64, 0.95) if k >= 8 else Color(0.92, 0.95, 0.99, 0.82)
		draw_line(c + dir * (r - 22.0), c + dir * (r - 7.0), tick_col, 2.2, true)
		var lbl_pos := c + dir * (r - 34.0) + Vector2(-5.0, 5.0)
		draw_string(_font, lbl_pos, str(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tick_col)

	# Glowing Tachometer Needle
	var needle_ang := a_start + a_span * rpm_frac
	var n_dir := Vector2(cos(needle_ang), sin(needle_ang))
	draw_line(c + n_dir * 32.0, c + n_dir * (r - 5.0), Color(1.0, 0.24, 0.54, 0.50), 6.0, true)
	draw_line(c + n_dir * 30.0, c + n_dir * (r - 4.0), Color(1.0, 0.98, 0.98, 1.0), 2.6, true)

	# Inner Turbo Boost BAR mini-arc (bottom-left inner ring, glowing ice cyan!)
	var boost_frac := clampf(car.turbo_boost / 1.48, 0.0, 1.0)
	var b_start := deg_to_rad(145.0)
	var b_span := deg_to_rad(95.0)
	draw_arc(c, r - 48.0, b_start, b_start + b_span, 24, Color(0.30, 0.50, 0.65, 0.26), 4.0, true)
	if boost_frac > 0.02:
		draw_arc(c, r - 48.0, b_start, b_start + b_span * boost_frac, 24, Color(0.24, 0.88, 1.0, 0.95), 4.5, true)
	draw_string(_font, c + Vector2(-52.0, 44.0), "%.1f BAR" % car.turbo_boost,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.45, 0.92, 1.0, 0.92))

	# Assist indicator pills curved along inner top-right arc: LC | STM | TCR | ABS (exact 028.jpg style!)
	var badges := [
		{"txt": "LC", "on": car.launch_control_active, "active": car.launch_control_active, "ang": deg_to_rad(235.0)},
		{"txt": "STM", "on": car.stm_enabled, "active": car.stm_active, "ang": deg_to_rad(268.0)},
		{"txt": "TCR", "on": car.tcr_enabled, "active": car.tcr_active, "ang": deg_to_rad(302.0)},
		{"txt": "ABS", "on": car.abs_enabled, "active": car.abs_active, "ang": deg_to_rad(335.0)},
	]
	for b in badges:
		var bp := c + Vector2(cos(b["ang"]), sin(b["ang"])) * 54.0
		var bg_c := Color(0.18, 0.82, 0.92, 0.88) if b["on"] else Color(0.16, 0.19, 0.24, 0.62)
		if b["active"]:
			bg_c = Color(1.0, 0.78, 0.14, 0.98)
		var txt_c := Color(0.05, 0.07, 0.10) if (b["on"] or b["active"]) else Color(0.68, 0.72, 0.78, 0.70)
		var brect := Rect2(bp - Vector2(16.0, 8.5), Vector2(32.0, 17.0))
		draw_rect(brect, bg_c)
		draw_string(_font, brect.position + Vector2(0.0, 13.0), b["txt"], HORIZONTAL_ALIGNMENT_CENTER, 32.0, 10, txt_c)

	# Central Circular Gear Indicator (exact 028.jpg ring!)
	draw_circle(c, 25.0, Color(0.06, 0.08, 0.11, 0.82))
	draw_arc(c, 25.0, 0.0, TAU, 32, Color(0.95, 0.97, 1.0, 0.86), 2.2, true)
	var gear_col := Color(1.0, 0.28, 0.60) if rpm_frac > redline_frac else Color(1.0, 1.0, 1.0)
	draw_string(_font, c + Vector2(-18.0, 11.0), car.get_gear_label(), HORIZONTAL_ALIGNMENT_CENTER, 36.0, 30, gear_col)

	# Bold Forza Digital Speedometer (KM/H) positioned cleanly at bottom-right rim (exact 028.jpg placement!)
	var spd_int := int(round(car.speed_kmh))
	var spd_str := "%03d" % spd_int
	draw_string(_font, c + Vector2(20.0, 38.0), "KM/H", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.86, 0.90, 0.95, 0.88))
	draw_string(_font, c + Vector2(6.0, 86.0), spd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(0.04, 0.06, 0.09, 0.75))
	draw_string(_font, c + Vector2(4.0, 84.0), spd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(1.0, 1.0, 1.0, 0.98))

	# Live Drift Angle mini-indicator beneath Gear when sliding!
	if absf(car.drift_angle_deg) > 6.0:
		var ang_txt := "%d°" % int(absf(car.drift_angle_deg))
		draw_string(_font, c + Vector2(-28.0, 62.0), ang_txt, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 16, Color(1.0, 0.86, 0.18, 0.95))


func _draw_toast(sz: Vector2) -> void:
	var alpha := clampf(_toast_timer * 1.4, 0.0, 1.0)
	var w := 300.0
	var rect := Rect2((sz.x - w) * 0.5, sz.y - 94.0, w, 36.0)
	draw_rect(rect, Color(0.06, 0.08, 0.12, 0.82 * alpha))
	draw_rect(rect, Color(0.98, 0.86, 0.16, 0.80 * alpha), false, 1.5)
	draw_string(_font, Vector2(rect.position.x, rect.position.y + 24.0), _toast_text,
		HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color(1.0, 1.0, 1.0, alpha))
