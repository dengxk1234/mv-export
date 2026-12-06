shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec3 u_core_col : source_color = vec3(0.22, 0.66, 0.98);
uniform vec3 u_rim_col : source_color = vec3(0.88, 0.98, 1.0);
uniform float u_alpha : hint_range(0.0, 1.0) = 0.96;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.2);
	float spec_main = pow(max(dot(n, normalize(vec3(0.35, 0.72, -0.58))), 0.0), 42.0);
	float spec_sub = pow(max(dot(n, normalize(vec3(-0.45, 0.35, -0.82))), 0.0), 22.0) * 0.45;
	float inner_glow = smoothstep(0.15, 0.95, ndv) * 0.25;

	ALBEDO = mix(u_core_col * 0.85, vec3(0.96, 0.99, 1.0), fresnel * 0.55 + spec_main * 0.5);
	ROUGHNESS = 0.03;
	METALLIC = 0.08;
	SPECULAR = 0.98;
	EMISSION = u_rim_col * (fresnel * 1.15 + spec_main * 2.40 + spec_sub * 1.10) + u_core_col * inner_glow;
	ALPHA = clamp((0.68 + 0.30 * fresnel + 0.32 * spec_main) * u_alpha, 0.0, 0.98);
}
