extends Node
func _ready() -> void:
	var out := []
	for id in Data.species:
		var sp: Dictionary = Data.species[id]
		if bool(sp.get("mount", false)):
			out.append(str(id))
	print("MONTAVEIS ", out.size(), " ", ",".join(out))
	get_tree().quit()
