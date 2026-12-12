extends Node
## Cavernas em buraco (descer, túnel, escada de volta) e 12 obeliscos coloridos.
var fails := 0
func _check(c: bool, m: String) -> void:
	if c: print("  ok   ", m)
	else:
		fails += 1
		print("  FAIL ", m)
func _hold(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _ready() -> void:
	print("== test_caves_obelisks")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var guard := 0
	while main.menu == null and guard < 3000:
		await get_tree().process_frame
		guard += 1
	SaveManager.delete("mundo1")
	main._begin(false)
	guard = 0
	while not main.in_game and guard < 6000:
		await get_tree().process_frame
		guard += 1
	var w: World = main.world
	_check(w.obelisks.size() == 12, "12 obeliscos no mundo (%d)" % w.obelisks.size())
	var cols := {}
	for o in w.obelisks:
		cols[o[1]] = true
	_check(cols.size() == 3, "3 cores de obelisco")
	_check(w.caves.rooms.size() >= 8, "cavernas criadas (%d)" % w.caves.rooms.size())
	_check(w.caves.spawn_points.size() >= 24, "pontos de nascimento marcados (%d)" % w.caves.spawn_points.size())
	var r: Dictionary = w.caves.rooms[0]
	w.player.global_position = Vector3(r.ent.x, r.ent.y + 1.0, r.ent.z)
	await _hold(40)
	_check(w.caves.inside == 0 and w.player.global_position.y < -100.0, "entrou andando no buraco (y=%.1f)" % w.player.global_position.y)
	await _hold(300)
	w.player.global_position = r.org + Vector3(0, 8.6, 12.5)
	await _hold(80)
	_check(w.caves.inside == -1 and w.player.global_position.y > -50.0, "saiu pela escada (y=%.1f)" % w.player.global_position.y)
	print("RESULTADO: ", "OK" if fails == 0 else "FALHOU")
	get_tree().quit()
