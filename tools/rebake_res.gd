extends SceneTree
## Refaz só as árvores/pedras do mapa já assado (terreno igual). godot --headless --path . --script res://tools/rebake_res.gd
func _initialize() -> void:
	var g := WorldGen.new(1, true)
	g.res = g.gen_resources()
	g.save_baked(WorldGen.MAP_PATH)
	print("MUNDO ASSADO: ", g.res.size() / 7, " recursos; spawn ", g.spawn_point())
	quit()
