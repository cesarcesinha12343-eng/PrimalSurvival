extends SceneTree
## Gera os arquivos .vsm (malhas suaves) das criaturas, ferramentas e mãos. Uso:
##   godot --headless --path . --script res://tools/bake_smooth.gd [-- nome1 nome2 ...]
const DIR := "res://assets/voxel/"
const SUF := ["_p", "_l", "_f"]

func _initialize() -> void:
	var D = load("res://scripts/core/data.gd").new()
	var species := {}
	for sid in D.species_ids:
		species[str(sid)] = true
		if D.species[sid].has("model"):
			species[str(D.species[sid].model)] = true
	var names: Array = []
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		names = Array(args)
	else:
		var d := DirAccess.open(DIR)
		for f in d.get_files():
			if not f.ends_with(".vxm"):
				continue
			var nm := f.trim_suffix(".vxm")
			var base := nm
			for s in SUF:
				if base.ends_with(s):
					base = base.trim_suffix(s)
			if nm.ends_with("_h"):
				continue
			if species.has(base) or nm.begins_with("tool_") or nm == "fp_arms" or nm == "saddle":
				names.append(nm)
	var total := 0
	for nm in names:
		var t0 := Time.get_ticks_msec()
		var def := VoxelModel.load_def(nm)
		if not def.ok:
			continue
		var base_nm: String = nm
		for sx in SUF:
			base_nm = base_nm.trim_suffix(sx)
		var rigid := not species.has(base_nm)
		var parts := []
		for p in def.parts:
			parts.append(VoxelSmooth.build(p.faces, p.vs, p.org, p.pal, 3 if rigid else 9))
		if not rigid:
			for hi in def.parts.size():
				if str(def.parts[hi].name) == "head":
					VoxelSmooth.add_eyes(parts[hi], (parts[hi].c[0] if parts[hi].c.size() > 0 else Color(0.4, 0.5, 0.4)))
		# malha única já fundida com ossos (criaturas)
		var abs_p := []
		var name_to_i := {}
		for i in def.parts.size():
			var pp: Dictionary = def.parts[i]
			abs_p.append((abs_p[name_to_i[pp.parent]] if pp.parent != "" else Vector3.ZERO) + pp.pivot)
			name_to_i[pp.name] = i
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var ix := PackedInt32Array()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for i in parts.size():
			var sm: Dictionary = parts[i]
			var base_v := v.size()
			for k in sm.v.size():
				v.append(sm.v[k] + abs_p[i])
				bones.append_array([i, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
			n.append_array(sm.n)
			c.append_array(sm.c)
			for t in sm.i:
				ix.append(t + base_v)
		var out := FileAccess.open_compressed(DIR + nm + ".vsm", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		out.store_buffer("VSM1".to_ascii_buffer())
		out.store_var(parts if rigid else [], true)
		out.store_var({} if rigid else {"v": v, "n": n, "c": c, "i": ix, "b": bones, "w": weights}, true)
		out.close()
		total += v.size()
		print("%-28s partes=%2d verts=%6d  %.1fs" % [nm, parts.size(), v.size(), float(Time.get_ticks_msec() - t0) / 1000.0])
	print("TOTAL verts: ", total)
	quit()
