class_name GlbModel
extends RefCounted
## Carrega os modelos prontos de assets/modelos/<id>.glb no lugar do dino de blocos.
## Vira o modelo para a frente ser -Z, põe os pés em y=0, escala pelo comprimento da espécie.
## Se o .glb não existir, devolve null (o jogo usa o dino antigo, nunca quebra).

# giro extra por espécie (graus), caso a cabeça saia para o lado errado: preencher conferindo as fotos
const YAW_FIX := {"stegosaurus": 180.0}
static var _cache := {}

static func has(id: String) -> bool:
	return ResourceLoader.exists("res://assets/modelos/%s.glb" % id)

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
	if not ResourceLoader.exists(path):
		return null
	var ps = load(path)
	if not (ps is PackedScene):
		return null
	var m: Node3D = (ps as PackedScene).instantiate()
	var info := _measure(id, m)
	var k: float = length / maxf(float(info.long), 0.01)
	var root := Node3D.new()
	var inner := Node3D.new()
	root.add_child(inner)
	inner.add_child(m)
	m.position = Vector3(-info.center.x, -info.min_y, -info.center.z)
	inner.rotation.y = float(info.yaw)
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
