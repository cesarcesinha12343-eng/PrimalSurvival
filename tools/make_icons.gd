extends SceneTree
## Gera os ícones dos itens FOTOGRAFANDO o modelo 3D de cada item (nada copiado de imagem de referência).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/make_icons.gd -- /pasta/saida [id1 id2 ...]
## Cada ícone: 128x128, fundo transparente, luz de cima e levemente da frente.
const SIZE := 128
var ids: Array = []
var idx := -1
var wait := 0
var vp: SubViewport
var cur: Node3D
var outdir := "/tmp/icons"
var cam: Camera3D
var made := 0
var missing: Array = []
## itens sem modelo próprio usam o modelo de um parecido
const ALIAS := {"flecha_fogo": "i_flecha", "flecha_silex": "i_flecha", "sopa_fruta": "i_fruta_assada", "suco_fruta": "i_cantil_agua", "racao_dino": "i_fibra", "ensopado_carne": "i_carne_assada"}

func _bounds(n: Node, xf: Transform3D, acc: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var b: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
		acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		_bounds(c, t, acc)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	outdir = a[0]
	DirAccess.make_dir_recursive_absolute(outdir)
	var only := Array(a).slice(1)
	var data: Node = root.get_node("Data")
	for id in data.item_ids:
		if only.is_empty() or only.has(id):
			ids.append(id)
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.66)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); sun.light_energy = 1.1; vp.add_child(sun)
	cam = Camera3D.new(); cam.fov = 28; vp.add_child(cam)

func _process(_d: float) -> bool:
	wait -= 1
	if wait > 0:
		return false
	if cur != null:
		vp.get_texture().get_image().save_png("%s/%s.png" % [outdir, ids[idx]])
		made += 1
		cur.queue_free(); cur = null
	idx += 1
	if idx >= ids.size():
		print("ICONES ", made, " feitos; sem modelo: ", missing)
		quit()
		return false
	var data: Node = root.get_node("Data")
	var id: String = ids[idx]
	var model: String = data.icon_model(id)
	if ALIAS.has(id):
		model = ALIAS[id]
	var m: Node3D = null
	if model != "" and FileAccess.file_exists("res://assets/voxel/%s.vxm" % model):
		m = VoxelModel.instantiate(model, false)
	if m == null and id.begins_with("sela_") and data.items.has(id) and data.items[id].has("saddle_for"):
		# ícone da sela: fotografa a própria sela (estilo/cores da espécie), na posição "vista de cima"
		var sid: String = data.items[id].saddle_for
		var len_: float = float(data.species[sid].length)
		m = GlbModel.make_saddle({"pos": Vector3.ZERO, "width": 1.5, "len": 1.2, "pitch": 0.0, "height": 1.2, "body_len": 8.0}, GlbModel.saddle_style(sid, len_))
	if m == null:
		missing.append(id)
		return false
	var acc := [null]
	_bounds(m, Transform3D.IDENTITY, acc)
	var b: AABB = acc[0]
	var holder := Node3D.new(); vp.add_child(holder); holder.add_child(m)
	m.position = -b.get_center()
	var big := maxf(maxf(b.size.x, b.size.y), b.size.z)
	holder.scale = Vector3.ONE * ((0.8 if id.begins_with("sela_") else 1.0) / maxf(big, 0.001))
	# vista 3/4 de cima, igual para todos
	holder.rotation_degrees = Vector3(0, -35, 0)
	cam.look_at_from_position(Vector3(0.0, 0.75, 2.05), Vector3.ZERO, Vector3.UP)
	cur = holder
	wait = 3
	return false
