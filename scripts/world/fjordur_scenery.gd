extends Node3D
## Construções da Fjordur (fotos 4, 40, 53, 89, 111): castelos, ponte de pedra em arcos, forte e vila.
## Cada uma é UMA malha só (1 desenho), com colisão de caixas e sumindo ao longe.
## [tipo, x, z, giro] - posições também usadas pelo world_gen para não nascer árvore dentro.
const SITES := [["ponte", 2436.0, 644.0, 2.356], ["castelo", 2400.0, 224.0, 0.0], ["castelo", 2404.0, 400.0, 1.2], ["forte", 1940.0, 992.0, 0.0], ["vila", 2053.0, 312.0, 0.0]]
const STONE := Color(0.46, 0.43, 0.38)
const DARK := Color(0.32, 0.3, 0.27)
const WOOD := Color(0.42, 0.27, 0.15)
const ROOF := Color(0.55, 0.18, 0.13)
const SLATE := Color(0.22, 0.27, 0.36)

var _st: SurfaceTool
var _body: StaticBody3D
var built := 0

func setup(g: WorldGen) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	for s in SITES:
		var root := Node3D.new()
		var x: float = s[1]
		var z: float = s[2]
		root.position = Vector3(x, g.height_at(x, z), z)
		root.rotation.y = s[3]
		add_child(root)
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_body = StaticBody3D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		root.add_child(_body)
		match str(s[0]):
			"castelo": _castle()
			"ponte": _castle()
			"forte": _fort()
			"vila": _village()
		_st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = _st.commit()
		mi.material_override = mat
		mi.visibility_range_end = 420.0
		root.add_child(mi)
		built += 1
		if str(s[0]) == "ponte":
			_bridge(g, Vector2(x, z), mat)
	_extras(g, mat)

## Detalhes das fotos: cristais de gelo (101), lago congelado (112), cristal flutuante (32, 86),
## ruína dourada (36), torre de vigia (86) e colunas de rocha (103). Uma malha cada.
var extras: Dictionary = {}
func _flat(g: WorldGen, x: float, z: float) -> Vector3:
	var best := Vector3(x, maxf(g.height_at(x, z), 1.0), z)
	var bs := 1e9
	for ox in range(-32, 33, 8):
		for oz in range(-32, 33, 8):
			var h := g.height_at(x + ox, z + oz)
			var s := g.slope_at(x + ox, z + oz) * 40.0 + Vector2(ox, oz).length() * 0.2
			if h > 1.5 and s < bs:
				bs = s
				best = Vector3(x + ox, h, z + oz)
	return best

func _spike(c: Vector3, r: float, h: float, lean: Vector3, col: Color) -> void:
	var tip := c + Vector3(0, h, 0) + lean
	for k in 5:
		var a0 := TAU * k / 5.0
		var a1 := TAU * (k + 1) / 5.0
		_quad(c + Vector3(cos(a0) * r, -0.5, sin(a0) * r), tip, tip, c + Vector3(cos(a1) * r, -0.5, sin(a1) * r), col.darkened(0.25 * float(k % 2)))

func _extras(g: WorldGen, mat: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for e in [["gelo", 1985.0, 870.0], ["lago_gelado", 1900.0, 830.0], ["cristal", 2330.0, 500.0], ["ruina", 2290.0, 560.0], ["torre", 2545.0, 560.0], ["colunas", 2180.0, 260.0]]:
		var p := _flat(g, e[1], e[2])
		var root := Node3D.new()
		root.position = p
		add_child(root)
		extras[e[0]] = p
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_body = StaticBody3D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		root.add_child(_body)
		match str(e[0]):
			"gelo":
				for k in 26:
					var o := Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-16, 16))
					o.y = g.height_at(p.x + o.x, p.z + o.z) - p.y
					_spike(o, rng.randf_range(0.6, 1.8), rng.randf_range(2.5, 9.0), Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), Color(0.55, 0.8, 1.0))
			"lago_gelado":
				for ring in [[15.0, 0.25, Color(0.9, 0.95, 1.0)], [11.0, 0.4, Color(0.2, 0.8, 0.85)]]:
					for k in 18:
						var a0 := TAU * k / 18.0
						var a1 := TAU * (k + 1) / 18.0
						var r0: float = ring[0] * (1.0 + 0.18 * sin(a0 * 3.0))
						var r1: float = ring[0] * (1.0 + 0.18 * sin(a1 * 3.0))
						var v0 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
						var v1 := Vector3(cos(a1) * r1, 0, sin(a1) * r1)
						v0.y = maxf(g.height_at(p.x + v0.x, p.z + v0.z) - p.y, 0.0) + ring[1]
						v1.y = maxf(g.height_at(p.x + v1.x, p.z + v1.z) - p.y, 0.0) + ring[1]
						_quad(Vector3(0, ring[1], 0), v0, v1, Vector3(0, ring[1], 0), ring[2])
			"cristal":
				_spike(Vector3(0, 75, 0), 6.0, 26.0, Vector3.ZERO, Color(0.45, 0.75, 1.0))
				_spike(Vector3(0, 75, 0), 6.0, -18.0, Vector3.ZERO, Color(0.3, 0.55, 0.9))
			"ruina":
				var gold := Color(0.68, 0.55, 0.3)
				for k in 6:
					_box(Vector3(-15.0 + k * 6.0, -3.0, 0), Vector3(1.8, 9.0 + rng.randf_range(0.0, 4.0), 1.8), gold)
				_box(Vector3(-6, 8.0, 0), Vector3(20.0, 1.4, 2.4), gold.darkened(0.15), false)
				for k in 4:
					_box(Vector3(-12.0 + k * 7.0, -1.0, 7.0), Vector3(5.0, 2.5 + k, 2.0), gold.darkened(0.25))
			"torre":
				_tower(Vector3.ZERO, 2.6, 22.0, ROOF)
			"colunas":
				for k in 40:
					var o := Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-6, 6))
					var h := 4.0 + 12.0 * (1.0 - absf(o.x) / 12.0) + rng.randf_range(-2, 2)
					_box(o + Vector3(0, -3, 0), Vector3(2.2, h, 2.2), Color(0.26, 0.27, 0.3).lightened(rng.randf_range(0.0, 0.15)))
		_st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = _st.commit()
		mi.material_override = mat
		mi.visibility_range_end = 600.0 if str(e[0]) == "cristal" else 350.0
		root.add_child(mi)

## Só desenha as construções e cachoeiras da ilha em que o jogador está.
var _quad_t := 0.0
var _quad_now := Vector2i(-1, -1)
func _island_of(p: Vector3) -> Vector2i:
	return Vector2i(int(p.x > 1460.0), int(p.z > 1320.0))

func _process(dt: float) -> void:
	_quad_t -= dt
	var cam := get_viewport().get_camera_3d()
	if _quad_t > 0.0 or cam == null or cam.global_position.y < -100.0:
		return
	_quad_t = 0.5
	var q := _island_of(cam.global_position)
	if q == _quad_now:
		return
	_quad_now = q
	var w := get_parent()
	visible = q == Vector2i(1, 0)
	var vs: Node3D = w.get("valguero_scenery")
	if vs != null:
		for c in vs.get_children():
			if c is Node3D:
				var at: Vector3 = c.global_position
				if c is VisualInstance3D:
					at = c.global_transform * c.get_aabb().get_center()
				c.visible = _island_of(at) == q

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for p in [a, b, c, a, c, d]:
		_st.set_color(col)
		_st.add_vertex(p)

## caixa com base em c (centro do chão dela)
func _box(c: Vector3, s: Vector3, col: Color, solid: bool = true) -> void:
	var h := s * 0.5
	var p := func(sx: float, sy: float, sz: float) -> Vector3:
		return c + Vector3(h.x * sx, h.y + h.y * sy, h.z * sz)
	_quad(p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, -1, 1), col)
	_quad(p.call(1, -1, -1), p.call(1, 1, -1), p.call(-1, 1, -1), p.call(-1, -1, -1), col.darkened(0.15))
	_quad(p.call(1, -1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(1, -1, -1), col.darkened(0.08))
	_quad(p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(-1, 1, 1), p.call(-1, -1, 1), col.darkened(0.22))
	_quad(p.call(-1, 1, 1), p.call(-1, 1, -1), p.call(1, 1, -1), p.call(1, 1, 1), col.lightened(0.08))
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		cs.position = c + Vector3(0, h.y, 0)
		_body.add_child(cs)

## telhado em ponta (4 ou 8 lados)
func _cone(c: Vector3, r: float, hgt: float, col: Color, n: int = 8) -> void:
	for k in n:
		var a0 := TAU * k / n + PI / n
		var a1 := TAU * (k + 1) / n + PI / n
		var tip := c + Vector3(0, hgt, 0)
		_quad(c + Vector3(cos(a0) * r, 0, sin(a0) * r), tip, tip, c + Vector3(cos(a1) * r, 0, sin(a1) * r), col if k % 2 == 0 else col.darkened(0.18))

func _wall(c: Vector3, len_: float, hgt: float, along_x: bool, col: Color = STONE) -> void:
	_box(c, Vector3(len_, hgt, 1.4) if along_x else Vector3(1.4, hgt, len_), col)
	var n := int(len_ / 2.2)
	for k in n:
		var o := -len_ * 0.5 + 1.1 + k * 2.2
		_box(c + (Vector3(o, hgt, 0) if along_x else Vector3(0, hgt, o)), Vector3(1.1, 0.9, 1.1), col, false)

func _tower(p: Vector3, r: float, hgt: float, roof: Color) -> void:
	_box(p + Vector3(0, -6, 0), Vector3(r * 2, hgt + 6, r * 2), STONE)
	_box(p + Vector3(0, hgt, 0), Vector3(r * 2.4, 1.0, r * 2.4), DARK, false)
	_cone(p + Vector3(0, hgt + 1.0, 0), r * 1.7, r * 2.4, roof, 4 if r > 3.0 else 8)
	for k in 3:
		_box(p + Vector3(0, 3.0 + k * hgt / 4.0, r + 0.05), Vector3(0.6, 1.3, 0.1), Color(0.08, 0.07, 0.1), false)

func _castle() -> void:
	for x in [-11.0, 11.0]:
		for z in [-11.0, 11.0]:
			_tower(Vector3(x, 0, z), 2.4, 13.0, SLATE)
	_wall(Vector3(0, -4, -11), 20.0, 11.0, true)
	_wall(Vector3(-11, -4, 0), 20.0, 11.0, false)
	_wall(Vector3(11, -4, 0), 20.0, 11.0, false)
	for x in [-6.5, 6.5]:   # frente com portão aberto
		_wall(Vector3(x, -4, 11), 7.0, 11.0, true)
	_box(Vector3(0, 5.0, 11), Vector3(6.0, 2.4, 1.6), STONE)
	_tower(Vector3(0, 0, -5), 4.5, 19.0, SLATE)   # torre principal

## Ponte de pedra em arcos: procura, perto do castelo, o trecho de água mais curto de margem a margem.
var bridge_ends: Array = []
func _bridge(g: WorldGen, center: Vector2, mat: Material) -> void:
	var best_len := 999.0
	var best: Array = []
	for ox in range(-48, 49, 8):
		for oz in range(-48, 49, 8):
			var a := center + Vector2(ox, oz)
			var ha := g.height_at(a.x, a.y)
			if ha < 0.6 or ha > 6.0:
				continue
			for k in 16:
				var d := Vector2.from_angle(TAU * k / 16.0)
				var wet := 0
				for r in range(4, 80, 4):
					var h := g.height_at(a.x + d.x * r, a.y + d.y * r)
					if h < -0.3:
						wet += 4
					elif h > 0.6:
						var score := float(r) + a.distance_to(center) * 0.3
						if wet >= 16 and h < 6.0 and score < best_len:
							best_len = score
							best = [a, a + d * float(r)]
						break
	if best.is_empty():
		return
	var p0: Vector2 = best[0]
	var p1: Vector2 = best[1]
	var span := p0.distance_to(p1)
	var deck := maxf(g.height_at(p0.x, p0.y), g.height_at(p1.x, p1.y)) + 0.4
	var root := Node3D.new()
	root.position = Vector3(p0.x, 0, p0.y)
	root.rotation.y = atan2(p1.x - p0.x, p1.y - p0.y)
	add_child(root)
	bridge_ends = [p0, p1, deck]
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	root.add_child(_body)
	_box(Vector3(0, deck - 0.8, span * 0.5), Vector3(5.0, 0.8, span + 6.0), STONE)
	for sx in [-2.4, 2.4]:
		_box(Vector3(sx, deck, span * 0.5), Vector3(0.4, 1.0, span + 6.0), DARK)
	for k in int(span / 8.0) + 1:
		var z := k * 8.0
		_box(Vector3(0, -5.0, z), Vector3(4.6, deck + 4.2, 1.6), DARK)
		if z + 4.0 < span:
			for j in [[1.4, 1.6, 1.4], [2.8, 0.8, 1.6], [5.2, 0.8, 1.6], [6.6, 1.6, 1.4]]:   # arco
				_box(Vector3(0, deck - 0.8 - j[1], z + j[0]), Vector3(4.6, j[1], j[2]), STONE.darkened(0.1), false)
	for e in [[-4.5, p0], [span + 4.5, p1]]:   # degraus até o chão
		var gy: float = g.height_at(e[1].x, e[1].y)
		var n := int(ceil((deck - gy) / 0.35))
		for i in n:
			var dirz := -1.0 if e[0] < 0.0 else 1.0
			_box(Vector3(0, gy - 1.0, e[0] - dirz * 1.5 + dirz * i * 0.7), Vector3(5.0, deck - gy - i * 0.35 + 1.0, 0.7), STONE)
	_st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	mi.material_override = mat
	mi.visibility_range_end = 420.0
	root.add_child(mi)

func _fort() -> void:
	for x in [-14.0, 0.0, 14.0]:
		_tower(Vector3(x, 0, -10), 2.2, 8.0, ROOF)
	for x in [-14.0, 14.0]:
		_tower(Vector3(x, 0, 10), 2.2, 8.0, ROOF)
		_wall(Vector3(x, -3, 0), 17.0, 8.0, false, DARK)
	_wall(Vector3(0, -3, -10), 26.0, 8.0, true, DARK)
	for x in [-8.5, 8.5]:
		_wall(Vector3(x, -3, 10), 9.0, 8.0, true, DARK)
		_box(Vector3(x * 0.5, 1.0, 10.8), Vector3(1.2, 3.6, 0.1), Color(0.75, 0.08, 0.06), false)   # bandeiras

func _village() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4089
	for p in [Vector2(-11, -7), Vector2(0, -12), Vector2(11, -6), Vector2(-12, 7), Vector2(3, 8), Vector2(13, 9)]:
		var w := rng.randf_range(4.5, 6.0)
		_box(Vector3(p.x, -2.0, p.y), Vector3(w, 5.0, w * 0.85), WOOD.lightened(rng.randf_range(0.0, 0.2)))
		_cone(Vector3(p.x, 3.0, p.y), w * 0.85, 3.6, ROOF.darkened(rng.randf_range(0.0, 0.3)), 4)
		_box(Vector3(p.x, 0.0, p.y + w * 0.43), Vector3(1.2, 2.1, 0.1), Color(0.14, 0.09, 0.05), false)
