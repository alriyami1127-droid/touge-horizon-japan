class_name JapanTougeWorld
extends Node3D

## Builds the entire Forza Horizon Japan-inspired Hakone / Mount Fuji Touge environment:
## - High-res banked PBR touge road + exact smooth physics collision
## - Galvanized W-beam guardrails, orange delineator reflectors, chain-link mountain safety fence
## - Japanese concrete utility poles + overhead sagging powerlines casting shadows across tarmac
## - Yellow/black chevron turn signs on curves + monumental Vermilion Shinto Torii Gate
## - Sculpted Hakone mountain terrain seamlessly hugging the road
## - Iconic snow-capped Mount Fuji + shimmering sapphire Lake Ashi + layered blue-green mountain ring
## - Distant elevated viaduct highway bridge + Japanese valley rooftops
## - Instanced Japanese Cedar (Sugi), Broadleaf, Autumn Maple & Pink Sakura forests + drifting sakura petals
## - Dynamic Time-of-Day lighting presets: Hakone Afternoon (default), Fuji Sunset, Touge Midnight

enum TimeOfDay { AFTERNOON = 0, SUNSET = 1, MIDNIGHT = 2 }

var track: TrackData
var current_tod: int = TimeOfDay.AFTERNOON

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_mat: ShaderMaterial
var road_mat: ShaderMaterial
var fuji_mat: ShaderMaterial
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
	_build_japanese_forests()
	_build_drifting_sakura_petals()
	set_time_of_day(TimeOfDay.AFTERNOON)


func _setup_lighting_and_sky() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_max_distance = 260.0
	sun_light.directional_shadow_blend_splits = true
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.4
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
	env.ambient_light_color = Color(0.76, 0.80, 0.84)
	env.ambient_light_sky_contribution = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.85
	env.glow_bloom = 0.14
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00050
	env.fog_aerial_perspective = 0.82
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.14

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)


func set_time_of_day(tod: int) -> void:
	current_tod = tod
	var env := world_env.environment
	match tod:
		TimeOfDay.AFTERNOON:
			# Crisp sunny Forza Horizon 6 Japan afternoon (exact match to reference 028.jpg!)
			sun_light.rotation_degrees = Vector3(-34.0, -138.0, 0.0)
			sun_light.light_color = Color(1.0, 0.96, 0.88)
			sun_light.light_energy = 2.05
			env.tonemap_exposure = 1.04
			env.fog_light_color = Color(0.68, 0.80, 0.94)
			env.fog_density = 0.00046
			env.fog_aerial_perspective = 0.85
			env.ambient_light_color = Color(0.72, 0.76, 0.82)
			env.ambient_light_energy = 0.82
			sky_mat.set_shader_parameter("sky_zenith_color", Color(0.10, 0.35, 0.78))
			sky_mat.set_shader_parameter("sky_horizon_color", Color(0.66, 0.82, 0.96))
			sky_mat.set_shader_parameter("ground_horizon_color", Color(0.46, 0.58, 0.72))
			sky_mat.set_shader_parameter("sun_tint", Color(1.0, 0.96, 0.86))
			sky_mat.set_shader_parameter("cloud_lit_color", Color(1.0, 0.99, 0.98))
			sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.50, 0.62, 0.78))
			sky_mat.set_shader_parameter("cloud_coverage", 0.56)
			sky_mat.set_shader_parameter("night_stars", 0.0)
			if fuji_mat:
				fuji_mat.set_shader_parameter("haze_color", Color(0.64, 0.77, 0.92))
				fuji_mat.set_shader_parameter("haze_strength", 0.40)
			if road_mat:
				road_mat.set_shader_parameter("wetness", 0.08)
		TimeOfDay.SUNSET:
			# Dramatic Fuji Golden Hour — glowing crimson-gold clouds & long shadows!
			sun_light.rotation_degrees = Vector3(-11.0, -118.0, 0.0)
			sun_light.light_color = Color(1.0, 0.62, 0.34)
			sun_light.light_energy = 1.75
			env.tonemap_exposure = 1.12
			env.fog_light_color = Color(0.92, 0.62, 0.48)
			env.fog_density = 0.00072
			env.fog_aerial_perspective = 0.78
			env.ambient_light_energy = 0.85
			sky_mat.set_shader_parameter("sky_zenith_color", Color(0.16, 0.22, 0.46))
			sky_mat.set_shader_parameter("sky_horizon_color", Color(0.98, 0.56, 0.34))
			sky_mat.set_shader_parameter("ground_horizon_color", Color(0.58, 0.38, 0.36))
			sky_mat.set_shader_parameter("sun_tint", Color(1.0, 0.68, 0.32))
			sky_mat.set_shader_parameter("cloud_lit_color", Color(1.0, 0.72, 0.48))
			sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.38, 0.26, 0.38))
			sky_mat.set_shader_parameter("cloud_coverage", 0.58)
			sky_mat.set_shader_parameter("night_stars", 0.15)
			if fuji_mat:
				fuji_mat.set_shader_parameter("haze_color", Color(0.88, 0.58, 0.48))
				fuji_mat.set_shader_parameter("haze_strength", 0.44)
			if road_mat:
				road_mat.set_shader_parameter("wetness", 0.22)
		TimeOfDay.MIDNIGHT:
			# Initial D / Tokyo Touge Midnight — moonlit blue mountain mist & wet reflective tarmac!
			sun_light.rotation_degrees = Vector3(-38.0, -145.0, 0.0)
			sun_light.light_color = Color(0.52, 0.68, 0.98)
			sun_light.light_energy = 0.36
			env.tonemap_exposure = 1.25
			env.fog_light_color = Color(0.06, 0.10, 0.19)
			env.fog_density = 0.00145
			env.fog_aerial_perspective = 0.65
			env.ambient_light_energy = 0.55
			sky_mat.set_shader_parameter("sky_zenith_color", Color(0.02, 0.04, 0.10))
			sky_mat.set_shader_parameter("sky_horizon_color", Color(0.08, 0.13, 0.24))
			sky_mat.set_shader_parameter("ground_horizon_color", Color(0.04, 0.06, 0.11))
			sky_mat.set_shader_parameter("sun_tint", Color(0.68, 0.80, 1.0))
			sky_mat.set_shader_parameter("cloud_lit_color", Color(0.14, 0.19, 0.30))
			sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.04, 0.06, 0.11))
			sky_mat.set_shader_parameter("cloud_coverage", 0.35)
			sky_mat.set_shader_parameter("night_stars", 1.0)
			if fuji_mat:
				fuji_mat.set_shader_parameter("haze_color", Color(0.08, 0.13, 0.24))
				fuji_mat.set_shader_parameter("haze_strength", 0.50)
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

	# Road asphalt mesh (with 8 cross-sectional vertices for smooth camber & UV precision)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Separate road embankment / verge skirt mesh extending out 4.5m on both sides & dipping down
	var st_verge := SurfaceTool.new()
	st_verge.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_faces := PackedVector3Array()

	var cross_u: Array[float] = [0.0, 0.08, 0.25, 0.5, 0.75, 0.92, 1.0]
	var nu := cross_u.size()

	# Precompute cross-section ring positions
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
		# Look ahead 12 samples (~50m) for authentic hairpin approach red warning stripes!
		var curv_ahead := track.curvatures[(idx + 12) % n]

		var curve_intensity := clampf(absf(curv) * 68.0, 0.0, 1.0)
		var approach_intensity := clampf(maxf(absf(curv), absf(curv_ahead)) * 75.0, 0.0, 1.0)
		# Boost yellow/red stripes right at spawn (Fuji Panorama Sweeper) to showcase iconic Japan touge art!
		if idx < 42 or idx > n - 12:
			curve_intensity = maxf(curve_intensity, 0.85)
			approach_intensity = maxf(approach_intensity, 0.88)

		var is_left := 1.0 if curv < -0.002 else 0.0
		if idx < 42 or idx > n - 12:
			is_left = 0.0 # Right-hand Fuji Panorama Sweeper -> yellow chevrons left, red stripes right!

		ring_colors.append(Color(curve_intensity, is_left, approach_intensity, 1.0))
		ring_dist.append(dist)

		var ring_pts := []
		for u: float in cross_u:
			var lat := (u - 0.5) * 2.0 * hw
			# Subtle realistic 4cm road crown in the center for drainage
			var crown := (1.0 - pow((u - 0.5) * 2.0, 2.0)) * 0.04
			ring_pts.append(p + r * lat + u_vec * crown)
		rings.append(ring_pts)

	# Emit road triangles + clean low-poly physics collision triangles (2 quads per segment for ultra-smooth raycasts!)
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

			# Winding: outward normal faces +UP (since v01 is forward -Z and v10 is right +X, (v01-v00)x(v10-v00) = +Y!)
			st.set_normal(up0); st.set_color(c0); st.set_uv(Vector2(u0, d0)); st.add_vertex(v00)
			st.set_normal(up1); st.set_color(c1); st.set_uv(Vector2(u0, d1)); st.add_vertex(v01)
			st.set_normal(up1); st.set_color(c1); st.set_uv(Vector2(u1, d1)); st.add_vertex(v11)

			st.set_normal(up0); st.set_color(c0); st.set_uv(Vector2(u0, d0)); st.add_vertex(v00)
			st.set_normal(up1); st.set_color(c1); st.set_uv(Vector2(u1, d1)); st.add_vertex(v11)
			st.set_normal(up0); st.set_color(c0); st.set_uv(Vector2(u1, d0)); st.add_vertex(v10)

		# Smooth wide collision ribbon (slightly wider by 1.2m on each edge for safe shoulder riding!)
		var idx0 := i % n
		var idx1 := (i + 1) % n
		var cl0 := track.points[idx0] - track.rights[idx0] * (hw + 1.4)
		var cr0 := track.points[idx0] + track.rights[idx0] * (hw + 1.4)
		var cl1 := track.points[idx1] - track.rights[idx1] * (hw + 1.4)
		var cr1 := track.points[idx1] + track.rights[idx1] * (hw + 1.4)
		col_faces.append_array([cl0, cl1, cr1, cl0, cr1, cr0])

		# Road concrete curb + grassy shoulder embankment skirting down into terrain
		for side: float in [-1.0, 1.0]:
			var e0 := track.points[idx0] + track.rights[idx0] * (side * hw)
			var e1 := track.points[idx1] + track.rights[idx1] * (side * hw)
			var s0 := track.points[idx0] + track.rights[idx0] * (side * (hw + 1.5)) - track.ups[idx0] * 0.14
			var s1 := track.points[idx1] + track.rights[idx1] * (side * (hw + 1.5)) - track.ups[idx1] * 0.14
			var b0 := track.points[idx0] + track.rights[idx0] * (side * (hw + 6.0)) - Vector3.UP * 4.5
			var b1 := track.points[idx1] + track.rights[idx1] * (side * (hw + 6.0)) - Vector3.UP * 4.5

			var col_curb := Color(0.32, 0.34, 0.33)
			var col_grass := Color(0.22, 0.34, 0.15)
			if side > 0.0:
				_add_quad_st(st_verge, e0, e1, s1, s0, col_curb)
				_add_quad_st(st_verge, s0, s1, b1, b0, col_grass)
			else:
				_add_quad_st(st_verge, s0, s1, e1, e0, col_curb)
				_add_quad_st(st_verge, b0, b1, s1, s0, col_grass)

	st.generate_tangents()
	var road_mesh := st.commit()
	var road_inst := MeshInstance3D.new()
	road_inst.name = "TougeRoadMesh"
	road_inst.mesh = road_mesh
	road_inst.material_override = road_mat
	road_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road_inst)

	st_verge.generate_normals()
	var verge_mat := StandardMaterial3D.new()
	verge_mat.vertex_color_use_as_albedo = true
	verge_mat.roughness = 0.90
	verge_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var verge_inst := MeshInstance3D.new()
	verge_inst.name = "RoadEmbankments"
	verge_inst.mesh = st_verge.commit()
	verge_inst.material_override = verge_mat
	add_child(verge_inst)

	# Road Collision Body (layer 1 = drivable road surface)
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


func _build_guardrails_and_fencing() -> void:
	## Continuous galvanized Japanese W-beam steel guardrails on left & right shoulders,
	## orange circular delineator reflectors, dark green mountain chain-link fence on the cliff edge (left),
	## plus clean smooth collision barrier walls so the car never drops off the cliff!
	var n := track.get_sample_count()
	var rail_offset := TrackData.ROAD_HALF_WIDTH + 0.68

	var st_rail := SurfaceTool.new()
	st_rail.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_posts := SurfaceTool.new()
	st_posts.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_fence := SurfaceTool.new()
	st_fence.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_refl := SurfaceTool.new()
	st_refl.begin(Mesh.PRIMITIVE_TRIANGLES)

	var wall_faces := PackedVector3Array()

	# W-beam rail cross-section heights (in meters above road shoulder)
	var h_bot := 0.44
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

		for side: float in [-1.0, 1.0]:
			var base0 := p0 + r0 * (side * rail_offset)
			var base1 := p1 + r1 * (side * rail_offset)
			var inward0 := -r0 * side
			var inward1 := -r1 * side

			# Sculpted W-beam corrugated rail face (front, top, back)
			var f_b0 := base0 + u0 * h_bot + inward0 * 0.08
			var f_t0 := base0 + u0 * h_top + inward0 * 0.08
			var f_b1 := base1 + u1 * h_bot + inward1 * 0.08
			var f_t1 := base1 + u1 * h_top + inward1 * 0.08
			var b_t0 := base0 + u0 * h_top - inward0 * 0.06
			var b_t1 := base1 + u1 * h_top - inward1 * 0.06

			var rail_col := Color(0.80, 0.83, 0.86)
			if side > 0.0:
				_add_quad_st(st_rail, f_b0, f_t0, f_t1, f_b1, rail_col)
				_add_quad_st(st_rail, f_t0, b_t0, b_t1, f_t1, rail_col)
			else:
				_add_quad_st(st_rail, f_b0, f_b1, f_t1, f_t0, rail_col)
				_add_quad_st(st_rail, f_t0, f_t1, b_t1, b_t0, rail_col)

			# Smooth physics barrier wall slightly behind rail face (collision layer 2 = barrier!)
			var w_b0 := base0 + inward0 * 0.12 - u0 * 0.3
			var w_t0 := base0 + inward0 * 0.12 + u0 * 2.1
			var w_b1 := base1 + inward1 * 0.12 - u1 * 0.3
			var w_t1 := base1 + inward1 * 0.12 + u1 * 2.1
			if side > 0.0:
				wall_faces.append_array([w_b0, w_t0, w_t1, w_b0, w_t1, w_b1])
			else:
				wall_faces.append_array([w_b0, w_b1, w_t1, w_b0, w_t1, w_t0])

			# Steel support posts every 2 spline samples (~8m) + Japanese orange reflectors!
			if i % 2 == 0:
				var post_c := base0 - inward0 * 0.06
				var pw := 0.065
				var tang0 := track.tangents[i0]
				var pa := post_c - tang0 * pw - u0 * 0.25
				var pb := post_c + tang0 * pw - u0 * 0.25
				var pc := post_c + tang0 * pw + u0 * 0.85
				var pd := post_c - tang0 * pw + u0 * 0.85
				_add_quad_st(st_posts, pa, pb, pc, pd, Color(0.42, 0.45, 0.48))
				_add_quad_st(st_posts, pb, pa, pd, pc, Color(0.42, 0.45, 0.48))

				# Glowing orange circular Japanese guardrail delineator reflector (every 4 samples, matches 028.jpg!)
				if i % 4 == 0:
					var rc := base0 + u0 * 0.94 + inward0 * 0.02
					var rs := 0.075
					var ra := rc - tang0 * rs - u0 * rs
					var rb := rc + tang0 * rs - u0 * rs
					var rcc := rc + tang0 * rs + u0 * rs
					var rd := rc - tang0 * rs + u0 * rs
					_add_quad_st(st_refl, ra, rb, rcc, rd, Color(1.0, 0.42, 0.04))
					_add_quad_st(st_refl, rb, ra, rd, rcc, Color(1.0, 0.42, 0.04))

		# Mountain safety wire-fence posts & horizontal bars behind LEFT cliffside guardrail (exact 028.jpg detail!)
		var f0 := p0 - r0 * (rail_offset + 0.55)
		var f1 := p1 - r1 * (rail_offset + 0.55)
		# Top & mid fence rail tubes
		for fh: float in [1.45, 2.05]:
			var t0a := f0 + u0 * (fh - 0.025)
			var t0b := f0 + u0 * (fh + 0.025)
			var t1a := f1 + u1 * (fh - 0.025)
			var t1b := f1 + u1 * (fh + 0.025)
			_add_quad_st(st_fence, t0a, t1a, t1b, t0b, Color(0.24, 0.29, 0.25))
			_add_quad_st(st_fence, t0a, t0b, t1b, t1a, Color(0.24, 0.29, 0.25))
		if i % 3 == 0:
			var fp_t := track.tangents[i0] * 0.045
			_add_quad_st(st_fence, f0 - fp_t, f0 + fp_t, f0 + fp_t + u0 * 2.15, f0 - fp_t + u0 * 2.15, Color(0.26, 0.30, 0.27))
			_add_quad_st(st_fence, f0 + fp_t, f0 - fp_t, f0 - fp_t + u0 * 2.15, f0 + fp_t + u0 * 2.15, Color(0.26, 0.30, 0.27))

	st_rail.generate_normals()
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.78, 0.81, 0.85)
	rail_mat.metallic = 0.78
	rail_mat.roughness = 0.32
	rail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rail_inst := MeshInstance3D.new()
	rail_inst.name = "Guardrails"
	rail_inst.mesh = st_rail.commit()
	rail_inst.material_override = rail_mat
	add_child(rail_inst)

	st_posts.generate_normals()
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.45, 0.48, 0.52)
	post_mat.metallic = 0.65
	post_mat.roughness = 0.45
	post_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var post_inst := MeshInstance3D.new()
	post_inst.name = "GuardrailPosts"
	post_inst.mesh = st_posts.commit()
	post_inst.material_override = post_mat
	add_child(post_inst)

	st_fence.generate_normals()
	var fence_mat := StandardMaterial3D.new()
	fence_mat.albedo_color = Color(0.24, 0.28, 0.24)
	fence_mat.metallic = 0.50
	fence_mat.roughness = 0.55
	fence_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fence_inst := MeshInstance3D.new()
	fence_inst.name = "CliffSafetyFence"
	fence_inst.mesh = st_fence.commit()
	fence_inst.material_override = fence_mat
	add_child(fence_inst)

	st_refl.generate_normals()
	var refl_mat := StandardMaterial3D.new()
	refl_mat.albedo_color = Color(1.0, 0.45, 0.05)
	refl_mat.emission_enabled = true
	refl_mat.emission = Color(1.0, 0.40, 0.03)
	refl_mat.emission_energy_multiplier = 1.65
	refl_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var refl_inst := MeshInstance3D.new()
	refl_inst.name = "GuardrailReflectors"
	refl_inst.mesh = st_refl.commit()
	refl_inst.material_override = refl_mat
	add_child(refl_inst)

	# Barrier collision body (layer 2)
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
	## Iconic Japanese concrete roadside utility poles + sagging overhead powerlines
	## stretching across the mountain pass and casting crisp diagonal shadows (matches 028.jpg!).
	var pole_scene: PackedScene = load("res://assets/models/utility_pole.glb")
	var poles_root := Node3D.new()
	poles_root.name = "JapaneseUtilityPoles"
	add_child(poles_root)

	var n := track.get_sample_count()
	var pole_step := 14 # ~55m spacing
	var pole_anchors: Array[Array] = [] # each element: [anchor_left, anchor_mid, anchor_right]

	var idx_list: Array[int] = []
	for i in range(0, n, pole_step):
		idx_list.append(i)

	for pi in range(idx_list.size()):
		var idx := idx_list[pi]
		var p := track.points[idx]
		var r := track.rights[idx]
		var tang := track.tangents[idx]
		# Alternate poles across the road periodically near spawn so overhead wires cross diagonally just like 028.jpg!
		var side := -1.0 if (pi == 0 or (pi % 4 == 0)) else 1.0
		var pos := p + r * (side * (TrackData.ROAD_HALF_WIDTH + 2.35)) - Vector3.UP * 0.4

		var pole := pole_scene.instantiate()
		pole.position = pos
		pole.rotation.y = atan2(tang.x, tang.z)
		poles_root.add_child(pole)

		# Record 3 insulator wire attachment points at top crossarm (y = +9.85m)
		var arm_dir := Vector3(cos(pole.rotation.y), 0.0, -sin(pole.rotation.y))
		var top_c := pos + Vector3.UP * 9.85
		pole_anchors.append([
			top_c - arm_dir * 0.90,
			top_c,
			top_c + arm_dir * 0.90,
		])

		# Warm sodium touge streetlamp mounted on every 2nd pole (auto-illuminates at Sunset & Midnight!)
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

	# Build sagging catenary powerline cables between consecutive poles (real thin 3D ribbons that cast shadows!)
	var st_wire := SurfaceTool.new()
	st_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wire_r := 0.036
	var wire_segs := 10
	var num_poles := pole_anchors.size()

	for pi in range(num_poles):
		var a_list := pole_anchors[pi]
		var b_list := pole_anchors[(pi + 1) % num_poles]
		for w in range(3):
			var p_start: Vector3 = a_list[w]
			var p_end: Vector3 = b_list[w]
			var span := p_start.distance_to(p_end)
			var sag := clampf(span * 0.032, 0.6, 2.4)
			var side_v := (p_end - p_start).cross(Vector3.UP).normalized() * wire_r
			var up_v := Vector3.UP * wire_r

			for s in range(wire_segs):
				var t0 := float(s) / float(wire_segs)
				var t1 := float(s + 1) / float(wire_segs)
				var q0 := p_start.lerp(p_end, t0) - Vector3.UP * (4.0 * sag * t0 * (1.0 - t0))
				var q1 := p_start.lerp(p_end, t1) - Vector3.UP * (4.0 * sag * t1 * (1.0 - t1))
				# Cross-ribbon (+ side & + up) so wire is crisp from every camera angle & shadow map!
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
	## Place yellow/black Japanese chevron turn signs along sharp touge curves (matches 028.jpg!)
	## plus a monumental Vermilion Shinto Torii Gate framing the lakeside scenic straight!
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
		# Place chevron sign on the OUTSIDE of the turn facing oncoming driver!
		var outside_side := -1.0 if c >= 0.0 else 1.0
		var pos := p + r * (outside_side * (TrackData.ROAD_HALF_WIDTH + 1.45)) - Vector3.UP * 0.15

		var sign_node := chev_scene.instantiate()
		sign_node.position = pos
		# Face back toward oncoming car (-tang) angled slightly toward road center
		var face_dir := (-tang - r * (outside_side * 0.35)).normalized()
		sign_node.rotation.y = atan2(face_dir.x, face_dir.z)
		if c < 0.0:
			# Flip sign horizontally so chevron arrow points left for left-hand turns!
			sign_node.scale.x = -1.0
		signs_root.add_child(sign_node)

	# Monumental Vermilion Shinto Torii Gate beside the Torii Lakeside Straight (waypoint 13)
	var torii_scene: PackedScene = load("res://assets/models/torii_gate.glb")
	var torii_idx := int(n * 0.68)
	var tp := track.points[torii_idx]
	var tr := track.rights[torii_idx]
	var torii := torii_scene.instantiate()
	torii.position = tp - tr * (TrackData.ROAD_HALF_WIDTH + 8.5) - Vector3.UP * 0.4
	torii.rotation.y = atan2(tr.x, tr.z)
	torii.scale = Vector3(1.55, 1.55, 1.55)
	signs_root.add_child(torii)


func _build_hakone_terrain() -> void:
	## High-detail Hakone mountain terrain grid smoothly blended to hug the road without ever poking through,
	## rising into lush hills on the inland side and plunging dramatically toward Lake Ashi & Mt. Fuji!
	var gx := 124
	var gz := 116
	var x_min := -310.0
	var x_max := 710.0
	var z_min := -360.0
	var z_max := 590.0

	var road_pts := track.points
	var road_rights := track.rights
	var n_road := road_pts.size()

	# Precompute heights on grid
	var heights := PackedFloat32Array()
	heights.resize((gx + 1) * (gz + 1))

	for iz in range(gz + 1):
		var wz := lerpf(z_min, z_max, float(iz) / float(gz))
		for ix in range(gx + 1):
			var wx := lerpf(x_min, x_max, float(ix) / float(gx))

			# Find nearest road sample (stride 2 for fast startup, exact enough for terrain)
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
			# Refine +-1 neighbor
			for ri in [(best_i - 1 + n_road) % n_road, (best_i + 1) % n_road]:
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

			# Natural Hakone mountain hills + valley floor shaping:
			# Keep northwest quadrant (-X, -Z) dipping low toward Lake Ashi so Mount Fuji view is completely open!
			var noise_h := (
				sin(wx * 0.013 + wz * 0.009) * 18.0
				+ cos(wx * 0.027 - wz * 0.021) * 9.5
				+ sin(wx * 0.055 + wz * 0.048) * 3.8
			)
			var base_h := 24.0 + noise_h

			# Valley depression toward Lake Ashi (northwest) & Viaduct valley (northeast)
			var lake_dist := Vector2(wx - (-360.0), wz - (-520.0)).length()
			if lake_dist < 560.0:
				var lt := clampf(1.0 - lake_dist / 560.0, 0.0, 1.0)
				base_h = lerpf(base_h, -12.0, lt * lt)

			# Interior mountain massif inside the eastern/southern loop (dramatic Hakone ridge!)
			var ridge_dist := Vector2(wx - 210.0, wz - 65.0).length()
			if ridge_dist < 240.0:
				var rt := clampf(1.0 - ridge_dist / 240.0, 0.0, 1.0)
				base_h += 42.0 * rt * rt

			# Outer eastern/southern mountain walls rising behind the hairpins
			if wx > 480.0:
				base_h += (wx - 480.0) * 0.24
			if wz > 420.0:
				base_h += (wz - 420.0) * 0.22

			# Seamless road corridor carving & embankment blending
			var road_clear := TrackData.ROAD_HALF_WIDTH + 2.4
			var blend_span := 32.0
			var final_h := base_h
			if dist <= road_clear:
				final_h = near_p.y - 0.55
			elif dist < road_clear + blend_span:
				var t := (dist - road_clear) / blend_span
				var sm := t * t * (3.0 - 2.0 * t)
				# Keep outer cliff side (left = negative signed_lat near spawn) dropping smoothly toward valley
				var target_h := base_h
				if signed_lat < 0.0 and near_p.z < 120.0 and near_p.x < 260.0:
					target_h = minf(base_h, near_p.y - 4.0 - t * 24.0)
				final_h = lerpf(near_p.y - 0.55, target_h, sm)

			heights[iz * (gx + 1) + ix] = final_h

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

			st.add_vertex(v00); st.add_vertex(v10); st.add_vertex(v11)
			st.add_vertex(v00); st.add_vertex(v11); st.add_vertex(v01)

	st.generate_normals()
	var terrain_mat := ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/japan_terrain.gdshader")
	var terrain_inst := MeshInstance3D.new()
	terrain_inst.name = "HakoneMountainTerrain"
	terrain_inst.mesh = st.commit()
	terrain_inst.material_override = terrain_mat
	add_child(terrain_inst)


func _build_mt_fuji_and_distant_mountains() -> void:
	## 1. Iconic Snow-Capped Mount Fuji towering on the Northwest horizon (upper-left from spawn, matching 028.jpg!)
	var fuji_root := Node3D.new()
	fuji_root.name = "MountFujiVista"
	add_child(fuji_root)

	fuji_mat = ShaderMaterial.new()
	fuji_mat.shader = load("res://shaders/mt_fuji.gdshader")
	fuji_mat.set_shader_parameter("peak_height", 510.0)

	var st_f := SurfaceTool.new()
	st_f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 28
	var segs := 56
	var base_r := 760.0
	var crater_r := 72.0
	var peak_h := 510.0

	var grid_v: Array[Array] = []
	for r_i in range(rings + 1):
		var t := float(r_i) / float(rings) # 0 = base, 1 = summit rim
		# Authentic concave stratovolcano silhouette of Mount Fuji (sweeping flared skirt -> steep cone!)
		var radius := lerpf(base_r, crater_r, pow(t, 0.72))
		var h := peak_h * pow(t, 1.38)
		var ring_pts := []
		for s_i in range(segs + 1):
			var a := (float(s_i) / float(segs)) * TAU
			# Radial volcanic ridges & subtle Hoei flank shoulder!
			var ridge := (sin(a * 11.0) * 14.0 + cos(a * 19.0 + 0.8) * 8.0) * sin(t * PI)
			var hoei := 28.0 * exp(-pow(wrapf(a - 0.85, -PI, PI) / 0.35, 2.0)) * sin(t * PI)
			var rr := radius + ridge + hoei
			var hh := h + sin(a * 5.0) * 6.0 * t
			ring_pts.append(Vector3(cos(a) * rr, hh, sin(a) * rr))
		grid_v.append(ring_pts)

	for r_i in range(rings):
		for s_i in range(segs):
			var a: Vector3 = grid_v[r_i][s_i]
			var b: Vector3 = grid_v[r_i][s_i + 1]
			var c: Vector3 = grid_v[r_i + 1][s_i + 1]
			var d: Vector3 = grid_v[r_i + 1][s_i]
			# Godot CW outward winding around +Y cone
			st_f.add_vertex(a); st_f.add_vertex(b); st_f.add_vertex(c)
			st_f.add_vertex(a); st_f.add_vertex(c); st_f.add_vertex(d)

	# Flat volcanic summit caldera cap (+Y outward CW)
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
	# Positioned ahead-left from spawn (0, 52, 0) heading ~(-0.08..-0.99) -> grand silhouette on left!
	fuji_inst.position = Vector3(-560.0, -18.0, -1380.0)
	fuji_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fuji_root.add_child(fuji_inst)

	## 2. Layered Misty Blue-Green Hakone & Tanzawa Distant Mountain Ring (360° scenic horizon!)
	var st_ring := SurfaceTool.new()
	st_ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_layers := [
		{"dist": 1050.0, "base_y": -35.0, "h_min": 115.0, "h_max": 235.0, "col": Color(0.24, 0.36, 0.48), "seed": 1.3},
		{"dist": 1680.0, "base_y": -45.0, "h_min": 195.0, "h_max": 360.0, "col": Color(0.39, 0.51, 0.66), "seed": 4.7},
	]
	for layer in ring_layers:
		var m_segs := 96
		var dist_r: float = layer["dist"]
		var by: float = layer["base_y"]
		var hmin: float = layer["h_min"]
		var hmax: float = layer["h_max"]
		var base_c: Color = layer["col"]
		var sd: float = layer["seed"]

		for i in range(m_segs):
			var a0 := (float(i) / float(m_segs)) * TAU
			var a1 := (float(i + 1) / float(m_segs)) * TAU
			var h0 := _mountain_profile(a0, sd, hmin, hmax)
			var h1 := _mountain_profile(a1, sd, hmin, hmax)

			var p0_b := Vector3(180.0 + cos(a0) * dist_r, by, 80.0 + sin(a0) * dist_r)
			var p1_b := Vector3(180.0 + cos(a1) * dist_r, by, 80.0 + sin(a1) * dist_r)
			var p0_t := Vector3(180.0 + cos(a0) * (dist_r - 95.0), h0, 80.0 + sin(a0) * (dist_r - 95.0))
			var p1_t := Vector3(180.0 + cos(a1) * (dist_r - 95.0), h1, 80.0 + sin(a1) * (dist_r - 95.0))

			# Snowy high tips on distant Japanese Alps peaks (visible right side in 028.jpg!)
			var snow_t0 := clampf((h0 - 275.0) / 70.0, 0.0, 1.0)
			var snow_t1 := clampf((h1 - 275.0) / 70.0, 0.0, 1.0)
			var col_t0 := base_c.lerp(Color(0.86, 0.91, 0.97), snow_t0)
			var col_t1 := base_c.lerp(Color(0.86, 0.91, 0.97), snow_t1)

			st_ring.set_color(base_c * 0.85); st_ring.add_vertex(p0_b)
			st_ring.set_color(col_t0); st_ring.add_vertex(p0_t)
			st_ring.set_color(col_t1); st_ring.add_vertex(p1_t)

			st_ring.set_color(base_c * 0.85); st_ring.add_vertex(p0_b)
			st_ring.set_color(col_t1); st_ring.add_vertex(p1_t)
			st_ring.set_color(base_c * 0.85); st_ring.add_vertex(p1_b)

	st_ring.generate_normals()
	var mtn_mat := StandardMaterial3D.new()
	mtn_mat.vertex_color_use_as_albedo = true
	mtn_mat.roughness = 0.95
	mtn_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mtn_inst := MeshInstance3D.new()
	mtn_inst.name = "DistantJapaneseAlps"
	mtn_inst.mesh = st_ring.commit()
	mtn_inst.material_override = mtn_mat
	mtn_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fuji_root.add_child(mtn_inst)


func _mountain_profile(angle: float, seed: float, hmin: float, hmax: float) -> float:
	# Dip the foreground mountain ridge smoothly in the Fuji sightline (-120 deg) so Mt. Fuji rises cleanly above Lake Ashi!
	var n := (
		0.5
		+ 0.26 * sin(angle * 3.0 + seed)
		+ 0.16 * cos(angle * 7.0 - seed * 1.4)
		+ 0.10 * sin(angle * 13.0 + seed * 2.1)
	)
	var h := lerpf(hmin, hmax, clampf(n, 0.0, 1.0))
	var fuji_angle := atan2(-1380.0 - 80.0, -560.0 - 180.0)
	var da := absf(wrapf(angle - fuji_angle, -PI, PI))
	if da < 0.42:
		var dip := 1.0 - smoothstep(0.0, 0.42, da)
		h *= (1.0 - 0.56 * dip)
	return h


func _build_lake_ashi_and_viaduct() -> void:
	## 1. Shimmering Sapphire Lake Ashi Caldera below the left cliffside overlooking Mt. Fuji!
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

	## 2. Distant Multi-Pier White Concrete Japanese Highway Viaduct Bridge across the valley (exact detail from 028.jpg right midground!)
	var viaduct_root := Node3D.new()
	viaduct_root.name = "DistantViaductAndVillage"
	add_child(viaduct_root)

	var conc_mat := StandardMaterial3D.new()
	conc_mat.albedo_color = Color(0.76, 0.77, 0.74)
	conc_mat.roughness = 0.85

	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(360.0, 3.2, 13.0)
	var deck := MeshInstance3D.new()
	deck.mesh = deck_mesh
	deck.material_override = conc_mat
	deck.position = Vector3(260.0, 17.5, -365.0)
	deck.rotation.y = -0.22
	viaduct_root.add_child(deck)

	var pier_mesh := BoxMesh.new()
	pier_mesh.size = Vector3(3.6, 36.0, 8.5)
	for p_i in range(-5, 6):
		var pier := MeshInstance3D.new()
		pier.mesh = pier_mesh
		pier.material_override = conc_mat
		var off := Vector3(p_i * 32.0, -18.0, 0.0).rotated(Vector3.UP, -0.22)
		pier.position = deck.position + off
		pier.rotation.y = -0.22
		viaduct_root.add_child(pier)

	## 3. Small Scenic Japanese Rural Valley Village roofs nestled below the ridge (adds scale & realism!)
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
	roof_mat.albedo_color = Color(0.24, 0.27, 0.33) # Classic Japanese Kawara blue-grey roof tiles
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


func _build_japanese_forests() -> void:
	## High-FPS MultiMeshInstance3D instancing of Japanese Cedar (Sugi), Lush Green Broadleaf,
	## Crimson Japanese Maple (Momiji), and Soft Pink Sakura Cherry Blossom trees!
	var forests_root := Node3D.new()
	forests_root.name = "JapaneseForests"
	add_child(forests_root)

	var cedar_scene: PackedScene = load("res://assets/models/tree_cedar.glb")
	var dec_scene: PackedScene = load("res://assets/models/tree_deciduous.glb")
	var cedar_parts := _extract_mesh_materials(cedar_scene)
	var dec_parts := _extract_mesh_materials(dec_scene)

	var cedar_xforms: Array[Transform3D] = []
	var green_xforms: Array[Transform3D] = []
	var sakura_xforms: Array[Transform3D] = []
	var maple_xforms: Array[Transform3D] = []

	var rng := RandomNumberGenerator.new()
	rng.seed = 8686
	var n := track.get_sample_count()

	# Place lush trees hugging both sides of the mountain touge, leaving key Mount Fuji viewpoints framed cleanly!
	for i in range(0, n, 2):
		var p := track.points[i]
		var r := track.rights[i]
		var frac := float(i) / float(n)

		for side: float in [-1.0, 1.0]:
			# Keep iconic Mount Fuji & Lake Ashi panorama completely open on the left cliff at spawn (matches 028.jpg!)
			if (i < 26 or i > n - 10) and side < 0.0:
				continue
			for row in range(2):
				var lat_dist := TrackData.ROAD_HALF_WIDTH + (9.4 if row == 0 else 18.5) + rng.randf_range(0.0, 9.0)
				var pos := p + r * (side * lat_dist)
				# Ensure tree never lands on another loop segment of the road!
				var near_idx := track.get_nearest_index(pos)
				var near_p := track.points[near_idx]
				var horiz_d := Vector2(pos.x - near_p.x, pos.z - near_p.z).length()
				if horiz_d < TrackData.ROAD_HALF_WIDTH + 6.8:
					continue

				# Anchor trunks firmly into hillside slopes so zero trees ever float on rolling terrain!
				var slope_y := (-4.0 - row * 3.5) if (side < 0.0 and i < 65) else (rng.randf_range(-2.6, -0.8) - row * 0.4)
				pos.y = near_p.y + slope_y
				var sc := rng.randf_range(0.90, 1.52)
				var xf := Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * sc), pos)

				# Sector-themed Japanese flora!
				if frac >= 0.16 and frac <= 0.36 and rng.randf() < 0.58:
					sakura_xforms.append(xf) # Sakura Avenue blooming cherry blossoms!
				elif frac >= 0.44 and frac <= 0.62 and rng.randf() < 0.42:
					maple_xforms.append(xf)  # Crimson Japanese Momiji maples!
				elif rng.randf() < 0.58:
					cedar_xforms.append(xf)  # Tall Hakone Japanese Sugi cedars!
				else:
					green_xforms.append(xf)

	# Spawn instanced MultiMesh batches (only ~8 draw calls for 750+ rich 3D trees -> silky 60 FPS on iPad/iPhone!)
	_spawn_multimesh_group(forests_root, "JapaneseCedars", cedar_parts, cedar_xforms, Color(1.0, 1.0, 1.0), false)
	_spawn_multimesh_group(forests_root, "GreenBroadleaf", dec_parts, green_xforms, Color(0.24, 0.44, 0.19), true)
	_spawn_multimesh_group(forests_root, "SakuraTrees", dec_parts, sakura_xforms, Color(0.96, 0.68, 0.78), true)
	_spawn_multimesh_group(forests_root, "JapaneseMaples", dec_parts, maple_xforms, Color(0.82, 0.24, 0.12), true)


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


func _spawn_multimesh_group(parent: Node3D, group_name: String, parts: Array[Dictionary],
		xforms: Array[Transform3D], canopy_tint: Color, tint_canopy: bool) -> void:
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
		if tint_canopy and String(part["name"]).to_lower().contains("canopy"):
			var mat := StandardMaterial3D.new()
			mat.albedo_color = canopy_tint
			mat.roughness = 0.84
			mmi.material_override = mat
		elif part["material"] != null:
			mmi.material_override = part["material"]
		parent.add_child(mmi)


func _build_drifting_sakura_petals() -> void:
	## Delicate drifting pink Japanese cherry blossom petals floating gently through the mountain air!
	sakura_particles = GPUParticles3D.new()
	sakura_particles.name = "DriftingSakuraPetals"
	sakura_particles.amount = 140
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
	pmat.scale_min = 0.08
	pmat.scale_max = 0.16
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
