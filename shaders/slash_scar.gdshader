shader_type canvas_item;

uniform float u_time = 0.0;
uniform float u_slash_flash = 0.0;
uniform float u_scar_alpha = 0.0;
uniform float u_heal_mix = 0.0;

void fragment() {
	vec2 uv = UV;
	// Diagonal slash line from top-right to bottom-left
	float d = abs((uv.x - 0.5) * 0.62 + (uv.y - 0.5) * 0.78);
	float jagged = sin(uv.x * 42.0 + 1.3) * 0.0028 + cos(uv.y * 65.0) * 0.0018;
	float dist = abs(d + jagged);

	float core = smoothstep(0.0065, 0.0008, dist);
	float halo = smoothstep(0.038, 0.002, dist);
	float flash_band = smoothstep(0.16, 0.005, dist) * u_slash_flash;

	vec3 crimson = vec3(0.95, 0.08, 0.14);
	vec3 hot_white = vec3(1.0, 0.88, 0.88);
	vec3 heal_gold_cyan = mix(vec3(1.0, 0.85, 0.35), vec3(0.25, 0.92, 1.0), 0.5 + 0.5 * sin(uv.x * 10.0 + u_time * 4.0));

	vec3 base_col = mix(crimson, heal_gold_cyan, u_heal_mix);
	vec3 final_col = mix(base_col, hot_white, core * 0.75 + u_slash_flash * 0.45);
	float pulse = 0.78 + 0.22 * sin(u_time * 5.0);
	float a = (core * 0.95 + halo * 0.45) * u_scar_alpha * pulse + flash_band * 0.95;

	COLOR = vec4(final_col, clamp(a, 0.0, 1.0));
}
