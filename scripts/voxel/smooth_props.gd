class_name SmoothProps
extends RefCounted
## Árvores, pedras, arbustos e mato em malha suave de poucos triângulos (estilo cartoon), no lugar dos blocos.
## Origem no pé do objeto, Y para cima. Cores por vértice (sRGB), sem texturas.

class B:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func tri_fan_ready() -> int:
		return v.size()

	func quad(a: int, b: int, c2: int, d: int) -> void:
		i.append_array([a, b, c2, a, c2, d])

static var _cache := {}
static var _mat: StandardMaterial3D

static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.95
		_mat.metallic_specular = 0.1
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat

static var _tmat: ShaderMaterial
static var _tmat_tried := false

## Casca, rocha e folhas com texturas ambientCG (512 px). Um shader escolhe a textura pela cor do vértice
## (verde = folha, marrom = casca, cinza = rocha) e usa só UMA leitura de textura por pixel (leve no celular).
const TEX_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D t_bark : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_leaf : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 avg_bark = vec3(0.45);
uniform vec3 avg_rock = vec3(0.45);
uniform vec3 avg_leaf = vec3(0.3);
uniform float amount = 0.75;
varying vec3 opos;
varying vec3 onrm;
void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float w_leaf = clamp((COLOR.g - COLOR.r) * 6.0, 0.0, 1.0);
	float w_bark = (1.0 - w_leaf) * clamp((COLOR.r - COLOR.b) * 5.0, 0.0, 1.0);
	vec3 an = abs(onrm);
	vec2 uv = an.y > max(an.x, an.z) ? opos.xz : (an.x > an.z ? opos.zy : opos.xy);
	vec3 d;
	if (w_leaf > 0.5) {
		d = texture(t_leaf, uv * 0.6).rgb / avg_leaf;
	} else if (w_bark > 0.5) {
		d = texture(t_bark, uv * 0.7).rgb / avg_bark;
	} else {
		d = texture(t_rock, uv * 0.5).rgb / avg_rock;
	}
	ALBEDO = c * mix(vec3(1.0), clamp(d, 0.2, 2.2), amount);
	ROUGHNESS = 0.92;
	SPECULAR = 0.1;
}
"""

const _AVG := {"casca": Vector3(0.486, 0.478, 0.451), "rocha": Vector3(0.459, 0.451, 0.424), "folhas": Vector3(0.306, 0.392, 0.231)}

## No celular (app exportado) o .jpg cru NÃO existe, só a versão importada: carregar SEMPRE com load().
## A cor média é fixa (antes era lida do arquivo cru e por isso tronco/folha ficavam de uma cor só no celular).
static func _prop_tex(nm: String) -> Array:
	var path := "res://assets/texturas_chao/%s.jpg" % nm
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null:
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	if t == null:
		return []
	return [t, _AVG[nm]]

## Material das árvores/pedras: texturizado em Leve/Médio/Alto; Batata e Muito leve usam só cor (mais leve).
static func prop_material() -> Material:
	var q := str(GameSession.settings.quality)
	if not (q == "alto" or q == "medio" or q == "leve"):
		return material()
	if _tmat == null and not _tmat_tried:
		_tmat_tried = true
		var b := _prop_tex("casca")
		var r := _prop_tex("rocha")
		var l := _prop_tex("folhas")
		if not b.is_empty() and not r.is_empty() and not l.is_empty():
			var sh := Shader.new()
			sh.code = TEX_SHADER
			_tmat = ShaderMaterial.new()
			_tmat.shader = sh
			_tmat.set_shader_parameter("t_bark", b[0])
			_tmat.set_shader_parameter("avg_bark", b[1])
			_tmat.set_shader_parameter("t_rock", r[0])
			_tmat.set_shader_parameter("avg_rock", r[1])
			_tmat.set_shader_parameter("t_leaf", l[0])
			_tmat.set_shader_parameter("avg_leaf", l[1])
			_tmat.set_shader_parameter("amount", 0.75 if q != "leve" else 0.6)
	return _tmat if _tmat != null else material()

static func _h(a: int, b: int, s: int) -> float:
	return Util.hash2(a, b, s)

## elipsoide com ruído radial. seg x rings.
static func blob(b: B, ctr: Vector3, r: Vector3, col_top: Color, col_bot: Color, seg: int, rings: int, noise: float, seed: int) -> void:
	var base := b.v.size()
	for j in rings + 1:
		var ph := PI * float(j) / float(rings)
		for k in seg:
			var th := TAU * float(k) / float(seg)
			var nz := 1.0 + noise * (_h(k, j, seed) - 0.5) * 2.0
			var dir := Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
			if j == 0 or j == rings:
				nz = 1.0
			b.v.append(ctr + Vector3(dir.x * r.x, dir.y * r.y, dir.z * r.z) * nz)
			b.n.append(Vector3(dir.x / r.x, dir.y / r.y, dir.z / r.z).normalized())
			b.c.append(col_bot.lerp(col_top, clampf(dir.y * 0.5 + 0.5, 0.0, 1.0)))
	for j in rings:
		for k in seg:
			var a := base + j * seg + k
			var a2 := base + j * seg + (k + 1) % seg
			var d := base + (j + 1) * seg + k
			var d2 := base + (j + 1) * seg + (k + 1) % seg
			b.i.append_array([a, a2, d2, a, d2, d])

## tronco/galho cônico entre p0 e p1
static func tube(b: B, p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int, c0: Color, c1: Color, cap: bool = true) -> void:
	var axis := (p1 - p0)
	var up := axis.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD).normalized()
	var fwd := up.cross(side).normalized()
	var base := b.v.size()
	for ring in 2:
		var p := p0 if ring == 0 else p1
		var r := r0 if ring == 0 else r1
		var col := c0 if ring == 0 else c1
		for k in sides:
			var th := TAU * float(k) / float(sides)
			var d := side * cos(th) + fwd * sin(th)
			b.v.append(p + d * r)
			b.n.append(d)
			b.c.append(col)
	for k in sides:
		var a := base + k
		var a2 := base + (k + 1) % sides
		b.i.append_array([a, a + sides, a2 + sides, a, a2 + sides, a2])
	if cap:
		var ci := b.v.size()
		b.v.append(p1)
		b.n.append(up)
		b.c.append(c1)
		for k in sides:
			b.i.append_array([ci, base + sides + (k + 1) % sides, base + sides + k])

## saia de galhos de pinheiro: estrela com pontas caídas (dupla face)
static func boughs(b: B, c: Vector3, radius: float, rise: float, points: int, c_in: Color, c_tip: Color, turn: float) -> void:
	var top := b.v.size()
	b.v.append(c + Vector3(0, rise, 0))
	b.n.append(Vector3.UP)
	b.c.append(c_in)
	var n := points * 2
	for k in n:
		var th := turn + TAU * float(k) / float(n)
		var tip := k % 2 == 0
		var r := radius * (1.0 + 0.18 * sin(float(k) * 2.3 + turn * 5.0)) if tip else radius * 0.45
		var d := Vector3(cos(th), 0, sin(th))
		b.v.append(c + d * r + Vector3(0, -rise * 0.35 if tip else rise * 0.12, 0))
		b.n.append((d * 0.6 + Vector3.UP).normalized())
		b.c.append(c_tip if tip else c_in.darkened(0.2))
	for k in n:
		b.i.append_array([top + 1 + k, top, top + 1 + (k + 1) % n])

static func cone(b: B, base_c: Vector3, radius: float, height: float, sides: int, c_base: Color, c_tip: Color) -> void:
	var base := b.v.size()
	var slope := radius / maxf(height, 0.01)
	for k in sides:
		var th := TAU * float(k) / float(sides)
		var d := Vector3(cos(th), 0, sin(th))
		b.v.append(base_c + d * radius)
		b.n.append((d + Vector3(0, slope, 0)).normalized())
		b.c.append(c_base)
	var tip := b.v.size()
	b.v.append(base_c + Vector3(0, height, 0))
	b.n.append(Vector3.UP)
	b.c.append(c_tip)
	for k in sides:
		b.i.append_array([base + k, tip, base + (k + 1) % sides])
	# fundo
	var ci := b.v.size()
	b.v.append(base_c)
	b.n.append(Vector3.DOWN)
	b.c.append(c_base.darkened(0.3))
	for k in sides:
		b.i.append_array([ci, base + (k + 1) % sides, base + k])

## folha/lâmina arqueada (dupla face)
static func blade(b: B, root: Vector3, dir: Vector3, length: float, width: float, droop: float, c0: Color, c1: Color, segs: int = 3) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var side := d.cross(Vector3.UP).normalized() * width * 0.5
	var base := b.v.size()
	for s in segs + 1:
		var t := float(s) / float(segs)
		var p := root + d * (length * t) + Vector3(0, dir.y * length * t - droop * t * t * length, 0)
		var w := side * (1.0 - t * 0.85)
		b.v.append(p - w)
		b.v.append(p + w)
		b.c.append(c0.lerp(c1, t))
		b.c.append(c0.lerp(c1, t))
		b.n.append(Vector3.UP)
		b.n.append(Vector3.UP)
	for s in segs:
		var a := base + s * 2
		b.i.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
		b.i.append_array([a, a + 3, a + 1, a, a + 2, a + 3])

static func _finish(b: B) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.v
	arr[Mesh.ARRAY_NORMAL] = b.n
	arr[Mesh.ARRAY_COLOR] = b.c
	arr[Mesh.ARRAY_INDEX] = b.i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, prop_material())
	return m

static func mesh(model: String) -> Mesh:
	if _cache.has(model):
		return _cache[model]
	var lod := model.ends_with("_l") or model.ends_with("_f")
	var base := model.trim_suffix("_l").trim_suffix("_f")
	var m: Mesh = null
	var seg := 6 if lod else 9
	var rings := 4 if lod else 6
	var b := B.new()
	var bark := Color(0.46, 0.31, 0.18)
	var bark2 := Color(0.32, 0.21, 0.12)
	if base.begins_with("tree_a"):
		var v := int(base.right(1))
		var greens := [Color(0.38, 0.74, 0.22), Color(0.58, 0.78, 0.2), Color(0.25, 0.6, 0.28), Color(0.2, 0.66, 0.5), Color(0.5, 0.65, 0.2)]
		var g: Color = greens[v % 5]
		var h := 5.2 + 0.5 * float(v % 3)
		tube(b, Vector3(0, -0.4, 0), Vector3(0.1 * float(v - 2), h, 0), 0.62, 0.34, 6 if lod else 8, bark2, bark)
		for k in 5:
			var a := TAU * float(k) / 5.0 + float(v)
			var rr := 2.0 if k < 4 else 0.0
			var ctr := Vector3(cos(a) * rr, h + 1.2 + 0.7 * float(k % 2) + (1.6 if k == 4 else 0.0), sin(a) * rr)
			blob(b, ctr, Vector3(3.0, 2.5, 3.0) * (1.0 - 0.06 * float(k % 3)), g.lightened(0.18), g.darkened(0.3), seg, rings, 0.12, v * 7 + k)
		m = _finish(b)
	elif base.begins_with("tree_o"):   # árvore de outono da Fjordur (laranja / vermelha)
		var og := Color(0.95, 0.56, 0.12) if base.ends_with("0") else (Color(0.95, 0.55, 0.72) if base.ends_with("2") else Color(0.82, 0.24, 0.1))
		tube(b, Vector3(0, -0.4, 0), Vector3(0, 5.0, 0), 0.45, 0.24, 6, bark2, bark)
		for k in 3:
			blob(b, Vector3(0.9 if k == 0 else (-0.9 if k == 1 else 0.0), 5.2 + 1.3 * float(k), 0), Vector3(2.1, 1.9, 2.1), og.lightened(0.12), og.darkened(0.3), seg, rings, 0.14, 90 + k)
		m = _finish(b)
	elif base.begins_with("tree_c"):
		var v2 := int(base.right(1))
		var dg := Color(0.07, 0.22, 0.14) if v2 == 0 else Color(0.11, 0.27, 0.16)
		var th := 6.0 if v2 == 0 else 5.0
		tube(b, Vector3(0, -0.4, 0), Vector3(0, th + 2.6, 0), 0.42, 0.1, 5, bark2, bark, false)
		var layers := 4 if lod else 7
		for k in layers:
			var t := float(k) / float(layers - 1)
			boughs(b, Vector3(0, 1.7 + t * (th + 0.8), 0), 2.9 * (1.0 - t * 0.82), 1.5 - t * 0.4, 4 if lod else 6, dg.darkened(0.25), dg.lightened(0.22), float(k) * 0.7)
		m = _finish(b)
	elif base.begins_with("palm"):
		var v3 := int(base.right(1))
		var hh := 7.5 if v3 == 0 else 6.0
		var prev := Vector3(0, -0.3, 0)
		for k in 4:
			var t := float(k + 1) / 4.0
			var nxt := Vector3(sin(t * 1.4) * 1.2 * (1.0 if v3 == 0 else -1.0), hh * t, 0)
			tube(b, prev, nxt, 0.42 - 0.07 * float(k), 0.42 - 0.07 * float(k + 1), 6, bark2.lerp(bark, t), bark.lerp(bark2, t), k == 3)
			prev = nxt
		for k in 7:
			var a := TAU * float(k) / 7.0
			blade(b, prev, Vector3(cos(a), 0.45, sin(a)), 4.6, 1.5, 3.2, Color(0.2, 0.55, 0.2), Color(0.5, 0.75, 0.25), 3)
		blob(b, prev + Vector3(0, 0.1, 0), Vector3(0.35, 0.3, 0.35), Color(0.45, 0.3, 0.15), Color(0.3, 0.2, 0.1), 6, 4, 0.0, 3)
		m = _finish(b)
	elif base.begins_with("tree_s"):
		var v4 := int(base.right(1))
		var th2 := 28.0 if v4 == 0 else 24.0
		tube(b, Vector3(0, -2.2, 0), Vector3(0, th2, 0), 2.2, 0.8, 8 if lod else 10, Color(0.36, 0.2, 0.13), Color(0.28, 0.16, 0.11))
		var gc := Color(0.08, 0.25, 0.14)
		var ls := 5 if lod else 8
		for k in ls:
			var t := float(k) / float(ls - 1)
			boughs(b, Vector3(0, th2 * (0.34 + 0.68 * t) - 1.0, 0), 6.8 * (1.0 - t * 0.75), 3.4 - t, 5 if lod else 7, gc.darkened(0.25), gc.lightened(0.18), float(k) * 0.9)
		for k in 3:
			var a := TAU * float(k) / 3.0
			tube(b, Vector3(0, th2 * 0.5, 0), Vector3(cos(a) * 3.0, th2 * 0.5 + 3.0, sin(a) * 3.0), 0.5, 0.2, 5, Color(0.42, 0.22, 0.14), Color(0.42, 0.22, 0.14), false)
		m = _finish(b)
	elif base == "tree_u0":   # acácia de savana (copa achatada)
		tube(b, Vector3(0, -0.4, 0), Vector3(0.9, 4.6, 0), 0.42, 0.26, 6, bark2, bark)
		tube(b, Vector3(0.9, 4.0, 0), Vector3(-1.6, 6.0, 0.4), 0.2, 0.1, 5, bark2, bark, false)
		var ac := Color(0.56, 0.68, 0.2)
		blob(b, Vector3(0.9, 5.4, 0), Vector3(3.6, 0.9, 3.4), ac.lightened(0.2), ac.darkened(0.3), seg, rings, 0.12, 71)
		blob(b, Vector3(-1.8, 6.4, 0.4), Vector3(2.6, 0.8, 2.4), ac.lightened(0.15), ac.darkened(0.3), seg, rings, 0.12, 72)
		m = _finish(b)
	elif base == "tree_b0":   # bétula (tronco branco)
		var wh := Color(0.92, 0.92, 0.86)
		tube(b, Vector3(0, -0.4, 0), Vector3(0.15, 7.0, 0), 0.3, 0.16, 6, wh.darkened(0.15), wh)
		var bg := Color(0.62, 0.8, 0.28)
		for k in 4:
			blob(b, Vector3(sin(float(k) * 1.9) * 0.9, 4.6 + float(k), cos(float(k) * 1.9) * 0.9), Vector3(1.5, 1.3, 1.5), bg.lightened(0.2), bg.darkened(0.25), seg, rings, 0.12, 80 + k)
		m = _finish(b)
	elif base == "tree_w0":   # oliveira (tronco torto, copa cinza-esverdeada)
		var gr := Color(0.5, 0.35, 0.22)
		tube(b, Vector3(0, -0.4, 0), Vector3(0.6, 2.4, 0), 0.6, 0.4, 6, gr.darkened(0.25), gr)
		tube(b, Vector3(0.6, 2.2, 0), Vector3(-0.5, 4.2, 0.4), 0.4, 0.22, 6, gr.darkened(0.25), gr)
		var ol := Color(0.52, 0.62, 0.38)
		for k in 3:
			blob(b, Vector3(cos(float(k) * 2.1) * 1.3 - 0.3, 4.6 + 0.4 * float(k % 2), sin(float(k) * 2.1) * 1.3), Vector3(2.0, 1.4, 2.0), ol.lightened(0.2), ol.darkened(0.3), seg, rings, 0.14, 90 + k)
		m = _finish(b)
	elif base == "tree_r0":   # cerejeira (copa rosa)
		tube(b, Vector3(0, -0.4, 0), Vector3(0.1, 4.6, 0), 0.4, 0.22, 6, bark2, bark)
		var pk := Color(1.0, 0.68, 0.8)
		for k in 5:
			var a3 := TAU * float(k) / 5.0
			blob(b, Vector3(cos(a3) * 1.6, 5.0 + 0.6 * float(k % 2), sin(a3) * 1.6), Vector3(1.9, 1.5, 1.9), pk.lightened(0.2), pk.darkened(0.22), seg, rings, 0.14, 100 + k)
		blob(b, Vector3(0, 6.4, 0), Vector3(2.0, 1.4, 2.0), pk.lightened(0.25), pk.darkened(0.15), seg, rings, 0.14, 106)
		m = _finish(b)
	elif base == "tree_j0":   # árvore de selva alta (raízes grandes, copa larga e escura)
		tube(b, Vector3(0, -0.6, 0), Vector3(0.2, 9.5, 0), 0.95, 0.45, 7, bark2, bark)
		for k in 3:
			var a4 := TAU * float(k) / 3.0 + 0.4
			tube(b, Vector3(cos(a4) * 1.7, -0.4, sin(a4) * 1.7), Vector3(cos(a4) * 0.4, 2.4, sin(a4) * 0.4), 0.3, 0.12, 5, bark2, bark, false)
		var jg := Color(0.16, 0.52, 0.2)
		for k in 4:
			var a5 := TAU * float(k) / 4.0
			blob(b, Vector3(cos(a5) * 2.6, 10.0 + 0.6 * float(k % 2), sin(a5) * 2.6), Vector3(3.2, 2.0, 3.2), jg.lightened(0.18), jg.darkened(0.32), seg, rings, 0.12, 110 + k)
		blob(b, Vector3(0, 11.8, 0), Vector3(3.4, 2.0, 3.4), jg.lightened(0.22), jg.darkened(0.25), seg, rings, 0.12, 120)
		m = _finish(b)
	elif base == "tree_d0":
		var dead := Color(0.5, 0.45, 0.4)
		tube(b, Vector3(0, -0.5, 0), Vector3(0.2, 6.5, 0), 0.5, 0.2, 6, dead.darkened(0.2), dead)
		for k in 3:
			var a := TAU * float(k) / 3.0
			tube(b, Vector3(0.1, 3.5 + float(k), 0), Vector3(cos(a) * 1.8, 5.0 + float(k) * 1.1, sin(a) * 1.8), 0.22, 0.07, 5, dead, dead.lightened(0.15))
		m = _finish(b)
	elif base.begins_with("rock"):
		var v5 := int(base.right(1))
		var sz: Vector3 = [Vector3(1.6, 0.95, 1.55), Vector3(2.3, 1.1, 2.1), Vector3(1.95, 1.2, 2.8)][v5 % 3]
		var gray := Color(0.62, 0.62, 0.66)
		blob(b, Vector3(0, 0.55, 0), sz, gray.lightened(0.15), gray.darkened(0.35), 8 if lod else 11, 5 if lod else 6, 0.2, 40 + v5)
		blob(b, Vector3(sz.x * 0.45, 0.3, sz.z * 0.2), sz * 0.55, gray.lightened(0.05), gray.darkened(0.4), 7, 4, 0.2, 44 + v5)
		m = _finish(b)
	elif base.begins_with("bush"):
		var v6 := int(base.right(1))
		var leaf := Color(0.3, 0.68, 0.2)
		for k in 3:
			var a := TAU * float(k) / 3.0 + 0.5
			blob(b, Vector3(cos(a) * 0.55, 0.45, sin(a) * 0.5), Vector3(0.8, 0.62, 0.78), leaf.lightened(0.2), leaf.darkened(0.3), 7, 4, 0.15, 60 + k + v6)
		var fruit: Color = [Color(0.85, 0.15, 0.15), Color(0.6, 0.2, 0.8), Color(0.98, 0.6, 0.12), Color(0.95, 0.85, 0.2)][v6 % 4]
		for k in 6:
			var a2 := TAU * float(k) / 6.0 + float(v6)
			blob(b, Vector3(cos(a2) * 0.85, 0.5 + 0.25 * float(k % 2), sin(a2) * 0.8), Vector3(0.11, 0.11, 0.11), fruit.lightened(0.15), fruit.darkened(0.2), 5, 3, 0.0, 1)
		m = _finish(b)
	elif base.begins_with("fern"):
		var v7 := int(base.right(1))
		var n := 7 if v7 == 0 else 9
		for k in n:
			var a := TAU * float(k) / float(n) + 0.3
			blade(b, Vector3(0, 0.05, 0), Vector3(cos(a), 0.9, sin(a)), 2.6 + 0.4 * float(k % 3), 0.55, 1.5, Color(0.1, 0.27, 0.09), Color(0.27, 0.45, 0.13), 3)
		m = _finish(b)
	elif base == "stump":
		tube(b, Vector3(0, -0.5, 0), Vector3(0, 0.9, 0), 0.7, 0.55, 7, bark2, bark)
		_finish(b)
		m = _finish(b)
	_cache[model] = m
	return m
