shader_type sky;

uniform vec3 sky_zenith_color : source_color = vec3(0.16, 0.42, 0.80);
uniform vec3 sky_horizon_color : source_color = vec3(0.68, 0.82, 0.94);
uniform vec3 ground_horizon_color : source_color = vec3(0.45, 0.56, 0.68);
uniform vec3 ground_bottom_color : source_color = vec3(0.18, 0.24, 0.30);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.95, 0.84);
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.99, 0.97);
uniform vec3 cloud_shadow_color : source_color = vec3(0.58, 0.68, 0.82);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.48;
uniform float cloud_speed : hint_range(0.0, 0.1) = 0.008;
uniform float night_stars : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.06 + vec2(13.7, 7.3);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float elev = dir.y;

	// Atmospheric Rayleigh sky dome gradient
	float horizon_curve = pow(clamp(1.0 - max(elev, 0.0), 0.0, 1.0), 2.35);
	vec3 col = mix(sky_zenith_color, sky_horizon_color, horizon_curve);

	// Below horizon blends smoothly into mountain valley bounce color
	if (elev < 0.0) {
		float g_t = clamp(-elev * 3.5, 0.0, 1.0);
		col = mix(ground_horizon_color, ground_bottom_color, pow(g_t, 0.75));
	}

	// Sun disc & warm Mie scattering halo
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	float mie_wide = pow(sun_dot, 6.0) * 0.32;
	float mie_tight = pow(sun_dot, 64.0) * 0.55;
	float sun_disc = smoothstep(0.9991, 0.99965, sun_dot) * 4.5;
	col += sun_tint * (mie_wide + mie_tight + sun_disc) * LIGHT0_ENERGY * 0.42;

	// Layered Hakone cumulus clouds (projected onto curved atmospheric dome)
	if (elev > 0.015) {
		vec2 cloud_uv = dir.xz / (elev + 0.20) * 0.52 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.45);
		float n1 = fbm(cloud_uv);
		float n2 = fbm(cloud_uv * 2.45 + vec2(4.2, -2.7));
		float density = n1 * 0.68 + n2 * 0.32;
		float thresh = mix(0.72, 0.43, cloud_coverage);
		float cloud_mask = smoothstep(thresh, thresh + 0.16, density);

		// Soft horizon fade so clouds sit organically behind Mount Fuji
		float hor_fade = smoothstep(0.015, 0.12, elev);
		cloud_mask *= hor_fade;

		// Directional self-shadowing toward sun for sculpted 3D puffy cloud look
		vec2 sun_off = normalize(sun_dir.xz + vec2(0.0001)) * 0.11;
		float n_sun = fbm(cloud_uv + sun_off);
		float light_term = clamp(0.48 + (density - n_sun) * 3.0 + pow(sun_dot, 3.0) * 0.55, 0.0, 1.25);
		vec3 c_col = mix(cloud_shadow_color, cloud_lit_color, clamp(light_term, 0.0, 1.0));
		c_col += sun_tint * pow(sun_dot, 10.0) * (1.0 - cloud_mask * 0.4) * 0.38;

		col = mix(col, c_col, cloud_mask * 0.93);
	}

	// Crisp night stars for Touge Midnight mode
	if (night_stars > 0.01 && elev > 0.05) {
		vec2 star_uv = floor((dir.xz / (elev + 0.45)) * 180.0);
		float st = hash21(star_uv);
		float star_val = smoothstep(0.9965, 0.9998, st) * smoothstep(0.05, 0.35, elev);
		col += vec3(0.85, 0.92, 1.0) * star_val * night_stars * 1.4;
	}

	COLOR = col;
}
