extends CanvasLayer

const FONT_UI_REG := preload("res://assets/fonts/SourceHanSansCN-Regular.otf")
const FONT_UI_BOLD := preload("res://assets/fonts/SourceHanSansCN-Bold.otf")
const FONT_SERIF_SEMI := preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
const FONT_SERIF_BOLD := preload("res://assets/fonts/SourceHanSerifCN-Bold.otf")
const FONT_CODE := preload("res://assets/fonts/code_font.tres")
const SHADER_POST := preload("res://shaders/post_fx.gdshader")

var _bg_blur_rect: ColorRect
var _bg_blur_mat: ShaderMaterial
var _opening_title: _OpeningTitleCanvas
var _accepted_bridge: _AcceptedBridgeCanvas
var _ending_credits: _EndingCreditsCanvas

var _post_rect: ColorRect
var _post_mat: ShaderMaterial


func _ready() -> void:
	# Soft Gaussian background blur beneath OpeningTitleCanvas so desktop icons never fight title legibility
	_bg_blur_rect = ColorRect.new()
	_bg_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blur_sh := Shader.new()
	blur_sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float u_blur : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	if (u_blur <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		float r = 0.011 * u_blur;
		float lod = 2.6 * u_blur;
		vec3 sum = textureLod(screen_tex, SCREEN_UV, lod).rgb * 0.22;
		vec2 offs[8] = vec2[](
			vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0),
			vec2(0.707, 0.707), vec2(-0.707, 0.707), vec2(0.707, -0.707), vec2(-0.707, -0.707)
		);
		for (int i = 0; i < 8; i++) {
			sum += textureLod(screen_tex, clamp(SCREEN_UV + offs[i] * r, vec2(0.0), vec2(1.0)), lod).rgb * (0.50 / 8.0);
			sum += textureLod(screen_tex, clamp(SCREEN_UV + offs[i] * r * 1.85, vec2(0.0), vec2(1.0)), lod * 1.15).rgb * (0.28 / 8.0);
		}
		sum = mix(sum, vec3(0.012, 0.018, 0.032), 0.34 * u_blur);
		COLOR = vec4(sum, clamp(u_blur * 1.15, 0.0, 1.0));
	}
}
"""
	_bg_blur_mat = ShaderMaterial.new()
	_bg_blur_mat.shader = blur_sh
	_bg_blur_rect.material = _bg_blur_mat
	add_child(_bg_blur_rect)

	_opening_title = _OpeningTitleCanvas.new()
	_opening_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_opening_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opening_title.setup(FONT_SERIF_BOLD, FONT_UI_REG)
	add_child(_opening_title)

	_accepted_bridge = _AcceptedBridgeCanvas.new()
	_accepted_bridge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_accepted_bridge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_accepted_bridge.setup(FONT_SERIF_BOLD, FONT_CODE)
	add_child(_accepted_bridge)

	_post_rect = ColorRect.new()
	_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = SHADER_POST
	_post_rect.material = _post_mat
	add_child(_post_rect)

	_ending_credits = _EndingCreditsCanvas.new()
	_ending_credits.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_credits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending_credits.setup(FONT_SERIF_SEMI, FONT_UI_REG)
	add_child(_ending_credits)

	apply_state(0.0)


func apply_state(t: float) -> void:
	# 1) Minimalist transparent Opening Title Card (0.70s..5.75s) + global desktop/3D background blur
	var show_title := (t >= 0.70 and t < 5.75)
	_opening_title.visible = show_title
	if show_title:
		_opening_title.set_time(t)
	var bg_blur := 0.0
	if t < 5.75:
		bg_blur = lerpf(0.85, 1.0, smoothstep(0.0, 0.55, t)) * (1.0 - smoothstep(4.25, 5.55, t))
	_bg_blur_rect.visible = (bg_blur > 0.002)
	_bg_blur_mat.set_shader_parameter("u_blur", bg_blur)

	# 2) Chorus 2 Accepted burst bridge (Chorus 1 uses pure single-layer Monitor_Screen inside LabWorld)
	var show_acc := (t >= 223.86 and t < 232.65)
	_accepted_bridge.visible = show_acc
	if show_acc:
		_accepted_bridge.set_time(t)

	# 3) Ending Credits blackout epilogue (244.35..249.40)
	var show_cred := (t >= 244.35 and t <= 249.60)
	_ending_credits.visible = show_cred
	if show_cred:
		_ending_credits.set_time(t)

	# 4) Screen-space PostFX (Letterbox, Glitch, Hole Dive, White Flash, Final Blackout)
	var letterbox := 0.0
	if t >= 119.60 and t < 120.41:
		letterbox = smoothstep(119.60, 120.41, t)
	elif t >= 120.41 and t < 133.59:
		letterbox = 1.0
	elif t >= 133.59 and t < 134.8:
		letterbox = 1.0 - (t - 133.59) / 1.21
	elif (t >= 84.09 and t < 94.5) or (t >= 204.08 and t < 213.5):
		letterbox = 0.42

	var glitch := 0.0
	if t >= 83.88 and t <= 84.08:
		glitch = sin(clampf((t - 83.88) / 0.20, 0.0, 1.0) * PI) * 0.96
	elif t >= 203.88 and t <= 204.07:
		glitch = sin(clampf((t - 203.88) / 0.19, 0.0, 1.0) * PI) * 0.96

	var hole_vig := 0.0
	if t >= 147.0 and t <= 148.6:
		hole_vig = sin(clampf((t - 147.0) / 1.6, 0.0, 1.0) * PI)

	var flash_w := 0.0
	if t >= 84.51 and t <= 84.58:
		flash_w = 0.92 * maxf(0.0, 1.0 - (t - 84.51) / 0.055)
	elif t >= 204.55 and t <= 204.62:
		flash_w = 0.90 * maxf(0.0, 1.0 - (t - 204.55) / 0.055)
	elif t >= 111.55 and t <= 112.95:
		flash_w = maxf(0.0, 1.0 - absf(t - 111.72) / 0.95)
	elif t >= 223.80 and t <= 225.20:
		flash_w = maxf(0.0, 1.0 - absf(t - 223.95) / 0.95)

	var fade_b := 0.0
	if t >= 242.20:
		fade_b = clampf((t - 242.20) / 2.15, 0.0, 1.0)

	_post_mat.set_shader_parameter("u_time", t)
	_post_mat.set_shader_parameter("u_letterbox", letterbox)
	_post_mat.set_shader_parameter("u_glitch", glitch)
	_post_mat.set_shader_parameter("u_hole_vignette", hole_vig)
	_post_mat.set_shader_parameter("u_flash_white", flash_w)
	_post_mat.set_shader_parameter("u_fade_black", fade_b)


class _OpeningTitleCanvas extends Control:
	var _font_serif: Font
	var _font_ui: Font
	var _t: float = 0.0

	func setup(fserif: Font, fui: Font) -> void:
		_font_serif = fserif
		_font_ui = fui

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw() -> void:
		if _font_serif == null or _font_ui == null:
			return
		var fade_in := clampf((_t - 0.80) / 0.85, 0.0, 1.0)
		var fade_out := clampf((5.55 - _t) / 1.15, 0.0, 1.0)
		var a := minf(fade_in, fade_out)
		if a <= 0.005:
			return

		var cx := 960.0
		var main_title := "信息学联赛"
		var main_sz := 94
		var main_y := 408.0
		# Soft multi-offset shadow & subtle warm-white glow (transparent background, zero box)
		draw_string_outline(_font_serif, Vector2(0.0, main_y) + Vector2(3.0, 4.0), main_title, HORIZONTAL_ALIGNMENT_CENTER, 1920.0, main_sz, 10, Color(0.0, 0.0, 0.0, 0.45 * a))
		draw_string_outline(_font_serif, Vector2(0.0, main_y), main_title, HORIZONTAL_ALIGNMENT_CENTER, 1920.0, main_sz, 14, Color(1.0, 0.94, 0.82, 0.22 * a))
		draw_string(_font_serif, Vector2(0.0, main_y), main_title, HORIZONTAL_ALIGNMENT_CENTER, 1920.0, main_sz, Color(0.99, 0.97, 0.92, a))

		# Center-expanding delicate hairline horizontal glow rule
		var line_p := smoothstep(0.95, 2.35, _t)
		var half_w := 268.0 * line_p
		var line_y := 442.0
		if half_w > 1.0:
			draw_line(Vector2(cx - half_w, line_y), Vector2(cx + half_w, line_y), Color(1.0, 0.92, 0.72, 0.28 * a), 4.5)
			draw_line(Vector2(cx - half_w, line_y), Vector2(cx + half_w, line_y), Color(1.0, 0.97, 0.88, 0.88 * a), 1.6)

		# Wide-tracked subtitle: NOIP 2025 – 2026
		var sub := "NOIP 2025 – 2026"
		var sub_sz := 30
		var tracking := 11.0
		var total_w := 0.0
		var glyph_widths: Array[float] = []
		for i in sub.length():
			var ch := sub.substr(i, 1)
			var w := _font_ui.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz).x
			glyph_widths.append(w)
			total_w += w + (tracking if i < sub.length() - 1 else 0.0)
		var gx := cx - total_w * 0.5
		var sub_y := 496.0
		for i in sub.length():
			var ch := sub.substr(i, 1)
			draw_string(_font_ui, Vector2(gx + 1.5, sub_y + 2.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz, Color(0.0, 0.0, 0.0, 0.48 * a))
			draw_string(_font_ui, Vector2(gx, sub_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz, Color(0.90, 0.94, 0.99, 0.94 * a))
			gx += glyph_widths[i] + tracking

		# Subtle bottom credit attribution
		draw_string(_font_ui, Vector2(1.0, 998.0 + 1.5), "词 / 曲 / 演唱：Suno AI", HORIZONTAL_ALIGNMENT_CENTER, 1920.0, 21, Color(0.0, 0.0, 0.0, 0.35 * a))
		draw_string(_font_ui, Vector2(0.0, 998.0), "词 / 曲 / 演唱：Suno AI", HORIZONTAL_ALIGNMENT_CENTER, 1920.0, 21, Color(0.78, 0.82, 0.90, 0.62 * a))


class _AcceptedBridgeCanvas extends Control:
	var _font_serif: Font
	var _font_code: Font
	var _t: float = 0.0

	func setup(fserif: Font, fcode: Font) -> void:
		_font_serif = fserif
		_font_code = fcode

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw() -> void:
		if _font_serif == null:
			return
		var t0 := 111.63 if _t < 200.0 else 223.86
		var t_end := 115.65 if _t < 200.0 else 232.65
		var fade_dur := 0.55 if _t < 200.0 else 1.15
		var fade_in := clampf((_t - t0) / 0.30, 0.0, 1.0)
		var fade_out := clampf((t_end - _t) / fade_dur, 0.0, 1.0)
		var a := minf(fade_in, fade_out)
		if a <= 0.005:
			return

		var dt := maxf(_t - t0, 0.0)
		# Single exclusive full-frame emerald backdrop (eliminates double-layer 3D/2D ghosting)
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.022, 0.095, 0.058, 0.98 * a), true)
		draw_circle(Vector2(960, 500), 620.0, Color(0.08, 0.36, 0.20, 0.22 * a))
		for k in 5:
			var r := fmod(dt * 540.0 + float(k) * 230.0, 1150.0)
			var ra := (1.0 - r / 1150.0) * 0.42 * a
			draw_arc(Vector2(960, 500), r, 0.0, TAU, 72, Color(0.176, 0.72, 0.38, ra), 4.5)

		var box := Rect2(440, 325, 1040, 330)
		draw_rect(box, Color(0.04, 0.17, 0.10, 0.96 * a), true)
		draw_rect(box, Color(0.176, 0.68, 0.34, 0.95 * a), false, 3.5)
		draw_string(_font_code, Vector2(440, 495), "Accepted", HORIZONTAL_ALIGNMENT_CENTER, 1040, 136, Color(0.32, 0.88, 0.50, a))
		draw_string(_font_serif, Vector2(440, 592), "100 分  ·  继续向前，不认输", HORIZONTAL_ALIGNMENT_CENTER, 1040, 38, Color(0.90, 0.98, 0.93, a))


class _EndingCreditsCanvas extends Control:
	var _font_serif: Font
	var _font_ui: Font
	var _t: float = 0.0

	func setup(fserif: Font, fui: Font) -> void:
		_font_serif = fserif
		_font_ui = fui

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw_tracked_center(font: Font, cy: float, text: String, sz: int, tracking: float, col: Color) -> void:
		var total_w := 0.0
		var glyph_widths: Array[float] = []
		for i in text.length():
			var ch := text.substr(i, 1)
			var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			glyph_widths.append(w)
			total_w += w + (tracking if i < text.length() - 1 else 0.0)
		var gx := 960.0 - total_w * 0.5
		for i in text.length():
			var ch := text.substr(i, 1)
			draw_string(font, Vector2(gx, cy), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
			gx += glyph_widths[i] + tracking

	func _draw() -> void:
		if _font_serif == null or _font_ui == null:
			return
		var fade_in := smoothstep(244.50, 245.55, _t)
		var fade_out := 1.0 - smoothstep(248.15, 249.35, _t)
		var a := minf(fade_in, fade_out)
		if a <= 0.005:
			return

		# Serif epilogue wish (transparent typography on pure black, zero card/box)
		var wish_col1 := Color(0.98, 0.96, 0.91, 0.96 * a)
		var wish_col2 := Color(1.0, 0.97, 0.90, 0.98 * a)
		_draw_tracked_center(_font_serif, 392.0, "致每一个差了一分，却依然没有关掉编辑器的夜晚。", 38, 3.6, wish_col1)
		_draw_tracked_center(_font_serif, 472.0, "下一场赛场见。", 42, 6.2, wish_col2)

		var line_p := smoothstep(244.75, 245.85, _t)
		var half_w := 136.0 * line_p
		if half_w > 1.0:
			draw_line(Vector2(960.0 - half_w, 548.0), Vector2(960.0 + half_w, 548.0), Color(0.96, 0.92, 0.84, 0.24 * a), 1.4)

		var cred_a := a * smoothstep(244.85, 245.85, _t)
		_draw_tracked_center(_font_ui, 628.0, "《信息学联赛》", 24, 4.2, Color(0.84, 0.87, 0.92, 0.82 * cred_a))
		_draw_tracked_center(_font_ui, 678.0, "词 / 曲 / 演唱：Suno AI", 21, 2.2, Color(0.76, 0.80, 0.87, 0.66 * cred_a))
		_draw_tracked_center(_font_ui, 722.0, "MV 制作：Gemini 4 Hydrogen", 21, 2.2, Color(0.76, 0.80, 0.87, 0.66 * cred_a))
