class_name TuningMenu
extends PanelContainer

## Sleek Glassmorphic Live Drift Garage & Telemetry Tuning Drawer
## Modify car paint, tire compounds, steering lock, turbo boost, suspension,
## driving assists (ABS/TCR/STM/Drift Assist), gearbox, and Time of Day live!

signal tod_selected(tod_index: int)
signal audio_muted_changed(is_muted: bool)
signal transmission_changed(is_manual: bool)

var car: DriftCarPhysics
var _vbox: VBoxContainer


func _ready() -> void:
	visible = false
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -396.0
	offset_right = -24.0
	offset_top = 74.0
	offset_bottom = 696.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.11, 0.88)
	sb.border_color = Color(0.98, 0.84, 0.16, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	add_theme_stylebox_override("panel", sb)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_vbox)


func setup(target_car: DriftCarPhysics) -> void:
	car = target_car
	for c in _vbox.get_children():
		c.queue_free()
	_populate_controls()


func _populate_controls() -> void:
	var header := HBoxContainer.new()
	_vbox.add_child(header)
	var title := Label.new()
	title.text = "JDM GARAGE & DRIFT TUNING"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.18))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func(): visible = false)
	header.add_child(close_btn)

	_add_section_label("BODY PAINT FINISH")
	var paint_row := HBoxContainer.new()
	paint_row.add_theme_constant_override("separation", 6)
	_vbox.add_child(paint_row)
	for i in range(DriftCarPhysics.PAINT_PRESETS.size()):
		var p := DriftCarPhysics.PAINT_PRESETS[i]
		var sw := Button.new()
		sw.focus_mode = Control.FOCUS_NONE
		sw.custom_minimum_size = Vector2(56, 30)
		sw.tooltip_text = p["name"]
		var psb := StyleBoxFlat.new()
		psb.bg_color = p["color"]
		psb.border_color = Color.WHITE
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(6)
		sw.add_theme_stylebox_override("normal", psb)
		sw.add_theme_stylebox_override("hover", psb)
		var idx := i
		sw.pressed.connect(func(): car.set_paint_preset(idx))
		paint_row.add_child(sw)

	_add_section_label("TIRE COMPOUND (PACEJKA GRIP)")
	var tire_opt := OptionButton.new()
	tire_opt.focus_mode = Control.FOCUS_NONE
	tire_opt.add_item("Street Drift (Easy Long Slides)", 0)
	tire_opt.add_item("Pro Touge (Balanced Fast Drift)", 1)
	tire_opt.add_item("Semi-Slick Grip (Time Attack)", 2)
	tire_opt.selected = car.tire_compound
	tire_opt.item_selected.connect(func(i: int): car.tire_compound = i)
	_vbox.add_child(tire_opt)

	_add_section_label("DRIFT PHYSICS & ASSISTS")
	_add_toggle("Touge Countersteer Assist (OFF = Raw Pro Sim)", car.drift_assist_enabled,
		func(v: bool): car.drift_assist_enabled = v)
	_add_toggle("ABS (Anti-Lock Trail Braking)", car.abs_enabled,
		func(v: bool): car.abs_enabled = v)
	_add_toggle("TCR (Traction Control — OFF to Drift!)", car.tcr_enabled,
		func(v: bool): car.tcr_enabled = v)
	_add_toggle("STM (Stability Management)", car.stm_enabled,
		func(v: bool): car.stm_enabled = v)
	_add_toggle("Manual Transmission (E/Q or Touch +/-)", car.manual_transmission,
		func(v: bool):
			car.manual_transmission = v
			transmission_changed.emit(v))

	_add_section_label("LIVE CHASSIS & TURBO SETUP")
	_add_slider("Twin-Turbo Power", 0.75, 1.35, 0.05, car.turbo_power_scale, "x",
		func(v: float): car.turbo_power_scale = v)
	_add_slider("Drift Steering Angle Kit", 42.0, 60.0, 1.0, car.max_steer_deg, "°",
		func(v: float): car.max_steer_deg = v)
	_add_slider("Coilover Stiffness", 0.75, 1.35, 0.05, car.suspension_stiffness, "x",
		func(v: float): car.suspension_stiffness = v)

	_add_section_label("HAKONE TIME OF DAY")
	var tod_row := HBoxContainer.new()
	tod_row.add_theme_constant_override("separation", 6)
	_vbox.add_child(tod_row)
	for pair in [["DAY", 0], ["SUNSET", 1], ["NIGHT", 2]]:
		var b := Button.new()
		b.text = pair[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var ti: int = pair[1]
		b.pressed.connect(func(): tod_selected.emit(ti))
		tod_row.add_child(b)

	_add_toggle("Mute Engine & Drift Audio", false, func(v: bool): audio_muted_changed.emit(v))

	var help := Label.new()
	help.text = "Controls: WASD/Arrows Drive · Space E-Brake · Shift Clutch Kick · E/Q Shift · C Camera · N Sky · R Reset"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	help.add_theme_font_size_override("font_size", 11)
	help.add_theme_color_override("font_color", Color(0.70, 0.76, 0.84))
	_vbox.add_child(help)


func _add_section_label(txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.55, 0.82, 0.98))
	_vbox.add_child(l)


func _add_toggle(txt: String, initial: bool, cb: Callable) -> void:
	var ck := CheckButton.new()
	ck.text = txt
	ck.button_pressed = initial
	ck.focus_mode = Control.FOCUS_NONE
	ck.add_theme_font_size_override("font_size", 13)
	ck.toggled.connect(cb)
	_vbox.add_child(ck)


func _add_slider(txt: String, lo: float, hi: float, step: float, init_val: float, unit: String, cb: Callable) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	_vbox.add_child(row)

	var top := HBoxContainer.new()
	row.add_child(top)
	var lbl := Label.new()
	lbl.text = txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 13)
	top.add_child(lbl)

	var val_lbl := Label.new()
	val_lbl.text = "%.2f%s" % [init_val, unit] if step < 1.0 else "%d%s" % [int(init_val), unit]
	val_lbl.add_theme_font_size_override("font_size", 13)
	val_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.22))
	top.add_child(val_lbl)

	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = init_val
	sl.focus_mode = Control.FOCUS_NONE
	sl.value_changed.connect(func(v: float):
		val_lbl.text = "%.2f%s" % [v, unit] if step < 1.0 else "%d%s" % [int(v), unit]
		cb.call(v))
	row.add_child(sl)
