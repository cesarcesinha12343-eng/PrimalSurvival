class_name GlbRig
extends RefCounted
## Cria um esqueleto (Skeleton3D) automático para os modelos .glb, com OS MESMOS NOMES de ossos em todos:
## root, hips, spine1..3, neck1..3, head, jaw, tail1..5; bípedes: thigh_L/R, shin_L/R, foot_L/R, arm_L/R;
## quadrúpedes: thigh/shin/foot (traseiras) e upperarm/forearm/hand (dianteiras); aquáticos: só coluna.
## O modelo é "assado" no espaço do jogo: frente = -Z, pés em y=0, tamanho em metros.
## Os pesos (quanto cada ponto da malha segue cada osso) vêm da distância até o osso mais próximo.

const BIPED := ["allosaurus", "baryonyx", "carcharodontosaurus", "carnotaurus", "ceratosaurus", "compy", "deinocheirus", "deinonychus", "dilophosaur", "eoraptor", "feathered_raptor", "giganotosaurus", "iguanodon", "microraptor", "ornitholestes", "parasaur", "raptor", "rex", "spinosaurus", "tarbosaurus", "terror_bird", "therizinosaur", "troodon", "utahraptor", "yutyrannus", "ground_sloth", "megatherium"]
const QUAD := ["ankylosaurus", "centrosaurus", "cave_bear", "direwolf", "einiosaurus", "kosmoceratops", "mammoth", "nodosaurus", "pachyrhinosaurus", "paraceratherium", "smilodon", "stegosaurus", "triceratops", "woolly_rhino"]
const LONGNECK := ["brachiosaurus", "brontosaurus", "diplodocus", "mamenchisaurus", "nigersaurus", "titanosaur"]
const SWIM := ["basilosaurus", "elasmosaurus", "helicoprion", "ichthyosaurus", "kronosaurus", "liopleurodon", "mosasaurus", "plesiosaurus", "shonisaurus", "tylosaurus"]

static var _cache := {}
static var save_baked := false      # a ferramenta tools/bake_rig.gd liga isto para gravar os ossos em arquivo
static var force_analyze := false

static func kind_of(id: String) -> String:
	if BIPED.has(id):
		return "biped"
	if QUAD.has(id):
		return "quad"
	if LONGNECK.has(id):
		return "longneck"
	if SWIM.has(id):
		return "swim"
	return ""

static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 < 1e-9 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Constrói (e guarda) os dados do esqueleto e as malhas com pesos para esta espécie.
static func _analyze(kind: String, items: Array, all: PackedVector3Array) -> Dictionary:
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)
	for v in all:
		mn = mn.min(v)
		mx = mx.max(v)
	var H := mx.y - mn.y
	var L := mx.z - mn.z
	var z0 := mx.z   # cauda
	# 2) linha da coluna (centro da metade de cima de cada fatia)
	var ns := 40
	var cx := PackedFloat32Array()
	var cy := PackedFloat32Array()
	cx.resize(ns)
	cy.resize(ns)
	for s in ns:
		var za := mn.z + L * float(s) / float(ns)
		var zb := mn.z + L * float(s + 1) / float(ns)
		var ymin := 1e9
		var ymax := -1e9
		for v in all:
			if v.z >= za and v.z < zb:
				ymin = minf(ymin, v.y)
				ymax = maxf(ymax, v.y)
		var sx := 0.0
		var sy := 0.0
		var cnt := 0
		if ymax > ymin:
			var ym := (ymin + ymax) * 0.5
			for v in all:
				if v.z >= za and v.z < zb and v.y >= ym:
					sx += v.x
					sy += v.y
					cnt += 1
		if cnt > 0:
			cx[s] = sx / float(cnt)
			cy[s] = sy / float(cnt)
		else:
			cx[s] = cx[s - 1] if s > 0 else 0.0
			cy[s] = cy[s - 1] if s > 0 else H * 0.5
	for pass_i in 2:
		for s in range(1, ns - 1):
			cy[s] = (cy[s - 1] + cy[s] + cy[s + 1]) / 3.0
			cx[s] = (cx[s - 1] + cx[s] + cx[s + 1]) / 3.0
	# curva c(t): t=0 cauda, t=1 focinho
	var curve := func(t: float) -> Vector3:
		var tt := clampf(t, 0.0, 1.0)
		var z := z0 - tt * L
		var f := clampf((z - mn.z) / L * float(ns) - 0.5, 0.0, float(ns - 1))
		var i0 := int(floor(f))
		var i1 := mini(i0 + 1, ns - 1)
		var w := f - float(i0)
		return Vector3(lerpf(cx[i0], cx[i1], w), lerpf(cy[i0], cy[i1], w), z)
	# 3) posições dos ossos da coluna por tipo
	var th := 0.42
	var ts := [0.47, 0.53, 0.59, 0.65]
	var tn := [0.65, 0.72, 0.79, 0.86]
	var tshoulder := 0.62
	if kind == "quad" or kind == "swim":
		th = 0.30
		ts = [0.30, 0.42, 0.54, 0.64]
		tn = [0.64, 0.74, 0.82, 0.88]
		tshoulder = 0.68
	elif kind == "longneck":
		th = 0.34
		ts = [0.34, 0.40, 0.46, 0.52]
		tn = [0.52, 0.66, 0.80, 0.92]
		tshoulder = 0.50
	if kind == "swim":
		th = 0.40
	var bones: Array = []   # {n, p, a, b}
	var add := func(n: String, parent: String, a: Vector3, b: Vector3) -> void:
		var pi := -1
		for i in bones.size():
			if bones[i].n == parent:
				pi = i
		bones.append({"n": n, "p": pi, "a": a, "b": b})
	var hipsp: Vector3 = curve.call(th)
	add.call("root", "", Vector3(hipsp.x, 0.0, hipsp.z), Vector3(hipsp.x, hipsp.y * 0.5, hipsp.z))
	add.call("hips", "root", hipsp, curve.call(ts[0] if ts[0] > th else th + 0.04))
	var sp: Array = [th, ts[1], ts[2], ts[3]] if ts[0] <= th else [ts[0], ts[1], ts[2], ts[3]]
	if kind == "biped":
		sp = [0.47, 0.53, 0.59, 0.65]
	add.call("spine1", "hips", curve.call(sp[0]), curve.call(sp[1]))
	add.call("spine2", "spine1", curve.call(sp[1]), curve.call(sp[2]))
	add.call("spine3", "spine2", curve.call(sp[2]), curve.call(sp[3]))
	add.call("neck1", "spine3", curve.call(tn[0]), curve.call(tn[1]))
	add.call("neck2", "neck1", curve.call(tn[1]), curve.call(tn[2]))
	add.call("neck3", "neck2", curve.call(tn[2]), curve.call(tn[3]))
	add.call("head", "neck3", curve.call(tn[3]), curve.call(1.0))
	var hj: Vector3 = curve.call(tn[3] + (1.0 - tn[3]) * 0.35)
	add.call("jaw", "head", hj - Vector3(0, (mx.y - mn.y) * 0.02, 0), curve.call(1.0) - Vector3(0, (mx.y - mn.y) * 0.04, 0))
	var tparent := "hips"
	var tj := [th, th * 0.82, th * 0.62, th * 0.42, th * 0.22, 0.0]
	for i in 5:
		add.call("tail%d" % (i + 1), tparent, curve.call(tj[i]), curve.call(tj[i + 1]))
		tparent = "tail%d" % (i + 1)
	# 4) pernas e braços pelo formato real (centro dos pontos em cada altura)
	if kind != "swim":
		var zh: float = hipsp.z
		var zs: float = (curve.call(tshoulder) as Vector3).z
		for sxn in [-1.0, 1.0]:
			var side := "L" if sxn < 0.0 else "R"
			var yh: float = hipsp.y * 0.88
			var rear := _leg(all, sxn, zh, L * 0.11, [yh, H * 0.36, H * 0.12, H * 0.02], H)
			add.call("thigh_" + side, "hips", rear[0], rear[1])
			add.call("shin_" + side, "thigh_" + side, rear[1], rear[2])
			add.call("foot_" + side, "shin_" + side, rear[2], rear[3])
			if kind == "biped":
				var sh: Vector3 = curve.call(tshoulder)
				var ax: float = _side_x(all, sxn, zs, L * 0.10, H * 0.45, H * 0.8)
				var a0 := Vector3(ax, sh.y - H * 0.04, sh.z)
				add.call("arm_" + side, "spine3", a0, a0 + Vector3(sxn * H * 0.02, -H * 0.16, -L * 0.05))
			else:
				var ys: float = (curve.call(tshoulder) as Vector3).y * 0.9
				var fr := _leg(all, sxn, zs, L * 0.10, [ys, H * 0.36, H * 0.12, H * 0.02], H)
				add.call("upperarm_" + side, "spine3", fr[0], fr[1])
				add.call("forearm_" + side, "upperarm_" + side, fr[1], fr[2])
				add.call("hand_" + side, "forearm_" + side, fr[2], fr[3])
	var soft := L * 0.015
	var bnb := PackedByteArray()
	var wtb := PackedByteArray()
	for it in items:
		var vs: PackedVector3Array = it.verts
		for vi in vs.size():
			var p := vs[vi]
			var best: Array = []
			for bj in bones.size():
				if bones[bj].n == "root":
					continue
				best.append([_seg_dist(p, bones[bj].a, bones[bj].b), bj])
			best.sort_custom(func(x, y): return x[0] < y[0])
			var tot := 0.0
			var ws := [0.0, 0.0, 0.0, 0.0]
			for q in 4:
				ws[q] = 1.0 / pow(best[q][0] + soft, 3.0)
				tot += ws[q]
			for q in 4:
				bnb.append(int(best[q][1]))
				wtb.append(int(round(255.0 * ws[q] / tot)))
	return {"bones": bones, "bn": bnb, "wt": wtb}

## Constrói (e guarda) os dados do esqueleto e as malhas com pesos para esta espécie.
static func data_for(id: String, m: Node3D, yaw: float, offset: Vector3, k: float) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var kind := kind_of(id)
	if kind == "":
		return {}
	var rot := Basis(Vector3.UP, yaw)
	var items: Array = []
	_collect(m, Transform3D.IDENTITY, rot, offset, k, items)
	if items.is_empty():
		return {}
	var path := "res://assets/modelos_rig/%s.res" % id
	var bones: Array
	var bnb: PackedByteArray
	var wtb: PackedByteArray
	if ResourceLoader.exists(path) and not force_analyze:
		var rd = load(path)
		bones = rd.bones
		bnb = rd.bone_idx
		wtb = rd.bone_wt
	else:
		var all := PackedVector3Array()
		for it in items:
			all.append_array(it.verts)
		var res := _analyze(kind, items, all)
		bones = res.bones
		bnb = res.bn
		wtb = res.wt
		if save_baked:
			DirAccess.make_dir_recursive_absolute("res://assets/modelos_rig")
			var rd2 := RigData.new()
			rd2.bones = bones
			rd2.bone_idx = bnb
			rd2.bone_wt = wtb
			ResourceSaver.save(rd2, path, ResourceSaver.FLAG_COMPRESS)
	var H := 0.0
	var L := 0.0
	var mnv := Vector3(1e9, 1e9, 1e9)
	var mxv := Vector3(-1e9, -1e9, -1e9)
	for it in items:
		for v in it.verts:
			mnv = mnv.min(v)
			mxv = mxv.max(v)
	H = mxv.y - mnv.y
	L = mxv.z - mnv.z
	var bi := {}
	for i in bones.size():
		bi[bones[i].n] = i
	var skin := Skin.new()
	for i in bones.size():
		skin.add_bind(i, Transform3D(Basis.IDENTITY, bones[i].a).affine_inverse())
		skin.set_bind_name(i, bones[i].n)
	var meshes: Array = []
	var off := 0
	for it in items:
		var vs: PackedVector3Array = it.verts
		var bn := PackedInt32Array()
		var wt := PackedFloat32Array()
		bn.resize(vs.size() * 4)
		wt.resize(vs.size() * 4)
		for vi in vs.size() * 4:
			bn[vi] = bnb[off * 4 + vi]
			wt[vi] = float(wtb[off * 4 + vi]) / 255.0
		off += vs.size()
		var arr: Array = it.arrays
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = it.normals
		arr[Mesh.ARRAY_BONES] = bn
		arr[Mesh.ARRAY_WEIGHTS] = wt
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(0, it.material)
		meshes.append(am)
	var out := {"bones": bones, "index": bi, "skin": skin, "meshes": meshes, "kind": kind, "H": H, "L": L}
	_cache[id] = out
	return out

## Lê todas as superfícies do modelo e as converte para o espaço do jogo.
static func _collect(n: Node, xf: Transform3D, rot: Basis, off: Vector3, k: float, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mesh: Mesh = (n as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(s)
			var src: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nsrc = arr[Mesh.ARRAY_NORMAL]
			var vs := PackedVector3Array()
			var ns := PackedVector3Array()
			vs.resize(src.size())
			for i in src.size():
				vs[i] = (rot * (xf * src[i] + off)) * k
			if nsrc != null:
				ns.resize(src.size())
				for i in src.size():
					ns[i] = (rot * (xf.basis * (nsrc as PackedVector3Array)[i])).normalized()
			var mat: Material = mesh.surface_get_material(s)
			if mat == null and (n as MeshInstance3D).material_override != null:
				mat = (n as MeshInstance3D).material_override
			out.append({"verts": vs, "normals": ns, "arrays": arr, "material": mat})
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		_collect(c, t, rot, off, k, out)

## Centro dos pontos de um lado em cada altura (4 alturas) ao redor de uma posição z.
static func _leg(all: PackedVector3Array, sxn: float, zc: float, win: float, ys: Array, H: float) -> Array:
	var res: Array = []
	var last := Vector3(sxn * H * 0.1, 0.0, zc)
	for y in ys:
		var sx := 0.0
		var sz := 0.0
		var c := 0
		var band := H * 0.05
		for v in all:
			if absf(v.y - float(y)) < band and v.x * sxn > 0.0 and absf(v.z - zc) < win:
				sx += v.x
				sz += v.z
				c += 1
		if c > 3:
			last = Vector3(sx / float(c), float(y), sz / float(c))
		else:
			last = Vector3(last.x, float(y), last.z)
		res.append(last)
	return res

static func _side_x(all: PackedVector3Array, sxn: float, zc: float, win: float, y0: float, y1: float) -> float:
	var m := 0.0
	var c := 0
	for v in all:
		if v.y > y0 and v.y < y1 and v.x * sxn > 0.0 and absf(v.z - zc) < win:
			m = maxf(m, absf(v.x))
			c += 1
	return sxn * (m * 0.75 if c > 3 else 0.2)

## Monta o nó final: root -> Skeleton3D -> malhas com pele. Devolve null se não houver esqueleto para esta espécie.
static func build(id: String, m: Node3D, yaw: float, offset: Vector3, k: float, shadows: bool) -> Node3D:
	var d := data_for(id, m, yaw, offset, k)
	if d.is_empty():
		return null
	var root := Node3D.new()
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	root.add_child(sk)
	for b in d.bones:
		sk.add_bone(b.n)
	for i in d.bones.size():
		var b: Dictionary = d.bones[i]
		sk.set_bone_parent(i, int(b.p))
		var parent_a := Vector3.ZERO if int(b.p) < 0 else (d.bones[int(b.p)].a as Vector3)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, (b.a as Vector3) - parent_a))
	sk.reset_bone_poses()
	for am in d.meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.skin = d.skin
		mi.skeleton = NodePath("..")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.5
		sk.add_child(mi)
	root.set_meta("skeleton", sk)
	root.set_meta("bone_index", d.index)
	root.set_meta("rig_kind", d.kind)
	root.set_meta("glb_height", float(d.H))
	root.set_meta("pivots", {})
	root.set_meta("rest", {})
	root.set_meta("glb", true)
	return root
