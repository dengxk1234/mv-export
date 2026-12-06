extends CanvasLayer

const FONT_SERIF_BOLD := preload("res://assets/fonts/SourceHanSerifCN-Bold.otf")
const FONT_UI_BOLD := preload("res://assets/fonts/SourceHanSansCN-Bold.otf")
const FONT_UI_REG := preload("res://assets/fonts/SourceHanSansCN-Regular.otf")
const FONT_HAND_MED := preload("res://assets/fonts/LXGWWenKai-Medium.ttf")
const FONT_CODE := preload("res://assets/fonts/code_font.tres")
const BOOK_COVER_TEX := preload("res://assets/textures/sukasuka_cover.jpg")
const LAB_GLB := preload("res://assets/models/lab_scene.glb")
const SHADER_WARM_FX := preload("res://shaders/warm_memory_fx.gdshader")
const SHADER_SILHOUETTE := preload("res://shaders/soft_silhouette.gdshader")

const T_START := 47.59
const T_R2 := 49.10
const T_R3 := 50.66
const T_END := 52.19

var _vps: Array[SubViewport] = []
var _views: Array[TextureRect] = []
var _fx_rect: ColorRect
var _fx_mat: ShaderMaterial

var _tex_desk: Dictionary = {}
var _tex_wall: Dictionary = {}
var _kb_meshes: Array[Dictionary] = []

# Recall 1: Peer's Luogu AC Monitor + Lab Keyboard + Warm Companion Shadow
var _r1_cam: Camera3D
var _r1_cam_attrs: CameraAttributesPractical
var _r1_ac_vp: SubViewport
var _r1_ac_rendered: bool = false
var _r1_companion_sil: MeshInstance3D
var _r1_sil_mat: ShaderMaterial
var _r1_air_lbl: Label3D
var _r1_dust: MultiMeshInstance3D

# Recall 2: Coach Blackboard + Soft Lectern Silhouette + Shoulder-Pat Bounce Camera
var _r2_cam: Camera3D
var _r2_cam_attrs: CameraAttributesPractical
var _r2_coach_sil: MeshInstance3D
var _r2_draft_mat: StandardMaterial3D
var _r2_air_lbl: Label3D
var _r2_dust: MultiMeshInstance3D

# Recall 3: Chocolate Bar Macro + Tabletop Shadow Sweep (Zero Procedural Hands)
var _r3_cam: Camera3D
var _r3_cam_attrs: CameraAttributesPractical
var _r3_choco_rig: Node3D
var _r3_shadow_sweep: MeshInstance3D
var _r3_shadow_mat: ShaderMaterial
var _r3_sweep_light: OmniLight3D
var _r3_air_lbl: Label3D
var _r3_air_shadow: Label3D
var _r3_dust: MultiMeshInstance3D


func _ready() -> void:
	_build_noise_textures()
	_cache_lab_keyboard_meshes()
	_build_recall_1()
	_build_recall_2()
	_build_recall_3()

	_fx_rect = ColorRect.new()
	_fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = SHADER_WARM_FX
	_fx_rect.material = _fx_mat
	add_child(_fx_rect)

	apply_state(0.0)


func _build_noise_textures() -> void:
	_tex_desk = _make_noise_pair(4759, 0.042, 1.4, 0.50, 0.76)
	_tex_wall = _make_noise_pair(4910, 0.068, 1.5, 0.78, 0.94)


func _make_noise_pair(seed_val: int, freq: float, bump_str: float, r_min: float, r_max: float) -> Dictionary:
	var fn := FastNoiseLite.new()
	fn.seed = seed_val
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = freq
	fn.fractal_octaves = 4

	var sz := 192
	var h_img := fn.get_image(sz, sz, false, false)
	var n_img := h_img.duplicate() as Image
	n_img.bump_map_to_normal_map(bump_str)
	n_img.generate_mipmaps()

	var r_img := Image.create(sz, sz, false, Image.FORMAT_L8)
	for y in sz:
		for x in sz:
			var v := h_img.get_pixel(x, y).r
			var rv := lerpf(r_min, r_max, v)
			r_img.set_pixel(x, y, Color(rv, rv, rv, 1.0))
	r_img.generate_mipmaps()
	return {
		"normal": ImageTexture.create_from_image(n_img),
		"roughness": ImageTexture.create_from_image(r_img),
	}


func _cache_lab_keyboard_meshes() -> void:
	_kb_meshes.clear()
	if LAB_GLB == null:
		return
	var tmp := LAB_GLB.instantiate()
	if tmp == null:
		return
	for target_name in ["Keyboard_Base", "Key_Glow_Layer"]:
		var nd := tmp.find_child(target_name, true, false) as MeshInstance3D
		if nd != null and nd.mesh != null:
			_kb_meshes.append({
				"name": target_name,
				"mesh": nd.mesh,
			})
	tmp.free()


func _spawn_lab_keyboard(parent: Node3D, pos: Vector3, rot_deg: Vector3, key_glow_col: Color, glow_e: float) -> void:
	var kb_root := Node3D.new()
	kb_root.position = pos
	kb_root.rotation_degrees = rot_deg
	parent.add_child(kb_root)

	# Offset GLB coordinates so bottom center sits cleanly at local (0, 0, 0)
	var holder := Node3D.new()
	holder.position = Vector3(0.0, -0.75, 0.10)
	kb_root.add_child(holder)

	for item in _kb_meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = item["mesh"]
		if item["name"] == "Keyboard_Base":
			var m0 := _make_pbr_mat(Color(0.09, 0.09, 0.11), 0.45)
			var m1 := _make_pbr_mat(Color(0.16, 0.17, 0.20), 0.50)
			if mi.mesh.get_surface_count() >= 1:
				mi.set_surface_override_material(0, m0)
			if mi.mesh.get_surface_count() >= 2:
				mi.set_surface_override_material(1, m1)
		else:
			var km := StandardMaterial3D.new()
			km.albedo_color = key_glow_col * 0.42
			km.roughness = 0.72
			km.emission_enabled = true
			km.emission = key_glow_col * 0.85
			km.emission_energy_multiplier = glow_e
			mi.material_override = km
		holder.add_child(mi)


func _make_isolated_vp(vp_name: String) -> Dictionary:
	var vp := SubViewport.new()
	vp.name = vp_name
	vp.size = Vector2i(1920, 1080)
	vp.own_world_3d = true
	vp.msaa_3d = SubViewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)

	var tr := TextureRect.new()
	tr.name = vp_name + "_View"
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = vp.get_texture()
	tr.visible = false
	add_child(tr)

	_vps.append(vp)
	_views.append(tr)
	return {"vp": vp, "view": tr}


func _add_warm_world_env(vp: SubViewport, sky_top: Color, sky_hor: Color, sky_bot: Color, fog_density: float = 0.015) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = sky_top
	sky_mat.sky_horizon_color = sky_hor
	sky_mat.ground_horizon_color = sky_hor * 0.82
	sky_mat.ground_bottom_color = sky_bot
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.tonemap_white = 2.8
	env.ssao_enabled = true
	env.ssao_radius = 0.45
	env.ssao_intensity = 1.5
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_intensity = 0.56
	env.glow_strength = 0.80
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 0.90
	env.volumetric_fog_enabled = (fog_density > 0.0001)
	env.volumetric_fog_density = fog_density
	env.volumetric_fog_albedo = Color(1.0, 0.91, 0.74)
	env.volumetric_fog_anisotropy = 0.65

	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)


func _make_pbr_mat(col: Color, rough: float = 0.75, pair: Dictionary = {}, normal_sc: float = 0.2, uv_s: Vector3 = Vector3(2.0, 2.0, 2.0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic_specular = 0.28
	if not pair.is_empty():
		m.normal_enabled = true
		m.normal_texture = pair["normal"]
		m.normal_scale = normal_sc
		m.roughness_texture = pair["roughness"]
		m.roughness = 1.0
		m.uv1_triplanar = true
		m.uv1_scale = uv_s
	return m


func _make_air_caption(txt: String, font_res: Font, fsize: int, psize: float, core_col: Color, rim_col: Color, osize: int = 18) -> Label3D:
	var l := Label3D.new()
	l.font = font_res
	l.font_size = fsize
	l.pixel_size = psize
	l.modulate = core_col
	l.outline_modulate = rim_col
	l.outline_size = osize
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.alpha_scissor_threshold = 0.05
	l.render_priority = 4
	l.outline_render_priority = 3
	l.shaded = false
	l.text = txt
	return l


func _orient_label_to_cam(lbl: Label3D, cam_pos: Vector3) -> void:
	var dir := (cam_pos - lbl.position)
	if dir.length_squared() < 0.0001:
		return
	lbl.basis = Basis.looking_at(dir.normalized(), Vector3.UP, true)


func _create_dust_mm(parent: Node3D, count: int, col: Color, rad: float = 0.0034) -> MultiMeshInstance3D:
	var mm_inst := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = count
	var sp := SphereMesh.new()
	sp.radius = rad
	sp.height = rad * 2.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sp.material = mat
	mm.mesh = sp
	mm_inst.multimesh = mm
	parent.add_child(mm_inst)
	mm_inst.set_meta("dust_col", col)
	return mm_inst


func _update_dust_mm(mm_inst: MultiMeshInstance3D, t: float, center: Vector3, extents: Vector3) -> void:
	if mm_inst == null or mm_inst.multimesh == null:
		return
	var mm := mm_inst.multimesh
	var base_c: Color = mm_inst.get_meta("dust_col", Color(1.0, 0.85, 0.45))
	var cnt := mm.instance_count
	for i in cnt:
		var fi := float(i + 1)
		var hx := fposmod(sin(fi * 17.3) * 43758.5, 1.0)
		var hy := fposmod(sin(fi * 43.1) * 29314.2, 1.0)
		var hz := fposmod(sin(fi * 71.9) * 18427.6, 1.0)
		var x := center.x + (hx - 0.5) * 2.0 * extents.x + sin(t * 0.9 + fi) * 0.04
		var y := center.y + fposmod(hy + t * 0.055 * (0.6 + hx), 1.0) * extents.y - extents.y * 0.5
		var z := center.z + (hz - 0.5) * 2.0 * extents.z + cos(t * 0.8 + fi * 1.3) * 0.04
		var sc := 0.55 + 0.55 * hz
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), Vector3(x, y, z)))
		var twinkle := 0.28 + 0.42 * (0.5 + 0.5 * sin(t * 2.8 + fi * 2.1))
		mm.set_instance_color(i, Color(base_c.r, base_c.g, base_c.b, twinkle))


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


# ==============================================================================
# RECALL 1: Peer's Luogu AC Monitor + Lab Keyboard + Bokeh Companion Glow
# ==============================================================================
func _build_recall_1() -> void:
	var slot := _make_isolated_vp("Recall1_PeerVP")
	var vp: SubViewport = slot["vp"]
	_add_warm_world_env(vp, Color(0.92, 0.58, 0.24), Color(1.0, 0.82, 0.50), Color(0.22, 0.12, 0.06))

	var root := Node3D.new()
	vp.add_child(root)

	_r1_cam = Camera3D.new()
	_r1_cam_attrs = CameraAttributesPractical.new()
	_r1_cam_attrs.dof_blur_far_enabled = true
	_r1_cam_attrs.dof_blur_far_distance = 1.85
	_r1_cam_attrs.dof_blur_far_transition = 1.1
	_r1_cam_attrs.dof_blur_near_enabled = true
	_r1_cam_attrs.dof_blur_near_distance = 0.55
	_r1_cam_attrs.dof_blur_amount = 0.075
	_r1_cam.attributes = _r1_cam_attrs
	vp.add_child(_r1_cam)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.36)
	sun.light_energy = 2.8
	sun.shadow_enabled = true
	sun.shadow_bias = 0.008
	sun.shadow_blur = 1.4
	sun.position = Vector3(2.5, 2.2, 1.4)
	sun.basis = Basis.looking_at(Vector3(-0.76, -0.45, -0.46).normalized(), Vector3.UP)
	root.add_child(sun)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.15, 1.45, -0.85)
	fill.light_color = Color(1.0, 0.78, 0.48)
	fill.light_energy = 0.75
	fill.omni_range = 4.5
	root.add_child(fill)

	var wall_mat := _make_pbr_mat(Color(0.25, 0.18, 0.13), 0.90, _tex_wall, 0.25, Vector3(1.5, 1.5, 1.5))
	var desk_mat := _make_pbr_mat(Color(0.24, 0.16, 0.10), 0.72, _tex_desk, 0.26, Vector3(2.4, 2.4, 2.4))
	var hw_mat := _make_pbr_mat(Color(0.11, 0.11, 0.13), 0.56)

	_add_box(root, Vector3(5.0, 0.10, 4.0), Vector3(0.0, -0.05, 0.4), wall_mat)
	_add_box(root, Vector3(5.0, 3.0, 0.12), Vector3(0.0, 1.45, 1.45), wall_mat)
	_add_box(root, Vector3(0.12, 3.0, 4.0), Vector3(-2.1, 1.45, 0.4), wall_mat)
	for b in 9:
		_add_box(root, Vector3(0.04, 0.06, 2.1), Vector3(1.15, 0.88 + float(b) * 0.14, 0.25), desk_mat, Vector3(0.0, 0.0, 24.0))

	_add_box(root, Vector3(2.8, 0.05, 0.78), Vector3(-0.20, 0.72, 0.08), desk_mat)

	# Authentic High-Res Luogu AC Monitor UI (rendered cleanly via single-shot SubViewport)
	_r1_ac_vp = _build_luogu_ac_subviewport()
	vp.add_child(_r1_ac_vp)

	var mon_holder := Node3D.new()
	mon_holder.position = Vector3(-0.18, 1.03, 0.24)
	mon_holder.rotation_degrees = Vector3(0.0, -10.0, 0.0)
	root.add_child(mon_holder)
	_add_box(mon_holder, Vector3(0.60, 0.36, 0.03), Vector3.ZERO, hw_mat)
	_add_box(mon_holder, Vector3(0.06, 0.16, 0.04), Vector3(0.0, -0.21, 0.02), hw_mat)
	_add_box(mon_holder, Vector3(0.22, 0.015, 0.16), Vector3(0.0, -0.28, 0.01), hw_mat)

	var screen_q := MeshInstance3D.new()
	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.56, 0.315)
	screen_q.mesh = sqm
	screen_q.position = Vector3(0.0, 0.0, -0.017)
	screen_q.rotation.y = PI
	var sc_mat := StandardMaterial3D.new()
	sc_mat.albedo_texture = _r1_ac_vp.get_texture()
	sc_mat.albedo_color = Color(0.32, 0.32, 0.32)
	sc_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sc_mat.roughness = 0.90
	sc_mat.metallic_specular = 0.10
	sc_mat.emission_enabled = true
	sc_mat.emission_texture = _r1_ac_vp.get_texture()
	sc_mat.emission_energy_multiplier = 0.96
	screen_q.material_override = sc_mat
	mon_holder.add_child(screen_q)

	var peer_glow := OmniLight3D.new()
	peer_glow.position = Vector3(-0.18, 1.02, 0.02)
	peer_glow.light_color = Color(0.22, 0.78, 0.42)
	peer_glow.light_energy = 0.45
	peer_glow.omni_range = 1.3
	root.add_child(peer_glow)

	# Genuine lab_scene.glb detailed mechanical keyboard + mouse pad in front of neighbor monitor
	_spawn_lab_keyboard(root, Vector3(-0.18, 0.745, -0.03), Vector3(0.0, -10.0, 0.0), Color(0.25, 0.92, 0.48), 0.35)
	_add_box(root, Vector3(0.22, 0.004, 0.24), Vector3(-0.48, 0.747, -0.02), hw_mat, Vector3(0.0, -10.0, 0.0))

	# Foreground right student notebook edge
	var note_mat := _make_pbr_mat(Color(0.92, 0.87, 0.75), 0.85)
	_add_box(root, Vector3(0.22, 0.008, 0.28), Vector3(0.30, 0.750, -0.08), note_mat, Vector3(0.0, 12.0, 0.0))

	# Soft out-of-focus companion shadow/glow along right edge (Zero geometric humans!)
	_r1_companion_sil = MeshInstance3D.new()
	var cqm := QuadMesh.new()
	cqm.size = Vector2(0.85, 1.15)
	_r1_companion_sil.mesh = cqm
	_r1_companion_sil.position = Vector3(-0.74, 1.06, -0.18)
	_r1_companion_sil.rotation.y = PI
	_r1_sil_mat = ShaderMaterial.new()
	_r1_sil_mat.shader = SHADER_SILHOUETTE
	_r1_sil_mat.set_shader_parameter("u_mode", 0)
	_r1_sil_mat.set_shader_parameter("u_core_col", Color(0.11, 0.06, 0.025))
	_r1_sil_mat.set_shader_parameter("u_rim_col", Color(0.95, 0.68, 0.28))
	_r1_sil_mat.set_shader_parameter("u_alpha", 0.46)
	_r1_sil_mat.set_shader_parameter("u_rim_strength", 0.30)
	_r1_companion_sil.material_override = _r1_sil_mat
	root.add_child(_r1_companion_sil)

	_r1_air_lbl = _make_air_caption(
		"“稳住，今年稳拿奖！”",
		FONT_SERIF_BOLD,
		84,
		0.00072,
		Color(1.0, 0.96, 0.80, 1.0),
		Color(0.22, 0.08, 0.02, 0.96)
	)
	_r1_air_lbl.position = Vector3(-0.18, 1.29, -0.04)
	root.add_child(_r1_air_lbl)

	_r1_dust = _create_dust_mm(root, 64, Color(1.0, 0.84, 0.42), 0.0032)


func _build_luogu_ac_subviewport() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var canvas := _LuoguACMonitorCanvas.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.setup(FONT_UI_BOLD, FONT_UI_REG, FONT_CODE)
	vp.add_child(canvas)
	return vp


# ==============================================================================
# RECALL 2: Coach Blackboard + Soft Lectern Silhouette + Shoulder-Pat Bounce
# ==============================================================================
func _build_recall_2() -> void:
	var slot := _make_isolated_vp("Recall2_CoachVP")
	var vp: SubViewport = slot["vp"]
	_add_warm_world_env(vp, Color(1.0, 0.80, 0.46), Color(1.0, 0.90, 0.68), Color(0.42, 0.26, 0.12), 0.0045)

	var root := Node3D.new()
	vp.add_child(root)

	_r2_cam = Camera3D.new()
	_r2_cam_attrs = CameraAttributesPractical.new()
	_r2_cam_attrs.dof_blur_far_enabled = true
	_r2_cam_attrs.dof_blur_far_distance = 2.6
	_r2_cam_attrs.dof_blur_far_transition = 1.6
	_r2_cam_attrs.dof_blur_near_enabled = true
	_r2_cam_attrs.dof_blur_near_distance = 0.45
	_r2_cam_attrs.dof_blur_amount = 0.065
	_r2_cam.attributes = _r2_cam_attrs
	vp.add_child(_r2_cam)

	# Oblique golden afternoon window light separating chalkboard & coach silhouette cleanly
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.84, 0.50)
	sun.light_energy = 2.8
	sun.shadow_enabled = true
	sun.shadow_bias = 0.008
	sun.shadow_blur = 1.4
	sun.position = Vector3(-1.4, 2.2, -0.4)
	sun.basis = Basis.looking_at(Vector3(0.45, -0.34, 0.82).normalized(), Vector3.UP)
	root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(1.0, 0.90, 0.72)
	fill.light_energy = 0.65
	fill.shadow_enabled = false
	fill.basis = Basis.looking_at(Vector3(-0.25, -0.30, -0.92).normalized(), Vector3.UP)
	root.add_child(fill)

	var desk_mat := _make_pbr_mat(Color(0.32, 0.22, 0.14), 0.78, _tex_desk, 0.20, Vector3(2.2, 2.2, 2.2))
	var wall_mat := _make_pbr_mat(Color(0.52, 0.45, 0.36), 0.92, _tex_wall, 0.16, Vector3(1.5, 1.5, 1.5))

	_add_box(root, Vector3(8.0, 0.10, 5.0), Vector3(0.0, -0.05, 0.8), wall_mat)
	_add_box(root, Vector3(8.0, 4.0, 0.12), Vector3(0.0, 1.55, 1.75), wall_mat)

	# Classroom green-slate blackboard (wooden box lectern removed for clean depth)
	var bb_mat := _make_pbr_mat(Color(0.07, 0.16, 0.12), 0.90, _tex_wall, 0.16, Vector3(2.2, 2.2, 2.2))
	_add_box(root, Vector3(2.36, 1.18, 0.04), Vector3(-0.62, 1.48, 1.66), desk_mat)
	_add_box(root, Vector3(2.24, 1.06, 0.05), Vector3(-0.62, 1.48, 1.65), bb_mat)

	var chalk_title := _make_air_caption(
		"考前专题 · 性质拆解与贪心证明",
		FONT_HAND_MED,
		54,
		0.00135,
		Color(0.98, 0.94, 0.72, 0.90),
		Color(0.04, 0.10, 0.07, 0.75)
	)
	chalk_title.position = Vector3(-0.64, 1.80, 1.60)
	chalk_title.rotation.y = PI
	root.add_child(chalk_title)

	var flow_mat := StandardMaterial3D.new()
	flow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flow_mat.albedo_color = Color(0.95, 0.94, 0.86, 0.82)
	var nodes := [["读题审边界", -0.10], ["性质 A / B", -0.64], ["dp / 贪心", -1.18]]
	for nd_info in nodes:
		var nx: float = float(nd_info[1])
		_add_box(root, Vector3(0.38, 0.012, 0.01), Vector3(nx, 1.56, 1.61), flow_mat)
		_add_box(root, Vector3(0.38, 0.012, 0.01), Vector3(nx, 1.38, 1.61), flow_mat)
		var nl := _make_air_caption(str(nd_info[0]), FONT_HAND_MED, 40, 0.00115, Color(0.94, 0.96, 0.92, 0.92), Color(0.04, 0.10, 0.07, 0.8))
		nl.position = Vector3(nx, 1.47, 1.60)
		nl.rotation.y = PI
		root.add_child(nl)
	for ax in [-0.37, -0.91]:
		_add_box(root, Vector3(0.11, 0.010, 0.01), Vector3(ax, 1.47, 1.61), flow_mat)
		_add_box(root, Vector3(0.04, 0.010, 0.01), Vector3(ax - 0.04, 1.486, 1.61), flow_mat, Vector3(0.0, 0.0, 32.0))
		_add_box(root, Vector3(0.04, 0.010, 0.01), Vector3(ax - 0.04, 1.454, 1.61), flow_mat, Vector3(0.0, 0.0, -32.0))

	var chalk_sub := _make_air_caption(
		"每档部分分先写稳  =>  min(x_i + y_i)",
		FONT_HAND_MED,
		42,
		0.00115,
		Color(0.76, 0.92, 1.0, 0.86),
		Color(0.04, 0.10, 0.07, 0.75)
	)
	chalk_sub.position = Vector3(-0.64, 1.18, 1.60)
	chalk_sub.rotation.y = PI
	root.add_child(chalk_sub)

	# Foreground student desk & gently glowing draft notebook
	_add_box(root, Vector3(1.5, 0.05, 0.65), Vector3(-0.10, 0.72, -0.32), desk_mat)
	_r2_draft_mat = StandardMaterial3D.new()
	_r2_draft_mat.albedo_color = Color(0.97, 0.93, 0.84)
	_r2_draft_mat.roughness = 0.82
	_r2_draft_mat.emission_enabled = true
	_r2_draft_mat.emission = Color(1.0, 0.82, 0.44)
	_r2_draft_mat.emission_energy_multiplier = 0.2
	_add_box(root, Vector3(0.24, 0.008, 0.30), Vector3(-0.32, 0.750, -0.32), _r2_draft_mat, Vector3(0.0, -8.0, 0.0))

	# Soft out-of-focus teacher shadow silhouette beside lectern (Zero geometric humans!)
	_r2_coach_sil = MeshInstance3D.new()
	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.78, 1.25)
	_r2_coach_sil.mesh = sqm
	_r2_coach_sil.position = Vector3(0.30, 1.12, 0.44)
	_r2_coach_sil.rotation.y = PI
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_SILHOUETTE
	smat.set_shader_parameter("u_mode", 0)
	smat.set_shader_parameter("u_core_col", Color(0.10, 0.055, 0.024))
	smat.set_shader_parameter("u_rim_col", Color(0.95, 0.70, 0.30))
	smat.set_shader_parameter("u_alpha", 0.44)
	smat.set_shader_parameter("u_rim_strength", 0.30)
	_r2_coach_sil.material_override = smat
	root.add_child(_r2_coach_sil)

	# Elevated above bottom LyricHUD safe zone
	_r2_air_lbl = _make_air_caption(
		"“思路很稳，拿稳该拿的分就够了”",
		FONT_SERIF_BOLD,
		84,
		0.00056,
		Color(1.0, 0.96, 0.84, 1.0),
		Color(0.24, 0.10, 0.02, 0.96)
	)
	_r2_air_lbl.position = Vector3(-0.46, 1.07, 0.20)
	root.add_child(_r2_air_lbl)

	_r2_dust = _create_dust_mm(root, 70, Color(1.0, 0.88, 0.48), 0.0034)


# ==============================================================================
# RECALL 3: Chocolate Bar Macro + Lab Keyboard + Soft Shadow Sweep (No Fake Hand)
# ==============================================================================
func _build_recall_3() -> void:
	var slot := _make_isolated_vp("Recall3_ChocoVP")
	var vp: SubViewport = slot["vp"]
	_add_warm_world_env(vp, Color(0.18, 0.10, 0.04), Color(0.36, 0.20, 0.08), Color(0.05, 0.03, 0.02))

	var root := Node3D.new()
	vp.add_child(root)

	_r3_cam = Camera3D.new()
	_r3_cam_attrs = CameraAttributesPractical.new()
	_r3_cam_attrs.dof_blur_far_enabled = true
	_r3_cam_attrs.dof_blur_far_distance = 0.65
	_r3_cam_attrs.dof_blur_far_transition = 0.42
	_r3_cam_attrs.dof_blur_near_enabled = true
	_r3_cam_attrs.dof_blur_near_distance = 0.10
	_r3_cam_attrs.dof_blur_amount = 0.055
	_r3_cam.attributes = _r3_cam_attrs
	vp.add_child(_r3_cam)

	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0.38, 0.60, 0.22)
	lamp.basis = Basis.looking_at(Vector3(-0.02, 0.0, 0.02) - lamp.position, Vector3.UP)
	lamp.light_color = Color(1.0, 0.76, 0.42)
	lamp.light_energy = 1.28
	lamp.spot_range = 2.8
	lamp.spot_angle = 58.0
	lamp.spot_attenuation = 1.45
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.004
	lamp.shadow_blur = 2.0
	root.add_child(lamp)

	_r3_sweep_light = OmniLight3D.new()
	_r3_sweep_light.position = Vector3(-0.10, 0.22, -0.04)
	_r3_sweep_light.light_color = Color(1.0, 0.88, 0.60)
	_r3_sweep_light.light_energy = 0.38
	_r3_sweep_light.omni_range = 0.72
	_r3_sweep_light.omni_attenuation = 1.25
	root.add_child(_r3_sweep_light)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.70, 0.34)
	rim.light_energy = 0.48
	rim.position = Vector3(-0.8, 0.6, 0.9)
	rim.basis = Basis.looking_at(Vector3(0.6, -0.4, -0.65).normalized(), Vector3.UP)
	root.add_child(rim)

	var desk_mat := _make_pbr_mat(Color(0.16, 0.11, 0.07), 0.92)
	desk_mat.normal_enabled = true
	desk_mat.normal_texture = _tex_desk["normal"]
	desk_mat.normal_scale = 0.15
	desk_mat.uv1_scale = Vector3(3.2, 3.2, 3.2)
	desk_mat.metallic_specular = 0.08
	desk_mat.roughness = 0.92
	_add_box(root, Vector3(1.6, 0.04, 1.1), Vector3(0.0, -0.02, 0.15), desk_mat)

	# Authentic lab_scene.glb mechanical keyboard background-right (-X) with dim warm amber gap glow
	_spawn_lab_keyboard(root, Vector3(-0.24, 0.0, 0.11), Vector3(0.0, 14.0, 0.0), Color(1.0, 0.42, 0.12), 0.075)

	# Background-left SukaSuka_Book cover
	var book_group := Node3D.new()
	book_group.position = Vector3(0.21, 0.0, 0.11)
	book_group.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	root.add_child(book_group)
	var pages_mat := _make_pbr_mat(Color(0.84, 0.79, 0.69), 0.78)
	_add_box(book_group, Vector3(0.148, 0.022, 0.210), Vector3(0.0, 0.011, 0.0), pages_mat)
	var cover_mat := StandardMaterial3D.new()
	cover_mat.albedo_texture = BOOK_COVER_TEX
	cover_mat.albedo_color = Color(0.82, 0.78, 0.74)
	cover_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cover_mat.roughness = 0.52
	cover_mat.metallic_specular = 0.30
	var cover_q := MeshInstance3D.new()
	var cqm := PlaneMesh.new()
	cqm.size = Vector2(0.148, 0.210)
	cover_q.mesh = cqm
	cover_q.position = Vector3(0.0, 0.0226, 0.0)
	cover_q.material_override = cover_mat
	book_group.add_child(cover_q)

	_r3_choco_rig = Node3D.new()
	_r3_choco_rig.rotation_degrees = Vector3(0.0, -12.0, 0.0)
	root.add_child(_r3_choco_rig)
	_build_chocolate_bar(_r3_choco_rig)

	# Soft tabletop arm/hand shadow sweep (Zero geometric hovering hands or cylinders!)
	_r3_shadow_sweep = MeshInstance3D.new()
	var sqm := PlaneMesh.new()
	sqm.size = Vector2(0.42, 0.22)
	_r3_shadow_sweep.mesh = sqm
	_r3_shadow_sweep.position = Vector3(-0.04, 0.002, 0.04)
	_r3_shadow_sweep.rotation_degrees = Vector3(0.0, -24.0, 0.0)
	_r3_shadow_mat = ShaderMaterial.new()
	_r3_shadow_mat.shader = SHADER_SILHOUETTE
	_r3_shadow_mat.set_shader_parameter("u_mode", 1)
	_r3_shadow_mat.set_shader_parameter("u_core_col", Color(0.04, 0.02, 0.01))
	_r3_shadow_mat.set_shader_parameter("u_alpha", 0.0)
	_r3_shadow_sweep.material_override = _r3_shadow_mat
	root.add_child(_r3_shadow_sweep)

	# Centered smaller caption cleanly below chocolate & safely above LyricHUD
	_r3_air_shadow = _make_air_caption(
		"“明天放轻松，吃块巧克力补充能量！”",
		FONT_SERIF_BOLD,
		64,
		0.000124,
		Color(0.02, 0.01, 0.0, 0.72),
		Color(0.0, 0.0, 0.0, 0.65),
		22
	)
	_r3_air_shadow.position = Vector3(-0.012, 0.008, -0.086)
	_r3_air_shadow.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	_r3_air_shadow.render_priority = 2
	root.add_child(_r3_air_shadow)

	_r3_air_lbl = _make_air_caption(
		"“明天放轻松，吃块巧克力补充能量！”",
		FONT_SERIF_BOLD,
		64,
		0.000124,
		Color(1.0, 0.97, 0.86, 1.0),
		Color(0.14, 0.04, 0.01, 0.98),
		20
	)
	_r3_air_lbl.position = Vector3(-0.010, 0.010, -0.088)
	root.add_child(_r3_air_lbl)

	_r3_dust = _create_dust_mm(root, 32, Color(1.0, 0.85, 0.46), 0.0014)


func _build_chocolate_bar(parent: Node3D) -> void:
	var cocoa_mat := StandardMaterial3D.new()
	cocoa_mat.albedo_color = Color(0.14, 0.062, 0.028)
	cocoa_mat.roughness = 0.30
	cocoa_mat.metallic_specular = 0.52
	_add_box(parent, Vector3(0.036, 0.007, 0.052), Vector3(-0.060, 0.0035, 0.0), cocoa_mat)
	for ix in 2:
		for iz in 2:
			var bx := -0.069 + float(ix) * 0.017
			var bz := -0.0125 + float(iz) * 0.025
			_add_box(parent, Vector3(0.015, 0.007, 0.022), Vector3(bx, 0.0095, bz), cocoa_mat)
			_add_box(parent, Vector3(0.011, 0.0025, 0.018), Vector3(bx, 0.0138, bz), cocoa_mat)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 12
	var nz := 10
	var x0 := -0.046
	var x1 := -0.013
	var z0 := -0.0275
	var z1 := 0.0275
	for ix in nx:
		for iz in nz:
			var u0 := float(ix) / float(nx)
			var u1 := float(ix + 1) / float(nx)
			var v0 := float(iz) / float(nz)
			var v1 := float(iz + 1) / float(nz)
			var p00 := _foil_vert(x0, x1, z0, z1, u0, v0)
			var p10 := _foil_vert(x0, x1, z0, z1, u1, v0)
			var p01 := _foil_vert(x0, x1, z0, z1, u0, v1)
			var p11 := _foil_vert(x0, x1, z0, z1, u1, v1)
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
	st.generate_normals()
	var foil_inst := MeshInstance3D.new()
	foil_inst.mesh = st.commit()
	var foil_mat := StandardMaterial3D.new()
	foil_mat.albedo_color = Color(0.95, 0.87, 0.70)
	foil_mat.metallic = 0.94
	foil_mat.roughness = 0.16
	foil_mat.metallic_specular = 0.88
	foil_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	foil_inst.material_override = foil_mat
	parent.add_child(foil_inst)

	_add_box(parent, Vector3(0.032, 0.014, 0.054), Vector3(-0.029, 0.007, 0.0), foil_mat)
	_add_box(parent, Vector3(0.010, 0.005, 0.054), Vector3(0.081, 0.005, 0.0), foil_mat)

	var wrap_mat := _make_pbr_mat(Color(0.46, 0.12, 0.05), 0.68)
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.92, 0.70, 0.24)
	gold_mat.metallic = 0.82
	gold_mat.roughness = 0.24
	_add_box(parent, Vector3(0.092, 0.0165, 0.057), Vector3(0.031, 0.00825, 0.0), wrap_mat)
	_add_box(parent, Vector3(0.007, 0.0172, 0.058), Vector3(-0.011, 0.0086, 0.0), gold_mat)
	_add_box(parent, Vector3(0.007, 0.0172, 0.058), Vector3(0.073, 0.0086, 0.0), gold_mat)

	var wrap_lbl := Label3D.new()
	wrap_lbl.position = Vector3(0.031, 0.01665, 0.0)
	wrap_lbl.rotation_degrees = Vector3(-90.0, 180.0, 0.0)
	wrap_lbl.font = FONT_SERIF_BOLD
	wrap_lbl.font_size = 40
	wrap_lbl.pixel_size = 0.00020
	wrap_lbl.modulate = Color(0.95, 0.80, 0.36, 0.92)
	wrap_lbl.outline_modulate = Color(0.28, 0.07, 0.02, 0.28)
	wrap_lbl.outline_size = 1
	wrap_lbl.shaded = true
	wrap_lbl.text = "GOOD LUCK\nNOIP 2025"
	parent.add_child(wrap_lbl)


func _foil_vert(x0: float, x1: float, z0: float, z1: float, u: float, v: float) -> Vector3:
	var x := lerpf(x0, x1, u)
	var z := lerpf(z0, z1, v)
	var fold := sin(u * 24.0 + v * 16.0) * 0.0014 + cos(u * 38.0 - v * 28.0) * 0.0010
	var bevel := 1.0 - pow(absf(v * 2.0 - 1.0), 4.0) * 0.22
	var y := 0.0156 * bevel + fold
	return Vector3(x, y, z)


# ==============================================================================
# PURE-FUNCTION DETERMINISTIC UPDATE
# ==============================================================================
func apply_state(t: float) -> void:
	var active := (t >= T_START and t < T_END)
	visible = active
	if not active:
		for vp in _vps:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		for vw in _views:
			vw.visible = false
		return

	var seg := 0
	if t >= T_R3:
		seg = 2
	elif t >= T_R2:
		seg = 1

	for i in _vps.size():
		var is_cur := (i == seg)
		_vps[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_cur else SubViewport.UPDATE_DISABLED
		_views[i].visible = is_cur

	var flare := 0.0
	var cut_flash := 0.0
	if absf(t - T_R2) < 0.10:
		cut_flash = (1.0 - absf(t - T_R2) / 0.10) * 0.72
	elif absf(t - T_R3) < 0.10:
		cut_flash = (1.0 - absf(t - T_R3) / 0.10) * 0.72
	elif absf(t - T_START) < 0.10:
		cut_flash = (1.0 - absf(t - T_START) / 0.10) * 0.55

	if seg == 0:
		if not _r1_ac_rendered and _r1_ac_vp != null:
			_r1_ac_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			_r1_ac_rendered = true
		var u := clampf((t - T_START) / (T_R2 - T_START), 0.0, 1.0)
		_apply_recall_1(u, t)
	elif seg == 1:
		var u := clampf((t - T_R2) / (T_R3 - T_R2), 0.0, 1.0)
		flare = _apply_recall_2(u, t)
	else:
		var u := clampf((t - T_R3) / (T_END - T_R3), 0.0, 1.0)
		_apply_recall_3(u, t)

	_fx_mat.set_shader_parameter("u_time", t)
	_fx_mat.set_shader_parameter("u_flare", flare)
	_fx_mat.set_shader_parameter("u_cut_flash", cut_flash)


func _apply_recall_1(u: float, t: float) -> void:
	# Soft warm companion shadow leans gently beside frame right without primitive geometry
	_r1_companion_sil.position = Vector3(-0.72 + u * 0.06, 1.05 + sin(u * PI) * 0.03, -0.18)
	_r1_sil_mat.set_shader_parameter("u_alpha", 0.52 + 0.16 * sin(u * PI))

	var push := smoothstep(0.0, 1.0, u)
	var cam_pos := Vector3(0.32, 1.12, -1.22).lerp(Vector3(0.12, 1.07, -0.92), push)
	var cam_tgt := Vector3(-0.26, 1.01, 0.08)
	_r1_cam.position = cam_pos
	_r1_cam.basis = Basis.looking_at((cam_tgt - cam_pos).normalized(), Vector3.UP)
	_r1_cam.fov = lerpf(46.0, 40.0, push)
	_r1_cam_attrs.dof_blur_far_distance = cam_pos.distance_to(cam_tgt) + 0.50

	_r1_air_lbl.position = Vector3(-0.20, 1.29 + u * 0.02, -0.02)
	var a_txt := clampf(u / 0.25, 0.0, 1.0)
	_r1_air_lbl.modulate.a = a_txt
	_r1_air_lbl.outline_modulate.a = 0.96 * a_txt
	_orient_label_to_cam(_r1_air_lbl, cam_pos)

	_update_dust_mm(_r1_dust, t, Vector3(-0.2, 1.10, 0.0), Vector3(1.2, 0.7, 0.9))


func _apply_recall_2(u: float, t: float) -> float:
	_r2_coach_sil.position = Vector3(0.30 - 0.05 * sin(u * PI), 1.12, 0.44 - 0.12 * sin(u * PI))
	_r2_draft_mat.emission_energy_multiplier = 0.15 + 0.55 * smoothstep(0.1, 0.85, u)

	# First-person cushioned camera dip & warm rebound expressing a gentle pat on the shoulder
	var pat_dip := sin(clampf((u - 0.28) / 0.48, 0.0, 1.0) * PI)
	var tilt_up := smoothstep(0.22, 0.95, u)
	var sway_x := 0.014 * sin(u * PI * 2.0)
	var cam_pos := Vector3(-0.30 + sway_x, 1.10 - pat_dip * 0.024, -1.04)
	var cam_tgt := Vector3(-0.14, lerpf(1.16, 1.44, tilt_up) - pat_dip * 0.035, 0.72)
	_r2_cam.position = cam_pos
	_r2_cam.basis = Basis.looking_at((cam_tgt - cam_pos).normalized(), Vector3.UP)
	_r2_cam.fov = lerpf(47.0, 43.0, tilt_up)
	_r2_cam_attrs.dof_blur_far_distance = cam_pos.distance_to(cam_tgt) + 0.65

	var a_txt := clampf(u / 0.25, 0.0, 1.0)
	_r2_air_lbl.modulate.a = a_txt
	_r2_air_lbl.outline_modulate.a = 0.96 * a_txt
	_orient_label_to_cam(_r2_air_lbl, cam_pos)

	_update_dust_mm(_r2_dust, t, Vector3(-0.15, 1.25, 0.45), Vector3(1.5, 0.85, 1.2))
	return smoothstep(0.30, 0.95, u) * 0.90


func _apply_recall_3(u: float, t: float) -> void:
	# Chocolate settles gently along subtle arc to desk center + cushioned micro bounce
	var place := clampf(u / 0.46, 0.0, 1.0)
	var place_ease := 1.0 - pow(1.0 - place, 3.0)
	var bar_y := lerpf(0.085, 0.0, place_ease)
	var bar_z := lerpf(0.055, 0.0, place_ease)
	if u >= 0.46 and u < 0.60:
		bar_y += sin((u - 0.46) / 0.14 * PI) * 0.0018
	_r3_choco_rig.position = Vector3(0.0, bar_y, bar_z)

	# Soft reaching tabletop shadow sweeps gently across illuminated desk grain & withdraws (zero geometric hand)
	var sh_in := clampf(u / 0.42, 0.0, 1.0)
	var sh_out := smoothstep(0.45, 0.85, u)
	_r3_shadow_sweep.position = Vector3(lerpf(0.14, 0.01, sh_in) + sh_out * 0.16, 0.002, lerpf(-0.06, -0.035, sh_in) - sh_out * 0.06)
	_r3_shadow_mat.set_shader_parameter("u_alpha", 0.68 * sin(clampf(u / 0.88, 0.0, 1.0) * PI))

	var sw_p := clampf((u - 0.40) / 0.46, 0.0, 1.0)
	_r3_sweep_light.position = Vector3(lerpf(-0.14, 0.12, sw_p), 0.072, -0.045)
	_r3_sweep_light.light_energy = 0.65 + 1.15 * sin(sw_p * PI)

	var push := smoothstep(0.05, 0.82, u)
	var cam_pos := Vector3(0.015, 0.22, -0.40).lerp(Vector3(-0.01, 0.145, -0.285), push)
	var cam_tgt := Vector3(-0.01, 0.006, 0.00)
	_r3_cam.position = cam_pos
	_r3_cam.basis = Basis.looking_at((cam_tgt - cam_pos).normalized(), Vector3.UP)
	_r3_cam.fov = lerpf(40.0, 34.5, push)
	_r3_cam_attrs.dof_blur_far_distance = cam_pos.distance_to(cam_tgt) + 0.35
	_r3_cam_attrs.dof_blur_near_distance = maxf(0.06, cam_pos.distance_to(cam_tgt) - 0.18)

	var a_txt := smoothstep(0.28, 0.54, u)
	_r3_air_lbl.modulate.a = a_txt
	_r3_air_lbl.outline_modulate.a = 0.98 * a_txt
	_r3_air_shadow.modulate.a = 0.72 * a_txt
	_r3_air_shadow.outline_modulate.a = 0.65 * a_txt
	_orient_label_to_cam(_r3_air_lbl, cam_pos)
	_orient_label_to_cam(_r3_air_shadow, cam_pos)

	_update_dust_mm(_r3_dust, t, Vector3(0.0, 0.12, 0.02), Vector3(0.32, 0.16, 0.22))


# ==============================================================================
# High-Res Authentic Luogu AC Monitor Interface (for Recall 1 Neighbor Screen)
# ==============================================================================
class _LuoguACMonitorCanvas extends Control:
	var _font_bold: Font
	var _font_reg: Font
	var _font_code: Font

	func setup(fbold: Font, freg: Font, fcode: Font) -> void:
		_font_bold = fbold
		_font_reg = freg
		_font_code = fcode
		queue_redraw()

	func _draw() -> void:
		if _font_bold == null:
			return
		var w := 960.0
		var h := 540.0
		# Light Luogu judge detail page with crisp dark top navbar
		draw_rect(Rect2(0, 0, w, h), Color(0.94, 0.96, 0.98), true)
		draw_rect(Rect2(0, 0, w, 58), Color(0.11, 0.15, 0.22), true)
		draw_rect(Rect2(24, 13, 64, 32), Color(0.18, 0.52, 0.92), true)
		draw_string(_font_bold, Vector2(24, 36), "洛谷", HORIZONTAL_ALIGNMENT_CENTER, 64, 20, Color.WHITE)
		draw_string(_font_bold, Vector2(106, 37), "P14635 [NOIP2025] 糖果店  ·  评测详情 #R19402588", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.90, 0.94, 1.0))

		# Header status bar with prominent dark matte green AC 100 badge (#2D9A47)
		draw_rect(Rect2(26, 76, w - 52, 76), Color.WHITE, true)
		draw_rect(Rect2(26, 76, w - 52, 76), Color(0.84, 0.87, 0.92), false, 1.5)
		draw_rect(Rect2(44, 91, 152, 46), Color(0.176, 0.604, 0.278), true)
		draw_string(_font_code, Vector2(44, 122), "AC  100", HORIZONTAL_ALIGNMENT_CENTER, 152, 26, Color.WHITE)
		draw_string(_font_bold, Vector2(216, 121), "Accepted  ·  所有测试点均已通过", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.12, 0.16, 0.22))
		draw_string(_font_code, Vector2(690, 121), "42ms  /  4.2MB  ·  C++17", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.36, 0.42, 0.52))

		# Left Column: Clean dark code editor snippet
		draw_rect(Rect2(26, 170, 460, 344), Color(0.08, 0.11, 0.16), true)
		draw_rect(Rect2(26, 170, 460, 34), Color(0.13, 0.17, 0.25), true)
		draw_string(_font_code, Vector2(40, 193), "candy_ac.cpp", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.68, 0.82, 0.98))
		var code_lines := [
			"sort(a.begin(), a.end());",
			"ll ans = (m / min_pair) * 2;",
			"for (int i = 0; i < n; ++i) {",
			"    pref += a[i].first;",
			"    if (pref > m) break;",
			"    ll rem = m - pref;",
			"    ans = max(ans, i+1+(rem/min_pair)*2);",
			"}",
			"cout << ans << '\\n';",
		]
		for i in code_lines.size():
			draw_string(_font_code, Vector2(38, 232 + float(i) * 29), "%2d  %s" % [i + 12, code_lines[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.76, 0.94, 0.82))

		# Right Column: 10 crisp green AC test-case tiles
		draw_rect(Rect2(506, 170, 428, 344), Color.WHITE, true)
		draw_rect(Rect2(506, 170, 428, 344), Color(0.84, 0.87, 0.92), false, 1.5)
		draw_string(_font_bold, Vector2(526, 200), "测试点信息 (10 / 10 Accepted)", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.14, 0.18, 0.26))
		for idx in 10:
			var col_i := idx % 2
			var row_i := idx / 2
			var tx := 526.0 + float(col_i) * 198.0
			var ty := 218.0 + float(row_i) * 56.0
			draw_rect(Rect2(tx, ty, 186, 46), Color(0.176, 0.604, 0.278), true)
			draw_string(_font_code, Vector2(tx + 12, ty + 21), "#%d  AC" % (idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
			draw_string(_font_code, Vector2(tx + 12, ty + 39), "%dms / 420KB" % (6 + (idx * 3) % 11), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.86, 0.98, 0.88))
