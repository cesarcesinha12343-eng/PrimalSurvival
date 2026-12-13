extends Node
## Todos os bots (Lúcia, Caio e os outros): andam de verdade (posição E ator visível) em 40 s? godot --headless res://tests/test_bots_walk.tscn
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.menu == null:
		await get_tree().process_frame
	SaveManager.delete("mundo_botwalk")
	main._begin(false)
	while not main.in_game:
		await get_tree().process_frame
	var w: World = main.world
	await get_tree().create_timer(1.0).timeout
	var n: int = w.bots.bots.size()
	var last := []
	var path := []
	var apath := []
	var goals := []
	for i in n:
		last.append(w.bots.bots[i].pos)
		path.append(0.0)
		apath.append(0.0)
		goals.append({})
	var alast := []
	for i in n:
		var a = w.bots.bots[i].get("actor")
		alast.append(a.global_position if a != null and is_instance_valid(a) else Vector3.ZERO)
	for f in int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 2400:
		await get_tree().physics_frame
		for i in n:
			var b: Dictionary = w.bots.bots[i]
			path[i] += (b.pos as Vector3).distance_to(last[i])
			last[i] = b.pos
			var a = b.get("actor")
			if a != null and is_instance_valid(a):
				apath[i] += (a as Node3D).global_position.distance_to(alast[i])
				alast[i] = (a as Node3D).global_position
			goals[i][str(b.goal)] = true
	print("water_spots=", w.bots.water_spots.size())
	for i in n:
		var b: Dictionary = w.bots.bots[i]
		print("DBG ", b.name, " goal=", b.goal, " tpos=", b.tpos, " pos=", b.pos, " water=", snappedf(float(b.water), 0.1), " food=", snappedf(float(b.food), 0.1), " hp=", snappedf(float(b.hp), 0.1), "/", b.hpmax, " act_t=", snappedf(float(b.act_t), 0.1), " label=", b.label, " sleeping=", b.sleeping, " respawn_in=", b.respawn_in, " phase=", b.phase)
	var fails := 0
	for i in n:
		var b: Dictionary = w.bots.bots[i]
		var nm := str(b.get("name", i))
		print("BOT ", i, " ", nm, " lógico=", snappedf(path[i], 0.1), "m ator=", snappedf(apath[i], 0.1), "m metas=", goals[i].keys(), " preso=", str(b.stuck), " dist_jogador=", snappedf((b.pos as Vector3).distance_to(w.player.global_position), 1.0))
		if path[i] < 10.0:
			fails += 1
	print("RESULTADO: ", "OK" if fails == 0 else "%d bot(s) parado(s)" % fails)
	get_tree().quit()
