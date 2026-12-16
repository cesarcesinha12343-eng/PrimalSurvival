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
	w.player.global_position = r.exit + Vector3(0, 0.6, 0)
	await _hold(80)
	_check(w.caves.inside == -1 and w.player.global_position.y > -50.0, "saiu pela escada (y=%.1f)" % w.player.global_position.y)
	var sc: ValgueroScenery = w.valguero_scenery
	print("  valguero: cachoeiras=", sc.waterfalls.size(), " torres=", sc.towers.size(), " ruinas=", sc.ruins.size(), " cachoeiras The Island=", sc.island_waterfalls.size())
	print("  ragnarok: cachoeiras=", sc.ragnarok_falls, " rios de lava=", sc.lava_streams, " ruinas=", sc.ragnarok_ruins.size())
	_check(sc.ragnarok_falls >= 2 and sc.lava_streams >= 3, "Ragnarok tem cachoeiras e rios de lava")
	var ib: IceBasaltScenery = w.ice_basalt
	print("  gelo/basalto: cristais=", ib.crystals.size(), " costelas=", ib.ribs.size(), " basalto=", ib.basalt.size())
	_check(ib.crystals.size() >= 6 and ib.ribs.size() >= 3 and ib.basalt.size() >= 10, "cristais, costelas de gelo e basalto de vulcão")
	print("  segredos: ", w.caves.secrets.size())
	_check(w.caves.secrets.size() >= 25, "mais lugares secretos (os 10 antigos + os dos cenários)")
	for tp in sc.towers:
		print("  torre em ", tp, " bioma=", w.gen.biome_at(tp.x, tp.z), " inclinacao=", w.gen.slope_at(tp.x, tp.z))
	_check(sc.island_falls >= 3, "cachoeiras na The Island (%d)" % sc.island_falls)
	var cull = w.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("island_cull.gd"))[0]
	w.player.global_position = Vector3(2400, 60, 400)   # na Fjordur: o resto some
	cull.now = -1
	await get_tree().create_timer(1.2).timeout
	var vis_fora := 0
	for c in sc.get_children():
		var ctr: Vector3 = c.global_position
		if c is VisualInstance3D:
			ctr = c.global_transform * c.get_aabb().get_center()
		if c is Node3D and c.visible and ctr.x < 1460.0:
			vis_fora += 1
	_check(vis_fora == 0 and not w.island_props[0].visible, "ilhas onde o jogador não está não são desenhadas")
	_check(sc.fjordur_falls >= 4, "cachoeiras na Fjordur (%d)" % sc.fjordur_falls)
	_check(w.fjordur_scenery.built == 6, "castelos, forte e vilas na Fjordur (%d)" % w.fjordur_scenery.built)
	_check(sc.waterfalls.size() >= 4 and sc.towers.size() == 0 and sc.ruins.size() == 0, "Valguero tem cachoeiras (sem torre e sem ruína: são da Fjordur)")
	# fauna: cada ilha com os bichos dela (os da outra ilha aparecem bem menos)
	var cnt := {"I_na_I": 0, "I_na_V": 0, "V_na_V": 0, "V_na_I": 0}
	var species_v := {}
	var species_i := {}
	for rid in w.recs:
		var rc: Dictionary = w.recs[rid]
		var isl: String = w.island_at(rc.pos.x, rc.pos.z, 0.0)
		var bs: String = str(rc.sid).trim_prefix("alfa_").trim_prefix("tek_")
		if isl == "Valguero":
			species_v[bs] = true
		elif isl == "The Island":
			species_i[bs] = true
		if not World.FAUNA_PREF.has(bs):
			continue
		var pf: String = World.FAUNA_PREF[bs]
		if pf == "I" and isl == "The Island": cnt.I_na_I += 1
		elif pf == "I" and isl == "Valguero": cnt.I_na_V += 1
		elif pf == "V" and isl == "Valguero": cnt.V_na_V += 1
		elif pf == "V" and isl == "The Island": cnt.V_na_I += 1
	print("  fauna: ", cnt, " espécies Island=", species_i.size(), " Valguero=", species_v.size())
	_check(cnt.I_na_I > cnt.I_na_V * 1.5 and cnt.V_na_V > cnt.V_na_I * 1.5, "cada ilha tem mais dos bichos dela")
	print("RESULTADO: ", "OK" if fails == 0 else "FALHOU")
	get_tree().quit()
