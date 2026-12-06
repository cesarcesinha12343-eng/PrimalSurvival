extends SceneTree
var frames := 0
var vp: SubViewport
var an: Array = []
func _initialize() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(1000, 500); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.55, 0.7, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.75)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); vp.add_child(sun)
	var ids := ["pteranodon", "quetzal", "argentavis", "tapejara", "dimorphodon"]
	for i in ids.size():
		var f: Node3D = SmoothFlyer.build(ids[i], false)
		f.position = Vector3(i * 4.2 - 8.4, 0, 0); f.rotation.y = 1.2
		vp.add_child(f)
		var a := VoxelAnimator.new(); a.setup(f, "ptera", 2.0, 6.0); an.append(a)
	var cam := Camera3D.new(); cam.fov = 40
	vp.add_child(cam); cam.look_at_from_position(Vector3(0, 5, 17), Vector3(0, 1.4, 0), Vector3.UP)
func _process(d: float) -> bool:
	frames += 1
	for a in an: a.update(0.1, "idle", 0.0)
	if frames == 30:
		vp.get_texture().get_image().save_png("/tmp/fold.png"); quit()
	return false
