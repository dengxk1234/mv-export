shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform float u_time = 0.0;
uniform float u_beat : hint_range(0.0, 1.0) = 0.0;
uniform float u_scar : hint_range(0.0, 1.0) = 0.0;
uniform float u_heal : hint_range(0.0, 1.0) = 0.0;
uniform float u_heal_active : hint_range(0.0, 1.0) = 0.0;
uniform float u_clear_light : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_local;

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.4);

	// Diagonal slash axis from top-right (+x, +y) to bottom-left (-x, -y)
	float perp = v_local.x * 0.76 - v_local.y * 0.65;
	float along = v_local.x * 0.65 + v_local.y * 0.76;
	float jag = sin(along * 24.0 + 1.2) * 0.016 + cos(along * 47.0 - 0.8) * 0.008;
	float d = abs(perp + jag);

	float s = clamp(along * 0.82 + 0.5, 0.0, 1.0);
	float healed_mask = smoothstep(u_heal + 0.06, u_heal - 0.10, s) * step(0.002, u_heal_active);
	float scar_here = u_scar * (1.0 - healed_mask);

	// Glowing fissure core + crimson bevel halo (balanced for rich crimson without white clipping)
	float crack_core = smoothstep(0.022, 0.004, d) * scar_here;
	float crack_halo = smoothstep(0.092, 0.012, d) * scar_here;

	// Vivid gold-cyan healing wave flowing along the fissure
	float wave = exp(-pow((s - u_heal) / 0.16, 2.0)) * u_heal_active;
	float ribbon = smoothstep(0.16, 0.015, d) * wave;
	float trail_seal = smoothstep(0.055, 0.005, d) * healed_mask * u_heal_active * (1.0 - smoothstep(0.86, 1.0, u_heal) * 0.72);

	// Crystal transitions progressively behind the healing wave from dark ruby to clear gold-cyan
	float region_clear = clamp(max(u_clear_light * 0.85, healed_mask * 0.92), 0.0, 1.0);
	vec3 ruby_base = vec3(0.28, 0.025, 0.045);
	vec3 ruby_rim = vec3(0.95, 0.16, 0.24);
	vec3 heal_base = vec3(0.08, 0.44, 0.62);
	vec3 heal_rim = mix(vec3(1.0, 0.82, 0.26), vec3(0.18, 0.92, 1.0), 0.58);

	vec3 base_c = mix(ruby_base, heal_base, region_clear * 0.88);
	vec3 rim_c = mix(ruby_rim, heal_rim, region_clear);
	vec3 wave_c = mix(vec3(1.0, 0.80, 0.20), vec3(0.12, 0.90, 1.0), clamp(0.5 + 0.5 * sin(s * 9.0 - u_time * 4.5), 0.0, 1.0));

	float inner_pulse = (0.26 + 0.50 * u_beat) * mix(1.0 - scar_here * 0.40, 1.35, region_clear);
	vec3 emission_c = rim_c * fresnel * (1.45 + u_beat * 0.65 + region_clear * 0.85);
	emission_c += mix(vec3(0.52, 0.04, 0.08), heal_rim * 0.55, region_clear) * inner_pulse;
	emission_c += vec3(1.0, 0.14, 0.18) * (crack_core * 1.9 + crack_halo * 0.85);
	emission_c += wave_c * (ribbon * 2.1 + trail_seal * 1.15);

	ALBEDO = mix(base_c, vec3(0.02, 0.005, 0.01), crack_core * 0.55);
	ROUGHNESS = mix(0.18, 0.11, region_clear);
	METALLIC = 0.08;
	SPECULAR = 0.75;
	EMISSION = emission_c;
}
