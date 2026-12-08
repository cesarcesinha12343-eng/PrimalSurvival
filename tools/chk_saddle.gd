extends SceneTree
func _initialize() -> void:
	var lens := {"rex": 12.0, "triceratops": 8.0, "stegosaurus": 8.0, "megatherium": 5.0, "mammoth": 7.0, "smilodon": 2.8}
	for id in lens.keys():
		var m: Node3D = GlbModel.build(id, lens[id], false)
		var f := GlbModel.saddle_fit(m, id, id == "rex")
		print(id, " pos=", f.get("pos"), " w=", snappedf(f.get("width", 0), 0.01), " pitch=", snappedf(f.get("pitch", 0), 0.01), " L=", snappedf(f.get("body_len", 0), 0.1), " H=", snappedf(f.get("height", 0), 0.1))
	quit()
