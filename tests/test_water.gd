extends Node
## Teste: bichos de água nascem em água funda e FICAM na água?
func _ready() -> void:
	print("== test_water")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var g := 0
	while main.menu == null and g < 3000:
		await get_tree().process_frame
		g += 1
	SaveManager.delete("mundo_agua")
	main._begin(false)
	g = 0
	while not main.in_game and g < 6000:
		await get_tree().process_frame
		g += 1
	var w: World = main.world
	await get_tree().create_timer(1.0).timeout
	var n := w.aquatic_count()
	print("  bichos de água no mundo: ", n)
	var sp := {}
	var bad := 0
	for rid in w.recs:
		var r: Dictionary = w.recs[rid]
		if r.zone == "MAR":
			sp[r.sid] = int(sp.get(r.sid, 0)) + 1
			if w.gen.height_at(r.pos.x, r.pos.z) > WorldGen.WATER_Y - 2.2:
				bad += 1
	print("  espécies: ", sp, "  fora da água funda: ", bad)
	# leva o jogador para perto de um deles para o corpo 3D existir
	var target: Dictionary = {}
	for rid in w.recs:
		if w.recs[rid].zone == "MAR":
			target = w.recs[rid]
			break
	var ok_move := true
	if not target.is_empty():
		w.player.global_position = Vector3(target.pos.x + 40.0, 6.0, target.pos.z)
		await get_tree().create_timer(4.0).timeout
		var crs: Array = []
		for rid in w.recs:
			var rr: Dictionary = w.recs[rid]
			if rr.zone == "MAR" and rr.get("node") != null and is_instance_valid(rr.node):
				crs.append(rr.node)
		print("  corpos 3D de bicho de água perto: ", crs.size())
		for i in 600:
			await get_tree().physics_frame
		for c in crs:
			var h: float = w.gen.height_at(c.position.x, c.position.z)
			if h > WorldGen.WATER_Y - 1.0:
				ok_move = false
				print("  FUGIU DA ÁGUA: ", c.def.id, " altura do chão ", h)
			print("  ", c.def.id, " y=", snappedf(c.position.y, 0.01), " estado=", c.state)
	print("  ", "ok  " if (n > 0 and bad == 0 and ok_move) else "FAIL", " bichos de água nascem e ficam na água")
	get_tree().quit(0 if (n > 0 and bad == 0 and ok_move) else 1)
