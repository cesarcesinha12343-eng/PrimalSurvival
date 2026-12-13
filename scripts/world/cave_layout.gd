extends RefCounted
## Desenho de UMA caverna: túneis tortos, ramais, salas, descida. A malha só é montada quando o jogador entra.
const CS := 1.5              # tamanho da célula (m)
var org := Vector3.ZERO
var segs: Array = []         # [a: Vector2, b: Vector2, ra, rb, ya, yb]  (x,z relativos, y = descida)
var spawns: Array = []       # posições do mundo para bichos
var loot: Array = []         # fundos das salas (posições do mundo); o primeiro é o mais fundo (artefato)
var pools: Array = []        # [centro, raio] de lava/água
var theme := "pedra"
var lo := Vector2(-6, -6)
var hi := Vector2(6, 9)
var _n := FastNoiseLite.new()

func _init(seed_: int, origin: Vector3, theme_: String) -> void:
	org = origin
	theme = theme_
	_n.seed = seed_
	_n.frequency = 0.17
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 977 + 13
	# caminho principal: começa na luz do dia e vai descendo
	var main: Array = [[Vector2(0, 5), 4.0, 0.0], [Vector2(0, -3), 3.6, 0.0]]
	var ang := -PI * 0.5
	for k in 8:
		var p: Vector2 = main[-1][0]
		ang = clampf(ang + rng.randf_range(-0.95, 0.95), -PI * 0.92, -PI * 0.08)
		var q := p + Vector2(cos(ang), sin(ang)) * rng.randf_range(10.0, 13.0)
		if absf(q.x) > 30.0:
			ang = -PI - ang
			q = p + Vector2(cos(ang), sin(ang)) * 9.0
		main.append([q, rng.randf_range(2.3, 3.6), main[-1][2] - rng.randf_range(1.3, 2.3)])
	main[-1][1] = 7.5
	for k in main.size() - 1:
		_seg(main[k], main[k + 1])
	_loot(main[-1])
	# ramais para a direita e para a esquerda (labirinto), alguns com bifurcação
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var ends: Array = []
	for k in [2, 4, 7]:
		var br: Array = [main[k]]
		var a := -PI * 0.5 + side * rng.randf_range(1.2, 1.8)
		for j in 4:
			a += rng.randf_range(-0.8, 0.8)
			var p: Vector2 = br[-1][0]
			var q := p + Vector2(cos(a), sin(a)) * rng.randf_range(9.0, 12.0)
			br.append([q, rng.randf_range(1.8, 2.5), br[-1][2] - rng.randf_range(0.2, 1.2)])
		br[-1][1] = rng.randf_range(4.2, 5.8)
		for j in br.size() - 1:
			_seg(br[j], br[j + 1])
		_loot(br[-1])
		ends.append(br[-1])
		var a2 := a - side * 1.6
		var tip: Array = [br[2][0] + Vector2(cos(a2), sin(a2)) * 13.0, 3.0, br[2][2] - 1.0]
		_seg(br[2], tip)
		side = -side
	_seg(ends[0], main[4])   # volta que liga de novo (dá para se perder)
	for k in [4, 6, 8]:
		var m: Array = main[k]
		spawns.append(org + Vector3(m[0].x, m[2], m[0].y))
	if theme == "lava" or theme == "brejo":
		for e in ends:
			pools.append([org + Vector3(e[0].x + 1.6, e[2], e[0].y + 1.0), float(e[1]) * 0.45])

func _loot(m: Array) -> void:
	loot.append(org + Vector3(m[0].x, m[2], m[0].y))

func _seg(m: Array, q: Array) -> void:
	segs.append([m[0], q[0], m[1], q[1], m[2], q[2]])
	for e in [m, q]:
		var r: float = e[1] + 3.0
		lo = lo.min(e[0] - Vector2(r, r))
		hi = hi.max(e[0] + Vector2(r, r))

## valor < 0 = vazio (dá para andar), > 0 = rocha
func field(p: Vector2) -> float:
	var best := 99.0
	for s in segs:
		var a: Vector2 = s[0]
		var ab: Vector2 = s[1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t) - lerpf(s[2], s[3], t))
	return best + _n.get_noise_2d(p.x, p.y) * 2.2 + _n.get_noise_2d(p.y * 3.1, p.x * 3.1) * 0.6

func _height(p: Vector2) -> float:
	var sum := 0.0
	var w := 0.0
	for s in segs:
		var a: Vector2 = s[0]
		var ab: Vector2 = s[1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var k := 1.0 / pow(maxf(p.distance_to(a + ab * t), 0.6), 4.0)
		sum += k * lerpf(s[4], s[5], t)
		w += k
	return sum / w

## chão em coordenadas relativas
func floor_rel(p: Vector2) -> float:
	return _height(p) + _n.get_noise_2d(p.x * 1.7 + 40.0, p.y * 1.7) * 0.35

func floor_y(x: float, z: float) -> float:
	return org.y + floor_rel(Vector2(x - org.x, z - org.z))

func open(x: float, z: float, margin: float = 0.0) -> bool:
	return field(Vector2(x - org.x, z - org.z)) < -margin

## Monta a malha (cor com a luz já "pintada") e as faces de colisão.
func build() -> Dictionary:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var col := PackedVector3Array()
	var pal: Array = {"lava": [Color(0.23, 0.12, 0.09), Color(0.36, 0.17, 0.1), Color(1.0, 0.4, 0.08)],
		"neve": [Color(0.55, 0.62, 0.7), Color(0.66, 0.74, 0.84), Color(0.55, 0.85, 1.0)],
		"brejo": [Color(0.17, 0.19, 0.11), Color(0.25, 0.26, 0.16), Color(0.45, 1.0, 0.35)],
		"tek": [Color(0.17, 0.15, 0.2), Color(0.25, 0.2, 0.3), Color(1.0, 0.45, 0.9)],
		"pedra": [Color(0.3, 0.25, 0.2), Color(0.36, 0.31, 0.26), Color(0.3, 0.9, 1.0)]}[theme]
	var lights: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = _n.seed + 5
	for s in segs:
		var m: Vector2 = (s[0] + s[1]) * 0.5
		lights.append([Vector3(m.x, lerpf(s[4], s[5], 0.5) + 2.0, m.y), Color(1.0, 0.66, 0.34) if lights.size() % 2 == 0 else pal[2], 8.0])
	var nx := int(ceil((hi.x - lo.x) / CS))
	var nz := int(ceil((hi.y - lo.y) / CS))
	var f := PackedFloat32Array()
	f.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			var edge := i == 0 or j == 0 or i == nx or j == nz
			var val := 1.0 if edge else field(lo + Vector2(i, j) * CS)
			f[j * (nx + 1) + i] = val if absf(val) > 0.02 else 0.02
	var light := func(p: Vector3, base: Color) -> Color:
		var sh := 0.85 + 0.45 * _n.get_noise_3d(p.x * 4.0, p.y * 4.0, p.z * 4.0)
		var r := base * sh * 0.75
		for l in lights:
			var d: float = p.distance_to(l[0])
			if d < l[2]:
				var k: float = 1.0 - d / l[2]
				r += base * l[1] * k * k * 2.2
		r.a = 1.0
		return r
	var tri := func(a: Vector3, b: Vector3, d: Vector3, base: Color, solid: bool) -> void:
		for p in [a, b, d]:
			v.append(p)
			c.append(light.call(p, base))
			if solid:
				col.append(p)
	var fl := func(p: Vector2) -> Vector3:
		return Vector3(p.x, floor_rel(p), p.y)
	var cl := func(p: Vector2, fv: float) -> Vector3:
		var room := 3.6 + 2.2 * (_n.get_noise_2d(p.x * 0.6, p.y * 0.6 + 90.0) + 0.5)
		return Vector3(p.x, floor_rel(p) + room * clampf(0.45 - fv * 0.28, 0.45, 1.15) + _n.get_noise_2d(p.x * 2.5, p.y * 2.5) * 0.9, p.y)
	var corners := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	for j in nz:
		for i in nx:
			var pts: Array = []   # [ponto, valor, é_borda]
			for k in 4:
				var a: Vector2i = corners[k] + Vector2i(i, j)
				var b: Vector2i = corners[(k + 1) % 4] + Vector2i(i, j)
				var fa: float = f[a.y * (nx + 1) + a.x]
				var fb: float = f[b.y * (nx + 1) + b.x]
				if fa < 0.0:
					pts.append([lo + Vector2(a) * CS, fa, false])
				if (fa < 0.0) != (fb < 0.0):
					pts.append([(lo + Vector2(a) * CS).lerp(lo + Vector2(b) * CS, fa / (fa - fb)), 0.0, true])
			if pts.size() < 3:
				continue
			for k in range(1, pts.size() - 1):
				var q0: Array = pts[0]
				var q1: Array = pts[k]
				var q2: Array = pts[k + 1]
				tri.call(fl.call(q0[0]), fl.call(q1[0]), fl.call(q2[0]), pal[1], true)
				tri.call(cl.call(q0[0], q0[1]), cl.call(q2[0], q2[1]), cl.call(q1[0], q1[1]), pal[0].darkened(0.25), false)
			# parede irregular onde a rocha começa
			for k in pts.size():
				var p0: Array = pts[k]
				var p1: Array = pts[(k + 1) % pts.size()]
				if not (p0[2] and p1[2]):
					continue
				var rings: Array = []
				for e in [p0[0], p1[0]]:
					var g := Vector2(field(e + Vector2(0.4, 0)) - field(e - Vector2(0.4, 0)), field(e + Vector2(0, 0.4)) - field(e - Vector2(0, 0.4))).normalized()
					var bot: Vector3 = fl.call(e)
					var top: Vector3 = cl.call(e, 0.0)
					var ring: Array = [bot]
					for h in [0.34, 0.68]:
						var m := bot.lerp(top, h)
						var push := 0.35 + _n.get_noise_3d(m.x * 3.0, m.y * 3.0, m.z * 3.0) * 1.5
						ring.append(m + Vector3(g.x, 0, g.y) * push)
					ring.append(top)
					rings.append(ring)
				for h in 3:
					var shade: Color = pal[0] if h != 1 else pal[0].lightened(0.1)
					tri.call(rings[0][h], rings[1][h], rings[1][h + 1], shade, true)
					tri.call(rings[0][h], rings[1][h + 1], rings[0][h + 1], shade, true)
	# cristais tortos em cachos, estalagmites e pedras encostadas nas paredes
	var spike := func(base: Vector3, tip: Vector3, r: float, c0: Color, c1: Color) -> void:
		var ring: Array = []
		for k in 5:
			var a := TAU * float(k) / 5.0 + base.x
			ring.append(base + Vector3(cos(a), 0, sin(a)) * r * (0.7 + 0.5 * rng.randf()))
		for k in 5:
			v.append_array([ring[k], ring[(k + 1) % 5], tip])
			var tint := 0.8 + 0.3 * float(k % 2)
			c.append_array([c0 * tint, c0 * tint, c1])
	for s in segs:
		for k in 5:
			var t := rng.randf()
			var p: Vector2 = s[0].lerp(s[1], t)
			var dirv: Vector2 = (s[1] - s[0]).orthogonal().normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
			var steps := 0
			while field(p) < -0.6 and steps < 30:
				p += dirv * 0.35
				steps += 1
			var base: Vector3 = fl.call(p)
			if k < 2:
				for m in 4:
					var off := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
					var tip := base + off * 1.8 + Vector3(0, rng.randf_range(0.5, 1.9), 0)
					spike.call(base + off, tip, rng.randf_range(0.12, 0.3), pal[2].darkened(0.35), pal[2].lightened(0.55))
			else:
				var rock: Color = light.call(base + Vector3(0, 1, 0), pal[1])
				spike.call(base, base + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.8, 2.6), rng.randf_range(-0.5, 0.5)), rng.randf_range(0.5, 1.2), rock * 0.8, rock * 1.15)
				var up: Vector3 = cl.call(p.lerp(s[0].lerp(s[1], t), 0.5), -1.0)
				spike.call(up + Vector3(0, 0.3, 0), up - Vector3(0, rng.randf_range(0.8, 2.0), 0), rng.randf_range(0.3, 0.7), rock * 0.6, rock)
	# poças de lava / água
	for pl in pools:
		var ctr: Vector3 = pl[0] - org
		var liq := Color(1.0, 0.45, 0.05) if theme == "lava" else Color(0.12, 0.35, 0.25)
		for k in 12:
			var a0 := TAU * float(k) / 12.0
			var a1 := TAU * float(k + 1) / 12.0
			var e0 := Vector2(ctr.x, ctr.z) + Vector2(cos(a0), sin(a0)) * float(pl[1]) * (1.0 + 0.3 * sin(a0 * 3.0))
			var e1 := Vector2(ctr.x, ctr.z) + Vector2(cos(a1), sin(a1)) * float(pl[1]) * (1.0 + 0.3 * sin(a1 * 3.0))
			v.append_array([Vector3(ctr.x, floor_rel(Vector2(ctr.x, ctr.z)) + 0.3, ctr.z), fl.call(e0) + Vector3(0, 0.12, 0), fl.call(e1) + Vector3(0, 0.12, 0)])
			c.append_array([liq.lightened(0.35), liq, liq])
	# luz do dia por onde se sai
	var ex: Vector3 = fl.call(Vector2(0, 6.0))
	for k in 8:
		var a0 := TAU * float(k) / 8.0
		var a1 := TAU * float(k + 1) / 8.0
		v.append_array([ex + Vector3(cos(a0) * 1.3, 0.15, sin(a0) * 1.3), ex + Vector3(cos(a1) * 1.3, 0.15, sin(a1) * 1.3), ex + Vector3(0, 7.0, 0)])
		c.append_array([Color(1.0, 0.97, 0.75), Color(1.0, 0.97, 0.75), Color(1, 1, 1)])
	return {"v": v, "c": c, "col": col}
