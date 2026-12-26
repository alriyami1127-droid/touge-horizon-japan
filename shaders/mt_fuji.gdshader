shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 rock_color : source_color = vec3(0.23, 0.29, 0.40);
uniform vec3 forest_base_color : source_color = vec3(0.16, 0.27, 0.34);
uniform vec3 snow_color : source_color = vec3(0.93, 0.96, 1.0);
uniform vec3 haze_color : source_color = vec3(0.62, 0.75, 0.90);
uniform float peak_height = 460.0;
uniform float haze_strength : hint_range(0.0, 1.0) = 0.42;

varying vec3 local_pos;
varying float world_dist;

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

void vertex() {
	local_pos = VERTEX;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_dist = length(wp - CAMERA_POSITION_WORLD);
}

void fragment() {
	float h_norm = clamp(local_pos.y / max(peak_height, 1.0), 0.0, 1.0);
	float angle = atan(local_pos.z, local_pos.x);

	// Authentic radial volcanic snow gullies (fingers of white snow reaching down Mt. Fuji's slopes!)
	float gullies = sin(angle * 17.0) * 0.045 + sin(angle * 31.0 + 1.4) * 0.028 + sin(angle * 53.0 - 0.7) * 0.015;
	float detail = (vnoise(local_pos.xz * 0.025) - 0.5) * 0.06 + (vnoise(local_pos.xz * 0.08) - 0.5) * 0.03;

	float snow_line = 0.54 + gullies + detail;
	float snow_mask = smoothstep(snow_line - 0.05, snow_line + 0.045, h_norm);

	// Forested misty foothills transitioning to dark volcanic basalt ridges
	float rock_t = smoothstep(0.14, 0.45, h_norm + detail * 0.5);
	vec3 slope_col = mix(forest_base_color, rock_color, rock_t);
	// Subtle dark ridge striations
	slope_col *= (0.86 + 0.24 * vnoise(vec2(angle * 18.0, h_norm * 14.0)));

	vec3 col = mix(slope_col, snow_color, snow_mask);

	// Natural atmospheric blue aerial perspective (stronger near base, crisp peak just like 028.jpg!)
	float base_haze = clamp(1.0 - h_norm * 1.15, 0.15, 1.0) * haze_strength;
	col = mix(col, haze_color, base_haze);

	ALBEDO = col;
	ROUGHNESS = mix(0.88, 0.52, snow_mask);
	METALLIC = 0.0;
}
