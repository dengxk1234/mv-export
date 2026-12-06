shader_type canvas_item;

uniform float u_time = 0.0;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float u_grain : hint_range(0.0, 0.2) = 0.04;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	// Subtle projector shutter brightness breathing (deterministic, clarity preserved)
	float flicker = 0.5 + 0.5 * sin(u_time * 18.4) * sin(u_time * 31.7 + 1.3);
	float breath = (flicker - 0.5) * 0.055;

	// Fine deterministic film grain
	float t_step = floor(u_time * 24.0);
	float grain = (hash12(uv * vec2(1920.0, 804.0) + vec2(t_step * 23.1, t_step * 7.7)) - 0.5) * u_grain;

	// Very faint intermittent vertical hairline scratches
	float scratch = 0.0;
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		float s_pos = fract(sin(floor(u_time * 10.0 + fk * 5.0) * (19.3 + fk * 7.1)) * 43758.5);
		float vis = step(0.42, fract(sin(floor(u_time * 8.0 + fk * 3.0) * 91.7) * 2317.3));
		float line_d = abs(uv.x - s_pos);
		scratch += (1.0 - smoothstep(0.0, 0.00075, line_d)) * vis * 0.075;
	}

	// Gentle warm projector vignette across widescreen edges
	float dist = length((uv - 0.5) * vec2(1.9, 1.0));
	float vig = smoothstep(0.55, 1.15, dist) * 0.34;

	vec3 tint = vec3(0.02, 0.015, 0.01) * vig + vec3(0.95, 0.88, 0.72) * max(breath + grain + scratch, 0.0);
	float out_a = clamp(vig + abs(breath) * 0.45 + abs(grain) * 0.7 + scratch, 0.0, 0.48) * u_alpha;
	COLOR = vec4(tint, out_a);
}
