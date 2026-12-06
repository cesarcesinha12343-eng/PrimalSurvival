extends Node
var fails := 0
func _check(c: bool, m: String) -> void:
	if c: print("  ok   ", m)
	else:
		fails += 1
		print("  FAIL ", m)
func _ready() -> void:
	print("== test_oldsave")
	GameSession.apply_preset("leve")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_old", false)
	# simula um save ANTIGO: sem 'seeker', sem história e com nomes velhos
	var d: Dictionary = w.bots.serialize()
	for e in d.bots:
		for k in ["seeker", "phase", "story_v", "know", "age", "born", "flags", "recent", "hurry"]:
			e.erase(k)
		e["name"] = "Ana" if int(e.id) == 0 else "Bruno"
	d["journal"] = []
	w.bots.restore(d)
	var si: Dictionary = w.bots.seeker_info()
	_check(not si.is_empty() and si.name == "Lúcia", "save antigo ganha a Lúcia (%s)" % str(si.get("name", "?")))
	var caio := false
	for b in w.bots.bots:
		if str(b.name) == "Caio" and bool(b.seeker):
			caio = true
	_check(caio, "save antigo ganha o Caio")
	w.player.global_position = Vector3(500, 6, 900)
	for i in 400:
		w.bots.tick(0.1)
	_check(w.bots.journal.size() > 3, "pensamentos aparecem (%d linhas)" % w.bots.journal.size())
	var n0: int = w.bots.journal.size()
	var r: String = w.bots.remote_message("vem aqui logo")
	_check(r != "" and w.bots.journal.size() >= n0 + 2, "mensagem escrita aparece e ela responde: %s" % r)
	for msg in ["quero ter filhos com você", "te amo", "o que você acha de bananas?", "me conta uma piada", "estou triste hoje", "você é linda", "qual sua opinião sobre o raptor", "asdfgh"]:
		var rr: String = w.bots.remote_message(msg)
		print("      você: ", msg, "  ->  ", rr)
		_check(rr != "" and not rr.contains("não entendi") and not rr.contains("Não captei"), "responde: %s" % msg)
	SaveManager.delete("t_old")
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
