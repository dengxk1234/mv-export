extends CanvasLayer

const LYRICS_PATH := "res://assets/mv_lyrics_aligned_chars.json"
const FONT_RES := preload("res://assets/fonts/SourceHanSerifCN-Bold.otf")

var _lines: Array = []
var _canvas: Control
var _current_t: float = 0.0


func _ready() -> void:
	_load_lyrics()
	_canvas = _LyricCanvas.new()
	_canvas.name = "LyricCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.setup(FONT_RES, _lines)
	add_child(_canvas)
	apply_state(0.0)


func _load_lyrics() -> void:
	if not FileAccess.file_exists(LYRICS_PATH):
		push_warning("Lyrics file missing: %s" % LYRICS_PATH)
		return
	var text := FileAccess.get_file_as_string(LYRICS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Array:
		_lines = parsed


func apply_state(t: float) -> void:
	_current_t = t
	if _canvas != null:
		_canvas.set_time(t)


class _LyricCanvas extends Control:
	var _font: Font
	var _lines: Array = []
	var _t: float = 0.0

	func setup(font_res: Font, lines_data: Array) -> void:
		_font = font_res
		_lines = lines_data

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw() -> void:
		if _font == null or _lines.is_empty():
			return

		var active_line: Dictionary = {}
		var alpha := 0.0
		for i in range(_lines.size()):
			var item_v: Variant = _lines[i]
			if not (item_v is Dictionary):
				continue
			var item: Dictionary = item_v
			var st: float = float(item.get("start", 0.0))
			var en: float = float(item.get("end", 0.0))
			var out_end: float = en + 0.42
			if i + 1 < _lines.size() and _lines[i + 1] is Dictionary:
				var next_st: float = float((_lines[i + 1] as Dictionary).get("start", 1e9))
				out_end = minf(out_end, next_st - 0.03)
			var in_start: float = st - 0.25
			if i > 0 and _lines[i - 1] is Dictionary:
				var prev_en: float = float((_lines[i - 1] as Dictionary).get("end", -1e9))
				var prev_out_end: float = minf(prev_en + 0.42, st - 0.03)
				in_start = maxf(in_start, prev_out_end)
			if _t >= in_start and _t <= out_end:
				active_line = item
				var in_dur: float = clampf((st + 0.04) - in_start, 0.04, 0.22)
				var out_dur: float = clampf(out_end - en, 0.04, 0.35)
				var fade_in := clampf((_t - in_start) / in_dur, 0.0, 1.0)
				var fade_out := clampf((out_end - _t) / out_dur, 0.0, 1.0)
				alpha = minf(fade_in, fade_out)
				break

		if active_line.is_empty() or alpha <= 0.005:
			return

		var chars: Array = active_line.get("chars", [])
		if chars.is_empty():
			return

		var vp_size := get_viewport_rect().size

		# Smooth vertex-alpha bottom gradient scrim for bright-scene readability (no banding or box)
		var grad_h := 168.0
		var scrim_pts := PackedVector2Array([
			Vector2(0.0, vp_size.y - grad_h),
			Vector2(vp_size.x, vp_size.y - grad_h),
			Vector2(vp_size.x, vp_size.y),
			Vector2(0.0, vp_size.y),
		])
		var scrim_cols := PackedColorArray([
			Color(0.0, 0.0, 0.02, 0.0),
			Color(0.0, 0.0, 0.02, 0.0),
			Color(0.0, 0.0, 0.02, 0.40 * alpha),
			Color(0.0, 0.0, 0.02, 0.40 * alpha),
		])
		draw_polygon(scrim_pts, scrim_cols)

		var font_size := 40
		var char_spacing := 2.8
		var widths: Array[float] = []
		var total_w := 0.0
		for i in chars.size():
			var ch: String = str(chars[i].get("char", ""))
			var sz := _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var w := maxf(sz.x, 14.0)
			widths.append(w)
			total_w += w + (char_spacing if i < chars.size() - 1 else 0.0)

		var base_y := vp_size.y - 78.0
		var start_x := (vp_size.x - total_w) * 0.5
		var is_climax_gold := (_t >= 84.0 and _t < 115.0) or (_t >= 204.0 and _t < 236.0)
		var x_cursor := start_x
		var ascent := _font.get_ascent(font_size)

		for i in chars.size():
			var c_info: Dictionary = chars[i]
			var ch: String = str(c_info.get("char", ""))
			var cs: float = float(c_info.get("start", 0.0))
			var ce: float = float(c_info.get("end", cs + 0.1))
			var dur: float = maxf(ce - cs, 0.06)
			var w: float = widths[i]

			var lit := clampf((_t - cs) / 0.08, 0.0, 1.0)
			var active_phase := clampf((_t - cs) / dur, 0.0, 1.0) if (_t >= cs and _t <= ce) else 0.0
			var pulse := sin(active_phase * PI)
			var scale_factor := 1.0 + 0.14 * pulse
			var y_lift := -5.5 * pulse

			var text_col: Color
			var glow_col: Color
			if lit <= 0.01:
				text_col = Color(0.84, 0.87, 0.94, 0.82 * alpha)
				glow_col = Color(0.0, 0.0, 0.0, 0.0)
			else:
				var hi := Color(0.48, 0.88, 1.0, 1.0) if not is_climax_gold else Color(1.0, 0.86, 0.38, 1.0)
				if _t >= 220.0:
					hi = Color(0.56, 1.0, 0.82, 1.0)
				var active_mix := Color(1.0, 0.99, 0.95, 1.0).lerp(hi, 0.42 + 0.42 * pulse)
				text_col = Color(0.84, 0.87, 0.94, 0.82 * alpha).lerp(active_mix, lit)
				text_col.a = alpha
				glow_col = Color(hi.r, hi.g, hi.b, (0.30 + 0.42 * pulse) * lit * alpha)

			var center_pos := Vector2(x_cursor + w * 0.5, base_y - ascent * 0.35 + y_lift)
			draw_set_transform(center_pos, 0.0, Vector2(scale_factor, scale_factor))
			var draw_origin := Vector2(-w * 0.5, ascent * 0.35)

			# Soft drop shadow + crisp 6px pure-black outline + subtle active glow + foreground glyph
			draw_string_outline(_font, draw_origin + Vector2(2.0, 3.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0.0, 0.0, 0.0, 0.52 * alpha))
			draw_string_outline(_font, draw_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.01, 0.01, 0.02, 0.96 * alpha))
			if lit > 0.05:
				draw_string_outline(_font, draw_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, glow_col)
			draw_string(_font, draw_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			x_cursor += w + char_spacing
