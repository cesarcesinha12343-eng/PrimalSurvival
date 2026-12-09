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
	print("RESULTADO: ", "OK" if fails == 0 else "%d falha(s)" % fails)
	get_tree().quit()
