extends Node
## Teste: dino que corre contra uma parede de construção fica tonto (S.STUN).
var main: Node
func _hold(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _ready() -> void:
	print("== test_bonk")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var guard := 0
	while main.menu == null and guard < 3000:
		await get_tree().process_frame
		guard += 1
	SaveManager.delete("mundo_bonk")
	main._begin(false)
	guard = 0
	while not main.in_game and guard < 6000:
		await get_tree().process_frame
		guard += 1
	var w: World = main.world
	await _hold(60)
	var base: Vector3 = w.player.global_position
	var gy := w.gen.height_at(base.x + 30.0, base.z)
	# parede de construção 12 m à frente do dino, com o corpo marcado "struct"
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	wall.set_meta("struct", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.3, 6.0, 20.0)
	cs.shape = bs
	wall.add_child(cs)
	wall.position = Vector3(base.x + 40.0, gy + 3.0, base.z)
	add_child(wall)
	var c: Creature = w.spawn_creature("rex", 5, Vector3(base.x + 25.0, gy, base.z))
	c.hunt_cd = 0.0
	c.state = Creature.S.CHASE
	c.timer = 30.0
	c.speed = 8.0
	var stunned := false
	for i in 400:
		# o "jogador" fica do outro lado da parede: o dino corre direto para ela
		c.state = c.state if c.state == Creature.S.STUN else Creature.S.CHASE
		c.yaw = PI * 0.5
		c.timer = 30.0
		await get_tree().physics_frame
		if c.state == Creature.S.STUN:
			stunned = true
			break
	print("  ", "ok  " if stunned else "FAIL", " dino ficou tonto ao bater na parede (stun_t=%.1f, x=%.1f)" % [c.stun_t, c.position.x - base.x])
	await _hold(10)
	get_tree().quit(0 if stunned else 1)
