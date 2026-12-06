shader_type canvas_item;

uniform float u_flare : hint_range(0.0, 1.5) = 0.0;
uniform float u_cut_flash : hint_range(0.0, 1.5) = 0.0;
uniform float u_warmth : hint_range(0.0, 1.0) = 0.85;
uniform float u_time = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = (uv - 0.5) * vec2(1.777, 1.0);
	float dist = length(centered);

	// Soft golden nostalgia vignette warming screen corners without any harsh dark border
	float vig = smoothstep(0.42, 1.08, dist);
	vec3 col = mix(vec3(1.0, 0.78, 0.42), vec3(0.18, 0.09, 0.03), vig * 0.78);
	float alpha = (0.04 + vig * 0.34) * u_warmth;

	// Warm sunlit flare wash during coach look-up
	if (u_flare > 0.001) {
		float fdist = length((uv - vec2(0.52, 0.24)) * vec2(1.5, 1.0));
		float halo = exp(-fdist * 2.4) * u_flare;
		col = mix(col, vec3(1.0, 0.88, 0.52), clamp(halo, 0.0, 1.0));
		alpha = clamp(alpha + halo * 0.26, 0.0, 0.85);
	}

	// Ultra-subtle golden film flash on segment switch
	if (u_cut_flash > 0.001) {
		col = mix(col, vec3(1.0, 0.92, 0.68), clamp(u_cut_flash, 0.0, 1.0));
		alpha = clamp(alpha + u_cut_flash * 0.62, 0.0, 0.92);
	}

	// Fine warm organic grain
	float g = (hash12(uv * vec2(1920.0, 1080.0) + vec2(floor(u_time * 24.0) * 17.0)) - 0.5) * 0.035;
	col += vec3(g);

	COLOR = vec4(col, alpha);
}
