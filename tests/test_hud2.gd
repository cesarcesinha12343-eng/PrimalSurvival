extends Node
var fails := 0
func _check(c: bool, m: String) -> void:
	if c: print("  ok   ", m)
	else:
		fails += 1
		print("  FAIL ", m)
func _tap(p: Vector2) -> void:
	for pr in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = pr
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
func _ready() -> void:
	print("== test_hud2")
	GameSession.settings.touch = true
	GameSession.apply_preset("leve")
	var w := World.new()
	add_child(w)
	await w.setup(3, {}, "t_hud2", false)
	var h := HUD.new()
	add_child(h)
	h.setup(w)
	for i in 300:
		w.bots.tick(0.1)
	for i in 10:
		await get_tree().process_frame
	# chat por toque
	await _tap(h._chat_btn.get_global_rect().get_center())
	_check(h.cur_panel == "log", "toque no Chat abre o painel")
	var before := w.bots.journal.size()
	for n in h._log_rt.get_parent().find_children("*", "Button", true, false):
		if (n as Button).text == "Vem aqui logo!":
			await _tap((n as Button).get_global_rect().get_center())
	_check(w.bots.journal.size() > before, "mensagem pronta por toque funciona")
	var le: LineEdit = null
	for n in h._log_rt.get_parent().find_children("*", "LineEdit", true, false):
		le = n
	le.text = "o que você está fazendo?"
	le.text_submitted.emit(le.text)
	_check(w.bots.journal.size() > before + 2, "texto digitado é enviado")
	_check(h._log_rt.get_global_rect().position.y > le.get_global_rect().position.y, "campo de texto fica acima do histórico (nunca sai da tela)")
	h.close()
	# trocar itens de lugar
	w.pd.inv.slots[0] = {"id": "machado_pedra", "n": 1, "d": 50}
	w.pd.inv.slots[7] = {"id": "fruta", "n": 4, "d": 0}
	h._swap_slots(0, 7)
	_check(w.pd.inv.slots[7].id == "machado_pedra" and w.pd.inv.slots[0].id == "fruta", "trocar slot 1 com slot da mochila")
	h._swap_slots(7, 0)
	_check(w.pd.inv.slots[0].id == "machado_pedra", "voltar o machado para o slot 1")
	# personalizar HUD
	h._start_edit()
	var p0: Vector2 = h._hotbar.position
	h._edit_sel = "hotbar"
	h._move_el("hotbar", Vector2(40, -30))
	h._scale_sel(0.2)
	_check(h._hotbar.position.distance_to(p0 + Vector2(40, -30)) < 0.1 and absf(h._hotbar.scale.x - 1.2) < 0.01, "HUD: mover e redimensionar a barra de atalhos")
	h._move_el("analogico", Vector2(25, 0))
	_check(h.touch.rect_of("analogico").position.x > 0.0 and float(GameSession.settings.hud_layout.analogico.x) == 25.0, "HUD: mover o analógico")
	h._end_edit()
	_check(GameSession.settings.hud_layout.has("hotbar"), "layout salvo")
	GameSession.settings.hud_layout.clear()
	SaveManager.delete("t_hud2")
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
