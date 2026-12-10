class_name DataArk
extends RefCounted
## v6.3 (G): itens extras no estilo ARK (decoração, estações, pesca, sementes, mais comidas). Arquivo separado para não bater com data_ext.gd.

static func apply(d: Node) -> void:
	_decor(d)
	_stations(d)
	_fishing_and_tools(d)
	_seeds_and_foods(d)
	_eggs(d)

static func _add_struct(d: Node, id: String, nm: String, base: String, cost: Dictionary, lvl: int, tint: Color, metal: bool, extra: Dictionary = {}) -> void:
	if d.structures.has(id) or not d.structures.has(base):
		return
	var s: Dictionary = d.structures[base].duplicate(true)
	s.name = nm
	s.base = base
	s.tint = tint
	s.metal = metal
	s.cost = cost
	s.level = lvl
	s.merge(extra, true)
	d.structures[id] = s
	d._it(id, nm, "estrutura", 20, 2.5, tint, {"struct": id, "icon": base})
	d.recipes.append({"id": id, "in": cost, "out": {id: 1}, "station": "", "time": 4.0 + lvl * 0.1, "level": lvl, "xp": 8 + lvl})
	d.engrams[id] = {"kind": "struct", "lvl": lvl, "cost": maxi(1, int(lvl / 4.0))}

static func _decor(d: Node) -> void:
	var wood := Color(0.5, 0.36, 0.2)
	var dark := Color(0.38, 0.26, 0.15)
	var stone := Color(0.55, 0.55, 0.58)
	var steel := Color(0.65, 0.68, 0.74)
	for r in [
		["mesa", "Mesa", {"madeira": 10, "fibra": 4}, 5, wood, false], ["banco", "Banco", {"madeira": 6, "fibra": 2}, 4, wood, false],
		["cadeira", "Cadeira", {"madeira": 6, "fibra": 4}, 6, dark, false], ["tapete_pele", "Tapete de pele", {"pele": 6, "fibra": 4}, 12, Color(0.55, 0.4, 0.3), false],
		["pilar_madeira", "Pilar de madeira", {"madeira": 12}, 8, wood, false], ["viga_madeira", "Viga de madeira", {"madeira": 10, "fibra": 2}, 8, wood, false],
		["escada_madeira", "Escada de madeira", {"madeira": 14, "fibra": 4}, 7, wood, false], ["rampa_madeira", "Rampa de madeira", {"madeira": 14, "fibra": 4}, 9, wood, false],
		["portao_madeira", "Portão de madeira", {"madeira": 20, "fibra": 8}, 10, dark, false], ["portao_metal", "Portão de metal", {"lingote_metal": 14, "madeira": 6}, 30, steel, true],
		["grade_metal", "Grade de metal", {"lingote_metal": 8}, 26, steel, true], ["placa_madeira", "Placa de madeira", {"madeira": 4, "fibra": 2}, 3, wood, false],
		["estandarte", "Estandarte", {"tecido": 4, "madeira": 4}, 11, Color(0.75, 0.2, 0.2), false], ["totem", "Totem de madeira", {"madeira": 24, "fibra": 6}, 16, dark, false],
		["vaso", "Vaso de barro", {"pedra": 8, "fibra": 4}, 6, Color(0.7, 0.4, 0.25), false], ["mesa_pedra", "Mesa de pedra", {"pedra": 24, "madeira": 4}, 14, stone, false],
		["tocha_parede", "Tocha de parede", {"madeira": 4, "fibra": 4, "seiva": 1}, 9, Color(0.9, 0.55, 0.2), false], ["poste_luz", "Poste de luz", {"lingote_metal": 6, "cristal": 1}, 32, steel, true],
		["muro_pedra", "Muro de pedra", {"pedra": 30}, 18, stone, false], ["estatua_pedra", "Estátua de pedra", {"pedra": 40, "silex": 6}, 22, Color(0.6, 0.6, 0.62), false]]:
		_add_struct(d, r[0], r[1], "cerca", r[2], r[3], r[4], r[5])
	_add_struct(d, "barril", "Barril", "bau", {"madeira": 12, "fibra": 4, "cola": 1}, 12, dark, false, {"container": 18})
	_add_struct(d, "caixote_peixe", "Caixote de peixe", "bau", {"madeira": 10, "sal": 2}, 15, Color(0.5, 0.4, 0.3), false, {"container": 24})

static func _stations(d: Node) -> void:
	_add_struct(d, "fogueira_pedra", "Fogueira de pedra", "fogueira", {"pedra": 20, "madeira": 6, "silex": 2}, 9, Color(0.5, 0.5, 0.52), false)
	_add_struct(d, "churrasqueira", "Churrasqueira", "fogueira", {"pedra": 24, "lingote_metal": 4, "madeira": 4}, 20, Color(0.4, 0.4, 0.42), false)
	_add_struct(d, "forja", "Forja", "bancada", {"pedra": 40, "lingote_metal": 8, "silex": 6}, 22, Color(0.3, 0.3, 0.34), false)
	_add_struct(d, "bancada_pedra", "Bancada de pedra", "bancada", {"pedra": 30, "madeira": 10, "cola": 2}, 16, Color(0.55, 0.55, 0.58), false)

static func _fishing_and_tools(d: Node) -> void:
	d._cat_item("vara_pesca", "Vara de pesca", "ferramenta", 1, 1.2, Color(0.55, 0.4, 0.25), {"dur": 150, "model": "tool_spear", "icon": "lanca"}, {"madeira": 6, "corda": 2, "fibra": 4}, 1, "", 5, 12)
	d._cat_item("isca_pesca", "Isca de pesca", "recurso", 50, 0.1, Color(0.8, 0.4, 0.4), {"icon": "carne_crua"}, {"carne_crua": 1, "fibra": 1}, 4, "", 5, 6)
	d._cat_item("peixe_cru", "Peixe cru", "comida", 20, 0.4, Color(0.6, 0.7, 0.8), {"food": 14.0, "icon": "carne_crua"}, {}, 1, "", 1, 0)
	d._cat_item("peixe_assado", "Peixe assado", "comida", 20, 0.4, Color(0.75, 0.55, 0.35), {"food": 38.0, "icon": "carne_assada"}, {"peixe_cru": 1}, 1, "fogueira", 6, 8)
	d._cat_item("sopa_peixe", "Sopa de peixe", "comida", 15, 0.5, Color(0.7, 0.55, 0.35), {"food": 52.0, "water": 22.0, "icon": "ensopado_carne"}, {"peixe_cru": 2, "fruta": 2, "sal": 1}, 1, "fogueira", 13, 16)
	d._cat_item("bussola", "Bússola", "ferramenta", 1, 0.3, Color(0.8, 0.7, 0.3), {"map": true, "icon": "mapa"}, {"lingote_metal": 2, "cristal": 1, "polimero": 1}, 1, "bancada", 24, 26)
	d._cat_item("saco_dormir", "Saco de dormir", "ferramenta", 1, 3.0, Color(0.35, 0.5, 0.4), {"icon": "cama"}, {"tecido": 10, "pele": 4, "fibra": 10}, 1, "", 13, 16)
	d._cat_item("algemas", "Algemas", "ferramenta", 1, 1.0, Color(0.6, 0.6, 0.65), {"icon": "corda"}, {"lingote_metal": 3, "corda": 2}, 1, "bancada", 20, 20)
	d._cat_item("kit_reparo", "Kit de reparo", "ferramenta", 5, 0.8, Color(0.75, 0.6, 0.3), {"icon": "bandagem"}, {"lingote_metal": 2, "cola": 1, "tecido": 2}, 1, "bancada", 19, 18)
	d._cat_item("esterco", "Esterco", "recurso", 50, 0.3, Color(0.35, 0.25, 0.15), {"icon": "fibra"}, {}, 1, "", 1, 0)
	d._cat_item("fertilizante", "Fertilizante", "recurso", 50, 0.4, Color(0.4, 0.3, 0.18), {"icon": "fibra"}, {"esterco": 4, "fibra": 4, "pedra": 1}, 1, "", 8, 10)

static func _seeds_and_foods(d: Node) -> void:
	for s in [["semente_mejoberry", "Semente de mejoberry", "mejoberry", 10], ["semente_cenoura", "Semente de cenoura", "cenoura", 8], ["semente_citronal", "Semente de citronal", "citronal", 12],
			["semente_batata", "Semente de batata-doce", "batata_doce", 9], ["semente_azulberry", "Semente de azulberry", "azulberry", 14], ["semente_tintoberry", "Semente de tintoberry", "tintoberry", 16]]:
		if d.items.has(s[2]):
			d._cat_item(s[0], s[1], "recurso", 50, 0.1, Color(0.6, 0.5, 0.25), {"icon": s[2]}, {s[2]: 3, "fertilizante": 1}, 2, "", s[3], 8)
	d._cat_item("salada_fruta", "Salada de frutas", "comida", 20, 0.4, Color(0.95, 0.6, 0.3), {"food": 36.0, "water": 20.0, "icon": "fruta_assada"}, {"fruta": 4, "citronal": 1}, 1, "", 9, 10)
	d._cat_item("geleia_amora", "Geleia de amora", "comida", 20, 0.3, Color(0.5, 0.15, 0.4), {"food": 28.0, "icon": "suco_fruta"}, {"fruta": 6, "sal": 1}, 1, "fogueira", 10, 12)
	d._cat_item("pao_assado", "Pão assado", "comida", 20, 0.3, Color(0.8, 0.6, 0.3), {"food": 34.0, "icon": "fruta_assada"}, {"cenoura": 2, "fibra": 4}, 2, "fogueira", 7, 8)
	d._cat_item("sopa_osso_forte", "Caldo de ossos forte", "consumível", 10, 0.5, Color(0.8, 0.75, 0.6), {"food": 30.0, "heal": 80, "icon": "ensopado_carne"}, {"carne_assada": 2, "sal": 1, "seiva": 1}, 1, "fogueira", 24, 22)

## Um ovo por espécie (pendência 73): sai quando macho e fêmea domados namoram; USAR no ovo coloca para chocar.
static func _eggs(d: Node) -> void:
	for sid in d.species:
		var sp: Dictionary = d.species[sid]
		if str(sp.get("cat_kind", "")) == "boss":
			continue
		d._it("ovo_" + str(sid), "Ovo de " + str(sp.name), "ovo", 5, 1.5, Color(0.9, 0.88, 0.78), {"icon": "fruta_assada"})
