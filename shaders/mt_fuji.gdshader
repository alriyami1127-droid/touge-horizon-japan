shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// High-Detail Snow-Capped Mount Fuji Stratovolcano Shader (matches 028.jpg!)
// Sharp volcanic basalt gullies, wind-carved snowline fingers, forested lower slopes,
// and natural sunlit atmospheric aerial haze.

uniform vec3 rock_color : source_color = vec3(0.24, 0.30, 0.42);
uniform vec3 forest_base_color : source_color = vec3(0.18, 0.27, 0.35);
uniform vec3 snow_color : source_color = vec3(0.96, 0.98, 1.0);
uniform vec3 snow_shadow_tint : source_color = vec3(0.74, 0.83, 0.95);
uniform vec3 haze_color : source_color = vec3(0.68, 0.80, 0.94);
uniform float peak_height = 465.0;
uniform float haze_strength : hint_range(0.0, 1.0) = 0.58;

varying vec3 local_pos;
varying vec3 local_nrm;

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
		p = p * 2.15 + vec2(7.1, 3.3);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	local_pos = VERTEX;
	local_nrm = NORMAL;
}

void fragment() {
	float h_norm = clamp(local_pos.y / max(peak_height, 1.0), 0.0, 1.0);
	float angle = atan(local_pos.z, local_pos.x);

	// Sharp carved radial volcanic gullies & rocky ribs (signature Mount Fuji snow fingers in 028.jpg!)
	float ravine_fine = sin(angle * 23.0 + fbm(local_pos.xz * 0.014) * 1.5) * 0.062
		+ sin(angle * 47.0 - 0.8) * 0.036
		+ sin(angle * 89.0 + 2.1) * 0.018;
	float micro = (fbm(local_pos.xz * 0.035) - 0.5) * 0.09;

	// Snow clings deeper inside gullies and high ridges
	float snow_line = 0.52 + ravine_fine + micro;
	float snow_mask = smoothstep(snow_line - 0.038, snow_line + 0.028, h_norm);

	// Dark rugged volcanic rock striations visible even through thin windblown snow ridges!
	float rock_streak = fbm(vec2(angle * 36.0, h_norm * 18.0));
	float exposed_rib = smoothstep(0.66, 0.85, rock_streak) * smoothstep(0.92, 0.56, h_norm);
	snow_mask = clamp(snow_mask - exposed_rib * 0.62, 0.0, 1.0);

	// Forested lower volcanic foothills transitioning to dark basalt upper slopes
	float rock_t = smoothstep(0.18, 0.48, h_norm + micro * 0.6);
	vec3 slope_col = mix(forest_base_color, rock_color, rock_t);
	slope_col *= (0.78 + 0.44 * rock_streak);

	// Subtle cool blue ambient tint in volcanic snow creases
	vec3 s_col = mix(snow_shadow_tint, snow_color, clamp(0.58 + 0.42 * rock_streak, 0.0, 1.0));
	vec3 col = mix(slope_col, s_col, snow_mask);

	// Soft sunlit atmospheric aerial perspective wrapping foothills cleanly into Lake Ashi (matches 028.jpg!)
	float base_haze = clamp(pow(1.0 - h_norm * 0.82, 1.15), 0.22, 1.0) * haze_strength;
	col = mix(col, haze_color, base_haze);

	ALBEDO = col;
	ROUGHNESS = mix(0.90, 0.48, snow_mask);
	METALLIC = 0.0;
}
