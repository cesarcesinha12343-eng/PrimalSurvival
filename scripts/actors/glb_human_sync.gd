class_name GlbHumanSync
extends Node
## Ponte entre a animação antiga (pivôs hips/torso/head/arm/fore/leg/shin, girados pelo HumanAnimator e pelo player)
## e os ossos do personagem novo (Skeleton3D de 65 ossos). Roda sozinho todo quadro.

var sk: Skeleton3D
var piv := {}
var rest := {}
var entries: Array = []      # {b: índice do osso, proxy: nome do pivô, f: fração, pr: basis global de repouso do pai, lb: basis local de repouso}
var pelvis := -1
var pelvis_rest := Vector3.ZERO
var tick := 0

func setup(skeleton: Skeleton3D, pivots: Dictionary, rest_pos: Dictionary) -> void:
	sk = skeleton
	piv = pivots
	rest = rest_pos
	var n := sk.get_bone_count()
	var g: Array = []
	g.resize(n)
	for i in n:
		var p := sk.get_bone_parent(i)
		var r := sk.get_bone_rest(i)
		g[i] = (g[p] if p >= 0 else Transform3D.IDENTITY) * r
	# lado "L" do jogo = lado +X do personagem
	var xl: float = (g[sk.find_bone("upperarm_l")] as Transform3D).origin.x
	var left := "_l" if xl > 0.0 else "_r"
	var right := "_r" if xl > 0.0 else "_l"
	var add := func(bone: String, proxy: String, f: float, drop: float = 0.0) -> void:
		var b := sk.find_bone(bone)
		if b < 0:
			return
		var p := sk.get_bone_parent(b)
		var pr: Basis = (g[p] as Transform3D).basis if p >= 0 else Basis.IDENTITY
		entries.append({"b": b, "proxy": proxy, "f": f, "pr": pr, "lb": sk.get_bone_rest(b).basis, "drop": drop, "mode": "rot", "base": Basis.IDENTITY, "sgn": 1.0})
	add.call("pelvis", "hips", 1.0)
	add.call("spine_01", "torso", 0.3)
	add.call("spine_02", "torso", 0.35)
	add.call("spine_03", "torso", 0.35)
	add.call("neck_01", "head", 0.4)
	add.call("Head", "head", 0.6)
	for side in [["L", left], ["R", right]]:
		var s: String = side[1]
		var dsign := -1.0 if (g[sk.find_bone("upperarm" + s)] as Transform3D).origin.x > 0.0 else 1.0
		add.call("upperarm" + s, "arm" + side[0], 1.0, dsign * 1.38)
		add.call("lowerarm" + s, "fore" + side[0], 1.0)
		add.call("thigh" + s, "leg" + side[0], 1.0)
		add.call("calf" + s, "shin" + side[0], 1.0)
	pelvis = sk.find_bone("pelvis")
	pelvis_rest = sk.get_bone_rest(pelvis).origin

## o modelo vem de braços abertos (pose em T): este giro fixo põe os braços caídos ao lado do corpo
const ARM_DROP := 1.38

## Braços em 1ª pessoa: só braço, antebraço e dedos. Os braços apontam para frente (como o antigo fp_arms).
func setup_fp(skeleton: Skeleton3D, pivots: Dictionary) -> void:
	sk = skeleton
	piv = pivots
	rest = {}
	var n := sk.get_bone_count()
	var g: Array = []
	g.resize(n)
	for i in n:
		var p := sk.get_bone_parent(i)
		g[i] = (g[p] if p >= 0 else Transform3D.IDENTITY) * sk.get_bone_rest(i)
	var xl: float = (g[sk.find_bone("upperarm_l")] as Transform3D).origin.x
	var add := func(bone: String, proxy: String, base: Basis, mode: String, sgn: float) -> void:
		var b := sk.find_bone(bone)
		if b < 0 or not piv.has(proxy):
			return
		var p := sk.get_bone_parent(b)
		var pr: Basis = (g[p] as Transform3D).basis if p >= 0 else Basis.IDENTITY
		entries.append({"b": b, "proxy": proxy, "f": 1.0, "pr": pr, "lb": sk.get_bone_rest(b).basis, "drop": 0.0, "mode": mode, "base": base, "sgn": sgn})
	for side in ["L", "R"]:
		var suf := "_l" if (side == "L") == (xl > 0.0) else "_r"
		var xs: float = 1.0 if (g[sk.find_bone("upperarm" + suf)] as Transform3D).origin.x > 0.0 else -1.0
		# braço: de "aberto" (T) para "para frente" (+Z): gira no eixo Y
		var base := Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.UP, -xs * PI * 0.5 + xs * 0.14)
		add.call("upperarm" + suf, "arm" + side, base, "rot", xs)
		add.call("lowerarm" + suf, "fore" + side, Basis.IDENTITY, "rot", xs)
		var fingers := ["index", "middle", "ring", "pinky"]
		for i in 4:
			add.call("%s_01%s" % [fingers[i], suf], "fing%s%d" % [side, i], Basis.IDENTITY, "curl", xs)
			add.call("%s_02%s" % [fingers[i], suf], "fing%s%d" % [side, i], Basis.IDENTITY, "curl", xs)
			add.call("%s_03%s" % [fingers[i], suf], "fing%s%db" % [side, i], Basis.IDENTITY, "curl", xs)
		add.call("thumb_01" + suf, "thumb" + side, Basis.IDENTITY, "thumb", xs)
		add.call("thumb_02" + suf, "thumb" + side + "b", Basis.IDENTITY, "curl", xs)
		add.call("thumb_03" + suf, "thumb" + side + "b", Basis.IDENTITY, "curl", xs)

func _process(_dt: float) -> void:
	if sk == null or not sk.is_visible_in_tree():
		return
	for e in entries:
		var pv: Node3D = piv[e.proxy]
		var q := Quaternion(Basis.from_euler(pv.rotation))
		if e.f < 1.0:
			q = Quaternion.IDENTITY.slerp(q, e.f)
		var qb := Basis(q)
		if e.mode == "curl":
			# dedo: fechar a mão = girar no eixo Z do repouso (T-pose), para o lado certo
			qb = Basis(Vector3(0, 0, 1), -float(e.sgn) * pv.rotation.x)
		elif e.mode == "thumb":
			qb = Basis(Vector3(0, 1, 0), -float(e.sgn) * pv.rotation.y * 0.6) * Basis(Vector3(0, 0, 1), -float(e.sgn) * pv.rotation.x * 0.6)
		elif e.base != Basis.IDENTITY:
			qb = qb * (e.base as Basis)
		if e.drop != 0.0:
			qb = qb * Basis(Vector3(0, 0, 1), e.drop)
		var a: Basis = (e.pr as Basis).inverse() * qb * (e.pr as Basis)
		var pose: Basis = a * (e.lb as Basis)
		sk.set_bone_pose_rotation(e.b, pose.get_rotation_quaternion())
	if pelvis >= 0 and piv.has("hips"):
		var hp: Node3D = piv["hips"]
		var d: Vector3 = hp.position - (rest["hips"] as Vector3)
		sk.set_bone_pose_position(pelvis, pelvis_rest + d)
