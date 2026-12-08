extends SceneTree
## Foto das selas encaixadas em vários dinos. Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shot_saddles.gd -- /tmp/selas.png rex triceratops ...
var frames := 0
var vp: SubViewport
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := Array(a).slice(1)
	vp = SubViewport.new(); vp.size = Vector2i(1500, 500); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 35, 0); vp.add_child(sun)
	var x := 0.0
	var lens := {"rex": 12.0, "triceratops": 8.0, "stegosaurus": 8.0, "brontosaurus": 20.0, "megatherium": 5.0, "mammoth": 7.0, "paraceratherium": 9.0, "direwolf": 2.8, "smilodon": 2.8, "raptor": 3.0, "iguanodon": 9.0, "ankylosaurus": 6.0}
	for id in ids:
		var L: float = lens.get(id, 8.0)
		var m: Node3D = GlbModel.build(str(id), L, false)
		if m == null:
			continue
		m.position = Vector3(x, 0, 0)
		m.rotation.y = deg_to_rad(-90)   # de lado para a câmera
		vp.add_child(m)
		var fit := GlbModel.saddle_fit(m, str(id), ["rex", "raptor"].has(str(id)))
		if not fit.is_empty():
			m.add_child(GlbModel.make_saddle(fit))
		x += L * 0.75 + 2.0
	var cam := Camera3D.new(); cam.fov = 34; vp.add_child(cam)
	cam.look_at_from_position(Vector3(x * 0.5, 4.5, 26.0 + x * 0.35), Vector3(x * 0.5, 2.0, 0), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 14:
		vp.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()
	return false
