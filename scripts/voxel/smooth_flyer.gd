class_name SmoothFlyer
extends RefCounted
## Dinossauros voadores em malha suave (asas largas e grossas, bico, crista, olhos). Esqueleto de Node3D compatível com VoxelAnimator.

const SP := {
	"pteranodon": {"S": 1.0, "span": 3.2, "c0": 1.45, "c1": 0.4, "sweep": 0.9, "body": Vector3(0.38, 0.34, 0.9), "beak": 1.6, "crest": "long", "tail": "tube", "hook": false, "scallop": true, "pouch": true,
		"back": Color(0.45, 0.5, 0.52), "belly": Color(0.9, 0.84, 0.72), "wing": Color(0.88, 0.58, 0.56), "wing2": Color(0.7, 0.36, 0.4), "beakc": Color(0.92, 0.82, 0.55), "crestc": Color(0.9, 0.38, 0.25)},
	"quetzal": {"S": 2.0, "span": 6.6, "c0": 1.5, "c1": 0.5, "sweep": 0.85, "nk": 1.15, "body": Vector3(0.42, 0.38, 1.0), "beak": 2.9, "crest": "long", "tail": "tube", "hook": false, "scallop": true,
		"back": Color(0.32, 0.4, 0.2), "belly": Color(0.78, 0.4, 0.4), "wing": Color(0.84, 0.42, 0.44), "wing2": Color(0.62, 0.22, 0.3), "beakc": Color(0.82, 0.72, 0.5), "crestc": Color(0.8, 0.7, 0.45), "head": Color(0.8, 0.7, 0.48)},
	"argentavis": {"S": 2.5, "span": 8.3, "c0": 1.9, "c1": 0.9, "sweep": 0.3, "nk": 1.8, "plume": 16, "pants": true, "body": Vector3(0.66, 0.6, 1.05), "beak": 0.6, "crest": "none", "tail": "fan", "hook": true, "scallop": false, "feathers": true, "ruff": true,
		"back": Color(0.36, 0.39, 0.45), "belly": Color(0.78, 0.8, 0.84), "wing": Color(0.42, 0.45, 0.5), "wing2": Color(0.9, 0.92, 0.95), "beakc": Color(0.42, 0.4, 0.38), "crestc": Color(0.93, 0.94, 0.97), "head": Color(0.7, 0.58, 0.56)},
	"tapejara": {"S": 0.9, "span": 2.7, "c0": 1.3, "c1": 0.45, "sweep": 0.8, "nk": 1.2, "body": Vector3(0.42, 0.38, 0.8), "beak": 0.55, "crest": "sail", "tail": "tube", "hook": false, "scallop": true, "claw": true,
		"back": Color(0.34, 0.25, 0.18), "belly": Color(0.7, 0.5, 0.3), "wing": Color(0.96, 0.6, 0.18), "wing2": Color(0.76, 0.34, 0.08), "beakc": Color(0.3, 0.22, 0.16), "crestc": Color(0.93, 0.58, 0.22), "head": Color(0.3, 0.22, 0.17)},
	"dimorphodon": {"S": 0.45, "span": 1.1, "c0": 1.0, "c1": 0.4, "sweep": 0.6, "nk": 1.2, "body": Vector3(0.4, 0.34, 0.8), "beak": 0.7, "crest": "none", "tail": "diamond", "hook": true, "teeth": true, "scallop": true, "bighead": true,
		"back": Color(0.5, 0.3, 0.65), "belly": Color(0.95, 0.8, 0.6), "wing": Color(0.62, 0.4, 0.7), "wing2": Color(0.3, 0.18, 0.4), "beakc": Color(0.95, 0.75, 0.4), "crestc": Color(0.9, 0.5, 0.3)},
	"wyvern_fire": {"S": 2.6, "span": 7.4, "c0": 1.7, "c1": 0.5, "sweep": 0.75, "nk": 1.35, "body": Vector3(0.58, 0.52, 1.15), "beak": 1.0, "crest": "horns", "tail": "tube", "hook": false, "scallop": true, "teeth": true, "bighead": true,
		"back": Color(0.62, 0.2, 0.1), "belly": Color(0.9, 0.6, 0.3), "wing": Color(0.95, 0.52, 0.22), "wing2": Color(0.7, 0.22, 0.1), "beakc": Color(0.3, 0.14, 0.1), "crestc": Color(0.25, 0.12, 0.09), "head": Color(0.5, 0.17, 0.1)},
	"wyvern_ice": {"S": 2.6, "span": 7.4, "c0": 1.7, "c1": 0.5, "sweep": 0.75, "nk": 1.35, "body": Vector3(0.58, 0.52, 1.15), "beak": 1.0, "crest": "horns", "tail": "tube", "hook": false, "scallop": true, "teeth": true, "bighead": true,
		"back": Color(0.86, 0.9, 0.95), "belly": Color(0.95, 0.97, 1.0), "wing": Color(0.78, 0.86, 0.95), "wing2": Color(0.5, 0.66, 0.86), "beakc": Color(0.55, 0.62, 0.7), "crestc": Color(0.55, 0.82, 0.92), "head": Color(0.88, 0.92, 0.96)},
	"wyvern_crystal": {"S": 2.6, "span": 7.4, "c0": 1.7, "c1": 0.5, "sweep": 0.75, "nk": 1.35, "body": Vector3(0.58, 0.52, 1.15), "beak": 1.0, "crest": "horns", "tail": "tube", "hook": false, "scallop": true, "teeth": true, "bighead": true,
		"back": Color(0.14, 0.24, 0.28), "belly": Color(0.2, 0.45, 0.48), "wing": Color(0.14, 0.62, 0.58), "wing2": Color(0.08, 0.36, 0.42), "beakc": Color(0.1, 0.18, 0.2), "crestc": Color(0.25, 0.9, 0.82), "head": Color(0.12, 0.22, 0.26)},
	"griffin": {"S": 2.0, "span": 6.0, "c0": 1.7, "c1": 0.8, "sweep": 0.3, "nk": 1.5, "plume": 12, "pants": true, "body": Vector3(0.6, 0.54, 1.2), "beak": 0.6, "crest": "none", "tail": "fan", "hook": true, "scallop": false, "feathers": true, "ruff": true,
		"back": Color(0.62, 0.38, 0.14), "belly": Color(0.85, 0.65, 0.35), "wing": Color(0.5, 0.3, 0.12), "wing2": Color(0.24, 0.14, 0.08), "beakc": Color(0.95, 0.8, 0.3), "crestc": Color(0.8, 0.55, 0.25), "head": Color(0.75, 0.55, 0.3)},
	"fjordhawk": {"S": 1.0, "span": 3.6, "c0": 1.5, "c1": 0.75, "sweep": 0.3, "nk": 1.4, "plume": 10, "body": Vector3(0.5, 0.46, 0.95), "beak": 0.5, "crest": "small", "tail": "fan", "hook": true, "scallop": false, "feathers": true,
		"back": Color(0.4, 0.3, 0.22), "belly": Color(0.92, 0.88, 0.8), "wing": Color(0.42, 0.32, 0.25), "wing2": Color(0.92, 0.88, 0.8), "beakc": Color(0.95, 0.75, 0.25), "crestc": Color(0.9, 0.85, 0.75), "head": Color(0.9, 0.86, 0.78)},
	"vampire_bat": {"S": 1.5, "span": 4.4, "c0": 1.4, "c1": 0.35, "sweep": 1.0, "nk": 1.0, "body": Vector3(0.42, 0.4, 0.8), "beak": 0.35, "crest": "ears", "tail": "diamond", "hook": false, "scallop": true, "teeth": true, "bighead": true,
		"back": Color(0.3, 0.1, 0.13), "belly": Color(0.45, 0.2, 0.22), "wing": Color(0.5, 0.14, 0.2), "wing2": Color(0.25, 0.07, 0.12), "beakc": Color(0.2, 0.08, 0.1), "crestc": Color(0.45, 0.14, 0.18), "head": Color(0.3, 0.1, 0.13)},
}

static func _mi(b: SmoothProps.B, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothProps._finish(b)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _eye(b: SmoothProps.B, c: Vector3, r: float) -> void:
	SmoothProps.blob(b, c, Vector3(r, r, r), Color(1, 1, 0.95), Color(0.9, 0.9, 0.85), 8, 5, 0.0, 1)
	SmoothProps.blob(b, c + Vector3(signf(c.x) * r * 0.35, 0, r * 0.55), Vector3(r, r, r) * 0.62, Color(0.05, 0.04, 0.06), Color(0.02, 0.02, 0.03), 7, 4, 0.0, 1)

const FINGERS := [0.6, 0.74, 0.88, 1.0]
const WRIST := 0.46   # onde a asa dobra (cotovelo/pulso), fração da envergadura

## borda de ataque da asa no espaço do pivô da asa (dobra para trás depois do pulso)
static func _lead(side: float, P: Dictionary, S: float, t: float) -> Vector3:
	var back: float = P.sweep * S * (0.22 * t + 2.2 * pow(maxf(t - WRIST, 0.0), 1.5))
	return Vector3(side * float(P.span) * t, 0.10 * S * sin(t * PI) - 0.20 * S * t * t, -back)

static func _chord(P: Dictionary, S: float, t: float) -> float:
	var ch: float = lerpf(P.c0, P.c1, t) * S
	ch *= 1.0 - 0.55 * pow(t, 5.0)  # ponta afinando
	if bool(P.get("scallop", false)) and t > 0.5:
		# membrana esticada em cada dedo e afundando entre eles (como nas fotos 46 e 48)
		var d := 1.0
		for tf in FINGERS:
			d = minf(d, absf(t - tf))
		ch *= 1.0 - 0.34 * pow(clampf(d / 0.065, 0.0, 1.0), 1.3)
	return ch

## faixa de asa com espessura de aerofólio (grossa no bordo de ataque, fina atrás)
static func _foil(b: SmoothProps.B, side: float, P: Dictionary, S: float, t0: float, t1: float, n: int, origin: Vector3) -> void:
	var rows := [0.0, 0.18, 0.5, 1.0]
	var thick := [0.045, 0.05, 0.026, 0.0]
	var base := b.v.size()
	for i in n + 1:
		var t := lerpf(t0, t1, float(i) / float(n))
		var lead := _lead(side, P, S, t) - origin
		var trail := lead + Vector3(0, -0.03 * S, -_chord(P, S, t))
		var col_a: Color = (P.wing as Color).lerp(P.wing2, t * 0.65)
		for r in 4:
			var pos: Vector3 = lead.lerp(trail, rows[r])
			var th: float = thick[r] * S * (1.0 - 0.5 * t)
			var cc: Color = col_a.lightened(0.14 - 0.3 * rows[r])
			b.v.append(pos + Vector3(0, th, 0)); b.n.append(Vector3.UP); b.c.append(cc)
			b.v.append(pos - Vector3(0, th, 0)); b.n.append(Vector3.DOWN); b.c.append(cc.darkened(0.12))
	for i in n:
		for r in 3:
			var a := base + (i * 4 + r) * 2
			var a2 := base + ((i + 1) * 4 + r) * 2
			# cima
			b.i.append_array([a, a2, a2 + 2, a, a2 + 2, a + 2])
			# baixo
			b.i.append_array([a + 1, a2 + 3, a2 + 1, a + 1, a + 3, a2 + 3])
		# bordo de ataque redondo (liga cima e baixo)
		var l0 := base + (i * 4) * 2
		var l1 := base + ((i + 1) * 4) * 2
		b.i.append_array([l0, l1, l1 + 1, l0, l1 + 1, l0 + 1])

## penas: fileira ao longo da borda de fuga (aves) com as primárias abertas em leque na ponta
static func _feathers(b: SmoothProps.B, side: float, P: Dictionary, S: float, t0: float, t1: float, count: int, origin: Vector3) -> void:
	for k in count:
		var t := lerpf(t0, t1, float(k) / float(maxf(count - 1, 1)))
		var lead := _lead(side, P, S, t) - origin
		var root := lead + Vector3(0, -0.04 * S, -_chord(P, S, t) * 0.78)
		var fan: float = smoothstep(0.62, 1.0, t)
		var dir := Vector3(side * (0.18 + 0.9 * fan), -0.02, -1.0).normalized()
		var ln: float = (0.5 + 0.55 * fan) * S * float(P.get("fl", 1.0))
		var w: float = 0.26 * S
		var c0: Color = (P.wing as Color).lerp(P.wing2, 0.3 + 0.6 * t)
		SmoothProps.blade(b, root, dir, ln, w, 0.1 * S, c0, (P.wing2 as Color), 3)

## ossos dos dedos (pterossauros): do pulso à borda de fuga, deixam a membrana com forma de asa de verdade
static func _fingers(b: SmoothProps.B, side: float, P: Dictionary, S: float, origin: Vector3) -> void:
	var wr := _lead(side, P, S, WRIST) - origin
	for tf in FINGERS:
		var tp := _lead(side, P, S, float(tf)) - origin + Vector3(0, -0.02 * S, -_chord(P, S, float(tf)) * 0.98)
		var bone: Color = (P.beakc as Color).lerp(P.back as Color, 0.55)
		SmoothProps.tube(b, wr + Vector3(0, 0.03 * S, -0.03 * S), tp, 0.04 * S, 0.016 * S, 5, bone, bone.darkened(0.3), true)

static func _arm(b: SmoothProps.B, side: float, P: Dictionary, S: float, t0: float, t1: float, origin: Vector3, r0: float, r1: float) -> void:
	SmoothProps.tube(b, _lead(side, P, S, t0) - origin, _lead(side, P, S, t1) - origin, r0 * S, r1 * S, 7, (P.back as Color), (P.back as Color).darkened(0.15), true)

static func build(sid: String, shadows: bool = false) -> Node3D:
	var P: Dictionary = SP.get(sid, SP["pteranodon"])
	var S: float = P.S
	var root := Node3D.new()
	var piv := {}
	var rest := {}
	var mk := func(nm: String, parent: Node3D, pos: Vector3) -> Node3D:
		var n := Node3D.new()
		n.name = nm
		n.position = pos
		parent.add_child(n)
		piv[nm] = n
		rest[nm] = pos
		return n
	var body: Node3D = mk.call("body", root, Vector3(0, 0.78 * S, 0))
	var bb := SmoothProps.B.new()
	var br: Vector3 = (P.body as Vector3) * S
	SmoothProps.blob(bb, Vector3.ZERO, br, (P.back as Color).lightened(0.12), (P.belly as Color), 12, 8, 0.0, 1)
	SmoothProps.blob(bb, Vector3(0, 0.04 * S, 0.45 * S), Vector3(br.x * 0.9, br.y * 0.95, br.z * 0.55), (P.back as Color).lightened(0.08), (P.belly as Color), 10, 6, 0.0, 2)
	# cauda
	match str(P.tail):
		"tube":
			SmoothProps.tube(bb, Vector3(0, 0, -0.6 * S), Vector3(0, -0.06 * S, -1.5 * S), 0.14 * S, 0.03 * S, 7, (P.back as Color), (P.back as Color).darkened(0.1), true)
		"diamond":
			SmoothProps.tube(bb, Vector3(0, 0, -0.6 * S), Vector3(0, -0.05 * S, -1.9 * S), 0.12 * S, 0.03 * S, 7, (P.back as Color), (P.back as Color).darkened(0.1), true)
			SmoothProps.blob(bb, Vector3(0, -0.05 * S, -2.0 * S), Vector3(0.22 * S, 0.04 * S, 0.3 * S), (P.crestc as Color), (P.crestc as Color).darkened(0.2), 8, 4, 0.0, 3)
		"fan":
			for k in 11:
				var a := (float(k) - 5.0) * 0.14
				SmoothProps.blade(bb, Vector3(0, 0, -0.6 * S), Vector3(sin(a), -0.05, -cos(a)), 1.35 * S, 0.3 * S, 0.1 * S, (P.wing as Color), (P.wing2 as Color), 3)
	# plumagem: fileiras de penas cobrindo costas e flancos (aves grandes)
	if P.has("plume"):
		var rows := 5
		for r in rows:
			var zz := lerpf(0.55, -0.45, float(r) / float(rows - 1)) * S
			for k in int(P.plume):
				var ang := lerpf(-1.25, 1.25, float(k) / float(int(P.plume) - 1))
				var rp := Vector3(sin(ang) * br.x * 0.95, cos(ang) * br.y * 0.9, zz)
				var col: Color = (P.back as Color).lerp(P.wing2 as Color, 0.25 + 0.5 * float(r) / float(rows)).lightened(0.05 * float(k % 2))
				SmoothProps.blade(bb, rp, Vector3(sin(ang) * 0.5, -0.15, -1.0), 0.55 * S, 0.2 * S, 0.12 * S, col, col.darkened(0.25), 2)
	if bool(P.get("pants", false)):
		for sx3 in [-1.0, 1.0]:
			for k in 6:
				var a3 := (float(k) - 2.5) * 0.25
				SmoothProps.blade(bb, Vector3(0.28 * S * sx3, -0.3 * S, -0.1 * S + a3 * 0.2 * S), Vector3(sx3 * 0.25, -1.0, -0.2), 0.6 * S, 0.22 * S, 0.0, (P.wing as Color).lightened(0.1), (P.wing2 as Color), 2)
	body.add_child(_mi(bb, shadows))
	# pescoço
	var neck: Node3D = mk.call("neck", body, Vector3(0, 0.12 * S, 0.62 * S))
	var nb := SmoothProps.B.new()
	var neck_dir := Vector3(0, 0.3 * S, 0.5 * S)
	if sid == "quetzal":
		neck_dir = Vector3(0, 0.45 * S, 0.7 * S)
	SmoothProps.tube(nb, Vector3.ZERO, neck_dir, 0.16 * S * float(P.get("nk", 1.0)), 0.11 * S * float(P.get("nk", 1.0)), 8, (P.back as Color), (P.get("head", P.back) as Color) if sid == "argentavis" else (P.back as Color), false)
	if bool(P.get("ruff", false)):
		SmoothProps.blob(nb, Vector3(0, 0.02 * S, 0.05 * S), Vector3(0.3 * S, 0.22 * S, 0.3 * S), Color(0.97, 0.95, 0.9), Color(0.85, 0.8, 0.72), 9, 5, 0.18, 7)
	neck.add_child(_mi(nb, shadows))
	# cabeça
	var head: Node3D = mk.call("head", neck, neck_dir)
	var hb := SmoothProps.B.new()
	var hk := 1.35 if bool(P.get("bighead", false)) else 1.0
	var hc: Color = P.get("head", P.back)
	SmoothProps.blob(hb, Vector3(0, 0.04 * S, 0.18 * S), Vector3(0.2, 0.18, 0.34) * S * hk, hc.lightened(0.12), hc.darkened(0.05), 10, 6, 0.0, 4)
	var bl: float = P.beak
	var beak_start := Vector3(0, 0.0, 0.42 * S * hk)
	SmoothProps.tube(hb, beak_start, beak_start + Vector3(0, -0.02 * S, bl * S), 0.1 * S * hk, 0.012 * S, 8, P.beakc, (P.beakc as Color).lightened(0.1), true)
	if bool(P.hook):
		SmoothProps.cone(hb, beak_start + Vector3(0, -0.02 * S, bl * S * 0.95), 0.07 * S, 0.22 * S, 6, P.beakc, (P.beakc as Color).darkened(0.3))
	match str(P.crest):
		"long":
			SmoothProps.tube(hb, Vector3(0, 0.14 * S, -0.02 * S), Vector3(0, 0.34 * S, -1.35 * S), 0.07 * S, 0.012 * S, 6, P.crestc, (P.crestc as Color).darkened(0.2), true)
			SmoothProps.blob(hb, Vector3(0, 0.22 * S, -0.55 * S), Vector3(0.025 * S, 0.14 * S, 0.6 * S), P.crestc, (P.crestc as Color).darkened(0.15), 7, 4, 0.0, 5)
		"sail":
			# crista de vela: triângulo alto e pontudo saindo do alto da cabeça para cima e para trás (foto 48)
			var cb := Vector3(0, 0.12 * S, 0.45 * S)
			var cc := Vector3(0, 0.12 * S, -0.55 * S)
			var ct := Vector3(0, 1.25 * S, -0.75 * S)
			var cm := Vector3(0, 0.62 * S, 0.1 * S)
			for sx4 in [0.03 * S, -0.03 * S]:
				var o := Vector3(sx4, 0, 0)
				var bi := hb.v.size()
				for q in [cb, cc, ct, cm]:
					hb.v.append(q + o); hb.n.append(Vector3(signf(sx4), 0, 0))
				hb.c.append((P.crestc as Color).darkened(0.25)); hb.c.append((P.crestc as Color).darkened(0.1)); hb.c.append((P.crestc as Color).lightened(0.25)); hb.c.append(P.crestc)
				hb.i.append_array([bi, bi + 2, bi + 1, bi, bi + 3, bi + 2, bi, bi + 2, bi + 3] if sx4 > 0.0 else [bi, bi + 1, bi + 2, bi, bi + 2, bi + 3])
		"horns":
			for sxh in [-1.0, 1.0]:
				SmoothProps.tube(hb, Vector3(sxh * 0.14 * S, 0.1 * S, -0.1 * S), Vector3(sxh * 0.3 * S, 0.3 * S, -0.75 * S), 0.065 * S, 0.012 * S, 6, P.crestc, (P.crestc as Color).lightened(0.3), true)
				SmoothProps.tube(hb, Vector3(sxh * 0.1 * S, 0.14 * S, 0.1 * S), Vector3(sxh * 0.18 * S, 0.34 * S, -0.2 * S), 0.04 * S, 0.01 * S, 5, P.crestc, (P.crestc as Color).lightened(0.3), true)
			for k in 4:
				SmoothProps.cone(hb, Vector3(0, 0.12 * S, -0.1 * S - 0.18 * S * float(k)), 0.04 * S, 0.2 * S, 4, P.crestc, (P.crestc as Color).lightened(0.3))
		"ears":
			for sxe in [-1.0, 1.0]:
				SmoothProps.cone(hb, Vector3(sxe * 0.14 * S, 0.12 * S, -0.05 * S), 0.11 * S, 0.5 * S, 5, P.crestc, (P.crestc as Color).darkened(0.3))
		"big":
			for k in 5:
				var ang := (float(k) - 2.0) * 0.22
				SmoothProps.tube(hb, Vector3(0, 0.14 * S, 0.0), Vector3(sin(ang) * 0.3 * S, 0.5 * S - absf(ang) * 0.3 * S, -0.75 * S), 0.07 * S, 0.012 * S, 6, P.crestc, (P.wing2 as Color), true)
		"small":
			SmoothProps.tube(hb, Vector3(0, 0.15 * S, 0.0), Vector3(0, 0.28 * S, -0.35 * S), 0.05 * S, 0.012 * S, 6, P.crestc, (P.crestc as Color).darkened(0.2), true)
	if bool(P.get("teeth", false)):
		for k in 5:
			var tz := beak_start.z + bl * S * (0.2 + 0.14 * float(k))
			for sx2 in [-1.0, 1.0]:
				SmoothProps.cone(hb, Vector3(sx2 * 0.045 * S, -0.045 * S, tz), 0.018 * S, 0.07 * S, 4, Color(0.95, 0.93, 0.85), Color(0.8, 0.78, 0.7))
	for sx in [-1.0, 1.0]:
		_eye(hb, Vector3(sx * 0.17 * S * hk, 0.1 * S, 0.27 * S * hk), 0.06 * S * hk)
	head.add_child(_mi(hb, shadows))
	var jaw: Node3D = mk.call("jaw", head, Vector3(0, -0.05 * S * hk, 0.36 * S * hk))
	var jb := SmoothProps.B.new()
	SmoothProps.tube(jb, Vector3.ZERO, Vector3(0, -0.03 * S, bl * S * 0.88), 0.07 * S * hk, 0.012 * S, 7, (P.beakc as Color).darkened(0.1), (P.beakc as Color), true)
	if bool(P.get("pouch", false)):
		SmoothProps.blob(jb, Vector3(0, -0.07 * S, bl * S * 0.3), Vector3(0.08 * S, 0.09 * S, bl * S * 0.3), (P.belly as Color), (P.belly as Color).darkened(0.25), 8, 5, 0.0, 9)
	jaw.add_child(_mi(jb, shadows))
	# asas (parte de dentro + parte de fora presa ao pulso, para dobrar ao bater)
	for side in [1.0, -1.0]:
		var sn := "L" if side > 0.0 else "R"
		var w: Node3D = mk.call("wing" + sn, body, Vector3(0.3 * S * side, 0.18 * S, 0.2 * S))
		var wb := SmoothProps.B.new()
		_foil(wb, side, P, S, 0.0, WRIST, 4, Vector3.ZERO)
		_arm(wb, side, P, S, 0.0, WRIST, Vector3.ZERO, 0.07, 0.05)
		if bool(P.get("feathers", false)):
			_feathers(wb, side, P, S, 0.04, WRIST, 11, Vector3.ZERO)
		w.add_child(_mi(wb, shadows))
		var wrist := _lead(side, P, S, WRIST)
		var tipn: Node3D = mk.call("tip" + sn, w, wrist)
		var tb := SmoothProps.B.new()
		_foil(tb, side, P, S, WRIST, 1.0, 6, wrist)
		_arm(tb, side, P, S, WRIST, 1.0, wrist, 0.035, 0.016)
		if bool(P.get("feathers", false)):
			_feathers(tb, side, P, S, WRIST, 1.0, 15, wrist)
		else:
			_fingers(tb, side, P, S, wrist)
		if bool(P.get("claw", false)):
			SmoothProps.cone(tb, Vector3(0, 0.03 * S, 0.0), 0.04 * S, 0.2 * S, 5, Color(0.2, 0.15, 0.12), Color(0.05, 0.04, 0.04))
		tipn.add_child(_mi(tb, shadows))
		var leg: Node3D = mk.call("leg" + sn, body, Vector3(0.15 * S * side, -0.2 * S, -0.3 * S))
		var lb := SmoothProps.B.new()
		# perna curta e dobrada para trás (coxa + canela), com pé de 3 garras
		var knee := Vector3(0.02 * S * side, -0.22 * S, -0.16 * S)
		var foot := knee + Vector3(0, -0.3 * S, 0.1 * S)
		SmoothProps.tube(lb, Vector3.ZERO, knee, 0.11 * S, 0.075 * S, 6, (P.back as Color).darkened(0.1), (P.back as Color).darkened(0.2), false)
		SmoothProps.tube(lb, knee, foot, 0.05 * S, 0.03 * S, 6, (P.beakc as Color).darkened(0.15), P.beakc, false)
		for k in 3:
			var a := (float(k) - 1.0) * 0.5
			SmoothProps.tube(lb, foot, foot + Vector3(sin(a) * 0.12 * S, -0.03 * S, 0.2 * S), 0.025 * S, 0.008 * S, 4, P.beakc, (P.beakc as Color).darkened(0.4), true)
		leg.add_child(_mi(lb, shadows))
	root.set_meta("pivots", piv)
	root.set_meta("rest", rest)
	return root
