class_name UIKit
extends RefCounted
## Utilidades de interface com visual escuro translúcido (inspirado em HUDs de sobrevivência).

const C_BG := Color(0.02, 0.08, 0.12, 0.9)
const C_BG2 := Color(0.04, 0.13, 0.19, 0.92)
const C_ACC := Color(0.45, 0.88, 1.0)
const C_TXT := Color(0.92, 0.98, 1.0)
const C_DIM := Color(0.58, 0.78, 0.86)
const C_GOOD := Color(0.5, 0.9, 0.5)
const C_BAD := Color(1.0, 0.45, 0.4)

static func sb(bg: Color, radius: int = 8, border: Color = Color(0.35, 0.82, 1.0, 0.4), bw: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func panel(bg: Color = C_BG) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, 12))
	return p

static func label(text: String, size: int = 22, col: Color = C_TXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = align as HorizontalAlignment
	return l

static func button(text: String, cb: Callable, min_size: Vector2 = Vector2(0, 58), size: int = 22, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	var base := Color(0.05, 0.19, 0.29, 0.95) if not accent else Color(0.08, 0.46, 0.68, 0.97)
	b.add_theme_stylebox_override("normal", sb(base, 10))
	b.add_theme_stylebox_override("hover", sb(base.lightened(0.12), 10, C_ACC))
	b.add_theme_stylebox_override("pressed", sb(base.lightened(0.25), 10, C_ACC))
	b.add_theme_stylebox_override("disabled", sb(Color(0.04, 0.09, 0.12, 0.8), 10, Color(0.35, 0.82, 1.0, 0.1)))
	b.add_theme_color_override("font_color", C_TXT)
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.52, 0.58))
	b.pressed.connect(cb)
	return b

static func bar(col: Color, min_size: Vector2 = Vector2(220, 16)) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = min_size
	b.show_percentage = false
	b.min_value = 0.0
	b.max_value = 100.0
	b.add_theme_stylebox_override("background", sb(Color(0, 0.04, 0.08, 0.65), 4, Color(0.35, 0.82, 1.0, 0.25), 1))
	b.add_theme_stylebox_override("fill", sb(col, 4, Color(1, 1, 1, 0.0), 0))
	return b

## Nome do item inteiro quando cabe ("Picareta", não "Pic"); nome longo vira a primeira palavra (ou o começo) com ponto no fim.
static func short_name(nm: String) -> String:
	if nm.length() <= 9:
		return nm
	var w := nm.split(" ")[0]
	if w.length() >= 4 and w.length() <= 9:
		return w
	return nm.substr(0, 8) + "."

static func item_text(id: String, n: int, dur: int) -> String:
	var d: Dictionary = Data.items[id]
	var ab := short_name(str(d.name))
	var line2 := "x%d" % n if int(d.stack) > 1 else ("%d%%" % int(100.0 * float(dur) / float(d.get("dur", 1))) if d.has("dur") else "")
	return "%s\n%s" % [ab, line2]

static var _icons := {}

static var _tex_cache := {}

## Carrega uma imagem do jogo; se o Godot ainda não importou o arquivo, lê o PNG direto (a figura aparece mesmo assim).
static func tex(path: String) -> Texture2D:
	if _tex_cache.has(path) and _tex_cache[path] != null:
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			t = ImageTexture.create_from_image(img)
	_tex_cache[path] = t
	return t

static func icon_tex(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	var src := id
	if Data.items.has(id) and Data.items[id].has("icon"):
		src = str(Data.items[id].icon)  # item novo reaproveita ícone parecido
	var path := "res://assets/icons/%s.png" % src
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	if t == null:
		# build sem importação (.import/.ctex ausentes): tenta ler o PNG cru
		var img := Image.new()
		if img.load(path) == OK:
			t = ImageTexture.create_from_image(img)
		elif not _warned_icons:
			_warned_icons = true
			push_warning("Ícone não carregou (%s). Reimporte o projeto no Godot antes de exportar." % path)
	if t == null and Data.items.has(id):
		t = _gen_icon(Data.items[id])
	_icons[id] = t
	return t

# Ícone gerado (item sem foto): fundo arredondado na cor do item, formato por categoria e inicial.
static func _gen_icon(d: Dictionary) -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var col: Color = d.get("color", Color(0.6, 0.6, 0.6))
	var cat := str(d.get("cat", ""))
	var dark := col.darkened(0.55)
	var cx := n * 0.5
	for y in n:
		for x in n:
			var dx := absf(x - cx + 0.5)
			var dy := absf(y - cx + 0.5)
			var inside := false
			match cat:
				"arma", "ferramenta":  # losango (lâmina)
					inside = dx + dy < 28.0
				"armadura", "roupa":  # escudo
					inside = dx < 22.0 and dy < 26.0 and (dy < 12.0 or dx + (dy - 12.0) * 0.7 < 22.0)
				"estrutura", "construcao":  # quadrado
					inside = dx < 24.0 and dy < 24.0
				"comida", "consumivel", "semente":  # círculo
					inside = dx * dx + dy * dy < 26.0 * 26.0
				_:  # recurso/outros: octógono
					inside = dx < 26.0 and dy < 26.0 and dx + dy < 36.0
			if inside:
				var edge := col.lightened(0.25) if (dx + dy) > 30.0 else col
				img.set_pixel(x, y, edge if (x + y) % 2 == 0 or true else col)
				if dx > 21.0 or dy > 21.0 or dx + dy > 34.0:
					img.set_pixel(x, y, dark)
	# faixa de brilho no topo para dar volume
	for y in range(14, 22):
		for x in range(14, 50):
			if img.get_pixel(x, y).a > 0.0 and img.get_pixel(x, y) != dark:
				img.set_pixel(x, y, img.get_pixel(x, y).lightened(0.18))
	return ImageTexture.create_from_image(img)

static var _warned_icons := false
static func icons_ok() -> bool:
	return icon_tex("ui_bag") != null

static func icon_rect(id: String, size: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = icon_tex(id)
	tr.custom_minimum_size = Vector2(size, size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

static func slot_button(s: Dictionary, size: float, selected: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	var col := Color(0.03, 0.27, 0.36, 0.62)   # azul-turquesa translúcido como os slots do ARK
	var border := C_ACC if selected else Color(0.35, 0.82, 1.0, 0.35)
	b.add_theme_stylebox_override("normal", sb(col, 8, border, 3 if selected else 2))
	b.add_theme_stylebox_override("hover", sb(col.lightened(0.1), 8, C_ACC, 3))
	b.add_theme_stylebox_override("pressed", sb(col.lightened(0.2), 8, C_ACC, 3))
	b.pressed.connect(cb)
	if s.is_empty():
		return b
	var it: Dictionary = Data.items[s.id]
	var tex := icon_tex(str(s.id))
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
	else:
		var ic: Color = it.color
		b.add_theme_stylebox_override("normal", sb(Color(ic.r * 0.55, ic.g * 0.55, ic.b * 0.55, 0.97), 8, border, 2))
		b.text = short_name(str(it.name))
		b.add_theme_font_size_override("font_size", 12)
		b.clip_text = true
	if int(it.stack) > 1:
		var n := label("x%d" % int(s.n), int(maxf(13.0, size * 0.2)), C_TXT, HORIZONTAL_ALIGNMENT_RIGHT)
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		n.offset_left = -size + 6
		n.offset_right = -6
		n.offset_top = -size * 0.3
		n.offset_bottom = -2
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
	elif it.has("dur") and int(s.d) > 0:
		var pb := bar(Color(0.5, 0.9, 0.5) if float(s.d) / float(it.dur) > 0.3 else C_BAD, Vector2(size - 14, 5))
		pb.value = 100.0 * float(s.d) / float(it.dur)
		pb.position = Vector2(7, size - 11)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pb)
	return b

static func settings_box(on_change: Callable) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(label("Qualidade gráfica", 22, C_ACC))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	# 5 níveis em 2 linhas para caber no celular; BATATA é o mais leve (1 GB de RAM)
	var hb2 := HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 8)
	var qi := 0
	for q in [["batata", "Turbo (FPS)"], ["muito_leve", "Muito leve"], ["leve", "Leve"], ["medio", "Médio"], ["alto", "Alto"]]:
		var qq: String = q[0]
		var b := button(q[1], func():
			GameSession.apply_preset(qq)
			GameSession.apply_settings(v.get_viewport())
			on_change.call(), Vector2(150, 56), 20, GameSession.settings.quality == qq)
		(hb if qi < 3 else hb2).add_child(b)
		qi += 1
	v.add_child(hb)
	v.add_child(hb2)
	# Resolução, distância de visão, nitidez e resolução automática (pendência 143)
	v.add_child(label("Resolução do jogo (menor = mais leve)", 20))
	var slr := HSlider.new()
	slr.min_value = 0.4
	slr.max_value = 1.0
	slr.step = 0.05
	slr.value = float(GameSession.settings.render_scale)
	slr.custom_minimum_size = Vector2(320, 36)
	slr.drag_ended.connect(func(_c):
		GameSession.settings.render_scale = slr.value
		GameSession.save_settings()
		GameSession.settings_changed.emit())
	v.add_child(slr)
	v.add_child(label("Distância de visão (metros)", 20))
	var slv := HSlider.new()
	slv.min_value = 50.0
	slv.max_value = 400.0
	slv.step = 10.0
	slv.value = float(GameSession.settings.view_dist)
	slv.custom_minimum_size = Vector2(320, 36)
	slv.drag_ended.connect(func(_c):
		GameSession.settings.view_dist = slv.value
		GameSession.save_settings()
		GameSession.settings_changed.emit()
		on_change.call())
	v.add_child(slv)
	v.add_child(label("Nitidez da imagem", 20))
	var sls := HSlider.new()
	sls.min_value = 0.0
	sls.max_value = 0.8
	sls.step = 0.05
	sls.value = float(GameSession.settings.get("sharpen", 0.3))
	sls.custom_minimum_size = Vector2(320, 36)
	sls.drag_ended.connect(func(_c):
		GameSession.settings.sharpen = sls.value
		GameSession.save_settings()
		GameSession.settings_changed.emit())
	v.add_child(sls)
	var cba := CheckButton.new()
	cba.text = "Resolução automática (baixa sozinha se travar)"
	cba.button_pressed = bool(GameSession.settings.get("auto_res", true))
	cba.add_theme_font_size_override("font_size", 20)
	cba.toggled.connect(func(x):
		GameSession.settings.auto_res = x
		GameSession.save_settings()
		GameSession.settings_changed.emit())
	v.add_child(cba)
	v.add_child(label("Sensibilidade da câmera", 20))
	var sl := HSlider.new()
	sl.min_value = 0.1
	sl.max_value = 1.2
	sl.step = 0.05
	sl.value = float(GameSession.settings.sens)
	sl.custom_minimum_size = Vector2(320, 36)
	sl.value_changed.connect(func(x):
		GameSession.settings.sens = x
		GameSession.save_settings())
	v.add_child(sl)
	v.add_child(label("Tamanho da interface", 20))
	var sl2 := HSlider.new()
	sl2.min_value = 0.8
	sl2.max_value = 1.5
	sl2.step = 0.05
	sl2.value = float(GameSession.settings.ui_scale)
	sl2.custom_minimum_size = Vector2(320, 36)
	sl2.drag_ended.connect(func(_c):
		GameSession.settings.ui_scale = sl2.value
		GameSession.save_settings()
		GameSession.apply_settings(v.get_viewport()))
	v.add_child(sl2)
	var cb1 := CheckButton.new()
	cb1.text = "Sombras (mais pesado)"
	cb1.button_pressed = bool(GameSession.settings.shadows)
	cb1.add_theme_font_size_override("font_size", 20)
	cb1.toggled.connect(func(x):
		GameSession.settings.shadows = x
		GameSession.save_settings()
		on_change.call())
	v.add_child(cb1)
	var cb2 := CheckButton.new()
	cb2.text = "Inverter eixo Y da câmera"
	cb2.button_pressed = bool(GameSession.settings.invert_y)
	cb2.add_theme_font_size_override("font_size", 20)
	cb2.toggled.connect(func(x):
		GameSession.settings.invert_y = x
		GameSession.save_settings())
	v.add_child(cb2)
	var cb3 := CheckButton.new()
	cb3.text = "Forçar controles de toque"
	cb3.button_pressed = bool(GameSession.settings.touch)
	cb3.add_theme_font_size_override("font_size", 20)
	cb3.toggled.connect(func(x):
		GameSession.settings.touch = x
		GameSession.save_settings())
	v.add_child(cb3)
	v.add_child(label("Alguns itens só mudam ao iniciar/continuar o mundo.", 16, C_DIM))
	return v
