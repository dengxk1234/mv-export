shader_type sky;

uniform float night_mix : hint_range(0.0, 1.0) = 0.0;
uniform float void_mix : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_mix : hint_range(0.0, 1.0) = 0.0;
uniform float sun_intensity : hint_range(0.0, 5.0) = 1.0;

float sky_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y * 0.5 + 0.5, 0.0, 1.0);

	// 1) Rich burnt-amber sunset confrontation sky (preserves cyan shield & crystal silhouette contrast)
	vec3 dusk_bottom = vec3(0.92, 0.68, 0.22);
	vec3 dusk_mid = vec3(0.86, 0.44, 0.05);
	vec3 dusk_top = vec3(0.54, 0.14, 0.01);
	vec3 dusk_col = mix(dusk_bottom, dusk_mid, smoothstep(0.36, 0.54, h));
	dusk_col = mix(dusk_col, dusk_top, smoothstep(0.58, 0.90, h));

	vec3 sun_dir = normalize(vec3(0.0, -0.05, 1.0));
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	float horizon_mask = 1.0 - smoothstep(0.42, 0.62, h);
	float sun_halo = pow(sun_dot, 10.0) * 0.36 * horizon_mask + pow(sun_dot, 48.0) * sun_intensity * 0.30;
	dusk_col += vec3(1.0, 0.82, 0.42) * sun_halo;

	// 2) Deep midnight indigo void for Code Highway & Mist Sprint (#050A18 ~ #0B152C)
	vec3 night_bot = vec3(0.043, 0.082, 0.172);
	vec3 night_mid = vec3(0.020, 0.040, 0.094);
	vec3 night_top = vec3(0.008, 0.016, 0.045);
	vec3 night_col = mix(night_bot, night_mid, smoothstep(0.46, 0.62, h));
	night_col = mix(night_col, night_top, smoothstep(0.62, 0.94, h));

	// Subtle cool-white distant horizon slit straight ahead down the corridor
	float slit_band = exp(-pow((h - 0.505) * 14.0, 2.0));
	float slit_fwd = pow(sun_dot, 22.0);
	night_col += vec3(0.42, 0.72, 1.00) * slit_band * slit_fwd * 0.32;

	// Faint upper-sky star pinpoints during midnight highway
	if (dir.y > 0.04) {
		vec2 suv = dir.xz / (dir.y + 0.35) * 58.0;
		vec2 sid = floor(suv);
		float sr = sky_hash(sid);
		float s_dist = length(fract(suv) - 0.5);
		float star = step(0.985, sr) * smoothstep(0.16, 0.02, s_dist) * smoothstep(0.04, 0.28, dir.y);
		night_col += vec3(0.62, 0.84, 1.0) * star * 0.55;
	}

	// 3) Clear azure breakthrough dawn
	vec3 dawn_bottom = vec3(0.76, 0.94, 1.00);
	vec3 dawn_mid = vec3(0.24, 0.64, 0.96);
	vec3 dawn_top = vec3(0.05, 0.22, 0.58);
	vec3 dawn_col = mix(dawn_bottom, dawn_mid, smoothstep(0.35, 0.60, h));
	dawn_col = mix(dawn_col, dawn_top, smoothstep(0.60, 0.95, h));
	dawn_col += vec3(0.70, 0.92, 1.0) * pow(sun_dot, 8.0) * 0.65;

	vec3 void_col = mix(vec3(0.011, 0.017, 0.036), vec3(0.005, 0.009, 0.022), smoothstep(0.30, 0.75, h));
	vec3 col = mix(dusk_col, void_col, void_mix);
	col = mix(col, night_col, night_mix);
	COLOR = mix(col, dawn_col, dawn_mix);
}
