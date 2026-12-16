extends Node
## Foto do jogo de verdade (mundo, mãos, dinos). xvfb-run godot --rendering-driver opengl3 res://tools/shot_game.tscn -- /tmp/saida.png [qualidade] [yaw_graus] [pitch_graus]
var main: Node
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	if args.size() > 1:
		GameSession.settings.quality = args[1]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var guard := 0
	while main.menu == null and guard < 3000:
		await get_tree().process_frame
		guard += 1
	main._begin(false)
	guard = 0
	while not main.in_game and guard < 6000:
		await get_tree().process_frame
		guard += 1
	var w: World = main.world
	if args.size() > 6 and args[4] != "boca" and args[4] != "caverna" and args[4] != "cachoeira" and args[4] != "cachoeiraI" and args[4] != "cristal" and args[4] != "costela" and args[4] != "basalto" and args[4] != "lava" and args[4] != "torre" and args[4] != "ruina":
		var tx := float(args[5])
		var tz := float(args[6])
		w.player.global_position = Vector3(tx, w.gen.height_at(tx, tz) + 2.0, tz)
	if args.size() > 2:
		w.player.rotation.y = deg_to_rad(float(args[2]))
		w.player.set("yaw", deg_to_rad(float(args[2])))   # o jogo usa "yaw" (rotation.y sozinho não vale)
	if OS.get_environment("REVELAR") == "1":   # mapa todo descoberto (para conferir as cores)
		var fn_ := int(ceil(WorldGen.WORLD / w.FOG_CELL))
		w.fog.resize(fn_ * fn_)
		w.fog.fill(1)
		for isl_ in ["Fjordur", "Valguero", "Ragnarok"]:
			w.unlocked_islands[isl_] = true
	if args.size() > 4 and (args[4] == "cachoeira" or args[4] == "cachoeiraI" or args[4] == "torre" or args[4] == "ruina"):
		var sc: ValgueroScenery = w.valguero_scenery
		var ix := int(args[5]) if args.size() > 5 else 0
		if args[4] == "cachoeiraI" and sc.island_waterfalls.size() > ix:
			var it: Vector3 = sc.island_waterfalls[ix]
			var idr: Vector2 = sc.island_dirs[ix]
			var ic := Vector2(it.x, it.z) + idr * 40.0
			w.player.global_position = Vector3(ic.x, w.gen.height_at(ic.x, ic.y) + 7.0, ic.y)
			w.player.set("yaw", atan2(idr.x, idr.y))
		elif args[4] == "cachoeira" and sc.waterfalls.size() > ix:
			var wt: Vector3 = sc.waterfalls[ix]
			var wd: Vector2 = sc.waterfall_dirs[ix]
			var cp := Vector2(wt.x, wt.z) + wd * 40.0
			w.player.global_position = Vector3(cp.x, w.gen.height_at(cp.x, cp.y) + 7.0, cp.y)
			w.player.set("yaw", atan2(wd.x, wd.y))
		elif (args[4] == "torre" and sc.towers.size() > ix) or (args[4] == "ruina" and sc.ruins.size() > ix):
			var tp: Vector3 = sc.towers[ix] if args[4] == "torre" else sc.ruins[ix]
			for k in 16:
				var an := TAU * float(k) / 16.0
				var cx := tp.x + cos(an) * 22.0
				var cz := tp.z + sin(an) * 22.0
				if absf(w.gen.height_at(cx, cz) - tp.y) < 2.0 and absf(w.gen.height_at((cx + tp.x) * 0.5, (cz + tp.z) * 0.5) - tp.y) < 2.5:
					w.player.global_position = Vector3(cx, w.gen.height_at(cx, cz) + 2.5, cz)
					w.player.set("yaw", atan2(cx - tp.x, cz - tp.z))
					break
	if args.size() > 4 and args[4] == "lava" and w.valguero_scenery.lava_paths.size() > 0:
		var lp: PackedVector3Array = w.valguero_scenery.lava_paths[int(args[5]) if args.size() > 5 else 0]
		var mid: Vector3 = lp[mini(12, lp.size() - 1)]
		var nxt: Vector3 = lp[mini(13, lp.size() - 1)]
		var fl := Vector2(nxt.x - mid.x, nxt.z - mid.z).normalized()
		var cam := Vector2(mid.x, mid.z) + Vector2(-fl.y, fl.x) * 18.0
		w.player.global_position = Vector3(cam.x, w.gen.height_at(cam.x, cam.y) + 4.0, cam.y)
		w.player.set("yaw", atan2(cam.x - mid.x, cam.y - mid.z))
	if args.size() > 4 and (args[4] == "cristal" or args[4] == "costela" or args[4] == "basalto"):
		var ib: IceBasaltScenery = w.ice_basalt
		var arr: Array = ib.crystals if args[4] == "cristal" else (ib.ribs if args[4] == "costela" else ib.basalt)
		var ij := int(args[5]) if args.size() > 5 else 0
		if arr.size() > ij:
			var ip: Vector3 = arr[ij]
			for k in 24:
				var an := TAU * float(k) / 24.0
				var cx := ip.x + cos(an) * 17.0
				var cz := ip.z + sin(an) * 17.0
				var cy := w.gen.height_at(cx, cz) + 3.0
				var my := w.gen.height_at((cx + ip.x) * 0.5, (cz + ip.z) * 0.5)
				if w.gen.height_at(cx, cz) > 2.0 and my < cy - 0.5 and absf(w.gen.height_at(cx, cz) - ip.y) < 6.0:
					w.player.global_position = Vector3(cx, cy, cz)
					w.player.set("yaw", atan2(cx - ip.x, cz - ip.z))
					break
	if args.size() > 4 and args[4] == "boca" and w.caves.rooms.size() > 0:
		var ce: Vector3 = w.caves.rooms[int(args[5]) if args.size() > 5 else 0].ent
		w.player.global_position = Vector3(ce.x, ce.y + 3.0, ce.z + 17.0)
	if args.size() > 4 and args[4] == "caverna" and w.caves.rooms.size() > 0:
		w.caves._enter(int(args[5]) if args.size() > 5 else 0)
		for i in 60:
			await get_tree().process_frame
	if args.size() > 3 and w.player.has_node("Cam"):
		pass
	for i in 160:
		await get_tree().process_frame
		if OS.get_environment("SEGURO") == "1":   # sem bichos nem dano: para fotografar perto de perigo
			for n in w.get_children():
				var sc_ = n.get_script()
				if sc_ != null and str(sc_.resource_path).ends_with("creature.gd"):
					n.queue_free()
			w.player.set("health", 9999.0)
	if args.size() > 4 and args[4] == "mapa":
		main.hud.open("map")
		print("MAPDBG tex=", main.hud.map_tex, " locked=", main.hud.locked_tex, " size=", main.hud._full_map.size, " vis=", main.hud._full_map.is_visible_in_tree())
		for i in 20:
			await get_tree().process_frame
	if args.size() > 4 and args[4] == "big":
		main.hud._on_toast("NÍVEL AUMENTADO!  Nv 2", "big")
		for i in 20:
			await get_tree().process_frame
	if args.size() > 4 and args[4] == "craft":
		main.hud._open_inv("craft")
		for i in 10:
			await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
