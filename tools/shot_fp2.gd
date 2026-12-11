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
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("SHOT") if OS.get_environment("SHOT") != "" else "/tmp/fp_rest.png")
	print("fp node: ", w.player.fp, " visible=", w.player.fp.visible if w.player.fp else "x", " rig=", w.player.fp_rig, " armR=", w.player.fp_arms["armR"])
	get_tree().quit()
