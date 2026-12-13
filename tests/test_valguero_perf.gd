extends Node
## Mede a carga da Valguero: objetos por trecho (chunk) e custo das cachoeiras.
func _ready() -> void:
	var g := WorldGen.new(1, true)
	var n := g.res.size() / 7
	var by_isl := {}
	var chunk_cnt := {}
	var types := {}
	for i in n:
		var t := int(g.res[i * 7])
		var x: float = g.res[i * 7 + 2]
		var z: float = g.res[i * 7 + 4]
		var isl := "mar"
		if x < 1460.0 and z < 1460.0: isl = "Island"
		elif x < 1460.0: isl = "Valguero"
		elif z < 1460.0: isl = "Fjordur"
		else: isl = "Ragnarok"
		by_isl[isl] = by_isl.get(isl, 0) + 1
		if isl == "Valguero":
			var ck := "%d_%d" % [int(x / 40.0), int(z / 40.0)]
			chunk_cnt[ck] = chunk_cnt.get(ck, 0) + 1
			types[t] = types.get(t, 0) + 1
	var mx := 0
	for k in chunk_cnt:
		mx = maxi(mx, chunk_cnt[k])
	print("RECURSOS por ilha: ", by_isl)
	print("Valguero: tipos=", types, " maximo por quadrado de 40 m=", mx, " quadrados=", chunk_cnt.size())
	var t0 := Time.get_ticks_msec()
	var sc := ValgueroScenery.new()
	add_child(sc)
	sc.setup(g)
	var ms := Time.get_ticks_msec() - t0
	var fails := 0
	if by_isl.get("Valguero", 0) > 4500: fails += 1; print("  FAIL objetos demais na Valguero")
	if mx > 24: fails += 1; print("  FAIL quadrado de 40 m com objetos demais (", mx, ")")
	if ms > 200: fails += 1; print("  FAIL cena da Valguero lenta (", ms, " ms)")
	print("RESULTADO: ", "OK" if fails == 0 else "FALHOU")
	print("CENA Valguero: ", Time.get_ticks_msec() - t0, " ms; nós=", sc.get_child_count(), " cachoeiras=", sc.waterfalls.size())
	get_tree().quit()
