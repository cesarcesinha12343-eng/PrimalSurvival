extends Node
## Teste: a Lúcia (bot 0) sai do lugar sozinha?
func _ready() -> void:
	print("== test_lucia")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var g := 0
	while main.menu == null and g < 3000:
		await get_tree().process_frame
		g += 1
	SaveManager.delete("mundo_lucia")
	main._begin(false)
	g = 0
	while not main.in_game and g < 6000:
		await get_tree().process_frame
		g += 1
	var w: World = main.world
	await get_tree().create_timer(1.0).timeout
	var b0: Dictionary = w.bots.bots[0]
	var n0: Node3D = b0.actor if b0.get("actor") != null else null
	print("  actor: ", n0, " pos: ", b0.pos, " goal: ", b0.goal, " stuck: ", b0.stuck)
	var p0: Vector3 = b0.pos
	var path_len := 0.0
	var last := p0
	for i in 900:
		await get_tree().physics_frame
		var cur: Vector3 = b0.pos
		path_len += cur.distance_to(last)
		last = cur
	print("  Lúcia andou ", snappedf(path_len, 0.1), " m em ~15 s de jogo. Estado: ", "-", " objetivo: ", str(b0.goal), " preso: ", str(b0.stuck))
	print("  ", "ok  " if path_len > 5.0 else "FAIL", " Lúcia se move")
	get_tree().quit(0 if path_len > 5.0 else 1)
