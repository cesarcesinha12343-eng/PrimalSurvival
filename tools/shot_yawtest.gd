extends SceneTree
## Testa girar +90 e -90 graus para achar o lado certo de modelos que olham de lado. Cabeça deve ficar à ESQUERDA.
var frames := 0
var vp: SubViewport
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := Array(a).slice(1)
	vp = SubViewport.new(); vp.size = Vector2i(1600, 760); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 60, 0); vp.add_child(sun)
	var data: Node = root.get_node("Data")
	var z := 0.0
	for id in ids:
		var d: Dictionary = data.species[id]
		var L: float = float(d.length)
		for k in 2:
			var m: Node3D = GlbModel.build(str(id), L, false)
			var holder := Node3D.new()
			holder.add_child(m)
			holder.rotation.y = deg_to_rad(90.0 if k == 0 else -90.0)
			holder.position = Vector3(0, 0 if k == 0 else 9.0, z - L * 0.5)
			vp.add_child(holder)
		z -= L + 2.0
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 14.0 + 0.0; vp.add_child(cam)
	cam.look_at_from_position(Vector3(40.0, 4.5, z * 0.5), Vector3(0, 4.5, z * 0.5), Vector3.UP)
	cam.size = maxf(absf(z) * 0.5, 16.0)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 14:
		vp.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()
	return false
