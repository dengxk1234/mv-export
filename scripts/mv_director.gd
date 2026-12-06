extends Node3D

const SONG_PATH := "res://assets/song.mp3"
const BOOK_COVER_TEX := preload("res://assets/textures/sukasuka_cover.jpg")
const SKY_SHADER := preload("res://shaders/sunset_sky.gdshader")
const SCREEN_SHADER := preload("res://shaders/monitor_screen.gdshader")
const HOLO_STRIP_SHADER := preload("res://shaders/holo_strip.gdshader")
const FONT_UI_REG := preload("res://assets/fonts/SourceHanSansCN-Regular.otf")
const FONT_SERIF_BOLD := preload("res://assets/fonts/SourceHanSerifCN-Bold.otf")
const FONT_CODE := preload("res://assets/fonts/code_font.tres")

# Exact pencil axis in local glb coordinates (tip at (0,0,0) -> eraser at (-0.068, 0.140, 0.069))
const PENCIL_LOCAL_AXIS := Vector3(-0.068, 0.140, 0.069)
const PAPER_107_WORLD := Vector3(-0.648, 0.751, -0.231)
const PENCIL_REST_POS := Vector3(-0.785, 0.755, -0.145)

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _lamp_spot: SpotLight3D = $LampSpot
@onready var _room_fill: OmniLight3D = $RoomFillLight
@onready var _cam: Camera3D = $MainCamera

@onready var _lab_world: Node3D = $LabWorld
@onready var _lab_model: Node3D = $LabWorld/LabModel
@onready var _screen_vp: SubViewport = $LabWorld/ScreenViewport
@onready var _paper_vp: SubViewport = $LabWorld/PaperViewport
@onready var _blackboard_vp: SubViewport = $LabWorld/BlackboardViewport
@onready var _screen_ui: Node = $LabWorld/ScreenViewport/ScreenUI
@onready var _paper_ui: Node = $LabWorld/PaperViewport/PaperUI
@onready var _blackboard_ui: Node = $LabWorld/BlackboardViewport/BlackboardUI

@onready var _climax_overlay: Node3D = $ClimaxOverlay
@onready var _flashback_scenes: CanvasLayer = $FlashbackScenes
@onready var _filmstrip_montage: CanvasLayer = $FilmstripMontage
@onready var _heart_scene: CanvasLayer = $HeartScene
@onready var _story_overlays: CanvasLayer = $StoryOverlays
@onready var _lyric_hud: CanvasLayer = $LyricHUD
@onready var _preview_hud: CanvasLayer = $PreviewHUD
@onready var _play_btn: Button = $PreviewHUD/Panel/HBox/PlayBtn
@onready var _seek_slider: HSlider = $PreviewHUD/Panel/HBox/SeekSlider
@onready var _time_lbl: Label = $PreviewHUD/Panel/HBox/TimeLabel
@onready var _audio: AudioStreamPlayer = $AudioStreamPlayer

# Lab scene material & node handles
var _mat_screen: ShaderMaterial
var _mat_paper: StandardMaterial3D
var _mat_blackboard: StandardMaterial3D
var _mat_book: StandardMaterial3D
var _mat_key_heat: StandardMaterial3D
var _mat_lamp_glow: StandardMaterial3D

# Procedural surface micro-textures (eliminates plastic CG look synchronously)
var _tex_desk_pair: Dictionary = {}
var _tex_wall_pair: Dictionary = {}
var _tex_chalk_pair: Dictionary = {}
var _tex_hw_pair: Dictionary = {}

var _pencil_node: Node3D
var _mouse_node: Node3D
var _lamp_node: Node3D
var _mouse_rest_pos: Vector3 = Vector3(-0.34, 0.753, -0.08)

# Dynamic 3D props inside LabWorld
var _dynamic_props: Node3D
var _waterfall_items: Array[Dictionary] = []
var _star_river_group: Node3D
var _star_river_items: Array[Dictionary] = []
var _star_motes_mm: MultiMeshInstance3D
var _lab_dust_particles: GPUParticles3D

# Environments & Sky
var _lab_env: Environment
var _climax_env: Environment
var _climax_sky_mat: ShaderMaterial
var _cam_attrs: CameraAttributesPractical

# Playback state
var _is_movie_mode: bool = false
var _is_playing: bool = true
var _is_scrubbing: bool = false
var _current_t: float = 0.0
var _song_duration: float = 245.16


func _ready() -> void:
	_detect_movie_mode()
	_setup_audio()
	_setup_environments()
	_build_procedural_textures()
	_bind_lab_scene_materials()
	_setup_dynamic_lab_props()
	_setup_preview_hud()
	apply_state(0.0)


func _detect_movie_mode() -> void:
	if OS.has_feature("movie"):
		_is_movie_mode = true
	var all_args := PackedStringArray()
	all_args.append_array(OS.get_cmdline_args())
	all_args.append_array(OS.get_cmdline_user_args())
	for a in all_args:
		if a == "--write-movie" or a.begins_with("--write-movie="):
			_is_movie_mode = true
			break
	if _preview_hud != null:
		_preview_hud.visible = not _is_movie_mode


func _exit_tree() -> void:
	if _audio != null:
		_audio.stop()
		_audio.stream = null


func _setup_audio() -> void:
	if ResourceLoader.exists(SONG_PATH):
		var stream := load(SONG_PATH) as AudioStream
		if stream != null:
			_audio.stream = stream
			var len_s := stream.get_length()
			if len_s > 10.0:
				_song_duration = len_s
	if not _is_movie_mode and _audio.stream != null:
		_audio.play(0.0)


func _setup_environments() -> void:
	_cam_attrs = _cam.attributes as CameraAttributesPractical
	if _cam_attrs == null:
		_cam_attrs = CameraAttributesPractical.new()
		_cam.attributes = _cam_attrs
	_cam_attrs.dof_blur_far_enabled = true
	_cam_attrs.dof_blur_far_distance = 1.85
	_cam_attrs.dof_blur_far_transition = 1.6
	_cam_attrs.dof_blur_near_enabled = true
	_cam_attrs.dof_blur_near_distance = 0.42
	_cam_attrs.dof_blur_near_transition = 0.28
	_cam_attrs.dof_blur_amount = 0.08

	_lab_env = Environment.new()
	_lab_env.background_mode = Environment.BG_COLOR
	_lab_env.background_color = Color(0.09, 0.05, 0.04)
	_lab_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_lab_env.ambient_light_color = Color(0.18, 0.22, 0.34)
	_lab_env.ambient_light_energy = 0.12
	_lab_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_lab_env.tonemap_exposure = 1.05
	_lab_env.tonemap_white = 2.4
	_lab_env.ssao_enabled = true
	_lab_env.ssao_radius = 0.55
	_lab_env.ssao_intensity = 2.2
	_lab_env.ssao_power = 1.6
	_lab_env.ssao_detail = 0.65
	_lab_env.ssao_horizon = 0.06
	_lab_env.glow_enabled = true
	_lab_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	_lab_env.glow_intensity = 0.65
	_lab_env.glow_strength = 0.85
	_lab_env.glow_bloom = 0.18
	_lab_env.glow_hdr_threshold = 1.05
	_lab_env.set("glow_levels/1", 0.35)
	_lab_env.set("glow_levels/2", 0.80)
	_lab_env.set("glow_levels/3", 0.55)
	_lab_env.set("glow_levels/4", 0.20)
	_lab_env.volumetric_fog_enabled = true
	_lab_env.volumetric_fog_temporal_reprojection_enabled = false
	_lab_env.volumetric_fog_density = 0.028
	_lab_env.volumetric_fog_albedo = Color(1.0, 0.94, 0.86)
	_lab_env.volumetric_fog_anisotropy = 0.68
	_lab_env.volumetric_fog_length = 18.0
	_lab_env.volumetric_fog_ambient_inject = 0.05

	_climax_sky_mat = ShaderMaterial.new()
	_climax_sky_mat.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = _climax_sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	_climax_env = Environment.new()
	_climax_env.background_mode = Environment.BG_SKY
	_climax_env.sky = sky
	_climax_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_climax_env.ambient_light_energy = 0.14
	_climax_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_climax_env.tonemap_exposure = 0.84
	_climax_env.tonemap_white = 3.2
	_climax_env.ssao_enabled = true
	_climax_env.ssao_radius = 0.65
	_climax_env.ssao_intensity = 1.6
	_climax_env.glow_enabled = true
	_climax_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	_climax_env.glow_intensity = 0.95
	_climax_env.glow_strength = 0.95
	_climax_env.glow_bloom = 0.20
	_climax_env.glow_hdr_threshold = 0.72
	_climax_env.volumetric_fog_enabled = true
	_climax_env.volumetric_fog_temporal_reprojection_enabled = false
	_climax_env.volumetric_fog_density = 0.010
	_climax_env.volumetric_fog_albedo = Color(1.0, 0.82, 0.38)
	_climax_env.volumetric_fog_anisotropy = 0.75
	_climax_env.volumetric_fog_sky_affect = 0.14
	_climax_env.volumetric_fog_length = 32.0

	_world_env.environment = _lab_env


func _make_noise_pair(seed_val: int, freq: float, octaves: int, bump_str: float, r_min: float, r_max: float) -> Dictionary:
	var fn := FastNoiseLite.new()
	fn.seed = seed_val
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = freq
	fn.fractal_octaves = octaves
	fn.fractal_lacunarity = 2.1
	fn.fractal_gain = 0.52

	var size := 256
	var h_img := fn.get_image(size, size, false, false)
	var n_img := h_img.duplicate() as Image
	n_img.bump_map_to_normal_map(bump_str)
	n_img.generate_mipmaps()

	var r_img := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		for x in size:
			var v := h_img.get_pixel(x, y).r
			var rv := lerpf(r_min, r_max, v)
			r_img.set_pixel(x, y, Color(rv, rv, rv, 1.0))
	r_img.generate_mipmaps()

	return {
		"normal": ImageTexture.create_from_image(n_img),
		"roughness": ImageTexture.create_from_image(r_img),
	}


func _build_procedural_textures() -> void:
	_tex_desk_pair = _make_noise_pair(107, 0.045, 4, 1.6, 0.56, 0.82)
	_tex_wall_pair = _make_noise_pair(2025, 0.075, 4, 1.8, 0.78, 0.96)
	_tex_chalk_pair = _make_noise_pair(2026, 0.038, 4, 1.4, 0.80, 0.98)
	_tex_hw_pair = _make_noise_pair(896, 0.14, 3, 0.9, 0.48, 0.72)


func _bind_lab_scene_materials() -> void:
	_pencil_node = _lab_model.find_child("Pencil_Obj", true, false) as Node3D
	_mouse_node = _lab_model.find_child("Mouse_Obj", true, false) as Node3D
	_lamp_node = _lab_model.find_child("Desk_Lamp", true, false) as Node3D
	if _mouse_node != null:
		_mouse_rest_pos = _mouse_node.position

	_screen_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_paper_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_blackboard_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var screen_tex := _screen_vp.get_texture()
	var paper_tex := _paper_vp.get_texture()
	var bb_tex := _blackboard_vp.get_texture()

	_walk_bind_materials(_lab_model, screen_tex, paper_tex, bb_tex)


func _apply_noise_surface(mat: StandardMaterial3D, pair: Dictionary, normal_sc: float, uv_scale: Vector3) -> void:
	mat.normal_enabled = true
	mat.normal_texture = pair["normal"]
	mat.normal_scale = normal_sc
	mat.roughness_texture = pair["roughness"]
	mat.roughness = 1.0
	mat.uv1_triplanar = true
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func _walk_bind_materials(node: Node, screen_tex: Texture2D, paper_tex: Texture2D, bb_tex: Texture2D) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var base_mat := mi.get_active_material(i)
				if base_mat == null:
					continue
				var mname := base_mat.resource_name
				if mname == "Mat_Screen":
					_mat_screen = ShaderMaterial.new()
					_mat_screen.shader = SCREEN_SHADER
					_mat_screen.set_shader_parameter("screen_tex", screen_tex)
					mi.set_surface_override_material(i, _mat_screen)
				elif mname == "Mat_DraftPaper":
					_mat_paper = StandardMaterial3D.new()
					_mat_paper.albedo_texture = paper_tex
					_mat_paper.roughness = 0.90
					_mat_paper.metallic_specular = 0.22
					_mat_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(i, _mat_paper)
				elif mname == "Mat_Blackboard":
					_mat_blackboard = StandardMaterial3D.new()
					_mat_blackboard.albedo_texture = bb_tex
					_mat_blackboard.normal_enabled = true
					_mat_blackboard.normal_texture = _tex_chalk_pair["normal"]
					_mat_blackboard.normal_scale = 0.20
					_mat_blackboard.roughness_texture = _tex_chalk_pair["roughness"]
					_mat_blackboard.roughness = 1.0
					_mat_blackboard.metallic_specular = 0.20
					_mat_blackboard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					_mat_blackboard.emission_enabled = true
					_mat_blackboard.emission_texture = bb_tex
					_mat_blackboard.emission_energy_multiplier = 0.24
					mi.set_surface_override_material(i, _mat_blackboard)
				elif mname == "Mat_BookCover":
					_mat_book = StandardMaterial3D.new()
					_mat_book.albedo_texture = BOOK_COVER_TEX
					_mat_book.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					_mat_book.roughness = 0.44
					_mat_book.emission_enabled = true
					_mat_book.emission_texture = BOOK_COVER_TEX
					_mat_book.emission_energy_multiplier = 0.0
					mi.set_surface_override_material(i, _mat_book)
				elif mname == "Mat_KeyHeat":
					_mat_key_heat = (base_mat.duplicate() as StandardMaterial3D)
					if _mat_key_heat == null:
						_mat_key_heat = StandardMaterial3D.new()
					_mat_key_heat.emission_enabled = true
					_mat_key_heat.emission = Color(1.0, 0.28, 0.04)
					_mat_key_heat.emission_energy_multiplier = 0.0
					mi.set_surface_override_material(i, _mat_key_heat)
				elif mname == "Mat_LampGlow":
					_mat_lamp_glow = StandardMaterial3D.new()
					_mat_lamp_glow.albedo_color = Color(1.0, 0.90, 0.70)
					_mat_lamp_glow.emission_enabled = true
					_mat_lamp_glow.emission = Color(1.0, 0.84, 0.56)
					_mat_lamp_glow.emission_energy_multiplier = 0.0
					mi.set_surface_override_material(i, _mat_lamp_glow)
				elif mname == "Mat_Desk":
					var dmat := (base_mat.duplicate() as StandardMaterial3D)
					if dmat != null:
						dmat.albedo_color = Color(0.11, 0.115, 0.13)
						dmat.metallic = 0.05
						dmat.metallic_specular = 0.35
						_apply_noise_surface(dmat, _tex_desk_pair, 0.28, Vector3(2.8, 2.8, 2.8))
						mi.set_surface_override_material(i, dmat)
				elif mname in ["Mat_WindowWall", "Mat_RoomFloor", "Mat_RoomCeiling", "Mat_WindowFrame"]:
					var wmat := (base_mat.duplicate() as StandardMaterial3D)
					if wmat != null:
						wmat.metallic_specular = 0.22
						_apply_noise_surface(wmat, _tex_wall_pair, 0.24, Vector3(1.8, 1.8, 1.8))
						mi.set_surface_override_material(i, wmat)
				elif mname in ["Mat_MonitorBody", "Mat_KeyboardBase", "Mat_KeyCaps", "Mat_Mouse", "Mat_MousePad"]:
					var hmat := (base_mat.duplicate() as StandardMaterial3D)
					if hmat != null:
						hmat.metallic_specular = 0.32
						_apply_noise_surface(hmat, _tex_hw_pair, 0.12, Vector3(6.0, 6.0, 6.0))
						mi.set_surface_override_material(i, hmat)
				elif mname in ["Mat_PencilBody", "Mat_PencilWood", "Mat_PencilEraser"]:
					var pmat := (base_mat.duplicate() as StandardMaterial3D)
					if pmat != null:
						pmat.roughness = 0.78
						pmat.metallic_specular = 0.22
						mi.set_surface_override_material(i, pmat)
	for ch in node.get_children():
		_walk_bind_materials(ch, screen_tex, paper_tex, bb_tex)


func _setup_dynamic_lab_props() -> void:
	_dynamic_props = Node3D.new()
	_lab_world.add_child(_dynamic_props)

	# 1) 3D Submission Waterfall / Chorus 2 Star River (28 cards, compact translucent wings)
	var tags := [["AC", Color(0.176, 0.604, 0.278)], ["WA", Color(0.86, 0.24, 0.24)], ["TLE", Color(0.22, 0.46, 0.90)], ["Waiting", Color(0.28, 0.66, 0.92)]]
	var probs := ["P3372", "CF896C", "P1082", "P11361", "P14635", "P3379", "P5350", "P2787"]
	for i in 28:
		var holder := Node3D.new()
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.112, 0.036)
		q.mesh = qm
		q.rotation.y = PI
		var st: Array = tags[i % tags.size()]
		var col: Color = st[1]
		var qmat := StandardMaterial3D.new()
		qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qmat.albedo_color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.28, 0.50)
		qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		q.material_override = qmat
		holder.add_child(q)

		var lbl := Label3D.new()
		lbl.position = Vector3(0.0, 0.0, -0.0025)
		lbl.rotation.y = PI
		lbl.font = FONT_CODE
		lbl.font_size = 18
		lbl.pixel_size = 0.00072
		lbl.modulate = col
		lbl.shaded = false
		lbl.text = "%s  %s" % [st[0], probs[i % probs.size()]]
		holder.add_child(lbl)
		_dynamic_props.add_child(holder)

		var h1 := fposmod(sin(float(i + 1) * 19.3) * 43758.5, 1.0)
		var h2 := fposmod(sin(float(i + 1) * 41.7) * 29314.2, 1.0)
		var side := -1.0 if (i % 2 == 0) else 1.0
		_waterfall_items.append({"node": holder, "mat": qmat, "lbl": lbl, "h1": h1, "h2": h2, "side": side, "base_col": col})

	# 2) Chorus 2 Memory Star River (36 helical glass holographic strips + 140 star motes, zero muddy quads)
	_star_river_group = Node3D.new()
	_dynamic_props.add_child(_star_river_group)
	var sr_labels := [
		"AC  CF896C", "AC  P3372", "ODT::split()", "100 pts  P14635",
		"segtree.query()", "AC  P1082", "binary_search()", "Accepted  #1940255",
		"dp[i]  O(n log n)", "AC  P3379", "AC  P11361", "NOIP  2026 ->"
	]
	for i in 36:
		var sholder := Node3D.new()
		var sq := MeshInstance3D.new()
		var sqm := QuadMesh.new()
		sqm.size = Vector2(0.36, 0.068)
		sq.mesh = sqm
		var smat := ShaderMaterial.new()
		smat.shader = HOLO_STRIP_SHADER
		var is_gold := (i % 3 == 0)
		var scol := Color(1.0, 0.84, 0.40) if is_gold else Color(0.36, 0.88, 1.0)
		smat.set_shader_parameter("u_color", scol)
		smat.set_shader_parameter("u_alpha", 0.55)
		sq.material_override = smat
		sholder.add_child(sq)

		var slbl := Label3D.new()
		slbl.position = Vector3(0.0, 0.0, 0.004)
		slbl.font = FONT_CODE
		slbl.font_size = 24
		slbl.pixel_size = 0.0011
		slbl.modulate = Color(1.0, 0.92, 0.65) if is_gold else Color(0.72, 0.96, 1.0)
		slbl.outline_size = 6
		slbl.outline_modulate = Color(0.01, 0.03, 0.08, 0.85)
		slbl.shaded = false
		slbl.text = sr_labels[i % sr_labels.size()]
		sholder.add_child(slbl)
		_star_river_group.add_child(sholder)

		var h1 := fposmod(sin(float(i + 1) * 13.7) * 43758.5, 1.0)
		var h2 := fposmod(sin(float(i + 1) * 37.9) * 29314.2, 1.0)
		_star_river_items.append({"node": sholder, "mat": smat, "lbl": slbl, "h1": h1, "h2": h2, "col": scol, "is_gold": is_gold})

	_star_motes_mm = MultiMeshInstance3D.new()
	var sr_mm := MultiMesh.new()
	sr_mm.transform_format = MultiMesh.TRANSFORM_3D
	sr_mm.use_colors = true
	sr_mm.instance_count = 140
	var s_sp := SphereMesh.new()
	s_sp.radius = 0.0075
	s_sp.height = 0.015
	var s_mat := StandardMaterial3D.new()
	s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_mat.vertex_color_use_as_albedo = true
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s_sp.material = s_mat
	sr_mm.mesh = s_sp
	_star_motes_mm.multimesh = sr_mm
	_star_river_group.add_child(_star_motes_mm)

	# 4) Indoor floating micro-dust motes (GPUParticles3D) kept in sunbeam zone away from camera lens
	_lab_dust_particles = GPUParticles3D.new()
	_lab_dust_particles.position = Vector3(-0.55, 1.25, 0.45)
	_lab_dust_particles.amount = 64
	_lab_dust_particles.lifetime = 6.0
	_lab_dust_particles.preprocess = 5.0
	_lab_dust_particles.use_fixed_seed = true
	_lab_dust_particles.seed = 1072025
	var pmat_gpu := ParticleProcessMaterial.new()
	pmat_gpu.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat_gpu.emission_box_extents = Vector3(0.75, 0.50, 0.30)
	pmat_gpu.gravity = Vector3(0.0, 0.010, 0.0)
	pmat_gpu.initial_velocity_min = 0.008
	pmat_gpu.initial_velocity_max = 0.025
	pmat_gpu.turbulence_enabled = true
	pmat_gpu.turbulence_noise_strength = 0.18
	_lab_dust_particles.process_material = pmat_gpu
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.0014
	mote_mesh.height = 0.0028
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.albedo_color = Color(1.0, 0.88, 0.65, 0.24)
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mesh.material = mote_mat
	_lab_dust_particles.draw_pass_1 = mote_mesh
	_dynamic_props.add_child(_lab_dust_particles)


func _setup_preview_hud() -> void:
	_play_btn.pressed.connect(_on_play_pressed)
	_seek_slider.max_value = _song_duration + 4.8
	_seek_slider.step = 0.01
	_seek_slider.drag_started.connect(func(): _is_scrubbing = true)
	_seek_slider.drag_ended.connect(_on_seek_drag_ended)
	_seek_slider.value_changed.connect(_on_seek_value_changed)


func _on_play_pressed() -> void:
	_is_playing = not _is_playing
	_play_btn.text = "暂停" if _is_playing else "播放"
	if _is_playing:
		if _audio.stream != null:
			_audio.play(_current_t)
	else:
		_audio.stop()


func _on_seek_drag_ended(_changed: bool) -> void:
	_is_scrubbing = false
	_current_t = _seek_slider.value
	if _is_playing and _audio.stream != null:
		_audio.play(_current_t)
	apply_state(_current_t)


func _on_seek_value_changed(val: float) -> void:
	if _is_scrubbing:
		_current_t = val
		apply_state(_current_t)


func _process(delta: float) -> void:
	if _is_movie_mode:
		_current_t += 1.0 / 60.0
		apply_state(_current_t)
		if _current_t > _song_duration + 4.8:
			get_tree().quit()
		return

	if _is_playing and not _is_scrubbing:
		if _audio.playing and _current_t < _song_duration - 0.15:
			_current_t = _audio.get_playback_position()
		else:
			_current_t = clampf(_current_t + delta, 0.0, _song_duration + 4.8)
	apply_state(_current_t)
	_update_preview_hud()


func _update_preview_hud() -> void:
	if _preview_hud == null or not _preview_hud.visible:
		return
	if not _is_scrubbing:
		_seek_slider.set_value_no_signal(_current_t)
	var cur_m := int(_current_t) / 60
	var cur_s := int(_current_t) % 60
	var tot_m := int(_song_duration) / 60
	var tot_s := int(_song_duration) % 60
	_time_lbl.text = "%02d:%02d / %02d:%02d" % [cur_m, cur_s, tot_m, tot_s]


func seek_to(t: float) -> void:
	_current_t = clampf(t, 0.0, _song_duration + 4.8)
	if _is_playing and not _is_movie_mode and _audio.stream != null:
		_audio.play(_current_t)
	apply_state(_current_t)


func apply_state(t: float) -> void:
	# 1. Pure-function world switching (LabWorld vs ChthollyWorld vs Chorus 2 Accepted Bridge)
	var in_climax := (t >= 84.09 and t < 111.68) or (t >= 204.08 and t < 226.0)
	var in_acc := (t >= 223.86 and t < 231.50)
	_lab_world.visible = (not in_climax) and (not in_acc)
	_climax_overlay.apply_state(t)

	if in_climax:
		_world_env.environment = _climax_env
		var void_mix := smoothstep(87.45, 89.20, t) * (1.0 - smoothstep(92.20, 95.20, t)) if t < 150.0 else 0.0
		var night_mix := smoothstep(92.20, 95.40, t) if t < 150.0 else smoothstep(208.50, 211.80, t)
		var dawn_mix := smoothstep(109.8, 111.55, t) if t < 150.0 else smoothstep(222.2, 224.8, t)
		_climax_sky_mat.set_shader_parameter("void_mix", void_mix)
		_climax_sky_mat.set_shader_parameter("night_mix", night_mix)
		_climax_sky_mat.set_shader_parameter("dawn_mix", dawn_mix)
		_climax_sky_mat.set_shader_parameter("sun_intensity", (1.0 if t < 204.55 else 1.4) * (1.0 - maxf(void_mix, night_mix)))

		var dusk_sun := Color(1.0, 0.68, 0.20)
		var night_sun := Color(0.28, 0.48, 0.92)
		var dawn_sun := Color(0.75, 0.92, 1.0)
		var lcol := dusk_sun.lerp(Color(0.08, 0.14, 0.28), void_mix).lerp(night_sun, night_mix).lerp(dawn_sun, dawn_mix)

		_sun_light.visible = true
		_sun_light.light_color = lcol
		_sun_light.light_energy = lerpf(lerpf(3.2 * (1.0 - void_mix), 0.05, night_mix), 3.0, dawn_mix)
		_sun_light.directional_shadow_max_distance = 18.0
		_sun_light.position = Vector3(0.0, 2.2, 4.0)
		_sun_light.basis = Basis.looking_at(Vector3(0.0, -0.25, -0.96).normalized(), Vector3.UP)

		var dusk_fog := Color(1.0, 0.82, 0.38)
		var night_fog := Color(0.035, 0.065, 0.16)
		var dawn_fog := Color(0.72, 0.90, 1.0)
		_climax_env.volumetric_fog_albedo = dusk_fog.lerp(night_fog, night_mix).lerp(dawn_fog, dawn_mix)
		_climax_env.volumetric_fog_density = lerpf(lerpf(0.010, 0.008, night_mix), 0.008, dawn_mix)
		_climax_env.tonemap_exposure = lerpf(lerpf(0.84, 1.02, night_mix), 0.96, dawn_mix)

		_lamp_spot.visible = false
		_room_fill.visible = false
	else:
		_world_env.environment = _lab_env
		_room_fill.visible = true

	# 2. SubViewport UIs, Narrative 3D SubScenes & overlays
	_screen_ui.apply_state(t)
	_paper_ui.apply_state(t)
	_blackboard_ui.apply_state(t)
	_flashback_scenes.apply_state(t)
	_filmstrip_montage.apply_state(t)
	_heart_scene.apply_state(t)
	_story_overlays.apply_state(t)
	_lyric_hud.apply_state(t)

	# 3. Camera, DOF, Hands, Lab lighting, and 3D props
	_apply_camera_and_hands(t, in_climax)
	if not in_climax:
		_apply_lab_lighting_and_props(t)


func _orient_pencil(target_dir: Vector3) -> Basis:
	var q := Quaternion(PENCIL_LOCAL_AXIS.normalized(), target_dir.normalized())
	return Basis(q)


func _apply_lab_lighting_and_props(t: float) -> void:
	var sun_energy := 0.0
	var sun_col := Color(1.0, 0.56, 0.25)
	var sun_pitch_deg := 18.0
	var lamp_energy := 0.0
	var bg_col := Color(0.10, 0.06, 0.04)
	var amb_energy := 0.11

	if t < 14.09:
		# Intro: moody afternoon lab warming subtly toward sunset
		var ip := smoothstep(0.0, 14.09, t)
		sun_pitch_deg = lerpf(22.0, 20.0, ip)
		sun_col = Color(1.0, 0.64, 0.34).lerp(Color(1.0, 0.56, 0.24), ip)
		sun_energy = lerpf(2.4, 3.2, ip)
		bg_col = Color(0.14, 0.08, 0.05).lerp(Color(0.20, 0.09, 0.04), ip)
		amb_energy = lerpf(0.12, 0.11, ip)
	elif t < 29.80:
		# Verse 1 Sunset -> Twilight -> Night: continuous smooth decay into Desk_Lamp handoff
		var sp := smoothstep(14.09, 28.80, t)
		var cool_p := smoothstep(14.09, 24.50, t)
		var fade := smoothstep(23.20, 29.40, t)
		sun_pitch_deg = lerpf(20.0, 2.5, sp)
		sun_col = Color(1.0, 0.56, 0.24).lerp(Color(0.95, 0.28, 0.10), cool_p).lerp(Color(0.55, 0.14, 0.06), fade)
		sun_energy = lerpf(3.2, 1.35, smoothstep(14.09, 23.20, t)) * (1.0 - fade)
		lamp_energy = lerpf(0.0, 5.4, smoothstep(25.80, 29.80, t))
		bg_col = Color(0.20, 0.09, 0.04).lerp(Color(0.03, 0.04, 0.09), smoothstep(14.09, 25.00, t)).lerp(Color(0.015, 0.022, 0.045), smoothstep(25.00, 29.60, t))
		amb_energy = lerpf(0.11, 0.08, fade)
	elif t < 147.32:
		# Night computer lab: Sun off, Desk_Lamp spotlight illuminates desk with dramatic contrast
		sun_energy = 0.0
		lamp_energy = 5.4 if (t >= 120.0 or t < 84.0) else 2.8
		bg_col = Color(0.015, 0.022, 0.045)
		amb_energy = 0.08
	elif t < 153.84:
		# Bridge 2025.10.5 afternoon lab: warm golden sunlit blinds
		sun_pitch_deg = 28.0
		sun_col = Color(1.0, 0.86, 0.62)
		sun_energy = 3.5
		lamp_energy = 0.0
		bg_col = Color(0.24, 0.34, 0.50)
		amb_energy = 0.14
	elif t < 235.50:
		# Bridge dawn -> Chorus 2 morning -> smooth calm fade into dusk Piano Outro
		var dp := clampf((t - 153.84) / 22.0, 0.0, 1.0)
		var outro_fade := smoothstep(231.50, 235.50, t)
		sun_pitch_deg = lerpf(lerpf(11.0, 26.0, dp), 16.0, outro_fade)
		sun_col = Color(1.0, 0.88, 0.68).lerp(Color(0.90, 0.96, 1.0), dp).lerp(Color(0.98, 0.76, 0.48), outro_fade)
		sun_energy = lerpf(lerpf(2.6, 3.6, dp), 1.8, outro_fade)
		lamp_energy = lerpf(0.0, 2.6, outro_fade)
		bg_col = Color(0.18, 0.24, 0.36).lerp(Color(0.28, 0.50, 0.78), dp).lerp(Color(0.06, 0.08, 0.14), outro_fade)
		amb_energy = lerpf(0.14, 0.10, outro_fade)
	else:
		# Piano Outro: serene dusk/dawn calm room
		sun_pitch_deg = 16.0
		sun_col = Color(0.98, 0.76, 0.48)
		sun_energy = 1.8
		lamp_energy = 2.6
		bg_col = Color(0.06, 0.08, 0.14)
		amb_energy = 0.10

	var in_river := (t >= 182.38 and t < 190.19)
	_lab_model.visible = not in_river
	_lab_dust_particles.visible = not in_river
	if in_river:
		sun_energy = 0.0
		lamp_energy = 0.0
		bg_col = Color(0.008, 0.016, 0.048)
		amb_energy = 0.03

	_lab_env.background_color = bg_col
	_lab_env.ambient_light_energy = amb_energy
	_lab_env.volumetric_fog_enabled = not in_river
	_lab_env.volumetric_fog_albedo = sun_col.lerp(Color.WHITE, 0.35)
	_lab_env.volumetric_fog_density = 0.036 if sun_energy > 0.3 else 0.014

	_sun_light.visible = sun_energy > 0.02
	_sun_light.light_energy = sun_energy
	_sun_light.light_color = sun_col
	_sun_light.directional_shadow_max_distance = 10.0
	var sun_dir := Vector3(0.54, -sin(deg_to_rad(sun_pitch_deg)), -0.90).normalized()
	_sun_light.position = Vector3(-0.87, 1.42, 0.80) - sun_dir * 4.0
	_sun_light.basis = Basis.looking_at(sun_dir, Vector3.UP)

	var hide_lamp := (t >= 52.19 and t < 70.18) or in_river
	if _lamp_node != null:
		_lamp_node.visible = not hide_lamp
	_lamp_spot.visible = (lamp_energy > 0.02) and (not hide_lamp)
	_lamp_spot.light_energy = lamp_energy * 0.78
	_lamp_spot.position = Vector3(0.48, 1.11, 0.08)
	_lamp_spot.basis = Basis.looking_at((Vector3(-0.22, 0.75, -0.16) - _lamp_spot.position).normalized(), Vector3.UP)
	if _mat_lamp_glow != null:
		_mat_lamp_glow.emission_energy_multiplier = 2.6 if (lamp_energy > 0.5 and not hide_lamp) else 0.0

	_room_fill.visible = not in_river
	_room_fill.light_energy = 0.16 if lamp_energy > 0.5 else 0.22
	_room_fill.light_color = Color(0.50, 0.68, 0.98) if lamp_energy > 0.5 else Color(0.64, 0.72, 0.92)

	# Mat_KeyHeat keyboard glow
	if _mat_key_heat != null:
		if t >= 44.0 and t < 56.25:
			var heat := clampf((t - 44.0) / 3.2, 0.0, 1.0)
			_mat_key_heat.emission = Color(1.0, 0.24, 0.04)
			_mat_key_heat.emission_energy_multiplier = 3.2 * heat * (0.88 + 0.12 * sin(t * 18.0))
		elif t >= 56.25 and t < 153.84:
			var cool := 1.0 - clampf((t - 56.25) / 14.0, 0.0, 1.0)
			_mat_key_heat.emission = Color(1.0, 0.24, 0.04)
			_mat_key_heat.emission_energy_multiplier = 0.9 * cool
		elif t >= 153.84 and t < 234.39:
			var calm := clampf((t - 158.0) / 6.0, 0.0, 1.0)
			_mat_key_heat.emission = Color(0.28, 0.78, 1.0)
			_mat_key_heat.emission_energy_multiplier = 0.35 * calm
		else:
			_mat_key_heat.emission_energy_multiplier = 0.0

	# SukaSuka_Book subtle glow during Bridge 2025.10.5 (147.32..153.84)
	if _mat_book != null:
		if t >= 147.32 and t < 154.8:
			var glow_p := sin(clampf((t - 147.32) / 6.5, 0.0, 1.0) * PI)
			_mat_book.emission_energy_multiplier = 1.45 * glow_p
		else:
			_mat_book.emission_energy_multiplier = 0.0

	# Pencil_Obj: flat beside Draft_Paper normally, stabs "107" 4x in Verse 2 (140.2..147.2)
	if _pencil_node != null:
		var flat_basis := _orient_pencil(Vector3(-0.16, 0.0, 0.98))
		if t >= 140.0 and t < 147.32:
			var lift := clampf((t - 140.0) / 0.85, 0.0, 1.0)
			var stab_dir := Vector3(-0.22, 0.88, -0.42).normalized()
			var stab_basis := _orient_pencil(stab_dir)
			var hover_pos := PAPER_107_WORLD + Vector3(0.0, 0.14, 0.0)

			var stab_times := [141.25, 142.35, 143.45, 144.65]
			var stab_dip := 0.0
			for st in stab_times:
				var dt_s := absf(t - float(st))
				if dt_s < 0.22:
					stab_dip = maxf(stab_dip, 1.0 - (dt_s / 0.22))
			var active_pos := hover_pos.lerp(PAPER_107_WORLD, stab_dip)
			_pencil_node.position = PENCIL_REST_POS.lerp(active_pos, lift)
			_pencil_node.basis = flat_basis.slerp(stab_basis, lift)
		else:
			_pencil_node.position = PENCIL_REST_POS
			_pencil_node.basis = flat_basis

	# Mouse_Obj subtle deterministic click dip
	if _mouse_node != null:
		var click_dip := 0.0
		for ct in [14.09, 77.25, 79.05, 237.15]:
			var dt_c := absf(t - float(ct))
			if dt_c < 0.14:
				click_dip = 0.003 * (1.0 - dt_c / 0.14)
		_mouse_node.position = _mouse_rest_pos - Vector3(0.0, click_dip, 0.0)

	# 3D Submission Waterfall (62.38..70.18)
	var in_wf := (t >= 62.38 and t < 70.18)
	for item in _waterfall_items:
		var nd: Node3D = item["node"]
		nd.visible = in_wf
		if not in_wf:
			continue
		var h1: float = item["h1"]
		var h2: float = item["h2"]
		var side: float = item["side"]
		var base_col: Color = item["base_col"]
		var qmat: StandardMaterial3D = item["mat"]
		var lbl: Label3D = item["lbl"]
		var prog := fmod((t - 62.38) * (0.38 + 0.24 * h2) + h1, 1.0)
		var z_pos := lerpf(0.68, 0.04, h2)
		var dz := z_pos - (-0.52)
		var x_pos := side * dz * lerpf(0.43, 0.68, h1)
		var y_pos := lerpf(1.09 + 0.34 * dz, 1.09 - 0.32 * dz, prog)
		nd.position = Vector3(x_pos, y_pos, z_pos)
		var fade := sin(prog * PI)
		var base_a := lerpf(0.35, 0.62, h2)
		qmat.albedo_color = Color(base_col.r * 0.16, base_col.g * 0.16, base_col.b * 0.20, base_a * 0.72 * fade)
		lbl.modulate = Color(base_col.r, base_col.g, base_col.b, clampf(base_a + 0.12, 0.38, 0.68) * fade)

	# Chorus 2 Memory Star River (182.38..190.19): deep starry 3D helical holographic strips
	_star_river_group.visible = in_river
	if in_river:
		var sr_cam_p := Vector3(0.0, 1.15, -0.45)
		var dt_sr := t - 182.38
		var env_fade := sin(clampf(dt_sr / 7.81, 0.0, 1.0) * PI * 0.92 + 0.12)
		for sr in _star_river_items:
			var nd: Node3D = sr["node"]
			var smat: ShaderMaterial = sr["mat"]
			var lbl: Label3D = sr["lbl"]
			var h1: float = sr["h1"]
			var h2: float = sr["h2"]
			var prog := fmod(dt_sr * (0.14 + 0.12 * h2) + h1, 1.0)
			var ang := prog * TAU * 1.15 + h1 * TAU + dt_sr * 0.18
			var rad := lerpf(0.95, 2.15, h2)
			var y_pos := lerpf(0.45, 3.85, prog)
			var z_pos := 2.75 + sin(ang) * rad * 0.62
			var pos := Vector3(cos(ang) * rad, y_pos, z_pos)
			nd.position = pos
			var dir_cam := (sr_cam_p - pos)
			if dir_cam.length_squared() > 0.001:
				nd.basis = Basis.looking_at(dir_cam.normalized(), Vector3.UP, true)
			var depth := clampf(z_pos - sr_cam_p.z, 0.2, 6.0)
			var depth_fade := smoothstep(1.2, 2.0, depth) * smoothstep(5.5, 2.5, depth)
			var alpha := sin(prog * PI) * (0.45 + 0.50 * depth_fade) * env_fade
			smat.set_shader_parameter("u_alpha", clampf(alpha, 0.0, 0.85))
			lbl.modulate.a = clampf(alpha * 1.15, 0.0, 0.96)
			lbl.outline_modulate.a = clampf(alpha * 0.85, 0.0, 0.88)

		var mmm := _star_motes_mm.multimesh
		for i in mmm.instance_count:
			var fi := float(i + 1)
			var hx := fposmod(sin(fi * 17.3) * 43758.5, 1.0)
			var hy := fposmod(sin(fi * 43.1) * 29314.2, 1.0)
			var hz := fposmod(sin(fi * 71.9) * 18427.6, 1.0)
			var mp := fmod(hy + dt_sr * (0.09 + 0.08 * hz), 1.0)
			var mang := mp * TAU + hx * TAU
			var mrad := lerpf(0.7, 2.6, hz)
			var mpos := Vector3(cos(mang) * mrad, lerpf(0.3, 4.1, mp), 2.75 + sin(mang) * mrad * 0.62)
			mmm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.55 + 0.8 * hz)), mpos))
			var mc := Color(0.45, 0.90, 1.0).lerp(Color(1.0, 0.86, 0.44), hx * 0.6)
			mc.a = (0.35 + 0.55 * sin(mp * PI)) * env_fade
			mmm.set_instance_color(i, mc)


func _apply_camera_and_hands(t: float, in_climax: bool) -> void:
	var cam_pos := Vector3(0.0, 1.14, -0.58)
	var cam_target := Vector3(0.0, 1.07, 0.183)
	var fov := 54.0
	var cam_roll := 0.0
	var dof_dist := 1.0
	var dof_blur := 0.07

	if in_climax:
		if t < 113.0:
			if t < 87.50:
				var p := clampf((t - 84.09) / (87.50 - 84.09), 0.0, 1.0)
				var zoom := smoothstep(0.28, 1.0, p)
				cam_pos = Vector3(-0.14, 1.02, -2.92).lerp(Vector3(0.02, 1.44, -1.68), zoom)
				cam_target = Vector3(0.02, 0.96, 0.0).lerp(Vector3(0.05, 1.38, -0.18), zoom)
				fov = lerpf(48.0, 38.0, zoom)
				if t >= 84.51 and t < 84.88:
					var dt_imp := t - 84.51
					var amp := 0.055 * exp(-dt_imp * 9.0)
					cam_pos += Vector3(sin(dt_imp * 75.0), cos(dt_imp * 62.0), 0.0) * amp
			elif t < 90.50:
				# Full smooth camera tracking following the falling teardrop far below Chtholly
				var tear_p: Vector3 = _climax_overlay.get_c1_tear_pos(t)
				var lock := smoothstep(87.50, 88.35, t)
				cam_pos = Vector3(0.02, 1.44, -1.68).lerp(tear_p + Vector3(0.18, 0.34, -0.78), lock)
				cam_target = Vector3(0.05, 1.38, -0.18).lerp(tear_p + Vector3(0.0, -0.12, 0.0), lock)
				fov = lerpf(38.0, 42.0, smoothstep(87.50, 90.50, t))
			elif t < 92.60:
				# Low in-place luminous abyss ripple centered at (0, -5.80, 0)
				var p := smoothstep(90.50, 92.60, t)
				cam_pos = Vector3(0.18, -5.46, -0.78).lerp(Vector3(0.0, -4.96, -1.36), p)
				cam_target = Vector3(0.0, -5.92, 0.0).lerp(Vector3(0.0, -5.78, 0.25), p)
				fov = lerpf(42.0, 50.0, p)
			elif t < 96.40:
				# In-place Ripple-to-Road horizon expansion directly over y = -5.80 (C1-continuous at t_road_start=96.40)
				var q := smoothstep(92.60, 96.40, t)
				cam_pos = Vector3(0.0, -4.96, -1.36).lerp(Vector3(0.0, -4.56, -1.40), q)
				cam_target = Vector3(0.0, -5.78, 0.25).lerp(Vector3(0.0, -4.54, 8.60), q)
				fov = lerpf(50.0, 68.0, q)
			else:
				var cz: float = _climax_overlay.get_road_cam_z(t)
				var sp_p := smoothstep(96.40, 111.50, t)
				var bob := 0.045 * sin(t * 2.8) * smoothstep(96.40, 97.60, t)
				cam_pos = Vector3(0.0, -4.56 + bob, cz)
				cam_target = Vector3(0.0, -4.54, cz + 10.0)
				fov = lerpf(68.0, 82.0, sp_p)
		else:
			if t < 207.80:
				var p := clampf((t - 204.08) / (207.80 - 204.08), 0.0, 1.0)
				cam_pos = Vector3(-0.38, 1.10, -2.80 + 0.16 * sin(p * PI))
				cam_target = Vector3(0.24, 1.08, -0.05)
				fov = 45.0
				if t >= 204.486 and t < 204.88:
					var dt_sh := t - 204.486
					var sh := 0.058 * exp(-dt_sh * 9.0)
					cam_pos += Vector3(sin(dt_sh * 78.0), cos(dt_sh * 64.0), 0.0) * sh
			elif t < 209.60:
				var q := smoothstep(207.80, 209.60, t)
				cam_pos = Vector3(-0.38, 1.10, -2.80).lerp(Vector3(0.0, 1.44, -5.15), q)
				cam_target = Vector3(0.24, 1.08, -0.05).lerp(Vector3(0.0, 1.10, 4.0), q)
				fov = lerpf(45.0, 56.0, q)
			elif t < 211.00:
				var q2 := smoothstep(209.60, 211.00, t)
				cam_pos = Vector3(0.0, 1.44, -5.15).lerp(Vector3(0.0, 1.24, 1.2), q2)
				cam_target = Vector3(0.0, 1.10, 4.0).lerp(Vector3(0.0, 1.30, 11.0), q2)
				fov = lerpf(56.0, 66.0, q2)
			else:
				var cz: float = _climax_overlay.get_road_cam_z(t)
				var sp_p := smoothstep(211.00, 223.8, t)
				cam_pos = Vector3(0.0, 1.24 + 0.04 * sin(t * 2.8) * smoothstep(211.00, 212.20, t), cz)
				cam_target = Vector3(0.0, 1.30, cz + 10.0)
				fov = lerpf(66.0, 82.0, sp_p)
		dof_dist = clampf(cam_pos.distance_to(cam_target), 0.5, 8.0)
		dof_blur = 0.045 * (1.0 - smoothstep(90.50, 92.15, t)) if t < 150.0 else 0.045 * (1.0 - smoothstep(207.80, 208.45, t))
	else:
		if t < 14.09:
			var p := smoothstep(0.0, 14.09, t)
			cam_pos = Vector3(-0.26, 1.24, -0.92).lerp(Vector3(0.0, 1.09, -0.49), p)
			cam_target = Vector3(0.0, 1.07, 0.183).lerp(Vector3(-0.02, 1.06, 0.183), p)
			fov = lerpf(58.0, 44.5, smoothstep(8.5, 14.09, t))
		elif t < 33.61:
			var pull := smoothstep(14.09, 17.5, t)
			var push := smoothstep(27.57, 30.8, t)
			var breath := 0.008 * sin((t - 14.09) * 0.65) * sin(smoothstep(14.09, 16.5, t) * PI * 0.5) * (1.0 - smoothstep(32.4, 33.61, t))
			cam_pos = Vector3(breath, 1.09, lerpf(lerpf(-0.49, -0.52, pull), -0.49, push))
			cam_target = Vector3(lerpf(-0.02, -0.03, pull * (1.0 - push)), 1.06, 0.183)
			fov = lerpf(44.5, 42.0, push)
		elif t < 36.40:
			var net_p := smoothstep(33.61, 34.42, t) - smoothstep(35.60, 36.40, t)
			cam_pos = Vector3(0.0, 1.09, -0.49).lerp(Vector3(0.0, 1.27, -0.35), net_p)
			var fwd0 := (Vector3(0.0, 1.06, 0.183) - Vector3(0.0, 1.09, -0.49)).normalized()
			var pitch_y := lerpf(fwd0.y, 0.11, net_p)
			var horiz := sqrt(maxf(0.01, 1.0 - pitch_y * pitch_y))
			var az := PI * net_p
			var dir := Vector3(sin(az) * horiz, pitch_y, cos(az) * horiz)
			cam_target = cam_pos + dir * 1.8
			cam_roll = -0.045 * sin(net_p * PI)
			fov = lerpf(42.0, 48.0, net_p)
		elif t < 41.20:
			# Verse 1 ("可我还是没赢成"): hold Monitor 20-testpoint Unaccepted briefly (36.40..38.05) -> drop gaze to dark desk in quiet defeat (38.05..39.75) -> pan to Draft_Paper
			if t < 38.05:
				cam_pos = Vector3(0.0, 1.09, -0.49)
				cam_target = Vector3(0.0, 1.06, 0.183)
				fov = 42.0
			elif t < 38.80:
				var gp := smoothstep(38.05, 38.80, t)
				cam_pos = Vector3(0.0, 1.09, -0.49).lerp(Vector3(-0.02, 1.11, -0.50), gp)
				cam_target = Vector3(0.0, 1.06, 0.183).lerp(Vector3(0.02, 0.78, -0.04), gp)
				fov = lerpf(42.0, 44.5, gp)
			elif t < 39.80:
				cam_pos = Vector3(-0.02, 1.11 + sin(t * 0.75) * 0.002, -0.50)
				cam_target = Vector3(0.02, 0.78, -0.04)
				fov = 44.5
			else:
				var p := smoothstep(39.80, 41.20, t)
				cam_pos = Vector3(-0.02, 1.11, -0.50).lerp(Vector3(-0.44, 1.07, -0.44), p)
				cam_target = Vector3(0.02, 0.78, -0.04).lerp(Vector3(-0.62, 0.75, -0.20), p)
				fov = lerpf(44.5, 45.0, p)
		elif t < 44.15:
			var sp := smoothstep(41.20, 44.15, t)
			cam_pos = Vector3(-0.44, 1.07, -0.44).lerp(Vector3(-0.50, 0.99, -0.39), sp)
			cam_target = Vector3(-0.62, 0.75, -0.20).lerp(Vector3(-0.58, 0.74, -0.17), sp)
			fov = lerpf(45.0, 40.5, sp)
		elif t < 52.19:
			var rise := smoothstep(44.15, 45.10, t)
			var vib_amp := (0.005 * smoothstep(44.8, 45.3, t)) if t < 47.59 else 0.0015
			var vib := vib_amp * sin(t * 34.0)
			cam_pos = Vector3(-0.50, 0.99, -0.39).lerp(Vector3(0.0, 1.06, -0.44), rise) + Vector3(vib, 0.0, 0.0)
			cam_target = Vector3(-0.58, 0.74, -0.17).lerp(Vector3(0.0, 0.98, 0.12), rise)
			fov = lerpf(40.5, 47.5, rise)
		elif t < 56.25:
			var push := smoothstep(52.19, 55.8, t)
			var p := smoothstep(52.19, 52.75, t)
			cam_pos = Vector3(0.0, 1.06, -0.44).lerp(Vector3(0.0, 1.07, lerpf(-0.34, -0.26, push)), p) + Vector3(sin(t * 28.0) * 0.004, cos(t * 23.0) * 0.003, 0.0)
			cam_target = Vector3(0.0, 0.98, 0.12).lerp(Vector3(0.0, 1.07, 0.183), p)
			fov = lerpf(47.5, 40.0, p)
			if t >= 53.55 and t < 54.05:
				var dt_sh := t - 53.55
				var env_sh := exp(-dt_sh * 11.5)
				cam_pos += Vector3(sin(dt_sh * 92.0) * 0.016, cos(dt_sh * 78.0) * 0.011, 0.0) * env_sh
				fov -= 2.8 * sin(minf(dt_sh / 0.14, 1.0) * PI) * env_sh
		elif t < 70.18:
			cam_pos = Vector3(0.0, 1.09, -0.52)
			cam_target = Vector3(0.0, 1.07, 0.183)
			fov = 46.0
		elif t < 84.09:
			cam_pos = Vector3(0.0, 1.07, -0.34)
			cam_target = Vector3(0.0, 1.07, 0.183)
			fov = 40.0
		elif t < 133.59:
			if t < 115.05:
				# Ghost-free Chorus 1 Accepted hold on Monitor_Screen (~98% full-frame lock)
				cam_pos = Vector3(0.0, 1.07, -0.330)
				cam_target = Vector3(0.0, 1.07, 0.183)
				fov = 38.0
			elif t < 119.60:
				# Match-Cut: Pull backward cleanly from fullscreen Accepted on Monitor_Screen to dark midnight desk
				var pull := smoothstep(115.05, 119.60, t)
				cam_pos = Vector3(0.0, 1.07, -0.330).lerp(Vector3(0.0, 1.13, -0.58), pull)
				cam_target = Vector3(0.0, 1.07, 0.183).lerp(Vector3(0.0, 1.04, 0.183), pull)
				fov = lerpf(38.0, 48.0, pull)
			elif t < 120.41:
				# Keep Accepted centered nicely inside shrinking #00A 35mm film gate on left half of frame
				var gate_s := smoothstep(119.60, 120.41, t)
				cam_pos = Vector3(0.0, 1.13, -0.58).lerp(Vector3(-0.04, 1.13, -0.78), gate_s)
				cam_target = Vector3(0.0, 1.04, 0.183).lerp(Vector3(-0.27, 1.04, 0.183), gate_s)
				fov = lerpf(48.0, 46.0, gate_s)
			elif t < 122.10:
				var set_p := smoothstep(120.41, 122.10, t)
				cam_pos = Vector3(-0.04, 1.13, -0.78).lerp(Vector3(0.0, 1.12, -0.50), set_p)
				cam_target = Vector3(-0.27, 1.04, 0.183).lerp(Vector3(0.0, 1.07, 0.183), set_p)
				fov = lerpf(46.0, 44.0, set_p)
			else:
				cam_pos = Vector3(0.0, 1.12, -0.50)
				cam_target = Vector3(0.0, 1.07, 0.183)
				fov = 44.0
		elif t < 147.32:
			# Continuous Verse 2 Turn to Blackboard (133.59..138.80) -> Swing & Tilt onto Draft_Paper (138.80..141.05) -> 4 Stabs
			var paper_base := Vector3(-0.42, 1.07, -0.46)
			var paper_end := Vector3(-0.46, 1.05, -0.46)
			var paper_tgt := PAPER_107_WORLD + Vector3(0.03, 0.02, 0.02)
			if t < 138.80:
				var look_bb := smoothstep(133.59, 134.45, t)
				cam_pos = Vector3(0.0, 1.12, -0.50).lerp(Vector3(0.0, 1.30, -0.34), look_bb)
				var fwd0 := (Vector3(0.0, 1.07, 0.183) - Vector3(0.0, 1.12, -0.50)).normalized()
				var pitch_y := lerpf(fwd0.y, 0.10, look_bb)
				var horiz := sqrt(maxf(0.01, 1.0 - pitch_y * pitch_y))
				var az := PI * look_bb
				cam_target = cam_pos + Vector3(sin(az) * horiz, pitch_y, cos(az) * horiz) * 1.85
				cam_roll = -0.045 * sin(look_bb * PI)
				fov = lerpf(44.0, 48.0, look_bb)
			else:
				var swing_down := smoothstep(138.80, 141.05, t)
				var drift := smoothstep(141.05, 147.32, t)
				cam_pos = Vector3(0.0, 1.30, -0.34).lerp(paper_base, swing_down).lerp(paper_end, drift)
				var bb_dir := Vector3(0.0, 0.10, sqrt(1.0 - 0.01) * -1.0)
				var az := lerpf(PI, TAU, swing_down)
				var paper_dir := (paper_tgt - paper_base).normalized()
				var p_y := lerpf(bb_dir.y, paper_dir.y, swing_down)
				var h_mag := sqrt(maxf(0.01, 1.0 - p_y * p_y))
				var sweep_dir := Vector3(sin(az) * h_mag, p_y, cos(az) * h_mag).lerp(paper_dir, pow(swing_down, 2.0))
				cam_target = paper_tgt if swing_down >= 0.999 else (cam_pos + sweep_dir.normalized() * lerpf(1.85, cam_pos.distance_to(paper_tgt), swing_down))
				cam_roll = -0.050 * sin(swing_down * PI)
				fov = lerpf(48.0, 45.0, swing_down)
				for st in [141.25, 142.35, 143.45, 144.65]:
					if absf(t - float(st)) < 0.12:
						cam_pos.y -= 0.014 * (1.0 - absf(t - float(st)) / 0.12)
		elif t < 153.84:
			if t < 148.3:
				var dp := smoothstep(147.32, 148.30, t)
				cam_pos = Vector3(-0.46, 1.05, -0.46).lerp(PAPER_107_WORLD + Vector3(0.0, 0.05, -0.02), dp)
				cam_target = (PAPER_107_WORLD + Vector3(0.03, 0.02, 0.02)).lerp(PAPER_107_WORLD, dp)
				fov = lerpf(45.0, 26.0, dp)
			elif t < 151.2:
				cam_pos = Vector3(0.02, 1.10, -0.48)
				cam_target = Vector3(0.0, 1.07, 0.183)
				fov = 44.0
			else:
				var bp := smoothstep(151.2, 153.4, t)
				cam_pos = Vector3(0.02, 1.10, -0.48).lerp(Vector3(0.36, 0.96, -0.44), bp)
				cam_target = Vector3(0.0, 1.07, 0.183).lerp(Vector3(0.50, 0.77, -0.18), bp)
				fov = lerpf(44.0, 38.0, bp)
		elif t < 160.82:
			var p := clampf((t - 153.84) / 6.5, 0.0, 1.0)
			cam_pos = Vector3(-0.42, 1.04, -0.44)
			cam_target = PAPER_107_WORLD.lerp(Vector3(-0.32, 0.88, 0.05), p)
			fov = 44.0
		elif t < 176.25:
			var pull_up := smoothstep(168.0, 175.8, t)
			cam_pos = Vector3(0.0, 1.08, -0.46).lerp(Vector3(-0.22, 1.24, -0.58), pull_up)
			cam_target = Vector3(0.0, 1.04, 0.16).lerp(Vector3(-0.85, 1.48, 0.85), pull_up)
			fov = lerpf(45.0, 56.0, pull_up)
		elif t < 182.38:
			cam_pos = Vector3(0.0, 1.10, -0.46)
			cam_target = Vector3(0.0, 1.07, 0.183)
			fov = 42.0
		elif t < 190.19:
			var p := clampf((t - 182.38) / (190.19 - 182.38), 0.0, 1.0)
			cam_pos = Vector3(0.0, 1.15, -0.45)
			cam_target = Vector3(sin(t * 0.25) * 0.16, lerpf(1.48, 2.15, p), 2.15)
			fov = 58.0
		elif t < 204.08:
			cam_pos = Vector3(0.0, 1.07, -0.34)
			cam_target = Vector3(0.0, 1.07, 0.183)
			fov = 40.0
		else:
			if t < 234.39:
				var po := smoothstep(231.50, 234.39, t)
				cam_pos = Vector3(0.0, 1.08, -0.34).lerp(Vector3(0.0, 1.10, -0.44), po)
				cam_target = Vector3(0.0, 1.07, 0.183)
				fov = lerpf(38.0, 41.0, po)
			else:
				var p := clampf((t - 234.39) / 10.5, 0.0, 1.0)
				cam_pos = Vector3(0.0, 1.10, lerpf(-0.44, -0.54, p))
				cam_target = Vector3(0.0, 1.07, 0.183)
				fov = lerpf(41.0, 48.0, p)

		var in_river_cam := (t >= 182.38 and t < 190.19)
		if in_river_cam:
			dof_dist = 3.4
			dof_blur = 0.014
		else:
			dof_dist = clampf(cam_pos.distance_to(cam_target), 0.3, 6.0)
			dof_blur = 0.085

	var in_road_cam := in_climax and ((t >= 92.20 and t < 111.68) or (t >= 208.50 and t < 226.0))
	var in_acc_lock := (not in_climax) and (t >= 111.68 and t < 115.05)
	var disable_near_dof := ((not in_climax) and (t >= 182.38 and t < 190.19)) or in_road_cam or in_acc_lock
	_cam_attrs.dof_blur_near_enabled = not disable_near_dof
	_cam_attrs.dof_blur_far_enabled = not (in_road_cam or in_acc_lock)
	if in_road_cam or in_acc_lock:
		dof_blur = 0.0
	_cam.position = cam_pos
	var look_v := cam_target - cam_pos
	if look_v.length_squared() < 0.0001:
		look_v = Vector3(0.0, 0.0, 1.0)
	_cam.basis = Basis.looking_at(look_v.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, cam_roll)
	_cam.fov = fov
	_cam_attrs.dof_blur_far_distance = dof_dist + (2.4 if disable_near_dof else 0.55)
	_cam_attrs.dof_blur_near_distance = maxf(0.18, dof_dist - 0.35)
	_cam_attrs.dof_blur_amount = dof_blur

