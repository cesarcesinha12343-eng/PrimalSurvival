extends Node
## Autoload Data: itens, receitas, engramas, estruturas e o catálogo de espécies com spawn por zona.

const NODE_KEYS := ["tree", "rock", "bush", "reed"]
var items := {}
var item_ids: Array = []
var recipes: Array = []
var species := {}
var species_ids: Array = []
var saddle_ids: Array = []   # "sela_<espécie>": uma sela para CADA bicho montável
var nodes := {}
var structures := {}
var engrams := {}
var armor_slots := ["head", "chest", "legs", "feet"]

func _init() -> void:
	_build()
	_build_species()
	_add_species_saddles()
	_build_catalog()
	DataExt.apply(self)
	DataArk.apply(self)

func _it(id: String, nm: String, cat: String, stack: int, w: float, col: Color, extra: Dictionary = {}) -> void:
	var d := {"id": id, "name": nm, "cat": cat, "stack": stack, "w": w, "color": col}
	d.merge(extra, true)
	items[id] = d
	item_ids.append(id)

func xp_needed(level: int) -> int:
	return 40 * level

func recipe(id: String) -> Dictionary:
	for r in recipes:
		if r.id == id:
			return r
	return {}

func icon_model(id: String) -> String:
	if not items.has(id):
		return ""
	var it: Dictionary = items[id]
	if it.has("model"):
		return str(it.model)
	if it.has("struct"):
		return str(structures[it.struct].model)
	if id == "sela_simples":
		return "saddle"
	return "i_" + id

func weapon_of(item_id: String) -> Dictionary:
	if item_id != "" and items.has(item_id) and items[item_id].has("weapon"):
		return items[item_id].weapon
	return {"dmg": 3.0, "torpor": 3.0}

func _build() -> void:
	_it("madeira", "Madeira", "recurso", 100, 0.5, Color(0.55, 0.38, 0.2))
	_it("pedra", "Pedra", "recurso", 100, 0.6, Color(0.6, 0.6, 0.64))
	_it("fibra", "Fibra", "recurso", 100, 0.1, Color(0.62, 0.78, 0.3))
	_it("silex", "Sílex", "recurso", 100, 0.3, Color(0.3, 0.34, 0.45))
	for a in [["clever", "Astuto", Color(0.3, 0.7, 1.0)], ["hunter", "Caçador", Color(0.95, 0.35, 0.25)], ["massive", "Imenso", Color(0.75, 0.55, 0.3)], ["skylord", "Senhor do Céu", Color(0.8, 0.9, 1.0)], ["immune", "Imune", Color(0.45, 0.9, 0.4)], ["strong", "Forte", Color(0.9, 0.75, 0.2)], ["devourer", "Devorador", Color(0.6, 0.3, 0.8)], ["pack", "Bando", Color(0.9, 0.5, 0.2)], ["brute", "Brutal", Color(0.5, 0.5, 0.55)], ["cunning", "Ardiloso", Color(0.2, 0.85, 0.75)]]:
		_it("art_" + a[0], "Artefato " + ("do " if a[0] in ["hunter", "skylord", "devourer", "pack"] else "") + a[1], "recurso", 1, 1.0, a[2])
	_it("couro", "Couro", "recurso", 100, 0.3, Color(0.62, 0.42, 0.28))
	_it("fruta", "Fruta-do-sol", "comida", 40, 0.2, Color(0.95, 0.55, 0.15), {"food": 12.0, "water": 6.0})
	_it("fruta_assada", "Fruta assada", "comida", 40, 0.2, Color(0.8, 0.4, 0.12), {"food": 22.0, "water": 2.0})
	_it("carne_crua", "Carne crua", "comida", 40, 0.4, Color(0.8, 0.25, 0.28), {"food": 14.0, "water": 0.0})
	_it("carne_assada", "Carne assada", "comida", 40, 0.4, Color(0.55, 0.28, 0.16), {"food": 34.0, "water": 0.0})
	_it("narcobaga", "Narcobaga", "droga", 40, 0.1, Color(0.45, 0.2, 0.62), {"torpor": 45.0})
	_it("machado_pedra", "Machado de pedra", "ferramenta", 1, 2.0, Color(0.8, 0.8, 0.85), {"tool": "axe", "power": 3, "dur": 80, "weapon": {"dmg": 9.0, "torpor": 2.0}, "model": "tool_axe"})
	_it("picareta_pedra", "Picareta de pedra", "ferramenta", 1, 2.0, Color(0.7, 0.72, 0.92), {"tool": "pick", "power": 3, "dur": 80, "weapon": {"dmg": 8.0, "torpor": 2.0}, "model": "tool_pick"})
	_it("clava", "Clava (nocaute)", "arma", 1, 2.5, Color(0.6, 0.4, 0.22), {"dur": 70, "weapon": {"dmg": 4.0, "torpor": 18.0}, "model": "tool_club"})
	_it("lanca", "Lança de pedra", "arma", 1, 2.0, Color(0.7, 0.65, 0.5), {"dur": 60, "weapon": {"dmg": 26.0, "torpor": 2.0}, "model": "tool_spear"})
	_it("arco", "Arco", "arma", 1, 1.5, Color(0.55, 0.38, 0.2), {"dur": 90, "ranged": true, "weapon": {"dmg": 0.0, "torpor": 0.0}, "model": "tool_bow"})
	_it("flecha", "Flecha de pedra", "munição", 60, 0.1, Color(0.7, 0.65, 0.5), {"arrow": {"dmg": 22.0, "torpor": 1.0}})
	_it("flecha_narc", "Flecha narcótica", "munição", 60, 0.15, Color(0.6, 0.3, 0.8), {"arrow": {"dmg": 4.0, "torpor": 34.0}})
	_it("corda", "Corda", "recurso", 50, 0.1, Color(0.8, 0.7, 0.45), {})
	_it("tocha", "Tocha", "ferramenta", 1, 0.5, Color(0.95, 0.6, 0.2), {"dur": 300, "model": "tool_torch", "torch": true})
	_it("cantil_agua", "Cantil de água", "consumível", 5, 0.5, Color(0.3, 0.6, 0.9), {"food": 0, "water": 45})
	_it("narcotico", "Narcótico", "consumível", 20, 0.1, Color(0.55, 0.3, 0.8), {"torpor": 45})
	_it("carne_seca", "Carne seca", "comida", 30, 0.2, Color(0.5, 0.28, 0.15), {"food": 45, "water": -4})
	_it("bandagem", "Bandagem", "consumível", 20, 0.1, Color(0.95, 0.95, 0.9), {"heal": 40})
	_it("mapa", "Mapa da ilha", "ferramenta", 1, 0.2, Color(0.85, 0.75, 0.5), {"map": true})
	_it("luneta", "Luneta", "ferramenta", 1, 1.0, Color(0.8, 0.62, 0.25), {"spy": true, "model": "tool_luneta"})
	_it("sela_simples", "Sela simples", "sela", 1, 4.0, Color(0.62, 0.36, 0.2))
	# --- v1.6 (tarefa G): mais comidas, munição e ferramentas (usam ícone de item parecido até ganharem ícone próprio)
	_it("sopa_fruta", "Sopa de frutas", "comida", 20, 0.4, Color(0.95, 0.5, 0.15), {"food": 40.0, "water": 22.0, "icon": "fruta_assada"})
	_it("suco_fruta", "Suco de fruta", "consumível", 10, 0.4, Color(0.98, 0.6, 0.2), {"food": 8.0, "water": 38.0, "icon": "cantil_agua"})
	_it("racao_dino", "Ração de dino", "comida", 30, 0.5, Color(0.7, 0.4, 0.2), {"food": 60.0, "water": -2.0, "icon": "carne_seca"})
	_it("ensopado_carne", "Ensopado de carne", "comida", 20, 0.5, Color(0.6, 0.3, 0.15), {"food": 55.0, "water": 10.0, "icon": "carne_assada"})
	_it("flecha_fogo", "Flecha de fogo", "munição", 60, 0.15, Color(0.95, 0.45, 0.15), {"arrow": {"dmg": 30.0, "torpor": 0.0}, "icon": "flecha"})
	_it("flecha_silex", "Flecha de sílex", "munição", 60, 0.12, Color(0.3, 0.34, 0.45), {"arrow": {"dmg": 32.0, "torpor": 1.0}, "icon": "flecha"})
	_it("machado_silex", "Machado de sílex", "ferramenta", 1, 2.2, Color(0.4, 0.45, 0.6), {"tool": "axe", "power": 5, "dur": 160, "weapon": {"dmg": 14.0, "torpor": 2.0}, "model": "tool_axe", "icon": "silex"})
	_it("picareta_silex", "Picareta de sílex", "ferramenta", 1, 2.2, Color(0.4, 0.45, 0.6), {"tool": "pick", "power": 5, "dur": 160, "weapon": {"dmg": 12.0, "torpor": 2.0}, "model": "tool_pick", "icon": "silex"})
	_it("lanca_silex", "Lança de sílex", "arma", 1, 2.2, Color(0.4, 0.45, 0.6), {"dur": 120, "weapon": {"dmg": 40.0, "torpor": 2.0}, "model": "tool_spear", "icon": "silex"})
	_it("clava_forte", "Clava reforçada", "arma", 1, 3.0, Color(0.5, 0.33, 0.18), {"dur": 130, "weapon": {"dmg": 6.0, "torpor": 32.0}, "model": "tool_club", "icon": "clava"})
	var tiers := [["fibra", "Fibra", Color(0.62, 0.78, 0.3), 1.0], ["couro", "Couro", Color(0.62, 0.42, 0.28), 2.0]]
	for t in tiers:
		var q: float = t[3]
		for s in [["cap", "Capuz", "head", 0.04, 1.0], ["peito", "Peitoral", "chest", 0.08, 2.0], ["calca", "Calça", "legs", 0.06, 1.5], ["bota", "Botas", "feet", 0.04, 1.0]]:
			_it("%s_%s" % [s[0], t[0]], "%s de %s" % [s[1], t[1]], "armadura", 1, 1.0 + q, t[2], {"armor": {"slot": s[2], "def": float(s[3]) * q, "warm": float(s[4]) * q}})
	recipes = [
		{"id": "machado_pedra", "in": {"madeira": 3, "pedra": 3, "fibra": 2}, "out": {"machado_pedra": 1}, "station": "", "time": 4.0, "level": 1, "xp": 12},
		{"id": "picareta_pedra", "in": {"madeira": 3, "pedra": 4, "fibra": 2}, "out": {"picareta_pedra": 1}, "station": "", "time": 4.0, "level": 1, "xp": 12},
		{"id": "clava", "in": {"madeira": 6, "fibra": 4}, "out": {"clava": 1}, "station": "", "time": 5.0, "level": 1, "xp": 14},
		{"id": "lanca", "in": {"madeira": 4, "pedra": 2, "fibra": 4}, "out": {"lanca": 1}, "station": "", "time": 5.0, "level": 2, "xp": 18},
		{"id": "corda", "in": {"fibra": 6}, "out": {"corda": 1}, "station": "", "time": 3.0, "level": 1, "xp": 4},
		{"id": "tocha", "in": {"madeira": 2, "fibra": 3}, "out": {"tocha": 1}, "station": "", "time": 4.0, "level": 1, "xp": 6},
		{"id": "bandagem", "in": {"fibra": 8}, "out": {"bandagem": 2}, "station": "", "time": 5.0, "level": 2, "xp": 8},
		{"id": "carne_seca", "in": {"carne_assada": 2}, "out": {"carne_seca": 2}, "station": "fogueira", "time": 8.0, "level": 2, "xp": 8},
		{"id": "cantil_agua", "in": {"couro": 2, "corda": 1}, "out": {"cantil_agua": 1}, "station": "", "time": 5.0, "level": 3, "xp": 10},
		{"id": "narcotico", "in": {"narcobaga": 5, "fruta": 1}, "out": {"narcotico": 2}, "station": "", "time": 6.0, "level": 3, "xp": 12},
		{"id": "mapa", "in": {"fibra": 6, "madeira": 2}, "out": {"mapa": 1}, "station": "", "time": 3.0, "level": 1, "xp": 8},
		{"id": "arco", "in": {"madeira": 8, "fibra": 12}, "out": {"arco": 1}, "station": "", "time": 6.0, "level": 2, "xp": 20},
		{"id": "flecha", "in": {"madeira": 2, "pedra": 1, "fibra": 2}, "out": {"flecha": 4}, "station": "", "time": 4.0, "level": 2, "xp": 8},
		{"id": "flecha_narc", "in": {"flecha": 2, "narcobaga": 2}, "out": {"flecha_narc": 2}, "station": "", "time": 5.0, "level": 3, "xp": 14},
		{"id": "luneta", "in": {"madeira": 4, "pedra": 2, "silex": 3}, "out": {"luneta": 1}, "station": "", "time": 5.0, "level": 2, "xp": 16},
		{"id": "fruta_assada", "in": {"fruta": 2}, "out": {"fruta_assada": 2}, "station": "fogueira", "time": 6.0, "level": 1, "xp": 6},
		{"id": "carne_assada", "in": {"carne_crua": 1}, "out": {"carne_assada": 1}, "station": "fogueira", "time": 6.0, "level": 1, "xp": 6},
		{"id": "sela_simples", "in": {"fibra": 14, "madeira": 8, "pedra": 2}, "out": {"sela_simples": 1}, "station": "bancada", "time": 10.0, "level": 2, "xp": 30},
	]
	var ac := {"cap": 18, "peito": 36, "calca": 28, "bota": 16}
	var ac2 := {"cap": [6, 8], "peito": [14, 14], "calca": [10, 10], "bota": [6, 6]}
	for p in ["cap", "peito", "calca", "bota"]:
		recipes.append({"id": "%s_fibra" % p, "in": {"fibra": ac[p]}, "out": {"%s_fibra" % p: 1}, "station": "", "time": 6.0, "level": 1, "xp": 10})
		recipes.append({"id": "%s_couro" % p, "in": {"couro": ac2[p][0], "fibra": ac2[p][1]}, "out": {"%s_couro" % p: 1}, "station": "", "time": 9.0, "level": 3, "xp": 20})
	nodes = {
		"tree": {"name": "Árvore", "item": "madeira", "amount": 16, "tool": "axe", "per_hit": 1, "regrow": 420.0, "extra": {}, "verb": "Cortar árvore", "reach": 1.4, "cy": 2.5},
		"rock": {"name": "Rocha", "item": "pedra", "amount": 12, "tool": "pick", "per_hit": 1, "regrow": 600.0, "extra": {"silex": 0.25}, "verb": "Quebrar rocha", "reach": 1.7, "cy": 0.9},
		"bush": {"name": "Arbusto de frutas", "item": "fruta", "amount": 4, "tool": "", "per_hit": 1, "regrow": 240.0, "extra": {"fibra": 0.5, "narcobaga": 0.2}, "verb": "Colher frutas", "reach": 1.3, "cy": 0.8},
		"reed": {"name": "Mato (fibra)", "item": "fibra", "amount": 6, "tool": "", "per_hit": 2, "regrow": 240.0, "extra": {}, "verb": "Colher fibra", "reach": 1.1, "cy": 0.9},
	}
	structures = {
		"fogueira": {"name": "Fogueira", "cost": {"madeira": 6, "pedra": 4, "fibra": 2}, "kind": "free", "station": "fogueira", "model": "campfire", "size": Vector3(1.1, 0.45, 1.1), "level": 1},
		"bancada": {"name": "Bancada", "cost": {"madeira": 12, "pedra": 4, "fibra": 6}, "kind": "free", "station": "bancada", "model": "workbench", "size": Vector3(1.8, 0.95, 0.9), "level": 2},
		"fundacao": {"name": "Fundação", "cost": {"madeira": 8}, "kind": "foundation", "station": "", "model": "s_foundation", "size": Vector3(2.5, 0.3, 2.5), "level": 2},
		"parede": {"name": "Parede", "cost": {"madeira": 6}, "kind": "wall", "station": "", "model": "s_wall", "size": Vector3(2.5, 2.6, 0.2), "level": 2},
		"porta": {"name": "Porta", "cost": {"madeira": 6, "fibra": 2}, "kind": "door", "station": "", "model": "s_door", "size": Vector3(1.2, 2.3, 0.15), "level": 2},
		"teto": {"name": "Teto", "cost": {"madeira": 6, "fibra": 4}, "kind": "roof", "station": "", "model": "s_roof", "size": Vector3(2.7, 0.2, 2.7), "level": 3},
		"cerca": {"name": "Cerca", "cost": {"madeira": 6, "fibra": 2}, "kind": "free", "station": "", "model": "s_fence", "size": Vector3(2.2, 1.3, 0.2), "level": 2},
		"bau": {"name": "Caixa de armazenamento", "cost": {"madeira": 12, "fibra": 4}, "kind": "free", "station": "", "model": "chest", "size": Vector3(0.9, 0.6, 0.6), "level": 3, "container": 24},
		"cama": {"name": "Cama de palha", "cost": {"fibra": 30, "madeira": 8}, "kind": "free", "station": "", "model": "bed", "size": Vector3(1.0, 0.4, 1.9), "level": 4},
	}
	# --- v1.6 receitas novas
	for nr in [
		{"id": "sopa_fruta", "in": {"fruta": 4, "fibra": 2}, "out": {"sopa_fruta": 1}, "station": "fogueira", "time": 8.0, "level": 2, "xp": 10},
		{"id": "suco_fruta", "in": {"fruta": 3, "cantil_agua": 1}, "out": {"suco_fruta": 1}, "station": "", "time": 4.0, "level": 3, "xp": 8},
		{"id": "racao_dino", "in": {"carne_assada": 2, "fruta": 2, "fibra": 2}, "out": {"racao_dino": 2}, "station": "fogueira", "time": 9.0, "level": 4, "xp": 14},
		{"id": "ensopado_carne", "in": {"carne_assada": 2, "fruta": 1, "fibra": 1}, "out": {"ensopado_carne": 1}, "station": "fogueira", "time": 9.0, "level": 4, "xp": 14},
		{"id": "flecha_fogo", "in": {"flecha": 2, "fibra": 3, "madeira": 1}, "out": {"flecha_fogo": 2}, "station": "fogueira", "time": 5.0, "level": 4, "xp": 12},
		{"id": "flecha_silex", "in": {"madeira": 2, "silex": 2, "fibra": 2}, "out": {"flecha_silex": 4}, "station": "", "time": 5.0, "level": 4, "xp": 12},
		{"id": "machado_silex", "in": {"madeira": 5, "silex": 6, "fibra": 4, "couro": 2}, "out": {"machado_silex": 1}, "station": "bancada", "time": 8.0, "level": 5, "xp": 28},
		{"id": "picareta_silex", "in": {"madeira": 5, "silex": 6, "fibra": 4, "couro": 2}, "out": {"picareta_silex": 1}, "station": "bancada", "time": 8.0, "level": 5, "xp": 28},
		{"id": "lanca_silex", "in": {"madeira": 5, "silex": 6, "fibra": 4}, "out": {"lanca_silex": 1}, "station": "bancada", "time": 8.0, "level": 5, "xp": 26},
		{"id": "clava_forte", "in": {"madeira": 12, "fibra": 8, "pedra": 4}, "out": {"clava_forte": 1}, "station": "", "time": 7.0, "level": 4, "xp": 20}]:
		recipes.append(nr)
	for id in structures:
		var d: Dictionary = structures[id]
		_it(id, d.name, "estrutura", 20, 1.5, Color(0.6, 0.45, 0.28), {"struct": id})
		recipes.append({"id": id, "in": d.cost, "out": {id: 1}, "station": "", "time": 3.0, "level": int(d.level), "xp": 6})
	engrams = {
		"machado_pedra": {"kind": "recipe", "lvl": 1, "cost": 0}, "picareta_pedra": {"kind": "recipe", "lvl": 1, "cost": 0},
		"fruta_assada": {"kind": "recipe", "lvl": 1, "cost": 0}, "carne_assada": {"kind": "recipe", "lvl": 1, "cost": 0},
		"fogueira": {"kind": "struct", "lvl": 1, "cost": 0},
		"clava": {"kind": "recipe", "lvl": 1, "cost": 2}, "lanca": {"kind": "recipe", "lvl": 2, "cost": 3}, "luneta": {"kind": "recipe", "lvl": 2, "cost": 2},
		"fundacao": {"kind": "struct", "lvl": 2, "cost": 3}, "parede": {"kind": "struct", "lvl": 2, "cost": 2}, "porta": {"kind": "struct", "lvl": 2, "cost": 2},
		"bancada": {"kind": "struct", "lvl": 2, "cost": 4}, "teto": {"kind": "struct", "lvl": 3, "cost": 3}, "bau": {"kind": "struct", "lvl": 3, "cost": 3},
		"sela_simples": {"kind": "recipe", "lvl": 3, "cost": 6}, "mapa": {"kind": "recipe", "lvl": 1, "cost": 0}, "corda": {"kind": "recipe", "lvl": 1, "cost": 0}, "tocha": {"kind": "recipe", "lvl": 1, "cost": 0}, "bandagem": {"kind": "recipe", "lvl": 2, "cost": 1}, "carne_seca": {"kind": "recipe", "lvl": 2, "cost": 1}, "cantil_agua": {"kind": "recipe", "lvl": 3, "cost": 2}, "narcotico": {"kind": "recipe", "lvl": 3, "cost": 3}, "arco": {"kind": "recipe", "lvl": 2, "cost": 3}, "flecha": {"kind": "recipe", "lvl": 2, "cost": 2}, "flecha_narc": {"kind": "recipe", "lvl": 3, "cost": 4}, "cerca": {"kind": "struct", "lvl": 2, "cost": 2}, "cama": {"kind": "struct", "lvl": 4, "cost": 4},
	}
	for ne in [["sopa_fruta", 2, 2], ["suco_fruta", 3, 2], ["racao_dino", 4, 4], ["ensopado_carne", 4, 4], ["flecha_fogo", 4, 3], ["flecha_silex", 4, 3], ["machado_silex", 5, 6], ["picareta_silex", 5, 6], ["lanca_silex", 5, 6], ["clava_forte", 4, 4]]:
		engrams[ne[0]] = {"kind": "recipe", "lvl": ne[1], "cost": ne[2]}
	for p in ["cap", "peito", "calca", "bota"]:
		engrams["%s_fibra" % p] = {"kind": "recipe", "lvl": 1, "cost": 1}
		engrams["%s_couro" % p] = {"kind": "recipe", "lvl": 3, "cost": 3}

	# --- v4.6 (tarefa G): era do METAL: minério, lingote, ferramentas, armas, munição, armadura de metal e poção
	_it("metal_bruto", "Minério de metal", "recurso", 100, 0.8, Color(0.55, 0.5, 0.45), {"icon": "pedra"})
	_it("lingote_metal", "Lingote de metal", "recurso", 100, 1.0, Color(0.72, 0.74, 0.8), {"icon": "pedra"})
	_it("cristal", "Cristal", "recurso", 100, 0.3, Color(0.5, 0.85, 0.95), {"icon": "silex"})
	nodes["rock"].extra["metal_bruto"] = 0.12
	nodes["rock"].extra["cristal"] = 0.03
	_it("machado_metal", "Machado de metal", "ferramenta", 1, 2.6, Color(0.72, 0.74, 0.82), {"tool": "axe", "power": 8, "dur": 320, "weapon": {"dmg": 20.0, "torpor": 2.0}, "model": "tool_axe", "icon": "machado_silex"})
	_it("picareta_metal", "Picareta de metal", "ferramenta", 1, 2.6, Color(0.72, 0.74, 0.82), {"tool": "pick", "power": 8, "dur": 320, "weapon": {"dmg": 18.0, "torpor": 2.0}, "model": "tool_pick", "icon": "picareta_silex"})
	_it("espada_metal", "Espada de metal", "arma", 1, 2.8, Color(0.78, 0.8, 0.88), {"dur": 260, "weapon": {"dmg": 58.0, "torpor": 2.0}, "model": "tool_spear", "icon": "lanca_silex"})
	_it("lanca_metal", "Lança de metal", "arma", 1, 2.6, Color(0.72, 0.74, 0.82), {"dur": 220, "weapon": {"dmg": 50.0, "torpor": 2.0}, "model": "tool_spear", "icon": "lanca_silex"})
	_it("flecha_metal", "Flecha de metal", "munição", 60, 0.15, Color(0.72, 0.74, 0.82), {"arrow": {"dmg": 42.0, "torpor": 1.0}, "icon": "flecha"})
	_it("pocao_cura", "Poção de cura", "consumível", 10, 0.3, Color(0.9, 0.25, 0.35), {"heal": 80, "icon": "bandagem"})
	for s2 in [["cap", "Capacete", "head", 0.04, 0.5], ["peito", "Peitoral", "chest", 0.08, 0.8], ["calca", "Calça", "legs", 0.06, 0.6], ["bota", "Botas", "feet", 0.04, 0.4]]:
		_it("%s_metal" % s2[0], "%s de metal" % s2[1], "armadura", 1, 4.0, Color(0.7, 0.72, 0.8), {"armor": {"slot": s2[2], "def": float(s2[3]) * 3.4, "warm": float(s2[4])}, "icon": "%s_couro" % s2[0]})
	var mr := [
		["lingote_metal", {"metal_bruto": 2, "madeira": 2}, 1, "fogueira", 6, 24, 6],
		["machado_metal", {"madeira": 6, "lingote_metal": 4, "fibra": 4}, 1, "bancada", 8, 40, 8],
		["picareta_metal", {"madeira": 6, "lingote_metal": 4, "fibra": 4}, 1, "bancada", 8, 40, 8],
		["espada_metal", {"madeira": 4, "lingote_metal": 6, "couro": 2, "fibra": 4}, 1, "bancada", 9, 48, 9],
		["lanca_metal", {"madeira": 6, "lingote_metal": 4, "fibra": 4}, 1, "bancada", 8, 40, 8],
		["flecha_metal", {"madeira": 2, "lingote_metal": 1, "fibra": 2}, 4, "bancada", 8, 14, 7],
		["pocao_cura", {"fruta": 6, "fibra": 4, "narcobaga": 1}, 2, "fogueira", 6, 16, 5],
		["cap_metal", {"lingote_metal": 6, "couro": 2}, 1, "bancada", 9, 50, 9],
		["peito_metal", {"lingote_metal": 14, "couro": 4}, 1, "bancada", 10, 60, 11],
		["calca_metal", {"lingote_metal": 10, "couro": 3}, 1, "bancada", 9, 55, 10],
		["bota_metal", {"lingote_metal": 6, "couro": 2}, 1, "bancada", 9, 50, 9],
	]
	for r3 in mr:
		recipes.append({"id": r3[0], "in": r3[1], "out": {r3[0]: int(r3[2])}, "station": r3[3], "time": 8.0, "level": int(r3[4]), "xp": int(r3[5])})
		engrams[r3[0]] = {"kind": "recipe", "lvl": int(r3[4]), "cost": int(r3[6])}

# ------------------------------------------------------------------ espécies
# id | nome | modelo | kind | dieta | temper | poder | compr | altura | corrida | flags | zonas
# dieta: H herbívoro, C carnívoro, O onívoro, P piscívoro, V ovívoro. flags: p bando, s rouba, v veneno, w nada, f voa, r montável, b luta de volta
const SP := [
	["dodo", "Dodô", "dodo", "bird", "H", "naive", 1, 1.0, 0.9, 5.0, "", "LITORAL,CAMPO,SEQUOIA,PANTANO"],
	["compy", "Compy", "compy", "thero", "C", "curious", 1, 0.9, 0.5, 8.0, "p", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA"],
	["archaeopteryx", "Archaeopteryx", "archaeopteryx", "thero", "C", "skittish", 1, 0.5, 0.3, 6.0, "", "SEQUOIA,MONTANHA"],
	["pegomastax", "Pegomastax", "pegomastax", "quad", "H", "aggressive", 1, 0.6, 0.4, 6.0, "s", "LITORAL,CAMPO*,SEQUOIA,PANTANO"],
	["microraptor", "Microraptor", "microraptor", "thero", "C", "aggressive", 1, 0.8, 0.3, 7.0, "", "LITORAL,CAMPO,SEQUOIA,PANTANO"],
	["oviraptor", "Oviraptor", "oviraptor", "thero", "V", "wary", 1, 2.0, 1.2, 9.0, "", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA"],
	["parasaur", "Parassauro", "parasaur", "quad", "H", "wary", 1, 8.0, 3.6, 7.5, "r", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA"],
	["gallimimus", "Gallimimus", "gallimimus", "thero", "H", "wary", 2, 4.0, 2.2, 12.0, "pr", "LITORAL,CAMPO,SEQUOIA"],
	["dilophosaur", "Dilofossauro", "dilophosaur", "thero", "C", "territorial", 2, 3.0, 1.5, 8.0, "v", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA,CAVERNA*"],
	["raptor", "Velociraptor", "raptor", "thero", "C", "aggressive", 2, 3.0, 1.7, 10.0, "pr", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA,VULCAO,NEVE*"],
	["troodon", "Troodonte", "troodon", "thero", "C", "night", 2, 2.0, 1.3, 9.5, "p", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA"],
	["pachy", "Paquicefalossauro", "pachy", "thero", "H", "docile", 2, 2.5, 1.5, 8.0, "b", "LITORAL,CAMPO,SEQUOIA,MONTANHA,VULCAO,NEVE*"],
	["pachyrhinosaurus", "Paquirrinossauro", "pachyrhino", "quad", "H", "evasive", 2, 6.0, 2.6, 7.0, "r", "LITORAL,CAMPO"],
	["iguanodon", "Iguanodonte", "iguanodon", "thero", "H", "reactive", 3, 8.0, 3.5, 7.0, "rb", "LITORAL,CAMPO,SEQUOIA,MONTANHA"],
	["kentrosaurus", "Kentrossauro", "kentrosaurus", "quad", "H", "hot", 3, 5.0, 2.2, 6.0, "rb", "NEVE,MONTANHA,VULCAO,CAMPO*,LITORAL*"],
	["stegosaurus", "Estegossauro", "stego", "quad", "H", "docile", 3, 9.0, 4.0, 5.5, "rb", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA,VULCAO,NEVE"],
	["triceratops", "Tricerátops", "trike", "quad", "H", "docile", 3, 8.0, 3.5, 6.5, "rb", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA"],
	["ankylosaurus", "Anquilossauro", "ankylosaurus", "quad", "H", "docile", 3, 6.0, 2.0, 5.0, "rb", "NEVE,PICOS,MONTANHA,VULCAO,CAMPO*,LITORAL*"],
	["carnotaurus", "Carnotauro", "carnotaurus", "thero", "C", "aggressive", 3, 7.5, 3.0, 9.5, "r", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA,VULCAO,NEVE,PICOS"],
	["baryonyx", "Baryonyx", "baryonyx", "thero", "P", "territorial", 3, 7.0, 2.8, 7.5, "w", "LITORAL,CAMPO,SEQUOIA,PANTANO,NEVE*"],
	["diplodocus", "Diplodoco", "diplodocus", "quad", "H", "naive", 3, 24.0, 8.0, 3.8, "", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA"],
	["brontosaurus", "Brontossauro", "bronto", "quad", "H", "docile", 4, 18.0, 10.0, 3.8, "", "LITORAL,CAMPO,SEQUOIA,PANTANO"],
	["allosaurus", "Alossauro", "allosaurus", "thero", "C", "aggressive", 4, 9.0, 3.5, 8.5, "pr", "LITORAL,CAMPO,SEQUOIA,MONTANHA,VULCAO,NEVE*"],
	["spinosaurus", "Espinossauro", "spinosaurus", "thero", "C", "territorial", 4, 14.0, 5.5, 7.0, "wr", "LITORAL,CAMPO,SEQUOIA,PANTANO,NEVE*"],
	["therizinosaur", "Terizinossauro", "therizinosaur", "thero", "H", "territorial", 4, 9.0, 4.0, 6.0, "r", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA"],
	["megalosaurus", "Megalossauro", "megalosaurus", "thero", "C", "night", 4, 8.0, 3.2, 8.0, "r", "CAVERNA,CAVERNA_TEK"],
	["yutyrannus", "Yutirano", "yutyrannus", "thero", "C", "aggressive", 5, 9.0, 3.4, 8.5, "pr", "NEVE,PICOS,CAMPO*,LITORAL*"],
	["rex", "Tiranossauro", "rex", "thero", "C", "aggressive", 5, 12.0, 5.0, 8.5, "r", "LITORAL,CAMPO,SEQUOIA,MONTANHA,VULCAO,NEVE*,PICOS*"],
	["giganotosaurus", "Giganotossauro", "giganotosaurus", "thero", "C", "extreme", 5, 14.0, 5.5, 7.5, "r", "VULCAO,PICOS,MONTANHA*,CAVERNA_TEK*"],
	["carcharodontosaurus", "Carcarodontossauro", "carcharodontosaurus", "thero", "C", "extreme", 5, 13.0, 5.2, 8.0, "r", "CAVERNA_TEK"],
	["titanosaur", "Titanossauro", "titanosaur", "quad", "H", "docile", 5, 33.0, 16.0, 3.5, "", "LITORAL*,CAMPO*,SEQUOIA*,PANTANO*,NEVE*,PICOS*"],
	["utahraptor", "Utahraptor", "utahraptor", "thero", "C", "aggressive", 3, 6.0, 2.6, 10.5, "pr", "CAMPO?,SEQUOIA?"],
	["deinonychus", "Deinonico", "deinonychus", "thero", "C", "aggressive", 3, 3.4, 1.6, 10.0, "p", "CAMPO?,SEQUOIA?"],
	["velonasaur", "Velonassauro", "velonasaur", "thero", "C", "territorial", 3, 5.0, 2.0, 8.5, "", "CAMPO?"],
	["morellatops", "Morellatops", "morellatops", "quad", "H", "reactive", 2, 5.5, 2.4, 7.0, "rb", "CAMPO?"],
	["amargasaurus", "Amargassauro", "amargasaurus", "quad", "H", "extreme", 4, 9.0, 3.0, 6.0, "rb", "NEVE?,MONTANHA?"],
	["argentavis", "Argentavis", "argentavis", "ptera", "H", "wary", 3, 14.0, 4.0, 12.0, "fr", "MONTANHA,PICOS,NEVE,CAMPO*"],
	["ceratosaurus", "Ceratossauro", "ceratosaurus", "thero", "C", "extreme", 4, 7.0, 3.0, 8.5, "r", "SEQUOIA?,PANTANO?"],
	["gigantoraptor", "Gigantoraptor", "gigantoraptor", "thero", "O", "territorial", 4, 8.0, 4.0, 10.0, "r", "CAMPO?,SEQUOIA?"],
	["dreadnoughtus", "Dreadnoughtus", "dreadnoughtus", "quad", "H", "territorial", 5, 26.0, 9.0, 3.6, "", "CAMPO?"],
	["concavenator", "Concavenator", "concavenator", "thero", "C", "territorial", 4, 6.5, 2.8, 8.5, "r", "CAMPO?,MONTANHA?"],
	["cryolophosaurus", "Criolofossauro", "cryolophosaurus", "thero", "C", "extreme", 4, 6.0, 2.6, 9.0, "r", "NEVE?,PICOS?"],
	["megaraptor", "Megaraptor", "megaraptor", "thero", "C", "extreme", 4, 8.0, 3.4, 9.5, "r", "SEQUOIA?,CAMPO?"],
	["acrocanthosaurus", "Acrocantossauro", "acrocanthosaurus", "thero", "C", "aggressive", 5, 11.0, 4.2, 8.0, "r", "CAMPO?,MONTANHA?"],
	["pteranodon", "Pteranodonte", "ptera", "ptera", "P", "wary", 2, 6.0, 2.0, 9.0, "fr", "LITORAL,CAMPO,SEQUOIA,PANTANO"],
	["quetzal", "Quetzal", "quetzal", "ptera", "C", "wary", 4, 14.0, 6.0, 14.0, "fr", "LITORAL*,CAMPO*,SEQUOIA*,PANTANO*,MONTANHA*,VULCAO*,NEVE*"],
	["tapejara", "Tapejara", "tapejara", "ptera", "C", "wary", 2, 5.0, 2.0, 10.0, "fr", "LITORAL,CAMPO,PANTANO,MONTANHA"],
	["dimorphodon", "Dimorphodon", "dimorphodon", "ptera", "C", "aggressive", 1, 3.0, 1.2, 9.0, "pf", "LITORAL,CAMPO,SEQUOIA,PANTANO,MONTANHA,VULCAO,NEVE"],
	["wyvern_fire", "Wyvern de Fogo", "wyvern_fire", "ptera", "C", "extreme", 5, 12.0, 5.0, 15.0, "pf", "VULCAO*,CAVERNA*"],
	["wyvern_ice", "Wyvern de Gelo", "wyvern_ice", "ptera", "C", "extreme", 5, 12.0, 5.0, 15.0, "pf", "NEVE*,PICOS*"],
	["wyvern_crystal", "Wyvern de Cristal", "wyvern_crystal", "ptera", "C", "extreme", 5, 12.0, 5.0, 15.0, "pf", "MONTANHA*,PICOS*"],
	["griffin", "Grifo", "griffin", "ptera", "H", "wary", 4, 9.0, 3.5, 14.0, "fr", "MONTANHA?,PICOS?"],
	["fjordhawk", "Fjordhawk", "fjordhawk", "ptera", "C", "wary", 2, 4.0, 1.6, 11.0, "pf", "NEVE,MONTANHA,LITORAL"],
	["brachiosaurus", "Braquiossauro", "brachiosaurus", "quad", "H", "docile", 4, 24.0, 13.0, 3.6, "", "LITORAL,CAMPO,SEQUOIA,PANTANO*"],
	["mamenchisaurus", "Mamenchissauro", "mamenchisaurus", "quad", "H", "docile", 4, 22.0, 9.0, 3.5, "", "CAMPO,SEQUOIA,LITORAL*,PANTANO"],
	["nigersaurus", "Nigerssauro", "nigersaurus", "quad", "H", "docile", 3, 9.0, 3.0, 5.0, "", "PANTANO,LITORAL,CAMPO"],
	["centrosaurus", "Centrossauro", "centrosaurus", "quad", "H", "docile", 3, 6.0, 2.6, 6.0, "rb", "CAMPO,LITORAL,SEQUOIA"],
	["einiosaurus", "Einiossauro", "einiosaurus", "quad", "H", "docile", 3, 6.0, 2.4, 6.5, "rb", "CAMPO,LITORAL,PANTANO"],
	["kosmoceratops", "Cosmocerátops", "kosmoceratops", "quad", "H", "docile", 3, 5.5, 2.5, 6.0, "rb", "CAMPO,SEQUOIA,MONTANHA*"],
	["nodosaurus", "Nodossauro", "nodosaurus", "quad", "H", "docile", 3, 5.5, 2.0, 4.5, "rb", "CAMPO,SEQUOIA,LITORAL*"],
	["deinocheirus", "Deinocheirus", "deinocheirus", "thero", "O", "territorial", 4, 10.0, 4.5, 8.0, "r", "PANTANO,LITORAL,SEQUOIA"],
	["tarbosaurus", "Tarbossauro", "tarbosaurus", "thero", "C", "aggressive", 4, 10.0, 4.0, 8.5, "r", "CAMPO?,SEQUOIA,MONTANHA"],
	["eoraptor", "Eoraptor", "eoraptor", "thero", "O", "curious", 1, 1.8, 0.8, 8.5, "p", "CAMPO,LITORAL,SEQUOIA"],
	["ornitholestes", "Ornitholestes", "ornitholestes", "thero", "C", "skittish", 1, 2.0, 0.9, 9.5, "p", "CAMPO,SEQUOIA,LITORAL"],
	["feathered_raptor", "Velociraptor Emplumado", "feathered_raptor", "thero", "C", "aggressive", 2, 3.0, 1.4, 11.0, "p", "CAMPO,SEQUOIA,NEVE*,MONTANHA"],
	["terror_bird", "Ave do Terror", "terror_bird", "thero", "C", "aggressive", 2, 3.0, 2.4, 11.0, "r", "CAMPO,LITORAL,PANTANO"],
	["direwolf", "Lobo Terrível", "direwolf", "quad", "C", "aggressive", 2, 2.4, 1.2, 11.0, "pr", "NEVE,MONTANHA,PICOS,CAMPO*"],
	["smilodon", "Esmilodonte", "smilodon", "quad", "C", "aggressive", 3, 3.2, 1.5, 11.0, "r", "NEVE,MONTANHA,SEQUOIA,CAMPO?"],
	["cave_bear", "Urso das Cavernas", "cave_bear", "quad", "O", "territorial", 3, 3.2, 1.8, 7.5, "r", "NEVE,MONTANHA,PICOS*,CAVERNA?"],
	["ground_sloth", "Preguiça-gigante", "ground_sloth", "quad", "H", "docile", 3, 4.5, 3.0, 4.0, "rb", "SEQUOIA,PANTANO,CAMPO"],
	["megatherium", "Megatério", "megatherium", "quad", "O", "territorial", 4, 6.5, 3.6, 5.5, "rb", "SEQUOIA,MONTANHA,PICOS*"],
	["mammoth", "Mamute", "mammoth", "quad", "H", "wary", 4, 6.5, 4.0, 6.5, "rb", "NEVE,PICOS,MONTANHA*"],
	["paraceratherium", "Paraceratério", "paraceratherium", "quad", "H", "docile", 4, 8.0, 4.5, 5.5, "r", "CAMPO,SEQUOIA,MONTANHA?"],
	["titanoboa", "Titanoboa", "titanoboa", "quad", "C", "aggressive", 3, 12.0, 1.0, 6.0, "w", "PANTANO,LITORAL,SEQUOIA*"],
	["ichthyosaurus", "Ictiossauro", "ichthyosaurus", "water", "P", "wary", 1, 4.0, 1.0, 12.0, "w", "MAR"],
	["plesiosaurus", "Plesiossauro", "plesiosaurus", "water", "P", "wary", 2, 7.0, 1.6, 10.0, "w", "MAR"],
	["elasmosaurus", "Elasmossauro", "elasmosaurus", "water", "P", "wary", 3, 13.0, 2.6, 9.0, "w", "MAR"],
	["helicoprion", "Helicoprion", "helicoprion", "water", "P", "aggressive", 2, 6.0, 1.4, 13.0, "wb", "MAR"],
	["kronosaurus", "Kronossauro", "kronosaurus", "water", "P", "aggressive", 4, 12.0, 2.8, 13.0, "wb", "MAR"],
	["liopleurodon", "Liopleurodonte", "liopleurodon", "water", "P", "aggressive", 4, 12.0, 2.6, 13.0, "wb", "MAR"],
	["basilosaurus", "Basilossauro", "basilosaurus", "water", "P", "aggressive", 4, 16.0, 3.0, 12.0, "wb", "MAR"],
	["shonisaurus", "Shonissauro", "shonisaurus", "water", "P", "wary", 3, 20.0, 4.0, 8.0, "w", "MAR"],
	["tylosaurus", "Tilossauro", "tylosaurus", "water", "P", "extreme", 5, 14.0, 3.0, 15.0, "wb", "MAR"],
	["mosasaurus", "Mosassauro", "mosasaurus", "water", "P", "extreme", 5, 16.0, 3.4, 15.0, "wb", "MAR"],
	["woolly_rhino", "Rinoceronte Lanoso", "woolly_rhino", "quad", "H", "territorial", 3, 4.5, 2.0, 9.0, "rb", "NEVE,PICOS,MONTANHA*"],
	["pterodactyl", "Pterodáctilo", "pterodactyl", "ptera", "C", "wary", 2, 4.0, 1.5, 9.0, "fr", "LITORAL,CAMPO,MONTANHA"],
	["meganeura", "Meganeura", "meganeura", "ptera", "C", "aggressive", 1, 2.0, 0.6, 11.0, "f", "PANTANO,SEQUOIA,LITORAL"],
	["wyvern_poison", "Wyvern de Veneno", "wyvern_poison", "ptera", "C", "extreme", 5, 12.0, 5.0, 15.0, "fbv", "PANTANO*,VULCAO*"],
	["wyvern_light", "Wyvern de Luz", "wyvern_light", "ptera", "C", "extreme", 5, 12.0, 5.0, 15.0, "fb", "PICOS*,MONTANHA*"],
	["vampire_bat", "Morcego Gigante", "vampire_bat", "ptera", "C", "night", 3, 5.5, 2.2, 12.0, "pf", "CAVERNA,CAVERNA_TEK"],
]

func _build_species() -> void:
	for row in SP:
		_add_species(row)
	# variantes: Alfa (raro, +1 poder) e Tek (só na caverna final)
	for base in ["raptor", "carnotaurus", "rex"]:
		var b: Dictionary = species[base]
		var d := b.duplicate(true)
		d.id = "alfa_" + base
		d.base_id = base
		d.name = "Alfa " + str(b.name)
		d.power = mini(5, int(b.power) + 1)
		d.scale = 1.22
		d.tint = Color(1.0, 0.62, 0.55)
		d.hp = float(b.hp) * 1.6
		d.torpor = float(b.torpor) * 1.5
		d.dmg = float(b.dmg) * 1.4
		d.zones = []
		for z in b.zones:
			d.zones.append([z[0], float(z[1]) * 0.07])
		d.lvl = [int(b.lvl[0]) + 15, int(b.lvl[1]) + 25]
		d.alpha = true
		species[d.id] = d
		species_ids.append(d.id)
	for base in ["rex", "raptor", "giganotosaurus", "carnotaurus", "stegosaurus", "triceratops", "spinosaurus", "ankylosaurus", "therizinosaur", "allosaurus", "carcharodontosaurus", "utahraptor", "quetzal", "pteranodon", "argentavis", "mammoth", "smilodon"]:
		var b2: Dictionary = species[base]
		var t := b2.duplicate(true)
		t.id = "tek_" + base
		t.base_id = base
		t.name = "Tek " + str(b2.name)
		t.power = 5
		t.scale = 1.15
		t.tint = Color(0.55, 0.95, 1.2)
		t.hp = float(b2.hp) * 1.9
		t.torpor = float(b2.torpor) * 1.8
		t.dmg = float(b2.dmg) * 1.7
		t.zones = [["CAVERNA_TEK", 0.8 if int(b2.power) >= 4 else 0.5]]
		t.lvl = [45, 75]
		species[t.id] = t
		species_ids.append(t.id)

func _add_species(r: Array) -> void:
	var id: String = r[0]
	var diet: String = r[4]
	var temper: String = r[5]
	var power: int = r[6]
	var length: float = r[7]
	var height: float = r[8]
	var run: float = r[9]
	var flags: String = r[10]
	var kind: String = r[3]
	var lscale: float = clampf(pow(length / 6.0, 0.6), 0.5, 2.4)
	var hp: float = [28.0, 120.0, 300.0, 650.0, 1400.0][power - 1] * lscale
	var carn := diet == "C" or diet == "P" or diet == "V"
	var hostile := temper in ["aggressive", "extreme", "night", "territorial", "hot", "curious"] or flags.contains("b")
	var d := {"id": id, "name": r[1], "model": r[2], "kind": kind, "diet": diet, "temper": temper, "power": power, "length": length, "height": height, "run": run, "walk": maxf(1.2, run * 0.32),
		"hp": hp, "torpor": hp * (0.42 if not carn else 0.36), "radius": maxf(0.35, length * 0.13), "flags": flags,
		"dmg": ([6.0, 14.0, 26.0, 48.0, 80.0][power - 1] * pow(length / 6.0, 0.4)) if (carn or hostile) else 0.0,
		"atk": 1.5 + length * 0.18, "stride": clampf(2.6 / pow(maxf(length, 0.5) / 6.0, 0.5), 0.9, 5.0), "pack": flags.contains("p"), "steals": flags.contains("s"), "venom": flags.contains("v"),
		"swims": flags.contains("w"), "aquatic": kind == "water", "flying": flags.contains("f"), "fight": flags.contains("b"), "mount": flags.contains("r") and length >= 2.5 and length < 18.0}
	var perc := 20.0
	match temper:
		"aggressive": perc = 30.0 + power * 2.0
		"extreme": perc = 44.0
		"night": perc = 34.0
		"territorial": perc = 24.0
		"hot": perc = 26.0
		"curious": perc = 22.0
		"wary": perc = 26.0
		"skittish": perc = 22.0
		_: perc = 16.0
	d.perception = perc
	d.comfort = 5.0 + length * 0.35 + (4.0 if temper == "hot" else 0.0)
	d.food = ["fruta", "fruta_assada"] if diet == "H" else (["carne_crua", "carne_assada"] if diet in ["C", "P"] else ["carne_crua", "carne_assada", "fruta"])
	if diet == "V":
		d.food = ["carne_crua", "fruta"]
	d.passive = diet == "H" and not hostile and power <= 3
	d.tame = "passive" if d.passive else "ko"
	d.interval = 5.0 + power * 1.6
	d.carry = 20.0 * pow(length / 2.0, 1.25) * (0.7 + 0.15 * power)
	d.ride = [maxf(2.5, run * 0.55), run * 0.95]
	d.seat = Vector3(0, height * 0.88, length * 0.03) if kind != "ptera" else Vector3(0, 1.65 * clampf(length / 6.0, 0.4, 2.3), 0.0)
	d.drops = {"carne_crua": maxi(1, int(length * 0.9)), "couro": maxi(1, int(length * 0.7))}
	var lr: Array = [[1, 10], [4, 22], [10, 36], [20, 52], [32, 70]][power - 1]
	d.lvl = lr
	var z := []
	for tok in str(r[11]).split(","):
		var nm := tok.strip_edges()
		var w := 1.0
		if nm.ends_with("*"):
			nm = nm.trim_suffix("*")
			w = 0.22
		elif nm.ends_with("?"):
			nm = nm.trim_suffix("?")
			w = 0.5
		z.append([nm, w / (1.0 + 0.3 * float(power - 1))])
	d.zones = z
	d.desc = "%s — poder %d, %s." % [r[1], power, ("carnívoro" if carn else "herbívoro") if diet != "O" else "onívoro"]
	species[id] = d
	species_ids.append(id)

## Uma sela própria para cada bicho que dá para montar (ARK: "Sela de Rex", "Sela de Mamute"...). Só serve no bicho certo.
func _add_species_saddles() -> void:
	for sid in species_ids:
		var d: Dictionary = species[sid]
		if not bool(d.mount) or bool(d.get("legacy", false)) or str(sid).begins_with("alfa_") or str(sid).begins_with("tek_") or not GlbModel.has(str(d.get("base_id", sid))):
			continue
		var id := "sela_" + str(sid)
		var tier := int(d.power)
		var len_ := float(d.length)
		var style := GlbModel.saddle_style(str(sid), len_)
		_it(id, "Sela de " + str(d.name), "sela", 1, 3.0 + len_ * 0.4, style.leather, {"saddle_for": str(sid), "desc": "Só encaixa em %s domado." % str(d.name)})
		var cost := {"couro": 6 + 4 * tier, "fibra": 8 + 3 * tier, "madeira": 4 + 2 * tier}
		if tier >= 3:
			cost["corda"] = 2 * tier
		recipes.append({"id": id, "in": cost, "out": {id: 1}, "station": "bancada", "time": 8.0 + 3.0 * tier, "level": 2 + 2 * tier, "xp": 20 + 12 * tier})
		engrams[id] = {"kind": "recipe", "lvl": [3, 6, 10, 14, 19][clampi(tier - 1, 0, 4)], "cost": 4 + 3 * tier}
		saddle_ids.append(id)
	# a sela única antiga some das receitas (continua existindo só para saves velhos)
	recipes = recipes.filter(func(r): return str(r.id) != "sela_simples")
	engrams.erase("sela_simples")

func base_of(t: String) -> String:
	return str(structures[t].get("base", t)) if structures.has(t) else t

## Catálogo grande no estilo ARK (v5.4, tarefa G): cada item tem nível para liberar e custo de engrama; ícone parecido até ganhar o próprio.
func _cat_item(id: String, nm: String, cat: String, stack: int, w: float, col: Color, extra: Dictionary, cost: Dictionary, n: int, station: String, lvl: int, xp: int) -> void:
	if items.has(id):
		return
	_it(id, nm, cat, stack, w, col, extra)
	if not cost.is_empty():
		recipes.append({"id": id, "in": cost, "out": {id: n}, "station": station, "time": 4.0 + lvl * 0.15, "level": lvl, "xp": xp})
		engrams[id] = {"kind": "recipe", "lvl": lvl, "cost": maxi(1, int(lvl / 3.0))}

func _build_catalog() -> void:
	# --- recursos (alguns só se encontram, outros se fabricam)
	for r in [["pele", "Pele", Color(0.5, 0.35, 0.25), "couro"], ["quitina", "Quitina", Color(0.5, 0.6, 0.35), "silex"], ["queratina", "Queratina", Color(0.75, 0.7, 0.55), "silex"],
			["obsidiana", "Obsidiana", Color(0.1, 0.1, 0.14), "pedra"], ["enxofre", "Enxofre", Color(0.9, 0.85, 0.2), "pedra"], ["sal", "Sal", Color(0.92, 0.92, 0.95), "pedra"],
			["perola", "Pérola de sílica", Color(0.95, 0.95, 0.98), "silex"], ["perola_negra", "Pérola negra", Color(0.1, 0.1, 0.18), "silex"], ["seiva", "Seiva", Color(0.85, 0.6, 0.2), "fibra"],
			["petroleo", "Petróleo", Color(0.08, 0.08, 0.08), "pedra"], ["ouro_bruto", "Ouro bruto", Color(0.95, 0.8, 0.2), "pedra"], ["lingote_ouro", "Lingote de ouro", Color(0.95, 0.8, 0.2), "pedra"]]:
		_cat_item(r[0], r[1], "recurso", 100, 0.4, r[2], {"icon": r[3]}, {}, 1, "", 1, 0)
	_cat_item("carvao", "Carvão", "recurso", 100, 0.4, Color(0.15, 0.15, 0.15), {"icon": "pedra"}, {"madeira": 4}, 1, "fogueira", 3, 6)
	_cat_item("polvora", "Pólvora", "recurso", 100, 0.2, Color(0.25, 0.25, 0.28), {"icon": "pedra"}, {"carvao": 2, "enxofre": 1}, 2, "bancada", 18, 20)
	_cat_item("pasta_cimento", "Pasta de cimento", "recurso", 100, 0.4, Color(0.6, 0.6, 0.6), {"icon": "pedra"}, {"pedra": 6, "silex": 2, "fibra": 4}, 1, "bancada", 12, 14)
	_cat_item("polimero", "Polímero", "recurso", 100, 0.3, Color(0.85, 0.85, 0.9), {"icon": "pedra"}, {"petroleo": 3, "perola": 1}, 1, "bancada", 30, 30)
	_cat_item("eletronicos", "Eletrônicos", "recurso", 100, 0.3, Color(0.3, 0.6, 0.4), {"icon": "silex"}, {"polimero": 2, "lingote_metal": 1, "silex": 2}, 1, "bancada", 36, 40)
	_cat_item("tecido", "Tecido", "recurso", 100, 0.2, Color(0.85, 0.82, 0.7), {"icon": "fibra"}, {"fibra": 8}, 1, "", 6, 8)
	_cat_item("cola", "Cola", "recurso", 50, 0.2, Color(0.85, 0.7, 0.35), {"icon": "fibra"}, {"seiva": 2, "madeira": 1}, 1, "bancada", 14, 12)
	# --- comidas e consumíveis (nível maior = efeito maior)
	for c in [
		["sopa_legumes", "Sopa de legumes", "comida", 30, 0.4, Color(0.45, 0.7, 0.25), {"food": 48.0, "water": 28.0, "icon": "sopa_fruta"}, {"fruta": 4, "fibra": 4}, 2, "fogueira", 8, 14],
		["sopa_cura", "Sopa de cura", "consumível", 15, 0.4, Color(0.9, 0.3, 0.3), {"food": 20.0, "heal": 60, "icon": "sopa_fruta"}, {"fruta": 6, "bandagem": 1, "carne_assada": 1}, 1, "fogueira", 16, 22],
		["sopa_energia", "Sopa de energia", "consumível", 15, 0.4, Color(0.95, 0.85, 0.2), {"food": 30.0, "stam": 100.0, "icon": "sopa_fruta"}, {"fruta": 6, "carne_assada": 1}, 1, "fogueira", 20, 24],
		["sopa_foco", "Sopa de foco", "consumível", 15, 0.4, Color(0.4, 0.5, 0.95), {"food": 30.0, "icon": "sopa_fruta"}, {"fruta": 6, "narcobaga": 2}, 1, "fogueira", 24, 26],
		["sopa_frio", "Sopa refrescante", "consumível", 15, 0.4, Color(0.45, 0.85, 0.95), {"food": 25.0, "water": 30.0, "icon": "suco_fruta"}, {"fruta": 6, "sal": 1}, 1, "fogueira", 22, 24],
		["ensopado_quente", "Ensopado quente", "consumível", 15, 0.5, Color(0.85, 0.4, 0.15), {"food": 50.0, "icon": "ensopado_carne"}, {"carne_assada": 3, "fruta": 3, "sal": 1}, 1, "fogueira", 22, 26],
		["omelete", "Omelete", "comida", 20, 0.3, Color(0.97, 0.85, 0.4), {"food": 42.0, "icon": "fruta_assada"}, {"carne_crua": 2, "fruta": 2}, 1, "fogueira", 10, 14],
		["churrasco", "Churrasco", "comida", 20, 0.4, Color(0.55, 0.25, 0.12), {"food": 60.0, "water": -6.0, "icon": "carne_assada"}, {"carne_crua": 3, "sal": 1}, 2, "fogueira", 14, 18],
		["suco_energia", "Suco energético", "consumível", 10, 0.3, Color(0.95, 0.9, 0.2), {"water": 30.0, "stam": 60.0, "icon": "suco_fruta"}, {"fruta": 4, "seiva": 1}, 2, "fogueira", 15, 18],
		["racao_pequena", "Ração pequena", "comida", 30, 0.3, Color(0.7, 0.4, 0.2), {"food": 30.0, "icon": "racao_dino"}, {"carne_seca": 1, "fruta": 1}, 2, "fogueira", 6, 8],
		["racao_grande", "Ração grande", "comida", 30, 0.8, Color(0.65, 0.35, 0.18), {"food": 90.0, "icon": "racao_dino"}, {"carne_seca": 3, "fruta": 3, "sal": 1}, 1, "fogueira", 28, 30],
		["racao_especial", "Ração especial", "comida", 20, 1.0, Color(0.8, 0.5, 0.2), {"food": 120.0, "icon": "racao_dino"}, {"racao_grande": 2, "ouro_bruto": 1}, 1, "bancada", 44, 50],
		["antiveneno", "Antiveneno", "consumível", 10, 0.2, Color(0.4, 0.9, 0.5), {"heal": 25, "icon": "bandagem"}, {"fibra": 6, "seiva": 1}, 2, "fogueira", 12, 14],
		["estimulante", "Estimulante", "droga", 10, 0.1, Color(0.95, 0.4, 0.5), {"stam": 100.0, "icon": "narcotico"}, {"narcobaga": 2, "fruta": 2}, 1, "bancada", 26, 28],
		["bandagem_grande", "Bandagem reforçada", "consumível", 20, 0.2, Color(0.95, 0.95, 0.9), {"heal": 90, "icon": "bandagem"}, {"tecido": 2, "seiva": 1}, 2, "", 18, 16],
		["pocao_cura_maior", "Poção de cura maior", "consumível", 10, 0.3, Color(0.95, 0.2, 0.4), {"heal": 150, "icon": "bandagem"}, {"pocao_cura": 2, "ouro_bruto": 1}, 1, "bancada", 42, 44],
		["agua_filtrada", "Água filtrada", "consumível", 10, 0.5, Color(0.4, 0.7, 0.95), {"water": 60.0, "icon": "cantil_agua"}, {"cantil_agua": 1, "carvao": 1}, 1, "bancada", 20, 14],
		["narcotico_forte", "Narcótico forte", "consumível", 20, 0.1, Color(0.6, 0.25, 0.85), {"torpor": 90, "icon": "narcotico"}, {"narcotico": 2, "seiva": 1}, 1, "bancada", 34, 30],
		["bio_toxina", "Bio-toxina", "consumível", 10, 0.1, Color(0.4, 0.8, 0.2), {"torpor": 140, "icon": "narcotico"}, {"narcotico_forte": 2, "enxofre": 1}, 1, "bancada", 46, 46]]:
		_cat_item(c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11])
	# --- ferramentas e armas (reusam os modelos de mão existentes)
	for w in [
		["faca_pedra", "Faca de pedra", "arma", 1, 0.8, Color(0.6, 0.6, 0.64), {"dur": 80, "weapon": {"dmg": 16.0, "torpor": 1.0}, "model": "tool_spear", "icon": "lanca"}, {"madeira": 2, "pedra": 2, "fibra": 2}, 1, "", 3, 10],
		["machado_guerra", "Machado de guerra", "arma", 1, 3.0, Color(0.6, 0.6, 0.66), {"dur": 200, "weapon": {"dmg": 44.0, "torpor": 3.0}, "model": "tool_axe", "icon": "machado_silex"}, {"madeira": 8, "lingote_metal": 4, "couro": 2}, 1, "bancada", 15, 36],
		["lanca_ouro", "Lança de ouro", "arma", 1, 2.4, Color(0.95, 0.8, 0.2), {"dur": 160, "weapon": {"dmg": 62.0, "torpor": 2.0}, "model": "tool_spear", "icon": "lanca_silex"}, {"madeira": 6, "lingote_ouro": 4, "fibra": 4}, 1, "bancada", 30, 50],
		["maca_pesada", "Maça pesada", "arma", 1, 4.0, Color(0.5, 0.5, 0.55), {"dur": 220, "weapon": {"dmg": 30.0, "torpor": 40.0}, "model": "tool_club", "icon": "clava_forte"}, {"madeira": 10, "lingote_metal": 4, "cola": 1}, 1, "bancada", 26, 40],
		["foice", "Foice", "ferramenta", 1, 1.6, Color(0.7, 0.72, 0.78), {"tool": "axe", "power": 6, "dur": 200, "weapon": {"dmg": 18.0, "torpor": 1.0}, "model": "tool_axe", "icon": "machado_silex"}, {"madeira": 4, "lingote_metal": 3, "fibra": 4}, 1, "bancada", 17, 30],
		["martelo", "Martelo", "ferramenta", 1, 2.0, Color(0.6, 0.6, 0.65), {"tool": "pick", "power": 6, "dur": 250, "weapon": {"dmg": 14.0, "torpor": 8.0}, "model": "tool_pick", "icon": "picareta_silex"}, {"madeira": 4, "lingote_metal": 3, "fibra": 2}, 1, "bancada", 13, 26],
		["picareta_ouro", "Picareta de ouro", "ferramenta", 1, 2.6, Color(0.95, 0.8, 0.2), {"tool": "pick", "power": 10, "dur": 400, "weapon": {"dmg": 20.0, "torpor": 2.0}, "model": "tool_pick", "icon": "picareta_silex"}, {"madeira": 6, "lingote_ouro": 5, "fibra": 4}, 1, "bancada", 32, 52],
		["machado_ouro", "Machado de ouro", "ferramenta", 1, 2.6, Color(0.95, 0.8, 0.2), {"tool": "axe", "power": 10, "dur": 400, "weapon": {"dmg": 22.0, "torpor": 2.0}, "model": "tool_axe", "icon": "machado_silex"}, {"madeira": 6, "lingote_ouro": 5, "fibra": 4}, 1, "bancada", 32, 52],
		["lanterna", "Lanterna", "ferramenta", 1, 0.8, Color(0.9, 0.85, 0.5), {"dur": 600, "model": "tool_torch", "torch": true, "icon": "tocha"}, {"lingote_metal": 2, "cristal": 1, "polimero": 1}, 1, "bancada", 28, 30],
		["tocha_longa", "Tocha longa", "ferramenta", 1, 0.8, Color(0.95, 0.6, 0.2), {"dur": 600, "model": "tool_torch", "torch": true, "icon": "tocha"}, {"madeira": 4, "fibra": 4, "seiva": 1}, 1, "", 8, 12],
		["binoculos", "Binóculos", "ferramenta", 1, 1.0, Color(0.3, 0.3, 0.35), {"spy": true, "model": "tool_luneta", "icon": "luneta"}, {"lingote_metal": 3, "cristal": 2, "polimero": 1}, 1, "bancada", 34, 34],
		["arco_composto", "Arco composto", "arma", 1, 1.8, Color(0.55, 0.38, 0.2), {"dur": 200, "ranged": true, "weapon": {"dmg": 0.0, "torpor": 0.0}, "model": "tool_bow", "icon": "arco"}, {"madeira": 10, "fibra": 10, "cola": 2}, 1, "bancada", 12, 30],
		["besta", "Besta", "arma", 1, 2.5, Color(0.5, 0.4, 0.3), {"dur": 260, "ranged": true, "weapon": {"dmg": 0.0, "torpor": 0.0}, "model": "tool_bow", "icon": "arco"}, {"madeira": 10, "lingote_metal": 4, "corda": 4}, 1, "bancada", 22, 40],
		["pistola", "Pistola", "arma", 1, 2.0, Color(0.3, 0.3, 0.34), {"dur": 300, "ranged": true, "weapon": {"dmg": 0.0, "torpor": 0.0}, "model": "tool_bow", "icon": "arco"}, {"lingote_metal": 10, "polvora": 4, "madeira": 4}, 1, "bancada", 38, 60],
		["rifle", "Rifle", "arma", 1, 4.0, Color(0.3, 0.3, 0.34), {"dur": 400, "ranged": true, "weapon": {"dmg": 0.0, "torpor": 0.0}, "model": "tool_bow", "icon": "arco"}, {"lingote_metal": 20, "polvora": 8, "madeira": 8}, 1, "bancada", 48, 80],
		["escudo_madeira", "Escudo de madeira", "ferramenta", 1, 3.0, Color(0.55, 0.38, 0.2), {"dur": 150, "model": "tool_club", "icon": "madeira"}, {"madeira": 12, "fibra": 6}, 1, "", 7, 14],
		["escudo_metal", "Escudo de metal", "ferramenta", 1, 5.0, Color(0.7, 0.72, 0.8), {"dur": 400, "model": "tool_club", "icon": "pedra"}, {"lingote_metal": 8, "madeira": 4}, 1, "bancada", 24, 40]]:
		_cat_item(w[0], w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8], w[9], w[10], w[11])
	# --- munição
	for m in [
		["virote", "Virote de besta", 24.0, 1.0, "flecha", {"madeira": 2, "lingote_metal": 1}, 3, 22], ["virote_narc", "Virote narcótico", 5.0, 50.0, "flecha_narc", {"virote": 2, "narcobaga": 2}, 3, 26],
		["flecha_veneno", "Flecha venenosa", 26.0, 8.0, "flecha", {"flecha": 2, "seiva": 1, "antiveneno": 1}, 2, 24], ["flecha_ouro", "Flecha de ouro", 52.0, 1.0, "flecha_silex", {"madeira": 2, "lingote_ouro": 1, "fibra": 2}, 4, 34],
		["bala_simples", "Bala simples", 40.0, 1.0, "flecha", {"lingote_metal": 1, "polvora": 1}, 38, 36], ["bala_grande", "Bala de rifle", 75.0, 1.0, "flecha", {"lingote_metal": 2, "polvora": 2}, 48, 44],
		["bala_narc", "Bala tranquilizante", 4.0, 90.0, "flecha_narc", {"bala_simples": 2, "narcotico_forte": 1}, 42, 40], ["dardo_narc", "Dardo narcótico", 3.0, 70.0, "flecha_narc", {"fibra": 2, "narcotico": 1, "madeira": 1}, 30, 28]]:
		var lv := int(m[6]) if int(m[6]) > 10 else 20 + int(m[6]) * 2
		var out := 4 if lv < 30 else 6
		_cat_item(m[0], m[1], "munição", 60, 0.15, Color(0.7, 0.7, 0.75), {"arrow": {"dmg": m[2], "torpor": m[3]}, "icon": m[4]}, m[5], out, "bancada", int(m[6]) if int(m[6]) > 10 else lv, m[7])
	# --- armaduras: tecido, pele, quitina, ghillie, ouro
	var sets := [["tecido", "Tecido", Color(0.85, 0.82, 0.7), 1.5, 4, "tecido", 6], ["pele", "Pele", Color(0.5, 0.35, 0.25), 2.6, 12, "pele", 14], ["quitina", "Quitina", Color(0.5, 0.6, 0.35), 3.0, 22, "quitina", 24],
		["ghillie", "Ghillie", Color(0.3, 0.5, 0.25), 2.4, 30, "fibra", 32], ["ouro", "Ouro", Color(0.95, 0.8, 0.2), 3.8, 40, "lingote_ouro", 42]]
	for st in sets:
		for pc in [["cap", "Capuz", "head", 0.04, 1.0, 6, "cap_couro"], ["peito", "Peitoral", "chest", 0.08, 2.0, 14, "peito_couro"], ["calca", "Calça", "legs", 0.06, 1.5, 10, "calca_couro"], ["bota", "Botas", "feet", 0.04, 1.0, 6, "bota_couro"]]:
			var q: float = st[3]
			var nres := int(pc[5]) if st[5] != "lingote_ouro" else int(pc[5]) * 2 / 3 + 2
			_cat_item("%s_%s" % [pc[0], st[0]], "%s de %s" % [pc[1], st[1]], "armadura", 1, 1.0 + q, st[2], {"armor": {"slot": pc[2], "def": float(pc[3]) * q, "warm": float(pc[4]) * q * (1.6 if st[0] == "pele" else 1.0)}, "icon": pc[6]},
				{st[5]: nres, "fibra": 4} if st[5] != "fibra" else {"fibra": nres * 2, "tecido": 4}, 1, "bancada" if int(st[4]) > 10 else "", int(st[4]) + int(float(pc[5]) * 0.2), 14 + int(st[4]))
	# --- estruturas em pedra e metal (mesmos modelos, cor/brilho diferentes) e baús maiores
	var tiers := [["pedra", "de pedra", Color(0.55, 0.55, 0.58), false, "pedra", 1.6, 10], ["metal", "de metal", Color(0.65, 0.68, 0.74), true, "lingote_metal", 0.9, 26], ["ouro", "de ouro", Color(0.95, 0.8, 0.2), true, "lingote_ouro", 0.6, 44]]
	for tier in tiers:
		for b in ["fundacao", "parede", "porta", "teto", "cerca"]:
			var d0: Dictionary = structures[b]
			var d := d0.duplicate(true)
			d.name = "%s %s" % [d0.name, tier[1]]
			d.base = b
			d.tint = tier[2]
			d.metal = tier[3]
			var cost := {}
			for k in d0.cost:
				cost[k] = int(d0.cost[k])
			cost = {tier[4]: maxi(4, int(float(d0.cost.get("madeira", 6)) * float(tier[5])))}
			d.cost = cost
			d.level = int(tier[6]) + int(d0.level)
			var sid := "%s_%s" % [b, tier[0]]
			structures[sid] = d
			_it(sid, d.name, "estrutura", 20, 2.0, tier[2], {"struct": sid, "icon": b})
			recipes.append({"id": sid, "in": cost, "out": {sid: 1}, "station": "", "time": 4.0, "level": int(d.level), "xp": 10})
			engrams[sid] = {"kind": "struct", "lvl": int(d.level), "cost": maxi(1, int(int(d.level) / 4))}
	for bx in [["bau_pedra", "Caixa de pedra", 40, Color(0.55, 0.55, 0.58), false, {"pedra": 20, "madeira": 6}, 14], ["bau_metal", "Caixa de metal", 60, Color(0.65, 0.68, 0.74), true, {"lingote_metal": 12, "madeira": 4}, 28]]:
		var db: Dictionary = structures["bau"].duplicate(true)
		db.name = bx[1]
		db.base = "bau"
		db.container = bx[2]
		db.tint = bx[3]
		db.metal = bx[4]
		db.cost = bx[5]
		db.level = bx[6]
		structures[bx[0]] = db
		_it(bx[0], bx[1], "estrutura", 20, 3.0, bx[3], {"struct": bx[0], "icon": "bau"})
		recipes.append({"id": bx[0], "in": bx[5], "out": {bx[0]: 1}, "station": "", "time": 5.0, "level": bx[6], "xp": 14})
		engrams[bx[0]] = {"kind": "struct", "lvl": bx[6], "cost": maxi(1, int(int(bx[6]) / 4))}
	var db2: Dictionary = structures["cama"].duplicate(true)
	db2.name = "Cama de couro"
	db2.base = "cama"
	db2.cost = {"couro": 20, "fibra": 20, "madeira": 10}
	db2.level = 10
	structures["cama_couro"] = db2
	_it("cama_couro", "Cama de couro", "estrutura", 20, 3.0, Color(0.62, 0.42, 0.28), {"struct": "cama_couro", "icon": "cama"})
	recipes.append({"id": "cama_couro", "in": db2.cost, "out": {"cama_couro": 1}, "station": "", "time": 5.0, "level": 10, "xp": 14})
	engrams["cama_couro"] = {"kind": "struct", "lvl": 10, "cost": 3}
