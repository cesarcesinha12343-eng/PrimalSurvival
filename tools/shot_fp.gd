extends SceneTree
## Foto das mãos em 1ª pessoa. xvfb-run godot --rendering-driver opengl3 --script res://tools/shot_fp.gd -- /tmp/saida.png
var frames := 0
var vp: SubViewport
var out := "/tmp/fp.png"
var rig: Node3D
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	vp = SubViewport.new(); vp.size = Vector2i(1280, 720); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.85, 0.85, 0.88)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 20, 0); vp.add_child(sun)
	var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.03; vp.add_child(cam)
	var fp := Node3D.new(); fp.position = Vector3(0.0, -0.06, -0.02)
	cam.add_child(fp)
	rig = GlbHuman.build_fp(0)
	rig.rotation.y = PI
	rig.position = Vector3(0.0, -1.5955, -0.0654)
	fp.add_child(rig)
	var item := VoxelModel.instantiate("tool_axe", false)
	GlbHuman.hold_fp(rig, item, "tool_axe")
func _process(_d: float) -> bool:
	frames += 1
	var piv: Dictionary = rig.get_meta("pivots")
	(piv["armR"] as Node3D).rotation = Vector3(0.3, -0.08, 0)
	(piv["foreR"] as Node3D).rotation = Vector3(-0.55, 0, 0)
	(piv["armL"] as Node3D).rotation = Vector3(0.3, 0.08, 0)
	(piv["foreL"] as Node3D).rotation = Vector3(-0.3, 0, 0)
	for sd in ["L", "R"]:
		var g := 1.0 if sd == "R" else 0.2
		for i in 4:
			(piv["fing%s%d" % [sd, i]] as Node3D).rotation.x = g * 1.2
			(piv["fing%s%db" % [sd, i]] as Node3D).rotation.x = g * 1.1
		(piv["thumb" + sd] as Node3D).rotation = Vector3(g * 0.55, g * 0.7, 0)
		(piv["thumb" + sd + "b"] as Node3D).rotation.x = g * 0.7
	if frames == 40:
		vp.get_texture().get_image().save_png(out); quit()
	return false
