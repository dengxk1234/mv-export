shader_type spatial;
render_mode cull_back;

uniform sampler2D screen_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	// Slight negative mipmap bias (-0.6) + 16x anisotropic filter keeps small UI typography razor sharp at oblique angles
	vec3 tex_col = texture(screen_tex, UV, -0.6).rgb;
	// Subtle diffuse bounce + crisp LCD backlight strictly capped (< 0.88) below WorldEnvironment HDR Glow threshold (1.0)
	ALBEDO = tex_col * 0.14;
	ROUGHNESS = 0.86;
	METALLIC = 0.0;
	SPECULAR = 0.06;
	EMISSION = min(tex_col * 0.86, vec3(0.86));
}
