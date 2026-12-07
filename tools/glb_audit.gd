extends SceneTree
## Mede e fotografa cada modelo .glb de assets/modelos (vista de lado, eixo mais comprido na horizontal).
## Uso: xvfb-run godot --rendering-driver opengl3 --script res://tools/glb_audit.gd -- /tmp/pasta_saida
var ids: Array = []
var idx := -1
var wait := 0
var vp: SubViewport
var cur: Node3D
var outdir := "/tmp/glb"
var cam: Camera3D
var extra: Array = []
func _aabb(n: Node, xf: Transform3D, acc: Array) -> void:
	if n is MeshInstance3D and n.mesh:
		var b: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
		acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		_aabb(c, t, acc)
func _initialize() -> void:
	outdir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(outdir)
	var d := DirAccess.open("res://assets/modelos")
	for f in d.get_files():
		if f.ends_with(".glb"):
			if not FileAccess.file_exists("%s/%s.png" % [outdir, f.get_basename()]):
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
		for e in extra:
			e.queue_free()
		extra.clear()
	idx += 1
	if idx >= ids.size():
		quit(); return false
	var ps: PackedScene = load("res://assets/modelos/%s.glb" % ids[idx])
	var m: Node3D = ps.instantiate()
	var acc := [null]
	_aabb(m, Transform3D.IDENTITY, acc)
	var b: AABB = acc[0]
	var sz := b.size
	print("%s size=(%.2f %.2f %.2f) center=(%.2f %.2f %.2f)" % [ids[idx], sz.x, sz.y, sz.z, b.get_center().x, b.get_center().y, b.get_center().z])
	var holder := Node3D.new(); vp.add_child(holder); holder.add_child(m)
	var info := []
	var st := [m]
	while st.size() > 0:
		var n: Node = st.pop_back()
		if n is MeshInstance3D and n.mesh:
			info.append("%s[%d tri-verts]" % [n.name, n.mesh.get_surface_count()])
		for c in n.get_children():
			st.append(c)
	print("MESHES ", ids[idx], " ", info)
	var big := maxf(maxf(sz.x, sz.z), sz.y)
	m.position = -b.get_center()
	holder.scale = Vector3.ONE * (7.0 / big)
	holder.position = Vector3.ZERO
	for ax in [[Vector3(2.5, 0, 0), Color(1, 0, 0)], [Vector3(0, 0, 2.5), Color(0, 0, 1)]]:
		var bx := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.2, 0.2, 0.2) + (ax[0] as Vector3).abs()
		bx.mesh = bm; bx.position = (ax[0] as Vector3) * 0.5 + Vector3(0, -4.2, 0)
		var mt := StandardMaterial3D.new(); mt.albedo_color = ax[1]; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.material = mt
		vp.add_child(bx); extra.append(bx)
	cam.look_at_from_position(Vector3(11, 5.5, 11), Vector3(0, -0.5, 0), Vector3.UP)
	cur = holder
	wait = 4
	return false
