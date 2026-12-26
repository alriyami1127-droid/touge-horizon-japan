shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;

// AAA Botanical Alpha-Cutout Foliage Shader for Godot 4.8 Mobile
// Supports individual leaf/needle alpha-scissor silhouettes, normal maps,
// warm sunlit subsurface translucency (BACKLIGHT), and organic Hakone mountain wind sway!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool use_normal_map = false;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 backlight_color : source_color = vec3(0.32, 0.44, 0.14);
uniform float wind_strength : hint_range(0.0, 0.5) = 0.09;
uniform float wind_speed : hint_range(0.0, 5.0) = 1.65;
uniform float alpha_cutoff : hint_range(0.1, 0.9) = 0.40;

varying float height_factor;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height_factor = clamp(UV.y, 0.0, 1.0);
	// Gentle organic mountain breeze swaying leaf tips more than woody base stems
	float phase = TIME * wind_speed + wp.x * 0.25 + wp.z * 0.22;
	float sway_x = sin(phase) * 0.65 + cos(phase * 1.9 + wp.y) * 0.35;
	float sway_z = cos(phase * 0.85 + wp.z * 0.18) * 0.55;
	VERTEX.x += sway_x * wind_strength * height_factor;
	VERTEX.z += sway_z * wind_strength * height_factor;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < alpha_cutoff) {
		discard;
	}
	ALBEDO = tex.rgb * tint_color;
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
	SPECULAR = 0.28;
	BACKLIGHT = backlight_color * (0.55 + 0.45 * height_factor);
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.75;
	}
}
