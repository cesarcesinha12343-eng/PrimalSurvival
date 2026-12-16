extends Node
func _ready() -> void:
	GameSession.settings.touch = true
	GameSession.apply_preset("leve")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_fp", false)
	var h := HUD.new()
	add_child(h)
	h.setup(w)
	w.player.first_person = true
	w.player.apply_view()
	w.pd.inv.slots[0] = {"id": "machado_pedra", "n": 1, "d": 100}
	w.pd.sel = 0
	if OS.get_environment("PANEL") != "":
		h.open(OS.get_environment("PANEL"))
	for i in 40:
		await get_tree().process_frame
	if OS.get_environment("KO_DEMO") != "":
		for cid in w.creatures:
			var cc: Creature = w.creatures[cid]
			if cc != null and is_instance_valid(cc) and not cc.tamed and cc.def.food.size() > 0:
				cc.state = Creature.S.KO
				cc.torpor = cc.torpor_max * 0.3
				w.pd.inv.add(cc.def.food[0], 8)
				w.pd.inv.add("narcobaga", 6)
				w.ko_put(cc, "narcobaga", 2)
				h.cur_creature = cc
				h.open("creature")
				h._refresh_creature()
				break
		for i in 15:
			await get_tree().process_frame
	if OS.get_environment("DEMO_STATS") != "":
		w.pd.hp = w.pd.max_hp() * 0.45
		w.pd.stam = w.pd.max_stam() * 0.8
		w.pd.food = w.pd.max_food() * 0.3
		w.pd.water = w.pd.max_water() * 0.65
		w.pd.inv.add("madeira", 60)
		w.pd.inv.add("pedra", 40)
		w.stats_changed.emit()
		for i in 10:
			await get_tree().process_frame
	if OS.get_environment("DBGHUD") != "":
		print("hotbar pos=", h._hotbar.global_position, " size=", h._hotbar.size, " child0=", h._hotbar.get_child(0).size, " root=", h.root.size, " scale=", h.root.scale, " winsize=", get_viewport().get_visible_rect().size)
		for ci in h._hotbar.get_child_count():
			var cc := h._hotbar.get_child(ci) as Control
			print("  slot ", ci, " rect=", cc.get_global_rect(), " min=", cc.get_combined_minimum_size(), " qdel=", cc.is_queued_for_deletion())
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("SHOT") if OS.get_environment("SHOT") != "" else "/tmp/fp_rest.png")
	print("fp node: ", w.player.fp, " visible=", w.player.fp.visible if w.player.fp else "x", " rig=", w.player.fp_rig, " armR=", w.player.fp_arms["armR"])
	get_tree().quit()
