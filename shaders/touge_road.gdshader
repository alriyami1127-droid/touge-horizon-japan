shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float road_width = 12.6;
uniform float wetness : hint_range(0.0, 1.0) = 0.08;
uniform float sun_warmth : hint_range(0.0, 1.0) = 0.35;

// COLOR.r = corner curvature intensity [0..1] (triggers red anti-skid stripes & yellow chevron hatching!)
// COLOR.g = turn sign [0 = right turn, 1 = left turn] (places yellow diagonal shoulder on apex/outside naturally)
// COLOR.b = braking/hairpin approach zone [0..1] (triggers authentic Japanese terracotta speed bars!)

void fragment() {
	// UV.x in [0..1] across road width, UV.y = longitudinal distance in meters
	float u = UV.x;
	float dist_m = UV.y;

	// High-frequency tiled asphalt PBR lookup + macro weathered variation
	vec2 tile_uv = vec2(u * 2.2, dist_m * 0.18);
	vec2 macro_uv = vec2(u * 0.45, dist_m * 0.025);
	vec3 tex_alb = texture(asphalt_albedo, tile_uv).rgb;
	vec3 macro_alb = texture(asphalt_albedo, macro_uv).rgb;
	float tex_rough = texture(asphalt_roughness, tile_uv).r;
	vec3 tex_nrm = texture(asphalt_normal, tile_uv).rgb;

	// Base weathered Japanese mountain tarmac (cool dark slate grey matching Forza Japan 028.jpg)
	vec3 col = tex_alb * (0.72 + 0.36 * macro_alb.r);
	col = mix(col, col * vec3(0.95, 0.97, 1.03), 0.35);

	// Dual darkened rubber tire tracks worn down each lane (at u ~ 0.30 and u ~ 0.70)
	float left_lane_wear = exp(-pow((u - 0.30) / 0.085, 2.0));
	float right_lane_wear = exp(-pow((u - 0.70) / 0.085, 2.0));
	float wear_mask = clamp(left_lane_wear + right_lane_wear, 0.0, 1.0);
	col *= (1.0 - 0.16 * wear_mask);

	// Curvature & zone data encoded in vertex colors
	float curve_amt = COLOR.r;
	float is_left_turn = COLOR.g;
	float hairpin_zone = COLOR.b;

	// Subtle asphalt paint wear mask (so aggregate grain peeks authentically through road paint!)
	float paint_wear = clamp(0.68 + 0.55 * tex_alb.r - 0.15 * wear_mask, 0.45, 0.96);

	// 1. ICONIC JAPANESE RED-TERRACOTTA TRANSVERSE SPEED-REDUCTION STRIPES (matches 028.jpg right lane!)
	float red_zone = smoothstep(0.18, 0.42, max(curve_amt, hairpin_zone));
	// Keep red speed stripes cleanly on the driving lane opposite the yellow chevron shoulder (zero overlap!)
	float right_lane_mask = smoothstep(0.55, 0.57, u) * (1.0 - smoothstep(0.88, 0.90, u));
	float left_lane_mask = smoothstep(0.10, 0.12, u) * (1.0 - smoothstep(0.43, 0.45, u));
	float active_red_lane = mix(right_lane_mask, left_lane_mask, is_left_turn);

	float stripe_coord = dist_m * 0.52 + (u - 0.5) * 1.15;
	float red_bar = smoothstep(0.42, 0.47, fract(stripe_coord)) * (1.0 - smoothstep(0.75, 0.80, fract(stripe_coord)));
	float red_mask = red_bar * red_zone * active_red_lane * paint_wear * 0.56;
	vec3 terracotta_red = vec3(0.62, 0.20, 0.13);
	col = mix(col, terracotta_red, red_mask);

	// 2. SIGNATURE BOLD YELLOW-AMBER DIAGONAL CHEVRON / ZEBRA SHOULDER STRIPES (matches 028.jpg left shoulder!)
	float yellow_zone = smoothstep(0.14, 0.36, curve_amt);
	// Wide yellow hatched buffer on the inside/left shoulder (u in 0.07..0.44 on right-handers, or 0.56..0.93 on left-handers)
	float left_zebra_band = smoothstep(0.06, 0.08, u) * (1.0 - smoothstep(0.43, 0.45, u));
	float right_zebra_band = smoothstep(0.55, 0.57, u) * (1.0 - smoothstep(0.92, 0.94, u));
	float zebra_band = mix(left_zebra_band, right_zebra_band, is_left_turn);
	// Diagonal chevron pitch matching the sweeping yellow stripes in 028.jpg!
	float diag_dir = mix(1.0, -1.0, is_left_turn);
	float zebra_phase = fract(dist_m * 0.28 + u * 2.05 * diag_dir);
	float zebra_stripe = smoothstep(0.30, 0.35, zebra_phase) * (1.0 - smoothstep(0.74, 0.79, zebra_phase));
	float yellow_mask = zebra_stripe * zebra_band * yellow_zone * paint_wear * 0.92;
	vec3 japan_amber = vec3(0.91, 0.59, 0.11);
	col = mix(col, japan_amber, yellow_mask);

	// 3. CRISP DOUBLE WHITE CENTERLINES & SOLID OUTER SHOULDER LINES (matches 028.jpg!)
	float center_line_1 = smoothstep(0.014, 0.008, abs(u - 0.486));
	float center_line_2 = smoothstep(0.014, 0.008, abs(u - 0.514));
	// Outer solid white edge lines at road borders
	float edge_left = smoothstep(0.016, 0.009, abs(u - 0.065));
	float edge_right = smoothstep(0.016, 0.009, abs(u - 0.935));
	// Inner shoulder separator line bordering the yellow chevron zone
	float sep_left = smoothstep(0.012, 0.007, abs(u - 0.445)) * yellow_zone * (1.0 - is_left_turn);
	float sep_right = smoothstep(0.012, 0.007, abs(u - 0.555)) * yellow_zone * is_left_turn;

	float white_mask = clamp(max(max(center_line_1, center_line_2), max(max(edge_left, edge_right), max(sep_left, sep_right))), 0.0, 1.0);
	vec3 road_white = vec3(0.88, 0.89, 0.87);
	col = mix(col, road_white, white_mask * paint_wear * 0.94);

	// Subtle darker asphalt edge gravel blend at extreme outer margins (u < 0.03 or u > 0.97)
	float edge_dirt = smoothstep(0.045, 0.0, u) + smoothstep(0.955, 1.0, u);
	col = mix(col, vec3(0.22, 0.24, 0.18), clamp(edge_dirt, 0.0, 0.75));

	// Roughness: smoother glossy tire grooves + slightly smoother painted lines, micro-aggregate sparkle
	float rough = tex_rough;
	rough -= wear_mask * 0.14;
	rough = mix(rough, 0.48, white_mask * 0.65 + yellow_mask * 0.45);
	rough = mix(rough, 0.62, red_mask * 0.5);
	rough = mix(rough, 0.22, wetness * 0.55);

	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.18, 0.96);
	METALLIC = 0.02;
	SPECULAR = mix(0.45, 0.65, wear_mask + wetness * 0.4);
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = 0.72;
}
