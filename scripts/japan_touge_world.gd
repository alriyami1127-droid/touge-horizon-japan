class_name JapanTougeWorld
extends Node3D

## Photorealistic Hakone / Mount Fuji Mountain Touge World (Godot 4.8 AgX HDR / Xogot)
## - Godot 4.8 AgX Filmic HDR Tonemapper + Volumetric-feel Aerial Perspective + Crisp 4096 Soft Shadows
## - Gritty Forza Japan 6 Touge Asphalt with yellow chevrons, weathered red speed bars & rubber drift marks
## - Corrugated Galvanized Steel W-Beam Guardrails (PBR normal-mapped) + Real Diamond Chain-Link Wire Fence
## - Authentic Japanese concrete utility poles + diagonal catenary overhead powerlines + streetlamps
## - High-resolution eroded snow-capped Mount Fuji + Lake Ashi + forested mountain ranges & snowy distant Alps
## - Textured Hakone mountain terrain + exact elevation-snapped botanical alpha-card forests (Cedar, Zelkova,
##   Sakura, Autumn Maple), 1,400+ wild roadside mountain grass tufts, volcanic boulders, viaduct & Torii gate!

enum TimeOfDay { AFTERNOON = 0, SUNSET = 1, MIDNIGHT = 2 }

var track: TrackData
var current_tod: int = TimeOfDay.AFTERNOON

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_mat: ShaderMaterial
var road_mat: ShaderMaterial
var fuji_mat: ShaderMaterial
var alps_mat: ShaderMaterial
var lake_mat: ShaderMaterial
var street_lamps: Array[OmniLight3D] = []
var sakura_particles: GPUParticles3D


func build_world(track_data: TrackData) -> void:
	track = track_data
	_setup_lighting_and_sky()
	_build_touge_road_and_collision()
	_build_guardrails_and_fencing()
	_build_utility_poles_and_powerlines()
	_build_chevron_signs_and_torii()
	_build_hakone_terrain()
	_build_mt_fuji_and_distant_mountains()
	_build_lake_ashi_and_viaduct()
	_build_japanese_forests_and_grass()
	_build_drifting_sakura_petals()
	set_time_of_day(TimeOfDay.AFTERNOON)


func _setup_lighting_and_sky() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_max_distance = 240.0
	sun_light.directional_shadow_blend_splits = true
	sun_light.directional_shadow_split_1 = 0.08
	sun_light.directional_shadow_split_2 = 0.22
	sun_light.directional_shadow_split_3 = 0.52
	sun_light.shadow_bias = 0.035
	sun_light.shadow_normal_bias = 1.15
	sun_light.shadow_opacity = 0.88
	add_child(sun_light)

	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/japan_sky.gdshader")

	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.66, 0.70, 0.76)
	env.ambient_light_sky_contribution = 0.58
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Godot 4.8 AgX Filmic HDR Tonemapper for natural photorealistic contrast & vivid car clearcoat highlights!
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.08
	env.tonemap_white = 8.0
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.35
	env.glow_strength = 0.75
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00044
	env.fog_aerial_perspective = 0.88
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)


func set_time_of_day(tod: int) -> void:
	current_tod = tod
	var env := world_env.environment
	match tod:
		TimeOfDay.AFTERNOON:
			# Photographic Forza Horizon 6 Japan Afternoon (exact match to 028.jpg!)
			sun_light.rotation_degrees = Vector3(-36.0, -134.0, 0.0)
			sun_light.light_color = Color(1.0, 0.96, 0.89)
			sun_light.light_energy = 2.35
			env.tonemap_exposure = 1.08
			env.fog_light_color = Color(0.68, 0.79, 0.92)
			env.fog_density = 0.00042
			env.fog_aerial_perspective = 0.88
			env.ambient_light_color = Color(0.64, 0.69, 0.75)
			env.ambient_light_energy = 0.85
			sky_mat.set_shader_parameter("sky_zenith_color", Color(0.09, 0.30, 0.72))
			sky_mat.set_shader_parameter("sky_horizon_color", Color(0.68, 0.81, 0.94))
			sky_mat.set_shader_parameter("ground_horizon_color", Color(0.42, 0.52, 0.64))
			sky_mat.set_shader_parameter("sun_tint", Color(1.0, 0.96, 0.86))
			sky_mat.set_shader_parameter("cloud_lit_color", Color(1.0, 0.99, 0.97))
			sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.50, 0.60, 0.74))
			sky_mat.set_shader_parameter("cloud_coverage", 0.58)
			sky_mat.set_shader_parameter("night_stars", 0.0)
			if fuji_mat:
				fuji_mat.set_shader_parameter("haze_color", Color(0.68, 0.80, 0.94))
				fuji_mat.set_shader_parameter("haze_strength", 0.56)
			if alps_mat:
				alps_mat.set_shader_parameter("haze_color", Color(0.68, 0.80, 0.94))
			if road_mat:
				road_mat.set_shader_parameter("wetness", 0.06)
		TimeOfDay.SUNSET:
			sun_light.rotation_degrees = Vector3(-12.0, -118.0, 0.0)
			sun_light.light_color = Color(1.0, 0.60, 0.32)
			sun_light.light_energy = 2.15
			env.tonemap_exposure = 1.15
			env.fog_light_color = Color(0.92, 0.58, 0.44)
			env.fog_density = 0.00062
			env.fog_aerial_perspective = 0.82
			env.ambient_light_color = Color(0.68, 0.54, 0.52)
			env.ambient_light_energy = 0.78
			sky_mat.set_shader_parameter("sky_zenith_color", Color(0.14, 0.20, 0.44))
			sky_mat.set_shader_parameter("sky_horizon_color", Color(0.98, 0.54, 0.32))
			sky_mat.set_shader_parameter("ground_horizon_color", Color(0.55, 0.35, 0.34))
			sky_mat.set_shader_parameter("sun_tint", Color(1.0, 0.68, 0.32))
			sky_mat.set_shader_parameter("cloud_lit_color", Color(1.0, 0.70, 0.44))
			sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.35, 0.24, 0.36))
			sky_mat.set_shader_parameter("cloud_coverage", 0.60)
			sky_mat.set_shader_parameter("night_stars", 0.14)
			if fuji_mat:
				fuji_mat.set_shader_parameter("haze_color", Color(0.88, 0.56, 0.46))
				fuji_mat.set_shader_parameter("haze_strength", 0.54)
			if alps_mat:
				alps_mat.set_shader_parameter("haze_color", Color(0.88, 0.56, 0.46))
			if road_mat:
				road_mat.set_shader_parameter("wetness", 0.22)
		TimeOfDay.MIDNIGHT:
			sun_light.rotation_degrees = Vector3(-38.0, -145.0, 0.0)
			sun_light.light_color = Color(0.54, 0.70, 1.0)
			sun_light.light_energy = 0.42
			env.tonemap_exposure = 1.28
			env.fog_light_color = Color(0.05, 0.09, 0.17)
			env.fog_density = 0.00135
			env.fog_aerial_perspective = 0.65
			env.ambient_light_color = Color(0.16, 0.22, 0.36)
			env.ambient_light_energy = 0.58
			sky_mat.set_shader_parameter("sky_zenith_color", Color(0.015, 0.03, 0.08))
			sky_mat.set_shader_parameter("sky_horizon_color", Color(0.06, 0.11, 0.21))
			sky_mat.set_shader_parameter("ground_horizon_color", Color(0.03, 0.05, 0.09))
			sky_mat.set_shader_parameter("sun_tint", Color(0.68, 0.80, 1.0))
			sky_mat.set_shader_parameter("cloud_lit_color", Color(0.12, 0.17, 0.28))
			sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.03, 0.05, 0.09))
			sky_mat.set_shader_parameter("cloud_coverage", 0.34)
			sky_mat.set_shader_parameter("night_stars", 1.0)
			if fuji_mat:
				fuji_mat.set_shader_parameter("haze_color", Color(0.06, 0.11, 0.21))
				fuji_mat.set_shader_parameter("haze_strength", 0.62)
			if alps_mat:
				alps_mat.set_shader_parameter("haze_color", Color(0.06, 0.11, 0.21))
			if road_mat:
				road_mat.set_shader_parameter("wetness", 0.55)

	var lamps_on := (tod != TimeOfDay.AFTERNOON)
	for lamp in street_lamps:
		if is_instance_valid(lamp):
			lamp.visible = lamps_on


func get_time_of_day_name() -> String:
	match current_tod:
		TimeOfDay.AFTERNOON:
			return "HAKONE DAY"
		TimeOfDay.SUNSET:
			return "FUJI SUNSET"
		_:
			return "TOUGE NIGHT"


func _build_touge_road_and_collision() -> void:
	var n := track.get_sample_count()
	var hw := TrackData.ROAD_HALF_WIDTH

	road_mat = ShaderMaterial.new()
	road_mat.shader = load("res://shaders/touge_road.gdshader")
	road_mat.set_shader_parameter("asphalt_albedo", load("res://assets/textures/asphalt_albedo.png"))
	road_mat.set_shader_parameter("asphalt_normal", load("res://assets/textures/asphalt_normal.png"))
	road_mat.set_shader_parameter("asphalt_roughness", load("res://assets/textures/asphalt_roughness.png"))
	road_mat.set_shader_parameter("road_width", TrackData.ROAD_WIDTH)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_verge := SurfaceTool.new()
	st_verge.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_faces := PackedVector3Array()
	var cross_u: Array[float] = [0.0, 0.07, 0.25, 0.5, 0.75, 0.93, 1.0]
	var nu := cross_u.size()

	var rings: Array[Array] = []
	var ring_colors: Array[Color] = []
	var ring_dist: Array[float] = []

	for i in range(n + 1):
		var idx := i % n
		var p := track.points[idx]
		var r := track.rights[idx]
		var u_vec := track.ups[idx]
		var dist := track.distances[idx] if i < n else track.total_length
		var curv := track.curvatures[idx]
		var curv_ahead := track.curvatures[(idx + 12) % n]

		var curve_intensity := clampf(absf(curv) * 68.0, 0.0, 1.0)
		var approach_intensity := clampf(maxf(absf(curv), absf(curv_ahead)) * 75.0, 0.0, 1.0)
		if idx < 42 or idx > n - 12:
			curve_intensity = maxf(curve_intensity, 0.88)
			approach_intensity = maxf(approach_intensity, 0.90)

		var is_left := 1.0 if curv < -0.002 else 0.0
		if idx < 42 or idx > n - 12:
			is_left = 0.0

		ring_colors.append(Color(curve_intensity, is_left, approach_intensity, 1.0))
		ring_dist.append(dist)

		var ring_pts := []
		for u: float in cross_u:
			var lat := (u - 0.5) * 2.0 * hw
			var crown := (1.0 - pow((u - 0.5) * 2.0, 2.0)) * 0.04
			ring_pts.append(p + r * lat + u_vec * crown)
		rings.append(ring_pts)

	for i in range(n):
		var r0 := rings[i]
		var r1 := rings[i + 1]
		var c0 := ring_colors[i]
		var c1 := ring_colors[i + 1]
		var d0 := ring_dist[i]
		var d1 := ring_dist[i + 1]
		var up0 := track.ups[i % n]
		var up1 := track.ups[(i + 1) % n]

		for j in range(nu - 1):
			var u0 := cross_u[j]
			var u1 := cross_u[j + 1]
			var v00: Vector3 = r0[j]
			var v10: Vector3 = r0[j + 1]
			var v01: Vector3 = r1[j]
			var v11: Vector3 = r1[j + 1]

			st.set_normal(up0); st.set_color(c0); st.set_uv(Vector2(u0, d0)); st.add_vertex(v00)
			st.set_normal(up1); st.set_color(c1); st.set_uv(Vector2(u0, d1)); st.add_vertex(v01)
			st.set_normal(up1); st.set_color(c1); st.set_uv(Vector2(u1, d1)); st.add_vertex(v11)

			st.set_normal(up0); st.set_color(c0); st.set_uv(Vector2(u0, d0)); st.add_vertex(v00)
			st.set_normal(up1); st.set_color(c1); st.set_uv(Vector2(u1, d1)); st.add_vertex(v11)
			st.set_normal(up0); st.set_color(c0); st.set_uv(Vector2(u1, d0)); st.add_vertex(v10)

		var idx0 := i % n
		var idx1 := (i + 1) % n
		var cl0 := track.points[idx0] - track.rights[idx0] * (hw + 1.4)
		var cr0 := track.points[idx0] + track.rights[idx0] * (hw + 1.4)
		var cl1 := track.points[idx1] - track.rights[idx1] * (hw + 1.4)
		var cr1 := track.points[idx1] + track.rights[idx1] * (hw + 1.4)
		col_faces.append_array([cl0, cl1, cr1, cl0, cr1, cr0])

		# Concrete gutter lip + earthy gravel/grass shoulder skirting seamlessly into mountain slope
		for side: float in [-1.0, 1.0]:
			var e0 := track.points[idx0] + track.rights[idx0] * (side * hw)
			var e1 := track.points[idx1] + track.rights[idx1] * (side * hw)
			var s0 := track.points[idx0] + track.rights[idx0] * (side * (hw + 1.55)) - track.ups[idx0] * 0.12
			var s1 := track.points[idx1] + track.rights[idx1] * (side * (hw + 1.55)) - track.ups[idx1] * 0.12
			var b0 := track.points[idx0] + track.rights[idx0] * (side * (hw + 6.5)) - Vector3.UP * 5.0
			var b1 := track.points[idx1] + track.rights[idx1] * (side * (hw + 6.5)) - Vector3.UP * 5.0

			var col_curb := Color(0.24, 0.25, 0.24)
			var col_grass := Color(0.18, 0.25, 0.12)
			if side > 0.0:
				_add_quad_st(st_verge, e0, e1, s1, s0, col_curb)
				_add_quad_st(st_verge, s0, s1, b1, b0, col_grass)
			else:
				_add_quad_st(st_verge, s0, s1, e1, e0, col_curb)
				_add_quad_st(st_verge, b0, b1, s1, s0, col_grass)

	st.generate_tangents()
	var road_inst := MeshInstance3D.new()
	road_inst.name = "TougeRoadMesh"
	road_inst.mesh = st.commit()
	road_inst.material_override = road_mat
	road_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road_inst)

	st_verge.generate_normals()
	var verge_mat := StandardMaterial3D.new()
	verge_mat.vertex_color_use_as_albedo = true
	verge_mat.roughness = 0.94
	verge_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var verge_inst := MeshInstance3D.new()
	verge_inst.name = "RoadEmbankments"
	verge_inst.mesh = st_verge.commit()
	verge_inst.material_override = verge_mat
	add_child(verge_inst)

	var road_body := StaticBody3D.new()
	road_body.name = "RoadCollider"
	road_body.collision_layer = 1
	road_body.collision_mask = 0
	var road_shape := ConcavePolygonShape3D.new()
	road_shape.backface_collision = true
	road_shape.set_faces(col_faces)
	var road_cs := CollisionShape3D.new()
	road_cs.shape = road_shape
	road_body.add_child(road_cs)
	add_child(road_body)


func _add_quad_st(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	st.set_color(col); st.add_vertex(a)
	st.set_color(col); st.add_vertex(b)
	st.set_color(col); st.add_vertex(c)
	st.set_color(col); st.add_vertex(a)
	st.set_color(col); st.add_vertex(c)
	st.set_color(col); st.add_vertex(d)


func _add_uv_quad_st(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2) -> void:
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvb); st.add_vertex(b)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uvd); st.add_vertex(d)


func _build_guardrails_and_fencing() -> void:
	## Corrugated galvanized steel W-beam guardrails (normal-mapped!), circular orange delineator reflectors,
	## and REAL alpha-cutout diamond chain-link safety wire mesh behind the left cliff guardrail (exact 028.jpg!)
	var n := track.get_sample_count()
	var rail_offset := TrackData.ROAD_HALF_WIDTH + 0.68

	var st_rail := SurfaceTool.new()
	st_rail.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_posts := SurfaceTool.new()
	st_posts.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_fence_frame := SurfaceTool.new()
	st_fence_frame.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_chainlink := SurfaceTool.new()
	st_chainlink.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_refl := SurfaceTool.new()
	st_refl.begin(Mesh.PRIMITIVE_TRIANGLES)

	var wall_faces := PackedVector3Array()
	var h_bot := 0.42
	var h_top := 0.80

	for i in range(n):
		var i0 := i
		var i1 := (i + 1) % n
		var p0 := track.points[i0]
		var p1 := track.points[i1]
		var r0 := track.rights[i0]
		var r1 := track.rights[i1]
		var u0 := track.ups[i0]
		var u1 := track.ups[i1]
		var d0 := track.distances[i0]
		var d1 := track.distances[i1] if i + 1 < n else track.total_length

		for side: float in [-1.0, 1.0]:
			var base0 := p0 + r0 * (side * rail_offset)
			var base1 := p1 + r1 * (side * rail_offset)
			var inward0 := -r0 * side
			var inward1 := -r1 * side

			# Corrugated W-beam UV-mapped face + top return flange
			var f_b0 := base0 + u0 * h_bot + inward0 * 0.08
			var f_t0 := base0 + u0 * h_top + inward0 * 0.08
			var f_b1 := base1 + u1 * h_bot + inward1 * 0.08
			var f_t1 := base1 + u1 * h_top + inward1 * 0.08
			var b_t0 := base0 + u0 * h_top - inward0 * 0.07
			var b_t1 := base1 + u1 * h_top - inward1 * 0.07

			var u_d0 := d0 * 0.25
			var u_d1 := d1 * 0.25
			if side > 0.0:
				_add_uv_quad_st(st_rail, f_b0, f_t0, f_t1, f_b1,
					Vector2(u_d0, 1.0), Vector2(u_d0, 0.0), Vector2(u_d1, 0.0), Vector2(u_d1, 1.0))
				_add_uv_quad_st(st_rail, f_t0, b_t0, b_t1, f_t1,
					Vector2(u_d0, 0.0), Vector2(u_d0, 0.25), Vector2(u_d1, 0.25), Vector2(u_d1, 0.0))
			else:
				_add_uv_quad_st(st_rail, f_b0, f_b1, f_t1, f_t0,
					Vector2(u_d0, 1.0), Vector2(u_d1, 1.0), Vector2(u_d1, 0.0), Vector2(u_d0, 0.0))
				_add_uv_quad_st(st_rail, f_t0, f_t1, b_t1, b_t0,
					Vector2(u_d0, 0.0), Vector2(u_d1, 0.0), Vector2(u_d1, 0.25), Vector2(u_d0, 0.25))

			# Impenetrable smooth collision barrier (layer 2)
			var w_b0 := base0 + inward0 * 0.12 - u0 * 0.3
			var w_t0 := base0 + inward0 * 0.12 + u0 * 2.1
			var w_b1 := base1 + inward1 * 0.12 - u1 * 0.3
			var w_t1 := base1 + inward1 * 0.12 + u1 * 2.1
			if side > 0.0:
				wall_faces.append_array([w_b0, w_t0, w_t1, w_b0, w_t1, w_b1])
			else:
				wall_faces.append_array([w_b0, w_b1, w_t1, w_b0, w_t1, w_t0])

			# Steel I-beam support posts every ~8m + orange circular Japanese reflectors
			if i % 2 == 0:
				var post_c := base0 - inward0 * 0.06
				var pw := 0.055
				var tang0 := track.tangents[i0]
				_add_quad_st(st_posts, post_c - tang0 * pw - u0 * 0.3, post_c + tang0 * pw - u0 * 0.3,
					post_c + tang0 * pw + u0 * 0.85, post_c - tang0 * pw + u0 * 0.85, Color(0.36, 0.38, 0.41))
				if i % 4 == 0:
					var rc := base0 + u0 * 0.94 + inward0 * 0.02
					var rs := 0.072
					_add_quad_st(st_refl, rc - tang0 * rs - u0 * rs, rc + tang0 * rs - u0 * rs,
						rc + tang0 * rs + u0 * rs, rc - tang0 * rs + u0 * rs, Color(1.0, 0.44, 0.04))

		# REAL SEMI-TRANSPARENT DIAMOND CHAIN-LINK FENCE behind left cliff guardrail (signature 028.jpg detail!)
		var f0 := p0 - r0 * (rail_offset + 0.48)
		var f1 := p1 - r1 * (rail_offset + 0.48)
		var f_uv0 := d0 * 0.85
		var f_uv1 := d1 * 0.85
		_add_uv_quad_st(st_chainlink, f0 + u0 * 0.15, f1 + u1 * 0.15, f1 + u1 * 2.05, f0 + u0 * 2.05,
			Vector2(f_uv0, 1.8), Vector2(f_uv1, 1.8), Vector2(f_uv1, 0.0), Vector2(f_uv0, 0.0))

		# Fence horizontal rail bars & posts
		for fh: float in [2.05, 1.12]:
			_add_quad_st(st_fence_frame, f0 + u0 * (fh - 0.022), f1 + u1 * (fh - 0.022),
				f1 + u1 * (fh + 0.022), f0 + u0 * (fh + 0.022), Color(0.24, 0.28, 0.25))
		if i % 2 == 0:
			var fp_t := track.tangents[i0] * 0.038
			_add_quad_st(st_fence_frame, f0 - fp_t, f0 + fp_t, f0 + fp_t + u0 * 2.12, f0 - fp_t + u0 * 2.12, Color(0.26, 0.30, 0.27))

	st_rail.generate_normals()
	st_rail.generate_tangents()
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_texture = load("res://assets/textures/guardrail_albedo.png")
	rail_mat.normal_enabled = true
	rail_mat.normal_texture = load("res://assets/textures/guardrail_normal.png")
	rail_mat.normal_scale = 1.4
	rail_mat.metallic = 0.72
	rail_mat.roughness = 0.36
	rail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rail_inst := MeshInstance3D.new()
	rail_inst.name = "Guardrails"
	rail_inst.mesh = st_rail.commit()
	rail_inst.material_override = rail_mat
	add_child(rail_inst)

	st_posts.generate_normals()
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.38, 0.41, 0.44)
	post_mat.metallic = 0.65
	post_mat.roughness = 0.48
	post_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var post_inst := MeshInstance3D.new()
	post_inst.name = "GuardrailPosts"
	post_inst.mesh = st_posts.commit()
	post_inst.material_override = post_mat
	add_child(post_inst)

	st_fence_frame.generate_normals()
	var fframe_mat := StandardMaterial3D.new()
	fframe_mat.albedo_color = Color(0.22, 0.26, 0.23)
	fframe_mat.metallic = 0.48
	fframe_mat.roughness = 0.52
	fframe_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fframe_inst := MeshInstance3D.new()
	fframe_inst.name = "CliffFenceFrame"
	fframe_inst.mesh = st_fence_frame.commit()
	fframe_inst.material_override = fframe_mat
	add_child(fframe_inst)

	st_chainlink.generate_normals()
	var cl_mat := StandardMaterial3D.new()
	cl_mat.albedo_texture = load("res://assets/textures/chainlink_fence.png")
	cl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	cl_mat.alpha_scissor_threshold = 0.35
	cl_mat.metallic = 0.55
	cl_mat.roughness = 0.45
	cl_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cl_inst := MeshInstance3D.new()
	cl_inst.name = "ChainLinkSafetyFence"
	cl_inst.mesh = st_chainlink.commit()
	cl_inst.material_override = cl_mat
	cl_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cl_inst)

	st_refl.generate_normals()
	var refl_mat := StandardMaterial3D.new()
	refl_mat.albedo_color = Color(1.0, 0.45, 0.05)
	refl_mat.emission_enabled = true
	refl_mat.emission = Color(1.0, 0.42, 0.03)
	refl_mat.emission_energy_multiplier = 1.65
	refl_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var refl_inst := MeshInstance3D.new()
	refl_inst.name = "GuardrailReflectors"
	refl_inst.mesh = st_refl.commit()
	refl_inst.material_override = refl_mat
	add_child(refl_inst)

	var wall_body := StaticBody3D.new()
	wall_body.name = "GuardrailCollider"
	wall_body.collision_layer = 2
	wall_body.collision_mask = 0
	var wall_shape := ConcavePolygonShape3D.new()
	wall_shape.backface_collision = true
	wall_shape.set_faces(wall_faces)
	var wall_cs := CollisionShape3D.new()
	wall_cs.shape = wall_shape
	wall_body.add_child(wall_cs)
	add_child(wall_body)


func _build_utility_poles_and_powerlines() -> void:
	var pole_scene: PackedScene = load("res://assets/models/utility_pole.glb")
	var poles_root := Node3D.new()
	poles_root.name = "JapaneseUtilityPoles"
	add_child(poles_root)

	var n := track.get_sample_count()
	var pole_step := 14
	var pole_anchors: Array[Array] = []

	var idx_list: Array[int] = []
	for i in range(0, n, pole_step):
		idx_list.append(i)

	for pi in range(idx_list.size()):
		var idx := idx_list[pi]
		var p := track.points[idx]
		var r := track.rights[idx]
		var tang := track.tangents[idx]
		var side := -1.0 if (pi == 0 or (pi % 4 == 0)) else 1.0
		var pos := p + r * (side * (TrackData.ROAD_HALF_WIDTH + 2.35)) - Vector3.UP * 0.4

		var pole := pole_scene.instantiate()
		pole.position = pos
		pole.rotation.y = atan2(tang.x, tang.z)
		poles_root.add_child(pole)

		var arm_dir := Vector3(cos(pole.rotation.y), 0.0, -sin(pole.rotation.y))
		var top_c := pos + Vector3.UP * 9.85
		pole_anchors.append([top_c - arm_dir * 0.90, top_c, top_c + arm_dir * 0.90])

		if pi % 2 == 0:
			var lamp := OmniLight3D.new()
			lamp.position = pos + Vector3.UP * 7.8 - r * (side * 2.4)
			lamp.light_color = Color(1.0, 0.72, 0.36)
			lamp.light_energy = 14.0
			lamp.omni_range = 28.0
			lamp.omni_attenuation = 1.6
			lamp.shadow_enabled = false
			lamp.visible = false
			poles_root.add_child(lamp)
			street_lamps.append(lamp)

	var st_wire := SurfaceTool.new()
	st_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wire_r := 0.030
	var wire_segs := 10
	var num_poles := pole_anchors.size()

	for pi in range(num_poles):
		var a_list := pole_anchors[pi]
		var b_list := pole_anchors[(pi + 1) % num_poles]
		for w in range(3):
			var p_start: Vector3 = a_list[w]
			var p_end: Vector3 = b_list[w]
			var span := p_start.distance_to(p_end)
			var sag := clampf(span * 0.030, 0.55, 2.2)
			var side_v := (p_end - p_start).cross(Vector3.UP).normalized() * wire_r
			var up_v := Vector3.UP * wire_r

			for s in range(wire_segs):
				var t0 := float(s) / float(wire_segs)
				var t1 := float(s + 1) / float(wire_segs)
				var q0 := p_start.lerp(p_end, t0) - Vector3.UP * (4.0 * sag * t0 * (1.0 - t0))
				var q1 := p_start.lerp(p_end, t1) - Vector3.UP * (4.0 * sag * t1 * (1.0 - t1))
				_add_quad_st(st_wire, q0 - side_v, q1 - side_v, q1 + side_v, q0 + side_v, Color(0.05, 0.05, 0.06))
				_add_quad_st(st_wire, q0 - up_v, q1 - up_v, q1 + up_v, q0 + up_v, Color(0.05, 0.05, 0.06))

	st_wire.generate_normals()
	var wire_mat := StandardMaterial3D.new()
	wire_mat.albedo_color = Color(0.04, 0.04, 0.05)
	wire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wire_mat.roughness = 0.7
	var wire_inst := MeshInstance3D.new()
	wire_inst.name = "OverheadPowerlines"
	wire_inst.mesh = st_wire.commit()
	wire_inst.material_override = wire_mat
	add_child(wire_inst)


func _build_chevron_signs_and_torii() -> void:
	var chev_scene: PackedScene = load("res://assets/models/chevron_sign.glb")
	var signs_root := Node3D.new()
	signs_root.name = "TougeSignsAndLandmarks"
	add_child(signs_root)

	var n := track.get_sample_count()
	for i in range(4, n, 6):
		var c := track.curvatures[i]
		var strong_curve := absf(c) > 0.0055 or (i >= 5 and i <= 34 and i % 6 == 4)
		if not strong_curve:
			continue
		var p := track.points[i]
		var r := track.rights[i]
		var tang := track.tangents[i]
		var outside_side := -1.0 if c >= 0.0 else 1.0
		var pos := p + r * (outside_side * (TrackData.ROAD_HALF_WIDTH + 1.45)) - Vector3.UP * 0.15

		var sign_node := chev_scene.instantiate()
		sign_node.position = pos
		var face_dir := (-tang - r * (outside_side * 0.35)).normalized()
		sign_node.rotation.y = atan2(face_dir.x, face_dir.z)
		if c < 0.0:
			sign_node.scale.x = -1.0
		signs_root.add_child(sign_node)

	var torii_scene: PackedScene = load("res://assets/models/torii_gate.glb")
	var torii_idx := int(n * 0.68)
	var tp := track.points[torii_idx]
	var tr := track.rights[torii_idx]
	var torii := torii_scene.instantiate()
	torii.position = tp - tr * (TrackData.ROAD_HALF_WIDTH + 8.5) - Vector3.UP * 0.4
	torii.rotation.y = atan2(tr.x, tr.z)
	torii.scale = Vector3(1.55, 1.55, 1.55)
	signs_root.add_child(torii)


func _sample_terrain_y(wx: float, wz: float) -> float:
	## Deterministic Hakone terrain heightfield used by BOTH the terrain mesh AND every tree/grass/boulder
	## so ZERO foliage or rocks ever float or clip!
	var road_pts := track.points
	var road_rights := track.rights
	var n_road := road_pts.size()

	var best_d2 := INF
	var best_i := 0
	for ri in range(0, n_road, 2):
		var rp := road_pts[ri]
		var dx := wx - rp.x
		var dz := wz - rp.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_i = ri
	for ri: int in [(best_i - 1 + n_road) % n_road, (best_i + 1) % n_road]:
		var rp := road_pts[ri]
		var dx := wx - rp.x
		var dz := wz - rp.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_i = ri

	var dist := sqrt(best_d2)
	var near_p := road_pts[best_i]
	var near_r := road_rights[best_i]
	var signed_lat := (wx - near_p.x) * near_r.x + (wz - near_p.z) * near_r.z

	var noise_h := (
		sin(wx * 0.013 + wz * 0.009) * 18.0
		+ cos(wx * 0.027 - wz * 0.021) * 9.5
		+ sin(wx * 0.055 + wz * 0.048) * 3.8
	)
	var base_h := 24.0 + noise_h

	var lake_dist := Vector2(wx - (-360.0), wz - (-520.0)).length()
	if lake_dist < 560.0:
		var lt := clampf(1.0 - lake_dist / 560.0, 0.0, 1.0)
		base_h = lerpf(base_h, -12.0, lt * lt)

	var ridge_dist := Vector2(wx - 210.0, wz - 65.0).length()
	if ridge_dist < 240.0:
		var rt := clampf(1.0 - ridge_dist / 240.0, 0.0, 1.0)
		base_h += 42.0 * rt * rt

	if wx > 480.0:
		base_h += (wx - 480.0) * 0.24
	if wz > 420.0:
		base_h += (wz - 420.0) * 0.22

	var road_clear := TrackData.ROAD_HALF_WIDTH + 2.4
	var blend_span := 32.0
	if dist <= road_clear:
		return near_p.y - 0.55
	elif dist < road_clear + blend_span:
		var t := (dist - road_clear) / blend_span
		var sm := t * t * (3.0 - 2.0 * t)
		var target_h := base_h
		if signed_lat < 0.0 and near_p.z < 120.0 and near_p.x < 260.0:
			target_h = minf(base_h, near_p.y - 4.0 - t * 24.0)
		return lerpf(near_p.y - 0.55, target_h, sm)
	return base_h


func _build_hakone_terrain() -> void:
	var gx := 124
	var gz := 116
	var x_min := -310.0
	var x_max := 710.0
	var z_min := -360.0
	var z_max := 590.0

	var heights := PackedFloat32Array()
	heights.resize((gx + 1) * (gz + 1))

	for iz in range(gz + 1):
		var wz := lerpf(z_min, z_max, float(iz) / float(gz))
		for ix in range(gx + 1):
			var wx := lerpf(x_min, x_max, float(ix) / float(gx))
			heights[iz * (gx + 1) + ix] = _sample_terrain_y(wx, wz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := gx + 1

	for iz in range(gz):
		var z0 := lerpf(z_min, z_max, float(iz) / float(gz))
		var z1 := lerpf(z_min, z_max, float(iz + 1) / float(gz))
		for ix in range(gx):
			var x0 := lerpf(x_min, x_max, float(ix) / float(gx))
			var x1 := lerpf(x_min, x_max, float(ix + 1) / float(gx))

			var v00 := Vector3(x0, heights[iz * stride + ix], z0)
			var v10 := Vector3(x1, heights[iz * stride + ix + 1], z0)
			var v01 := Vector3(x0, heights[(iz + 1) * stride + ix], z1)
			var v11 := Vector3(x1, heights[(iz + 1) * stride + ix + 1], z1)

			st.set_uv(Vector2(x0 * 0.02, z0 * 0.02)); st.add_vertex(v00)
			st.set_uv(Vector2(x1 * 0.02, z0 * 0.02)); st.add_vertex(v10)
			st.set_uv(Vector2(x1 * 0.02, z1 * 0.02)); st.add_vertex(v11)

			st.set_uv(Vector2(x0 * 0.02, z0 * 0.02)); st.add_vertex(v00)
			st.set_uv(Vector2(x1 * 0.02, z1 * 0.02)); st.add_vertex(v11)
			st.set_uv(Vector2(x0 * 0.02, z1 * 0.02)); st.add_vertex(v01)

	st.generate_normals()
	st.generate_tangents()
	var terrain_mat := ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/japan_terrain.gdshader")
	terrain_mat.set_shader_parameter("forest_albedo", load("res://assets/textures/terrain_forest_albedo.png"))
	terrain_mat.set_shader_parameter("forest_normal", load("res://assets/textures/terrain_forest_normal.png"))
	var terrain_inst := MeshInstance3D.new()
	terrain_inst.name = "HakoneMountainTerrain"
	terrain_inst.mesh = st.commit()
	terrain_inst.material_override = terrain_mat
	add_child(terrain_inst)


func _build_mt_fuji_and_distant_mountains() -> void:
	## 1. High-Resolution Eroded Snow-Capped Mount Fuji (Graceful sweeping Hakone concave stratovolcano!)
	var fuji_root := Node3D.new()
	fuji_root.name = "MountFujiVista"
	add_child(fuji_root)

	fuji_mat = ShaderMaterial.new()
	fuji_mat.shader = load("res://shaders/mt_fuji.gdshader")
	fuji_mat.set_shader_parameter("peak_height", 465.0)

	var st_f := SurfaceTool.new()
	st_f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 44
	var segs := 88
	var base_r := 1240.0
	var crater_r := 112.0
	var peak_h := 465.0

	var grid_v: Array[Array] = []
	for r_i in range(rings + 1):
		var t := float(r_i) / float(rings)
		# Classic wide graceful sweeping concave Mount Fuji silhouette matching 028.jpg!
		var radius := lerpf(base_r, crater_r, pow(t, 0.56))
		var h := peak_h * pow(t, 1.44)
		var ring_pts := []
		for s_i in range(segs + 1):
			var a := (float(s_i) / float(segs)) * TAU
			var ridge := (sin(a * 13.0) * 20.0 + cos(a * 25.0 + 0.8) * 12.0 + sin(a * 41.0 - 0.5) * 6.0) * sin(t * PI)
			var hoei := 48.0 * exp(-pow(wrapf(a - 0.85, -PI, PI) / 0.36, 2.0)) * sin(t * PI)
			var rr := radius + ridge + hoei
			var hh := h + (sin(a * 6.0) * 6.0 + cos(a * 17.0) * 3.5) * t
			ring_pts.append(Vector3(cos(a) * rr, hh, sin(a) * rr))
		grid_v.append(ring_pts)

	for r_i in range(rings):
		for s_i in range(segs):
			var a: Vector3 = grid_v[r_i][s_i]
			var b: Vector3 = grid_v[r_i][s_i + 1]
			var c: Vector3 = grid_v[r_i + 1][s_i + 1]
			var d: Vector3 = grid_v[r_i + 1][s_i]
			st_f.add_vertex(a); st_f.add_vertex(b); st_f.add_vertex(c)
			st_f.add_vertex(a); st_f.add_vertex(c); st_f.add_vertex(d)

	var cap_c := Vector3(0.0, peak_h - 14.0, 0.0)
	for s_i in range(segs):
		st_f.add_vertex(cap_c)
		st_f.add_vertex(grid_v[rings][s_i])
		st_f.add_vertex(grid_v[rings][s_i + 1])

	st_f.generate_normals()
	var fuji_inst := MeshInstance3D.new()
	fuji_inst.name = "MountFuji"
	fuji_inst.mesh = st_f.commit()
	fuji_inst.material_override = fuji_mat
	fuji_inst.position = Vector3(-620.0, -28.0, -1580.0)
	fuji_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fuji_root.add_child(fuji_inst)

	## 2. Three-Layer Atmospheric Hakone Foothills + Distant Snow-Capped Japanese Alps (matches 028.jpg horizon!)
	var st_ring := SurfaceTool.new()
	st_ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Vertex color channels: R = atmospheric haze, G = snowline mask, B = forest(0)->alpine(1)
	var ring_layers := [
		{"dist": 940.0,  "base_y": -30.0, "h_min": 68.0,  "h_max": 148.0, "haze": 0.28, "alpine": 0.15, "seed": 1.3, "snow_h": 999.0},
		{"dist": 1380.0, "base_y": -40.0, "h_min": 115.0, "h_max": 225.0, "haze": 0.52, "alpine": 0.72, "seed": 3.1, "snow_h": 240.0},
		{"dist": 1920.0, "base_y": -55.0, "h_min": 175.0, "h_max": 365.0, "haze": 0.64, "alpine": 0.95, "seed": 4.9, "snow_h": 225.0},
	]
	for layer in ring_layers:
		var m_segs := 144
		var dist_r: float = layer["dist"]
		var by: float = layer["base_y"]
		var hmin: float = layer["h_min"]
		var hmax: float = layer["h_max"]
		var haze_v: float = layer["haze"]
		var alp_v: float = layer["alpine"]
		var sd: float = layer["seed"]
		var snow_h: float = layer["snow_h"]

		for i in range(m_segs):
			var a0 := (float(i) / float(m_segs)) * TAU
			var a1 := (float(i + 1) / float(m_segs)) * TAU
			var h0 := _mountain_profile(a0, sd, hmin, hmax)
			var h1 := _mountain_profile(a1, sd, hmin, hmax)

			var p0_b := Vector3(180.0 + cos(a0) * dist_r, by, 80.0 + sin(a0) * dist_r)
			var p1_b := Vector3(180.0 + cos(a1) * dist_r, by, 80.0 + sin(a1) * dist_r)
			var p0_m := Vector3(180.0 + cos(a0) * (dist_r - 55.0), lerpf(by, h0, 0.58), 80.0 + sin(a0) * (dist_r - 55.0))
			var p1_m := Vector3(180.0 + cos(a1) * (dist_r - 55.0), lerpf(by, h1, 0.58), 80.0 + sin(a1) * (dist_r - 55.0))
			var p0_t := Vector3(180.0 + cos(a0) * (dist_r - 110.0), h0, 80.0 + sin(a0) * (dist_r - 110.0))
			var p1_t := Vector3(180.0 + cos(a1) * (dist_r - 110.0), h1, 80.0 + sin(a1) * (dist_r - 110.0))

			var s0_m := clampf((p0_m.y - snow_h) / 55.0, 0.0, 1.0)
			var s1_m := clampf((p1_m.y - snow_h) / 55.0, 0.0, 1.0)
			var s0_t := clampf((h0 - snow_h) / 52.0, 0.0, 1.0)
			var s1_t := clampf((h1 - snow_h) / 52.0, 0.0, 1.0)

			var c_b := Color(minf(haze_v + 0.14, 0.85), 0.0, alp_v)
			var c_m0 := Color(haze_v, s0_m, alp_v)
			var c_m1 := Color(haze_v, s1_m, alp_v)
			var c_t0 := Color(haze_v, s0_t, alp_v)
			var c_t1 := Color(haze_v, s1_t, alp_v)

			st_ring.set_color(c_b);  st_ring.add_vertex(p0_b)
			st_ring.set_color(c_m0); st_ring.add_vertex(p0_m)
			st_ring.set_color(c_m1); st_ring.add_vertex(p1_m)
			st_ring.set_color(c_b);  st_ring.add_vertex(p0_b)
			st_ring.set_color(c_m1); st_ring.add_vertex(p1_m)
			st_ring.set_color(c_b);  st_ring.add_vertex(p1_b)

			st_ring.set_color(c_m0); st_ring.add_vertex(p0_m)
			st_ring.set_color(c_t0); st_ring.add_vertex(p0_t)
			st_ring.set_color(c_t1); st_ring.add_vertex(p1_t)
			st_ring.set_color(c_m0); st_ring.add_vertex(p0_m)
			st_ring.set_color(c_t1); st_ring.add_vertex(p1_t)
			st_ring.set_color(c_m1); st_ring.add_vertex(p1_m)

	st_ring.generate_normals()
	alps_mat = ShaderMaterial.new()
	alps_mat.shader = load("res://shaders/distant_alps.gdshader")
	var mtn_inst := MeshInstance3D.new()
	mtn_inst.name = "DistantJapaneseAlps"
	mtn_inst.mesh = st_ring.commit()
	mtn_inst.material_override = alps_mat
	mtn_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fuji_root.add_child(mtn_inst)


func _mountain_profile(angle: float, seed: float, hmin: float, hmax: float) -> float:
	# Ridged multifractal alpine mountain silhouette (crisp peaks instead of sine blobs!)
	var r1 := 1.0 - absf(sin(angle * 3.0 + seed))
	var r2 := 1.0 - absf(cos(angle * 7.0 - seed * 1.4))
	var r3 := 1.0 - absf(sin(angle * 15.0 + seed * 2.3))
	var n := clampf(r1 * 0.50 + r2 * 0.32 + r3 * 0.18, 0.0, 1.0)
	var h := lerpf(hmin, hmax, pow(n, 1.15))
	# Boost dramatic snowy Japanese Alps cluster on the far right horizon (northeast) matching 028.jpg!
	var alps_angle := -1.18
	var da_alps := absf(wrapf(angle - alps_angle, -PI, PI))
	if da_alps < 0.36:
		h += (1.0 - smoothstep(0.0, 0.36, da_alps)) * 75.0
	var fuji_angle := atan2(-1580.0 - 80.0, -620.0 - 180.0)
	var da := absf(wrapf(angle - fuji_angle, -PI, PI))
	if da < 0.48:
		var dip := 1.0 - smoothstep(0.0, 0.48, da)
		h *= (1.0 - 0.68 * dip)
	return h


func _build_lake_ashi_and_viaduct() -> void:
	lake_mat = ShaderMaterial.new()
	lake_mat.shader = load("res://shaders/lake_ashi.gdshader")
	var lake_plane := PlaneMesh.new()
	lake_plane.size = Vector2(1850.0, 1650.0)
	lake_plane.subdivide_width = 16
	lake_plane.subdivide_depth = 16
	var lake_inst := MeshInstance3D.new()
	lake_inst.name = "LakeAshi"
	lake_inst.mesh = lake_plane
	lake_inst.material_override = lake_mat
	lake_inst.position = Vector3(-420.0, -5.0, -680.0)
	lake_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake_inst)

	var viaduct_root := Node3D.new()
	viaduct_root.name = "DistantViaductAndVillage"
	add_child(viaduct_root)

	var conc_mat := StandardMaterial3D.new()
	conc_mat.albedo_color = Color(0.76, 0.77, 0.74)
	conc_mat.roughness = 0.85

	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(380.0, 3.2, 13.5)
	var deck := MeshInstance3D.new()
	deck.mesh = deck_mesh
	deck.material_override = conc_mat
	deck.position = Vector3(245.0, 22.0, -355.0)
	deck.rotation.y = -0.24
	viaduct_root.add_child(deck)

	var pier_mesh := BoxMesh.new()
	pier_mesh.size = Vector3(3.6, 40.0, 8.5)
	for p_i in range(-5, 6):
		var pier := MeshInstance3D.new()
		pier.mesh = pier_mesh
		pier.material_override = conc_mat
		var off := Vector3(p_i * 32.0, -20.0, 0.0).rotated(Vector3.UP, -0.24)
		pier.position = deck.position + off
		pier.rotation.y = -0.24
		viaduct_root.add_child(pier)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var house_body_mesh := BoxMesh.new()
	house_body_mesh.size = Vector3(9.5, 4.6, 7.5)
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(11.0, 2.8, 8.6)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.84, 0.81, 0.74)
	wall_mat.roughness = 0.90
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.22, 0.25, 0.31)
	roof_mat.roughness = 0.78

	var village_centers: Array[Vector3] = [Vector3(165.0, 12.0, -310.0), Vector3(295.0, 10.0, -320.0), Vector3(65.0, 11.0, -295.0)]
	for vc: Vector3 in village_centers:
		for h_i in range(6):
			var hpos := vc + Vector3(rng.randf_range(-42.0, 42.0), 0.0, rng.randf_range(-28.0, 28.0))
			var yaw := rng.randf_range(0.0, TAU)
			var h_body := MeshInstance3D.new()
			h_body.mesh = house_body_mesh
			h_body.material_override = wall_mat
			h_body.position = hpos + Vector3(0.0, 2.3, 0.0)
			h_body.rotation.y = yaw
			viaduct_root.add_child(h_body)
			var h_roof := MeshInstance3D.new()
			h_roof.mesh = roof_mesh
			h_roof.material_override = roof_mat
			h_roof.position = hpos + Vector3(0.0, 5.9, 0.0)
			h_roof.rotation.y = yaw
			viaduct_root.add_child(h_roof)


func _make_wind_foliage_mat(tex_path: String, nrm_path: String, tint: Color, backlight: Color, wind_str: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage_wind.gdshader")
	m.set_shader_parameter("albedo_tex", load(tex_path))
	if not nrm_path.is_empty():
		m.set_shader_parameter("normal_tex", load(nrm_path))
		m.set_shader_parameter("use_normal_map", true)
	else:
		m.set_shader_parameter("use_normal_map", false)
	m.set_shader_parameter("tint_color", tint)
	m.set_shader_parameter("backlight_color", backlight)
	m.set_shader_parameter("wind_strength", wind_str)
	return m


func _build_japanese_forests_and_grass() -> void:
	## Instanced AAA Botanical Alpha-Card Forests (Cedar, Zelkova, Sakura, Autumn Maple),
	## 1,400+ Wild Roadside Mountain Grass Tufts, and Volcanic Basalt Boulders —
	## ALL snapped precisely to _sample_terrain_y(x, z) so ZERO items ever float!
	var forests_root := Node3D.new()
	forests_root.name = "JapaneseForestsAndGrass"
	add_child(forests_root)

	var cedar_parts := _extract_mesh_materials(load("res://assets/models/tree_cedar.glb"))
	var dec_parts := _extract_mesh_materials(load("res://assets/models/tree_deciduous.glb"))
	var sakura_parts := _extract_mesh_materials(load("res://assets/models/tree_sakura.glb"))
	var maple_parts := _extract_mesh_materials(load("res://assets/models/tree_maple.glb"))
	var grass_parts := _extract_mesh_materials(load("res://assets/models/grass_cluster.glb"))
	var rock_parts := _extract_mesh_materials(load("res://assets/models/rock_boulder.glb"))

	var cedar_xforms: Array[Transform3D] = []
	var dec_xforms: Array[Transform3D] = []
	var sakura_xforms: Array[Transform3D] = []
	var maple_xforms: Array[Transform3D] = []
	var grass_xforms: Array[Transform3D] = []
	var rock_xforms: Array[Transform3D] = []

	var rng := RandomNumberGenerator.new()
	rng.seed = 8686
	var n := track.get_sample_count()

	# Iconic Hero Lacy Japanese Hardwood Tree framing the sky beside the sweeping bend (exact 028.jpg signature!)
	var hero_p := track.points[18] - track.rights[18] * (TrackData.ROAD_HALF_WIDTH + 6.5)
	hero_p.y = _sample_terrain_y(hero_p.x, hero_p.z) - 0.35
	dec_xforms.append(Transform3D(Basis.from_euler(Vector3(0.0, 0.7, 0.0)).scaled(Vector3(1.55, 1.75, 1.55)), hero_p))

	for i in range(0, n, 2):
		var p := track.points[i]
		var r := track.rights[i]
		var frac := float(i) / float(n)

		# 1. Lush Wild Mountain Grass Tufts hugging both asphalt shoulders & embankments (exact 028.jpg right verge!)
		for side: float in [-1.0, 1.0]:
			for g_i in range(3):
				var glat := TrackData.ROAD_HALF_WIDTH + 1.25 + rng.randf_range(0.0, 6.2)
				var gp := p + r * (side * glat) + track.tangents[i] * rng.randf_range(-2.2, 2.2)
				var g_near := track.get_nearest_index(gp)
				var g_np := track.points[g_near]
				if Vector2(gp.x - g_np.x, gp.z - g_np.z).length() < TrackData.ROAD_HALF_WIDTH + 0.95:
					continue
				gp.y = minf(_sample_terrain_y(gp.x, gp.z), g_np.y - 0.08)
				var gsc := rng.randf_range(0.75, 1.55)
				grass_xforms.append(Transform3D(
					Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(gsc, gsc * rng.randf_range(0.8, 1.3), gsc)),
					gp
				))

		# 2. Volcanic Basalt Boulders tucked into hillside cuts
		if i % 6 == 0:
			var bp := p + r * (TrackData.ROAD_HALF_WIDTH + rng.randf_range(4.2, 10.5))
			bp.y = _sample_terrain_y(bp.x, bp.z) - 0.25
			var bsc := rng.randf_range(0.8, 2.2)
			rock_xforms.append(Transform3D(
				Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * bsc),
				bp
			))

		# 3. Botanical Japanese Cedar, Zelkova, Sakura & Maple Forests
		for side: float in [-1.0, 1.0]:
			# Behind left chain-link fence at spawn vista, tuck lush shorter bushes/trees downslope so leaves
			# peek naturally above the fence without ever blocking Mount Fuji & Lake Ashi (exact 028.jpg!)
			var is_vista_left := (i < 16 or i > n - 10) and side < 0.0
			if is_vista_left:
				if i % 4 == 0:
					var vp := p + r * (side * (TrackData.ROAD_HALF_WIDTH + rng.randf_range(6.8, 11.5)))
					vp.y = _sample_terrain_y(vp.x, vp.z) - 0.85
					var vsc := rng.randf_range(0.58, 0.88)
					dec_xforms.append(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(vsc * 1.15, vsc * 0.92, vsc * 1.15)), vp))
				continue

			var row_count := 3 if side > 0.0 else 2
			for row in range(row_count):
				var base_lat := 7.2 if row == 0 else (16.5 if row == 1 else 28.0)
				var lat_dist := TrackData.ROAD_HALF_WIDTH + base_lat + rng.randf_range(0.0, 9.5)
				var pos := p + r * (side * lat_dist)
				var near_idx := track.get_nearest_index(pos)
				var near_p := track.points[near_idx]
				if Vector2(pos.x - near_p.x, pos.z - near_p.z).length() < TrackData.ROAD_HALF_WIDTH + 5.6:
					continue

				# Snap trunk root solidly into exact terrain heightfield!
				pos.y = _sample_terrain_y(pos.x, pos.z) - 0.45
				var sc := rng.randf_range(0.88, 1.52)
				var xf := Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * sc), pos)

				if frac >= 0.16 and frac <= 0.36 and rng.randf() < 0.56:
					sakura_xforms.append(xf)
				elif frac >= 0.44 and frac <= 0.62 and rng.randf() < 0.44:
					maple_xforms.append(xf)
				elif rng.randf() < 0.54:
					cedar_xforms.append(xf)
				else:
					dec_xforms.append(xf)

	# Assign custom AAA Wind + Sunlight Backlight Foliage Shaders to every botanical foliage batch!
	var mat_cedar_wind := _make_wind_foliage_mat("res://assets/textures/branch_cedar.png", "res://assets/textures/branch_cedar_normal.png",
		Color(0.95, 1.0, 0.94), Color(0.24, 0.38, 0.14), 0.08)
	var mat_dec_wind := _make_wind_foliage_mat("res://assets/textures/branch_deciduous.png", "res://assets/textures/branch_deciduous_normal.png",
		Color(1.0, 1.0, 0.96), Color(0.36, 0.48, 0.16), 0.11)
	var mat_sakura_wind := _make_wind_foliage_mat("res://assets/textures/branch_sakura.png", "",
		Color(1.0, 0.96, 0.98), Color(0.65, 0.38, 0.46), 0.12)
	var mat_maple_wind := _make_wind_foliage_mat("res://assets/textures/branch_deciduous.png", "res://assets/textures/branch_deciduous_normal.png",
		Color(0.96, 0.32, 0.12), Color(0.68, 0.22, 0.06), 0.11)
	var mat_grass_wind := _make_wind_foliage_mat("res://assets/textures/grass_tuft.png", "",
		Color(1.0, 0.98, 0.92), Color(0.38, 0.45, 0.14), 0.14)

	_spawn_botanical_batch(forests_root, "JapaneseCedars", cedar_parts, cedar_xforms, mat_cedar_wind, true)
	_spawn_botanical_batch(forests_root, "JapaneseZelkova", dec_parts, dec_xforms, mat_dec_wind, true)
	_spawn_botanical_batch(forests_root, "SakuraTrees", sakura_parts, sakura_xforms, mat_sakura_wind, true)
	_spawn_botanical_batch(forests_root, "JapaneseMaples", maple_parts, maple_xforms, mat_maple_wind, true)
	_spawn_botanical_batch(forests_root, "RoadsideGrass", grass_parts, grass_xforms, mat_grass_wind, false)
	_spawn_botanical_batch(forests_root, "VolcanicBoulders", rock_parts, rock_xforms, null, true)


func _extract_mesh_materials(scene: PackedScene) -> Array[Dictionary]:
	var inst := scene.instantiate()
	var results: Array[Dictionary] = []
	_collect_meshes_recursive(inst, results)
	inst.free()
	return results


func _collect_meshes_recursive(node: Node, out: Array[Dictionary]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mat: Material = node.get_active_material(0)
		out.append({"name": node.name, "mesh": node.mesh, "material": mat})
	for c in node.get_children():
		_collect_meshes_recursive(c, out)


func _spawn_botanical_batch(parent: Node3D, group_name: String, parts: Array[Dictionary],
		xforms: Array[Transform3D], foliage_mat: Material, cast_shadows: bool) -> void:
	if xforms.is_empty():
		return
	for part in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part["mesh"]
		mm.instance_count = xforms.size()
		for i in range(xforms.size()):
			mm.set_instance_transform(i, xforms[i])

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%s" % [group_name, part["name"]]
		mmi.multimesh = mm
		if not cast_shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pname := String(part["name"]).to_lower()
		if foliage_mat != null and (pname.contains("foliage") or pname.contains("canopy") or pname.contains("grass")):
			mmi.material_override = foliage_mat
		elif part["material"] != null:
			mmi.material_override = part["material"]
		parent.add_child(mmi)


func _build_drifting_sakura_petals() -> void:
	sakura_particles = GPUParticles3D.new()
	sakura_particles.name = "DriftingSakuraPetals"
	sakura_particles.amount = 110
	sakura_particles.lifetime = 6.5
	sakura_particles.visibility_aabb = AABB(Vector3(-45, -15, -45), Vector3(90, 35, 90))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(26.0, 9.0, 26.0)
	pmat.direction = Vector3(1.0, -0.32, 0.45)
	pmat.spread = 28.0
	pmat.initial_velocity_min = 2.4
	pmat.initial_velocity_max = 5.2
	pmat.gravity = Vector3(0.0, -0.45, 0.0)
	pmat.angular_velocity_min = -110.0
	pmat.angular_velocity_max = 110.0
	pmat.scale_min = 0.06
	pmat.scale_max = 0.12
	sakura_particles.process_material = pmat

	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_texture = load("res://assets/textures/sakura_petal.png")
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = qmat
	sakura_particles.draw_pass_1 = quad
	add_child(sakura_particles)


func update_ambient_center(car_pos: Vector3) -> void:
	if is_instance_valid(sakura_particles):
		sakura_particles.global_position = car_pos + Vector3(0.0, 7.5, 0.0)
