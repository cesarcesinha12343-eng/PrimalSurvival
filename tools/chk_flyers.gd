extends SceneTree
func _initialize() -> void:
	for sid in SmoothFlyer.SP.keys():
		var r: Node3D = SmoothFlyer.build(str(sid), false)
		var tv := 0
		var stack := [r]
		while stack.size() > 0:
			var n: Node = stack.pop_back()
			if n is MeshInstance3D and n.mesh:
				for s in n.mesh.get_surface_count():
					tv += n.mesh.surface_get_array_len(s)
			for c in n.get_children():
				stack.append(c)
		print(sid, " verts=", tv, " pivots=", (r.get_meta("pivots") as Dictionary).keys())
	quit()
