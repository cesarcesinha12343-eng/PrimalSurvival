extends SceneTree
var frames := 0
var vp: SubViewport
func _initialize() -> void:
	var w := Window.new()
	root.add_child(w)
	vp = SubViewport.new()
	vp.size = Vector2i(1200, 700)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.7, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.75)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); vp.add_child(sun)
	var ids := ["pteranodon", "quetzal", "argentavis", "tapejara", "dimorphodon"]
	var xs := [-16.0, -5.0, 9.0, 19.0, 24.0]
	for i in ids.size():
		var f: Node3D = SmoothFlyer.build(ids[i], false)
		f.position = Vector3(xs[i], 0, 0)
		vp.add_child(f)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.look_at_from_position(Vector3(4.0, 40.0, 3.0), Vector3(4.0, 0.0, 0.0), Vector3(0, 0, -1))
	vp.add_child(cam)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 12:
		var img := vp.get_texture().get_image()
		img.save_png("/tmp/flyers_top2.png")
		print("saved ", img.get_size())
		quit()
	return false
