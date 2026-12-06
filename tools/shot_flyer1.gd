extends SceneTree
## foto de UM voador para comparar com a foto do ARK. Uso: -- /tmp/x.png especie yaw_graus pitch_graus
var frames := 0
var vp: SubViewport
var out := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	vp = SubViewport.new(); vp.size = Vector2i(700, 520); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.6, 0.72, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); vp.add_child(sun)
	var f: Node3D = SmoothFlyer.build(a[1], false)
	var yaw := deg_to_rad(float(a[2])); var pit := deg_to_rad(float(a[3]))
	var sz: float = SmoothFlyer.SP[a[1]].span * SmoothFlyer.SP[a[1]].S * 2.0
	f.position = Vector3(0, 1.5, 0); vp.add_child(f)
	var cam := Camera3D.new(); cam.fov = 40; vp.add_child(cam)
	var d := sz * 1.15
	cam.look_at_from_position(Vector3(sin(yaw) * cos(pit) * d, 1.5 + sin(pit) * d, cos(yaw) * cos(pit) * d), Vector3(0, 1.5, 0), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 14:
		vp.get_texture().get_image().save_png(out); quit()
	return false
