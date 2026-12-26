class_name DriftCarPhysics
extends RigidBody3D

## Ultra-Realistic JDM Touge Drift Vehicle Physics Engine
## - 4-Corner Raycast Suspension (bump/rebound damping + front/rear anti-roll bars + dynamic Fz weight transfer)
## - Pacejka Magic Formula Combined-Slip Tire Model (friction circle + load sensitivity + progressive drift breakaway)
## - Twin-Turbo Inline-6 Drivetrain (boost spool, BOV trigger, overrun pops, 6-speed gearbox, 2-way LSD, clutch kick)
## - Ackermann 56-deg Drift Angle Kit + Natural Caster Self-Aligning Countersteer
## - Live Toggleable Forza-style Assists: ABS, TCR, STM, LC, Touge Drift Assist vs Raw Pro Sim
## - Visuals: Animated TE37 wheels, non-spinning Brembo calipers, dynamic brake/reverse/headlights,
##   billowing tire smoke, persistent asphalt skidmark ribbons, and titanium exhaust backfire flames!

signal exhaust_pop_triggered(intensity: float)
signal bov_flutter_triggered(boost_bar: float)
signal guardrail_impact(strength: float)

# =====================================================================
# LIVE TUNING & ASSISTS (Editable in real-time via Tuning Menu / HUD!)
# =====================================================================
var abs_enabled: bool = true
var tcr_enabled: bool = false
var stm_enabled: bool = false
var drift_assist_enabled: bool = true  # Natural caster countersteer assist (false = raw Pro Sim!)
var manual_transmission: bool = false
var tire_compound: int = 0             # 0 = Street Drift, 1 = Pro Touge, 2 = Semi-Slick Grip
var turbo_power_scale: float = 1.0     # 0.75 .. 1.35
var suspension_stiffness: float = 1.0  # 0.75 .. 1.35
var max_steer_deg: float = 54.0        # Drift angle kit lock (42..60 deg)

# =====================================================================
# VEHICLE CHASSIS & SUSPENSION CONSTANTS
# =====================================================================
const WHEEL_RADIUS := 0.335
const SUSP_REST_LEN := 0.345
const SUSP_MAX_TRAVEL := 0.24
const WHEEL_INERTIA := 1.35
const BASE_SPRING_F := 34200.0
const BASE_SPRING_R := 31800.0
const DAMP_BUMP := 2950.0
const DAMP_REBOUND := 4100.0
const ARB_FRONT := 9600.0
const ARB_REAR := 13400.0

# Exact wheel mount points matching sculpted jdm_coupe.glb wheel wells
const WHEEL_MOUNTS: Array[Vector3] = [
	Vector3(-0.83, 0.57, -1.33), # 0: Front Left
	Vector3( 0.83, 0.57, -1.33), # 1: Front Right
	Vector3(-0.86, 0.57,  1.31), # 2: Rear Left
	Vector3( 0.86, 0.57,  1.31), # 3: Rear Right
]

# 6-Speed Close-Ratio JDM Touge Drift Gearbox + Reverse (2nd & 3rd tuned as prime mountain drift gears!)
const GEAR_RATIOS := [-3.20, 0.0, 3.28, 2.08, 1.48, 1.12, 0.88, 0.72] # idx: 0=R, 1=N, 2..7=1..6
const FINAL_DRIVE := 4.08
const IDLE_RPM := 950.0
const REDLINE_RPM := 8400.0
const MAX_ENGINE_TORQUE := 525.0 # Nm at full twin-turbo boost (~445 HP JDM Touge Spec!)

# =====================================================================
# RUNTIME STATE & TELEMETRY (Read by HUD, Audio, Camera, Scoring)
# =====================================================================
var input_throttle: float = 0.0
var input_brake: float = 0.0
var input_steer: float = 0.0     # -1 = left, +1 = right
var input_handbrake: bool = false
var input_clutch_kick: bool = false

var current_gear: int = 2        # starts in 1st gear (index 2)
var engine_rpm: float = 1100.0
var turbo_boost: float = 0.0     # BAR (0.0 .. 1.48)
var speed_kmh: float = 0.0
var forward_speed: float = 0.0
var lateral_speed: float = 0.0
var drift_angle_deg: float = 0.0 # signed angle between velocity & car heading
var is_drifting: bool = false
var launch_control_active: bool = false
var abs_active: bool = false
var tcr_active: bool = false
var stm_active: bool = false

var wheel_grounded: Array[bool] = [false, false, false, false]
var wheel_comp: Array[float] = [0.1, 0.1, 0.1, 0.1]
var wheel_prev_comp: Array[float] = [0.1, 0.1, 0.1, 0.1]
var wheel_omega: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_slip_ratio: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_slip_angle: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_smoke_level: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_contact_pos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var wheel_contact_nrm: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]

var steer_visual_rad: float = 0.0
var _smooth_steer_input: float = 0.0
var _shift_timer: float = 0.0
var _auto_shift_cooldown: float = 0.0
var _clutch_kick_timer: float = 0.0
var _prev_throttle: float = 0.0
var _pop_cooldown: float = 0.0
var _bov_cooldown: float = 0.0
var _flame_timer: float = 0.0
var _impact_cooldown: float = 0.0
var _brake_heat: float = 0.0

# Visual nodes
var body_root: Node3D
var wheel_pivots: Array[Node3D] = []
var wheel_spinners: Array[Node3D] = []
var caliper_mats: Array[StandardMaterial3D] = []
var body_paint_mat: StandardMaterial3D
var taillight_optical_mat: StandardMaterial3D
var brake_light_mat: StandardMaterial3D
var reverse_light_mat: StandardMaterial3D
var contact_shadow_mesh: MeshInstance3D
var headlights: Array[SpotLight3D] = []
var smoke_emitters: Array[GPUParticles3D] = []
var exhaust_flame_mesh: MeshInstance3D
var exhaust_flame_light: OmniLight3D

# Persistent Tire Skidmark Ring Buffer (rendered in world space)
var _skid_mesh: ImmediateMesh
var _skid_inst: MeshInstance3D
var _skid_quads: Array[Dictionary] = []
const MAX_SKID_QUADS := 460
var _prev_skid_pos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _prev_skid_valid: Array[bool] = [false, false]

# Car Paint Presets
const PAINT_PRESETS: Array[Dictionary] = [
	{"name": "CRIMSON RED", "color": Color(0.78, 0.038, 0.058), "metallic": 0.30},
	{"name": "BAYSIDE BLUE", "color": Color(0.04, 0.24, 0.78), "metallic": 0.48},
	{"name": "CHAMP WHITE", "color": Color(0.92, 0.91, 0.87), "metallic": 0.14},
	{"name": "MIDNIGHT PURPLE", "color": Color(0.22, 0.06, 0.36), "metallic": 0.58},
	{"name": "SUNBURST YELLOW", "color": Color(0.94, 0.65, 0.05), "metallic": 0.22},
]
var current_paint_idx: int = 0


func _ready() -> void:
	mass = 1320.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.40, -0.06)
	linear_damp = 0.02
	angular_damp = 0.18
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	collision_layer = 4
	collision_mask = 1 | 2 # Road (1) + Guardrails (2)

	var pmat := PhysicsMaterial.new()
	pmat.friction = 0.08
	pmat.bounce = 0.06
	physics_material_override = pmat

	var col_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.76, 0.78, 4.16)
	col_shape.shape = box
	col_shape.position = Vector3(0.0, 0.66, 0.0)
	add_child(col_shape)

	body_entered.connect(_on_body_entered)
	_build_visual_car()
	_build_vfx_and_lights()


func setup_world_skidmarks(world_parent: Node3D) -> void:
	_skid_mesh = ImmediateMesh.new()
	_skid_inst = MeshInstance3D.new()
	_skid_inst.name = "TireSkidmarks"
	_skid_inst.mesh = _skid_mesh
	_skid_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = load("res://assets/textures/skidmark.png")
	smat.albedo_color = Color(0.05, 0.05, 0.06, 0.78)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.vertex_color_use_as_albedo = true
	smat.roughness = 0.92
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_skid_inst.material_override = smat
	world_parent.add_child(_skid_inst)


func _build_visual_car() -> void:
	var coupe_scene: PackedScene = load("res://assets/models/jdm_coupe.glb")
	body_root = coupe_scene.instantiate()
	body_root.name = "JDM_Coupe_Visual"
	add_child(body_root)

	# Showroom Forza Clearcoat Metallic Automotive Paint (swappable live from Garage Menu!)
	body_paint_mat = StandardMaterial3D.new()
	body_paint_mat.albedo_color = PAINT_PRESETS[0]["color"]
	body_paint_mat.metallic = PAINT_PRESETS[0]["metallic"]
	body_paint_mat.roughness = 0.09
	body_paint_mat.clearcoat_enabled = true
	body_paint_mat.clearcoat = 1.0
	body_paint_mat.clearcoat_roughness = 0.025

	# Authentic 90s JDM Fluted Optical Taillight Cluster (with Fresnel normal & incandescent glow map!)
	taillight_optical_mat = StandardMaterial3D.new()
	taillight_optical_mat.albedo_texture = load("res://assets/textures/taillight_lens_albedo.png")
	taillight_optical_mat.normal_enabled = true
	taillight_optical_mat.normal_texture = load("res://assets/textures/taillight_lens_normal.png")
	taillight_optical_mat.normal_scale = 1.4
	taillight_optical_mat.metallic = 0.14
	taillight_optical_mat.roughness = 0.07
	taillight_optical_mat.clearcoat_enabled = true
	taillight_optical_mat.clearcoat = 1.0
	taillight_optical_mat.clearcoat_roughness = 0.03
	taillight_optical_mat.emission_enabled = true
	taillight_optical_mat.emission_texture = load("res://assets/textures/taillight_lens_emission.png")
	taillight_optical_mat.emission_energy_multiplier = 1.85

	brake_light_mat = StandardMaterial3D.new()
	brake_light_mat.albedo_color = Color(0.95, 0.07, 0.04)
	brake_light_mat.roughness = 0.08
	brake_light_mat.emission_enabled = true
	brake_light_mat.emission = Color(1.0, 0.10, 0.03)
	brake_light_mat.emission_energy_multiplier = 0.85

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.03, 0.05, 0.08, 0.68)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.metallic = 0.25
	glass_mat.roughness = 0.025
	glass_mat.clearcoat_enabled = true
	glass_mat.clearcoat = 1.0
	glass_mat.clearcoat_roughness = 0.02
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_assign_car_materials(body_root, glass_mat)

	# Ultra-Realistic Grounded Underbody Contact AO Shadow Plane (gives heavy photorealistic road contact like 028.jpg!)
	var ao_plane := PlaneMesh.new()
	ao_plane.size = Vector2(2.65, 5.15)
	contact_shadow_mesh = MeshInstance3D.new()
	contact_shadow_mesh.name = "UnderbodyContactShadow"
	contact_shadow_mesh.mesh = ao_plane
	contact_shadow_mesh.position = Vector3(0.0, 0.032, 0.0)
	contact_shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ao_mat := StandardMaterial3D.new()
	ao_mat.albedo_texture = load("res://assets/textures/car_contact_shadow.png")
	ao_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	contact_shadow_mesh.material_override = ao_mat
	add_child(contact_shadow_mesh)

	# Build 4 independent animated wheel + brake caliper assemblies
	var wheel_scene: PackedScene = load("res://assets/models/wheel_te37.glb")
	var caliper_scene: PackedScene = load("res://assets/models/brake_caliper.glb")

	for i in range(4):
		var pivot := Node3D.new()
		pivot.name = "WheelPivot_%d" % i
		pivot.position = WHEEL_MOUNTS[i] - Vector3(0.0, 0.23, 0.0)
		add_child(pivot)
		wheel_pivots.append(pivot)

		var spinner := Node3D.new()
		spinner.name = "WheelSpinner_%d" % i
		pivot.add_child(spinner)
		wheel_spinners.append(spinner)

		var w_inst := wheel_scene.instantiate()
		var cal_inst := caliper_scene.instantiate()
		var is_left := (i == 0 or i == 2)
		if is_left:
			w_inst.rotation.y = PI
			cal_inst.rotation.y = PI
		spinner.add_child(w_inst)
		pivot.add_child(cal_inst)

		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.90, 0.08, 0.07)
		cmat.metallic = 0.35
		cmat.roughness = 0.22
		cmat.emission_enabled = true
		cmat.emission = Color(1.0, 0.32, 0.05)
		cmat.emission_energy_multiplier = 0.0
		_override_all_mesh_mats(cal_inst, cmat)
		caliper_mats.append(cmat)


func _assign_car_materials(node: Node, glass_mat: Material) -> void:
	if node is MeshInstance3D:
		var nm := node.name
		if nm == "BodyShell" or nm == "BodyRoof" or nm.begins_with("RearWing") or nm.begins_with("APillar") or nm.begins_with("CPillar") or nm.begins_with("MirrorCap"):
			node.material_override = body_paint_mat
		elif nm.begins_with("TaillightCluster"):
			node.material_override = taillight_optical_mat
		elif nm == "BrakeLightThird":
			node.material_override = brake_light_mat
		elif nm == "GreenhouseGlass":
			node.material_override = glass_mat
	for c in node.get_children():
		_assign_car_materials(c, glass_mat)


func _override_all_mesh_mats(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = mat
	for c in node.get_children():
		_override_all_mesh_mats(c, mat)


func set_paint_preset(idx: int) -> void:
	current_paint_idx = idx % PAINT_PRESETS.size()
	var preset := PAINT_PRESETS[current_paint_idx]
	if body_paint_mat:
		body_paint_mat.albedo_color = preset["color"]
		body_paint_mat.metallic = preset["metallic"]


func _build_vfx_and_lights() -> void:
	# 1. Twin Xenon Headlight SpotLights (auto-brighten in Sunset & Midnight!)
	for side in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(side * 0.58, 0.62, -2.18)
		spot.rotation_degrees = Vector3(-5.0, 0.0, 0.0)
		spot.light_color = Color(0.92, 0.96, 1.0)
		spot.light_energy = 10.0
		spot.spot_range = 85.0
		spot.spot_angle = 34.0
		spot.spot_attenuation = 1.25
		spot.shadow_enabled = false
		spot.visible = false
		add_child(spot)
		headlights.append(spot)

	# 2. Billowing White Drift Tire Smoke Emitters (one per rear wheel, world-space trails!)
	var smoke_tex: Texture2D = load("res://assets/textures/smoke_puff.png")
	for wi in [2, 3]:
		var gp := GPUParticles3D.new()
		gp.name = "TireSmoke_%d" % wi
		gp.position = Vector3(WHEEL_MOUNTS[wi].x, 0.14, WHEEL_MOUNTS[wi].z + 0.12)
		gp.amount = 75
		gp.lifetime = 1.65
		gp.emitting = false
		gp.local_coords = false
		gp.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 25, 80))

		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.18
		pm.direction = Vector3(0.0, 0.45, 0.85)
		pm.spread = 38.0
		pm.initial_velocity_min = 0.8
		pm.initial_velocity_max = 2.6
		pm.gravity = Vector3(0.0, 0.95, 0.0) # Warm tire smoke gently rises & curls!
		pm.damping_min = 1.2
		pm.damping_max = 2.2
		pm.angular_velocity_min = -45.0
		pm.angular_velocity_max = 45.0
		pm.scale_min = 0.55
		pm.scale_max = 1.15

		var scale_curve := Curve.new()
		scale_curve.add_point(Vector2(0.0, 0.35))
		scale_curve.add_point(Vector2(0.35, 1.25))
		scale_curve.add_point(Vector2(1.0, 2.65))
		var scale_tex := CurveTexture.new()
		scale_tex.curve = scale_curve
		pm.scale_curve = scale_tex

		var col_grad := Gradient.new()
		col_grad.set_color(0, Color(0.95, 0.95, 0.97, 0.0))
		col_grad.add_point(0.12, Color(0.94, 0.95, 0.98, 0.56))
		col_grad.add_point(0.55, Color(0.90, 0.91, 0.95, 0.34))
		col_grad.set_color(col_grad.get_point_count() - 1, Color(0.86, 0.88, 0.92, 0.0))
		var grad_tex := GradientTexture1D.new()
		grad_tex.gradient = col_grad
		pm.color_ramp = grad_tex
		gp.process_material = pm

		var quad := QuadMesh.new()
		quad.size = Vector2(1.15, 1.15)
		var qmat := StandardMaterial3D.new()
		qmat.albedo_texture = smoke_tex
		qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qmat.vertex_color_use_as_albedo = true
		qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		quad.material = qmat
		gp.draw_pass_1 = quad
		add_child(gp)
		smoke_emitters.append(gp)

	# 3. Titanium Exhaust Backfire Flame Cone + Point Light (right exhaust tip at x=+0.56, y=0.24, z=+2.36!)
	var flame_cone := CylinderMesh.new()
	flame_cone.top_radius = 0.005
	flame_cone.bottom_radius = 0.072
	flame_cone.height = 0.52
	exhaust_flame_mesh = MeshInstance3D.new()
	exhaust_flame_mesh.name = "ExhaustBackfireFlame"
	exhaust_flame_mesh.mesh = flame_cone
	exhaust_flame_mesh.position = Vector3(0.59, 0.245, 2.52)
	exhaust_flame_mesh.rotation_degrees = Vector3(86.0, 8.0, 0.0)
	exhaust_flame_mesh.visible = false
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.52, 0.14, 0.88)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.45, 0.08)
	fmat.emission_energy_multiplier = 7.5
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	exhaust_flame_mesh.material_override = fmat
	add_child(exhaust_flame_mesh)

	exhaust_flame_light = OmniLight3D.new()
	exhaust_flame_light.position = Vector3(0.60, 0.30, 2.48)
	exhaust_flame_light.light_color = Color(1.0, 0.46, 0.12)
	exhaust_flame_light.light_energy = 8.0
	exhaust_flame_light.omni_range = 5.5
	exhaust_flame_light.visible = false
	add_child(exhaust_flame_light)


func set_headlights_enabled(enabled: bool) -> void:
	for h in headlights:
		if is_instance_valid(h):
			h.visible = enabled


func shift_up() -> void:
	if current_gear < 7:
		current_gear += 1
		_shift_timer = 0.08
		if engine_rpm > 5200.0:
			_trigger_exhaust_pop(0.9)


func shift_down() -> void:
	if current_gear > 0:
		current_gear -= 1
		_shift_timer = 0.07
		if engine_rpm > 3400.0:
			_trigger_exhaust_pop(0.65)


func reset_to_transform(xf: Transform3D) -> void:
	global_transform = xf
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	current_gear = 2
	engine_rpm = 1200.0
	turbo_boost = 0.0
	for i in range(4):
		wheel_omega[i] = 0.0
		wheel_comp[i] = 0.10
		wheel_prev_comp[i] = 0.10
	_prev_skid_valid = [false, false]


func _on_body_entered(_body: Node) -> void:
	if _impact_cooldown > 0.0:
		return
	var spd := linear_velocity.length()
	if spd > 4.5:
		_impact_cooldown = 0.35
		guardrail_impact.emit(clampf(spd / 32.0, 0.2, 1.0))


func _physics_process(delta: float) -> void:
	_pop_cooldown = maxf(0.0, _pop_cooldown - delta)
	_bov_cooldown = maxf(0.0, _bov_cooldown - delta)
	_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	_shift_timer = maxf(0.0, _shift_timer - delta)
	_auto_shift_cooldown = maxf(0.0, _auto_shift_cooldown - delta)

	# Local chassis velocity axes (-basis.z = forward, +basis.x = right, +basis.y = up)
	var fwd := -global_transform.basis.z
	var right := global_transform.basis.x
	var up := global_transform.basis.y

	forward_speed = linear_velocity.dot(fwd)
	lateral_speed = linear_velocity.dot(right)
	var horiz_speed := Vector2(forward_speed, lateral_speed).length()
	speed_kmh = horiz_speed * 3.6

	# Signed drift slip angle of chassis
	if horiz_speed > 3.2:
		drift_angle_deg = rad_to_deg(atan2(lateral_speed, maxf(absf(forward_speed), 0.5)))
	else:
		drift_angle_deg = lerpf(drift_angle_deg, 0.0, delta * 8.0)

	# ------------------------------------------------------------------
	# 1. STEERING + NATURAL CASTER SELF-ALIGNING COUNTERSTEER
	# ------------------------------------------------------------------
	var steer_rate := 7.2 if absf(input_steer) > 0.05 else 9.5
	_smooth_steer_input = move_toward(_smooth_steer_input, input_steer, steer_rate * delta)

	# Speed-sensitive steering curve (high lock available at drift speeds, smooth at high-speed straight!)
	var speed_atten := lerpf(1.0, 0.44, clampf((speed_kmh - 60.0) / 160.0, 0.0, 1.0))
	var max_lock_rad := deg_to_rad(max_steer_deg)
	var driver_steer := _smooth_steer_input * max_lock_rad * speed_atten

	# Natural caster self-aligning torque (SAT): real drift steering naturally whips toward velocity vector!
	var drift_rad := atan2(lateral_speed, maxf(forward_speed, 2.0)) if forward_speed > 2.5 else 0.0
	var countersteer_rad := 0.0
	if drift_assist_enabled and forward_speed > 4.0 and absf(drift_rad) > 0.06:
		# Smooth realistic self-aligning countersteer blended cleanly with player authority!
		var assist_gain := 0.62 if absf(_smooth_steer_input) < 0.15 else 0.42
		countersteer_rad = clampf(drift_rad * assist_gain, -max_lock_rad * 0.85, max_lock_rad * 0.85)
		# Allow full lock countersteer even at high speed when drifting!
		driver_steer = _smooth_steer_input * max_lock_rad * lerpf(speed_atten, 0.92, clampf(absf(drift_rad) * 1.8, 0.0, 1.0))

	# Notice sign convention: +input_steer = steer RIGHT (-Y rotation around up axis!)
	var target_steer := clampf(driver_steer + countersteer_rad, -max_lock_rad, max_lock_rad)
	steer_visual_rad = lerpf(steer_visual_rad, target_steer, clampf(delta * 18.0, 0.0, 1.0))

	# ------------------------------------------------------------------
	# 2. CLUTCH KICK, TRANSMISSION, ENGINE & TWIN-TURBO BOOST
	# ------------------------------------------------------------------
	if input_clutch_kick and _clutch_kick_timer <= 0.0:
		_clutch_kick_timer = 0.24
	var clutch_disengaged := (_clutch_kick_timer > 0.08) or (_shift_timer > 0.0)
	if _clutch_kick_timer > 0.0:
		_clutch_kick_timer = maxf(0.0, _clutch_kick_timer - delta)

	# Auto Reverse / Forward gear switching & Smart Speed-Gated Drift Auto Shifting
	if not manual_transmission:
		if input_brake > 0.25 and input_throttle < 0.05 and forward_speed < 1.0 and not input_handbrake:
			current_gear = 0 # Reverse!
		elif input_throttle > 0.1 and current_gear == 0 and forward_speed > -1.5:
			current_gear = 2 # Back to 1st!
		elif current_gear >= 2 and _auto_shift_cooldown <= 0.0 and wheel_grounded[2] and wheel_grounded[3]:
			# Minimum real chassis forward speed (m/s) before auto-upshift prevents burnout/drift false upshifts!
			var min_up_speeds := [0.0, 0.0, 14.5, 26.0, 38.0, 50.0, 62.0, 999.0]
			var min_dn_speeds := [0.0, 0.0, -99.0, 11.0, 20.5, 31.0, 42.0, 53.0]
			var upshift_rpm := 7950.0 if absf(drift_angle_deg) > 14.0 else 7350.0
			var min_spd_req: float = min_up_speeds[current_gear]
			if absf(drift_angle_deg) > 16.0:
				min_spd_req *= 1.16 # Hold gear cleanly through long sweeping touge drifts!
			if engine_rpm > upshift_rpm and forward_speed >= min_spd_req and current_gear < 7:
				shift_up()
				_auto_shift_cooldown = 0.40
			elif (engine_rpm < 2850.0 or forward_speed < min_dn_speeds[current_gear]) and current_gear > 2:
				shift_down()
				_auto_shift_cooldown = 0.35

	# Effective throttle & braking (swap nicely in Reverse for intuitive driving!)
	var throttle := input_throttle
	var brake := input_brake
	if current_gear == 0 and not manual_transmission:
		throttle = input_brake
		brake = input_throttle

	# Launch Control detection (standing still + brake + throttle!)
	launch_control_active = (speed_kmh < 4.0 and throttle > 0.5 and (brake > 0.4 or input_handbrake))

	# Twin-Turbo Spool + Authentic JDM BOV Flutter & Overrun Exhaust Crackle!
	var rpm_norm := clampf((engine_rpm - IDLE_RPM) / (REDLINE_RPM - IDLE_RPM), 0.0, 1.0)
	var target_boost := 0.0
	if throttle > 0.20 and engine_rpm > 2100.0:
		target_boost = clampf(throttle * ((engine_rpm - 1900.0) / 3600.0) * 1.48, 0.0, 1.48)
	elif launch_control_active:
		target_boost = 0.95

	if target_boost > turbo_boost:
		turbo_boost = lerpf(turbo_boost, target_boost, delta * 3.8)
	else:
		# Sudden lift-off under high boost -> trigger iconic JDM 'stutututu' BOV flutter & exhaust flame!
		if (_prev_throttle - throttle) > 0.35 and throttle < 0.25 and turbo_boost > 0.30 and _bov_cooldown <= 0.0:
			bov_flutter_triggered.emit(turbo_boost)
			_bov_cooldown = 0.65
			if engine_rpm > 3800.0:
				_trigger_exhaust_pop(clampf(turbo_boost / 1.3, 0.5, 1.0))
		turbo_boost = lerpf(turbo_boost, target_boost, delta * 6.5)
	_prev_throttle = throttle

	# Engine RPM integration
	var gear_ratio: float = GEAR_RATIOS[current_gear]
	var total_ratio: float = gear_ratio * FINAL_DRIVE
	var rear_avg_omega: float = 0.5 * (wheel_omega[2] + wheel_omega[3])

	if launch_control_active:
		engine_rpm = lerpf(engine_rpm, 5200.0 + sin(Time.get_ticks_msec() * 0.065) * 180.0, delta * 14.0)
	elif clutch_disengaged or current_gear == 1 or input_handbrake:
		# Free-revving engine (spikes rapidly on clutch kick!)
		var rev_target := IDLE_RPM + (REDLINE_RPM - IDLE_RPM) * maxf(throttle, 0.92 if _clutch_kick_timer > 0.0 else 0.0)
		engine_rpm = lerpf(engine_rpm, rev_target, delta * (12.0 if throttle > 0.1 else 5.5))
	else:
		var wheel_driven_rpm := absf(rear_avg_omega * total_ratio) * 60.0 / TAU
		var target_rpm := clampf(maxf(wheel_driven_rpm, IDLE_RPM + throttle * 1850.0), IDLE_RPM, REDLINE_RPM + 120.0)
		engine_rpm = lerpf(engine_rpm, target_rpm, delta * 18.0)

	# Smooth soft-cut rev limiter at 8400 RPM (keeps drive alive instead of zeroing torque completely!)
	var rev_cut := 1.0
	if engine_rpm >= REDLINE_RPM:
		rev_cut = 0.35
		engine_rpm = REDLINE_RPM - 85.0
		if _pop_cooldown <= 0.0 and throttle > 0.5:
			_trigger_exhaust_pop(0.55)

	# Realistic JDM Inline-6 Twin-Turbo Torque Curve (strong punchy midrange + screaming top-end!)
	var base_curve := 0.68 + 0.36 * sin(clampf(rpm_norm * 1.15, 0.0, 1.0) * PI * 0.72)
	var boost_mult := 0.80 + 0.45 * (turbo_boost / 1.45)
	var engine_torque := MAX_ENGINE_TORQUE * turbo_power_scale * base_curve * boost_mult * throttle * rev_cut

	# Traction Control (TCR) cuts engine torque cleanly when rear wheelspin is excessive
	tcr_active = false
	if tcr_enabled and current_gear >= 2 and throttle > 0.25:
		var max_rear_slip := maxf(absf(wheel_slip_ratio[2]), absf(wheel_slip_ratio[3]))
		if max_rear_slip > 0.16:
			tcr_active = true
			engine_torque *= clampf(1.0 - (max_rear_slip - 0.16) * 2.4, 0.15, 1.0)

	# Clutch-kick torque shockwave when clutch snaps back in!
	var clutch_kick_boost := 1.48 if (_clutch_kick_timer > 0.0 and _clutch_kick_timer <= 0.08) else 1.0
	var drive_torque_total := 0.0
	if not clutch_disengaged and current_gear != 1 and not input_handbrake:
		drive_torque_total = engine_torque * total_ratio * 0.92 * clutch_kick_boost

	# ------------------------------------------------------------------
	# 3. 4-CORNER RAYCAST SUSPENSION & ANTI-ROLL BAR LOAD TRANSFER
	# ------------------------------------------------------------------
	var space := get_world_3d().direct_space_state
	var spring_forces: Array[float] = [0.0, 0.0, 0.0, 0.0]

	for i in range(4):
		wheel_prev_comp[i] = wheel_comp[i]
		var mount_world := global_transform * WHEEL_MOUNTS[i]
		var ray_end := mount_world - up * (SUSP_REST_LEN + WHEEL_RADIUS)
		var q := PhysicsRayQueryParameters3D.create(mount_world, ray_end, 1) # Mask 1 = Road Surface!
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)

		if hit.is_empty():
			wheel_grounded[i] = false
			wheel_comp[i] = lerpf(wheel_comp[i], 0.0, delta * 14.0)
			wheel_contact_pos[i] = ray_end
			wheel_contact_nrm[i] = up
			spring_forces[i] = 0.0
		else:
			wheel_grounded[i] = true
			wheel_contact_pos[i] = hit["position"]
			wheel_contact_nrm[i] = hit["normal"]
			var dist := mount_world.distance_to(hit["position"])
			var spring_len := clampf(dist - WHEEL_RADIUS, SUSP_REST_LEN - SUSP_MAX_TRAVEL, SUSP_REST_LEN)
			var comp := SUSP_REST_LEN - spring_len
			wheel_comp[i] = comp
			var comp_vel := (comp - wheel_prev_comp[i]) / maxf(delta, 0.0001)
			var k_s := (BASE_SPRING_F if i < 2 else BASE_SPRING_R) * suspension_stiffness
			var c_d := DAMP_BUMP if comp_vel > 0.0 else DAMP_REBOUND
			# Progressive bump-stop near full compression prevents chassis bottoming!
			var bump_stop := 0.0
			if comp > SUSP_MAX_TRAVEL * 0.80:
				var over := comp - SUSP_MAX_TRAVEL * 0.80
				bump_stop = over * k_s * 3.5
			spring_forces[i] = maxf(0.0, comp * k_s + comp_vel * c_d + bump_stop)

	# Anti-Roll Bars transfer lateral load realistically across front & rear axles
	var arb_f := (wheel_comp[0] - wheel_comp[1]) * ARB_FRONT * suspension_stiffness
	var arb_r := (wheel_comp[2] - wheel_comp[3]) * ARB_REAR * suspension_stiffness
	if wheel_grounded[0] and wheel_grounded[1]:
		spring_forces[0] = maxf(0.0, spring_forces[0] + arb_f)
		spring_forces[1] = maxf(0.0, spring_forces[1] - arb_f)
	if wheel_grounded[2] and wheel_grounded[3]:
		spring_forces[2] = maxf(0.0, spring_forces[2] + arb_r)
		spring_forces[3] = maxf(0.0, spring_forces[3] - arb_r)

	# Apply suspension vertical forces at chassis mounts
	var com_world := global_transform * center_of_mass
	for i in range(4):
		if wheel_grounded[i]:
			var fz := minf(spring_forces[i], 14500.0)
			spring_forces[i] = fz
			var mount_world := global_transform * WHEEL_MOUNTS[i]
			apply_force(wheel_contact_nrm[i] * fz, mount_world - com_world)

	# ------------------------------------------------------------------
	# 4. PACEJKA COMBINED-SLIP TIRE MODEL + 2-WAY LSD + BRAKES
	# ------------------------------------------------------------------
	# Compound grip profile: [0: Street Drift, 1: Pro Touge, 2: Semi-Slick Grip]
	var mu_front_lat := 1.32 if tire_compound == 0 else (1.38 if tire_compound == 1 else 1.48)
	var mu_rear_lat := 1.00 if tire_compound == 0 else (1.12 if tire_compound == 1 else 1.38)
	var mu_long_base := 1.34 if tire_compound == 0 else (1.42 if tire_compound == 1 else 1.52)
	var rear_by := 7.6 if tire_compound == 0 else (8.6 if tire_compound == 1 else 10.2)
	var rear_ey := 0.28 if tire_compound == 0 else (0.14 if tire_compound == 1 else -0.25)

	# Ackermann inner/outer front steering angles
	var steer_l := steer_visual_rad
	var steer_r := steer_visual_rad
	if absf(steer_visual_rad) > 0.02:
		if steer_visual_rad > 0.0:
			steer_r = minf(steer_visual_rad * 1.12, deg_to_rad(max_steer_deg + 4.0))
			steer_l = steer_visual_rad * 0.92
		else:
			steer_l = maxf(steer_visual_rad * 1.12, -deg_to_rad(max_steer_deg + 4.0))
			steer_r = steer_visual_rad * 0.92

	# 2-Way Mechanical Limited Slip Differential (LSD) torque split between Rear Left (2) and Rear Right (3)
	var lsd_diff := (wheel_omega[2] - wheel_omega[3]) * 58.0
	var rear_torque_l := drive_torque_total * 0.5 - lsd_diff
	var rear_torque_r := drive_torque_total * 0.5 + lsd_diff

	# Mechanical wheel-speed ceiling imposed by current gear's redline!
	var gear_omega_limit := 220.0
	if absf(total_ratio) > 0.1 and not clutch_disengaged:
		gear_omega_limit = ((REDLINE_RPM + 200.0) * TAU / 60.0) / absf(total_ratio)

	abs_active = false
	var any_rear_drift_slip := false

	for i in range(4):
		var is_front := (i < 2)
		var is_rear := not is_front
		var w_steer := (steer_l if i == 0 else steer_r) if is_front else 0.0

		# Wheel basis aligned to road contact normal & steered heading (-steer rotates clockwise around +Y = right turn!)
		var nrm := wheel_contact_nrm[i]
		var w_fwd := fwd.rotated(up, -w_steer)
		w_fwd = (w_fwd - nrm * w_fwd.dot(nrm)).normalized()
		var w_right := w_fwd.cross(nrm).normalized()

		# Contact patch velocity in world & wheel space
		var r_arm := wheel_contact_pos[i] - com_world
		var vel_patch := linear_velocity + angular_velocity.cross(r_arm)
		var v_long := vel_patch.dot(w_fwd)
		var v_lat := vel_patch.dot(w_right)

		# Driven wheel torque + engine braking + hydraulic foot/hand brakes
		var wheel_torque := 0.0
		if is_rear:
			wheel_torque = rear_torque_l if i == 2 else rear_torque_r
			if throttle < 0.05 and not clutch_disengaged and not input_handbrake and current_gear >= 2:
				wheel_torque -= signf(wheel_omega[i]) * (28.0 + absf(total_ratio) * 9.5)

		# Service brakes (65% front / 35% rear bias for authentic trail-braking!)
		var brake_trq := brake * (3100.0 if is_front else 1600.0)
		if abs_enabled and brake > 0.25 and absf(wheel_slip_ratio[i]) > 0.17 and speed_kmh > 12.0:
			abs_active = true
			brake_trq *= 0.22
		if is_rear and input_handbrake:
			brake_trq = 5400.0

		if not wheel_grounded[i]:
			var net_t := wheel_torque - signf(wheel_omega[i]) * brake_trq
			wheel_omega[i] = clampf(wheel_omega[i] + (net_t / WHEEL_INERTIA) * delta, -65.0, gear_omega_limit)
			wheel_slip_ratio[i] = 0.0
			wheel_slip_angle[i] = 0.0
			wheel_smoke_level[i] = 0.0
			continue

		var fz := spring_forces[i]
		var load_sens := clampf(1.12 - 0.12 * (fz / 3300.0), 0.74, 1.18)
		var mu_y := (mu_front_lat if is_front else mu_rear_lat) * load_sens
		var mu_x := mu_long_base * load_sens

		# Slip ratio & slip angle
		var wheel_v := wheel_omega[i] * WHEEL_RADIUS
		var is_free_rolling_front := is_front and brake_trq <= 0.0
		var kappa := 0.0 if is_free_rolling_front else clampf((wheel_v - v_long) / maxf(absf(v_long), 2.5), -1.8, 1.8)
		var alpha := -atan2(v_lat, maxf(absf(v_long), 1.4))
		wheel_slip_ratio[i] = kappa
		wheel_slip_angle[i] = alpha

		# Pure Pacejka Magic Formula lateral & longitudinal normalized forces
		var by := 9.8 if is_front else rear_by
		var cy := 1.38 if is_front else 1.28
		var ey := -0.30 if is_front else rear_ey
		var bx := 11.5
		var cx := 1.42
		var ex := 0.10

		var f_lat_pure := _pacejka(alpha, by, cy, ey)
		var f_long_pure := 0.0 if is_free_rolling_front else _pacejka(kappa, bx, cx, ex)

		# Combined-Slip Friction Ellipse:
		# Strong longitudinal drive surges car forward through slides, while high wheelspin / handbrake
		# smoothly reduces rear lateral bite for progressive, controllable 25-60 deg touge drifting!
		var s_x := kappa / 0.15
		var s_y := tan(clampf(alpha, -1.25, 1.25)) / 0.20
		var s_comb := sqrt(s_x * s_x + s_y * s_y)

		var fx := 0.0
		var fy := 0.0
		if s_comb > 0.001:
			var weight_x := absf(s_x) / s_comb
			var weight_y := absf(s_y) / s_comb
			var comb_blend := clampf((s_comb - 0.70) * 0.75, 0.0, 0.80)
			fx = f_long_pure * (mu_x * fz) * lerpf(1.0, maxf(weight_x, 0.45), comb_blend)
			fy = f_lat_pure * (mu_y * fz) * lerpf(1.0, weight_y, clampf((s_comb - 0.50) * 0.85, 0.0, 0.88))

		# Low-speed static stability damping so parked car doesn't creep or oscillate
		if horiz_speed < 2.2:
			var low_t := clampf(horiz_speed / 2.2, 0.0, 1.0)
			fy = lerpf(-v_lat * fz * 0.45, fy, low_t)

		# Rolling resistance
		fx -= clampf(v_long * 10.0, -70.0, 70.0)

		# Unconditionally stable semi-implicit wheel angular velocity integration
		var target_free_omega := v_long / WHEEL_RADIUS
		if is_free_rolling_front:
			wheel_omega[i] = target_free_omega
		else:
			var road_reaction_torque := fx * WHEEL_RADIUS
			var tire_viscous := (mu_x * fz * WHEEL_RADIUS * WHEEL_RADIUS) / maxf(absf(v_long), 3.0)
			var denom := WHEEL_INERTIA + tire_viscous * delta * 0.35
			var ang_acc := (wheel_torque - road_reaction_torque) / maxf(denom, 0.25)
			wheel_omega[i] += ang_acc * delta

		# Apply brake clamping so brakes bring wheel cleanly to zero without reversing sign!
		if brake_trq > 0.0:
			var brake_dw := (brake_trq / WHEEL_INERTIA) * delta
			if absf(wheel_omega[i]) <= brake_dw:
				wheel_omega[i] = 0.0
			else:
				wheel_omega[i] -= signf(wheel_omega[i]) * brake_dw
		wheel_omega[i] = clampf(wheel_omega[i], -65.0, gear_omega_limit)

		# Apply combined tire forces slightly above tarmac (roll center) for crisp, rollover-proof body roll!
		var force_pos := wheel_contact_pos[i] + up * 0.17 - com_world
		apply_force(w_fwd * fx + w_right * fy, force_pos)

		# Track rear drift smoke & slip telemetry
		var slip_speed := Vector2(wheel_v - v_long, v_lat).length()
		var smoke_val := clampf((slip_speed - 3.6) / 10.5, 0.0, 1.0)
		wheel_smoke_level[i] = smoke_val
		if is_rear and smoke_val > 0.18:
			any_rear_drift_slip = true

	# ------------------------------------------------------------------
	# 5. AERODYNAMIC DOWNFORCE / DRAG + OPTIONAL STM STABILITY CONTROL
	# ------------------------------------------------------------------
	var spd2 := linear_velocity.length_squared()
	# Realistic JDM drag (Cd ~ 0.33) + GT-Four rear wing downforce keeping high-speed sweepers planted!
	apply_central_force(-linear_velocity.normalized() * (0.42 * spd2))
	apply_force(-up * (0.48 * spd2), global_transform.basis * Vector3(0.0, 0.3, 1.35))

	# Natural subtle yaw damping (stabilizes extreme 75°+ transitions cleanly like real tire pneumatic trail)
	var yaw_rate := angular_velocity.dot(up)
	apply_torque(-up * yaw_rate * (260.0 + horiz_speed * 14.0))

	# Optional Forza-style STM (Stability Management) — OFF by default for pure drifting!
	stm_active = false
	if stm_enabled and forward_speed > 8.0 and absf(drift_angle_deg) > 12.0:
		stm_active = true
		var corr_yaw := -signf(drift_angle_deg) * clampf((absf(drift_angle_deg) - 12.0) * 165.0, 0.0, 4200.0)
		apply_torque(up * corr_yaw)

	is_drifting = (speed_kmh > 22.0 and absf(drift_angle_deg) > 10.5 and (any_rear_drift_slip or absf(drift_angle_deg) > 16.0))

	# Brake caliper heat glow tracking
	var target_heat := clampf(brake * (speed_kmh / 120.0), 0.0, 1.0)
	_brake_heat = lerpf(_brake_heat, target_heat, delta * (2.5 if target_heat > _brake_heat else 0.45))

	_update_visuals_and_vfx(delta, brake)


func _pacejka(slip: float, b: float, c: float, e: float) -> float:
	var bx := b * slip
	return sin(c * atan(bx - e * (bx - atan(bx))))


func _trigger_exhaust_pop(intensity: float) -> void:
	_pop_cooldown = 0.28
	_flame_timer = 0.11 + 0.06 * intensity
	exhaust_pop_triggered.emit(intensity)


func _update_visuals_and_vfx(delta: float, brake: float) -> void:
	# 1. Animate 4 wheels (suspension travel, steering lock, camber stance, & real tire spin!)
	for i in range(4):
		var pivot := wheel_pivots[i]
		var spinner := wheel_spinners[i]
		var is_front := (i < 2)
		var is_left := (i == 0 or i == 2)
		var travel_y := -(SUSP_REST_LEN - wheel_comp[i])
		pivot.position = WHEEL_MOUNTS[i] + Vector3(0.0, travel_y, 0.0)

		var w_steer := steer_visual_rad if is_front else 0.0
		# Subtle JDM drift negative camber (-3.2 deg front, -1.8 deg rear) for authentic touge stance!
		var camber := deg_to_rad(3.2 if is_front else 1.8) * (-1.0 if is_left else 1.0)
		pivot.rotation = Vector3(0.0, -w_steer, camber)
		# Forward spin around -X (since -Z is forward, rolling forward rotates top of wheel toward -Z => -X rotation!)
		spinner.rotate_x(-wheel_omega[i] * delta)

		# Brake caliper heat glow under hard mountain downhill braking
		if i < caliper_mats.size():
			caliper_mats[i].emission_energy_multiplier = pow(_brake_heat, 1.6) * 2.4

	# 2. Dynamic Optical Taillight & 3rd Brake Light Glow + Grounded Contact Shadow tracking
	var braking_now := (brake > 0.08) or input_handbrake
	if taillight_optical_mat:
		var target_tail := 4.8 if braking_now else 1.85
		taillight_optical_mat.emission_energy_multiplier = lerpf(taillight_optical_mat.emission_energy_multiplier, target_tail, delta * 18.0)
	if brake_light_mat:
		var target_em := 5.8 if braking_now else 0.72
		brake_light_mat.emission_energy_multiplier = lerpf(brake_light_mat.emission_energy_multiplier, target_em, delta * 18.0)
	if is_instance_valid(contact_shadow_mesh):
		var avg_comp := 0.25 * (wheel_comp[0] + wheel_comp[1] + wheel_comp[2] + wheel_comp[3])
		contact_shadow_mesh.position.y = 0.032 + (avg_comp - 0.10) * 0.65

	# 3. Exhaust Backfire Flame Flash
	if _flame_timer > 0.0:
		_flame_timer = maxf(0.0, _flame_timer - delta)
		var fl_scale := 0.75 + randf() * 0.55
		exhaust_flame_mesh.visible = true
		exhaust_flame_mesh.scale = Vector3(fl_scale, fl_scale * 1.15, fl_scale)
		exhaust_flame_light.visible = true
		exhaust_flame_light.light_energy = 7.0 * fl_scale
	else:
		exhaust_flame_mesh.visible = false
		exhaust_flame_light.visible = false

	# 4. Rear Tire Drift Smoke & Persistent Road Skidmark Ribbons
	for idx in range(2):
		var wi := idx + 2 # Rear Left (2) and Rear Right (3)
		var smk := wheel_smoke_level[wi]
		var gp := smoke_emitters[idx]
		gp.emitting = wheel_grounded[wi] and smk > 0.15
		gp.amount_ratio = clampf(smk * 1.25, 0.15, 1.0)

		if _skid_mesh != null:
			var lay_skid := wheel_grounded[wi] and (smk > 0.16 or (input_handbrake and speed_kmh > 14.0))
			if lay_skid:
				var cur_p := wheel_contact_pos[wi] + wheel_contact_nrm[wi] * 0.028
				if _prev_skid_valid[idx]:
					var seg_len := cur_p.distance_to(_prev_skid_pos[idx])
					if seg_len >= 0.42 and seg_len < 6.0:
						var seg_dir := (cur_p - _prev_skid_pos[idx]).normalized()
						var seg_right := seg_dir.cross(wheel_contact_nrm[wi]).normalized() * 0.145
						_add_skid_quad(_prev_skid_pos[idx], cur_p, seg_right, clampf(smk * 0.95 + 0.25, 0.25, 0.92))
						_prev_skid_pos[idx] = cur_p
				else:
					_prev_skid_pos[idx] = cur_p
					_prev_skid_valid[idx] = true
			else:
				_prev_skid_valid[idx] = false


func _add_skid_quad(p0: Vector3, p1: Vector3, half_r: Vector3, alpha: float) -> void:
	_skid_quads.append({"p0": p0, "p1": p1, "hr": half_r, "a": alpha})
	if _skid_quads.size() > MAX_SKID_QUADS:
		_skid_quads.pop_front()
	_rebuild_skid_mesh()


func _rebuild_skid_mesh() -> void:
	_skid_mesh.clear_surfaces()
	if _skid_quads.is_empty():
		return
	_skid_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := _skid_quads.size()
	for i in range(total):
		var q := _skid_quads[i]
		var p0: Vector3 = q["p0"]
		var p1: Vector3 = q["p1"]
		var hr: Vector3 = q["hr"]
		# Smoothly fade oldest skidmarks so ring buffer wrap is invisible
		var age_fade := clampf(float(i) / 36.0, 0.0, 1.0)
		var col := Color(0.06, 0.06, 0.07, float(q["a"]) * age_fade)
		var a := p0 - hr
		var b := p1 - hr
		var c := p1 + hr
		var d := p0 + hr
		_skid_mesh.surface_set_color(col); _skid_mesh.surface_set_uv(Vector2(0, 0)); _skid_mesh.surface_add_vertex(a)
		_skid_mesh.surface_set_color(col); _skid_mesh.surface_set_uv(Vector2(0, 1)); _skid_mesh.surface_add_vertex(b)
		_skid_mesh.surface_set_color(col); _skid_mesh.surface_set_uv(Vector2(1, 1)); _skid_mesh.surface_add_vertex(c)
		_skid_mesh.surface_set_color(col); _skid_mesh.surface_set_uv(Vector2(0, 0)); _skid_mesh.surface_add_vertex(a)
		_skid_mesh.surface_set_color(col); _skid_mesh.surface_set_uv(Vector2(1, 1)); _skid_mesh.surface_add_vertex(c)
		_skid_mesh.surface_set_color(col); _skid_mesh.surface_set_uv(Vector2(1, 0)); _skid_mesh.surface_add_vertex(d)
	_skid_mesh.surface_end()


func get_gear_label() -> String:
	if current_gear == 0:
		return "R"
	if current_gear == 1:
		return "N"
	return str(current_gear - 1)
