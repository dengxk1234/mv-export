shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float u_time = 0.0;
uniform float u_tear = 0.0;
uniform float u_density = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.05;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv * vec2(0.84, 1.06));
	vec2 warp = vec2(fbm(uv * 1.9 + u_time * 0.14), fbm(uv * 2.1 - u_time * 0.12)) - 0.5;
	float n = fbm(uv * 2.6 + warp * 1.2 + vec2(u_time * 0.20, -u_time * 0.12));
	float n2 = fbm(uv * 5.2 - warp * 0.9 - vec2(u_time * 0.30, u_time * 0.18));

	// Strict organic 4-edge + radial smoothstep feathering so quad straight borders are 100% invisible
	float box_feather = smoothstep(0.98, 0.42, abs(uv.x)) * smoothstep(0.98, 0.38, abs(uv.y));
	float radial_feather = smoothstep(1.02, 0.24, r + (n - 0.5) * 0.36);

	// Center tears open dramatically when breaking through
	float tear_radius = u_tear * 1.48;
	float edge_noise = (n - 0.5) * 0.30;
	float tear_mask = smoothstep(tear_radius - 0.16, tear_radius + 0.24, r + edge_noise);

	vec3 deep_indigo = vec3(0.025, 0.022, 0.085);
	vec3 violet_mist = vec3(0.085, 0.052, 0.215);
	vec3 rim_glow = vec3(0.38, 0.88, 1.0);
	float rim = smoothstep(0.18, 0.0, abs((r + edge_noise) - tear_radius)) * smoothstep(0.0, 0.12, u_tear);

	vec3 col = mix(deep_indigo, violet_mist, n * 0.65 + n2 * 0.35) + rim_glow * rim * 1.45;
	float a = (0.36 + 0.58 * n * n2 + rim * 0.45) * box_feather * radial_feather * tear_mask * u_density;

	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 0.88);
}
