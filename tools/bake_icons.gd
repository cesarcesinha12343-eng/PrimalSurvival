extends SceneTree
## Gera os ícones PNG dos itens (renderiza os modelos voxel). Uso (precisa de renderização):
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/bake_icons.gd
const SIZE := 128
func _initialize() -> void:
	_run()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/icons")
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.88, 0.95)
	e.ambient_light_energy = 0.75
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var D = load("res://scripts/core/data.gd").new()
	var count := 0
	var jobs := []
	for id in D.item_ids:
		jobs.append([id, D.icon_model(id)])
	jobs.append(["ui_bag", "bag"])
	for jb in jobs:
		var id: String = jb[0]
		var mn: String = jb[1]
		if mn == "" or not FileAccess.file_exists("res://assets/voxel/%s.vxm" % mn):
			print("sem modelo para ", id)
			continue
		var m := VoxelModel.instantiate(mn, false)
		var holder := Node3D.new()
		holder.add_child(m)
		vp.add_child(holder)
		if mn.begins_with("tool_"):
			holder.rotation_degrees = Vector3(0, 25, 40)
		elif mn in ["s_wall", "s_door", "s_fence"]:
			holder.rotation_degrees = Vector3(0, -32, 0)
		else:
			holder.rotation_degrees = Vector3(-18, -35, 0)
		await process_frame
		var bb := _aabb(holder)
		var c := bb.get_center()
		var ext := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
		cam.size = ext * 1.45
		cam.global_position = c + Vector3(0, 0, 12)
		cam.look_at(c, Vector3.UP)
		await process_frame
		await process_frame
		var img := vp.get_texture().get_image()
		img.save_png("res://assets/icons/%s.png" % id)
		count += 1
		holder.queue_free()
		await process_frame
	print("ícones gerados: ", count)
	quit()

func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var a := mi.global_transform * mi.get_aabb()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out
