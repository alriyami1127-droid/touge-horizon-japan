shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_light : source_color = vec3(0.24, 0.36, 0.15);
uniform vec3 grass_dark : source_color = vec3(0.13, 0.23, 0.11);
uniform vec3 rock_color : source_color = vec3(0.29, 0.28, 0.26);
uniform vec3 dirt_color : source_color = vec3(0.27, 0.23, 0.17);

varying vec3 world_pos;
varying vec3 world_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n_macro = vnoise(world_pos.xz * 0.022);
	float n_mid = vnoise(world_pos.xz * 0.12);
	float n_fine = vnoise(world_pos.xz * 0.65);

	// Lush Japanese Hakone hillside grass & forest floor variation
	vec3 veg = mix(grass_dark, grass_light, clamp(n_macro * 0.65 + n_mid * 0.35, 0.0, 1.0));
	veg = mix(veg, dirt_color, smoothstep(0.68, 0.90, n_mid) * 0.32);

	// Steep mountain cuts reveal stratified volcanic basalt rock faces
	float slope = 1.0 - clamp(world_nrm.y, 0.0, 1.0);
	float rock_mask = smoothstep(0.22, 0.48, slope + (n_mid - 0.5) * 0.12);
	vec3 rock = rock_color * (0.72 + 0.38 * vnoise(vec2(world_pos.x * 0.18 + world_pos.z * 0.18, world_pos.y * 0.55)));

	vec3 col = mix(veg, rock, rock_mask);
	col *= (0.88 + 0.22 * n_fine);

	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.82, rock_mask);
	METALLIC = 0.0;
}
