class_name ResourceField
extends Node3D
## Árvores, rochas, arbustos e samambaias: dados + MultiMesh voxel (com LOD nas árvores) + colisão simples.

const ROCK_MODELS := ["rock0", "rock1", "rock2"]
const BUSH_MODELS := ["bush0", "bush1", "bush2", "bush3"]
const FERN_MODELS := ["fern0", "fern1"]
const GROUP := 48.0
const GRID := 12.0

var count := 0
var rtype := PackedByteArray()
var rvar := PackedByteArray()
var rpos := PackedVector3Array()
var ryaw := PackedFloat32Array()
var rscale := PackedFloat32Array()
var alive := PackedByteArray()
var amount := PackedInt32Array()
var regrow_at := PackedFloat64Array()
var _grid := {}
var _near := []
var _far := []
var _stump := []
var _gkey := []
var _gk := []
var _stump_groups := {}
var _near_d := 50.0
var _stump_mesh: Mesh
var _shapes := []
var _cyl_t: CylinderShape3D
var _cyl_r: CylinderShape3D
var _col_body: StaticBody3D
var _active := {}   # índice -> CollisionShape3D (só os que estão perto de alguém)
var _col_t := 0.0
const COL_R := 70.0
var _flat := PackedFloat32Array()

func model_name(t: int, v: int) -> String:
	match t:
		0: return WorldGen.TREE_MODELS[mini(v, WorldGen.TREE_MODELS.size() - 1)]   # índice direto (sequoia 9-10, morta 11, Fjordur 12-15, novas 16+)
		1: return ROCK_MODELS[v % 3]
		2: return BUSH_MODELS[v % 4]
	return FERN_MODELS[v % 2]

func export_flat() -> PackedFloat32Array:
	return _flat

func load_flat(flat: PackedFloat32Array) -> void:
	_flat = flat
	count = flat.size() / 7
	rtype.resize(count)
	rvar.resize(count)
	rpos.resize(count)
	ryaw.resize(count)
	rscale.resize(count)
	alive.resize(count)
	amount.resize(count)
	regrow_at.resize(count)
	_grid.clear()
	for i in count:
		var o := i * 7
		rtype[i] = int(flat[o])
		rvar[i] = int(flat[o + 1])
		rpos[i] = Vector3(flat[o + 2], flat[o + 3], flat[o + 4])
		ryaw[i] = flat[o + 5]
		rscale[i] = flat[o + 6]
		alive[i] = 1
		amount[i] = int(Data.nodes[Data.NODE_KEYS[rtype[i]]].amount)
		var g := Vector2i(int(rpos[i].x / GRID), int(rpos[i].z / GRID))
		if not _grid.has(g):
			_grid[g] = PackedInt32Array()
		_grid[g].append(i)

var thin := {}   # árvore -> quanto já afinou (1.0 = inteira)
var _shaking := {}

func _xf(i: int, s_mul: float = 1.0) -> Transform3D:
	var th: float = float(thin.get(i, 1.0))
	return Transform3D(Basis(Vector3.UP, ryaw[i]).scaled(Vector3(th, 1.0, th) * rscale[i] * s_mul), rpos[i])

var bad_puts := 0   # quantas vezes tentaram redesenhar em pé uma árvore já caída (deve ficar 0)

func _put(i: int, b: Transform3D) -> void:
	if alive[i] == 0:
		return   # árvore já cortada: o balanço NÃO pode ressuscitá-la (bug da árvore duplicada)
	if alive[i] == 0:
		bad_puts += 1
		return
	if _near[i] != null:
		(_near[i][0] as MultiMesh).set_instance_transform(_near[i][1], b)
	if _far[i] != null:
		(_far[i][0] as MultiMesh).set_instance_transform(_far[i][1], b)

## Árvore balança a cada batida (pendência 152).
func shake(i: int) -> void:
	if i < 0 or i >= count or _shaking.has(i):
		return
	_shaking[i] = true
	var base := _xf(i)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		if alive[i] == 0:
			return   # já caiu: não pode "ressuscitar" a árvore em pé (era o bug da árvore duplicada)
		var ang := sin(v * PI * 4.0) * 0.07 * (1.0 - v)
		var rot := Basis.from_euler(Vector3(ang, 0.0, ang * 0.7))
		_put(i, Transform3D(rot * base.basis, base.origin)), 0.0, 1.0, 0.45)
	tw.tween_callback(func():
		_shaking.erase(i)
		if alive[i] == 1:
			_put(i, _xf(i)))

## A cada batida a árvore afina; frac = quanto resta (1.0 inteira, 0.0 acabou).
func thin_to(i: int, frac: float) -> void:
	thin[i] = lerpf(0.6, 1.0, clampf(frac, 0.0, 1.0))
	if alive[i] == 1 and not _shaking.has(i):
		_put(i, _xf(i))

## Árvore CAI para longe de quem bateu, fica deitada um tempo e some (leve para o celular).
func fell(i: int, away: Vector3) -> void:
	var mesh := VoxelModel.single_mesh(model_name(int(rtype[i]), int(rvar[i])))
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = rpos[i]
	var th: float = float(thin.get(i, 1.0))
	var sc := Vector3(th, 1.0, th) * rscale[i]
	var yaw_b := Basis(Vector3.UP, ryaw[i])
	mi.transform = Transform3D(yaw_b.scaled(sc), rpos[i])
	add_child(mi)
	var d := Vector3(away.x, 0.0, away.z)
	d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	var axis := Vector3.UP.cross(d).normalized()   # gira em torno do pé, para o lado de "away"
	var tw := mi.create_tween()
	tw.tween_method(func(a: float):
		mi.transform = Transform3D(Basis(axis, -a) * yaw_b.scaled(sc), rpos[i]), 0.0, 1.45, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(a: float):
		mi.transform = Transform3D(Basis(axis, -a) * yaw_b.scaled(sc), rpos[i]), 1.45, 1.52, 0.12)
	tw.tween_interval(22.0)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.001, 2.0)
	tw.tween_callback(mi.queue_free)

func build() -> void:
	for c in get_children():
		c.queue_free()
	_near.resize(count)
	_far.resize(count)
	_stump.resize(count)
	_gkey.resize(count)
	_gk.resize(count)
	_stump_groups.clear()
	_shapes.resize(count)
	var near_d: float = float(GameSession.settings.view_dist) * 0.3
	var stump_mesh := VoxelModel.single_mesh("stump")
	var far_d: float = float(GameSession.settings.view_dist) + 25.0
	_near_d = near_d
	_stump_mesh = stump_mesh
	_cyl_t = CylinderShape3D.new()
	_cyl_t.radius = 0.6
	_cyl_t.height = 4.0
	_cyl_r = CylinderShape3D.new()
	_cyl_r.radius = 1.7
	_cyl_r.height = 2.2
	_col_body = StaticBody3D.new()   # UM corpo só; as formas existem só perto do jogador (antes eram ~28 mil nós)
	_col_body.collision_layer = 1
	_col_body.collision_mask = 0
	_col_body.set_meta("solid", true)   # dinos contornam árvores e pedras
	add_child(_col_body)
	_active.clear()
	# Regiões de 256 m: os desenhos (MultiMesh) só existem perto do jogador (stream); longe disso não há nó nenhum.
	_regions.clear()
	_built.clear()
	for i in count:
		var rk := Vector2i(int(floor(rpos[i].x / REGION)), int(floor(rpos[i].z / REGION)))
		if not _regions.has(rk):
			_regions[rk] = []
		_regions[rk].append(i)

func _region_dist(rk: Vector2i, p: Vector3) -> float:
	var x0 := float(rk.x) * REGION
	var z0 := float(rk.y) * REGION
	var dx := maxf(maxf(x0 - p.x, p.x - (x0 + REGION)), 0.0)
	var dz := maxf(maxf(z0 - p.z, p.z - (z0 + REGION)), 0.0)
	return sqrt(dx * dx + dz * dz)

## Regiões perto de p ficam visíveis (criadas se faltar); as que ficam longe são só ESCONDIDAS (voltar é instantâneo, sem
## aparecer de repente). Só as mais distantes além de MAX_CACHE regiões escondidas são realmente apagadas (limite de memória).
func stream(p: Vector3, max_builds: int = 2) -> int:
	var far_d: float = float(GameSession.settings.view_dist) + 25.0
	var made := 0
	var hidden := []
	for rk in _built.keys():
		var d := _region_dist(rk, p)
		var rec: Array = _built[rk]
		if d > far_d + 160.0:
			if rec[2]:
				_set_region_visible(rk, false)
			hidden.append([d, rk])
		elif d <= far_d + 40.0 and not rec[2]:
			_set_region_visible(rk, true)
	if hidden.size() > MAX_CACHE:
		hidden.sort_custom(func(a, b): return a[0] > b[0])
		for k in hidden.size() - MAX_CACHE:
			_free_region(hidden[k][1])
	var want := []
	for rk in _regions:
		if not _built.has(rk):
			var d2 := _region_dist(rk, p)
			if d2 <= far_d + 40.0:
				want.append([d2, rk])
	want.sort_custom(func(a, b): return a[0] < b[0])
	for w in want:
		if made >= max_builds:
			break
		_build_region(w[1])
		made += 1
	return made

func _set_region_visible(rk: Vector2i, v: bool) -> void:
	var rec: Array = _built[rk]
	rec[2] = v
	for n in rec[0]:
		if is_instance_valid(n):
			(n as Node3D).visible = v

func _free_region(rk: Vector2i) -> void:
	var rec: Array = _built.get(rk, [])
	if rec.is_empty():
		return
	for n in rec[0]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	for i in _regions[rk]:
		_near[i] = null
		_far[i] = null
		_stump[i] = null
		_gkey[i] = null
	for k in rec[1]:
		_stump_groups.erase(k)
	_built.erase(rk)

func _build_region(rk: Vector2i) -> void:
	var near_d := _near_d
	var far_d: float = float(GameSession.settings.view_dist) + 25.0
	var nodes := []
	var skeys := []
	var groups := {}
	for i in _regions[rk]:
		var gsz: float = GROUP if rtype[i] == 0 else (GROUP * 1.34 if rtype[i] == 1 else GROUP * 2.0)   # pedras 64 m, mato/samambaia 96 m (árvores 48 m por causa do LOD)
		var key := "%d_%d|%d_%d_%d_%d" % [rk.x, rk.y, int(rpos[i].x / gsz), int(rpos[i].z / gsz), rtype[i], rvar[i]]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	for key in groups:
		var idxs: Array = groups[key]
		var t: int = rtype[idxs[0]]
		var v: int = rvar[idxs[0]]
		var mname := model_name(t, v)
		var mesh := VoxelModel.single_mesh(mname)
		if mesh == null:
			continue
		var mm := _mmi(mesh, idxs.size(), 0.0, near_d if t == 0 else far_d)
		nodes.append(_last_mmi)
		var mm_far: MultiMesh = null
		if t == 0:
			var lm := VoxelModel.single_mesh(mname + "_l")
			if lm != null:
				mm_far = _mmi(lm, idxs.size(), near_d - 4.0, far_d)
				nodes.append(_last_mmi)
		if t == 0 and _stump_mesh != null:
			_stump_groups[key] = [null, idxs.size(), idxs, nodes]
			skeys.append(key)
		for k in idxs.size():
			var i: int = idxs[k]
			mm.set_instance_transform(k, _xf(i))
			_near[i] = [mm, k]
			if mm_far != null:
				mm_far.set_instance_transform(k, _xf(i))
				_far[i] = [mm_far, k]
			if t == 0 and _stump_mesh != null:
				_gkey[i] = key
				_gk[i] = k
	_built[rk] = [nodes, skeys, true]
	for i in _regions[rk]:   # o que já foi cortado continua cortado
		if alive[i] == 0:
			set_alive(i, false)

var _last_mmi: MultiMeshInstance3D
var _regions := {}
var _built := {}
const REGION := 256.0
const MAX_CACHE := 40   # regiões escondidas guardadas (voltar é instantâneo); além disso apaga as mais longe

func _mmi(mesh: Mesh, n: int, rb: float, re: float) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_begin = rb
	mi.visibility_range_end = re
	mi.visibility_range_begin_margin = 4.0 if rb > 0.0 else 0.0
	mi.visibility_range_end_margin = 4.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_last_mmi = mi
	return mm

func set_alive(i: int, a: bool) -> void:
	if i < 0 or i >= count:
		return
	if a:
		thin.erase(i)
	alive[i] = 1 if a else 0
	var t := int(rtype[i])
	var s_mul := 1.0
	if not a:
		s_mul = 0.0001 if t <= 1 else 0.5
		if t == 2:
			s_mul = 0.55
	if _near[i] != null:
		(_near[i][0] as MultiMesh).set_instance_transform(_near[i][1], _xf(i, s_mul))
	if _far[i] != null:
		(_far[i][0] as MultiMesh).set_instance_transform(_far[i][1], _xf(i, s_mul))
	if _stump[i] == null and not a and _gkey[i] != null:
		_make_stumps(i)
	if _stump[i] != null:
		(_stump[i][0] as MultiMesh).set_instance_transform(_stump[i][1], _xf(i, 1.0) if not a else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), rpos[i]))
	if _active.has(i):
		(_active[i] as CollisionShape3D).disabled = not a

func _make_stumps(i: int) -> void:
	var key = _gkey[i]
	var g: Array = _stump_groups.get(key, [])
	if g.is_empty():
		return
	if g[0] == null:
		g[0] = _mmi(_stump_mesh, int(g[1]), 0.0, _near_d)
		(g[3] as Array).append(_last_mmi)
		var mm0: MultiMesh = g[0]
		var ids: Array = g[2]
		for k in ids.size():
			mm0.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), rpos[ids[k]]))
	var mm: MultiMesh = g[0]
	_stump[i] = [mm, int(_gk[i])]

## Mantém colisão só das árvores e pedras perto do jogador (chame de vez em quando, com a posição dele).
func update_colliders(p: Vector3) -> void:
	if _col_body == null or not is_instance_valid(_col_body):
		return
	for i in _active.keys():
		if rpos[i].distance_to(p) > COL_R + 15.0 or alive[i] == 0:
			(_active[i] as CollisionShape3D).queue_free()
			_active.erase(i)
	for i in query_near(p, COL_R):
		if rtype[i] > 1 or _active.has(i):
			continue
		var t := int(rtype[i])
		var cs := CollisionShape3D.new()
		cs.shape = _cyl_t if t == 0 else _cyl_r
		cs.position = rpos[i] + Vector3(0, 2.0 if t == 0 else 0.7, 0)
		cs.scale = Vector3(rscale[i], 1.0, rscale[i])
		_col_body.add_child(cs)
		_active[i] = cs

func center_of(i: int) -> Vector3:
	return rpos[i] + Vector3(0, float(Data.nodes[Data.NODE_KEYS[rtype[i]]].cy) * rscale[i], 0)

func radius_of(i: int) -> float:
	return float(Data.nodes[Data.NODE_KEYS[rtype[i]]].reach) * rscale[i] * 0.85

func query_near(p: Vector3, r: float) -> Array:
	var out := []
	var g0 := Vector2i(int((p.x - r) / GRID), int((p.z - r) / GRID))
	var g1 := Vector2i(int((p.x + r) / GRID), int((p.z + r) / GRID))
	for gz in range(g0.y, g1.y + 1):
		for gx in range(g0.x, g1.x + 1):
			var arr: PackedInt32Array = _grid.get(Vector2i(gx, gz), PackedInt32Array())
			for i in arr:
				if alive[i] == 1 and rpos[i].distance_to(p) <= r + 2.0:
					out.append(i)
	return out

## Escolhe o recurso apontado pelo raio da câmera (ou -1).
func pick(origin: Vector3, dir: Vector3, max_t: float, body_pos: Vector3, reach: float) -> int:
	var best := -1
	var best_t := 1e9
	for i in query_near(body_pos, reach + 2.0):
		var c := center_of(i)
		var t := (c - origin).dot(dir)
		if t < 0.0 or t > max_t:
			continue
		if (c - (origin + dir * t)).length() <= radius_of(i) + 0.35 and body_pos.distance_to(rpos[i]) <= reach + radius_of(i) * 0.5:
			if t < best_t:
				best_t = t
				best = i
	return best
