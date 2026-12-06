shader_type spatial;
render_mode cull_disabled;

uniform vec3 u_base_color : source_color = vec3(0.035, 0.008, 0.010);
uniform vec3 u_rim_color : source_color = vec3(1.0, 0.56, 0.08);
uniform vec3 u_dawn_rim_color : source_color = vec3(0.45, 0.88, 1.0);
uniform float u_rim_power : hint_range(1.0, 8.0) = 2.6;
uniform float u_rim_intensity : hint_range(0.0, 8.0) = 2.8;
uniform float u_dawn_mix : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, u_rim_power);

	// Extra directional edge emphasis along top/back edges catching the solar backlight
	float sun_grazing = smoothstep(-0.2, 0.8, n.y * 0.6 + abs(n.x) * 0.4);
	vec3 rim_col = mix(u_rim_color, u_dawn_rim_color, u_dawn_mix);

	ALBEDO = u_base_color;
	ROUGHNESS = 0.88;
	METALLIC = 0.05;
	SPECULAR = 0.2;
	EMISSION = rim_col * fresnel * u_rim_intensity * (0.75 + 0.55 * sun_grazing);
}
