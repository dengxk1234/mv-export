shader_type spatial;
render_mode blend_mix, cull_back;

uniform float u_time = 0.0;
uniform float u_speed = 9.5;
uniform float u_c2_mix : hint_range(0.0, 1.0) = 0.0;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float u_expand : hint_range(0.0, 1.0) = 1.0;
uniform float u_origin_v : hint_range(0.0, 1.0) = 0.0964;

void fragment() {
	vec2 uv = UV;
	float cx = uv.x - 0.5;
	float edge_fade = smoothstep(0.50, 0.43, abs(cx)) * smoothstep(0.98, 0.58, uv.y) * smoothstep(0.0, 0.04, uv.y);

	// Radial in-place expansion outward from tear-impact ripple center (0, road_y, 0)
	float dist_m = length(vec2(cx * 5.6, (uv.y - u_origin_v) * 56.0));
	float reveal_r = mix(0.25, 64.0, u_expand * u_expand);
	float expand_mask = (u_expand >= 0.999) ? 1.0 : smoothstep(reveal_r + 1.1, max(reveal_r - 1.6, 0.0), dist_m);
	float wave_rim = (u_expand >= 0.999) ? 0.0 : smoothstep(0.58, 0.0, abs(dist_m - reveal_r)) * (1.0 - smoothstep(0.65, 0.96, u_expand));

	// Scrolling longitudinal & transverse perspective light grid
	float z_coord = uv.y * 34.0 - u_time * u_speed;
	float cross_line = smoothstep(0.93, 0.99, abs(sin(z_coord * 3.14159265)));
	float lane_x = smoothstep(0.95, 0.995, abs(sin(cx * 24.0)));

	// Dual glowing shoulder energy rails
	float rail_d = abs(abs(cx) - 0.36);
	float rail_core = smoothstep(0.014, 0.002, rail_d);
	float rail_glow = smoothstep(0.055, 0.005, rail_d) * 0.38;
	float rail_pulse = 0.65 + 0.35 * sin(z_coord * 1.6 + abs(cx) * 8.0);

	// Crisp short center lane dashes (no continuous white bloom bar)
	float center_dash = smoothstep(0.0045, 0.001, abs(cx)) * step(0.80, fract(z_coord * 0.48));

	vec3 cyan = vec3(0.16, 0.80, 1.0);
	vec3 gold = vec3(1.0, 0.84, 0.42);
	vec3 rail_col = mix(cyan, gold, u_c2_mix * 0.55);
	vec3 grid_col = mix(vec3(0.08, 0.44, 0.88), vec3(0.24, 0.78, 0.95), u_c2_mix);

	vec3 emit = grid_col * (cross_line * 0.48 + lane_x * 0.22) * step(abs(cx), 0.36);
	emit += rail_col * (rail_core * 1.55 + rail_glow) * rail_pulse;
	emit += mix(vec3(0.45, 0.82, 1.0), gold, u_c2_mix * 0.6) * center_dash * 0.65;
	emit = emit * expand_mask + vec3(0.40, 0.86, 1.0) * wave_rim * 1.45;

	// Dark wet highway surface (low specular prevents directional sun glare streak down road center)
	ALBEDO = vec3(0.012, 0.020, 0.045) * expand_mask;
	ROUGHNESS = 0.32;
	METALLIC = 0.08;
	SPECULAR = 0.08;
	EMISSION = emit * edge_fade * u_alpha;
	ALPHA = clamp(edge_fade * expand_mask * u_alpha, 0.0, 1.0);
}
