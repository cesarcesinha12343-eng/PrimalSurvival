extends SceneTree
## Confere para onde cada modelo .glb OLHA no jogo (frente = +Z). Câmera em +X: a cabeça deve ficar à ESQUERDA da foto.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shot_orient.gd -- /tmp/x.png id1 id2 ...
var frames := 0
var vp: SubViewport
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := Array(a).slice(1)
	vp = SubViewport.new(); vp.size = Vector2i(1600, 420); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 60, 0); vp.add_child(sun)
	var z := 0.0
	var data: Node = root.get_node("Data")
	for id in ids:
		var d: Dictionary = data.species[id]
		var L: float = float(d.length)
		var m: Node3D = GlbModel.build(str(id), L, false)
		if m == null:
			continue
		GlbModel.configure(m, d)
		m.position = Vector3(0, 0, z - L * 0.5)
		vp.add_child(m)
		z -= L + 1.5
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = absf(z) * 0.3 + 2.0; vp.add_child(cam)
	cam.look_at_from_position(Vector3(40.0, 4.0, z * 0.5), Vector3(0, 2.0, z * 0.5), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 14:
		vp.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()
	return false
