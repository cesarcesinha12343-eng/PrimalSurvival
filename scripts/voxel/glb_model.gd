class_name GlbModel
extends RefCounted
## Carrega os modelos prontos de assets/modelos/<id>.glb no lugar do dino de blocos.
## Vira o modelo para a frente ser +Z (é o que o creature.gd e o resto do jogo esperam: yaw = atan2(d.x, d.z)),
## põe os pés em y=0, escala pelo comprimento da espécie.
## Se o .glb não existir, devolve null (o jogo usa o dino antigo, nunca quebra).

# giro extra por espécie (graus), caso a cabeça saia para o lado errado: preencher conferindo as fotos
const YAW_FIX := {"stegosaurus": 180.0, "spinosaurus": 180.0, "tylosaurus": 180.0, "microraptor": 90.0, "pteranodon": 90.0, "tapejara": 90.0, "wyvern_ice": 90.0}
static var _cache := {}
# modelos que vieram com uma base de exposição colada: fração da altura (de baixo para cima) a recortar
const CUT_BASE := {"allosaurus": 0.075}

static func has(id: String) -> bool:
	return ResourceLoader.exists("res://assets/modelos/%s.glb" % id) or FileAccess.file_exists("res://assets/modelos/%s.glb" % id)

## Remove os triângulos da base redonda (tudo abaixo de frac da altura).
static func _cut_base(n: Node, frac: float) -> void:
	var vs := PackedVector3Array()
	_verts(n, Transform3D.IDENTITY, vs)
	if vs.is_empty():
		return
	var mn := 1e9
	var mx := -1e9
	for v in vs:
		mn = minf(mn, v.y)
		mx = maxf(mx, v.y)
	_cut_node(n, Transform3D.IDENTITY, mn + (mx - mn) * frac)

static func _cut_node(n: Node, xf: Transform3D, ylim: float) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		var old: Mesh = mi.mesh
		var nm := ArrayMesh.new()
		for s in old.get_surface_count():
			var arr: Array = old.surface_get_arrays(s)
			var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or (idx as PackedInt32Array).is_empty():
				continue
			var keep := PackedInt32Array()
			var ii: PackedInt32Array = idx
			for t in range(0, ii.size() - 2, 3):
				var hi := maxf(maxf((xf * vv[ii[t]]).y, (xf * vv[ii[t + 1]]).y), (xf * vv[ii[t + 2]]).y)
				if hi >= ylim:
					keep.append(ii[t]); keep.append(ii[t + 1]); keep.append(ii[t + 2])
			arr[Mesh.ARRAY_INDEX] = keep
			nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			nm.surface_set_material(nm.get_surface_count() - 1, old.surface_get_material(s))
		mi.mesh = nm
	for c in n.get_children():
		var t2 := xf
		if c is Node3D:
			t2 = xf * (c as Node3D).transform
		_cut_node(c, t2, ylim)

## Carrega o modelo: pelo jeito normal (importado) ou, se ainda não importou (só no editor/testes), direto do arquivo.
static func _load_scene(path: String) -> Node3D:
	if ResourceLoader.exists(path):
		var ps = load(path)
		if ps is PackedScene:
			return (ps as PackedScene).instantiate()
	if FileAccess.file_exists(path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(path, st) == OK:
			return doc.generate_scene(st) as Node3D
	return null

static func _verts(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mesh: Mesh = (n as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(s)
			for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				out.append(xf * v)
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		_verts(c, t, out)

## Calcula uma vez por espécie: giro, deslocamento e tamanho original.
static func _measure(id: String, m: Node3D) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var vs := PackedVector3Array()
	_verts(m, Transform3D.IDENTITY, vs)
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)
	for v in vs:
		mn = mn.min(v)
		mx = mx.max(v)
	var sz := mx - mn
	var c := (mn + mx) * 0.5
	var axis := Vector3(1, 0, 0) if sz.x > sz.z else Vector3(0, 0, 1)
	# a cabeça fica do lado onde estão os pontos mais altos (pescoço e cabeça)
	var ys := []
	for v in vs:
		ys.append(v.y)
	ys.sort()
	var ythr: float = ys[int(ys.size() * 0.93)] if ys.size() > 0 else 0.0
	var top := 0.0
	var cnt := 0
	for v in vs:
		if v.y >= ythr:
			top += (v - c).dot(axis)
			cnt += 1
	var d := axis * (1.0 if top / maxf(cnt, 1) >= 0.0 else -1.0)
	var yaw := atan2(d.x, -d.z) + deg_to_rad(float(YAW_FIX.get(id, 0.0)))
	var info := {"yaw": yaw, "center": c, "min_y": mn.y, "long": maxf(sz.x, sz.z), "height": sz.y}
	_cache[id] = info
	return info

## length = comprimento da espécie em metros (data.gd). Devolve null se não houver modelo.
static func build(id: String, length: float, shadows: bool) -> Node3D:
	var path := "res://assets/modelos/%s.glb" % id
	var m: Node3D = _load_scene(path)
	if m == null:
		return null
	if CUT_BASE.has(id):
		_cut_base(m, float(CUT_BASE[id]))
	var info := _measure(id, m)
	var k: float = length / maxf(float(info.long), 0.01)
	var root := Node3D.new()
	var inner := Node3D.new()
	root.add_child(inner)
	inner.add_child(m)
	m.position = Vector3(-info.center.x, -info.min_y, -info.center.z)
	# o jogo inteiro usa a frente em +Z (creature.gd: yaw = atan2(d.x, d.z)); antes os dinos andavam de costas
	inner.rotation.y = float(info.yaw) + PI
	inner.scale = Vector3.ONE * k
	# o giro é em torno do centro: reposiciona o modelo dentro de "inner" antes de escalar
	inner.position = Vector3.ZERO
	_shadows(m, shadows)
	# o animador antigo precisa destes dois dicionários (vazios = não faz nada)
	root.set_meta("pivots", {})
	root.set_meta("rest", {})
	root.set_meta("glb", true)
	root.set_meta("glb_inner", inner)
	root.set_meta("glb_height", float(info.height) * k)
	return root

static func _shadows(n: Node, on: bool) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_shadows(c, on)

## Liga a animação por vértices (pernas, cauda, cabeça, asas...). Chame logo depois do build, com a linha da espécie.
static func configure(root: Node3D, def: Dictionary) -> void:
	if root == null or not root.has_meta("glb_inner"):
		return
	var inner: Node3D = root.get_meta("glb_inner")
	if inner.get_child_count() == 0:
		return
	var m := inner.get_child(0) as Node3D
	var info: Dictionary = _cache.get(str(def.get("id", "")), {})
	if m == null or info.is_empty():
		return
	GlbAnim.apply(root, m, info, def)

## Movimento simples do corpo inteiro enquanto não há ossos: balança ao andar, respira parado.
static func animate(root: Node3D, st: String, spd: float, t: float, phase: float) -> void:
	if not root.has_meta("glb_inner"):
		return
	var inner: Node3D = root.get_meta("glb_inner")
	var h: float = float(root.get_meta("glb_height", 1.0))
	var moving := spd > 0.12
	var bob := 0.0
	var roll := 0.0
	var pitch := 0.0
	if moving:
		bob = absf(sin(phase)) * 0.025 * h
		roll = sin(phase) * 0.035
		pitch = sin(phase * 2.0) * 0.02
	else:
		bob = sin(t * 1.8) * 0.006 * h
		pitch = sin(t * 1.8) * 0.006
	if st == "attack" or st == "roar":
		pitch -= 0.12
	if st == "eat":
		pitch += 0.1
	if st == "hurt":
		pitch -= 0.15
		roll += sin(t * 40.0) * 0.03
	inner.rotation.x = pitch
	inner.rotation.z = roll
	inner.position.y = bob
	GlbAnim.update(root, st, spd, t, phase)
