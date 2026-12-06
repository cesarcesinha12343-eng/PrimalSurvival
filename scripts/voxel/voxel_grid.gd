class_name VoxelGrid
extends RefCounted
## Grade de voxels com formas implícitas (cápsula/elipsoide/caixa), pintura e extração de faces com oclusão ambiente.

const DIRS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
## Cantos de cada face (sentido horário visto de fora, como o Godot espera).
const CORNERS := [
	[Vector3i(1, 0, 0), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(1, 1, 0)],
	[Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 1, 1), Vector3i(0, 0, 1)],
	[Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(1, 1, 1), Vector3i(0, 1, 1)],
	[Vector3i(0, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 0, 0)],
	[Vector3i(0, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1), Vector3i(1, 0, 1)],
	[Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0)],
]

var vs := 0.15
var org := Vector3.ZERO
var nx := 1
var ny := 1
var nz := 1
var data := PackedByteArray()
var shade := PackedByteArray()

func _init(voxel_size: float, bmin: Vector3, bmax: Vector3) -> void:
	vs = voxel_size
	org = bmin
	nx = clampi(int(ceil((bmax.x - bmin.x) / vs)), 1, 1000)
	ny = clampi(int(ceil((bmax.y - bmin.y) / vs)), 1, 1000)
	nz = clampi(int(ceil((bmax.z - bmin.z) / vs)), 1, 1000)
	data.resize(nx * ny * nz)
	shade.resize(nx * ny * nz)
	shade.fill(128)

func get_at(i: int, j: int, k: int) -> int:
	if i < 0 or j < 0 or k < 0 or i >= nx or j >= ny or k >= nz:
		return 0
	return data[(k * ny + j) * nx + i]

func _rng(lo: Vector3, hi: Vector3) -> Array:
	return [maxi(0, int(floor((lo.x - org.x) / vs))), mini(nx - 1, int(ceil((hi.x - org.x) / vs))),
		maxi(0, int(floor((lo.y - org.y) / vs))), mini(ny - 1, int(ceil((hi.y - org.y) / vs))),
		maxi(0, int(floor((lo.z - org.z) / vs))), mini(nz - 1, int(ceil((hi.z - org.z) / vs)))]

## ci = 0 apaga (escava).
func fill_capsule(a: Vector3, b: Vector3, ra: float, rb: float, ci: int, sq: Vector3 = Vector3.ONE) -> void:
	var m := maxf(ra, rb) * maxf(sq.x, maxf(sq.y, sq.z))
	var r := _rng(Vector3(minf(a.x, b.x) - m, minf(a.y, b.y) - m, minf(a.z, b.z) - m), Vector3(maxf(a.x, b.x) + m, maxf(a.y, b.y) + m, maxf(a.z, b.z) + m))
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 0.000001)
	var isq := Vector3(1.0 / sq.x, 1.0 / sq.y, 1.0 / sq.z)
	for k in range(r[4], r[5] + 1):
		for j in range(r[2], r[3] + 1):
			for i in range(r[0], r[1] + 1):
				var p := org + Vector3(i + 0.5, j + 0.5, k + 0.5) * vs
				var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
				var rad := lerpf(ra, rb, t)
				var d := (p - (a + ab * t)) * isq
				if d.length_squared() <= rad * rad:
					data[(k * ny + j) * nx + i] = ci

func fill_ellipsoid(c: Vector3, rr: Vector3, ci: int) -> void:
	var r := _rng(c - rr, c + rr)
	var ir := Vector3(1.0 / rr.x, 1.0 / rr.y, 1.0 / rr.z)
	for k in range(r[4], r[5] + 1):
		for j in range(r[2], r[3] + 1):
			for i in range(r[0], r[1] + 1):
				var p := org + Vector3(i + 0.5, j + 0.5, k + 0.5) * vs
				var d := (p - c) * ir
				if d.length_squared() <= 1.0:
					data[(k * ny + j) * nx + i] = ci

func fill_box(c: Vector3, h: Vector3, ci: int) -> void:
	var r := _rng(c - h, c + h)
	for k in range(r[4], r[5] + 1):
		for j in range(r[2], r[3] + 1):
			for i in range(r[0], r[1] + 1):
				var p := org + Vector3(i + 0.5, j + 0.5, k + 0.5) * vs
				if absf(p.x - c.x) <= h.x and absf(p.y - c.y) <= h.y and absf(p.z - c.z) <= h.z:
					data[(k * ny + j) * nx + i] = ci

func is_surface(i: int, j: int, k: int) -> bool:
	for d in DIRS:
		if get_at(i + d.x, j + d.y, k + d.z) == 0:
			return true
	return false

## fn(p_local: Vector3, ci: int) -> int (novo índice). Só voxels de superfície.
func apply_paint(fn: Callable) -> void:
	for k in nz:
		for j in ny:
			for i in nx:
				var ix := (k * ny + j) * nx + i
				var ci := data[ix]
				if ci != 0 and is_surface(i, j, k):
					var nci: int = fn.call(org + Vector3(i + 0.5, j + 0.5, k + 0.5) * vs, ci)
					if nci != ci:
						data[ix] = nci

## fn(p_local: Vector3) -> float em [-1, 1].
func apply_shade(fn: Callable) -> void:
	for k in nz:
		for j in ny:
			for i in nx:
				var ix := (k * ny + j) * nx + i
				if data[ix] != 0 and is_surface(i, j, k):
					var s: float = fn.call(org + Vector3(i + 0.5, j + 0.5, k + 0.5) * vs)
					shade[ix] = int(clampf(128.0 + s * 127.0, 0.0, 255.0))

func _ao(i: int, j: int, k: int, d: int, c: Vector3i) -> int:
	var n: Vector3i = DIRS[d]
	var axis := d >> 1
	var t1 := 1 if axis == 0 else 0
	var t2 := 1 if axis == 2 else 2
	var cc := [c.x, c.y, c.z]
	var e1 := Vector3i.ZERO
	var e2 := Vector3i.ZERO
	e1[t1] = 1 if cc[t1] == 1 else -1
	e2[t2] = 1 if cc[t2] == 1 else -1
	var base := Vector3i(i, j, k) + n
	var a := 1 if get_at(base.x + e1.x, base.y + e1.y, base.z + e1.z) != 0 else 0
	var b := 1 if get_at(base.x + e2.x, base.y + e2.y, base.z + e2.z) != 0 else 0
	var cr := 1 if get_at(base.x + e1.x + e2.x, base.y + e1.y + e2.y, base.z + e1.z + e2.z) != 0 else 0
	if a == 1 and b == 1:
		return 0
	return 3 - (a + b + cr)

## Cada face = 2 ints: [x | y<<10 | z<<20, dir | cor<<3 | sombra<<11 | ao<<19].
func extract_faces() -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in nz:
		for j in ny:
			for i in nx:
				var ix := (k * ny + j) * nx + i
				var ci := data[ix]
				if ci == 0:
					continue
				for d in 6:
					var n: Vector3i = DIRS[d]
					if get_at(i + n.x, j + n.y, k + n.z) != 0:
						continue
					var ao := 0
					for v in 4:
						ao |= _ao(i, j, k, d, CORNERS[d][v]) << (v * 2)
					out.append(i | (j << 10) | (k << 20))
					out.append(d | (ci << 3) | (int(shade[ix]) << 11) | (ao << 19))
	return out
