shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Photorealistic Forza Horizon 6 Japan Touge Asphalt Shader
// Gritty dark volcanic tarmac, tar seams, worn rubber apex drift marks,
// crisp double white centerlines, weathered amber diagonal shoulder chevrons,
// and realistic faded terracotta speed-reduction bars!

uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float road_width = 12.8;
uniform float wetness : hint_range(0.0, 1.0) = 0.06;

void fragment() {
	float u = UV.x;
	float dist_m = UV.y;

	// Dual-scale seamless gritty volcanic asphalt lookup (zero visible tiling!)
	vec2 tile_uv = vec2(u * 2.6, dist_m * 0.22);
	vec2 macro_uv = vec2(u * 0.55, dist_m * 0.032);
	vec3 tex_alb = texture(asphalt_albedo, tile_uv).rgb;
	vec3 macro_alb = texture(asphalt_albedo, macro_uv).rgb;
	float tex_rough = texture(asphalt_roughness, tile_uv).r;
	vec3 tex_nrm = texture(asphalt_normal, tile_uv).rgb;

	// Rich weathered dark Japanese charcoal mountain asphalt
	vec3 col = tex_alb * (0.68 + 0.52 * macro_alb.r);
	col *= vec3(0.95, 0.97, 1.01);

	float curve_amt = COLOR.r;
	float is_left_turn = COLOR.g;
	float hairpin_zone = COLOR.b;

	// Realistic darkened dual tire-wear grooves + heavier drift rubber marks through corners!
	float wear_l = exp(-pow((u - 0.29) / 0.095, 2.0));
	float wear_r = exp(-pow((u - 0.71) / 0.095, 2.0));
	float apex_rubber = (exp(-pow((u - 0.62) / 0.055, 2.0)) + exp(-pow((u - 0.76) / 0.055, 2.0))) * curve_amt;
	float wear_mask = clamp(wear_l + wear_r, 0.0, 1.0);
	col *= (1.0 - 0.20 * wear_mask - 0.28 * apex_rubber);

	// Gritty paint wear breakup so tarmac mineral stones peek authentically through road markings!
	float grit = clamp(0.54 + 0.95 * tex_alb.r - 0.22 * wear_mask - 0.28 * apex_rubber, 0.34, 0.94);

	// 1. WEATHERED TERRACOTTA RED TRANSVERSE SPEED-REDUCTION STRIPES (Right racing lane, exact 028.jpg!)
	float red_zone = smoothstep(0.18, 0.44, max(curve_amt, hairpin_zone));
	float right_lane = smoothstep(0.555, 0.575, u) * (1.0 - smoothstep(0.885, 0.905, u));
	float left_lane = smoothstep(0.095, 0.115, u) * (1.0 - smoothstep(0.425, 0.445, u));
	float active_red_lane = mix(right_lane, left_lane, is_left_turn);
	float r_coord = dist_m * 0.46 + (u - 0.5) * 1.25;
	float r_bar = smoothstep(0.42, 0.46, fract(r_coord)) * (1.0 - smoothstep(0.74, 0.78, fract(r_coord)));
	float red_mask = r_bar * red_zone * active_red_lane * grit * 0.46;
	col = mix(col, vec3(0.48, 0.14, 0.09), red_mask);

	// 2. ICONIC GOLDEN-AMBER DIAGONAL CHEVRON SHOULDER STRIPES (Left inside shoulder, exact 028.jpg!)
	float yellow_zone = smoothstep(0.14, 0.36, curve_amt);
	float left_z = smoothstep(0.068, 0.082, u) * (1.0 - smoothstep(0.435, 0.452, u));
	float right_z = smoothstep(0.548, 0.565, u) * (1.0 - smoothstep(0.918, 0.932, u));
	float z_band = mix(left_z, right_z, is_left_turn);
	float diag_dir = mix(1.0, -1.0, is_left_turn);
	float z_phase = fract(dist_m * 0.24 + u * 2.10 * diag_dir);
	float z_stripe = smoothstep(0.28, 0.32, z_phase) * (1.0 - smoothstep(0.72, 0.76, z_phase));
	float yellow_mask = z_stripe * z_band * yellow_zone * grit * 0.88;
	col = mix(col, vec3(0.86, 0.52, 0.09), yellow_mask);

	// 3. CRISP DOUBLE WHITE CENTERLINES & OUTER SHOULDER LINES (exact 028.jpg markings!)
	float cl1 = smoothstep(0.013, 0.007, abs(u - 0.486));
	float cl2 = smoothstep(0.013, 0.007, abs(u - 0.514));
	float edge_l = smoothstep(0.015, 0.008, abs(u - 0.064));
	float edge_r = smoothstep(0.015, 0.008, abs(u - 0.936));
	float sep_l = smoothstep(0.011, 0.006, abs(u - 0.448)) * yellow_zone * (1.0 - is_left_turn);
	float sep_r = smoothstep(0.011, 0.006, abs(u - 0.552)) * yellow_zone * is_left_turn;

	float white_mask = clamp(max(max(cl1, cl2), max(max(edge_l, edge_r), max(sep_l, sep_r))), 0.0, 1.0);
	col = mix(col, vec3(0.84, 0.85, 0.83), white_mask * grit * 0.90);

	// Subtle shoulder dirt, moss, and curb AO darkening along road outer 4% border
	float curb_edge = smoothstep(0.048, 0.0, u) + smoothstep(0.952, 1.0, u);
	col = mix(col, vec3(0.11, 0.13, 0.09), clamp(curb_edge * 0.85, 0.0, 0.85));

	// PBR Roughness: polished tire grooves & rubber skid marks reflect sunlit sky naturally
	float rough = tex_rough;
	rough -= wear_mask * 0.14 + apex_rubber * 0.18;
	rough = mix(rough, 0.46, white_mask * 0.65 + yellow_mask * 0.42);
	rough = mix(rough, 0.62, red_mask * 0.45);
	rough = mix(rough, 0.20, wetness * 0.60);

	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.18, 0.96);
	METALLIC = 0.02;
	SPECULAR = mix(0.45, 0.72, wear_mask + apex_rubber + wetness * 0.4);
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = 0.95;
}
