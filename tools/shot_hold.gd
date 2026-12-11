extends Node
## Testa várias poses do item na mão em 1ª pessoa e junta num quadro só. MODEL=tool_club VARS="px,py,pz,rx,ry,rz;..." SHOT=/tmp/x.png
func _ready() -> void:
	GameSession.settings.touch = true
	GameSession.apply_preset("leve")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_hold", false)
	w.player.first_person = true
	w.player.apply_view()
	var model := OS.get_environment("MODEL") if OS.get_environment("MODEL") != "" else "tool_club"
	w.player.set_held(model)
	var vars: PackedStringArray = OS.get_environment("VARS").split(";")
	var tiles: Array[Image] = []
	for v in vars:
		var p := v.split(",")
		if v == "game":
			for i in 6:
				await get_tree().process_frame
			tiles.append(get_viewport().get_texture().get_image().get_region(Rect2i(0, 120, 1280, 600)))
			continue
		var it: Node3D = w.player.fp_held
		var left := model == "tool_bow"
		var att: Node3D = w.player.fp_rig.get_meta("hand_l" if left else "hand_r")
		it.get_parent().remove_child(it)
		att.add_child(it)
		it.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		it.rotation = Vector3(deg_to_rad(float(p[3])), deg_to_rad(float(p[4])), deg_to_rad(float(p[5])))
		for i in 6:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		tiles.append(img.get_region(Rect2i(0, 120, 1280, 600)))
	var cols := 2
	var tw := 640
	var th := 300
	var sheet := Image.create(tw * cols, th * ((tiles.size() + 1) / cols), false, Image.FORMAT_RGB8)
	for i in tiles.size():
		var t := tiles[i]
		t.convert(Image.FORMAT_RGB8)
		t.resize(tw, th)
		sheet.blit_rect(t, Rect2i(0, 0, tw, th), Vector2i((i % cols) * tw, (i / cols) * th))
	sheet.save_png(OS.get_environment("SHOT"))
	get_tree().quit()
