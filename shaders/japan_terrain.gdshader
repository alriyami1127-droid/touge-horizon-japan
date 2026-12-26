shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Photorealistic Hakone Forested Mountain Terrain Shader
// Blends rich aerial Japanese cedar canopy texture + normal maps across hills,
// lush roadside grass verges, and stratified dark volcanic basalt cliff faces!

uniform sampler2D forest_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 grass_sunlit : source_color = vec3(0.24, 0.34, 0.14);
uniform vec3 grass_dry : source_color = vec3(0.32, 0.31, 0.17);
uniform vec3 rock_dark : source_color = vec3(0.21, 0.22, 0.22);
uniform vec3 rock_light : source_color = vec3(0.34, 0.33, 0.30);

varying vec3 world_pos;
varying vec3 world_nrm;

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
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv_near = world_pos.xz * 0.032;
	vec2 uv_far = world_pos.xz * 0.0085;
	vec3 f_near = texture(forest_albedo, uv_near).rgb;
	vec3 f_far = texture(forest_albedo, uv_far).rgb;
	vec3 f_nrm = texture(forest_normal, uv_near).rgb;

	float n_macro = vnoise(world_pos.xz * 0.018);
	float n_mid = vnoise(world_pos.xz * 0.085);

	// Blend textured forest canopy floor & warm sunlit Hakone roadside grass patches
	vec3 canopy_col = mix(f_near, f_far, 0.42) * 1.15;
	vec3 meadow_col = mix(grass_sunlit, grass_dry, smoothstep(0.45, 0.85, n_macro)) * (0.72 + 0.45 * f_near.g);
	vec3 veg = mix(canopy_col, meadow_col, clamp(0.38 + 0.34 * n_mid, 0.0, 0.72));

	// Steep road-cut embankments reveal stratified dark volcanic basalt cliffs
	float slope = 1.0 - clamp(world_nrm.y, 0.0, 1.0);
	float rock_mask = smoothstep(0.24, 0.48, slope + (n_mid - 0.5) * 0.14);
	float strata = vnoise(vec2(world_pos.x * 0.14 + world_pos.z * 0.14, world_pos.y * 0.65));
	vec3 rock = mix(rock_dark, rock_light, strata);

	ALBEDO = mix(veg, rock, rock_mask);
	ROUGHNESS = mix(0.94, 0.84, rock_mask);
	METALLIC = 0.0;
	NORMAL_MAP = f_nrm;
	NORMAL_MAP_DEPTH = mix(0.85, 1.25, rock_mask);
}
