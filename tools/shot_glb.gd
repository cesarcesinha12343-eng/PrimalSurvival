extends SceneTree
## Foto de lado dos modelos .glb já ligados (GlbModel): a cabeça deve ficar à DIREITA.
## Uso: xvfb-run godot --rendering-driver opengl3 --script res://tools/shot_glb.gd -- /tmp/saida.png rex raptor ...
var frames := 0
var vp: SubViewport
var out := "/tmp/glb.png"
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var names := Array(args).slice(1)
	vp = SubViewport.new(); vp.size = Vector2i(1500, 420); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.75, 0.78)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 60, 0); vp.add_child(sun)
	var z := 0.0
	for n in names:
		var m: Node3D = GlbModel.build(str(n), 7.0, false)
		if m == null:
			print("SEM MODELO: ", n)
			continue
		m.position = Vector3(0, 0, z)
		vp.add_child(m)
		z -= 8.5
	var cam := Camera3D.new(); cam.fov = 40; vp.add_child(cam)
	var mid := z * 0.5 + 4.0
	cam.look_at_from_position(Vector3(abs(z) * 0.62 + 9.0, 3.0, mid), Vector3(0, 1.8, mid), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 25:
		vp.get_texture().get_image().save_png(out); quit()
	return false
