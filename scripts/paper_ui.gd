extends Control

const PROBLEM_MD_PATH := "res://assets/web_refs/luogu_P14635.md"
const FONT_HAND := preload("res://assets/fonts/LXGWWenKai-Regular.ttf")
const FONT_HAND_BOLD := preload("res://assets/fonts/LXGWWenKai-Medium.ttf")

var _t: float = 0.0
var _problem_title: String = "P14635 [NOIP2025] 糖果店"


func _ready() -> void:
	_parse_problem_md()
	apply_state(0.0)


func _parse_problem_md() -> void:
	if not FileAccess.file_exists(PROBLEM_MD_PATH):
		return
	var md := FileAccess.get_file_as_string(PROBLEM_MD_PATH)
	for line in md.split("\n"):
		if line.begins_with("# P14635"):
			_problem_title = line.trim_prefix("# ").strip_edges()
			break


func apply_state(t: float) -> void:
	_t = t
	queue_redraw()


func _draw_hand(font: Font, pos: Vector2, deg: float, text: String, sz: int, col: Color) -> void:
	draw_set_transform(pos, deg_to_rad(deg), Vector2.ONE)
	draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var w := 1024.0
	var h := 1448.0

	# Warm physical A4 paper base + subtle edge aging vignette
	draw_rect(Rect2(0, 0, w, h), Color(0.938, 0.910, 0.848, 1.0), true)
	draw_rect(Rect2(0, 0, w, 26), Color(0.84, 0.79, 0.70, 0.35), true)
	draw_rect(Rect2(0, h - 26, w, 26), Color(0.82, 0.77, 0.68, 0.40), true)
	draw_rect(Rect2(0, 0, 22, h), Color(0.84, 0.79, 0.70, 0.32), true)
	draw_rect(Rect2(w - 22, 0, 22, h), Color(0.82, 0.77, 0.68, 0.36), true)

	if _t >= 153.8 and _t <= 176.25:
		var dawn_k := sin(clampf((_t - 153.8) / 14.0, 0.0, 1.0) * PI)
		draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.90, 0.62, 0.18 * dawn_k), true)

	# Subtle paper fiber grain (deterministic)
	for i in 240:
		var fi := float(i)
		var px := fposmod(sin(fi * 12.9898) * 43758.5453, 1.0) * w
		var py := fposmod(sin(fi * 78.233) * 24634.6345, 1.0) * h
		var ang := fposmod(fi * 1.73, TAU)
		var len_f := 4.0 + fmod(fi, 5.0)
		draw_line(Vector2(px, py), Vector2(px + cos(ang) * len_f, py + sin(ang) * len_f), Color(0.62, 0.56, 0.45, 0.14), 1.0)

	# Engineering graph grid + double red margin rule
	var grid_col := Color(0.58, 0.70, 0.84, 0.26)
	for gx in range(40, int(w), 40):
		draw_line(Vector2(gx, 0), Vector2(gx, h), grid_col, 1.0)
	for gy in range(40, int(h), 40):
		draw_line(Vector2(0, gy), Vector2(w, gy), grid_col, 1.0)
	draw_line(Vector2(94, 0), Vector2(94, h), Color(0.82, 0.30, 0.30, 0.48), 2.0)
	draw_line(Vector2(101, 0), Vector2(101, h), Color(0.82, 0.30, 0.30, 0.25), 1.2)

	var ink := Color(0.11, 0.14, 0.22, 0.94)
	var pencil := Color(0.24, 0.26, 0.34, 0.88)
	var blue_ink := Color(0.09, 0.27, 0.64, 0.94)
	var red_ink := Color(0.78, 0.11, 0.13, 0.96)

	# Printed official exam draft sheet header
	draw_rect(Rect2(124, 42, 780, 42), Color(0.14, 0.20, 0.34, 0.08), true)
	draw_string(FONT_HAND, Vector2(138, 70), "CCF NOIP2025 · 考场草稿纸", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, pencil)
	draw_string(FONT_HAND, Vector2(680, 70), "考号: HB-XXXX  第01页", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, pencil)

	# --- STATE 1 (Always visible: Exam-room derivation scratch in natural handwriting) ---
	_draw_hand(FONT_HAND_BOLD, Vector2(124, 130), -1.2, _problem_title, 38, ink)
	draw_line(Vector2(120, 148), Vector2(892, 134), Color(0.16, 0.20, 0.28, 0.62), 2.5)
	_draw_hand(FONT_HAND, Vector2(128, 186), 1.0, "奇数颗 xᵢ 元，偶数颗 yᵢ 元  |  n ≤ 10⁵, m ≤ 10¹⁸", 24, pencil)

	# Sample 1 handwritten block (-1.2 deg tilt)
	draw_set_transform(Vector2(124, 224), deg_to_rad(-1.2), Vector2.ONE)
	draw_rect(Rect2(0, 0, 770, 196), Color(0.14, 0.34, 0.68, 0.05), true)
	draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(770, 4), Vector2(768, 196), Vector2(2, 192), Vector2(0, 0)]), Color(0.20, 0.35, 0.62, 0.40), 2.0)
	draw_string(FONT_HAND_BOLD, Vector2(22, 42), "样例 #1 推演：", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, blue_ink)
	draw_string(FONT_HAND, Vector2(36, 86), "n = 2, m = 10   |   #1:(4, 1)   #2:(3, 3)", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	draw_string(FONT_HAND, Vector2(36, 128), "成对代价：#1 => 4+1 = 5   #2 => 3+3 = 6", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, pencil)
	draw_string(FONT_HAND_BOLD, Vector2(36, 172), "最优：4 + 1 + 4 + 1 = 10  ==>  ans = 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, blue_ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Sample 2 handwritten block (+1.1 deg tilt)
	draw_set_transform(Vector2(130, 448), deg_to_rad(1.1), Vector2.ONE)
	draw_rect(Rect2(0, 0, 770, 224), Color(0.14, 0.34, 0.68, 0.05), true)
	draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(770, -3), Vector2(767, 224), Vector2(3, 222), Vector2(0, 0)]), Color(0.20, 0.35, 0.62, 0.40), 2.0)
	draw_string(FONT_HAND_BOLD, Vector2(22, 42), "样例 #2 推演：", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, blue_ink)
	draw_string(FONT_HAND, Vector2(36, 84), "n = 3, m = 15  :  #1(1,7)  #2(2,3)  #3(3,1)", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, ink)
	draw_string(FONT_HAND, Vector2(36, 126), "各买 1 颗 #1,#2 + 6 颗 #3 = 1 + 2 + 12 = 15", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, pencil)
	draw_string(FONT_HAND_BOLD, Vector2(36, 170), "ans = 8   (贪心：留最小成对 xᵢ + yᵢ！)", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, blue_ink)
	draw_string(FONT_HAND, Vector2(36, 206), "按 xᵢ 升序前缀枚举买 1 颗的情况……", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, pencil)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Special properties & crossed-out trial equations (generous spacing, +-1.0..1.3 deg tilt, pure math symbols)
	_draw_hand(FONT_HAND_BOLD, Vector2(128, 718), -1.1, "特殊性质 & 思路推演：", 29, ink)
	_draw_hand(FONT_HAND, Vector2(146, 770), 1.0, "性质 A (xᵢ = yᵢ)：直接 ⌊m / min(xᵢ)⌋", 25, pencil)
	_draw_hand(FONT_HAND, Vector2(142, 820), -1.2, "性质 B (xᵢ ≥ yᵢ)：首对 + 重复最小成对", 25, pencil)

	# Crossed-out wrong DP attempt (+1.3 deg)
	draw_set_transform(Vector2(146, 882), deg_to_rad(1.3), Vector2.ONE)
	draw_string(FONT_HAND, Vector2(0, 0), "dp[i][j] = max(dp[i-1][j], dp[i][j-w] + 1)  ✗ m ≤ 10¹⁸ 爆空间！", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, pencil)
	draw_line(Vector2(-8, -8), Vector2(560, 4), red_ink, 2.5)
	draw_line(Vector2(-4, 2), Vector2(552, -10), red_ink, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	_draw_hand(FONT_HAND, Vector2(146, 946), -1.2, "只差最后一步证明……再检查一下边界条件！", 26, blue_ink)

	# --- STATE 2 (Verse 2 Reality Pain, t >= 115.0): Red 107 / 108 & 4-problem breakdown & stab holes ---
	if _t >= 115.0:
		_draw_hand(FONT_HAND_BOLD, Vector2(142, 1024), -1.2, "candy: 70    sale: 28    tree: 4    query: 5", 28, ink)
		_draw_hand(FONT_HAND, Vector2(144, 1076), 1.3, "只差一分……为什么是 70……", 29, red_ink)

		# Target "107" positioned cleanly at UV (0.62, 0.66) => (635, 955)
		var center_107 := Vector2(635.0, 955.0)
		draw_set_transform(center_107, -0.04, Vector2.ONE)
		draw_arc(Vector2.ZERO, 120.0, 0.14, TAU - 0.18, 48, red_ink, 6.5)
		draw_arc(Vector2(3, -2), 114.0, 0.5, TAU - 0.4, 42, Color(0.78, 0.11, 0.13, 0.48), 2.8)
		draw_string(FONT_HAND_BOLD, Vector2(-102, 34), "107", HORIZONTAL_ALIGNMENT_LEFT, -1, 112, red_ink)
		draw_line(Vector2(-108, 58), Vector2(114, 54), red_ink, 5.5)
		draw_line(Vector2(-96, 70), Vector2(106, 66), red_ink, 3.2)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		_draw_hand(FONT_HAND_BOLD, Vector2(540, 1126), 1.4, "/ 108   (-1 分)", 34, red_ink)
		_draw_hand(FONT_HAND_BOLD, Vector2(140, 1222), -1.2, "湖北二等奖线：108", 32, pencil)
		_draw_hand(FONT_HAND, Vector2(142, 1280), 1.2, "O(n log n) 正解  vs  O(n²) 暴力遗憾", 26, pencil)
		_draw_hand(FONT_HAND, Vector2(140, 1352), -1.0, "2025.12.13 · 差一分，也是从头再来的一分", 28, ink)

		_draw_stab_holes(center_107)


func _draw_stab_holes(center_107: Vector2) -> void:
	var stabs := [
		{"time": 141.25, "offset": Vector2(-24.0, -14.0), "r": 26.0, "seed": 1.1},
		{"time": 142.35, "offset": Vector2(28.0, 8.0), "r": 32.0, "seed": 2.4},
		{"time": 143.45, "offset": Vector2(-8.0, 26.0), "r": 38.0, "seed": 3.7},
		{"time": 144.65, "offset": Vector2(4.0, 0.0), "r": 84.0, "seed": 5.2},
	]
	for st in stabs:
		var st_t: float = float(st["time"])
		if _t < st_t:
			continue
		var grow := clampf((_t - st_t) / 0.14, 0.0, 1.0)
		var pos: Vector2 = center_107 + (st["offset"] as Vector2)
		var radius: float = float(st["r"]) * (0.25 + 0.75 * grow)
		var seed_val: float = float(st["seed"])

		for k in 9:
			var ang := seed_val + float(k) * TAU / 9.0 + sin(seed_val * float(k + 1)) * 0.25
			var p1 := pos + Vector2(cos(ang), sin(ang)) * (radius * 0.7)
			var p2 := pos + Vector2(cos(ang), sin(ang)) * (radius * 1.75)
			draw_line(p1, p2, Color(0.18, 0.14, 0.12, 0.65 * grow), 2.8)

		var pts := PackedVector2Array()
		var outer_pts := PackedVector2Array()
		var n_seg := 14
		for i in n_seg:
			var a := float(i) / float(n_seg) * TAU
			var jag := 1.0 + 0.28 * sin(a * 5.0 + seed_val * 3.0) + 0.14 * cos(a * 7.0 - seed_val)
			pts.append(pos + Vector2(cos(a), sin(a)) * (radius * jag))
			outer_pts.append(pos + Vector2(cos(a), sin(a)) * (radius * (jag + 0.18)))

		draw_colored_polygon(outer_pts, Color(0.76, 0.71, 0.62, 0.92 * grow))
		draw_colored_polygon(pts, Color(0.03, 0.03, 0.05, 0.98 * grow))
		draw_polyline(pts, Color(0.10, 0.08, 0.07, 0.9), 3.0, true)
