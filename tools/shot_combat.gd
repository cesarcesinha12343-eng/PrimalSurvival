extends Node
## Foto das poses de ataque: parado / preparo / golpe, para 4 tipos (mordida, cauda, cabeçada, pisão) e rugido.
## xvfb-run godot --rendering-driver opengl3 res://tools/shot_combat.tscn -- /tmp/saida.png
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var vp := get_viewport()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.82)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 70, 0)
	add_child(sun)
	var ids := ["raptor", "rex", "triceratops", "smilodon"]
	var poses := [["run", 0.0], ["run", 1.6], ["attack", 0.55], ["roar", 0.0]]
	var all := []
	for r in ids.size():
		for c in poses.size():
			var id: String = ids[r]
			var def: Dictionary = Data.species[id]
			var m: Node3D = GlbModel.build(id, 3.4, false)
			if m == null:
				continue
			GlbModel.configure(m, def)
			m.position = Vector3(0, -r * 3.6, c * 5.0)
			add_child(m)
			all.append([m, poses[c]])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15.0
	add_child(cam)
	cam.look_at_from_position(Vector3(-30, -5.0, 7.5), Vector3(0, -5.0, 7.5), Vector3.UP)
	for i in 40:
		for e in all:
			var pz: Array = e[1]
			e[0].set_meta("glb_atk", float(pz[1]) * 0.95 if str(pz[0]) == "attack" else 0.0)
			var is_run: bool = str(pz[0]) == "run"
			GlbModel.animate(e[0], str(pz[0]), 12.0 if is_run else 0.0, 1.0 + i * 0.03, float(pz[1]) if is_run else 0.0)
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(args[0])
	get_tree().quit()
