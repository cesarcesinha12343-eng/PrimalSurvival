extends SceneTree
func _initialize() -> void:
	var out := ["rex", "raptor"]
	var c := VoxelSpecies.catalog()
	for k in c.keys():
		if c[k][0] == "thero":
			out.append(k)
	var all := []
	for n in out:
		all.append_array([n, n + "_h", n + "_p"])
	print("NAMES ", " ".join(all))
	quit()
