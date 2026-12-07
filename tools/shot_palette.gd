extends Node
## Foto das paletas de cor de uma espécie. Uso: xvfb-run godot --rendering-driver opengl3 res://tools/shot_palette.tscn -- /tmp/saida.png rex
var frames := 0
var vp: SubViewport
var out := "/tmp/pal.png"
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var id: String = args[1]
	vp = SubViewport.new(); vp.size = Vector2i(1800, 420); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.82)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 60, 0); vp.add_child(sun)
	var holder := Creature.new()
	var def: Dictionary = Data.species[id]
	var z := 0.0
	for i in Creature.PALETTES.size():
		var m: Node3D = GlbModel.build(id, 7.0, false)
		GlbModel.configure(m, def)
		holder._apply_palette(m, Creature.PALETTES[i][1])
		m.position = Vector3(0, 0, z)
		vp.add_child(m)
		z -= 8.5
	var cam := Camera3D.new(); cam.fov = 40; vp.add_child(cam)
	cam.look_at_from_position(Vector3(24.0, 3.0, z * 0.5 + 4.0), Vector3(0, 1.8, z * 0.5 + 4.0), Vector3.UP)
func _process(_d: float) -> void:
	frames += 1
	if frames == 30:
		vp.get_texture().get_image().save_png(out)
		get_tree().quit()
