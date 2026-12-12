class_name ProcAnim
## Animações feitas por código para dinos que têm esqueleto mas NÃO têm a animação que falta (voar, morder).
## Só GIRA ossos (nada de esticar a malha). Os eixos são descobertos pela geometria do esqueleto, então servem para qualquer modelo.

static func _find(sk: Skeleton3D, all: Array, none: Array = []) -> int:
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).to_lower()
		var ok := true
		for w in all:
			if n.find(w) < 0:
				ok = false
		for w in none:
			if n.find(w) >= 0:
				ok = false
		if ok:
			return i
	return -1

## Pose-base = 1º quadro da animação que vem no arquivo (ex.: asas abertas), ou o descanso. As animações feitas por código são somadas em cima dela.
static func make_base(sk: Skeleton3D, ap: AnimationPlayer) -> Dictionary:
	var n := sk.get_bone_count()
	var q: Array = []
	var pos: Array = []
	for i in n:
		q.append(sk.get_bone_rest(i).basis.get_rotation_quaternion())
		pos.append(sk.get_bone_rest(i).origin)
	for nm in ap.get_animation_list():
		if nm == "RESET" or nm.begins_with("proc_"):
			continue
		var an := ap.get_animation(nm)
		for i in an.get_track_count():
			var path := str(an.track_get_path(i))
			var b := sk.find_bone(path.get_slice(":", path.get_slice_count(":") - 1))
			if b < 0:
				continue
			match an.track_get_type(i):
				Animation.TYPE_ROTATION_3D: q[b] = an.rotation_track_interpolate(i, 0.0)
				Animation.TYPE_POSITION_3D: pos[b] = an.position_track_interpolate(i, 0.0)
		break
	var g: Array = []
	g.resize(n)
	for i in n:   # os pais vêm antes dos filhos na lista de ossos do Godot
		var p := sk.get_bone_parent(i)
		var t := Transform3D(Basis(q[i]), pos[i])
		g[i] = (g[p] as Transform3D) * t if p >= 0 else t
	return {"q": q, "g": g}

static var BASE := {}

static func _pos(sk: Skeleton3D, b: int) -> Vector3:
	return (BASE.g[b] as Transform3D).origin

static func _gq(sk: Skeleton3D, b: int) -> Quaternion:
	var p := sk.get_bone_parent(b)
	return (BASE.g[p] as Transform3D).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY

## rotação "no mundo" (eixo, ângulo) aplicada ao osso b, a partir da pose-base, vira rotação local do osso
static func _local(sk: Skeleton3D, b: int, axis: Vector3, ang: float) -> Quaternion:
	var gp := _gq(sk, b)
	var qr: Quaternion = BASE.q[b]
	return gp.inverse() * Quaternion(axis.normalized(), ang) * gp * qr

static func _track(an: Animation, ap: AnimationPlayer, sk: Skeleton3D, b: int) -> int:
	var root := ap.get_node(ap.root_node)
	var t := an.add_track(Animation.TYPE_ROTATION_3D)
	an.track_set_path(t, NodePath(str(root.get_path_to(sk)) + ":" + sk.get_bone_name(b)))
	an.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
	return t

static func _lib(ap: AnimationPlayer) -> AnimationLibrary:
	var lib := ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	return lib

## "para cima" no espaço do esqueleto (up_skel = direção do mundo para cima, já convertida para o espaço do esqueleto)
static func add_flap(ap: AnimationPlayer, sk: Skeleton3D, up: Vector3, nm := "proc_fly", dur := 0.7) -> bool:
	BASE = make_base(sk, ap)
	var chains := {}
	for side in ["right", "left"]:
		var sh := _find(sk, [side, "shoulder"])
		var el := _find(sk, [side, "elbow"])
		var wr := _find(sk, [side, "wrist"])
		if sh < 0 or el < 0 or wr < 0:
			return false
		chains[side] = [sh, el, wr]
	var head := _find(sk, ["head"], ["nub", "end"])
	var back := _find(sk, ["back1"])
	if head < 0 or back < 0:
		return false
	var lat: Vector3 = (_pos(sk, chains.right[0]) - _pos(sk, chains.left[0])).normalized()
	var fwd: Vector3 = (_pos(sk, head) - _pos(sk, back))
	fwd = (fwd - lat * fwd.dot(lat)).normalized()
	var an := Animation.new()
	an.length = dur
	an.loop_mode = Animation.LOOP_LINEAR
	var steps := 14
	for side in ["right", "left"]:
		var ch: Array = chains[side]
		var v: Vector3 = _pos(sk, ch[2]) - _pos(sk, ch[0])
		# sinal em que girar em volta de "fwd" leva a ponta da asa PARA CIMA
		var sgn := 1.0 if (Quaternion(fwd, 0.2) * v).dot(up) > v.dot(up) else -1.0
		var amps := [0.62, 0.42, 0.30]
		var lags := [0.0, 0.7, 1.3]
		for k in 3:
			var tr := _track(an, ap, sk, ch[k])
			for i in steps + 1:
				var t := dur * float(i) / steps
				var ph := TAU * float(i) / steps
				var a := sgn * (float(amps[k]) * (sin(ph - float(lags[k])) + 0.18 * sin(2.0 * (ph - float(lags[k])))) + (0.12 if k == 0 else 0.0))
				an.rotation_track_insert_key(tr, t, _local(sk, ch[k], fwd, a))
	# corpo sobe e desce um pouco (gira em volta do eixo lateral)
	var tr2 := _track(an, ap, sk, back)
	var s2 := 1.0 if (Quaternion(lat, 0.2) * fwd).dot(up) > fwd.dot(up) else -1.0
	for i in steps + 1:
		an.rotation_track_insert_key(tr2, dur * float(i) / steps, _local(sk, back, lat, s2 * 0.05 * sin(TAU * float(i) / steps + 1.2)))
	_lib(ap).add_animation(nm, an)
	return true

## Mordida: abre a boca devagar, FECHA rápido (aqui sai o dano, ~45% do tempo), pescoço e cabeça baixam junto.
## butt = true: ataque de CABEÇADA (boca quase fechada, pescoço e cabeça batem forte), ex.: ceratosaurus com o chifre
static func add_bite(ap: AnimationPlayer, sk: Skeleton3D, up: Vector3, nm := "proc_attack", dur := 1.3, butt := false) -> bool:
	BASE = make_base(sk, ap)
	var jaw := _find(sk, ["jaw"])
	var head := _find(sk, ["head"], ["nub", "end", "top"])
	if jaw < 0 or head < 0:
		return false
	var necks := []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).to_lower()
		if n.find("neck") >= 0:
			necks.append(i)
	var back := _find(sk, ["back1"])
	if back < 0:
		back = _find(sk, ["spine"])
	var base: Vector3 = _pos(sk, necks[0]) if not necks.is_empty() else _pos(sk, head)
	var fwd: Vector3 = (_pos(sk, head) - (_pos(sk, back) if back >= 0 else base))
	# eixo lateral: perpendicular à frente e ao "para cima"
	var lat := fwd.cross(up).normalized()
	fwd = (fwd - up * fwd.dot(up)).normalized()
	lat = fwd.cross(up).normalized()
	# ponta da mandíbula: filho do osso da mandíbula, ou a frente da cabeça
	var tip := _pos(sk, jaw) + fwd * 0.1
	for c in sk.get_bone_children(jaw):
		tip = _pos(sk, c)
	var jv := tip - _pos(sk, jaw)
	var js := 1.0 if (Quaternion(lat, 0.2) * jv).dot(up) < jv.dot(up) else -1.0     # + abre a boca (ponta desce)
	var hv := _pos(sk, head) - base
	var hs := 1.0 if (Quaternion(lat, 0.2) * fwd).dot(up) < fwd.dot(up) else -1.0   # + baixa a cabeça
	var an := Animation.new()
	an.length = dur
	an.loop_mode = Animation.LOOP_NONE
	var jt := _track(an, ap, sk, jaw)
	# (tempo, boca) : abre -> segura -> fecha rápido -> volta
	var jk := [[0.0, 0.0], [0.18 * dur, 0.15], [0.40 * dur, 0.70], [0.44 * dur, 0.72], [0.47 * dur, -0.02], [0.60 * dur, 0.0], [dur, 0.0]]
	for k in jk:
		an.rotation_track_insert_key(jt, k[0], _local(sk, jaw, lat, js * float(k[1]) * (0.0 if butt else 0.75)))
	# pescoço e cabeça: sobem um pouco, baixam na mordida, voltam
	var dk := [[0.0, 0.0], [0.30 * dur, -0.30], [0.44 * dur, 0.55], [0.62 * dur, 0.25], [dur, 0.0]]
	var parts := []
	for n in necks:
		parts.append([n, 1.0 / float(maxi(necks.size(), 1))])
	parts.append([head, 0.5])
	for p in parts:
		var tr := _track(an, ap, sk, p[0])
		for k in dk:
			an.rotation_track_insert_key(tr, k[0], _local(sk, p[0], lat, hs * float(k[1]) * (1.1 if butt else 0.55) * float(p[1])))
	_lib(ap).add_animation(nm, an)
	return true

## Dinos do auto-rig (tools/autorig.py): ossos back1, tail1-4, back2, neck1-2, head, jaw, upleg_L/R, loleg_L/R, foot_L/R.
## Cria parado, andar e correr só GIRANDO ossos (nada de esticar). A mordida vem de add_bite.
static func add_rigged(ap: AnimationPlayer, sk: Skeleton3D, up: Vector3) -> bool:
	BASE = make_base(sk, ap)
	var back := _find(sk, ["back1"])
	var head := _find(sk, ["head"], ["nub", "end", "top"])
	var quad := _find(sk, ["upleg_lf"]) >= 0
	var sufs: Array = ["lf", "rf", "lh", "rh"] if quad else ["l", "r"]
	var phs := {"l": 0.0, "r": PI, "lf": 0.0, "rh": 0.0, "rf": PI, "lh": PI}
	if back < 0 or head < 0 or _find(sk, ["upleg_" + sufs[0]]) < 0:
		return false
	var fwd: Vector3 = _pos(sk, head) - _pos(sk, back)
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var lat := fwd.cross(up).normalized()
	var legs := {}
	for sd in sufs:
		var u := _find(sk, ["upleg_" + sd])
		var lo := _find(sk, ["loleg_" + sd])
		var ft := _find(sk, ["foot_" + sd])
		var v: Vector3 = _pos(sk, lo) - _pos(sk, u)
		var sgn := 1.0 if (Quaternion(lat, 0.2) * v).dot(fwd) > v.dot(fwd) else -1.0   # + = perna vai para a frente
		legs[sd] = [u, lo, ft, sgn]
	var tails := []
	for k in range(1, 5):
		var tb := sk.find_bone("tail%d" % k)
		if tb >= 0:
			tails.append(tb)
	var necks := []
	for nm in ["neck1", "neck2"]:
		var nb := sk.find_bone(nm)
		if nb >= 0:
			necks.append(nb)
	var back2 := sk.find_bone("back2")
	var ts := 1.0 if (Quaternion(up, 0.2) * fwd).dot(lat) > fwd.dot(lat) else -1.0
	var ps := 1.0 if (Quaternion(lat, 0.2) * fwd).dot(up) > fwd.dot(up) else -1.0   # + = foco sobe
	var cfg := {"walk": [1.0, 0.45, 0.55, 0.9], "run": [0.6, 0.62, 0.8, 1.0]}
	if quad:
		cfg = {"walk": [1.2, 0.26, 0.34, 0.5], "run": [0.7, 0.40, 0.5, 0.6]}   # quatro patas: passos mais curtos (perna dobrada demais virava "lâmina")   # duração, amplitude da coxa, joelho, cauda
	for nm in ["walk", "run"]:
		var c: Array = cfg[nm]
		var dur: float = c[0]
		var an := Animation.new()
		an.length = dur
		an.loop_mode = Animation.LOOP_LINEAR
		var steps := 16
		for sd in sufs:
			var lg: Array = legs[sd]
			var off: float = phs[sd]
			var tu := _track(an, ap, sk, lg[0])
			var tl := _track(an, ap, sk, lg[1])
			var tf := _track(an, ap, sk, lg[2])
			for i in steps + 1:
				var ph := TAU * float(i) / steps + off
				var thigh: float = float(lg[3]) * float(c[1]) * sin(ph)
				var knee: float = -float(lg[3]) * float(c[2]) * maxf(0.0, cos(ph)) - float(lg[3]) * 0.12
				var foot: float = -(thigh + knee) * 0.6
				var t := dur * float(i) / steps
				an.rotation_track_insert_key(tu, t, _local(sk, lg[0], lat, thigh))
				an.rotation_track_insert_key(tl, t, _local(sk, lg[1], lat, knee))
				an.rotation_track_insert_key(tf, t, _local(sk, lg[2], lat, foot))
		for k in tails.size():
			var tt := _track(an, ap, sk, tails[k])
			for i in steps + 1:
				var ph := TAU * float(i) / steps - 0.8 * k
				an.rotation_track_insert_key(tt, dur * float(i) / steps, _local(sk, tails[k], up, ts * 0.16 * float(c[3]) * sin(ph)))
		var tb := _track(an, ap, sk, back)
		for i in steps + 1:
			var ph := TAU * float(i) / steps
			an.rotation_track_insert_key(tb, dur * float(i) / steps, _local(sk, back, fwd, 0.04 * sin(ph)))
		for nk in necks:
			var tn := _track(an, ap, sk, nk)
			for i in steps + 1:
				var ph := TAU * 2.0 * float(i) / steps
				an.rotation_track_insert_key(tn, dur * float(i) / steps, _local(sk, nk, lat, -ps * 0.04 * sin(ph + 0.6)))
		_lib(ap).add_animation("proc_" + nm, an)
	# parado: respira, cauda balança devagar
	var an := Animation.new()
	an.length = 3.2
	an.loop_mode = Animation.LOOP_LINEAR
	for k in tails.size():
		var tt := _track(an, ap, sk, tails[k])
		for i in 17:
			var ph := TAU * float(i) / 16.0 - 0.9 * k
			an.rotation_track_insert_key(tt, 3.2 * float(i) / 16.0, _local(sk, tails[k], up, ts * 0.07 * sin(ph)))
	var chest := back2 if back2 >= 0 else back
	var tc := _track(an, ap, sk, chest)
	for i in 17:
		an.rotation_track_insert_key(tc, 3.2 * float(i) / 16.0, _local(sk, chest, lat, ps * 0.018 * sin(TAU * float(i) / 16.0)))
	for nk in necks:
		var tn := _track(an, ap, sk, nk)
		for i in 17:
			an.rotation_track_insert_key(tn, 3.2 * float(i) / 16.0, _local(sk, nk, lat, ps * 0.025 * sin(TAU * float(i) / 16.0 - 0.8)))
	_lib(ap).add_animation("proc_idle", an)
	return true
