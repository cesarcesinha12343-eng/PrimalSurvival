class_name IconFill
extends Control
## Ícone de status estilo ARK: o símbolo aparece apagado e a cor "enche" de baixo para cima conforme o valor (0 a 100). Sem barrinha.

var _base: TextureRect
var _clip: Control
var _fill: TextureRect
var _s := 64.0
var value := 100.0:
	set(v):
		value = clampf(v, 0.0, 100.0)
		_apply()

func setup(tex: Texture2D, size_px: float) -> IconFill:
	_s = size_px
	custom_minimum_size = Vector2(size_px, size_px)
	size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base = _tr(tex)
	_base.modulate = Color(0.16, 0.2, 0.26, 0.85)   # símbolo vazio (apagado)
	add_child(_base)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_fill = _tr(tex)
	_clip.add_child(_fill)
	_apply()
	return self

func _tr(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(_s, _s)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func tint(c: Color) -> void:
	if _fill != null:
		_fill.modulate = c

func _apply() -> void:
	if _clip == null:
		return
	var h := _s * value / 100.0
	_clip.position = Vector2(0, _s - h)
	_clip.size = Vector2(_s, h)
	_fill.position = Vector2(0, -(_s - h))
