class_name GlbHuman
extends RefCounted
## Personagem humano de verdade (pacote CC0 em assets/characters): corpo com esqueleto de 65 ossos, olhos, cabelo,
## barba e roupas por cima. Devolve o MESMO formato do HumanRig (metas "pivots" e "rest"), então o jogador, os bots e o menu
## continuam usando as animações antigas: o GlbHumanSync traduz os pivôs para os ossos.

const BODY := {"m": "res://assets/characters/corpos/Superhero_Male_FullBody.gltf", "f": "res://assets/characters/corpos/Superhero_Female_FullBody.gltf"}
const HAIR_DIR := "res://assets/characters/cabelos_presos_na_cabeca/"
const LIGHT := {"m": "res://assets/characters/pele_clara/T_Superhero_Male_Ligh.png", "f": "res://assets/characters/pele_clara/T_Superhero_Female_Light_BaseColor.png"}

## aparência de cada pessoa (variante 0 = jogador). sex m/f; hair = arquivo em cabelos_presos_na_cabeca; light = pele clara
const LOOKS := [
	{"sex": "m", "hair": "Hair_Buzzed", "beard": true, "hc": Color(0.2, 0.13, 0.08), "light": false, "shirt": Color(0.62, 0.55, 0.36), "pants": Color(0.42, 0.34, 0.24), "boots": Color(0.2, 0.14, 0.09), "top": "shirt"},
	{"sex": "f", "hair": "Hair_Buns", "beard": false, "hc": Color(0.28, 0.16, 0.08), "light": true, "shirt": Color(0.84, 0.76, 0.6), "pants": Color(0.4, 0.38, 0.26), "boots": Color(0.2, 0.15, 0.1), "top": "crop"},
	{"sex": "m", "hair": "Hair_SimpleParted", "beard": false, "hc": Color(0.1, 0.08, 0.06), "light": false, "shirt": Color(0.3, 0.45, 0.3), "pants": Color(0.32, 0.3, 0.3), "boots": Color(0.15, 0.15, 0.17), "top": "shirt"},
	{"sex": "f", "hair": "Hair_Long", "beard": false, "hc": Color(0.55, 0.38, 0.14), "light": true, "shirt": Color(0.75, 0.3, 0.28), "pants": Color(0.25, 0.25, 0.3), "boots": Color(0.25, 0.2, 0.18), "top": "crop"},
	{"sex": "m", "hair": "Hair_Buzzed", "beard": true, "hc": Color(0.05, 0.04, 0.04), "light": false, "shirt": Color(0.5, 0.5, 0.52), "pants": Color(0.22, 0.22, 0.25), "boots": Color(0.1, 0.1, 0.1), "top": "shirt"},
	{"sex": "m", "hair": "Hair_SimpleParted", "beard": true, "hc": Color(0.6, 0.25, 0.1), "light": true, "shirt": Color(0.25, 0.4, 0.62), "pants": Color(0.45, 0.4, 0.3), "boots": Color(0.3, 0.2, 0.12), "top": "shirt"},
	{"sex": "f", "hair": "Hair_BuzzedFemale", "beard": false, "hc": Color(0.08, 0.06, 0.05), "light": false, "shirt": Color(0.3, 0.55, 0.55), "pants": Color(0.35, 0.32, 0.25), "boots": Color(0.18, 0.13, 0.1), "top": "crop"},
	{"sex": "f", "hair": "Hair_Buns", "beard": false, "hc": Color(0.85, 0.7, 0.35), "light": true, "shirt": Color(0.9, 0.9, 0.88), "pants": Color(0.3, 0.3, 0.38), "boots": Color(0.55, 0.3, 0.2), "top": "crop"},
]
const SHIRT_BONES := ["spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"]
const CROP_BONES := ["spine_02", "spine_03", "clavicle_l", "clavicle_r"]
const PANTS_BONES := ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"]
const BOOT_BONES := ["foot_l", "foot_r", "ball_l", "ball_r", "ball_leaf_l", "ball_leaf_r"]

static var _clothes := {}   # sexo -> ArrayMesh (superfícies: camisa, top curto, calça, botas)

static func available() -> bool:
	return FileAccess.file_exists(BODY.m) or ResourceLoader.exists(BODY.m)

static func _scene(path: String) -> Node3D:
	if ResourceLoader.exists(path):
		var ps = load(path)
		if ps is PackedScene:
			return (ps as PackedScene).instantiate()
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) == OK:
		return doc.generate_scene(st) as Node3D
	return null

static func _find(n: Node, cls: String) -> Node:
	if n.get_class() == cls:
		return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r != null:
			return r
	return null

## Cria as roupas copiando o corpo um pouco "inflado" só nas partes certas (seguem o esqueleto junto).
static func _make_clothes(sex: String, body: MeshInstance3D) -> ArrayMesh:
	if _clothes.has(sex):
		return _clothes[sex]
	var mesh: Mesh = body.mesh
	var skin: Skin = body.skin
	var arr: Array = mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bn = arr[Mesh.ARRAY_BONES]
	var wt = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per: int = int(bn.size() / vs.size())
	var owner: Array = []
	owner.resize(vs.size())
	for v in vs.size():
		var best := 0
		var bw := -1.0
		for k in per:
			if wt[v * per + k] > bw:
				bw = wt[v * per + k]
				best = bn[v * per + k]
		owner[v] = str(skin.get_bind_name(best)) if skin != null else ""
	var parts := [["shirt", SHIRT_BONES, 0.010], ["crop", CROP_BONES, 0.010], ["pants", PANTS_BONES, 0.008], ["boots", BOOT_BONES, 0.012]]
	var am := ArrayMesh.new()
	for p in parts:
		var keep := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if (p[1] as Array).has(owner[idx[t]]) and (p[1] as Array).has(owner[idx[t + 1]]) and (p[1] as Array).has(owner[idx[t + 2]]):
				keep.append(idx[t]); keep.append(idx[t + 1]); keep.append(idx[t + 2])
		var a2: Array = arr.duplicate()
		for ci in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			a2[ci] = null   # canais extras do modelo feminino não são necessários nas roupas
		var nv := PackedVector3Array()
		nv.resize(vs.size())
		for v in vs.size():
			nv[v] = vs[v] + ns[v] * float(p[2])
		a2[Mesh.ARRAY_VERTEX] = nv
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])   # superfície sem triângulos (ex.: peça que o corpo não tem): triângulo vazio
		a2[Mesh.ARRAY_INDEX] = keep
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		am.surface_set_name(am.get_surface_count() - 1, str(p[0]))
	_clothes[sex] = am
	return am

static func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	return m

## Aparência de uma pessoa; o jogador (variante 0) usa a pele escolhida no Perfil ("skin_light" nas opções).
static func look_of(variant: int) -> Dictionary:
	var look: Dictionary = LOOKS[variant % LOOKS.size()]
	if variant == 0 and GameSession.settings.has("skin_light"):
		look = look.duplicate()
		look["light"] = bool(GameSession.settings.skin_light)
	return look

static func build(variant: int, shadows: bool = false) -> Node3D:
	var root_clothes: MeshInstance3D = null
	var look: Dictionary = look_of(variant)
	var sex: String = look.sex
	var scn := _scene(BODY[sex])
	if scn == null:
		return null
	var sk: Skeleton3D = _find(scn, "Skeleton3D") as Skeleton3D
	if sk == null:
		return null
	var root := Node3D.new()
	var model := Node3D.new()
	root.add_child(model)
	model.add_child(scn)
	# para onde o personagem olha? (ponta do pé à frente do tornozelo) -> gira para olhar para +Z como o resto do jogo
	var gl := func(bone: String) -> Vector3:
		var t := Transform3D.IDENTITY
		var b := sk.find_bone(bone)
		while b >= 0:
			t = sk.get_bone_rest(b) * t
			b = sk.get_bone_parent(b)
		return t.origin
	if (gl.call("ball_l") as Vector3).z < (gl.call("foot_l") as Vector3).z:
		model.rotation.y = PI
	var body: MeshInstance3D = null
	for c in sk.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if (c as MeshInstance3D).mesh.get_aabb().size.y > 1.0:
				body = c
	# pele clara
	if body != null and bool(look.light) and ResourceLoader.exists(LIGHT[sex]):
		var bm = body.mesh.surface_get_material(0)
		if bm is StandardMaterial3D:
			var nm := (bm as StandardMaterial3D).duplicate() as StandardMaterial3D
			nm.albedo_texture = load(LIGHT[sex])
			body.set_surface_override_material(0, nm)
	# roupas
	if body != null:
		var cm := MeshInstance3D.new()
		cm.mesh = _make_clothes(sex, body)
		cm.skin = body.skin
		cm.skeleton = NodePath("..")
		cm.cast_shadow = body.cast_shadow
		cm.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
		sk.add_child(cm)
		var top := 0 if str(look.top) == "shirt" else 1
		# começa só de roupa íntima (a textura do corpo já traz cueca/top): tudo escondido até equipar roupa
		for si in 4:
			am_hide(cm, si)
		root_clothes = cm
	# cabelo, barba
	var hairs: Array = [str(look.hair)]
	if bool(look.beard):
		hairs.append("Hair_Beard")
	for hname in hairs:
		var hs := _scene(HAIR_DIR + hname + ".gltf")
		if hs == null:
			continue
		var hsk := _find(hs, "Skeleton3D") as Skeleton3D
		if hsk == null:
			continue
		for hm in hsk.get_children():
			if hm is MeshInstance3D:
				hsk.remove_child(hm)
				sk.add_child(hm)
				(hm as MeshInstance3D).skeleton = NodePath("..")
				(hm as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var m0 = (hm as MeshInstance3D).mesh.surface_get_material(0)
				if m0 is StandardMaterial3D:
					var hmat := (m0 as StandardMaterial3D).duplicate() as StandardMaterial3D
					hmat.albedo_color = look.hc
					(hm as MeshInstance3D).set_surface_override_material(0, hmat)
		hs.free()
	# pivôs (o mesmo formato do HumanRig)
	var piv := {}
	var rest := {}
	for nm in ["hips", "torso", "head", "armL", "armR", "foreL", "foreR", "legL", "legR", "shinL", "shinR"]:
		var n := Node3D.new()
		n.name = nm
		piv[nm] = n
		root.add_child(n)
		rest[nm] = Vector3.ZERO
	rest["hips"] = Vector3(0, 0.92, 0)
	(piv["hips"] as Node3D).position = rest["hips"]
	# mãos para segurar ferramentas
	for side in ["l", "r"]:
		var ba := BoneAttachment3D.new()
		ba.name = "Hand_" + side
		ba.bone_name = "hand_" + side
		sk.add_child(ba)
		root.set_meta("hand_" + side, ba)
	var sync := GlbHumanSync.new()
	sync.name = "Sync"
	root.add_child(sync)
	sync.setup(sk, piv, rest)
	root.set_meta("pivots", piv)
	root.set_meta("rest", rest)
	root.set_meta("glb_human", true)
	root.set_meta("skeleton", sk)
	root.set_meta("clothes", root_clothes)
	root.set_meta("look", look)
	root.scale = Vector3.ONE * (0.98 + 0.04 * float((variant * 7) % 5) / 4.0)
	return root

## deixa uma superfície das roupas invisível (material totalmente transparente)
static func am_hide(mi: MeshInstance3D, surf: int) -> bool:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0, 0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.set_surface_override_material(surf, m)
	return true

## Usa o personagem novo se existir; senão o antigo (nunca quebra o jogo).
static func build_or_old(variant: int, shadows: bool = false) -> Node3D:
	if available():
		var h := build(variant, shadows)
		if h != null:
			return h
	return HumanRig.build(variant, shadows)

## Segura uma ferramenta na mão direita (ou esquerda para o arco), com o ângulo certo para cada tipo.
static func hold(rig: Node3D, item: Node3D, model: String, left: bool = false) -> void:
	var key := "hand_l" if left else "hand_r"
	if rig.has_meta(key):
		var att: Node3D = rig.get_meta(key)
		att.add_child(item)
		var o: Dictionary = HAND_POSE.get(model, HAND_POSE["default"])
		item.position = o.pos
		item.rotation = Vector3(deg_to_rad(o.rot.x), deg_to_rad(o.rot.y), deg_to_rad(o.rot.z))
	else:
		var piv: Dictionary = rig.get_meta("pivots")
		var node: Node3D = piv["foreL" if left else "foreR"]
		node.add_child(item)
		item.position = Vector3(0, -0.28, 0.02)
		item.rotation = Vector3(deg_to_rad(38), deg_to_rad(-90.0 if model in ["tool_axe", "tool_pick"] else 0.0), 0)

## posição/giro da ferramenta no osso da mão (ajustado olhando fotos com tools/shot_hand.gd)
const HAND_POSE := {
	"default": {"pos": Vector3(0, 0.04, 0), "rot": Vector3(60, 0, 0)},
	"tool_spear": {"pos": Vector3(0, 0.04, 0), "rot": Vector3(80, 0, 0)},
	"tool_torch": {"pos": Vector3(0, 0.04, 0), "rot": Vector3(35, 0, 0)},
	"tool_bow": {"pos": Vector3(0, 0.04, 0), "rot": Vector3(90, 0, 0)},
}

const FEMALE_NAMES := ["Lúcia", "Carla", "Elisa", "Gabi", "Iara", "Karen", "Marina", "Nina", "Olga", "Paula", "Rita", "Sara", "Tati", "Vera", "Zélia", "Bia", "Duda", "Fátima", "Helena", "Júlia"]

## Escolhe a aparência pelo nome e número: mulheres usam corpo feminino, homens corpo masculino; cada um com roupa/cabelo diferente.
static func variant_for(bot_name: String, bot_id: int) -> int:
	var fem := FEMALE_NAMES.has(bot_name) or (bot_name.ends_with("a") and bot_name != "Nando")
	var f_ids := [1, 3, 6, 7]
	var m_ids := [2, 4, 5, 0]
	if bot_name == "Lúcia":
		return 1
	if bot_name == "Caio":
		return 2
	return f_ids[bot_id % f_ids.size()] if fem else m_ids[bot_id % m_ids.size()]

static var _arms := {}

static func _is_arm_bone(nm: String) -> bool:
	return nm.begins_with("clavicle") or nm.begins_with("upperarm") or nm.begins_with("lowerarm") or nm.begins_with("hand_") or nm.contains("index_") or nm.contains("middle_") or nm.contains("pinky_") or nm.contains("ring_") or nm.contains("thumb_")

## Só os braços do corpo (pele) e as mangas (camisa até o cotovelo), com a mesma pele do esqueleto.
static func _make_arms(sex: String, body: MeshInstance3D) -> ArrayMesh:
	if _arms.has(sex):
		return _arms[sex]
	# malha já pronta (tools/bake_fp_arms.gd): no celular só carrega o arquivo, não precisa ler os vértices do corpo
	var baked := "res://assets/characters/fp_arms_%s.res" % sex
	if ResourceLoader.exists(baked):
		var bm = load(baked)
		if bm is ArrayMesh and (bm as ArrayMesh).get_surface_count() >= 2:
			_arms[sex] = bm
			return bm
	return _make_arms_runtime(sex, body)

## Recorta os braços do corpo na hora (plano B, e usado por tools/bake_fp_arms.gd para gravar o arquivo pronto).
static func _make_arms_runtime(sex: String, body: MeshInstance3D) -> ArrayMesh:
	var arr: Array = body.mesh.surface_get_arrays(0)
	var skin: Skin = body.skin
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bn = arr[Mesh.ARRAY_BONES]
	var wt = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per: int = int(bn.size() / vs.size())
	var owner: Array = []
	owner.resize(vs.size())
	for v in vs.size():
		var best := 0
		var bw := -1.0
		for k in per:
			if wt[v * per + k] > bw:
				bw = wt[v * per + k]
				best = bn[v * per + k]
		owner[v] = str(skin.get_bind_name(best))
	var am := ArrayMesh.new()
	for sleeve in [false, true]:
		var keep := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var ok := true
			for k in 3:
				var nm: String = owner[idx[t + k]]
				if sleeve:
					ok = ok and nm.begins_with("upperarm")
				else:
					ok = ok and _is_arm_bone(nm)
			if ok:
				keep.append(idx[t]); keep.append(idx[t + 1]); keep.append(idx[t + 2])
		var a2: Array = arr.duplicate()
		for ci in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			a2[ci] = null
		if sleeve:
			var nv := PackedVector3Array()
			nv.resize(vs.size())
			for v in vs.size():
				nv[v] = vs[v] + ns[v] * 0.010
			a2[Mesh.ARRAY_VERTEX] = nv
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])   # superfície sem triângulos (ex.: peça que o corpo não tem): triângulo vazio
		a2[Mesh.ARRAY_INDEX] = keep
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	_arms[sex] = am
	return am

## Braços e mãos em primeira pessoa (mesmo corpo e roupa do personagem). Tem os pivôs armL/R, foreL/R, fingL/Rn, thumbL/R
## com os mesmos nomes do antigo fp_arms; o GlbHumanSync move os ossos.
static func build_fp(variant: int) -> Node3D:
	var look: Dictionary = look_of(variant)
	var sex: String = look.sex
	var scn := _scene(BODY[sex])
	if scn == null:
		return null
	var sk: Skeleton3D = _find(scn, "Skeleton3D") as Skeleton3D
	var body: MeshInstance3D = null
	for c in sk.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh.get_aabb().size.y > 1.0:
			body = c
	if body == null:
		return null
	var root := Node3D.new()
	var model := Node3D.new()
	root.add_child(model)
	model.add_child(scn)
	var gl := func(bone: String) -> Vector3:
		var t := Transform3D.IDENTITY
		var b := sk.find_bone(bone)
		while b >= 0:
			t = sk.get_bone_rest(b) * t
			b = sk.get_bone_parent(b)
		return t.origin
	if (gl.call("ball_l") as Vector3).z < (gl.call("foot_l") as Vector3).z:
		model.rotation.y = PI
	for c in sk.get_children():
		sk.remove_child(c)
		c.free()
	var am := _make_arms(sex, body_mesh_source(sex))
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.skin = _skin_cache[sex]
	mi.skeleton = NodePath("..")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# malha com pele pode ser "cortada" por achar que está fora da tela (a caixa dela é a da pose em T): caixa gigante e sem corte
	mi.extra_cull_margin = 16.0
	mi.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	mi.ignore_occlusion_culling = true
	sk.add_child(mi)
	var skin_mat: Material = _body_mat(sex, look)
	mi.set_surface_override_material(0, skin_mat)
	if str(look.top) == "shirt":
		mi.set_surface_override_material(1, _mat(look.shirt))
	else:
		am_hide(mi, 1)
	var piv := {}
	var mk := func(nm: String) -> void:
		var n := Node3D.new()
		n.name = nm
		piv[nm] = n
		root.add_child(n)
	for nm in ["armL", "armR", "foreL", "foreR", "thumbL", "thumbLb", "thumbR", "thumbRb"]:
		mk.call(nm)
	for sd in ["L", "R"]:
		for i in 4:
			mk.call("fing%s%d" % [sd, i])
			mk.call("fing%s%db" % [sd, i])
	for side in ["l", "r"]:
		var ba := BoneAttachment3D.new()
		ba.name = "Hand_" + side
		ba.bone_name = "hand_" + side
		sk.add_child(ba)
		root.set_meta("hand_" + side, ba)
	var sync := GlbHumanSync.new()
	root.add_child(sync)
	sync.setup_fp(sk, piv)
	root.set_meta("skeleton", sk)
	root.set_meta("glb_human", true)
	root.set_meta("pivots", piv)
	return root

static var _skin_cache := {}
static var _body_src := {}

## Guarda o corpo (malha original) por sexo para montar braços sem recarregar o arquivo toda vez.
static func body_mesh_source(sex: String) -> MeshInstance3D:
	if _body_src.has(sex):
		return _body_src[sex]
	var scn := _scene(BODY[sex])
	var sk: Skeleton3D = _find(scn, "Skeleton3D") as Skeleton3D
	var body: MeshInstance3D = null
	for c in sk.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh.get_aabb().size.y > 1.0:
			body = c
	_skin_cache[sex] = body.skin
	_body_src[sex] = body
	return body

static func _body_mat(sex: String, look: Dictionary) -> Material:
	var body := body_mesh_source(sex)
	var bm = body.mesh.surface_get_material(0)
	if bm is StandardMaterial3D and bool(look.light) and ResourceLoader.exists(LIGHT[sex]):
		var nm := (bm as StandardMaterial3D).duplicate() as StandardMaterial3D
		nm.albedo_texture = load(LIGHT[sex])
		return nm
	return bm

## Ferramenta na mão em 1ª pessoa (mão direita; arco na esquerda).
## (conferido com tools/shot_hold.gd: a mão fecha em volta do cabo, ferramenta aponta para frente e para cima)
const FP_POSE := {
	"default": {"pos": Vector3(-0.03, 0.03, 0), "rot": Vector3(50, 0, 0)},
	"tool_bow": {"pos": Vector3(0.03, 0.03, 0), "rot": Vector3(25, 0, 0)},
	"tool_torch": {"pos": Vector3(-0.03, 0.03, 0), "rot": Vector3(35, 0, 0)},
}
static func hold_fp(rig: Node3D, item: Node3D, model: String, left: bool = false) -> void:
	var att: Node3D = rig.get_meta("hand_l" if left else "hand_r")
	att.add_child(item)
	var o: Dictionary = FP_POSE.get(model, FP_POSE["default"])
	item.position = o.pos
	item.rotation = Vector3(deg_to_rad(o.rot.x), deg_to_rad(o.rot.y), deg_to_rad(o.rot.z))

## Veste o personagem conforme a armadura equipada: {"head","chest","legs","feet"} -> id do item ("" = nada).
## Sem peça = só roupa íntima. A cor vem da cor do item (tecido, couro, ...).
static func set_outfit(rig: Node3D, armor: Dictionary) -> void:
	if not rig.has_meta("clothes") or rig.get_meta("clothes") == null:
		return
	var sig := "%s|%s|%s" % [str(armor.get("chest", "")), str(armor.get("legs", "")), str(armor.get("feet", ""))]
	if str(rig.get_meta("outfit_sig", "x")) == sig:
		return
	rig.set_meta("outfit_sig", sig)
	var cm: MeshInstance3D = rig.get_meta("clothes")
	var look: Dictionary = rig.get_meta("look")
	var top := 0 if str(look.top) == "shirt" else 1
	for si in 4:
		am_hide(cm, si)
	var dnode = Engine.get_main_loop().root.get_node_or_null("Data")   # busca em tempo de execução (as ferramentas de foto não têm Data)
	var col := func(id: String, fallback: Color) -> Color:
		if dnode != null and id != "" and dnode.items.has(id):
			var c = dnode.items[id].get("color", fallback)
			return c if c is Color else fallback
		return fallback
	var chest := str(armor.get("chest", ""))
	if chest != "":
		cm.set_surface_override_material(top, _mat(col.call(chest, Color(0.6, 0.5, 0.35))))
	var legs := str(armor.get("legs", ""))
	if legs != "":
		cm.set_surface_override_material(2, _mat(col.call(legs, Color(0.45, 0.35, 0.25))))
	var feet := str(armor.get("feet", ""))
	if feet != "":
		cm.set_surface_override_material(3, _mat(col.call(feet, Color(0.25, 0.18, 0.12)), 0.7))
