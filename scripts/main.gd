extends Node
## Cena principal: vitrine + menu, carregamento, jogo e retorno ao menu.

var world: World
var hud: HUD
var menu: MenuScreen
var loading: CanvasLayer
var _lbar: ProgressBar
var _ltxt: Label
var in_game := false
var _orbit := 0.0
var _vp: SubViewport
var _tex: TextureRect

func _scaled_size() -> Vector2i:
	var sc := clampf(float(GameSession.settings.render_scale), 0.35, 1.0)
	if _scale_now > 0.0:
		sc = minf(sc, _scale_now)
	var ws := get_window().size
	return Vector2i(maxi(320, int(ws.x * sc)), maxi(180, int(ws.y * sc)))

func _resize_view() -> void:
	if _vp != null:
		_vp.size = _scaled_size()
		_update_sharpen()

## Afia a imagem quando o mundo é desenhado numa resolução menor e esticado (era isso que deixava tudo BORRADO, até no Alto).
const SHARPEN := """
shader_type canvas_item;
uniform float amount = 0.3;
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 c = texture(TEXTURE, UV).rgb;
	vec3 n = texture(TEXTURE, UV + vec2(0.0, -px.y)).rgb + texture(TEXTURE, UV + vec2(0.0, px.y)).rgb + texture(TEXTURE, UV + vec2(-px.x, 0.0)).rgb + texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb;
	COLOR = vec4(clamp(c + (c * 4.0 - n) * amount, 0.0, 1.0), 1.0);
}
"""
var _sharpen_mat: ShaderMaterial

## Com inventário/craft/engramas abertos o mundo 3D não precisa ser desenhado: congela a imagem e a tela de itens fica rápida.
func set_world_render(on: bool) -> void:
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func _update_sharpen() -> void:
	if _tex == null or _vp == null:
		return
	var ws := get_window().size
	var sc := float(_vp.size.x) / maxf(float(ws.x), 1.0)
	_vp.msaa_3d = Viewport.MSAA_2X if int(GameSession.settings.get("msaa", 0)) >= 2 else Viewport.MSAA_DISABLED
	# o controle "Nitidez" das opções manda quando existir (0 = desligado)
	var user_sharp: float = float(GameSession.settings.get("sharpen", -1.0))
	if sc >= 0.98 and user_sharp <= 0.01:
		_tex.material = null
		return
	if user_sharp == 0.0:
		_tex.material = null
		return
	if _sharpen_mat == null:
		var sh := Shader.new()
		sh.code = SHARPEN
		_sharpen_mat = ShaderMaterial.new()
		_sharpen_mat.shader = sh
	var amt := clampf(0.12 + (1.0 - sc) * 0.5, 0.0, 0.45)
	if user_sharp > 0.0:
		amt = clampf(user_sharp, 0.0, 0.8)
	_sharpen_mat.set_shader_parameter("amount", amt)
	_tex.material = _sharpen_mat

## O Godot em modo Compatibilidade não tem "escala 3D": renderizamos o mundo num SubViewport menor e esticamos na tela.
func _make_view() -> void:
	_vp = SubViewport.new()
	_vp.handle_input_locally = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.size = _scaled_size()
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_vp)
	var cl := CanvasLayer.new()
	cl.layer = -10
	add_child(cl)
	_tex = TextureRect.new()
	_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.texture = _vp.get_texture()
	cl.add_child(_tex)
	_update_sharpen()
	get_window().size_changed.connect(_resize_view)
	GameSession.settings_changed.connect(_resize_view)

func _unhandled_input(ev: InputEvent) -> void:
	if _vp != null:
		_vp.push_input(ev)

func _ready() -> void:
	_make_view()
	GameSession.apply_settings(get_viewport())
	RenderingServer.set_default_clear_color(Color(0.55, 0.75, 0.95))
	await _start_showcase()
	_show_menu()

func _make_loading() -> void:
	loading = CanvasLayer.new()
	loading.layer = 60
	add_child(loading)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.07, 0.11, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.custom_minimum_size = Vector2(520, 0)
	v.position = Vector2(380, 280)
	v.add_theme_constant_override("separation", 16)
	bg.add_child(v)
	var t := UIKit.label("PRIMAL SURVIVAL", 54, Color(0.45, 0.88, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(t)
	_ltxt = UIKit.label("Carregando...", 24, UIKit.C_TXT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_ltxt)
	_lbar = UIKit.bar(UIKit.C_ACC, Vector2(520, 22))
	v.add_child(_lbar)

func _on_loading(p: float, text: String) -> void:
	if _lbar != null:
		_lbar.value = p * 100.0
		_ltxt.text = text

func _start_showcase() -> void:
	world = World.new()
	_vp.add_child(world)
	await world.setup(7, {}, "menu", true)
	var f := world.focus
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var roster := [["rex", 24.0, 14], ["triceratops", 14.0, 9], ["parasaur", 10.0, 7], ["dodo", 7.0, 3], ["raptor", 17.0, 6], ["stegosaurus", 28.0, 8]]
	for i in roster.size():
		var e: Array = roster[i]
		var ang := TAU * float(i) / float(roster.size()) + 0.5
		var p: Vector3 = f + Vector3(cos(ang), 0, sin(ang)) * float(e[1])
		p.y = world.gen.smooth_height(p.x, p.z)
		var c := world.spawn_creature(e[0], int(e[2]), p)
		c.tamed = true
		c.mode_follow = false
		c.state = Creature.S.STAY
		c.yaw = ang + PI
		c.owner_id = -3
	world.tod = 9.4
	world.sky.set_time(9.4)

func _show_menu() -> void:
	if menu != null:
		menu.queue_free()
	menu = MenuScreen.new()
	add_child(menu)
	menu.new_game.connect(func(): _begin(false))
	menu.continue_game.connect(func(sl): _begin(true, sl))
	menu.quit_game.connect(func(): get_tree().quit())

var _fps_acc := 0.0
var _fps_n := 0
var _scale_now := -1.0

## Resolução automática: se o FPS cair, o jogo reduz a resolução 3D sozinho; se sobrar FPS, volta a aumentar (até o limite do preset).
func _adapt_scale(dt: float) -> void:
	if not bool(GameSession.settings.get("auto_res", true)):
		return
	if not in_game or world == null or not world.ready_to_play:
		return
	_fps_acc += dt
	_fps_n += 1
	if _fps_acc < 2.0:
		return
	var fps := float(_fps_n) / _fps_acc
	_fps_acc = 0.0
	_fps_n = 0
	var base := clampf(float(GameSession.settings.render_scale), 0.35, 1.0)
	if _scale_now < 0.0 or _scale_now > base:
		_scale_now = base
	var target := 45.0
	if fps < target - 8.0:
		_scale_now = maxf(0.38, _scale_now - 0.07)
	elif fps > target + 12.0 and _scale_now < base:
		_scale_now = minf(base, _scale_now + 0.04)
	_resize_view()

func _process(dt: float) -> void:
	_adapt_scale(dt)
	if world != null and world.showcase and not in_game and world.ready_to_play:
		_orbit += dt * 0.07
		var p := world.player
		var c := world.focus + Vector3(0, 3.2, 0)
		p.yaw = _orbit
		p.pitch = -0.12
		p.cam_pivot.rotation = Vector3(p.pitch, p.yaw, 0.0)
		p.cam_pivot.global_position = c
		p.arm.spring_length = 22.0
		world.tod = 9.4 + sin(_orbit * 0.3) * 0.3

func _begin(cont: bool, slot_in: String = "") -> void:
	var saved := {}
	var seed_ := randi() % 100000 + 1
	var slot := slot_in if slot_in != "" else (SaveManager.latest() if cont else SaveManager.new_slot_id())
	if cont:
		saved = SaveManager.load_slot(slot)
		if saved.is_empty():
			cont = false
		else:
			seed_ = int(saved.seed)
	if menu != null:
		menu.queue_free()
		menu = null
	_make_loading()
	if world != null:
		world.queue_free()
		world = null
	await get_tree().process_frame
	world = World.new()
	_vp.add_child(world)
	world.loading.connect(_on_loading)
	if not cont:
		slot = SaveManager.new_slot_id()
	await world.setup(seed_, saved, slot, false)
	in_game = true
	hud = HUD.new()
	add_child(hud)
	hud.setup(world)
	hud.quit_to_menu.connect(_back_to_menu)
	loading.queue_free()
	loading = null

func _back_to_menu() -> void:
	if world != null and not world.dead:
		world.save_game()
	in_game = false
	if hud != null:
		hud.queue_free()
		hud = null
	if world != null:
		world.queue_free()
		world = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().process_frame
	await _start_showcase()
	_show_menu()
