extends Node
func _ready() -> void:
	GameSession.settings.touch = true
	GameSession.apply_preset("leve")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_mount", false)
	var h := HUD.new()
	add_child(h)
	h.setup(w)
	for i in 30:
		await get_tree().process_frame
	var want := OS.get_environment("SPECIES") if OS.get_environment("SPECIES") != "" else "raptor"
	var pick: Creature = null
	for cid in w.creatures:
		var c: Creature = w.creatures[cid]
		if c != null and is_instance_valid(c) and str(c.def.id) == want:
			pick = c
			break
	if pick == null:
		for cid in w.creatures:
			var c2: Creature = w.creatures[cid]
			if c2 != null and is_instance_valid(c2) and bool(c2.def.mount):
				pick = c2
				break
	print("montaria: ", str(pick.def.id) if pick != null else "nenhuma")
	if pick != null:
		pick.tamed = true
		pick.saddled = true
		pick.refresh_saddle()
		w.player.global_position = pick.global_position + Vector3(0, 1.0, 3.0)
		w.mount(pick)
		for i in 90:
			await get_tree().process_frame
		w.player.first_person = false
		w.player.apply_view()
		w.player.cam_pivot.rotation.y += 1.57
		for i in 10:
			await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT") if OS.get_environment("SHOT") != "" else "/tmp/mount.png")
	get_tree().quit()
