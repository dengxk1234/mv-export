extends CanvasLayer

const SHADER_HEART := preload("res://shaders/crystal_heart.gdshader")

# Exact aligned lyric windows for "就差一分 / 我的心却掉了分"
const C1_START := 56.25
const C1_SLASH_T := 58.68
const C1_END := 62.38

const C2_START := 176.25
const C2_HEAL_START := 178.67
const C2_HEAL_END := 181.20
const C2_END := 182.38

var _vp: SubViewport
var _view_rect: TextureRect
var _cam: Camera3D
var _cam_attrs: CameraAttributesPractical
var _heart_root: Node3D
var _heart_mesh: MeshInstance3D
var _heart_mat: ShaderMaterial
var _back_light: OmniLight3D
var _rim_light: DirectionalLight3D

var _slash_beam: MeshInstance3D
var _slash_beam_mat: ShaderMaterial
var _shards_mm: MultiMeshInstance3D
var _motes_mm: MultiMeshInstance3D
var _ambient_dust_mm: MultiMeshInstance3D


func _ready() -> void:
	_build_viewport()
	apply_state(0.0)


func _build_viewport() -> void:
	_vp = SubViewport.new()
	_vp.name = "HeartViewport"
	_vp.size = Vector2i(1920, 1080)
	_vp.own_world_3d = true
	_vp.msaa_3d = SubViewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)

	_view_rect = TextureRect.new()
	_view_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_view_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_rect.texture = _vp.get_texture()
	_vp.get_texture().set_meta("is_heart_tex", true)
	add_child(_view_rect)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.010, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.08, 0.14)
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 2.8
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_intensity = 0.85
	env.glow_strength = 0.92
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 0.78
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color(0.28, 0.08, 0.12)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	_cam = Camera3D.new()
	_cam_attrs = CameraAttributesPractical.new()
	_cam_attrs.dof_blur_far_enabled = true
	_cam_attrs.dof_blur_far_distance = 2.8
	_cam_attrs.dof_blur_far_transition = 1.4
	_cam_attrs.dof_blur_near_enabled = true
	_cam_attrs.dof_blur_near_distance = 0.65
	_cam_attrs.dof_blur_amount = 0.055
	_cam.attributes = _cam_attrs
	_vp.add_child(_cam)

	var root := Node3D.new()
	_vp.add_child(root)

	_rim_light = DirectionalLight3D.new()
	_rim_light.light_color = Color(1.0, 0.36, 0.42)
	_rim_light.light_energy = 2.4
	_rim_light.position = Vector3(-1.8, 1.8, 2.2)
	_rim_light.basis = Basis.looking_at(Vector3(0.55, -0.45, -0.70).normalized(), Vector3.UP)
	root.add_child(_rim_light)

	var fill_key := DirectionalLight3D.new()
	fill_key.light_color = Color(0.85, 0.72, 0.95)
	fill_key.light_energy = 1.15
	fill_key.position = Vector3(1.6, 1.2, -1.8)
	fill_key.basis = Basis.looking_at(Vector3(-0.5, -0.35, 0.78).normalized(), Vector3.UP)
	root.add_child(fill_key)

	_back_light = OmniLight3D.new()
	_back_light.position = Vector3(0.0, 0.0, 0.85)
	_back_light.light_color = Color(0.95, 0.14, 0.22)
	_back_light.light_energy = 2.2
	_back_light.omni_range = 4.2
	root.add_child(_back_light)

	# Stylized Faceted Low-Poly Crystal Heart ArrayMesh
	_heart_root = Node3D.new()
	root.add_child(_heart_root)

	_heart_mesh = MeshInstance3D.new()
	_heart_mesh.mesh = _build_crystal_heart_mesh()
	_heart_mat = ShaderMaterial.new()
	_heart_mat.shader = SHADER_HEART
	_heart_mesh.material_override = _heart_mat
	_heart_root.add_child(_heart_mesh)

	# Local diagonal slash beam quad (active only on C1 slash moment)
	_slash_beam = MeshInstance3D.new()
	var sqm := QuadMesh.new()
	sqm.size = Vector2(3.6, 0.18)
	_slash_beam.mesh = sqm
	_slash_beam.position = Vector3(0.0, 0.0, -0.34)
	_slash_beam.rotation_degrees = Vector3(0.0, 0.0, 41.0)
	var bsh := Shader.new()
	bsh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform float u_prog : hint_range(0.0, 1.0) = 0.0;
uniform float u_alpha : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float tip = 1.0 - smoothstep(u_prog - 0.35, u_prog + 0.02, 1.0 - UV.x);
	float tail = smoothstep(u_prog - 0.55, u_prog - 0.12, 1.0 - UV.x);
	float core_y = pow(sin(clamp(UV.y, 0.0, 1.0) * 3.14159265), 3.0);
	ALBEDO = mix(vec3(1.0, 0.12, 0.18), vec3(1.0, 0.92, 0.92), core_y);
	ALPHA = clamp(tip * tail * core_y * u_alpha * 1.4, 0.0, 1.0);
}
"""
	_slash_beam_mat = ShaderMaterial.new()
	_slash_beam_mat.shader = bsh
	_slash_beam.material_override = _slash_beam_mat
	root.add_child(_slash_beam)

	# Dark-red crystal shards scattered on Chorus 1 slash impact
	_shards_mm = _make_particle_mm(root, 42, false)
	# Warm gold-cyan healing particles swirling in Chorus 2
	_motes_mm = _make_particle_mm(root, 56, true)
	# Subtle void background dust
	_ambient_dust_mm = _make_particle_mm(root, 48, true)


func _make_particle_mm(parent: Node3D, count: int, round_glow: bool) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = count
	var mesh_res: Mesh
	if round_glow:
		var sm := SphereMesh.new()
		sm.radius = 0.011
		sm.height = 0.022
		mesh_res = sm
	else:
		var pm := PrismMesh.new()
		pm.size = Vector3(0.026, 0.044, 0.018)
		mesh_res = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if round_glow else BaseMaterial3D.BLEND_MODE_MIX
	mesh_res.material = mat
	mm.mesh = mesh_res
	mmi.multimesh = mm
	parent.add_child(mmi)
	return mmi


func _build_crystal_heart_mesh() -> ArrayMesh:
	# Faceted stylized anime crystal heart with 28-segment silhouette + 3 depth rings
	var n_seg := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_r := [0.0, 0.56, 0.86, 1.0]
	var ring_z := [0.24, 0.19, 0.10, 0.0]

	var get_pt := func(idx_ring: int, idx_seg: int, side_sign: float) -> Vector3:
		var r: float = ring_r[idx_ring]
		var z: float = ring_z[idx_ring] * side_sign
		if idx_ring == 0:
			return Vector3(0.0, -0.02, z)
		var th := float(idx_seg % n_seg) / float(n_seg) * TAU
		var s := sin(th)
		var c := cos(th)
		var hx := 16.0 * s * s * s / 22.0
		var hy := (13.0 * c - 5.0 * cos(2.0 * th) - 2.0 * cos(3.0 * th) - cos(4.0 * th)) / 22.0 + 0.08
		return Vector3(hx * r, hy * r, z)

	# Build front (+Z) and back (-Z) faceted crystal shells with outward-facing winding
	for side in [1.0, -1.0]:
		var center_pt: Vector3 = get_pt.call(0, 0, side)
		for i in n_seg:
			var p1: Vector3 = get_pt.call(1, i, side)
			var p2: Vector3 = get_pt.call(1, i + 1, side)
			if side > 0.0:
				st.add_vertex(center_pt); st.add_vertex(p1); st.add_vertex(p2)
			else:
				st.add_vertex(center_pt); st.add_vertex(p2); st.add_vertex(p1)

		for r_idx in [1, 2]:
			for i in n_seg:
				var a0: Vector3 = get_pt.call(r_idx, i, side)
				var b0: Vector3 = get_pt.call(r_idx, i + 1, side)
				var a1: Vector3 = get_pt.call(r_idx + 1, i, side)
				var b1: Vector3 = get_pt.call(r_idx + 1, i + 1, side)
				if side > 0.0:
					st.add_vertex(a0); st.add_vertex(a1); st.add_vertex(b1)
					st.add_vertex(a0); st.add_vertex(b1); st.add_vertex(b0)
				else:
					st.add_vertex(a0); st.add_vertex(b1); st.add_vertex(a1)
					st.add_vertex(a0); st.add_vertex(b0); st.add_vertex(b1)

	st.generate_normals()
	return st.commit()


func apply_state(t: float) -> void:
	var in_c1 := (t >= C1_START and t < C1_END)
	var in_c2 := (t >= C2_START and t < C2_END)
	var active := in_c1 or in_c2
	visible = active
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	if not active:
		return

	# Rhythmic heartbeat pulse (78 bpm cadence = ~0.77s period)
	var beat_phase := fmod(t * 1.35, 1.0)
	var lub := exp(-pow((beat_phase - 0.14) / 0.07, 2.0))
	var dub := exp(-pow((beat_phase - 0.30) / 0.08, 2.0)) * 0.65
	var beat := clampf(lub + dub, 0.0, 1.0)

	var scar := 0.0
	var heal := 0.0
	var heal_active := 0.0
	var clear_light := 0.0
	var shake := Vector3.ZERO
	var cam_dist := 2.05

	if in_c1:
		var dt := t - C1_START
		cam_dist = lerpf(2.22, 1.86, clampf(dt / (C1_END - C1_START), 0.0, 1.0))

		# Crimson slash cuts cleanly across at C1_SLASH_T (58.68 .. 58.88)
		var slash_dt := t - C1_SLASH_T
		_slash_beam.visible = (slash_dt >= 0.0 and slash_dt <= 0.24)
		if _slash_beam.visible:
			_slash_beam_mat.set_shader_parameter("u_prog", clampf(slash_dt / 0.18, 0.0, 1.0))
			_slash_beam_mat.set_shader_parameter("u_alpha", sin(clampf(slash_dt / 0.24, 0.0, 1.0) * PI))

		if t >= C1_SLASH_T:
			scar = clampf((t - C1_SLASH_T) / 0.16, 0.0, 1.0)
			if slash_dt < 0.42:
				var s_amp := 0.048 * exp(-slash_dt * 11.0)
				shake = Vector3(sin(slash_dt * 78.0), cos(slash_dt * 64.0), 0.0) * s_amp

		_shards_mm.visible = (t >= C1_SLASH_T)
		_motes_mm.visible = false
		if _shards_mm.visible:
			_update_shards(t - C1_SLASH_T)

		_rim_light.light_color = Color(1.0, 0.28, 0.34)
		_back_light.light_color = Color(0.95, 0.10, 0.18)
		_back_light.light_energy = 2.0 + beat * 0.8 + (1.4 if (slash_dt >= 0.0 and slash_dt < 0.25) else 0.0)
		_heart_root.scale = Vector3.ONE * (1.0 + beat * (0.042 - 0.018 * scar))
	else:
		# Chorus 2: Scarred crystal heart healed smoothly by gold-cyan light ribbon
		var dt := t - C2_START
		cam_dist = lerpf(2.14, 1.82, clampf(dt / (C2_END - C2_START), 0.0, 1.0))
		_slash_beam.visible = false
		_shards_mm.visible = false
		scar = 1.0

		if t >= C2_HEAL_START:
			heal = clampf((t - C2_HEAL_START) / (C2_HEAL_END - C2_HEAL_START), 0.0, 1.0)
			heal_active = 1.0
			clear_light = smoothstep(0.15, 0.95, heal)

		_motes_mm.visible = (t >= C2_HEAL_START)
		if _motes_mm.visible:
			_update_heal_motes(t - C2_HEAL_START, heal)

		_rim_light.light_color = Color(1.0, 0.32, 0.36).lerp(Color(0.45, 0.92, 1.0), clear_light)
		_back_light.light_color = Color(0.92, 0.14, 0.22).lerp(Color(1.0, 0.86, 0.48), clear_light)
		_back_light.light_energy = lerpf(1.8, 3.2, clear_light) + beat * 0.9
		_heart_root.scale = Vector3.ONE * (1.0 + beat * lerpf(0.028, 0.068, clear_light))

	_heart_root.position = Vector3(0.0, 0.11, 0.0)
	_heart_root.rotation = Vector3(0.06 * sin(t * 0.9), 0.14 * sin(t * 0.65), -0.04 * cos(t * 0.8))
	_heart_mat.set_shader_parameter("u_time", t)
	_heart_mat.set_shader_parameter("u_beat", beat)
	_heart_mat.set_shader_parameter("u_scar", scar)
	_heart_mat.set_shader_parameter("u_heal", heal)
	_heart_mat.set_shader_parameter("u_heal_active", heal_active)
	_heart_mat.set_shader_parameter("u_clear_light", clear_light)

	_cam.position = Vector3(0.0, 0.02, -cam_dist) + shake
	_cam.basis = Basis.looking_at((Vector3(0.0, 0.03, 0.0) - _cam.position).normalized(), Vector3.UP)
	_cam.fov = 44.0

	_update_ambient_dust(t, clear_light)


func _update_shards(dt: float) -> void:
	var mm := _shards_mm.multimesh
	for i in mm.instance_count:
		var fi := float(i + 1)
		var u := fposmod(sin(fi * 19.3) * 43758.5, 1.0)
		var v := fposmod(sin(fi * 43.7) * 29314.2, 1.0)
		var s := u * 2.0 - 1.0
		var origin := Vector3(s * 0.36 * 0.65, s * 0.36 * 0.76, (v - 0.5) * 0.24)
		var dir := Vector3((v - 0.5) * 1.6, 0.35 - u * 0.8, -0.6 - u * 0.5).normalized()
		var pos := origin + dir * (dt * (0.28 + 0.45 * v)) + Vector3(0.0, -0.22 * dt * dt, 0.0)
		var rot := Basis.from_euler(Vector3(fi + dt * 2.4, fi * 1.7 + dt * 1.9, dt * 3.1))
		var sc := (0.45 + 0.65 * v) * clampf(1.0 - dt / 3.8, 0.0, 1.0)
		mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3.ONE * sc), pos))
		mm.set_instance_color(i, Color(0.95, 0.14, 0.22, clampf(0.85 * (1.0 - dt / 3.6), 0.0, 1.0)))


func _update_heal_motes(dt: float, heal: float) -> void:
	var mm := _motes_mm.multimesh
	for i in mm.instance_count:
		var fi := float(i + 1)
		var h1 := fposmod(sin(fi * 17.3) * 43758.5, 1.0)
		var h2 := fposmod(sin(fi * 61.1) * 18427.6, 1.0)
		var ang := dt * (1.2 + h1 * 1.4) + h2 * TAU
		var rad := lerpf(0.95, 0.38, clampf(dt / 2.2, 0.0, 1.0)) + 0.22 * h1
		var y := -0.45 + h2 * 0.90 + sin(dt * 2.0 + fi) * 0.08
		var pos := Vector3(cos(ang) * rad, y, sin(ang) * rad * 0.55)
		mm.set_instance_transform(i, Transform3D(Basis(), pos))
		var col := Color(1.0, 0.86, 0.42).lerp(Color(0.32, 0.95, 1.0), h1)
		col.a = clampf(sin(clampf(dt / 3.4, 0.0, 1.0) * PI) * 0.85, 0.0, 1.0) * (0.4 + 0.6 * heal)
		mm.set_instance_color(i, col)


func _update_ambient_dust(t: float, clear_light: float) -> void:
	var mm := _ambient_dust_mm.multimesh
	for i in mm.instance_count:
		var fi := float(i + 1)
		var hx := fposmod(sin(fi * 13.7) * 43758.5, 1.0)
		var hy := fposmod(sin(fi * 37.9) * 29314.2, 1.0)
		var x := (hx - 0.5) * 3.4 + sin(t * 0.6 + fi) * 0.12
		var y := (fposmod(hy + t * 0.04, 1.0) - 0.5) * 2.2
		var z := -0.4 + fposmod(sin(fi * 71.1) * 11423.3, 1.0) * 1.6
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.6), Vector3(x, y, z)))
		var col := Color(0.88, 0.24, 0.32).lerp(Color(0.55, 0.90, 1.0), clear_light)
		col.a = 0.22 + 0.24 * sin(t * 2.1 + fi)
		mm.set_instance_color(i, col)
