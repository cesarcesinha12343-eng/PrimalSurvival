class_name DataExt
extends RefCounted
## Catálogo estendido (tarefa G, v6): deixa os itens existentes FUNCIONAIS (de onde vêm os recursos, munição certa para cada arma)
## e acrescenta mais itens no estilo ARK. Chamado no fim de Data._build_catalog(). Itens repetidos são ignorados por _cat_item.

static func apply(d: Node) -> void:
	_sources(d)
	_ammo_kinds(d)
	_new_ammo_and_ranged(d)
	_melee(d)
	_armor_sets(d)
	_structure_tiers(d)
	_foods(d)
	_tools(d)
	_misc_recipes(d)
	_more_structures(d)
	_more_consumables(d)
	_cosmetics(d)
	_weapon_variants(d)
	_more_dishes(d)
	_ark_pieces(d)
	_bolas(d)

## Só põe no item os efeitos que existem (zero = não tem), para o jogo saber como usar (comer, curar, nocautear bicho).
static func _fx(food: float, water: float, heal: float, stam: float, torpor: float, icon: String) -> Dictionary:
	var e := {"icon": icon}
	if food != 0.0: e["food"] = food
	if water != 0.0: e["water"] = water
	if heal != 0.0: e["heal"] = heal
	if stam != 0.0: e["stam"] = stam
	if torpor != 0.0: e["torpor"] = torpor
	return e

# ------------------------------------------------------------------ de onde vêm os recursos (antes vários eram impossíveis de obter)
static func _sources(d: Node) -> void:
	var rock: Dictionary = d.nodes["rock"].extra
	for k in {"sal": 0.10, "enxofre": 0.06, "obsidiana": 0.04, "ouro_bruto": 0.035, "petroleo": 0.03, "perola": 0.02, "perola_negra": 0.008}:
		rock[k] = {"sal": 0.10, "enxofre": 0.06, "obsidiana": 0.04, "ouro_bruto": 0.035, "petroleo": 0.03, "perola": 0.02, "perola_negra": 0.008}[k]
	d.nodes["tree"].extra["seiva"] = 0.10
	var bush: Dictionary = d.nodes["bush"].extra
	bush["mejoberry"] = 0.22
	bush["amarberry"] = 0.14
	bush["azulberry"] = 0.14
	bush["tintoberry"] = 0.14
	bush["citronal"] = 0.10
	d.nodes["reed"].extra["cenoura"] = 0.08
	d.nodes["reed"].extra["batata_doce"] = 0.08
	d.nodes["reed"].extra["cogumelo"] = 0.06
	# bichos também dão pele, queratina e quitina (antes só carne e couro)
	for sid in d.species:
		var sp: Dictionary = d.species[sid]
		if not sp.has("drops"):
			continue
		var ln := float(sp.get("length", 2.0))
		var pw := int(sp.get("power", 1))
		sp.drops["pele"] = maxi(1, int(ln * 0.4))
		if pw >= 3:
			sp.drops["queratina"] = maxi(1, int(ln * 0.25))
		if pw == 2 or pw == 4:
			sp.drops["quitina"] = maxi(1, int(ln * 0.2))
	# lingote de ouro nunca teve receita
	d._cat_item("lingote_ouro", "Lingote de ouro", "recurso", 100, 0.4, Color(0.95, 0.8, 0.2), {"icon": "pedra"}, {"ouro_bruto": 2, "madeira": 2}, 1, "fogueira", 40, 30)
	if not d.recipe("lingote_ouro").is_empty():
		pass
	else:
		d.recipes.append({"id": "lingote_ouro", "in": {"ouro_bruto": 2, "madeira": 2}, "out": {"lingote_ouro": 1}, "station": "fogueira", "time": 9.0, "level": 40, "xp": 30})
		d.engrams["lingote_ouro"] = {"kind": "recipe", "lvl": 40, "cost": 10}

# ------------------------------------------------------------------ cada arma à distância usa a SUA munição
const AMMO_KIND := {"flecha": "arrow", "flecha_narc": "arrow", "flecha_fogo": "arrow", "flecha_silex": "arrow", "flecha_metal": "arrow", "flecha_veneno": "arrow", "flecha_ouro": "arrow",
	"virote": "bolt", "virote_narc": "bolt", "bala_simples": "bullet", "bala_grande": "bullet", "bala_narc": "bullet", "dardo_narc": "dart"}
const WEAPON_KIND := {"arco": ["arrow", 1.0], "arco_composto": ["arrow", 1.3], "besta": ["bolt", 1.25], "pistola": ["bullet", 1.0], "rifle": ["bullet", 1.4]}

static func _ammo_kinds(d: Node) -> void:
	for id in AMMO_KIND:
		if d.items.has(id):
			d.items[id].akind = AMMO_KIND[id]
	for id in WEAPON_KIND:
		if d.items.has(id):
			d.items[id].ammo = WEAPON_KIND[id][0]
			d.items[id].rmul = WEAPON_KIND[id][1]

static func _new_ammo_and_ranged(d: Node) -> void:
	# munição nova
	for m in [["pedra_lisa", "Pedra lisa", 9.0, 0.0, "stone", {"pedra": 2}, 4, "", "pedra"], ["cartucho", "Cartucho de escopeta", 95.0, 1.0, "shell", {"lingote_metal": 1, "polvora": 2}, 46, "bancada", "bala_simples"],
			["cartucho_narc", "Cartucho tranquilizante", 8.0, 110.0, "shell", {"cartucho": 2, "narcotico_forte": 1}, 50, "bancada", "bala_narc"], ["dardo_forte", "Dardo narcótico forte", 4.0, 130.0, "dart", {"dardo_narc": 2, "narcotico_forte": 1}, 36, "bancada", "dardo_narc"],
			["bala_perfurante", "Bala perfurante", 110.0, 1.0, "bullet", {"lingote_metal": 2, "polvora": 3, "cristal": 1}, 58, "bancada", "bala_grande"], ["flecha_obsidiana", "Flecha de obsidiana", 48.0, 1.0, "arrow", {"madeira": 2, "obsidiana": 1, "fibra": 2}, 30, "bancada", "flecha_silex"],
			["virote_ouro", "Virote de ouro", 70.0, 1.0, "bolt", {"madeira": 2, "lingote_ouro": 1}, 46, "bancada", "virote"], ["flecha_tek", "Flecha de energia", 120.0, 1.0, "arrow", {"madeira": 1, "cristal": 2, "eletronicos": 1}, 80, "bancada", "flecha_metal"]]:
		d._cat_item(m[0], m[1], "munição", 60, 0.15, Color(0.7, 0.7, 0.75), {"arrow": {"dmg": m[2], "torpor": m[3]}, "akind": m[4], "icon": m[8]}, m[5], 4, m[7], int(m[6]), 20 + int(m[6]))
	# armas à distância novas (cada uma com a sua munição e um multiplicador de dano)
	for w in [["estilingue", "Estilingue", 4, "stone", 1.0, 0.5, {"madeira": 3, "fibra": 4, "couro": 1}, ""], ["arco_longo", "Arco longo", 16, "arrow", 1.5, 1.4, {"madeira": 12, "fibra": 12, "cola": 2}, "bancada"],
			["besta_dupla", "Besta dupla", 34, "bolt", 1.6, 3.0, {"madeira": 12, "lingote_metal": 6, "corda": 6}, "bancada"], ["pistola_dardos", "Pistola de dardos", 28, "dart", 1.0, 1.4, {"lingote_metal": 6, "polimero": 1, "madeira": 3}, "bancada"],
			["escopeta", "Escopeta", 44, "shell", 1.2, 3.8, {"lingote_metal": 16, "polvora": 6, "madeira": 6}, "bancada"], ["rifle_cano_longo", "Rifle de cano longo", 40, "bullet", 1.6, 4.4, {"lingote_metal": 22, "polvora": 8, "madeira": 8}, "bancada"],
			["fuzil_assalto", "Fuzil de assalto", 60, "bullet", 1.4, 4.0, {"lingote_metal": 30, "polimero": 6, "polvora": 10}, "bancada"], ["fuzil_sniper", "Fuzil de precisão", 56, "bullet", 2.2, 5.0, {"lingote_metal": 30, "polimero": 8, "cristal": 4}, "bancada"],
			["rifle_tek", "Rifle de energia", 80, "arrow", 3.0, 4.0, {"lingote_ouro": 12, "eletronicos": 10, "cristal": 10}, "bancada"]]:
		d._cat_item(w[0], w[1], "arma", 1, w[5], Color(0.4, 0.4, 0.46), {"dur": 150 + int(w[2]) * 6, "ranged": true, "ammo": w[3], "rmul": w[4], "weapon": {"dmg": 0.0, "torpor": 0.0}, "model": "tool_bow", "icon": "arco"}, w[6], 1, w[7], int(w[2]), 20 + int(w[2]))

# ------------------------------------------------------------------ armas corpo a corpo
static func _melee(d: Node) -> void:
	# id, nome, nível, dano, torpor, durabilidade, peso, modelo, ícone, custo, estação
	for w in [["adaga", "Adaga", 8, 20, 1, 90, 0.6, "tool_spear", "lanca", {"madeira": 2, "pedra": 2, "couro": 1}, ""],
			["machadinha", "Machadinha", 10, 24, 2, 100, 1.2, "tool_axe", "machado_pedra", {"madeira": 3, "pedra": 3, "fibra": 2}, ""],
			["cajado", "Cajado de nocaute", 10, 6, 24, 120, 1.5, "tool_club", "clava", {"madeira": 8, "fibra": 4}, ""],
			["soqueira", "Soqueira", 14, 14, 30, 150, 0.6, "tool_club", "clava_forte", {"couro": 3, "lingote_metal": 2}, "bancada"],
			["clava_espinhos", "Clava de espinhos", 16, 32, 12, 140, 2.8, "tool_club", "clava_forte", {"madeira": 6, "pedra": 4, "silex": 3}, ""],
			["pique", "Pique", 18, 46, 2, 160, 2.4, "tool_spear", "lanca_silex", {"madeira": 6, "lingote_metal": 3, "fibra": 2}, "bancada"],
			["machete", "Machete", 20, 42, 2, 200, 1.4, "tool_spear", "lanca_metal", {"lingote_metal": 5, "madeira": 2, "couro": 2}, "bancada"],
			["chicote", "Chicote", 20, 10, 42, 150, 1.0, "tool_club", "corda", {"corda": 6, "couro": 3}, ""],
			["espada_curta", "Espada curta", 22, 52, 2, 220, 1.8, "tool_spear", "espada_metal", {"lingote_metal": 5, "madeira": 2, "couro": 2}, "bancada"],
			["tonfa", "Tonfa", 24, 18, 36, 220, 1.2, "tool_club", "clava_forte", {"lingote_metal": 3, "couro": 2}, "bancada"],
			["cimitarra", "Cimitarra", 26, 60, 2, 240, 2.0, "tool_spear", "espada_metal", {"lingote_metal": 7, "couro": 2, "madeira": 2}, "bancada"],
			["tridente", "Tridente", 30, 64, 3, 240, 2.6, "tool_spear", "lanca_metal", {"lingote_metal": 8, "madeira": 6, "perola": 1}, "bancada"],
			["martelo_guerra", "Martelo de guerra", 30, 62, 14, 260, 3.6, "tool_club", "maca_pesada", {"lingote_metal": 10, "madeira": 6, "couro": 3}, "bancada"],
			["espada_longa", "Espada longa", 32, 72, 2, 280, 2.8, "tool_spear", "espada_metal", {"lingote_metal": 10, "couro": 3, "madeira": 3}, "bancada"],
			["alabarda", "Alabarda", 34, 76, 2, 280, 3.4, "tool_spear", "lanca_metal", {"lingote_metal": 10, "madeira": 8, "corda": 2}, "bancada"],
			["katana", "Katana", 36, 80, 2, 300, 2.2, "tool_spear", "espada_metal", {"lingote_metal": 12, "couro": 3, "cola": 1}, "bancada"],
			["machado_duplo", "Machado duplo", 36, 78, 2, 300, 3.6, "tool_axe", "machado_guerra", {"lingote_metal": 12, "madeira": 8, "couro": 2}, "bancada"],
			["foice_guerra", "Foice de guerra", 40, 84, 2, 320, 3.0, "tool_axe", "machado_guerra", {"lingote_metal": 12, "madeira": 6, "queratina": 2}, "bancada"],
			["espada_ouro", "Espada de ouro", 44, 96, 2, 360, 2.4, "tool_spear", "lanca_ouro", {"lingote_ouro": 8, "couro": 3, "madeira": 3}, "bancada"],
			["espada_obsidiana", "Espada de obsidiana", 46, 104, 2, 380, 2.2, "tool_spear", "lanca_silex", {"obsidiana": 10, "couro": 3, "madeira": 3}, "bancada"],
			["lamina_tek", "Lâmina de energia", 80, 180, 2, 700, 2.0, "tool_spear", "lanca_ouro", {"lingote_ouro": 10, "eletronicos": 8, "cristal": 8}, "bancada"]]:
		d._cat_item(w[0], w[1], "arma", 1, w[6], Color(0.7, 0.72, 0.8), {"dur": w[5], "weapon": {"dmg": float(w[3]), "torpor": float(w[4])}, "model": w[7], "icon": w[8]}, w[9], 1, w[10], int(w[2]), 14 + int(w[2]))

# ------------------------------------------------------------------ armaduras (mais conjuntos)
static func _armor_sets(d: Node) -> void:
	# id, nome, cor, qualidade (defesa), calor, ingrediente principal, nível, ingrediente extra
	var sets := [["pelo", "Pelo", Color(0.78, 0.7, 0.58), 2.8, 18, "pele", 20, "fibra"], ["deserto", "Deserto", Color(0.82, 0.7, 0.45), 2.4, -10, "tecido", 24, "couro"],
		["flak", "Flak", Color(0.35, 0.42, 0.32), 4.2, 8, "lingote_metal", 30, "tecido"], ["obsidiana", "Obsidiana", Color(0.12, 0.12, 0.16), 4.6, 6, "obsidiana", 38, "couro"],
		["riot", "Anti-motim", Color(0.2, 0.25, 0.35), 5.6, 12, "polimero", 48, "lingote_metal"], ["hazmat", "Hazmat", Color(0.9, 0.85, 0.2), 4.0, 25, "polimero", 56, "tecido"],
		["tek", "Energia", Color(0.4, 0.9, 0.95), 8.0, 20, "eletronicos", 80, "cristal"]]
	for st in sets:
		for pc in [["cap", "Capacete", "head", 0.04, 1.0, 6, "cap_couro"], ["peito", "Peitoral", "chest", 0.08, 2.0, 14, "peito_couro"], ["calca", "Calça", "legs", 0.06, 1.5, 10, "calca_couro"], ["bota", "Botas", "feet", 0.04, 1.0, 6, "bota_couro"]]:
			var q: float = st[3]
			var nres := int(pc[5]) * 2 / 3 + 2
			var cost := {st[5]: nres}
			if st[7] != st[5]:
				cost[st[7]] = 4
			d._cat_item("%s_%s" % [pc[0], st[0]], "%s de %s" % [pc[1], st[1]], "armadura", 1, 1.0 + q * 0.6, st[2], {"armor": {"slot": pc[2], "def": float(pc[3]) * q, "warm": float(pc[4]) * float(st[4]) * 0.1}, "icon": pc[6]},
				cost, 1, "bancada", int(st[6]) + int(float(pc[5]) * 0.2), 20 + int(st[6]))

# ------------------------------------------------------------------ construções: mais materiais (mesmos moldes, cor/brilho diferentes)
static func _structure_tiers(d: Node) -> void:
	var tiers := [["palha", "de palha", Color(0.78, 0.7, 0.35), false, "fibra", 2.0, 0], ["adobe", "de adobe", Color(0.72, 0.5, 0.35), false, "pasta_cimento", 0.8, 14],
		["vidro", "de estufa", Color(0.65, 0.88, 0.9), false, "cristal", 0.5, 34], ["tek", "de energia", Color(0.4, 0.9, 0.95), true, "eletronicos", 0.5, 70]]
	for tier in tiers:
		for b in ["fundacao", "parede", "porta", "teto", "cerca"]:
			var sid := "%s_%s" % [b, tier[0]]
			if d.structures.has(sid):
				continue
			var d0: Dictionary = d.structures[b]
			var dd := d0.duplicate(true)
			dd.name = "%s %s" % [d0.name, tier[1]]
			dd.base = b
			dd.tint = tier[2]
			dd.metal = tier[3]
			var cost := {tier[4]: maxi(3, int(float(d0.cost.get("madeira", 6)) * float(tier[5])))}
			dd.cost = cost
			dd.level = int(tier[6]) + int(d0.level)
			d.structures[sid] = dd
			d._it(sid, dd.name, "estrutura", 20, 2.0, tier[2], {"struct": sid, "icon": b})
			d.recipes.append({"id": sid, "in": cost, "out": {sid: 1}, "station": "", "time": 4.0, "level": int(dd.level), "xp": 10})
			d.engrams[sid] = {"kind": "struct", "lvl": int(dd.level), "cost": maxi(1, int(int(dd.level) / 4))}
	for bx in [["bau_palha", "Caixa de palha", 12, Color(0.78, 0.7, 0.35), false, {"fibra": 20}, 3], ["bau_adobe", "Caixa de adobe", 30, Color(0.72, 0.5, 0.35), false, {"pasta_cimento": 10}, 16],
			["bau_ouro", "Caixa de ouro", 90, Color(0.95, 0.8, 0.2), true, {"lingote_ouro": 14, "madeira": 4}, 46], ["bau_tek", "Cofre de energia", 150, Color(0.4, 0.9, 0.95), true, {"eletronicos": 10, "lingote_ouro": 6}, 72]]:
		if d.structures.has(bx[0]):
			continue
		var db: Dictionary = d.structures["bau"].duplicate(true)
		db.name = bx[1]
		db.base = "bau"
		db.container = bx[2]
		db.tint = bx[3]
		db.metal = bx[4]
		db.cost = bx[5]
		db.level = bx[6]
		d.structures[bx[0]] = db
		d._it(bx[0], bx[1], "estrutura", 20, 3.0, bx[3], {"struct": bx[0], "icon": "bau"})
		d.recipes.append({"id": bx[0], "in": bx[5], "out": {bx[0]: 1}, "station": "", "time": 5.0, "level": bx[6], "xp": 14})
		d.engrams[bx[0]] = {"kind": "struct", "lvl": bx[6], "cost": maxi(1, int(int(bx[6]) / 4))}
	for cm in [["cama_pele", "Cama de pele", 18, Color(0.5, 0.35, 0.25), {"pele": 12, "fibra": 20}], ["cama_tecido", "Cama de tecido", 26, Color(0.85, 0.82, 0.7), {"tecido": 12, "madeira": 8}], ["cama_ouro", "Cama de ouro", 50, Color(0.95, 0.8, 0.2), {"lingote_ouro": 8, "tecido": 10}]]:
		if d.structures.has(cm[0]):
			continue
		var dc: Dictionary = d.structures["cama"].duplicate(true)
		dc.name = cm[1]
		dc.tint = cm[3]
		dc.cost = cm[4]
		dc.level = cm[2]
		d.structures[cm[0]] = dc
		d._it(cm[0], cm[1], "estrutura", 20, 3.0, cm[3], {"struct": cm[0], "icon": "cama"})
		d.recipes.append({"id": cm[0], "in": cm[4], "out": {cm[0]: 1}, "station": "", "time": 6.0, "level": cm[2], "xp": 16})
		d.engrams[cm[0]] = {"kind": "struct", "lvl": cm[2], "cost": maxi(1, int(int(cm[2]) / 4))}

# ------------------------------------------------------------------ comidas, chás e vegetais
static func _foods(d: Node) -> void:
	# encontrados na natureza (sem receita)
	for f in [["mejoberry", "Mejobaga", 8, 8, 0, 0, Color(0.85, 0.2, 0.4), "fruta"], ["amarberry", "Amarbaga", 6, 10, 0, 0, Color(0.95, 0.75, 0.2), "fruta"], ["azulberry", "Azulbaga", 4, 16, 0, 0, Color(0.25, 0.4, 0.9), "fruta"],
			["tintoberry", "Tintobaga", 10, 2, 0, 0, Color(0.6, 0.15, 0.5), "fruta"], ["citronal", "Citronal", 6, 6, 0, 12, Color(0.9, 0.9, 0.3), "fruta"], ["cenoura", "Cenoura-rocha", 14, 2, 0, 0, Color(0.95, 0.5, 0.15), "fruta"],
			["batata_doce", "Batata-sabor", 16, 0, 0, 0, Color(0.7, 0.4, 0.25), "fruta"], ["cogumelo", "Cogumelo", 9, 2, 0, 0, Color(0.8, 0.75, 0.65), "fruta"]]:
		d._cat_item(f[0], f[1], "comida", 40, 0.2, f[6], _fx(float(f[2]), float(f[3]), float(f[4]), float(f[5]), 0.0, f[7]), {}, 1, "", 1, 0)
	# pratos e bebidas: id, nome, categoria, comida, água, cura, estamina, ingredientes, nível, estação, ícone
	for c in [["pao_selvagem", "Pão selvagem", "comida", 40, 0, 0, 0, {"cenoura": 2, "batata_doce": 2}, 4, "fogueira", "fruta_assada"],
			["geleia_baga", "Geleia de bagas", "comida", 24, 12, 0, 0, {"mejoberry": 3, "amarberry": 2}, 5, "fogueira", "sopa_fruta"],
			["torta_fruta", "Torta de frutas", "comida", 56, 8, 0, 0, {"fruta": 3, "tintoberry": 3, "fibra": 2}, 8, "fogueira", "fruta_assada"],
			["espetinho_carne", "Espetinho de carne", "comida", 52, -2, 0, 0, {"carne_crua": 2, "madeira": 1, "sal": 1}, 9, "fogueira", "carne_assada"],
			["sopa_cogumelo", "Sopa de cogumelo", "comida", 44, 20, 0, 0, {"cogumelo": 4, "fibra": 2}, 10, "fogueira", "sopa_fruta"],
			["mingau", "Mingau de batata", "comida", 50, 10, 0, 0, {"batata_doce": 4, "cenoura": 1}, 7, "fogueira", "sopa_fruta"],
			["bolo_vegetal", "Bolo vegetal", "comida", 70, 0, 10, 0, {"cenoura": 3, "batata_doce": 3, "mejoberry": 3, "sal": 1}, 14, "fogueira", "fruta_assada"],
			["caldo_ossos", "Caldo de ossos", "consumível", 40, 10, 30, 0, {"carne_crua": 2, "sal": 1, "cogumelo": 2}, 12, "fogueira", "sopa_cura"],
			["tartare_batalha", "Tártaro de batalha", "consumível", 60, 0, 20, 40, {"carne_crua": 3, "tintoberry": 2, "sal": 1}, 20, "fogueira", "ensopado_carne"],
			["chowder_vida", "Sopa de vida", "consumível", 50, 10, 120, 0, {"carne_assada": 2, "mejoberry": 4, "cogumelo": 3}, 34, "fogueira", "sopa_cura"],
			["suco_citronal", "Suco de citronal", "consumível", 0, 28, 0, 40, {"citronal": 4}, 6, "", "suco_fruta"],
			["limonada_azul", "Bebida azul", "consumível", 0, 45, 0, 10, {"azulberry": 5}, 5, "", "suco_fruta"],
			["cha_cura", "Chá medicinal", "consumível", 0, 20, 70, 0, {"mejoberry": 3, "amarberry": 2, "seiva": 1}, 16, "fogueira", "suco_fruta"],
			["cha_energia", "Chá de energia", "consumível", 0, 20, 0, 140, {"citronal": 3, "amarberry": 3, "seiva": 1}, 18, "fogueira", "suco_energia"],
			["cha_foco", "Chá de foco", "consumível", 0, 20, 10, 60, {"azulberry": 3, "cogumelo": 2}, 20, "fogueira", "suco_fruta"],
			["chili_foco", "Chili de foco", "consumível", 30, 0, 0, 80, {"tintoberry": 3, "carne_assada": 1, "enxofre": 1}, 28, "fogueira", "ensopado_quente"],
			["bebida_vigor", "Bebida de vigor", "consumível", 10, 40, 40, 100, {"citronal": 3, "mejoberry": 3, "sal": 1}, 24, "bancada", "suco_energia"],
			["elixir_total", "Elixir completo", "consumível", 40, 60, 100, 100, {"chowder_vida": 1, "cha_energia": 1, "ouro_bruto": 1}, 50, "bancada", "pocao_cura_maior"],
			["carne_defumada", "Carne defumada", "comida", 58, -6, 0, 0, {"carne_seca": 2, "carvao": 1}, 18, "fogueira", "carne_seca"],
			["ensopado_dino", "Ensopado de caçador", "comida", 84, 12, 8, 0, {"carne_assada": 3, "batata_doce": 2, "sal": 1, "cenoura": 2}, 26, "fogueira", "ensopado_carne"]]:
		d._cat_item(c[0], c[1], c[2], 20, 0.4, Color(0.7, 0.45, 0.25), _fx(float(c[3]), float(c[4]), float(c[5]), float(c[6]), 0.0, c[10]), c[7], 1, c[9], int(c[8]), 8 + int(c[8]))

# ------------------------------------------------------------------ ferramentas melhores
static func _tools(d: Node) -> void:
	for t in [["machado_obsidiana", "Machado de obsidiana", "axe", 7, 260, 30, "machado_silex", "tool_axe", {"madeira": 6, "obsidiana": 6, "fibra": 4}],
			["picareta_obsidiana", "Picareta de obsidiana", "pick", 7, 260, 30, "picareta_silex", "tool_pick", {"madeira": 6, "obsidiana": 6, "fibra": 4}],
			["machado_tek", "Machado de energia", "axe", 14, 900, 80, "machado_ouro", "tool_axe", {"lingote_ouro": 6, "eletronicos": 6, "cristal": 4}],
			["picareta_tek", "Picareta de energia", "pick", 14, 900, 80, "picareta_ouro", "tool_pick", {"lingote_ouro": 6, "eletronicos": 6, "cristal": 4}],
			["machado_quitina", "Machado de quitina", "axe", 6, 220, 22, "machado_silex", "tool_axe", {"madeira": 6, "quitina": 6, "cola": 1}],
			["picareta_queratina", "Picareta de queratina", "pick", 6, 220, 22, "picareta_silex", "tool_pick", {"madeira": 6, "queratina": 6, "cola": 1}]]:
		d._cat_item(t[0], t[1], "ferramenta", 1, 2.4, Color(0.7, 0.72, 0.8), {"tool": t[2], "power": t[3], "dur": t[4], "weapon": {"dmg": 10.0 + t[3] * 2.0, "torpor": 2.0}, "model": t[7], "icon": t[6]}, t[8], 1, "bancada", int(t[5]), 20 + int(t[5]))

# ------------------------------------------------------------------ outros recursos que se fabricam
static func _misc_recipes(d: Node) -> void:
	for r in [["pasta_pele", "Pele curtida", "recurso", {"pele": 3, "sal": 1}, 1, "fogueira", 12], ["fio_ouro", "Fio de ouro", "recurso", {"lingote_ouro": 1}, 4, "bancada", 44], ["vidro_estufa", "Vidro", "recurso", {"cristal": 2, "carvao": 1}, 1, "fogueira", 30],
			["cimento_forte", "Cimento reforçado", "recurso", {"pasta_cimento": 2, "polimero": 1}, 1, "bancada", 40], ["isca_dino", "Isca de bicho", "consumível", {"carne_crua": 2, "narcobaga": 1}, 1, "fogueira", 14]]:
		d._cat_item(r[0], r[1], r[2], 100, 0.3, Color(0.8, 0.75, 0.6), {"icon": "couro" if r[0] == "pasta_pele" else "pedra"}, r[3], r[4], r[5], int(r[6]), 10 + int(r[6]))

# ------------------------------------------------------------------ v6.2: mais materiais de construção, armários e estantes
static func _more_structures(d: Node) -> void:
	var tiers := [["madeira_forte", "de madeira reforçada", Color(0.42, 0.28, 0.16), false, "madeira", 2.2, 8], ["obsidiana", "de obsidiana", Color(0.1, 0.1, 0.14), false, "obsidiana", 1.2, 36],
		["cristal", "de cristal", Color(0.5, 0.85, 0.95), false, "cristal", 0.7, 52]]
	for tier in tiers:
		for b in ["fundacao", "parede", "porta", "teto", "cerca"]:
			var sid := "%s_%s" % [b, tier[0]]
			if d.structures.has(sid):
				continue
			var d0: Dictionary = d.structures[b]
			var dd := d0.duplicate(true)
			dd.name = "%s %s" % [d0.name, tier[1]]
			dd.base = b
			dd.tint = tier[2]
			dd.metal = tier[3]
			var cost := {tier[4]: maxi(4, int(float(d0.cost.get("madeira", 6)) * float(tier[5])))}
			if tier[4] == "madeira":
				cost["fibra"] = 6
			dd.cost = cost
			dd.level = int(tier[6]) + int(d0.level)
			d.structures[sid] = dd
			d._it(sid, dd.name, "estrutura", 20, 2.0, tier[2], {"struct": sid, "icon": b})
			d.recipes.append({"id": sid, "in": cost, "out": {sid: 1}, "station": "", "time": 4.0, "level": int(dd.level), "xp": 10})
			d.engrams[sid] = {"kind": "struct", "lvl": int(dd.level), "cost": maxi(1, int(int(dd.level) / 4))}
	# armários e estantes (caixas com capacidades diferentes)
	for bx in [["estante", "Estante", 20, Color(0.5, 0.36, 0.2), false, {"madeira": 14, "fibra": 4}, 6], ["armario", "Armário", 45, Color(0.45, 0.32, 0.18), false, {"madeira": 24, "couro": 4}, 14],
			["despensa", "Despensa", 70, Color(0.55, 0.42, 0.25), false, {"madeira": 24, "sal": 4, "fibra": 8}, 20], ["arca_pele", "Arca de pele", 35, Color(0.5, 0.35, 0.25), false, {"pele": 10, "madeira": 8}, 18],
			["cofre_obsidiana", "Cofre de obsidiana", 100, Color(0.1, 0.1, 0.14), true, {"obsidiana": 18, "lingote_metal": 6}, 40], ["cofre_cristal", "Cofre de cristal", 130, Color(0.5, 0.85, 0.95), true, {"cristal": 14, "lingote_metal": 10}, 56],
			["baú_grande", "Baú grande de metal", 120, Color(0.65, 0.68, 0.74), true, {"lingote_metal": 24, "madeira": 8}, 34], ["caixa_municao", "Caixa de munição", 30, Color(0.35, 0.4, 0.3), true, {"lingote_metal": 6, "madeira": 4}, 24]]:
		var key: String = str(bx[0]).replace("ú", "u")
		if d.structures.has(key):
			continue
		var db: Dictionary = d.structures["bau"].duplicate(true)
		db.name = bx[1]
		db.base = "bau"
		db.container = bx[2]
		db.tint = bx[3]
		db.metal = bx[4]
		db.cost = bx[5]
		db.level = bx[6]
		d.structures[key] = db
		d._it(key, bx[1], "estrutura", 20, 3.0, bx[3], {"struct": key, "icon": "bau"})
		d.recipes.append({"id": key, "in": bx[5], "out": {key: 1}, "station": "", "time": 5.0, "level": bx[6], "xp": 14})
		d.engrams[key] = {"kind": "struct", "lvl": bx[6], "cost": maxi(1, int(int(bx[6]) / 4))}

# ------------------------------------------------------------------ v6.2: poções, drogas e bebidas (cura, estamina, nocaute)
static func _more_consumables(d: Node) -> void:
	# id, nome, comida, água, cura, estamina, torpor, ingredientes, nível, estação, ícone
	for c in [["cura_leve", "Cura leve", 0, 0, 30, 0, 0, {"fibra": 4, "mejoberry": 1}, 3, "", "bandagem"],
			["cura_total", "Cura total", 0, 0, 250, 0, 0, {"pocao_cura_maior": 2, "cristal": 1}, 60, "bancada", "pocao_cura_maior"],
			["adrenalina", "Adrenalina", 0, 0, 0, 250, 0, {"estimulante": 2, "citronal": 2}, 36, "bancada", "estimulante"],
			["pilula_energia", "Pílula de energia", 0, 0, 0, 80, 0, {"citronal": 2, "sal": 1}, 12, "bancada", "estimulante"],
			["suco_gelado", "Suco gelado", 8, 50, 0, 20, 0, {"azulberry": 3, "sal": 1}, 10, "", "suco_fruta"],
			["agua_mineral", "Água mineral", 0, 75, 0, 0, 0, {"cantil_agua": 1, "sal": 2}, 14, "", "cantil_agua"],
			["cantil_grande", "Cantil grande", 0, 90, 0, 0, 0, {"couro": 4, "corda": 2, "cola": 1}, 12, "bancada", "cantil_agua"],
			["sedativo", "Sedativo", 0, 0, 0, 0, 120, {"narcotico": 3, "seiva": 1}, 22, "bancada", "narcotico"],
			["sedativo_forte", "Sedativo concentrado", 0, 0, 0, 0, 200, {"sedativo": 2, "obsidiana": 1}, 44, "bancada", "narcotico_forte"],
			["cogumelo_dormir", "Cogumelo soporífero", 6, 0, 0, 0, 70, {"cogumelo": 3, "narcobaga": 1}, 16, "fogueira", "narcobaga"],
			["pomada_curativa", "Pomada curativa", 0, 0, 60, 0, 0, {"seiva": 2, "fibra": 4, "sal": 1}, 8, "fogueira", "bandagem"],
			["kit_medico", "Kit médico", 0, 0, 200, 20, 0, {"bandagem_grande": 2, "antiveneno": 1, "tecido": 2}, 32, "bancada", "bandagem_grande"],
			["super_racao", "Super ração", 150, 30, 0, 0, 0, {"racao_especial": 1, "ouro_bruto": 1, "cogumelo": 4}, 62, "bancada", "racao_especial"],
			["energetico", "Energético", 0, 30, 0, 180, 0, {"citronal": 4, "tintoberry": 3, "seiva": 2}, 30, "bancada", "suco_energia"]]:
		d._cat_item(c[0], c[1], "consumível", 20, 0.3, Color(0.8, 0.5, 0.5), _fx(float(c[2]), float(c[3]), float(c[4]), float(c[5]), float(c[6]), c[10]), c[7], 1, c[9], int(c[8]), 10 + int(c[8]))
	# efeito de nocaute: usa "torpor" como no resto do jogo; itens sem comida/cura/água só funcionam como consumível de nocaute para bichos

# ------------------------------------------------------------------ v6.2: roupas e chapéus (pouca defesa, mas dão calor ou frescor)
static func _cosmetics(d: Node) -> void:
	# id, nome, slot, defesa, calor, ingredientes, nível, ícone
	for c in [["chapeu_palha", "Chapéu de palha", "head", 0.01, -4.0, {"fibra": 10}, 2, "cap_fibra"], ["bandana", "Bandana", "head", 0.01, 1.0, {"tecido": 2}, 6, "cap_tecido"],
			["boina", "Boina", "head", 0.01, 2.0, {"tecido": 3}, 8, "cap_tecido"], ["chapeu_cowboy", "Chapéu de vaqueiro", "head", 0.02, 0.0, {"couro": 6, "tecido": 2}, 12, "cap_couro"],
			["gorro_pele", "Gorro de pele", "head", 0.02, 9.0, {"pele": 5, "fibra": 3}, 16, "cap_pele"], ["oculos_sol", "Óculos de sol", "head", 0.0, -2.0, {"cristal": 1, "lingote_metal": 1}, 20, "cap_metal"],
			["camisa_xadrez", "Camisa xadrez", "chest", 0.03, 2.0, {"tecido": 8}, 8, "peito_tecido"], ["jaqueta_couro", "Jaqueta de couro", "chest", 0.05, 4.0, {"couro": 10, "tecido": 3}, 14, "peito_couro"],
			["casaco_pele", "Casaco de pele", "chest", 0.05, 16.0, {"pele": 12, "fibra": 6}, 20, "peito_pele"], ["colete_tatico", "Colete tático", "chest", 0.1, 3.0, {"tecido": 8, "lingote_metal": 4}, 26, "peito_flak"],
			["bermuda", "Bermuda", "legs", 0.01, -6.0, {"tecido": 4}, 4, "calca_tecido"], ["calca_jeans", "Calça jeans", "legs", 0.03, 2.0, {"tecido": 8, "fibra": 4}, 10, "calca_tecido"],
			["calca_pele", "Calça de pele grossa", "legs", 0.05, 12.0, {"pele": 9, "fibra": 4}, 18, "calca_pele"], ["sandalia", "Sandálias", "feet", 0.0, -3.0, {"couro": 2, "fibra": 3}, 3, "bota_fibra"],
			["tenis", "Tênis", "feet", 0.02, 0.0, {"tecido": 4, "couro": 2}, 9, "bota_tecido"], ["botas_neve", "Botas de neve", "feet", 0.03, 10.0, {"pele": 5, "couro": 3}, 18, "bota_pele"]]:
		d._cat_item(c[0], c[1], "armadura", 1, 1.2, Color(0.6, 0.55, 0.5), {"armor": {"slot": c[2], "def": float(c[3]), "warm": float(c[4])}, "icon": c[7]}, c[5], 1, "", int(c[6]), 8 + int(c[6]))

# ------------------------------------------------------------------ v6.3: armas em outros materiais (ouro, obsidiana, quitina, queratina)
static func _weapon_variants(d: Node) -> void:
	var mats := [["ouro", "de ouro", 1.5, "lingote_ouro", 5, Color(0.95, 0.8, 0.2), 22], ["obsidiana", "de obsidiana", 1.6, "obsidiana", 7, Color(0.1, 0.1, 0.14), 16],
		["quitina", "de quitina", 1.3, "quitina", 6, Color(0.5, 0.6, 0.35), 10], ["queratina", "de queratina", 1.3, "queratina", 6, Color(0.75, 0.7, 0.55), 10]]
	for base in ["adaga", "machete", "espada_curta", "pique", "machadinha", "martelo_guerra"]:
		if not d.items.has(base):
			continue
		var b: Dictionary = d.items[base]
		var lv: int = int(d.engrams[base].lvl)
		for m in mats:
			var w: Dictionary = (b.weapon as Dictionary).duplicate()
			w.dmg = float(w.dmg) * float(m[2])
			d._cat_item("%s_%s" % [base, m[0]], "%s %s" % [str(b.name), m[1]], "arma", 1, float(b.w), m[5], {"dur": int(float(b.dur) * 1.3), "weapon": w, "model": b.model, "icon": b.icon},
				{m[3]: int(m[4]), "madeira": 3, "couro": 2}, 1, "bancada", lv + int(m[6]), 20 + lv + int(m[6]))

# ------------------------------------------------------------------ v6.3: mais pratos
static func _more_dishes(d: Node) -> void:
	for c in [["espeto_cogumelo", "Espeto de cogumelo", 36, 2, 0, 0, {"cogumelo": 3, "madeira": 1}, 6, "fogueira", "fruta_assada"],
			["cenoura_assada", "Cenoura assada", 30, 4, 0, 0, {"cenoura": 2}, 3, "fogueira", "fruta_assada"], ["batata_assada", "Batata assada", 38, 0, 0, 0, {"batata_doce": 2}, 3, "fogueira", "fruta_assada"],
			["salada_baga", "Salada de bagas", 20, 24, 0, 10, {"mejoberry": 2, "azulberry": 2, "amarberry": 2}, 7, "", "sopa_fruta"], ["suco_misto", "Suco misto", 10, 40, 0, 20, {"mejoberry": 2, "citronal": 2, "azulberry": 2}, 9, "", "suco_fruta"],
			["agua_com_limao", "Água com citronal", 0, 55, 0, 25, {"cantil_agua": 1, "citronal": 2}, 8, "", "cantil_agua"], ["carne_salgada", "Carne salgada", 46, -4, 0, 0, {"carne_assada": 2, "sal": 2}, 10, "fogueira", "carne_seca"],
			["ensopado_forte", "Ensopado forte", 76, 8, 12, 0, {"carne_assada": 4, "cenoura": 2, "sal": 1}, 22, "fogueira", "ensopado_carne"], ["churrasco_mix", "Churrasco misto", 72, -8, 0, 20, {"churrasco": 2, "pimenta": 0}, 28, "fogueira", "churrasco"],
			["bolo_baga", "Bolo de bagas", 62, 6, 15, 0, {"mejoberry": 4, "tintoberry": 3, "batata_doce": 2}, 16, "fogueira", "fruta_assada"], ["sopa_pele_dura", "Caldo reforçado", 54, 24, 40, 0, {"caldo_ossos": 1, "cenoura": 2, "cogumelo": 2}, 24, "fogueira", "sopa_cura"],
			["cha_calmante", "Chá calmante", 0, 28, 25, 0, {"azulberry": 2, "cogumelo": 1}, 9, "fogueira", "suco_fruta"]]:
		var cost: Dictionary = c[6].duplicate()
		cost.erase("pimenta")
		d._cat_item(c[0], c[1], "comida" if int(c[2]) > 0 else "consumível", 20, 0.4, Color(0.75, 0.5, 0.28), _fx(float(c[2]), float(c[3]), float(c[4]), float(c[5]), 0.0, c[9]), cost, 1, c[8], int(c[7]), 8 + int(c[7]))

# ------------------------------------------------------------------ v7: peças de construção do ARK (funcionais) e níveis como no ARK
## Nível base de cada material (ARK: palha 1, madeira ~9-12, pedra ~26-30, adobe ~34, metal ~44, energia ~70); a peça soma um pequeno extra.
const TIER_BASE := {"palha": 1, "madeira": 9, "pedra": 26, "adobe": 34, "metal": 44, "tek": 70}
const TIERS := {
	"palha": ["de palha", Color(0.78, 0.7, 0.35), false, "fibra", 2.0, {}],
	"madeira": ["de madeira", Color(0.6, 0.42, 0.25), false, "madeira", 1.0, {"fibra": 2}],
	"pedra": ["de pedra", Color(0.55, 0.55, 0.58), false, "pedra", 1.1, {"madeira": 2}],
	"adobe": ["de adobe", Color(0.72, 0.5, 0.35), false, "pasta_cimento", 0.6, {"pedra": 2}],
	"metal": ["de metal", Color(0.65, 0.68, 0.74), true, "lingote_metal", 0.45, {}],
	"tek": ["de energia", Color(0.4, 0.9, 0.95), true, "eletronicos", 0.3, {"lingote_ouro": 1}],
}
# peça: [nome, custo base (em madeira), tipo, tamanho, extra de nível, materiais permitidos]
const PIECES := {
	"vao": ["Vão de porta", 6, "wall", Vector3(2.5, 2.6, 0.2), 0, ["palha", "madeira", "pedra", "adobe", "metal", "tek"]],
	"janela": ["Janela", 8, "wall", Vector3(2.5, 2.6, 0.2), 2, ["palha", "madeira", "pedra", "adobe", "metal", "tek"]],
	"portal": ["Portal de dino", 18, "wall", Vector3(2.5, 2.6, 0.2), 6, ["madeira", "pedra", "metal", "tek"]],
	"portao": ["Portão de dino", 20, "door", Vector3(2.5, 2.6, 0.2), 7, ["madeira", "pedra", "metal", "tek"]],
	"pilar": ["Pilar", 6, "free", Vector3(0.4, 2.6, 0.4), 3, ["palha", "madeira", "pedra", "adobe", "metal", "tek"]],
	"rampa": ["Rampa", 14, "free", Vector3(1.6, 0.3, 4.2), 3, ["palha", "madeira", "pedra", "adobe", "metal", "tek"]],
	"escada": ["Escada", 18, "free", Vector3(1.4, 2.9, 4.1), 4, ["madeira", "pedra", "adobe", "metal", "tek"]],
	"corrimao": ["Corrimão", 4, "free", Vector3(2.2, 1.0, 0.1), 2, ["palha", "madeira", "pedra", "adobe", "metal", "tek"]],
}

static func _reg(d: Node, sid: String, def: Dictionary, lvl: int, xp: int = 12, time: float = 5.0) -> void:
	def.level = lvl
	d.structures[sid] = def
	d._it(sid, str(def.name), "estrutura", 20, 2.5, def.get("tint", Color(0.6, 0.5, 0.4)), {"struct": sid, "icon": str(def.get("icon", "parede"))})
	d.recipes.append({"id": sid, "in": def.cost, "out": {sid: 1}, "station": "", "time": time, "level": lvl, "xp": xp})
	d.engrams[sid] = {"kind": "struct", "lvl": lvl, "cost": maxi(1, lvl / 4)}

static func _ark_pieces(d: Node) -> void:
	# 1) níveis dos materiais que já existiam passam a seguir o ARK
	var off := {"fundacao": 0, "parede": 0, "porta": 1, "teto": 1, "cerca": 1}
	for t in TIER_BASE:
		if t == "madeira":
			continue
		for b in off:
			var sid := "%s_%s" % [b, t]
			if d.structures.has(sid):
				var lv: int = int(TIER_BASE[t]) + int(off[b])
				d.structures[sid].level = lv
				var r: Dictionary = d.recipe(sid)
				if not r.is_empty():
					r.level = lv
				if d.engrams.has(sid):
					d.engrams[sid].lvl = lv
					d.engrams[sid].cost = maxi(1, lv / 4)
	# 2) peças novas em cada material permitido
	for pid in PIECES:
		var pc: Array = PIECES[pid]
		for t in pc[5]:
			var tr: Array = TIERS[t]
			var sid := "%s_%s" % [pid, t]
			if d.structures.has(sid):
				continue
			var cost: Dictionary = {}
			cost[tr[3]] = maxi(3, int(float(pc[1]) * float(tr[4])))
			for k in tr[5]:
				cost[k] = int(tr[5][k]) * (2 if pid in ["portal", "portao", "escada"] else 1)
			var def := {"name": "%s %s" % [pc[0], tr[0]], "cost": cost, "kind": pc[2], "station": "", "model": "s_wall", "proc": pid, "size": pc[3], "base": pid, "tint": tr[1], "metal": tr[2], "icon": "porta" if pc[2] == "door" else ("parede" if pc[2] == "wall" else "fundacao")}
			_reg(d, sid, def, int(TIER_BASE[t]) + int(pc[4]))
	# 3) peças especiais: espinhos, lampião, tanque, canteiros, forja, torreta
	var sp := [
		["espinhos_madeira", "Parede de espinhos (madeira)", {"madeira": 14, "fibra": 6}, "free", "espinhos", Vector3(2.2, 0.9, 0.3), "espinhos", 24, Color(0.5, 0.38, 0.22), false, 0],
		["espinhos_metal", "Parede de espinhos (metal)", {"lingote_metal": 12, "madeira": 4}, "free", "espinhos", Vector3(2.2, 0.9, 0.3), "espinhos", 40, Color(0.65, 0.68, 0.74), true, 0],
		["lampiao", "Lampião", {"madeira": 6, "lingote_metal": 2, "fibra": 4}, "free", "lampiao", Vector3(0.3, 2.4, 0.3), "lampiao", 14, Color(0.4, 0.3, 0.2), false, 0],
		["tanque_madeira", "Tanque de água (madeira)", {"madeira": 30, "fibra": 10}, "free", "tanque", Vector3(1.2, 1.0, 1.2), "tanque", 20, Color(0.55, 0.4, 0.24), false, 0],
		["tanque_metal", "Tanque de água (metal)", {"lingote_metal": 14, "madeira": 6}, "free", "tanque", Vector3(1.2, 1.0, 1.2), "tanque", 38, Color(0.65, 0.68, 0.74), true, 0],
		["canteiro_p", "Canteiro pequeno", {"madeira": 6, "fibra": 8}, "free", "canteiro", Vector3(1.6, 0.3, 1.6), "canteiro", 4, Color(0.5, 0.36, 0.2), false, 0],
		["canteiro_m", "Canteiro médio", {"madeira": 14, "fibra": 12, "pedra": 6}, "free", "canteiro", Vector3(1.6, 0.3, 1.6), "canteiro", 18, Color(0.5, 0.36, 0.2), false, 0],
		["canteiro_g", "Canteiro grande", {"lingote_metal": 8, "madeira": 16, "fibra": 16}, "free", "canteiro", Vector3(1.6, 0.3, 1.6), "canteiro", 34, Color(0.6, 0.62, 0.66), true, 0],
		["forja", "Forja de refino", {"pedra": 40, "madeira": 10, "fibra": 10}, "free", "forja", Vector3(1.1, 1.0, 1.1), "forja", 12, Color(0.45, 0.45, 0.48), false, 0],
		["torreta", "Torreta automática", {"lingote_metal": 14, "madeira": 8, "fibra": 10}, "free", "torreta", Vector3(0.7, 1.0, 0.7), "torreta", 29, Color(0.5, 0.52, 0.56), true, 6],
	]
	for e in sp:
		if d.structures.has(e[0]):
			continue
		var def := {"name": e[1], "cost": e[2], "kind": e[3], "station": "forja" if e[0] == "forja" else "", "model": "s_wall", "proc": e[4], "size": e[5], "base": e[6], "tint": e[8], "metal": e[9], "icon": "bau" if e[0] == "torreta" else "bancada"}
		if int(e[10]) > 0:
			def.container = int(e[10])
		_reg(d, e[0], def, int(e[7]), 18)
	# 4) lingotes passam a ser fundidos na forja
	for rid in ["lingote_metal", "lingote_ouro"]:
		var r2: Dictionary = d.recipe(rid)
		if not r2.is_empty():
			r2.station = "forja"

# ------------------------------------------------------------------ v7: boleadeiras (prendem o bicho, principalmente voadores, para dar tempo de nocautear)
static func _bolas(d: Node) -> void:
	for e in [["boleadeira", "Boleadeira", 8.0, 10, {"fibra": 16, "pedra": 2}, 8], ["boleadeira_forte", "Boleadeira reforçada", 14.0, 28, {"corda": 4, "lingote_metal": 1, "pedra": 2}, 24]]:
		d._cat_item(e[0], e[1], "arma", 10, 0.6, Color(0.75, 0.62, 0.38), {"throw": e[2], "icon": "corda"}, e[4], 1, "", int(e[3]), 14 + int(e[3]))
