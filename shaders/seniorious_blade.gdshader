shader_type spatial;
render_mode depth_draw_always, cull_disabled;

uniform vec3 u_base_color : source_color = vec3(0.035, 0.008, 0.010);
uniform vec3 u_crystal_dark : source_color = vec3(0.048, 0.005, 0.010);
uniform vec3 u_crystal_edge : source_color = vec3(0.45, 0.015, 0.032);
uniform vec3 u_rim_color : source_color = vec3(1.0, 0.56, 0.08);
uniform vec3 u_dawn_rim_color : source_color = vec3(0.45, 0.88, 1.0);
uniform float u_rim_power : hint_range(1.0, 8.0) = 2.6;
uniform float u_rim_intensity : hint_range(0.0, 8.0) = 2.6;
uniform float u_dawn_mix : hint_range(0.0, 1.0) = 0.0;

varying float v_dist_norm;

void vertex() {
	// Seniorious_Blade length axis from top hilt (1.275, 1.007, 0.0) down to tip (1.502, -0.344, 0.0)
	vec3 top_pt = vec3(1.275, 1.007, 0.0);
	vec3 axis_down = normalize(vec3(0.227, -1.351, 0.0));
	v_dist_norm = clamp(dot(VERTEX - top_pt, axis_down) / 1.370, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, u_rim_power);
	float sun_grazing = smoothstep(-0.2, 0.8, n.y * 0.6 + abs(n.x) * 0.4);
	vec3 rim_col = mix(u_rim_color, u_dawn_rim_color, u_dawn_mix);

	// Top 0%~18% dampens hilt-join rim step cleanly; downward blends into dark crimson blade
	float seam_damp = smoothstep(0.05, 0.22, v_dist_norm);
	float blend = smoothstep(0.35, 0.72, v_dist_norm);

	ALBEDO = mix(u_base_color, u_crystal_dark, blend);
	ROUGHNESS = mix(0.88, 0.70, blend);
	METALLIC = 0.05;
	SPECULAR = mix(0.20, 0.24, blend);

	vec3 rim_emit = rim_col * fresnel * u_rim_intensity * (0.75 + 0.55 * sun_grazing) * mix(1.0, 0.62, blend) * mix(0.30, 1.0, seam_damp);
	vec3 crystal_emit = u_crystal_edge * (blend * pow(1.0 - ndv, 2.2) * 0.55);
	EMISSION = rim_emit + crystal_emit;
}
