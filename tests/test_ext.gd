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
	w.pd.inv.slots[8] = {"id": "fruta", "n": 3, "d": 0}
	w.pd.inv.slots[9] = {"id": "madeira", "n": 5, "d": 0}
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
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit()
