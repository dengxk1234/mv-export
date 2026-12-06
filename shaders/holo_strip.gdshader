shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec3 u_color : source_color = vec3(0.32, 0.86, 1.0);
uniform float u_alpha : hint_range(0.0, 1.0) = 0.75;

void fragment() {
	float edge_x = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	float edge_y = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float rim_y = smoothstep(0.36, 0.48, abs(UV.y - 0.5)) * smoothstep(0.50, 0.46, abs(UV.y - 0.5));
	float glass_fill = 0.14 + 0.10 * sin(UV.x * 6.2831);
	ALBEDO = u_color * (0.95 + rim_y * 1.4);
	ALPHA = clamp((glass_fill * edge_x * edge_y + rim_y * edge_x * 0.75) * u_alpha, 0.0, 0.85);
}
