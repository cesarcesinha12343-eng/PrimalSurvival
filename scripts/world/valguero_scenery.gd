class_name ValgueroScenery
extends Node3D
## Valguero: cachoeiras nas mesas do cânion, torres de pedra no topo das colinas e ruínas em arco (fotos 120/124/22/29, 92/114, 80/100 do PDF).
## Tudo é gerado do relevo (sem posição à mão) e é leve: ~12 cachoeiras, 3 torres, 7 ruínas.

const X0 := 170.0
const X1 := 1170.0
const Z0 := 1560.0
const Z1 := 2622.0

var gen: WorldGen
var waterfalls: Array = []   # posições (topo) das cachoeiras
var waterfall_dirs: Array = []   # direção morro abaixo de cada uma (x, z)
var towers: Array = []
var ruins: Array = []
var _water_mat: ShaderMaterial
var _pool_mat: ShaderMaterial
var waterfall_bases: Array = []   # centro da lagoa de cada cachoeira

const POOL_SHADER := """
shader_type spatial;
render_mode unshaded;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float r = sin(d * 26.0 - TIME * 3.0) * 0.5 + 0.5;
	vec3 col = mix(vec3(0.08, 0.55, 0.68), vec3(0.5, 0.9, 0.96), r * 0.5 + (1.0 - d) * 0.3);
	ALBEDO = col;
	ALPHA = 0.9 * smoothstep(1.0, 0.85, d);
}
"""
var island_dirs: Array = []
var island_waterfalls: Array = []   # cachoeiras da The Island (fotos 2, 7, 21, 93, 126 do PDF)

## Água caindo: listras brancas que descem (animada, leve).
const WATER_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	float f = sin(UV.y * 3.0 - TIME * 3.5 + sin(UV.x * 9.0) * 1.5) * 0.5 + 0.5;
	float f2 = sin(UV.y * 7.5 - TIME * 5.0 + UV.x * 5.0) * 0.5 + 0.5;
	vec3 col = mix(vec3(0.62, 0.88, 0.98), vec3(1.0), f * 0.7 + f2 * 0.3);
	float edge = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = col;
	ALPHA = (0.62 + 0.3 * f) * edge;
}
"""

func setup(g: WorldGen) -> void:
	gen = g
	var sh := Shader.new()
	sh.code = WATER_SHADER
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = sh
	var psh := Shader.new()
	psh.code = POOL_SHADER
	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = psh
	_build_waterfalls()
	_build_island_falls()
	_build_ragnarok_falls()
	_build_ragnarok_ruins()
	_build_lava_rivers()
	_build_fjordur_falls()
	_build_towers()
	_build_ruins()

func _grad(x: float, z: float) -> Vector2:
	return Vector2(gen.height_at(x + 4.0, z) - gen.height_at(x - 4.0, z), gen.height_at(x, z + 4.0) - gen.height_at(x, z - 4.0)) / 8.0

func _far_enough(list: Array, p: Vector3, d: float) -> bool:
	for q in list:
		if Vector2(p.x - q.x, p.z - q.z).length() < d:
			return false
	return true

# ------------------------------------------------------------------ cachoeiras
func _build_waterfalls() -> void:
	var cands: Array = []
	var x := X0 + 10.0
	while x < 800.0:
		var z := 1960.0
		while z < Z1 - 10.0:
			var h := gen.height_at(x, z)
			if h > 14.0 and gen.biome_at(x, z) != WorldGen.Biome.SNOW:
				var g := _grad(x, z)
				if g.length() > 1.0:
					var d := -g.normalized()   # para baixo
					var h2 := gen.height_at(x + d.x * 12.0, z + d.y * 12.0)
					if h - h2 > 9.0 and gen.height_at(x - d.x * 6.0, z - d.y * 6.0) > h - 1.5:
						cands.append([Util.hash2(int(x), int(z), 5), Vector3(x, h, z), d])
			z += 14.0
		x += 14.0
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for c in cands:
		if waterfalls.size() >= 12:
			break
		if _far_enough(waterfalls, c[1], 110.0):
			waterfalls.append(c[1])
			waterfall_dirs.append(c[2])
			_make_waterfall(c[1], c[2])

## The Island: até 8 cachoeiras nas encostas das montanhas e do morro da Redwood (mesma água da Valguero).
var ragnarok_falls := 0
var lava_streams := 0
var lava_paths: Array = []   # caminho (pontos) de cada rio de lava
var _lava_mat: ShaderMaterial

## Lava correndo da cratera (Ragnarok): fita laranja que brilha e se move devagar.
const LAVA_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	float f = sin(UV.y * 2.5 - TIME * 0.8 + sin(UV.x * 6.0) * 1.2) * 0.5 + 0.5;
	vec3 col = mix(vec3(0.9, 0.18, 0.02), vec3(1.0, 0.78, 0.15), f);
	float edge = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = col;
	ALPHA = 0.95 * edge;
}
"""

## Ragnarok: cachoeiras nas selvas (WhiteDove Falls) e rios de lava saindo do vulcão.
func _build_ragnarok_falls() -> void:
	var cands: Array = []
	var x := 1760.0
	while x < 2740.0:
		var z := 1520.0
		while z < 2520.0:
			var h := gen.height_at(x, z)
			var bm := gen.biome_at(x, z)
			if h > 8.0 and h < 34.0 and (bm == WorldGen.Biome.FOREST or bm == WorldGen.Biome.MEADOW or bm == WorldGen.Biome.ROCK or bm == WorldGen.Biome.REDWOOD):
				var g := _grad(x, z)
				if g.length() > 0.5:
					var d := -g.normalized()
					if h - gen.height_at(x + d.x * 14.0, z + d.y * 14.0) > 5.5:
						cands.append([Util.hash2(int(x), int(z), 12), Vector3(x, h, z), d])
			z += 12.0
		x += 12.0
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for c in cands:
		if ragnarok_falls >= 6:
			break
		if _far_enough(waterfalls, c[1], 110.0):
			var n := get_child_count()
			_make_waterfall(c[1], c[2])
			if get_child_count() > n:
				ragnarok_falls += 1
				waterfalls.append(c[1])
				waterfall_dirs.append(c[2])

## Ruínas nórdicas da Ragnarok (fotos 111/98/105 a confirmar com o dono): portais de pedra com paredes caídas, fora do deserto liso.
var ragnarok_ruins: Array = []
func _build_ragnarok_ruins() -> void:
	var need := func(x: float, z: float, h: float) -> bool:
		var bm := gen.biome_at(x, z)
		return h < 22.0 and (bm == WorldGen.Biome.FOREST or bm == WorldGen.Biome.MEADOW or bm == WorldGen.Biome.PLATEAU)
	for p in _spots(5, 220.0, 91, need, 1760.0, 2740.0, 1520.0, 2520.0):
		ragnarok_ruins.append(p)
		_make_ruin(p, Util.hash2(int(p.x), int(p.z), 4) * TAU)

func _build_lava_rivers() -> void:
	var sx := 0.0
	var sz := 0.0
	var cnt := 0
	var x := 1760.0
	while x < 2740.0:
		var z := 1520.0
		while z < 2520.0:
			if gen.biome_at(x, z) == WorldGen.Biome.LAVA:
				sx += x
				sz += z
				cnt += 1
			z += 8.0
		x += 8.0
	if cnt < 4:
		return
	var ctr := Vector2(sx / float(cnt), sz / float(cnt))
	var sh := Shader.new()
	sh.code = LAVA_SHADER
	_lava_mat = ShaderMaterial.new()
	_lava_mat.shader = sh
	for k in 5:
		var a := TAU * float(k) / 5.0 + 0.5
		var p := ctr + Vector2(cos(a), sin(a)) * 46.0
		var pts: PackedVector3Array = []
		for st in 46:
			var hh := gen.height_at(p.x, p.y)
			pts.append(Vector3(p.x, hh + 0.25, p.y))
			if hh < 1.5:
				break
			var g := _grad(p.x, p.y)
			if g.length() < 0.04:
				break
			p += -g.normalized() * 3.0
		if pts.size() >= 8:
			_make_lava(pts)
			lava_paths.append(pts)
			lava_streams += 1

func _make_lava(pts: PackedVector3Array) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in pts.size():
		var dir := pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
		dir.y = 0.0
		var side := Vector3(-dir.z, 0.0, dir.x).normalized()
		var w := 1.6 + 0.9 * float(k) / float(pts.size())
		verts.append(pts[k] - side * w)
		verts.append(pts[k] + side * w)
		uvs.append(Vector2(0.0, float(k) * 0.6))
		uvs.append(Vector2(1.0, float(k) * 0.6))
		if k > 0:
			var b := (k - 1) * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _lava_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 600.0
	add_child(mi)

var island_falls := 0
func _build_island_falls() -> void:
	var cands: Array = []
	var x := 180.0
	while x < 1200.0:
		var z := 80.0
		while z < 1110.0:
			var h := gen.height_at(x, z)
			if h > 10.0 and h < 34.0 and gen.biome_at(x, z) != WorldGen.Biome.SNOW and gen.biome_at(x, z) != WorldGen.Biome.VOLCANIC:
				var g := _grad(x, z)
				if g.length() > 0.55:
					var d := -g.normalized()
					if h - gen.height_at(x + d.x * 14.0, z + d.y * 14.0) > 6.0:
						cands.append([Util.hash2(int(x), int(z), 6), Vector3(x, h, z), d])
			z += 12.0
		x += 12.0
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for c in cands:
		if island_falls >= 8:
			break
		if _far_enough(waterfalls, c[1], 120.0):
			var n := get_child_count()
			_make_waterfall(c[1], c[2])
			if get_child_count() > n:
				island_falls += 1
				waterfalls.append(c[1])
				waterfall_dirs.append(c[2])

## Fjordur: cachoeiras nos fiordes e montanhas (fotos 6, 36, 103, 126).
var fjordur_falls := 0
func _build_fjordur_falls() -> void:
	var cands: Array = []
	var x := 1760.0
	while x < 2740.0:
		var z := 160.0
		while z < 1140.0:
			var h := gen.height_at(x, z)
			if h > 8.0 and h < 32.0 and gen.biome_at(x, z) != WorldGen.Biome.SNOW:
				var g := _grad(x, z)
				if g.length() > 0.45:
					var d := -g.normalized()
					if h - gen.height_at(x + d.x * 14.0, z + d.y * 14.0) > 5.0:
						cands.append([Util.hash2(int(x), int(z), 8), Vector3(x, h, z), d])
			z += 12.0
		x += 12.0
	for c in cands:   # cachoeira no meio da mata verde primeiro (fotos 6, 7 e 126)
		var bt: int = gen.biome_at(c[1].x, c[1].z)
		if bt == WorldGen.Biome.FOREST or bt == WorldGen.Biome.MEADOW:
			c[0] -= 1.0
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for c in cands:
		if fjordur_falls >= 9:
			break
		if _far_enough(waterfalls, c[1], 90.0):
			var n := get_child_count()
			_make_waterfall(c[1], c[2])
			if get_child_count() > n:
				fjordur_falls += 1
				waterfalls.append(c[1])
				waterfall_dirs.append(c[2])

func _make_waterfall(top: Vector3, d: Vector2) -> void:
	var pts: PackedVector3Array = []
	var cur := Vector2(top.x, top.z)
	var last_h := top.y
	for k in 20:
		var hh := gen.height_at(cur.x, cur.y)
		pts.append(Vector3(cur.x, hh + 0.4, cur.y))
		if k > 2 and hh >= last_h - 0.15:
			break
		last_h = hh
		cur += d * 2.0
	if pts.size() < 4:
		return
	var side := Vector3(-d.y, 0.0, d.x)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in pts.size():
		var t := float(k) / float(pts.size() - 1)
		var w := 1.7 + 0.6 * t
		var c := Color(0.92, 0.98, 1.0, 0.85).lerp(Color(0.7, 0.92, 1.0, 0.7), t)
		verts.append(pts[k] - side * w)
		verts.append(pts[k] + side * w)
		cols.append(c)
		cols.append(c)
		uvs.append(Vector2(0.0, t * float(pts.size()) * 0.5))
		uvs.append(Vector2(1.0, t * float(pts.size()) * 0.5))
		if k > 0:
			var b := (k - 1) * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _water_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 450.0   # longe demais: nem desenha
	add_child(mi)
	# lagoa turquesa e névoa na base
	var base := pts[pts.size() - 1]
	var b2 := SmoothProps.B.new()
	waterfall_bases.append(base)
	SmoothProps.blob(b2, Vector3(base.x, base.y + 0.5, base.z), Vector3(1.8, 0.7, 1.8), Color(0.95, 1, 1), Color(0.8, 0.94, 1.0), 8, 4, 0.2, 3)
	var pm := MeshInstance3D.new()
	pm.mesh = SmoothProps._finish(b2)
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pm.visibility_range_end = 450.0
	add_child(pm)
	# lagoa com ondas que se espalham (água de verdade, leve)
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.5
	cm.bottom_radius = 5.5
	cm.height = 0.06
	cm.radial_segments = 20
	cm.rings = 1
	pool.mesh = cm
	pool.material_override = _pool_mat
	pool.position = Vector3(base.x, base.y + 0.14, base.z)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visibility_range_end = 450.0
	add_child(pool)

# ------------------------------------------------------------------ torres e ruínas
func _spots(count: int, spacing: float, seed_: int, need: Callable, rx0 := X0, rx1 := X1, rz0 := Z0, rz1 := Z1) -> Array:
	var cands: Array = []
	var x := rx0 + 20.0
	while x < rx1 - 20.0:
		var z := rz0 + 20.0
		while z < rz1 - 20.0:
			var h := gen.height_at(x, z)
			if h > 1.5 and gen.slope_at(x, z) < 0.18 and need.call(x, z, h):
				cands.append([Util.hash2(int(x), int(z), seed_), Vector3(x, h, z)])
			z += 20.0
		x += 20.0
	cands.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for c in cands:
		if out.size() >= count:
			break
		if _far_enough(out, c[1], spacing):
			out.append(c[1])
	return out

func _build_towers() -> void:
	return   # torre/castelo na colina é da Fjordur (dono confirmou), não da Valguero
	var need := func(x: float, z: float, h: float) -> bool:
		return h > 20.0 and gen.biome_at(x, z) == WorldGen.Biome.MEADOW and x < 760.0
	for p in _spots(3, 320.0, 31, need):
		towers.append(p)
		_make_tower(p)

func _make_tower(p: Vector3) -> void:
	var b := SmoothProps.B.new()
	var st := Color(0.62, 0.55, 0.45)
	var dk := Color(0.38, 0.33, 0.28)
	SmoothProps.tube(b, p + Vector3(0, -0.8, 0), p + Vector3(0.3, 13.0, 0), 2.5, 2.1, 10, dk, st)
	SmoothProps.tube(b, p + Vector3(0.3, 12.6, 0), p + Vector3(0.3, 14.0, 0), 2.7, 2.7, 10, st.darkened(0.1), st.lightened(0.1))
	for k in 8:
		var a := TAU * float(k) / 8.0
		if k % 3 != 2:
			SmoothProps.tube(b, p + Vector3(0.3 + cos(a) * 2.3, 14.0, sin(a) * 2.3), p + Vector3(0.3 + cos(a) * 2.3, 15.2, sin(a) * 2.3), 0.5, 0.45, 4, st, st.lightened(0.15))
	for k in 6:
		var a2 := TAU * float(k) / 6.0 + 0.4
		SmoothProps.blob(b, p + Vector3(cos(a2) * 2.9, 0.4, sin(a2) * 2.9), Vector3(1.4, 0.9, 1.3), Color(0.35, 0.55, 0.2), Color(0.25, 0.4, 0.15), 7, 4, 0.2, 40 + k)   # musgo
		SmoothProps.blob(b, p + Vector3(cos(a2 + 0.5) * 4.4, 0.2, sin(a2 + 0.5) * 4.4), Vector3(1.1, 0.7, 1.0), st.darkened(0.1), dk, 7, 4, 0.2, 50 + k)   # pedras caídas
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothProps._finish(b)
	add_child(mi)
	_collider(p + Vector3(0.2, 7.0, 0), Vector3(5.2, 15.0, 5.2))

func _build_ruins() -> void:
	return   # portal de ruínas (fotos 80/100) é da Fjordur, não da Valguero (dono confirmou)
	var need := func(x: float, z: float, h: float) -> bool:
		var bm := gen.biome_at(x, z)
		return (bm == WorldGen.Biome.MEADOW or bm == WorldGen.Biome.PLATEAU or bm == WorldGen.Biome.FOREST) and h < 18.0 and z > 1800.0
	for p in _spots(7, 150.0, 77, need):
		ruins.append(p)
		_make_ruin(p, Util.hash2(int(p.x), int(p.z), 3) * TAU)

func _make_ruin(p: Vector3, yaw: float) -> void:
	var b := SmoothProps.B.new()
	var st := Color(0.66, 0.6, 0.5)
	var dk := Color(0.42, 0.37, 0.32)
	var fw := Vector3(cos(yaw), 0, sin(yaw))
	var rt := Vector3(-sin(yaw), 0, cos(yaw))
	# portal: duas colunas + verga
	for s in [-1.0, 1.0]:
		var c: Vector3 = p + rt * (s * 3.2)
		SmoothProps.tube(b, c + Vector3(0, -0.4, 0), c + Vector3(0, 6.2, 0), 0.85, 0.7, 6, dk, st)
		SmoothProps.tube(b, c + Vector3(0, 6.0, 0), c + Vector3(0, 6.7, 0), 1.1, 1.1, 6, st, st.lightened(0.1))
	SmoothProps.tube(b, p + rt * -3.6 + Vector3(0, 7.0, 0), p + rt * 3.6 + Vector3(0, 7.0, 0), 0.55, 0.55, 5, st, st.lightened(0.1))
	# paredes baixas quebradas e colunas caídas
	for k in 5:
		var o: Vector3 = p + rt * (-9.0 + 4.0 * float(k)) + fw * (-6.0 + 2.0 * float(k % 2))
		var hh := 1.2 + 1.4 * Util.hash2(k, int(p.x), 9)
		SmoothProps.tube(b, o + Vector3(0, -0.3, 0), o + Vector3(0, hh, 0), 1.3, 1.1, 4, dk, st)
	SmoothProps.tube(b, p + fw * 5.0 + rt * 2.0 + Vector3(0, 0.5, 0), p + fw * 9.0 + rt * 4.0 + Vector3(0, 0.6, 0), 0.7, 0.7, 6, dk, st)
	for k in 5:
		var a := TAU * float(k) / 5.0
		SmoothProps.blob(b, p + Vector3(cos(a) * 5.5, 0.3, sin(a) * 4.5), Vector3(1.2, 0.7, 1.0), Color(0.4, 0.55, 0.22), Color(0.3, 0.42, 0.18), 7, 4, 0.2, 60 + k)
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothProps._finish(b)
	add_child(mi)
	for s in [-1.0, 1.0]:
		_collider(p + rt * (s * 3.2) + Vector3(0, 3.2, 0), Vector3(2.0, 6.6, 2.0))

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
