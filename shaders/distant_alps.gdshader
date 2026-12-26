shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Layered Atmospheric Japanese Mountain Range & Snow-Capped Alps Shader (matches 028.jpg!)
// Vertex color encodes:
//   R = layer distance haze factor (0.20 near emerald ridge -> 0.52 mid blue -> 0.72 far Alps)
//   G = snowline intensity at alpine peaks (0.0 foothills -> 1.0 sunlit snowy summit)
//   B = forest vs alpine slate tint (0.0 emerald forest foothills -> 1.0 cool alpine rock)

uniform vec3 forest_color : source_color = vec3(0.14, 0.26, 0.19);
uniform vec3 alpine_rock : source_color = vec3(0.24, 0.31, 0.42);
uniform vec3 snow_color : source_color = vec3(0.96, 0.98, 1.0);
uniform vec3 haze_color : source_color = vec3(0.68, 0.80, 0.94);

varying vec3 world_pos;
varying vec4 v_col;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.1 + vec2(5.3, 1.9);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = COLOR;
}

void fragment() {
	float haze_amt = clamp(v_col.r, 0.0, 0.85);
	float snow_base = clamp(v_col.g, 0.0, 1.0);
	float alpine_t = clamp(v_col.b, 0.0, 1.0);

	// Crisp alpine ridge rock & gully detail
	float n_macro = fbm(world_pos.xz * 0.0085 + vec2(world_pos.y * 0.004));
	float n_ridge = fbm(vec2(atan(world_pos.z, world_pos.x) * 42.0, world_pos.y * 0.032));

	vec3 base = mix(forest_color, alpine_rock, alpine_t);
	base *= (0.76 + 0.48 * n_macro);

	// Wind-carved snowy alpine gullies on distant high summits (signature upper-right Alps in 028.jpg!)
	float snow_mask = smoothstep(0.28, 0.62, snow_base + (n_ridge - 0.5) * 0.34);
	vec3 col = mix(base, snow_color, snow_mask);

	// Soft sunlit atmospheric aerial perspective (stronger at valley base, crisper at snowy summits)
	float alt_clear = clamp(world_pos.y / 320.0, 0.0, 1.0);
	float final_haze = clamp(haze_amt * (1.08 - 0.42 * alt_clear), 0.12, 0.78);
	col = mix(col, haze_color, final_haze);

	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.55, snow_mask);
	METALLIC = 0.0;
}
