extends Node
## Foto de lado dos dinos NOVOS (com esqueleto) em um estado: ST=walk SPD=2.5 SHOT=/tmp/x.png IDS="rex mammoth" [Q=alto|leve|batata]
## A cabeça deve ficar à DIREITA; as pernas devem estar mexendo (estado walk/run/attack).
func _ready() -> void:
	GameSession.settings.quality = OS.get_environment("Q") if OS.get_environment("Q") != "" else "alto"
	var ids: PackedStringArray = (OS.get_environment("IDS") if OS.get_environment("IDS") != "" else "rex").split(" ")
	var st := OS.get_environment("ST") if OS.get_environment("ST") != "" else "walk"
	var spd := float(OS.get_environment("SPD")) if OS.get_environment("SPD") != "" else 2.5
	get_window().size = Vector2i(1800, 420) if OS.get_environment("BIG") == "" else Vector2i(3600, 840)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.75, 0.78)
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 60, 0); add_child(sun)
	var z := 0.0
	var ms := []
	for n in ids:
		var m: Node3D = GlbModel.build(n, 7.0, false)
		if m == null:
			print("SEM MODELO: ", n); continue
		m.position = Vector3(0, 0, z); add_child(m); ms.append(m)
		print(n, " skeletal=", m.has_meta("glb_ap"), " roles=", m.get_meta("glb_roles", {}))
		z -= (8.5 if OS.get_environment("CAMD") == "" else 5.0)
	var cam := Camera3D.new(); cam.fov = 40; add_child(cam)
	var mid := z * 0.5 + 4.0
	if OS.get_environment("VIEW") == "front":
		var zc: float = (ms[0] as Node3D).position.z
		cam.look_at_from_position(Vector3(0, 3.0, zc - (float(OS.get_environment("CAMD")) if OS.get_environment("CAMD") != "" else 12.0)), Vector3(0, 1.8, zc), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(abs(z) * 0.3 + (float(OS.get_environment("CAMD")) if OS.get_environment("CAMD") != "" else 9.0), 3.0, mid), Vector3(0, 1.8, mid), Vector3.UP)
	cam.make_current()
	for i in (int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 70):
		for m in ms:
			if OS.get_environment("ATK") != "":
				m.set_meta("glb_atk", float(OS.get_environment("ATK")))
			GlbModel.animate(m, st, spd, i * 0.016, i * 0.1)
		await get_tree().process_frame
	if OS.get_environment("SEEK") != "":
		for m in ms:
			if m.has_meta("glb_ap"):
				var ap: AnimationPlayer = m.get_meta("glb_ap")
				ap.pause()
				ap.seek(float(OS.get_environment("SEEK")), true)
		for i in 3:
			await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT") if OS.get_environment("SHOT") != "" else "/tmp/new.png")
	get_tree().quit()
