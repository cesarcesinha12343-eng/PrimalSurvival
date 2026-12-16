extends Node
## Só existe (é desenhado e processado) o que está na ilha onde o jogador está.
## Ilhas: 0 The Island, 1 Fjordur, 2 Valguero, 3 Ragnarok, 4 central secreta.
var roots: Array = []
var props: Array = []   # nós soltos (obeliscos, arcos de caverna)
var _t := 0.0
var now := -1
static func island_of(p: Vector3) -> int:
	if Vector2(p.x - 1460.0, p.z - 1320.0).length() < 190.0:
		return 4
	if p.x > 1460.0:
		return 1 if p.z <= 1320.0 else 3
	return 0 if p.z <= 1320.0 else 2

func _process(dt: float) -> void:
	_t -= dt
	var cam := get_viewport().get_camera_3d()
	if _t > 0.0 or cam == null or cam.global_position.y < -100.0:
		return
	_t = 0.5
	var q := island_of(cam.global_position)
	if q == now:
		return
	now = q
	apply()

func apply() -> void:
	var all: Array = props.duplicate()
	for r in roots:
		if is_instance_valid(r):
			all.append_array(r.get_children())
	for c in all:
		if is_instance_valid(c):
			if c is Node3D:
				var at: Vector3 = c.global_position
				if c is VisualInstance3D:
					at = c.global_transform * c.get_aabb().get_center()
				var on := island_of(at) == now
				c.visible = on
				c.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
