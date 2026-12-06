class_name VoxelSmooth
extends RefCounted
## Transforma as faces de voxels em malha SUAVE (cantos soldados + suavização Taubin + normais arredondadas).
## Calculado offline (tools/bake_smooth.gd); no jogo só se carrega o resultado (arquivo .vsm).

static func build(faces: PackedInt32Array, vs: float, org: Vector3, pal: PackedColorArray, passes: int = 3) -> Dictionary:
	var n := faces.size() / 2
	var map := {}
	var pos := PackedVector3Array()
	var csum := PackedColorArray()
	var idx := PackedInt32Array()
	var ea := PackedInt32Array()
	var eb := PackedInt32Array()
	var face_n := Vector3.ZERO
	var have_n := false
	var first_tri := PackedInt32Array()
	for k in n:
		var a := faces[k * 2]
		var b := faces[k * 2 + 1]
		var base := Vector3i(a & 1023, (a >> 10) & 1023, (a >> 20) & 1023)
		var d := b & 7
		var col: Color = pal[(b >> 3) & 255]
		var shf := 0.72 + 0.56 * float((b >> 11) & 255) / 255.0
		var ao := (b >> 19) & 255
		var corners: Array = VoxelGrid.CORNERS[d]
		var vi := [0, 0, 0, 0]
		for v in 4:
			var L: Vector3i = base + Vector3i(corners[v])
			var key: int = L.x | (L.y << 11) | (L.z << 22)
			var id: int = map.get(key, -1)
			if id < 0:
				id = pos.size()
				map[key] = id
				pos.append(Vector3(L))
				csum.append(Color(0, 0, 0, 0))
			var m: float = shf * VoxelModel.DF[d] * VoxelModel.AOB[(ao >> (v * 2)) & 3]
			var cc := csum[id]
			csum[id] = Color(cc.r + col.r * m, cc.g + col.g * m, cc.b + col.b * m, cc.a + 1.0)
			vi[v] = id
		idx.append_array([vi[0], vi[1], vi[2], vi[0], vi[2], vi[3]])
		ea.append_array([vi[0], vi[1], vi[2], vi[3]])
		eb.append_array([vi[1], vi[2], vi[3], vi[0]])
		if not have_n:
			have_n = true
			face_n = Vector3(VoxelModel.DIRS_N[d])
			first_tri = PackedInt32Array([vi[0], vi[1], vi[2]])
	var vc := pos.size()
	# orientação do triângulo (sentido horário para o Godot): descobre o sinal correto uma vez
	var sign_flip := 1.0
	if have_n:
		var cr := (pos[first_tri[1]] - pos[first_tri[0]]).cross(pos[first_tri[2]] - pos[first_tri[0]])
		sign_flip = 1.0 if cr.dot(face_n) >= 0.0 else -1.0
	# suavização de Taubin (não encolhe o modelo)
	var ne := ea.size()
	for p in passes:
		for lam in [0.6, -0.63]:
			var acc := PackedVector3Array()
			acc.resize(vc)
			var cnt := PackedInt32Array()
			cnt.resize(vc)
			for e in ne:
				var x := ea[e]
				var y := eb[e]
				acc[x] += pos[y]
				acc[y] += pos[x]
				cnt[x] += 1
				cnt[y] += 1
			for i in vc:
				if cnt[i] > 0:
					pos[i] += (acc[i] / float(cnt[i]) - pos[i]) * lam
	# normais suaves
	var nrm := PackedVector3Array()
	nrm.resize(vc)
	var ti := 0
	while ti < idx.size():
		var i0 := idx[ti]
		var i1 := idx[ti + 1]
		var i2 := idx[ti + 2]
		var cr2 := (pos[i1] - pos[i0]).cross(pos[i2] - pos[i0]) * sign_flip
		nrm[i0] += cr2
		nrm[i1] += cr2
		nrm[i2] += cr2
		ti += 3
	var cols := PackedColorArray()
	cols.resize(vc)
	var verts := PackedVector3Array()
	verts.resize(vc)
	for i in vc:
		nrm[i] = nrm[i].normalized() if nrm[i].length() > 0.0001 else Vector3.UP
		var cs := csum[i]
		var inv := 1.0 / maxf(cs.a, 1.0)
		cols[i] = Color(minf(cs.r * inv, 1.0), minf(cs.g * inv, 1.0), minf(cs.b * inv, 1.0), 1.0)
		verts[i] = org + pos[i] * vs
	return {"v": verts, "n": nrm, "c": cols, "i": idx}

static func _sphere(sm: Dictionary, c: Vector3, r: float, col: Color) -> void:
	var base: int = sm.v.size()
	var seg := 10
	var rings := 6
	for j in rings + 1:
		var ph := PI * float(j) / float(rings)
		for k in seg:
			var th := TAU * float(k) / float(seg)
			var d := Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
			sm.v.append(c + d * r)
			sm.n.append(d)
			sm.c.append(col)
	for j in rings:
		for k in seg:
			var a := base + j * seg + k
			var a2 := base + j * seg + (k + 1) % seg
			var b := base + (j + 1) * seg + k
			var b2 := base + (j + 1) * seg + (k + 1) % seg
			sm.i.append_array([a, a2, b2, a, b2, b])

## olhos (branco + pupila), narinas e sobrancelha na cabeça — a malha suavizada perde os detalhes pequenos
static func add_eyes(sm: Dictionary, species_color: Color) -> void:
	if sm.v.size() < 8:
		return
	var mn: Vector3 = sm.v[0]
	var mx: Vector3 = sm.v[0]
	for p in sm.v:
		mn = Vector3(minf(mn.x, p.x), minf(mn.y, p.y), minf(mn.z, p.z))
		mx = Vector3(maxf(mx.x, p.x), maxf(mx.y, p.y), maxf(mx.z, p.z))
	var sz := mx - mn
	var r := clampf(minf(sz.x, sz.y) * 0.08, 0.02, 0.3)
	if sz.x > sz.z * 0.85:
		r *= 0.5  # cabeça com folho/chifres largos: olho proporcional ao crânio
	var ctr := (mn + mx) * 0.5
	for sx in [-1.0, 1.0]:
		var ex: float = ctr.x + sx * sz.x * 0.5 * 0.80
		var ey: float = ctr.y + sz.y * 0.2
		var ez: float = mx.z - sz.z * 0.40
		_sphere(sm, Vector3(ex, ey, ez), r, Color(0.97, 0.97, 0.9))
		_sphere(sm, Vector3(ex + sx * r * 0.28, ey, ez + r * 0.3), r * 0.62, Color(0.04, 0.03, 0.05))
		_sphere(sm, Vector3(ex + sx * r * 0.38, ey + r * 0.2, ez + r * 0.62), r * 0.2, Color(1, 1, 1))
		# narina
		_sphere(sm, Vector3(ctr.x + sx * sz.x * 0.16, ctr.y + sz.y * 0.05, mx.z - sz.z * 0.04), r * 0.3, species_color.darkened(0.55))
