class_name SmoothFlyer
extends RefCounted
## Dinossauros voadores em malha suave (asas largas e grossas, bico, crista, olhos). Esqueleto de Node3D compatível com VoxelAnimator.

const SP := {
	"pteranodon": {"S": 1.0, "span": 3.2, "c0": 1.3, "c1": 0.35, "sweep": 0.9, "body": Vector3(0.34, 0.3, 0.8), "beak": 1.5, "crest": "long", "tail": "tube", "hook": false, "scallop": true,
		"back": Color(0.45, 0.5, 0.52), "belly": Color(0.9, 0.84, 0.72), "wing": Color(0.6, 0.5, 0.42), "wing2": Color(0.35, 0.3, 0.3), "beakc": Color(0.92, 0.82, 0.55), "crestc": Color(0.9, 0.38, 0.25)},
	"quetzal": {"S": 2.0, "span": 6.3, "c0": 1.0, "c1": 0.45, "sweep": 0.6, "body": Vector3(0.3, 0.28, 0.75), "beak": 2.1, "crest": "small", "tail": "fan", "hook": false, "scallop": false, "feathers": true,
		"back": Color(0.2, 0.38, 0.58), "belly": Color(0.93, 0.88, 0.8), "wing": Color(0.22, 0.45, 0.65), "wing2": Color(0.85, 0.3, 0.5), "beakc": Color(0.95, 0.75, 0.3), "crestc": Color(0.9, 0.25, 0.55)},
	"argentavis": {"S": 2.5, "span": 8.3, "c0": 1.1, "c1": 0.6, "sweep": 0.35, "body": Vector3(0.34, 0.32, 0.7), "beak": 0.55, "crest": "none", "tail": "fan", "hook": true, "scallop": false, "feathers": true, "ruff": true,
		"back": Color(0.42, 0.3, 0.2), "belly": Color(0.9, 0.85, 0.76), "wing": Color(0.4, 0.28, 0.18), "wing2": Color(0.18, 0.12, 0.09), "beakc": Color(0.96, 0.8, 0.25), "crestc": Color(0.8, 0.62, 0.58), "head": Color(0.82, 0.68, 0.62)},
	"tapejara": {"S": 0.9, "span": 2.7, "c0": 1.2, "c1": 0.4, "sweep": 0.8, "body": Vector3(0.34, 0.3, 0.7), "beak": 0.55, "crest": "sail", "tail": "tube", "hook": false, "scallop": true,
		"back": Color(0.92, 0.5, 0.2), "belly": Color(1.0, 0.88, 0.55), "wing": Color(0.95, 0.62, 0.3), "wing2": Color(0.8, 0.25, 0.2), "beakc": Color(1.0, 0.85, 0.35), "crestc": Color(0.95, 0.25, 0.35)},
	"dimorphodon": {"S": 0.45, "span": 1.1, "c0": 0.9, "c1": 0.35, "sweep": 0.6, "body": Vector3(0.3, 0.26, 0.7), "beak": 0.7, "crest": "none", "tail": "diamond", "hook": false, "scallop": true, "bighead": true,
		"back": Color(0.5, 0.3, 0.65), "belly": Color(0.95, 0.8, 0.6), "wing": Color(0.62, 0.4, 0.7), "wing2": Color(0.3, 0.18, 0.4), "beakc": Color(0.95, 0.75, 0.4), "crestc": Color(0.9, 0.5, 0.3)},
}

static func _mi(b: SmoothProps.B, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothProps._finish(b)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _eye(b: SmoothProps.B, c: Vector3, r: float) -> void:
	SmoothProps.blob(b, c, Vector3(r, r, r), Color(1, 1, 0.95), Color(0.9, 0.9, 0.85), 8, 5, 0.0, 1)
	SmoothProps.blob(b, c + Vector3(signf(c.x) * r * 0.35, 0, r * 0.55), Vector3(r, r, r) * 0.62, Color(0.05, 0.04, 0.06), Color(0.02, 0.02, 0.03), 7, 4, 0.0, 1)

## asa: membrana larga dupla-face com borda de fuga (recortada) e, nas aves, penas na ponta
static func _wing(b: SmoothProps.B, side: float, P: Dictionary, S: float) -> void:
	var span: float = P.span
	var n := 7
	var base := b.v.size()
	for i in n + 1:
		var t := float(i) / float(n)
		var lead := Vector3(side * span * t, 0.12 * S * sin(t * PI) - 0.28 * S * t * t, -P.sweep * S * t * t)
		var chord: float = lerpf(P.c0, P.c1, t) * S
		if bool(P.get("scallop", false)):
			chord *= 1.0 - 0.22 * absf(sin(t * PI * 3.0))
		var trail := lead + Vector3(0, -0.02 * S, -chord)
		var col_a: Color = (P.wing as Color).lerp(P.wing2, t * 0.6)
		b.v.append(lead)
		b.v.append(trail)
		b.n.append(Vector3.UP)
		b.n.append(Vector3.UP)
		b.c.append(col_a.lightened(0.1))
		b.c.append(col_a.darkened(0.15))
	for i in n:
		var a := base + i * 2
		b.i.append_array([a, a + 2, a + 3, a, a + 3, a + 1])
		b.i.append_array([a, a + 3, a + 2, a, a + 1, a + 3])
	# braço (osso do bordo de ataque), grosso e redondo
	var tip := Vector3(side * span, 0.12 * S * sin(PI) - 0.28 * S, -P.sweep * S)
	SmoothProps.tube(b, Vector3.ZERO, tip * 0.93, 0.07 * S, 0.035 * S, 6, (P.back as Color), (P.wing as Color).darkened(0.2), true)
	if bool(P.get("feathers", false)):
		for k in 6:
			var t2 := 0.72 + 0.05 * float(k)
			var lead2 := Vector3(side * span * t2, 0.12 * S * sin(t2 * PI) - 0.28 * S * t2 * t2, -P.sweep * S * t2 * t2)
			SmoothProps.blade(b, lead2 + Vector3(0, 0, -0.1 * S), Vector3(side * 0.35, 0.0, -1.0), 0.95 * S, 0.22 * S, 0.12 * S, (P.wing as Color), (P.wing2 as Color), 3)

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
	var body: Node3D = mk.call("body", root, Vector3(0, 1.25 * S, 0))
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
			for k in 7:
				var a := (float(k) - 3.0) * 0.18
				SmoothProps.blade(bb, Vector3(0, 0, -0.55 * S), Vector3(sin(a), -0.05, -cos(a)), 1.0 * S, 0.22 * S, 0.1 * S, (P.wing as Color), (P.wing2 as Color), 3)
	body.add_child(_mi(bb, shadows))
	# pescoço
	var neck: Node3D = mk.call("neck", body, Vector3(0, 0.12 * S, 0.62 * S))
	var nb := SmoothProps.B.new()
	var neck_dir := Vector3(0, 0.3 * S, 0.5 * S)
	if sid == "quetzal":
		neck_dir = Vector3(0, 0.45 * S, 0.7 * S)
	SmoothProps.tube(nb, Vector3.ZERO, neck_dir, 0.16 * S, 0.11 * S, 8, (P.back as Color), (P.get("head", P.back) as Color) if sid == "argentavis" else (P.back as Color), false)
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
			SmoothProps.tube(hb, Vector3(0, 0.14 * S, -0.02 * S), Vector3(0, 0.3 * S, -0.8 * S), 0.06 * S, 0.012 * S, 6, P.crestc, (P.crestc as Color).darkened(0.2), true)
			SmoothProps.blob(hb, Vector3(0, 0.2 * S, -0.3 * S), Vector3(0.02 * S, 0.12 * S, 0.34 * S), P.crestc, (P.crestc as Color).darkened(0.15), 7, 4, 0.0, 5)
		"sail":
			SmoothProps.blob(hb, Vector3(0, 0.3 * S, 0.0), Vector3(0.05 * S, 0.42 * S, 0.52 * S), P.crestc, (P.crestc as Color).lightened(0.3), 10, 6, 0.0, 6)
		"small":
			SmoothProps.tube(hb, Vector3(0, 0.15 * S, 0.0), Vector3(0, 0.28 * S, -0.35 * S), 0.05 * S, 0.012 * S, 6, P.crestc, (P.crestc as Color).darkened(0.2), true)
	for sx in [-1.0, 1.0]:
		_eye(hb, Vector3(sx * 0.17 * S * hk, 0.1 * S, 0.27 * S * hk), 0.06 * S * hk)
	head.add_child(_mi(hb, shadows))
	var jaw: Node3D = mk.call("jaw", head, Vector3(0, -0.05 * S * hk, 0.36 * S * hk))
	var jb := SmoothProps.B.new()
	SmoothProps.tube(jb, Vector3.ZERO, Vector3(0, -0.03 * S, bl * S * 0.88), 0.07 * S * hk, 0.012 * S, 7, (P.beakc as Color).darkened(0.1), (P.beakc as Color), true)
	jaw.add_child(_mi(jb, shadows))
	# asas
	for side in [1.0, -1.0]:
		var sn := "L" if side > 0.0 else "R"
		var w: Node3D = mk.call("wing" + sn, body, Vector3(0.3 * S * side, 0.18 * S, 0.2 * S))
		var wb := SmoothProps.B.new()
		_wing(wb, side, P, S)
		w.add_child(_mi(wb, shadows))
		var leg: Node3D = mk.call("leg" + sn, body, Vector3(0.15 * S * side, -0.2 * S, -0.3 * S))
		var lb := SmoothProps.B.new()
		SmoothProps.tube(lb, Vector3.ZERO, Vector3(0, -0.95 * S, 0.05 * S), 0.065 * S, 0.04 * S, 6, (P.back as Color).darkened(0.1), P.beakc, false)
		for k in 3:
			var a := (float(k) - 1.0) * 0.45
			SmoothProps.cone(lb, Vector3(0, -0.95 * S, 0.05 * S), 0.035 * S, 0.22 * S, 5, P.beakc, (P.beakc as Color).darkened(0.4))
			lb.v[lb.v.size() - 1] += Vector3(sin(a) * 0.2 * S, -0.0, cos(a) * 0.0)
		leg.add_child(_mi(lb, shadows))
	root.set_meta("pivots", piv)
	root.set_meta("rest", rest)
	return root
