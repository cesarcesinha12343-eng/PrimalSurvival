extends SceneTree
## Gera o mapa da ilha (assets/map/island.bin) e um PNG de conferência em /tmp/island.png.
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/map")
	var t0 := Time.get_ticks_msec()
	var g := WorldGen.new(1, false)
	g.save_baked(WorldGen.MAP_PATH)
	print("mapa gerado em %d ms; recursos=%d; arquivo=%d KB" % [Time.get_ticks_msec() - t0, g.res.size() / 7, FileAccess.get_file_as_bytes(WorldGen.MAP_PATH).size() / 1024])
	var img := Image.create(WorldGen.N, WorldGen.N, false, Image.FORMAT_RGB8)
	for cj in WorldGen.N:
		for ci in WorldGen.N:
			var k := cj * WorldGen.N + ci
			var c: Color = WorldGen.BIOME_COL[g.bio[k]]
			var h := g.hgt[k]
			if g.bio[k] == WorldGen.Biome.SEA:
				c = Color(0.1, 0.3, 0.45).lerp(Color(0.02, 0.1, 0.2), clampf(-h / 8.0, 0.0, 1.0))
			else:
				c = c * (0.8 + clampf(h / 70.0, 0.0, 0.35))
			img.set_pixel(ci, cj, c)
	for zn in WorldGen.ZONES:
		for cc in WorldGen.ZONES[zn][2]:
			var cx := int(cc.x / WorldGen.CELL)
			var cz := int(cc.y / WorldGen.CELL)
			for a in 90:
				var ang := TAU * float(a) / 90.0
				var px := cx + int(cos(ang) * cc.z / WorldGen.CELL)
				var pz := cz + int(sin(ang) * cc.z / WorldGen.CELL)
				if px >= 0 and pz >= 0 and px < WorldGen.N and pz < WorldGen.N:
					img.set_pixel(px, pz, Color(1, 1, 1))
	img.save_png("/tmp/island.png")
	var cnt := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	for i in WorldGen.N * WorldGen.N:
		cnt[g.bio[i]] += 1
	print("biomas: ", cnt, "  spawn=", g.spawn_point())
	quit()
