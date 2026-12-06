extends CanvasLayer

const FONT_UI_BOLD := preload("res://assets/fonts/SourceHanSansCN-Bold.otf")
const FONT_SERIF_BOLD := preload("res://assets/fonts/SourceHanSerifCN-Bold.otf")
const FONT_HAND_MED := preload("res://assets/fonts/LXGWWenKai-Medium.ttf")
const FONT_CODE := preload("res://assets/fonts/code_font.tres")
const SHADER_FILM_CELL := preload("res://shaders/film_cell.gdshader")
const SHADER_PROJECTOR := preload("res://shaders/projector_film.gdshader")

const T_START := 119.60
const T_CELLS_START := 120.41
const T_SCROLL_END := 133.45
const T_END := 133.80

const FRAME_W := 800.0
const FRAME_H := 450.0
const FRAME_Y := 252.0
const PITCH := 870.0
const X_START := 220.0
const SCROLL_TOTAL := 2950.0

var _strip_canvas: _FilmstripChromeCanvas
var _projector_rect: ColorRect
var _projector_mat: ShaderMaterial

var _vps: Array[SubViewport] = []
var _cell_views: Array[TextureRect] = []
var _cell_mats: Array[ShaderMaterial] = []

# Cell 0: Formula Draft Paper + Shadowed Moving Pencil + Paper Corner Flutter
var _c0_cam: Camera3D
var _c0_paper_inst: MeshInstance3D
var _c0_pencil: Node3D
var _c0_dust: MultiMeshInstance3D

# Cell 1: Lonely Midnight Lab + Real SpotLight3D + Dark IDE Screen + Moonlight Room
var _c1_cam: Camera3D
var _c1_ide_vp: SubViewport
var _c1_ide_canvas: _MidnightIDECanvas
var _c1_dust: MultiMeshInstance3D

# Cell 2: Sleepless Bedroom + Moonlight Window Shadows + Tossing Quilt
var _c2_cam: Camera3D
var _c2_quilt_inst: MeshInstance3D
var _c2_sleepless_lbls: Array[Label3D] = []

# Cell 3: Night Window Contemplation + Tabletop Contemplation Ripple + Rotating 3D Graph
var _c3_cam: Camera3D
var _c3_rain_mm: MultiMeshInstance3D
var _c3_tap_rings: Array[MeshInstance3D] = []
var _c3_tap_mats: Array[StandardMaterial3D] = []
var _c3_graph_root: Node3D
var _c3_node_mats: Array[StandardMaterial3D] = []
var _c3_edge_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	_strip_canvas = _FilmstripChromeCanvas.new()
	_strip_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_strip_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip_canvas.setup(FONT_UI_BOLD, FONT_SERIF_BOLD, FONT_CODE)
	add_child(_strip_canvas)

	_build_cell_0_draft_paper()
	_build_cell_1_midnight_lab()
	_build_cell_2_sleepless_bed()
	_build_cell_3_window_graph()

	_strip_canvas.move_to_front()
	for cv in _cell_views:
		cv.move_to_front()

	_projector_rect = ColorRect.new()
	_projector_rect.position = Vector2(0.0, 138.0)
	_projector_rect.size = Vector2(1920.0, 804.0)
	_projector_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_projector_mat = ShaderMaterial.new()
	_projector_mat.shader = SHADER_PROJECTOR
	_projector_rect.material = _projector_mat
	add_child(_projector_rect)

	apply_state(0.0)


func _create_cell_vp(cell_name: String) -> SubViewport:
	var vp := SubViewport.new()
	vp.name = cell_name
	vp.size = Vector2i(640, 360)
	vp.own_world_3d = true
	vp.msaa_3d = SubViewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)

	var tr := TextureRect.new()
	tr.name = cell_name + "_Rect"
	tr.position = Vector2(X_START, FRAME_Y)
	tr.size = Vector2(FRAME_W, FRAME_H)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = vp.get_texture()
	tr.visible = false

	var cmat := ShaderMaterial.new()
	cmat.shader = SHADER_FILM_CELL
	cmat.set_shader_parameter("u_alpha", 1.0)
	tr.material = cmat
	add_child(tr)

	_vps.append(vp)
	_cell_views.append(tr)
	_cell_mats.append(cmat)
	return vp


func _add_cell_env(vp: SubViewport, bg_col: Color, amb_col: Color, amb_e: float, glow_i: float = 0.58) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg_col
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb_col
	env.ambient_light_energy = amb_e
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_intensity = glow_i
	env.glow_strength = 0.85
	env.glow_bloom = 0.14
	env.glow_hdr_threshold = 0.88
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)


func _make_std_mat(col: Color, rough: float = 0.72, em_col: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic_specular = 0.28
	if em_e > 0.0:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_e
	return m


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, r1: float, r2: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r1
	cm.bottom_radius = r2
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _create_motes(parent: Node3D, cnt: int, col: Color, rad: float = 0.003, h: float = 0.006, rot_z: float = 0.0) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = cnt
	var sp := SphereMesh.new()
	sp.radius = rad
	sp.height = h
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sp.material = mat
	mm.mesh = sp
	mmi.multimesh = mm
	mmi.set_meta("mote_col", col)
	mmi.set_meta("tilt_z", rot_z)
	parent.add_child(mmi)
	return mmi


# ==============================================================================
# CELL 0: Warm Lamp Draft Paper + Shadow-Casting Moving Pencil + Corner Curl
# ==============================================================================
func _build_cell_0_draft_paper() -> void:
	var vp := _create_cell_vp("FilmCell0_PaperVP")
	_add_cell_env(vp, Color(0.04, 0.03, 0.02), Color(0.20, 0.14, 0.09), 0.16, 0.45)

	var root := Node3D.new()
	vp.add_child(root)

	_c0_cam = Camera3D.new()
	_c0_cam.position = Vector3(0.0, 0.45, -0.26)
	_c0_cam.basis = Basis.looking_at(Vector3(0.0, 0.0, 0.01) - _c0_cam.position, Vector3.UP)
	_c0_cam.fov = 44.0
	vp.add_child(_c0_cam)

	var lamp := SpotLight3D.new()
	lamp.position = Vector3(-0.34, 0.42, 0.14)
	lamp.basis = Basis.looking_at(Vector3(0.02, 0.0, -0.02) - lamp.position, Vector3.UP)
	lamp.light_color = Color(1.0, 0.78, 0.44)
	lamp.light_energy = 1.65
	lamp.spot_range = 2.4
	lamp.spot_angle = 52.0
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.002
	lamp.shadow_blur = 1.6
	root.add_child(lamp)

	_add_box(root, Vector3(1.2, 0.04, 0.9), Vector3(0.0, -0.02, 0.0), _make_std_mat(Color(0.11, 0.09, 0.08), 0.78))

	_c0_paper_inst = MeshInstance3D.new()
	var pmat := _make_std_mat(Color(0.76, 0.70, 0.58), 0.92)
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_c0_paper_inst.material_override = pmat
	root.add_child(_c0_paper_inst)
	_update_paper_mesh(0.0)

	# Crisp red margin rule & pale blue graph grid lying cleanly above flat paper zone
	var rule_mat := _make_std_mat(Color(0.76, 0.22, 0.22), 0.85)
	_add_box(root, Vector3(0.002, 0.001, 0.30), Vector3(0.095, 0.0032, 0.0), rule_mat)
	var grid_mat := _make_std_mat(Color(0.55, 0.65, 0.74), 0.9)
	for g in 6:
		_add_box(root, Vector3(0.22, 0.0008, 0.001), Vector3(0.0, 0.0024, -0.12 + float(g) * 0.045), grid_mat)

	var txt_lbl := Label3D.new()
	txt_lbl.position = Vector3(-0.012, 0.0045, 0.0)
	txt_lbl.rotation_degrees = Vector3(-90.0, 180.0, -2.5)
	txt_lbl.font = FONT_HAND_MED
	txt_lbl.font_size = 42
	txt_lbl.pixel_size = 0.00038
	txt_lbl.modulate = Color(0.10, 0.13, 0.22)
	txt_lbl.outline_size = 0
	txt_lbl.shaded = true
	txt_lbl.text = "P14635 糖果店推演\nmin(x_i + y_i) | m ≤ 10¹⁸\ndp[i][j] = max(...) ✗\n贪心前缀枚举 + 边界证明\n总分: 107 / 108  只差一分…"
	root.add_child(txt_lbl)

	_c0_pencil = Node3D.new()
	root.add_child(_c0_pencil)
	var tip_mat := _make_std_mat(Color(0.82, 0.66, 0.46), 0.70)
	var lead_mat := _make_std_mat(Color(0.10, 0.10, 0.12), 0.45)
	var body_mat := _make_std_mat(Color(0.88, 0.58, 0.14), 0.55)
	var era_mat := _make_std_mat(Color(0.84, 0.40, 0.42), 0.78)
	_add_cyl(_c0_pencil, 0.0008, 0.0022, 0.010, Vector3(0.0, 0.005, 0.0), lead_mat, Vector3(180.0, 0.0, 0.0))
	_add_cyl(_c0_pencil, 0.0022, 0.0048, 0.016, Vector3(0.0, 0.018, 0.0), tip_mat, Vector3(180.0, 0.0, 0.0))
	_add_cyl(_c0_pencil, 0.0048, 0.0048, 0.135, Vector3(0.0, 0.093, 0.0), body_mat)
	_add_cyl(_c0_pencil, 0.0050, 0.0050, 0.014, Vector3(0.0, 0.167, 0.0), era_mat)

	_c0_dust = _create_motes(root, 26, Color(1.0, 0.85, 0.48), 0.0014, 0.0028)


func _update_paper_mesh(t: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 8
	var nz := 10
	var pw := 0.24
	var ph := 0.33
	var flutter := sin(t * 2.2) * 0.5 + 0.5
	for ix in nx:
		for iz in nz:
			var u0 := float(ix) / float(nx)
			var u1 := float(ix + 1) / float(nx)
			var v0 := float(iz) / float(nz)
			var v1 := float(iz + 1) / float(nz)
			var p00 := _paper_v(pw, ph, u0, v0, flutter)
			var p10 := _paper_v(pw, ph, u1, v0, flutter)
			var p01 := _paper_v(pw, ph, u0, v1, flutter)
			var p11 := _paper_v(pw, ph, u1, v1, flutter)
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
	st.generate_normals()
	_c0_paper_inst.mesh = st.commit()


func _paper_v(pw: float, ph: float, u: float, v: float, flutter: float) -> Vector3:
	var x := (u - 0.5) * pw
	var z := (v - 0.5) * ph
	var cu := clampf((0.30 - u) / 0.30, 0.0, 1.0)
	var cv := clampf((v - 0.68) / 0.32, 0.0, 1.0)
	var curl_corner := pow(cu * cv, 1.6) * (0.014 + 0.018 * flutter)
	return Vector3(x, 0.001 + curl_corner, z)


# ==============================================================================
# CELL 1: Midnight Lonely Lab + Scrolling JetBrains Code + Rising Dust Beam
# ==============================================================================
func _build_cell_1_midnight_lab() -> void:
	var vp := _create_cell_vp("FilmCell1_LabVP")
	_add_cell_env(vp, Color(0.014, 0.024, 0.052), Color(0.14, 0.22, 0.42), 0.34, 0.48)

	var root := Node3D.new()
	vp.add_child(root)

	_c1_cam = Camera3D.new()
	_c1_cam.fov = 48.0
	vp.add_child(_c1_cam)

	# Offscreen crisp Dark Slate IDE SubViewport (#141820, JetBrains Mono, rendered on FilmstripMontage before Cell 1 VP)
	_c1_ide_vp = SubViewport.new()
	_c1_ide_vp.name = "FilmCell1_IDEVP"
	_c1_ide_vp.size = Vector2i(640, 360)
	_c1_ide_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_c1_ide_vp)
	move_child(_c1_ide_vp, 0)
	_c1_ide_canvas = _MidnightIDECanvas.new()
	_c1_ide_canvas.position = Vector2.ZERO
	_c1_ide_canvas.size = Vector2(640, 360)
	_c1_ide_canvas.setup(FONT_CODE, FONT_UI_BOLD)
	_c1_ide_vp.add_child(_c1_ide_canvas)

	var floor_mat := _make_std_mat(Color(0.055, 0.068, 0.098), 0.65)
	var wall_mat := _make_std_mat(Color(0.075, 0.095, 0.142), 0.86)
	var dark_desk := _make_std_mat(Color(0.085, 0.095, 0.125), 0.72)
	var seat_mat := _make_std_mat(Color(0.050, 0.058, 0.080), 0.82)

	# Classroom floor, back/side walls, and distant backlit moonlit lab window silhouette
	_add_box(root, Vector3(8.0, 0.1, 6.0), Vector3(0.0, -0.05, 0.8), floor_mat)
	_add_box(root, Vector3(8.0, 3.6, 0.1), Vector3(0.0, 1.7, 2.35), wall_mat)
	_add_box(root, Vector3(0.12, 3.6, 6.0), Vector3(-2.6, 1.7, 0.8), wall_mat)
	_add_box(root, Vector3(0.12, 3.6, 6.0), Vector3(2.6, 1.7, 0.8), wall_mat)

	# Moonlit rear-left window frame catching pale blue night skylight
	var win_pane := _make_std_mat(Color(0.08, 0.16, 0.34), 0.25, Color(0.14, 0.28, 0.56), 0.55)
	_add_box(root, Vector3(1.15, 1.28, 0.04), Vector3(-1.45, 1.48, 2.28), win_pane)
	var mullion := _make_std_mat(Color(0.025, 0.032, 0.052), 0.80)
	_add_box(root, Vector3(0.05, 1.32, 0.06), Vector3(-1.45, 1.48, 2.25), mullion)
	_add_box(root, Vector3(1.20, 0.05, 0.06), Vector3(-1.45, 1.48, 2.25), mullion)

	# Row of neighboring computer desks + monitors + chair backrests faintly rimmed by moonlight
	for side in [-1.95, -1.02, 0.0, 1.02, 1.95]:
		_add_box(root, Vector3(0.92, 0.04, 0.58), Vector3(side, 0.72, 0.20), dark_desk)
		_add_box(root, Vector3(0.04, 0.72, 0.44), Vector3(side - 0.38, 0.36, 0.20), dark_desk)
		_add_box(root, Vector3(0.04, 0.72, 0.44), Vector3(side + 0.38, 0.36, 0.20), dark_desk)
		_add_box(root, Vector3(0.46, 0.28, 0.03), Vector3(side, 0.98, 0.36), seat_mat)
		_add_box(root, Vector3(0.05, 0.14, 0.03), Vector3(side, 0.80, 0.37), seat_mat)
		_add_box(root, Vector3(0.36, 0.28, 0.04), Vector3(side, 0.64, -0.22), seat_mat)
		_add_box(root, Vector3(0.38, 0.05, 0.36), Vector3(side, 0.44, -0.08), seat_mat)

	# Keyboard & mouse on center protagonist desk
	_add_box(root, Vector3(0.36, 0.016, 0.13), Vector3(-0.02, 0.748, 0.10), seat_mat)
	_add_box(root, Vector3(0.055, 0.018, 0.095), Vector3(0.24, 0.749, 0.10), seat_mat)

	# Center Monitor displaying crisp Dark Slate IDE texture (#141820, unshaded so lamp/mon lights never blow out glare)
	var screen_q := MeshInstance3D.new()
	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.43, 0.245)
	screen_q.mesh = sqm
	screen_q.position = Vector3(0.0, 0.98, 0.342)
	screen_q.rotation.y = PI
	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_color = Color(0.92, 0.95, 1.0)
	scr_mat.albedo_texture = _c1_ide_vp.get_texture()
	scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	screen_q.material_override = scr_mat
	root.add_child(screen_q)

	var mon_light := OmniLight3D.new()
	mon_light.position = Vector3(0.0, 0.88, 0.08)
	mon_light.light_color = Color(0.24, 0.44, 0.74)
	mon_light.light_energy = 0.32
	mon_light.omni_range = 1.2
	root.add_child(mon_light)

	# Cool midnight moonlight streaming from rear-left window so empty lab room shows gentle blue rim & silhouette
	var moon_dir := DirectionalLight3D.new()
	moon_dir.light_color = Color(0.26, 0.46, 0.88)
	moon_dir.light_energy = 0.52
	moon_dir.shadow_enabled = true
	moon_dir.shadow_bias = 0.012
	moon_dir.position = Vector3(-1.4, 2.2, 2.2)
	moon_dir.basis = Basis.looking_at(Vector3(0.48, -0.36, -0.80).normalized(), Vector3.UP)
	root.add_child(moon_dir)

	# Desk Lamp silhouette + Real SpotLight3D illuminating desktop cleanly (ZERO hard cone shell!)
	var shade_mat := _make_std_mat(Color(0.14, 0.13, 0.12), 0.5, Color(1.0, 0.78, 0.38), 1.15)
	_add_cyl(root, 0.02, 0.055, 0.08, Vector3(0.32, 1.06, 0.16), shade_mat, Vector3(12.0, 0.0, 24.0))
	_add_cyl(root, 0.008, 0.008, 0.34, Vector3(0.36, 0.89, 0.22), dark_desk)

	var desk_lamp := SpotLight3D.new()
	desk_lamp.position = Vector3(0.31, 1.04, 0.15)
	desk_lamp.basis = Basis.looking_at(Vector3(0.04, 0.72, 0.08) - desk_lamp.position, Vector3.UP)
	desk_lamp.light_color = Color(1.0, 0.76, 0.36)
	desk_lamp.light_energy = 4.6
	desk_lamp.spot_range = 2.6
	desk_lamp.spot_angle = 52.0
	desk_lamp.spot_attenuation = 1.4
	desk_lamp.shadow_enabled = true
	desk_lamp.shadow_blur = 2.0
	root.add_child(desk_lamp)

	# Very subtle edge-feathered radial warm glow strictly behind the monitor/lamp (never intersecting front of monitor!)
	var halo_sh := Shader.new()
	halo_sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float falloff = pow(clamp(1.0 - d, 0.0, 1.0), 2.4);
	ALBEDO = vec3(1.0, 0.76, 0.38);
	ALPHA = falloff * 0.075;
}
"""
	var halo_mat := ShaderMaterial.new()
	halo_mat.shader = halo_sh
	var halo_q := MeshInstance3D.new()
	var hqm := QuadMesh.new()
	hqm.size = Vector2(0.68, 0.68)
	halo_q.mesh = hqm
	halo_q.position = Vector3(0.30, 0.94, 0.56)
	halo_q.rotation.y = PI
	halo_q.material_override = halo_mat
	root.add_child(halo_q)

	_c1_dust = _create_motes(root, 44, Color(1.0, 0.84, 0.46), 0.0026, 0.0052)


# ==============================================================================
# CELL 2: Sleepless Midnight Bedroom + Moonlight Window Bars + Tossing Quilt
# ==============================================================================
func _build_cell_2_sleepless_bed() -> void:
	var vp := _create_cell_vp("FilmCell2_BedVP")
	_add_cell_env(vp, Color(0.015, 0.024, 0.055), Color(0.16, 0.25, 0.46), 0.24, 0.72)

	var root := Node3D.new()
	vp.add_child(root)

	_c2_cam = Camera3D.new()
	_c2_cam.fov = 52.0
	vp.add_child(_c2_cam)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.45, 0.68, 1.0)
	moon.light_energy = 2.6
	moon.shadow_enabled = true
	moon.shadow_bias = 0.005
	moon.shadow_blur = 1.4
	moon.position = Vector3(2.8, 1.85, 0.8)
	moon.basis = Basis.looking_at(Vector3(-0.82, -0.45, -0.35).normalized(), Vector3.UP)
	root.add_child(moon)

	var wall_mat := _make_std_mat(Color(0.07, 0.09, 0.14), 0.88)
	var bed_mat := _make_std_mat(Color(0.12, 0.10, 0.10), 0.80)
	var sheet_mat := _make_std_mat(Color(0.48, 0.56, 0.74), 0.86)

	_add_box(root, Vector3(4.5, 0.1, 4.5), Vector3(0.0, -0.05, 0.5), wall_mat)
	_add_box(root, Vector3(4.5, 3.0, 0.12), Vector3(0.0, 1.45, 1.65), wall_mat)
	_add_box(root, Vector3(0.12, 3.0, 4.5), Vector3(-1.8, 1.45, 0.5), wall_mat)

	# Glowing cool moonlit window pane on right + sash shadow bars
	var glass_mat := _make_std_mat(Color(0.16, 0.28, 0.55), 0.3, Color(0.24, 0.45, 0.88), 0.65)
	_add_box(root, Vector3(0.015, 1.32, 1.24), Vector3(1.18, 1.35, 0.10), glass_mat)
	_add_box(root, Vector3(0.06, 1.4, 0.08), Vector3(1.14, 1.35, 0.10), bed_mat)
	_add_box(root, Vector3(0.06, 0.08, 1.3), Vector3(1.14, 1.35, 0.10), bed_mat)
	_add_box(root, Vector3(0.06, 1.4, 0.06), Vector3(1.14, 1.35, -0.52), bed_mat)
	_add_box(root, Vector3(0.06, 1.4, 0.06), Vector3(1.14, 1.35, 0.72), bed_mat)
	_add_box(root, Vector3(0.06, 0.06, 1.3), Vector3(1.14, 2.02, 0.10), bed_mat)
	_add_box(root, Vector3(0.06, 0.06, 1.3), Vector3(1.14, 0.68, 0.10), bed_mat)

	_add_box(root, Vector3(1.35, 0.28, 2.1), Vector3(-0.20, 0.14, 0.35), bed_mat)
	_add_box(root, Vector3(1.38, 0.72, 0.10), Vector3(-0.20, 0.52, 1.38), bed_mat)
	_add_box(root, Vector3(0.66, 0.14, 0.36), Vector3(-0.20, 0.35, 1.05), sheet_mat, Vector3(10.0, 0.0, 0.0))

	_c2_quilt_inst = MeshInstance3D.new()
	var qmat := _make_std_mat(Color(0.30, 0.40, 0.58), 0.85)
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_c2_quilt_inst.material_override = qmat
	root.add_child(_c2_quilt_inst)
	_update_quilt_mesh(0.0)

	# Out-of-focus sleepless phantom spots lower on the wall cleanly inside camera view
	_c2_sleepless_lbls.clear()
	var specs := [
		["107", Vector3(0.28, 1.12, 1.42), 96, Color(0.95, 0.34, 0.38, 0.46)],
		["TLE", Vector3(-0.62, 1.18, 1.42), 84, Color(0.45, 0.74, 1.0, 0.42)],
		["-1 分", Vector3(-0.14, 0.94, 1.42), 78, Color(0.95, 0.72, 0.42, 0.38)],
	]
	for sp in specs:
		var lbl := Label3D.new()
		lbl.position = sp[1]
		lbl.rotation.y = PI
		lbl.font = FONT_CODE
		lbl.font_size = sp[2]
		lbl.pixel_size = 0.0018
		lbl.modulate = sp[3]
		lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.25)
		lbl.outline_size = 16
		lbl.shaded = false
		lbl.text = str(sp[0])
		root.add_child(lbl)
		_c2_sleepless_lbls.append(lbl)


func _update_quilt_mesh(t: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 14
	var nz := 10
	var bw := 1.28
	var bl := 1.56
	var roll_x := sin(t * 1.45) * 0.22
	for ix in nx:
		for iz in nz:
			var u0 := float(ix) / float(nx)
			var u1 := float(ix + 1) / float(nx)
			var v0 := float(iz) / float(nz)
			var v1 := float(iz + 1) / float(nz)
			var p00 := _quilt_v(bw, bl, u0, v0, t, roll_x)
			var p10 := _quilt_v(bw, bl, u1, v0, t, roll_x)
			var p01 := _quilt_v(bw, bl, u0, v1, t, roll_x)
			var p11 := _quilt_v(bw, bl, u1, v1, t, roll_x)
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
	st.generate_normals()
	_c2_quilt_inst.mesh = st.commit()


func _quilt_v(bw: float, bl: float, u: float, v: float, t: float, roll_x: float) -> Vector3:
	var x := -0.20 + (u - 0.5) * bw
	var z := 0.12 + (v - 0.5) * bl
	var dist_ridge := absf(x - (-0.20 + roll_x)) / 0.36
	var sleeper_bump := exp(-dist_ridge * dist_ridge * 1.8) * 0.22 * sin(clampf(v, 0.05, 0.95) * PI)
	var fold := sin(u * 14.0 + t * 1.9) * 0.018 * (1.0 - absf(v - 0.5))
	return Vector3(x, 0.29 + sleeper_bump + fold, z)


# ==============================================================================
# CELL 3: Night Window Contemplation + Finger Tap + Rotating 3D Graph/SegTree
# ==============================================================================
func _build_cell_3_window_graph() -> void:
	var vp := _create_cell_vp("FilmCell3_WindowVP")
	_add_cell_env(vp, Color(0.015, 0.025, 0.055), Color(0.18, 0.28, 0.52), 0.24, 0.85)

	var root := Node3D.new()
	vp.add_child(root)

	_c3_cam = Camera3D.new()
	_c3_cam.position = Vector3(-0.14, 1.02, -0.66)
	_c3_cam.basis = Basis.looking_at(Vector3(0.04, 0.94, 0.38) - _c3_cam.position, Vector3.UP)
	_c3_cam.fov = 48.0
	vp.add_child(_c3_cam)

	var night_moon := DirectionalLight3D.new()
	night_moon.light_color = Color(0.55, 0.78, 1.0)
	night_moon.light_energy = 1.85
	night_moon.position = Vector3(0.4, 1.9, 1.8)
	night_moon.basis = Basis.looking_at(Vector3(-0.2, -0.45, -0.87).normalized(), Vector3.UP)
	root.add_child(night_moon)

	var hand_rim := OmniLight3D.new()
	hand_rim.position = Vector3(0.28, 0.88, -0.10)
	hand_rim.light_color = Color(0.52, 0.82, 1.0)
	hand_rim.light_energy = 0.85
	hand_rim.omni_range = 0.75
	root.add_child(hand_rim)

	var wall_mat := _make_std_mat(Color(0.04, 0.05, 0.08), 0.88)
	var frame_mat := _make_std_mat(Color(0.10, 0.09, 0.11), 0.65)
	var desk_mat := _make_std_mat(Color(0.09, 0.09, 0.12), 0.48)

	_add_box(root, Vector3(1.2, 2.5, 0.10), Vector3(-1.15, 1.1, 1.05), wall_mat)
	_add_box(root, Vector3(1.2, 2.5, 0.10), Vector3(1.25, 1.1, 1.05), wall_mat)
	_add_box(root, Vector3(3.0, 0.6, 0.10), Vector3(0.0, 2.05, 1.05), wall_mat)
	_add_box(root, Vector3(3.0, 0.8, 0.10), Vector3(0.0, 0.35, 1.05), wall_mat)
	_add_box(root, Vector3(0.04, 1.15, 0.06), Vector3(0.05, 1.25, 1.04), frame_mat)
	_add_box(root, Vector3(1.5, 0.04, 0.06), Vector3(0.05, 1.25, 1.04), frame_mat)

	# Delicate fine rain streaks outside window
	_c3_rain_mm = _create_motes(root, 120, Color(0.65, 0.88, 1.0), 0.0022, 0.068, 0.08)

	# Windowside desk & rhythmic tabletop ripple rings (zero geometric fingers)
	_add_box(root, Vector3(1.4, 0.04, 0.72), Vector3(0.0, 0.72, -0.10), desk_mat)
	_c3_tap_rings.clear()
	_c3_tap_mats.clear()
	for r_i in 3:
		var r_mesh := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.036
		tm.outer_radius = 0.042
		tm.rings = 24
		tm.ring_segments = 8
		r_mesh.mesh = tm
		r_mesh.position = Vector3(0.12, 0.742, -0.18)
		var r_mat := StandardMaterial3D.new()
		r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r_mat.albedo_color = Color(0.45, 0.88, 1.0, 0.0)
		r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		r_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		r_mesh.material_override = r_mat
		root.add_child(r_mesh)
		_c3_tap_rings.append(r_mesh)
		_c3_tap_mats.append(r_mat)

	# Floating translucent glowing 3D Segment Tree & Graph Structure
	_c3_graph_root = Node3D.new()
	_c3_graph_root.position = Vector3(-0.04, 1.02, 0.16)
	root.add_child(_c3_graph_root)

	var pts := [
		Vector3(0.0, 0.22, 0.0),
		Vector3(-0.20, 0.05, 0.08),
		Vector3(0.20, 0.05, -0.08),
		Vector3(-0.32, -0.12, -0.06),
		Vector3(-0.09, -0.12, 0.15),
		Vector3(0.09, -0.12, 0.08),
		Vector3(0.32, -0.12, -0.16),
	]
	var edges := [[0, 1], [0, 2], [1, 3], [1, 4], [2, 5], [2, 6], [4, 5], [3, 6]]

	_c3_node_mats.clear()
	for p in pts:
		var sp_inst := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.024
		sm.height = 0.048
		sp_inst.mesh = sm
		sp_inst.position = p
		var nm := StandardMaterial3D.new()
		nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nm.albedo_color = Color(0.45, 0.90, 1.0, 0.90)
		nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sp_inst.material_override = nm
		_c3_graph_root.add_child(sp_inst)
		_c3_node_mats.append(nm)

	_c3_edge_mats.clear()
	for e in edges:
		var pa: Vector3 = pts[e[0]]
		var pb: Vector3 = pts[e[1]]
		var diff := pb - pa
		var mid := (pa + pb) * 0.5
		var edge_mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0055
		cm.bottom_radius = 0.0055
		cm.height = diff.length()
		edge_mi.mesh = cm
		edge_mi.position = mid
		edge_mi.basis = Basis(Quaternion(Vector3.UP, diff.normalized()))
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color(0.38, 0.85, 1.0, 0.65)
		em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		edge_mi.material_override = em
		_c3_graph_root.add_child(edge_mi)
		_c3_edge_mats.append(em)


# ==============================================================================
# PURE-FUNCTION TIMELINE & PERFORMANCE ISOLATION
# ==============================================================================
func apply_state(t: float) -> void:
	var active := (t >= T_START and t < T_END)
	visible = active
	if not active:
		for vp in _vps:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if _c1_ide_vp != null:
			_c1_ide_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		for cv in _cell_views:
			cv.visible = false
		return

	var cells_active := (t >= T_CELLS_START and t < T_END)
	var fade_in := clampf((t - T_START) / 0.35, 0.0, 1.0)
	var fade_out := clampf((T_END - t) / 0.70, 0.0, 1.0)
	var alpha := minf(fade_in, fade_out)

	var p := clampf((t - T_CELLS_START) / (T_SCROLL_END - T_CELLS_START), 0.0, 1.0) if cells_active else 0.0
	var scroll_x := p * SCROLL_TOTAL

	# Match-Cut Slot #00: zoom 35mm film gate down from fullscreen LabWorld into (X_START, FRAME_Y, FRAME_W, FRAME_H) before 120.41, then scroll left
	var gate_p := smoothstep(T_START, T_CELLS_START, t)
	var gx := lerpf(0.0, X_START, gate_p) - scroll_x
	var gy := lerpf(0.0, FRAME_Y, gate_p)
	var gw := lerpf(1920.0, FRAME_W, gate_p)
	var gh := lerpf(1080.0, FRAME_H, gate_p)
	var live_rect := Rect2(gx, gy, gw, gh)

	_strip_canvas.set_state(t, scroll_x, alpha, live_rect, gate_p)
	var proj_a := alpha * smoothstep(T_CELLS_START - 0.15, T_CELLS_START + 0.45, t)
	_projector_mat.set_shader_parameter("u_time", t)
	_projector_mat.set_shader_parameter("u_alpha", proj_a)

	for i in _vps.size():
		var fx := X_START + float(i + 1) * PITCH - scroll_x
		var on_screen := cells_active and (fx + FRAME_W >= -60.0 and fx <= 1980.0)
		_vps[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS if on_screen else SubViewport.UPDATE_DISABLED
		_cell_views[i].visible = on_screen
		_cell_views[i].position = Vector2(fx, FRAME_Y)
		_cell_mats[i].set_shader_parameter("u_alpha", alpha)

		if on_screen:
			match i:
				0:
					_update_cell_0(t)
				1:
					_update_cell_1(t)
				2:
					_update_cell_2(t)
				3:
					_update_cell_3(t)
	if _c1_ide_vp != null:
		var c1_on := cells_active and (_vps[1].render_target_update_mode == SubViewport.UPDATE_ALWAYS)
		_c1_ide_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if c1_on else SubViewport.UPDATE_DISABLED


func _update_cell_0(t: float) -> void:
	var dt := t - T_CELLS_START
	_update_paper_mesh(t)
	var px := 0.02 + 0.065 * cos(t * 2.2)
	var pz := -0.02 + 0.048 * sin(t * 3.1)
	_c0_pencil.position = Vector3(px, 0.002 + 0.003 * maxf(0.0, sin(t * 8.0)), pz)
	_c0_pencil.rotation_degrees = Vector3(16.0 + 4.0 * sin(t * 3.1), t * 24.0, -28.0 + 5.0 * cos(t * 2.2))

	_c0_cam.position = Vector3(-0.03 + 0.025 * sin(dt * 0.6), 0.44 - 0.015 * dt * 0.2, -0.25)
	_c0_cam.basis = Basis.looking_at(Vector3(px * 0.25, 0.0, 0.01) - _c0_cam.position, Vector3.UP)

	var mm := _c0_dust.multimesh
	for i in mm.instance_count:
		var fi := float(i + 1)
		var x := -0.25 + fposmod(sin(fi * 17.3) * 43758.5, 1.0) * 0.50
		var y := 0.03 + fposmod(fi * 0.17 + t * 0.06, 1.0) * 0.25
		var z := -0.18 + fposmod(sin(fi * 31.1) * 19312.3, 1.0) * 0.36
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
		mm.set_instance_color(i, Color(1.0, 0.85, 0.48, 0.42 + 0.35 * sin(t * 3.0 + fi)))


func _update_cell_1(t: float) -> void:
	var dt := t - T_CELLS_START
	var cam_pos := Vector3(lerpf(-0.46, 0.36, clampf(dt / 8.0, 0.0, 1.0)), 1.06, -0.94)
	var cam_tgt := Vector3(0.04, 0.90, 0.24)
	_c1_cam.position = cam_pos
	_c1_cam.basis = Basis.looking_at((cam_tgt - cam_pos).normalized(), Vector3.UP)
	if _c1_ide_canvas != null:
		_c1_ide_canvas.set_time(t)

	var mm := _c1_dust.multimesh
	for i in mm.instance_count:
		var fi := float(i + 1)
		var hx := fposmod(sin(fi * 13.7) * 43758.5, 1.0)
		var hz := fposmod(sin(fi * 29.3) * 18427.6, 1.0)
		var x := 0.14 + (hx - 0.5) * 0.34 + sin(t * 0.9 + fi) * 0.02
		var y := 0.74 + fposmod(fi * 0.13 + t * 0.12, 1.0) * 0.34
		var z := 0.10 + (hz - 0.5) * 0.26
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
		mm.set_instance_color(i, Color(1.0, 0.84, 0.48, 0.36 + 0.38 * sin(t * 2.4 + fi)))


func _update_cell_2(t: float) -> void:
	_update_quilt_mesh(t)
	var sway_z := 0.045 * sin(t * 1.15)
	var cam_pos := Vector3(-0.34 + 0.03 * sin(t * 0.8), 0.76 + 0.02 * cos(t * 1.3), -0.92)
	var cam_tgt := Vector3(0.02, 0.68 + 0.06 * sin(t * 0.65), 0.55)
	_c2_cam.position = cam_pos
	_c2_cam.basis = (Basis.looking_at((cam_tgt - cam_pos).normalized(), Vector3.UP) * Basis(Vector3.FORWARD, sway_z)).orthonormalized()

	for idx in _c2_sleepless_lbls.size():
		var pulse := 0.24 + 0.26 * (0.5 + 0.5 * sin(t * 2.1 + float(idx) * 2.0))
		_c2_sleepless_lbls[idx].modulate.a = pulse
		_c2_sleepless_lbls[idx].outline_modulate.a = 0.55 * pulse


func _update_cell_3(t: float) -> void:
	for idx in _c3_tap_rings.size():
		var rp := fmod((t - T_START) * 1.15 + float(idx) * 0.33, 1.0)
		_c3_tap_rings[idx].scale = Vector3.ONE * lerpf(0.35, 2.2, rp)
		_c3_tap_mats[idx].albedo_color = Color(0.45, 0.88, 1.0, (1.0 - rp) * 0.45)

	var mm := _c3_rain_mm.multimesh
	var tilt := Basis(Vector3.FORWARD, 0.08)
	for i in mm.instance_count:
		var fi := float(i + 1)
		var rx := -0.85 + fposmod(sin(fi * 17.3) * 43758.5, 1.0) * 1.75
		var ry := 1.95 - fposmod(fi * 0.19 + t * (1.2 + fmod(fi, 3.0) * 0.35), 1.0) * 1.65
		var rz := 1.25 + fposmod(sin(fi * 53.7) * 19312.3, 1.0) * 0.85
		mm.set_instance_transform(i, Transform3D(tilt, Vector3(rx, ry, rz)))
		mm.set_instance_color(i, Color(0.65, 0.88, 1.0, 0.48))

	_c3_graph_root.rotation.y = (t - T_START) * 0.42
	_c3_graph_root.position.y = 1.02 + 0.025 * sin(t * 1.7)
	var cycle := fmod(t * 0.85, 1.0)
	var global_vis := sin(cycle * PI)
	for i in _c3_node_mats.size():
		var hl := 0.5 + 0.5 * sin(t * 3.4 - float(i) * 0.7)
		_c3_node_mats[i].albedo_color = Color(0.38, 0.88, 1.0).lerp(Color(1.0, 0.82, 0.38), hl * 0.65)
		_c3_node_mats[i].albedo_color.a = 0.25 + 0.68 * global_vis
	for j in _c3_edge_mats.size():
		var e_hl := maxf(0.0, sin(cycle * TAU - float(j) * 0.55))
		_c3_edge_mats[j].albedo_color = Color(0.32, 0.82, 1.0, (0.14 + 0.68 * e_hl) * global_vis)


# ==============================================================================
# 35mm Filmstrip Chrome Canvas (Sprockets, Frame Gates, Clean Captions)
# ==============================================================================
class _FilmstripChromeCanvas extends Control:
	var _font_ui: Font
	var _font_serif: Font
	var _font_code: Font
	var _t: float = 0.0
	var _scroll_x: float = 0.0
	var _alpha: float = 0.0
	var _live_rect: Rect2 = Rect2(-2000, 252, 800, 450)
	var _gate_p: float = 1.0

	func setup(fui: Font, fserif: Font, fcode: Font) -> void:
		_font_ui = fui
		_font_serif = fserif
		_font_code = fcode

	func set_state(t: float, scroll_x: float, alpha: float, live_rect: Rect2, gate_p: float) -> void:
		_t = t
		_scroll_x = scroll_x
		_alpha = alpha
		_live_rect = live_rect
		_gate_p = gate_p
		queue_redraw()

	func _draw() -> void:
		if _font_ui == null or _alpha <= 0.005:
			return
		var a := _alpha
		var gp := clampf(_gate_p, 0.0, 1.0)
		var band_top := lerpf(0.0, 166.0, gp)
		var band_bot := lerpf(1080.0, 914.0, gp)

		# Cutout 35mm dark backdrop cleanly AROUND live LabWorld Match-Cut rect so monitor + desk stay crystal clear
		var hole := _live_rect.intersection(Rect2(0.0, band_top, 1920.0, band_bot - band_top))
		if hole.size.x > 1.0 and hole.size.y > 1.0:
			var top_h := maxf(0.0, hole.position.y - band_top)
			if top_h > 0.5:
				draw_rect(Rect2(0.0, band_top, 1920.0, top_h), Color(0.044, 0.041, 0.052, 0.98 * a), true)
			var bot_y := hole.end.y
			var bot_h := maxf(0.0, band_bot - bot_y)
			if bot_h > 0.5:
				draw_rect(Rect2(0.0, bot_y, 1920.0, bot_h), Color(0.044, 0.041, 0.052, 0.98 * a), true)
			if hole.position.x > 0.5:
				draw_rect(Rect2(0.0, hole.position.y, hole.position.x, hole.size.y), Color(0.044, 0.041, 0.052, 0.98 * a), true)
			if hole.end.x < 1919.5:
				draw_rect(Rect2(hole.end.x, hole.position.y, 1920.0 - hole.end.x, hole.size.y), Color(0.044, 0.041, 0.052, 0.98 * a), true)
			draw_rect(Rect2(hole.position - Vector2(2.0, 2.0), hole.size + Vector2(4.0, 4.0)), Color(0.32, 0.88, 0.56, 0.62 * gp * a), false, 3.0)
		else:
			draw_rect(Rect2(0, 138, 1920, 804), Color(0.020, 0.019, 0.025, 0.96 * a), true)
			draw_rect(Rect2(0, 166, 1920, 748), Color(0.044, 0.041, 0.052, 0.98 * a), true)

		if gp > 0.25:
			var ca := a * smoothstep(0.25, 0.85, gp)
			draw_line(Vector2(0, 166), Vector2(1920, 166), Color(0.42, 0.36, 0.28, 0.55 * ca), 2.0)
			draw_line(Vector2(0, 914), Vector2(1920, 914), Color(0.42, 0.36, 0.28, 0.55 * ca), 2.0)
			draw_line(Vector2(0, 224), Vector2(1920, 224), Color(0.28, 0.25, 0.22, 0.45 * ca), 1.5)
			draw_line(Vector2(0, 856), Vector2(1920, 856), Color(0.28, 0.25, 0.22, 0.45 * ca), 1.5)

			var step := 56.0
			var shift := fmod(_scroll_x, step)
			for kx in range(-2, 37):
				var hx := float(kx) * step - shift
				draw_rect(Rect2(hx, 182, 32, 24), Color(0.11, 0.11, 0.14, ca), true)
				draw_rect(Rect2(hx, 182, 32, 24), Color(0.32, 0.28, 0.24, 0.50 * ca), false, 1.5)
				draw_rect(Rect2(hx, 874, 32, 24), Color(0.11, 0.11, 0.14, ca), true)
				draw_rect(Rect2(hx, 874, 32, 24), Color(0.32, 0.28, 0.24, 0.50 * ca), false, 1.5)

			if _live_rect.position.x + _live_rect.size.x > -40.0:
				var lx := _live_rect.position.x
				var ly := _live_rect.position.y
				var lh := _live_rect.size.y
				draw_string(_font_code, Vector2(lx + 8.0, ly - 10.0), "KODAK 5219   35mm   #00A", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.86, 0.72, 0.44, 0.78 * ca))
				draw_string(_font_ui, Vector2(lx + 10.0, ly + lh + 48.0), "REEL 00A  ·  继续向前", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.36, 0.90, 0.56, ca))
				draw_string(_font_serif, Vector2(lx + 10.0, ly + lh + 92.0), "100 分的誓言与微光尚未散去的桌面", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.92, 0.94, 0.98, 0.90 * ca))

		var captions := [
			{"tag": "REEL 01A  ·  稿纸余温", "sub": "草稿纸上全是公式和未完成的梦", "col": Color(0.98, 0.84, 0.54)},
			{"tag": "REEL 02A  ·  孤灯长夜", "sub": "凌晨的机房，只亮着这一张桌面", "col": Color(0.56, 0.84, 1.00)},
			{"tag": "REEL 03A  ·  辗转难眠", "sub": "月光落在窗格与未解的一分上", "col": Color(0.72, 0.82, 1.00)},
			{"tag": "REEL 04A  ·  窗前独思", "sub": "指尖反复敲击着未连通的解法", "col": Color(0.64, 0.96, 0.86)},
		]

		if _t >= T_CELLS_START:
			var ba := a * smoothstep(T_CELLS_START, T_CELLS_START + 0.25, _t)
			for i in captions.size():
				var fx := 220.0 + float(i + 1) * 870.0 - _scroll_x
				if fx + 800.0 < -80.0 or fx > 2000.0:
					continue
				var cap: Dictionary = captions[i]
				var col: Color = cap["col"]
				draw_rect(Rect2(fx - 2.0, 250.0, 804.0, 454.0), Color(col.r, col.g, col.b, 0.55 * ba), false, 2.5)
				draw_string(_font_code, Vector2(fx + 8.0, 242.0), "KODAK 5219   35mm   #%02dA" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.86, 0.72, 0.44, 0.78 * ba))
				draw_string(_font_ui, Vector2(fx + 10.0, 750.0), str(cap["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(col.r, col.g, col.b, ba))
				draw_string(_font_serif, Vector2(fx + 10.0, 794.0), str(cap["sub"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.92, 0.94, 0.98, 0.90 * ba))


class _MidnightIDECanvas extends Control:
	var _font_code: Font
	var _font_ui: Font
	var _t: float = 0.0

	func setup(fcode: Font, fui: Font) -> void:
		_font_code = fcode
		_font_ui = fui

	func set_time(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw() -> void:
		if _font_code == null:
			return
		var w := 640.0
		var h := 360.0
		# #141820 dark slate IDE canvas + #1B202B top tab bar + #101319 gutter
		draw_rect(Rect2(0, 0, w, h), Color(0.078, 0.094, 0.125), true)
		draw_rect(Rect2(0, 0, w, 34), Color(0.106, 0.125, 0.169), true)
		draw_rect(Rect2(0, 0, 192, 34), Color(0.078, 0.094, 0.125), true)
		draw_rect(Rect2(0, 0, 192, 3), Color(0.32, 0.72, 0.98), true)
		draw_string(_font_code, Vector2(18, 24), "candy.cpp", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.84, 0.89, 0.96))
		draw_rect(Rect2(0, 34, 52, h - 34), Color(0.063, 0.075, 0.098), true)

		var tokens := [
			[["#include ", Color(0.776, 0.471, 0.867)], ["<bits/stdc++.h>", Color(0.596, 0.765, 0.475)]],
			[["using ", Color(0.776, 0.471, 0.867)], ["namespace ", Color(0.337, 0.714, 0.761)], ["std;", Color(0.671, 0.698, 0.749)]],
			[["using ", Color(0.776, 0.471, 0.867)], ["ll = ", Color(0.671, 0.698, 0.749)], ["long long;", Color(0.898, 0.753, 0.482)]],
			[["int ", Color(0.776, 0.471, 0.867)], ["main", Color(0.380, 0.686, 0.937)], ["() {", Color(0.671, 0.698, 0.749)]],
			[["    cin >> n >> m;", Color(0.671, 0.698, 0.749)]],
			[["    sort(x.begin(), x.end());", Color(0.671, 0.698, 0.749)]],
			[["    // re-check odd/even boundary", Color(0.361, 0.388, 0.439)]],
			[["    for ", Color(0.776, 0.471, 0.867)], ["(int k = 1; k <= n; ++k) {", Color(0.671, 0.698, 0.749)]],
			[["        ans = ", Color(0.671, 0.698, 0.749)], ["max", Color(0.380, 0.686, 0.937)], ["(ans, k + rem);", Color(0.671, 0.698, 0.749)]],
			[["    }", Color(0.671, 0.698, 0.749)]],
			[["    cout << ans << ", Color(0.671, 0.698, 0.749)], ["'\\n';", Color(0.596, 0.765, 0.475)]],
			[["}", Color(0.671, 0.698, 0.749)]],
		]
		var step := clampi(int((_t - 120.41) * 1.6), 4, tokens.size())
		var show_caret := sin(_t * 6.0) > 0.0
		for row_i in mini(tokens.size(), 11):
			var ly := 60.0 + float(row_i) * 26.0
			if row_i + 1 == step:
				draw_rect(Rect2(52, ly - 18.0, w - 52, 25.0), Color(0.14, 0.17, 0.23, 0.55), true)
			draw_string(_font_code, Vector2(6, ly), "%2d" % (row_i + 1), HORIZONTAL_ALIGNMENT_RIGHT, 38, 15, Color(0.34, 0.39, 0.48))
			if row_i >= step:
				continue
			var x_cur := 64.0
			for tok in tokens[row_i]:
				var txt: String = tok[0]
				var col: Color = tok[1]
				draw_string(_font_code, Vector2(x_cur, ly), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
				x_cur += _font_code.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			if row_i + 1 == step and show_caret:
				draw_rect(Rect2(x_cur + 2.0, ly - 15.0, 3.0, 19.0), Color(0.38, 0.78, 1.0), true)
