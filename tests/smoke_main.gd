extends Node
## Fumaça: fluxo completo da cena principal (menu -> novo jogo -> jogar -> painéis -> menu -> continuar).
var main: Node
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
	print("== smoke_main")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var guard := 0
	while main.menu == null and guard < 3000:
		await get_tree().process_frame
		guard += 1
	_check(main.menu != null, "menu apareceu (vitrine carregada)")
	SaveManager.delete("mundo1")
	main._begin(false)
	guard = 0
	while not main.in_game and guard < 6000:
		await get_tree().process_frame
		guard += 1
	_check(main.in_game and main.hud != null, "novo jogo iniciou (HUD criado)")
	var w: World = main.world
	await _hold(60)
	w.player.move_in = Vector2(0, 1)
	w.player.sprint_held = true
	await _hold(120)
	w.player.jump_req = true
	await _hold(30)
	_check(w.player.global_position.distance_to(w.spawn_pos) > 3.0, "jogador andou (%.1f m)" % w.player.global_position.distance_to(w.spawn_pos))
	w.player.move_in = Vector2.ZERO
	w.player.sprint_held = false
	for nm in ["inv", "map", "log", "death"]:
		main.hud.open(nm)
		await _hold(5)
		main.hud.close()
	w.primary_action()
	w.use_action()
	w.pd.inv.add("madeira", 12); w.pd.inv.add("pedra", 8); w.pd.inv.add("fibra", 10)
	w.inventory_changed.emit()
	w.craft("machado_pedra")
	w._tick_queue(10.0)
	w.sky.set_time(23.0)
	await _hold(40)
	w.sky.set_time(12.0)
	_check(w.save_game(), "salvou")
	main._back_to_menu()
	guard = 0
	while (main.menu == null or main.in_game) and guard < 6000:
		await get_tree().process_frame
		guard += 1
	_check(main.menu != null and not main.in_game, "voltou ao menu")
	main._begin(true)
	guard = 0
	while not main.in_game and guard < 6000:
		await get_tree().process_frame
		guard += 1
	_check(main.in_game and main.world.pd.inv.count("machado_pedra") == 1, "continuar restaurou o jogo (machado %d)" % main.world.pd.inv.count("machado_pedra"))
	await _hold(60)
	SaveManager.delete("mundo1")
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
