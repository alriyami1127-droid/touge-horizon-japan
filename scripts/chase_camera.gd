class_name ChaseCameraRig
extends Camera3D

## Forza Horizon 6-inspired Dynamic Chase Camera Rig + Multiple Driving Views:
## - CHASE NEAR (default — exact Forza Horizon 6 framing showing car rear 3/4, sweeping touge road, & Mt. Fuji!)
## - CHASE FAR (wider drift angle visibility for huge mountain switchbacks!)
## - HOOD CAM (low over sculpted red turbo hood scoop!)
## - BUMPER CAM (pure tarmac speed sensation!)
## - CINEMATIC DRIFT CAM (sweeping hero low-angle orbit drift view!)

enum CamMode { CHASE_NEAR = 0, CHASE_FAR = 1, HOOD = 2, BUMPER = 3, CINEMATIC = 4 }

const MODE_NAMES := ["FORZA CHASE", "DRIFT WIDE", "HOOD CAM", "BUMPER CAM", "CINEMATIC"]

var target_car: DriftCarPhysics
var mode: int = CamMode.CHASE_NEAR

var _smoothed_dir: Vector3 = Vector3.FORWARD
var _smoothed_pos: Vector3 = Vector3.ZERO
var _initialized: bool = false
var _cine_angle: float = 0.0


func _ready() -> void:
	fov = 60.0
	near = 0.15
	far = 3600.0
	current = true


func set_target(car: DriftCarPhysics) -> void:
	target_car = car
	snap_immediately()


func cycle_mode() -> String:
	mode = (mode + 1) % MODE_NAMES.size()
	return MODE_NAMES[mode]


func get_mode_name() -> String:
	return MODE_NAMES[mode]


func snap_immediately() -> void:
	if target_car == null:
		return
	var car_fwd := -target_car.global_transform.basis.z
	_smoothed_dir = Vector3(car_fwd.x, 0.0, car_fwd.z).normalized()
	var desired := _compute_chase_pose(4.85, 1.92, 1.05, 0.0)
	_smoothed_pos = desired["pos"]
	global_position = _smoothed_pos
	look_at(desired["look"], Vector3.UP)
	_initialized = true


func _compute_chase_pose(dist: float, height: float, look_up: float, drift_swing: float) -> Dictionary:
	var car_pos := target_car.global_position
	var right_vec := _smoothed_dir.cross(Vector3.UP).normalized()
	var cam_pos := car_pos - _smoothed_dir * dist + Vector3.UP * height + right_vec * drift_swing
	# Slight forward look-ahead so Mount Fuji & the sweeping touge apex fill the upper frame just like 028.jpg!
	var look_pt := car_pos + _smoothed_dir * 7.5 + Vector3.UP * look_up
	return {"pos": cam_pos, "look": look_pt}


func _physics_process(delta: float) -> void:
	if target_car == null or not is_instance_valid(target_car):
		return
	if not _initialized:
		snap_immediately()
		return

	var car_xf := target_car.global_transform
	var car_fwd := -car_xf.basis.z
	var flat_fwd := Vector3(car_fwd.x, 0.0, car_fwd.z).normalized()
	var vel := target_car.linear_velocity
	var flat_vel := Vector3(vel.x, 0.0, vel.z)
	var speed := flat_vel.length()

	# Forza signature: blend camera heading smoothly between car nose & velocity vector during drifts!
	# That way, as the tail kicks out 45 degrees, you keep seeing cleanly through the apex AND see the red widebody profile!
	var desired_dir := flat_fwd
	if speed > 5.0 and target_car.forward_speed > 2.0:
		var vel_dir := flat_vel / speed
		desired_dir = flat_fwd.lerp(vel_dir, 0.52).normalized()

	var dir_lag := 5.6 if mode == CamMode.CHASE_NEAR else 4.6
	_smoothed_dir = _smoothed_dir.slerp(desired_dir, clampf(delta * dir_lag, 0.0, 1.0)).normalized()

	# Speed-reactive dynamic FOV (gives intense sense of mountain touge speed!)
	var speed_t := clampf(target_car.speed_kmh / 210.0, 0.0, 1.0)
	var base_fov := 58.0 if mode == CamMode.CHASE_NEAR else (64.0 if mode == CamMode.CHASE_FAR else 68.0)
	fov = lerpf(fov, base_fov + speed_t * 14.0, clampf(delta * 6.0, 0.0, 1.0))

	match mode:
		CamMode.CHASE_NEAR:
			var drift_swing := clampf(target_car.drift_angle_deg / 45.0, -1.0, 1.0) * 0.55
			var pose := _compute_chase_pose(4.85 + speed_t * 0.45, 1.92, 1.02, drift_swing)
			_smoothed_pos = _smoothed_pos.lerp(pose["pos"], clampf(delta * 14.0, 0.0, 1.0))
			global_position = _smoothed_pos
			look_at(pose["look"], Vector3.UP)
		CamMode.CHASE_FAR:
			var drift_swing := clampf(target_car.drift_angle_deg / 45.0, -1.0, 1.0) * 0.95
			var pose := _compute_chase_pose(6.40 + speed_t * 0.55, 2.55, 1.15, drift_swing)
			_smoothed_pos = _smoothed_pos.lerp(pose["pos"], clampf(delta * 12.0, 0.0, 1.0))
			global_position = _smoothed_pos
			look_at(pose["look"], Vector3.UP)
		CamMode.HOOD:
			global_position = car_xf * Vector3(0.0, 1.14, -0.35)
			look_at(car_xf * Vector3(0.0, 0.92, -16.0), car_xf.basis.y)
		CamMode.BUMPER:
			global_position = car_xf * Vector3(0.0, 0.55, -2.28)
			look_at(car_xf * Vector3(0.0, 0.50, -18.0), car_xf.basis.y)
		CamMode.CINEMATIC:
			_cine_angle += delta * 0.42
			var orbit := Vector3(sin(_cine_angle) * 5.6, 1.55 + 0.35 * sin(_cine_angle * 1.7), cos(_cine_angle) * 5.6)
			global_position = target_car.global_position + orbit
			look_at(target_car.global_position + Vector3(0.0, 0.72, 0.0), Vector3.UP)
