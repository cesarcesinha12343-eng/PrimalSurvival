extends Node
## Fotos dentro de uma caverna + nº de triângulos/desenhos. godot --path . res://tools/shot_cave.tscn -- /tmp/c indice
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
	var i := int(a[1])
	w.caves._enter(i)
	var lay = w.caves.rooms[i].lay
	var k := 0
	for s in [1, 4, 6]:
		var seg: Array = lay.segs[s]
		var p: Vector2 = seg[0]
		var d: Vector2 = seg[1] - p
		for f in 40:
			w.player.global_position = Vector3(lay.org.x + p.x, lay.org.y + lay.floor_rel(p) + 0.2, lay.org.z + p.y)
			w.player.set("yaw", atan2(-d.x, -d.y))
			w.player.rotation.y = atan2(-d.x, -d.y)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [a[0], k])
		print("DESENHOS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " TRIANGULOS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		k += 1
	# planta vista de cima
	var img := Image.create(360, 450, false, Image.FORMAT_RGB8)
	for y in 450:
		for x in 360:
			var q: Vector2 = Vector2(x - 180, y - 390) / 3.0
			img.set_pixel(x, y, Color(0.85, 0.7, 0.45) if lay.field(q) < 0.0 else Color(0.12, 0.1, 0.09))
	img.save_png(a[0] + "p.png")
	get_tree().quit()
