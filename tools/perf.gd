extends Node
## Mede desenhos/triângulos por parte do mundo. godot --path . res://tools/perf.tscn -- qualidade x z
func _info() -> Array:
	for i in 4:
		await get_tree().process_frame
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.menu == null:
		await get_tree().process_frame
	GameSession.apply_preset(a[0]) if GameSession.has_method("apply_preset") else null
	main._begin(false)
	while not main.in_game:
		await get_tree().process_frame
	var w: World = main.world
	var x := float(a[1])
	var z := float(a[2])
	for f in 200:
		w.pd.hp = 100.0
		w.player.global_position = Vector3(x, maxf(w.gen.height_at(x, z), 0.0) + 0.5, z)
		await get_tree().process_frame
	var t: Array = await _info()
	print("TOTAL draws=", t[0], " tris=", t[1], " criaturas=", w.creatures.size(), " cpu_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " fis_ms=", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1))
	for c in w.get_children():
		if c is Node3D and c.visible and c != w.player:
			c.visible = false
			var r: Array = await _info()
			c.visible = true
			var n := str(c.name) + " " + (str(c.get_script().resource_path.get_file()) if c.get_script() else c.get_class())
			if t[0] - r[0] > 2 or t[1] - r[1] > 3000:
				print("  ", n, ": draws=", t[0] - r[0], " tris=", t[1] - r[1])
	get_tree().quit()
