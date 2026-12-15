class_name IceBasaltScenery
extends Node3D
## Neve e gelo: aglomerados de cristais e costelas gigantes (esqueleto enterrado). Vulcões: colunas de basalto em volta da cratera.
## Tudo gerado do relevo (sem posição à mão) e leve: poucas malhas, com corte de distância.

const BOXES := {"The Island": [170.0, 1170.0, 110.0, 1084.0], "Valguero": [170.0, 1170.0, 1560.0, 2622.0], "Ragnarok": [1750.0, 2750.0, 1500.0, 2528.0]}

var gen: WorldGen
var crystals: Array = []
var ribs: Array = []
var basalt: Array = []

func setup(g: WorldGen) -> void:
	gen = g
	for isl in BOXES:
		_build_ice(isl)
		_build_basalt(isl)

func _far(list: Array, p: Vector3, d: float) -> bool:
	for q in list:
		if Vector2(p.x - q.x, p.z - q.z).length() < d:
			return false
	return true

func _grad(x: float, z: float) -> float:
	return Vector2(gen.height_at(x + 4.0, z) - gen.height_at(x - 4.0, z), gen.height_at(x, z + 4.0) - gen.height_at(x, z - 4.0)).length() / 8.0

# ------------------------------------------------------------------ gelo
func _build_ice(isl: String) -> void:
	var bx: Array = BOXES[isl]
	var cands: Array = []
	var x: float = bx[0] + 10.0
	while x < bx[1] - 10.0:
		var z: float = bx[2] + 10.0
		while z < bx[3] - 10.0:
			if gen.biome_at(x, z) == WorldGen.Biome.SNOW:
				var h := gen.height_at(x, z)
				if h > 4.0 and h < 90.0 and _grad(x, z) < 0.45:   # relevo agora é imperfeito
					cands.append([Util.hash2(int(x), int(z), 61), Vector3(x, h, z)])
			z += 16.0
		x += 16.0
	cands.sort_custom(func(a, b): return a[0] < b[0])
	var placed: Array = []
	var nc := 0
	var nr := 0
	for c in cands:
		if nc >= 7 and nr >= 3:
			break
		if not _far(placed, c[1], 110.0):
			continue
		placed.append(c[1])
		if nr < 3 and (nc >= 7 or placed.size() % 3 == 0):
			_make_ribs(c[1])
			ribs.append(c[1])
			nr += 1
		elif nc < 7:
			_make_crystals(c[1])
			crystals.append(c[1])
			nc += 1

func _make_crystals(p: Vector3) -> void:
	var b := SmoothProps.B.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 3.0 + p.z)
	for k in 8:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.4, 3.6)
		var base := Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)
		base.y = gen.height_at(base.x, base.z) - 0.4
		var hh := rng.randf_range(3.0, 9.5)
		var tilt := Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.3, 0.3)).normalized()
		var sc := rng.randf_range(0.7, 1.3)
		var top := base + tilt * hh * 0.82
		SmoothProps.tube(b, base, top, 0.85 * sc, 0.55 * sc, 5, Color(0.42, 0.76, 0.95), Color(0.8, 0.95, 1.0))
		SmoothProps.cone(b, top, 0.55 * sc, hh * 0.22, 5, Color(0.8, 0.95, 1.0), Color(1, 1, 1))
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothProps._finish(b)
	mi.visibility_range_end = 520.0
	add_child(mi)
	_collider(p + Vector3(0, 3.0, 0), Vector3(5.0, 7.0, 5.0))

func _make_ribs(p: Vector3) -> void:
	var b := SmoothProps.B.new()
	var yaw := Util.hash2(int(p.x), int(p.z), 3) * TAU
	var ax := Vector3(cos(yaw), 0.0, sin(yaw))
	var sd := Vector3(-ax.z, 0.0, ax.x)
	var ivory := Color(0.88, 0.85, 0.74)
	var dark := Color(0.6, 0.57, 0.5)
	var h0 := gen.height_at(p.x, p.z)
	SmoothProps.tube(b, Vector3(p.x, h0, p.z) - ax * 9.0 + Vector3(0, 0.5, 0), Vector3(p.x, h0, p.z) + ax * 9.0 + Vector3(0, 0.5, 0), 0.7, 0.5, 6, dark, ivory)
	for i in 8:
		var s := -7.0 + 2.0 * float(i)
		var sc := 1.0 - 0.06 * absf(s - 1.0)
		var prev := Vector3.ZERO
		for k in 9:
			var t := PI * float(k) / 8.0
			var q := Vector3(p.x, h0, p.z) + ax * s + sd * (cos(t) * 5.4 * sc) + Vector3(0, 0.4 + sin(t) * 4.6 * sc, 0)
			if k > 0:
				SmoothProps.tube(b, prev, q, 0.38, 0.32, 5, dark, ivory, false)
			prev = q
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothProps._finish(b)
	mi.visibility_range_end = 520.0
	add_child(mi)
	_collider(Vector3(p.x, h0 + 0.6, p.z), Vector3(18.0 * absf(ax.x) + 1.6, 1.4, 18.0 * absf(ax.z) + 1.6))

# ------------------------------------------------------------------ basalto
func _build_basalt(isl: String) -> void:
	var bx: Array = BOXES[isl]
	var sx := 0.0
	var sz := 0.0
	var n := 0
	var x: float = bx[0]
	while x < bx[1]:
		var z: float = bx[2]
		while z < bx[3]:
			if gen.biome_at(x, z) == WorldGen.Biome.LAVA:
				sx += x
				sz += z
				n += 1
			z += 8.0
		x += 8.0
	if n < 4:
		return
	var ctr := Vector2(sx / float(n), sz / float(n))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ctr.x + ctr.y)
	for c in 9:
		var a := TAU * (float(c) + rng.randf() * 0.6) / 9.0
		var r := rng.randf_range(75.0, 135.0)
		var cp := ctr + Vector2(cos(a), sin(a)) * r
		var h := gen.height_at(cp.x, cp.y)
		if h < 3.0:
			continue
		_make_basalt(Vector3(cp.x, h, cp.y), rng.randi())
		basalt.append(Vector3(cp.x, h, cp.y))

func _make_basalt(p: Vector3, sd: int) -> void:
	var b := SmoothProps.B.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	for k in 8:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 4.5)
		var base := Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)
		base.y = gen.height_at(base.x, base.z) - 1.2
		var hh := rng.randf_range(3.0, 10.0)
		var rad := rng.randf_range(1.0, 1.6)
		SmoothProps.tube(b, base, base + Vector3(0, hh, 0), rad, rad * 0.95, 6, Color(0.2, 0.19, 0.22), Color(0.36, 0.34, 0.37))
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothProps._finish(b)
	mi.visibility_range_end = 480.0
	add_child(mi)
	_collider(p + Vector3(0, 4.0, 0), Vector3(8.0, 8.0, 8.0))

func _collider(c: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.position = c
	body.add_child(cs)
	add_child(body)
