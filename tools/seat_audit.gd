extends Node
func _ready() -> void:
	for id in ["raptor", "rex", "stegosaurus", "allosaurus", "mammoth", "triceratops", "parasaur", "pteranodon", "ankylosaurus", "giganotosaurus"]:
		if not Data.species.has(id):
			continue
		var sp: Dictionary = Data.species[id]
		var gid := str(sp.get("base_id", sp.id))
		var m := GlbModel.build(gid, float(sp.length) * float(sp.get("scale", 1.0)), false)
		if m == null:
			continue
		add_child(m)
		await get_tree().process_frame
		var fit := GlbModel.saddle_fit(m, gid, str(sp.kind) == "thero")
		var h := float(m.get_meta("glb_height", 0.0))
		print("%s altura_modelo=%.2f seat_def=%s sela_pos=%s" % [id, h, str(sp.seat), str(fit.get("pos", "?"))])
		m.queue_free()
	get_tree().quit()
