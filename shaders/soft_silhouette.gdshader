shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform int u_mode = 0; // 0 = bokeh person silhouette shadow/rim, 1 = soft hand shadow sweep
uniform vec3 u_core_col : source_color = vec3(0.06, 0.03, 0.015);
uniform vec3 u_rim_col : source_color = vec3(1.0, 0.74, 0.30);
uniform float u_alpha : hint_range(0.0, 1.0) = 0.65;
uniform float u_rim_strength : hint_range(0.0, 2.0) = 0.75;

void fragment() {
	vec2 uv = UV;
	float edge_fade = smoothstep(0.02, 0.22, uv.x) * smoothstep(0.98, 0.78, uv.x) * smoothstep(0.02, 0.18, uv.y) * smoothstep(0.99, 0.84, uv.y);
	if (u_mode == 0) {
		// Soft out-of-focus dark bokeh person shoulder/head shadow (no glowing ring, no sharp quad edge)
		float d_head = length((uv - vec2(0.50, 0.34)) * vec2(3.6, 2.8));
		float d_body = length((uv - vec2(0.50, 0.78)) * vec2(1.9, 1.45));
		float d = min(d_head, d_body);
		float fill = smoothstep(0.85, 0.15, d) * edge_fade;
		float shoulder_rim = smoothstep(0.55, 0.28, d_body) * smoothstep(0.08, 0.32, d_head) * 0.22 * edge_fade;
		ALBEDO = mix(u_core_col, u_rim_col, clamp(shoulder_rim * u_rim_strength, 0.0, 0.35));
		ALPHA = clamp(fill * u_alpha, 0.0, 0.58);
	} else {
		// Soft sweeping tabletop shadow silhouette from reaching arm/hand
		vec2 p = uv - vec2(0.45, 0.50);
		float arm = length(vec2(p.x * 1.1, p.y * 2.4 - p.x * 0.45));
		float palm = length((uv - vec2(0.32, 0.48)) * vec2(2.1, 1.8));
		float mask = max(smoothstep(0.42, 0.10, arm), smoothstep(0.34, 0.08, palm)) * edge_fade;
		ALBEDO = u_core_col;
		ALPHA = clamp(mask * u_alpha, 0.0, 0.65);
	}
}
