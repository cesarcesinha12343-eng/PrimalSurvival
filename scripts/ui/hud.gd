class_name HUD
extends CanvasLayer
## HUD no estilo ARK: status, hotbar, bússola, minimapa, notificações, inventário/fabricação/engramas/atributos, doma, mapa, pausa.

signal quit_to_menu

class MapDraw extends Control:
	var hud: HUD
	var full := false
	var tap := Vector3(-1, -1, -1)   # ponto tocado no mapa (mundo), para ver latitude/longitude
	var org := Vector2.ZERO
	var scale_px := 1.0
	func _draw() -> void:
		hud.draw_map(self, full)
	func _gui_input(ev: InputEvent) -> void:
		if not full:
			return
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var w := WorldGen.WORLD
			var q := ((ev as InputEventMouseButton).position - org) / scale_px
			if q.x >= 0.0 and q.y >= 0.0 and q.x <= 1.0 and q.y <= 1.0:
				tap = Vector3(q.x * w, 0, q.y * w)
			else:
				tap = Vector3(-1, -1, -1)
			queue_redraw()

var world: World
var pd: PlayerData
var root: Control
var touch: TouchControls
var panels := {}
var cur_panel := ""
var _bars := {}
var _lvl_label: Label
var _xp_bar: ProgressBar
var _hint_label: Label
var _compass: Label
var _time_label: Label
var _temp_label: Label
var _fps_label: Label
var _prompt: Label
var _toast_box: VBoxContainer
var _hotbar: Container
var _build_bar: HBoxContainer
var _tp: PanelContainer
var _t_name: Label
var _t_info: Label
var _t_hp: ProgressBar
var _t_tor: ProgressBar
var _t_tame: ProgressBar
var _flash: ColorRect
var _full_map: MapDraw
var map_tex: Texture2D
var locked_tex: Texture2D
var sel_slot := -1
var container_cid := -1
var cur_creature: Creature
var _queue_bars: Array = []
var _acc := 0.0
var _name_edit: LineEdit
var _death_btn: Button
var _death_opts: VBoxContainer
var _cre_box: VBoxContainer
var _cre_sc: ScrollContainer
var _cached_inv_sig := ""
var _mt_t := 0.0
var _bag_btn: Button
var _sub: RichTextLabel
var _sub_t := 0.0
var _tab_row: HBoxContainer
var _inv_body: HBoxContainer
var inv_tab := "inv"
var sel_recipe := ""
var _char_view: SubViewportContainer
var _char_rig: Node3D
var _talk_id := -1
var _talk_vb: VBoxContainer
var _talk_line: RichTextLabel
var _talk_edit: LineEdit
var tts_on := true
var _status_panel: Control
var _info_box: Control
var editing := false
var _edit_layer: Control
var _edit_sel := ""
var _handles := {}
var _els := {}
var _el_base := {}
var _moving := -1
var _ticker: PanelContainer
var _ticker_lbl: Label
var _ticker_n := -1
var _ticker_t := 0.0
var _chat_btn: Button
var _cam_btn: Button
var _log_rt: RichTextLabel
var ext: HudExt
var _craft_limit := 24
var _craft_q := ""
var _craft_le: LineEdit
var _inv_cat := ""
var _inv_q := ""
var _inv_btns: Array = []
var _inv_flt_lbl: Label
const MAP_PAD := 48

func setup(w: World) -> void:
	world = w
	pd = w.pd
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_make_map_texture()
	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.05, 0.05, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash)
	_build_status()
	_build_top()
	_build_hotbar()
	call_deferred("_capture_layout")
	_build_target()
	_build_toasts()
	_build_panels()
	ext = HudExt.new()
	ext.setup(self)
	_build_drawer()
	touch = TouchControls.new()
	root.add_child(touch)
	touch.setup(w)
	touch.enabled = GameSession.is_touch()
	w.toast.connect(_on_toast)
	w.stats_changed.connect(_on_stats)
	w.inventory_changed.connect(_on_inventory)
	w.player_died.connect(_on_died)
	w.container_opened.connect(_on_container)
	w.creature_panel.connect(_open_creature)
	w.name_request.connect(_ask_name)
	w.station_used.connect(func(k): _open_inv("craft"))
	w.map_requested.connect(func(): open("map"))
	w.talk_request.connect(_open_talk)
	w.npc_speech.connect(_on_speech)
	w.levelled_up.connect(func(): _on_stats())
	_on_stats()
	_on_inventory()
	if not GameSession.is_touch():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_on_toast("Dica: segure uma fruta e use (E) perto de um Dodô calmo para domesticá-lo. Dinossauros carnívoros precisam de nocaute (clava).", "info")

# ------------------------------------------------------------------ construção da interface
## Carrega uma textura: pelo importador; se o build não importou (só existe o .import), lê o PNG direto; senão devolve null.
func _tex_from(path: String) -> Texture2D:
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null and FileAccess.file_exists(path):
		var im := Image.load_from_file(path)
		if im != null:
			t = ImageTexture.create_from_image(im)
	return t

func _load_locked_tex() -> void:
	locked_tex = _tex_from("res://assets/map/mapa_trancado.png")

func _make_map_texture() -> void:
	_load_locked_tex()
	# o minimapa vem pronto (assets/map/minimap.png, gerado junto com o mundo): abrir é instantâneo
	map_tex = _tex_from("res://assets/map/minimap.png")
	if map_tex != null:
		return
	var n := WorldGen.N
	var img := Image.create(n + MAP_PAD * 2, n + MAP_PAD * 2, false, Image.FORMAT_RGB8)
	img.fill(Color(0.03, 0.12, 0.2))
	var g := world.gen
	for cj in range(0, n, 2):
		for ci in range(0, n, 2):
			var k := cj * n + ci
			var b: int = g.bio[k]
			var c: Color = WorldGen.BIOME_COL[b]
			img.fill_rect(Rect2i(ci + MAP_PAD, cj + MAP_PAD, 2, 2), c)
	map_tex = ImageTexture.create_from_image(img)

func _build_status() -> void:
	# estilo ARK: só SÍMBOLOS pequenos no centro de baixo, que vão esvaziando (sem painel, sem barra, sem número)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = -240
	row.offset_right = 240
	row.offset_top = -62
	row.offset_bottom = -8
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_panel = row
	root.add_child(row)
	# rótulos que o código antigo ainda atualiza (ficam fora da tela)
	_lvl_label = UIKit.label("Nv 1", 18, UIKit.C_ACC)
	_hint_label = UIKit.label("", 14, UIKit.C_GOOD)
	_xp_bar = UIKit.bar(Color(0.95, 0.8, 0.25), Vector2(380, 6))
	for r in [["stam", "Estamina"], ["weight", "Peso"], ["hp", "Vida"], ["o2", "Fôlego"], ["food", "Comida"], ["water", "Água"]]:
		var cell := VBoxContainer.new()
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fillc := IconFill.new().setup(UIKit.icon_tex("st_%s" % str(r[0])), 50.0)
		cell.add_child(fillc)
		var val := UIKit.label("", 13)
		val.visible = false
		cell.add_child(val)
		row.add_child(cell)
		_bars[r[0]] = {"bar": fillc, "val": val, "row": cell}

var _drawer_btn: Button
var _drawer_open := false

func _build_drawer() -> void:
	_drawer_btn = Button.new()
	_drawer_btn.text = "›"
	_drawer_btn.focus_mode = Control.FOCUS_NONE
	_drawer_btn.position = Vector2(0, 250)
	_drawer_btn.custom_minimum_size = Vector2(34, 74)
	_drawer_btn.add_theme_font_size_override("font_size", 40)
	_drawer_btn.add_theme_color_override("font_color", UIKit.C_ACC)
	for st in ["normal", "hover", "pressed"]:
		_drawer_btn.add_theme_stylebox_override(st, UIKit.sb(Color(0.04, 0.16, 0.24, 0.55), 10, Color(0.45, 0.88, 1.0, 0.5), 2))
	_drawer_btn.pressed.connect(func():
		_drawer_open = not _drawer_open
		_apply_drawer())
	root.add_child(_drawer_btn)
	_apply_drawer()

## Gaveta lateral (como o ">" do ARK): Chat, Câmera, Mapa, Tribo, Emotes e Opções ficam escondidos até você abrir.
func _apply_drawer() -> void:
	for n in [_chat_btn, _cam_btn]:
		if n != null:
			n.visible = _drawer_open
	if ext != null and ext._icons != null:
		ext._icons.visible = _drawer_open
		ext._icons.position = Vector2(14, 168)
	_drawer_btn.text = "‹" if _drawer_open else "›"
	_drawer_btn.position = Vector2(386 if _drawer_open else 0, 250)

func _build_top() -> void:
	_bag_btn = Button.new()
	_bag_btn.custom_minimum_size = Vector2(66, 66)
	_bag_btn.position = Vector2(14, 10)
	_bag_btn.focus_mode = Control.FOCUS_NONE
	_bag_btn.add_theme_stylebox_override("normal", UIKit.sb(Color(0.04, 0.16, 0.24, 0.85), 16, UIKit.C_ACC, 3))
	_bag_btn.add_theme_stylebox_override("hover", UIKit.sb(Color(0.08, 0.24, 0.34, 0.9), 16, UIKit.C_ACC, 3))
	_bag_btn.add_theme_stylebox_override("pressed", UIKit.sb(Color(0.1, 0.3, 0.42, 0.95), 16, UIKit.C_ACC, 3))
	var ic := UIKit.icon_rect("ui_pack", 56)
	ic.position = Vector2(5, 5)
	_bag_btn.add_child(ic)
	_bag_btn.pressed.connect(func(): _toggle_inv())
	root.add_child(_bag_btn)
	_chat_btn = UIKit.button("Chat", func(): open("log") if cur_panel != "log" else close(), Vector2(92, 88), 20)
	_chat_btn.position = Vector2(14, 90)
	_chat_btn.add_theme_stylebox_override("normal", UIKit.sb(Color(0.04, 0.16, 0.24, 0.85), 16, UIKit.C_ACC, 3))
	root.add_child(_chat_btn)
	_ticker = UIKit.panel(Color(0.04, 0.03, 0.1, 0.62))
	_ticker.position = Vector2(14, 420)
	_ticker.custom_minimum_size = Vector2(300, 0)
	_ticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticker.visible = false
	_ticker_lbl = UIKit.label("", 16, Color(0.84, 0.72, 1.0))
	_ticker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticker_lbl.custom_minimum_size = Vector2(300, 0)
	_ticker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticker.add_child(_ticker_lbl)
	root.add_child(_ticker)
	_cam_btn = UIKit.button("Câmera", func(): world.player.toggle_view(), Vector2(92, 88), 17)
	_cam_btn.position = Vector2(112, 90)
	_cam_btn.add_theme_stylebox_override("normal", UIKit.sb(Color(0.04, 0.16, 0.24, 0.85), 16, UIKit.C_ACC, 3))
	root.add_child(_cam_btn)
	_compass = UIKit.label("N 000", 22, UIKit.C_TXT, HORIZONTAL_ALIGNMENT_CENTER)
	_compass.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_compass.offset_top = 8
	_compass.custom_minimum_size = Vector2(200, 0)
	root.add_child(_compass)
	var tr := VBoxContainer.new()
	tr.anchor_left = 0.5
	tr.anchor_right = 0.5
	tr.offset_left = -150
	tr.offset_right = 150
	tr.offset_top = 36
	tr.add_theme_constant_override("separation", 2)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_box = tr
	root.add_child(tr)
	_time_label = UIKit.label("Dia 1  07:00", 18, UIKit.C_TXT, HORIZONTAL_ALIGNMENT_CENTER)
	tr.add_child(_time_label)
	_temp_label = UIKit.label("37.0 °C", 16, UIKit.C_TXT, HORIZONTAL_ALIGNMENT_CENTER)
	tr.add_child(_temp_label)
	_fps_label = UIKit.label("", 13, UIKit.C_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	tr.add_child(_fps_label)

# ------------------------------------------------------------------ personalização do HUD
func _srect(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size * c.scale)

func _layout() -> Dictionary:
	return GameSession.settings.hud_layout

func _capture_layout() -> void:
	_els = {"mochila": _bag_btn, "chat": _chat_btn, "camera": _cam_btn, "status": _status_panel, "hotbar": _hotbar, "relogio": _info_box, "bussola": _compass}
	for n in _els:
		var c: Control = _els[n]
		_el_base[n] = c.position
		c.pivot_offset = c.size * 0.5
	touch.layout = _layout()
	_apply_layout()

func _apply_layout() -> void:
	for n in _els:
		var c: Control = _els[n]
		var l: Dictionary = _layout().get(n, {})
		c.position = _el_base[n] + Vector2(float(l.get("x", 0.0)), float(l.get("y", 0.0)))
		var sc := float(l.get("s", 1.0))
		c.scale = Vector2(sc, sc)

func _all_names() -> Array:
	var a: Array = _els.keys()
	a.append_array(["analogico", "atk", "jump", "use", "crouch", "ammo"])
	return a

func _label_of(n: String) -> String:
	var names := {"mochila": "Mochila", "chat": "Chat", "camera": "Câmera", "status": "Barras de status", "hotbar": "Barra de atalhos", "relogio": "Hora/temperatura", "bussola": "Bússola"}
	return str(names.get(n, TouchControls.NAMES.get(n, n)))

func _el_rect(n: String) -> Rect2:
	if _els.has(n):
		return _srect(_els[n])
	return touch.rect_of(n)

func _start_edit() -> void:
	close()
	if _els.is_empty():
		_capture_layout()
	editing = true
	touch.edit_mode = true
	touch.enabled = false
	touch.release_all()
	_edit_layer = Control.new()
	_edit_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edit_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_edit_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edit_layer.add_child(dim)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_top = 130
	bar.offset_left = -430
	bar.offset_right = 430
	_edit_layer.add_child(bar)
	bar.add_child(UIKit.label("Arraste os elementos. Toque num para escolhê-lo:", 18, UIKit.C_TXT))
	bar.add_child(UIKit.button("Menor", func(): _scale_sel(-0.1), Vector2(110, 50), 19))
	bar.add_child(UIKit.button("Maior", func(): _scale_sel(0.1), Vector2(110, 50), 19))
	bar.add_child(UIKit.button("Restaurar", func():
		_layout().clear()
		_apply_layout()
		_sync_handles(), Vector2(130, 50), 19))
	bar.add_child(UIKit.button("Salvar e sair", _end_edit, Vector2(170, 50), 19, true))
	_handles.clear()
	for n in _all_names():
		_make_handle(n)

func _make_handle(n: String) -> void:
	var h := Panel.new()
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var lab := UIKit.label(_label_of(n), 15, Color(1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	lab.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lab.grow_vertical = Control.GROW_DIRECTION_BOTH
	h.add_child(lab)
	h.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_edit_sel = n
			_sync_handles()
		elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_edit_sel = n
			_move_el(n, ev.relative))
	_edit_layer.add_child(h)
	_handles[n] = h
	_sync_handles()

func _sync_handles() -> void:
	for n in _handles:
		var h: Panel = _handles[n]
		var r := _el_rect(n)
		h.position = r.position
		h.size = r.size
		var sel: bool = n == _edit_sel
		h.add_theme_stylebox_override("panel", UIKit.sb(Color(0.3, 0.8, 1.0, 0.28 if sel else 0.08), 10, Color(1, 0.9, 0.3) if sel else UIKit.C_ACC, 4 if sel else 2))
	touch.queue_redraw()

func _entry(n: String) -> Dictionary:
	var lay := _layout()
	if not lay.has(n):
		lay[n] = {"x": 0.0, "y": 0.0, "s": 1.0}
	return lay[n]

func _move_el(n: String, d: Vector2) -> void:
	var e := _entry(n)
	e.x = float(e.x) + d.x
	e.y = float(e.y) + d.y
	if _els.has(n):
		(_els[n] as Control).position += d
	_sync_handles()

func _scale_sel(ds: float) -> void:
	if _edit_sel == "":
		return
	var e := _entry(_edit_sel)
	e.s = clampf(float(e.s) + ds, 0.6, 1.9)
	_apply_layout()
	_sync_handles()

func _end_edit() -> void:
	editing = false
	touch.edit_mode = false
	touch.enabled = GameSession.is_touch()
	GameSession.save_settings()
	if _edit_layer != null:
		_edit_layer.queue_free()
		_edit_layer = null
	_handles.clear()
	touch.queue_redraw()

func _toggle_inv() -> void:
	if cur_panel == "inv":
		close()
	else:
		_open_inv(inv_tab)

func _build_hotbar() -> void:
	# estilo ARK: grade 5 x 2 no canto inferior direito
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	g.anchor_left = 1.0
	g.anchor_right = 1.0
	g.anchor_top = 1.0
	g.anchor_bottom = 1.0
	g.offset_left = -296
	g.offset_right = -6
	g.offset_top = -126
	g.offset_bottom = -6
	_hotbar = g
	root.add_child(_hotbar)
	_prompt = UIKit.label("", 24, UIKit.C_ACC, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -400
	_prompt.offset_right = 400
	_prompt.offset_top = -138
	_prompt.offset_bottom = -98
	root.add_child(_prompt)
	_build_bar = HBoxContainer.new()
	_build_bar.add_theme_constant_override("separation", 10)
	_build_bar.anchor_left = 0.5
	_build_bar.anchor_right = 0.5
	_build_bar.anchor_top = 1.0
	_build_bar.anchor_bottom = 1.0
	_build_bar.offset_left = -240
	_build_bar.offset_right = 240
	_build_bar.offset_top = -216
	_build_bar.offset_bottom = -156
	_build_bar.visible = false
	root.add_child(_build_bar)
	_build_bar.add_child(UIKit.button("Construir", func(): world.confirm_build(), Vector2(150, 56), 22, true))
	_build_bar.add_child(UIKit.button("Girar", func(): world.rotate_build(), Vector2(130, 56), 22))
	_build_bar.add_child(UIKit.button("Cancelar", func(): world.cancel_build(), Vector2(150, 56), 22))
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.add_theme_font_size_override("normal_font_size", 24)
	_sub.add_theme_color_override("default_color", Color(1, 1, 1))
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_sub.add_theme_constant_override("outline_size", 6)
	_sub.anchor_left = 0.5
	_sub.anchor_right = 0.5
	_sub.anchor_top = 1.0
	_sub.anchor_bottom = 1.0
	_sub.offset_left = -440
	_sub.offset_right = 440
	_sub.offset_top = -230
	_sub.offset_bottom = -150
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.visible = false
	root.add_child(_sub)
	var cross := UIKit.label("+", 30, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)

func _build_target() -> void:
	_tp = UIKit.panel(Color(0.02, 0.08, 0.12, 0.78))
	_tp.anchor_left = 0.5
	_tp.anchor_right = 0.5
	_tp.offset_left = -190
	_tp.offset_right = 190
	_tp.offset_top = 52
	_tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tp.visible = false
	root.add_child(_tp)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_tp.add_child(vb)
	_t_name = UIKit.label("", 24, UIKit.C_TXT, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_t_name)
	_t_info = UIKit.label("", 16, UIKit.C_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_t_info)
	_t_hp = UIKit.bar(Color(0.9, 0.2, 0.2), Vector2(340, 12))
	vb.add_child(_t_hp)
	_t_tor = UIKit.bar(Color(0.65, 0.35, 0.9), Vector2(340, 12))
	vb.add_child(_t_tor)
	_t_tame = UIKit.bar(Color(0.4, 0.9, 0.5), Vector2(340, 12))
	vb.add_child(_t_tame)

func _build_toasts() -> void:
	_toast_box = VBoxContainer.new()
	_toast_box.anchor_left = 1.0
	_toast_box.anchor_right = 1.0
	_toast_box.anchor_top = 0.0
	_toast_box.offset_left = -400   # avisos no canto direito, como no ARK
	_toast_box.offset_right = -10
	_toast_box.offset_top = 10
	_toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toast_box.add_theme_constant_override("separation", 4)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_box)

func _new_panel(nm: String, margin: int = 30) -> VBoxContainer:
	var p := UIKit.panel(Color(0.02, 0.08, 0.12, 0.95))
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, margin)
	p.visible = false
	root.add_child(p)
	panels[nm] = p
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	return vb

func _build_panels() -> void:
	var inv_vb := _new_panel("inv", 20)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 8)
	inv_vb.add_child(_tab_row)
	_inv_body = HBoxContainer.new()
	_inv_body.add_theme_constant_override("separation", 18)
	_inv_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_vb.add_child(_inv_body)
	_make_char_view()
	var cv := _new_panel("creature", 90)
	_cre_sc = ScrollContainer.new()
	_cre_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cre_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cre_sc.scroll_deadzone = 18
	cv.add_child(_cre_sc)
	_cre_box = VBoxContainer.new()
	_cre_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cre_box.add_theme_constant_override("separation", 8)
	_cre_sc.add_child(_cre_box)
	var mv := _new_panel("map", 40)
	var mh := HBoxContainer.new()
	mh.add_child(UIKit.label("Mapa da ilha", 30, UIKit.C_ACC))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mh.add_child(sp2)
	mh.add_child(UIKit.label("Verde: domados   Rosa: tribo   Ciano: suprimentos   Branco: obelisco   Laranja: cama", 16, UIKit.C_DIM))
	mh.add_child(UIKit.button("Fechar", close, Vector2(140, 50), 20))
	mv.add_child(mh)
	_full_map = MapDraw.new()
	_full_map.hud = self
	_full_map.full = true
	_full_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_full_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_child(_full_map)
	var nv := _new_panel("name", 240)
	nv.add_child(UIKit.label("Dê um nome ao seu companheiro", 30, UIKit.C_ACC))
	_name_edit = LineEdit.new()
	_name_edit.max_length = 18
	_name_edit.custom_minimum_size = Vector2(0, 60)
	_name_edit.add_theme_font_size_override("font_size", 26)
	nv.add_child(_name_edit)
	nv.add_child(UIKit.button("Confirmar", func():
		if cur_creature != null:
			world.rename_creature(cur_creature, _name_edit.text if _name_edit.text.strip_edges() != "" else str(cur_creature.def.name))
		close(), Vector2(0, 60), 24, true))
	var dv := _new_panel("death", 200)
	dv.add_child(UIKit.label("VOCÊ MORREU", 54, UIKit.C_BAD, HORIZONTAL_ALIGNMENT_CENTER))
	dv.add_child(UIKit.label("Sua mochila ficou onde você caiu. Recupere seus itens!", 22, UIKit.C_TXT, HORIZONTAL_ALIGNMENT_CENTER))
	dv.add_child(UIKit.label("Escolha onde renascer:", 24, UIKit.C_ACC, HORIZONTAL_ALIGNMENT_CENTER))
	_death_opts = VBoxContainer.new()
	_death_opts.add_theme_constant_override("separation", 8)
	dv.add_child(_death_opts)
	_death_btn = Button.new()   # (mantido só para o bloqueio de 2,5 s depois de morrer)
	_death_btn.visible = false
	dv.add_child(_death_btn)
	var lv := _new_panel("log", 50)
	var lh := HBoxContainer.new()
	lh.add_child(UIKit.label("Chat — pensamentos e ações da sobrevivente", 28, UIKit.C_ACC))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh.add_child(lsp)
	lh.add_child(UIKit.button("Fechar", close, Vector2(140, 50), 20))
	lv.add_child(lh)
	_log_rt = RichTextLabel.new()
	_log_rt.bbcode_enabled = true
	_log_rt.scroll_following = true
	_log_rt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_rt.add_theme_font_size_override("normal_font_size", 22)
	var qr := HFlowContainer.new()
	qr.add_theme_constant_override("h_separation", 8)
	for ph in ["Vem aqui logo!", "O que você está fazendo?", "Calma, sem pressa", "Você sabe que está num jogo?"]:
		var t: String = ph
		qr.add_child(UIKit.button(t, func(): _send_remote(t), Vector2(0, 46), 17))
	lv.add_child(qr)
	var er2 := HBoxContainer.new()
	er2.add_theme_constant_override("separation", 8)
	var le := LineEdit.new()
	le.placeholder_text = "Escreva para a Lúcia (ela escuta de longe): ex. vem aqui logo"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size = Vector2(0, 50)
	le.add_theme_font_size_override("font_size", 20)
	le.text_submitted.connect(func(t): _send_remote(t); le.text = "")
	_kb(le)
	er2.add_child(le)
	er2.add_child(UIKit.button("Enviar", func(): _send_remote(le.text); le.text = "", Vector2(130, 50), 20, true))
	lv.add_child(er2)
	lv.add_child(_log_rt)
	# conversa com sobreviventes: folha na parte de baixo (o mundo continua visível)
	_talk_vb = _new_panel("talk", 14)
	var tp: PanelContainer = panels["talk"]
	tp.anchor_top = 0.5
	tp.offset_top = 0
	tp.offset_left = 120
	tp.offset_right = -120
	tp.offset_bottom = -14
	tp.add_theme_stylebox_override("panel", UIKit.sb(Color(0.02, 0.08, 0.12, 0.9), 14))

func _make_char_view() -> void:
	_char_view = SubViewportContainer.new()
	_char_view.stretch = true
	_char_view.custom_minimum_size = Vector2(240, 320)
	_char_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = Vector2i(240, 320)
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_char_view.add_child(vp)
	_char_rig = GlbHuman.build_or_old(0, false)
	vp.add_child(_char_rig)
	var cam := Camera3D.new()
	cam.fov = 28.0
	cam.position = Vector3(0, 1.0, 3.6)
	vp.add_child(cam)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.9, 1.0)
	e.ambient_light_energy = 0.8
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	vp.add_child(sun)

# ------------------------------------------------------------------ painéis
func _toggle(nm: String) -> void:
	if cur_panel == nm:
		close()
	else:
		open(nm)

func open(nm: String) -> void:
	if world.dead and nm != "death":
		return
	_hide_all()
	cur_panel = nm
	panels[nm].visible = true
	if nm in ["inv", "craft", "engrams", "profile", "options"] and get_parent() != null and get_parent().has_method("set_world_render"):
		get_parent().set_world_render(false)
	if ext != null and ext._icons != null:
		ext._icons.visible = false   # os ícones de ação não ficam por cima das telas
	world.player.input_enabled = false
	touch.release_all()
	touch.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	match nm:
		"inv": _refresh_inv()
		"map": _full_map.queue_redraw()
		"tribe": ext.refresh_tribe()
		"log":
			_log_count = -1
			_refresh_log()

func _hide_all() -> void:
	for k in panels:
		panels[k].visible = false
	if get_parent() != null and get_parent().has_method("set_world_render"):
		get_parent().set_world_render(true)
	if ext != null and ext._icons != null:
		ext._icons.visible = true
	get_tree().paused = false

func close() -> void:
	var was := cur_panel
	_hide_all()
	cur_panel = ""
	if was == "inv" and container_cid >= 0:
		world.close_container(container_cid)
	if was == "talk" and world.bots != null:
		world.bots.end_talk(_talk_id)
	container_cid = -1
	world.player.input_enabled = not world.dead
	touch.enabled = GameSession.is_touch()
	if not GameSession.is_touch():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _open_inv(tab: String) -> void:
	inv_tab = tab if tab in ["inv", "craft", "engrams", "profile", "options"] else "inv"
	container_cid = -1
	open("inv")

func _on_container(cid: int) -> void:
	container_cid = cid
	inv_tab = "inv"
	open("inv")

func _open_creature(c: Creature) -> void:
	cur_creature = c
	open("creature")
	_refresh_creature()

func _refresh_creature() -> void:
	var keep := _cre_sc.scroll_vertical   # a tela se refaz a cada 0,5 s: mantém a rolagem onde você estava
	_refresh_creature_body()
	_cre_sc.set_deferred("scroll_vertical", keep)

func _refresh_creature_body() -> void:
	var c := cur_creature
	for ch in _cre_box.get_children():
		ch.queue_free()
	if c == null:
		return
	var nm := (c.cname if c.tamed else str(c.def.name))
	_cre_box.add_child(UIKit.label("%s   Nv %d%s" % [nm, c.level, " (+%d)" % c.bonus if c.bonus > 0 else ""], 36, UIKit.C_ACC))
	if c.tamed or c.state != Creature.S.KO:   # nocauteada: tela enxuta, o que importa é o inventário dela
		_cre_box.add_child(UIKit.label("%s — %s" % [str(c.def.name), str(c.def.desc)], 18, UIKit.C_DIM))
		var st := "Vida %d/%d    Peso de carga %d    Dano %d    Velocidade %d%%" % [c.hp, c.hp_max, c.carry(), c.dmg(), 100 + c.pts.speed]
		_cre_box.add_child(UIKit.label(st, 20))
		_cre_box.add_child(UIKit.label("Estado: %s" % c.state_name(), 20))
	if not c.tamed:
		var how := "Domesticação passiva: aproxime-se devagar (agachado) e alimente com %s." % ", ".join(c.def.food.map(func(f): return Data.items[f].name))
		if str(c.def.tame) == "ko":
			how = "Domesticação por nocaute: acumule torpor com uma clava até derrubá-la; depois alimente com %s (narcobagas mantêm o torpor)." % ", ".join(c.def.food.map(func(f): return Data.items[f].name))
		if c.state != Creature.S.KO:
			_cre_box.add_child(UIKit.label(how, 19, UIKit.C_TXT))
		_cre_box.add_child(UIKit.label("Domesticação: %d/%d    Torpor: %d/%d" % [c.tame_fed, c.tame_need, c.torpor, c.torpor_max], 20, UIKit.C_GOOD))
		for bar_info in [["Domesticação", float(c.tame_fed) / maxf(1.0, float(c.tame_need)) * 100.0, Color(0.4, 0.85, 0.5)], ["Efetividade %d%%" % int(c.te * 100.0), c.te * 100.0, Color(0.95, 0.8, 0.3)]]:
			_cre_box.add_child(UIKit.label(str(bar_info[0]), 17, UIKit.C_DIM))
			var pb := ProgressBar.new()
			pb.max_value = 100.0
			pb.value = clampf(float(bar_info[1]), 0.0, 100.0)
			pb.show_percentage = false
			pb.custom_minimum_size = Vector2(0, 22)
			var fill := StyleBoxFlat.new()
			fill.bg_color = bar_info[2]
			fill.set_corner_radius_all(6)
			pb.add_theme_stylebox_override("fill", fill)
			_cre_box.add_child(pb)
		if c.state == Creature.S.KO:
			ext.build_ko_inventory(_cre_box, c)
	else:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.add_child(UIKit.button("Seguir", func():
			world.set_follow(c, true)
			_refresh_creature(), Vector2(170, 60), 22, c.mode_follow))
		hb.add_child(UIKit.button("Esperar", func():
			world.set_follow(c, false)
			_refresh_creature(), Vector2(170, 60), 22, not c.mode_follow))
		hb.add_child(UIKit.button("Renomear", func(): _ask_name(c), Vector2(170, 60), 22))
		_cre_box.add_child(hb)
		var hb2 := HBoxContainer.new()
		hb2.add_theme_constant_override("separation", 12)
		var mb := UIKit.button("Montar", func():
			close()
			world.mount(c), Vector2(170, 60), 22, true)
		mb.disabled = not c.can_mount()
		hb2.add_child(mb)
		if bool(c.def.mount) and not c.saddled:
			hb2.add_child(UIKit.label("Precisa de sela (segure-a e use na criatura).", 18, UIKit.C_DIM))
		_cre_box.add_child(hb2)
		ext.build_storage(_cre_box, c)
	_cre_box.add_child(UIKit.button("Fechar", close, Vector2(0, 56), 22))

func _ask_name(c: Creature) -> void:
	cur_creature = c
	_name_edit.text = c.cname
	open("name")

func _on_died() -> void:
	for c in _death_opts.get_children():
		c.queue_free()
	var opt_btns: Array = []
	for o in world.spawn_options():
		var pos: Vector3 = o.pos
		var bt := UIKit.button(str(o.name), func():
			world.respawn(pos)
			close(), Vector2(0, 62), 24, true)
		bt.disabled = true
		_death_opts.add_child(bt)
		opt_btns.append(bt)
	open("death")
	get_tree().create_timer(2.5).timeout.connect(func():
		for bt2 in opt_btns:
			if is_instance_valid(bt2):
				(bt2 as Button).disabled = false)

# ------------------------------------------------------------------ inventário
func _desc(id: String) -> String:
	var d: Dictionary = Data.items[id]
	var t := "%s  |  peso %.1f" % [str(d.cat).capitalize(), d.w]
	if d.has("food"):
		t += "  |  +%d comida, +%d água" % [d.food, d.get("water", 0)]
	if d.has("tool"):
		t += "  |  coleta x%d" % d.power
	if d.has("weapon") and float(d.weapon.dmg) + float(d.weapon.torpor) > 0.0:
		t += "  |  dano %d, torpor %d" % [d.weapon.dmg, d.weapon.torpor]
	if d.has("arrow"):
		t += "  |  dano %d, torpor %d" % [d.arrow.dmg, d.arrow.torpor]
	if d.has("torpor"):
		t += "  |  +%d torpor em criaturas nocauteadas" % d.torpor
	if d.has("armor"):
		t += "  |  defesa %d%%, calor %.1f" % [int(float(d.armor.def) * 100.0), d.armor.warm]
	if d.has("map"):
		t += "  |  use para abrir o mapa"
	return t

func _tab_btn(label: String, key: String) -> Button:
	var b := UIKit.button(label, func():
		inv_tab = key
		container_cid = -1
		_refresh_inv(), Vector2(240, 54), 22, inv_tab == key)
	return b

func _refresh_inv() -> void:
	if _char_view != null and _char_view.get_parent() != null:
		_char_view.get_parent().remove_child(_char_view)
	for c in _tab_row.get_children():
		c.queue_free()
	for c in _inv_body.get_children():
		c.queue_free()
	_queue_bars.clear()
	_tab_row.add_child(_tab_btn("Meu inventário", "inv"))
	_tab_row.add_child(_tab_btn("Craftar", "craft"))
	_tab_row.add_child(_tab_btn("Engramas", "engrams"))
	_tab_row.add_child(_tab_btn("Perfil", "profile"))
	_tab_row.add_child(_tab_btn("Configurações", "options"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_row.add_child(sp)
	_tab_row.add_child(UIKit.button("Fechar", close, Vector2(130, 54), 22))
	match inv_tab:
		"inv": _tab_inventory()
		"craft": _tab_craft()
		"engrams": ext.tab_engrams(_inv_body)
		"profile": _tab_profile()
		"options": _tab_options()

func _swap_slots(a: int, b: int) -> void:
	if a == b:
		return
	pd.inv.swap_or_merge(a, b)
	sel_slot = b
	world.select_slot(pd.sel)
	world.inventory_changed.emit()

func _slot_clicked(i: int) -> void:
	if container_cid >= 0 and world.containers.has(container_cid):
		world.move_item(pd.inv, i, world.containers[container_cid].inv)
	elif _moving >= 0:
		_swap_slots(_moving, i)
		_moving = -1
	else:
		sel_slot = i
	_refresh_inv()

## arrastar e soltar: qualquer slot para qualquer slot (mochila <-> barra de atalhos)
func _dnd(btn: Button, i: int) -> void:
	btn.set_drag_forwarding(
		func(_at):
			if pd.inv.slots[i].is_empty():
				return null
			var pv := UIKit.icon_rect(str(pd.inv.slots[i].id), 72)
			btn.set_drag_preview(pv)
			return {"slot": i},
		func(_at, data): return typeof(data) == TYPE_DICTIONARY and data.has("slot") and int(data.slot) != i,
		func(_at, data):
			_swap_slots(int(data.slot), i)
			_moving = -1
			_refresh_inv())

func _grid(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	return g

var _scroll_pos := {}

## Lista que ROLA com o dedo (mesmo arrastando por cima dos botões) e que NÃO volta ao topo quando a tela é refeita.
func _scroll(child: Control, key: String = "") -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 18
	sc.add_child(child)
	if key != "":
		var pos: int = int(_scroll_pos.get(key, 0))
		if pos > 0:
			sc.set_deferred("scroll_vertical", pos)
		sc.get_v_scroll_bar().value_changed.connect(func(v): _scroll_pos[key] = int(v))
	return sc

func _tab_inventory() -> void:
	# coluna esquerda: mochila + barra de atalhos
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(500, 0)
	left.add_theme_constant_override("separation", 6)
	_inv_body.add_child(left)
	var w := pd.inv.weight()
	left.add_child(UIKit.label("Mochila   %.1f / %.0f kg" % [w, pd.inv.max_weight], 22, UIKit.C_BAD if pd.encumbered() else UIKit.C_ACC))
	var wb := UIKit.bar(Color(0.7, 0.72, 0.8), Vector2(0, 8))
	wb.value = 100.0 * w / pd.inv.max_weight
	left.add_child(wb)
	_inv_btns.clear()
	_build_inv_filter(left)
	var g := _grid(6)
	for i in range(PlayerData.HOT, pd.inv.size):
		var sb_i := UIKit.slot_button(pd.inv.slots[i], 74, i == sel_slot or i == _moving, func(): _slot_clicked(i))
		_dnd(sb_i, i)
		g.add_child(sb_i)
		_inv_btns.append([sb_i, i])
	left.add_child(_scroll(g))
	_apply_inv_filter()
	left.add_child(UIKit.label("Barra de atalhos — arraste os itens ou use Mover. Toque no slot 1 etc. para trocar." if _moving < 0 else "Toque no slot de DESTINO para trocar de lugar (ou no mesmo slot para cancelar).", 16, UIKit.C_GOOD if _moving >= 0 else UIKit.C_DIM))
	var hb := GridContainer.new()   # barra de acesso frequente 5 x 2, como no ARK
	hb.columns = 5
	hb.add_theme_constant_override("h_separation", 6)
	hb.add_theme_constant_override("v_separation", 6)
	for i in PlayerData.HOT:
		var hb_i := UIKit.slot_button(pd.inv.slots[i], 62, i == sel_slot or i == pd.sel or i == _moving, func(): _slot_clicked(i))
		_dnd(hb_i, i)
		hb.add_child(hb_i)
	left.add_child(hb)
	# coluna central: personagem e armaduras
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 4)
	mid.custom_minimum_size = Vector2(380, 0)
	_inv_body.add_child(mid)
	mid.add_child(UIKit.label("Equipamento", 22, UIKit.C_ACC, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var lc := VBoxContainer.new()
	lc.add_theme_constant_override("separation", 6)
	var rc := VBoxContainer.new()
	rc.add_theme_constant_override("separation", 6)
	var names := {"head": "Cabeça", "chest": "Peito", "legs": "Pernas", "feet": "Pés"}
	for pair in [["head", lc], ["chest", lc], ["legs", rc], ["feet", rc]]:
		var sl: String = pair[0]
		var aid: String = str(pd.armor.get(sl, ""))
		var sd := {"id": aid, "n": 1, "d": 0} if aid != "" else {}
		var ab := UIKit.slot_button(sd, 76, false, func():
			if str(pd.armor.get(sl, "")) != "":
				world.unequip(sl)
			_refresh_inv())
		if aid == "":
			ab.text = names[sl]
			ab.add_theme_font_size_override("font_size", 14)
			ab.add_theme_color_override("font_color", UIKit.C_DIM)
		(pair[1] as VBoxContainer).add_child(ab)
	row.add_child(lc)
	_char_view.visible = true
	row.add_child(_char_view)
	row.add_child(rc)
	mid.add_child(row)
	mid.add_child(UIKit.label("Defesa %d%%    Calor +%.1f" % [int(world.armor_def() * 100.0), world.armor_warm()], 19, UIKit.C_GOOD, HORIZONTAL_ALIGNMENT_CENTER))
	mid.add_child(UIKit.label("Toque numa armadura equipada para tirá-la.", 14, UIKit.C_DIM, HORIZONTAL_ALIGNMENT_CENTER))
	# coluna direita: detalhes ou contêiner
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	_inv_body.add_child(right)
	if container_cid >= 0 and world.containers.has(container_cid):
		var c: Dictionary = world.containers[container_cid]
		right.add_child(UIKit.label(str(c.name), 26, UIKit.C_ACC))
		right.add_child(UIKit.label("Toque num item para transferir.", 15, UIKit.C_DIM))
		var cg := _grid(5)
		for i in (c.inv as Inventory).size:
			cg.add_child(UIKit.slot_button(c.inv.slots[i], 70, false, func():
				world.move_item(c.inv, i, pd.inv)
				_refresh_inv()))
		right.add_child(_scroll(cg))
		right.add_child(UIKit.button("Pegar tudo", func():
			for i in (c.inv as Inventory).size:
				world.move_item(c.inv, i, pd.inv)
			_refresh_inv(), Vector2(0, 56), 22, true))
		return
	var s: Dictionary = pd.inv.slots[sel_slot] if sel_slot >= 0 and sel_slot < pd.inv.size else {}
	if s.is_empty():
		right.add_child(UIKit.label("Toque num item para ver detalhes.", 20, UIKit.C_DIM))
		return
	var d: Dictionary = Data.items[s.id]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(UIKit.icon_rect(str(s.id), 96))
	var hv := VBoxContainer.new()
	hv.add_child(UIKit.label(str(d.name), 28, UIKit.C_TXT))
	hv.add_child(UIKit.label("x%d" % int(s.n) if int(d.stack) > 1 else "", 20, UIKit.C_DIM))
	head.add_child(hv)
	right.add_child(head)
	var dl := UIKit.label(_desc(str(s.id)), 16, UIKit.C_DIM)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(dl)
	var ab2 := VBoxContainer.new()
	ab2.add_theme_constant_override("separation", 6)
	if d.has("food"):
		ab2.add_child(UIKit.button("Consumir", func():
			world.use_item(sel_slot)
			_refresh_inv(), Vector2(0, 52), 20, true))
	if d.has("armor"):
		ab2.add_child(UIKit.button("Vestir", func():
			world.equip(sel_slot)
			_refresh_inv(), Vector2(0, 52), 20, true))
	if d.has("map"):
		ab2.add_child(UIKit.button("Abrir mapa", func(): open("map"), Vector2(0, 52), 20, true))
	if sel_slot >= 6 and not d.has("armor"):
		ab2.add_child(UIKit.button("Pôr na mão", func():
			pd.inv.swap_or_merge(sel_slot, pd.sel)
			world.select_slot(pd.sel)
			sel_slot = pd.sel
			_refresh_inv(), Vector2(0, 52), 20))
	elif sel_slot < PlayerData.HOT:
		ab2.add_child(UIKit.button("Equipar na mão", func():
			world.select_slot(sel_slot)
			close(), Vector2(0, 52), 20))
	ab2.add_child(UIKit.button("Mover para outro slot", func():
		_moving = sel_slot
		_refresh_inv(), Vector2(0, 52), 20, true))
	ab2.add_child(UIKit.button("Soltar", func():
		world.drop_item(sel_slot)
		_refresh_inv(), Vector2(0, 52), 20))
	right.add_child(ab2)

# ------------------------------------------------------------------ busca e filtros do inventário (pendência 87)
const INV_CATS := [["Tudo", ""], ["Comida", "comida"], ["Recursos", "recurso"], ["Ferramentas", "ferramenta"], ["Armas", "arma"], ["Armaduras", "armadura"], ["Outros", "_outros"]]

func _item_matches(st: Dictionary) -> bool:
	if st.is_empty():
		return _inv_cat == "" and _inv_q == ""
	var d: Dictionary = Data.items.get(str(st.id), {})
	var cat := str(d.get("cat", ""))
	if _inv_cat == "_outros":
		if cat in ["comida", "recurso", "ferramenta", "arma", "armadura"]:
			return false
	elif _inv_cat != "" and cat != _inv_cat:
		return false
	if _inv_q != "":
		var nm := str(d.get("name", str(st.id))).to_lower()
		if not nm.contains(_inv_q) and not str(st.id).contains(_inv_q):
			return false
	return true

func _apply_inv_filter() -> void:
	var on := _inv_cat != "" or _inv_q != ""
	for e in _inv_btns:
		var b: Button = e[0]
		if is_instance_valid(b):
			b.modulate = Color(1, 1, 1, 1) if (not on or _item_matches(pd.inv.slots[int(e[1])])) else Color(1, 1, 1, 0.22)
	if _inv_flt_lbl != null and is_instance_valid(_inv_flt_lbl):
		var n := 0
		for e in _inv_btns:
			var st: Dictionary = pd.inv.slots[int(e[1])]
			if not st.is_empty() and _item_matches(st):
				n += 1
		_inv_flt_lbl.text = "%d item(ns) encontrado(s)" % n if on else ""

func _build_inv_filter(parent: VBoxContainer) -> void:
	var le := LineEdit.new()
	le.placeholder_text = "Buscar item..."
	le.text = _inv_q
	le.custom_minimum_size = Vector2(0, 46)
	le.add_theme_font_size_override("font_size", 19)
	le.text_changed.connect(func(t: String):
		_inv_q = t.strip_edges().to_lower()
		_apply_inv_filter())
	_kb(le)
	parent.add_child(le)
	var fr := HFlowContainer.new()
	fr.add_theme_constant_override("h_separation", 6)
	fr.add_theme_constant_override("v_separation", 4)
	for c in INV_CATS:
		var key: String = c[1]
		fr.add_child(UIKit.button(str(c[0]), func():
			_inv_cat = key
			_apply_inv_filter(), Vector2(0, 40), 16, _inv_cat == key))
	parent.add_child(fr)
	_inv_flt_lbl = UIKit.label("", 15, UIKit.C_DIM)
	parent.add_child(_inv_flt_lbl)
	parent.add_child(UIKit.button("Soltar tudo do filtro", _drop_filtered, Vector2(0, 40), 16))

## Solta de uma vez todos os itens da mochila (não da barra de atalhos) que combinam com o filtro/busca atual.
func _drop_filtered() -> void:
	if _inv_cat == "" and _inv_q == "":
		_on_toast("Escolha um filtro ou digite uma busca para soltar vários itens.", "info")
		return
	var loot := {}
	for e in _inv_btns:
		var i := int(e[1])
		var st: Dictionary = pd.inv.slots[i]
		if not st.is_empty() and _item_matches(st):
			var tk := pd.inv.take_slot(i)
			loot[tk.id] = int(loot.get(tk.id, 0)) + int(tk.n)
	if loot.is_empty():
		_on_toast("Nenhum item combina com o filtro.", "info")
		return
	world._make_container("bag", "Itens soltos", world.player.global_position + Vector3(sin(world.player.rig.rotation.y), 0, cos(world.player.rig.rotation.y)) * 1.2, loot, 600.0)
	world._refresh_hand()
	world.inventory_changed.emit()
	_refresh_inv()

func _recipe_row_tex(rid: String, size: float) -> TextureRect:
	return UIKit.icon_rect(str(Data.recipe(rid).out.keys()[0]), size)

var _craft_cat := ""

func _count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count_nodes(ch)
	return c

func _tab_craft() -> void:
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(560, 0)
	left.add_theme_constant_override("separation", 6)
	_inv_body.add_child(left)
	left.add_child(UIKit.label("Fabricação (Nv %d)   Pontos de engrama: %d" % [pd.lvl, pd.eng_pts], 22, UIKit.C_ACC))
	var sbar := ext.struct_bar()
	if sbar != null:
		left.add_child(sbar)
	# categorias (pendência 88): filtram a lista de receitas
	var cats := []
	for r0 in Data.recipes:
		var c0 := str(Data.items[str(r0.out.keys()[0])].cat)
		if not cats.has(c0):
			cats.append(c0)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	for cn in [""] + cats:
		var cname: String = cn
		chips.add_child(UIKit.button("Todos" if cname == "" else cname.capitalize(), func():
			_craft_cat = cname
			_craft_limit = 24
			_refresh_inv(), Vector2(0, 44), 17, _craft_cat == cname))
	left.add_child(chips)
	# busca por nome + lista em páginas (antes desenhava centenas de linhas de uma vez e travava)
	_craft_le = LineEdit.new()
	_craft_le.placeholder_text = "Buscar receita ou engrama..."
	_craft_le.text = _craft_q
	_craft_le.custom_minimum_size = Vector2(0, 44)
	_craft_le.add_theme_font_size_override("font_size", 18)
	_craft_le.text_submitted.connect(func(t: String):
		_craft_q = t.strip_edges().to_lower()
		_craft_limit = 24
		_refresh_inv())
	_craft_le.focus_exited.connect(func():
		var t2 := _craft_le.text.strip_edges().to_lower()
		if t2 != _craft_q:
			_craft_q = t2
			_craft_limit = 24
			_refresh_inv())
	_kb(_craft_le)
	left.add_child(_craft_le)
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 6)
	var shown := false
	var n_rows := 0
	var more_rows := false
	for r in Data.recipes:
		if not pd.learned.has(r.id):
			continue
		if _craft_cat != "" and str(Data.items[str(r.out.keys()[0])].cat) != _craft_cat:
			continue
		if _craft_q != "" and not str(Data.items[str(r.out.keys()[0])].name).to_lower().contains(_craft_q):
			continue
		if n_rows >= _craft_limit:
			more_rows = true
			break
		n_rows += 1
		var rid: String = r.id
		if sel_recipe == "":
			sel_recipe = rid
		var out_id: String = r.out.keys()[0]
		var rb := Button.new()
		rb.custom_minimum_size = Vector2(0, 66)
		rb.focus_mode = Control.FOCUS_NONE
		var can := world.can_craft(rid) == ""
		var base := Color(0.08, 0.34, 0.5, 0.95) if rid == sel_recipe else Color(0.05, 0.17, 0.26, 0.95)
		rb.add_theme_stylebox_override("normal", UIKit.sb(base, 10, UIKit.C_ACC if rid == sel_recipe else Color(0.35, 0.82, 1.0, 0.25), 2))
		rb.add_theme_stylebox_override("hover", UIKit.sb(base.lightened(0.1), 10, UIKit.C_ACC))
		rb.add_theme_stylebox_override("pressed", UIKit.sb(base.lightened(0.2), 10, UIKit.C_ACC))
		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 10)
		var ic := UIKit.icon_rect(out_id, 54)
		hb.add_child(ic)
		var nl := UIKit.label("%s%s   Nv %d" % [Data.items[out_id].name, (" x%d" % int(r.out[out_id])) if int(r.out[out_id]) > 1 else "", int(r.level)], 21, UIKit.C_TXT if can else UIKit.C_DIM)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(nl)
		rb.add_child(hb)
		rb.pressed.connect(func():
			sel_recipe = rid
			_refresh_inv())
		lv.add_child(rb)
		shown = true
	if more_rows:
		lv.add_child(UIKit.button("Mostrar mais receitas", func():
			_craft_limit += 30
			_refresh_inv(), Vector2(0, 46), 18, true))
	# engramas ainda não aprendidos (só os próximos que dá para aprender, o resto na aba Engramas)
	var ids := Data.engrams.keys()
	ids.sort_custom(func(a, b): return int(Data.engrams[a].lvl) < int(Data.engrams[b].lvl))
	var header_done := false
	var n_eng := 0
	for id in ids:
		if pd.learned.has(id):
			continue
		if n_eng >= 8:
			lv.add_child(UIKit.label("Mais engramas na aba Engramas.", 16, UIKit.C_DIM))
			break
		var nm0 := str(Data.items[id].name) if Data.items.has(id) else str(Data.structures[id].name)
		if _craft_q != "" and not nm0.to_lower().contains(_craft_q):
			continue
		if _craft_cat != "":
			var ecat := str(Data.items[id].cat) if Data.items.has(id) else "estrutura"
			if ecat != _craft_cat:
				continue
		if not header_done:
			lv.add_child(UIKit.label("Engramas para aprender", 19, UIKit.C_DIM))
			header_done = true
		n_eng += 1
		var e: Dictionary = Data.engrams[id]
		var nm := nm0
		var er := HBoxContainer.new()
		er.add_theme_constant_override("separation", 8)
		er.add_child(UIKit.icon_rect(id if Data.items.has(id) else id, 44))
		var el := UIKit.label("%s  (Nv %d, custo %d)" % [nm, e.lvl, e.cost], 17, UIKit.C_TXT)
		el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		er.add_child(el)
		var lb := UIKit.button("Aprender", func():
			world.learn(id)
			_refresh_inv(), Vector2(130, 44), 17, true)
		lb.disabled = not pd.can_learn(id)
		er.add_child(lb)
		lv.add_child(er)
	left.add_child(_scroll(lv, "craft"))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	_inv_body.add_child(right)
	var r: Dictionary = Data.recipe(sel_recipe)
	if r.is_empty() or not pd.learned.has(sel_recipe):
		right.add_child(UIKit.label("Selecione um item para ver os ingredientes.", 20, UIKit.C_DIM))
	else:
		var out_id2: String = r.out.keys()[0]
		var hh := HBoxContainer.new()
		hh.add_theme_constant_override("separation", 14)
		hh.add_child(UIKit.icon_rect(out_id2, 110))
		var hv := VBoxContainer.new()
		hv.add_child(UIKit.label(str(Data.items[out_id2].name), 30, UIKit.C_TXT))
		hv.add_child(UIKit.label("Tempo: %ds   Nv %d" % [int(r.time / pd.craft_mul()), r.level], 17, UIKit.C_DIM))
		if str(r.station) != "":
			hv.add_child(UIKit.label("Precisa de: %s" % ("Fogueira" if r.station == "fogueira" else "Bancada"), 17, Color(0.95, 0.8, 0.45)))
		hh.add_child(hv)
		right.add_child(hh)
		var dl := UIKit.label(_desc(out_id2), 15, UIKit.C_DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(dl)
		right.add_child(UIKit.label("Ingredientes", 20, UIKit.C_ACC))
		for k in r["in"]:
			var have := pd.inv.count(k)
			var need := int(r["in"][k])
			var ir := HBoxContainer.new()
			ir.add_theme_constant_override("separation", 10)
			ir.add_child(UIKit.icon_rect(str(k), 46))
			ir.add_child(UIKit.label("%s   %d / %d" % [Data.items[k].name, have, need], 20, UIKit.C_GOOD if have >= need else UIKit.C_BAD))
			right.add_child(ir)
		var bb := UIKit.button("Fabricar", func():
			world.craft(sel_recipe)
			_refresh_inv(), Vector2(0, 62), 24, true)
		bb.disabled = world.can_craft(sel_recipe) != ""
		right.add_child(bb)
		if world.can_craft(sel_recipe) != "":
			right.add_child(UIKit.label(world.can_craft(sel_recipe), 16, UIKit.C_BAD))
	if not world.queue.is_empty():
		right.add_child(UIKit.label("Fila de fabricação", 20, UIKit.C_ACC))
		for i in world.queue.size():
			var q: Dictionary = world.queue[i]
			var qr := HBoxContainer.new()
			qr.add_theme_constant_override("separation", 8)
			qr.add_child(UIKit.icon_rect(str(Data.recipe(q.id).out.keys()[0]), 40))
			var pb := UIKit.bar(UIKit.C_ACC, Vector2(200, 14))
			qr.add_child(pb)
			_queue_bars.append(pb)
			var idx := i
			qr.add_child(UIKit.button("X", func():
				world.cancel_craft(idx)
				_refresh_inv(), Vector2(50, 44), 18))
			right.add_child(qr)

func _tab_profile() -> void:
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(760, 0)
	left.add_theme_constant_override("separation", 8)
	_inv_body.add_child(left)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	_fill_attr(vb)
	left.add_child(_scroll(vb))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_body.add_child(right)
	right.add_child(UIKit.label("Sobrevivente: %s" % pd.pname, 24, UIKit.C_ACC))
	right.add_child(UIKit.label("Criaturas domadas: %d    Abates: %d" % [pd.tames, pd.kills], 19))
	# escolha de pele (pendência 18): vale ao entrar de novo no mundo
	right.add_child(UIKit.label("Pele do seu personagem", 20, UIKit.C_ACC))
	var skin_row := HBoxContainer.new()
	skin_row.add_theme_constant_override("separation", 10)
	var cur_light: bool = bool(GameSession.settings.get("skin_light", false))
	for opt in [["Pele clara", true], ["Pele escura", false]]:
		var is_light: bool = opt[1]
		skin_row.add_child(UIKit.button(str(opt[0]), func():
			GameSession.settings.skin_light = is_light
			GameSession.save_settings()
			_on_toast("Pele salva. Ela muda quando você entrar de novo no mundo.", "info")
			_refresh_inv(), Vector2(200, 52), 20, cur_light == is_light))
	right.add_child(skin_row)
	right.add_child(UIKit.label("Suba de nível para ganhar pontos de atributo e de engrama.", 16, UIKit.C_DIM))

func _tab_options() -> void:
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(860, 0)
	left.add_theme_constant_override("separation", 10)
	_inv_body.add_child(left)
	left.add_child(_scroll(UIKit.settings_box(func(): world.sky.sun.shadow_enabled = bool(GameSession.settings.shadows))))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	_inv_body.add_child(right)
	right.add_child(UIKit.button("Salvar jogo", func(): world.save_game(), Vector2(0, 62), 24, true))
	right.add_child(UIKit.button("Personalizar HUD (mover/redimensionar)", _start_edit, Vector2(0, 62), 19))
	var tb := UIKit.button("Voz dos sobreviventes: %s" % ("LIGADA" if tts_on else "DESLIGADA"), func():
		tts_on = not tts_on
		_refresh_inv(), Vector2(0, 62), 20)
	right.add_child(tb)
	right.add_child(UIKit.button("Salvar e voltar ao menu", func(): quit_to_menu.emit(), Vector2(0, 62), 22))

func _fill_attr(vb: VBoxContainer) -> void:
	vb.add_child(UIKit.label("Nível %d    XP %d/%d    Pontos de atributo: %d" % [pd.lvl, pd.xp, Data.xp_needed(pd.lvl), pd.stat_pts], 22, UIKit.C_ACC))
	var xpb := UIKit.bar(Color(0.45, 0.88, 1.0), Vector2(0, 14))
	xpb.max_value = float(Data.xp_needed(pd.lvl))
	xpb.value = float(pd.xp)
	vb.add_child(xpb)
	vb.add_child(UIKit.label("Pontos de engrama: %d    Para o próximo nível: %d XP" % [pd.eng_pts, Data.xp_needed(pd.lvl) - pd.xp], 17, UIKit.C_DIM))
	var vals := {"hp": "%d" % pd.max_hp(), "stam": "%d" % pd.max_stam(), "o2": "%d" % pd.max_o2(), "food": "%d" % pd.max_food(), "water": "%d" % pd.max_water(),
		"weight": "%d kg" % pd.weight_cap(), "melee": "%d%%" % (pd.melee_mul() * 100.0), "speed": "%d%%" % (pd.speed_mul() * 100.0), "fort": "%d" % pd.fort(), "craft": "%d%%" % (pd.craft_mul() * 100.0)}
	for k in PlayerData.STAT_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := UIKit.label("%s   %s   (+%d)" % [PlayerData.STAT_NAMES[k], vals[k], pd.alloc[k]], 21)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var kk: String = k
		var b := UIKit.button("+", func():
			world.alloc_stat(kk)
			_refresh_inv(), Vector2(70, 48), 24, true)
		b.disabled = pd.stat_pts <= 0
		row.add_child(b)
		vb.add_child(row)

# ------------------------------------------------------------------ conversa com sobreviventes
var _log_count := -1

## Android: abre/fecha o teclado virtual de verdade ao tocar no campo de texto.
func _kb(le: LineEdit) -> void:
	le.virtual_keyboard_enabled = true
	le.focus_entered.connect(func():
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_show(le.text, Rect2(le.get_global_rect()), DisplayServer.KEYBOARD_TYPE_DEFAULT, 240, le.text.length(), le.text.length()))
	le.focus_exited.connect(func():
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide())

func _send_remote(text: String) -> void:
	if world.bots == null or text.strip_edges() == "":
		return
	world.bots.remote_message(text)
	_log_count = -1
	_refresh_log()

func _refresh_log() -> void:
	if _log_rt == null or world.bots == null:
		return
	var jr: Array = world.bots.journal
	if jr.size() == _log_count:
		return
	_log_count = jr.size()
	var si: Dictionary = world.bots.seeker_info()
	var t := ""
	if not si.is_empty():
		t += "[color=#9fe8ff][b]%s[/b][/color]  Nv %d   Conhecimento %d/4   Agora: %s\n" % [si.name, si.level, si.know, si.goal]
		t += "Distância de você: %d m%s\n\n" % [int(si.dist), "   (já na sua tribo)" if si.joined else ""]
	if si.is_empty():
		t += "[color=#ffb0b0]A Lúcia ainda não está neste mundo (ela aparece ao carregar o jogo).[/color]\n"
	if jr.is_empty():
		t += "Ainda não há registros..."
	for line in jr:
		var parts: PackedStringArray = str(line).split("|", true, 2)
		if parts.size() < 3:
			continue
		match parts[0]:
			"T": t += "[color=#7f8fa8]%s[/color]  [color=#d6b8ff][i]Pensa: %s[/i][/color]\n" % [parts[1], parts[2]]
			"V": t += "[color=#7f8fa8]%s[/color]  [color=#9fffa0][b]Você:[/b] %s[/color]\n" % [parts[1], parts[2]]
			"L": t += "[color=#7f8fa8]%s[/color]  [color=#9fe8ff][b]Lúcia:[/b] %s[/color]\n" % [parts[1], parts[2]]
			"S": t += "[color=#7f8fa8]%s[/color]  [color=#ffe27a]%s[/color]\n" % [parts[1], parts[2]]
			_: t += "[color=#7f8fa8]%s[/color]  [color=#cfefff]%s[/color]\n" % [parts[1], parts[2]]
	_log_rt.text = t

func _open_talk(bot_id: int) -> void:
	if world.bots == null:
		return
	_talk_id = bot_id
	open("talk")
	_refresh_talk(world.bots.first_line(bot_id))

func _refresh_talk(line: String) -> void:
	for c in _talk_vb.get_children():
		c.queue_free()
	var info: Dictionary = world.bots.info(_talk_id)
	if info.is_empty():
		close()
		return
	var hd := HBoxContainer.new()
	hd.add_child(UIKit.label("%s   Nv %d   %s" % [info.name, info.level, info.tribe], 26, UIKit.C_ACC))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(sp)
	hd.add_child(UIKit.button("Voz: %s" % ("LIG" if tts_on else "DESL"), func():
		tts_on = not tts_on
		_refresh_talk(line), Vector2(130, 46), 18))
	hd.add_child(UIKit.button("Sair", close, Vector2(110, 46), 20))
	_talk_vb.add_child(hd)
	_talk_line = RichTextLabel.new()
	_talk_line.bbcode_enabled = true
	_talk_line.fit_content = true
	_talk_line.scroll_active = false
	_talk_line.add_theme_font_size_override("normal_font_size", 22)
	_talk_line.text = "[color=#9fe8ff]%s:[/color] %s" % [info.name, line]
	_talk_vb.add_child(_talk_line)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	var phr: Array = world.bots.phrases(_talk_id)
	for ph in phr:
		var t: String = ph
		fl.add_child(UIKit.button(t, func(): _say_to_npc(t), Vector2(0, 46), 17))
	_talk_vb.add_child(fl)
	var er := HBoxContainer.new()
	er.add_theme_constant_override("separation", 8)
	_talk_edit = LineEdit.new()
	_talk_edit.placeholder_text = "Digite para conversar (ex.: me siga, domar um raptor, entre na minha tribo)"
	_talk_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talk_edit.custom_minimum_size = Vector2(0, 50)
	_talk_edit.add_theme_font_size_override("font_size", 20)
	_talk_edit.text_submitted.connect(func(t): _say_to_npc(t))
	_kb(_talk_edit)
	er.add_child(_talk_edit)
	er.add_child(UIKit.button("Enviar", func(): _say_to_npc(_talk_edit.text), Vector2(130, 50), 20, true))
	_talk_vb.add_child(er)

func _say_to_npc(text: String) -> void:
	if text.strip_edges() == "" or _talk_id < 0:
		return
	var reply: String = world.bots.converse(_talk_id, text)
	_refresh_talk(reply)

func _on_speech(bot_id: int, who: String, text: String) -> void:
	_sub.text = "[center][color=#9fe8ff]%s:[/color] %s[/center]" % [who, text]
	_sub.visible = true
	_sub_t = 3.2 + 0.055 * float(text.length())
	if tts_on and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("pt")
		if voices.is_empty():
			voices = DisplayServer.tts_get_voices_for_language("")
		if not voices.is_empty():
			DisplayServer.tts_speak(text, voices[bot_id % voices.size()], 80, 0.9 + 0.12 * float(bot_id % 5), 1.0, 0, true)

# ------------------------------------------------------------------ eventos
## Aviso GRANDE no centro de cima, como no ARK ("NÍVEL AUMENTADO!", "VOCÊ DOMOU UM RAPTOR!")
func _big_notice(text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.offset_left = 0
	l.offset_right = 0
	l.offset_top = 90
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.tween_interval(2.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)

func _on_toast(text: String, kind: String) -> void:
	if world == null or _toast_box == null:
		return
	if kind == "big":
		_big_notice(text, Color(1.0, 0.9, 0.5))
		return
	var col := UIKit.C_TXT
	match kind:
		"good": col = UIKit.C_GOOD
		"bad": col = UIKit.C_BAD
		"xp": col = Color(1.0, 0.88, 0.45)
		"item": col = Color(0.75, 0.95, 1.0)
	var p := UIKit.panel(Color(0.02, 0.08, 0.12, 0.66))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.label(text, 18, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(370, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(l)
	_toast_box.add_child(p)
	while _toast_box.get_child_count() > 7:
		_toast_box.get_child(0).queue_free()
		_toast_box.remove_child(_toast_box.get_child(0))
	var tw := p.create_tween()
	tw.tween_interval(5.0 if kind != "item" else 2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

func _on_stats() -> void:
	if pd == null:
		return
	_lvl_label.text = "Nv %d" % pd.lvl
	_xp_bar.value = 100.0 * float(pd.xp) / float(Data.xp_needed(pd.lvl))
	var hint := ""
	if pd.stat_pts > 0:
		hint += "  +%d atributo" % pd.stat_pts
	if pd.eng_pts > 0:
		hint += "  +%d engrama" % pd.eng_pts
	_hint_label.text = hint
	_set_bar("hp", pd.hp, pd.max_hp())
	_set_bar("stam", pd.stam, pd.max_stam())
	_set_bar("food", pd.food, pd.max_food())
	_set_bar("water", pd.water, pd.max_water())
	_set_bar("weight", pd.inv.weight(), pd.inv.max_weight)
	_set_bar("o2", pd.o2, pd.max_o2())
	_bars["o2"].row.visible = pd.o2 < pd.max_o2() - 1.0
	if cur_panel == "inv" and inv_tab in ["craft", "profile"]:
		_refresh_inv()

func _set_bar(k: String, v: float, m: float) -> void:
	var b: Dictionary = _bars[k]
	b.bar.value = 100.0 * v / maxf(m, 1.0)
	b.val.text = "%d" % v
	if k == "weight":
		b.bar.tint(Color(1.0, 0.45, 0.35) if v > m * 0.85 else Color(1, 1, 1))
	elif k == "hp":
		b.bar.tint(Color(1.0, 0.5, 0.5) if v < m * 0.25 else Color(1, 1, 1))

func _on_inventory() -> void:
	if pd == null:
		return
	for c in _hotbar.get_children():
		c.queue_free()
	for i in PlayerData.HOT:
		var s: Dictionary = pd.inv.slots[i]
		var b := UIKit.slot_button(s, 56, i == pd.sel, func():
			if i == pd.sel and not pd.inv.slots[i].is_empty() and Data.items[pd.inv.slots[i].id].has("food"):
				world.use_item(i)
			else:
				world.select_slot(i))
		var n := UIKit.label(str(i + 1), 13, UIKit.C_DIM)
		n.position = Vector2(5, 1)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		_hotbar.add_child(b)
	_on_stats()
	if cur_panel == "inv":
		_refresh_inv()

# ------------------------------------------------------------------ mapa
func draw_map(c: Control, full: bool) -> void:
	if map_tex == null or world == null or world.player == null:
		return
	var W := WorldGen.WORLD
	var N := float(WorldGen.N)
	var pp := world.player.global_position
	var to_px: Callable
	if full:
		var s := minf(c.size.x, c.size.y)
		var org := (c.size - Vector2(s, s)) * 0.5
		var tex_n := N + MAP_PAD * 2.0
		c.draw_rect(Rect2(org, Vector2(s, s)), Color(0.03, 0.12, 0.2))
		to_px = func(p: Vector3) -> Vector2: return org + Vector2(p.x / W, p.z / W) * s
		if c is MapDraw:
			(c as MapDraw).org = org
			(c as MapDraw).scale_px = s
		# ilhas que você ainda não visitou: só o formato, em amarelo, com o nome
		if locked_tex != null:
			for b in WorldGen.ISLAND_BOXES:
				var p0: Vector2 = to_px.call(Vector3(float(b[1]), 0, float(b[2])))
				var p1: Vector2 = to_px.call(Vector3(float(b[1]) + float(b[3]), 0, float(b[2]) + float(b[4])))
				var cell := WorldGen.CELL
				c.draw_texture_rect_region(locked_tex, Rect2(p0, p1 - p0), Rect2(MAP_PAD + float(b[1]) / cell, MAP_PAD + float(b[2]) / cell, float(b[3]) / cell, float(b[4]) / cell))
		# neblina: só o que você já andou aparece colorido (quadradinhos de 40 m); a ilha central secreta só surge quando descoberta
		var fn := int(ceil(W / world.FOG_CELL))
		var cpx := float(s) / W * world.FOG_CELL
		var tcell := world.FOG_CELL / WorldGen.CELL
		for fj in fn:
			for fi in fn:
				if world.is_fog_revealed(fi, fj):
					c.draw_texture_rect_region(map_tex, Rect2(org + Vector2(fi, fj) * cpx, Vector2(cpx + 0.6, cpx + 0.6)), Rect2(MAP_PAD + float(fi) * tcell, MAP_PAD + float(fj) * tcell, tcell, tcell))
		for b in WorldGen.ISLAND_BOXES:
			if world.is_island_unlocked(str(b[0])):
				continue   # ao chegar na ilha o nome some
			var pc: Vector2 = to_px.call(Vector3(float(b[1]) + float(b[3]) * 0.5, 0, float(b[2]) - 6.0))
			var nm := str(b[0]).to_upper()
			var fs0 := 22
			var tw := ThemeDB.fallback_font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0).x
			c.draw_string(ThemeDB.fallback_font, pc + Vector2(-tw * 0.5 + 1, 1), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0, Color(0, 0, 0, 0.8))
			c.draw_string(ThemeDB.fallback_font, pc + Vector2(-tw * 0.5, 0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0, Color(1, 1, 1, 0.95))
	else:
		var r := 46.0
		var cx := pp.x / WorldGen.CELL + MAP_PAD
		var cz := pp.z / WorldGen.CELL + MAP_PAD
		var sc := c.size.x / (r * 2.0)
		c.draw_texture_rect_region(map_tex, Rect2(Vector2.ZERO, c.size), Rect2(cx - r, cz - r, r * 2.0, r * 2.0))
		to_px = func(p: Vector3) -> Vector2: return Vector2((p.x / WorldGen.CELL - (cx - MAP_PAD) + r) * sc, (p.z / WorldGen.CELL - (cz - MAP_PAD) + r) * sc)
	if full:
		var zl := {"SEQUOIA": "Sequoias", "PANTANO": "Pântano", "NEVE": "Gelo", "VULCAO": "Vulcão", "PICOS": "Picos"}
		for zn in zl:
			var circ: Array = WorldGen.ZONES[zn][2]
			var seen_isl := {}
			for cc in circ:
				var isl_n := world.island_at(cc.x, cc.y, 30.0)
				if isl_n == "" or not world.is_island_unlocked(isl_n) or seen_isl.has(isl_n) or not world.is_fog_revealed(int(cc.x / world.FOG_CELL), int(cc.y / world.FOG_CELL)):
					continue
				seen_isl[isl_n] = true
				var zp: Vector2 = to_px.call(Vector3(cc.x, 0, cc.y))
				var fs := 13 if zn.begins_with("CAVERNA") else 16
				c.draw_string(ThemeDB.fallback_font, zp + Vector2(-30, 4), str(zl[zn]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.85))
	if full:
		for si in WorldGen.SMALL_ISLANDS.size():
			var sp := WorldGen.small_island_pos(si)
			if world.is_fog_revealed(int(sp.x / world.FOG_CELL), int(sp.z / world.FOG_CELL)):
				var sn := str(WorldGen.SMALL_ISLANDS[si][0])
				var stw := ThemeDB.fallback_font.get_string_size(sn, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
				var spx: Vector2 = to_px.call(sp)
				c.draw_string(ThemeDB.fallback_font, spx + Vector2(-stw * 0.5 + 1, 21), sn, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, 0.8))
				c.draw_string(ThemeDB.fallback_font, spx + Vector2(-stw * 0.5, 20), sn, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.7))
	if full:
		for wp in WorldGen.WHIRLPOOLS:
			var wpos := Vector3(float(wp[1]), 0.0, float(wp[2]))
			if world.is_fog_revealed(int(wpos.x / world.FOG_CELL), int(wpos.z / world.FOG_CELL)):
				var wpx: Vector2 = to_px.call(wpos)
				var spiral := PackedVector2Array()
				var rot := float(Time.get_ticks_msec()) * 0.0012
				for k in 42:
					var tt := float(k) / 41.0
					var ang := tt * TAU * 2.6 + rot
					spiral.append(wpx + Vector2(cos(ang), sin(ang)) * (2.5 + tt * 13.0))
				c.draw_polyline(spiral, Color(0.85, 0.94, 1.0), 2.0)
				c.draw_string(ThemeDB.fallback_font, wpx + Vector2(-20, 29), str(wp[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.95, 0.7))
	var mk := world.get_map_markers()
	for p in mk.tamed:
		c.draw_circle(to_px.call(p), 4.0, Color(0.4, 1.0, 0.4))
	for p in mk.crates:
		if full and not world.is_fog_revealed(int(p.x / world.FOG_CELL), int(p.z / world.FOG_CELL)):
			continue
		var q: Vector2 = to_px.call(p)
		c.draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), Color(0.4, 0.95, 1.0))
	for p in mk.beds:
		c.draw_circle(to_px.call(p), 4.0, Color(1.0, 0.6, 0.2))
	for m in mk.mates:
		var mp: Vector2 = to_px.call(m.pos)
		c.draw_circle(mp, 6.0, Color(1, 1, 1))
		c.draw_circle(mp, 4.0, Color(0.9, 0.4, 0.9))
		c.draw_string(ThemeDB.fallback_font, mp + Vector2(8, 5), str(m.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.9, 1))
	for od in mk.get("obelisks", []):
		var ob2: Vector2 = to_px.call(od[2])
		var oc := Color(1.0, 0.25, 0.2) if od[1] == "Vermelho" else (Color(0.25, 1.0, 0.35) if od[1] == "Verde" else Color(0.3, 0.55, 1.0))
		c.draw_colored_polygon(PackedVector2Array([ob2 + Vector2(0, -7), ob2 + Vector2(6, 0), ob2 + Vector2(0, 7), ob2 + Vector2(-6, 0)]), oc)
		c.draw_polyline(PackedVector2Array([ob2 + Vector2(0, -7), ob2 + Vector2(6, 0), ob2 + Vector2(0, 7), ob2 + Vector2(-6, 0), ob2 + Vector2(0, -7)]), Color(1, 1, 1), 1.5)
	var me: Vector2 = to_px.call(pp)
	var yaw := world.player.yaw
	var f := Vector2(-sin(yaw), -cos(yaw))
	var rt := Vector2(-f.y, f.x)
	c.draw_colored_polygon(PackedVector2Array([me + f * 9.0, me - f * 6.0 + rt * 6.0, me - f * 6.0 - rt * 6.0]), Color(1.0, 0.85, 0.2))
	if full:
		HudExt.draw_coords(c, pp, (c as MapDraw).tap if c is MapDraw else Vector3(-1, -1, -1), to_px)
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1, 1, 1, 0.5), false, 2.0)

# ------------------------------------------------------------------ laço
func _process(dt: float) -> void:
	if world == null or not world.ready_to_play:
		return
	_acc += dt
	if cur_panel == "inv" and _char_rig != null:
		_char_rig.rotation.y += dt * 0.7
	_flash.color.a = clampf(world.hurt_flash() * 1.4 + (0.25 if pd.hp < pd.max_hp() * 0.2 else 0.0) * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)), 0.0, 0.6)
	if cur_panel == "inv" and not _queue_bars.is_empty():
		for i in _queue_bars.size():
			if i < world.queue.size():
				_queue_bars[i].value = 100.0 * (1.0 - float(world.queue[i].left) / float(world.queue[i].total))
	if cur_panel == "log" and _acc > 0.9:
		_refresh_log()
	if cur_panel == "creature" and cur_creature != null and _acc > 0.5:
		_refresh_creature()
	if _acc >= 0.1:
		_acc = 0.0
		_hud_tick()
	if cur_panel == "" and not world.dead:
		if Input.is_action_pressed("use_primary") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and world.build_type == "":
			world.primary_action()
		_build_bar.visible = world.build_type != ""

func _hud_tick() -> void:
	var yaw := world.player.yaw
	var deg := fposmod(-rad_to_deg(yaw), 360.0)
	var card: String = ["N", "NE", "L", "SE", "S", "SO", "O", "NO"][int((deg + 22.5) / 45.0) % 8]
	var gp := HudExt.coords(world.player.global_position)
	_compass.text = "%s  %03d°   Lat %.0f  Lon %.0f" % [card, int(deg), float(gp.lat), float(gp.lon)] if str(gp.island) != "Mar aberto" else "%s  %03d°" % [card, int(deg)]
	_time_label.text = world.hours_text() + ("  🌧" if false else "") + ("   (chuva)" if world.weather == 2 else "")
	var tcol := UIKit.C_TXT
	if pd.temp < 34.5: tcol = Color(0.5, 0.75, 1.0)
	elif pd.temp > 39.0: tcol = Color(1.0, 0.55, 0.4)
	_temp_label.text = "%.1f °C" % pd.temp
	_temp_label.add_theme_color_override("font_color", tcol)
	_fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	_set_bar("stam", pd.stam, pd.max_stam())
	_set_bar("o2", pd.o2, pd.max_o2())
	_bars["o2"].row.visible = pd.o2 < pd.max_o2() - 1.0
	if cur_panel == "map":
		_full_map.queue_redraw()
	# prompt
	if world.build_type != "":
		if world.build_type == "__demolish":
			_prompt.text = "Demolir: mire numa estrutura e use Construir"
		else:
			_prompt.text = "%s — %s" % [Data.structures[world.build_type].name, "OK" if world.build_ok else world.build_why]
		_prompt.add_theme_color_override("font_color", UIKit.C_GOOD if world.build_ok else UIKit.C_BAD)
	else:
		_prompt.text = world.prompt_text()
		_prompt.add_theme_color_override("font_color", UIKit.C_ACC)
	# alvo
	var t := world.target
	if not t.is_empty() and t.kind == "creature" and world.build_type == "":
		var c: Creature = t.obj
		_tp.visible = true
		_t_name.text = "%s  Nv %d%s" % [c.cname if c.tamed else str(c.def.name), c.level, " (+%d)" % c.bonus if c.bonus > 0 else ""]
		_t_name.add_theme_color_override("font_color", UIKit.C_GOOD if c.tamed else (UIKit.C_BAD if str(c.def.temper) == "predator" else UIKit.C_TXT))
		_t_info.text = ("Domesticado" if c.tamed else "Selvagem") + " — " + c.state_name()
		_t_hp.value = 100.0 * c.hp / c.hp_max
		_t_tor.visible = not c.tamed
		_t_tor.value = 100.0 * c.torpor / c.torpor_max
		_t_tame.visible = not c.tamed
		_t_tame.value = 100.0 * float(c.tame_fed) / float(c.tame_need)
	elif not t.is_empty() and t.kind == "resource" and world.build_type == "":
		_tp.visible = true
		_t_name.text = str(t.name)
		_t_info.text = ""
		_t_hp.visible = false
		_t_tor.visible = false
		_t_tame.visible = false
	else:
		_tp.visible = false
	if _tp.visible and not (not t.is_empty() and t.kind == "creature"):
		pass
	elif _tp.visible:
		_t_hp.visible = true
	# áreas que o toque de olhar deve ignorar
	var ex := []
	for n in [_hotbar, _bag_btn, _chat_btn, _cam_btn, _build_bar, _status_panel, _info_box]:
		if n != null and (n as Control).visible:
			ex.append(_srect(n).grow(8))
	touch.use_visible = true  # botão USAR sempre visível (ARK mobile)
	var hid := pd.held_id()
	touch.ammo_visible = hid != "" and bool(Data.items[hid].get("ranged", false))
	if world.bots != null and cur_panel == "":
		var jr: Array = world.bots.journal
		if jr.size() != _ticker_n:
			_ticker_n = jr.size()
			for k in range(jr.size() - 1, -1, -1):
				var parts: PackedStringArray = str(jr[k]).split("|", true, 2)
				if parts.size() >= 3 and parts[0] == "T":
					_ticker_lbl.text = "Lúcia pensa: " + parts[2]
					_ticker.visible = true
					_ticker_t = 14.0
					break
		if _ticker_t > 0.0:
			_ticker_t -= 0.1
			if _ticker_t <= 0.0:
				_ticker.visible = false
	elif _ticker != null:
		_ticker.visible = false
	if _sub_t > 0.0:
		_sub_t -= 0.1
		if _sub_t <= 0.0:
			_sub.visible = false
	touch.exclude = ex

func _unhandled_input(ev: InputEvent) -> void:
	if editing:
		if ev.is_action_pressed("pause"):
			_end_edit()
		return
	if world == null or not world.ready_to_play:
		return
	if ev.is_action_pressed("pause"):
		if world.build_type != "":
			world.cancel_build()
		elif cur_panel == "death":
			pass
		elif cur_panel != "":
			close()
		else:
			_open_inv("options")
		return
	if cur_panel == "death" or cur_panel == "name":
		return
	if ev.is_action_pressed("inventory"):
		if cur_panel == "inv": close()
		else: _open_inv(inv_tab)
	elif ev.is_action_pressed("craft_menu"):
		_open_inv("craft")
	elif ev.is_action_pressed("save_game"):
		world.save_game()
	if cur_panel != "":
		return
	if ev.is_action_pressed("interact"):
		world.use_action()
	elif ev.is_action_pressed("toggle_view"):
		world.player.toggle_view()
	elif ev.is_action_pressed("rotate_piece"):
		world.rotate_build()
	elif ev.is_action_pressed("creature_menu"):
		var best: Creature = null
		var bd := 18.0
		for id in world.creatures:
			var c: Creature = world.creatures[id]
			var d := c.position.distance_to(world.player.global_position)
			if c.tamed and d < bd:
				bd = d
				best = c
		if best != null:
			_open_creature(best)
	elif ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not GameSession.is_touch():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif world.build_type != "":
			world.confirm_build()
	for i in 6:   # teclas 1 a 6 (os slots 7 a 10 só pelo toque)
		if ev.is_action_pressed("hotbar_%d" % (i + 1)):
			world.select_slot(i)
