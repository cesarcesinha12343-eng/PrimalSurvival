extends Node
## Teste de interface (headless): cria mundo + HUD e abre todos os painéis sem erros.
var fails := 0
func _check(c: bool, m: String) -> void:
	if c: print("  ok   ", m)
	else:
		fails += 1
		print("  FAIL ", m)
func _ready() -> void:
	print("== test_ui")
	var world := World.new()
	add_child(world)
	await world.setup(5, {}, "teste_ui", false)
	var hud := HUD.new()
	add_child(hud)
	hud.setup(world)
	await get_tree().process_frame
	world.pd.inv.add("madeira", 30); world.pd.inv.add("pedra", 12); world.pd.inv.add("fibra", 10); world.pd.inv.add("fruta", 6)
	world.pd.stat_pts = 2; world.pd.eng_pts = 9
	world.inventory_changed.emit()
	for nm in ["inv", "map", "log", "name", "death"]:
		hud.open(nm)
		await get_tree().process_frame
		_check(hud.panels[nm].visible, "painel '%s' abre" % nm)
		hud.close()
	for tab in ["craft", "profile", "options"]:
		hud._open_inv(tab)
		await get_tree().process_frame
		_check(hud._inv_body.get_child_count() > 0, "aba '%s' montada" % tab)
	hud.close()
	var c := world.spawn_creature("dodo", 4, world.player.global_position + Vector3(4, 0, 0))
	hud._open_creature(c)
	await get_tree().process_frame
	_check(hud.cur_panel == "creature", "painel de criatura (selvagem)")
	c.complete_tame("t")
	hud._refresh_creature()
	hud.close()
	var cid := world._make_container("crate", "Teste", world.player.global_position, {"madeira": 5}, -1.0)
	world.open_container(cid)
	await get_tree().process_frame
	_check(hud.cur_panel == "inv" and hud.container_cid == cid, "contêiner abre no inventário")
	hud.close()
	world.begin_build("fogueira")
	for i in 5:
		await get_tree().process_frame
	_check(world.build_type == "fogueira", "modo construção ativo (%s)" % ("ok" if world.build_ok else world.build_why))
	world.cancel_build()
	for i in 30:
		await get_tree().process_frame
	_check(hud._compass.text.length() > 2, "HUD atualiza bússola: %s" % hud._compass.text)
	SaveManager.delete("teste_ui")
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
