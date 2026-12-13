extends Node
## Mede memória: godot --path . res://tools/mem.tscn -- qualidade x z   (imprime RAM estática, texturas, vídeo, objetos, nós)
func _mb(v: float) -> String:
	return str(snappedf(v / 1048576.0, 0.1))
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.menu == null:
		await get_tree().process_frame
	GameSession.apply_preset(a[0])
	main._begin(false)
	while not main.in_game:
		await get_tree().process_frame
	var w: World = main.world
	var pts := []
	for i in range(1, a.size() - 1, 2):
		pts.append(Vector2(float(a[i]), float(a[i + 1])))
	for p in pts:
		for f in 90:
			w.pd.hp = 100.0
			w.player.global_position = Vector3(p.x, maxf(w.gen.height_at(p.x, p.y), 0.0) + 0.5, p.y)
			await get_tree().process_frame
		print("MEM ", a[0], " @", p, " RAM=", _mb(Performance.get_monitor(Performance.MEMORY_STATIC)), "MB tex=", _mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), "MB vid=", _mb(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)), "MB buf=", _mb(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)), "MB obj=", int(Performance.get_monitor(Performance.OBJECT_COUNT)), " nodes=", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), " criaturas=", w.creatures.size(), " rss=", _mb(float(OS.get_static_memory_usage())), "MB")
	for c in w.field.get_children():
		print("RF ", c.get_class(), " children=", c.get_child_count())
		break
	var kinds := {}
	for c in w.field.get_children():
		kinds[c.get_class()] = int(kinds.get(c.get_class(), 0)) + 1
	print("COLL ativos=", w.field._active.size())
	print("RFKINDS ", kinds, " field.count=", w.field.count)
	var f: ResourceField = w.field
	for G in [48, 64, 96, 128]:
		var gs := {}
		for i in f.count:
			var key := "%d_%d_%d_%d" % [int(f.rpos[i].x / G), int(f.rpos[i].z / G), f.rtype[i], f.rvar[i]]
			gs[key] = int(gs.get(key, 0)) + 1
		var bt := [0, 0, 0, 0, 0]
		for k in gs:
			bt[int(k.split("_")[2])] += 1
		print("GRP G=", G, " grupos por tipo=", bt, " total=", gs.size())
	var tc := [0, 0, 0, 0, 0]
	for i in f.count:
		tc[f.rtype[i]] += 1
	print("TIPOS ", tc)
	var cnt := {}
	for c in w.get_children():
		var n := 1
		var st := [c]
		while not st.is_empty():
			var x: Node = st.pop_back()
			for ch in x.get_children():
				n += 1
				st.append(ch)
		cnt[str(c.name) + ":" + (str(c.get_script().resource_path.get_file()) if c.get_script() else c.get_class())] = n
	var ks := cnt.keys()
	ks.sort_custom(func(a, b): return cnt[a] > cnt[b])
	for k in ks.slice(0, 14):
		print("NODES ", k, " ", cnt[k])
	get_tree().quit()
