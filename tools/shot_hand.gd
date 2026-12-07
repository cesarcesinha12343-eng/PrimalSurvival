extends SceneTree
## Testa a ferramenta na mão do personagem novo. xvfb-run godot --rendering-driver opengl3 --script res://tools/shot_hand.gd -- /tmp/saida.png
var frames := 0
var vp: SubViewport
var out := "/tmp/hand.png"
var rigs: Array = []
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	vp = SubViewport.new(); vp.size = Vector2i(1500, 520); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.82)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); vp.add_child(sun)
	var x := 0.0
	var rots := [Vector3(90, 0, 0), Vector3(-90, 0, 0), Vector3(0, 0, 90), Vector3(0, 0, -90), Vector3(180, 0, 0), Vector3(-45, 0, 0)]
	var ti := 0
	for tool in ["tool_axe", "tool_axe", "tool_axe", "tool_axe", "tool_axe", "tool_axe"]:
		var h: Node3D = GlbHuman.build(0, false)
		h.position = Vector3(x, 0, 0)
		h.rotation.y = deg_to_rad(90)   # de lado: olha para +X
		vp.add_child(h)
		GlbHuman.hold(h, VoxelModel.instantiate(tool, false), tool)
		(h.get_meta("hand_r") as Node3D).get_child(0).rotation = Vector3(deg_to_rad(rots[ti].x), deg_to_rad(rots[ti].y), deg_to_rad(rots[ti].z))
		ti += 1
		var a := HumanAnimator.new(); a.setup(h)
		rigs.append(a)
		x += 1.6
	var cam := Camera3D.new(); cam.fov = 35; vp.add_child(cam)
	cam.look_at_from_position(Vector3(x * 0.5 - 0.8, 1.15, 8.0), Vector3(x * 0.5 - 0.8, 0.9, 0), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	for a in rigs:
		(a as HumanAnimator).update(0.016, {"speed": 0.0})
	if frames == 40:
		vp.get_texture().get_image().save_png(out); quit()
	return false
