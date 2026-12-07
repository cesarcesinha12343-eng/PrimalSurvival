extends SceneTree
## Calcula (chute) para onde cada .glb olha e fotografa de lado já girado: cabeça deve ficar à DIREITA da foto.
## Uso: xvfb-run godot --rendering-driver opengl3 --script res://tools/glb_orient.gd -- /tmp/pasta_saida
var ids: Array = []
var idx := -1
var wait := 0
var vp: SubViewport
var cur: Node3D
var outdir := "/tmp/ori"
var cam: Camera3D
var yaws := {}
func _verts(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is MeshInstance3D and n.mesh:
		for s in n.mesh.get_surface_count():
			var arr: Array = n.mesh.surface_get_arrays(s)
			for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				out.append(xf * v)
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		_verts(c, t, out)
func _initialize() -> void:
	outdir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(outdir)
	for f in DirAccess.open("res://assets/modelos").get_files():
		if f.ends_with(".glb"):
			ids.append(f.get_basename())
	ids.sort()
	vp = SubViewport.new(); vp.size = Vector2i(480, 300); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 35, 0); vp.add_child(sun)
	cam = Camera3D.new(); cam.fov = 30; vp.add_child(cam)
func _process(_d: float) -> bool:
	wait -= 1
	if wait > 0:
		return false
	if cur != null:
		vp.get_texture().get_image().save_png("%s/%s.png" % [outdir, ids[idx]])
		cur.queue_free(); cur = null
	idx += 1
	if idx >= ids.size():
		var f := FileAccess.open(outdir + "/yaws.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(yaws)); f.close()
		quit(); return false
	var m: Node3D = (load("res://assets/modelos/%s.glb" % ids[idx]) as PackedScene).instantiate()
	var vs := PackedVector3Array()
	_verts(m, Transform3D.IDENTITY, vs)
	var mn := Vector3(1e9, 1e9, 1e9); var mx := Vector3(-1e9, -1e9, -1e9)
	for v in vs:
		mn = mn.min(v); mx = mx.max(v)
	var sz := mx - mn
	var axis := Vector3(1, 0, 0) if sz.x > sz.z else Vector3(0, 0, 1)
	var c := (mn + mx) * 0.5
	# o lado da cabeça é onde os pontos mais altos ficam (pescoço/cabeça) e o corpo é mais fundo
	var ys := []
	for v in vs:
		ys.append(v.y)
	ys.sort()
	var ythr: float = ys[int(ys.size() * 0.93)]
	var top := 0.0; var cnt := 0
	for v in vs:
		if v.y >= ythr:
			top += (v - c).dot(axis); cnt += 1
	var d := axis * (1.0 if top / maxf(cnt, 1) >= 0.0 else -1.0)
	var yaw := atan2(d.x, -d.z)
	yaws[ids[idx]] = snappedf(rad_to_deg(yaw), 90.0)
	var holder := Node3D.new(); vp.add_child(holder)
	var inner := Node3D.new(); holder.add_child(inner); inner.add_child(m)
	m.position = -c
	inner.rotation.y = yaw
	holder.scale = Vector3.ONE * (7.0 / maxf(maxf(sz.x, sz.z), sz.y))
	cam.look_at_from_position(Vector3(14, 1.0, 0), Vector3(0, 0, 0), Vector3.UP)
	cur = holder
	wait = 4
	return false
