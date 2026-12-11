extends SceneTree
## Auditoria do que as IAs cadastraram: itens, espécies, selas, receitas, engramas e ícones.
func _initialize() -> void:
	var d: Node = root.get_node("Data")
	var items: Dictionary = d.items
	print("AUDIT itens=", items.size(), " especies=", d.species.size(), " selas=", d.saddle_ids.size(), " receitas=", d.recipes.size(), " engramas=", d.engrams.size())
	var bad_rec: Array = []
	for r in d.recipes:
		for k in r["in"].keys():
			if not items.has(k):
				bad_rec.append("%s precisa de %s (não existe)" % [r.id, k])
		for k in r["out"].keys():
			if not items.has(k):
				bad_rec.append("%s produz %s (não existe)" % [r.id, k])
	print("AUDIT receitas com item inexistente: ", bad_rec.size(), " ", bad_rec.slice(0, 6))
	var no_eng: Array = []
	for id in d.engrams.keys():
		if not items.has(id) and not d.structs.has(id) if d.get("structs") != null else not items.has(id):
			no_eng.append(id)
	print("AUDIT engramas sem item: ", no_eng.size(), " ", no_eng.slice(0, 6))
	var noicon: Array = []
	var withicon := 0
	for id in items.keys():
		var src: String = str(items[id].get("icon", id))
		if FileAccess.file_exists("res://assets/icons/%s.png" % src):
			withicon += 1
		else:
			noicon.append(id)
	print("AUDIT itens COM ícone: ", withicon, "  SEM ícone: ", noicon.size())
	print("AUDIT sem ícone (amostra): ", noicon.slice(0, 20))
	var legacy := 0
	for sid in d.species_ids:
		if bool(d.species[sid].get("legacy", false)):
			legacy += 1
	print("AUDIT espécies escondidas (sem modelo): ", legacy)
	quit()
