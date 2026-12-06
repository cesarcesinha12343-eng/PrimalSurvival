class_name VoxelModel
extends RefCounted
## Carrega modelos .vxm pré-assados e os instancia: como peças rígidas (props) ou como UMA malha esquelética (criaturas/jogador).

const DIR := "res://assets/voxel/"
const AOB := [0.5, 0.68, 0.85, 1.0]
const DF := [0.92, 0.92, 1.0, 0.72, 0.82, 0.82]
const DIRS_N := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
static var _cache := {}
static var _skin_cache := {}
static var _mat: StandardMaterial3D

## Pivô de osso com a mesma interface de um Node3D (position/rotation/scale), usado pelo animador.
class BonePivot extends RefCounted:
	var skel: Skeleton3D
	var idx := 0
	var _pos := Vector3.ZERO
	var _rot := Vector3.ZERO
	var _scl := Vector3.ONE
	var position: Vector3:
		get: return _pos
		set(v):
			_pos = v
			skel.set_bone_pose_position(idx, v)
	var rotation: Vector3:
		get: return _rot
		set(v):
			_rot = v
			skel.set_bone_pose_rotation(idx, Quaternion.from_euler(v))
	var scale: Vector3:
		get: return _scl
		set(v):
			_scl = v
			skel.set_bone_pose_scale(idx, v)

static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.92
		_mat.metallic_specular = 0.12
		_mat.rim_enabled = true
		_mat.rim = 0.45
		_mat.rim_tint = 0.55
	return _mat

## Preenche os arrays de uma lista de faces. Se bone >= 0, escreve também ossos/pesos.
static func _fill(faces: PackedInt32Array, vs: float, org: Vector3, pal: PackedColorArray, off: Vector3, base_f: int, verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, idxs: PackedInt32Array, bones: PackedInt32Array, weights: PackedFloat32Array, bone: int) -> void:
	var n := faces.size() / 2
	for k in n:
		var f := base_f + k
		var a := faces[k * 2]
		var b := faces[k * 2 + 1]
		var base := Vector3(a & 1023, (a >> 10) & 1023, (a >> 20) & 1023)
		var d := b & 7
		var col: Color = pal[(b >> 3) & 255]
		var shf := 0.72 + 0.56 * float((b >> 11) & 255) / 255.0
		var ao := (b >> 19) & 255
		var nrm := Vector3(DIRS_N[d])
		var corners: Array = VoxelGrid.CORNERS[d]
		for v in 4:
			var m: float = shf * DF[d] * AOB[(ao >> (v * 2)) & 3]
			var vi := f * 4 + v
			verts[vi] = off + org + (base + Vector3(corners[v])) * vs
			norms[vi] = nrm
			cols[vi] = Color(minf(col.r * m, 1.0), minf(col.g * m, 1.0), minf(col.b * m, 1.0), 1.0)
			if bone >= 0:
				bones[vi * 4] = bone
				weights[vi * 4] = 1.0
		var o := f * 4
		idxs[f * 6] = o
		idxs[f * 6 + 1] = o + 1
		idxs[f * 6 + 2] = o + 2
		idxs[f * 6 + 3] = o
		idxs[f * 6 + 4] = o + 2
		idxs[f * 6 + 5] = o + 3

static func _make_mesh(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, idxs: PackedInt32Array, bones: PackedInt32Array, weights: PackedFloat32Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if verts.size() == 0:
		return mesh
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idxs
	if bones.size() > 0:
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, material())
	return mesh

static func _mesh_sm(sm: Dictionary) -> ArrayMesh:
	return _make_mesh(sm.v, sm.n, sm.c, sm.i, PackedInt32Array(), PackedFloat32Array())

static func build_mesh(faces: PackedInt32Array, vs: float, org: Vector3, pal: PackedColorArray) -> ArrayMesh:
	var n := faces.size() / 2
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idxs := PackedInt32Array()
	verts.resize(n * 4)
	norms.resize(n * 4)
	cols.resize(n * 4)
	idxs.resize(n * 6)
	_fill(faces, vs, org, pal, Vector3.ZERO, 0, verts, norms, cols, idxs, PackedInt32Array(), PackedFloat32Array(), -1)
	return _make_mesh(verts, norms, cols, idxs, PackedInt32Array(), PackedFloat32Array())

## Retorna {"ok", "parts": [{name, parent, pivot, vs, org, pal, faces}], "tris": int}
static func load_def(model: String) -> Dictionary:
	if _cache.has(model):
		return _cache[model]
	var out := {"ok": false, "parts": [], "tris": 0}
	var path := DIR + model + ".vxm"
	if not FileAccess.file_exists(path):
		push_warning("Modelo voxel ausente: " + path)
		_cache[model] = out
		return out
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "VXM1":
		_cache[model] = out
		return out
	var n := f.get_32()
	for i in n:
		var part := {}
		part.name = f.get_pascal_string()
		part.parent = f.get_pascal_string()
		part.pivot = Vector3(f.get_float(), f.get_float(), f.get_float())
		part.vs = f.get_float()
		part.org = Vector3(f.get_float(), f.get_float(), f.get_float())
		var pc := f.get_32()
		var pal := PackedColorArray()
		for c in pc:
			pal.append(Color8(f.get_8(), f.get_8(), f.get_8()))
		part.pal = pal
		var fc := f.get_32()
		part.faces = f.get_buffer(fc * 8).to_int32_array()
		out.tris += fc * 2
		out.parts.append(part)
	f.close()
	out.ok = true
	var sp := DIR + model + ".vsm"
	if FileAccess.file_exists(sp):
		var g := FileAccess.open_compressed(sp, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if g != null and g.get_buffer(4).get_string_from_ascii() == "VSM1":
			var sparts: Array = g.get_var(true)
			var sk: Dictionary = {}
			if sparts.size() == out.parts.size():
				for i in sparts.size():
					out.parts[i]["sm"] = sparts[i]
			sk = g.get_var(true)
			if not sk.is_empty():
				out["sm_skin"] = sk
			g.close()
	_cache[model] = out
	return out

static func single_mesh(model: String) -> Mesh:
	var smooth := SmoothProps.mesh(model)
	if smooth != null:
		return smooth
	var key := "m:" + model
	if _skin_cache.has(key):
		return _skin_cache[key]
	var d := load_def(model)
	var m: Mesh = null
	if d.ok and d.parts.size() > 0:
		var p: Dictionary = d.parts[0]
		m = build_mesh(p.faces, p.vs, p.org, p.pal)
	_skin_cache[key] = m
	return m

## Peças rígidas (um Node3D por parte). Meta "pivots" = {nome: Node3D}.
static func instantiate(model: String, cast_shadow: bool = false) -> Node3D:
	var d := load_def(model)
	var root := Node3D.new()
	root.name = model
	var pivots := {}
	var rest := {}
	for p in d.parts:
		var piv := Node3D.new()
		piv.name = p.name
		piv.position = p.pivot
		var parent: Node3D = pivots.get(p.parent, root)
		parent.add_child(piv)
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh_sm(p.sm) if p.has("sm") else build_mesh(p.faces, p.vs, p.org, p.pal)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(mi)
		pivots[p.name] = piv
		rest[p.name] = p.pivot
	root.set_meta("pivots", pivots)
	root.set_meta("rest", rest)
	return root

static func _skin_data(model: String) -> Dictionary:
	var key := "s:" + model
	if _skin_cache.has(key):
		return _skin_cache[key]
	var d := load_def(model)
	if d.has("sm_skin"):
		var abs0 := []
		var n0 := {}
		for i in d.parts.size():
			var p0: Dictionary = d.parts[i]
			abs0.append((abs0[n0[p0.parent]] if p0.parent != "" else Vector3.ZERO) + p0.pivot)
			n0[p0.name] = i
		var skin0 := Skin.new()
		for i in d.parts.size():
			skin0.add_bind(i, Transform3D(Basis.IDENTITY, -abs0[i]))
		var sk: Dictionary = d.sm_skin
		var out0 := {"mesh": _make_mesh(sk.v, sk.n, sk.c, sk.i, sk.b, sk.w), "skin": skin0}
		_skin_cache[key] = out0
		return out0
	var total := 0
	var abs_p := []
	var name_to_i := {}
	for i in d.parts.size():
		var p: Dictionary = d.parts[i]
		total += p.faces.size() / 2
		abs_p.append((abs_p[name_to_i[p.parent]] if p.parent != "" else Vector3.ZERO) + p.pivot)
		name_to_i[p.name] = i
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idxs := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	verts.resize(total * 4)
	norms.resize(total * 4)
	cols.resize(total * 4)
	idxs.resize(total * 6)
	bones.resize(total * 16)
	weights.resize(total * 16)
	var fo := 0
	for i in d.parts.size():
		var p: Dictionary = d.parts[i]
		_fill(p.faces, p.vs, p.org, p.pal, abs_p[i], fo, verts, norms, cols, idxs, bones, weights, i)
		fo += p.faces.size() / 2
	var skin := Skin.new()
	for i in d.parts.size():
		skin.add_bind(i, Transform3D(Basis.IDENTITY, -abs_p[i]))
	var out := {"mesh": _make_mesh(verts, norms, cols, idxs, bones, weights), "skin": skin}
	_skin_cache[key] = out
	return out

## UMA malha com Skeleton3D (1 draw call). Opcional: malha de baixa resolução além de lod_dist e tinta.
## Meta: "pivots" {nome: BonePivot}, "rest", "skel", "meshes".
static func instantiate_skinned(model: String, cast_shadow: bool = false, lod_model: String = "", lod_dist: float = 0.0, tint: Color = Color.WHITE) -> Node3D:
	var d := load_def(model)
	var sd := _skin_data(model)
	var root := Node3D.new()
	root.name = model
	var skel := Skeleton3D.new()
	root.add_child(skel)
	var idx := {}
	for p in d.parts:
		skel.add_bone(p.name)
		var i := skel.get_bone_count() - 1
		idx[p.name] = i
		if p.parent != "":
			skel.set_bone_parent(i, idx[p.parent])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, p.pivot))
	skel.reset_bone_poses()
	var mat: Material = null
	if tint != Color.WHITE:
		var m := material().duplicate() as StandardMaterial3D
		m.albedo_color = tint
		mat = m
	var meshes := []
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mi := MeshInstance3D.new()
	mi.mesh = sd.mesh
	mi.skin = sd.skin
	mi.extra_cull_margin = 3.0
	mi.cast_shadow = shadow
	if mat != null:
		mi.material_override = mat
	skel.add_child(mi)
	meshes.append(mi)
	if lod_model != "" and lod_dist > 0.0:
		var sd2 := _skin_data(lod_model)
		mi.visibility_range_end = lod_dist
		mi.visibility_range_end_margin = 3.0
		var mi2 := MeshInstance3D.new()
		mi2.mesh = sd2.mesh
		mi2.skin = sd.skin
		mi2.extra_cull_margin = 3.0
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi2.visibility_range_begin = lod_dist
		mi2.visibility_range_begin_margin = 3.0
		if mat != null:
			mi2.material_override = mat
		skel.add_child(mi2)
		meshes.append(mi2)
	var pivots := {}
	var rest := {}
	for p in d.parts:
		var bp := BonePivot.new()
		bp.skel = skel
		bp.idx = idx[p.name]
		bp._pos = p.pivot
		pivots[p.name] = bp
		rest[p.name] = p.pivot
	root.set_meta("pivots", pivots)
	root.set_meta("rest", rest)
	root.set_meta("skel", skel)
	root.set_meta("meshes", meshes)
	return root
