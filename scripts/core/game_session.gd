extends Node
## Autoload GameSession: configurações, identidade local e ações de entrada nomeadas.

const GAME_NAME := "Primal Survival"
const GAME_VERSION := "0.9.0"
const PROTOCOL_VERSION := 1
const SAVE_VERSION := 2
const DEFAULT_PORT := 24565
const LAN_PORT := 24566
const SETTINGS_PATH := "user://settings.cfg"

signal settings_changed

var player_name := "Sobrevivente"
var player_uid := ""
var settings := {
	"quality": "muito_leve", "render_scale": 0.6, "grass": 0.15, "view_chunks": 1, "view_dist": 85.0, "lod_bias": 1.6,
	"shadows": false, "ui_scale": 1.0, "sens": 0.3, "invert_y": false, "touch": false,
	"max_fps": 90, "particles": false, "hud_layout": {},
}
const PRESETS := {
	"batata": {"render_scale": 0.45, "grass": 0.0, "view_chunks": 1, "view_dist": 60.0, "shadows": false, "max_fps": 90, "particles": false, "lod_bias": 2.0},
	"muito_leve": {"render_scale": 0.55, "grass": 0.15, "view_chunks": 1, "view_dist": 85.0, "shadows": false, "max_fps": 90, "particles": false, "lod_bias": 1.7},
	"leve": {"render_scale": 0.7, "grass": 0.3, "view_chunks": 1, "view_dist": 115.0, "shadows": false, "max_fps": 90, "particles": true, "lod_bias": 1.5},
	"medio": {"render_scale": 0.9, "grass": 0.5, "view_chunks": 2, "view_dist": 165.0, "shadows": false, "max_fps": 90, "particles": true, "lod_bias": 1.5},
	"alto": {"render_scale": 1.0, "grass": 0.8, "view_chunks": 2, "view_dist": 240.0, "shadows": true, "max_fps": 90, "particles": true, "lod_bias": 1.0},
}

func _ready() -> void:
	load_settings()
	_register_actions()

func is_touch() -> bool:
	return bool(settings.touch) or DisplayServer.is_touchscreen_available()

func apply_preset(q: String) -> void:
	if not PRESETS.has(q):
		return
	settings.quality = q
	for k in PRESETS[q]:
		settings[k] = PRESETS[q][k]
	save_settings()
	settings_changed.emit()

func apply_settings(vp: Viewport) -> void:
	Engine.max_fps = mini(int(settings.max_fps), 90)   # a tela é de 90 Hz: acima disso só esquenta o celular
	if vp != null:
		vp.get_window().content_scale_factor = clampf(float(settings.ui_scale), 0.7, 1.6)

func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.set_value("player", "name", player_name)
	cf.set_value("player", "uid", player_uid)
	cf.save(SETTINGS_PATH)

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			if cf.has_section_key("settings", k):
				settings[k] = cf.get_value("settings", k)
		player_name = str(cf.get_value("player", "name", player_name))
		player_uid = str(cf.get_value("player", "uid", ""))
	if player_uid == "":
		player_uid = "%08x%08x" % [randi(), randi()]
		save_settings()

func _register_actions() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "crouch": [KEY_CTRL],
		"interact": [KEY_E], "inventory": [KEY_I, KEY_TAB], "craft_menu": [KEY_C],
		"build_menu": [KEY_B], "creature_menu": [KEY_Q], "pause": [KEY_ESCAPE],
		"hotbar_1": [KEY_1], "hotbar_2": [KEY_2], "hotbar_3": [KEY_3],
		"hotbar_4": [KEY_4], "hotbar_5": [KEY_5], "hotbar_6": [KEY_6],
		"rotate_piece": [KEY_R], "toggle_view": [KEY_V], "map": [KEY_M], "save_game": [KEY_F5],
	}
	for a in keys:
		_ensure(a)
		for k in keys[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)
	_ensure("use_primary")
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("use_primary", mb)
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0]}
	for a in axes:
		_ensure(a)
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[a][0]
		jm.axis_value = axes[a][1]
		InputMap.action_add_event(a, jm)
	var btns := {"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "inventory": JOY_BUTTON_Y,
		"sprint": JOY_BUTTON_LEFT_STICK, "pause": JOY_BUTTON_START, "craft_menu": JOY_BUTTON_DPAD_UP,
		"build_menu": JOY_BUTTON_DPAD_DOWN, "creature_menu": JOY_BUTTON_DPAD_LEFT}
	for a in btns:
		_ensure(a)
		var jb := InputEventJoypadButton.new()
		jb.button_index = btns[a]
		InputMap.action_add_event(a, jb)

func _ensure(a: String) -> void:
	if not InputMap.has_action(a):
		InputMap.add_action(a, 0.25)
