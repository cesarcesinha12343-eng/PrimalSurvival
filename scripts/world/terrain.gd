class_name Terrain
extends Node3D
## Terreno em colunas de bloco: malhas geradas em threads, streaming por distância, colisão suave sob demanda, água, grama e flores.

const SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D detail : filter_linear, repeat_enable;
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	float t = texture(detail, wp.xz * 0.05).r;
	float t2 = texture(detail, wp.xz * 0.011 + 0.37).r;
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.84 + 0.2 * t + 0.14 * t2);
	ROUGHNESS = 1.0;
}
"""
## Versão LEVE para Batata/Muito leve: 1 leitura de textura + 1 de ruído por pixel (o chão fica com textura, sem pesar).
const SHADER_LITE := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D detail : filter_linear, repeat_enable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying float rk;
void vertex() { wp = VERTEX; rk = smoothstep(0.28, 0.5, 1.0 - clamp(NORMAL.y, 0.0, 1.0)); }
void fragment() {
	float t = texture(detail, wp.xz * 0.04).r;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 uv = wp.xz * 0.2;
	vec3 d = rk > 0.5 ? texture(tex_rock, uv).rgb / vec3(0.507, 0.471, 0.192) : texture(tex_grass, uv).rgb / vec3(0.267, 0.359, 0.158);
	d = clamp(1.0 + (d - 1.0) * 1.1, vec3(0.5), vec3(1.6));
	float camada = mix(1.0, 0.86 + 0.24 * step(0.5, texture(detail, vec2((wp.x + wp.z) * 0.012, wp.y * 0.13)).r), rk);
	ALBEDO = base * mix(vec3(1.0), d, 0.6 * (1.0 - rk)) * (0.88 + 0.22 * t) * camada;
	ROUGHNESS = 1.0;
}
"""
const SHADER_TEX := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D detail : filter_linear, repeat_enable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_snow : source_color, filter_linear_mipmap, repeat_enable;
uniform float tex_mix = 0.85;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	float t = texture(detail, wp.xz * 0.05).r;
	float t2 = texture(detail, wp.xz * 0.011 + 0.37).r;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float whiteness = min(COLOR.r, min(COLOR.g, COLOR.b));
	float snowy = smoothstep(0.62, 0.8, whiteness);
	float green = clamp((COLOR.g - max(COLOR.r, COLOR.b)) * 7.0, 0.0, 1.0);
	float rocky = smoothstep(0.28, 0.5, slope);
	float vcan = smoothstep(1960.0, 2060.0, wp.z) * (1.0 - smoothstep(700.0, 780.0, wp.x));
	base = mix(base, vec3(0.6, 0.57, 0.5), smoothstep(0.42, 0.65, slope) * vcan * 0.8);   // falésias claras (calcário) do cânion da Valguero
	vec2 uv = wp.xz * 0.21;
	vec3 g = texture(tex_grass, uv).rgb / vec3(0.267, 0.359, 0.158);
	vec3 d = texture(tex_dirt, uv * 0.9 + 0.3).rgb / vec3(0.444, 0.346, 0.266);
	vec3 r = texture(tex_rock, uv * 0.8 + 0.6).rgb / vec3(0.507, 0.471, 0.192);
	vec3 s = texture(tex_snow, uv * 0.7).rgb / vec3(0.558, 0.537, 0.536);
	// paredão: textura "em pé" (sem riscos esticados) e camadas de pedra
	vec3 rw = texture(tex_rock, vec2(wp.x + wp.z, wp.y * 1.6) * 0.16).rgb / vec3(0.507, 0.471, 0.192);
	float camada = 0.84 + 0.2 * step(0.5, texture(detail, vec2((wp.x + wp.z) * 0.012, wp.y * 0.13)).r) + 0.1 * sin(wp.y * 2.1 + t2 * 9.0);
	r = mix(r, vec3(dot(rw, vec3(0.333))) * camada, rocky);
	vec3 det = mix(d, g, green);
	det = mix(det, r, rocky);
	det = mix(det, s, snowy);
	det = 1.0 + (det - 1.0) * 1.25;
	det = clamp(det, vec3(0.45), vec3(1.7));
	ALBEDO = base * mix(vec3(1.0), det, tex_mix) * (0.9 + 0.12 * t + 0.08 * t2);
	ROUGHNESS = 1.0;
}
"""
const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D noise : filter_nearest, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.07 + vec2(TIME * 0.02, TIME * 0.013)).r;
	float n2 = texture(noise, wp.xz * 0.13 - vec2(TIME * 0.026, 0.0)).r;
	vec3 deep = vec3(0.01, 0.25, 0.42);
	vec3 shal = vec3(0.06, 0.55, 0.62);
	ALBEDO = mix(deep, shal, n * 0.6 + n2 * 0.4);
	ALPHA = 0.9;
	ROUGHNESS = 0.1;
	SPECULAR = 0.8;
}
"""
## Água do modo ALTO (baseada em assets/extras/stylized-water, CC0): cor pela profundidade, espuma na beira e ondinhas.
## Usa a textura de profundidade (custa um pouco), por isso só no Alto. Sem ondas no vértice: o plano é gigante e de poucos triângulos.
const WATER_SHADER_ALTO := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D normal_map_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 shallow_color : source_color = vec4(0.24, 0.8, 0.76, 0.5);
uniform vec4 deep_color : source_color = vec4(0.02, 0.2, 0.38, 0.94);
uniform vec4 foam_color : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform float depth_distance = 3.0;
uniform float foam_width = 0.5;
varying vec2 world_xz;
void vertex() { world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float t = TIME * 0.5;
	vec2 uv = world_xz / 8.0;
	vec2 ra = texture(normal_map_a, uv + vec2(0.5, 0.0) * t).rg * 2.0 - 1.0;
	vec2 rb = texture(normal_map_b, uv * 2.0 + vec2(-0.5, 0.5) * t).rg * 2.0 - 1.0;
	vec2 ripple = (ra + rb) * 0.5;
	float raw_depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec3 ndc = vec3(SCREEN_UV, raw_depth) * 2.0 - 1.0;
	vec4 bv = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	bv.xyz /= bv.w;
	float behind_y = (INV_VIEW_MATRIX * vec4(bv.xyz, 1.0)).y;
	float surf_y = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	float depth = max(surf_y - behind_y, 0.0);
	vec4 w = mix(shallow_color, deep_color, clamp(depth / depth_distance, 0.0, 1.0));
	float edge = 1.0 - clamp(depth / foam_width, 0.0, 1.0);
	float th = clamp(0.5 + 0.35 * (ra.x + rb.y), 0.05, 0.95);
	float foam = smoothstep(th - 0.06, th + 0.06, edge);
	ALBEDO = mix(w.rgb, foam_color.rgb, foam);
	ALPHA = mix(w.a, 1.0, foam);
	NORMAL_MAP = vec3(ripple * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = mix(0.06, 0.9, foam);
	SPECULAR = 0.5;
}
"""
const GRASS_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp(VERTEX.y / 0.7, 0.0, 1.0);
	float w = sin(TIME * 1.7 + wp.x * 0.45 + wp.z * 0.37) + 0.5 * sin(TIME * 3.1 + wp.x * 0.9);
	VERTEX.x += w * 0.1 * h * h;
	VERTEX.z += w * 0.06 * h * h;
}
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = 1.0; }
"""
const FLOWER_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
varying vec4 tint;
void vertex() {
	tint = INSTANCE_CUSTOM;
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp(VERTEX.y / 0.5, 0.0, 1.0);
	VERTEX.x += sin(TIME * 1.9 + wp.x * 0.5 + wp.z * 0.4) * 0.05 * h * h;
}
void fragment() {
	vec3 c = COLOR.a < 0.5 ? tint.rgb : COLOR.rgb;
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
"""
const FLOWER_COLORS := [Color(0.95, 0.2, 0.25), Color(1.0, 0.55, 0.78), Color(1.0, 0.88, 0.2), Color(0.35, 0.55, 1.0), Color(1.0, 1.0, 0.95), Color(0.7, 0.35, 0.95), Color(1.0, 0.55, 0.15)]

class Job extends RefCounted:
	var kind := "mesh"
	var lod := 1
	var cx := 0
	var cz := 0
	var gen: WorldGen
	var dens := 0.4
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	var grass := PackedFloat32Array()
	var flowers := PackedFloat32Array()
	var task := -1
	func run() -> void:
		if kind == "mesh":
			Terrain.build_arrays(self)
		else:
			Terrain.grass_arrays(self)

var gen: WorldGen
var chunks := {}
var colliders := {}
var chunk_lod := {}
var grass := {}
var pending_mesh := {}
var pending_grass := {}
var _mat: ShaderMaterial
var _gmat: ShaderMaterial
var _fmat: ShaderMaterial
var _grass_mesh: ArrayMesh
var _flower_mesh: ArrayMesh
var water: MeshInstance3D
var view_dist := 130.0

func _noise_tex(size: int, seed_: int, contrast: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		for x in size:
			var v := Util.hash2(x, y, seed_)
			var low := Util.hash2(x / 3, y / 3, seed_ + 7)
			img.set_pixel(x, y, Color.from_hsv(0.0, 0.0, clampf(0.5 + (v - 0.5) * contrast + (low - 0.5) * contrast * 0.8, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

## Textura do chão: usa a importada; se ainda não foi importada (editor/testes), lê o arquivo direto.
func _ground_tex(nm: String) -> Texture2D:
	var path := "res://assets/texturas_chao/%s.jpg" % nm
	if ResourceLoader.exists(path):
		var t0 := load(path) as Texture2D
		if t0 != null:
			return t0
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null:
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null

func _shader_mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func setup(g: WorldGen) -> void:
	gen = g
	# texturas reais do chão (grama, terra, pedra, neve) só nos modos Leve, Médio e Alto; Batata e Muito leve ficam sem
	var q := str(GameSession.settings.quality)
	var use_tex := q == "alto" or q == "medio" or q == "leve"
	for tn in ["grama", "terra", "pedra", "neve"]:
		if _ground_tex(tn) == null:
			use_tex = false
	var use_lite := (q == "batata" or q == "muito_leve") and _ground_tex("grama") != null and _ground_tex("pedra") != null
	_mat = _shader_mat(SHADER_TEX if use_tex else (SHADER_LITE if use_lite else SHADER))
	if use_lite:
		_mat.set_shader_parameter("tex_grass", _ground_tex("grama"))
		_mat.set_shader_parameter("tex_rock", _ground_tex("pedra"))
	_mat.set_shader_parameter("detail", _noise_tex(32, 5, 0.5))
	if use_tex:
		_mat.set_shader_parameter("tex_grass", _ground_tex("grama"))
		_mat.set_shader_parameter("tex_dirt", _ground_tex("terra"))
		_mat.set_shader_parameter("tex_rock", _ground_tex("pedra"))
		_mat.set_shader_parameter("tex_snow", _ground_tex("neve"))
		_mat.set_shader_parameter("tex_mix", 0.85 if q != "leve" else 0.7)
	var wm: ShaderMaterial
	var na := "res://assets/extras/stylized-water/water_normal_a.png"
	var nb := "res://assets/extras/stylized-water/water_normal_b.png"
	if q == "alto" and ResourceLoader.exists(na) and ResourceLoader.exists(nb):
		wm = _shader_mat(WATER_SHADER_ALTO)
		wm.set_shader_parameter("normal_map_a", load(na))
		wm.set_shader_parameter("normal_map_b", load(nb))
	else:
		wm = _shader_mat(WATER_SHADER)
		wm.set_shader_parameter("noise", _noise_tex(64, 9, 0.9))
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(WorldGen.WORLD * 3.0, WorldGen.WORLD * 3.0)
	water.mesh = pm
	water.material_override = wm
	water.position = Vector3(WorldGen.WORLD * 0.5, WorldGen.WATER_Y, WorldGen.WORLD * 0.5)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var bed := MeshInstance3D.new()
	var bpm := PlaneMesh.new()
	bpm.size = Vector2(WorldGen.WORLD * 3.0, WorldGen.WORLD * 3.0)
	bed.mesh = bpm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.02, 0.14, 0.24)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bed.material_override = bm
	bed.position = Vector3(WorldGen.WORLD * 0.5, -3.4, WorldGen.WORLD * 0.5)
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bed)
	_gmat = _shader_mat(GRASS_SHADER)
	_fmat = _shader_mat(FLOWER_SHADER)
	_grass_mesh = _make_tuft()
	_flower_mesh = _make_flower()

func _mesh_from(verts: PackedVector3Array, cols: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var norms := PackedVector3Array()
	norms.resize(verts.size())
	norms.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## 5 lâminas triangulares por tufo (apenas 5 triângulos).
func _make_tuft() -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var blades := [[0.0, 0.0, 0.42, 0.05, 0.0], [0.1, 0.06, 0.3, 0.045, 1.2], [-0.09, 0.08, 0.36, 0.045, 2.3], [0.04, -0.1, 0.26, 0.04, 3.4], [-0.06, -0.06, 0.38, 0.045, 4.6]]   # capim baixo e claro
	for b in blades:
		var o := verts.size()
		var ang: float = b[4]
		var dx := cos(ang)
		var dz := sin(ang)
		var w: float = b[3]
		verts.append(Vector3(b[0] - dx * w, 0.0, b[1] - dz * w))
		verts.append(Vector3(b[0] + dx * w, 0.0, b[1] + dz * w))
		verts.append(Vector3(b[0] + dz * 0.07, float(b[2]), b[1] - dx * 0.07))
		cols.append(Color(0.34, 0.6, 0.18))
		cols.append(Color(0.34, 0.6, 0.18))
		cols.append(Color(0.6, 0.86, 0.3))
		idx.append_array([o, o + 1, o + 2])
	return _mesh_from(verts, cols, idx)

## Flor: haste verde + cabeça tingível (alfa 0 nos vértices da cabeça).
func _make_flower() -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var stem_c := Color(0.25, 0.6, 0.18, 1.0)
	var head_c := Color(1, 1, 1, 0.0)
	_box_into(verts, cols, idx, Vector3(0, 0.0, 0), Vector3(0.025, 0.4, 0.025), stem_c)
	_box_into(verts, cols, idx, Vector3(0, 0.38, 0), Vector3(0.09, 0.07, 0.09), head_c)
	_box_into(verts, cols, idx, Vector3(0, 0.44, 0), Vector3(0.05, 0.05, 0.05), head_c)
	_box_into(verts, cols, idx, Vector3(0, 0.15, 0), Vector3(0.1, 0.02, 0.03), stem_c)
	return _mesh_from(verts, cols, idx)

func _box_into(verts: PackedVector3Array, cols: PackedColorArray, idx: PackedInt32Array, base: Vector3, sz: Vector3, col: Color) -> void:
	var o := verts.size()
	var hx := sz.x
	var hz := sz.z
	for p in [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]:
		verts.append(base + p)
		cols.append(col)
	for p in [Vector3(-hx, sz.y, -hz), Vector3(hx, sz.y, -hz), Vector3(hx, sz.y, hz), Vector3(-hx, sz.y, hz)]:
		verts.append(base + p)
		cols.append(col)
	for i in 4:
		var j := (i + 1) % 4
		idx.append_array([o + i, o + j, o + 4 + j, o + i, o + 4 + j, o + 4 + i])
	idx.append_array([o + 4, o + 5, o + 6, o + 4, o + 6, o + 7])

# ---------------------------------------------------------------- jobs (rodam em thread)
static func _base_col(b: int, h: float) -> Color:
	var c: Color = WorldGen.BIOME_COL[b]
	if b == WorldGen.Biome.SEA:
		return c.lerp(Color(0.03, 0.14, 0.24), clampf(-h / 4.0, 0.0, 0.95))
	if b == WorldGen.Biome.FOREST or b == WorldGen.Biome.PLATEAU:
		c = c * (1.0 - clampf((h - 6.0) * 0.01, 0.0, 0.15))
	return c

static func _vcol(gen: WorldGen, gi: int, gj: int, h: float, nrm: Vector3) -> Color:
	var N := WorldGen.N
	var acc := Color(0, 0, 0, 0)
	for o in [[-1, -1], [0, -1], [-1, 0], [0, 0]]:
		var ci := clampi(gi + o[0], 0, N - 1)
		var cj := clampi(gj + o[1], 0, N - 1)
		var k := cj * N + ci
		var bk := _base_col(gen.bio[k], gen.hgt[k])
		if gen.bio[k] == WorldGen.Biome.PLATEAU and ci < 340 and cj >= N / 2:
			bk = bk.lerp(Color(0.74, 0.66, 0.46), 0.75)   # chão claro de calcário do cânion da Valguero (fotos 22/29/120/124); o vale laranja (foto 88) não é dela
		if gen.bio[k] == WorldGen.Biome.PLATEAU and ci >= N / 2 and cj >= N / 2:
			bk = bk.lerp(Color(0.76, 0.46, 0.24), 0.8)   # deserto laranja da Ragnarok (fotos 88/113)
		acc += bk
	var c := Color(acc.r * 0.25, acc.g * 0.25, acc.b * 0.25, 1.0)
	var bc := gen.bio[clampi(gj, 0, N - 1) * N + clampi(gi, 0, N - 1)]
	if bc != WorldGen.Biome.SEA and bc != WorldGen.Biome.BEACH and bc != WorldGen.Biome.SWAMP:
		var steep := smoothstep(0.26, 0.5, 1.0 - nrm.y)
		var rv := 0.88 + 0.24 * Util.hash2(gi / 3, gj / 3, 11)
		c = c.lerp(Color(0.5 * rv, 0.47 * rv, 0.46 * rv), steep)
		var snow := smoothstep(27.0, 36.0, h + 3.0 * Util.hash2(gi / 5, gj / 5, 17))
		if float(gj) * WorldGen.CELL > 1960.0 and float(gi) * WorldGen.CELL < 780.0:
			snow = 0.0   # mesas do cânion da Valguero são altas mas não têm neve
		if gen.bio[gj * N + gi] == WorldGen.Biome.PLATEAU and gi >= N / 2 and gj >= N / 2:
			snow = 0.0   # mesas do deserto da Ragnarok também
		var bb: int = gen.bio[gj * N + gi]
		if bb == WorldGen.Biome.VOLCANIC or bb == WorldGen.Biome.LAVA:
			snow = 0.0   # vulcão é rocha escura, sem neve
		if bb == WorldGen.Biome.REDWOOD:   # folhas secas e terra no chão da Redwood
			snow = 0.0
			var fs := Util.hash2(gi / 2, gj / 2, 31)
			if fs > 0.62:
				c = c.lerp(Color(0.62, 0.4, 0.16), 0.55)
			elif fs < 0.22:
				c = c.darkened(0.28)
		if bb == WorldGen.Biome.LAVA:
			c = Color(1.0, 0.36, 0.04)
		if snow > 0.0:
			c = c.lerp(Color(0.82, 0.86, 0.93), snow * (1.0 - steep * 0.55))
	return Color(minf(c.r * 1.06, 1.0), minf(c.g * 1.06, 1.0), minf(c.b * 1.06, 1.0), 1.0)

## Malha suave do chunk. lod 1/2/4 = passo de vértices (chunks distantes são mais leves). Saias escondem frestas entre LODs.
static func build_arrays(job: Job) -> void:
	var gen := job.gen
	var n := WorldGen.CHUNK_CELLS
	var s := job.lod
	var m := n / s
	var VN := WorldGen.VN
	var cell := WorldGen.CELL
	var i0 := job.cx * n
	var j0 := job.cz * n
	var vs := job.vs
	var ns := job.ns
	var cs := job.cs
	var ix := job.ix
	var w := m + 1
	for j in w:
		for i in w:
			var gi := i0 + i * s
			var gj := j0 + j * s
			var h := gen.vh[gj * VN + gi]
			var hl := gen.vh[gj * VN + maxi(gi - s, 0)]
			var hr := gen.vh[gj * VN + mini(gi + s, VN - 1)]
			var hu := gen.vh[maxi(gj - s, 0) * VN + gi]
			var hd := gen.vh[mini(gj + s, VN - 1) * VN + gi]
			var nrm := Vector3(hl - hr, 2.0 * cell * s, hu - hd).normalized()
			vs.append(Vector3(gi * cell, h, gj * cell))
			ns.append(nrm)
			cs.append(_vcol(gen, gi, gj, h, nrm))
	var any := false
	for j in m:
		for i in m:
			var a := j * w + i
			var b := a + 1
			var d := a + w
			var c := d + 1
			if maxf(maxf(vs[a].y, vs[b].y), maxf(vs[c].y, vs[d].y)) <= -3.35:
				continue
			any = true
			ix.append_array([a, b, c, a, c, d])
	if not any:
		vs.clear()
		ns.clear()
		cs.clear()
		ix.clear()
		return
	if s > 1:
		var edges := []
		for i in m:
			edges.append([i, i + 1, 0])
			edges.append([(m * w) + i, (m * w) + i + 1, 1])
			edges.append([i * w, (i + 1) * w, 2])
			edges.append([i * w + m, (i + 1) * w + m, 3])
		for e in edges:
			var p1: int = e[0]
			var p2: int = e[1]
			if maxf(vs[p1].y, vs[p2].y) <= -3.3:
				continue
			var o := vs.size()
			vs.append(vs[p1])
			vs.append(vs[p2])
			vs.append(vs[p2] - Vector3(0, 2.5 * s, 0))
			vs.append(vs[p1] - Vector3(0, 2.5 * s, 0))
			for q in 4:
				ns.append(Vector3.UP)
			cs.append(cs[p1])
			cs.append(cs[p2])
			cs.append(cs[p2])
			cs.append(cs[p1])
			ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3, o, o + 2, o + 1, o, o + 3, o + 2])

static func grass_arrays(job: Job) -> void:
	var gen := job.gen
	var count := int(WorldGen.CHUNK_SIZE * WorldGen.CHUNK_SIZE * job.dens * 1.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = job.cx * 7919 + job.cz * 104729 + 3
	var ox := job.cx * WorldGen.CHUNK_CELLS * WorldGen.CELL
	var oz := job.cz * WorldGen.CHUNK_CELLS * WorldGen.CELL
	for i in count:
		var x := ox + rng.randf() * WorldGen.CHUNK_SIZE
		var z := oz + rng.randf() * WorldGen.CHUNK_SIZE
		var b := gen.biome_at(x, z)
		if b != WorldGen.Biome.FOREST and b != WorldGen.Biome.PLATEAU and b != WorldGen.Biome.SWAMP:
			continue
		if b == WorldGen.Biome.PLATEAU and x >= 1750.0 and x < 2250.0 and z >= 150.0 and z < 1150.0:
			continue   # Fjordur: chão dourado sem capim verde
		var h := gen.height_at(x, z)
		if h < 0.4 or gen.slope_at(x, z) > 0.8:
			continue
		var s := rng.randf_range(0.8, 1.5)
		var tone := rng.randf_range(0.85, 1.2)
		if b == WorldGen.Biome.PLATEAU:
			tone = -tone
		job.grass.append_array([x, h, z, rng.randf() * TAU, s, s * rng.randf_range(0.8, 1.5), tone])
	var fc := int(WorldGen.CHUNK_SIZE * WorldGen.CHUNK_SIZE * job.dens * 0.05)   # flores são RARAS e só em manchas (antes pesavam o jogo)
	for i in fc:
		var x := ox + rng.randf() * WorldGen.CHUNK_SIZE
		var z := oz + rng.randf() * WorldGen.CHUNK_SIZE
		var b := gen.biome_at(x, z)
		if b != WorldGen.Biome.FOREST and b != WorldGen.Biome.PLATEAU:
			continue
		if Util.hash2(int(x / 11.0), int(z / 11.0), 4242) < 0.85:
			continue   # só em ~15% dos lugares
		var h := gen.height_at(x, z)
		if h < 0.6 or gen.slope_at(x, z) > 0.6:
			continue
		job.flowers.append_array([x, h, z, rng.randf() * TAU, rng.randf_range(0.8, 1.5), float(rng.randi() % 7)])

# ---------------------------------------------------------------- controle de jobs
func _start_job(kind: String, k: Vector2i, lod: int = 1) -> void:
	var j := Job.new()
	j.lod = lod
	j.kind = kind
	j.cx = k.x
	j.cz = k.y
	j.gen = gen
	j.dens = float(GameSession.settings.grass)
	j.task = WorkerThreadPool.add_task(j.run, false, "terrain_%s" % kind)
	if kind == "mesh":
		pending_mesh[k] = j
	else:
		pending_grass[k] = j

func _collect(max_n: int) -> int:
	var done := 0
	for k in pending_mesh.keys():
		if done >= max_n:
			break
		var j: Job = pending_mesh[k]
		if WorkerThreadPool.is_task_completed(j.task):
			WorkerThreadPool.wait_for_task_completion(j.task)
			pending_mesh.erase(k)
			_finish_mesh(j)
			done += 1
	for k in pending_grass.keys():
		if done >= max_n + 1:
			break
		var j: Job = pending_grass[k]
		if WorkerThreadPool.is_task_completed(j.task):
			WorkerThreadPool.wait_for_task_completion(j.task)
			pending_grass.erase(k)
			_finish_grass(j)
			done += 1
	return done

func _finish_mesh(j: Job) -> void:
	var k := Vector2i(j.cx, j.cz)
	var old = chunks.get(k, null)
	if old != null and is_instance_valid(old):
		old.queue_free()
	chunk_lod[k] = j.lod
	if j.vs.size() == 0:
		chunks[k] = null
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = j.vs
	arr[Mesh.ARRAY_NORMAL] = j.ns
	arr[Mesh.ARRAY_COLOR] = j.cs
	arr[Mesh.ARRAY_INDEX] = j.ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat
	mi.name = "chunk_%d_%d" % [j.cx, j.cz]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if j.lod > 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	chunks[k] = mi

func _finish_grass(j: Job) -> void:
	var k := Vector2i(j.cx, j.cz)
	var list := []
	var n := j.grass.size() / 7
	if n > 0:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _grass_mesh
		mm.instance_count = n
		for i in n:
			var o := i * 7
			var tone := absf(j.grass[o + 6])
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, j.grass[o + 3]).scaled(Vector3(j.grass[o + 4], j.grass[o + 5], j.grass[o + 4])), Vector3(j.grass[o], j.grass[o + 1], j.grass[o + 2])))
			mm.set_instance_color(i, Color(tone * 1.25, tone * 1.05, tone * 0.6) if j.grass[o + 6] < 0.0 else Color(tone, tone, tone))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _gmat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		list.append(mmi)
	var fn := j.flowers.size() / 6
	if fn > 0:
		var fm := MultiMesh.new()
		fm.transform_format = MultiMesh.TRANSFORM_3D
		fm.use_custom_data = true
		fm.mesh = _flower_mesh
		fm.instance_count = fn
		for i in fn:
			var o := i * 6
			var s: float = j.flowers[o + 4]
			fm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, j.flowers[o + 3]).scaled(Vector3(s, s, s)), Vector3(j.flowers[o], j.flowers[o + 1], j.flowers[o + 2])))
			fm.set_instance_custom_data(i, FLOWER_COLORS[int(j.flowers[o + 5])])
		var fi := MultiMeshInstance3D.new()
		fi.multimesh = fm
		fi.material_override = _fmat
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fi)
		list.append(fi)
	grass[k] = list

func _collision_for(cx: int, cz: int) -> void:
	## Colisão = a mesma malha suave do chunk (lod 1), incluindo o fundo do mar: nada de blocos invisíveis.
	var n := WorldGen.CHUNK_CELLS
	var VN := WorldGen.VN
	var cell := WorldGen.CELL
	var faces := PackedVector3Array()
	for j in n:
		for i in n:
			var gi := cx * n + i
			var gj := cz * n + j
			var k := gj * VN + gi
			var p00 := Vector3(gi * cell, gen.vh[k], gj * cell)
			var p10 := Vector3((gi + 1) * cell, gen.vh[k + 1], gj * cell)
			var p01 := Vector3(gi * cell, gen.vh[k + VN], (gj + 1) * cell)
			var p11 := Vector3((gi + 1) * cell, gen.vh[k + VN + 1], (gj + 1) * cell)
			faces.append_array([p00, p10, p11, p00, p11, p01])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	colliders[Vector2i(cx, cz)] = body

func pending_count() -> int:
	return pending_mesh.size() + pending_grass.size()

## Mantém chunks (malha, grama) e colisões ao redor de "centers". Retorna atividade (>0 = ainda trabalhando).
func update_view(centers: Array, collide_centers: Array, budget: int = 2) -> int:
	var act := _collect(budget)
	var cs := WorldGen.CHUNK_SIZE
	var gr := int(GameSession.settings.view_chunks)
	var vr := int(ceil(view_dist / cs)) + 1
	var want := {}
	for c in centers:
		var cc := Vector2i(int(c.x / cs), int(c.z / cs))
		for dz in range(-vr, vr + 1):
			for dx in range(-vr, vr + 1):
				var k := cc + Vector2i(dx, dz)
				if k.x < 0 or k.y < 0 or k.x >= WorldGen.CHUNKS or k.y >= WorldGen.CHUNKS:
					continue
				if Vector2(dx, dz).length() <= vr:
					want[k] = true
	var keys := want.keys()
	keys.sort_custom(func(a, b): return _dist_to(a, centers) < _dist_to(b, centers))
	for k in keys:
		if pending_mesh.size() >= 3:
			break
		var want_lod := _lod_of(k, centers)
		if not pending_mesh.has(k) and (not chunks.has(k) or int(chunk_lod.get(k, want_lod)) != want_lod):
			_start_job("mesh", k, want_lod)
	for k in chunks.keys():
		if not want.has(k) and _dist_to(k, centers) > vr + 2:
			if chunks[k] != null:
				chunks[k].queue_free()
			chunks.erase(k)
			chunk_lod.erase(k)
	var gwant := {}
	for c in centers:
		var cc := Vector2i(int(c.x / cs), int(c.z / cs))
		for dz in range(-gr, gr + 1):
			for dx in range(-gr, gr + 1):
				gwant[cc + Vector2i(dx, dz)] = true
	if float(GameSession.settings.grass) > 0.01:
		for k in gwant.keys():
			if pending_grass.size() >= 2:
				break
			if k.x >= 0 and k.y >= 0 and k.x < WorldGen.CHUNKS and k.y < WorldGen.CHUNKS and not grass.has(k) and not pending_grass.has(k):
				_start_job("grass", k)
	for k in grass.keys():
		if not gwant.has(k):
			for n in grass[k]:
				n.queue_free()
			grass.erase(k)
	# colisão: o chunk do jogador é imediato; vizinhos 1 por chamada
	var made := 0
	for c in collide_centers:
		var cc := Vector2i(int(c.x / cs), int(c.z / cs))
		if cc.x >= 0 and cc.y >= 0 and cc.x < WorldGen.CHUNKS and cc.y < WorldGen.CHUNKS and not colliders.has(cc):
			_collision_for(cc.x, cc.y)
			act += 1
	var cwant := {}
	for c in collide_centers:
		var cc := Vector2i(int(c.x / cs), int(c.z / cs))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var k := cc + Vector2i(dx, dz)
				if k.x >= 0 and k.y >= 0 and k.x < WorldGen.CHUNKS and k.y < WorldGen.CHUNKS:
					cwant[k] = true
	for k in cwant.keys():
		if made >= (1 if budget < 20 else 9):
			break
		if not colliders.has(k):
			_collision_for(k.x, k.y)
			made += 1
			act += 1
	for k in colliders.keys():
		if not cwant.has(k):
			colliders[k].queue_free()
			colliders.erase(k)
	return act + pending_count()

func _lod_of(k: Vector2i, centers: Array) -> int:
	var d := _dist_to(k, centers)
	var cur := int(chunk_lod.get(k, 0))
	var l1 := 2.6 if cur != 1 else 3.2
	var l2 := 5.2 if cur != 2 else 6.2
	var lq := float(GameSession.settings.get("lod_bias", 1.0))
	d *= lq
	return 1 if d <= l1 else (2 if d <= l2 else 4)

func _dist_to(k: Vector2i, centers: Array) -> float:
	var best := 1e9
	var cs := WorldGen.CHUNK_SIZE
	for c in centers:
		best = minf(best, Vector2((k.x + 0.5) * cs - c.x, (k.y + 0.5) * cs - c.z).length() / cs)
	return best

func has_collision_at(p: Vector3) -> bool:
	var cs := WorldGen.CHUNK_SIZE
	return colliders.has(Vector2i(int(p.x / cs), int(p.z / cs)))
