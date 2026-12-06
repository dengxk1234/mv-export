shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float u_time = 0.0;
uniform float u_intensity = 0.0;
uniform float u_impact = 0.0;

float hex_dist(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.7320508))), p.x);
}

vec4 hex_coords(vec2 uv) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float edge_d = 0.5 - hex_dist(gv);
	return vec4(gv.x, gv.y, edge_d, length(gv));
}

void fragment() {
	vec2 uv = (UV - 0.5) * 2.0;
	float r = length(uv);
	if (r > 0.995 || u_intensity <= 0.001) {
		discard;
	}

	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 1.85);

	// Fine razor-crisp hexagonal wireframe lattice across curved 3D dome
	vec4 hc = hex_coords(uv * 11.5);
	float hex_wire = smoothstep(0.036, 0.006, hc.z);
	float hex_pulse = 0.65 + 0.35 * sin(u_time * 5.0 - r * 7.5 + hc.w * 4.0);

	// Outer aperture rim + scan ring + blade-tip impact shockwaves
	float rim_ring = smoothstep(0.036, 0.0, abs(r - 0.94));
	float scan_ring = smoothstep(0.022, 0.0, abs(r - fract(u_time * 0.72) * 0.94)) * 0.55;

	float impact_wave = 0.0;
	if (u_impact > 0.001) {
		float ir1 = u_impact * 1.15;
		float ir2 = max(u_impact * 1.15 - 0.24, 0.0);
		float w1 = smoothstep(0.085, 0.006, abs(r - ir1)) * (1.0 - clamp(u_impact, 0.0, 1.0) * 0.45);
		float w2 = smoothstep(0.065, 0.006, abs(r - ir2)) * (1.0 - clamp(u_impact, 0.0, 1.0) * 0.65) * 0.75;
		float apex_flash = smoothstep(0.24, 0.0, r) * exp(-u_impact * 5.0) * 1.35;
		impact_wave = w1 + w2 + apex_flash;
	}

	float dome_fade = smoothstep(0.995, 0.80, r);
	// Deep sapphire tinted glass contrasts cleanly against amber sunset sky without washing white
	vec3 sapphire_tint = vec3(0.015, 0.14, 0.36);
	vec3 electric_cyan = vec3(0.05, 0.90, 1.00);
	vec3 ice_peak = vec3(0.68, 0.98, 1.00);

	float line_energy = clamp(hex_wire * (0.55 + 0.55 * fresnel + 0.30 * hex_pulse) + rim_ring + scan_ring + impact_wave, 0.0, 1.4);
	vec3 col = mix(sapphire_tint, electric_cyan, clamp(line_energy * 0.92 + fresnel * 0.45, 0.0, 1.0));
	col = mix(col, ice_peak, clamp(impact_wave * 0.80 + rim_ring * 0.55, 0.0, 1.0));

	float base_glass = (0.34 + fresnel * 0.48) * dome_fade;
	float alpha = (base_glass + hex_wire * 0.82 * dome_fade + rim_ring * 0.92 + scan_ring * dome_fade + impact_wave * 0.95) * u_intensity;

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.96);
}
