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
var t := 0.0
var fingers: Array = []     # dedos do corpo (3ª pessoa): {b, pr, lb, sgn, i}
var hands: Array = []       # BoneAttachment das mãos (para saber se está segurando algo)
var holding_node: Node = null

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
	var add := func(bone: String, proxy: String, f: float, drop: float = 0.0, mode: String = "rot", sgn: float = 1.0) -> void:
		var b := sk.find_bone(bone)
		if b < 0:
			return
		var p := sk.get_bone_parent(b)
		var pr: Basis = (g[p] as Transform3D).basis if p >= 0 else Basis.IDENTITY
		entries.append({"b": b, "proxy": proxy, "f": f, "pr": pr, "lb": sk.get_bone_rest(b).basis, "drop": drop, "mode": mode, "base": Basis.IDENTITY, "sgn": sgn})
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
		add.call("lowerarm" + s, "fore" + side[0], 1.0, 0.0, "elbow", -dsign)
		add.call("thigh" + s, "leg" + side[0], 1.0)
		add.call("calf" + s, "shin" + side[0], 1.0)
	pelvis = sk.find_bone("pelvis")
	pelvis_rest = sk.get_bone_rest(pelvis).origin
	# dedos: relaxados e vivos; fecham quando a mão segura algo
	var names := ["index", "middle", "ring", "pinky"]
	for side in ["_l", "_r"]:
		var bl := sk.find_bone("upperarm" + side)
		var sg: float = 1.0 if (g[bl] as Transform3D).origin.x > 0.0 else -1.0
		for fi in 4:
			for seg in ["_01", "_02", "_03"]:
				var b := sk.find_bone(names[fi] + seg + side)
				if b >= 0:
					var p := sk.get_bone_parent(b)
					fingers.append({"b": b, "pr": (g[p] as Transform3D).basis, "lb": sk.get_bone_rest(b).basis, "sgn": sg, "i": fi, "side": side, "seg": seg})
		for seg in ["_01", "_02", "_03"]:
			var tb := sk.find_bone("thumb" + seg + side)
			if tb >= 0:
				var tp := sk.get_bone_parent(tb)
				fingers.append({"b": tb, "pr": (g[tp] as Transform3D).basis, "lb": sk.get_bone_rest(tb).basis, "sgn": sg, "i": 4, "side": side, "seg": seg})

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

func _process(dt: float) -> void:
	if sk == null or not sk.is_visible_in_tree():
		return
	t += dt
	# quanto o personagem está andando (pela amplitude da perna) e em que fase do passo
	var walk := 0.0
	var phase := 0.0
	if piv.has("legL"):
		phase = (piv["legL"] as Node3D).rotation.x
		walk = clampf(absf(phase) / 0.5, 0.0, 1.0)
	var breath := sin(t * 1.7) * (1.0 - walk * 0.6)
	# correndo: passada mais larga => mais flexão de cotovelo e joelho, tronco inclinado, costas girando
	var run := clampf((absf(phase) - 0.55) / 0.45, 0.0, 1.0)
	var phR := 0.0
	if piv.has("legR"):
		phR = (piv["legR"] as Node3D).rotation.x
	for e in entries:
		var pv: Node3D = piv[e.proxy]
		var rot: Vector3 = pv.rotation
		if e.mode == "rot" and e.drop != 0.0:
			rot.x *= 1.55        # braços balançam mais ao andar
		var q := Quaternion(Basis.from_euler(rot))
		if e.proxy == "torso":
			# respirar parado, girar o tronco contra o passo e inclinar um pouco para frente
			q = q * Quaternion(Vector3(1, 0, 0), 0.05 + 0.018 * breath + 0.24 * run) * Quaternion(Vector3(0, 1, 0), -phase * (0.28 + 0.3 * run)) * Quaternion(Vector3(0, 0, 1), phase * (0.05 + 0.04 * run))
		elif e.proxy == "hips":
			q = q * Quaternion(Vector3(0, 0, 1), phase * 0.07) * Quaternion(Vector3(0, 1, 0), phase * 0.16)
		elif e.proxy == "head":
			q = q * Quaternion(Vector3(0, 1, 0), -phase * 0.12 + sin(t * 0.6) * 0.04)
		# postura natural de quem está de pé (não duro): joelhos e cotovelos dobrados, peso trocando de perna devagar
		var calm := 1.0 - walk
		var sway := sin(t * 0.7)
		if e.proxy == "legL":
			q = q * Quaternion(Vector3(1, 0, 0), -0.10 * calm - 0.04 * sway * calm)
		elif e.proxy == "legR":
			q = q * Quaternion(Vector3(1, 0, 0), -0.10 * calm + 0.04 * sway * calm)
		elif e.proxy == "shinL":
			q = q * Quaternion(Vector3(1, 0, 0), 0.20 * calm + 0.04 * maxf(sway, 0.0) * calm + (0.25 + 0.9 * run) * maxf(phase, 0.0) * walk)
		elif e.proxy == "shinR":
			q = q * Quaternion(Vector3(1, 0, 0), 0.20 * calm + 0.04 * maxf(-sway, 0.0) * calm + (0.25 + 0.9 * run) * maxf(phR, 0.0) * walk)
		elif e.proxy == "armL" or e.proxy == "armR":
			q = q * Quaternion(Vector3(1, 0, 0), -0.14 - 0.02 * breath) * Quaternion(Vector3(0, 0, 1), (0.05 if e.proxy == "armL" else -0.05))
		if e.f < 1.0:
			q = Quaternion.IDENTITY.slerp(q, e.f)
		var qb := Basis(q)
		if e.mode == "elbow":
			# cotovelo = dobradiça no eixo vertical do modelo em T (o braço deita no eixo X); dobra para a frente
			var flex := clampf(-pv.rotation.x + 0.38 + 0.03 * breath + 0.45 * walk + 1.3 * run, 0.0, 2.4)
			qb = Basis(Vector3(0, 1, 0), -float(e.sgn) * flex)
		elif e.mode == "curl":
			qb = Basis(Vector3(0, 0, 1), -float(e.sgn) * pv.rotation.x)
		elif e.mode == "thumb":
			qb = Basis(Vector3(0, 1, 0), -float(e.sgn) * pv.rotation.y * 0.6) * Basis(Vector3(0, 0, 1), -float(e.sgn) * pv.rotation.x * 0.6)
		elif e.base != Basis.IDENTITY:
			qb = qb * (e.base as Basis)
		if e.drop != 0.0:
			# cotovelo sempre um pouco dobrado e ombros relaxados
			qb = qb * Basis(Vector3(0, 0, 1), e.drop)
		var a: Basis = (e.pr as Basis).inverse() * qb * (e.pr as Basis)
		var pose: Basis = a * (e.lb as Basis)
		sk.set_bone_pose_rotation(e.b, pose.get_rotation_quaternion())
	if pelvis >= 0 and piv.has("hips"):
		var hp: Node3D = piv["hips"]
		var d: Vector3 = hp.position - (rest["hips"] as Vector3)
		d.y += -0.012 * walk - 0.03 * (1.0 - walk)
		sk.set_bone_pose_position(pelvis, pelvis_rest + d)
	# dedos do corpo (3ª pessoa)
	for f in fingers:
		var grip_node: Node = null
		var hand_name: String = "Hand_l" if f.side == "_l" else "Hand_r"
		var hn := sk.get_node_or_null(hand_name)
		var holding: bool = hn != null and hn.get_child_count() > 0
		var curl: float = 0.22 + 0.06 * sin(t * 1.3 + float(f.i) * 0.9)
		if walk > 0.1:
			curl += 0.1
		if holding:
			curl = 0.9 + float(f.i) * 0.05
		if f.seg == "_01":
			curl *= 0.8
		var qf := Basis(Vector3(0, 0, 1), -float(f.sgn) * curl)
		if f.i == 4:
			qf = Basis(Vector3(0, 1, 0), -float(f.sgn) * curl * 0.5) * Basis(Vector3(0, 0, 1), -float(f.sgn) * curl * 0.5)
		var af: Basis = (f.pr as Basis).inverse() * qf * (f.pr as Basis)
		sk.set_bone_pose_rotation(f.b, (af * (f.lb as Basis)).get_rotation_quaternion())
