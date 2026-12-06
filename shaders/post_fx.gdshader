shader_type canvas_item;

uniform float u_time = 0.0;
uniform float u_glitch = 0.0;
uniform float u_flash_white = 0.0;
uniform float u_fade_black = 0.0;
uniform float u_hole_vignette = 0.0;
uniform float u_letterbox = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec4 out_col = vec4(0.0);

	// 2.35:1 cinema letterbox bars (138px on 1080p => 0.128 normalized top/bottom)
	float bar_h = 0.128 * u_letterbox;
	if (uv.y < bar_h || uv.y > (1.0 - bar_h)) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		// Chromatic / scanline glitch overlay (subtle crisp scanlines preserving scorecard readability)
		if (u_glitch > 0.01) {
			float band = floor(uv.y * 34.0);
			float n = rand(vec2(band, floor(u_time * 40.0)));
			float line_hit = step(0.68, n) * u_glitch;
			float scan = 0.5 + 0.5 * sin(uv.y * 540.0 + u_time * 30.0);
			vec3 g_col = mix(vec3(0.12, 0.88, 0.98), vec3(0.95, 0.20, 0.32), step(0.5, fract(n * 7.3)));
			out_col = mix(out_col, vec4(g_col, 0.20 * line_hit + 0.06 * scan * u_glitch), 1.0);
		}

		// Paper-hole dive vignette (147.32..148.5)
		if (u_hole_vignette > 0.001) {
			float dist = length((uv - 0.5) * vec2(1.777, 1.0));
			float rim = smoothstep(0.16, 0.58, dist);
			out_col = mix(out_col, vec4(0.02, 0.02, 0.03, 1.0), clamp(rim * u_hole_vignette * 1.35, 0.0, 1.0));
		}

		// Pure white burst flash (111.63 / 223.86)
		if (u_flash_white > 0.001) {
			out_col = mix(out_col, vec4(1.0, 1.0, 1.0, 1.0), clamp(u_flash_white, 0.0, 1.0));
		}

		// Final piano fade to black (243.2..245.16)
		if (u_fade_black > 0.001) {
			out_col = mix(out_col, vec4(0.0, 0.0, 0.0, 1.0), clamp(u_fade_black, 0.0, 1.0));
		}

		COLOR = out_col;
	}
}
