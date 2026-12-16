class_name TouchControls
extends Control
## Controles de toque no estilo ARK Mobile: analógico fixo (só a bolinha mexe; empurre até o topo para correr),
## arrastar para olhar e botões Atacar/Pular/Agachar/Usar (e Munição quando o arco está na mão).
## Cada elemento pode ser movido/redimensionado em "Personalizar HUD" (layout salvo nas configurações).

var world: World
var player: Player
var enabled := true
var edit_mode := false
var exclude: Array = []
var use_visible := false
var ammo_visible := false
var layout := {}
var _stick_id := -1
var _stick_p := Vector2.ZERO
var _look_id := -1
var _btn := {}
var _atk_t := 0.0
const STICK_R := 110.0
const NAMES := {"analogico": "Analógico", "atk": "Atacar", "jump": "Pular", "use": "Usar", "crouch": "Agachar", "ammo": "Munição"}

func setup(w: World) -> void:
	world = w
	player = w.player
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_btn = {
		"jump": {"label": "Pular", "r": 84.0, "id": -1, "toggle": false, "on": false},
		"atk": {"label": "Atacar", "r": 72.0, "id": -1, "toggle": false, "on": false},
		"use": {"label": "Usar", "r": 58.0, "id": -1, "toggle": false, "on": false},
		"crouch": {"label": "Agachar", "r": 40.0, "id": -1, "toggle": true, "on": false},
		"ammo": {"label": "Munição", "r": 40.0, "id": -1, "toggle": false, "on": false},
	}
	resized.connect(queue_redraw)

func _off(n: String) -> Vector2:
	var l: Dictionary = layout.get(n, {})
	return Vector2(float(l.get("x", 0.0)), float(l.get("y", 0.0)))

func _scl(n: String) -> float:
	return float(layout.get(n, {}).get("s", 1.0))

func _stick_r() -> float:
	return STICK_R * _scl("analogico")

func _base() -> Vector2:
	return Vector2(190, size.y - 190) + _off("analogico")

func _centers() -> Dictionary:
	var W := size.x
	var H := size.y
	# todos À DIREITA e ACIMA da barra de itens (que fica embaixo no centro): nada cobre os slots
	var c := {"atk": Vector2(W - 110, H - 270), "jump": Vector2(W - 110, H - 410), "use": Vector2(W - 270, H - 280), "crouch": Vector2(W - 62, H - 515), "ammo": Vector2(W - 250, H - 380)}
	for k in c:
		c[k] += _off(k)
	return c

func _rad(k: String) -> float:
	return float(_btn[k].r) * _scl(k)

## retângulos de cada elemento (usado pela edição do HUD)
func rect_of(n: String) -> Rect2:
	if n == "analogico":
		var r := _stick_r()
		return Rect2(_base() - Vector2(r, r), Vector2(r, r) * 2.0)
	var c: Vector2 = _centers()[n]
	var rr := _rad(n)
	return Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0)

func _hit_button(p: Vector2) -> String:
	var c := _centers()
	for k in _btn:
		if k == "ammo" and not ammo_visible:
			continue
		if p.distance_to(c[k]) <= _rad(k) + 14.0:
			return k
	return ""

func _excluded(p: Vector2) -> bool:
	for r in exclude:
		if (r as Rect2).has_point(p):
			return true
	return false

## O anel fica parado; só a bolinha acompanha o dedo (limitada ao raio do anel).
func _update_stick(pos: Vector2) -> void:
	var v := (pos - _base()) / _stick_r()
	var l := v.length()
	if l > 1.0:
		v /= l
		l = 1.0
	_stick_p = _base() + v * _stick_r()
	player.move_in = Vector2(v.x, -v.y) if l > 0.12 else Vector2.ZERO
	player.sprint_held = l > 0.93 and -v.y > 0.72
	queue_redraw()

func _input(ev: InputEvent) -> void:
	if not enabled or player == null or edit_mode:
		return
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed:
			var b := _hit_button(t.position)
			if b != "":
				_press(b, t.index)
			elif _excluded(t.position):
				return
			elif t.position.distance_to(_base()) <= _stick_r() * 1.8 and _stick_id < 0:
				_stick_id = t.index
				_update_stick(t.position)
			elif _look_id < 0:
				_look_id = t.index
		else:
			if t.index == _stick_id:
				_stick_id = -1
				player.move_in = Vector2.ZERO
				player.sprint_held = false
			elif t.index == _look_id:
				_look_id = -1
			else:
				for k in _btn:
					if _btn[k].id == t.index:
						_release(k)
		queue_redraw()
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		if d.index == _stick_id:
			_update_stick(d.position)
		elif d.index == _look_id:
			player.look_accum += d.relative * 2.4

func _press(k: String, idx: int) -> void:
	var b: Dictionary = _btn[k]
	b.id = idx
	if b.toggle:
		b.on = not b.on
		b.id = -1
	match k:
		"jump": player.jump_req = true
		"atk":
			world.primary_action()
			_atk_t = 0.0
		"use": world.use_press()
		"crouch": player.crouch_held = bool(b.on)
		"ammo": world.toggle_ammo()

func _release(k: String) -> void:
	_btn[k].id = -1
	if k == "use":
		world.use_release()

func _process(dt: float) -> void:
	if not enabled or player == null or edit_mode:
		return
	if _btn["atk"].id >= 0:
		_atk_t += dt
		if _atk_t > 0.5:
			_atk_t = 0.0
			world.primary_action()
	if _btn["jump"].id >= 0:
		player.jump_req = true
	queue_redraw()

func release_all() -> void:
	_stick_id = -1
	_look_id = -1
	if player != null:
		player.move_in = Vector2.ZERO
		player.sprint_held = false
	for k in _btn:
		_btn[k].id = -1

func _draw() -> void:
	if not enabled and not edit_mode:
		return
	var f := ThemeDB.fallback_font
	var c := _centers()
	var base := _base()
	var sr := _stick_r()
	var p := _stick_p if _stick_id >= 0 else base
	draw_circle(base, sr, Color(1, 1, 1, 0.07))
	draw_arc(base, sr, 0, TAU, 48, Color(0.45, 0.88, 1.0, 0.55), 3.0)
	draw_circle(p, sr * 0.42, Color(0.45, 0.88, 1.0, 0.5 if _stick_id >= 0 else 0.28))
	for k in _btn:
		if not edit_mode and (k == "ammo" and not ammo_visible):
			continue
		var b: Dictionary = _btn[k]
		var on: bool = b.id >= 0 or (b.toggle and b.on)
		var rr := _rad(k)
		if (k == "atk" or k == "jump") and not edit_mode:
			# ARK mobile: o ataque é um PUNHO e o pulo são TRÊS SETAS (sem caixa)
			var tex := UIKit.icon_tex("ui_fist" if k == "atk" else "ui_chevrons")
			if tex != null:
				var sz := rr * 1.75
				draw_texture_rect(tex, Rect2(c[k] - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, 1.0 if on else 0.82))
				continue
		# ARK mobile: botões em retângulo arredondado (não redondos)
		var sb := StyleBoxFlat.new()
		var dim := 0.45 if (k == "use" and not use_visible) else 1.0   # USAR sempre aparece; apagado quando não há nada para usar
		sb.bg_color = (Color(0.3, 0.8, 1.0, 0.6) if on else Color(0.03, 0.14, 0.22, 0.55)) * Color(1, 1, 1, dim)
		sb.border_color = Color(0.45, 0.88, 1.0, 0.85 * dim)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(int(rr * 0.58))
		draw_style_box(sb, Rect2(c[k] - Vector2(rr, rr * 0.8), Vector2(rr * 2.0, rr * 1.6)))
		var fs := int((22 if b.r > 50.0 else 16) * _scl(k))
		var w := f.get_string_size(b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, c[k] + Vector2(-w * 0.5, fs * 0.35), b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95 * dim))
