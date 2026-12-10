extends Node
func _ready() -> void:
	var by := {}
	for id in Data.items:
		var c := str(Data.items[id].cat)
		if not by.has(c): by[c] = []
		by[c].append(id)
	print("TOTAL ", Data.items.size(), " structs ", Data.structures.size(), " recipes ", Data.recipes.size())
	for c in by:
		print(c, " (", by[c].size(), "): ", ", ".join(by[c]))
	get_tree().quit()
