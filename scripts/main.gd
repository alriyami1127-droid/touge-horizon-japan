extends Node3D

## Main Scene Controller for Touge Horizon: Japan
## Wires together Hakone-Fuji Touge World, Pacejka Drift Car Physics,
## JDM Turbo Audio, Forza Chase Camera, Drift Skill Scoring, Forza HUD,
## Xogot Multi-Touch Controls, and Live Drift Tuning Garage.

var track: TrackData
var world: JapanTougeWorld
var car: DriftCarPhysics
var car_audio: CarAudioController
var cam_rig: ChaseCameraRig
var scoring: DriftScoringSystem
var hud: ForzaHUD
var touch_ui: TouchControlsOverlay
var tuning_ui: TuningMenu

var _touch_enabled: bool = false
var _capture_path: String = ""
var _capture_frames: int = 0


func _ready() -> void:
	# Parse optional preview capture CLI argument (used for automated visual verification!)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-preview="):
			_capture_path = arg.substr("--capture-preview=".length())

	# 1. Generate shared closed-loop Hakone-Fuji Touge spline
	track = TrackData.new()

	# 2. Build 3D Japanese mountain touge environment
	world = JapanTougeWorld.new()
	world.name = "JapanTougeWorld"
	add_child(world)
	world.build_world(track)

	# 3. Spawn JDM Widebody Turbo Drift Car overlooking Mount Fuji & Lake Ashi!
	car = DriftCarPhysics.new()
	car.name = "JDM_DriftCar"
	add_child(car)
	car.setup_world_skidmarks(world)
	car.reset_to_transform(track.get_spawn_transform())

	# 4. Attach dynamic JDM Inline-6 Twin-Turbo & Tire Screech audio
	car_audio = CarAudioController.new()
	car_audio.name = "CarAudio"
	add_child(car_audio)
	car_audio.attach_to_car(car)

	# 5. Setup Forza-style drift-tracking Chase Camera
	cam_rig = ChaseCameraRig.new()
	cam_rig.name = "ChaseCamera"
	add_child(cam_rig)
	cam_rig.set_target(car)

	# 6. Setup Drift Skill Chain & Lap Scoring System
	scoring = DriftScoringSystem.new()
	scoring.name = "DriftScoring"
	add_child(scoring)
	scoring.setup(car, track)

	# 7. Setup CanvasLayer UI (Forza HUD + Xogot Touch Controls + Live Tuning Garage)
	var ui_layer := CanvasLayer.new()
	ui_layer.name = "HUDLayer"
	add_child(ui_layer)

	hud = ForzaHUD.new()
	hud.name = "ForzaHUD"
	ui_layer.add_child(hud)
	hud.bind(car, track, scoring)

	touch_ui = TouchControlsOverlay.new()
	touch_ui.name = "TouchControls"
	ui_layer.add_child(touch_ui)
	# Automatically enable touch controls on iOS / iPadOS / Android (Xogot!), toggleable anytime!
	_touch_enabled = DisplayServer.is_touchscreen_available() or OS.has_feature("ios") or OS.has_feature("android")
	touch_ui.visible = _touch_enabled
	touch_ui.manual_shift_up.connect(func(): car.shift_up())
	touch_ui.manual_shift_down.connect(func(): car.shift_down())

	tuning_ui = TuningMenu.new()
	tuning_ui.name = "TuningMenu"
	ui_layer.add_child(tuning_ui)
	tuning_ui.setup(car)
	tuning_ui.tod_selected.connect(_set_time_of_day)
	tuning_ui.audio_muted_changed.connect(func(m: bool): car_audio.muted = m)
	tuning_ui.transmission_changed.connect(func(is_man: bool): touch_ui.show_gear_paddles = is_man)

	hud.toggle_tuning_requested.connect(func(): tuning_ui.visible = not tuning_ui.visible)
	hud.cycle_camera_requested.connect(_cycle_camera)
	hud.cycle_tod_requested.connect(_cycle_time_of_day)
	hud.toggle_touch_requested.connect(_toggle_touch_controls)
	hud.reset_car_requested.connect(_reset_car_on_track)

	_refresh_hud_buttons()


func _refresh_hud_buttons() -> void:
	hud.update_button_labels(world.get_time_of_day_name(), cam_rig.get_mode_name(), _touch_enabled)


func _set_time_of_day(tod: int) -> void:
	world.set_time_of_day(tod)
	car.set_headlights_enabled(tod != JapanTougeWorld.TimeOfDay.AFTERNOON)
	_refresh_hud_buttons()
	hud.show_toast("TIME OF DAY: %s" % world.get_time_of_day_name())


func _cycle_time_of_day() -> void:
	_set_time_of_day((world.current_tod + 1) % 3)


func _cycle_camera() -> void:
	var nm := cam_rig.cycle_mode()
	_refresh_hud_buttons()
	hud.show_toast("CAMERA: %s" % nm)


func _toggle_touch_controls() -> void:
	_touch_enabled = not _touch_enabled
	touch_ui.visible = _touch_enabled
	touch_ui.reset_inputs()
	_refresh_hud_buttons()


func _reset_car_on_track() -> void:
	var near_i := track.get_nearest_index(car.global_position)
	car.reset_to_transform(track.get_transform_at_index(near_i, 0.0, 0.65))
	cam_rig.snap_immediately()
	hud.show_toast("CAR RESET TO TOUGE ROAD")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_C:
				_cycle_camera()
			KEY_T:
				tuning_ui.visible = not tuning_ui.visible
			KEY_N:
				_cycle_time_of_day()
			KEY_R:
				_reset_car_on_track()
			KEY_E:
				if car.manual_transmission:
					car.shift_up()
			KEY_Q:
				if car.manual_transmission:
					car.shift_down()
			KEY_M:
				car_audio.muted = not car_audio.muted
				hud.show_toast("AUDIO MUTED" if car_audio.muted else "AUDIO ON")
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_Y:
				_cycle_camera()
			JOY_BUTTON_RIGHT_SHOULDER:
				if car.manual_transmission:
					car.shift_up()
			JOY_BUTTON_LEFT_SHOULDER:
				if car.manual_transmission:
					car.shift_down()
			JOY_BUTTON_BACK:
				_reset_car_on_track()
			JOY_BUTTON_START:
				tuning_ui.visible = not tuning_ui.visible


func _process(_delta: float) -> void:
	_poll_driving_inputs()
	world.update_ambient_center(car.global_position)

	# Automated visual screenshot capture mode (only active when --capture-preview= is passed)
	if not _capture_path.is_empty():
		_capture_frames += 1
		if _capture_frames == 12:
			var img := get_viewport().get_texture().get_image()
			if img != null:
				img.save_png(_capture_path)
				print("PREVIEW_SAVED:", _capture_path)
			get_tree().quit(0)


func _poll_driving_inputs() -> void:
	# 1. Keyboard driving inputs (WASD + Arrow Keys + Space Handbrake + Shift Clutch Kick)
	var kb_throttle := 1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0
	var kb_brake := 1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0
	var kb_left := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	var kb_right := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var kb_steer := kb_right - kb_left
	var kb_handbrake := Input.is_key_pressed(KEY_SPACE)
	var kb_clutch := Input.is_key_pressed(KEY_SHIFT)

	# 2. Bluetooth Gamepad (PS5 DualSense / Xbox Controller on iPad, iPhone, Mac, PC!)
	var gp_throttle := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
	var gp_brake := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	var gp_steer := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(gp_steer) < 0.08:
		gp_steer = 0.0
	var gp_handbrake := Input.is_joy_button_pressed(0, JOY_BUTTON_A) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	var gp_clutch := Input.is_joy_button_pressed(0, JOY_BUTTON_X)

	# 3. Xogot Multi-Touch Overlay inputs
	var t_throttle := touch_ui.throttle_value if _touch_enabled else 0.0
	var t_brake := touch_ui.brake_value if _touch_enabled else 0.0
	var t_steer := touch_ui.steer_value if _touch_enabled else 0.0
	var t_handbrake := touch_ui.handbrake_pressed if _touch_enabled else false
	var t_clutch := touch_ui.clutch_kick_pressed if _touch_enabled else false

	# Merge cleanly so keyboard, Bluetooth gamepad, and iPad/iPhone touch all work seamlessly!
	car.input_throttle = clampf(maxf(kb_throttle, maxf(gp_throttle, t_throttle)), 0.0, 1.0)
	car.input_brake = clampf(maxf(kb_brake, maxf(gp_brake, t_brake)), 0.0, 1.0)

	var merged_steer := kb_steer
	if absf(gp_steer) > absf(merged_steer):
		merged_steer = gp_steer
	if absf(t_steer) > absf(merged_steer):
		merged_steer = t_steer
	car.input_steer = clampf(merged_steer, -1.0, 1.0)

	car.input_handbrake = kb_handbrake or gp_handbrake or t_handbrake
	car.input_clutch_kick = kb_clutch or gp_clutch or t_clutch
