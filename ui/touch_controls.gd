class_name TouchControlsOverlay
extends Control

## Native Multi-Touch Racing Controls built specifically for Xogot (iPad & iPhone)
## Supports simultaneous independent fingers:
## - Left zone: Smooth analog steering slider pad (drag left/right for precise drift angle control!)
## - Right zone: Ergonomic GAS pedal, BRAKE pedal, E-BRAKE (Handbrake), CLUTCH KICK, and optional +/- Gear shifts!

signal manual_shift_up()
signal manual_shift_down()

var steer_value: float = 0.0
var throttle_value: float = 0.0
var brake_value: float = 0.0
var handbrake_pressed: bool = false
var clutch_kick_pressed: bool = false
var show_gear_paddles: bool = false

var _steer_finger: int = -1
var _gas_finger: int = -1
var _brake_finger: int = -1
var _ebrake_finger: int = -1
var _clutch_finger: int = -1

var _rect_steer: Rect2
var _rect_gas: Rect2
var _rect_brake: Rect2
var _rect_ebrake: Rect2
var _rect_clutch: Rect2
var _rect_gear_up: Rect2
var _rect_gear_dn: Rect2
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_update_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_layout()


func _update_layout() -> void:
	var sz := get_viewport_rect().size
	if sz.x <= 1.0:
		sz = Vector2(1920, 1080)

	# Left Analog Steering Pad positioned cleanly ABOVE the circular Forza minimap!
	_rect_steer = Rect2(28.0, sz.y - 348.0, 286.0, 96.0)

	# Right Ergonomic Pedal Cluster positioned cleanly to the LEFT of & ABOVE the Forza Tachometer!
	var rx := sz.x - 285.0
	_rect_gas = Rect2(rx - 96.0, sz.y - 235.0, 86.0, 170.0)
	_rect_brake = Rect2(rx - 196.0, sz.y - 205.0, 86.0, 140.0)
	_rect_ebrake = Rect2(rx - 196.0, sz.y - 302.0, 186.0, 78.0)
	_rect_clutch = Rect2(rx - 302.0, sz.y - 205.0, 92.0, 140.0)

	# Manual shift paddles positioned cleanly along mid-right edge
	_rect_gear_up = Rect2(sz.x - 104.0, sz.y - 420.0, 76.0, 68.0)
	_rect_gear_dn = Rect2(sz.x - 104.0, sz.y - 340.0, 76.0, 68.0)


func reset_inputs() -> void:
	steer_value = 0.0
	throttle_value = 0.0
	brake_value = 0.0
	handbrake_pressed = false
	clutch_kick_pressed = false
	_steer_finger = -1
	_gas_finger = -1
	_brake_finger = -1
	_ebrake_finger = -1
	_clutch_finger = -1
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	_update_layout()

	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			_handle_press(ev.index, ev.position)
		else:
			_handle_release(ev.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == _steer_finger:
			_update_steer_from_pos(ev.position)
			queue_redraw()


func _handle_press(idx: int, pos: Vector2) -> void:
	if _rect_steer.grow(24.0).has_point(pos) and _steer_finger == -1:
		_steer_finger = idx
		_update_steer_from_pos(pos)
	elif _rect_gas.grow(10.0).has_point(pos) and _gas_finger == -1:
		_gas_finger = idx
		throttle_value = 1.0
	elif _rect_brake.grow(10.0).has_point(pos) and _brake_finger == -1:
		_brake_finger = idx
		brake_value = 1.0
	elif _rect_ebrake.grow(10.0).has_point(pos) and _ebrake_finger == -1:
		_ebrake_finger = idx
		handbrake_pressed = true
	elif _rect_clutch.grow(10.0).has_point(pos) and _clutch_finger == -1:
		_clutch_finger = idx
		clutch_kick_pressed = true
	elif show_gear_paddles and _rect_gear_up.has_point(pos):
		manual_shift_up.emit()
	elif show_gear_paddles and _rect_gear_dn.has_point(pos):
		manual_shift_down.emit()


func _handle_release(idx: int) -> void:
	if idx == _steer_finger:
		_steer_finger = -1
		steer_value = 0.0
	if idx == _gas_finger:
		_gas_finger = -1
		throttle_value = 0.0
	if idx == _brake_finger:
		_brake_finger = -1
		brake_value = 0.0
	if idx == _ebrake_finger:
		_ebrake_finger = -1
		handbrake_pressed = false
	if idx == _clutch_finger:
		_clutch_finger = -1
		clutch_kick_pressed = false


func _update_steer_from_pos(pos: Vector2) -> void:
	var cx := _rect_steer.position.x + _rect_steer.size.x * 0.5
	var hw := _rect_steer.size.x * 0.46
	steer_value = clampf((pos.x - cx) / maxf(hw, 1.0), -1.0, 1.0)


func _draw() -> void:
	_update_layout()

	# 1. Analog Steering Pad
	var st_bg := Color(0.08, 0.11, 0.16, 0.72 if _steer_finger != -1 else 0.52)
	draw_rect(_rect_steer, st_bg)
	draw_rect(_rect_steer, Color(0.95, 0.97, 1.0, 0.45), false, 2.0)
	var mid_x := _rect_steer.position.x + _rect_steer.size.x * 0.5
	var mid_y := _rect_steer.position.y + _rect_steer.size.y * 0.5
	draw_line(Vector2(mid_x, _rect_steer.position.y + 12), Vector2(mid_x, _rect_steer.end.y - 12), Color(1, 1, 1, 0.22), 2.0)
	draw_string(_font, Vector2(_rect_steer.position.x + 18, mid_y + 9), "◀", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.92, 0.96, 1.0, 0.75))
	draw_string(_font, Vector2(_rect_steer.end.x - 42, mid_y + 9), "▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.92, 0.96, 1.0, 0.75))
	draw_string(_font, Vector2(_rect_steer.position.x, _rect_steer.position.y - 8), "STEER SLIDER",
		HORIZONTAL_ALIGNMENT_CENTER, _rect_steer.size.x, 12, Color(0.92, 0.96, 1.0, 0.75))
	# Glowing analog steering puck
	var puck_x := mid_x + steer_value * (_rect_steer.size.x * 0.42)
	draw_circle(Vector2(puck_x, mid_y), 26.0, Color(0.96, 0.84, 0.16, 0.88 if _steer_finger != -1 else 0.45))

	# 2. Pedals & Drift Buttons
	_draw_touch_btn(_rect_gas, "GAS", Color(0.22, 0.88, 0.48), throttle_value > 0.5)
	_draw_touch_btn(_rect_brake, "BRAKE", Color(0.96, 0.30, 0.26), brake_value > 0.5)
	_draw_touch_btn(_rect_ebrake, "E-BRAKE (DRIFT)", Color(0.98, 0.18, 0.54), handbrake_pressed)
	_draw_touch_btn(_rect_clutch, "CLUTCH\nKICK", Color(0.98, 0.76, 0.14), clutch_kick_pressed)

	if show_gear_paddles:
		_draw_touch_btn(_rect_gear_up, "GEAR +", Color(0.55, 0.86, 1.0), false)
		_draw_touch_btn(_rect_gear_dn, "GEAR -", Color(0.55, 0.86, 1.0), false)


func _draw_touch_btn(r: Rect2, label: String, accent: Color, active: bool) -> void:
	var fill := Color(accent.r, accent.g, accent.b, 0.65) if active else Color(0.06, 0.09, 0.14, 0.58)
	draw_rect(r, fill)
	draw_rect(r, Color(accent.r, accent.g, accent.b, 0.92 if active else 0.62), false, 2.2)
	var lines := label.split("\n")
	var cy := r.position.y + r.size.y * 0.5 - (lines.size() - 1) * 10.0 + 6.0
	for ln in lines:
		draw_string(_font, Vector2(r.position.x, cy), ln, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color.WHITE)
		cy += 20.0
