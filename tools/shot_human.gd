extends SceneTree
## Foto dos personagens humanos (GlbHuman) parados e andando. Uso:
## xvfb-run godot --rendering-driver opengl3 --script res://tools/shot_human.gd -- /tmp/saida.png [angulo_graus]
var frames := 0
var vp: SubViewport
var out := "/tmp/human.png"
var anims: Array = []
var RUN := 4.0
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var ang := deg_to_rad(float(args[1])) if args.size() > 1 else 0.0
	if args.size() > 2:
		RUN = float(args[2])
	vp = SubViewport.new(); vp.size = Vector2i(1800, 560); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.82)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); vp.add_child(sun)
	var x := 0.0
	for v in 8:
		var h: Node3D = GlbHuman.build(v, false)
		if h == null:
			print("SEM HUMANO ", v)
			continue
		h.position = Vector3(x, 0, 0)
		h.rotation.y = ang
		vp.add_child(h)
		var a := HumanAnimator.new()
		a.setup(h)
		anims.append([a, v >= 4])
		x += 1.4
	var cam := Camera3D.new(); cam.fov = 35; vp.add_child(cam)
	cam.look_at_from_position(Vector3(x * 0.5 - 0.7, 1.15, 7.5), Vector3(x * 0.5 - 0.7, 0.9, 0), Vector3.UP)
func _process(d: float) -> bool:
	frames += 1
	for e in anims:
		(e[0] as HumanAnimator).update(0.016, {"speed": (RUN if e[1] else 0.0)})
	if frames == 40:
		vp.get_texture().get_image().save_png(out); quit()
	return false
