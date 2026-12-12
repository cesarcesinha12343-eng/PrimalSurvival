extends Node
## Cavernas: titanoboas no chão da sala e artefato certo. godot --headless --path . res://tests/test_cave_boss.tscn
var ok := true
func _chk(c: bool, m: String) -> void:
	print("  ok   " if c else "  FALHOU ", m)
	ok = ok and c
func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.menu == null:
		await get_tree().process_frame
	main._begin(false)
	while not main.in_game:
		await get_tree().process_frame
	var w: World = main.world
	var seen := {}
	for i in w.caves.rooms.size():
		var a: String = w.caves.artifact_of(i)
		if a != "":
			seen[a] = i
	_chk(seen.size() == 10, "10 cavernas com artefato (%d)" % seen.size())
	var i: int = seen.get("art_hunter", 0)
	w.caves._enter(i)
	await get_tree().create_timer(2.0).timeout
	_chk(w.caves._mobs.size() == 2, "2 titanoboas")
	var floor_y: float = w.caves.rooms[i].org.y
	var good := true
	for c in w.caves._mobs:
		good = good and absf(c.position.y - floor_y) < 0.5
	_chk(good, "cobras no chão da caverna")
	var found := false
	for cid in w.containers:
		found = found or int(w.containers[cid].inv.count("art_hunter")) > 0
	_chk(found, "Artefato do Caçador dentro da caverna")
	var hp0: float = w.pd.hp
	var snake: Creature = w.caves._mobs[0]
	for k in 60:
		w.player.global_position = snake.position + Vector3(0.0, 0.2, 2.5)
		await get_tree().create_timer(0.1).timeout
		if w.pd.hp < hp0:
			break
	_chk(w.pd.hp < hp0, "cobra ataca o jogador (vida %d -> %d)" % [int(hp0), int(w.pd.hp)])
	w.caves._leave()
	await get_tree().create_timer(1.5).timeout
	_chk(w.caves._mobs.is_empty(), "cobras somem ao sair")
	print("RESULTADO: ", "OK" if ok else "FALHOU")
	get_tree().quit()
