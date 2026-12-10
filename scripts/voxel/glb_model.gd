class_name GlbModel
extends RefCounted
## Carrega os modelos prontos de assets/modelos/<id>.glb no lugar do dino de blocos.
## Vira o modelo para a frente ser +Z (é o que o creature.gd e o resto do jogo esperam: yaw = atan2(d.x, d.z)),
## põe os pés em y=0, escala pelo comprimento da espécie.
## Se o .glb não existir, devolve null (o jogo usa o dino antigo, nunca quebra).

# giro extra por espécie (graus), caso a cabeça saia para o lado errado: preencher conferindo as fotos
const YAW_FIX := {"stegosaurus": 180.0, "spinosaurus": 180.0, "tylosaurus": 180.0, "microraptor": 90.0, "pteranodon": 90.0, "tapejara": 90.0, "wyvern_ice": 90.0, "pterodactyl": -90.0, "meganeura": -90.0, "wyvern_poison": 90.0, "plesiosaurus": -90.0, "shonisaurus": -90.0}
# espécies sem .glb próprio usam o modelo realista PARECIDO (nunca mais o dino de blocos)
const GLB_ALIAS := {"dodo": "terror_bird", "archaeopteryx": "microraptor", "pegomastax": "compy", "oviraptor": "ornitholestes",
	"gallimimus": "eoraptor", "pachy": "troodon", "kentrosaurus": "stegosaurus", "megalosaurus": "ceratosaurus", "velonasaur": "deinonychus",
	"morellatops": "centrosaurus", "amargasaurus": "mamenchisaurus", "argentavis": "pteranodon", "gigantoraptor": "feathered_raptor",
	"dreadnoughtus": "titanosaur", "concavenator": "baryonyx", "cryolophosaurus": "yutyrannus", "megaraptor": "allosaurus",
	"acrocanthosaurus": "allosaurus", "quetzal": "pterodactyl", "dimorphodon": "tapejara", "wyvern_fire": "wyvern_light",
	"wyvern_crystal": "wyvern_ice", "griffin": "tapejara", "fjordhawk": "pteranodon", "vampire_bat": "pterodactyl"}
static var _cache := {}

static func resolve(id: String) -> String:
	return str(GLB_ALIAS.get(id, id))
# modelos que vieram com uma base de exposição colada: fração da altura (de baixo para cima) a recortar
const CUT_BASE := {"allosaurus": 0.075}

static func has(id: String) -> bool:
	id = resolve(id)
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
	id = resolve(id)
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


## ---- SELA QUE ENCAIXA EM CADA DINO ----
## Mede o lombo do modelo já pronto (altura, largura, inclinação) e devolve onde e como a sela deve ficar.
## "root" é o que GlbModel.build devolveu (pés em y=0, frente em +Z).
const SADDLE_Z := {"triceratops": 0.45, "centrosaurus": 0.45, "einiosaurus": 0.45, "kosmoceratops": 0.45, "pachyrhinosaurus": 0.45, "ankylosaurus": 0.48, "nodosaurus": 0.48, "brontosaurus": 0.45, "brachiosaurus": 0.42, "diplodocus": 0.42, "titanosaur": 0.42, "mamenchisaurus": 0.42, "megatherium": 0.5, "ground_sloth": 0.5}

## bipedal = dino de duas pernas (rex, raptor...): o lombo fica mais perto do quadril.
static func saddle_fit(root: Node3D, id: String = "", bipedal: bool = false) -> Dictionary:
	var vs := PackedVector3Array()
	_verts(root, Transform3D.IDENTITY, vs)
	if vs.size() < 50:
		return {}
	var zmin := 1e9
	var zmax := -1e9
	for v in vs:
		zmin = minf(zmin, v.z)
		zmax = maxf(zmax, v.z)
	var len_ := zmax - zmin
	var frac: float = float(SADDLE_Z.get(id, 0.58 if bipedal else 0.5))
	var zc: float = zmin + frac * len_
	var win := len_ * 0.07
	var top := _env_top(vs, zc, win, len_)
	var xmax := 0.0
	for v in vs:
		if absf(v.z - zc) <= win and v.y >= top * 0.8 and v.y <= top * 1.03:
			xmax = maxf(xmax, absf(v.x))
	var back := _env_top(vs, zc - len_ * 0.1, win, len_)
	var front := _env_top(vs, zc + len_ * 0.1, win, len_)
	var pitch := clampf(atan2(back - front, len_ * 0.2), -0.25, 0.25) * 0.8
	return {"pos": Vector3(0.0, top, zc), "width": clampf(xmax * 2.0, len_ * 0.1, len_ * 0.3), "len": clampf(len_ * 0.2, 0.5, 1.8), "pitch": pitch, "height": top, "body_len": len_}

## altura do lombo (percentil alto, ignora espinhos soltos) perto da linha do meio numa fatia do corpo
static func _env_top(vs: PackedVector3Array, z: float, win: float, len_: float) -> float:
	var ys := []
	for v in vs:
		if absf(v.z - z) <= win and absf(v.x) < len_ * 0.1:
			ys.append(v.y)
	if ys.is_empty():
		return 0.0
	ys.sort()
	return float(ys[int(ys.size() * 0.96)])

static func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

const _LEATHERS := [Color(0.42, 0.26, 0.13), Color(0.3, 0.2, 0.12), Color(0.5, 0.34, 0.18), Color(0.25, 0.18, 0.14), Color(0.55, 0.4, 0.22), Color(0.35, 0.22, 0.16)]
const _BLANKETS := [Color(0.72, 0.52, 0.3), Color(0.6, 0.2, 0.2), Color(0.2, 0.4, 0.55), Color(0.3, 0.5, 0.3), Color(0.75, 0.65, 0.3), Color(0.45, 0.3, 0.55), Color(0.8, 0.8, 0.75)]

## Cada espécie tem a SUA sela: cor do couro e da manta fixas por espécie; bichos grandes (10 m ou mais) levam plataforma com grade.
static func saddle_style(id: String, length: float) -> Dictionary:
	var h := absi(hash(id))
	var lea: Color = _LEATHERS[h % _LEATHERS.size()]
	return {"leather": lea, "dark": lea.darkened(0.45), "blanket": _BLANKETS[(h / 7) % _BLANKETS.size()], "howdah": length >= 10.0, "small": length < 4.0}

## Monta a sela (manta, assento, arção da frente e de trás, correias nos lados) no tamanho medido e no estilo da espécie.
static func make_saddle(fit: Dictionary, style: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "SaddleVis"
	var sw: float = clampf(float(fit.width) * 0.95, 0.3, 2.2)
	var sl: float = float(fit.len)
	var drop: float = clampf(float(fit.height) * 0.22, 0.2, 1.0)
	var leather: Color = style.get("leather", Color(0.42, 0.26, 0.13))
	var dark: Color = style.get("dark", Color(0.22, 0.14, 0.08))
	var blanket: Color = style.get("blanket", Color(0.72, 0.52, 0.3))
	var lift := 0.0
	_box(root, Vector3(sw * 1.18, 0.04, sl * 1.3), Vector3(0, 0.0, 0), blanket)
	if bool(style.get("howdah", false)):
		# plataforma de madeira com 4 postes e grade: bicho gigante carrega mais gente
		var wood := Color(0.5, 0.36, 0.2)
		lift = 0.32
		_box(root, Vector3(sw * 1.3, 0.1, sl * 1.7), Vector3(0, 0.2, 0), wood)
		for sx in [-1.0, 1.0]:
			for zf in [-1.0, 1.0]:
				_box(root, Vector3(0.09, 0.55, 0.09), Vector3(sx * sw * 0.63, 0.5, zf * sl * 0.82), dark)
			_box(root, Vector3(0.06, 0.07, sl * 1.65), Vector3(sx * sw * 0.63, 0.78, 0), wood)
		_box(root, Vector3(sw * 1.25, 0.07, 0.06), Vector3(0, 0.78, sl * 0.82), wood)
		_box(root, Vector3(sw * 1.25, 0.07, 0.06), Vector3(0, 0.78, -sl * 0.82), wood)
		_box(root, Vector3(sw * 0.8, 0.06, sl * 0.8), Vector3(0, 0.28, 0), leather)
	else:
		_box(root, Vector3(sw * 0.86, 0.08, sl * 0.9), Vector3(0, 0.06, 0), leather)
		_box(root, Vector3(sw * 0.45, 0.16, 0.08), Vector3(0, 0.12, sl * 0.45), dark)
		_box(root, Vector3(sw * 0.75, 0.2, 0.09), Vector3(0, 0.14, -sl * 0.46), dark)
	for sx in [-1.0, 1.0]:
		for zf in [-0.3, 0.3]:
			_box(root, Vector3(0.05, drop, sl * 0.16), Vector3(sx * sw * 0.6, -drop * 0.5, sl * zf), dark)
			_box(root, Vector3(0.07, 0.05, sl * 0.2), Vector3(sx * sw * 0.6, -drop, sl * zf), Color(0.75, 0.7, 0.55))
	root.set_meta("lift", lift)
	root.position = fit.pos
	root.rotation.x = float(fit.pitch)
	return root
