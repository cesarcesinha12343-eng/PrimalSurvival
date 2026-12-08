extends Node
## Foto de árvores, pedra e arbusto com as texturas. xvfb-run godot --rendering-driver opengl3 res://tools/shot_props.tscn -- /tmp/saida.png [qualidade]
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	GameSession.settings.quality = args[1] if args.size() > 1 else "alto"
	var vp := get_viewport()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.78, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.8)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	add_child(sun)
	var x := -9.0
	for n in ["tree_a0", "tree_a2", "tree_c0", "tree_s0", "rock0", "rock1", "bush0"]:
		var m := SmoothProps.mesh(n)
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = Vector3(x, 0, 0)
		add_child(mi)
		x += 3.6
	var cam := Camera3D.new()
	cam.position = Vector3(0, 3.5, 14)
	cam.rotation = Vector3(-0.12, 0, 0)
	cam.fov = 60
	add_child(cam)
	for i in 20:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(args[0])
	get_tree().quit()
