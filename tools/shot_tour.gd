extends Node
## Várias fotos numa só abertura: godot --path . res://tools/shot_tour.tscn -- /tmp/t "x,z,yaw" ...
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
	var falls: Array = w.valguero_scenery.waterfalls
	var n: int = w.valguero_scenery.island_falls
	if n > 0:
		var t: Vector3 = falls[falls.size() - n]
		var d: Vector2 = w.valguero_scenery.waterfall_dirs[falls.size() - n]
		var p: Vector2 = Vector2(t.x, t.z) + d * 34.0
		a.append("%f,%f,%f" % [p.x, p.y, rad_to_deg(atan2(d.x, d.y))])
	for k in range(1, a.size()):
		var p := a[k].split(",")
		var x := float(p[0])
		var z := float(p[1])
		if p[0] == "tree":   # "tree,N,yaw": fica ao lado da N-ésima árvore (para ver floresta)
			var c := 0
			for i in w.field.count:
				if w.field.rtype[i] == 0:
					c += 1
					if c == int(p[1]):
						x = w.field.rpos[i].x - 14.0
						z = w.field.rpos[i].z
						break
			p[1] = "0"
		for f in 90:
			w.pd.hp = 100.0
			w.player.global_position = Vector3(x, maxf(w.gen.height_at(x, z), 0.0) + 0.5, z)
			w.player.set("yaw", deg_to_rad(float(p[p.size() - 1])))
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [a[0], k])
	get_tree().quit()
