shader_type sky;

// Photorealistic Hakone-Fuji Sky Shader for Godot 4.8 (AgX HDR)
// Combines Rayleigh/Mie atmospheric gradient, high wispy cirrus clouds,
// and sculpted sunlit cumulus cloud banks matching Forza Horizon 6 Japan!

uniform vec3 sky_zenith_color : source_color = vec3(0.09, 0.30, 0.72);
uniform vec3 sky_horizon_color : source_color = vec3(0.66, 0.80, 0.94);
uniform vec3 ground_horizon_color : source_color = vec3(0.44, 0.54, 0.66);
uniform vec3 ground_bottom_color : source_color = vec3(0.16, 0.21, 0.26);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.95, 0.86);
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.99, 0.97);
uniform vec3 cloud_shadow_color : source_color = vec3(0.48, 0.58, 0.74);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.58;
uniform float cloud_speed : hint_range(0.0, 0.05) = 0.004;
uniform float night_stars : hint_range(0.0, 1.0) = 0.0;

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
	float a = 0.52;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 6; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.08 + vec2(11.3, 6.7);
		a *= 0.49;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float elev = dir.y;

	// Natural Rayleigh sky dome gradient with warm horizon atmospheric scatter
	float h_curve = pow(clamp(1.0 - max(elev, 0.0), 0.0, 1.0), 2.15);
	vec3 col = mix(sky_zenith_color, sky_horizon_color, h_curve);

	if (elev < 0.0) {
		float gt = clamp(-elev * 3.8, 0.0, 1.0);
		col = mix(ground_horizon_color, ground_bottom_color, pow(gt, 0.72));
	}

	// Solar disc & realistic warm Mie aureole
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sdot = max(dot(dir, sun_dir), 0.0);
	float mie = pow(sdot, 5.0) * 0.24 + pow(sdot, 48.0) * 0.50;
	float disc = smoothstep(0.9992, 0.9997, sdot) * 6.5;
	col += sun_tint * (mie + disc) * LIGHT0_ENERGY * 0.36;

	if (elev > 0.01) {
		float hor_fade = smoothstep(0.01, 0.14, elev);

		// Layer 1: High windswept Japanese wispy cirrus streaks (exact 028.jpg upper sky!)
		vec2 cirrus_uv = dir.xz / (elev + 0.28) * vec2(0.75, 0.28) + vec2(TIME * cloud_speed * 0.6, 0.0);
		float cn = fbm(cirrus_uv * 1.4 + vec2(fbm(cirrus_uv * 0.9) * 0.85, 0.0));
		float cirrus_mask = smoothstep(0.56, 0.78, cn) * hor_fade * 0.48 * (1.0 - night_stars * 0.7);
		col = mix(col, cloud_lit_color * 0.98, cirrus_mask);

		// Layer 2: Sculpted sunlit low-altitude Hakone cumulus clouds
		vec2 cuv = dir.xz / (elev + 0.17) * 0.44 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.35);
		float n_base = fbm(cuv);
		float n_billow = fbm(cuv * 2.6 + vec2(5.1, -3.4));
		float dens = n_base * 0.66 + n_billow * 0.34;
		float th = mix(0.74, 0.44, cloud_coverage);
		float cmask = smoothstep(th, th + 0.14, dens) * hor_fade;

		// Multi-tap directional sun self-shadowing inside clouds
		vec2 soff = normalize(sun_dir.xz + vec2(0.0001)) * 0.10;
		float n_lit = fbm(cuv + soff);
		float shade = clamp(0.46 + (dens - n_lit) * 3.4 + pow(sdot, 3.0) * 0.48, 0.0, 1.3);
		vec3 ccol = mix(cloud_shadow_color, cloud_lit_color, clamp(shade, 0.0, 1.0));
		ccol += sun_tint * pow(sdot, 8.0) * (1.0 - cmask * 0.35) * 0.32;
		// Horizon aerial mist softening distant low clouds
		ccol = mix(sky_horizon_color, ccol, smoothstep(0.01, 0.22, elev));

		col = mix(col, ccol, cmask * 0.92);
	}

	if (night_stars > 0.01 && elev > 0.06) {
		vec2 suv = floor((dir.xz / (elev + 0.45)) * 210.0);
		float st = hash21(suv);
		col += vec3(0.86, 0.92, 1.0) * smoothstep(0.9965, 0.9998, st) * smoothstep(0.06, 0.32, elev) * night_stars * 1.6;
	}

	COLOR = col;
}
