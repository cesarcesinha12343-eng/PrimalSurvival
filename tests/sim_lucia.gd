extends Node
## Simula a Lúcia por alguns minutos de jogo e mostra se ela anda (posição, o que está fazendo).
func _ready() -> void:
	GameSession.apply_preset("batata")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_sim", false)
	var lu: Dictionary = {}
	for b in w.bots.bots:
		if str(b.name) == "Lúcia":
			lu = b
	if lu.is_empty():
		print("SEM LUCIA"); get_tree().quit(); return
	print("chaves: ", lu.keys().slice(0, 60))
	var p0: Vector3 = lu.pos
	var last: Vector3 = p0
	for i in 721:
		w.bots.tick(0.5)
		if i % 120 == 0:
			var moved: float = (lu.pos as Vector3).distance_to(last)
			print("i=%d t=%4ds pos=(%.2f, %.2f) andou %.1f m | goal=%s hp=%.0f food=%.0f water=%.0f speed=%.1f act_t=%.1f stuck=%s tpos=%s tres=%s axe=%s sleeping=%s" % [i, i / 2, lu.pos.x, lu.pos.z, moved, str(lu.goal), float(lu.hp), float(lu.food), float(lu.water), float(lu.speed), float(lu.act_t), str(lu.stuck), str(lu.tpos), str(lu.tres), str(lu.has_axe), str(lu.sleeping)])
			last = lu.pos
	print("TOTAL andou: %.1f m do ponto inicial" % (lu.pos as Vector3).distance_to(p0))
	get_tree().quit()
