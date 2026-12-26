shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.06, 0.18, 0.34);
uniform vec3 shallow_color : source_color = vec3(0.14, 0.33, 0.48);
uniform vec3 sky_reflect_color : source_color = vec3(0.62, 0.78, 0.94);

varying vec3 world_pos;

float wave_h(vec2 p, float t) {
	float w = 0.0;
	w += sin(p.x * 0.22 + t * 1.15) * cos(p.y * 0.19 - t * 0.85) * 0.45;
	w += sin(p.x * 0.58 - p.y * 0.42 + t * 1.65) * 0.25;
	w += cos(p.x * 1.15 + p.y * 0.92 - t * 2.10) * 0.12;
	return w;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float eps = 0.35;
	float h0 = wave_h(world_pos.xz, TIME);
	float hx = wave_h(world_pos.xz + vec2(eps, 0.0), TIME);
	float hz = wave_h(world_pos.xz + vec2(0.0, eps), TIME);
	vec3 n = normalize(vec3((h0 - hx) * 0.28, 1.0, (h0 - hz) * 0.28));

	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fresnel = pow(1.0 - max(dot(n, view_dir), 0.0), 4.0);

	vec3 base = mix(deep_color, shallow_color, clamp(0.5 + h0 * 0.35, 0.0, 1.0));
	ALBEDO = mix(base, sky_reflect_color, clamp(fresnel * 0.85 + 0.12, 0.0, 0.92));
	ROUGHNESS = 0.08;
	METALLIC = 0.15;
	SPECULAR = 0.85;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(n, 0.0)).xyz, 0.55));
}
