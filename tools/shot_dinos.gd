extends SceneTree
## Tira foto de espécies já geradas (.vsm). Uso: xvfb-run godot --rendering-driver opengl3 --script res://tools/shot_dinos.gd -- /tmp/saida.png rex raptor ...
var frames := 0
var vp: SubViewport
var out := "/tmp/dinos.png"
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var names := Array(args).slice(1)
	vp = SubViewport.new(); vp.size = Vector2i(1400, 520); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.6, 0.72, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.65, 0.65, 0.7)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 35, 0); vp.add_child(sun)
	var x := 0.0
	for n in names:
		var v: Node3D = VoxelModel.instantiate_skinned(str(n), false, "", 0.0, Color.WHITE)
		v.position = Vector3(x, 0, 0); v.rotation.y = -1.0
		vp.add_child(v)
		x += 7.0
	var cam := Camera3D.new(); cam.fov = 40; vp.add_child(cam)
	cam.look_at_from_position(Vector3(x * 0.5 - 3.5, 5.0, 17.0 + x * 0.45), Vector3(x * 0.5 - 3.5, 1.8, 0), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 20:
		vp.get_texture().get_image().save_png(out); quit()
	return false
