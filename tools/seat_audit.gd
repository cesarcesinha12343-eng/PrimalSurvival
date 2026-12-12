extends Node
func _ready() -> void:
	for id in "parasaur,gallimimus,raptor,pachyrhinosaurus,iguanodon,kentrosaurus,stegosaurus,triceratops,ankylosaurus,carnotaurus,allosaurus,spinosaurus,therizinosaur,megalosaurus,yutyrannus,rex,giganotosaurus,carcharodontosaurus,utahraptor,morellatops,amargasaurus,argentavis,ceratosaurus,gigantoraptor,concavenator,cryolophosaurus,megaraptor,acrocanthosaurus,pteranodon,quetzal,tapejara,griffin,centrosaurus,einiosaurus,kosmoceratops,nodosaurus,deinocheirus,tarbosaurus,terror_bird,smilodon,cave_bear,ground_sloth,megatherium,mammoth,paraceratherium,woolly_rhino,pterodactyl".split(","):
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
		var py := float((fit.get("pos", Vector3.ZERO) as Vector3).y)
		var wd := float(fit.get("width", 0.0))
		var ln := float(fit.get("len", 0.0))
		print("SEAT %s h=%.2f sela_y=%.2f (%.0f%%) larg=%.2f comp=%.2f" % [id, h, py, 100.0 * py / maxf(h, 0.01), wd, ln])
		m.queue_free()
	get_tree().quit()
