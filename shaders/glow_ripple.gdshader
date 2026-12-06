shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform float u_progress = 0.0;
uniform float u_alpha = 0.0;

void fragment() {
	vec2 uv = (UV - 0.5) * 2.0;
	float r = length(uv);
	if (r > 1.0 || u_alpha <= 0.001) {
		discard;
	}

	float wave = 0.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float rr = clamp(u_progress * 1.15 - fi * 0.19, 0.0, 1.0);
		float ring = smoothstep(0.018, 0.001, abs(r - rr)) * (1.0 - rr);
		wave += ring;
	}

	vec3 col = mix(vec3(0.24, 0.88, 1.0), vec3(1.0, 0.84, 0.38), clamp(r * 1.15, 0.0, 1.0));
	ALBEDO = col * 1.35;
	ALPHA = clamp(wave * u_alpha * smoothstep(1.0, 0.30, r), 0.0, 0.92);
}
