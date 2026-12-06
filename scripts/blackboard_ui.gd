extends Control

const FONT_HAND := preload("res://assets/fonts/LXGWWenKai-Regular.ttf")
const FONT_HAND_BOLD := preload("res://assets/fonts/LXGWWenKai-Medium.ttf")
const FONT_CODE := preload("res://assets/fonts/code_font.tres")

var _t: float = 0.0


func _ready() -> void:
	apply_state(0.0)


func apply_state(t: float) -> void:
	_t = t
	queue_redraw()


func _draw() -> void:
	var w := 1280.0
	var h := 720.0

	# Chalkboard slate green background + wooden frame
	draw_rect(Rect2(0, 0, w, h), Color(0.075, 0.165, 0.115, 1.0), true)
	# Subtle chalk smudge gradient bands
	draw_rect(Rect2(40, 40, w - 80, h - 80), Color(0.11, 0.22, 0.16, 0.42), true)
	draw_rect(Rect2(0, 0, w, h), Color(0.28, 0.19, 0.11, 1.0), false, 24.0)
	draw_rect(Rect2(14, 14, w - 28, h - 28), Color(0.55, 0.42, 0.26, 0.45), false, 3.0)

	var chalk_white := Color(0.93, 0.95, 0.91, 0.92)
	var chalk_yellow := Color(0.98, 0.88, 0.52, 0.95)
	var chalk_blue := Color(0.60, 0.86, 0.98, 0.92)
	var chalk_pink := Color(0.98, 0.66, 0.64, 0.90)

	if _t < 100.0:
		# Verse 1 Flashback: "写暴力多得分"
		draw_string(FONT_HAND, Vector2(96, 152), "NOIP 考前冲刺提醒", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, chalk_blue)
		draw_string(FONT_HAND_BOLD, Vector2(96, 286), "写暴力多得分", HORIZONTAL_ALIGNMENT_LEFT, -1, 96, chalk_yellow)
		draw_line(Vector2(96, 314), Vector2(720, 314), chalk_yellow, 5.0)
		draw_line(Vector2(96, 326), Vector2(680, 326), Color(0.98, 0.88, 0.52, 0.45), 2.5)

		draw_string(FONT_HAND, Vector2(104, 412), "• 先拿稳每一档部分分，暴力 + 特殊性质优先写完", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, chalk_white)
		draw_string(FONT_HAND, Vector2(104, 478), "• 对拍检查边界，绝不留遗憾！", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, chalk_white)
		draw_string(FONT_CODE, Vector2(104, 566), "candy: 70   |   sale: 28   |   tree: 4   |   query: 5   =>  107?", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, chalk_pink)
	else:
		# Verse 2 Reality: "NOIP2025 试题分析"
		draw_string(FONT_HAND_BOLD, Vector2(82, 128), "NOIP2025 试题分析", HORIZONTAL_ALIGNMENT_LEFT, -1, 68, chalk_yellow)
		draw_line(Vector2(82, 150), Vector2(1190, 150), Color(0.93, 0.95, 0.91, 0.45), 3.0)

		var cols := [
			["T1 candy", "糖果店", "成对 min(x+y) 贪心", "70 -> 100", chalk_blue],
			["T2 sale", "组合边界", "排序 + 贡献统计", "28 -> 60+", chalk_white],
			["T3 tree", "树形构造", "性质推演 + 子树DP", "4 -> 40+", chalk_white],
			["T4 query", "区间查询", "结构优化 / 离线", "5 -> 30+", chalk_pink],
		]
		for i in cols.size():
			var c: Array = cols[i]
			var cx := 82.0 + float(i) * 282.0
			draw_rect(Rect2(cx, 184, 264, 250), Color(0.05, 0.11, 0.08, 0.45), true)
			draw_rect(Rect2(cx, 184, 264, 250), Color(0.75, 0.85, 0.78, 0.35), false, 2.0)
			draw_string(FONT_CODE, Vector2(cx + 18, 228), str(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c[4])
			draw_string(FONT_HAND_BOLD, Vector2(cx + 18, 276), str(c[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, chalk_yellow)
			draw_string(FONT_HAND, Vector2(cx + 18, 328), str(c[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, chalk_white)
			draw_string(FONT_CODE, Vector2(cx + 18, 396), str(c[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, chalk_blue)

		# Coach quote fading in smoothly around 135.2 -> 139.9
		var quote_alpha := clampf((_t - 134.8) / 1.2, 0.25, 1.0)
		var q_box := Rect2(82, 476, 1110, 160)
		draw_rect(q_box, Color(0.04, 0.09, 0.06, 0.75 * quote_alpha), true)
		draw_rect(q_box, Color(0.98, 0.88, 0.52, 0.65 * quote_alpha), false, 2.5)
		draw_string(FONT_HAND_BOLD, Vector2(114, 526), "教练：", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.98, 0.88, 0.52, quote_alpha))
		draw_string(FONT_HAND, Vector2(114, 578), "“没事，今年题目确实比较难，继续努力，争取明年取得更好的成绩！”", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.98, 0.92, quote_alpha))
