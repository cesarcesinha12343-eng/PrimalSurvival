class_name GlbModel
extends RefCounted
## Carrega os modelos prontos de assets/modelos/<id>.glb no lugar do dino de blocos.
## Vira o modelo para a frente ser +Z (é o que o creature.gd e o resto do jogo esperam: yaw = atan2(d.x, d.z)),
## põe os pés em y=0, escala pelo comprimento da espécie.
## Se o .glb não existir, devolve null (o jogo usa o dino antigo, nunca quebra).

# giro extra por espécie (graus), caso a cabeça saia para o lado errado: preencher conferindo as fotos
const YAW_FIX := {"triceratops": 0.0, "stegosaurus": 0.0, "spinosaurus": 180.0, "tylosaurus": 180.0, "microraptor": 90.0, "pteranodon": 90.0, "tapejara": 270.0, "wyvern_ice": 90.0, "pterodactyl": -90.0, "meganeura": -90.0, "wyvern_poison": 90.0, "plesiosaurus": -90.0, "shonisaurus": -90.0}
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
const HOLD_END := ["tapejara"]   # parado = último quadro da animação única (pousado)
const HEADBUTT := ["ceratosaurus"]   # atacam com a cabeça (chifre): cabeçada em vez de mordida
const PROC_FLY := ["tapejara"]   # voam mas o arquivo só traz a animação de pousar: a de voar é feita por código (ProcAnim)
const ROT_FIX := {"triceratops": Vector3(-90, 0, 0)}
const PITCH_FIX := {"quetzal": 0.62, "pterodactyl": 0.62}   # o modelo vem com o corpo inclinado (focinho para cima): inclina de volta (radianos)
const CUT_BASE := {}   # (o allosaurus novo, com esqueleto, não tem base de exposição)

## Carregar o .glb de um dino a primeira vez leva 100 a 150 ms (era a trava ao andar). Aqui ele carrega em segundo plano.
static var _pf := {}
static func ready_to_use(id: String) -> bool:
	var path := "res://assets/modelos/%s.glb" % resolve(id)
	if not ResourceLoader.exists(path):
		return true
	if not _pf.has(path):
		_pf[path] = true
		ResourceLoader.load_threaded_request(path)
	return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED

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
		var mxf := xf
		if (n as MeshInstance3D).skin != null:
			mxf = xf * (n as Node3D).transform.affine_inverse()   # malha com esqueleto: o Godot ignora a posição do próprio MeshInstance3D
		var smi := n as MeshInstance3D
		var sk: Skeleton3D = smi.get_node_or_null(smi.skeleton) as Skeleton3D if smi.skin != null else null
		if sk != null:
			for v in _skinned_verts(smi, sk):
				out.append(mxf * v)
			return
		for s in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(s)
			for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				out.append(mxf * v)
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
	if ROT_FIX.has(id):   # modelo exportado "deitado" (eixo Z para cima): endireita antes de medir
		var rb := Basis.from_euler(Vector3(ROT_FIX[id]) * (PI / 180.0))
		for c in m.get_children():
			if c is Node3D:
				(c as Node3D).transform = Transform3D(rb, Vector3.ZERO) * (c as Node3D).transform
	var info := _measure(id, m)
	var k: float = length / maxf(float(info.long), 0.000001)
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
	_setup_skeletal(root, m, id)
	_limit_textures(m, int(TEX_MAX.get(str(GameSession.settings.quality), 0)))
	# o animador antigo precisa destes dois dicionários (vazios = não faz nada)
	root.set_meta("pivots", {})
	root.set_meta("rest", {})
	root.set_meta("glb", true)
	root.set_meta("pitch_fix", float(PITCH_FIX.get(id, 0.0)))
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
	if root == null or not root.has_meta("glb_inner") or root.has_meta("glb_ap"):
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
	if root.has_meta("glb_ap"):
		_play(root, st, spd)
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
	inner.rotation.x = pitch + float(root.get_meta("pitch_fix", 0.0))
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


## ---- DINOS COM ESQUELETO E ANIMAÇÃO PRONTA (modelos novos) ----
## Cada "papel" (parado, andar, correr, atacar...) procura uma animação do arquivo pelo nome. Se faltar, usa a mais parecida.
## [palavras que precisa ter, palavras que não pode ter]
const ROLE_WORDS := {
	"idle": [["idle"], ["add", "eating", "hurt", "up", "additive", "idle2", "swim", "death", "holo", "victory", "torpid"]],
	"walk": [["slowwalk", "walk", "move-fwd", "move_"], ["limp", "turn", "run", "fly", "slow_", "_l", "_r"]],
	"run": [["run", "jog", "charge-fwd", "fly"], ["turn", "limp"]],
	"attack": [["attack-tusk-jab", "bite", "attk", "attack", "jab"], ["additive", "tail", "devour", "camera", "_in", "_out", "attack2", "attack3"]],
	"attack2": [["attack_tail", "tailwhip", "attack2", "foot-stomp", "biterip", "attack3", "stomp"], ["additive", "camera", "_in", "_out", "devour"]],
	"roar": [["roar", "call", "snort", "victory", "shake", "startled"], ["idle", "camera", "_in", "_out"]],
	"hurt": [["hurt", "stunreact", "hitreact", "fall"], ["additive", "camera", "toup", "tohurt"]],
	"eat": [["graze", "eating", "eat"], ["_add", "low", "additive", "tyrannosaurus", "torpid"]],
	"ko": [["torpid", "death", "fall"], ["in", "out", "idle", "eat", "camera"]],
}
const ANIM_LOOP := ["idle", "walk", "run", "eat"]
# tamanho máximo da textura por qualidade (0 = textura cheia: o modo ALTO nunca diminui)
const TEX_MAX := {"batata": 256, "muito_leve": 256, "leve": 512, "medio": 1024, "alto": 0}
static var _tex_cache := {}

static func _find_anim(names: PackedStringArray, role: String) -> String:
	var spec: Array = ROLE_WORDS[role]
	for w in spec[0]:
		var best := ""
		for nm in names:
			var l := nm.to_lower()
			if l.find(w) < 0 or l == "reset":
				continue
			var bad := false
			for x in spec[1]:
				if l.find(x) >= 0 and not (str(w).find(x) >= 0):
					bad = true
					break
			if bad:
				continue
			if best == "" or nm.length() < best.length():
				best = nm
		if best != "":
			return best
	return ""

## Procura o AnimationPlayer do modelo e escolhe a animação de cada papel. Modelos sem esqueleto (os antigos) não são mexidos.
static func _setup_skeletal(root: Node3D, m: Node3D, id: String) -> void:
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		# modelo do auto-rig (tools/autorig.py): tem ossos mas nenhuma animação; elas são feitas por código
		var sk_r := m.find_children("*", "Skeleton3D", true, false)
		if sk_r.is_empty():
			return
		var free_rig: bool = (sk_r[0] as Skeleton3D).find_bone("s0") >= 0 and (sk_r[0] as Skeleton3D).find_bone("s5") >= 0
		if not free_rig and ((sk_r[0] as Skeleton3D).find_bone("jaw") < 0 or ((sk_r[0] as Skeleton3D).find_bone("upleg_L") < 0 and (sk_r[0] as Skeleton3D).find_bone("upleg_LF") < 0)):
			return
		var apn := AnimationPlayer.new()
		m.add_child(apn)
		apn.root_node = NodePath("..")
		var xf0 := Transform3D.IDENTITY
		var nd0: Node = sk_r[0]
		while nd0 != null and nd0 != m:
			if nd0 is Node3D:
				xf0 = (nd0 as Node3D).transform * xf0
			nd0 = nd0.get_parent()
		var up0 := (xf0.basis.inverse() * Vector3.UP).normalized()
		if free_rig:
			ProcAnim.add_free(apn, sk_r[0] as Skeleton3D, up0)
		else:
			ProcAnim.add_rigged(apn, sk_r[0] as Skeleton3D, up0)
			ProcAnim.add_bite(apn, sk_r[0] as Skeleton3D, up0, "proc_attack", 1.3, HEADBUTT.has(id))
		aps = [apn]
	var ap: AnimationPlayer = aps[0]
	# animações feitas por código quando o modelo não traz (voar e morder): só giram ossos
	var sk0: Skeleton3D = null
	var sks0 := m.find_children("*", "Skeleton3D", true, false)
	if not sks0.is_empty():
		sk0 = sks0[0]
	if sk0 != null:
		var have := " ".join(Array(ap.get_animation_list())).to_lower()
		var xf := Transform3D.IDENTITY
		var nd: Node = sk0
		while nd != null and nd != m:
			if nd is Node3D:
				xf = (nd as Node3D).transform * xf
			nd = nd.get_parent()
		var up := (xf.basis.inverse() * Vector3.UP).normalized()
		if PROC_FLY.has(id) and have.find("fly") < 0:
			ProcAnim.add_flap(ap, sk0, up)
		if have.find("attack") < 0 and have.find("bite") < 0 and have.find("attk") < 0:
			ProcAnim.add_bite(ap, sk0, up)
	var names := PackedStringArray()
	for a in ap.get_animation_list():
		if a != "RESET":
			names.append(a)
	if names.is_empty():
		return
	var roles := {}
	for r in ROLE_WORDS:
		roles[r] = _find_anim(names, r)
	# um modelo com uma animação só (ciclo de andar): ela serve para andar e correr; parado = pose congelada
	var real := PackedStringArray()
	for nm0 in names:
		if not nm0.begins_with("proc_"):
			real.append(nm0)
	var single := real.size() == 1
	if single:
		for r in ["walk", "run", "idle", "attack", "attack2", "roar", "hurt", "eat", "ko"]:
			if str(roles[r]) == "":
				roles[r] = real[0]
	root.set_meta("glb_single", single)
	root.set_meta("glb_hold_end", HOLD_END.has(id))
	var chain := {"walk": ["run", "idle"], "run": ["walk", "idle"], "idle": ["walk", "run"], "attack": ["attack2", "run", "walk"], "attack2": ["attack", "run", "walk"],
		"roar": ["attack", "idle"], "hurt": ["idle"], "eat": ["idle"], "ko": ["idle"]}
	for r in chain:
		if str(roles[r]) == "":
			for f in chain[r]:
				if str(roles[f]) != "":
					roles[r] = roles[f]
					break
	for nm in names:
		var an := ap.get_animation(nm)
		var looped := false
		for r in ANIM_LOOP:
			if roles[r] == nm:
				looped = true
		an.loop_mode = Animation.LOOP_LINEAR if (looped or names.size() == 1) else Animation.LOOP_NONE
	# duração do ataque = duração da animação de ataque (entre 0.9 e 2.6 s); o dano sai em ~45% dela (a mordida)
	var atk_anim: String = str(roles["attack"])
	var alen := ap.get_animation(atk_anim).length if (atk_anim != "" and names.size() > 1) else 1.6
	root.set_meta("glb_atk_len", clampf(alen, 0.9, 2.6))
	root.set_meta("glb_atk_hit", 0.45)
	# modelo SEM animação de ataque própria (só tem ciclo de andar): o ataque baixa a cabeça e o pescoço (ossos girando, sem esticar nada)
	var real_atk := ap.has_animation("proc_attack") or names.size() > 1 and str(roles["attack"]) != "" and str(roles["attack"]) != str(roles["walk"]) and str(roles["attack"]) != str(roles["run"]) and str(roles["attack"]) != str(roles["idle"])
	if not real_atk:
		var sks := m.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			var dip := HeadDip.new()
			dip.setup(sks[0] as Skeleton3D, DIP_AXIS.get(id, Vector3(0, 1, 0)))
			(sks[0] as Skeleton3D).add_child(dip)
			root.set_meta("glb_dip", dip)
			root.set_meta("glb_atk_len", 1.4)
	root.set_meta("glb_ap", ap)
	root.set_meta("glb_roles", roles)
	root.set_meta("glb_role", "")
	# malha com esqueleto pode ser "cortada" por achar que está fora da tela: caixa grande
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh != null:
			(mi as MeshInstance3D).extra_cull_margin = maxf(mesh.get_aabb().get_longest_axis_size(), 1.0)
			(mi as MeshInstance3D).ignore_occlusion_culling = true

## Escolhe a animação pelo estado do bicho (st) e a velocidade (spd).
static func _play(root: Node3D, st: String, spd: float) -> void:
	var ap: AnimationPlayer = root.get_meta("glb_ap")
	if ap == null or not is_instance_valid(ap):
		return
	var roles: Dictionary = root.get_meta("glb_roles")
	var role := "idle"
	match st:
		"walk", "swim": role = "walk" if spd > 0.12 else "idle"
		"run", "fly": role = "run" if spd > 0.12 or st == "fly" else "idle"
		"attack": role = "attack" if int(root.get_meta("glb_alt", 0)) == 0 else "attack2"
		"roar": role = "roar"
		"hurt": role = "hurt"
		"eat": role = "eat"
		"ko", "dead", "sleep", "rest": role = "ko"
		_: role = "walk" if spd > 0.12 else "idle"
	if role == "walk" and spd > 4.5 and str(roles["run"]) != "":
		role = "run"
	if root.has_meta("glb_dip"):
		var dp: HeadDip = root.get_meta("glb_dip")
		dp.target = 0.0
		if st == "attack":
			var tt: float = float(root.get_meta("glb_atk", 0.0)) / float(root.get_meta("glb_atk_len", 1.4))
			# levanta a cabeça um pouco, baixa forte na hora da mordida (45%), volta
			dp.target = -0.25 * smoothstep(0.0, 0.3, tt) * (1.0 - smoothstep(0.3, 0.42, tt)) + 1.0 * smoothstep(0.38, 0.48, tt) * (1.0 - smoothstep(0.62, 0.95, tt))
	var cur: String = root.get_meta("glb_role")
	var nm: String = str(roles.get(role, ""))
	if nm == "":
		return
	var single: bool = bool(root.get_meta("glb_single", false))
	# velocidade da animação acompanha a velocidade do bicho; sem andar = pose parada
	var sc := 1.0
	if role == "walk":
		sc = clampf(spd / 2.2, 0.55, 1.6)
	elif role == "run":
		sc = clampf(spd / 5.5, 0.7, 1.6)
	var still := (role == "idle" and single) or (role == "ko" and nm == str(roles["idle"]) and single)
	if still:
		sc = 0.0
	if cur != role:
		if cur == "attack" or cur == "attack2":
			root.set_meta("glb_alt", 1 - int(root.get_meta("glb_alt", 0)))
		root.set_meta("glb_role", role)
		ap.play(nm, 0.2, sc if sc > 0.0 else 1.0)
		if still:
			ap.seek(ap.get_animation(nm).length - 0.01 if bool(root.get_meta("glb_hold_end", false)) else 0.0, true)
			ap.pause()
	elif sc > 0.0 and not ap.is_playing() and role in ANIM_LOOP:
		ap.play(nm, 0.2, sc)
	if sc > 0.0:
		ap.speed_scale = sc

## Diminui as texturas do modelo para o modo de qualidade (batata/leve/médio). maxs = 0: não mexe (modo Alto).
static func _limit_textures(n: Node, maxs: int) -> void:
	if maxs <= 0:
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for si in mi.mesh.get_surface_count():
				var mat := mi.get_surface_override_material(si)
				if mat == null:
					mat = mi.mesh.surface_get_material(si)
				if mat is StandardMaterial3D:
					var nm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					nm.albedo_texture = _small_tex(nm.albedo_texture, maxs)
					nm.normal_texture = _small_tex(nm.normal_texture, maxs / 2)
					nm.roughness_texture = _small_tex(nm.roughness_texture, maxs / 2)
					nm.metallic_texture = _small_tex(nm.metallic_texture, maxs / 2)
					nm.ao_texture = _small_tex(nm.ao_texture, maxs / 2)
					nm.emission_texture = _small_tex(nm.emission_texture, maxs / 2)
					mi.set_surface_override_material(si, nm)
	for c in n.get_children():
		_limit_textures(c, maxs)

static func _small_tex(t: Texture2D, maxs: int) -> Texture2D:
	if t == null or maxs < 16:
		return t
	var key := "%d_%d" % [t.get_instance_id(), maxs]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var out: Texture2D = t
	if maxi(t.get_width(), t.get_height()) > maxs:
		var img := t.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			if not img.is_compressed():
				var r := float(maxs) / float(maxi(img.get_width(), img.get_height()))
				img.resize(maxi(1, int(img.get_width() * r)), maxi(1, int(img.get_height() * r)), Image.INTERPOLATE_LANCZOS)
				img.generate_mipmaps()
				out = ImageTexture.create_from_image(img)
	_tex_cache[key] = out
	return out


static var _skin_cache := {}

## Vértices de uma malha com esqueleto, JÁ NA POSE em que ela aparece (o Godot não usa os vértices crus). Fica guardado por malha.
static func _skinned_verts(mi: MeshInstance3D, sk: Skeleton3D) -> PackedVector3Array:
	var key := mi.mesh.get_instance_id()
	if _skin_cache.has(key):
		return _skin_cache[key]
	_pose_first_frame(sk)
	var skin := mi.skin
	var xf := []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		xf.append(sk.get_bone_global_pose(bi) * skin.get_bind_pose(b) if bi >= 0 else Transform3D.IDENTITY)
	var res := PackedVector3Array()
	for si in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bn = arr[Mesh.ARRAY_BONES]
		var wt = arr[Mesh.ARRAY_WEIGHTS]
		if bn == null or wt == null or (bn as PackedInt32Array).is_empty():
			res.append_array(vs)
			continue
		var per: int = int((bn as PackedInt32Array).size() / maxi(vs.size(), 1))
		for v in vs.size():
			var acc := Vector3.ZERO
			var tw := 0.0
			for k in per:
				var w: float = wt[v * per + k]
				if w > 0.0:
					var bi: int = bn[v * per + k]
					if bi < xf.size():
						acc += (xf[bi] as Transform3D) * vs[v] * w
						tw += w
			res.append(acc / tw if tw > 0.0 else vs[v])
	_skin_cache[key] = res
	return res


## Põe o esqueleto na pose do 1º quadro da animação (é como o bicho aparece de verdade). Alguns modelos têm a pose de descanso bem diferente.
static func _pose_first_frame(sk: Skeleton3D) -> void:
	var top: Node = sk
	while top.get_parent() != null:
		top = top.get_parent()
	var aps := top.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return
	var ap: AnimationPlayer = aps[0]
	var nm := ""
	for a in ap.get_animation_list():
		if a != "RESET":
			nm = a
			if a.to_lower().find("idle") >= 0:
				break
	if nm == "":
		return
	var an := ap.get_animation(nm)
	for i in an.get_track_count():
		var path := str(an.track_get_path(i))
		var bone := sk.find_bone(path.get_slice(":", path.get_slice_count(":") - 1))
		if bone < 0:
			continue
		match an.track_get_type(i):
			Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(bone, an.position_track_interpolate(i, 0.0))
			Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(bone, an.rotation_track_interpolate(i, 0.0))
			Animation.TYPE_SCALE_3D: sk.set_bone_pose_scale(bone, an.scale_track_interpolate(i, 0.0))


## Eixo (no osso) em que a cabeça baixa, por espécie (sem esticar a malha: só gira os ossos do pescoço e da cabeça).
const DIP_AXIS := {"triceratops": Vector3(0, 0, 1)}

class HeadDip extends SkeletonModifier3D:
	var sk: Skeleton3D
	var bones: Array = []      # [osso, peso]
	var axis := Vector3(1, 0, 0)
	var target := 0.0
	var amount := 0.0
	func setup(s: Skeleton3D, ax: Vector3) -> void:
		sk = s
		axis = ax
		for i in s.get_bone_count():
			var n := s.get_bone_name(i).to_lower()
			if n.find("head") >= 0 and n.find("end") < 0 and n.find("top") < 0:
				bones.append([i, 0.55])
			elif n.find("neck") >= 0:
				bones.append([i, 0.35])
	func _process_modification() -> void:
		amount = lerpf(amount, target, 0.25)
		if absf(amount) < 0.002:
			return
		for b in bones:
			var q := sk.get_bone_pose_rotation(b[0])
			sk.set_bone_pose_rotation(b[0], q * Quaternion(axis.normalized(), amount * float(b[1]) * 0.9))
