extends Node
var fails := 0
func _check(c: bool, m: String) -> void:
	if c: print("  ok   ", m)
	else:
		fails += 1
		print("  FAIL ", m)
func _ready() -> void:
	print("== test_ext")
	GameSession.settings.touch = true
	GameSession.apply_preset("leve")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_ext", false)
	var h := HUD.new()
	add_child(h)
	h.setup(w)
	for i in 100:
		w.bots.tick(0.1)
	h.open("tribe")
	_check(h.cur_panel == "tribe" and h.panels["tribe"].visible, "tela Tribo abre")
	h.open("emote")
	_check(h.panels["emote"].visible, "roda de emotes abre")
	h.ext._do_emote(HudExt.EMOTES[0])
	_check(h.cur_panel == "", "emote fecha a roda")
	_check(h.ext._emote_label != null and h.ext._emote_label.text == "Oi!", "balão do emote aparece no jogador")
	w.bots.bots[0].pos = w.player.global_position + Vector3(3, 0, 0)
	w.bots.bots[0].respawn_in = -1.0
	var l0: int = int(w.bots.bots[0].love)
	w.bots.on_player_emote(w.player.global_position, "emote_oi")
	_check(int(w.bots.bots[0].love) == l0 + 1, "sobrevivente por perto reage ao emote")
	# busca e filtro do inventario
	w.pd.inv.slots[12] = {"id": "fruta", "n": 3, "d": 0}
	w.pd.inv.slots[13] = {"id": "madeira", "n": 5, "d": 0}
	h._open_inv("inv")
	h._inv_q = "fruta"
	h._apply_inv_filter()
	var dim := 0
	var lit := 0
	for e in h._inv_btns:
		if (e[0] as Button).modulate.a < 0.5: dim += 1
		else: lit += 1
	_check(lit == 1 and dim == h._inv_btns.size() - 1, "busca 'fruta' destaca só 1 slot")
	h._inv_q = ""
	h._inv_cat = "recurso"
	h._apply_inv_filter()
	h._drop_filtered()
	_check(w.pd.inv.count("madeira") == 0 and w.pd.inv.count("fruta") == 3, "soltar tudo do filtro solta só os recursos")
	h._inv_cat = ""
	# bots: mansao, cozinha, atributos
	var small: Array = w.bots._blueprint(100.0, 100.0, 1)
	var big: Array = w.bots._blueprint(100.0, 100.0, 4)
	var camas := 0
	for e in big:
		if e[0] == "cama": camas += 1
	_check(big.size() > small.size() + 15 and camas >= 3, "mansao tem mais pecas e camas (%d vs %d pecas)" % [big.size(), small.size()])
	var bb: Dictionary = w.bots.bots[1]
	bb.level = 6
	bb.base = Vector3(50, 5, 50)
	bb.pos = Vector3(50, 5, 50)
	bb.inv.add("carne_assada", 4)
	bb.inv.add("fruta", 4)
	bb.inv.add("fibra", 4)
	_check(w.bots._cook_step(bb), "bot cozinha quando tem ingredientes")
	_check(bb.inv.count("ensopado_carne") + bb.inv.count("sopa_fruta") >= 1, "prato pronto no inventario do bot")
	var caio: Dictionary = {}
	for x in w.bots.bots:
		if str(x.name) == "Caio": caio = x
	if not caio.is_empty():
		caio.xp = 99999
		w.bots._xp(caio, 1)
		_check(int(caio.attr.melee) + int(caio.attr.hp) >= int(caio.level) / 2, "Caio gasta pontos em dano e vida")
	# comandos de longe
	var rb: Dictionary = w.bots.bots[1]
	rb.joined = true
	var r1: String = w.bots._remote_cmd(rb, "constroi uma mansao pra gente")
	_check(r1.contains("mansão") and rb.bdone == false and bool(rb.want_mansion), "comando de longe: construir mansão")
	var r2: String = w.bots._remote_cmd(rb, "pega madeira")
	_check(str(rb.order_item) == "madeira" and r2.contains("madeira"), "comando de longe: pegar madeira")
	for ti in w.field.rtype.size():
		if int(w.field.rtype[ti]) == 0 and w.field.alive[ti] == 1:
			rb.pos = w.field.rpos[ti] + Vector3(4, 0, 0)
			break
	rb.mission = ""
	w.bots._plan(rb)
	_check(str(rb.goal) == "gather", "bot começa a coletar a madeira pedida")
	_check(w.bots._remote_cmd(rb, "espera ai") != "" and str(rb.cmd) == "stay", "comando de longe: esperar")
	_check(w.bots._remote_cmd(rb, "segue") != "" and str(rb.cmd) == "follow", "comando de longe: seguir")
	_check(w.bots._remote_cmd(rb, "que dia lindo") == "", "conversa comum não vira comando")
	rb.joined = false
	var lb: Dictionary = w.bots.bots[0]
	var qs := {"quanto e 7 x 6": "42", "que horas sao": "dia", "por que o ceu e azul": "a", "como fazer uma casa": "fundação", "kkkk": "a", "quantos madeira voce tem": "madeira"}
	for q in qs:
		var ra: String = w.bots._answer_open(lb, w.bots._norm(q))
		_check(ra != "" and ra.contains(qs[q]), "pergunta solta '%s' -> %s" % [q, ra.left(40)])
	# G: era do metal
	for id in ["lingote_metal", "machado_metal", "espada_metal", "flecha_metal", "peito_metal", "pocao_cura"]:
		_check(Data.items.has(id) and not Data.recipe(id).is_empty() and Data.engrams.has(id), "item e receita de %s" % id)
	_check(Data.nodes.rock.extra.has("metal_bruto"), "rochas dão minério de metal")
	_check(UIKit.icon_tex("lingote_metal") != null and UIKit.icon_tex("peito_metal") != null, "itens de metal têm ícone")
	# H: tela Engramas
	w.pd.eng_pts = 50
	w.pd.lvl = 12
	h._open_inv("engrams")
	_check(h.inv_tab == "engrams" and h._inv_body.get_child_count() > 0, "aba Engramas abre")
	var antes: int = w.pd.learned.size()
	w.learn("lanca")
	_check(w.pd.learned.size() == antes + 1, "aprender engrama pela tela funciona")
	h._open_inv("profile")
	_check(h.inv_tab == "profile", "aba Você com barra de XP abre")
	# H: painel da estrutura (fogueira)
	w.pd.inv.add("madeira", 10)
	w.pd.inv.add("pedra", 10)
	w.pd.inv.add("fibra", 10)
	var fsid: int = w.place_structure_for(w.pd.inv, "fogueira", w.player.global_position + Vector3(2, 0, 0), 0.0, w.player.global_position, -1)
	_check(fsid >= 0 and w.nearest_station_sid() == fsid, "fogueira colocada é a estação mais perto")
	_check(w.station_near("fogueira"), "fogueira acesa conta como estação")
	w.set_lit(fsid, false)
	_check(not w.station_near("fogueira") and not bool(w.structures[fsid].lit), "fogueira apagada não conta como estação")
	h._open_inv("craft")
	_check(h.ext.struct_bar() != null, "painel da estrutura aparece na fabricação")
	w.set_lit(fsid, true)
	w.player.first_person = true
	w.player.apply_view()
	_check(w.player.cam.near < 0.05, "1ª pessoa: câmera não corta o braço")
	w.player.first_person = false
	w.player.apply_view()
	_check(w.player.cam.near >= 0.1, "3ª pessoa: plano de corte normal")
	# G v6: catalogo funcional
	_check(Data.items.size() >= 430, "catálogo tem %d itens" % Data.items.size())
	_check(Data.nodes.rock.extra.has("sal") and Data.nodes.rock.extra.has("ouro_bruto") and Data.nodes.bush.extra.has("mejoberry"), "recursos raros e frutas agora existem na natureza")
	var tem_pele := 0
	for sid in Data.species:
		if Data.species[sid].has("drops") and Data.species[sid].drops.has("pele"): tem_pele += 1
	_check(tem_pele > 10, "bichos dão pele (%d espécies)" % tem_pele)
	w.pd.inv.add("virote", 5)
	w.pd.inv.add("flecha", 5)
	w.pd.inv.add("flecha_narc", 5)
	w.pd.inv.add("bala_simples", 5)
	w.pd.inv.slots[0] = {"id": "besta", "n": 1, "d": 100}
	w.pd.sel = 0
	_check(w.ammo_kind() == "bolt" and w.ammo_owned() == ["virote"] and w.current_ammo() == "virote", "besta usa virote")
	w.pd.inv.slots[0] = {"id": "pistola", "n": 1, "d": 100}
	_check(w.ammo_kind() == "bullet" and w.current_ammo() == "bala_simples", "pistola usa bala")
	w.pd.inv.slots[0] = {"id": "arco", "n": 1, "d": 100}
	var a0: String = w.current_ammo()
	w.toggle_ammo()
	_check(w.ammo_kind() == "arrow" and w.current_ammo() != a0, "arco alterna entre flecha e flecha narcótica")
	for id in ["adaga", "katana", "estilingue", "fuzil_sniper", "peito_flak", "cap_tek", "parede_vidro", "bau_tek", "cha_energia", "machado_tek", "lingote_ouro"]:
		_check(Data.items.has(id) and not Data.recipe(id).is_empty() and Data.engrams.has(id), "novo item funcional: %s" % id)
	for id in ["parede_obsidiana", "armario", "cofre_cristal", "adrenalina", "cura_total", "casaco_pele", "chapeu_palha", "caixa_municao"]:
		_check(Data.items.has(id) and not Data.recipe(id).is_empty() and Data.engrams.has(id), "novo item (v6.2): %s" % id)
	for id in Data.items:
		var it: Dictionary = Data.items[id]
		if it.has("icon") and not Data.items.has(str(it.icon)) and UIKit.icon_tex(id) == null:
			_check(false, "ícone faltando para %s (%s)" % [id, it.icon])
	_check(Data.items.sedativo.has("torpor") and not Data.items.cura_leve.has("torpor") and Data.items.suco_gelado.has("water"), "efeitos só existem quando usados")
	# v7: construcoes do ARK funcionais
	for k in ["madeira", "fibra", "pedra", "lingote_metal", "pasta_cimento", "polvora"]:
		w.pd.inv.add(k, 400)
	w.pd.add_xp(0)
	var base := w.player.global_position + Vector3(8, 0, 0)
	var f1: int = w.place_structure_for(w.pd.inv, "fundacao", base, 0.0, w.player.global_position, -1)
	if f1 < 0:
		for dx in [10, 12, 14, -8, -10]:
			f1 = w.place_structure_for(w.pd.inv, "fundacao", w.player.global_position + Vector3(dx, 0, 3), 0.0, w.player.global_position, -1)
			if f1 >= 0: break
	_check(f1 >= 0, "fundação colocada para testar peças")
	if f1 >= 0:
		var fp: Vector3 = w.structures[f1].pos
		for pid in ["janela_madeira", "vao_pedra", "portal_metal", "portao_madeira"]:
			var pl: Dictionary = w.plan_placement(pid, fp + Vector3(1.25, 0, 0), 0.0)
			_check(bool(pl.ok), "%s encaixa na borda da fundação" % pid)
		var ps: int = w.place_structure_for(w.pd.inv, "portao_madeira", fp + Vector3(1.25, 0, 0), 0.0, w.player.global_position, -1)
		_check(ps >= 0 and w.structures[ps].node.get_node_or_null("leaf_col") != null, "portão de dino tem folha com colisão")
		w._use_structure(ps)
		_check(bool(w.structures[ps].open) and (w.structures[ps].node.get_node("leaf_col") as CollisionShape3D).disabled, "portão abre")
		for k in ["pedra", "madeira", "fibra", "lingote_metal"]:
			w.pd.inv.add(k, 50)
		var js: int = w.place_structure_for(w.pd.inv, "janela_pedra", fp + Vector3(-1.25, 0, 0), 0.0, w.player.global_position, -1)
		_check(js >= 0, "janela colocada (pedra %d madeira %d cost %s)" % [w.pd.inv.count("pedra"), w.pd.inv.count("madeira"), str(Data.structures.janela_pedra.cost)] + "")
	var fr: Vector3 = (w.structures[f1].pos if f1 >= 0 else w.player.global_position) + Vector3(0, 0, 7)
	for pid in ["rampa_madeira", "escada_pedra", "pilar_metal", "corrimao_palha", "lampiao", "tanque_madeira", "forja", "torreta", "espinhos_madeira", "canteiro_p"]:
		var sid2: int = -1
		var bigi := Inventory.new(80, 999999.0)
		for k in ["pedra", "madeira", "fibra", "lingote_metal", "polvora", "pasta_cimento"]:
			bigi.add(k, 90)
		var cx0: Vector3 = fr
		for ix in range(-8, 9):
			for iz in range(-8, 9):
				if sid2 >= 0: break
				var cand: Vector3 = cx0 + Vector3(float(ix) * 2.5, 0, float(iz) * 2.5)
				if bool(w.plan_placement(pid, cand, 0.0, cand).ok):
					sid2 = w.place_structure_for(bigi, pid, cand, 0.0, cand, -1)
		_check(sid2 >= 0 and w.structures.has(sid2), "%s pode ser construída" % pid)
		if pid == "canteiro_p" and sid2 >= 0:
			w.pd.inv.add("fruta", 3)
			w._use_structure(sid2)
			_check(str(w.structures[sid2].plant) == "fruta", "canteiro: plantou")
			w._tick_structs(200.0)
			var antes2: int = w.pd.inv.count("fruta")
			w._use_structure(sid2)
			_check(w.pd.inv.count("fruta") > antes2 and str(w.structures[sid2].plant) == "", "canteiro: colheu")
		if pid == "forja" and sid2 >= 0:
			w.player.global_position = w.structures[sid2].pos + Vector3(1.5, 0, 0)
			_check(w.station_near("forja"), "forja vira estação de fabricação")
		if pid == "torreta" and sid2 >= 0:
			var tcid: int = int(w.structures[sid2].cid)
			w.containers[tcid].inv.add("flecha", 5)
			_check(w.containers[tcid].inv.count("flecha") == 5, "torreta guarda munição")
	_check(Data.structures.janela_pedra.level == 28 and Data.structures.portao_metal.level == 51 and Data.structures.pilar_madeira.level == 12, "níveis seguem o ARK (janela pedra 28, portão metal 51, pilar madeira 12)")
	_check(Data.recipe("lingote_metal").station == "forja", "lingote agora é fundido na forja")
	_check(Data.items.size() >= 474, "catálogo chegou a %d itens (meta 474)" % Data.items.size())
	# E v7: ciclo de doma da Lúcia (boleadeira, nocaute, sela)
	var fly_rid := -1
	var mnt_rid := -1
	for rid in w.recs:
		var spc: Dictionary = Data.species[w.recs[rid].sid]
		if bool(spc.flying) and fly_rid < 0: fly_rid = int(rid)
		if bool(spc.mount) and not bool(spc.flying) and Data.recipe("sela_" + str(w.recs[rid].sid)).size() > 0 and mnt_rid < 0: mnt_rid = int(rid)
	_check(fly_rid >= 0 and mnt_rid >= 0, "o mundo tem voador e montaria para a Lúcia domar")
	var lu: Dictionary = w.bots.bots[0]
	lu.inv = Inventory.new(30, 99999.0)
	var inv2: Inventory = lu.inv
	inv2.add("arco", 1)
	inv2.add("fibra", 60)
	inv2.add("pedra", 10)
	inv2.add("flecha_narc", 10)
	inv2.add("carne_crua", 20)
	if fly_rid >= 0:
		var fsp: Dictionary = Data.species[w.recs[fly_rid].sid]
		w.bots._ko_prep(lu, fsp, true)
		_check(inv2.count("boleadeira") >= 1, "Lúcia fabrica boleadeira antes de caçar voador")
		inv2.add("boleadeira", 1)
		lu.goal = "kotame"
		lu.trec = fly_rid
		lu.ks = "bola"
		lu.act_t = 0.0
		lu.pos = w.recs[fly_rid].pos + Vector3(5, 0, 0)
		var antes_b: int = inv2.count("boleadeira")
		w.bots._act_kotame(lu, 0.1)
		_check(bool(w.recs[fly_rid].get("netted", false)) and inv2.count("boleadeira") == antes_b - 1 and str(lu.ks) == "shoot", "Lúcia joga a boleadeira no voador e depois atira")
	if mnt_rid >= 0:
		var rr: Dictionary = w.recs[mnt_rid]
		rr.tamed = true
		var rc: Dictionary = Data.recipe("sela_" + str(rr.sid))
		for k in rc["in"]:
			inv2.add(k, int(rc["in"][k]) + 2)
		lu.phase = BotManager.PH_SADDLE
		lu.saddle_rid = mnt_rid
		lu.saddle_next = BotManager.PH_SEEK
		lu.sad_start = Time.get_ticks_msec()
		w.bots._saddle_step(lu)
		_check(bool(rr.get("saddled", false)) and int(lu.phase) == BotManager.PH_SEEK, "Lúcia faz e coloca a sela e parte para te procurar")
	var pteros: Dictionary = {}
	_check(Data.items.boleadeira.has("throw") and not Data.recipe("boleadeira").is_empty(), "boleadeira existe para o jogador também")
	w.pd.inv.slots[1] = {"id": "boleadeira", "n": 3, "d": 0}
	w.cancel_build()
	w.pd.sel = 1
	w._cd_attack = 0.0
	w.primary_action()
	_check(int(w.pd.inv.slots[1].n) == 2, "jogador arremessa boleadeira (restam %s, held=%s dead=%s)" % [str(w.pd.inv.slots[1]), w.pd.held_id(), str(w.dead)])
	# E v7: falas variadas, humor e repetição
	var lu2: Dictionary = w.bots.bots[0]
	lu2.rep = {}
	lu2.mad_until = 0
	lu2.said = []
	var seen := {}
	for g in ["oi", "ola", "e ai", "opa", "salve", "bom dia", "hey"]:
		seen[w.bots._chat_reply(lu2, g)] = true
	_check(seen.size() >= 6, "7 cumprimentos diferentes geraram %d respostas distintas" % seen.size())
	lu2.rep = {}
	var q1: String = w.bots._chat_reply(lu2, "bom papo")
	var q2: String = w.bots._chat_reply(lu2, "bom papo")
	var q3: String = w.bots._chat_reply(lu2, "bom papo")
	var q4: String = w.bots._chat_reply(lu2, "bom papo")
	var q5: String = w.bots._chat_reply(lu2, "bom papo")
	_check(Dialogue.REPEAT1.has(q2) and Dialogue.REPEAT2.has(q3) and Dialogue.REPEAT3.has(q4) and Dialogue.REPEAT4.has(q5), "repetir a mesma frase deixa a Lúcia cada vez mais brava")
	var q6: String = w.bots._chat_reply(lu2, "qualquer coisa")
	_check(Dialogue.MAD.has(q6), "depois de ignorar, ela fica de mau humor e responde seco")
	var q7: String = w.bots._chat_reply(lu2, "desculpa por favor")
	_check(Dialogue.FORGIVE.has(q7), "pedir desculpa faz ela perdoar")
	var q8: String = w.bots._chat_reply(lu2, "como voce esta")
	_check(q8 != "" and not Dialogue.MAD.has(q8), "e voltam a conversar normalmente")
	_check(Dialogue.GREET.size() + Dialogue.HOW.size() + Dialogue.NAME.size() + Dialogue.GAME.size() + Dialogue.OPEN.size() >= 55, "falas novas somadas às antigas")
	# desempenho: listas em paginas (nao desenham centenas de linhas)
	w.pd.eng_pts = 500
	w.pd.lvl = 90
	for id in Data.engrams.keys():
		w.pd.learned[id] = true
	var t0 := Time.get_ticks_msec()
	h._craft_cat = ""
	h._open_inv("craft")
	var t_craft := Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	h._open_inv("engrams")
	var t_eng := Time.get_ticks_msec() - t0
	_check(h._count_nodes(h._inv_body) < 3000 and t_craft < 400 and t_eng < 400, "craft/engramas leves (%d nós, craft %d ms, engramas %d ms)" % [h._count_nodes(h._inv_body), t_craft, t_eng])
	# arvore derrubada nao pode reaparecer em pe depois do balanco
	var ti := -1
	for k in w.field.count:
		if int(w.field.rtype[k]) <= 1 and w.field.alive[k] == 1 and w.field._near[k] != null:
			ti = k
			break
	if ti >= 0:
		w.field.shake(ti)
		w.field.set_alive(ti, false)
		await get_tree().create_timer(0.7).timeout
		_check(w.field.bad_puts == 0 and not w.field._shaking.has(ti), "árvore derrubada não é redesenhada em pé depois do balanço")
	# escolher onde renascer
	var opts: Array = w.spawn_options()
	_check(opts.size() >= 1 and str(opts[0].name).begins_with("Praia"), "tela de morte oferece %d lugares para renascer" % opts.size())
	w.dead = true
	var alvo: Vector3 = opts[opts.size() - 1].pos
	w.respawn(alvo)
	_check(w.player.global_position.distance_to(alvo + Vector3(0, 1.5, 0)) < 0.5, "renasce no lugar escolhido")
	# E: demolir o que não usa mais
	var db: Dictionary = w.bots.bots[1]
	db.bdone = true
	db.base = w.player.global_position + Vector3(0, 0, 40)
	db.pen = Vector3(-1, -1, -1)
	var bigb := Inventory.new(80, 999999.0)
	for k in ["madeira", "fibra", "pedra"]:
		bigb.add(k, 200)
	var sid_far := -1
	var sid_near := -1
	for ix in range(-6, 7):
		for iz in range(-6, 7):
			var cp: Vector3 = w.player.global_position + Vector3(float(ix) * 2.5, 0, float(iz) * 2.5)
			if sid_far < 0 and bool(w.plan_placement("fogueira", cp, 0.0, cp).ok) and cp.distance_to(db.base) > 25.0:
				sid_far = w.place_structure_for(bigb, "fogueira", cp, 0.0, cp, int(db.id))
	var cb: Vector3 = db.base
	for ix in range(-3, 4):
		for iz in range(-3, 4):
			var cp2: Vector3 = cb + Vector3(float(ix) * 2.5 + 1.25, 0, float(iz) * 2.5 + 1.25)
			if sid_near < 0 and bool(w.plan_placement("bancada", cp2, 0.0, cp2).ok):
				sid_near = w.place_structure_for(bigb, "bancada", cp2, 0.0, cp2, int(db.id))
	var madeira0: int = db.inv.count("madeira")
	var n_rem: int = w.bots._cleanup_strays(db)
	_check(sid_far >= 0 and n_rem >= 1 and not w.structures.has(sid_far), "bot demole acampamento velho longe da casa (%d peça)" % n_rem)
	if sid_near >= 0:
		_check(w.structures.has(sid_near), "bot mantém as peças perto da casa")
	_check(db.inv.count("madeira") > madeira0, "bot recupera metade do material")
	db.joined = true
	var rd: String = w.bots._remote_cmd(db, "demole a casa")
	_check(rd.contains("demoli") and (db.base as Vector3).x < 0.0, "comando de longe: demolir a casa")
	db.joined = false
	# H: latitude e longitude no mapa
	var bx0: Array = WorldGen.ISLAND_BOXES[0]
	var ci1: Dictionary = HudExt.coords(Vector3(float(bx0[1]) + float(bx0[3]) * 0.5, 0, float(bx0[2]) + float(bx0[4]) * 0.5))
	_check(str(ci1.island) == str(bx0[0]) and float(ci1.lat) > 0.0 and float(ci1.lat) < 100.0 and float(ci1.lon) > 0.0 and float(ci1.lon) < 100.0, "centro da primeira ilha tem Lat/Lon entre 0 e 100")
	var bx1: Array = WorldGen.ISLAND_BOXES[1]
	_check(HudExt.coords(Vector3(float(bx1[1]) + float(bx1[3]) * 0.5, 0, float(bx1[2]) + float(bx1[4]) * 0.5)).island == str(bx1[0]), "coordenada reconhece a segunda ilha")
	_check(HudExt.coords(Vector3(1460, 0, 1300)).island != "The Island", "mar aberto não vira ilha")
	# H/E: inventário da criatura nocauteada
	var ko_c: Creature = null
	for cid2 in w.creatures:
		var cc: Creature = w.creatures[cid2]
		if cc != null and is_instance_valid(cc) and not cc.tamed and cc.def.food.size() > 0 and str(cc.def.tame) == "ko":
			ko_c = cc
			break
	if ko_c == null:
		for cid3 in w.creatures:
			var c3: Creature = w.creatures[cid3]
			if c3 != null and is_instance_valid(c3) and not c3.tamed and c3.def.food.size() > 0:
				ko_c = c3
				break
	_check(ko_c != null, "existe criatura para testar a doma por inventário")
	if ko_c != null:
		ko_c.state = Creature.S.KO
		ko_c.torpor = ko_c.torpor_max * 0.3
		ko_c.tame_need = 3
		ko_c.tame_fed = 0
		var food: String = ko_c.def.food[0]
		w.pd.inv.add(food, 12)
		w.pd.inv.add("narcobaga", 5)
		var movido: int = w.ko_put(ko_c, food, 12)
		var movido2: int = w.ko_put(ko_c, "narcobaga", 5)
		_check(movido > 0 and movido2 == 5 and ko_c.inv.count("narcobaga") == 5, "põe comida e narcobagas no inventário da criatura")
		w.ko_put(ko_c, "pedra", 1)
		_check(ko_c.inv.count("pedra") == 0, "criatura não aceita item que não serve")
		var tor0: float = ko_c.torpor
		var fed0: int = ko_c.tame_fed
		w._tick_ko_inventories(1.5)
		_check(ko_c.torpor > tor0 and ko_c.inv.count("narcobaga") < 5, "ela usa narcobaga sozinha quando o torpor cai")
		_check(ko_c.tame_fed > fed0 or ko_c.tamed, "ela come a comida do inventário sozinha")
		for k in 6:
			ko_c.ko_eat_t = 0.0
			ko_c.ko_t = 0.0
			w._tick_ko_inventories(1.1)
		_check(ko_c.tamed, "doma termina só com a comida no inventário")
		h.cur_creature = ko_c
		h._refresh_creature()
		w.ko_take(ko_c, food)
		# domada: guarda itens e abre o inventário
		w.pd.inv.add("pedra", 5)
		var guardou: int = w.store_put(ko_c, "pedra", 5)
		_check(guardou > 0 and ko_c.inv.count("pedra") == guardou, "criatura domada guarda qualquer item (%d pedras)" % guardou)
		h._refresh_creature()
		_check(h._cre_box.get_child_count() > 3, "painel da criatura domada mostra o inventário")
		w.ko_take(ko_c, "pedra")
		_check(w.pd.inv.count("pedra") >= 5, "pega de volta da criatura")
	# HUD estilo ARK: simbolos que esvaziam
	var ifl := IconFill.new().setup(UIKit.icon_tex("st_hp"), 60.0)
	add_child(ifl)
	ifl.value = 40.0
	_check(absf(ifl._clip.size.y - 24.0) < 0.5 and absf(ifl._clip.position.y - 36.0) < 0.5, "símbolo com 40%% tem a cor só nos 40%% de baixo")
	ifl.value = 0.0
	_check(ifl._clip.size.y < 0.5, "símbolo vazio some a cor")
	w.pd.hp = w.pd.max_hp() * 0.25
	h._set_bar("hp", w.pd.hp, w.pd.max_hp())
	_check(absf(h._bars["hp"].bar.value - 25.0) < 0.5, "vida do jogador controla o símbolo da vida")
	ifl.queue_free()
	h._open_inv("inv")
	_check(PlayerData.HOT == 10, "barra de acesso frequente tem 10 slots (5 x 2)")
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit()
