extends Node3D

const CHTHOLLY_GLB := preload("res://assets/models/chtholly_climax.glb")
const CHTHOLLY_STAND_PATH := "res://assets/models/chtholly_stand.glb"
const FONT_UI_BOLD := preload("res://assets/fonts/SourceHanSansCN-Bold.otf")
const FONT_SERIF_BOLD := preload("res://assets/fonts/SourceHanSerifCN-Bold.otf")
const FONT_CODE := preload("res://assets/fonts/code_font.tres")
const SHADER_SHIELD := preload("res://shaders/odt_hex_shield.gdshader")
const SHADER_RIPPLE := preload("res://shaders/glow_ripple.gdshader")
const SHADER_FOG := preload("res://shaders/tle_fog.gdshader")
const SHADER_FRESNEL := preload("res://shaders/chtholly_fresnel.gdshader")
const SHADER_SENIORIOUS := preload("res://shaders/seniorious_blade.gdshader")
const SHADER_ROAD := preload("res://shaders/light_road.gdshader")
const SHADER_TEARDROP := preload("res://shaders/teardrop.gdshader")

# Exact Blade_Intact forward piercing vector from Mat_BladeText endpoints
const BLADE_FORWARD_AXIS := Vector3(-0.9354, -0.3404, 0.0958)
const BLADE_RETREAT_AXIS := Vector3(0.9354, 0.3404, -0.0958)
const SENIORIOUS_UP_AXIS := Vector3(-0.1657, 0.9862, 0.0)
const BLADE_TIP_LOCAL := Vector3(-0.7378, 0.7425, 0.0349)

# Climax Timeline Constants (strictly aligned with mv_lyrics_aligned_chars.json)
const C1_START := 84.09
const C2_START := 204.08
const WINDUP_DUR := 0.18
const FLIGHT_DUR := 0.24
const C1_IMPACT_T := 84.51       # C1_START + 0.42
const C2_SHIELD_HIT_DT := 0.406  # blade tip reaches curved ODT dome apex
const C2_HITSTOP_DUR := 0.06
const C2_SHATTER_DT := 0.466
const C2_BLADE_LOCK_RETREAT := 1.12
const SHIELD_DOME_RADIUS := 0.92
const SHIELD_DOME_CAP_DEG := 52.0

const TEAR_EYE_ORIGIN := Vector3(0.51, 1.37, -0.075)
const TEAR_MID_POS := Vector3(0.32, 0.72, -0.15)
const TEAR_LAND_POS := Vector3(0.0, -5.80, 0.0)

var _chtholly_root: Node3D
var _stand_root: Node3D
var _silhouette_group: Node3D
var _body_mesh: MeshInstance3D
var _seniorious_mesh: MeshInstance3D
var _body_fresnel_mat: ShaderMaterial
var _seniorious_mat: ShaderMaterial

var _blade_intact: Node3D
var _blade_mesh_orig: Mesh
var _blade_mesh_pure: ArrayMesh
var _blade_mat0: StandardMaterial3D
var _blade_mat1: StandardMaterial3D
var _blade_pure_mat: ShaderMaterial
var _blade_trail: MeshInstance3D
var _blade_trail_mat: ShaderMaterial
var _blade_shards_parent: Node3D
var _shards: Array[Dictionary] = []

var _odt_panels: Array[Node3D] = []
var _red_text_group: Node3D
var _right_label: Label3D
var _right_shadow: Label3D
var _bottom_label: Label3D
var _bottom_shadow: Label3D
var _dust_mm: MultiMeshInstance3D
var _impact_burst_mm: MultiMeshInstance3D
var _dust_particles: GPUParticles3D
var _dust_part_mat: StandardMaterial3D

var _tear_group: Node3D
var _tear_mesh: MeshInstance3D
var _tear_floor_mirror: MeshInstance3D
var _tear_floor_mat: ShaderMaterial
var _ripple_mesh: MeshInstance3D
var _ripple_mat: ShaderMaterial

var _shield_group: Node3D
var _shield_mat: ShaderMaterial
var _shield_label: Label3D
var _shield_apex_dir: Vector3 = Vector3.ZERO
var _shield_impact_pos: Vector3 = Vector3.ZERO

var _road_group: Node3D
var _road_mesh: MeshInstance3D
var _road_mat: ShaderMaterial
var _monoliths: Array[Dictionary] = []
var _speed_streaks_mm: MultiMeshInstance3D
var _fog_group: Node3D
var _fog_mats: Array[ShaderMaterial] = []
var _fog_labels: Array[Label3D] = []
var _break_arc_mesh: MeshInstance3D
var _break_arc_mat: ShaderMaterial


static func get_c1_tear_pos(t: float) -> Vector3:
	if t <= C1_IMPACT_T:
		return TEAR_EYE_ORIGIN
	if t < 87.50:
		var dur_a := 87.50 - C1_IMPACT_T
		var u := clampf((t - C1_IMPACT_T) / dur_a, 0.0, 1.0)
		var u_x := 1.0 - pow(1.0 - u, 1.45)
		var u_z := u * u * (3.0 - 2.0 * u)
		var x := lerpf(TEAR_EYE_ORIGIN.x, TEAR_MID_POS.x, u_x)
		var z := lerpf(TEAR_EYE_ORIGIN.z, TEAR_MID_POS.z, u_z)
		var y := lerpf(TEAR_EYE_ORIGIN.y, TEAR_MID_POS.y, u) + 0.06 * sin(u * PI)
		return Vector3(x, y, z)
	var dur_b := 3.00
	var dt := clampf(t - 87.50, 0.0, dur_b)
	var s := dt / dur_b
	var s_e := s * s * (3.0 - 2.0 * s)
	var v0_y := (TEAR_MID_POS.y - TEAR_EYE_ORIGIN.y - 0.06 * PI) / (87.50 - C1_IMPACT_T)
	var accel_y := (TEAR_LAND_POS.y - TEAR_MID_POS.y - v0_y * dur_b) / (dur_b * dur_b)
	var x := lerpf(TEAR_MID_POS.x, TEAR_LAND_POS.x, s_e)
	var z := lerpf(TEAR_MID_POS.z, TEAR_LAND_POS.z, s_e)
	var y := TEAR_MID_POS.y + v0_y * dt + accel_y * dt * dt
	return Vector3(x, y, z)


static func _smooth_accel_progress(u: float, accel_frac: float = 0.18) -> float:
	var uc := clampf(u, 0.0, 1.0)
	var a := clampf(accel_frac, 0.02, 0.50)
	var norm := 1.0 - 0.5 * a
	if uc < a:
		return (0.5 * uc * uc / a) / norm
	return (uc - 0.5 * a) / norm


static func get_road_cam_z(t: float) -> float:
	if t < 150.0:
		if t < 96.40:
			return -1.40
		var p := _smooth_accel_progress(clampf((t - 96.40) / (111.68 - 96.40), 0.0, 1.0), 0.18)
		return lerpf(-1.40, 21.0, p)
	else:
		if t < 209.60:
			return -1.40
		if t < 211.00:
			return lerpf(-1.40, 1.20, smoothstep(209.60, 211.00, t))
		var p := _smooth_accel_progress(clampf((t - 211.0) / (225.5 - 211.0), 0.0, 1.0), 0.16)
		return lerpf(1.20, 21.5, p)


func _ready() -> void:
	_setup_chtholly_model()
	_setup_odt_panels()
	_setup_blade_trail()
	_setup_red_black_labels()
	_setup_dust_multimesh()
	_setup_tear_and_ripple()
	_setup_hex_shield()
	_setup_light_road_and_fog()
	apply_state(0.0)


func _setup_chtholly_model() -> void:
	_chtholly_root = CHTHOLLY_GLB.instantiate() as Node3D
	_chtholly_root.name = "ChthollyModel"
	add_child(_chtholly_root)

	if ResourceLoader.exists(CHTHOLLY_STAND_PATH):
		var st_scene := load(CHTHOLLY_STAND_PATH) as PackedScene
		if st_scene != null:
			_stand_root = st_scene.instantiate() as Node3D
			_stand_root.visible = false
			add_child(_stand_root)

	_silhouette_group = Node3D.new()
	_silhouette_group.name = "SilhouetteRecoilGroup"
	_chtholly_root.add_child(_silhouette_group)

	_body_mesh = _chtholly_root.find_child("chtholly_body", true, false) as MeshInstance3D
	if _body_mesh != null:
		_body_mesh.reparent(_silhouette_group, true)
		_body_fresnel_mat = ShaderMaterial.new()
		_body_fresnel_mat.shader = SHADER_FRESNEL
		_body_fresnel_mat.set_shader_parameter("u_rim_color", Color(1.0, 0.56, 0.08))
		_body_fresnel_mat.set_shader_parameter("u_dawn_rim_color", Color(0.45, 0.88, 1.0))
		_body_fresnel_mat.set_shader_parameter("u_rim_power", 2.6)
		_body_fresnel_mat.set_shader_parameter("u_rim_intensity", 2.6)
		_body_fresnel_mat.set_shader_parameter("u_dawn_mix", 0.0)
		_body_mesh.set_surface_override_material(0, _body_fresnel_mat)

	_seniorious_mesh = _chtholly_root.find_child("Seniorious_Blade", true, false) as MeshInstance3D
	if _seniorious_mesh != null:
		_seniorious_mesh.reparent(_silhouette_group, true)
		_seniorious_mesh.position = SENIORIOUS_UP_AXIS * 0.058 + Vector3(0.014, 0.0, 0.0)
		_seniorious_mat = ShaderMaterial.new()
		_seniorious_mat.shader = SHADER_SENIORIOUS
		_seniorious_mat.set_shader_parameter("u_rim_color", Color(1.0, 0.56, 0.08))
		_seniorious_mat.set_shader_parameter("u_dawn_rim_color", Color(0.45, 0.88, 1.0))
		_seniorious_mat.set_shader_parameter("u_rim_power", 2.6)
		_seniorious_mat.set_shader_parameter("u_rim_intensity", 2.6)
		_seniorious_mat.set_shader_parameter("u_dawn_mix", 0.0)
		_seniorious_mesh.set_surface_override_material(0, _seniorious_mat)

	_blade_intact = _chtholly_root.find_child("Blade_Intact", true, false) as Node3D
	if _blade_intact is MeshInstance3D:
		var bi := _blade_intact as MeshInstance3D
		_blade_mesh_orig = bi.mesh
		_blade_mesh_pure = _build_pure_blade_mesh(bi.mesh)
		_blade_mat0 = StandardMaterial3D.new()
		_blade_mat0.albedo_color = Color(0.92, 0.94, 0.98, 1.0)
		_blade_mat0.roughness = 0.28
		_blade_mat0.metallic = 0.30
		_blade_mat0.emission_enabled = true
		_blade_mat0.emission = Color(0.92, 0.88, 0.82)
		_blade_mat0.emission_energy_multiplier = 0.28
		_blade_pure_mat = _build_forged_blade_material()
		bi.set_surface_override_material(0, _blade_mat0)
		if bi.mesh != null and bi.mesh.get_surface_count() > 1:
			_blade_mat1 = StandardMaterial3D.new()
			_blade_mat1.albedo_color = Color(0.24, 0.24, 0.28, 1.0)
			_blade_mat1.roughness = 0.7
			bi.set_surface_override_material(1, _blade_mat1)

	_blade_shards_parent = _chtholly_root.find_child("Blade_Shards", true, false) as Node3D
	if _blade_shards_parent != null:
		for child in _blade_shards_parent.get_children():
			if child is Node3D:
				var nd := child as Node3D
				var idx := _shards.size()
				var h1 := fposmod(sin(float(idx + 1) * 12.9898) * 43758.5453, 1.0)
				var h2 := fposmod(sin(float(idx + 1) * 78.233) * 24634.6345, 1.0)
				var h3 := fposmod(sin(float(idx + 1) * 45.164) * 19532.1234, 1.0)
				var spread := Vector3((h1 - 0.5) * 4.2, (h2 - 0.32) * 3.8, (h3 - 0.5) * 3.4)
				var outward := (BLADE_FORWARD_AXIS * 0.85 + spread * 0.95).normalized()
				var spd := 2.8 + h1 * 4.0
				var rot_vel := Vector3((h1 - 0.5) * 14.0, (h2 - 0.5) * 14.0, (h3 - 0.5) * 14.0)
				if nd is MeshInstance3D:
					var mi := nd as MeshInstance3D
					var sm := StandardMaterial3D.new()
					sm.albedo_color = Color(0.88, 0.96, 1.0, 1.0)
					sm.emission_enabled = true
					sm.emission = Color(0.32, 0.86, 1.0).lerp(Color(1.0, 0.84, 0.42), h3 * 0.45)
					sm.emission_energy_multiplier = 1.65
					for surf_i in mi.mesh.get_surface_count():
						mi.set_surface_override_material(surf_i, sm)
				_shards.append({
					"node": nd,
					"rest_pos": nd.position,
					"rest_basis": nd.basis,
					"vel": outward * spd,
					"rot_vel": rot_vel,
					"lane_x": -1.65 + fmod(float(idx), 2.0) * 3.30 + (h1 - 0.5) * 0.85,
					"lane_y": 0.25 + h2 * 1.45,
					"lane_z": 2.2 + float(idx) * 0.68,
				})


func _build_forged_blade_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;

void fragment() {
	vec3 N = normalize(NORMAL);
	vec3 V = normalize(VIEW);
	float ndv = clamp(abs(dot(N, V)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.8);
	// Deep forged obsidian-steel core matching dusk silhouette mood + sharp sunset rim
	ALBEDO = mix(vec3(0.028, 0.015, 0.022), vec3(0.095, 0.024, 0.032), rim * 0.65);
	METALLIC = 0.56;
	ROUGHNESS = 0.28;
	SPECULAR = 0.52;
	vec3 dusk_rim = mix(vec3(0.45, 0.05, 0.06), vec3(1.0, 0.48, 0.14), smoothstep(0.18, 0.85, rim));
	EMISSION = vec3(0.045, 0.008, 0.014) + dusk_rim * rim * 1.95;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


func _build_pure_blade_mesh(src_mesh: Mesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if src_mesh == null:
		return st.commit()
	var arrays := src_mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var axis := BLADE_FORWARD_AXIS.normalized()
	var c0 := Vector3(0.8057, 1.3042, -0.1232)
	var tri_count := (indices.size() / 3) if indices.size() > 0 else (verts.size() / 3)
	for ti in tri_count:
		var i0 := indices[ti * 3] if indices.size() > 0 else ti * 3
		var i1 := indices[ti * 3 + 1] if indices.size() > 0 else ti * 3 + 1
		var i2 := indices[ti * 3 + 2] if indices.size() > 0 else ti * 3 + 2
		var v0 := verts[i0]
		var v1 := verts[i1]
		var v2 := verts[i2]
		var centroid := (v0 + v1 + v2) / 3.0
		if axis.dot(centroid - c0) < 0.062:
			continue
		for v: Vector3 in [v0, v1, v2]:
			var d := axis.dot(v - c0)
			var perp: Vector3 = (v - c0) - axis * d
			var d_new: float
			if d < 1.65:
				d_new = lerpf(-3.60, 1.85, (d - 0.062) / (1.65 - 0.062))
			else:
				d_new = lerpf(1.85, 3.20, (d - 1.65) / (2.20 - 1.65))
			st.add_vertex(c0 + axis * d_new + perp * 1.32)
	st.generate_normals()
	return st.commit()


func _setup_odt_panels() -> void:
	if _blade_intact == null:
		return
	var c0 := Vector3(0.8057, 1.3042, -0.1232)
	var c1 := BLADE_TIP_LOCAL
	var x_axis := (c1 - c0).normalized()
	var z_axis := Vector3(-0.0901, -0.0328, -0.9954).normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	var panel_basis := Basis(x_axis, y_axis, z_axis).orthonormalized()

	var panel_sh := Shader.new()
	panel_sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled;
void fragment() {
	vec2 b = min(UV, 1.0 - UV);
	float border = max(smoothstep(0.026, 0.008, b.y), smoothstep(0.006, 0.002, b.x));
	vec3 bg = mix(vec3(0.055, 0.012, 0.022), vec3(0.11, 0.022, 0.034), UV.y);
	vec3 rim = vec3(0.95, 0.42, 0.20);
	ALBEDO = mix(bg, rim * 1.35, border);
	ALPHA = mix(0.88, 0.96, border);
}
"""
	var pmat := ShaderMaterial.new()
	pmat.shader = panel_sh

	var specs := [
		{
			"pos": c0.lerp(c1, 0.16) + z_axis * 0.082,
			"size": Vector2(0.72, 0.088),
			"text": "需要实现两个操作：\n1 l r v: 将a序列l~r位置的值修改为v。"
		},
		{
			"pos": c0.lerp(c1, 0.72) + z_axis * 0.088,
			"size": Vector2(0.84, 0.088),
			"text": "对于测试点 2，无操作一；\n对于测试点 3，保证操作一中 r-l+1<=10;"
		},
	]
	for sp in specs:
		var holder := Node3D.new()
		holder.position = sp["pos"]
		holder.basis = panel_basis
		_blade_intact.add_child(holder)

		var bg := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = sp["size"]
		bg.mesh = qm
		bg.material_override = pmat
		holder.add_child(bg)

		var lbl := Label3D.new()
		lbl.position = Vector3(0.0, 0.0, 0.006)
		lbl.font = FONT_UI_BOLD
		lbl.font_size = 28
		lbl.pixel_size = 0.00068
		lbl.modulate = Color(1.0, 0.94, 0.80, 1.0)
		lbl.outline_size = 10
		lbl.outline_modulate = Color(0.05, 0.01, 0.02, 0.96)
		lbl.text = sp["text"]
		lbl.shaded = false
		holder.add_child(lbl)
		_odt_panels.append(holder)


func _setup_blade_trail() -> void:
	if _blade_intact == null:
		return
	var c0 := Vector3(0.8057, 1.3042, -0.1232)
	var c1 := BLADE_TIP_LOCAL
	var x_axis := (c1 - c0).normalized()
	var z_axis := Vector3(-0.0901, -0.0328, -0.9954).normalized()
	var y_axis := z_axis.cross(x_axis).normalized()

	_blade_trail = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(3.6, 0.34)
	_blade_trail.mesh = qm
	_blade_trail.position = c0 + BLADE_RETREAT_AXIS * 0.65
	_blade_trail.basis = Basis(x_axis, y_axis, z_axis).orthonormalized()

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform float u_alpha : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float tail = pow(smoothstep(0.0, 0.88, UV.x), 1.6);
	float head = smoothstep(1.0, 0.78, UV.x);
	float sy = sin(clamp(UV.y, 0.0, 1.0) * 3.14159265);
	float core_y = pow(sy, 2.4);
	float halo_y = pow(sy, 1.1) * 0.28;
	ALBEDO = mix(vec3(1.0, 0.86, 0.58), vec3(1.0, 0.99, 0.95), core_y);
	ALPHA = u_alpha * tail * head * (core_y * 0.95 + halo_y);
}
"""
	_blade_trail_mat = ShaderMaterial.new()
	_blade_trail_mat.shader = sh
	_blade_trail_mat.set_shader_parameter("u_alpha", 0.0)
	_blade_trail.material_override = _blade_trail_mat
	_blade_intact.add_child(_blade_trail)


func _setup_red_black_labels() -> void:
	_red_text_group = Node3D.new()
	add_child(_red_text_group)

	# Warm amber-orange outer glow halo behind crimson text so edges stand out over pure black silhouettes
	_right_shadow = _make_red_label(
		"原来我紧握的……\n从来不是希望，而是……\n一段无法被改写的……",
		Vector3(-0.98, 1.13, -0.071),
		84,
		34,
		Color(1.0, 0.50, 0.14, 0.52)
	)
	_right_shadow.pixel_size = 0.0010
	_right_shadow.outline_modulate = Color(1.0, 0.42, 0.08, 0.56)
	_red_text_group.add_child(_right_shadow)

	_right_label = _make_red_label(
		"原来我紧握的……\n从来不是希望，而是……\n一段无法被改写的……",
		Vector3(-0.98, 1.13, -0.075),
		84,
		16,
		Color(1.0, 0.22, 0.20, 1.0)
	)
	_right_label.pixel_size = 0.0010
	_right_label.outline_modulate = Color(0.06, 0.01, 0.01, 1.0)
	_right_label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	_right_label.alpha_scissor_threshold = 0.05
	_right_label.render_priority = 2
	_right_label.outline_render_priority = 1
	_red_text_group.add_child(_right_label)

	_bottom_shadow = _make_red_label(
		"永别了……NOIP",
		Vector3(-0.10, 0.61, -0.104),
		100,
		36,
		Color(1.0, 0.54, 0.14, 0.62)
	)
	_bottom_shadow.pixel_size = 0.0011
	_bottom_shadow.outline_modulate = Color(1.0, 0.44, 0.10, 0.62)
	_red_text_group.add_child(_bottom_shadow)

	_bottom_label = _make_red_label(
		"永别了……NOIP",
		Vector3(-0.10, 0.61, -0.108),
		100,
		16,
		Color(1.0, 0.24, 0.20, 1.0)
	)
	_bottom_label.pixel_size = 0.0011
	_bottom_label.outline_modulate = Color(0.06, 0.01, 0.01, 1.0)
	_bottom_label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	_bottom_label.alpha_scissor_threshold = 0.05
	_bottom_label.render_priority = 2
	_bottom_label.outline_render_priority = 1
	_red_text_group.add_child(_bottom_label)


func _make_red_label(txt: String, pos: Vector3, fsize: int, osize: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.position = pos
	l.rotation.y = PI
	l.font = FONT_SERIF_BOLD
	l.font_size = fsize
	l.pixel_size = 0.0022
	l.modulate = col
	l.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
	l.outline_size = osize
	l.shaded = false
	l.text = txt
	return l


func _setup_dust_multimesh() -> void:
	_dust_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = 160
	var sm := SphereMesh.new()
	sm.radius = 0.016
	sm.height = 0.032
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.material = mat
	mm.mesh = sm
	_dust_mm.multimesh = mm
	add_child(_dust_mm)

	_impact_burst_mm = MultiMeshInstance3D.new()
	var imm := MultiMesh.new()
	imm.transform_format = MultiMesh.TRANSFORM_3D
	imm.use_colors = true
	imm.instance_count = 48
	var bm := SphereMesh.new()
	bm.radius = 0.015
	bm.height = 0.030
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.vertex_color_use_as_albedo = true
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.material = bmat
	imm.mesh = bm
	_impact_burst_mm.multimesh = imm
	add_child(_impact_burst_mm)

	_dust_particles = GPUParticles3D.new()
	_dust_particles.position = Vector3(0.0, 1.2, 6.0)
	_dust_particles.amount = 240
	_dust_particles.lifetime = 5.5
	_dust_particles.preprocess = 5.0
	_dust_particles.use_fixed_seed = true
	_dust_particles.seed = 2025107
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(4.2, 2.2, 16.0)
	pmat.gravity = Vector3(0.04, 0.06, -0.02)
	pmat.initial_velocity_min = 0.05
	pmat.initial_velocity_max = 0.16
	pmat.turbulence_enabled = true
	pmat.turbulence_noise_strength = 0.45
	_dust_particles.process_material = pmat
	var dm := SphereMesh.new()
	dm.radius = 0.012
	dm.height = 0.024
	_dust_part_mat = StandardMaterial3D.new()
	_dust_part_mat.albedo_color = Color(1.0, 0.88, 0.45, 0.82)
	_dust_part_mat.emission_enabled = true
	_dust_part_mat.emission = Color(1.0, 0.82, 0.30)
	_dust_part_mat.emission_energy_multiplier = 2.2
	_dust_part_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.material = _dust_part_mat
	_dust_particles.draw_pass_1 = dm
	add_child(_dust_particles)


func _build_teardrop_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lat := 22
	var lon := 28
	var prof: Array[Vector2] = []
	for iy in lat + 1:
		var v := float(iy) / float(lat)
		var r: float
		if v < 0.40:
			var ang := (v / 0.40) * (PI * 0.5)
			r = sin(ang) * 0.024
		else:
			var tv := (v - 0.40) / 0.60
			r = 0.024 * pow(1.0 - tv, 1.45)
		var y := -0.024 + v * 0.072
		prof.append(Vector2(r, y))

	for iy in lat:
		var p0 := prof[iy]
		var p1 := prof[iy + 1]
		for ix in lon:
			var a0 := float(ix) / float(lon) * TAU
			var a1 := float(ix + 1) / float(lon) * TAU
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v10 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v01 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			st.add_vertex(v00); st.add_vertex(v01); st.add_vertex(v11)
			st.add_vertex(v00); st.add_vertex(v11); st.add_vertex(v10)
	st.generate_normals()
	return st.commit()


func _setup_tear_and_ripple() -> void:
	_tear_group = Node3D.new()
	add_child(_tear_group)

	_tear_mesh = MeshInstance3D.new()
	_tear_mesh.mesh = _build_teardrop_mesh()
	var tm := ShaderMaterial.new()
	tm.shader = SHADER_TEARDROP
	_tear_mesh.material_override = tm
	_tear_group.add_child(_tear_mesh)

	# Feathered abyssal reflective ground pad far below Chtholly (no hard horizon cutline)
	_tear_floor_mirror = MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(28.0, 28.0)
	_tear_floor_mirror.mesh = fm
	_tear_floor_mirror.position = Vector3(TEAR_LAND_POS.x, TEAR_LAND_POS.y - 0.015, TEAR_LAND_POS.z)
	var fl_sh := Shader.new()
	fl_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform float u_alpha = 1.0;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float edge = smoothstep(0.95, 0.25, d);
	ALBEDO = vec3(0.010, 0.015, 0.030);
	ROUGHNESS = 0.68;
	METALLIC = 0.06;
	SPECULAR = 0.16;
	ALPHA = edge * u_alpha;
}
"""
	_tear_floor_mat = ShaderMaterial.new()
	_tear_floor_mat.shader = fl_sh
	_tear_floor_mat.set_shader_parameter("u_alpha", 1.0)
	_tear_floor_mirror.material_override = _tear_floor_mat
	add_child(_tear_floor_mirror)

	_ripple_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.6, 2.6)
	_ripple_mesh.mesh = pm
	_ripple_mesh.position = TEAR_LAND_POS
	_ripple_mat = ShaderMaterial.new()
	_ripple_mat.shader = SHADER_RIPPLE
	_ripple_mesh.material_override = _ripple_mat
	add_child(_ripple_mesh)


func _build_shield_dome_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lat := 14
	var lon := 36
	var r := SHIELD_DOME_RADIUS
	var max_th := deg_to_rad(SHIELD_DOME_CAP_DEG)
	var cos_max := cos(max_th)
	var max_xy := r * sin(max_th)

	for iy in lat:
		var th0 := float(iy) / float(lat) * max_th
		var th1 := float(iy + 1) / float(lat) * max_th
		for ix in lon:
			var ph0 := float(ix) / float(lon) * TAU
			var ph1 := float(ix + 1) / float(lon) * TAU

			var pts: Array[Vector2] = [
				Vector2(th0, ph0),
				Vector2(th1, ph0),
				Vector2(th1, ph1),
				Vector2(th0, ph1),
			]
			var vtx: Array[Vector3] = []
			var nrm: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for pt: Vector2 in pts:
				var th: float = pt.x
				var ph: float = pt.y
				var rr := r * sin(th)
				var x := rr * cos(ph)
				var y := rr * sin(ph)
				var z := r * (cos(th) - cos_max)
				vtx.append(Vector3(x, y, z))
				nrm.append(Vector3(x, y, r * cos(th)).normalized())
				uvs.append(Vector2(0.5 + 0.5 * x / max_xy, 0.5 + 0.5 * y / max_xy))

			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k in tri:
					st.set_normal(nrm[k])
					st.set_uv(uvs[k])
					st.add_vertex(vtx[k])
	return st.commit()


func _setup_hex_shield() -> void:
	var sharp_tip_local := BLADE_TIP_LOCAL + BLADE_FORWARD_AXIS * 0.24
	_shield_impact_pos = sharp_tip_local + BLADE_RETREAT_AXIS * C2_BLADE_LOCK_RETREAT
	_shield_apex_dir = (BLADE_RETREAT_AXIS * 0.85 + Vector3(0.0, 0.0, -0.45)).normalized()
	var apex_depth := SHIELD_DOME_RADIUS * (1.0 - cos(deg_to_rad(SHIELD_DOME_CAP_DEG)))

	_shield_group = Node3D.new()
	_shield_group.position = _shield_impact_pos - _shield_apex_dir * apex_depth
	_shield_group.basis = Basis.looking_at(-_shield_apex_dir, Vector3.UP)
	add_child(_shield_group)

	var dome := MeshInstance3D.new()
	dome.mesh = _build_shield_dome_mesh()
	_shield_mat = ShaderMaterial.new()
	_shield_mat.shader = SHADER_SHIELD
	dome.material_override = _shield_mat
	_shield_group.add_child(dome)

	# Delicate translucent ODT glyph integrated gently behind dome curvature (non-opaque)
	_shield_label = Label3D.new()
	_shield_label.position = Vector3(0.0, 0.0, apex_depth * 0.45)
	_shield_label.rotation.y = PI
	_shield_label.font = FONT_CODE
	_shield_label.font_size = 78
	_shield_label.pixel_size = 0.0022
	_shield_label.modulate = Color(0.55, 0.94, 1.0, 0.62)
	_shield_label.outline_modulate = Color(0.08, 0.68, 0.98, 0.55)
	_shield_label.outline_size = 8
	_shield_label.shaded = false
	_shield_label.text = "ODT"
	_shield_group.add_child(_shield_label)


func _setup_light_road_and_fog() -> void:
	_road_group = Node3D.new()
	add_child(_road_group)

	_road_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5.6, 56.0)
	_road_mesh.mesh = pm
	_road_mesh.position = Vector3(0.0, 0.005, 24.0)
	_road_mat = ShaderMaterial.new()
	_road_mat.shader = SHADER_ROAD
	_road_mesh.material_override = _road_mat
	_road_group.add_child(_road_mesh)

	var opt_snippets := [
		"O(n log n)\nsegtree.query(1, n);",
		"ODT::assign(l, r, v);\n// split(pos)",
		"O(n log n)\ndp[i] = min(...);",
		"binary_search(ans);\n// AC · 100 pts"
	]
	var bf_snippets := [
		"O(n^2) Brute Force\nfor(i) for(j) ...",
		"dfs(step + 1);\n// TLE · Timeout",
		"WA · Test #14\n// Total: 107",
		"while(next_perm)\n// Complexity?"
	]

	for i in 28:
		var is_opt := (i % 2 == 0)
		var side := -1.0 if (i % 2 == 0) else 1.0
		var h1 := fposmod(sin(float(i + 1) * 19.7) * 43758.5, 1.0)
		var h2 := fposmod(sin(float(i + 1) * 43.3) * 29314.2, 1.0)
		var x_pos := side * lerpf(2.35, 3.85, h1)
		var height := lerpf(2.2, 4.4, h2)
		var base_z := float(i) * 1.25

		var holder := Node3D.new()
		holder.position = Vector3(x_pos, 0.0, base_z)
		_road_group.add_child(holder)

		var glass := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, height, 1.22)
		glass.mesh = bm
		glass.position = Vector3(0.0, height * 0.5, 0.0)
		var gmat := StandardMaterial3D.new()
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gmat.albedo_color = Color(0.02, 0.05, 0.12, 0.36)
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.material_override = gmat
		holder.add_child(glass)

		# Glowing edge trim frame along inner pillar edge
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.022, height, 0.04)
		trim.mesh = tm
		trim.position = Vector3(-side * 0.075, height * 0.5, -0.59)
		var tmat := StandardMaterial3D.new()
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.albedo_color = Color(0.28, 0.88, 1.0, 0.65) if is_opt else Color(1.0, 0.38, 0.20, 0.65)
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		trim.material_override = tmat
		holder.add_child(trim)

		var cl := Label3D.new()
		cl.position = Vector3(-side * 0.10, lerpf(1.0, height - 0.5, 0.55), 0.0)
		cl.rotation.y = PI + side * 0.36
		cl.font = FONT_CODE
		cl.font_size = 34
		cl.pixel_size = 0.0026
		cl.modulate = Color(0.45, 0.94, 1.0, 0.95) if is_opt else Color(1.0, 0.44, 0.24, 0.95)
		cl.outline_size = 8
		cl.outline_modulate = Color(0.01, 0.03, 0.08, 0.92)
		cl.shaded = false
		cl.text = opt_snippets[(i / 2) % opt_snippets.size()] if is_opt else bf_snippets[(i / 2) % bf_snippets.size()]
		holder.add_child(cl)

		_monoliths.append({
			"node": holder,
			"gmat": gmat,
			"tmat": tmat,
			"lbl": cl,
			"x": x_pos,
			"base_z": base_z,
			"is_opt": is_opt,
			"opt_text": opt_snippets[(i / 2) % opt_snippets.size()],
			"c2_gold_text": opt_snippets[(i + 1) % opt_snippets.size()],
			"bf_text": bf_snippets[(i / 2) % bf_snippets.size()],
			"h1": h1,
		})

	# High-speed peripheral light streaks rushing past edges
	_speed_streaks_mm = MultiMeshInstance3D.new()
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.use_colors = true
	smm.instance_count = 64
	var st_box := BoxMesh.new()
	st_box.size = Vector3(0.008, 0.008, 0.65)
	var st_mat := StandardMaterial3D.new()
	st_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st_mat.vertex_color_use_as_albedo = true
	st_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	st_box.material = st_mat
	smm.mesh = st_box
	_speed_streaks_mm.multimesh = smm
	_road_group.add_child(_speed_streaks_mm)

	# Multi-layered organic feathered volumetric mist wall ahead on highway
	_fog_group = Node3D.new()
	add_child(_fog_group)
	for k in 5:
		var fq := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(22.0, 12.0)
		fq.mesh = qm
		fq.position = Vector3((float(k) - 2.0) * 0.65, 1.9 + float(k % 2) * 0.35, float(k) * 1.15)
		fq.rotation.y = PI
		var fmat := ShaderMaterial.new()
		fmat.shader = SHADER_FOG
		fq.material_override = fmat
		_fog_group.add_child(fq)
		_fog_mats.append(fmat)

	var fog_tags := [["TLE", Vector3(1.15, 1.55, -0.35)], ["WA", Vector3(-1.35, 1.15, 0.35)], ["TLE / WA", Vector3(0.10, 2.25, 1.10)]]
	for ft in fog_tags:
		var fl := Label3D.new()
		fl.position = ft[1]
		fl.rotation.y = PI
		fl.font = FONT_CODE
		fl.font_size = 58
		fl.pixel_size = 0.0038
		fl.modulate = Color(0.92, 0.28, 0.36, 0.72)
		fl.outline_modulate = Color(0.02, 0.01, 0.05, 0.92)
		fl.outline_size = 12
		fl.shaded = false
		fl.text = ft[0]
		_fog_group.add_child(fl)
		_fog_labels.append(fl)

	# Breakthrough shockwave arc slicing forward cleanly through mist wall
	_break_arc_mesh = MeshInstance3D.new()
	var bqm := QuadMesh.new()
	bqm.size = Vector2(8.0, 4.5)
	_break_arc_mesh.mesh = bqm
	_break_arc_mesh.rotation.y = PI
	var ash := Shader.new()
	ash.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform float u_prog = 0.0;
uniform float u_alpha = 0.0;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float x_curve = uv.x * 0.9;
	float arc_y = -0.35 + u_prog * 1.15 - x_curve * x_curve * 0.55;
	float d = abs(uv.y - arc_y);
	float core = smoothstep(0.065, 0.005, d);
	float halo = smoothstep(0.28, 0.01, d) * 0.45;
	float edge_x = smoothstep(1.0, 0.2, abs(uv.x));
	vec3 col = mix(vec3(0.25, 0.92, 1.0), vec3(1.0, 0.98, 0.92), core);
	ALBEDO = col * 2.2;
	ALPHA = clamp((core + halo) * edge_x * u_alpha, 0.0, 1.0);
}
"""
	_break_arc_mat = ShaderMaterial.new()
	_break_arc_mat.shader = ash
	_break_arc_mesh.material_override = _break_arc_mat
	add_child(_break_arc_mesh)


func apply_state(t: float) -> void:
	var in_c1 := (t >= C1_START and t < 111.68)
	var in_c2 := (t >= C2_START and t < 226.0)
	visible = in_c1 or in_c2
	if not visible:
		return

	var show_c1_body := in_c1 and (t < 88.90)
	_chtholly_root.visible = true
	if _silhouette_group != null:
		# Chorus 1 hides body cleanly once deep tear-tracking falls below viewport; Chorus 2 removes chtholly_body
		_silhouette_group.visible = show_c1_body
	if _stand_root != null:
		_stand_root.visible = false

	var dawn_k := smoothstep(109.8, 111.55, t) if in_c1 else smoothstep(222.2, 224.8, t)
	if _body_fresnel_mat != null:
		_body_fresnel_mat.set_shader_parameter("u_dawn_mix", dawn_k)
	if _seniorious_mat != null:
		_seniorious_mat.set_shader_parameter("u_dawn_mix", dawn_k)
	if _dust_part_mat != null:
		var ch_mix := smoothstep(209.0, 224.0, t) if in_c2 else 0.0
		_dust_part_mat.albedo_color = Color(1.0, 0.88, 0.45, 0.78).lerp(Color(0.55, 0.94, 1.0, 0.82), ch_mix)
		_dust_part_mat.emission = Color(1.0, 0.82, 0.30).lerp(Color(0.42, 0.90, 1.0), ch_mix)

	# --- 1. Silhouette Recoil & Sword Choreography ---
	if in_c1:
		var dt := t - C1_START
		var dt_imp := maxf(t - C1_IMPACT_T, 0.0)
		if _silhouette_group != null:
			if t >= C1_IMPACT_T:
				var rec := sin(minf(dt_imp / 0.14, 1.0) * PI * 0.5) * exp(-dt_imp * 4.2) * 0.14
				_silhouette_group.position = BLADE_FORWARD_AXIS * rec
				_silhouette_group.rotation.z = rec * 0.22
			else:
				_silhouette_group.position = Vector3.ZERO
				_silhouette_group.rotation.z = 0.0

		if _blade_intact is MeshInstance3D:
			var bi := _blade_intact as MeshInstance3D
			if bi.mesh != _blade_mesh_pure and _blade_mesh_pure != null:
				bi.mesh = _blade_mesh_pure
				bi.set_surface_override_material(0, _blade_pure_mat)
			_blade_intact.visible = (t < 88.90)
			if dt < WINDUP_DUR:
				_blade_intact.position = BLADE_RETREAT_AXIS * 3.8
			elif dt < WINDUP_DUR + FLIGHT_DUR:
				var u := clampf((dt - WINDUP_DUR) / FLIGHT_DUR, 0.0, 1.0)
				_blade_intact.position = BLADE_RETREAT_AXIS * (3.8 * (1.0 - pow(u, 2.4)))
			else:
				_blade_intact.position = Vector3.ZERO

		if _blade_trail != null:
			var trail_a := 0.0
			if dt >= WINDUP_DUR and dt < WINDUP_DUR + FLIGHT_DUR + 0.08:
				var p_tr := clampf((dt - WINDUP_DUR) / (FLIGHT_DUR + 0.08), 0.0, 1.0)
				trail_a = sin(p_tr * PI) * 0.90
			_blade_trail.visible = trail_a > 0.01
			_blade_trail_mat.set_shader_parameter("u_alpha", trail_a)

		if _blade_shards_parent != null:
			_blade_shards_parent.visible = false

		_impact_burst_mm.visible = (t >= C1_IMPACT_T and t < C1_IMPACT_T + 0.45)
		if _impact_burst_mm.visible:
			_update_impact_burst(dt_imp)

		var show_text := (t >= C1_IMPACT_T + 0.12 and t < 87.80)
		_red_text_group.visible = show_text
		if show_text:
			var text_fade := 1.0 - smoothstep(86.80, 87.75, t)
			var a1 := clampf((t - (C1_IMPACT_T + 0.15)) / 0.48, 0.0, 1.0) * text_fade
			var a2 := clampf((t - (C1_IMPACT_T + 0.65)) / 0.45, 0.0, 1.0) * text_fade
			_right_label.modulate.a = a1
			_right_label.outline_modulate.a = a1
			_right_shadow.modulate.a = 0.52 * a1
			_right_shadow.outline_modulate.a = 0.56 * a1
			_bottom_label.modulate.a = a2
			_bottom_label.outline_modulate.a = a2
			_bottom_shadow.modulate.a = 0.62 * a2
			_bottom_shadow.outline_modulate.a = 0.62 * a2
		_dust_mm.visible = false
	else:
		# Chorus 2: Restore original hilt/crossguard mesh intact before shatter into 35 shards
		var dt2 := t - C2_START
		var is_shattered := (dt2 >= C2_SHATTER_DT)
		if _blade_intact is MeshInstance3D:
			var bi := _blade_intact as MeshInstance3D
			if bi.mesh != _blade_mesh_orig and _blade_mesh_orig != null:
				bi.mesh = _blade_mesh_orig
				bi.set_surface_override_material(0, _blade_mat0)
				if _blade_mat1 != null and bi.mesh.get_surface_count() > 1:
					bi.set_surface_override_material(1, _blade_mat1)
			_blade_intact.visible = (t < 211.0) and (not is_shattered)
			if not is_shattered:
				if dt2 < WINDUP_DUR:
					_blade_intact.position = BLADE_RETREAT_AXIS * 3.8
				elif dt2 < C2_SHIELD_HIT_DT:
					var u := clampf((dt2 - WINDUP_DUR) / (C2_SHIELD_HIT_DT - WINDUP_DUR), 0.0, 1.0)
					var prog := pow(u, 2.3)
					_blade_intact.position = BLADE_RETREAT_AXIS * lerpf(3.8, C2_BLADE_LOCK_RETREAT, prog)
				else:
					_blade_intact.position = BLADE_RETREAT_AXIS * C2_BLADE_LOCK_RETREAT

		if _blade_trail != null:
			var trail_a := 0.0
			if not is_shattered and dt2 >= WINDUP_DUR:
				if dt2 < C2_SHIELD_HIT_DT:
					trail_a = 0.90 * sin(clampf((dt2 - WINDUP_DUR) / (C2_SHIELD_HIT_DT - WINDUP_DUR), 0.0, 1.0) * PI * 0.85)
				else:
					trail_a = 0.45 * (1.0 - clampf((dt2 - C2_SHIELD_HIT_DT) / C2_HITSTOP_DUR, 0.0, 1.0))
			_blade_trail.visible = trail_a > 0.01
			_blade_trail_mat.set_shader_parameter("u_alpha", trail_a)

		if _blade_shards_parent != null:
			_blade_shards_parent.visible = is_shattered
			if is_shattered:
				var dt_s := dt2 - C2_SHATTER_DT
				var cam_z := get_road_cam_z(t)
				var road_blend := smoothstep(209.2, 212.4, t)
				var shatter_origin_offset := BLADE_RETREAT_AXIS * C2_BLADE_LOCK_RETREAT
				for s in _shards:
					var nd: Node3D = s["node"]
					var rest_p: Vector3 = (s["rest_pos"] as Vector3) + shatter_origin_offset
					var rest_b: Basis = s["rest_basis"]
					var vel: Vector3 = s["vel"]
					var rvel: Vector3 = s["rot_vel"]

					var exp_pos := rest_p + vel * dt_s + Vector3(0.0, -1.35, 0.0) * dt_s * dt_s * 0.30
					var lane_z_rel := fposmod(float(s["lane_z"]) - (t - 210.0) * 6.5, 24.0)
					var lane_pos := Vector3(float(s["lane_x"]), float(s["lane_y"]) + 0.16 * sin(t * 2.4 + float(s["lane_z"])), cam_z + 1.2 + lane_z_rel)
					nd.position = exp_pos.lerp(lane_pos, road_blend)
					nd.basis = (Basis.from_euler(rvel * dt_s) * rest_b).orthonormalized()

		_impact_burst_mm.visible = false
		_red_text_group.visible = false
		var dust_active := (dt2 >= C2_SHATTER_DT and t < 225.5)
		_dust_mm.visible = dust_active
		if dust_active:
			_update_dust_motes(dt2 - C2_SHATTER_DT, t)

	# --- 2. Chorus 1 Pure Crystal Teardrop Ejection -> Deep Abyss Fall & Ripple (84.51..93.75) ---
	var tear_vis := in_c1 and (t >= C1_IMPACT_T and t < 90.52)
	_tear_group.visible = tear_vis
	if tear_vis:
		var t_pos := get_c1_tear_pos(t)
		var next_pos := get_c1_tear_pos(minf(t + 0.015, 90.52))
		var diff := next_pos - t_pos
		var tangent := Vector3(0.0, -1.0, 0.0) if (t >= 90.48 or diff.length_squared() < 1e-8) else diff.normalized()

		_tear_group.position = t_pos
		var up_dir := -tangent
		var side := up_dir.cross(Vector3.FORWARD)
		if side.length_squared() < 0.001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()
		var fwd := side.cross(up_dir).normalized()
		_tear_group.basis = Basis(side, up_dir, fwd)

	var show_abyss_floor := in_c1 and (t >= 88.80 and t < 94.00)
	_tear_floor_mirror.visible = show_abyss_floor
	if show_abyss_floor and _tear_floor_mat != null:
		var fl_a := smoothstep(88.80, 89.45, t) * (1.0 - smoothstep(92.40, 93.80, t))
		_tear_floor_mat.set_shader_parameter("u_alpha", fl_a)

	if in_c1 and t >= 90.50 and t < 93.85:
		_ripple_mesh.visible = true
		var rp := clampf((t - 90.50) / 3.25, 0.0, 1.0)
		_ripple_mat.set_shader_parameter("u_progress", rp)
		_ripple_mat.set_shader_parameter("u_alpha", 1.0 - smoothstep(0.58, 1.0, rp))
	else:
		_ripple_mesh.visible = false

	# --- 3. Chorus 2 Curved 3D Cyan ODT Dome Shield (204.26..209.6) ---
	var shield_vis := in_c2 and (t - C2_START) >= 0.18 and t < 209.6
	_shield_group.visible = shield_vis
	if shield_vis:
		var dt2 := t - C2_START
		var rise := clampf((dt2 - 0.18) / 0.18, 0.0, 1.0)
		var fade := 1.0 - smoothstep(207.8, 209.6, t)
		var impact_p := clampf((dt2 - C2_SHIELD_HIT_DT) / 0.90, 0.0, 1.0) if dt2 >= C2_SHIELD_HIT_DT else 0.0
		var apex_depth := SHIELD_DOME_RADIUS * (1.0 - cos(deg_to_rad(SHIELD_DOME_CAP_DEG)))
		var sc := lerpf(0.28, 1.05, 1.0 - pow(1.0 - rise, 3.0))
		_shield_group.scale = Vector3.ONE * sc
		_shield_group.position = _shield_impact_pos - _shield_apex_dir * (apex_depth * sc)
		_shield_mat.set_shader_parameter("u_time", t)
		_shield_mat.set_shader_parameter("u_intensity", rise * fade)
		_shield_mat.set_shader_parameter("u_impact", impact_p)
		_shield_label.modulate.a = 0.88 * rise * fade

	# --- 4. Dark Mirror Highway, Holographic Code Monoliths & Organic Fog ---
	# Chorus 1 expands radially in-place out of tear ripple center (0, -5.80, 0) across 92.20..95.40
	var show_road := (in_c1 and t >= 92.20) or (in_c2 and t >= 208.50)
	_road_group.visible = show_road
	_fog_group.visible = show_road
	_dust_particles.visible = show_road
	if show_road:
		var road_y := -5.80 if in_c1 else 0.0
		var road_fade := smoothstep(92.20, 93.40, t) if in_c1 else smoothstep(208.50, 211.60, t)
		var road_expand := smoothstep(92.20, 95.30, t) if in_c1 else 1.0
		var pillar_fade := road_fade * (smoothstep(92.30, 94.10, t) if in_c1 else 1.0)
		var rise_offset := lerpf(-3.8, 0.0, smoothstep(92.30, 94.50, t)) if in_c1 else 0.0
		var cam_z := get_road_cam_z(t)
		var road_t0 := 92.20 if in_c1 else 208.50
		var c2_mix := 1.0 if in_c2 else 0.0
		var speed := 11.5 if in_c1 else 13.5

		_road_mesh.position = Vector3(0.0, road_y + 0.005, cam_z + 24.0)
		_road_mat.set_shader_parameter("u_time", t)
		_road_mat.set_shader_parameter("u_speed", 10.5 if in_c1 else 12.2)
		_road_mat.set_shader_parameter("u_c2_mix", c2_mix)
		_road_mat.set_shader_parameter("u_alpha", road_fade)
		_road_mat.set_shader_parameter("u_expand", road_expand)
		_road_mat.set_shader_parameter("u_origin_v", (4.0 - cam_z) / 56.0)

		_dust_particles.position = Vector3(0.0, road_y + 1.3, cam_z + 18.0)

		var arc_t0 := 109.60 if in_c1 else 221.60
		var arc_p := clampf((t - arc_t0) / 1.85, 0.0, 1.0)
		var ac_wave := smoothstep(0.16, 0.44, arc_p) if t >= arc_t0 else 0.0

		var scroll := (t - road_t0) * speed
		for i in _monoliths.size():
			var m: Dictionary = _monoliths[i]
			var nd: Node3D = m["node"]
			var gmat: StandardMaterial3D = m["gmat"]
			var tmat: StandardMaterial3D = m["tmat"]
			var lbl: Label3D = m["lbl"]
			var z_rel := fposmod(float(m["base_z"]) - scroll, 35.0)
			nd.position = Vector3(float(m["x"]), road_y + rise_offset, cam_z + 1.0 + z_rel)

			var dist_a := smoothstep(0.6, 3.2, z_rel) * smoothstep(34.5, 20.0, z_rel) * pillar_fade
			var is_opt: bool = bool(m["is_opt"])
			if in_c2 and (not is_opt) and (i % 4 != 3):
				lbl.text = str(m["c2_gold_text"])
				var gold_c := Color(1.0, 0.86, 0.44).lerp(Color(0.24, 1.0, 0.56), ac_wave * 0.85)
				lbl.modulate = Color(gold_c.r, gold_c.g, gold_c.b, dist_a * 0.95)
				tmat.albedo_color = Color(gold_c.r, gold_c.g, gold_c.b, dist_a * 0.65)
			else:
				if (not is_opt) and ac_wave > 0.35:
					lbl.text = "AC  ·  100 pts\n// Accepted"
					var green_c := Color(0.92, 1.0, 0.94).lerp(Color(0.20, 1.0, 0.48), smoothstep(0.35, 0.85, ac_wave))
					lbl.modulate = Color(green_c.r, green_c.g, green_c.b, dist_a * 0.98)
					tmat.albedo_color = Color(0.22, 1.0, 0.50, dist_a * 0.78)
				else:
					lbl.text = str(m["opt_text"]) if is_opt else str(m["bf_text"])
					var txt_c := Color(0.45, 0.94, 1.0) if is_opt else Color(1.0, 0.44, 0.24)
					if is_opt and ac_wave > 0.15:
						txt_c = txt_c.lerp(Color(0.22, 1.0, 0.56), ac_wave)
					lbl.modulate = Color(txt_c.r, txt_c.g, txt_c.b, dist_a * 0.95)
					tmat.albedo_color = Color(txt_c.r, txt_c.g, txt_c.b, dist_a * 0.65)
			gmat.albedo_color = Color(0.02, 0.05, 0.12, dist_a * 0.36)
			lbl.outline_modulate.a = dist_a * 0.92

		_update_speed_streaks(t, cam_z, road_fade * (smoothstep(93.80, 96.40, t) if in_c1 else 1.0), c2_mix, road_y)

		var tear := smoothstep(109.60, 111.55, t) if in_c1 else smoothstep(221.60, 223.75, t)
		var fog_close := lerpf(11.5, 4.2, smoothstep(102.0, 110.0, t) if in_c1 else smoothstep(216.0, 222.5, t))
		_fog_group.position = Vector3(0.0, road_y, cam_z + fog_close)
		for fm in _fog_mats:
			fm.set_shader_parameter("u_time", t)
			fm.set_shader_parameter("u_tear", tear)
			fm.set_shader_parameter("u_density", (1.0 - tear * 0.55) * road_fade)

		# Fog-clear wave transforms TLE / WA labels with flash pulse & bounce into glowing neon AC
		var orig_tags := ["TLE", "WA", "TLE / WA"]
		var ac_tags := ["AC", "AC", "AC · 100"]
		for k in _fog_labels.size():
			var fl := _fog_labels[k]
			var th := 0.14 + float(k) * 0.10
			var morph := smoothstep(th, th + 0.20, arc_p) if t >= arc_t0 else 0.0
			if morph > 0.05:
				fl.text = ac_tags[k]
				var neon_g := Color(0.95, 1.0, 0.96).lerp(Color(0.18, 1.0, 0.48), smoothstep(0.0, 0.65, morph))
				fl.modulate = Color(neon_g.r, neon_g.g, neon_g.b, 0.96 * road_fade)
				fl.outline_modulate = Color(0.02, 0.24, 0.08, 0.94 * road_fade)
				var sc := 1.0 + 0.46 * sin(morph * PI)
				fl.scale = Vector3(sc, sc, sc)
			else:
				fl.text = orig_tags[k]
				fl.modulate = Color(0.94, 0.26, 0.36, 0.78 * road_fade)
				fl.outline_modulate = Color(0.02, 0.01, 0.05, 0.92 * road_fade)
				fl.scale = Vector3.ONE

		# Breakthrough slash wave crescent slicing open the mist wall
		_break_arc_mesh.visible = (t >= arc_t0 and arc_p < 1.0)
		if _break_arc_mesh.visible:
			_break_arc_mesh.position = Vector3(0.0, road_y + 1.35, cam_z + lerpf(5.0, 2.2, arc_p))
			_break_arc_mat.set_shader_parameter("u_prog", arc_p)
			_break_arc_mat.set_shader_parameter("u_alpha", sin(arc_p * PI))
	else:
		_break_arc_mesh.visible = false


func _update_speed_streaks(t: float, cam_z: float, fade: float, c2_mix: float, road_y: float = 0.0) -> void:
	var mm := _speed_streaks_mm.multimesh
	for i in mm.instance_count:
		var fi := float(i + 1)
		var h1 := fposmod(sin(fi * 19.3) * 43758.5, 1.0)
		var h2 := fposmod(sin(fi * 43.1) * 29314.2, 1.0)
		var side := -1.0 if (i % 2 == 0) else 1.0
		var x := side * lerpf(1.35, 3.30, h1)
		var y := road_y + lerpf(0.25, 2.55, h2)
		var z_rel := fposmod(fi * 0.75 - t * 24.0, 26.0)
		var z := cam_z + 0.6 + z_rel
		var a := fade * smoothstep(0.4, 2.0, z_rel) * smoothstep(25.5, 16.0, z_rel) * 0.68
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
		var c := Color(0.32, 0.88, 1.0).lerp(Color(1.0, 0.84, 0.44), c2_mix * h1)
		c.a = a
		mm.set_instance_color(i, c)


func _update_impact_burst(dt: float) -> void:
	var mm := _impact_burst_mm.multimesh
	var fade := clampf(1.0 - dt / 0.42, 0.0, 1.0)
	for i in mm.instance_count:
		var fi := float(i)
		var h1 := fposmod(sin(fi * 17.3 + 1.1) * 43758.5, 1.0)
		var h2 := fposmod(sin(fi * 31.7 + 2.3) * 29314.2, 1.0)
		var is_exit := (i >= 24)
		var origin := Vector3(-0.18, 0.94, 0.045) if is_exit else Vector3(0.28, 1.11, -0.045)
		var dir := (BLADE_FORWARD_AXIS * (1.2 if is_exit else -0.6) + Vector3((h1 - 0.5) * 1.4, (h2 - 0.5) * 1.4, (-0.8 if not is_exit else 0.8))).normalized()
		var pos := origin + dir * dt * (1.8 + 2.2 * h1)
		var sc := (0.45 + 0.9 * h2) * fade
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
		var col := Color(1.0, 0.92, 0.78, fade) if not is_exit else Color(1.0, 0.36, 0.22, fade)
		mm.set_instance_color(i, col)


func _update_dust_motes(dt: float, t: float) -> void:
	var mm := _dust_mm.multimesh
	var cam_z := get_road_cam_z(t)
	var in_road := (t >= 209.2)
	var fade := clampf(dt / 0.25, 0.0, 1.0) * (1.0 - smoothstep(222.5, 225.2, t))
	for i in mm.instance_count:
		var fi := float(i)
		var h1 := fposmod(sin(fi * 17.3 + 1.1) * 43758.5, 1.0)
		var h2 := fposmod(sin(fi * 31.7 + 2.3) * 29314.2, 1.0)
		var h3 := fposmod(sin(fi * 53.1 + 3.7) * 18423.9, 1.0)
		var pos: Vector3
		if not in_road:
			var origin := _shield_impact_pos + Vector3((h1 - 0.5) * 1.15, (h2 - 0.5) * 0.65, 0.0)
			var drift := Vector3(sin(dt * 2.2 + fi) * 0.28, dt * (0.45 + h3 * 0.65), -dt * 0.35 * h1)
			pos = origin + drift
		else:
			var side := -1.0 if (i % 2 == 0) else 1.0
			var z_rel := fposmod(fi * 0.6 - dt * 6.5, 22.0)
			pos = Vector3(side * (1.2 + h1 * 1.9), 0.22 + h2 * 1.65 + sin(t * 2.2 + fi) * 0.14, cam_z + 1.0 + z_rel)
		var sc := (0.45 + 0.85 * h3) * fade
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
		var col := Color(0.35, 0.90, 1.0).lerp(Color(1.0, 0.88, 0.45), h1 * 0.65 + clampf(dt / 3.5, 0.0, 0.35))
		col.a = fade * 0.88
		mm.set_instance_color(i, col)
