extends SceneTree
## Gera todos os modelos voxel (.vxm) em res://assets/voxel. Uso:
##   godot --headless --path . --script res://tools/bake_voxels.gd [-- nome1 nome2 ...]
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/voxel")
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var total := 0
	for n in VoxelSpecies.all_names():
		if only.size() > 0 and not only.has(n):
			continue
		var t0 := Time.get_ticks_msec()
		var sp := VoxelSpecies.make(n)
		var info := sp.bake("res://assets/voxel/%s.vxm" % n)
		total += int(info.bytes)
		print("%-12s partes=%2d faces=%6d  %6.1f KB  %5.1fs" % [n, info.parts, info.faces, info.bytes / 1024.0, (Time.get_ticks_msec() - t0) / 1000.0])
	print("TOTAL: %.1f KB" % [total / 1024.0])
	quit()
