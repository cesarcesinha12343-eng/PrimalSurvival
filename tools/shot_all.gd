extends SceneTree
## Folha com TODOS os modelos .glb de lado, já virados como no jogo (a frente, +Z, deve ficar à DIREITA).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shot_all.gd -- /tmp/todos.png [parte] [por_parte]
var frames := 0
var vp: SubViewport
var out := "/tmp/todos.png"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var part := int(a[1]) if a.size() > 1 else 0
	var per := int(a[2]) if a.size() > 2 else 25
	var ids: Array = []
	for f in DirAccess.open("res://assets/modelos").get_files():
		if f.ends_with(".glb"):
			ids.append(f.trim_suffix(".glb"))
	ids.sort()
	ids = ids.slice(part * per, (part + 1) * per)
	var cols := 5
	var rows := int(ceil(float(ids.size()) / cols))
	var cell := 5.0
	vp = SubViewport.new(); vp.size = Vector2i(1800, int(1800.0 * rows / cols * 0.62)); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.82)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 70, 0); vp.add_child(sun)
	for i in ids.size():
		var id: String = ids[i]
		var m: Node3D = GlbModel.build(id, 3.6, false)
		var col := i % cols
		var row := i / cols
		if m != null:
			m.position = Vector3(0, -row * cell * 0.62, col * cell)
			vp.add_child(m)
		var l := Label3D.new(); l.text = id; l.font_size = 64; l.pixel_size = 0.012; l.modulate = Color(0, 0, 0)
		l.rotation_degrees = Vector3(0, -90, 0); l.position = Vector3(-0.5, -row * cell * 0.62 - 0.35, col * cell)
		vp.add_child(l)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cell * 0.62 * rows + 0.6
	vp.add_child(cam)
	var cz := (cols - 1) * cell * 0.5
	var cy := -(rows - 1) * cell * 0.62 * 0.5 + 1.2
	cam.look_at_from_position(Vector3(-40, cy, cz), Vector3(0, cy, cz), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 40:
		vp.get_texture().get_image().save_png(out); quit()
	return false
