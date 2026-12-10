extends Node
## Folha de contato: TODOS os dinos com .glb parados, de lado. A frente (cabeça) tem que ficar à DIREITA.
## xvfb-run godot --rendering-driver opengl3 res://tools/shot_all.tscn -- /tmp/folha.png [pose: idle|run]
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pose := "idle" if args.size() < 2 else args[1]
	var svp := SubViewport.new()
	svp.size = Vector2i(2400, 1500)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_2X
	add_child(svp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.82)
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 70, 0)
	svp.add_child(sun)
	var ids := []
	for id in Data.species:
		if GlbModel.resolve(id) == id and GlbModel.has(id):
			ids.append(id)
	ids.sort()
	var cols := 10
	var models := []
	for i in ids.size():
		var id: String = ids[i]
		var m: Node3D = GlbModel.build(id, 4.0, false)
		if m == null:
			continue
		GlbModel.configure(m, Data.species[id])
		m.position = Vector3(0, -(i / cols) * 3.6, (i % cols) * 6.0)
		svp.add_child(m)
		models.append(m)
		var lb := Label3D.new()
		lb.text = id
		lb.pixel_size = 0.012
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = m.position + Vector3(0, -1.2, 0)
		lb.no_depth_test = true
		svp.add_child(lb)
	var rows := (ids.size() + cols - 1) / cols
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.6 * rows + 1.0
	svp.add_child(cam)
	cam.look_at_from_position(Vector3(-40, -(rows - 1) * 1.8 + 0.8, (cols - 1) * 3.0), Vector3(0, -(rows - 1) * 1.8 + 0.8, (cols - 1) * 3.0), Vector3.UP)
	for f in 30:
		for m in models:
			GlbModel.animate(m, pose, 6.0 if pose == "run" else 0.0, 1.0 + f * 0.03, f * 0.4 if pose == "run" else 0.0)
		await get_tree().process_frame
	svp.get_texture().get_image().save_png(args[0])
	print("FOLHA ", ids.size())
	get_tree().quit()
