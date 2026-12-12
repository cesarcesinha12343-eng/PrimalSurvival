extends Node
## Foto lateral de modelos .glb (IDS=a,b STATE=run OUT=/tmp/x_): cabeça do bicho deve ficar à ESQUERDA da foto.
func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.7, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.8)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	for id in OS.get_environment("IDS").split(","):
		var m := GlbModel.build(id, 3.0, false)
		if m == null:
			print("SEM MODELO ", id)
			continue
		add_child(m)
		cam.position = Vector3(6, 1.6, 0)
		cam.look_at(Vector3(0, 0.9, 0))
		var st := OS.get_environment("STATE") if OS.get_environment("STATE") != "" else "walk"
		var t := 0.0
		for i in 40:
			t += 0.04
			GlbModel.animate(m, st, 5.0, t, t * 6.0)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s%s_%s.png" % [OS.get_environment("OUT"), id, st])
		print(id, " ok clip=", m.get_meta("clip_cur", "-"))
		m.queue_free()
		await get_tree().process_frame
	get_tree().quit()
