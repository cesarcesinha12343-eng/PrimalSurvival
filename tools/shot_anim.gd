extends SceneTree
## Foto das poses de animação de um modelo .glb (shader de vértices, GlbAnim): parado, andar (3 fases), comer, atacar, dormir.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shot_anim.gd -- /tmp/a.png rex thero 12
var frames := 0
var vp: SubViewport
var out := "/tmp/anim.png"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var id: String = a[1]
	var kind: String = a[2]
	var length := float(a[3])
	var set_name := str(a[4]) if a.size() > 4 else "walk"
	var poses := [["idle", 0.0, 0.0], ["walk", length * 0.5, 0.0], ["walk", length * 0.5, PI * 0.5], ["walk", length * 0.5, PI]]
	if set_name == "look":
		poses = [["idle", 0.0, 0.0, 0.0], ["idle", 0.0, 0.0, 0.7], ["idle", 0.0, 0.0, 1.2], ["idle", 0.0, 0.0, -1.2]]
	if set_name == "act":
		poses = [["eat", 0.0, 0.0], ["attack", 0.0, 0.0], ["sleep", 0.0, 0.0], ["hurt", 0.0, 0.0]]
	vp = SubViewport.new(); vp.size = Vector2i(1800, 600); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.75, 0.78)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 60, 0); vp.add_child(sun)
	var z := 0.0
	for p in poses:
		var m: Node3D = GlbModel.build(id, length, false)
		if m == null:
			print("SEM MODELO ", id); quit(); return
		GlbModel.configure(m, {"id": id, "kind": kind, "run": length * 1.2, "swims": false})
		m.set_meta("glb_look", float(p[3]) if p.size() > 3 else 0.0)
		for i in 60:
			GlbModel.animate(m, p[0], p[1], 1.0, p[2])
		m.position = Vector3(0, 0, z)
		vp.add_child(m)
		z -= length * 1.1
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = length * 1.5; vp.add_child(cam)
	var mid := z * 0.5 + length * 0.55
	cam.look_at_from_position(Vector3(-length * 3.0, length * 0.32, mid), Vector3(0, length * 0.32, mid), Vector3.UP)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 30:
		vp.get_texture().get_image().save_png(out); quit()
	return false
