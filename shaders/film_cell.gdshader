shader_type canvas_item;

uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float u_radius : hint_range(0.0, 0.2) = 0.035;
uniform vec2 u_aspect = vec2(1.777777, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 p = (UV - 0.5) * u_aspect;
	vec2 b = 0.5 * u_aspect - vec2(u_radius);
	vec2 d = abs(p) - b;
	float sdf = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - u_radius;
	float edge_mask = 1.0 - smoothstep(-0.004, 0.004, sdf);

	// Delicate optical gate shading inside frame corners
	float r_vig = length((UV - 0.5) * vec2(1.4, 1.0));
	tex.rgb *= (1.0 - smoothstep(0.45, 0.95, r_vig) * 0.18);

	COLOR = vec4(tex.rgb, tex.a * edge_mask * u_alpha);
}
