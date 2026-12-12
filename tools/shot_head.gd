extends Node
## Foto lateral ortografica da cabeca do modelo ORIGINAL (tools/orig). Env: ID, CZ, CY, SIZE, SHOT. +Z para a direita, +Y para cima.
func _ready() -> void:
	get_window().size = Vector2i(700, 700)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.82)
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-20, 90, 0); add_child(sun)
	var d := GLTFDocument.new(); var st := GLTFState.new()
	d.append_from_file(ProjectSettings.globalize_path(("res://assets/modelos/" if OS.get_environment("NEW") != "" else "res://tools/orig/") + OS.get_environment("ID") + ".glb"), st)
	add_child(d.generate_scene(st))
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = float(OS.get_environment("SIZE"))
	add_child(cam)
	cam.look_at_from_position(Vector3(-5, float(OS.get_environment("CY")), float(OS.get_environment("CZ"))), Vector3(0, float(OS.get_environment("CY")), float(OS.get_environment("CZ"))), Vector3.UP)
	cam.make_current()
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
	get_tree().quit()
