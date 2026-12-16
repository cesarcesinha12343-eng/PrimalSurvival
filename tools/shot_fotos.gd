extends Node
## Compara com as fotos: câmera livre em pontos da Fjordur. godot --path . res://tools/shot_fotos.tscn -- inicio fim
## [foto, alvo x, z, distância, giro (graus), altura da câmera]  ("Q0".. = cachoeira da Fjordur)
const V := [[2, 2215, 300, 55, 20, 9], [4, 2400, 224, 75, 25, 4], [6, "Q0", 0, 34, 0, 8], [7, 2225, 310, 45, -50, 5], [8, 2590, 372, 14, 20, 3], [9, 2420, 800, 70, 60, 18], [10, 2200, 700, 110, 40, 30], [12, 2330, 300, 70, 0, 14],
	[13, 2630, 380, 25, 60, 3], [14, 1975, 900, 70, 30, 12], [23, 1985, 860, 30, -40, 4], [27, 2320, 310, 60, -30, 6], [28, 2240, 290, 60, 80, 7], [30, 1960, 930, 35, 0, 5], [36, 2290, 560, 45, 20, 12], [39, 2000, 880, 130, -30, 35],
	[40, 2053, 312, 55, 30, 20], [46, 1985, 870, 50, 100, 8], [53, 1940, 992, 60, 25, 16], [78, 1900, 830, 55, -20, 9], [81, 1860, 300, 35, 60, 4], [86, 2545, 560, 90, 50, 12], [87, "Q1", 0, 28, 0, 5], [89, 2053, 312, 90, -40, 45],
	[101, 1985, 870, 38, 0, 5], [103, "Q2", 0, 40, 0, 6], [111, "P", 0, 30, 0, 6], [112, 1900, 830, 40, 30, 14], [126, "Q3", 0, 45, 0, 12], [130, 2330, 420, 30, 0, 3], [1, 2440, 700, 55, -60, 6], [32, 2330, 500, 120, 0, 25]]
## Outras ilhas: [foto, ilha (0 The Island, 2 Valguero, 3 Ragnarok), tema, giro]; o lugar é achado pelo tema.
const T := [[19, 0, "lago", 0], [21, 0, "mata", 60], [82, 0, "vulcao", 20], [93, 0, "pantano", -40], [97, 0, "penhasco", 90], [129, 0, "neve", 30], [130, 0, "mata", -100], [83, 0, "praia", 40],
	[22, 2, "@300,2120", 30], [25, 2, "lago", 40], [120, 2, "@470,2300", -40], [125, 2, "@640,2420", 0], [29, 2, "@230,2250", 100], [99, 2, "lago", -60], [124, 2, "@420,2150", 200], [26, 2, "@560,2050", 30],
	[15, 3, "praia", 0], [16, 3, "penhasco", 40], [18, 3, "campo", 90], [20, 3, "praia", 150], [88, 3, "deserto", 0], [79, 3, "penhasco", -60], [91, 3, "neve", 0], [116, 3, "vulcao", 40]]
## The Island (e o cânion da Valguero) para conferir o resultado
const ILHA := [[921, 2390, 512, 110, -80, 30], [922, 2400, 2250, 170, 20, 45], [923, 2428, 1880, 130, 40, 80], [924, 640, 2130, 110, 20, 22], [901, 1048, 393, 130, 20, 75], [902, 420, 300, 120, 10, 30], [903, 500, 590, 35, 70, 10], [904, 660, 560, 45, -60, 20],
	[905, 340, 955, 40, 0, 10], [906, 600, 600, 220, 0, 130], [907, 330, 2150, 90, 30, 34], [908, 520, 2430, 80, -40, 30]]
## Fjordur: terreno comparado com as 32 fotos (pico = montanha mais alta; Q# = cachoeira; @x,z = lugar fixo)
const FJ := [[2, 1, "Q0", 0], [4, 1, "@2400,224", -43, 145, 18], [6, 1, "Q1", 0], [7, 1, "@2300,318", 90, 45, 8], [8, 1, "@2590,372", 20], [9, 1, "praia", 60], [10, 1, "@2390,512", -80], [12, 1, "@2450,250", -63, 180, 25],
	[13, 1, "@2630,380", 60], [14, 1, "pico", 90], [23, 1, "neve", 30], [27, 1, "lago", 0], [28, 1, "@2240,290", 80], [30, 1, "@1960,880", 20, 40, 6], [36, 1, "X:ruina", -135, 55, 12], [39, 1, "pico", 180],
	[40, 1, "@2053,312", 30], [46, 1, "neve", 200], [53, 1, "@2600,600", 30, 55, 10], [78, 1, "pico", 270], [81, 1, "Q4", 0], [86, 1, "X:torre", 50, 80, 12], [87, 1, "Q5", 0], [89, 1, "@2560,690", 40, 80, 40],
	[101, 1, "X:gelo", 0, 30, 6], [103, 1, "Q6", 0], [111, 1, "P", 0], [112, 1, "X:lago_gelado", 30, 38, 22], [126, 1, "Q2", 0], [130, 1, "@2330,495", 0, 40, 5], [1, 1, "@2290,330", 160, 50, 8], [32, 1, "@2450,250", 0, 200, 40]]
const OX := [0.0, 1460.0, 0.0, 1460.0]
const OZ := [0.0, 0.0, 1320.0, 1320.0]
var _used: Array = []

func _spot(g: WorldGen, isl: int, tema: String) -> Vector2:
	if tema.begins_with("@"):   # lugar fixo "@x,z"
		var p := tema.substr(1).split(",")
		return Vector2(float(p[0]), float(p[1]))
	var best := Vector2(OX[isl] + 700.0, OZ[isl] + 600.0)
	var bs := -1e9
	var want: Array = {"mata": [2, 8], "pantano": [3], "praia": [1], "neve": [5], "deserto": [4], "vulcao": [9, 10], "campo": [7]}.get(tema, [])
	for x in range(int(OX[isl]) + 40, int(OX[isl]) + 1440, 28):
		for z in range(int(OZ[isl]) + 40, int(OZ[isl]) + 1310, 28):
			var h := g.height_at(x, z)
			var score := 0.0
			var land := 0
			var lo := h
			var hi := h
			var hits := 0
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0) * 44.0
				var h2 := g.height_at(x + d.x, z + d.y)
				lo = minf(lo, h2)
				hi = maxf(hi, h2)
				land += int(h2 > 0.5)
				hits += int(g.biome_at(x + d.x, z + d.y) in want)
			if tema == "pico":
				score = h if land >= 6 and Vector2(x, z).distance_to(Vector2(2400, 224)) > 90.0 else -100.0
			elif tema == "lago":
				score = (20.0 + land) if h < -0.3 and land >= 6 else -100.0
			elif tema == "penhasco":
				score = (hi - maxf(lo, 0.0)) if land >= 6 else -100.0
			else:
				score = hits * 4.0 + (hi - lo) * 0.2 + (6.0 if g.biome_at(x, z) in want else 0.0)
			for u in _used:
				if u.distance_to(Vector2(x, z)) < 110.0:
					score -= 200.0
			if score > bs:
				bs = score
				best = Vector2(x, z)
	_used.append(best)
	return best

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
	var list: Array = []
	if a.size() > 2 and a[2] == "ilha":
		list = ILHA
	elif a.size() > 2 and a[2] == "fj":
		var fst: int = w.valguero_scenery.waterfalls.size() - int(w.valguero_scenery.fjordur_falls)
		for e in FJ:
			var tm: String = e[2]
			if tm == "P":
				var br: Array = w.fjordur_scenery.bridge_ends
				var m: Vector2 = (br[0] + br[1]) * 0.5
				var dd: Vector2 = (br[1] - br[0]).normalized()
				list.append([e[0], m.x, m.y, 32.0, rad_to_deg(atan2(dd.y, -dd.x)), 7.0])
			elif tm.begins_with("Q"):
				var i := fst + int(tm.substr(1))
				var p: Vector3 = w.valguero_scenery.waterfalls[i]
				var d2: Vector2 = w.valguero_scenery.waterfall_dirs[i]
				list.append([e[0], p.x + d2.x * 6.0, p.z + d2.y * 6.0, 45.0, rad_to_deg(atan2(d2.x, d2.y)), 12.0])
			elif tm.begins_with("X:"):
				var ex: Vector3 = w.fjordur_scenery.extras[tm.substr(2)]
				list.append([e[0], ex.x, ex.z, float(e[4]), e[3], float(e[5])])
			elif tm.begins_with("@"):
				var p2 := tm.substr(1).split(",")
				list.append([e[0], float(p2[0]), float(p2[1]), float(e[4]) if e.size() > 4 else 60.0, e[3], float(e[5]) if e.size() > 5 else 14.0])
			else:
				var sp := _spot(w.gen, 1, tm)
				list.append([e[0], sp.x, sp.y, 150.0 if tm == "pico" else 55.0, e[3], 45.0 if tm == "pico" else 16.0])
	elif a.size() > 2:
		for e in T:
			var p := _spot(w.gen, e[1], e[2])
			var high: bool = e[2] in ["penhasco", "lago", "vulcao"] or str(e[2]).begins_with("@")
			list.append([e[0], p.x, p.y, 90.0 if high else 50.0, e[3], 34.0 if high else 18.0])
	else:
		list = V
	for k in range(int(a[0]), mini(int(a[1]), list.size())):
		var v: Array = list[k]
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
		if a.size() > 2 and (a[2] == "tema" or a[2] == "fj"):
			var ty := maxf(w.gen.height_at(t.x, t.y), 0.0) + 4.0
			for n in 12:
				var yw := yaw + TAU * n / 12.0
				var eye := t + Vector2(sin(yw), cos(yw)) * dist
				var y0 := maxf(w.gen.height_at(eye.x, eye.y), 0.0) + float(v[5])
				var livre := true
				for q in range(1, 10):
					var m: Vector2 = eye.lerp(t, q / 10.0)
					if w.gen.height_at(m.x, m.y) + 3.0 > lerpf(y0, ty, q / 10.0):
						livre = false
				if livre:
					yaw = yw
					break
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
