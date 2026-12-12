class_name VoxelSpecies
extends RefCounted
## Gerador procedural de modelos voxel (criaturas, plantas, rochas, ferramentas, estruturas, jogador).
## Tudo é definido por formas implícitas e "assado" em .vxm por tools/bake_voxels.gd.

var parts: Array = []
var colors := {}
var vs := 0.15
var pattern := "none"
var stripe_f := 2.4
var abs_piv := {}
var noise := FastNoiseLite.new()
var skey := 1
var shade_mode := "noise"
var shade_amp := 0.5
var vs_mul := 1.0

static func cap(a: Vector3, b: Vector3, ra: float, rb: float, c: String, sq: Vector3 = Vector3.ONE) -> Dictionary:
	return {"k": "cap", "a": a, "b": b, "ra": ra, "rb": rb, "c": c, "sq": sq}
static func ell(c0: Vector3, r: Vector3, c: String) -> Dictionary:
	return {"k": "ell", "c0": c0, "r": r, "c": c}
static func box(c0: Vector3, h: Vector3, c: String) -> Dictionary:
	return {"k": "box", "c0": c0, "h": h, "c": c}
static func mir(shapes: Array) -> Array:
	var out := []
	for s in shapes:
		var d: Dictionary = s.duplicate()
		if s.k == "cap":
			d.a = Vector3(-s.a.x, s.a.y, s.a.z)
			d.b = Vector3(-s.b.x, s.b.y, s.b.z)
		else:
			d.c0 = Vector3(-s.c0.x, s.c0.y, s.c0.z)
		out.append(d)
	return out

func mn(v: Vector3) -> Vector3:
	var m := vs * vs_mul * 0.56
	return Vector3(maxf(v.x, m), maxf(v.y, m), maxf(v.z, m))

func part(pname: String, parent: String, pivot: Vector3, shapes: Array, extra: Dictionary = {}) -> void:
	var d := {"name": pname, "parent": parent, "pivot": pivot, "shapes": shapes}
	d.merge(extra, true)
	parts.append(d)
	abs_piv[pname] = (abs_piv[parent] if parent != "" else Vector3.ZERO) + pivot

# ---------------------------------------------------------------- bake
func _make_grid(p: Dictionary, names: Array) -> VoxelGrid:
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for s in p.shapes:
		var a: Vector3
		var b: Vector3
		if s.k == "cap":
			var m: float = maxf(s.ra, s.rb) * maxf(s.sq.x, maxf(s.sq.y, s.sq.z))
			a = Vector3(minf(s.a.x, s.b.x), minf(s.a.y, s.b.y), minf(s.a.z, s.b.z)) - Vector3(m, m, m)
			b = Vector3(maxf(s.a.x, s.b.x), maxf(s.a.y, s.b.y), maxf(s.a.z, s.b.z)) + Vector3(m, m, m)
		elif s.k == "ell":
			a = s.c0 - s.r
			b = s.c0 + s.r
		else:
			a = s.c0 - s.h
			b = s.c0 + s.h
		lo = Vector3(minf(lo.x, a.x), minf(lo.y, a.y), minf(lo.z, a.z))
		hi = Vector3(maxf(hi.x, b.x), maxf(hi.y, b.y), maxf(hi.z, b.z))
	var pvs: float = float(p.get("vs", vs)) * vs_mul
	var g := VoxelGrid.new(pvs, lo - Vector3(pvs, pvs, pvs) * 2.0, hi + Vector3(pvs, pvs, pvs) * 2.0)
	for s in p.shapes:
		var ci := 0 if s.c == "" else names.find(s.c) + 1
		if s.c != "" and ci == 0:
			push_warning("cor ausente: " + str(s.c))
		match s.k:
			"cap": g.fill_capsule(s.a, s.b, s.ra, s.rb, ci, s.sq)
			"ell": g.fill_ellipsoid(s.c0, s.r, ci)
			"box": g.fill_box(s.c0, s.h, ci)
	return g

func _paint(pm: Vector3, ci: int, names: Array, p: Dictionary) -> int:
	var cname: String = names[ci - 1]
	if cname != "back":
		return ci
	var out := "back"
	if pm.y < float(p.get("belly_y", -1000.0)) and colors.has("belly"):
		out = "belly"
	else:
		match pattern:
			"stripes":
				var s := sin(pm.z * stripe_f + noise.get_noise_3d(pm.x * 2.0, pm.y * 2.0, pm.z * 2.0) * 3.0)
				if s > 0.62 and colors.has("stripe"):
					out = "stripe"
			"spots":
				if noise.get_noise_3d(pm.x * 3.0, pm.y * 3.0, pm.z * 3.0) > 0.4 and colors.has("spot"):
					out = "spot"
			"blotch":
				if noise.get_noise_3d(pm.x * 1.1, pm.y * 1.1, pm.z * 1.1) > 0.1 and colors.has("back2"):
					out = "back2"
	return names.find(out) + 1

func _shade(pm: Vector3, _p: Dictionary) -> float:
	var h := Util.hash2(int(round(pm.x * 100.0)) + int(round(pm.z * 100.0)) * 7919, int(round(pm.y * 100.0)), skey)
	if shade_mode == "planks":
		var pl := int(floor(pm.y / 0.2)) + int(floor(pm.z / 0.2)) * 3
		return ((pl % 2) * 0.28 - 0.14) + (h - 0.5) * 0.25
	var low := noise.get_noise_3d(pm.x * 0.8, pm.y * 0.8, pm.z * 0.8)
	return ((h - 0.5) + low * 0.6) * shade_amp

func bake(path: String) -> Dictionary:
	var names: Array = colors.keys()
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_buffer("VXM1".to_ascii_buffer())
	f.store_32(parts.size())
	var total := 0
	for p in parts:
		var g := _make_grid(p, names)
		var pa: Vector3 = abs_piv[p.name]
		g.apply_paint(func(pl: Vector3, ci: int) -> int: return _paint(pl + pa, ci, names, p))
		g.apply_shade(func(pl: Vector3) -> float: return _shade(pl + pa, p))
		var faces := g.extract_faces()
		total += faces.size() / 2
		f.store_pascal_string(p.name)
		f.store_pascal_string(p.parent)
		f.store_float(p.pivot.x); f.store_float(p.pivot.y); f.store_float(p.pivot.z)
		f.store_float(g.vs)
		f.store_float(g.org.x); f.store_float(g.org.y); f.store_float(g.org.z)
		f.store_32(names.size() + 1)
		f.store_8(0); f.store_8(0); f.store_8(0)
		for n in names:
			var c: Color = colors[n]
			f.store_8(int(round(c.r * 255.0))); f.store_8(int(round(c.g * 255.0))); f.store_8(int(round(c.b * 255.0)))
		f.store_32(faces.size() / 2)
		f.store_buffer(faces.to_byte_array())
	f.close()
	return {"parts": parts.size(), "faces": total, "bytes": FileAccess.get_file_as_bytes(path).size()}

# ---------------------------------------------------------------- catálogo
static func palw(back: Color, belly: Color, accent: Color, wing: Color, beak: Color) -> Dictionary:
	var d: Dictionary = pal(back, belly, accent)
	d["wing"] = wing
	d["beak"] = beak
	return d

static func pal(back: Color, belly: Color, accent: Color) -> Dictionary:
	return {"back": back, "back2": back.darkened(0.18), "belly": belly, "leg": back.darkened(0.28), "accent": accent, "stripe": back.darkened(0.5), "spot": back.darkened(0.3),
		"eye": Color(1.0, 0.85, 0.15), "pupil": Color(0.05, 0.04, 0.03), "teeth": Color(0.95, 0.93, 0.85), "claw": Color(0.15, 0.13, 0.12), "horn": Color(0.95, 0.92, 0.78),
		"beak": Color(0.9, 0.75, 0.3), "feather": back.lightened(0.35), "wing": accent.lightened(0.15), "bone": Color(0.7, 0.55, 0.4)}

static func catalog() -> Dictionary:
	var c := {}
	c["compy"] = ["thero", 0.1, {"bw": 0.7, "bh": 0.7, "nk": 1.1, "tl": 1.3, "lg": 1.2, "ar": 1.4}, pal(Color(0.35, 0.7, 0.35), Color(0.95, 0.92, 0.6), Color(0.95, 0.8, 0.2)), "stripes"]
	c["dilophosaur"] = ["thero", 0.33, {"bw": 0.6, "bh": 0.7, "nk": 1.2, "hd": 0.9, "tl": 1.1, "lg": 1.1, "ar": 1.3, "crest": "dilo", "frill": 1}, pal(Color(0.3, 0.6, 0.35), Color(0.95, 0.9, 0.6), Color(0.95, 0.45, 0.15)), "spots"]
	c["troodon"] = ["thero", 0.28, {"bw": 0.5, "bh": 0.6, "hd": 0.95, "tl": 1.2, "lg": 1.2, "ar": 1.3, "eyes": 1.7}, pal(Color(0.45, 0.42, 0.36), Color(0.88, 0.84, 0.72), Color(0.3, 0.25, 0.2)), "stripes"]
	c["oviraptor"] = ["thero", 0.32, {"bw": 0.55, "bh": 0.65, "nk": 1.2, "hd": 0.85, "lg": 1.1, "ar": 1.3, "beak": 1, "crest": "cass", "feathers": 1}, pal(Color(0.62, 0.42, 0.28), Color(0.92, 0.85, 0.68), Color(0.85, 0.35, 0.2)), "stripes"]
	c["gallimimus"] = ["thero", 0.42, {"bw": 0.6, "bh": 0.7, "nk": 1.9, "hd": 0.6, "tl": 1.3, "lg": 1.5, "ar": 0.7, "beak": 1, "feathers": 1}, pal(Color(0.7, 0.55, 0.35), Color(0.95, 0.9, 0.75), Color(0.85, 0.6, 0.3)), "stripes"]
	c["utahraptor"] = ["thero", 0.55, {"bw": 0.7, "bh": 0.8, "hd": 0.9, "tl": 1.2, "lg": 1.15, "ar": 1.6, "sickle": true, "feathers": 1}, pal(Color(0.6, 0.3, 0.2), Color(0.95, 0.85, 0.7), Color(0.9, 0.6, 0.2)), "stripes"]
	c["deinonychus"] = ["thero", 0.33, {"bw": 0.6, "bh": 0.7, "hd": 0.85, "tl": 1.25, "lg": 1.15, "ar": 1.5, "sickle": true}, pal(Color(0.4, 0.5, 0.6), Color(0.9, 0.88, 0.75), Color(0.8, 0.2, 0.2)), "stripes"]
	c["megaraptor"] = ["thero", 0.55, {"bw": 0.7, "bh": 0.8, "nk": 1.2, "hd": 0.8, "tl": 1.2, "lg": 1.2, "ar": 2.3, "claws": 1}, pal(Color(0.35, 0.28, 0.25), Color(0.85, 0.75, 0.6), Color(0.9, 0.5, 0.15)), "stripes"]
	c["ceratosaurus"] = ["thero", 0.6, {"bw": 0.85, "bh": 0.95, "hd": 1.05, "nose": 1, "crest": "ridge"}, pal(Color(0.6, 0.3, 0.25), Color(0.95, 0.85, 0.65), Color(0.85, 0.2, 0.2)), "stripes"]
	c["concavenator"] = ["thero", 0.6, {"bw": 0.85, "hump": 1}, pal(Color(0.75, 0.6, 0.35), Color(0.95, 0.9, 0.75), Color(0.85, 0.4, 0.2)), "blotch"]
	c["velonasaur"] = ["thero", 0.42, {"bw": 0.6, "bh": 0.7, "spikes": 1}, pal(Color(0.25, 0.5, 0.6), Color(0.9, 0.9, 0.7), Color(0.95, 0.35, 0.3)), "stripes"]
	c["acrocanthosaurus"] = ["thero", 0.9, {"bw": 1.0, "bh": 1.05, "sail": 0.35, "crest": "ridge"}, pal(Color(0.55, 0.35, 0.22), Color(0.88, 0.78, 0.58), Color(0.3, 0.15, 0.1)), "stripes"]
	c["spinosaurus"] = ["thero", 1.0, {"bw": 0.9, "bh": 1.0, "tl": 1.1, "lg": 0.85, "ar": 1.4, "croc": 1, "sail": 1.0}, pal(Color(0.2, 0.5, 0.55), Color(0.9, 0.85, 0.6), Color(0.95, 0.4, 0.2)), "stripes"]
	c["baryonyx"] = ["thero", 0.62, {"lg": 0.95, "ar": 1.4, "croc": 1}, pal(Color(0.25, 0.5, 0.45), Color(0.88, 0.85, 0.65), Color(0.7, 0.45, 0.15)), "stripes"]
	c["megalosaurus"] = ["thero", 0.7, {"bw": 0.95, "bh": 1.0}, pal(Color(0.4, 0.42, 0.35), Color(0.8, 0.78, 0.68), Color(0.5, 0.3, 0.25)), "stripes"]
	c["giganotosaurus"] = ["thero", 1.15, {"bw": 1.05, "bh": 1.05, "hd": 1.15, "tl": 1.05, "crest": "ridge"}, pal(Color(0.45, 0.45, 0.38), Color(0.82, 0.78, 0.66), Color(0.55, 0.25, 0.2)), "stripes"]
	c["carcharodontosaurus"] = ["thero", 1.1, {"hd": 1.2, "crest": "ridge"}, pal(Color(0.3, 0.4, 0.55), Color(0.88, 0.88, 0.82), Color(0.4, 0.8, 0.95)), "stripes"]
	c["carnotaurus"] = ["thero", 0.72, {"bw": 0.95, "hd": 0.85, "ar": 0.35, "horns": 1}, pal(Color(0.7, 0.2, 0.18), Color(0.95, 0.85, 0.7), Color(0.15, 0.12, 0.12)), "stripes"]
	c["allosaurus"] = ["thero", 0.8, {"ar": 1.4, "crest": "ridge"}, pal(Color(0.62, 0.4, 0.2), Color(0.9, 0.82, 0.62), Color(0.25, 0.15, 0.1)), "stripes"]
	c["yutyrannus"] = ["thero", 0.75, {"bw": 1.0, "bh": 1.05, "feathers": 1}, pal(Color(0.85, 0.45, 0.2), Color(0.95, 0.85, 0.55), Color(0.95, 0.75, 0.2)), "blotch"]
	c["cryolophosaurus"] = ["thero", 0.45, {"hd": 0.95, "lg": 1.1, "crest": "cryo"}, pal(Color(0.6, 0.75, 0.85), Color(0.97, 0.98, 1.0), Color(0.9, 0.3, 0.4)), "stripes"]
	c["therizinosaur"] = ["thero", 0.8, {"bw": 1.15, "bh": 1.35, "nk": 1.3, "hd": 0.6, "lg": 0.95, "ar": 1.7, "tl": 0.8, "claws": 1, "beak": 1, "feathers": 1}, pal(Color(0.5, 0.35, 0.25), Color(0.92, 0.85, 0.7), Color(0.95, 0.6, 0.25)), "stripes"]
	c["gigantoraptor"] = ["thero", 0.7, {"bw": 0.8, "bh": 0.9, "nk": 1.4, "hd": 0.8, "lg": 1.3, "ar": 1.8, "beak": 1, "feathers": 1, "claws": 1}, pal(Color(0.8, 0.3, 0.25), Color(0.98, 0.95, 0.9), Color(0.3, 0.5, 0.85)), "stripes"]
	c["microraptor"] = ["thero", 0.09, {"bw": 0.6, "bh": 0.6, "tl": 1.5, "lg": 1.1, "ar": 1.2, "wings": 1, "feathers": 1}, pal(Color(0.2, 0.3, 0.4), Color(0.7, 0.8, 0.9), Color(0.1, 0.7, 0.8)), "none"]
	c["archaeopteryx"] = ["thero", 0.08, {"tl": 1.6, "lg": 1.2, "ar": 1.4, "wings": 1, "feathers": 1, "beak": 1}, pal(Color(0.3, 0.25, 0.4), Color(0.9, 0.9, 0.85), Color(0.9, 0.5, 0.2)), "none"]
	c["pachy"] = ["thero", 0.38, {"bw": 0.7, "bh": 0.85, "hd": 0.8, "tl": 0.9, "lg": 1.2, "dome": 1, "beak": 1}, pal(Color(0.65, 0.5, 0.35), Color(0.95, 0.9, 0.75), Color(0.85, 0.3, 0.25)), "stripes"]
	c["iguanodon"] = ["thero", 0.7, {"bw": 1.05, "bh": 1.1, "nk": 1.1, "hd": 0.75, "tl": 0.95, "lg": 1.05, "ar": 1.5, "beak": 1, "thumbs": 1}, pal(Color(0.4, 0.5, 0.3), Color(0.9, 0.88, 0.65), Color(0.75, 0.5, 0.25)), "blotch"]
	c["pachyrhino"] = ["quad", 1.0, {"bw": 1.05, "bh": 1.15, "bl": 2.3, "by": 2.2, "lr": 0.4, "neck": [[0.1, 0.85]], "nr": [0.8, 0.6], "tail": [1.5, 1.5, 1.5], "tr": [0.75, 0.1], "head": "pachyrhino"}, pal(Color(0.6, 0.45, 0.35), Color(0.9, 0.85, 0.7), Color(0.85, 0.35, 0.25)), "blotch"]
	c["kentrosaurus"] = ["quad", 0.7, {"bw": 0.85, "bh": 1.0, "bl": 2.1, "by": 1.9, "lr": 0.32, "tilt": 0.35, "rear_up": 0.4, "neck": [[-0.1, 0.85]], "nr": [0.5, 0.35], "tail": [1.5, 1.5, 1.5], "tr": [0.6, 0.1], "head": "kentro", "feat": ["spikes", "tspikes"]}, pal(Color(0.45, 0.42, 0.28), Color(0.85, 0.8, 0.6), Color(0.3, 0.22, 0.14)), "stripes"]
	c["ankylosaurus"] = ["quad", 0.75, {"bw": 1.4, "bh": 0.85, "bl": 2.0, "by": 1.2, "lr": 0.35, "neck": [[0.0, 0.7]], "nr": [0.55, 0.4], "tail": [1.4, 1.4, 1.2], "tr": [0.6, 0.15], "head": "ankylo", "feat": ["armor", "club"]}, pal(Color(0.5, 0.42, 0.35), Color(0.85, 0.8, 0.65), Color(0.75, 0.65, 0.45)), "blotch"]
	c["diplodocus"] = ["quad", 1.0, {"bw": 1.2, "bh": 1.3, "bl": 3.0, "by": 4.0, "lr": 0.75, "neck": [[1.6, 1.3], [2.0, 0.9], [2.2, 0.6], [1.9, 0.7], [1.5, 0.9]], "nr": [0.7, 0.26], "tail": [3.5, 3.5, 3.5], "tr": [0.9, 0.08], "head": "diplo"}, pal(Color(0.55, 0.6, 0.62), Color(0.9, 0.9, 0.85), Color(0.4, 0.55, 0.6)), "blotch"]
	c["titanosaur"] = ["quad", 1.9, {"bw": 1.7, "bh": 1.7, "bl": 3.4, "by": 5.2, "lr": 0.9, "neck": [[1.9, 1.3], [2.2, 0.7], [2.3, 0.3], [1.9, 0.5]], "nr": [0.85, 0.32], "tail": [3.0, 3.0, 3.4], "tr": [1.0, 0.1], "head": "bronto"}, pal(Color(0.5, 0.62, 0.45), Color(0.95, 0.9, 0.7), Color(0.9, 0.7, 0.3)), "blotch"]
	c["dreadnoughtus"] = ["quad", 1.35, {"bw": 1.8, "bh": 1.6, "bl": 3.2, "by": 4.6, "lr": 1.0, "neck": [[1.3, 1.4], [1.6, 0.9], [1.5, 0.6]], "nr": [0.95, 0.4], "tail": [3.0, 3.0, 3.2], "tr": [1.0, 0.1], "head": "bronto"}, pal(Color(0.45, 0.4, 0.5), Color(0.9, 0.85, 0.75), Color(0.8, 0.6, 0.35)), "blotch"]
	c["amargasaurus"] = ["quad", 0.8, {"bw": 0.95, "bh": 1.05, "bl": 2.2, "by": 2.4, "lr": 0.4, "neck": [[0.9, 0.7], [1.0, 0.5], [0.9, 0.5]], "nr": [0.55, 0.28], "tail": [1.8, 1.8, 1.8], "tr": [0.6, 0.1], "head": "diplo", "feat": ["neck_spines"]}, pal(Color(0.62, 0.5, 0.32), Color(0.9, 0.84, 0.66), Color(0.75, 0.4, 0.22)), "stripes"]
	c["morellatops"] = ["quad", 0.85, {"bw": 0.95, "bh": 1.05, "bl": 2.1, "by": 2.5, "lr": 0.34, "neck": [[0.2, 0.8]], "nr": [0.6, 0.4], "tail": [1.3, 1.3, 1.3], "tr": [0.5, 0.1], "head": "morella", "feat": ["hump"]}, pal(Color(0.8, 0.65, 0.4), Color(0.95, 0.9, 0.75), Color(0.85, 0.5, 0.25)), "blotch"]
	c["pegomastax"] = ["quad", 0.08, {"bw": 0.9, "bh": 0.8, "bl": 1.4, "by": 0.5, "lr": 0.2, "neck": [[0.0, 0.5]], "nr": [0.4, 0.3], "tail": [0.9, 0.9, 0.9], "tr": [0.4, 0.1], "head": "pego", "feat": ["spikes"]}, pal(Color(0.75, 0.35, 0.25), Color(0.95, 0.85, 0.6), Color(0.35, 0.2, 0.15)), "stripes"]
	c["quetzal"] = ["ptera", 2.0, {"crest": 0.6}, palw(Color(0.2, 0.55, 0.6), Color(0.92, 0.9, 0.8), Color(0.85, 0.15, 0.2), Color(0.25, 0.6, 0.7), Color(0.85, 0.7, 0.35)), "none"]
	c["argentavis"] = ["ptera", 2.6, {"crest": 0.1, "beak": 1.3}, palw(Color(0.38, 0.27, 0.18), Color(0.95, 0.92, 0.85), Color(0.9, 0.9, 0.85), Color(0.3, 0.22, 0.15), Color(0.82, 0.78, 0.65)), "none"]
	c["tapejara"] = ["ptera", 0.9, {"crest": 2.4, "beak": 0.8}, palw(Color(0.8, 0.6, 0.38), Color(0.95, 0.9, 0.78), Color(0.85, 0.2, 0.15), Color(0.9, 0.5, 0.25), Color(0.9, 0.8, 0.5)), "none"]
	c["dimorphodon"] = ["ptera", 0.45, {"crest": 0.3, "beak": 0.5}, palw(Color(0.3, 0.5, 0.45), Color(0.9, 0.88, 0.75), Color(0.2, 0.3, 0.35), Color(0.35, 0.5, 0.5), Color(0.75, 0.7, 0.55)), "none"]
	return c

static func creature_ids() -> Array:
	var ids := ["rex", "raptor", "trike", "stego", "bronto", "parasaur", "dodo", "ptera"]
	ids.append_array(catalog().keys())
	return ids

const ICON_IDS := ["corda", "cantil_agua", "narcotico", "carne_seca", "bandagem", "mapa", "madeira", "pedra", "fibra", "silex", "couro", "fruta", "fruta_assada", "carne_crua", "carne_assada", "narcobaga", "flecha", "flecha_narc",
	"cap_fibra", "peito_fibra", "calca_fibra", "bota_fibra", "cap_couro", "peito_couro", "calca_couro", "bota_couro"]

static func icon_names() -> Array:
	var o := []
	for i in ICON_IDS:
		o.append("i_" + i)
	return o

static func all_names() -> Array:
	var cre := []
	for id in creature_ids():
		cre.append_array([id, id + "_h", id + "_p"])
	return cre + ["tree_a0", "tree_a1", "tree_a2", "tree_c0", "tree_c1", "palm0", "palm1", "fern0", "fern1", "rock0", "rock1", "rock2", "bush0", "bush1", "bush2", "bush3", "tree_a3", "tree_a4",
		"tree_a0_l", "tree_a1_l", "tree_a2_l", "tree_c0_l", "tree_c1_l", "palm0_l", "palm1_l", "tree_a3_l", "tree_a4_l",
		"cloud0", "cloud1", "player", "tool_axe", "tool_pick", "tool_club", "tool_spear", "campfire", "workbench",
		"s_foundation", "s_wall", "s_door", "s_roof", "saddle", "stump", "chest", "crate", "bag", "bed", "obelisk", "obelisk_vermelho", "obelisk_verde", "obelisk_azul", "tree_s0", "tree_s1", "tree_d0", "tree_s0_l", "tree_s1_l", "tree_d0_l",
		"tree_a0_f", "tree_a1_f", "tree_a2_f", "tree_a3_f", "tree_a4_f", "cave_arch", "cave_tek", "fp_arms", "tool_luneta", "tool_bow", "s_fence", "tool_torch"] + icon_names()

static func make(nm: String) -> VoxelSpecies:
	var hi := nm.ends_with("_h")
	var lo := nm.ends_with("_p")
	var key := nm.trim_suffix("_h").trim_suffix("_p")
	var s := VoxelSpecies.new()
	s.vs_mul = 0.6 if hi else (1.8 if lo else 1.0)
	s.skey = (key.trim_suffix("_l").trim_suffix("_f").hash() & 0xffff) + 1
	s.noise.seed = s.skey
	s.noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	s.noise.frequency = 1.0
	var cat := catalog()
	if cat.has(key):
		var e: Array = cat[key]
		var S: float = e[1]
		s.colors = e[3]
		s.pattern = e[4]
		s.stripe_f = 7.0 if S < 0.3 else 3.2
		s.vs = maxf(0.022, 0.15 * pow(S, 0.8))
		var P: Dictionary = (e[2] as Dictionary).duplicate()
		P["S"] = S
		match e[0]:
			"thero": s._theropod(P)
			"quad": s._quad(P)
			"ptera": s._ptera(P)
		return s
	match key:
		"rex":
			s.vs = 0.17; s.pattern = "stripes"; s.stripe_f = 2.2
			s.colors = {"back": Color(0.33, 0.4, 0.2), "belly": Color(0.8, 0.74, 0.55), "stripe": Color(0.18, 0.22, 0.1), "back2": Color(0.26, 0.31, 0.15),
				"leg": Color(0.27, 0.33, 0.17), "eye": Color(0.98, 0.78, 0.1), "pupil": Color(0.05, 0.04, 0.03), "teeth": Color(0.95, 0.93, 0.82), "claw": Color(0.14, 0.12, 0.1)}
			s._theropod({"S": 1.0, "bw": 1.05, "bh": 1.12, "lg": 1.18, "nk": 1.15, "hd": 1.22, "ar": 0.65, "tl": 1.05})
		"raptor":
			s.vs = 0.06; s.pattern = "stripes"; s.stripe_f = 6.0
			s.colors = {"back": Color(0.62, 0.36, 0.16), "belly": Color(0.9, 0.82, 0.62), "stripe": Color(0.2, 0.12, 0.07), "back2": Color(0.5, 0.28, 0.12),
				"leg": Color(0.45, 0.27, 0.13), "eye": Color(0.95, 0.85, 0.15), "pupil": Color(0.04, 0.03, 0.02), "teeth": Color(0.95, 0.93, 0.85), "claw": Color(0.12, 0.1, 0.08)}
			s._theropod({"S": 0.3, "bw": 0.6, "bh": 0.7, "nk": 1.1, "hd": 0.85, "tl": 1.25, "lg": 1.15, "ar": 1.6, "sickle": true})
		"trike":
			s.vs = 0.15; s.pattern = "blotch"
			s.colors = {"back": Color(0.45, 0.4, 0.3), "back2": Color(0.38, 0.33, 0.25), "belly": Color(0.7, 0.62, 0.45), "leg": Color(0.36, 0.32, 0.24), "horn": Color(0.92, 0.88, 0.72),
				"accent": Color(0.62, 0.28, 0.2), "eye": Color(0.9, 0.7, 0.15), "pupil": Color(0.05, 0.04, 0.03), "claw": Color(0.18, 0.15, 0.12), "teeth": Color(0.9, 0.88, 0.8)}
			s._quad({"S": 1.0, "bw": 1.1, "bh": 1.2, "bl": 2.4, "by": 2.35, "lr": 0.42, "neck": [[0.1, 0.9]], "nr": [0.8, 0.6], "tail": [1.6, 1.6, 1.6], "tr": [0.8, 0.1], "head": "trike"})
		"stego":
			s.vs = 0.16; s.pattern = "spots"
			s.colors = {"back": Color(0.4, 0.45, 0.28), "spot": Color(0.3, 0.34, 0.2), "belly": Color(0.72, 0.68, 0.48), "leg": Color(0.33, 0.37, 0.23), "accent": Color(0.85, 0.42, 0.15),
				"back2": Color(0.65, 0.25, 0.1), "horn": Color(0.92, 0.88, 0.72), "eye": Color(0.9, 0.7, 0.15), "pupil": Color(0.05, 0.04, 0.03), "claw": Color(0.18, 0.15, 0.12), "teeth": Color(0.9, 0.88, 0.8)}
			s._quad({"S": 1.0, "bw": 1.0, "bh": 1.25, "bl": 2.5, "by": 2.5, "lr": 0.4, "tilt": 0.45, "rear_up": 0.55, "neck": [[-0.15, 0.95]], "nr": [0.55, 0.35], "tail": [1.7, 1.7, 1.7], "tr": [0.7, 0.1], "head": "stego", "feat": ["plates", "tspikes"]})
		"bronto":
			s.vs = 0.26; s.pattern = "blotch"
			s.colors = {"back": Color(0.5, 0.55, 0.42), "back2": Color(0.42, 0.48, 0.36), "belly": Color(0.78, 0.75, 0.6), "leg": Color(0.4, 0.44, 0.34), "eye": Color(0.9, 0.7, 0.15), "pupil": Color(0.05, 0.04, 0.03),
				"claw": Color(0.2, 0.17, 0.13), "teeth": Color(0.9, 0.88, 0.8), "accent": Color(0.35, 0.4, 0.3)}
			s._quad({"S": 1.0, "bw": 1.7, "bh": 1.7, "bl": 3.4, "by": 5.2, "lr": 0.9, "neck": [[1.9, 1.3], [2.2, 0.7], [2.3, 0.3], [1.9, 0.5]], "nr": [0.85, 0.32], "tail": [3.0, 3.0, 3.4], "tr": [1.0, 0.1], "head": "bronto"})
		"parasaur":
			s.vs = 0.14; s.pattern = "stripes"; s.stripe_f = 3.0
			s.colors = {"back": Color(0.7, 0.5, 0.25), "belly": Color(0.9, 0.82, 0.6), "stripe": Color(0.4, 0.26, 0.12), "back2": Color(0.6, 0.42, 0.2), "leg": Color(0.55, 0.38, 0.2), "accent": Color(0.82, 0.3, 0.2),
				"eye": Color(0.15, 0.1, 0.05), "pupil": Color(0.0, 0.0, 0.0), "claw": Color(0.2, 0.15, 0.1), "teeth": Color(0.9, 0.88, 0.8), "horn": Color(0.9, 0.85, 0.7)}
			s._quad({"S": 1.0, "bw": 0.9, "bh": 1.05, "bl": 2.1, "by": 2.6, "lr": 0.34, "front_lr": 0.24, "rear_up": 0.45, "neck": [[1.0, 0.9], [0.9, 0.7], [0.5, 0.7]], "nr": [0.72, 0.38], "tail": [1.8, 1.8, 1.8], "tr": [0.6, 0.1], "head": "parasaur"})
		"dodo":
			s.vs = 0.045; s.pattern = "none"
			s.colors = {"back": Color(0.5, 0.45, 0.4), "back2": Color(0.62, 0.58, 0.52), "belly": Color(0.78, 0.74, 0.66), "beak": Color(0.9, 0.75, 0.25), "leg": Color(0.78, 0.6, 0.25),
				"eye": Color(0.97, 0.97, 0.95), "pupil": Color(0.04, 0.03, 0.02), "claw": Color(0.2, 0.17, 0.12)}
			s._dodo()
		"ptera":
			s.vs = 0.09
			s.colors = {"back": Color(0.5, 0.42, 0.34), "back2": Color(0.62, 0.5, 0.38), "belly": Color(0.8, 0.72, 0.58), "accent": Color(0.75, 0.3, 0.2), "wing": Color(0.66, 0.5, 0.36),
				"eye": Color(0.95, 0.8, 0.15), "pupil": Color(0.04, 0.03, 0.02), "beak": Color(0.85, 0.72, 0.5), "claw": Color(0.18, 0.15, 0.12), "teeth": Color(0.95, 0.93, 0.85), "bone": Color(0.55, 0.45, 0.36)}
			s._ptera({})
		_:
			s._props(nm)
	if OVR.has(key):
		s.colors.merge(OVR[key], true)
	return s

const OVR := {
	"rex": {"back": Color(0.36, 0.4, 0.22), "back2": Color(0.28, 0.32, 0.18), "belly": Color(0.82, 0.76, 0.55), "stripe": Color(0.14, 0.17, 0.1), "leg": Color(0.3, 0.34, 0.2), "eye": Color(1.0, 0.85, 0.1)},
	"raptor": {"back": Color(0.38, 0.46, 0.22), "back2": Color(0.3, 0.38, 0.18), "belly": Color(0.85, 0.8, 0.58), "stripe": Color(0.12, 0.14, 0.1), "leg": Color(0.3, 0.36, 0.18)},
	"trike": {"back": Color(0.5, 0.52, 0.42), "back2": Color(0.4, 0.42, 0.34), "belly": Color(0.85, 0.8, 0.62), "leg": Color(0.42, 0.44, 0.36), "accent": Color(0.7, 0.3, 0.25), "horn": Color(0.92, 0.88, 0.72)},
	"stego": {"back": Color(0.45, 0.4, 0.3), "spot": Color(0.3, 0.27, 0.2), "belly": Color(0.82, 0.76, 0.6), "leg": Color(0.38, 0.34, 0.26), "accent": Color(0.85, 0.5, 0.2), "back2": Color(0.75, 0.4, 0.18)},
	"bronto": {"back": Color(0.5, 0.48, 0.38), "back2": Color(0.42, 0.4, 0.32), "belly": Color(0.85, 0.8, 0.65), "leg": Color(0.42, 0.4, 0.32)},
	"parasaur": {"back": Color(0.45, 0.5, 0.28), "stripe": Color(0.2, 0.22, 0.12), "back2": Color(0.38, 0.42, 0.24), "accent": Color(0.7, 0.35, 0.2), "belly": Color(0.88, 0.84, 0.65), "leg": Color(0.36, 0.4, 0.22)},
	"dodo": {"back": Color(0.5, 0.55, 0.62), "back2": Color(0.6, 0.65, 0.72), "belly": Color(0.9, 0.88, 0.8), "beak": Color(0.9, 0.8, 0.35), "leg": Color(0.85, 0.65, 0.3)},
	"ptera": {"back": Color(0.5, 0.42, 0.36), "back2": Color(0.4, 0.33, 0.28), "belly": Color(0.9, 0.85, 0.75), "accent": Color(0.7, 0.3, 0.22), "wing": Color(0.6, 0.5, 0.42), "bone": Color(0.55, 0.45, 0.35)},
}

# ---------------------------------------------------------------- terópode (v2, com características)
func _theropod(P: Dictionary) -> void:
	var S: float = P.S
	var bw: float = P.get("bw", 1.0)
	var bh: float = P.get("bh", 1.0)
	var nk: float = P.get("nk", 1.0)
	var hd: float = P.get("hd", 1.0)
	var tl: float = P.get("tl", 1.0)
	var lg: float = P.get("lg", 1.0)
	var ar: float = P.get("ar", 1.0)
	var ey: float = P.get("eyes", 1.0)
	var hip_h := (0.42 + 2.74 * lg) * S
	var topy := 0.35 + 1.25 * bh
	var ex: Array = []
	if P.has("sail"):
		for i in 9:
			var zz := lerpf(-1.2, 2.6, float(i) / 8.0)
			var hh := (0.45 + 1.1 * sin(PI * float(i) / 8.0)) * float(P.sail)
			var yb := topy * (1.0 - 0.25 * pow((zz - 0.9) / 2.5, 2.0))
			ex.append(ell(Vector3(0, yb + hh * 0.5, zz) * S, mn(Vector3(0.07, hh * 0.5, 0.22) * S), "accent"))
	if P.has("hump"):
		ex.append(ell(Vector3(0, topy + 0.2, 0.9) * S, Vector3(0.45, 0.6, 0.75) * S, "accent"))
	if P.has("spikes"):
		for i in 9:
			var zs := lerpf(-1.4, 2.5, float(i) / 8.0)
			ex.append(cap(Vector3(0, topy * 0.9, zs) * S, Vector3(0, topy * 0.9 + 0.55, zs - 0.15) * S, 0.1 * S, 0.02 * S, "accent"))
	if P.has("feathers"):
		for i in 14:
			var zf := lerpf(-1.8, 3.0, float(i) / 13.0)
			ex.append(ell(Vector3(0.3 if i % 2 == 0 else -0.3, topy * 0.85 + 0.1, zf) * S, mn(Vector3(0.3, 0.22, 0.28) * S), "feather"))
	part("body", "", Vector3(0, hip_h, 0), [
		ell(Vector3(0, 0.1, -0.6) * S, Vector3(1.0 * bw, 1.25 * bh, 1.55) * S, "back"),
		ell(Vector3(0, 0.3, 1.2) * S, Vector3(1.1 * bw, 1.4 * bh, 1.95) * S, "back"),
		ell(Vector3(0, 0.45, 2.4) * S, Vector3(0.8 * bw, 1.0 * bh, 0.9) * S, "back")] + ex, {"belly_y": hip_h - 0.2 * S * bh})
	part("tail1", "body", Vector3(0, 0.2, -1.9) * S, [cap(Vector3.ZERO, Vector3(0, -0.05, -1.9 * tl) * S, 0.85 * S * bw, 0.6 * S, "back")], {"belly_y": hip_h - 0.15 * S})
	part("tail2", "tail1", Vector3(0, -0.05, -1.9 * tl) * S, [cap(Vector3.ZERO, Vector3(0, -0.08, -1.9 * tl) * S, 0.6 * S, 0.38 * S, "back")], {"belly_y": hip_h - 0.05 * S})
	var t3: Array = [cap(Vector3.ZERO, Vector3(0, -0.1, -2.0 * tl) * S, 0.38 * S, 0.1 * S, "back")]
	if P.has("feathers") or P.has("wings"):
		for i in 5:
			t3.append(ell(Vector3(0, 0.0, -0.4 - 0.4 * float(i)) * S, mn(Vector3(0.3 + 0.06 * float(i), 0.05, 0.3) * S), "feather"))
	part("tail3", "tail2", Vector3(0, -0.08, -1.9 * tl) * S, t3, {"belly_y": hip_h + 0.02 * S})
	var n1 := Vector3(0, 0.6 * nk, 1.0 * nk) * S
	var ns: Array = [cap(Vector3.ZERO, n1, 0.82 * S * bw, 0.6 * S, "back")]
	if P.has("frill"):
		ns.append(ell(n1 + Vector3(0, 0.15, 0.1) * S, Vector3(0.95, 0.8, 0.06) * S, "accent"))
	if P.has("feathers"):
		ns.append(ell(n1 * 0.5 + Vector3(0, 0.2, 0) * S, mn(Vector3(0.5, 0.42, 0.5) * S), "feather"))
	part("neck", "body", Vector3(0, 0.9, 2.9) * S, ns, {"belly_y": hip_h + 0.75 * S})
	var H := Vector3(hd, hd, hd) * S * 1.28
	var hs: Array = [ell(Vector3(0, 0.12, 0.5) * H, Vector3(0.64, 0.78, 0.98) * H, "back")]
	var snout := 2.1
	if P.has("croc"):
		hs.append(cap(Vector3(0, 0.0, 0.9) * H, Vector3(0, -0.05, 2.7) * H, 0.34 * hd * S, 0.26 * hd * S, "back", Vector3(1, 0.75, 1)))
		snout = 2.7
	elif P.has("beak"):
		hs.append(cap(Vector3(0, 0.0, 0.9) * H, Vector3(0, -0.1, 1.65) * H, 0.38 * hd * S, 0.22 * hd * S, "beak"))
		snout = 1.65
	else:
		hs.append(cap(Vector3(0, 0.0, 0.9) * H, Vector3(0, -0.1, 2.1) * H, 0.54 * hd * S * 0.82, 0.4 * hd * S * 0.82, "back", Vector3(1.1, 1.0, 1)))
	hs.append_array([ell(Vector3(0.42, 0.52, 0.55) * H, mn(Vector3(0.24, 0.16, 0.34) * H), "back2"), ell(Vector3(-0.42, 0.52, 0.55) * H, mn(Vector3(0.2, 0.13, 0.32) * H), "back2"),
		ell(Vector3(0.5, 0.33, 0.62) * H, mn(Vector3(0.062, 0.062, 0.062) * H * ey), "eye"), ell(Vector3(-0.5, 0.33, 0.62) * H, mn(Vector3(0.062, 0.062, 0.062) * H * ey), "eye"),
		ell(Vector3(0.56, 0.33, 0.68) * H, mn(Vector3(0.033, 0.04, 0.04) * H * ey), "pupil"), ell(Vector3(-0.54, 0.33, 0.66) * H, mn(Vector3(0.033, 0.04, 0.04) * H * ey), "pupil"),
		ell(Vector3(0.12, 0.12, snout - 0.03) * H, mn(Vector3(0.05, 0.05, 0.06) * H), "pupil"), ell(Vector3(-0.12, 0.12, snout - 0.03) * H, mn(Vector3(0.05, 0.05, 0.06) * H), "pupil")])
	var cr: String = str(P.get("crest", ""))
	if cr == "dilo":
		for sx in [-1.0, 1.0]:
			hs.append(ell(Vector3(0.14 * sx, 0.78, 0.55) * H, mn(Vector3(0.04, 0.38, 0.6) * H), "accent"))
	elif cr == "cryo":
		hs.append(ell(Vector3(0, 0.78, 0.9) * H, mn(Vector3(0.05, 0.3, 0.5) * H), "accent"))
	elif cr == "cass":
		hs.append(ell(Vector3(0, 0.75, 0.45) * H, mn(Vector3(0.07, 0.32, 0.28) * H), "accent"))
	elif cr == "ridge":
		for sx in [-1.0, 1.0]:
			hs.append(ell(Vector3(0.38 * sx, 0.62, 0.55) * H, mn(Vector3(0.24, 0.2, 0.42) * H), "back2"))
	if P.has("horns"):
		for sx in [-1.0, 1.0]:
			hs.append(cap(Vector3(0.35 * sx, 0.55, 0.5) * H, Vector3(0.6 * sx, 1.15, 0.4) * H, 0.1 * hd * S, 0.02 * S, "horn"))
	if P.has("nose"):
		hs.append(cap(Vector3(0, 0.3, snout - 0.4) * H, Vector3(0, 0.7, snout - 0.3) * H, 0.1 * hd * S, 0.03 * S, "horn"))
	if P.has("dome"):
		hs.append(ell(Vector3(0, 0.6, 0.3) * H, Vector3(0.48, 0.38, 0.55) * H, "accent"))
	if not P.has("beak"):
		var z := 0.85
		while z < snout - 0.05:
			for sx in [-1.0, 1.0]:
				hs.append(box(Vector3(0.3 * sx * (1.0 - (z - 0.8) * 0.18), -0.3 + (z - 0.8) * 0.03, z) * H, mn(Vector3(0.05, 0.1, 0.05) * H), "teeth"))
			z += 0.17 * (1.0 if S > 0.6 else 1.6)
	part("head", "neck", n1, hs, {"belly_y": -1000.0})
	var js: Array = [cap(Vector3(0, -0.05, 0.0) * H, Vector3(0, -0.1, snout - 0.55) * H, 0.26 * hd * S, 0.17 * hd * S, "belly" if not P.has("beak") else "beak", Vector3(1.3, 0.75, 1))]
	if not P.has("beak"):
		var zj := 0.5
		while zj < snout - 0.6:
			for sx in [-1.0, 1.0]:
				js.append(box(Vector3(0.22 * sx, 0.12, zj) * H, mn(Vector3(0.045, 0.09, 0.045) * H), "teeth"))
			zj += 0.18 * (1.0 if S > 0.6 else 1.6)
	part("jaw", "head", Vector3(0, -0.35, 0.25) * H, js)
	for side in [1.0, -1.0]:
		var sn := "L" if side > 0 else "R"
		var arm: Array = [cap(Vector3.ZERO, Vector3(0, -0.55, 0.45) * S * ar, 0.17 * S, 0.12 * S, "back"), ell(Vector3(0.0, -0.58, 0.5) * S * ar, mn(Vector3(0.07, 0.07, 0.12) * S), "claw")]
		if P.has("claws"):
			for k in 3:
				arm.append(cap(Vector3(0.05 * (k - 1), -0.55, 0.45) * S * ar, Vector3(0.06 * (k - 1), -1.15, 1.0) * S * ar, 0.07 * S, 0.015 * S, "claw"))
		if P.has("wings"):
			arm.append(ell(Vector3(0.35 * side, -0.35, 0.1) * S, mn(Vector3(0.55, 0.05, 0.22) * S), "accent"))
		if P.has("thumbs"):
			arm.append(cap(Vector3(0.1 * side, -0.5, 0.5) * S * ar, Vector3(0.25 * side, -0.55, 0.8) * S * ar, 0.07 * S, 0.015 * S, "horn"))
		part("arm" + sn, "body", Vector3(0.8 * bw * side, -0.25, 2.5) * S, arm)
		var hp := Vector3(0.95 * bw * side, -0.3, 0.1) * S
		part("leg" + sn, "body", hp, [
			cap(Vector3.ZERO, Vector3(0, -1.4 * lg, 0.35 * lg) * S, 0.8 * S * bw, 0.52 * S, "back"),
			ell(Vector3(0, -0.4 * lg, 0.1) * S, Vector3(0.5 * bw, 0.7 * lg, 0.55) * S, "back")] + ([ell(Vector3(0.3 * side, -0.6, 0.0) * S, mn(Vector3(0.45, 0.05, 0.3) * S), "feather")] if P.has("wings") else []))
		var sh: Array = [cap(Vector3.ZERO, Vector3(0, -1.15 * lg, -0.5 * lg) * S, 0.46 * S, 0.3 * S, "leg"),
			cap(Vector3(0, -1.15 * lg, -0.5 * lg) * S, Vector3(0, -1.3 * lg, 0.35) * S, 0.3 * S, 0.23 * S, "leg")]
		for tx in [-0.3, 0.0, 0.3]:
			sh.append(cap(Vector3(0, -1.3 * lg, 0.3) * S, Vector3(tx * 1.2, -1.34 * lg, 1.0) * S, 0.18 * S, 0.14 * S, "leg"))
			sh.append(ell(Vector3(tx * 1.2, -1.34 * lg, 1.1) * S, mn(Vector3(0.07, 0.07, 0.13) * S), "claw"))
		if P.get("sickle", false):
			sh.append(cap(Vector3(0, -1.2 * lg, 0.4) * S, Vector3(0, -0.85 * lg, 1.0) * S, 0.1 * S, 0.03 * S, "claw"))
		part("shin" + sn, "leg" + sn, Vector3(0, -1.4 * lg, 0.35 * lg) * S, sh)

# ---------------------------------------------------------------- quadrúpede (v2)
func _quad(P: Dictionary) -> void:
	var S: float = P.S
	var br := Vector3(P.bw, P.bh, P.bl) * S
	var by: float = P.by * S
	var tilt: float = P.get("tilt", 0.0) * S
	var feat: Array = P.get("feat", [])
	var bex: Array = []
	if feat.has("plates"):
		for i in 9:
			var zz := lerpf(br.z * 0.8, -br.z * 0.85, float(i) / 8.0)
			var yt := br.y * sqrt(maxf(0.0, 1.0 - pow(zz / br.z, 2.0))) + tilt * (0.4 * (-zz / br.z))
			var hgt := (0.85 + 1.05 * sin(PI * float(i) / 8.0)) * S
			var xo := 0.2 * S * (1.0 if i % 2 == 0 else -1.0)
			bex.append(ell(Vector3(xo, yt + hgt * 0.55, zz), mn(Vector3(0.1 * S, hgt * 0.62, 0.36 * S)), "accent"))
			bex.append(ell(Vector3(xo, yt + hgt * 1.0, zz), mn(Vector3(0.11 * S, 0.13 * S, 0.3 * S)), "back2"))
	if feat.has("spikes"):
		for i in 9:
			var zz2 := lerpf(br.z * 0.75, -br.z * 0.8, float(i) / 8.0)
			var yt2 := br.y * sqrt(maxf(0.0, 1.0 - pow(zz2 / br.z, 2.0)))
			var sx2 := 0.25 * S * (1.0 if i % 2 == 0 else -1.0)
			bex.append(cap(Vector3(sx2, yt2 * 0.9, zz2), Vector3(sx2 * 1.4, yt2 + 0.6 * S, zz2 - 0.2 * S), 0.11 * S, 0.02 * S, "accent"))
		for sx in [-1.0, 1.0]:
			bex.append(cap(Vector3(br.x * 0.7 * sx, 0.2 * S, br.z * 0.45), Vector3(br.x * 1.35 * sx, 0.5 * S, br.z * 0.4), 0.12 * S, 0.02 * S, "horn"))
	if feat.has("armor"):
		for i in 20:
			var zz3 := lerpf(-br.z * 0.85, br.z * 0.85, float(i % 10) / 9.0)
			var xx := (0.5 if i < 10 else -0.5) * br.x * (0.6 + 0.4 * sin(float(i)))
			var yy := br.y * sqrt(maxf(0.0, 1.0 - pow(zz3 / br.z, 2.0))) * 0.95
			bex.append(ell(Vector3(xx, yy, zz3), mn(Vector3(0.3, 0.2, 0.3) * S), "accent" if i % 3 != 0 else "back2"))
	if feat.has("hump"):
		bex.append(ell(Vector3(0, br.y * 0.95, br.z * 0.1), Vector3(0.5, 0.6, 0.7) * S, "accent"))
	part("body", "", Vector3(0, by, 0), [
		ell(Vector3(0, 0, 0), br, "back"),
		ell(Vector3(0, -tilt * 0.5, br.z * 0.45), br * Vector3(0.9, 0.95, 0.55), "back"),
		ell(Vector3(0, tilt * 0.4, -br.z * 0.5), br * Vector3(0.95, 0.95, 0.55), "back")] + bex, {"belly_y": by - br.y * 0.35})
	var lr: float = P.lr * S
	for leg in [["FL", 1.0, 1.0], ["FR", -1.0, 1.0], ["BL", 1.0, -1.0], ["BR", -1.0, -1.0]]:
		var side: float = leg[1]
		var fz: float = leg[2]
		var up: float = P.get("rear_up", 0.0) * S if fz < 0.0 else 0.0
		var r0 := lr if fz < 0.0 else float(P.get("front_lr", P.lr)) * S
		var hp := Vector3(side * br.x * 0.78, -br.y * 0.45 + up, fz * br.z * 0.55)
		var drop: float = by + hp.y
		part("leg" + str(leg[0]), "body", hp, [
			cap(Vector3.ZERO, Vector3(0, -drop + 0.12 * S, 0.05 * S), r0, r0 * 0.82, "leg"),
			ell(Vector3(0, -drop + 0.1 * S, 0.1 * S), Vector3(r0 * 1.05, 0.12 * S, r0 * 1.3), "leg"),
			ell(Vector3(0, -drop + 0.1 * S, r0 * 1.2), mn(Vector3(r0 * 0.6, 0.08 * S, 0.1 * S)), "claw")])
	var tail: Array = P.tail
	var tr: Array = P.tr
	var prev := "body"
	var piv := Vector3(0, br.y * 0.1, -br.z * 0.92)
	for i in 3:
		var r0: float = lerpf(tr[0], tr[1], float(i) / 3.0) * S
		var r1: float = lerpf(tr[0], tr[1], float(i + 1) / 3.0) * S
		var seg := Vector3(0, -0.05 * S, -float(tail[i]) * S)
		var shp: Array = [cap(Vector3.ZERO, seg, r0, r1, "back")]
		if i == 2 and feat.has("tspikes"):
			for sx in [-1.0, 1.0]:
				shp.append(cap(Vector3(0, 0.05, -0.3) * S, Vector3(0.55 * sx, 0.55, -1.2) * S, 0.14 * S, 0.04 * S, "horn"))
				shp.append(cap(Vector3(0, 0.05, -0.9) * S, Vector3(0.45 * sx, 0.7, -1.8) * S, 0.12 * S, 0.04 * S, "horn"))
		if i == 2 and feat.has("club"):
			shp.append(ell(seg * 0.95, Vector3(0.85, 0.6, 0.8) * S, "horn"))
			for sx in [-1.0, 1.0]:
				shp.append(cap(seg * 0.95, seg * 0.95 + Vector3(0.9 * sx, 0.1, 0.0) * S, 0.12 * S, 0.02 * S, "claw"))
		part("tail%d" % (i + 1), prev, piv, shp, {"belly_y": by - r0 * 0.5})
		prev = "tail%d" % (i + 1)
		piv = seg
	var nk: Array = P.neck
	var nr: Array = P.nr
	prev = "body"
	piv = Vector3(0, br.y * 0.35 - tilt * 0.3, br.z * 0.88)
	var nn := nk.size()
	for i in nn:
		var r0: float = lerpf(nr[0], nr[1], float(i) / nn) * S
		var r1: float = lerpf(nr[0], nr[1], float(i + 1) / nn) * S
		var seg := Vector3(0, float(nk[i][0]), float(nk[i][1])) * S
		var nsh: Array = [cap(Vector3.ZERO, seg, r0, r1, "back")]
		if feat.has("neck_spines"):
			nsh.append(cap(seg * 0.3, seg * 0.3 + Vector3(0, 0.85, -0.2) * S, 0.09 * S, 0.02 * S, "accent"))
			nsh.append(cap(seg * 0.7, seg * 0.7 + Vector3(0, 0.75, -0.2) * S, 0.09 * S, 0.02 * S, "accent"))
		part("neck%d" % (i + 1), prev, piv, nsh, {"belly_y": by + br.y * 0.4})
		prev = "neck%d" % (i + 1)
		piv = seg
	_head_quad(str(P.head), prev, piv, S)

func _head_quad(kind: String, parent: String, pivot: Vector3, S: float) -> void:
	var hs: Array = []
	var ey := func(x: float, y: float, z: float, r: float) -> void:
		for sx in [-1.0, 1.0]:
			hs.append(ell(Vector3(x * sx, y, z) * S, mn(Vector3(r, r, r) * S), "eye"))
			hs.append(ell(Vector3((x + r * 0.7) * sx, y, z + r * 0.2) * S, mn(Vector3(r * 0.5, r * 0.55, r * 0.55) * S), "pupil"))
	match kind:
		"trike":
			hs = [ell(Vector3(0, 0, 0.9) * S, Vector3(0.55, 0.6, 1.0) * S, "back"), cap(Vector3(0, -0.1, 1.6) * S, Vector3(0, -0.25, 2.15) * S, 0.32 * S, 0.17 * S, "horn"),
				cap(Vector3(0, 0.25, 1.7) * S, Vector3(0, 0.7, 2.25) * S, 0.18 * S, 0.05 * S, "horn"), cap(Vector3(0.4, 0.5, 1.0) * S, Vector3(0.6, 1.05, 2.5) * S, 0.17 * S, 0.05 * S, "horn"),
				cap(Vector3(-0.4, 0.5, 1.0) * S, Vector3(-0.6, 1.05, 2.5) * S, 0.17 * S, 0.05 * S, "horn"), ell(Vector3(0, 0.85, -0.1) * S, Vector3(1.3, 1.1, 0.32) * S, "accent")]
			for i in 11:
				var a := PI * float(i) / 10.0
				hs.append(ell(Vector3(cos(a) * 1.3, 0.85 + sin(a) * 1.1 - 0.05, -0.05) * S, mn(Vector3(0.15, 0.15, 0.3) * S), "back2"))
			ey.call(0.5, 0.3, 0.95, 0.055)
		"pachyrhino":
			hs = [ell(Vector3(0, 0, 0.9) * S, Vector3(0.55, 0.6, 1.0) * S, "back"), cap(Vector3(0, -0.1, 1.5) * S, Vector3(0, -0.25, 2.05) * S, 0.3 * S, 0.16 * S, "horn"),
				ell(Vector3(0, 0.38, 1.55) * S, Vector3(0.38, 0.32, 0.5) * S, "horn"), ell(Vector3(0, 0.7, 0.05) * S, Vector3(0.85, 0.75, 0.12) * S, "accent")]
			for sx in [-1.0, 1.0]:
				hs.append(cap(Vector3(0.7 * sx, 1.1, 0.0) * S, Vector3(0.95 * sx, 1.5, -0.3) * S, 0.12 * S, 0.03 * S, "horn"))
			ey.call(0.5, 0.3, 0.95, 0.055)
		"morella":
			hs = [ell(Vector3(0, 0, 0.8) * S, Vector3(0.5, 0.55, 0.95) * S, "back"), cap(Vector3(0, -0.05, 1.3) * S, Vector3(0, -0.2, 1.95) * S, 0.34 * S, 0.2 * S, "horn"),
				ell(Vector3(0, 0.4, 1.4) * S, Vector3(0.28, 0.32, 0.45) * S, "back2"), ell(Vector3(0, 0.6, 0.1) * S, Vector3(0.55, 0.5, 0.1) * S, "accent")]
			ey.call(0.46, 0.25, 0.85, 0.05)
		"ankylo":
			hs = [ell(Vector3(0, 0, 0.55) * S, Vector3(0.6, 0.33, 0.75) * S, "back"), cap(Vector3(0, -0.05, 0.9) * S, Vector3(0, -0.12, 1.3) * S, 0.38 * S, 0.3 * S, "horn")]
			for sx in [-1.0, 1.0]:
				hs.append(cap(Vector3(0.5 * sx, 0.1, 0.1) * S, Vector3(0.9 * sx, 0.2, -0.3) * S, 0.14 * S, 0.03 * S, "horn"))
			ey.call(0.5, 0.18, 0.7, 0.05)
		"diplo":
			hs = [ell(Vector3(0, 0, 0.3) * S, Vector3(0.26, 0.24, 0.48) * S, "back"), cap(Vector3(0, -0.04, 0.55) * S, Vector3(0, -0.1, 0.95) * S, 0.22 * S, 0.17 * S, "back"), ell(Vector3(0.08, 0.28, 0.7) * S, mn(Vector3(0.06, 0.06, 0.08) * S), "back2")]
			ey.call(0.24, 0.12, 0.45, 0.033)
		"pego":
			hs = [ell(Vector3(0, 0, 0.4) * S, Vector3(0.45, 0.45, 0.6) * S, "back"), cap(Vector3(0, -0.05, 0.7) * S, Vector3(0, -0.12, 1.1) * S, 0.3 * S, 0.14 * S, "horn")]
			ey.call(0.36, 0.2, 0.55, 0.055)
		"stego", "kentro":
			hs = [ell(Vector3(0, 0, 0.45) * S, Vector3(0.3, 0.3, 0.55) * S, "back"), cap(Vector3(0, -0.05, 0.8) * S, Vector3(0, -0.08, 1.35) * S, 0.24 * S, 0.14 * S, "back"), cap(Vector3(0, -0.2, 1.3) * S, Vector3(0, -0.24, 1.45) * S, 0.12 * S, 0.1 * S, "horn")]
			ey.call(0.28, 0.12, 0.65, 0.039)
		"bronto":
			hs = [ell(Vector3(0, 0, 0.4) * S, Vector3(0.38, 0.4, 0.62) * S, "back"), cap(Vector3(0, -0.05, 0.7) * S, Vector3(0, -0.12, 1.15) * S, 0.3 * S, 0.22 * S, "back"),
				ell(Vector3(0.1, 0.35, 0.9) * S, mn(Vector3(0.07, 0.08, 0.1) * S), "back2"), ell(Vector3(-0.1, 0.35, 0.9) * S, mn(Vector3(0.07, 0.08, 0.1) * S), "back2")]
			ey.call(0.34, 0.15, 0.55, 0.05)
		"parasaur":
			hs = [ell(Vector3(0, 0, 0.5) * S, Vector3(0.4, 0.42, 0.72) * S, "back"), cap(Vector3(0, -0.08, 0.9) * S, Vector3(0, -0.12, 1.75) * S, 0.36 * S, 0.3 * S, "back", Vector3(1.35, 0.6, 1)),
				cap(Vector3(0, 0.38, 0.35) * S, Vector3(0, 0.75, -2.0) * S, 0.2 * S, 0.12 * S, "accent"), cap(Vector3(0, 0.4, 0.3) * S, Vector3(0, 0.15, 0.9) * S, 0.12 * S, 0.1 * S, "accent")]
			ey.call(0.36, 0.22, 0.55, 0.05)
	part("head", parent, pivot, hs)

# ---------------------------------------------------------------- pterossauro (v2)
func _ptera(P: Dictionary = {}) -> void:
	var S: float = P.get("S", 1.0)
	var cr: float = P.get("crest", 1.0)
	var bk: float = P.get("beak", 1.0)
	part("body", "", Vector3(0, 1.25, 0) * S, [ell(Vector3.ZERO, Vector3(0.36, 0.3, 0.85) * S, "back"), ell(Vector3(0, 0.05, 0.5) * S, Vector3(0.3, 0.3, 0.4) * S, "back"), cap(Vector3(0, 0, -0.6) * S, Vector3(0, -0.05, -1.2) * S, 0.14 * S, 0.05 * S, "back")], {"belly_y": 1.15 * S})
	part("neck", "body", Vector3(0, 0.15, 0.75) * S, [cap(Vector3.ZERO, Vector3(0, 0.3, 0.55) * S, 0.17 * S, 0.13 * S, "back")], {"belly_y": 1.4 * S})
	var hs: Array = [ell(Vector3(0, 0.05, 0.35) * S, Vector3(0.2, 0.2, 0.45) * S, "back"), cap(Vector3(0, 0, 0.6) * S, Vector3(0, -0.05, 0.6 + 1.35 * bk) * S, 0.12 * S, 0.04 * S, "beak"),
		cap(Vector3(0, 0.15, 0.1) * S, Vector3(0, 0.15 + 0.23 * cr, 0.1 - 1.1 * cr) * S, 0.12 * S, 0.04 * S, "accent")]
	for sx in [-1.0, 1.0]:
		hs.append(ell(Vector3(0.17 * sx, 0.1, 0.38) * S, mn(Vector3(0.06, 0.06, 0.06) * S), "eye"))
		hs.append(ell(Vector3(0.2 * sx, 0.1, 0.4) * S, mn(Vector3(0.035, 0.035, 0.035) * S), "pupil"))
	part("head", "neck", Vector3(0, 0.3, 0.55) * S, hs)
	part("jaw", "head", Vector3(0, -0.1, 0.3) * S, [cap(Vector3.ZERO, Vector3(0, -0.03, 1.4 * bk) * S, 0.08 * S, 0.03 * S, "beak")])
	for side in [1.0, -1.0]:
		var sn := "L" if side > 0 else "R"
		var w: Array = [cap(Vector3.ZERO, Vector3(2.7 * side, 0.2, 0.15) * S, 0.13 * S, 0.06 * S, "bone"), cap(Vector3.ZERO, Vector3(1.2 * side, 0.1, 0.1) * S, 0.15 * S, 0.12 * S, "back2"),
			ell(Vector3(1.4 * side, -0.02, -0.5) * S, Vector3(1.4, 0.04, 0.95) * S, "wing"), ell(Vector3(2.3 * side, -0.01, -0.2) * S, Vector3(0.55, 0.04, 0.5) * S, "wing"),
			cap(Vector3(2.6 * side, 0.2, 0.15) * S, Vector3(2.9 * side, 0.15, -1.0) * S, 0.05 * S, 0.03 * S, "bone"), cap(Vector3(2.0 * side, 0.15, 0.12) * S, Vector3(2.2 * side, 0.08, -1.3) * S, 0.04 * S, 0.03 * S, "bone")]
		part("wing" + sn, "body", Vector3(0.3 * side, 0.18, 0.2) * S, w)
		part("leg" + sn, "body", Vector3(0.15 * side, -0.2, -0.3) * S, [cap(Vector3.ZERO, Vector3(0, -0.95, 0.05) * S, 0.07 * S, 0.05 * S, "back2"), ell(Vector3(0, -0.98, 0.12) * S, Vector3(0.1, 0.03, 0.15) * S, "claw")])

# ---------------------------------------------------------------- dodô
func _dodo() -> void:
	part("body", "", Vector3(0, 0.55, 0), [ell(Vector3.ZERO, Vector3(0.38, 0.36, 0.46), "back"), ell(Vector3(0, 0.05, 0.1), Vector3(0.3, 0.3, 0.3), "back2"),
		ell(Vector3(0, 0.12, -0.5), Vector3(0.14, 0.2, 0.12), "back2"), cap(Vector3(0, 0.15, -0.5), Vector3(0.12, 0.35, -0.75), 0.06, 0.03, "back2"),
		cap(Vector3(0, 0.15, -0.5), Vector3(-0.12, 0.35, -0.75), 0.06, 0.03, "back2"), cap(Vector3(0, 0.15, -0.5), Vector3(0, 0.42, -0.8), 0.06, 0.03, "back2")], {"belly_y": 0.45})
	part("neck", "body", Vector3(0, 0.1, 0.34), [cap(Vector3.ZERO, Vector3(0, 0.34, 0.14), 0.17, 0.13, "back")], {"belly_y": 0.5})
	var hs := [ell(Vector3(0, 0.05, 0.05), Vector3(0.17, 0.17, 0.2), "back2"), cap(Vector3(0, -0.02, 0.15), Vector3(0, -0.04, 0.5), 0.12, 0.06, "beak"),
		cap(Vector3(0, -0.04, 0.46), Vector3(0, -0.17, 0.56), 0.055, 0.03, "claw")]
	for sx in [-1.0, 1.0]:
		hs.append(ell(Vector3(0.14 * sx, 0.1, 0.1), mn(Vector3(0.05, 0.06, 0.06)), "eye"))
		hs.append(ell(Vector3(0.17 * sx, 0.1, 0.12), mn(Vector3(0.03, 0.035, 0.035)), "pupil"))
	part("head", "neck", Vector3(0, 0.34, 0.14), hs)
	for side in [1.0, -1.0]:
		var sn := "L" if side > 0 else "R"
		part("leg" + sn, "body", Vector3(0.15 * side, -0.25, 0.0), [cap(Vector3.ZERO, Vector3(0, -0.28, 0.02), 0.05, 0.04, "leg"), ell(Vector3(0, -0.3, 0.07), Vector3(0.09, 0.03, 0.12), "leg")])
		part("wing" + sn, "body", Vector3(0.36 * side, 0.12, 0.0), [cap(Vector3.ZERO, Vector3(0.14 * side, -0.12, -0.2), 0.1, 0.05, "back2")])

# ---------------------------------------------------------------- props
func _props(nm: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = skey * 31 + 7
	var lod := nm.ends_with("_l")
	var fine := nm.ends_with("_f")
	var base := nm.trim_suffix("_l").trim_suffix("_f")
	shade_amp = 0.45
	vs = 1.0 if lod else (0.28 if fine else 0.5)
	if base.begins_with("i_"):
		_icon(base)
		return
	var bark := {"bark": Color(0.4, 0.27, 0.15), "bark2": Color(0.3, 0.2, 0.12)}
	match base:
		"tree_a0", "tree_a1", "tree_a2", "tree_a3", "tree_a4":
			var v := int(base.substr(6))
			var pals := [
				{"l1": Color(0.22, 0.62, 0.2), "l2": Color(0.3, 0.72, 0.24), "l3": Color(0.16, 0.5, 0.18), "l4": Color(0.5, 0.82, 0.3)},
				{"l1": Color(0.45, 0.72, 0.2), "l2": Color(0.58, 0.82, 0.25), "l3": Color(0.35, 0.6, 0.18), "l4": Color(0.75, 0.9, 0.35)},
				{"l1": Color(0.15, 0.55, 0.4), "l2": Color(0.22, 0.66, 0.48), "l3": Color(0.1, 0.42, 0.34), "l4": Color(0.35, 0.78, 0.55)},
				{"l1": Color(0.92, 0.5, 0.12), "l2": Color(0.98, 0.68, 0.15), "l3": Color(0.8, 0.32, 0.1), "l4": Color(1.0, 0.82, 0.25)},
				{"l1": Color(0.98, 0.6, 0.75), "l2": Color(1.0, 0.75, 0.85), "l3": Color(0.88, 0.45, 0.62), "l4": Color(1.0, 0.88, 0.92)}]
			colors = {"bark": Color(0.42, 0.28, 0.16) if v != 4 else Color(0.5, 0.34, 0.3)}
			colors.merge(pals[v], true)
			var h: float = [9.5, 12.0, 8.0, 10.5, 9.0][v]
			var lean := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
			var sh := [cap(Vector3.ZERO, lean + Vector3(0, h * 0.62, 0), 0.8, 0.5, "bark"), ell(Vector3(0, 0.3, 0), Vector3(1.2, 0.6, 1.2), "bark")]
			var top := lean + Vector3(0, h * 0.62, 0)
			for i in 3:
				var a := TAU * float(i) / 3.0 + rng.randf() * 0.5
				sh.append(cap(top - Vector3(0, 1.5, 0), top + Vector3(cos(a) * 2.6, 1.0, sin(a) * 2.6), 0.4, 0.25, "bark"))
			var cn := ["l1", "l2", "l3", "l4"]
			for i in 6:
				var a := TAU * float(i) / 6.0
				var c := top + Vector3(cos(a) * 2.4, rng.randf_range(-0.2, 1.4), sin(a) * 2.4)
				sh.append(ell(c, Vector3(rng.randf_range(2.0, 2.8), rng.randf_range(1.5, 2.1), rng.randf_range(2.0, 2.8)), cn[rng.randi() % 4]))
			sh.append(ell(top + Vector3(0, 2.2, 0), Vector3(3.0, 2.0, 3.0), cn[rng.randi() % 3]))
			for i in 4:
				var a := rng.randf() * TAU
				sh.append({"k": "ell", "c0": top + Vector3(cos(a) * 2.9, rng.randf_range(0.0, 2.8), sin(a) * 2.9), "r": Vector3(0.7, 0.7, 0.7), "c": ""})
			part("main", "", Vector3.ZERO, sh)
		"tree_s0", "tree_s1":
			var v2 := int(base.substr(6))
			vs = 1.7 if lod else 0.9
			colors = {"bark": Color(0.48, 0.28, 0.18), "bark2": Color(0.38, 0.22, 0.14), "l1": Color(0.1, 0.4, 0.17), "l2": Color(0.16, 0.5, 0.2), "l3": Color(0.08, 0.32, 0.14)}
			var hh: float = [34.0, 28.0][v2]
			var sh2 := [cap(Vector3.ZERO, Vector3(rng.randf_range(-0.6, 0.6), hh * 0.85, rng.randf_range(-0.6, 0.6)), 2.4, 0.9, "bark"), ell(Vector3(0, 0.5, 0), Vector3(3.6, 1.4, 3.6), "bark2")]
			for i in 5:
				var ang := TAU * float(i) / 5.0
				sh2.append(cap(Vector3(0, 0.5, 0), Vector3(cos(ang) * 3.4, 0.2, sin(ang) * 3.4), 0.9, 0.4, "bark2"))
			var cn2 := ["l1", "l2", "l3"]
			for i in 6:
				var t2 := float(i) / 5.0
				var rr2 := (1.0 - t2) * 6.2 + 1.2
				sh2.append(ell(Vector3(0, hh * (0.5 + 0.48 * t2), 0), Vector3(rr2, 1.7, rr2), cn2[i % 3]))
			for i in 7:
				var ang2 := TAU * float(i) / 7.0
				sh2.append(ell(Vector3(cos(ang2) * 3.8, hh * (0.4 + 0.08 * float(i % 3)), sin(ang2) * 3.8), Vector3(2.6, 1.5, 2.6), cn2[i % 3]))
			part("main", "", Vector3.ZERO, sh2)
		"tree_d0":
			vs = 0.8 if lod else 0.4
			colors = {"bark": Color(0.36, 0.32, 0.3), "bark2": Color(0.28, 0.25, 0.24)}
			var sh3 := [cap(Vector3.ZERO, Vector3(0.3, 7.0, 0.2), 0.6, 0.25, "bark"), ell(Vector3(0, 0.3, 0), Vector3(1.0, 0.5, 1.0), "bark2")]
			for i in 6:
				var ang3 := TAU * float(i) / 6.0
				var y0 := 3.0 + float(i % 3) * 1.2
				sh3.append(cap(Vector3(0.2, y0, 0.1), Vector3(0.2 + cos(ang3) * 2.2, y0 + 1.6, 0.1 + sin(ang3) * 2.2), 0.22, 0.06, "bark2"))
			part("main", "", Vector3.ZERO, sh3)
		"cave_arch", "cave_tek":
			vs = 0.35
			var tek := base == "cave_tek"
			colors = {"rock": Color(0.36, 0.34, 0.36) if not tek else Color(0.2, 0.26, 0.32), "rock2": Color(0.28, 0.26, 0.3) if not tek else Color(0.14, 0.18, 0.24), "dark": Color(0.01, 0.01, 0.02), "glow": Color(0.25, 0.95, 1.0)}
			var sh4 := [box(Vector3(-4.6, 3.6, 0), Vector3(1.6, 3.6, 2.2), "rock"), box(Vector3(4.6, 3.6, 0), Vector3(1.6, 3.6, 2.2), "rock"), box(Vector3(0, 7.4, 0), Vector3(6.4, 1.5, 2.4), "rock2"),
				box(Vector3(0, 3.0, -0.5), Vector3(3.0, 3.0, 1.8), "dark"), ell(Vector3(-6.5, 1.2, 2.0), Vector3(2.2, 1.4, 1.8), "rock2"), ell(Vector3(6.2, 1.0, 2.2), Vector3(2.0, 1.2, 1.6), "rock")]
			if tek:
				for i in 5:
					sh4.append(box(Vector3(-4.6 + 0.0, 1.5 + float(i) * 1.3, 2.25), Vector3(0.15, 0.4, 0.05), "glow"))
					sh4.append(box(Vector3(4.6, 1.5 + float(i) * 1.3, 2.25), Vector3(0.15, 0.4, 0.05), "glow"))
				sh4.append(box(Vector3(0, 8.4, 2.45), Vector3(4.0, 0.15, 0.05), "glow"))
			part("main", "", Vector3.ZERO, sh4)
		"tool_luneta":
			vs = 0.02
			colors = {"brass": Color(0.8, 0.62, 0.25), "lens": Color(0.5, 0.85, 1.0), "dark": Color(0.25, 0.15, 0.1)}
			part("main", "", Vector3.ZERO, [cap(Vector3(0, -0.1, 0), Vector3(0, 0.34, 0), 0.04, 0.055, "brass"), cap(Vector3(0, 0.34, 0), Vector3(0, 0.46, 0), 0.058, 0.06, "dark"), ell(Vector3(0, 0.47, 0), mn(Vector3(0.05, 0.015, 0.05)), "lens")])
		"fp_arms":
			vs = 0.02
			shade_amp = 0.2
			colors = {"skin": Color(0.9, 0.7, 0.54), "skin2": Color(0.78, 0.56, 0.42), "vest": Color(0.3, 0.45, 0.3), "bracer": Color(0.45, 0.3, 0.17)}
			for sd in [1.0, -1.0]:
				var sn2 := "L" if sd > 0 else "R"
				part("arm" + sn2, "", Vector3(0.24 * sd, -0.2, 0.0), [cap(Vector3.ZERO, Vector3(0, -0.04, 0.3), 0.065, 0.055, "vest")])
				part("fore" + sn2, "arm" + sn2, Vector3(0, -0.04, 0.3), [cap(Vector3.ZERO, Vector3(0, 0.0, 0.26), 0.052, 0.044, "skin"), cap(Vector3(0, 0, 0.04), Vector3(0, 0, 0.16), 0.06, 0.056, "bracer"),
					ell(Vector3(0, 0.0, 0.31), Vector3(0.05, 0.034, 0.055), "skin")])
				for i in 4:
					var fx := (float(i) - 1.5) * 0.03
					var fl := 0.07 + (0.012 if i == 1 or i == 2 else 0.0)
					part("fing%s%d" % [sn2, i], "fore" + sn2, Vector3(fx, 0.0, 0.345), [cap(Vector3.ZERO, Vector3(0, 0, fl), 0.0135, 0.0125, "skin")])
					part("fing%s%db" % [sn2, i], "fing%s%d" % [sn2, i], Vector3(0, 0, fl), [cap(Vector3.ZERO, Vector3(0, 0, fl * 0.85), 0.0125, 0.009, "skin2")])
				part("thumb" + sn2, "fore" + sn2, Vector3(-0.045 * sd, -0.005, 0.3), [cap(Vector3.ZERO, Vector3(-0.012 * sd, 0, 0.05), 0.016, 0.013, "skin")])
				part("thumb%sb" % sn2, "thumb" + sn2, Vector3(-0.012 * sd, 0, 0.05), [cap(Vector3.ZERO, Vector3(-0.004 * sd, 0, 0.042), 0.013, 0.01, "skin2")])
		"tree_c0", "tree_c1":
			var v := int(base.substr(6))
			colors = {"bark": Color(0.36, 0.24, 0.14), "l1": Color(0.1, 0.32, 0.18), "l2": Color(0.14, 0.4, 0.22), "l3": Color(0.08, 0.26, 0.15), "snow": Color(0.9, 0.95, 0.98)}
			var h: float = [13.0, 10.0][v]
			var sh := [cap(Vector3.ZERO, Vector3(0, h * 0.8, 0), 0.7, 0.2, "bark")]
			var n := 6
			for i in n:
				var t := float(i) / float(n)
				var r := (1.0 - t) * 3.4 + 0.8
				var cn := ["l1", "l2", "l3"]
				sh.append(ell(Vector3(0, h * (0.22 + t * 0.62), 0), Vector3(r, 0.85, r), cn[i % 3] if v == 0 else "snow" if i % 2 == 1 else cn[i % 3]))
			sh.append(ell(Vector3(0, h * 0.95, 0), Vector3(0.6, 1.2, 0.6), "l2"))
			part("main", "", Vector3.ZERO, sh)
		"palm0", "palm1":
			var v := int(base.substr(4))
			colors = {"bark": Color(0.55, 0.42, 0.26), "bark2": Color(0.45, 0.33, 0.2), "l1": Color(0.25, 0.55, 0.2), "l2": Color(0.34, 0.65, 0.24), "nut": Color(0.35, 0.22, 0.12)}
			var h: float = [8.5, 6.5][v]
			var sh := []
			var bend := Vector3(1.8, 0, 0.8) if v == 0 else Vector3(-1.4, 0, 1.2)
			var prev := Vector3.ZERO
			for i in 6:
				var t := float(i + 1) / 6.0
				var p := Vector3(bend.x * t * t, h * t, bend.z * t * t)
				sh.append(cap(prev, p, 0.55 - t * 0.2, 0.55 - (t + 0.17) * 0.2, "bark" if i % 2 == 0 else "bark2"))
				prev = p
			for i in 8:
				var a := TAU * float(i) / 8.0 + 0.3
				var tip := prev + Vector3(cos(a) * 3.8, -1.3 - (i % 2) * 0.8, sin(a) * 3.8)
				sh.append(cap(prev + Vector3(0, 0.3, 0), prev + Vector3(cos(a) * 1.9, 0.9, sin(a) * 1.9), 0.3, 0.26, "l1"))
				sh.append(cap(prev + Vector3(cos(a) * 1.9, 0.9, sin(a) * 1.9), tip, 0.26, 0.08, "l2" if i % 2 == 0 else "l1", Vector3(1.8, 0.4, 1.8)))
			sh.append(ell(prev + Vector3(0.3, -0.3, 0.2), Vector3(0.35, 0.35, 0.35), "nut"))
			sh.append(ell(prev + Vector3(-0.3, -0.3, -0.1), Vector3(0.35, 0.35, 0.35), "nut"))
			part("main", "", Vector3.ZERO, sh)
		"fern0", "fern1":
			var v := int(base.substr(4))
			vs = 0.25
			colors = {"bark": Color(0.35, 0.26, 0.16), "l1": Color(0.18, 0.5, 0.2), "l2": Color(0.3, 0.62, 0.22), "l3": Color(0.12, 0.4, 0.18)}
			var sh := [cap(Vector3.ZERO, Vector3(0, 1.1 + v * 0.8, 0), 0.4, 0.3, "bark")]
			var top := Vector3(0, 1.1 + v * 0.8, 0)
			var n := 9 if v == 0 else 7
			for i in n:
				var a := TAU * float(i) / float(n)
				var out := Vector3(cos(a), 0, sin(a))
				sh.append(cap(top, top + out * 1.6 + Vector3(0, 0.9, 0), 0.14, 0.1, "l1"))
				sh.append(cap(top + out * 1.6 + Vector3(0, 0.9, 0), top + out * 3.0 + Vector3(0, -0.4, 0), 0.1, 0.05, "l2" if i % 2 == 0 else "l3", Vector3(2.4, 0.5, 2.4)))
			part("main", "", Vector3.ZERO, sh)
		"rock0", "rock1", "rock2":
			var v := int(base.substr(4))
			colors = {"r1": Color(0.5, 0.5, 0.52), "r2": Color(0.42, 0.42, 0.45), "r3": Color(0.58, 0.56, 0.54), "moss": Color(0.3, 0.46, 0.2)}
			vs = 0.35 if not lod else 0.7
			var sh := []
			var cn := ["r1", "r2", "r3"]
			var n: int = [4, 5, 3][v]
			for i in n:
				var c := Vector3(rng.randf_range(-1.2, 1.2), 0.0, rng.randf_range(-1.2, 1.2)) * (0.5 + v * 0.2)
				sh.append(ell(c + Vector3(0, 0.5, 0), Vector3(rng.randf_range(0.9, 1.7), rng.randf_range(0.7, 1.3), rng.randf_range(0.9, 1.7)) * (1.0 + v * 0.15), cn[rng.randi() % 3]))
			sh.append(ell(Vector3(0, 1.1, 0), Vector3(0.9, 0.35, 0.9), "moss"))
			sh.append({"k": "box", "c0": Vector3(0, -0.6, 0), "h": Vector3(4, 0.6, 4), "c": ""})
			part("main", "", Vector3.ZERO, sh)
		"bush0", "bush1", "bush2", "bush3":
			var v := int(base.substr(4))
			vs = 0.22 if not lod else 0.45
			colors = {"l1": Color(0.22, 0.58, 0.2), "l2": Color(0.32, 0.7, 0.24), "l3": Color(0.16, 0.46, 0.18), "berry": Color(0.9, 0.2, 0.2), "berry2": Color(1.0, 0.62, 0.12), "berry3": Color(1.0, 0.45, 0.72), "berry4": Color(0.35, 0.55, 1.0)}
			var sh := [ell(Vector3(0, 0.6, 0), Vector3(1.1, 0.7, 1.1), "l1"), ell(Vector3(0.5, 0.5, 0.3), Vector3(0.8, 0.6, 0.8), "l2"), ell(Vector3(-0.5, 0.5, -0.2), Vector3(0.8, 0.55, 0.8), "l3")]
			for i in 9:
				var a := rng.randf() * TAU
				var y := rng.randf_range(0.5, 1.1)
				sh.append(ell(Vector3(cos(a) * 1.05, y, sin(a) * 1.05), mn(Vector3(0.13, 0.13, 0.13)), ["berry", "berry2", "berry3", "berry4"][v]))
			part("main", "", Vector3.ZERO, sh)
		"cloud0", "cloud1":
			var v := int(base.substr(5))
			vs = 2.0
			colors = {"w": Color(0.98, 0.98, 1.0), "g": Color(0.85, 0.88, 0.94)}
			var sh := []
			var n: int = [6, 8][v]
			for i in n:
				sh.append(ell(Vector3(rng.randf_range(-9, 9), rng.randf_range(-1, 1), rng.randf_range(-5, 5)), Vector3(rng.randf_range(4, 7), rng.randf_range(2, 3), rng.randf_range(3, 5)), "w" if i % 3 != 0 else "g"))
			part("main", "", Vector3.ZERO, sh)
		"player":
			_player()
		"tool_axe", "tool_pick", "tool_club", "tool_spear":
			_tool(base)
		"tool_bow":
			_bow()
		"tool_torch":
			_torch()
		"s_fence":
			_fence()
		"campfire":
			vs = 0.06
			colors = {"stone": Color(0.5, 0.5, 0.52), "stone2": Color(0.4, 0.4, 0.43), "log": Color(0.42, 0.28, 0.15), "ember": Color(1.0, 0.45, 0.1), "ash": Color(0.2, 0.18, 0.17)}
			var sh := [ell(Vector3(0, 0.02, 0), Vector3(0.5, 0.04, 0.5), "ash")]
			for i in 8:
				var a := TAU * float(i) / 8.0
				sh.append(ell(Vector3(cos(a) * 0.5, 0.1, sin(a) * 0.5), Vector3(0.17, 0.13, 0.17), "stone" if i % 2 == 0 else "stone2"))
			for i in 3:
				var a := TAU * float(i) / 3.0 + 0.4
				sh.append(cap(Vector3(cos(a) * 0.4, 0.12, sin(a) * 0.4), Vector3(-cos(a) * 0.1, 0.26, -sin(a) * 0.1), 0.07, 0.06, "log"))
			sh.append(ell(Vector3(0, 0.1, 0), Vector3(0.2, 0.08, 0.2), "ember"))
			part("main", "", Vector3.ZERO, sh)
		"workbench":
			vs = 0.06
			colors = {"wood": Color(0.6, 0.42, 0.24), "wood2": Color(0.48, 0.33, 0.18), "stone": Color(0.55, 0.55, 0.58), "fiber": Color(0.7, 0.75, 0.35)}
			shade_mode = "planks"
			var sh := [box(Vector3(0, 0.88, 0), Vector3(0.9, 0.06, 0.45), "wood"), box(Vector3(0.78, 0.43, 0.33), Vector3(0.07, 0.43, 0.07), "wood2"), box(Vector3(-0.78, 0.43, 0.33), Vector3(0.07, 0.43, 0.07), "wood2"),
				box(Vector3(0.78, 0.43, -0.33), Vector3(0.07, 0.43, 0.07), "wood2"), box(Vector3(-0.78, 0.43, -0.33), Vector3(0.07, 0.43, 0.07), "wood2"), box(Vector3(0, 0.3, 0), Vector3(0.8, 0.04, 0.35), "wood2"),
				ell(Vector3(-0.4, 0.99, 0.0), Vector3(0.12, 0.08, 0.1), "stone"), cap(Vector3(0.2, 0.96, 0.1), Vector3(0.55, 0.96, -0.1), 0.04, 0.04, "fiber")]
			part("main", "", Vector3.ZERO, sh)
		"s_foundation", "s_wall", "s_door", "s_roof":
			vs = 0.1
			shade_mode = "planks"
			colors = {"wood": Color(0.62, 0.45, 0.28), "wood2": Color(0.5, 0.36, 0.22), "thatch": Color(0.78, 0.65, 0.34), "iron": Color(0.3, 0.3, 0.32)}
			match base:
				"s_foundation": part("main", "", Vector3.ZERO, [box(Vector3(0, 0.15, 0), Vector3(1.25, 0.15, 1.25), "wood"), box(Vector3(0, -0.2, 0), Vector3(1.2, 0.2, 1.2), "wood2")])
				"s_wall": part("main", "", Vector3.ZERO, [box(Vector3(0, 1.3, 0), Vector3(1.25, 1.3, 0.1), "wood"), box(Vector3(0, 2.5, 0), Vector3(1.25, 0.1, 0.14), "wood2")])
				"s_door":
					part("main", "", Vector3.ZERO, [box(Vector3(-0.95, 1.3, 0), Vector3(0.3, 1.3, 0.1), "wood"), box(Vector3(0.95, 1.3, 0), Vector3(0.3, 1.3, 0.1), "wood"), box(Vector3(0, 2.3, 0), Vector3(1.25, 0.3, 0.1), "wood"), box(Vector3(0, 2.62, 0), Vector3(1.25, 0.04, 0.12), "wood2")])
					part("leaf", "main", Vector3(-0.62, 0, 0), [box(Vector3(0.62, 1.0, 0), Vector3(0.62, 1.0, 0.05), "wood2"), box(Vector3(1.05, 1.0, 0.08), Vector3(0.05, 0.05, 0.04), "iron")])
				"s_roof": part("main", "", Vector3.ZERO, [box(Vector3(0, 0.1, 0), Vector3(1.35, 0.1, 1.35), "thatch"), box(Vector3(0, 0.25, 0), Vector3(1.0, 0.06, 1.0), "thatch")])
		"stump":
			vs = 0.3
			colors = {"bark": Color(0.4, 0.27, 0.15), "ring": Color(0.72, 0.56, 0.34)}
			part("main", "", Vector3.ZERO, [cap(Vector3.ZERO, Vector3(0, 1.1, 0), 0.8, 0.62, "bark"), ell(Vector3(0, 1.1, 0), Vector3(0.6, 0.12, 0.6), "ring")])
		"chest":
			vs = 0.06
			shade_mode = "planks"
			colors = {"wood": Color(0.58, 0.4, 0.22), "wood2": Color(0.45, 0.3, 0.16), "metal": Color(0.62, 0.62, 0.66)}
			part("main", "", Vector3.ZERO, [box(Vector3(0, 0.27, 0), Vector3(0.45, 0.27, 0.3), "wood"), box(Vector3(0, 0.6, 0), Vector3(0.45, 0.07, 0.3), "wood2"), ell(Vector3(0, 0.58, 0), Vector3(0.45, 0.14, 0.3), "wood"),
				box(Vector3(0.28, 0.35, 0.0), Vector3(0.04, 0.35, 0.31), "metal"), box(Vector3(-0.28, 0.35, 0.0), Vector3(0.04, 0.35, 0.31), "metal"), box(Vector3(0, 0.42, 0.31), Vector3(0.05, 0.07, 0.02), "metal")])
		"crate":
			vs = 0.08
			colors = {"steel": Color(0.32, 0.42, 0.58), "steel2": Color(0.24, 0.32, 0.46), "yellow": Color(0.95, 0.78, 0.15), "light": Color(0.5, 0.9, 1.0)}
			part("main", "", Vector3.ZERO, [box(Vector3(0, 0.5, 0), Vector3(0.6, 0.5, 0.6), "steel"), box(Vector3(0, 1.03, 0), Vector3(0.4, 0.06, 0.4), "steel2"), box(Vector3(0, 1.12, 0), Vector3(0.06, 0.08, 0.06), "light"),
				box(Vector3(0.0, 0.5, 0.0), Vector3(0.62, 0.08, 0.62), "yellow"), box(Vector3(0.0, 0.92, 0.0), Vector3(0.62, 0.05, 0.62), "yellow"), box(Vector3(0.0, 0.08, 0.0), Vector3(0.62, 0.05, 0.62), "yellow")])
		"bag":
			vs = 0.05
			colors = {"leather": Color(0.5, 0.33, 0.2), "leather2": Color(0.38, 0.24, 0.14), "rope": Color(0.8, 0.7, 0.4)}
			part("main", "", Vector3.ZERO, [ell(Vector3(0, 0.22, 0), Vector3(0.28, 0.22, 0.24), "leather"), cap(Vector3(0, 0.38, 0), Vector3(0, 0.55, 0), 0.1, 0.05, "leather2"), ell(Vector3(0, 0.4, 0), Vector3(0.12, 0.04, 0.12), "rope")])
		"bed":
			vs = 0.06
			colors = {"cloth": Color(0.82, 0.78, 0.62), "cloth2": Color(0.7, 0.35, 0.28), "wood": Color(0.5, 0.34, 0.18)}
			part("main", "", Vector3.ZERO, [box(Vector3(0, 0.16, 0), Vector3(0.5, 0.06, 0.95), "wood"), box(Vector3(0, 0.26, 0), Vector3(0.46, 0.08, 0.9), "cloth"), box(Vector3(0, 0.36, -0.7), Vector3(0.38, 0.07, 0.2), "cloth2"), box(Vector3(0, 0.25, 0.3), Vector3(0.47, 0.09, 0.45), "cloth2")])
		"obelisk", "obelisk_vermelho", "obelisk_verde", "obelisk_azul":
			vs = 0.3
			var gc := Color(0.3, 0.95, 1.0)
			if base == "obelisk_vermelho":
				gc = Color(1.0, 0.18, 0.12)
			elif base == "obelisk_verde":
				gc = Color(0.2, 1.0, 0.3)
			elif base == "obelisk_azul":
				gc = Color(0.2, 0.45, 1.0)
			colors = {"stone": Color(0.16, 0.18, 0.22), "stone2": Color(0.22, 0.25, 0.3), "glow": gc}
			var sh := [box(Vector3(0, 5, 0), Vector3(3.2, 5, 3.2), "stone"), box(Vector3(0, 15, 0), Vector3(2.4, 5, 2.4), "stone2"), box(Vector3(0, 23, 0), Vector3(1.6, 3.2, 1.6), "stone"), cap(Vector3(0, 25, 0), Vector3(0, 30, 0), 1.6, 0.1, "stone2")]
			for sx in [-1.0, 1.0]:
				sh.append(box(Vector3(2.4 * sx, 15, 2.45), Vector3(0.15, 4.5, 0.05), "glow"))
				sh.append(box(Vector3(2.4 * sx, 15, -2.45), Vector3(0.15, 4.5, 0.05), "glow"))
				sh.append(box(Vector3(3.25 * sx, 5, 0), Vector3(0.05, 4.5, 0.2), "glow"))
			sh.append(box(Vector3(0, 23, 1.65), Vector3(0.8, 0.12, 0.04), "glow"))
			part("main", "", Vector3.ZERO, sh)
		"saddle":
			vs = 0.07
			colors = {"leather": Color(0.55, 0.32, 0.18), "leather2": Color(0.4, 0.22, 0.12), "metal": Color(0.7, 0.7, 0.72)}
			part("main", "", Vector3.ZERO, [box(Vector3(0, 0.1, 0), Vector3(0.45, 0.1, 0.6), "leather"), ell(Vector3(0, 0.25, -0.35), Vector3(0.4, 0.2, 0.12), "leather2"), ell(Vector3(0, 0.22, 0.38), Vector3(0.3, 0.15, 0.1), "leather2"),
				box(Vector3(0.5, -0.15, 0), Vector3(0.05, 0.25, 0.1), "leather2"), box(Vector3(-0.5, -0.15, 0), Vector3(0.05, 0.25, 0.1), "leather2"), ell(Vector3(0.55, -0.4, 0), mn(Vector3(0.09, 0.05, 0.08)), "metal"), ell(Vector3(-0.55, -0.4, 0), mn(Vector3(0.09, 0.05, 0.08)), "metal")])

func _torch() -> void:
	vs = 0.03
	colors = {"bark": Color(0.45, 0.3, 0.16), "wrap": Color(0.8, 0.7, 0.45), "flame": Color(1.0, 0.55, 0.1), "flame2": Color(1.0, 0.9, 0.35)}
	var sh := [cap(Vector3(0, -0.05, 0), Vector3(0, 0.5, 0), 0.04, 0.04, "bark"), cap(Vector3(0, 0.38, 0), Vector3(0, 0.52, 0), 0.07, 0.065, "wrap"),
		ell(Vector3(0, 0.66, 0), Vector3(0.1, 0.17, 0.1), "flame"), ell(Vector3(0, 0.64, 0), Vector3(0.055, 0.11, 0.055), "flame2")]
	part("main", "", Vector3.ZERO, sh)

func _bow() -> void:
	vs = 0.03
	colors = {"wood": Color(0.52, 0.36, 0.2), "wood2": Color(0.4, 0.27, 0.14), "string": Color(0.9, 0.88, 0.78)}
	var sh := []
	var pts := [Vector3(0, -0.62, 0), Vector3(0.1, -0.4, 0), Vector3(0.15, -0.14, 0), Vector3(0.16, 0.0, 0), Vector3(0.15, 0.14, 0), Vector3(0.1, 0.4, 0), Vector3(0, 0.62, 0)]
	for i in pts.size() - 1:
		sh.append(cap(pts[i], pts[i + 1], 0.032, 0.032, "wood"))
	sh.append(cap(Vector3(0, -0.62, 0), Vector3(0, 0.62, 0), 0.008, 0.008, "string"))
	sh.append(box(Vector3(0.16, 0.0, 0), Vector3(0.04, 0.07, 0.04), "wood2"))
	part("main", "", Vector3.ZERO, sh)

func _fence() -> void:
	vs = 0.08
	shade_mode = "planks"
	colors = {"wood": Color(0.58, 0.41, 0.24), "wood2": Color(0.44, 0.3, 0.17)}
	var sh := [cap(Vector3(0, 0.55, 0), Vector3(0, 0.62, 0), 0.0, 0.0, "wood2")]
	for i in 6:
		var x := -1.0 + 0.4 * float(i)
		sh.append(cap(Vector3(x, 0.0, 0), Vector3(x, 1.25 + 0.06 * float(i % 2), 0), 0.08, 0.05, "wood"))
	sh.append(box(Vector3(0, 0.35, 0.06), Vector3(1.2, 0.05, 0.03), "wood2"))
	sh.append(box(Vector3(0, 0.85, 0.06), Vector3(1.2, 0.05, 0.03), "wood2"))
	part("main", "", Vector3.ZERO, sh)

func _icon(base: String) -> void:
	vs = 0.018
	shade_amp = 0.35
	var id := base.trim_prefix("i_")
	colors = {"bark": Color(0.5, 0.33, 0.17), "ring": Color(0.86, 0.7, 0.45), "stone": Color(0.62, 0.62, 0.66), "stone2": Color(0.45, 0.45, 0.5), "fib": Color(0.6, 0.8, 0.28), "fib2": Color(0.42, 0.62, 0.2),
		"flint": Color(0.26, 0.3, 0.42), "flint2": Color(0.5, 0.55, 0.7), "hide": Color(0.66, 0.44, 0.28), "hide2": Color(0.5, 0.32, 0.2), "fruit": Color(0.98, 0.58, 0.14), "leaf": Color(0.3, 0.65, 0.2),
		"roast": Color(0.72, 0.36, 0.1), "meat": Color(0.82, 0.22, 0.26), "meat2": Color(0.62, 0.12, 0.16), "bone": Color(0.95, 0.93, 0.85), "cooked": Color(0.55, 0.3, 0.16), "cooked2": Color(0.4, 0.2, 0.1),
		"berry": Color(0.48, 0.2, 0.7), "berry2": Color(0.32, 0.12, 0.5), "feather": Color(0.95, 0.95, 0.95), "shaft": Color(0.6, 0.45, 0.25), "tipn": Color(0.55, 0.2, 0.75),
		"m1": Color(0.6, 0.74, 0.3), "m2": Color(0.42, 0.55, 0.2), "m3": Color(0.3, 0.2, 0.12)}
	var sh := []
	match id:
		"corda":
			for k in 8:
				var a0 := TAU * float(k) / 8.0
				var a1 := TAU * float(k + 1) / 8.0
				sh.append(cap(Vector3(cos(a0) * 0.26, 0.0, sin(a0) * 0.26), Vector3(cos(a1) * 0.26, 0.0, sin(a1) * 0.26), 0.06, 0.06, "ring"))
				sh.append(cap(Vector3(cos(a0) * 0.2, 0.1, sin(a0) * 0.2), Vector3(cos(a1) * 0.2, 0.1, sin(a1) * 0.2), 0.05, 0.05, "hide"))
		"cantil_agua":
			sh = [ell(Vector3(0, -0.04, 0), Vector3(0.2, 0.27, 0.13), "berry2"), ell(Vector3(0, -0.04, 0.02), Vector3(0.15, 0.2, 0.13), "shaft"), cap(Vector3(0, 0.2, 0), Vector3(0, 0.34, 0), 0.06, 0.05, "bark"), cap(Vector3(0, 0.34, 0), Vector3(0, 0.4, 0), 0.07, 0.07, "hide2")]
		"narcotico":
			sh = [cap(Vector3(0, -0.26, 0), Vector3(0, 0.12, 0), 0.13, 0.11, "berry"), cap(Vector3(0, 0.12, 0), Vector3(0, 0.3, 0), 0.06, 0.06, "stone"), ell(Vector3(0, 0.34, 0), Vector3(0.08, 0.06, 0.08), "bark"), ell(Vector3(0, -0.1, 0.06), Vector3(0.07, 0.1, 0.05), "berry2")]
		"carne_seca":
			sh = [box(Vector3(0, 0, 0), Vector3(0.3, 0.05, 0.12), "cooked2"), box(Vector3(0.02, 0.05, 0), Vector3(0.26, 0.03, 0.1), "cooked"), cap(Vector3(-0.3, 0.0, 0.0), Vector3(-0.38, 0.1, 0.0), 0.04, 0.04, "bone")]
		"bandagem":
			sh = [cap(Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), 0.17, 0.17, "feather"), cap(Vector3(-0.16, 0, 0), Vector3(-0.14, 0, 0), 0.08, 0.08, "hide2"), ell(Vector3(0.06, 0.0, 0.17), Vector3(0.1, 0.08, 0.02), "meat")]
		"mapa":
			sh = [box(Vector3(0, 0, 0), Vector3(0.34, 0.025, 0.26), "ring"), box(Vector3(0, 0.03, 0), Vector3(0.3, 0.012, 0.22), "hide"), cap(Vector3(-0.36, 0, -0.26), Vector3(-0.36, 0, 0.26), 0.04, 0.04, "bark"), cap(Vector3(0.36, 0, -0.26), Vector3(0.36, 0, 0.26), 0.04, 0.04, "bark"),
				cap(Vector3(-0.2, 0.05, 0.1), Vector3(0.2, 0.05, -0.1), 0.018, 0.018, "meat2"), cap(Vector3(-0.2, 0.05, -0.1), Vector3(0.2, 0.05, 0.1), 0.018, 0.018, "meat2"), ell(Vector3(-0.15, 0.05, -0.12), Vector3(0.05, 0.02, 0.04), "leaf")]
		"madeira":
			sh = [cap(Vector3(-0.3, -0.08, 0.12), Vector3(0.3, -0.08, 0.12), 0.11, 0.11, "bark"), cap(Vector3(-0.3, -0.08, -0.12), Vector3(0.3, -0.08, -0.12), 0.11, 0.11, "bark"), cap(Vector3(-0.3, 0.14, 0), Vector3(0.3, 0.14, 0), 0.11, 0.11, "bark"),
				ell(Vector3(0.31, 0.14, 0), Vector3(0.02, 0.09, 0.09), "ring"), ell(Vector3(0.31, -0.08, 0.12), Vector3(0.02, 0.09, 0.09), "ring"), ell(Vector3(0.31, -0.08, -0.12), Vector3(0.02, 0.09, 0.09), "ring")]
		"pedra":
			sh = [ell(Vector3(0, 0.0, 0), Vector3(0.26, 0.18, 0.22), "stone"), ell(Vector3(0.2, -0.08, 0.12), Vector3(0.15, 0.1, 0.13), "stone2"), ell(Vector3(-0.17, -0.06, -0.1), Vector3(0.13, 0.1, 0.12), "stone2")]
		"fibra":
			for i in 7:
				var x := -0.15 + 0.05 * float(i)
				sh.append(cap(Vector3(x * 0.4, -0.32, 0), Vector3(x * 2.0, 0.3, 0.02 * float(i % 3)), 0.035, 0.02, "fib" if i % 2 == 0 else "fib2"))
			sh.append(cap(Vector3(-0.15, -0.05, 0), Vector3(0.15, -0.05, 0), 0.06, 0.06, "bark"))
		"silex":
			sh = [cap(Vector3(-0.06, -0.26, 0), Vector3(0.05, 0.26, 0), 0.15, 0.02, "flint"), cap(Vector3(0.1, -0.2, 0.04), Vector3(0.08, 0.1, 0.04), 0.07, 0.02, "flint2")]
		"couro":
			sh = [box(Vector3(0, 0, 0), Vector3(0.3, 0.035, 0.22), "hide"), ell(Vector3(-0.27, 0, -0.18), Vector3(0.09, 0.04, 0.07), "hide"), ell(Vector3(0.27, 0, 0.18), Vector3(0.09, 0.04, 0.07), "hide"), ell(Vector3(0.0, 0.04, 0.0), Vector3(0.14, 0.02, 0.1), "hide2")]
		"fruta", "fruta_assada":
			sh = [ell(Vector3(0, 0, 0), Vector3(0.22, 0.21, 0.22), "fruit" if id == "fruta" else "roast"), cap(Vector3(0, 0.2, 0), Vector3(0.04, 0.3, 0), 0.025, 0.02, "bark"), ell(Vector3(0.1, 0.27, 0), Vector3(0.1, 0.03, 0.05), "leaf")]
			if id == "fruta_assada":
				sh.append(cap(Vector3(-0.15, 0.1, 0.19), Vector3(0.15, -0.1, 0.19), 0.02, 0.02, "cooked2"))
		"carne_crua", "carne_assada":
			var a := "meat" if id == "carne_crua" else "cooked"
			var b := "meat2" if id == "carne_crua" else "cooked2"
			sh = [ell(Vector3(0, 0, 0), Vector3(0.26, 0.17, 0.18), a), ell(Vector3(0.08, 0.05, 0.1), Vector3(0.14, 0.09, 0.08), b), cap(Vector3(-0.2, 0.0, 0), Vector3(-0.42, 0.1, 0), 0.04, 0.04, "bone"), ell(Vector3(-0.44, 0.12, 0.03), Vector3(0.06, 0.06, 0.06), "bone")]
		"narcobaga":
			sh = [ell(Vector3(-0.1, -0.06, 0), Vector3(0.11, 0.11, 0.11), "berry"), ell(Vector3(0.11, -0.04, 0.04), Vector3(0.1, 0.1, 0.1), "berry2"), ell(Vector3(0.0, 0.12, -0.02), Vector3(0.1, 0.1, 0.1), "berry"), ell(Vector3(0.0, 0.26, 0), Vector3(0.1, 0.03, 0.05), "leaf")]
		"flecha", "flecha_narc":
			sh = [cap(Vector3(-0.32, -0.3, 0), Vector3(0.3, 0.28, 0), 0.025, 0.025, "shaft"), cap(Vector3(0.26, 0.24, 0), Vector3(0.4, 0.38, 0), 0.06, 0.005, "stone" if id == "flecha" else "tipn"),
				ell(Vector3(-0.3, -0.28, 0), Vector3(0.05, 0.1, 0.012), "feather"), ell(Vector3(-0.22, -0.2, 0), Vector3(0.05, 0.1, 0.012), "feather")]
			if id == "flecha_narc":
				sh.append(ell(Vector3(0.2, 0.18, 0), Vector3(0.05, 0.05, 0.05), "berry2"))
		_:
			var tier := "m1" if id.ends_with("_fibra") else "m3"
			var tier2 := "m2" if id.ends_with("_fibra") else "hide"
			if id.begins_with("cap"):
				sh = [ell(Vector3(0, 0.04, 0), Vector3(0.26, 0.22, 0.24), tier), box(Vector3(0, -0.12, 0.2), Vector3(0.24, 0.03, 0.08), tier2), ell(Vector3(0, -0.05, 0.0), Vector3(0.2, 0.1, 0.18), "m3")]
			elif id.begins_with("peito"):
				sh = [box(Vector3(0, 0, 0), Vector3(0.22, 0.28, 0.1), tier), ell(Vector3(-0.27, 0.2, 0), Vector3(0.12, 0.1, 0.1), tier2), ell(Vector3(0.27, 0.2, 0), Vector3(0.12, 0.1, 0.1), tier2), ell(Vector3(0, 0.27, 0.02), Vector3(0.1, 0.05, 0.08), "m3"), box(Vector3(0, -0.2, 0.0), Vector3(0.23, 0.03, 0.11), tier2)]
			elif id.begins_with("calca"):
				sh = [box(Vector3(0, 0.22, 0), Vector3(0.24, 0.07, 0.1), tier2), cap(Vector3(-0.13, 0.2, 0), Vector3(-0.15, -0.3, 0), 0.1, 0.085, tier), cap(Vector3(0.13, 0.2, 0), Vector3(0.15, -0.3, 0), 0.1, 0.085, tier)]
			else:
				sh = [cap(Vector3(-0.15, 0.15, 0), Vector3(-0.15, -0.12, 0), 0.075, 0.08, tier), box(Vector3(-0.15, -0.2, 0.06), Vector3(0.09, 0.07, 0.15), tier2), cap(Vector3(0.15, 0.15, 0), Vector3(0.15, -0.12, 0), 0.075, 0.08, tier), box(Vector3(0.15, -0.2, 0.06), Vector3(0.09, 0.07, 0.15), tier2)]
	part("main", "", Vector3.ZERO, sh)

func _tool(kind: String) -> void:
	vs = 0.03
	colors = {"wood": Color(0.5, 0.34, 0.18), "stone": Color(0.58, 0.58, 0.62), "fiber": Color(0.7, 0.75, 0.35), "wood2": Color(0.38, 0.25, 0.13)}
	var sh := [cap(Vector3(0, -0.12, 0), Vector3(0, 0.5, 0), 0.03, 0.03, "wood")]
	match kind:
		"tool_axe": sh += [box(Vector3(0.07, 0.46, 0), Vector3(0.1, 0.07, 0.025), "stone"), box(Vector3(0, 0.43, 0), Vector3(0.04, 0.05, 0.04), "fiber")]
		"tool_pick": sh += [cap(Vector3(-0.17, 0.47, 0), Vector3(0.17, 0.47, 0), 0.035, 0.035, "stone"), box(Vector3(0, 0.45, 0), Vector3(0.04, 0.05, 0.04), "fiber")]
		"tool_club": sh = [cap(Vector3(0, -0.1, 0), Vector3(0, 0.55, 0), 0.03, 0.07, "wood"), ell(Vector3(0, 0.6, 0), Vector3(0.09, 0.11, 0.09), "wood2")]
		"tool_spear": sh = [cap(Vector3(0, -0.4, 0), Vector3(0, 0.95, 0), 0.025, 0.025, "wood"), cap(Vector3(0, 0.95, 0), Vector3(0, 1.12, 0), 0.05, 0.005, "stone")]
	part("main", "", Vector3.ZERO, sh)

func _player() -> void:
	vs = 0.04
	shade_amp = 0.2
	colors = {"skin": Color(0.93, 0.72, 0.56), "skin2": Color(0.8, 0.58, 0.44), "hair": Color(0.2, 0.12, 0.07), "vest": Color(0.6, 0.36, 0.2), "vest2": Color(0.44, 0.25, 0.13), "cloth": Color(0.7, 0.54, 0.3),
		"boot": Color(0.34, 0.22, 0.13), "bracer": Color(0.48, 0.3, 0.17), "eye": Color(0.98, 0.98, 0.98), "pupil": Color(0.1, 0.1, 0.2), "mouth": Color(0.72, 0.36, 0.34), "brow": Color(0.16, 0.1, 0.06)}
	part("hips", "", Vector3(0, 0.92, 0), [ell(Vector3(0, 0, 0), Vector3(0.175, 0.12, 0.11), "cloth"), ell(Vector3(0, -0.07, 0), Vector3(0.18, 0.1, 0.115), "cloth"),
		ell(Vector3(0, 0.05, 0), Vector3(0.188, 0.03, 0.12), "vest2"), box(Vector3(0, -0.2, 0.108), Vector3(0.07, 0.13, 0.012), "vest2")])
	part("torso", "hips", Vector3(0, 0.1, 0), [ell(Vector3(0, 0.12, 0), Vector3(0.155, 0.17, 0.1), "vest"), ell(Vector3(0, 0.24, 0), Vector3(0.19, 0.14, 0.115), "vest"), ell(Vector3(0, 0.33, 0), Vector3(0.2, 0.05, 0.1), "vest"),
		ell(Vector3(0, 0.3, 0.1), Vector3(0.055, 0.1, 0.03), "skin2"), box(Vector3(0, 0.15, 0.1), Vector3(0.012, 0.13, 0.01), "vest2"),
		ell(Vector3(0.21, 0.34, 0), Vector3(0.07, 0.065, 0.07), "skin"), ell(Vector3(-0.21, 0.34, 0), Vector3(0.07, 0.065, 0.07), "skin")])
	var hd := [cap(Vector3(0, -0.02, 0), Vector3(0, 0.06, 0), 0.05, 0.045, "skin"), ell(Vector3(0, 0.17, 0.005), Vector3(0.092, 0.112, 0.1), "skin"), ell(Vector3(0, 0.085, 0.03), Vector3(0.065, 0.045, 0.07), "skin"),
		box(Vector3(0, 0.15, 0.104), Vector3(0.016, 0.02, 0.02), "skin2"), box(Vector3(0, 0.1, 0.098), Vector3(0.03, 0.008, 0.008), "mouth"),
		ell(Vector3(0, 0.215, -0.015), Vector3(0.1, 0.09, 0.108), "hair"), ell(Vector3(0, 0.13, -0.07), Vector3(0.09, 0.1, 0.05), "hair"), cap(Vector3(0, 0.14, -0.1), Vector3(0, 0.0, -0.14), 0.04, 0.025, "hair"),
		box(Vector3(0, 0.262, 0.06), Vector3(0.085, 0.02, 0.045), "hair")]
	for sx in [-1.0, 1.0]:
		hd.append(box(Vector3(0.04 * sx, 0.185, 0.094), mn(Vector3(0.02, 0.014, 0.01)), "eye"))
		hd.append(box(Vector3(0.04 * sx, 0.185, 0.102), mn(Vector3(0.01, 0.012, 0.01)), "pupil"))
		hd.append(box(Vector3(0.04 * sx, 0.21, 0.098), Vector3(0.03, 0.008, 0.008), "brow"))
		hd.append(ell(Vector3(0.095 * sx, 0.16, 0), Vector3(0.015, 0.03, 0.025), "skin"))
	part("head", "torso", Vector3(0, 0.42, 0), hd)
	for side in [1.0, -1.0]:
		var sn := "L" if side > 0 else "R"
		part("arm" + sn, "torso", Vector3(0.225 * side, 0.34, 0), [cap(Vector3.ZERO, Vector3(0, -0.27, 0), 0.05, 0.045, "skin"), ell(Vector3.ZERO, Vector3(0.062, 0.06, 0.06), "skin")])
		part("fore" + sn, "arm" + sn, Vector3(0, -0.27, 0), [cap(Vector3.ZERO, Vector3(0, -0.25, 0), 0.043, 0.036, "skin"), cap(Vector3(0, -0.06, 0), Vector3(0, -0.19, 0), 0.052, 0.049, "bracer"), ell(Vector3(0, -0.28, 0.01), Vector3(0.04, 0.055, 0.032), "skin")])
		part("leg" + sn, "hips", Vector3(0.085 * side, -0.06, 0), [cap(Vector3.ZERO, Vector3(0, -0.2, 0), 0.085, 0.076, "cloth"), cap(Vector3(0, -0.18, 0), Vector3(0, -0.42, 0.01), 0.07, 0.058, "skin")])
		part("shin" + sn, "leg" + sn, Vector3(0, -0.42, 0.01), [cap(Vector3.ZERO, Vector3(0, -0.37, 0), 0.055, 0.04, "skin"), cap(Vector3(0, -0.12, 0), Vector3(0, -0.37, 0), 0.064, 0.052, "boot"), ell(Vector3(0, -0.4, 0.06), Vector3(0.054, 0.042, 0.1), "boot")])
