class_name MenuScreen
extends CanvasLayer
## Menu principal sobre a cena de vitrine (mundo voxel ao fundo).

signal new_game
signal continue_game(slot: String)
signal quit_game
var _main: VBoxContainer
var _sub: Control

func _ready() -> void:
	layer = 20
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var left := ColorRect.new()
	left.color = Color(0.02, 0.09, 0.14, 0.72)
	left.anchor_right = 0.0
	left.anchor_bottom = 1.0
	left.offset_right = 520
	root.add_child(left)
	var box := VBoxContainer.new()
	box.position = Vector2(48, 34)
	box.custom_minimum_size = Vector2(430, 0)
	box.add_theme_constant_override("separation", 10)
	root.add_child(box)
	_main = box
	var t := UIKit.label("PRIMAL", 64, Color(0.45, 0.88, 1.0))
	t.add_theme_constant_override("outline_size", 10)
	box.add_child(t)
	var t2 := UIKit.label("SURVIVAL", 64, Color(0.95, 0.97, 0.95))
	t2.add_theme_constant_override("outline_size", 10)
	box.add_child(t2)
	box.add_child(UIKit.label("Sobreviva. Construa. Domestique dinossauros.", 19, UIKit.C_DIM))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	box.add_child(sp)
	var lat := SaveManager.latest()
	var bc := UIKit.button("Continuar", func(): continue_game.emit(""), Vector2(0, 58), 24, true)
	bc.disabled = lat == ""
	box.add_child(bc)
	box.add_child(UIKit.button("Novo jogo (não apaga os outros)", func(): new_game.emit(), Vector2(0, 58), 20))
	box.add_child(UIKit.button("Mundos salvos e backups", _show_saves, Vector2(0, 58), 22))
	box.add_child(UIKit.button("Configurações", _show_settings, Vector2(0, 58), 24))
	box.add_child(UIKit.button("Créditos", _show_credits, Vector2(0, 58), 24))
	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		box.add_child(UIKit.button("Sair", func(): quit_game.emit(), Vector2(0, 58), 24))
	var v := UIKit.label("v%s  |  Godot %s" % [GameSession.GAME_VERSION, Engine.get_version_info().string], 16, UIKit.C_DIM)
	v.position = Vector2(48, 692)
	root.add_child(v)

func _clear_sub() -> void:
	if _sub != null:
		_sub.queue_free()
		_sub = null

func _show_saves() -> void:
	_clear_sub()
	var p := UIKit.panel(UIKit.C_BG)
	p.position = Vector2(540, 30)
	p.custom_minimum_size = Vector2(700, 640)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(UIKit.label("Mundos salvos", 30, UIKit.C_ACC))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(660, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lv.custom_minimum_size = Vector2(650, 0)
	sc.add_child(lv)
	var n := 0
	for i in SaveManager.list_slots():
		n += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var sid: String = i.id
		var when := Time.get_datetime_string_from_unix_time(int(i.mtime), true)
		var lb := UIKit.label("Mundo %d — Dia %d, Nv %d\n%s%s" % [n, i.day, i.level, when, "" if i.ok else "  (arquivo danificado)"], 17)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lb)
		var pb := UIKit.button("Jogar", func(): continue_game.emit(sid), Vector2(110, 52), 19, true)
		pb.disabled = not bool(i.ok)
		row.add_child(pb)
		var db: Button
		db = UIKit.button("Apagar", func():
			if db.text == "Apagar":
				db.text = "Confirmar?"
			else:
				SaveManager.delete(sid)
				_show_saves(), Vector2(130, 52), 17)
		row.add_child(db)
		lv.add_child(row)
	if n == 0:
		lv.add_child(UIKit.label("Nenhum mundo salvo ainda.", 18, UIKit.C_DIM))
	lv.add_child(UIKit.label("\nBackups automáticos (restaurar cria um mundo novo)", 22, UIKit.C_ACC))
	var k := 0
	for b in SaveManager.list_backups():
		k += 1
		if k > 15:
			break
		var br := HBoxContainer.new()
		var bf: String = b.file
		var bl := UIKit.label("%s  (%s)" % [Time.get_datetime_string_from_unix_time(int(b.mtime), true), str(b.slot).right(6)], 16)
		bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		br.add_child(bl)
		br.add_child(UIKit.button("Restaurar", func():
			SaveManager.restore_backup(bf)
			_show_saves(), Vector2(140, 46), 17))
		lv.add_child(br)
	vb.add_child(UIKit.button("Fechar", _clear_sub, Vector2(0, 52), 22))
	_main.get_parent().add_child(p)
	_sub = p

func _show_settings() -> void:
	_clear_sub()
	var p := UIKit.panel(UIKit.C_BG)
	p.position = Vector2(560, 60)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	vb.add_child(UIKit.label("Configurações", 32, UIKit.C_ACC))
	vb.add_child(UIKit.settings_box(func(): pass))
	vb.add_child(UIKit.button("Fechar", _clear_sub, Vector2(0, 54), 22))
	_main.get_parent().add_child(p)
	_sub = p

func _show_credits() -> void:
	_clear_sub()
	var p := UIKit.panel(UIKit.C_BG)
	p.position = Vector2(560, 60)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	vb.add_child(UIKit.label("Créditos", 32, UIKit.C_ACC))
	var rt := UIKit.label("Todos os modelos voxel, texturas, interface e código\nforam criados do zero para este projeto\n(gerados proceduralmente; nada copiado de outros jogos).\n\nInspirado na experiência de jogo de ARK: Survival Evolved,\nsem usar nenhum arquivo, nome, arte ou código do original.\n\nMotor: Godot Engine (MIT).", 20)
	vb.add_child(rt)
	vb.add_child(UIKit.button("Fechar", _clear_sub, Vector2(0, 54), 22))
	_main.get_parent().add_child(p)
	_sub = p
