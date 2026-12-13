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
	if pick == null and Data.species.has(want):
		pick = w.spawn_creature(want, 5, w.player.global_position + Vector3(6, 0, 6))
		for i in 20:
			await get_tree().process_frame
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
	if pick != null and OS.get_environment("ARMS") != "":
		var v := OS.get_environment("ARMS").split(",")
		var pl2 := w.player
		pl2.set_physics_process(false)
		(pl2.piv["armL"] as Node3D).rotation = Vector3(float(v[0]), 0, float(v[1]))
		(pl2.piv["armR"] as Node3D).rotation = Vector3(float(v[0]), 0, -float(v[1]))
		(pl2.piv["foreL"] as Node3D).rotation = Vector3(float(v[2]), 0, 0)
		(pl2.piv["foreR"] as Node3D).rotation = Vector3(float(v[2]), 0, 0)
		for i in 6:
			await get_tree().process_frame
	if pick != null:
		var pl := w.player
		print("blend=", pl._mount_blend, " mount=", pl.mount != null, " armL=", (pl.piv["armL"] as Node3D).rotation, " foreL=", (pl.piv["foreL"] as Node3D).rotation, " legL=", (pl.piv["legL"] as Node3D).rotation, " hips=", (pl.piv["hips"] as Node3D).position)
		var sv := pick.visual.get_node_or_null("SaddleVis") as Node3D
		print("sela global=", sv.global_position if sv else "?", " hips global=", (pl.piv["hips"] as Node3D).global_position, " fwd criatura=", pick.global_transform.basis.z, " visual pos=", pick.visual.position, " visual rot=", pick.visual.rotation, " seat meta=", pick.visual.get_meta("saddle_seat", "-"))
		var fwd := pick.global_transform.basis.z
		for mi in pl.rig.find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			var cen := ab.get_center() - (pl.piv["hips"] as Node3D).global_position
			print("corpo ", mi.name, " centro rel quadris: frente=", cen.dot(fwd), " lado=", cen.dot(Vector3.UP.cross(fwd)), " alt=", cen.y, " tam=", ab.size)
		print("rig pos=", pl.rig.global_position, " player pos=", pl.global_position, " seat=", pick.seat_global(), " creature=", pick.global_position, " yaw rig=", pl.rig.rotation.y, " mount yaw=", pick.yaw)
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT") if OS.get_environment("SHOT") != "" else "/tmp/mount.png")
	get_tree().quit()
