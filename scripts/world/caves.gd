class_name Caves
extends Node3D
## Cavernas: boca escura no chão com pedras e degraus; desce-se andando para dentro (escurece e clareia), túnel de pedra com caixas e escada com luz do dia para sair. Também os lugares secretos com tesouros.

var w: World
var rooms: Array = []
var inside := -1
var _cd := 0.0
var _found := {}
var secrets: Array = []
var _mat_u: StandardMaterial3D
var _fade_rect: ColorRect
const ARTIFACTS := {"Caverna do Meio": "art_clever", "Caverna do Céu": "art_skylord", "Caverna do Caçador": "art_hunter", "Caverna da Neve": "art_strong",
	"Cavernas da Esperança": "art_cunning", "Cavernas da Fé": "art_brute", "Caverna Nordeste": "art_devourer", "Caverna Sul Superior": "art_pack",
	"Caverna de Lava": "art_massive", "Caverna do Brejo": "art_immune"}
var _mobs: Array = []   # bichos vivos na caverna em que o jogador está
var spawn_points: Array = []   # pontos de nascimento de bichos/chefes de caverna (o dono coloca depois)

const HX := 5.5
const ZN := -30.0
const ZP := 14.0
const HY := 10.0

const SECRET_SPOTS := [Vector2(110, 610), Vector2(890, 570), Vector2(70, 330), Vector2(940, 380), Vector2(710, 45), Vector2(290, 55), Vector2(515, 985), Vector2(60, 880), Vector2(955, 880), Vector2(480, 330)]

func setup(world: World, restored: bool) -> void:
	w = world
	_mat_u = StandardMaterial3D.new()
	_mat_u.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_u.vertex_color_use_as_albedo = true
	_mat_u.vertex_color_is_srgb = true
	_mat_u.cull_mode = BaseMaterial3D.CULL_DISABLED
	_make_fade()
	var ents: Array = []
	for c in WorldGen.ZONES["CAVERNA"][2]:
		ents.append([Vector2(c.x, c.y), 1])
	for c in WorldGen.ZONES["CAVERNA_TEK"][2]:
		ents.append([Vector2(c.x, c.y), 2])
	for i in ents.size():
		var p: Vector2 = ents[i][0]
		var ep := Vector3(p.x, w.gen.height_at(p.x, p.y), p.y)
		_build_entrance(ep)
		_build_room(i, ep, int(ents[i][1]), restored)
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

func _box(b: SmoothProps.B, c: Vector3, sz: Vector3, col: Color) -> void:
	var h := sz * 0.5
	_quad(b, c + Vector3(-h.x, h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z), col.lightened(0.12), Vector3.UP)
	_quad(b, c + Vector3(-h.x, -h.y, h.z), c + Vector3(-h.x, h.y, h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(h.x, -h.y, h.z), col, Vector3.BACK)
	_quad(b, c + Vector3(-h.x, -h.y, -h.z), c + Vector3(-h.x, -h.y, h.z), c + Vector3(-h.x, h.y, h.z), c + Vector3(-h.x, h.y, -h.z), col.darkened(0.15), Vector3.LEFT)
	_quad(b, c + Vector3(h.x, -h.y, h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), col.darkened(0.15), Vector3.RIGHT)

func _mesh_node(b: SmoothProps.B) -> MeshInstance3D:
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
	return mi

func _make_fade() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 90
	add_child(cl)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.modulate.a = 0.0
	cl.add_child(_fade_rect)

func _go(cb: Callable) -> void:
	_cd = 3.0
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.35)
	tw.tween_callback(cb)
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.8)

## Boca da caverna no terreno: buraco escuro, degraus em anéis e pedras em volta.
func _build_entrance(ent: Vector3) -> void:
	var b := SmoothProps.B.new()
	var top := ent.y
	for k in 8:
		var a := TAU * float(k) / 8.0
		top = maxf(top, w.gen.height_at(ent.x + cos(a) * 2.8, ent.z + sin(a) * 2.8))
	var c0 := Vector3(ent.x, top + 0.05, ent.z)
	SmoothProps.cone(b, c0 + Vector3(0, -0.02, 0), 3.7, 0.04, 16, Color(0.2, 0.18, 0.17), Color(0.26, 0.23, 0.22))
	SmoothProps.cone(b, c0 + Vector3(0, 0.0, 0), 3.0, 0.04, 16, Color(0.1, 0.09, 0.09), Color(0.14, 0.12, 0.12))
	SmoothProps.cone(b, c0 + Vector3(0, 0.02, 0), 2.2, 0.04, 14, Color(0.04, 0.035, 0.04), Color(0.06, 0.05, 0.06))
	SmoothProps.cone(b, c0 + Vector3(0, 0.04, 0), 1.2, 0.04, 12, Color(0.0, 0.0, 0.0), Color(0.01, 0.01, 0.01))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ent.x * 7.0 + ent.z)
	for k in 11:
		var a2 := TAU * (float(k) + rng.randf() * 0.5) / 11.0
		var rr := rng.randf_range(3.5, 4.6)
		var px := ent.x + cos(a2) * rr
		var pz := ent.z + sin(a2) * rr
		var sc := rng.randf_range(0.8, 1.6)
		SmoothProps.blob(b, Vector3(px, w.gen.height_at(px, pz) + 0.2, pz), Vector3(sc, sc * rng.randf_range(0.6, 1.0), sc * 0.9), Color(0.5, 0.48, 0.46), Color(0.3, 0.28, 0.28), 8, 5, 0.0, 1)
	add_child(_mesh_node(b))

func _build_room(i: int, ent: Vector3, tier: int, restored: bool) -> void:
	var org := Vector3(ent.x, -150.0, ent.z)
	var b := SmoothProps.B.new()
	var floor_c := Color(0.36, 0.33, 0.3)
	var wall_c := Color(0.27, 0.25, 0.25)
	var ceil_c := Color(0.13, 0.12, 0.13)
	var zc := (ZN + ZP) * 0.5
	var hz := (ZP - ZN) * 0.5
	_quad(b, org + Vector3(-HX, 0, ZN), org + Vector3(HX, 0, ZN), org + Vector3(HX, 0, ZP), org + Vector3(-HX, 0, ZP), floor_c, Vector3.UP)
	_quad(b, org + Vector3(-HX, HY, ZP), org + Vector3(HX, HY, ZP), org + Vector3(HX, HY, ZN), org + Vector3(-HX, HY, ZN), ceil_c, Vector3.DOWN)
	_quad(b, org + Vector3(-HX, 0, ZN), org + Vector3(-HX, HY, ZN), org + Vector3(HX, HY, ZN), org + Vector3(HX, 0, ZN), wall_c, Vector3.BACK)
	_quad(b, org + Vector3(HX, 0, ZP), org + Vector3(HX, HY, ZP), org + Vector3(-HX, HY, ZP), org + Vector3(-HX, 0, ZP), wall_c, Vector3.FORWARD)
	_quad(b, org + Vector3(-HX, 0, ZP), org + Vector3(-HX, HY, ZP), org + Vector3(-HX, HY, ZN), org + Vector3(-HX, 0, ZN), wall_c.lightened(0.05), Vector3.RIGHT)
	_quad(b, org + Vector3(HX, 0, ZN), org + Vector3(HX, HY, ZN), org + Vector3(HX, HY, ZP), org + Vector3(HX, 0, ZP), wall_c.lightened(0.05), Vector3.LEFT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	var cr: Color = Color(0.3, 0.9, 1.0) if tier == 1 else Color(1.0, 0.45, 0.9)
	# pedras junto das paredes do túnel
	for k in 26:
		var sd := 1.0 if k % 2 == 0 else -1.0
		var pz := rng.randf_range(ZN + 2.0, 4.0)
		SmoothProps.cone(b, org + Vector3(sd * (HX - rng.randf_range(0.6, 1.6)), 0, pz), rng.randf_range(0.5, 1.2), rng.randf_range(1.2, 3.6), 5, wall_c.lightened(0.1), floor_c.lightened(0.25))
	for k in 6:
		var sd2 := 1.0 if k % 2 == 0 else -1.0
		SmoothProps.cone(b, org + Vector3(sd2 * (HX - 1.0), 0, rng.randf_range(ZN + 3.0, -2.0)), 0.32, rng.randf_range(0.9, 2.0), 5, cr.darkened(0.3), cr.lightened(0.5))
	# tochas (luz quente) nas paredes
	for tz in [-6.0, -14.0, -22.0, 3.0]:
		SmoothProps.blob(b, org + Vector3(-HX + 0.5, 3.2, tz), Vector3(0.3, 0.45, 0.3), Color(1.0, 0.85, 0.35), Color(1.0, 0.45, 0.1), 6, 4, 0.0, 1)
		SmoothProps.blob(b, org + Vector3(HX - 0.5, 3.2, tz - 4.0), Vector3(0.3, 0.45, 0.3), Color(1.0, 0.85, 0.35), Color(1.0, 0.45, 0.1), 6, 4, 0.0, 1)
	# escada de pedra com luz do dia no teto = saída (sem portal)
	var steps := 6
	for k in steps:
		var top := 1.3 * float(k + 1)
		_box(b, org + Vector3(0, top * 0.5, 6.0 + 1.3 * float(k) + 0.65), Vector3(6.0, top, 1.3), floor_c.lightened(0.18))
	_quad(b, org + Vector3(-3.0, HY - 0.03, 13.8), org + Vector3(3.0, HY - 0.03, 13.8), org + Vector3(3.0, HY - 0.03, 6.5), org + Vector3(-3.0, HY - 0.03, 6.5), Color(1.0, 0.97, 0.75), Vector3.DOWN)
	add_child(_mesh_node(b))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var boxes: Array = [[Vector3(0, -0.5, zc), Vector3(2.0 * HX + 4.0, 1.0, 2.0 * hz + 4.0)], [Vector3(0, HY + 0.5, zc), Vector3(2.0 * HX + 4.0, 1.0, 2.0 * hz + 4.0)],
		[Vector3(0, HY * 0.5, ZN - 0.5), Vector3(2.0 * HX + 4.0, HY + 2.0, 1.0)], [Vector3(0, HY * 0.5, ZP + 0.5), Vector3(2.0 * HX + 4.0, HY + 2.0, 1.0)],
		[Vector3(-HX - 0.5, HY * 0.5, zc), Vector3(1.0, HY + 2.0, 2.0 * hz + 4.0)], [Vector3(HX + 0.5, HY * 0.5, zc), Vector3(1.0, HY + 2.0, 2.0 * hz + 4.0)]]
	for k in steps:
		var tp := 1.3 * float(k + 1)
		boxes.append([Vector3(0, tp * 0.5, 6.0 + 1.3 * float(k) + 0.65), Vector3(6.0, tp, 1.3)])
	for sp in boxes:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sp[1]
		cs.shape = bs
		cs.position = org + sp[0]
		body.add_child(cs)
	# pontos de nascimento marcados (bichos, chefes e artefatos entram depois)
	var sps: Array = []
	for k in 3:
		var mk := Marker3D.new()
		mk.name = "CaveSpawn_%d_%d" % [i, k]
		mk.position = org + Vector3(0, 0.1, -10.0 - 7.0 * float(k))
		mk.add_to_group("cave_spawn")
		mk.set_meta("tier", tier)
		add_child(mk)
		sps.append(mk.position)
		spawn_points.append(mk.position)
	if not restored:
		var loot := {"flecha_narc": 12 * tier, "bandagem": 4 * tier, "corda": 4, "narcobaga": 10, "cantil_agua": 2 * tier, "carne_seca": 6, "tocha": 2}
		var loot2 := {"sela_simples": 1, "madeira": 40, "pedra": 30, "fibra": 40, "arco": 1, "flecha": 20}
		if tier == 2:
			loot2.merge({"peito_couro": 1, "calca_couro": 1, "cap_couro": 1, "bota_couro": 1, "luneta": 1, "flecha_narc": 40})
		w._make_container("crate", "Suprimentos da caverna", org + Vector3(3.5, 0.0, -24.0), loot, -1.0, org.y)
		w._make_container("crate", "Tesouro da caverna", org + Vector3(-3.5, 0.0, -26.0), loot2, -1.0, org.y)
		w._make_container("crate", "Suprimentos da caverna", org + Vector3(-3.5, 0.0, -12.0), {"bandagem": 3, "carne_seca": 4, "cantil_agua": 1, "tocha": 1}, -1.0, org.y)
	rooms.append({"ent": ent, "org": org, "exit": org + Vector3(0, 7.8, 12.5), "tier": tier, "spawns": sps})

func tick(dt: float) -> void:
	_cd = maxf(0.0, _cd - dt)
	if w.player == null or w.showcase:
		return
	var pp := w.player.global_position
	if inside < 0:
		if _cd <= 0.0:
			for i in rooms.size():
				var r: Dictionary = rooms[i]
				if Vector2(pp.x - r.ent.x, pp.z - r.ent.z).length() < 2.4 and absf(pp.y - r.ent.y) < 5.0:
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
		if _cd <= 0.0 and pp.y > r2.org.y + 7.0 and pp.z > r2.org.z + 11.0:
			_leave()
		elif pp.y < r2.org.y - 12.0 or pp.y > r2.org.y + 20.0:
			_leave()

func _enter(i: int) -> void:
	_go(func() -> void:
		var r: Dictionary = rooms[i]
		inside = i
		if w.sky != null and w.sky.env != null:
			w.sky.env.fog_enabled = false   # dentro da caverna não tem neblina de céu
		w.player.global_position = r.org + Vector3(0, 1.4, 1.0)
		w.player.velocity = Vector3.ZERO
		w.player.set("yaw", 0.0)
		_populate(i)
		w.toast.emit("Você desceu na caverna. Siga o túnel até as caixas. A escada com luz do dia leva para fora.", "info"))

func _leave() -> void:
	var idx := inside
	_go(func() -> void:
		var r: Dictionary = rooms[idx]
		inside = -1
		_clear_mobs()
		if w.sky != null and w.sky.env != null:
			w.sky.env.fog_enabled = true
		var out: Vector3 = r.ent + Vector3(0, 1.6, 4.5)
		out.y = maxf(out.y, w.gen.height_at(out.x, out.z) + 1.0)
		w.player.global_position = out
		w.player.velocity = Vector3.ZERO)

func artifact_of(i: int) -> String:
	var ent: Vector3 = rooms[i].ent
	for c in WorldGen.CAVES_NAMED:
		if str(c[0]) == "The Island" and Vector2(ent.x - float(c[2]), ent.z - float(c[3])).length() < 3.0:
			for k in ARTIFACTS:
				if str(c[1]).begins_with(k):
					return ARTIFACTS[k]
	return ""

## Ao descer: nascem as titanoboas e o artefato aparece no fundo (se você não tiver um).
func _populate(i: int) -> void:
	_clear_mobs()
	var r: Dictionary = rooms[i]
	for k in [1, 2]:
		var c: Creature = w.spawn_creature("titanoboa", 10 if int(r.tier) == 1 else 30, r.spawns[k])
		c.in_cave = true
		c.cave_org = r.org
		_mobs.append(c)
	var art := artifact_of(i)
	if art == "" or w.pd.inv.count(art) > 0:
		return
	var nm := str(Data.items[art].name)
	for cid in w.containers:
		var ct: Dictionary = w.containers[cid]
		if ct.name == nm and ct.pos.distance_to(r.org) < 40.0:
			return
	w._make_container("crate", nm, r.org + Vector3(0.0, 0.0, -28.0), {art: 1}, -1.0, r.org.y)

func _clear_mobs() -> void:
	for c in _mobs:
		if is_instance_valid(c):
			w.creatures.erase(c.cid)
			if w.target.get("obj") == c:
				w.target = {}   # a mira não pode ficar presa num bicho que sumiu
			c.queue_free()
	_mobs.clear()
