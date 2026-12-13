extends Node
## Todo bicho montável: sela encaixada e perfil de subida sensato (altura, duração, agachar). godot --headless res://tests/test_mount_profiles.tscn
func _ready() -> void:
	GameSession.apply_preset("batata")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_mp", false)
	for i in 20:
		await get_tree().process_frame
	var fails := 0
	var n := 0
	for sid in Data.species:
		var sp: Dictionary = Data.species[sid]
		if not bool(sp.get("mount", false)):
			continue
		var c: Creature = w.spawn_creature(str(sid), 5, w.player.global_position + Vector3(8, 0, 8))
		if c == null:
			continue
		c.tamed = true
		c.saddled = true
		c.refresh_saddle()
		await get_tree().process_frame
		var pr: Dictionary = c.mount_profile()
		var seat_h: float = c.seat_global().y - c.global_position.y
		n += 1
		print("MONTA %s altura=%.1f dur=%.1fs agacha=%.2f sela_acima_do_chao=%.1f" % [sid, pr.height, pr.dur, pr.crouch, seat_h])
		if seat_h < -0.2 or seat_h > 14.0 or float(pr.dur) > 2.5:
			fails += 1
			print("  FAIL ", sid)
		c.queue_free()
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails, " (", n, " montarias)")
	get_tree().quit()
