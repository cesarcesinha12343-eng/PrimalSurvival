class_name Util
extends RefCounted
## Utilidades estáticas: hash determinístico, carregamento de modelos e fatiamento de animações.

static var _scene_cache := {}
static var _prop_cache := {}
static var _clip_cache := {}

static func hash2(x: int, z: int, s: int) -> float:
	var h: int = ((x * 73856093) ^ (z * 19349663) ^ (s * 83492791)) & 0xffffffff
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xffffffff
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xffffffff
	h = h ^ (h >> 16)
	return float(h & 0xffffff) / 16777215.0

static func yaw_dir(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))

static func scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path]

static func _find_mesh(n: Node, xf: Transform3D) -> Dictionary:
	var cur := xf
	if n is Node3D:
		cur = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		return {"mesh": (n as MeshInstance3D).mesh, "xf": cur}
	for c in n.get_children():
		var r := _find_mesh(c, cur)
		if not r.is_empty():
			return r
	return {}

## Retorna {"mesh": Mesh, "xf": Transform3D} do primeiro MeshInstance3D do GLB (cacheado).
static func prop(path: String) -> Dictionary:
	if _prop_cache.has(path):
		return _prop_cache[path]
	var out := {}
	var ps := scene(path)
	if ps != null:
		var root := ps.instantiate()
		out = _find_mesh(root, Transform3D.IDENTITY)
		root.free()
	_prop_cache[path] = out
	return out

static func _sample(src: Animation, t: int, type: int, time: float) -> Variant:
	match type:
		Animation.TYPE_POSITION_3D: return src.position_3d_track_interpolate(t, time)
		Animation.TYPE_ROTATION_3D: return src.rotation_3d_track_interpolate(t, time)
		Animation.TYPE_SCALE_3D: return src.scale_3d_track_interpolate(t, time)
	return null

## Fatia a trilha única do GLB (24 fps) em um clipe independente [from_f, to_f].
static func slice_anim(src: Animation, from_f: int, to_f: int, loop: bool, fps: float = 24.0) -> Animation:
	var t0 := from_f / fps
	var t_last := minf(float(to_f) / fps, src.length)
	var out := Animation.new()
	out.length = float(to_f + 1 - from_f) / fps if loop else maxf(t_last - t0, 0.05)
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for t in src.get_track_count():
		var type := src.track_get_type(t)
		var first: Variant = _sample(src, t, type, t0)
		if first == null:
			continue
		var ni := out.add_track(type)
		out.track_set_path(ni, src.track_get_path(t))
		out.track_set_interpolation_type(ni, src.track_get_interpolation_type(t))
		out.track_insert_key(ni, 0.0, first)
		var t_end := t0 + out.length
		for k in src.track_get_key_count(t):
			var kt := src.track_get_key_time(t, k)
			if kt > t0 + 0.001 and kt < t_end - 0.001:
				out.track_insert_key(ni, kt - t0, src.track_get_key_value(t, k))
		if loop:
			out.track_insert_key(ni, out.length, first)
		else:
			out.track_insert_key(ni, out.length, _sample(src, t, type, t_last))
	return out

## Deriva um clipe a partir de "base" modulando a rotação do osso (ex.: cabeça abaixando para comer).
static func derive_clip(base: Animation, bone: String, pitch: Callable, roll: Callable = Callable()) -> Animation:
	var a := base.duplicate(true) as Animation
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and str(a.track_get_path(t)).ends_with(":" + bone):
			for k in range(a.track_get_key_count(t) - 1, -1, -1):
				a.track_remove_key(t, k)
			var steps := int(round(a.length * 24.0))
			for i in steps + 1:
				var tt := minf(float(i) / 24.0, a.length)
				var q: Quaternion = base.rotation_3d_track_interpolate(t, tt)
				var off := Quaternion(Vector3.RIGHT, float(pitch.call(tt)))
				if roll.is_valid():
					off = off * Quaternion(Vector3.UP, float(roll.call(tt)))
				a.track_insert_key(t, tt, q * off)
	return a

## Instala (uma vez por modelo) a biblioteca "c" com idle/walk/attack/dead/eat/alert/threat/rest no AnimationPlayer.
static func install_clips(ap: AnimationPlayer, model: String) -> void:
	if not _clip_cache.has(model):
		var lib := AnimationLibrary.new()
		var src := ap.get_animation("clip")
		var idle := slice_anim(src, 0, 29, true)
		lib.add_animation("idle", idle)
		lib.add_animation("attack", slice_anim(src, 30, 59, true))
		lib.add_animation("dead", slice_anim(src, 60, 89, false))
		lib.add_animation("walk", slice_anim(src, 90, 119, true))
		lib.add_animation("eat", derive_clip(idle, "Head", func(t): return 0.55 + 0.12 * sin(t * TAU * 1.6)))
		lib.add_animation("alert", derive_clip(idle, "Head", func(t): return -0.28 + 0.03 * sin(t * TAU * 0.8), func(t): return 0.25 * sin(t * TAU * 0.8)))
		lib.add_animation("threat", derive_clip(idle, "Head", func(t): return 0.4 + 0.15 * sin(t * TAU * 3.0)))
		lib.add_animation("rest", derive_clip(idle, "Head", func(t): return 0.75 + 0.03 * sin(t * TAU * 0.5)))
		_clip_cache[model] = lib
	if not ap.has_animation_library("c"):
		ap.add_animation_library("c", _clip_cache[model])
