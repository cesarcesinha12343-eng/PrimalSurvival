extends SceneTree
## Assa o mundo: lê o arquivo cru de tools/map_ref/make_map.py, gera árvores/pedras e grava assets/map/island.bin (comprimido).
## Uso: godot --headless --path . --script res://tools/bake_world.gd -- /caminho/island_base.raw
func _initialize() -> void:
	var raw: String = OS.get_cmdline_user_args()[0]
	var t0 := Time.get_ticks_msec()
	var g := WorldGen.new(1, false, raw)
	g.res = g.gen_resources()
	DirAccess.make_dir_recursive_absolute("res://assets/map")
	g.save_baked(WorldGen.MAP_PATH)
	print("MUNDO ASSADO: ", g.res.size() / 7, " recursos em ", Time.get_ticks_msec() - t0, " ms; spawn ", g.spawn_point())
	quit()
