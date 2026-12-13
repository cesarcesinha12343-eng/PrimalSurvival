extends Node
## Compara com as fotos: câmera livre em pontos da Fjordur. godot --path . res://tools/shot_fotos.tscn -- inicio fim
## [foto, alvo x, z, distância, giro (graus), altura da câmera]  ("Q0".. = cachoeira da Fjordur)
const V := [[2, 2215, 300, 55, 20, 9], [4, 2400, 224, 75, 25, 4], [6, "Q0", 0, 34, 0, 8], [7, 2225, 310, 45, -50, 5], [8, 2590, 372, 14, 20, 3], [9, 2420, 800, 70, 60, 18], [10, 2200, 700, 110, 40, 30], [12, 2330, 300, 70, 0, 14],
	[13, 2630, 380, 25, 60, 3], [14, 1975, 900, 70, 30, 12], [23, 1985, 860, 30, -40, 4], [27, 2320, 310, 60, -30, 6], [28, 2240, 290, 60, 80, 7], [30, 1960, 930, 35, 0, 5], [36, 2290, 560, 45, 20, 12], [39, 2000, 880, 130, -30, 35],
	[40, 2053, 312, 55, 30, 20], [46, 1985, 870, 50, 100, 8], [53, 1940, 992, 60, 25, 16], [78, 1900, 830, 55, -20, 9], [81, 1860, 300, 35, 60, 4], [86, 2545, 560, 90, 50, 12], [87, "Q1", 0, 28, 0, 5], [89, 2053, 312, 90, -40, 45],
	[101, 1985, 870, 38, 0, 5], [103, "Q2", 0, 40, 0, 6], [111, "P", 0, 30, 0, 6], [112, 1900, 830, 40, 30, 14], [126, "Q3", 0, 45, 0, 12], [130, 2330, 420, 30, 0, 3], [1, 2440, 700, 55, -60, 6], [32, 2330, 500, 120, 0, 25]]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.menu == null:
		await get_tree().process_frame
	if GameSession.has_method("apply_preset"):
		GameSession.apply_preset("alto")
	main._begin(false)
	while not main.in_game:
		await get_tree().process_frame
	var w: World = main.world
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 900.0
	add_child(cam)
	var sc: Node = w.valguero_scenery
	var first: int = sc.waterfalls.size() - int(sc.fjordur_falls)
	for k in range(int(a[0]), mini(int(a[1]), V.size())):
		var v: Array = V[k]
		var yaw := deg_to_rad(float(v[4]))
		var dist := float(v[3])
		var t := Vector2.ZERO
		if v[1] is String and str(v[1]) == "P":
			var e: Array = w.fjordur_scenery.bridge_ends
			t = (e[0] + e[1]) * 0.5
			var d: Vector2 = (e[1] - e[0]).normalized()
			yaw = atan2(d.y, -d.x)
		elif v[1] is String:
			var i := first + int(str(v[1]).substr(1))
			var p: Vector3 = sc.waterfalls[i]
			var d: Vector2 = sc.waterfall_dirs[i]
			t = Vector2(p.x, p.z) + d * 6.0
			yaw = atan2(d.x, d.y)
		else:
			t = Vector2(v[1], v[2])
		var back := Vector2(sin(yaw), cos(yaw))
		var e2 := t + back * dist
		var ey := maxf(w.gen.height_at(e2.x, e2.y), 0.0) + float(v[5])
		for f in 45:
			w.pd.hp = 100.0
			w.player.global_position = Vector3(e2.x, maxf(w.gen.height_at(e2.x, e2.y), 0.0) + 0.3, e2.y)
			w.player.visible = false
			for c in main.get_children():
				if c is CanvasLayer:
					c.visible = false
			cam.current = true
			cam.global_position = Vector3(e2.x, ey, e2.y)
			cam.look_at(Vector3(t.x, maxf(w.gen.height_at(t.x, t.y), 0.0) + 4.0, t.y))
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/ff%03d.png" % int(v[0]))
		print("ok ", v[0])
	get_tree().quit()
