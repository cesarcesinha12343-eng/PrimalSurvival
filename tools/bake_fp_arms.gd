extends Node
## Grava os braços 1ª pessoa (mesh pronto) em assets/characters/fp_arms_m.res e fp_arms_f.res.
## Assim o celular só CARREGA o arquivo, em vez de recortar a malha do corpo na hora (isso pode falhar no celular).
## Uso: godot --headless --path . res://tools/bake_fp_arms.tscn
func _ready() -> void:
	for sex in ["m", "f"]:
		var src := GlbHuman.body_mesh_source(sex)
		var am: ArrayMesh = GlbHuman._make_arms_runtime(sex, src)
		var path := "res://assets/characters/fp_arms_%s.res" % sex
		var err := ResourceSaver.save(am, path, ResourceSaver.FLAG_COMPRESS)
		print(sex, " -> ", path, " erro=", err, " superficies=", am.get_surface_count())
	get_tree().quit()
