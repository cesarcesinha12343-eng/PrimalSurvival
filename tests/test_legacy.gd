extends Node
## Teste: nenhum dino feio (de blocos, sem modelo .glb) nasce no mundo novo.
func _ready() -> void:
	print("== test_legacy")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var g := 0
	while main.menu == null and g < 3000:
		await get_tree().process_frame
		g += 1
	SaveManager.delete("mundo_legacy")
	main._begin(false)
	g = 0
	while not main.in_game and g < 6000:
		await get_tree().process_frame
		g += 1
	var w: World = main.world
	await get_tree().create_timer(1.0).timeout
	var counts := {}
	var bad: Array = []
	for rid in w.recs:
		var sid: String = w.recs[rid].sid
		counts[sid] = int(counts.get(sid, 0)) + 1
		if not GlbModel.has(str(Data.species[sid].get("base_id", sid))):
			bad.append(sid)
	print("  total de bichos: ", w.recs.size(), "  espécies diferentes: ", counts.size())
	print("  feios (sem modelo .glb): ", bad)
	print("  ", "ok  " if bad.is_empty() else "FAIL", " só dinos realistas")
	get_tree().quit(0 if bad.is_empty() else 1)
