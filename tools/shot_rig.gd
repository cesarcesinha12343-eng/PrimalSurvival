extends SceneTree
## Testa o esqueleto: foto em repouso e com pose (cabeça, cauda, pernas giradas). Uso:
## xvfb-run godot --rendering-driver opengl3 --script res://tools/shot_rig.gd -- /tmp/saida.png rex triceratops ...
var frames := 0
var vp: SubViewport
var out := "/tmp/rig.png"
var models: Array = []
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var names := Array(args).slice(1)
	vp = SubViewport.new(); vp.size = Vector2i(2400, 560); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.75, 0.78)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 60, 0); vp.add_child(sun)
	var z := 0.0
	for n in names:
		if str(n) == "POSEONLY":
			continue
		for pose in ([true] if "POSEONLY" in names else [false, true]):
			var m: Node3D = GlbModel.build(str(n), 9.0, false)
			if m == null or not m.has_meta("skeleton"):
				print("SEM RIG: ", n)
				continue
			m.position = Vector3(0, 0, z)
			vp.add_child(m)
			models.append([m, pose])
			z -= 11.0
	var cam := Camera3D.new(); cam.fov = 40; vp.add_child(cam)
	var mid := z * 0.5 + 5.5
	cam.look_at_from_position(Vector3(abs(z) * 0.55 + 12.0, 3.5, mid), Vector3(0, 2.0, mid), Vector3.UP)
func _pose(m: Node3D) -> void:
	var sk: Skeleton3D = m.get_meta("skeleton")
	var bi: Dictionary = m.get_meta("bone_index")
	var rotate := func(b: String, axis: Vector3, ang: float) -> void:
		if bi.has(b):
			sk.set_bone_pose_rotation(int(bi[b]), Quaternion(axis, ang))
	rotate.call("head", Vector3.RIGHT, 0.5)
	rotate.call("neck1", Vector3.UP, 0.4)
	rotate.call("tail2", Vector3.UP, 0.6)
	rotate.call("tail4", Vector3.UP, 0.6)
	rotate.call("thigh_L", Vector3.RIGHT, 0.8)
	rotate.call("shin_L", Vector3.RIGHT, -0.8)
	rotate.call("upperarm_R", Vector3.RIGHT, -0.7)
	rotate.call("arm_R", Vector3.RIGHT, -0.9)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 3:
		for e in models:
			if e[1]:
				_pose(e[0])
	if frames == 30:
		vp.get_texture().get_image().save_png(out); quit()
	return false
