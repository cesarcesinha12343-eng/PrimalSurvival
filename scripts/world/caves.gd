class_name Caves
extends Node3D
## Cavernas com salas subterrâneas (entre pela entrada, saia pelo portal azul) e lugares secretos com tesouros.

var w: World
var rooms: Array = []
var inside := -1
var _cd := 0.0
var _found := {}
var secrets: Array = []
var _mat_u: StandardMaterial3D

const SECRET_SPOTS := [Vector2(110, 610), Vector2(890, 570), Vector2(70, 330), Vector2(940, 380), Vector2(710, 45), Vector2(290, 55), Vector2(515, 985), Vector2(60, 880), Vector2(955, 880), Vector2(480, 330)]

func setup(world: World, restored: bool) -> void:
	w = world
	_mat_u = StandardMaterial3D.new()
	_mat_u.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_u.vertex_color_use_as_albedo = true
	_mat_u.vertex_color_is_srgb = true
	_mat_u.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ents: Array = []
	for c in WorldGen.ZONES["CAVERNA"][2]:
		ents.append([Vector2(c.x, c.y), 1])
	for c in WorldGen.ZONES["CAVERNA_TEK"][2]:
		ents.append([Vector2(c.x, c.y), 2])
	for i in ents.size():
		var p: Vector2 = ents[i][0]
		_build_room(i, Vector3(p.x, w.gen.height_at(p.x, p.y), p.y), int(ents[i][1]), restored)
	if not restored:
		for s in SECRET_SPOTS:
			var q := _land_near(s)
			if q.x >= 0.0:
				secrets.append(q)
				w._make_container("crate", "Tesouro secreto", q, _secret_loot(), -1.0)
	else:
		for s in SECRET_SPOTS:
			var q2 := _land_near(s)
			if q2.x >= 0.0:
				secrets.append(q2)

func _land_near(c: Vector2) -> Vector3:
	for r in [0.0, 12.0, 24.0, 40.0, 60.0]:
		for k in 8:
			var a := TAU * float(k) / 8.0
			var x := clampf(c.x + cos(a) * r, 10.0, WorldGen.WORLD - 10.0)
			var z := clampf(c.y + sin(a) * r, 10.0, WorldGen.WORLD - 10.0)
			var h := w.gen.height_at(x, z)
			if h > 1.2 and w.gen.slope_at(x, z) < 0.5:
				return Vector3(x, h, z)
	return Vector3(-1, -1, -1)

func _secret_loot() -> Dictionary:
	var loot := {"flecha_narc": 10, "bandagem": 5, "corda": 4, "narcobaga": 8, "cantil_agua": 2, "carne_seca": 5, "tocha": 1}
	var rare := ["luneta", "sela_simples", "peito_couro", "cap_couro", "calca_couro", "bota_couro", "arco", "lanca"]
	loot[rare[w.rng.randi() % rare.size()]] = 1
	return loot

func _quad(b: SmoothProps.B, a: Vector3, bb: Vector3, c: Vector3, d: Vector3, col: Color, nrm: Vector3) -> void:
	var o := b.v.size()
	for p in [a, bb, c, d]:
		b.v.append(p)
		b.n.append(nrm)
		b.c.append(col)
	b.i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

func _build_room(i: int, ent: Vector3, tier: int, restored: bool) -> void:
	var org := Vector3(ent.x, -150.0, ent.z)
	var hx := 15.0
	var hy := 9.0
	var b := SmoothProps.B.new()
	var floor_c := Color(0.36, 0.33, 0.3)
	var wall_c := Color(0.27, 0.25, 0.25)
	var ceil_c := Color(0.15, 0.14, 0.15)
	_quad(b, org + Vector3(-hx, 0, -hx), org + Vector3(hx, 0, -hx), org + Vector3(hx, 0, hx), org + Vector3(-hx, 0, hx), floor_c, Vector3.UP)
	_quad(b, org + Vector3(-hx, hy, hx), org + Vector3(hx, hy, hx), org + Vector3(hx, hy, -hx), org + Vector3(-hx, hy, -hx), ceil_c, Vector3.DOWN)
	_quad(b, org + Vector3(-hx, 0, -hx), org + Vector3(-hx, hy, -hx), org + Vector3(hx, hy, -hx), org + Vector3(hx, 0, -hx), wall_c, Vector3.BACK)
	_quad(b, org + Vector3(hx, 0, hx), org + Vector3(hx, hy, hx), org + Vector3(-hx, hy, hx), org + Vector3(-hx, 0, hx), wall_c, Vector3.FORWARD)
	_quad(b, org + Vector3(-hx, 0, hx), org + Vector3(-hx, hy, hx), org + Vector3(-hx, hy, -hx), org + Vector3(-hx, 0, -hx), wall_c, Vector3.RIGHT)
	_quad(b, org + Vector3(hx, 0, -hx), org + Vector3(hx, hy, -hx), org + Vector3(hx, hy, hx), org + Vector3(hx, 0, hx), wall_c, Vector3.LEFT)
	# estalagmites/cristais para dar vida
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	var cr: Color = Color(0.3, 0.9, 1.0) if tier == 1 else Color(1.0, 0.45, 0.9)
	for k in 14:
		var px := rng.randf_range(-hx + 2.0, hx - 2.0)
		var pz := rng.randf_range(-hx + 2.0, hx - 6.0)
		if Vector2(px, pz).length() < 5.0:
			continue
		SmoothProps.cone(b, org + Vector3(px, 0, pz), rng.randf_range(0.5, 1.1), rng.randf_range(1.5, 4.0), 5, wall_c.lightened(0.1), floor_c.lightened(0.25))
	for k in 7:
		var px2 := rng.randf_range(-hx + 2.0, hx - 2.0)
		var pz2 := rng.randf_range(-hx + 2.0, hx - 6.0)
		SmoothProps.cone(b, org + Vector3(px2, 0, pz2), 0.35, rng.randf_range(1.0, 2.2), 5, cr.darkened(0.3), cr.lightened(0.5))
	SmoothProps.blob(b, org + Vector3(0, 3.0, -3.0), Vector3(0.6, 0.6, 0.6), cr.lightened(0.6), cr, 8, 5, 0.0, 1)
	# portal de saída
	var exit := org + Vector3(0, 0.12, 13.0)
	SmoothProps.cone(b, exit + Vector3(0, 0.0, 0), 1.6, 0.25, 12, Color(0.2, 0.8, 1.0), Color(0.7, 1.0, 1.0))
	SmoothProps.cone(b, exit + Vector3(0, 0.0, 0), 0.9, 3.2, 8, Color(0.4, 0.9, 1.0), Color(0.9, 1.0, 1.0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.v
	arr[Mesh.ARRAY_NORMAL] = b.n
	arr[Mesh.ARRAY_COLOR] = b.c
	arr[Mesh.ARRAY_INDEX] = b.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat_u
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for sp in [[Vector3(0, -0.5, 0), Vector3(2.0 * hx + 4.0, 1.0, 2.0 * hx + 4.0)], [Vector3(0, hy + 0.5, 0), Vector3(2.0 * hx + 4.0, 1.0, 2.0 * hx + 4.0)],
			[Vector3(0, hy * 0.5, -hx - 0.5), Vector3(2.0 * hx + 4.0, hy + 2.0, 1.0)], [Vector3(0, hy * 0.5, hx + 0.5), Vector3(2.0 * hx + 4.0, hy + 2.0, 1.0)],
			[Vector3(-hx - 0.5, hy * 0.5, 0), Vector3(1.0, hy + 2.0, 2.0 * hx + 4.0)], [Vector3(hx + 0.5, hy * 0.5, 0), Vector3(1.0, hy + 2.0, 2.0 * hx + 4.0)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sp[1]
		cs.shape = bs
		cs.position = org + sp[0]
		body.add_child(cs)
	if not restored:
		var loot := {"flecha_narc": 12 * tier, "bandagem": 4 * tier, "corda": 4, "narcobaga": 10, "cantil_agua": 2 * tier, "carne_seca": 6, "tocha": 2}
		var loot2 := {"sela_simples": 1, "madeira": 40, "pedra": 30, "fibra": 40, "arco": 1, "flecha": 20}
		if tier == 2:
			loot2.merge({"peito_couro": 1, "calca_couro": 1, "cap_couro": 1, "bota_couro": 1, "luneta": 1, "flecha_narc": 40})
		w._make_container("crate", "Suprimentos da caverna", org + Vector3(8, 0.0, -8), loot, -1.0, org.y)
		w._make_container("crate", "Tesouro da caverna", org + Vector3(-8, 0.0, -9), loot2, -1.0, org.y)
	rooms.append({"ent": ent, "org": org, "exit": exit, "tier": tier})

func tick(dt: float) -> void:
	_cd = maxf(0.0, _cd - dt)
	if w.player == null or w.showcase:
		return
	var pp := w.player.global_position
	if inside < 0:
		if _cd <= 0.0:
			for i in rooms.size():
				var r: Dictionary = rooms[i]
				if Vector2(pp.x - r.ent.x, pp.z - r.ent.z).length() < 3.4 and absf(pp.y - r.ent.y) < 4.5:
					_enter(i)
					break
		for q in secrets:
			var k := "%d_%d" % [int(q.x), int(q.z)]
			if not _found.has(k) and Vector2(pp.x - q.x, pp.z - q.z).length() < 14.0:
				_found[k] = true
				w.toast.emit("Você encontrou um lugar secreto! Procure o feixe de luz.", "good")
				w.pd.add_xp(25) if w.pd.has_method("add_xp") else null
	else:
		var r2: Dictionary = rooms[inside]
		if _cd <= 0.0 and pp.distance_to(r2.exit) < 2.3:
			_leave()
		elif pp.y < r2.org.y - 12.0 or pp.y > r2.org.y + 20.0:
			_leave()

func _enter(i: int) -> void:
	var r: Dictionary = rooms[i]
	inside = i
	_cd = 3.0
	w.player.global_position = r.org + Vector3(0, 1.4, 10.0)
	w.player.velocity = Vector3.ZERO
	w.toast.emit("Você entrou na caverna. Procure as caixas de suprimentos. O portal azul leva de volta.", "info")

func _leave() -> void:
	var r: Dictionary = rooms[inside]
	_cd = 3.0
	inside = -1
	var out: Vector3 = r.ent + Vector3(0, 1.6, 4.0)
	out.y = maxf(out.y, w.gen.height_at(out.x, out.z) + 1.0)
	w.player.global_position = out
	w.player.velocity = Vector3.ZERO
