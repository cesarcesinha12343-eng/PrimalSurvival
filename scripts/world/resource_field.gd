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
var _shapes := []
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
	_shapes.resize(count)
	var near_d: float = float(GameSession.settings.view_dist) * 0.3
	var far_d: float = float(GameSession.settings.view_dist) + 25.0
	var groups := {}
	for i in count:
		var key := "%d_%d_%d_%d" % [int(rpos[i].x / GROUP), int(rpos[i].z / GROUP), rtype[i], rvar[i]]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	var cyl_t := CylinderShape3D.new()
	cyl_t.radius = 0.6
	cyl_t.height = 4.0
	var cyl_r := CylinderShape3D.new()
	cyl_r.radius = 1.7
	cyl_r.height = 2.2
	var stump_mesh := VoxelModel.single_mesh("stump")
	for key in groups:
		var idxs: Array = groups[key]
		var t: int = rtype[idxs[0]]
		var v: int = rvar[idxs[0]]
		var mname := model_name(t, v)
		var mesh := VoxelModel.single_mesh(mname)
		if mesh == null:
			continue
		var body: StaticBody3D = null
		if t <= 1:
			body = StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			body.set_meta("solid", true)   # dinos contornam árvores e pedras
			add_child(body)
		var mm := _mmi(mesh, idxs.size(), 0.0, near_d if t == 0 else far_d)
		var mm_far: MultiMesh = null
		if t == 0:
			var lm := VoxelModel.single_mesh(mname + "_l")
			if lm != null:
				mm_far = _mmi(lm, idxs.size(), near_d - 4.0, far_d)
		var mm_st: MultiMesh = null
		if t == 0 and stump_mesh != null:
			mm_st = _mmi(stump_mesh, idxs.size(), 0.0, near_d)
		for k in idxs.size():
			var i: int = idxs[k]
			mm.set_instance_transform(k, _xf(i))
			_near[i] = [mm, k]
			if mm_far != null:
				mm_far.set_instance_transform(k, _xf(i))
				_far[i] = [mm_far, k]
			if mm_st != null:
				mm_st.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), rpos[i]))
				_stump[i] = [mm_st, k]
			if body != null:
				var cs := CollisionShape3D.new()
				cs.shape = cyl_t if t == 0 else cyl_r
				cs.position = rpos[i] + Vector3(0, 2.0 if t == 0 else 0.7, 0)
				cs.scale = Vector3(rscale[i], 1.0, rscale[i])
				body.add_child(cs)
				_shapes[i] = cs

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
	if _stump[i] != null:
		(_stump[i][0] as MultiMesh).set_instance_transform(_stump[i][1], _xf(i, 1.0) if not a else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), rpos[i]))
	if _shapes[i] != null:
		(_shapes[i] as CollisionShape3D).disabled = not a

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
