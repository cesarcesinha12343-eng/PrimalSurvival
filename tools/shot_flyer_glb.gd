extends SceneTree
## Voadores .glb: voando (asas abertas) x pousados (asas dobradas). Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shot_flyer_glb.gd -- /tmp/x.png
var frames := 0
var vp: SubViewport
var items: Array = []
func _initialize() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(1400, 520); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 35, 0); vp.add_child(sun)
	var x := 0.0
	for id in ["pteranodon", "tapejara", "pterodactyl"]:
		for st in ["fly", "idle"]:
			var d: Dictionary = root.get_node("Data").species[id]
			var m: Node3D = GlbModel.build(id, float(d.length), false)
			GlbModel.configure(m, d)
			m.position = Vector3(x, 1.5 if st == "fly" else 0.0, 0)
			m.rotation.y = deg_to_rad(30)
			vp.add_child(m)
			items.append([m, st])
			x += 5.5
	var cam := Camera3D.new(); cam.fov = 38; vp.add_child(cam)
	cam.look_at_from_position(Vector3(x * 0.5 - 2.0, 6.0, 20.0), Vector3(x * 0.5 - 2.0, 1.2, 0), Vector3.UP)
func _process(d: float) -> bool:
	frames += 1
	for it in items:
		GlbModel.animate(it[0], it[1], 6.0 if it[1] == "fly" else 0.0, frames * 0.05, frames * 0.1)
	if frames == 70:
		vp.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()
	return false
