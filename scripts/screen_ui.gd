extends Control

const CUTOFF_JSON_PATH := "res://assets/web_refs/noi_2025_cutoff.json"
const PROBLEM_MD_PATH := "res://assets/web_refs/luogu_P14635.md"
const FONT_UI_REG := preload("res://assets/fonts/SourceHanSansCN-Regular.otf")
const FONT_UI_BOLD := preload("res://assets/fonts/SourceHanSansCN-Bold.otf")
const FONT_CODE := preload("res://assets/fonts/code_font.tres")

const INK_PRIMARY := Color(0.122, 0.137, 0.161) # #1F2329
const INK_DARK := Color(0.075, 0.090, 0.118)    # #13171E
const AC_GREEN := Color(0.176, 0.604, 0.278)    # #2D9A47 matte Luogu AC green

var _t: float = 0.0
var _cutoff_rows: Array = []
var _cutoff_summary: String = "NOIP2025全国一等奖、二等奖、三等奖的基准分数线分别为137分、108分和86分。"
var _p14635_desc: String = "小 X 开了一家糖果店，售卖 n 种糖果，第 i 种第奇数颗 x_i 元、第偶数颗 y_i 元。m 元最多买多少颗？"

var _bg_rect: ColorRect
var _pages: Dictionary = {}
var _chrome_bars: Dictionary = {}
var _tab_btns: Dictionary = {}

var _toast_panel: PanelContainer
var _toast_cta_btn: PanelContainer
var _toast_cta_hl: ColorRect
var _desktop_hero_box: Control
var _cspsj_url_lbl: Label
var _cspsj_body_root: Control
var _cspsj_query_box: Control
var _score_btn: PanelContainer
var _modal_backdrop: ColorRect
var _score_modal: PanelContainer
var _score_btn_highlight: ColorRect

var _noi_body_root: Control
var _noi_scroll_container: Control
var _noi_table_vbox: VBoxContainer
var _noi_hubei_callout: PanelContainer
var _split_overlay: Control
var _split_tex_vp: SubViewport
var _split_intact_rect: TextureRect
var _split_shatter_canvas: _SplitShatterCanvas
var _split_shards_root: Node2D
var _split_shards: Array[Dictionary] = []
var _accepted_ripple_canvas: _AcceptedRippleCanvas

var _luogu_wait_canvas: _LuoguJudgeCanvas
var _luogu_problem_box: Control
var _luogu_problem_card: PanelContainer
var _luogu_code_box: Control
var _luogu_code_label: Label
var _odt_list_box: Control

var _cal_3d_container: SubViewportContainer
var _cal_3d_vp: SubViewport
var _cal_cur_vp: SubViewport
var _cal_next_vp: SubViewport
var _cal_cur_sheet: _CalendarSheetCanvas
var _cal_next_sheet: _CalendarSheetCanvas
var _cal_base_mesh: MeshInstance3D
var _cal_flip_pivot: Node3D
var _cal_front_mat: StandardMaterial3D
var _cal_back_mat: StandardMaterial3D
var _cal_base_mat: StandardMaterial3D
var _cal_last_cur_m: int = -1
var _cal_last_next_m: int = -1
var _reg_backdrop: ColorRect
var _reg_card: PanelContainer
var _reg_stage_badge: Label
var _reg_title_lbl: Label
var _reg_date_lbl: Label
var _reg_cta_btn: PanelContainer
var _reg_cta_lbl: Label
var _reg_info_pill: PanelContainer
var _reg_info_lbl: Label

var _score26_panel: PanelContainer
var _score26_title: Label

var _calm_code_label: Label
var _outro_tab_107: PanelContainer
var _outro_tab_close_hl: ColorRect
var _outro_close_box: Control
var _outro_new_tab: PanelContainer
var _outro_new_tab_lbl: Label
var _outro_new_tab_close: Control
var _outro_107_body: Control
var _outro_editor_panel: Control
var _outro_line_no_lbl: Label
var _outro_code_label: Label

var _cursor_root: Node2D
var _cursor_shadow: Polygon2D
var _cursor_body: Polygon2D
var _cursor_outline: Line2D
var _cursor_ripple: _CursorRippleCanvas


func _ready() -> void:
	_load_data()
	_build_ui()
	apply_state(0.0)


func _load_data() -> void:
	if FileAccess.file_exists(CUTOFF_JSON_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CUTOFF_JSON_PATH))
		if parsed is Dictionary:
			var paras: Array = parsed.get("paragraphs", [])
			for p in paras:
				if str(p).contains("基准分数线"):
					_cutoff_summary = str(p)
					break
			var tables: Array = parsed.get("tables", [])
			if not tables.is_empty() and tables[0] is Array:
				for r in tables[0]:
					if r is Array and r.size() >= 7:
						_cutoff_rows.append(r)
	if FileAccess.file_exists(PROBLEM_MD_PATH):
		var md := FileAccess.get_file_as_string(PROBLEM_MD_PATH)
		for ln in md.split("\n"):
			if ln.begins_with("小 X 开了一家糖果店"):
				_p14635_desc = ln.strip_edges()
				break


func _make_style(bg: Color, radius: int = 12, border_w: int = 0, border_col: Color = Color.TRANSPARENT, pad_h: int = 18, pad_v: int = 12, shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	if border_w > 0:
		sb.set_border_width_all(border_w)
		sb.border_color = border_col
	if shadow > 0:
		sb.shadow_size = shadow
		sb.shadow_color = Color(0.02, 0.04, 0.10, 0.24)
		sb.shadow_offset = Vector2(0, 6)
	return sb


func _make_lbl(txt: String, sz: int = 32, col: Color = Color.WHITE, font_role: String = "ui_reg", align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f: Font = FONT_UI_REG
	if font_role == "ui_bold":
		f = FONT_UI_BOLD
	elif font_role == "code":
		f = FONT_CODE
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func _make_page(key: String, bg: Color) -> Control:
	var c := Control.new()
	c.name = key
	c.set_anchors_preset(PRESET_FULL_RECT)
	c.visible = false
	var r := ColorRect.new()
	r.set_anchors_preset(PRESET_FULL_RECT)
	r.color = bg
	c.add_child(r)
	add_child(c)
	_pages[key] = c
	return c


func _get_ui_center(ctrl: Control) -> Vector2:
	if ctrl == null:
		return Vector2(960, 540)
	if ctrl.is_visible_in_tree() and ctrl.size.x > 1.0 and ctrl.size.y > 1.0:
		return ctrl.get_global_rect().get_center()
	var sz := ctrl.size if ctrl.size.x > 1.0 else ctrl.custom_minimum_size
	var p := ctrl.position + sz * 0.5
	var cur := ctrl.get_parent()
	while cur != null and cur is Control and cur != self:
		var c := cur as Control
		p = c.position + c.pivot_offset + (p - c.pivot_offset) * c.scale
		cur = cur.get_parent()
	return p


func _build_chrome(parent: Control, key: String, url: String, tab_title: String, light: bool = true, prev_tab_title: String = "", next_tab_title: String = "") -> Label:
	var top := PanelContainer.new()
	top.position = Vector2(0, 0)
	top.size = Vector2(1920, 138)
	top.add_theme_stylebox_override("panel", _make_style(Color(0.91, 0.93, 0.96) if light else Color(0.10, 0.12, 0.17), 0, 0, Color.TRANSPARENT, 22, 10))
	parent.add_child(top)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	top.add_child(vbox)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 14)
	vbox.add_child(tab_bar)

	var dots := _make_lbl("●  ●  ●", 20, Color(0.54, 0.59, 0.68) if light else Color(0.45, 0.50, 0.60), "code")
	dots.custom_minimum_size = Vector2(114, 44)
	tab_bar.add_child(dots)

	if not prev_tab_title.is_empty():
		var ptab := PanelContainer.new()
		ptab.custom_minimum_size = Vector2(410, 48)
		ptab.add_theme_stylebox_override("panel", _make_style(Color(0.84, 0.87, 0.92) if light else Color(0.12, 0.15, 0.21), 10, 1, Color(0.76, 0.80, 0.87), 18, 6))
		tab_bar.add_child(ptab)
		ptab.add_child(_make_lbl(prev_tab_title, 21, Color(0.32, 0.37, 0.46) if light else Color(0.62, 0.68, 0.78), "ui_reg"))
		_tab_btns[key + ":prev"] = ptab

	var tab := PanelContainer.new()
	tab.custom_minimum_size = Vector2(600, 50)
	tab.add_theme_stylebox_override("panel", _make_style(Color.WHITE if light else Color(0.16, 0.20, 0.28), 12, 1, Color(0.80, 0.84, 0.90) if light else Color(0.28, 0.34, 0.45), 22, 6))
	tab_bar.add_child(tab)
	tab.add_child(_make_lbl(tab_title, 24, INK_DARK if light else Color(0.92, 0.95, 1.0), "ui_bold"))
	_tab_btns[key + ":cur"] = tab

	if not next_tab_title.is_empty():
		var ntab := PanelContainer.new()
		ntab.custom_minimum_size = Vector2(390, 48)
		ntab.add_theme_stylebox_override("panel", _make_style(Color(0.84, 0.87, 0.92) if light else Color(0.12, 0.15, 0.21), 10, 1, Color(0.76, 0.80, 0.87), 18, 6))
		tab_bar.add_child(ntab)
		ntab.add_child(_make_lbl(next_tab_title, 21, Color(0.28, 0.34, 0.44) if light else Color(0.66, 0.72, 0.82), "ui_reg", HORIZONTAL_ALIGNMENT_CENTER))
		_tab_btns[key + ":next"] = ntab

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 18)
	vbox.add_child(nav_row)
	nav_row.add_child(_make_lbl("←   →   ↻", 27, INK_PRIMARY if light else Color(0.62, 0.68, 0.78), "code"))

	var url_panel := PanelContainer.new()
	url_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	url_panel.custom_minimum_size = Vector2(1620, 54)
	url_panel.add_theme_stylebox_override("panel", _make_style(Color.WHITE if light else Color(0.06, 0.08, 0.12), 26, 2, Color(0.76, 0.80, 0.88) if light else Color(0.22, 0.28, 0.38), 24, 6))
	nav_row.add_child(url_panel)
	var ul := _make_lbl("🔒  " + url, 24, Color(0.10, 0.28, 0.16) if light else Color(0.65, 0.88, 0.74), "code")
	url_panel.add_child(ul)

	var prog_bg := ColorRect.new()
	prog_bg.position = Vector2(0, 134)
	prog_bg.size = Vector2(1920, 4)
	prog_bg.color = Color(0.10, 0.48, 0.98, 0.0)
	parent.add_child(prog_bg)
	_chrome_bars[key] = prog_bg
	return ul


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(PRESET_FULL_RECT)
	_bg_rect.color = Color(0.04, 0.06, 0.10)
	add_child(_bg_rect)

	_build_desktop_page()
	_build_cspsj_page()
	_build_noi_page()
	_build_luogu_wait_page()
	_build_problem_page()
	_build_calendar_page()
	_build_score26_page()
	_build_accepted_page()
	_build_calm_code_page()
	_build_outro_page()

	_cursor_ripple = _CursorRippleCanvas.new()
	_cursor_ripple.set_anchors_preset(PRESET_FULL_RECT)
	_cursor_ripple.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_cursor_ripple)

	# Standard OS solid arrow cursor built with Polygon2D + 2px black outline + subtle shadow
	var arrow_pts := PackedVector2Array([
		Vector2(0, 0), Vector2(0, 42), Vector2(10, 32),
		Vector2(19, 50), Vector2(26, 47), Vector2(17, 29), Vector2(30, 29)
	])
	_cursor_root = Node2D.new()
	add_child(_cursor_root)

	_cursor_shadow = Polygon2D.new()
	_cursor_shadow.position = Vector2(3, 4)
	_cursor_shadow.polygon = arrow_pts
	_cursor_shadow.color = Color(0.0, 0.0, 0.0, 0.35)
	_cursor_root.add_child(_cursor_shadow)

	_cursor_body = Polygon2D.new()
	_cursor_body.polygon = arrow_pts
	_cursor_body.color = Color.WHITE
	_cursor_root.add_child(_cursor_body)

	_cursor_outline = Line2D.new()
	_cursor_outline.points = arrow_pts
	_cursor_outline.closed = true
	_cursor_outline.width = 2.2
	_cursor_outline.default_color = Color(0.02, 0.02, 0.04, 1.0)
	_cursor_outline.joint_mode = Line2D.LINE_JOINT_SHARP
	_cursor_root.add_child(_cursor_outline)


func _build_desktop_page() -> void:
	var p := _make_page("desktop", Color(0.04, 0.06, 0.11))

	var topbar := PanelContainer.new()
	topbar.position = Vector2(0, 0)
	topbar.size = Vector2(1920, 60)
	topbar.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.10, 0.17, 0.95), 0, 0, Color.TRANSPARENT, 30, 6))
	p.add_child(topbar)
	var tb_hb := HBoxContainer.new()
	topbar.add_child(tb_hb)
	tb_hb.add_child(_make_lbl("LAB-07  ·  NOIP ARCH WORKSTATION", 24, Color(0.68, 0.78, 0.96), "code"))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb_hb.add_child(spacer)
	tb_hb.add_child(_make_lbl("2025-12-13   16:42", 24, Color(0.88, 0.94, 1.0), "code"))

	var icons := [
		["VS Code", Color(0.14, 0.56, 0.96), Vector2(66, 118)],
		["candy.cpp", Color(0.24, 0.78, 0.54), Vector2(66, 250)],
		["noi_notes.md", Color(0.92, 0.62, 0.24), Vector2(66, 382)],
	]
	for ic in icons:
		var card := PanelContainer.new()
		card.position = ic[2]
		card.size = Vector2(306, 102)
		card.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.12, 0.20, 0.90), 16, 2, Color(0.24, 0.36, 0.56, 0.50), 20, 14, 10))
		p.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 18)
		card.add_child(hb)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(16, 52)
		dot.color = ic[1]
		hb.add_child(dot)
		hb.add_child(_make_lbl(ic[0], 27, Color(0.90, 0.94, 1.0), "code"))

	_desktop_hero_box = Control.new()
	_desktop_hero_box.set_anchors_preset(PRESET_FULL_RECT)
	p.add_child(_desktop_hero_box)

	var date_lbl := _make_lbl("2025.12.13", 156, Color(0.92, 0.96, 1.0, 0.98), "code", HORIZONTAL_ALIGNMENT_CENTER)
	date_lbl.position = Vector2(360, 280)
	date_lbl.size = Vector2(1200, 195)
	_desktop_hero_box.add_child(date_lbl)
	var sub_lbl := _make_lbl("湖北省竞赛机房  ·  信息学联赛成绩公布日", 34, Color(0.70, 0.80, 0.95), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	sub_lbl.position = Vector2(360, 472)
	sub_lbl.size = Vector2(1200, 54)
	_desktop_hero_box.add_child(sub_lbl)

	_toast_panel = PanelContainer.new()
	_toast_panel.position = Vector2(390, 615)
	_toast_panel.size = Vector2(1140, 210)
	_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.14, 0.24, 0.96), 20, 3, Color(0.96, 0.64, 0.24), 34, 24, 22))
	p.add_child(_toast_panel)
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 24)
	_toast_panel.add_child(thb)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	thb.add_child(vb)
	vb.add_child(_make_lbl("CCF NOI 官网公告  ·  2025.12.13", 28, Color(0.98, 0.74, 0.34), "ui_bold"))
	vb.add_child(_make_lbl("NOIP2025 公布分数线了！请登录报名系统查询成绩。", 34, Color.WHITE, "ui_reg"))

	_toast_cta_btn = PanelContainer.new()
	_toast_cta_btn.custom_minimum_size = Vector2(226, 78)
	_toast_cta_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toast_cta_btn.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.48, 0.96), 14, 0, Color.TRANSPARENT, 22, 12, 8))
	thb.add_child(_toast_cta_btn)
	_toast_cta_hl = ColorRect.new()
	_toast_cta_hl.color = Color(1.0, 0.96, 0.78, 0.0)
	_toast_cta_btn.add_child(_toast_cta_hl)
	_toast_cta_btn.add_child(_make_lbl("前往查分  →", 30, Color.WHITE, "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))


func _build_cspsj_page() -> void:
	var p := _make_page("cspsj", Color(0.95, 0.97, 0.99))
	p.pivot_offset = Vector2(960, 540)
	_cspsj_url_lbl = _build_chrome(p, "cspsj", "https://cspsjtest.noi.cn/page/comp/login.html", "NOI 全国信息学奥林匹克竞赛报名系统", true, "", "CCF NOI 官网分数线  +")

	_cspsj_body_root = Control.new()
	_cspsj_body_root.set_anchors_preset(PRESET_FULL_RECT)
	p.add_child(_cspsj_body_root)

	var nav := PanelContainer.new()
	nav.position = Vector2(0, 138)
	nav.size = Vector2(1920, 102)
	nav.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.28, 0.64), 0, 0, Color.TRANSPARENT, 54, 18))
	_cspsj_body_root.add_child(nav)
	var nhb := HBoxContainer.new()
	nav.add_child(nhb)
	nhb.add_child(_make_lbl("CCF NOI  全国信息学奥林匹克竞赛", 36, Color.WHITE, "ui_bold"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nhb.add_child(sp)
	nhb.add_child(_make_lbl("考生：HB-XXXX  |  湖北省", 28, Color(0.88, 0.94, 1.0), "code"))

	# Query view (5..19.7)
	_cspsj_query_box = Control.new()
	_cspsj_query_box.position = Vector2(150, 294)
	_cspsj_query_box.size = Vector2(1620, 700)
	_cspsj_body_root.add_child(_cspsj_query_box)

	var card := PanelContainer.new()
	card.size = Vector2(1620, 390)
	card.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 20, 2, Color(0.80, 0.85, 0.92), 48, 38, 16))
	_cspsj_query_box.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	card.add_child(vb)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 20)
	vb.add_child(status_row)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _make_style(Color(0.88, 0.95, 1.0), 20, 2, Color(0.18, 0.50, 0.92), 20, 6))
	status_row.add_child(pill)
	pill.add_child(_make_lbl("已公布成绩", 24, Color(0.08, 0.36, 0.82), "ui_bold"))
	status_row.add_child(_make_lbl("考区：湖北省   |   考试日期：2025-11-29", 28, INK_PRIMARY, "ui_reg"))

	vb.add_child(_make_lbl("2025年全国青少年信息学奥林匹克联赛 (NOIP2025)", 44, INK_DARK, "ui_bold"))
	vb.add_child(_make_lbl("点击下方按钮查看各题评测得分与申诉状态", 28, INK_PRIMARY, "ui_reg"))

	_score_btn = PanelContainer.new()
	_score_btn.position = Vector2(48, 267)
	_score_btn.size = Vector2(390, 87)
	_score_btn.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.44, 0.94), 14, 0, Color.TRANSPARENT, 30, 14, 12))
	_cspsj_query_box.add_child(_score_btn)
	_score_btn_highlight = ColorRect.new()
	_score_btn_highlight.color = Color(1.0, 0.95, 0.72, 0.0)
	_score_btn.add_child(_score_btn_highlight)
	_score_btn.add_child(_make_lbl("成绩与申诉", 36, Color.WHITE, "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))

	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.03, 0.05, 0.10, 0.58)
	_modal_backdrop.visible = false
	p.add_child(_modal_backdrop)

	_score_modal = _build_score_modal_card()
	p.add_child(_score_modal)


func _build_score_modal_card() -> PanelContainer:
	var modal := PanelContainer.new()
	modal.position = Vector2(210, 220)
	modal.size = Vector2(1500, 705)
	modal.pivot_offset = Vector2(750, 352)
	modal.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 24, 3, Color(0.14, 0.42, 0.88), 50, 42, 30))

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 32)
	modal.add_child(mv)

	var m_hdr := HBoxContainer.new()
	mv.add_child(m_hdr)
	m_hdr.add_child(_make_lbl("NOIP2025 个人成绩单（湖北省）", 44, INK_DARK, "ui_bold"))
	var m_sp := Control.new()
	m_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_hdr.add_child(m_sp)
	m_hdr.add_child(_make_lbl("HB-XXXX", 30, INK_PRIMARY, "code"))

	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 30)
	mv.add_child(grid)
	var probs := [
		["T1  candy", "70", Color(0.08, 0.52, 0.28), Color(0.92, 0.98, 0.95)],
		["T2  sale", "28", Color(0.76, 0.40, 0.06), Color(0.99, 0.96, 0.91)],
		["T3  tree", "4", Color(0.76, 0.14, 0.16), Color(0.99, 0.94, 0.94)],
		["T4  query", "5", Color(0.76, 0.14, 0.16), Color(0.99, 0.94, 0.94)],
	]
	for pr in probs:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(288, 228)
		pc.add_theme_stylebox_override("panel", _make_style(pr[3], 18, 2, Color(0.78, 0.83, 0.90), 20, 24, 6))
		grid.add_child(pc)
		var pvb := VBoxContainer.new()
		pvb.alignment = BoxContainer.ALIGNMENT_CENTER
		pvb.add_theme_constant_override("separation", 12)
		pc.add_child(pvb)
		pvb.add_child(_make_lbl(pr[0], 30, INK_PRIMARY, "code", HORIZONTAL_ALIGNMENT_CENTER))
		pvb.add_child(_make_lbl(pr[1], 84, pr[2], "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))

	var tot_box := PanelContainer.new()
	tot_box.custom_minimum_size = Vector2(1240, 188)
	tot_box.add_theme_stylebox_override("panel", _make_style(Color(0.99, 0.93, 0.93), 20, 3, Color(0.84, 0.14, 0.16), 36, 26))
	mv.add_child(tot_box)
	tot_box.add_child(_make_lbl("总分：107  分", 92, Color(0.76, 0.08, 0.12), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))
	return modal


func _build_noi_page() -> void:
	var p := _make_page("noi", Color(0.96, 0.97, 0.98))
	_build_chrome(p, "noi", "https://www.noi.cn/xw/2025-12-13/854070.shtml", "NOIP2025评奖规则与获奖分数线 - CCF NOI官网", true, "NOI 全国信息学奥林匹克竞赛报名系统", "提交记录 R19402580 - 洛谷")

	_noi_body_root = Control.new()
	_noi_body_root.set_anchors_preset(PRESET_FULL_RECT)
	p.add_child(_noi_body_root)

	var banner := PanelContainer.new()
	banner.position = Vector2(0, 138)
	banner.size = Vector2(1920, 148)
	banner.add_theme_stylebox_override("panel", _make_style(Color(0.64, 0.11, 0.14), 0, 0, Color.TRANSPARENT, 60, 20))
	_noi_body_root.add_child(banner)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 10)
	banner.add_child(bvb)
	bvb.add_child(_make_lbl("NOIP2025 评奖规则与各省获奖分数线公告", 42, Color.WHITE, "ui_bold"))
	bvb.add_child(_make_lbl("首页  >  新闻公告  >  " + _cutoff_summary, 24, Color(1.0, 0.94, 0.90), "ui_reg"))

	var sticky_hdr := _make_table_row(["省份", "一等线", "人数", "二等线", "人数", "三等线", "人数"], true, false, 0)
	sticky_hdr.position = Vector2(68, 308)
	sticky_hdr.size = Vector2(1158, 66)
	_noi_body_root.add_child(sticky_hdr)

	var clip := Control.new()
	clip.position = Vector2(68, 380)
	clip.size = Vector2(1185, 664)
	clip.clip_contents = true
	_noi_body_root.add_child(clip)
	_noi_scroll_container = Control.new()
	clip.add_child(_noi_scroll_container)

	_noi_table_vbox = VBoxContainer.new()
	_noi_table_vbox.add_theme_constant_override("separation", 6)
	_noi_scroll_container.add_child(_noi_table_vbox)

	for idx in _cutoff_rows.size():
		var r: Array = _cutoff_rows[idx]
		var prov := str(r[0])
		_noi_table_vbox.add_child(_make_table_row(r, false, prov == "湖北", idx))

	_noi_hubei_callout = PanelContainer.new()
	_noi_hubei_callout.position = Vector2(1290, 320)
	_noi_hubei_callout.size = Vector2(564, 594)
	_noi_hubei_callout.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 22, 3, Color(0.84, 0.14, 0.16), 42, 36, 20))
	_noi_body_root.add_child(_noi_hubei_callout)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 26)
	_noi_hubei_callout.add_child(cvb)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", _make_style(Color(0.99, 0.92, 0.92), 18, 2, Color(0.88, 0.22, 0.22), 18, 8))
	cvb.add_child(badge)
	badge.add_child(_make_lbl("湖北省分数线聚焦", 34, Color(0.76, 0.10, 0.12), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))
	cvb.add_child(_make_lbl("一等奖分数线：137", 34, INK_PRIMARY, "ui_reg"))
	cvb.add_child(_make_lbl("二等奖分数线：108", 52, Color(0.80, 0.10, 0.12), "ui_bold"))
	cvb.add_child(_make_lbl("你的总分：107", 52, INK_DARK, "ui_bold"))
	var gap_p := PanelContainer.new()
	gap_p.add_theme_stylebox_override("panel", _make_style(Color(0.84, 0.14, 0.16), 14, 0, Color.TRANSPARENT, 24, 16))
	cvb.add_child(gap_p)
	gap_p.add_child(_make_lbl("仅差  1  分 ……", 48, Color.WHITE, "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))

	_split_overlay = Control.new()
	_split_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_split_overlay.visible = false
	p.add_child(_split_overlay)

	# Deep dark abyss void revealed cleanly as 24 glass shards fracture and fall away
	var split_back := ColorRect.new()
	split_back.set_anchors_preset(PRESET_FULL_RECT)
	split_back.color = Color(0.02, 0.025, 0.05)
	_split_overlay.add_child(split_back)

	_split_tex_vp = SubViewport.new()
	_split_tex_vp.size = Vector2i(1920, 1080)
	_split_tex_vp.msaa_2d = Viewport.MSAA_4X
	_split_tex_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_split_overlay.add_child(_split_tex_vp)

	var vp_root := Control.new()
	vp_root.size = Vector2(1920, 1080)
	_split_tex_vp.add_child(vp_root)
	var left_r := ColorRect.new()
	left_r.position = Vector2(0, 0)
	left_r.size = Vector2(954, 1080)
	left_r.color = Color(0.10, 0.04, 0.06)
	vp_root.add_child(left_r)
	var l_title := _make_lbl("你的总分", 52, Color(0.96, 0.78, 0.78), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	l_title.position = Vector2(0, 285); l_title.size = Vector2(954, 75)
	vp_root.add_child(l_title)
	var l_num := _make_lbl("107", 264, Color(1.0, 0.30, 0.32), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	l_num.position = Vector2(0, 390); l_num.size = Vector2(954, 300)
	vp_root.add_child(l_num)

	var right_r := ColorRect.new()
	right_r.position = Vector2(966, 0)
	right_r.size = Vector2(954, 1080)
	right_r.color = Color(0.05, 0.08, 0.15)
	vp_root.add_child(right_r)
	var r_title := _make_lbl("湖北二等线", 52, Color(0.80, 0.88, 1.0), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	r_title.position = Vector2(0, 285); r_title.size = Vector2(954, 75)
	right_r.add_child(r_title)
	var r_num := _make_lbl("108", 264, Color(0.94, 0.97, 1.0), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	r_num.position = Vector2(0, 390); r_num.size = Vector2(954, 300)
	right_r.add_child(r_num)

	var crack := ColorRect.new()
	crack.position = Vector2(954, 0)
	crack.size = Vector2(12, 1080)
	crack.color = Color(0.95, 0.20, 0.24)
	vp_root.add_child(crack)

	_split_intact_rect = TextureRect.new()
	_split_intact_rect.set_anchors_preset(PRESET_FULL_RECT)
	_split_intact_rect.texture = _split_tex_vp.get_texture()
	_split_intact_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_split_overlay.add_child(_split_intact_rect)

	_split_shards_root = Node2D.new()
	_split_shards_root.visible = false
	_split_overlay.add_child(_split_shards_root)

	# 4 cols x 3 rows = 24 non-overlapping UV-mapped Polygon2D glass shards aligned with crack hubs (505, 535) & (960, 525)
	var grid_pts: Array[Array] = [
		[Vector2(0, 0), Vector2(465, 0), Vector2(960, 0), Vector2(1465, 0), Vector2(1920, 0)],
		[Vector2(0, 445), Vector2(505, 535), Vector2(960, 525), Vector2(1415, 505), Vector2(1920, 465)],
		[Vector2(0, 795), Vector2(455, 765), Vector2(960, 795), Vector2(1445, 755), Vector2(1920, 805)],
		[Vector2(0, 1080), Vector2(510, 1080), Vector2(960, 1080), Vector2(1420, 1080), Vector2(1920, 1080)],
	]
	var split_tex := _split_tex_vp.get_texture()
	var idx_s := 0
	for r_i in 3:
		for c_i in 4:
			var p00: Vector2 = grid_pts[r_i][c_i]
			var p10: Vector2 = grid_pts[r_i][c_i + 1]
			var p01: Vector2 = grid_pts[r_i + 1][c_i]
			var p11: Vector2 = grid_pts[r_i + 1][c_i + 1]
			var tris: Array = [[p00, p10, p11], [p00, p11, p01]] if ((r_i + c_i) % 2 == 0) else [[p00, p10, p01], [p10, p11, p01]]
			for tri in tris:
				var ctr: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
				var local_pts := PackedVector2Array([tri[0] - ctr, tri[1] - ctr, tri[2] - ctr])
				var uv_pts := PackedVector2Array([tri[0], tri[1], tri[2]])
				var poly := Polygon2D.new()
				poly.texture = split_tex
				poly.polygon = local_pts
				poly.uv = uv_pts
				poly.position = ctr
				_split_shards_root.add_child(poly)

				var bevel := Line2D.new()
				bevel.points = local_pts
				bevel.closed = true
				bevel.width = 1.6
				bevel.default_color = Color(1.0, 0.88, 0.90, 0.58)
				poly.add_child(bevel)

				var h1 := fposmod(sin(float(idx_s + 1) * 19.73) * 43758.5, 1.0)
				var h2 := fposmod(sin(float(idx_s + 1) * 47.19) * 29314.2, 1.0)
				var hub := Vector2(505, 535) if ctr.x < 780.0 else Vector2(960, 525)
				var dir := (ctr - hub).normalized()
				var delay := clampf(ctr.distance_to(hub) / 1700.0 * 0.08, 0.0, 0.08)
				_split_shards.append({
					"poly": poly,
					"ctr": ctr,
					"vx": dir.x * lerpf(180.0, 460.0, h1) + (h2 - 0.5) * 90.0,
					"vy0": lerpf(-160.0, 140.0, h2) + dir.y * 85.0,
					"g": lerpf(2650.0, 3450.0, h1),
					"ang": (1.0 if idx_s % 2 == 0 else -1.0) * lerpf(1.2, 3.8, h2),
					"delay": delay,
				})
				idx_s += 1

	_split_shatter_canvas = _SplitShatterCanvas.new()
	_split_shatter_canvas.set_anchors_preset(PRESET_FULL_RECT)
	_split_shatter_canvas.mouse_filter = MOUSE_FILTER_IGNORE
	_split_overlay.add_child(_split_shatter_canvas)


func _make_table_row(cols: Array, is_hdr: bool, highlight: bool, idx: int) -> PanelContainer:
	var row := PanelContainer.new()
	row.custom_minimum_size = Vector2(1158, 66)
	var bg := Color(0.14, 0.24, 0.42) if is_hdr else (Color(1.0, 0.91, 0.87) if highlight else (Color.WHITE if idx % 2 == 0 else Color(0.96, 0.97, 0.99)))
	var bw := 4 if highlight else 1
	var bc := Color(0.90, 0.16, 0.14) if highlight else Color(0.82, 0.86, 0.92)
	row.add_theme_stylebox_override("panel", _make_style(bg, 8, bw, bc, 12, 6))

	var hb := HBoxContainer.new()
	row.add_child(hb)
	var widths := [180, 165, 150, 172, 150, 165, 150]
	for i in mini(cols.size(), 7):
		var col_c := Color.WHITE if is_hdr else (Color(0.76, 0.08, 0.10) if (highlight and i in [0, 3]) else INK_PRIMARY)
		var role := "ui_bold" if (is_hdr or (highlight and i in [0, 3])) else ("code" if i > 0 else "ui_reg")
		var lbl := _make_lbl(str(cols[i]), 32 if highlight else (29 if is_hdr else 28), col_c, role, HORIZONTAL_ALIGNMENT_CENTER)
		lbl.custom_minimum_size = Vector2(widths[i], 50)
		hb.add_child(lbl)
	return row


func _build_luogu_wait_page() -> void:
	var p := _make_page("luogu_judge", Color(0.04, 0.08, 0.18))
	_luogu_wait_canvas = _LuoguJudgeCanvas.new()
	_luogu_wait_canvas.set_anchors_preset(PRESET_FULL_RECT)
	_luogu_wait_canvas.setup(FONT_UI_REG, FONT_UI_BOLD, FONT_CODE)
	p.add_child(_luogu_wait_canvas)


func _build_problem_page() -> void:
	var p := _make_page("problem", Color(0.96, 0.97, 0.99))

	_luogu_problem_box = Control.new()
	_luogu_problem_box.set_anchors_preset(PRESET_FULL_RECT)
	p.add_child(_luogu_problem_box)
	_build_chrome(_luogu_problem_box, "problem", "https://www.luogu.com.cn/problem/P14635", "P14635 [NOIP2025] 糖果店 - 洛谷", true, "提交记录 R19402580 - 洛谷")

	_luogu_problem_card = PanelContainer.new()
	_luogu_problem_card.position = Vector2(102, 180)
	_luogu_problem_card.size = Vector2(1716, 822)
	_luogu_problem_card.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 20, 2, Color(0.80, 0.85, 0.92), 54, 42, 18))
	_luogu_problem_box.add_child(_luogu_problem_card)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 28)
	_luogu_problem_card.add_child(pvb)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 24)
	pvb.add_child(title_row)
	title_row.add_child(_make_lbl("P14635 [NOIP2025] 糖果店", 52, INK_DARK, "ui_bold"))
	var diff_tag := PanelContainer.new()
	diff_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	diff_tag.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.56, 0.34), 20, 0, Color.TRANSPARENT, 22, 6))
	title_row.add_child(diff_tag)
	diff_tag.add_child(_make_lbl("普及+/提高", 26, Color.WHITE, "ui_bold"))

	var desc := _make_lbl(_p14635_desc, 34, INK_PRIMARY, "ui_reg")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(1590, 102)
	pvb.add_child(desc)

	var samp_box := PanelContainer.new()
	samp_box.add_theme_stylebox_override("panel", _make_style(Color(0.95, 0.97, 1.0), 14, 2, Color(0.80, 0.86, 0.94), 30, 24))
	pvb.add_child(samp_box)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 14)
	samp_box.add_child(svb)
	svb.add_child(_make_lbl("样例 #1:   2 10 / 4 1 / 3 3   =>   4", 35, Color(0.08, 0.30, 0.68), "code"))
	svb.add_child(_make_lbl("样例 #2:   3 15 / 1 7 / 2 3 / 3 1   =>   8", 35, Color(0.08, 0.30, 0.68), "code"))
	pvb.add_child(_make_lbl("数据范围：1 <= n <= 10^5, 1 <= m <= 10^18, 特殊性质 A/B", 30, INK_PRIMARY, "code"))

	# Rapid code scrolling box
	_luogu_code_box = Control.new()
	_luogu_code_box.set_anchors_preset(PRESET_FULL_RECT)
	p.add_child(_luogu_code_box)
	var c_bg := ColorRect.new()
	c_bg.set_anchors_preset(PRESET_FULL_RECT)
	c_bg.color = Color(0.06, 0.08, 0.12)
	_luogu_code_box.add_child(c_bg)
	var c_tab := PanelContainer.new()
	c_tab.position = Vector2(0, 0)
	c_tab.size = Vector2(1920, 82)
	c_tab.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.13, 0.19), 0, 0, Color.TRANSPARENT, 36, 14))
	_luogu_code_box.add_child(c_tab)
	c_tab.add_child(_make_lbl("candy.cpp   —   NOIP2025 T1   |   C++17 -O2", 30, Color(0.80, 0.88, 1.0), "code"))
	_luogu_code_label = _make_lbl("", 33, Color(0.88, 0.93, 1.0), "code")
	_luogu_code_label.position = Vector2(66, 118)
	_luogu_code_box.add_child(_luogu_code_label)

	# Bridge 2025.10.5 ODT training problem list
	_odt_list_box = Control.new()
	_odt_list_box.set_anchors_preset(PRESET_FULL_RECT)
	p.add_child(_odt_list_box)
	var obg := ColorRect.new()
	obg.set_anchors_preset(PRESET_FULL_RECT)
	obg.color = Color(0.95, 0.97, 1.0)
	_odt_list_box.add_child(obg)
	_build_chrome(_odt_list_box, "odt", "https://www.luogu.com.cn/training/20251005", "2025.10.5 机房日常训练题单 - 洛谷", true)

	var hdr_pill := PanelContainer.new()
	hdr_pill.position = Vector2(84, 162)
	hdr_pill.size = Vector2(1752, 108)
	hdr_pill.add_theme_stylebox_override("panel", _make_style(Color(0.90, 0.96, 1.0), 18, 3, Color(0.08, 0.58, 0.92), 36, 18, 8))
	_odt_list_box.add_child(hdr_pill)
	hdr_pill.add_child(_make_lbl("2025.10.5 下午 · 机房日常题单   |   初次邂逅：《末日时在做什么？》与 珂朵莉树", 34, Color(0.04, 0.24, 0.48), "ui_bold"))

	var items := [
		["CF896C", "Willem, Chtholly and Seniorious", "ODT", true, "区间推平 1 l r v · 颜色段均摊"],
		["P2787", "语文1（chin1）- 理理思维", "ODT", true, "区间赋值 + 字符统计"],
		["P5350", "序列", "ODT", true, "维护区间操作与推平"],
		["P4979", "矿洞：坍塌", "ODT", true, "区间推平与颜色连通性判定"],
	]
	for i in items.size():
		var it: Array = items[i]
		var card := PanelContainer.new()
		card.position = Vector2(84, 300 + float(i) * 174)
		card.size = Vector2(1752, 144)
		var is_odt: bool = it[3]
		card.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 18, 3 if (i == 0) else 2, Color(0.05, 0.65, 0.95) if (i == 0) else Color(0.82, 0.86, 0.92), 36, 20, 12 if i == 0 else 6))
		_odt_list_box.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 30)
		card.add_child(hb)
		var l_id := _make_lbl(str(it[0]), 38, Color(0.10, 0.20, 0.38), "code")
		l_id.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(l_id)
		var l_title := _make_lbl(str(it[1]), 36, INK_DARK, "ui_bold")
		l_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(l_title)
		var tag_p := PanelContainer.new()
		tag_p.custom_minimum_size = Vector2(165, 60)
		tag_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag_p.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.62, 0.94) if is_odt else Color(0.28, 0.46, 0.72), 26, 0, Color.TRANSPARENT, 20, 6))
		hb.add_child(tag_p)
		tag_p.add_child(_make_lbl(str(it[2]), 30, Color.WHITE, "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))
		var l_sub := _make_lbl(str(it[4]), 28, INK_PRIMARY, "ui_reg")
		l_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(l_sub)


func _build_calendar_page() -> void:
	var p := _make_page("calendar", Color(0.032, 0.052, 0.100))

	# Offscreen 2D sheet texture SubViewports (rendered on demand when month changes)
	_cal_cur_vp = SubViewport.new()
	_cal_cur_vp.size = Vector2i(1024, 960)
	_cal_cur_vp.transparent_bg = false
	_cal_cur_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	p.add_child(_cal_cur_vp)
	_cal_cur_sheet = _CalendarSheetCanvas.new()
	_cal_cur_sheet.set_anchors_preset(PRESET_FULL_RECT)
	_cal_cur_sheet.setup(FONT_UI_BOLD, FONT_UI_REG, FONT_CODE)
	_cal_cur_vp.add_child(_cal_cur_sheet)

	_cal_next_vp = SubViewport.new()
	_cal_next_vp.size = Vector2i(1024, 960)
	_cal_next_vp.transparent_bg = false
	_cal_next_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	p.add_child(_cal_next_vp)
	_cal_next_sheet = _CalendarSheetCanvas.new()
	_cal_next_sheet.set_anchors_preset(PRESET_FULL_RECT)
	_cal_next_sheet.setup(FONT_UI_BOLD, FONT_UI_REG, FONT_CODE)
	_cal_next_vp.add_child(_cal_next_sheet)

	# Isolated 3D SubViewport for true perspective desk-calendar page flip
	_cal_3d_container = SubViewportContainer.new()
	_cal_3d_container.set_anchors_preset(PRESET_FULL_RECT)
	_cal_3d_container.stretch = true
	p.add_child(_cal_3d_container)

	_cal_3d_vp = SubViewport.new()
	_cal_3d_vp.size = Vector2i(1920, 1080)
	_cal_3d_vp.own_world_3d = true
	_cal_3d_vp.msaa_3d = Viewport.MSAA_4X
	_cal_3d_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cal_3d_container.add_child(_cal_3d_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.032, 0.052, 0.105)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.38, 0.56)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	_cal_3d_vp.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-44.0, 26.0, 0.0)
	key_light.light_color = Color(1.0, 0.96, 0.90)
	key_light.light_energy = 1.65
	key_light.shadow_enabled = true
	key_light.shadow_bias = 0.004
	key_light.shadow_normal_bias = 0.012
	_cal_3d_vp.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
	rim_light.light_color = Color(0.54, 0.74, 1.0)
	rim_light.light_energy = 0.65
	_cal_3d_vp.add_child(rim_light)

	var cam := Camera3D.new()
	cam.position = Vector3(0.14, 0.24, 1.72)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.05, 0.0), Vector3.UP)
	cam.fov = 38.0
	_cal_3d_vp.add_child(cam)

	# Matte studio tabletop
	var desk := MeshInstance3D.new()
	var dm := PlaneMesh.new()
	dm.size = Vector2(5.0, 4.0)
	desk.mesh = dm
	desk.position = Vector3(0.0, -0.34, 0.0)
	var desk_mat := StandardMaterial3D.new()
	desk_mat.albedo_color = Color(0.042, 0.068, 0.125)
	desk_mat.roughness = 0.88
	desk_mat.metallic_specular = 0.15
	desk.material_override = desk_mat
	_cal_3d_vp.add_child(desk)

	# Tilted A-frame easel root
	var easel := Node3D.new()
	easel.position = Vector3(0.0, -0.02, 0.0)
	easel.rotation_degrees.x = -13.0
	_cal_3d_vp.add_child(easel)

	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.075, 0.115, 0.205)
	board_mat.roughness = 0.72
	board_mat.metallic = 0.12

	var front_board := MeshInstance3D.new()
	var fbm := BoxMesh.new()
	fbm.size = Vector3(0.70, 0.66, 0.018)
	front_board.mesh = fbm
	front_board.position = Vector3(0.0, 0.0, 0.0)
	front_board.material_override = board_mat
	easel.add_child(front_board)

	var back_leg := MeshInstance3D.new()
	var blm := BoxMesh.new()
	blm.size = Vector3(0.68, 0.66, 0.016)
	back_leg.mesh = blm
	back_leg.position = Vector3(0.0, 0.0, -0.14)
	back_leg.rotation_degrees.x = 26.0
	back_leg.material_override = board_mat
	easel.add_child(back_leg)

	# Paper block thickness behind active calendar sheet
	var pad_stack := MeshInstance3D.new()
	var psm := BoxMesh.new()
	psm.size = Vector3(0.624, 0.584, 0.014)
	pad_stack.mesh = psm
	pad_stack.position = Vector3(0.0, -0.012, 0.016)
	var stack_mat := StandardMaterial3D.new()
	stack_mat.albedo_color = Color(0.84, 0.82, 0.78)
	stack_mat.roughness = 0.88
	pad_stack.material_override = stack_mat
	easel.add_child(pad_stack)

	# Stationary sheet (current month at rest, next month during flip)
	_cal_base_mesh = MeshInstance3D.new()
	var bqm := QuadMesh.new()
	bqm.size = Vector2(0.62, 0.58)
	_cal_base_mesh.mesh = bqm
	_cal_base_mesh.position = Vector3(0.0, -0.012, 0.024)
	_cal_base_mat = StandardMaterial3D.new()
	_cal_base_mat.albedo_texture = _cal_cur_vp.get_texture()
	_cal_base_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cal_base_mat.roughness = 0.82
	_cal_base_mat.metallic_specular = 0.14
	_cal_base_mesh.material_override = _cal_base_mat
	easel.add_child(_cal_base_mesh)

	# 9 metallic twin-wire binder rings anchored along the top hinge axis (y = +0.278)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.76, 0.82, 0.90)
	ring_mat.metallic = 0.88
	ring_mat.roughness = 0.22
	var ring_mesh := TorusMesh.new()
	ring_mesh.outer_radius = 0.024
	ring_mesh.inner_radius = 0.017
	ring_mesh.rings = 18
	ring_mesh.ring_segments = 10
	for r_i in 9:
		var rx := -0.25 + float(r_i) * (0.50 / 8.0)
		for wire_off in [-0.005, 0.005]:
			var ring := MeshInstance3D.new()
			ring.mesh = ring_mesh
			ring.position = Vector3(rx + wire_off, 0.278, 0.022)
			ring.rotation_degrees.z = 90.0
			ring.material_override = ring_mat
			easel.add_child(ring)

	# Top-hinged 3D flipping page pivot (rotates 0 -> -175 deg around X over top rings)
	_cal_flip_pivot = Node3D.new()
	_cal_flip_pivot.position = Vector3(0.0, 0.278, 0.026)
	_cal_flip_pivot.visible = false
	easel.add_child(_cal_flip_pivot)

	var fqm := QuadMesh.new()
	fqm.size = Vector2(0.62, 0.58)
	var front_sheet := MeshInstance3D.new()
	front_sheet.mesh = fqm
	front_sheet.position = Vector3(0.0, -0.290, 0.002)
	front_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_cal_front_mat = StandardMaterial3D.new()
	_cal_front_mat.albedo_texture = _cal_cur_vp.get_texture()
	_cal_front_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cal_front_mat.roughness = 0.82
	_cal_front_mat.metallic_specular = 0.14
	front_sheet.material_override = _cal_front_mat
	_cal_flip_pivot.add_child(front_sheet)

	var back_sheet := MeshInstance3D.new()
	back_sheet.mesh = fqm
	back_sheet.position = Vector3(0.0, -0.290, -0.001)
	back_sheet.rotation_degrees.y = 180.0
	back_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cal_back_mat = StandardMaterial3D.new()
	_cal_back_mat.albedo_color = Color(0.87, 0.85, 0.80)
	_cal_back_mat.roughness = 0.88
	_cal_back_mat.metallic_specular = 0.12
	back_sheet.material_override = _cal_back_mat
	_cal_flip_pivot.add_child(back_sheet)

	_reg_backdrop = ColorRect.new()
	_reg_backdrop.set_anchors_preset(PRESET_FULL_RECT)
	_reg_backdrop.color = Color(0.02, 0.04, 0.09, 0.64)
	_reg_backdrop.visible = false
	p.add_child(_reg_backdrop)

	_reg_card = PanelContainer.new()
	_reg_card.position = Vector2(530, 290)
	_reg_card.size = Vector2(860, 500)
	_reg_card.pivot_offset = Vector2(430, 250)
	_reg_card.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 24, 3, Color(0.14, 0.44, 0.90), 0, 0, 32))
	_reg_card.visible = false
	p.add_child(_reg_card)

	var inner := Control.new()
	inner.custom_minimum_size = Vector2(860, 500)
	_reg_card.add_child(inner)

	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(860, 74)
	top_bar.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.28, 0.62), 0, 0, Color.TRANSPARENT, 36, 12))
	inner.add_child(top_bar)
	_reg_stage_badge = _make_lbl("CCF NOI 全国青少年信息学竞赛报名中心", 26, Color(0.92, 0.96, 1.0), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	top_bar.add_child(_reg_stage_badge)

	_reg_title_lbl = _make_lbl("2026 省选", 68, INK_DARK, "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	_reg_title_lbl.position = Vector2(40, 124)
	_reg_title_lbl.size = Vector2(780, 96)
	inner.add_child(_reg_title_lbl)

	_reg_date_lbl = _make_lbl("比赛时间：2026.03", 34, Color(0.26, 0.33, 0.46), "ui_reg", HORIZONTAL_ALIGNMENT_CENTER)
	_reg_date_lbl.position = Vector2(40, 232)
	_reg_date_lbl.size = Vector2(780, 54)
	inner.add_child(_reg_date_lbl)

	_reg_cta_btn = PanelContainer.new()
	_reg_cta_btn.position = Vector2(230, 344)
	_reg_cta_btn.size = Vector2(400, 88)
	_reg_cta_btn.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.42, 0.92), 16, 0, Color.TRANSPARENT, 24, 12, 12))
	inner.add_child(_reg_cta_btn)
	_reg_cta_lbl = _make_lbl("立即报名", 38, Color.WHITE, "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	_reg_cta_btn.add_child(_reg_cta_lbl)

	_reg_info_pill = PanelContainer.new()
	_reg_info_pill.position = Vector2(140, 350)
	_reg_info_pill.size = Vector2(580, 76)
	_reg_info_pill.visible = false
	_reg_info_pill.add_theme_stylebox_override("panel", _make_style(Color(0.92, 0.95, 0.99), 18, 2, Color(0.68, 0.77, 0.89), 24, 12))
	inner.add_child(_reg_info_pill)
	_reg_info_lbl = _make_lbl("2026.11 · 目标锁定   （距离报名开启尚早）", 28, Color(0.24, 0.34, 0.50), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER)
	_reg_info_pill.add_child(_reg_info_lbl)


func _build_score26_page() -> void:
	var p := _make_page("score26", Color(0.02, 0.035, 0.075))
	_score26_panel = PanelContainer.new()
	_score26_panel.position = Vector2(270, 170)
	_score26_panel.size = Vector2(1380, 735)
	_score26_panel.add_theme_stylebox_override("panel", _make_style(Color(0.035, 0.065, 0.140, 0.88), 22, 2, Color(0.28, 0.86, 1.0, 0.78), 50, 42, 24))
	p.add_child(_score26_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 32)
	_score26_panel.add_child(mv)
	_score26_title = _make_lbl("NOIP2026  //  未来残影（湖北省）", 46, Color(0.66, 0.94, 1.0), "code")
	mv.add_child(_score26_title)

	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 30)
	mv.add_child(grid)
	var probs := [
		["T1  chord", "100", Color(0.42, 0.96, 1.0)],
		["T2  brave", "36", Color(0.55, 0.82, 1.0)],
		["T3  bird", "8", Color(0.70, 0.76, 0.92)],
		["T4  bomb", "0", Color(0.62, 0.65, 0.78)],
	]
	for pr in probs:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(285, 225)
		pc.add_theme_stylebox_override("panel", _make_style(Color(0.055, 0.095, 0.195, 0.84), 16, 2, Color(0.32, 0.68, 0.95, 0.55), 20, 24, 6))
		grid.add_child(pc)
		var pvb := VBoxContainer.new()
		pvb.alignment = BoxContainer.ALIGNMENT_CENTER
		pvb.add_theme_constant_override("separation", 12)
		pc.add_child(pvb)
		pvb.add_child(_make_lbl(pr[0], 30, Color(0.76, 0.88, 1.0), "code", HORIZONTAL_ALIGNMENT_CENTER))
		pvb.add_child(_make_lbl(pr[1], 82, pr[2], "code", HORIZONTAL_ALIGNMENT_CENTER))

	var tot := PanelContainer.new()
	tot.custom_minimum_size = Vector2(1230, 192)
	tot.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.10, 0.21, 0.82), 18, 2, Color(1.0, 0.34, 0.48, 0.72), 36, 26))
	mv.add_child(tot)
	tot.add_child(_make_lbl("TOTAL  //  144 ?", 88, Color(0.86, 0.96, 1.0), "code", HORIZONTAL_ALIGNMENT_CENTER))


func _build_accepted_page() -> void:
	var p := _make_page("accepted", Color(0.022, 0.095, 0.058))
	_accepted_ripple_canvas = _AcceptedRippleCanvas.new()
	_accepted_ripple_canvas.set_anchors_preset(PRESET_FULL_RECT)
	_accepted_ripple_canvas.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(_accepted_ripple_canvas)

	var glow := PanelContainer.new()
	glow.position = Vector2(440, 325)
	glow.size = Vector2(1040, 330)
	glow.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.17, 0.10, 0.96), 20, 4, Color(0.176, 0.68, 0.34, 0.95), 40, 32, 24))
	p.add_child(glow)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	glow.add_child(vb)
	vb.add_child(_make_lbl("Accepted", 132, Color(0.32, 0.88, 0.50), "code", HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_make_lbl("100 分  ·  继续向前，不认输", 38, Color(0.90, 0.98, 0.93), "ui_bold", HORIZONTAL_ALIGNMENT_CENTER))


func _build_calm_code_page() -> void:
	var p := _make_page("calm_code", Color(0.06, 0.09, 0.14))
	var bar := PanelContainer.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1920, 84)
	bar.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.13, 0.20), 0, 0, Color.TRANSPARENT, 38, 14))
	p.add_child(bar)
	bar.add_child(_make_lbl("odt_solution.cpp   —   Dawn Steady Build", 32, Color(0.60, 0.88, 0.98), "code"))
	_calm_code_label = _make_lbl("", 36, Color(0.88, 0.95, 0.99), "code")
	_calm_code_label.position = Vector2(84, 132)
	p.add_child(_calm_code_label)


func _build_outro_page() -> void:
	var p := _make_page("outro", Color(0.06, 0.08, 0.13))
	var bar := PanelContainer.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1920, 86)
	bar.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.12, 0.18), 0))
	p.add_child(bar)

	_outro_tab_107 = PanelContainer.new()
	_outro_tab_107.position = Vector2(30, 12)
	_outro_tab_107.size = Vector2(585, 62)
	_outro_tab_107.pivot_offset = Vector2(0, 31)
	_outro_tab_107.add_theme_stylebox_override("panel", _make_style(Color(0.96, 0.98, 1.0), 12, 2, Color(0.76, 0.82, 0.90), 0, 0))
	p.add_child(_outro_tab_107)
	var tab_inner := Control.new()
	tab_inner.custom_minimum_size = Vector2(585, 62)
	_outro_tab_107.add_child(tab_inner)
	var tab_title := _make_lbl("NOIP2025 成绩单 (107分)", 27, INK_DARK, "ui_bold")
	tab_title.position = Vector2(24, 0)
	tab_title.size = Vector2(486, 62)
	tab_inner.add_child(tab_title)

	_outro_close_box = Control.new()
	_outro_close_box.position = Vector2(516, 9)
	_outro_close_box.size = Vector2(44, 44)
	tab_inner.add_child(_outro_close_box)
	_outro_tab_close_hl = ColorRect.new()
	_outro_tab_close_hl.set_anchors_preset(PRESET_FULL_RECT)
	_outro_tab_close_hl.color = Color(0.88, 0.24, 0.28, 0.0)
	_outro_close_box.add_child(_outro_tab_close_hl)
	var close_icon := _VectorCloseIcon.new()
	close_icon.set_anchors_preset(PRESET_FULL_RECT)
	close_icon.setup(Color(0.24, 0.28, 0.38))
	_outro_close_box.add_child(close_icon)

	_outro_new_tab = PanelContainer.new()
	_outro_new_tab.position = Vector2(636, 12)
	_outro_new_tab.size = Vector2(315, 62)
	_outro_new_tab.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.19, 0.29), 12, 2, Color(0.32, 0.56, 0.84), 22, 6))
	p.add_child(_outro_new_tab)
	var ntab_hb := HBoxContainer.new()
	ntab_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ntab_hb.add_theme_constant_override("separation", 12)
	_outro_new_tab.add_child(ntab_hb)
	_outro_new_tab_lbl = _make_lbl("+  main.cpp", 28, Color(0.78, 0.92, 1.0), "code")
	ntab_hb.add_child(_outro_new_tab_lbl)
	var ntab_sp := Control.new()
	ntab_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ntab_hb.add_child(ntab_sp)
	_outro_new_tab_close = _VectorCloseIcon.new()
	_outro_new_tab_close.custom_minimum_size = Vector2(36, 36)
	_outro_new_tab_close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(_outro_new_tab_close as _VectorCloseIcon).setup(Color(0.76, 0.86, 0.98))
	_outro_new_tab_close.visible = false
	ntab_hb.add_child(_outro_new_tab_close)

	# Unified CCF NOI 2025 score view matching the opening portal (contrasts against calm dark main.cpp)
	_outro_107_body = Control.new()
	_outro_107_body.position = Vector2(0, 86)
	_outro_107_body.size = Vector2(1920, 994)
	p.add_child(_outro_107_body)

	var o_bg := ColorRect.new()
	o_bg.set_anchors_preset(PRESET_FULL_RECT)
	o_bg.color = Color(0.95, 0.97, 0.99)
	_outro_107_body.add_child(o_bg)

	var url_strip := PanelContainer.new()
	url_strip.position = Vector2(0, 0)
	url_strip.size = Vector2(1920, 62)
	url_strip.add_theme_stylebox_override("panel", _make_style(Color(0.91, 0.93, 0.96), 0, 0, Color.TRANSPARENT, 30, 8))
	_outro_107_body.add_child(url_strip)
	var url_pill := PanelContainer.new()
	url_pill.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 22, 2, Color(0.76, 0.80, 0.88), 24, 4))
	url_strip.add_child(url_pill)
	url_pill.add_child(_make_lbl("🔒  https://cspsjtest.noi.cn/page/comp/score.html", 22, Color(0.10, 0.28, 0.16), "code"))

	var onav := PanelContainer.new()
	onav.position = Vector2(0, 62)
	onav.size = Vector2(1920, 96)
	onav.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.28, 0.64), 0, 0, Color.TRANSPARENT, 54, 16))
	_outro_107_body.add_child(onav)
	var onhb := HBoxContainer.new()
	onav.add_child(onhb)
	onhb.add_child(_make_lbl("CCF NOI  全国信息学奥林匹克竞赛", 34, Color.WHITE, "ui_bold"))
	var osp := Control.new()
	osp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onhb.add_child(osp)
	onhb.add_child(_make_lbl("考生：HB-XXXX  |  湖北省", 26, Color(0.88, 0.94, 1.0), "code"))

	var o_dim := ColorRect.new()
	o_dim.set_anchors_preset(PRESET_FULL_RECT)
	o_dim.color = Color(0.03, 0.05, 0.10, 0.56)
	_outro_107_body.add_child(o_dim)

	var o_modal := _build_score_modal_card()
	o_modal.position = Vector2(210, 174)
	_outro_107_body.add_child(o_modal)

	_outro_editor_panel = Control.new()
	_outro_editor_panel.position = Vector2(0, 86)
	_outro_editor_panel.size = Vector2(1920, 994)
	p.add_child(_outro_editor_panel)
	_outro_line_no_lbl = _make_lbl("1", 50, Color(0.42, 0.48, 0.60), "code")
	_outro_line_no_lbl.position = Vector2(64, 102)
	_outro_editor_panel.add_child(_outro_line_no_lbl)
	_outro_code_label = _make_lbl("", 52, Color(0.74, 0.96, 0.86), "code")
	_outro_code_label.position = Vector2(144, 102)
	_outro_editor_panel.add_child(_outro_code_label)


func _show_only(key: String) -> void:
	_show_pages([key])


func _show_pages(keys: Array) -> void:
	for k in _pages.keys():
		var c := _pages[k] as Control
		var active := keys.has(k)
		c.visible = active
		if not active:
			c.modulate = Color.WHITE
			c.scale = Vector2.ONE
	var cal_on := keys.has("calendar")
	if _cal_3d_vp:
		_cal_3d_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if cal_on else SubViewport.UPDATE_DISABLED
	if not cal_on:
		if _cal_cur_vp:
			_cal_cur_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if _cal_next_vp:
			_cal_next_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_cal_last_cur_m = -1
		_cal_last_next_m = -1


func _update_chrome_load(key: String, load_p: float, body_root: Control = null) -> void:
	if _chrome_bars.has(key):
		var bar := _chrome_bars[key] as ColorRect
		var lp := clampf(load_p, 0.0, 1.0)
		bar.size.x = 1920.0 * lp
		var a := 0.0 if (lp <= 0.0 or lp >= 0.999) else (1.0 - clampf((lp - 0.85) / 0.15, 0.0, 1.0))
		bar.color = Color(0.10, 0.50, 0.98, a)
	if body_root != null:
		body_root.modulate.a = clampf((load_p - 0.18) / 0.65, 0.0, 1.0) if load_p < 0.999 else 1.0


func _update_cal_3d(cur_m: int, next_m: int, flip_p: float) -> void:
	var cm := clampi(cur_m, 0, _CalendarSheetCanvas.MONTHS_META.size() - 1)
	var nm := clampi(next_m, 0, _CalendarSheetCanvas.MONTHS_META.size() - 1)
	if _cal_last_cur_m != cm and _cal_cur_sheet and _cal_cur_vp:
		_cal_cur_sheet.set_month(cm)
		_cal_cur_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_cal_last_cur_m = cm
	if _cal_last_next_m != nm and _cal_next_sheet and _cal_next_vp:
		_cal_next_sheet.set_month(nm)
		_cal_next_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_cal_last_next_m = nm
	var fp := clampf(flip_p, 0.0, 1.0)
	if fp > 0.001:
		_cal_base_mat.albedo_texture = _cal_next_vp.get_texture()
		var ease_f := fp * fp * (3.0 - 2.0 * fp)
		_cal_flip_pivot.visible = (fp < 0.995)
		_cal_flip_pivot.rotation_degrees.x = lerpf(0.0, -172.0, ease_f)
	else:
		_cal_base_mat.albedo_texture = _cal_cur_vp.get_texture()
		_cal_flip_pivot.visible = false
		_cal_flip_pivot.rotation_degrees.x = 0.0


func apply_state(t: float) -> void:
	_t = t
	if _split_tex_vp != null:
		_split_tex_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if (t >= 52.19 and t < 56.50) else SubViewport.UPDATE_DISABLED
	var cursor_pos := Vector2(-100, -100)
	var click_ripple := 0.0

	if t < 5.8:
		_show_only("desktop")
		var reveal := clampf((t - 3.85) / 0.85, 0.0, 1.0)
		_desktop_hero_box.modulate.a = reveal
		var slide := clampf((t - 4.05) / 0.75, 0.0, 1.0)
		var ease_s := 1.0 - pow(1.0 - slide, 3.0)
		_toast_panel.position = Vector2(390, lerpf(1110.0, 615.0, ease_s))
		_toast_panel.modulate.a = clampf((t - 3.95) / 0.55, 0.0, 1.0)
		if t >= 4.55:
			var mp := clampf((t - 4.55) / 1.05, 0.0, 1.0)
			var me := 1.0 - pow(1.0 - mp, 3.0)
			var cta_c := _get_ui_center(_toast_cta_btn)
			cursor_pos = Vector2(1420, 910).lerp(cta_c, me)
			_toast_cta_hl.color.a = 0.28 * clampf((t - 5.20) / 0.40, 0.0, 1.0)
			if t >= 5.62:
				click_ripple = clampf((t - 5.62) / 0.42, 0.0, 1.0)
		else:
			_toast_cta_hl.color.a = 0.0
	elif t < 19.70:
		if t < 6.35:
			_show_pages(["desktop", "cspsj"])
			var op := clampf((t - 5.80) / 0.48, 0.0, 1.0)
			var oe := op * op * (3.0 - 2.0 * op)
			var sc := lerpf(0.84, 1.0, oe)
			var cp := _pages["cspsj"] as Control
			cp.scale = Vector2(sc, sc)
			cp.modulate.a = oe
		else:
			_show_only("cspsj")
		var load_p := clampf((t - 5.88) / 0.82, 0.0, 1.0)
		_update_chrome_load("cspsj", load_p, _cspsj_body_root)
		_cspsj_url_lbl.text = "🔒  https://cspsjtest.noi.cn/page/comp/score.html" if t >= 14.09 else "🔒  https://cspsjtest.noi.cn/page/comp/login.html"
		_cspsj_query_box.visible = true
		var cta_c := _get_ui_center(_toast_cta_btn)
		var score_c := _get_ui_center(_score_btn)
		var cspsj_next_c := _get_ui_center(_tab_btns.get("cspsj:next") as Control)
		if t < 6.08:
			cursor_pos = cta_c
			click_ripple = clampf((t - 5.62) / 0.42, 0.0, 1.0)
		elif t < 18.65:
			var hover := clampf((t - 8.5) / 2.5, 0.0, 1.0)
			cursor_pos = cta_c.lerp(score_c, hover * hover * (3.0 - 2.0 * hover))
		else:
			var tab_mv := clampf((t - 18.65) / 0.95, 0.0, 1.0)
			cursor_pos = score_c.lerp(cspsj_next_c, tab_mv * tab_mv * (3.0 - 2.0 * tab_mv))
			if t >= 19.58:
				click_ripple = clampf((t - 19.58) / 0.40, 0.0, 1.0)
		var charge := clampf((t - 11.0) / 3.0, 0.0, 1.0)
		_score_btn_highlight.color.a = 0.25 * charge * (0.6 + 0.4 * sin(t * 7.0)) if t < 14.09 else 0.0

		if t >= 14.09:
			if t < 14.65:
				click_ripple = clampf((t - 14.09) / 0.55, 0.0, 1.0)
			_modal_backdrop.visible = true
			_score_modal.visible = true
			var pop := clampf((t - 14.09) / 0.25, 0.0, 1.0)
			var s := lerpf(0.84, 1.0, 1.0 - pow(1.0 - pop, 3.0))
			_score_modal.scale = Vector2(s, s)
			_score_modal.modulate.a = pop
		else:
			_modal_backdrop.visible = false
			_score_modal.visible = false
	elif t < 27.57 or (t >= 52.19 and t < 62.38):
		var is_split := (t >= 52.19 and t < 62.38)
		if (not is_split) and t < 20.12:
			_show_pages(["cspsj", "noi"])
			var np := clampf((t - 19.70) / 0.36, 0.0, 1.0)
			(_pages["noi"] as Control).modulate.a = np * np * (3.0 - 2.0 * np)
		else:
			_show_only("noi")
		_split_overlay.visible = is_split
		if not is_split:
			var load_n := clampf((t - 19.70) / 0.72, 0.0, 1.0)
			_update_chrome_load("noi", load_n, _noi_body_root)
			var scroll_p := clampf((t - 20.25) / 2.2, 0.0, 1.0)
			scroll_p = scroll_p * scroll_p * (3.0 - 2.0 * scroll_p)
			_noi_scroll_container.position.y = lerpf(0.0, -365.0, scroll_p)
			var pulse := 0.5 + 0.5 * sin(t * 5.0)
			_noi_hubei_callout.modulate = Color(1.0, 0.95 + 0.05 * pulse, 0.95 + 0.05 * pulse)
			var cspsj_next_c := _get_ui_center(_tab_btns.get("cspsj:next") as Control)
			var noi_next_c := _get_ui_center(_tab_btns.get("noi:next") as Control)
			if t < 20.02:
				cursor_pos = cspsj_next_c
				click_ripple = clampf((t - 19.58) / 0.40, 0.0, 1.0)
			elif t >= 26.55:
				var mv_l := clampf((t - 26.55) / 0.95, 0.0, 1.0)
				cursor_pos = Vector2(920, 200).lerp(noi_next_c, mv_l * mv_l * (3.0 - 2.0 * mv_l))
				if t >= 27.48:
					click_ripple = clampf((t - 27.48) / 0.40, 0.0, 1.0)
		else:
			_update_chrome_load("noi", 1.0, _noi_body_root)
			_split_shatter_canvas.set_time(t)
			if t < 53.69:
				_split_intact_rect.visible = true
				_split_shards_root.visible = false
				if t >= 53.55:
					var dt_j := t - 53.55
					_split_intact_rect.position = Vector2(sin(dt_j * 160.0) * 7.0, cos(dt_j * 135.0) * 5.0) * exp(-dt_j * 10.0)
				else:
					_split_intact_rect.position = Vector2.ZERO
			else:
				_split_intact_rect.visible = false
				_split_intact_rect.position = Vector2.ZERO
				_split_shards_root.visible = true
				var base_fall := maxf(t - 53.69, 0.0)
				for s in _split_shards:
					var dt_f := maxf(base_fall - float(s["delay"]), 0.0)
					var poly: Polygon2D = s["poly"]
					var ctr: Vector2 = s["ctr"]
					poly.position = ctr + Vector2(float(s["vx"]) * dt_f, float(s["vy0"]) * dt_f + 0.5 * float(s["g"]) * dt_f * dt_f)
					poly.rotation = float(s["ang"]) * dt_f
					poly.modulate.a = 1.0 - smoothstep(0.65, 0.95, dt_f)
	elif t < 40.44 or (t >= 62.38 and t < 70.18) or (t >= 84.09 and t < 111.63) or (t >= 204.08 and t < 223.86):
		if t < 28.02:
			_show_pages(["noi", "luogu_judge"])
			var lp := clampf((t - 27.57) / 0.38, 0.0, 1.0)
			(_pages["luogu_judge"] as Control).modulate.a = lp * lp * (3.0 - 2.0 * lp)
			cursor_pos = _get_ui_center(_tab_btns.get("noi:next") as Control)
			click_ripple = clampf((t - 27.48) / 0.40, 0.0, 1.0)
		else:
			_show_only("luogu_judge")
		_luogu_wait_canvas.set_time(t)
	elif (t >= 111.63 and t < 121.95) or (t >= 223.86 and t < 231.50):
		_show_only("accepted")
		_accepted_ripple_canvas.set_time(t)
	elif t < 52.19 or (t >= 121.95 and t < 153.84):
		var is_odt := (t >= 147.32 and t < 153.84)
		var is_code := (t >= 44.15 and t < 52.19) or (t >= 121.95 and t < 147.32)
		if (not is_odt) and (not is_code) and t < 40.82:
			_show_pages(["luogu_judge", "problem"])
			var pp := clampf((t - 40.44) / 0.34, 0.0, 1.0)
			(_pages["problem"] as Control).modulate.a = pp * pp * (3.0 - 2.0 * pp)
		else:
			_show_only("problem")
		_odt_list_box.visible = is_odt
		_luogu_code_box.visible = is_code and not is_odt
		_luogu_problem_box.visible = not is_odt and not is_code
		if _luogu_problem_box.visible:
			_update_chrome_load("problem", clampf((t - 40.44) / 0.65, 0.0, 1.0), _luogu_problem_card)
		elif _odt_list_box.visible:
			_update_chrome_load("odt", clampf((t - 147.32) / 0.55, 0.0, 1.0))
		if _luogu_code_box.visible:
			var code_lines := [
				"#include <bits/stdc++.h>",
				"using namespace std;",
				"using ll = long long;",
				"",
				"// NOIP2025 T1 candy - greedy + pair swap",
				"int main() {",
				"    ios::sync_with_stdio(false);",
				"    cin.tie(nullptr);",
				"    int n; ll m;",
				"    cin >> n >> m;",
				"    vector<ll> x(n), y(n);",
				"    ll min_pair = 4e18;",
				"    for (int i = 0; i < n; ++i) {",
				"        cin >> x[i] >> y[i];",
				"        min_pair = min(min_pair, x[i] + y[i]);",
				"    }",
				"    sort(x.begin(), x.end());",
				"    ll best = (m / min_pair) * 2;",
				"    ll rem = m % min_pair;",
				"    // Try taking k cheapest odd candies first",
				"    ll pref = 0;",
				"    for (int k = 1; k <= n; ++k) {",
				"        pref += x[k - 1];",
				"        if (pref > m) break;",
				"        ll extra = ((m - pref) / min_pair) * 2;",
				"        best = max(best, (ll)k + extra);",
				"    }",
				"    // Re-checking case: mixed y_i after odd pick?",
				"    // Wait: what if x_i <= y_i vs x_i > y_i?",
				"    // Sample #1: 2 10 / 4 1 / 3 3 -> 4 (ok)",
				"    // Sample #2: 3 15 / 1 7 / 2 3 / 3 1 -> ?",
				"    // Need tighter boundary before submission",
				"    cout << best << '\\n';",
				"    return 0;",
				"}",
			]
			var seg_p := clampf((t - 44.15) / 7.8, 0.0, 1.0) if t < 60.0 else clampf((t - 120.41) / 26.5, 0.0, 1.0)
			var start_l := 9.0 if t < 60.0 else 0.0
			var end_l := float(code_lines.size())
			var line_f := lerpf(start_l, end_l, seg_p)
			var cur_line := clampi(int(line_f), 1, code_lines.size())
			var char_frac := line_f - float(int(line_f))
			var vis_rows := 20
			var top_i := maxi(0, cur_line - vis_rows)
			var caret := "|" if sin(t * 6.5) > 0.0 else ""
			var out := ""
			for idx in range(top_i, mini(code_lines.size(), top_i + vis_rows)):
				var raw: String = code_lines[idx]
				if idx + 1 < cur_line:
					out += "%2d | %s\n" % [idx + 1, raw]
				elif idx + 1 == cur_line:
					var take := clampi(int(ceil(char_frac * float(raw.length()))), 1 if seg_p < 0.99 else raw.length(), raw.length())
					var partial := raw if seg_p >= 0.99 else (raw.substr(0, take) + caret)
					out += "%2d | %s\n" % [idx + 1, partial]
			_luogu_code_label.text = out
	elif t < 83.88:
		_show_only("calendar")
		var cur_m := 0
		var next_m := 0
		var flip_p := 0.0
		var show_reg := false
		var reg_stage := 0
		var reg_done := false

		if t < 71.28:
			cur_m = 0; next_m = 1; flip_p = 0.0
		elif t < 71.88:
			cur_m = 0; next_m = 1; flip_p = (t - 71.28) / 0.60
		elif t < 72.58:
			cur_m = 1; next_m = 2; flip_p = 0.0
		elif t < 73.18:
			cur_m = 1; next_m = 2; flip_p = (t - 72.58) / 0.60
		elif t < 74.08:
			cur_m = 2; next_m = 2; flip_p = 0.0
		elif t < 77.20:
			# Stage 1: pause on 2026.02 -> 2026 省选 active registration popup
			cur_m = 2; next_m = 2; flip_p = 0.0
			show_reg = true
			reg_stage = 0
			reg_done = (t >= 75.75)
			var move_p := clampf((t - 74.35) / 1.15, 0.0, 1.0)
			cursor_pos = Vector2(1280, 820).lerp(_get_ui_center(_reg_cta_btn), 1.0 - pow(1.0 - move_p, 3.0))
			if t >= 75.75 and t < 76.25:
				click_ripple = clampf((t - 75.75) / 0.50, 0.0, 1.0)
		elif t < 79.45:
			# Stage 2 fast flip: 2026.02 -> 2026.10 across 8 pages (0.28125s each)
			var span := (t - 77.20) / (79.45 - 77.20) * 8.0
			var step_i := clampi(int(span), 0, 7)
			cur_m = 2 + step_i
			next_m = 3 + step_i
			var frac := span - float(step_i)
			flip_p = clampf((frac - 0.15) / 0.85, 0.0, 1.0)
		elif t < 79.85:
			cur_m = 10; next_m = 10; flip_p = 0.0
		elif t < 82.65:
			# Stage 2: NOIP 2026 pure Goal Preview Card (no button, no cursor, no click)
			cur_m = 10; next_m = 10; flip_p = 0.0
			show_reg = true
			reg_stage = 1
			reg_done = false
		elif t < 83.12:
			cur_m = 10; next_m = 11; flip_p = (t - 82.65) / 0.47
		else:
			cur_m = 11; next_m = 11; flip_p = 0.0

		_update_cal_3d(cur_m, next_m, flip_p)
		_reg_backdrop.visible = show_reg
		_reg_card.visible = show_reg
		if show_reg:
			var t_pop := 74.08 if reg_stage == 0 else 79.85
			var pop := clampf((t - t_pop) / 0.22, 0.0, 1.0)
			var sc := lerpf(0.88, 1.0, 1.0 - pow(1.0 - pop, 3.0))
			_reg_card.scale = Vector2(sc, sc)
			_reg_card.modulate.a = pop
			var is_preview := (reg_stage == 1)
			_reg_stage_badge.text = "CCF NOI 竞赛报名中心  ·  第一阶段" if not is_preview else "CCF NOI 赛事日历  ·  年度目标"
			_reg_title_lbl.text = "2026 省选" if not is_preview else "NOIP 2026"
			_reg_date_lbl.text = "比赛时间：2026.03" if not is_preview else "比赛时间：2026.11"
			_reg_cta_btn.visible = not is_preview
			_reg_info_pill.visible = is_preview
			_reg_info_lbl.text = "2026.11 · 目标锁定   （距离报名开启尚早）"
			if not is_preview:
				_reg_cta_lbl.text = "已报名 ✓" if reg_done else "立即报名"
				_reg_cta_btn.add_theme_stylebox_override("panel", _make_style(Color(0.082, 0.502, 0.239) if reg_done else Color(0.09, 0.42, 0.92), 16, 0, Color.TRANSPARENT, 24, 12, 12))
	elif (t >= 83.88 and t < 84.09) or (t >= 203.88 and t < 204.08):
		_show_only("score26")
		_score26_title.text = "NOIP2026  //  未来残影（湖北省）"
		var g0 := 83.88 if t < 150.0 else 203.88
		var jitter := Vector2(sin(t * 145.0) * 18.0, cos(t * 112.0) * 7.0)
		_score26_panel.position = Vector2(270, 170) + jitter
		var flick := 0.55 + 0.45 * sin((t - g0) * 95.0)
		_score26_panel.modulate = Color(0.68, 0.96, 1.0, clampf(0.55 + flick * 0.35, 0.35, 0.92))
	elif t >= 153.84 and t < 182.38:
		_show_only("calm_code")
		var odt_src := """struct Node {
    int l, r;
    mutable long long v;
    bool operator<(const Node &o) const { return l < o.l; }
};
set<Node> odt;
auto split(int pos) {
    auto it = odt.lower_bound({pos, 0, 0});
    if (it != odt.end() && it->l == pos) return it;
    --it;
    int l = it->l, r = it->r; long long v = it->v;
    odt.erase(it); odt.insert({l, pos - 1, v});
    return odt.insert({pos, r, v}).first;
}
void assign(int l, int r, long long v) {
    auto itr = split(r + 1), itl = split(l);
    odt.erase(itl, itr);
    odt.insert({l, r, v});
}"""
		var prog := clampf((t - 153.84) / 24.0, 0.15, 1.0)
		var n_chars := int(prog * float(odt_src.length()))
		_calm_code_label.text = odt_src.substr(0, n_chars) + ("|" if sin(t * 5.0) > 0.0 else "")
	elif t >= 182.38 and t < 190.19:
		# Star River segment hides monitor text so helical strips stand alone cleanly
		_show_only("calm_code")
		_calm_code_label.text = ""
	elif t >= 190.19 and t < 203.88:
		# Chorus 2 ("再把自己证明"): Calendar progression (190.19..195.20) -> Active Registration Click (195.20..201.80) -> Final Month (201.80..203.88)
		_show_only("calendar")
		var cur_m := 2
		var next_m := 11
		var flip_p := 0.0
		var show_reg2 := false
		var reg_done2 := false
		if t < 195.20:
			var span := clampf((t - 190.19) / (195.20 - 190.19), 0.0, 0.999) * 8.0
			var si := clampi(int(span), 0, 7)
			cur_m = 2 + si
			next_m = 3 + si
			flip_p = clampf((span - float(si) - 0.15) / 0.85, 0.0, 1.0)
		elif t < 201.80:
			cur_m = 10; next_m = 10; flip_p = 0.0
			show_reg2 = true
			reg_done2 = (t >= 198.45)
			var mp := clampf((t - 196.10) / 2.15, 0.0, 1.0)
			cursor_pos = Vector2(1280, 820).lerp(_get_ui_center(_reg_cta_btn), 1.0 - pow(1.0 - mp, 3.0))
			if t >= 198.45 and t < 199.05:
				click_ripple = clampf((t - 198.45) / 0.55, 0.0, 1.0)
		else:
			cur_m = 10; next_m = 11
			flip_p = clampf((t - 201.88) / 0.72, 0.0, 1.0)
		_update_cal_3d(cur_m, next_m, flip_p)
		_reg_backdrop.visible = show_reg2
		_reg_card.visible = show_reg2
		if show_reg2:
			var pop2 := clampf((t - 195.20) / 0.24, 0.0, 1.0)
			var sc2 := lerpf(0.88, 1.0, 1.0 - pow(1.0 - pop2, 3.0))
			_reg_card.scale = Vector2(sc2, sc2)
			_reg_card.modulate.a = pop2
			_reg_stage_badge.text = "CCF NOI 竞赛报名中心  ·  再次奔赴"
			_reg_title_lbl.text = "NOIP 2026"
			_reg_date_lbl.text = "比赛时间：2026.11"
			_reg_cta_btn.visible = true
			_reg_info_pill.visible = false
			_reg_cta_lbl.text = "已报名 ✓" if reg_done2 else "立即报名"
			_reg_cta_btn.add_theme_stylebox_override("panel", _make_style(Color(0.082, 0.502, 0.239) if reg_done2 else Color(0.09, 0.42, 0.92), 16, 0, Color.TRANSPARENT, 24, 12, 12))
	else:
		_show_only("outro")
		var close_p := smoothstep(237.18, 237.70, t)
		var tab_out := 1.0 - smoothstep(237.18, 237.48, t)
		_outro_tab_107.visible = (close_p < 0.995)
		_outro_tab_107.modulate.a = tab_out
		_outro_tab_107.scale = Vector2(lerpf(1.0, 0.72, close_p), 1.0)
		_outro_107_body.visible = (tab_out > 0.01)
		_outro_107_body.modulate.a = tab_out

		# Second tab ("+ main.cpp") slides smoothly leftward into Slot 1 with right-aligned "✕"
		_outro_new_tab.position.x = lerpf(636.0, 30.0, close_p)
		_outro_new_tab.size.x = lerpf(315.0, 420.0, close_p)
		var main_active := (close_p > 0.45)
		_outro_new_tab_lbl.text = "main.cpp" if main_active else "+  main.cpp"
		_outro_new_tab_close.visible = main_active
		_outro_new_tab.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.15, 0.23) if main_active else Color(0.13, 0.19, 0.29), 12, 2, Color(0.32, 0.76, 0.96) if main_active else Color(0.32, 0.56, 0.84), 20, 6))

		_outro_editor_panel.visible = (close_p > 0.20)
		_outro_editor_panel.modulate.a = smoothstep(237.28, 237.70, t)

		var hover_p := smoothstep(235.0, 236.95, t)
		_outro_tab_close_hl.color.a = 0.22 * smoothstep(236.50, 237.05, t) * (1.0 - close_p)
		if t < 237.65:
			cursor_pos = Vector2(960, 540).lerp(_get_ui_center(_outro_close_box) - Vector2(1.0, 1.5), hover_p)
			if t >= 237.15:
				click_ripple = clampf((t - 237.15) / 0.45, 0.0, 1.0)
			_outro_code_label.text = ""
		else:
			var target_str := "#include <bits/stdc++.h>"
			var typed_cnt := clampi(int((t - 238.10) / 0.12), 0, target_str.length())
			var caret := "|" if sin(t * 5.2) > 0.0 else ""
			_outro_code_label.text = target_str.substr(0, typed_cnt) + caret

		var line_count := maxi(1, _outro_code_label.text.count("\n") + 1)
		var ln_arr: Array[String] = []
		for ln_i in line_count:
			ln_arr.append(str(ln_i + 1))
		_outro_line_no_lbl.text = "\n".join(ln_arr)

	_cursor_root.visible = (cursor_pos.x >= 0.0 and cursor_pos.y >= 0.0)
	_cursor_root.position = cursor_pos
	_cursor_ripple.set_ripple(cursor_pos, click_ripple)


class _LuoguJudgeCanvas extends Control:
	var _font_ui_reg: Font
	var _font_ui_bold: Font
	var _font_code: Font
	var _t: float = 0.0

	func setup(freg: Font, fbold: Font, fcode: Font) -> void:
		_font_ui_reg = freg
		_font_ui_bold = fbold
		_font_code = fcode

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw() -> void:
		if _font_ui_reg == null:
			return
		var w := 1920.0
		var h := 1080.0

		if _t >= 62.38 and _t < 70.18:
			draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.08, 0.15), true)
			var statuses := [
				["WA", Color(0.82, 0.20, 0.22), "70 pts"],
				["TLE", Color(0.16, 0.34, 0.74), "28 pts"],
				["Waiting", Color(0.14, 0.46, 0.86), "..."],
				["AC", Color(0.176, 0.604, 0.278), "100 pts"],
				["RE", Color(0.58, 0.26, 0.78), "0 pts"],
			]
			var problems := [
				"P3372  线段树 1",
				"CF896C  ODT / 珂朵莉树",
				"P1082  同余方程",
				"P11361  NOIP2024 编辑字符串",
				"P14635  糖果店",
				"P3379  最近公共祖先 (LCA)",
				"P5350  序列",
				"P2787  语文1 (chin1)",
			]
			var offset_y := fmod((_t - 62.38) * 270.0, 123.0)
			var base_idx := int((_t - 62.38) * 270.0 / 123.0)
			for i in 9:
				var row_y := 158.0 + float(i) * 123.0 - offset_y
				var row_id := i + base_idx
				var st: Array = statuses[row_id % statuses.size()]
				var pname: String = problems[(row_id * 3 + 1) % problems.size()]
				draw_rect(Rect2(96, row_y, 1728, 102), Color(0.09, 0.14, 0.24, 0.92), true)
				draw_rect(Rect2(126, row_y + 21, 195, 60), st[1], true)
				draw_string(_font_code, Vector2(126, row_y + 63), str(st[0]), HORIZONTAL_ALIGNMENT_CENTER, 195, 34, Color.WHITE)
				draw_string(_font_ui_bold, Vector2(369, row_y + 63), "%s   #%d" % [pname, 19402500 + row_id * 7], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(0.88, 0.92, 0.98))
				draw_string(_font_code, Vector2(1500, row_y + 63), str(st[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, st[1])
			# Sticky header navbar drawn above scrolling rows to prevent text clipping
			draw_rect(Rect2(0, 0, w, 134), Color(0.045, 0.075, 0.145), true)
			draw_line(Vector2(96, 134), Vector2(1824, 134), Color(0.22, 0.36, 0.58), 2.0)
			draw_string(_font_ui_bold, Vector2(96, 98), "洛谷提交记录瀑布  ·  评测历史", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(0.88, 0.94, 1.0))
		else:
			draw_rect(Rect2(0, 0, w, h), Color(0.035, 0.068, 0.15), true)
			if _t < 42.0:
				# Dark-themed Luogu browser chrome with inactive NOI tab & active Judge tab
				draw_rect(Rect2(0, 0, w, 138), Color(0.10, 0.12, 0.17), true)
				draw_string(_font_code, Vector2(22, 46), "●  ●  ●", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.45, 0.50, 0.60))
				draw_rect(Rect2(148, 10, 410, 48), Color(0.12, 0.15, 0.21), true)
				draw_string(_font_ui_reg, Vector2(166, 42), "NOIP2025评奖规则与获奖分数线", HORIZONTAL_ALIGNMENT_LEFT, 380, 21, Color(0.62, 0.68, 0.78))
				draw_rect(Rect2(572, 10, 640, 50), Color(0.16, 0.20, 0.28), true)
				draw_string(_font_ui_bold, Vector2(594, 44), "提交记录 R19402580 - 洛谷", HORIZONTAL_ALIGNMENT_LEFT, 600, 24, Color(0.92, 0.95, 1.0))
				draw_rect(Rect2(138, 72, 1756, 54), Color(0.06, 0.08, 0.12), true)
				draw_string(_font_code, Vector2(162, 108), "🔒  https://www.luogu.com.cn/record/19402580", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.65, 0.88, 0.74))
				var load_p := clampf((_t - 27.57) / 0.75, 0.0, 1.0)
				if load_p < 0.999:
					var ba := 1.0 - clampf((load_p - 0.85) / 0.15, 0.0, 1.0)
					draw_rect(Rect2(0, 134, 1920.0 * load_p, 4), Color(0.14, 0.54, 0.98, ba), true)

				var body_a := clampf((_t - 27.70) / 0.55, 0.0, 1.0)
				draw_rect(Rect2(360, 250, 1200, 600), Color(0.07, 0.14, 0.30, 0.95 * body_a), true)
				draw_rect(Rect2(360, 250, 1200, 600), Color(0.22, 0.50, 0.96, 0.85 * body_a), false, 3.5)
				if _t < 36.40:
					var is_judging := (_t >= 30.20)
					draw_rect(Rect2(710, 326, 500, 102), Color(0.10, 0.36, 0.84, body_a), true)
					draw_string(_font_code, Vector2(710, 395), "Judging..." if is_judging else "Waiting", HORIZONTAL_ALIGNMENT_CENTER, 500, 54, Color(1, 1, 1, body_a))
					var j_txt := "正在评测测试点 #1..#14 ..." if is_judging else "正在等待编译..."
					draw_string(_font_ui_bold, Vector2(360, 548), j_txt, HORIZONTAL_ALIGNMENT_CENTER, 1200, 60, Color(0.90, 0.95, 1.0, body_a))
					var ang0 := _t * 4.5
					draw_arc(Vector2(960, 704), 52.0, ang0, ang0 + 4.2, 32, Color(0.36, 0.74, 1.0, body_a), 8.0)
				else:
					# Post-turnback ("可我还是没赢成"): settled partial verdict (NO rollback to noi)
					var settle_a := clampf((_t - 36.40) / 0.32, 0.0, 1.0)
					draw_rect(Rect2(675, 290, 570, 96), Color(0.78, 0.16, 0.20, settle_a), true)
					draw_string(_font_code, Vector2(675, 355), "Unaccepted · 70", HORIZONTAL_ALIGNMENT_CENTER, 570, 48, Color(1, 1, 1, settle_a))
					draw_string(_font_ui_bold, Vector2(390, 464), "P14635 糖果店  ·  14 AC / 6 WA  (测试点 #15..#20 Wrong Answer)", HORIZONTAL_ALIGNMENT_CENTER, 1140, 32, Color(0.98, 0.86, 0.88, settle_a))
					# 2 rows x 10 columns = 20 testpoints (first 14 AC green, last 6 WA red)
					for tp in 20:
						var row_i := tp / 10
						var col_i := tp % 10
						var tx := 498.0 + float(col_i) * 94.0
						var ty := 524.0 + float(row_i) * 92.0
						var is_ac := tp < 14
						var bc := Color(0.176, 0.604, 0.278, settle_a) if is_ac else Color(0.82, 0.20, 0.22, settle_a)
						draw_rect(Rect2(tx, ty, 78, 72), bc, true)
						draw_string(_font_code, Vector2(tx + 6.0, ty + 22.0), "#%d" % (tp + 1), HORIZONTAL_ALIGNMENT_LEFT, 68, 16, Color(1, 1, 1, 0.72 * settle_a))
						draw_string(_font_code, Vector2(tx, ty + 56.0), "AC" if is_ac else "WA", HORIZONTAL_ALIGNMENT_CENTER, 78, 28, Color(1, 1, 1, settle_a))
			else:
				draw_rect(Rect2(0, 0, w, 96), Color(0.06, 0.11, 0.22), true)
				draw_string(_font_ui_bold, Vector2(66, 63), "洛谷评测详情  ·  P14635 [NOIP2025] 糖果店", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.75, 0.86, 1.0))
				draw_rect(Rect2(360, 231, 1200, 615), Color(0.07, 0.14, 0.32, 0.95), true)
				draw_rect(Rect2(360, 231, 1200, 615), Color(0.22, 0.50, 0.96, 0.85), false, 3.5)
				draw_rect(Rect2(735, 315, 450, 102), Color(0.10, 0.36, 0.84), true)
				draw_string(_font_code, Vector2(735, 384), "Waiting", HORIZONTAL_ALIGNMENT_CENTER, 450, 56, Color.WHITE)
				draw_string(_font_ui_bold, Vector2(360, 540), "正在等待编译...", HORIZONTAL_ALIGNMENT_CENTER, 1200, 68, Color(0.90, 0.95, 1.0))
				var ang0 := _t * 4.5
				draw_arc(Vector2(960, 696), 54.0, ang0, ang0 + 4.2, 32, Color(0.36, 0.74, 1.0), 8.0)


class _CalendarSheetCanvas extends Control:
	var _font_bold: Font
	var _font_reg: Font
	var _font_code: Font
	var _month_idx: int = 0

	const MONTHS_META := [
		["2025 / 12", "DECEMBER  ·  2025", 1, 31, 13, "NOIP2025 成绩公布日"],
		["2026 / 01", "JANUARY  ·  2026", 4, 31, 0, "冬日加练  ·  基础巩固"],
		["2026 / 02", "FEBRUARY  ·  2026", 0, 28, 0, "省选前夕  ·  整装再出发"],
		["2026 / 03", "MARCH  ·  2026", 0, 31, 7, "2026 省选开赛"],
		["2026 / 04", "APRIL  ·  2026", 3, 30, 0, "春季复盘与补题"],
		["2026 / 05", "MAY  ·  2026", 5, 31, 0, "算法专题强化"],
		["2026 / 06", "JUNE  ·  2026", 1, 30, 0, "暑期模拟赛前站"],
		["2026 / 07", "JULY  ·  2026", 3, 31, 0, "盛夏集训"],
		["2026 / 08", "AUGUST  ·  2026", 6, 31, 0, "高频刷题与重构"],
		["2026 / 09", "SEPTEMBER  ·  2026", 2, 30, 0, "CSP 初赛准备"],
		["2026 / 10", "OCTOBER  ·  2026", 4, 31, 0, "十月冲刺 · NOIP 报名"],
		["2026 / 11", "NOVEMBER  ·  2026", 0, 30, 28, "NOIP 2026 决战之月"],
	]

	func setup(fbold: Font, freg: Font, fcode: Font) -> void:
		_font_bold = fbold
		_font_reg = freg
		_font_code = fcode

	func set_month(idx: int) -> void:
		_month_idx = clampi(idx, 0, MONTHS_META.size() - 1)
		queue_redraw()

	func _draw() -> void:
		if _font_bold == null:
			return
		var w := 1024.0
		var h := 960.0
		var meta: Array = MONTHS_META[_month_idx]

		# Cream cardstock background + outer border + faint ruled grain
		draw_rect(Rect2(0, 0, w, h), Color(0.925, 0.910, 0.875), true)
		draw_rect(Rect2(4, 4, w - 8, h - 8), Color(0.72, 0.68, 0.60), false, 4.0)
		draw_rect(Rect2(0, 0, w, 16), Color(0.10, 0.14, 0.24, 0.14), true)
		for i in 12:
			var gy := 125.0 + float(i) * 68.0
			draw_line(Vector2(56, gy), Vector2(w - 56, gy), Color(0.62, 0.58, 0.50, 0.12), 1.5)

		# Generous top binder punch holes clearing all text labels safely
		for r_i in 9:
			var rx_m := -0.25 + float(r_i) * (0.50 / 8.0)
			var px := ((rx_m + 0.31) / 0.62) * w
			draw_circle(Vector2(px, 38.0), 12.5, Color(0.14, 0.18, 0.26))
			draw_arc(Vector2(px, 38.0), 13.5, 0.0, TAU, 20, Color(0.60, 0.58, 0.52), 2.0)

		# Month Title & Year-Month neatly framed well below top binder holes
		draw_string(_font_code, Vector2(0, 148), str(meta[1]), HORIZONTAL_ALIGNMENT_CENTER, w, 30, Color(0.22, 0.30, 0.44))
		draw_string(_font_bold, Vector2(0, 266), str(meta[0]), HORIZONTAL_ALIGNMENT_CENTER, w, 114, Color(0.06, 0.11, 0.22))
		draw_line(Vector2(84, 310), Vector2(w - 84, 310), Color(0.70, 0.66, 0.58), 2.5)

		var wdays := ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
		var grid_x := 86.0
		var col_w := (w - 172.0) / 7.0
		for d in 7:
			var wcol := Color(0.68, 0.14, 0.14) if (d == 0 or d == 6) else Color(0.20, 0.26, 0.36)
			draw_string(_font_code, Vector2(grid_x + float(d) * col_w, 362), wdays[d], HORIZONTAL_ALIGNMENT_CENTER, col_w, 26, wcol)

		var start_wd: int = int(meta[2])
		var num_days: int = int(meta[3])
		var mark_day: int = int(meta[4])
		for day in range(1, num_days + 1):
			var cell := start_wd + (day - 1)
			var col_i := cell % 7
			var row_i := cell / 7
			var cx := grid_x + float(col_i) * col_w
			var cy := 438.0 + float(row_i) * 72.0
			if day == mark_day:
				draw_circle(Vector2(cx + col_w * 0.5, cy - 11.0), 28.0, Color(0.82, 0.14, 0.16, 0.18))
				draw_arc(Vector2(cx + col_w * 0.5, cy - 11.0), 28.0, 0.0, TAU, 32, Color(0.80, 0.14, 0.16), 3.0)
			var dcol := Color(0.76, 0.10, 0.14) if day == mark_day else (Color(0.58, 0.16, 0.16) if (col_i == 0 or col_i == 6) else Color(0.08, 0.11, 0.18))
			draw_string(_font_bold if day == mark_day else _font_reg, Vector2(cx, cy), str(day), HORIZONTAL_ALIGNMENT_CENTER, col_w, 34, dcol)

		draw_rect(Rect2(84, h - 102, w - 168, 58), Color(0.08, 0.16, 0.32, 0.10), true)
		draw_string(_font_bold, Vector2(0, h - 60), str(meta[5]), HORIZONTAL_ALIGNMENT_CENTER, w, 30, Color(0.10, 0.20, 0.40))


class _CursorRippleCanvas extends Control:
	var _pos: Vector2 = Vector2(-100, -100)
	var _ripple: float = 0.0

	func set_ripple(p: Vector2, rip: float) -> void:
		_pos = p
		_ripple = rip
		queue_redraw()

	func _draw() -> void:
		if _pos.x < 0.0 or _pos.y < 0.0:
			return
		if _ripple > 0.001 and _ripple < 0.99:
			var r := 12.0 + 64.0 * _ripple
			draw_arc(_pos, r, 0.0, TAU, 32, Color(0.35, 0.78, 1.0, 1.0 - _ripple), 4.5)


class _AcceptedRippleCanvas extends Control:
	var _t: float = 0.0

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw() -> void:
		# Active cleanly across 111.63..114.65; fades ripples out ~0.4s before 115.05 camera pullout
		if _t < 111.63 or _t > 114.68:
			return
		var fade := smoothstep(111.63, 111.88, _t) * (1.0 - smoothstep(114.25, 114.65, _t))
		if fade <= 0.004:
			return
		var center := Vector2(960.0, 490.0)
		draw_circle(center, 620.0, Color(0.08, 0.42, 0.22, 0.24 * fade))
		var dt := maxf(_t - 111.63, 0.0)
		for k in 5:
			var r := fmod(dt * 540.0 + float(k) * 230.0, 1150.0)
			var ra := (1.0 - r / 1150.0) * 0.46 * fade
			draw_arc(center, r, 0.0, TAU, 72, Color(0.20, 0.80, 0.44, ra), 4.5)


class _SplitShatterCanvas extends Control:
	var _t: float = 0.0

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw_crack_branch(pts: Array[Vector2], prog: float, glow_col: Color, core_col: Color, core_w: float) -> void:
		if pts.size() < 2 or prog <= 0.005:
			return
		var max_segs := pts.size() - 1
		var f_seg := clampf(prog, 0.0, 1.0) * float(max_segs)
		for i in max_segs:
			if float(i) >= f_seg:
				break
			var local_p := clampf(f_seg - float(i), 0.0, 1.0)
			var a: Vector2 = pts[i]
			var b: Vector2 = a.lerp(pts[i + 1], local_p)
			draw_line(a, b, glow_col, core_w * 3.1, true)
			draw_line(a, b, core_col, core_w, true)

	func _draw() -> void:
		if _t < 53.55 or _t > 53.95:
			return
		var dt := _t - 53.55
		var grow := smoothstep(0.0, 0.14, dt)
		var pulse := exp(-dt * 12.0)
		var fade_out := 1.0 - smoothstep(0.14, 0.30, dt)
		var crack_a := clampf(grow * 1.15, 0.0, 1.0) * fade_out
		if crack_a <= 0.005:
			return

		# Brief shockwave highlight on impact beat ("击") before shards detach at +0.14s
		if pulse > 0.01:
			draw_circle(Vector2(960, 525), 180.0 * (1.15 - pulse * 0.35), Color(1.0, 0.42, 0.44, 0.22 * pulse * fade_out))
			draw_circle(Vector2(505, 535), 140.0 * (1.15 - pulse * 0.35), Color(1.0, 0.36, 0.38, 0.20 * pulse * fade_out))

		# Luminous spiderweb cracks aligned directly along the 24-shard fracture mesh
		var glow := Color(1.0, 0.22, 0.28, (0.48 + 0.28 * pulse) * crack_a)
		var core := Color(1.0, 0.95, 0.94, 0.96 * crack_a)
		var rays: Array[Array] = [
			[Vector2(960, 525), Vector2(465, 0)],
			[Vector2(960, 525), Vector2(960, 0)],
			[Vector2(960, 525), Vector2(1465, 0)],
			[Vector2(960, 525), Vector2(1415, 505), Vector2(1920, 465)],
			[Vector2(960, 525), Vector2(1445, 755), Vector2(1920, 805)],
			[Vector2(960, 525), Vector2(960, 795), Vector2(960, 1080)],
			[Vector2(960, 525), Vector2(455, 765), Vector2(0, 795)],
			[Vector2(960, 525), Vector2(505, 535), Vector2(0, 445)],
			[Vector2(505, 535), Vector2(465, 0)],
			[Vector2(505, 535), Vector2(0, 0)],
			[Vector2(505, 535), Vector2(455, 765), Vector2(510, 1080)],
			[Vector2(455, 765), Vector2(0, 1080)],
			[Vector2(960, 795), Vector2(1420, 1080)],
			[Vector2(1415, 505), Vector2(1920, 0)],
		]
		for ri in rays.size():
			var typed_ray: Array[Vector2] = []
			for pt in rays[ri]:
				typed_ray.append(pt)
			var w := 1.75 if ri < 11 else 1.15
			_draw_crack_branch(typed_ray, grow, glow, core, w)


class _VectorCloseIcon extends Control:
	var _col: Color = Color.WHITE

	func setup(col: Color) -> void:
		_col = col
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := 7.5
		draw_line(c + Vector2(-r, -r), c + Vector2(r, r), _col, 2.6, true)
		draw_line(c + Vector2(r, -r), c + Vector2(-r, r), _col, 2.6, true)
