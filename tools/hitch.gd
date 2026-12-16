extends Node
## Mede travadas ao andar: caminha em linha reta e lista os quadros lentos. godot --headless --path . res://tools/hitch.tscn -- x z dx dz
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.menu == null:
		await get_tree().process_frame
	main._begin(false)
	while not main.in_game:
		await get_tree().process_frame
	var w: World = main.world
	var p := Vector3(float(a[0]), 0, float(a[1]))
	var dir := Vector3(float(a[2]), 0, float(a[3])).normalized()
	for f in 120:
		w.player.global_position = Vector3(p.x, w.gen.height_at(p.x, p.z) + 0.5, p.z)
		await get_tree().process_frame
	var spikes := []
	var worst := 0.0
	var n := 0
	var tot := 0.0
	for f in 900:
		p += dir * 9.0 / 60.0   # 9 m/s (corrida)
		w.player.global_position = Vector3(p.x, w.gen.height_at(p.x, p.z) + 0.5, p.z)
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		tot += ms
		n += 1
		worst = maxf(worst, ms)
		if ms > 40.0:
			spikes.append("%d:%dms proc=%d fis=%d nos=%d mem=%dMB @%d,%d" % [f, ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, p.x, p.z])
	print("FIM f", Engine.get_process_frames()); print("MEDIA ", snappedf(tot / n, 0.1), " ms; PIOR ", snappedf(worst, 0.1), " ms; quadros >40ms: ", spikes.size(), " ", spikes.slice(0, 14))
	get_tree().quit()
