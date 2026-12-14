class_name WorldSky
extends Node3D
## Ciclo dia/noite, sol/lua, estrelas e nuvens de blocos, clima (limpo/nublado/chuva).

var env: Environment
var sun: DirectionalLight3D
var smat: ProceduralSkyMaterial
var tod := 9.0
var weather := 0
var follow: Node3D
var _wx := 0.0
var _clouds: Array = []
var _stars: MultiMeshInstance3D
var _star_mat: StandardMaterial3D
var rain: CPUParticles3D
var _cloud_t := 0.0
var _apply_t := 0.0

func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	smat = ProceduralSkyMaterial.new()
	smat.sun_angle_max = 25.0
	smat.sky_curve = 0.18
	var sk := Sky.new()
	sk.sky_material = smat
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_density = 0.02
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.08
	# v1.6: modos Médio/Alto mais bonitos (brilho suave, cores mais ricas, sombras macias)
	var q := str(GameSession.settings.quality)
	if q == "alto" or q == "medio":
		env.glow_enabled = true
		env.glow_intensity = 0.5 if q == "alto" else 0.3
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 1.0
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.adjustment_saturation = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = bool(GameSession.settings.shadows)
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.08
	if q == "alto":
		sun.shadow_blur = 1.6
		sun.directional_shadow_max_distance = 140.0
	add_child(sun)
	_build_clouds()
	_build_stars()
	_build_rain()
	_apply()

func _build_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for k in 2:
		var mesh := VoxelModel.single_mesh("cloud%d" % k)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var n := 6
		mm.instance_count = n
		var pos := PackedVector3Array()
		for i in n:
			pos.append(Vector3(rng.randf_range(-420, 420), rng.randf_range(95, 135), rng.randf_range(-420, 420)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_clouds.append([mm, pos, rng.randf_range(1.3, 2.4)])

func _build_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(2.2, 2.2, 2.2)
	mm.mesh = bm
	mm.instance_count = 220
	for i in 220:
		var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.08, 1), rng.randf_range(-1, 1)).normalized() * 900.0
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.6, 1.5)), v))
	_star_mat = StandardMaterial3D.new()
	_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_mat.albedo_color = Color(1, 1, 0.92, 0.0)
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	_stars.material_override = _star_mat
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.extra_cull_margin = 4000.0
	add_child(_stars)

func _build_rain() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 360
	rain.lifetime = 0.8
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(18, 0.3, 18)
	rain.direction = Vector3(0.12, -1, 0)
	rain.spread = 3.0
	rain.initial_velocity_min = 24.0
	rain.initial_velocity_max = 28.0
	rain.gravity = Vector3(0, -9.8, 0)
	rain.local_coords = false
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.7, 0.035)
	rain.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.82, 1.0, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain.material_override = m
	rain.emitting = false
	add_child(rain)

func set_time(t: float) -> void:
	tod = fposmod(t, 24.0)
	_apply()

func set_weather(w: int) -> void:
	weather = w

func is_night() -> bool:
	return tod < 5.5 or tod > 19.0

func _apply() -> void:
	var phase := fposmod(tod - 6.0, 24.0)
	var e := sin(phase / 12.0 * PI)
	var day := smoothstep(-0.1, 0.3, e) if phase < 12.0 else 0.0
	var dusk := (1.0 - smoothstep(0.0, 0.42, absf(e))) if phase < 12.0 or tod > 17.0 or tod < 7.0 else 0.0
	var gray := _wx * 0.65
	var top := Color(0.015, 0.025, 0.09).lerp(Color(0.2, 0.46, 0.88), day).lerp(Color(0.5, 0.55, 0.62) * (0.35 + 0.65 * day), gray)
	var hor := Color(0.04, 0.06, 0.15).lerp(Color(0.68, 0.82, 0.96), day).lerp(Color(1.0, 0.5, 0.25), dusk * 0.75 * (1.0 - gray)).lerp(Color(0.6, 0.63, 0.68) * (0.3 + 0.7 * day), gray)
	smat.sky_top_color = top
	smat.sky_horizon_color = hor
	smat.ground_horizon_color = hor
	smat.ground_bottom_color = hor * 0.5
	var a := (phase if phase < 12.0 else phase - 12.0) / 12.0 * PI
	sun.rotation = Vector3(-a, deg_to_rad(-35.0), 0.0)
	sun.light_color = Color(0.5, 0.62, 1.0).lerp(Color(1.0, 0.95, 0.85), day).lerp(Color(1.0, 0.65, 0.4), dusk * 0.7 * day)
	sun.light_energy = lerpf(0.45, 1.05, day) * (1.0 - 0.55 * _wx)
	env.ambient_light_color = Color(0.2, 0.26, 0.44).lerp(Color(0.6, 0.64, 0.72), day)
	env.ambient_light_energy = lerpf(0.75, 0.72, day)
	env.fog_light_color = hor.lerp(Color(0.34, 0.45, 0.58) * (0.25 + 0.75 * day), 0.65)   # neblina azulada, não branca
	env.fog_density = (0.65 + 3.0 * _wx) / maxf(float(GameSession.settings.view_dist), 60.0)
	if _star_mat != null:
		_star_mat.albedo_color.a = clampf(1.0 - day * 1.6, 0.0, 1.0) * (1.0 - _wx)

func _process(dt: float) -> void:
	var target := 0.0 if weather == 0 else (0.5 if weather == 1 else 1.0)
	_wx = move_toward(_wx, target, dt * 0.08)
	_cloud_t += dt
	_apply_t -= dt
	if _apply_t <= 0.0:   # céu/luz 4x por segundo (mexer no céu todo quadro custa caro no celular)
		_apply_t = 0.25
		_apply()
	for c in _clouds:
		var mm: MultiMesh = c[0]
		var pos: PackedVector3Array = c[1]
		var sc: float = c[2]
		for i in pos.size():
			pos[i].x += dt * 3.5
			if pos[i].x > 460.0:
				pos[i].x = -460.0
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc * (1.0 + _wx * 0.3)), pos[i] + (follow.global_position * Vector3(1, 0, 1) if follow != null else Vector3.ZERO)))
		c[1] = pos
	if follow != null:
		_stars.global_position = follow.global_position
		rain.global_position = follow.global_position + Vector3(0, 16, 0)
	rain.emitting = _wx > 0.75 and bool(GameSession.settings.particles)
