class_name HudExt
extends RefCounted
## Extras da interface (tarefa H): linha de ícones (Mapa, Tribo, Emotes, Opções), roda de emotes e tela Tribo.
## Fica num arquivo separado para não misturar com o hud.gd.

const EMOTES := [
	["Oi!", "emote_oi", "Oi!"], ["Ajuda!", "emote_ajuda", "Socorro!"], ["Venha", "emote_venha", "Vem cá!"], ["Legal", "emote_legal", "Boa!"],
	["Perigo", "emote_perigo", "Perigo!"], ["Obrigado", "emote_obrig", "Valeu!"], ["Dançar", "emote_danca", "♪ ♫ ♪"], ["Rir", "emote_rir", "Haha!"],
]

var hud: HUD
var _icons: HBoxContainer
var _tribe_vb: VBoxContainer
var _emote_label: Label3D
var _emote_cool := 0.0

func setup(h: HUD) -> void:
	hud = h
	_build_icons()
	_build_emote_panel()
	_build_tribe_panel()
	_build_mount_button()

# ---------------------------------------------------------------- linha de ícones (pendência 83)
func _icon_btn(icon: String, tip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(84, 84)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	for st in ["normal", "hover", "pressed"]:
		var k := {"normal": 0.85, "hover": 0.9, "pressed": 0.95}[st] as float
		b.add_theme_stylebox_override(st, UIKit.sb(Color(0.04, 0.16, 0.24, k), 16, UIKit.C_ACC, 3))
	var ic := UIKit.icon_rect(icon, 66)
	ic.position = Vector2(9, 9)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.pressed.connect(cb)
	return b

func _build_icons() -> void:
	_icons = HBoxContainer.new()
	_icons.position = Vector2(308, 14)
	_icons.add_theme_constant_override("separation", 8)
	hud.root.add_child(_icons)
	_icons.add_child(_icon_btn("ui_map", "Mapa", func(): hud._toggle("map")))
	_icons.add_child(_icon_btn("ui_tribe", "Tribo", func(): hud._toggle("tribe")))
	_icons.add_child(_icon_btn("ui_emote", "Emotes", func(): hud._toggle("emote")))
	_icons.add_child(_icon_btn("ui_gear", "Opções", func(): hud._open_inv("options")))

# ---------------------------------------------------------------- roda de emotes (pendência 86)
func _build_emote_panel() -> void:
	var vb := hud._new_panel("emote", 120)
	var head := HBoxContainer.new()
	head.add_child(UIKit.label("Emotes", 30, UIKit.C_ACC))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UIKit.button("Fechar", hud.close, Vector2(140, 50), 20))
	vb.add_child(head)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(g)
	for e in EMOTES:
		var em: Array = e
		var b := UIKit.button(str(em[0]), func(): _do_emote(em), Vector2(200, 110), 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		g.add_child(b)

func _do_emote(em: Array) -> void:
	hud.close()
	var pl := hud.world.player
	if pl == null or _emote_cool > 0.0:
		return
	_emote_cool = 1.0
	hud.get_tree().create_timer(1.0).timeout.connect(func(): _emote_cool = 0.0)
	if _emote_label == null or not is_instance_valid(_emote_label):
		_emote_label = Label3D.new()
		_emote_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_emote_label.no_depth_test = true
		_emote_label.pixel_size = 0.008
		_emote_label.font_size = 52
		_emote_label.outline_size = 12
		_emote_label.modulate = Color(1.0, 0.95, 0.6)
		_emote_label.position = Vector3(0, 2.3, 0)
		pl.add_child(_emote_label)
	_emote_label.text = str(em[2])
	_emote_label.visible = true
	var tag: int = Time.get_ticks_msec()
	_emote_label.set_meta("tag", tag)
	hud.get_tree().create_timer(3.0).timeout.connect(func():
		if is_instance_valid(_emote_label) and int(_emote_label.get_meta("tag", 0)) == tag:
			_emote_label.visible = false)
	if hud.world.bots != null:
		hud.world.bots.on_player_emote(pl.global_position, str(em[1]))

# ---------------------------------------------------------------- tela Tribo (pendência 94)
func _build_tribe_panel() -> void:
	var vb := hud._new_panel("tribe", 60)
	var head := HBoxContainer.new()
	head.add_child(UIKit.label("Tribo", 30, UIKit.C_ACC))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UIKit.button("Fechar", hud.close, Vector2(140, 50), 20))
	vb.add_child(head)
	_tribe_vb = VBoxContainer.new()
	_tribe_vb.add_theme_constant_override("separation", 8)
	_tribe_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(_tribe_vb)
	vb.add_child(sc)

func refresh_tribe() -> void:
	for c in _tribe_vb.get_children():
		c.queue_free()
	var bots := hud.world.bots
	var n := 0
	if bots != null:
		for b in bots.bots:
			if not bool(b.joined):
				continue
			n += 1
			_tribe_vb.add_child(_member_row(b))
	var tames := 0
	for rid in hud.world.recs:
		var r: Dictionary = hud.world.recs[rid]
		if bool(r.tamed) and int(r.owner) == -1:
			tames += 1
	_tribe_vb.add_child(UIKit.label("Membros: %d    Criaturas domadas: %d" % [n, tames], 20, UIKit.C_DIM))
	if n == 0:
		_tribe_vb.add_child(UIKit.label("Ninguém na sua tribo ainda. Converse com um sobrevivente e convide para o grupo.", 22))

func _member_row(b: Dictionary) -> Control:
	var row := UIKit.panel(Color(0.04, 0.13, 0.19, 0.92))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	row.add_child(h)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UIKit.label("%s   Nv %d" % [str(b.name), int(b.level)], 24, UIKit.C_ACC))
	var role := "Líder" if str(b.name) == "Lúcia" else "Membro"
	info.add_child(UIKit.label("%s — %s    Vida %d/%d" % [role, str(b.label), int(b.hp), int(b.hpmax)], 18))
	var hp := UIKit.bar(Color(0.9, 0.3, 0.3), Vector2(260, 12))
	hp.max_value = float(b.hpmax)
	hp.value = float(b.hp)
	info.add_child(hp)
	h.add_child(info)
	var id: int = int(b.id)
	for cmd in [["Seguir", "segue"], ["Esperar", "espera"], ["Trabalhar", "trabalhe"]]:
		var c: Array = cmd
		h.add_child(UIKit.button(str(c[0]), func():
			var txt: String = hud.world.bots.converse(id, str(c[1]))
			hud._on_toast("%s: %s" % [str(b.name), txt], "info"), Vector2(150, 56), 19))
	return row

# ---------------------------------------------------------------- tela Engramas (pendência 90)
var _eng_filter := "todos"
var _eng_limit := 25
var _eng_q := ""

func _ingredients_text(id: String) -> String:
	var r: Dictionary = Data.recipe(id)
	if r.is_empty():
		return "Estrutura"
	var parts: Array = []
	for k in r["in"]:
		parts.append("%d %s" % [int(r["in"][k]), str(Data.items[k].name)])
	return ", ".join(parts)

func tab_engrams(body: HBoxContainer) -> void:
	var pd := hud.pd
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	body.add_child(col)
	col.add_child(UIKit.label("Engramas   Nível %d   Pontos disponíveis: %d" % [pd.lvl, pd.eng_pts], 24, UIKit.C_ACC))
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 8)
	for f in [["Todos", "todos"], ["Aprendidos", "aprendido"], ["Disponíveis", "disponivel"], ["Bloqueados", "bloqueado"]]:
		var key: String = f[1]
		fr.add_child(UIKit.button(str(f[0]), func():
			_eng_filter = key
			_eng_limit = 25
			hud._refresh_inv(), Vector2(190, 46), 18, _eng_filter == key))
	col.add_child(fr)
	var qe := LineEdit.new()
	qe.placeholder_text = "Buscar engrama..."
	qe.text = _eng_q
	qe.custom_minimum_size = Vector2(0, 44)
	qe.text_submitted.connect(func(t: String):
		_eng_q = t.strip_edges().to_lower()
		_eng_limit = 25
		hud._refresh_inv())
	qe.focus_exited.connect(func():
		var t3 := qe.text.strip_edges().to_lower()
		if t3 != _eng_q:
			_eng_q = t3
			_eng_limit = 25
			hud._refresh_inv())
	hud._kb(qe)
	col.add_child(qe)
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 6)
	var ids := Data.engrams.keys()
	ids.sort_custom(func(a, b): return int(Data.engrams[a].lvl) < int(Data.engrams[b].lvl))
	var last_lvl := -1
	var shown := 0
	for id in ids:
		var e: Dictionary = Data.engrams[id]
		var got := pd.learned.has(id)
		var can := pd.can_learn(id)
		var state := "aprendido" if got else ("disponivel" if can else "bloqueado")
		if _eng_filter != "todos" and state != _eng_filter:
			continue
		var nm1 := str(Data.items[id].name) if Data.items.has(id) else str(Data.structures[id].name)
		if _eng_q != "" and not nm1.to_lower().contains(_eng_q):
			continue
		if shown >= _eng_limit:
			lv.add_child(UIKit.button("Mostrar mais engramas", func():
				_eng_limit += 30
				hud._refresh_inv(), Vector2(0, 46), 18, true))
			break
		if int(e.lvl) != last_lvl:
			last_lvl = int(e.lvl)
			lv.add_child(UIKit.label("— Nível %d —" % last_lvl, 18, UIKit.C_DIM))
		shown += 1
		var nm := str(Data.items[id].name) if Data.items.has(id) else str(Data.structures[id].name)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(UIKit.icon_rect(str(id), 48))
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var colr := UIKit.C_GOOD if got else (UIKit.C_TXT if can else UIKit.C_DIM)
		tv.add_child(UIKit.label("%s   (custo %d)" % [nm, int(e.cost)], 20, colr))
		tv.add_child(UIKit.label(_ingredients_text(id), 14, UIKit.C_DIM))
		row.add_child(tv)
		if got:
			row.add_child(UIKit.label("Aprendido", 17, UIKit.C_GOOD))
		else:
			var b := UIKit.button("Aprender" if int(pd.lvl) >= int(e.lvl) else "Nv %d" % int(e.lvl), func():
				hud.world.learn(id)
				hud._refresh_inv(), Vector2(130, 46), 17, can)
			b.disabled = not can
			row.add_child(b)
		lv.add_child(row)
	if shown == 0:
		lv.add_child(UIKit.label("Nenhum engrama neste filtro.", 20, UIKit.C_DIM))
	col.add_child(hud._scroll(lv, "engrams"))

# ---------------------------------------------------------------- painel da estrutura (pendência 91)
func _owner_name(o: int) -> String:
	if o < 0:
		return "Você"
	if hud.world.bots != null:
		for b in hud.world.bots.bots:
			if int(b.id) == o:
				return str(b.name)
	return "Sobrevivente"

## Barrinha no topo da fabricação com a estação mais perto: nome, dono e (fogueira) acender/apagar.
func struct_bar() -> Control:
	var w := hud.world
	var sid := w.nearest_station_sid()
	if sid < 0:
		return null
	var s: Dictionary = w.structures[sid]
	var row := UIKit.panel(Color(0.04, 0.13, 0.19, 0.92))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	var lit := bool(s.get("lit", true))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UIKit.label("%s   Dono: %s" % [str(Data.structures[s.type].name), _owner_name(int(s.get("owner", -1)))], 19, UIKit.C_ACC))
	if s.type == "fogueira":
		info.add_child(UIKit.label("Acesa — pode cozinhar" if lit else "Apagada — não ilumina nem cozinha", 15, UIKit.C_GOOD if lit else UIKit.C_BAD))
	h.add_child(info)
	if s.type == "fogueira":
		h.add_child(UIKit.button("Apagar" if lit else "Acender", func():
			w.set_lit(sid, not lit)
			hud._refresh_inv(), Vector2(130, 44), 17, not lit))
	return row

# ---------------------------------------------------------------- latitude e longitude no mapa (pendência 95)
## Coordenadas como no ARK: 0 a 100 dentro da ilha onde a posição está (lat = norte/sul, lon = leste/oeste).
static func coords(pos: Vector3) -> Dictionary:
	for b in WorldGen.ISLAND_BOXES:
		var x0 := float(b[1])
		var z0 := float(b[2])
		var w := float(b[3])
		var h := float(b[4])
		if pos.x >= x0 and pos.x <= x0 + w and pos.z >= z0 and pos.z <= z0 + h:
			var g: Array = WorldGen.GEO.get(str(b[0]), [x0, w / 100.0, z0, h / 100.0])
			return {"island": str(b[0]), "lat": clampf((pos.z - float(g[2])) / float(g[3]), 0.0, 100.0), "lon": clampf((pos.x - float(g[0])) / float(g[1]), 0.0, 100.0)}
	return {"island": "Mar aberto", "lat": pos.z / WorldGen.WORLD * 100.0, "lon": pos.x / WorldGen.WORLD * 100.0}

static func coords_text(pos: Vector3) -> String:
	var c := coords(pos)
	return "Lat %.1f  Lon %.1f  (%s)" % [float(c.lat), float(c.lon), str(c.island)]

## Desenha "Você: Lat/Lon" no canto do mapa e, se houver toque, o ponto tocado com a latitude e longitude dele.
static func draw_coords(c: Control, me: Vector3, tap: Vector3, to_px: Callable) -> void:
	var f := ThemeDB.fallback_font
	var txt := "Você: " + coords_text(me)
	c.draw_rect(Rect2(Vector2(8, c.size.y - 40), Vector2(f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 16, 32)), Color(0, 0, 0, 0.6))
	c.draw_string(f, Vector2(16, c.size.y - 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.9, 0.4))
	if tap.x >= 0.0:
		var q: Vector2 = to_px.call(tap)
		c.draw_line(q + Vector2(-9, 0), q + Vector2(9, 0), Color(1, 0.3, 0.3), 2.0)
		c.draw_line(q + Vector2(0, -9), q + Vector2(0, 9), Color(1, 0.3, 0.3), 2.0)
		var t2 := coords_text(tap)
		var wv := f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 12
		var pos2 := Vector2(clampf(q.x + 10, 4, c.size.x - wv - 4), clampf(q.y - 30, 4, c.size.y - 30))
		c.draw_rect(Rect2(pos2, Vector2(wv, 26)), Color(0, 0, 0, 0.7))
		c.draw_string(f, pos2 + Vector2(6, 19), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.6, 0.6))

# ---------------------------------------------------------------- inventário da criatura nocauteada (pendência 93)
func build_ko_inventory(box: VBoxContainer, c: Creature) -> void:
	var w := hud.world
	var pd := hud.pd
	var low := float(c.torpor) < float(c.torpor_max) * 0.4
	box.add_child(UIKit.label("Inventário de %s" % str(c.def.name), 26, UIKit.C_ACC))
	var tb := ProgressBar.new()
	tb.max_value = float(c.torpor_max)
	tb.value = float(c.torpor)
	tb.show_percentage = false
	tb.custom_minimum_size = Vector2(0, 22)
	var fl := StyleBoxFlat.new()
	fl.bg_color = Color(0.9, 0.25, 0.25) if low else Color(0.45, 0.4, 0.95)
	fl.set_corner_radius_all(6)
	tb.add_theme_stylebox_override("fill", fl)
	box.add_child(tb)
	box.add_child(UIKit.label("Torpor %d/%d%s" % [int(c.torpor), int(c.torpor_max), "   ACORDANDO: coloque narcobagas!" if low else ""], 17, UIKit.C_BAD if low else UIKit.C_DIM))
	box.add_child(UIKit.label("Ela come sozinha o que está aqui dentro (comida no ritmo da espécie; narcobagas quando o torpor cai). Você também pode Forçar na hora.", 15, UIKit.C_DIM))
	# dentro da criatura
	var inside := false
	if c.inv != null:
		for sl in c.inv.slots:
			if sl.is_empty():
				continue
			inside = true
			var id := str(sl.id)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			row.add_child(UIKit.icon_rect(id, 40))
			var lb := UIKit.label("%s  x%d" % [str(Data.items[id].name), int(sl.n)], 19)
			lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(lb)
			row.add_child(UIKit.button("Retirar", func():
				w.ko_take(c, id)
				hud._refresh_creature(), Vector2(130, 44), 16))
			box.add_child(row)
	if not inside:
		box.add_child(UIKit.label("(vazio)", 16, UIKit.C_DIM))
	# na sua mochila (só o que ela aceita)
	box.add_child(UIKit.label("Sua mochila", 20, UIKit.C_ACC))
	var seen := {}
	var any := false
	for sl3 in pd.inv.slots:
		if sl3.is_empty():
			continue
		var id2 := str(sl3.id)
		if seen.has(id2) or not w.ko_accepts(c, id2):
			continue
		seen[id2] = true
		any = true
		var n := pd.inv.count(id2)
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		row2.add_child(UIKit.icon_rect(id2, 40))
		var lb2 := UIKit.label("%s  x%d" % [str(Data.items[id2].name), n], 19)
		lb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(lb2)
		row2.add_child(UIKit.button("+1", func():
			w.ko_put(c, id2, 1)
			hud._refresh_creature(), Vector2(70, 44), 16))
		row2.add_child(UIKit.button("+10", func():
			w.ko_put(c, id2, 10)
			hud._refresh_creature(), Vector2(80, 44), 16))
		row2.add_child(UIKit.button("Tudo", func():
			w.ko_put(c, id2, 9999)
			hud._refresh_creature(), Vector2(84, 44), 16))
		row2.add_child(UIKit.button("Forçar", func():
			w.ko_force(c, id2)
			hud._refresh_creature(), Vector2(110, 44), 16, true))
		box.add_child(row2)
	if not any:
		box.add_child(UIKit.label("Você não tem nada que %s aceite. Comida: %s. Torpor: narcobagas e narcóticos." % [str(c.def.name), ", ".join(c.def.food.map(func(f): return str(Data.items[f].name)))], 16, UIKit.C_DIM))

# ---------------------------------------------------------------- inventário da criatura domada e botão quando montado
var _mount_btn: Button

func _build_mount_button() -> void:
	_mount_btn = Button.new()
	_mount_btn.text = "Inventário da montaria"
	_mount_btn.focus_mode = Control.FOCUS_NONE
	_mount_btn.position = Vector2(308, 108)
	_mount_btn.custom_minimum_size = Vector2(250, 56)
	_mount_btn.add_theme_font_size_override("font_size", 19)
	for st in ["normal", "hover", "pressed"]:
		_mount_btn.add_theme_stylebox_override(st, UIKit.sb(Color(0.04, 0.16, 0.24, 0.9), 14, UIKit.C_ACC, 3))
	_mount_btn.visible = false
	_mount_btn.pressed.connect(func():
		var m = hud.world.player.mount
		if m != null:
			hud.cur_creature = m
			hud.open("creature")
			hud._refresh_creature())
	hud.root.add_child(_mount_btn)
	var tm := Timer.new()
	tm.wait_time = 0.3
	tm.autostart = true
	tm.timeout.connect(func():
		_mount_btn.visible = hud.world.player.mount != null and hud.cur_panel == "")
	hud.root.add_child(tm)

func build_storage(box: VBoxContainer, c: Creature) -> void:
	var w := hud.world
	var pd := hud.pd
	var inv := w.creature_inv(c)
	box.add_child(UIKit.label("Inventário de %s   Peso %d/%d" % [c.cname, int(inv.weight()), c.carry()], 24, UIKit.C_ACC))
	var inside := false
	for sl in inv.slots:
		if sl.is_empty():
			continue
		inside = true
		var id := str(sl.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(UIKit.icon_rect(id, 40))
		var lb := UIKit.label("%s  x%d" % [str(Data.items[id].name), int(sl.n)], 19)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lb)
		row.add_child(UIKit.button("Pegar", func():
			w.ko_take(c, id)
			hud._refresh_creature(), Vector2(110, 44), 16))
		box.add_child(row)
	if not inside:
		box.add_child(UIKit.label("(vazio)", 16, UIKit.C_DIM))
	box.add_child(UIKit.label("Sua mochila", 20, UIKit.C_ACC))
	var seen := {}
	var shown := 0
	for sl2 in pd.inv.slots:
		if sl2.is_empty():
			continue
		var id2 := str(sl2.id)
		if seen.has(id2):
			continue
		seen[id2] = true
		if shown >= 14:
			box.add_child(UIKit.label("(mais itens na mochila; guarde alguns para ver o resto)", 15, UIKit.C_DIM))
			break
		shown += 1
		var n := pd.inv.count(id2)
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		row2.add_child(UIKit.icon_rect(id2, 40))
		var lb2 := UIKit.label("%s  x%d" % [str(Data.items[id2].name), n], 19)
		lb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(lb2)
		row2.add_child(UIKit.button("+1", func():
			w.store_put(c, id2, 1)
			hud._refresh_creature(), Vector2(70, 44), 16))
		row2.add_child(UIKit.button("Tudo", func():
			w.store_put(c, id2, 9999)
			hud._refresh_creature(), Vector2(84, 44), 16))
		box.add_child(row2)
