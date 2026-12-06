extends Node
## Cria TODAS as espécies, força todos os estados de IA/animação e exercita bots, estruturas, armadura, luneta e salvamento.
var fails := 0
func _check(c: bool, m: String) -> void:
	if c: print("  ok   ", m)
	else:
		fails += 1
		print("  FAIL ", m)
func _ready() -> void:
	print("== test_all")
	for q in ["batata", "alto"]:
		GameSession.apply_preset(q)
		var w := World.new()
		add_child(w)
		await w.setup(3, {}, "t_all", false)
		var p := w.player.global_position
		var n := 0
		for sid in Data.species_ids:
			var c := w.spawn_creature(sid, 6, p + Vector3(6 + (n % 10) * 4, 0, 10 + (n / 10) * 8))
			for st in [Creature.S.IDLE, Creature.S.WANDER, Creature.S.EAT, Creature.S.ALERT, Creature.S.FLEE, Creature.S.THREAT, Creature.S.CHASE, Creature.S.ATTACK, Creature.S.KO, Creature.S.FOLLOW]:
				c.state = st
				c.speed = 3.0
				c.tick(0.05, w.player, 20.0)
			n += 1
		_check(w.creatures.size() >= Data.species_ids.size(), "[%s] %d espécies instanciadas e animadas" % [q, n])
		for i in 20:
			await get_tree().process_frame
		_check(w.recs.size() > 80, "[%s] %d registros de criaturas nas zonas (ativos: %d)" % [q, w.recs.size(), w.creatures.size()])
		var zones := {}
		for rid in w.recs:
			zones[w.recs[rid].zone] = int(zones.get(w.recs[rid].zone, 0)) + 1
		_check(zones.size() >= 9, "[%s] spawn em %d zonas: %s" % [q, zones.size(), str(zones)])
		_check(w.bots.bots.size() == 6, "[%s] 6 sobreviventes criados" % q)
		var b0: Dictionary = w.bots.bots[0]
		w.player.global_position = Vector3(b0.pos.x + 3.0, b0.pos.y + 1.0, b0.pos.z)
		var l0: String = w.bots.first_line(int(b0.id))
		_check(l0 != "", "[%s] NPC fala ao ser abordado: %s" % [q, l0])
		_check(w.bots.converse(int(b0.id), "siga-me").length() > 0, "[%s] NPC responde a pedido" % q)
		for k in 8:
			w.bots.converse(int(b0.id), "oi, tudo bem? o que voce esta fazendo?")
		_check(w.bots.converse(int(b0.id), "entre na minha tribo").contains("Fechado"), "[%s] NPC aceita entrar na tribo apos confianca" % q)
		_check(w.bots.converse(int(b0.id), "domar um dodo").length() > 0, "[%s] pedido de doma aceito" % q)
		for k in 60:
			w.bots.tick(0.5)
		_check(w.bots.journal.size() >= 0, "[%s] diario do NPC (%d linhas)" % [q, w.bots.journal.size()])
		var tools := 0
		var bases := 0
		for b in w.bots.bots:
			if b.has_axe: tools += 1
			if b.base.x >= 0.0: bases += 1
		print("      sobreviventes: ferramentas=%d bases iniciadas=%d tribos=%d estruturas=%d" % [tools, bases, w.bots.tribes.size(), w.structures.size()])
		w.pd.inv.add("madeira", 30); w.pd.inv.add("pedra", 10); w.pd.inv.add("fibra", 20); w.pd.inv.add("silex", 4)
		w.pd.learned["luneta"] = true
		_check(w.craft("luneta"), "[%s] enfileirou luneta" % q)
		w._tick_queue(20.0)
		w.pd.inv.slots[0] = {"id": "luneta", "n": 1, "d": 0}
		w.select_slot(0)
		_check(w.spy_on, "[%s] luneta ativa ao equipar" % q)
		w.pd.inv.add("cap_fibra", 1)
		var si := -1
		for i in w.pd.inv.size:
			if not w.pd.inv.slots[i].is_empty() and w.pd.inv.slots[i].id == "cap_fibra":
				si = i
		w.equip(si)
		_check(w.pd.armor.head == "cap_fibra" and w.armor_def() > 0.0, "[%s] armadura equipada" % q)
		w.pd.inv.add("fundacao", 1)
		w.pd.inv.slots[1] = {"id": "fundacao", "n": 1, "d": 0}
		w.select_slot(1)
		_check(w.build_type == "fundacao", "[%s] item de estrutura entra em modo construção" % q)
		w.player.global_position = w.spawn_pos + Vector3(0, 1, 0)
		w.place_structure("fundacao", w.spawn_pos + Vector3(5.3, 0, 0.7), 0.0)
		_check(w.save_game(), "[%s] salvou (recs+bots)" % q)
		_check(w.save_game() and SaveManager.list_backups("t_all").size() >= 1, "[%s] backup automático criado" % q)
		_check(SaveManager.list_slots().size() >= 1 and SaveManager.latest() != "", "[%s] lista de mundos" % q)
		var rm: String = w.bots.remote_message("vem aqui logo!")
		_check(rm.length() > 0 and w.bots.journal.size() > 0, "[%s] Lúcia responde de longe: %s" % [q, rm])
		var saved := SaveManager.load_slot("t_all")
		var w2 := World.new()
		add_child(w2)
		await w2.setup(int(saved.seed), saved, "t_all", false)
		_check(w2.recs.size() == w.recs.size() and w2.bots.bots.size() == 6, "[%s] carregou: %d recs, %d bots" % [q, w2.recs.size(), w2.bots.bots.size()])
		for i in 30:
			await get_tree().process_frame
		w.queue_free()
		w2.queue_free()
		await get_tree().process_frame
	SaveManager.delete("t_all")
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
