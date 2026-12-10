extends Node
## Mede quanto tempo leva para abrir o mundo novo (do clique em Novo jogo até poder andar).
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var g := 0
	while main.menu == null and g < 3000:
		await get_tree().process_frame
		g += 1
	print("MEMORIA_MENU_MB ", snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1))
	SaveManager.delete("mundo_tempo")
	var t0 := Time.get_ticks_msec()
	main._begin(false)
	g = 0
	while not main.in_game and g < 9000:
		await get_tree().process_frame
		g += 1
	var ms := Time.get_ticks_msec() - t0
	print("TEMPO_ABRIR_MUNDO_MS ", ms, " (mundo ", WorldGen.WORLD, " m, ", WorldGen.N, " células)")
	var mem := OS.get_static_memory_usage() / 1048576.0
	print("MEMORIA_MB ", snappedf(mem, 0.1))
	get_tree().quit()
