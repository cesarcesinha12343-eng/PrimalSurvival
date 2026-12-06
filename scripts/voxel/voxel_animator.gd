class_name VoxelAnimator
extends RefCounted
## Animação procedural de criaturas voxel (ciclos de passo, cauda, pescoço, mandíbula, asas).
## Estados: idle, walk, run, eat, alert, roar, attack, rest, ko, dead.

var piv := {}
var rest := {}
var kind := "theropod"
var stride := 2.2        # rad por metro andado
var run_ref := 6.0
var t := 0.0
var phase := 0.0
var attack_t := 0.0
var _blend := 0.0
var leg_h := 1.0
var hurt_t := 0.0
var wing_fold := 0.0   # 0 = asa aberta (voando), 1 = asa dobrada (pousado)

func setup(root: Node3D, p_kind: String, p_stride: float, p_run_ref: float) -> void:
	piv = root.get_meta("pivots")
	rest = root.get_meta("rest")
	kind = p_kind
	stride = p_stride
	run_ref = p_run_ref

func _r(n: String, x: float = 0.0, y: float = 0.0, z: float = 0.0) -> void:
	if piv.has(n):
		piv[n].rotation = Vector3(x, y, z)

func _bob(n: String, dy: float) -> void:
	if piv.has(n):
		piv[n].position = rest[n] + Vector3(0, dy, 0)

func update(dt: float, st: String, spd: float) -> void:
	t += dt
	if spd > 0.12:
		phase += dt * spd * stride
	var amp := clampf(spd / maxf(run_ref, 0.1), 0.0, 1.0)
	var moving := spd > 0.12 or st == "swim"
	if st == "swim":
		phase += dt * 5.0
	var a := (0.28 + 0.45 * amp) if moving else 0.0
	var sw := sin(phase)
	var head_pitch := 0.0
	var jaw := 0.0
	var neck_up := 0.0
	var tail_up := 0.0
	var body_pitch := 0.0
	match st:
		"eat": head_pitch = 0.65 + 0.12 * sin(t * 6.0); neck_up = -0.25
		"alert": neck_up = 0.22; tail_up = 0.12; head_pitch = -0.1
		"roar": jaw = 0.55 + 0.1 * sin(t * 14.0); neck_up = 0.3; head_pitch = -0.25; tail_up = 0.1
		"attack":
			var kk := attack_t
			if kk < 0.4:
				# prepara o bote: cabeça para trás, mandíbula aberta
				jaw = 0.75
				head_pitch = -0.35
				neck_up = 0.5
				body_pitch = -0.14
				tail_up = 0.25
			else:
				var u := clampf((kk - 0.4) / 0.4, 0.0, 1.0)
				jaw = 0.85 * (1.0 - u)
				head_pitch = 0.65 * sin(u * PI)
				neck_up = -0.5 * sin(u * PI)
				body_pitch = 0.38 * sin(u * PI)
				tail_up = 0.1
		"rest", "ko", "dead": head_pitch = 0.6; neck_up = -0.3
		"hurt":
			# leva um golpe: cabeça sobe, corpo recua e treme
			var hp_k := clampf(hurt_t / 0.35, 0.0, 1.0)
			head_pitch = -0.35 * hp_k
			neck_up = 0.4 * hp_k
			body_pitch = -0.16 * hp_k + 0.03 * sin(t * 40.0) * hp_k
			tail_up = 0.3 * hp_k
			jaw = 0.4 * hp_k
		"swim": body_pitch = -0.05; neck_up = 0.15
		"sleep": head_pitch = 0.7; neck_up = -0.35
	_blend = lerpf(_blend, 1.0 if moving else 0.0, clampf(dt * 8.0, 0.0, 1.0))
	var breathe := 0.012 * sin(t * 1.8)
	if st == "sleep":
		breathe = 0.03 * sin(t * 1.1)
	if st == "ko" or st == "dead" or st == "sleep":
		a = 0.0
	match kind:
		"theropod":
			_r("body", body_pitch + breathe)
			_bob("body", absf(sw) * 0.05 * _blend)
			_r("legL", sw * a); _r("legR", -sw * a)
			_r("shinL", maxf(0.0, -sw) * a * 1.1); _r("shinR", maxf(0.0, sw) * a * 1.1)
			_r("armL", 0.2 + 0.1 * sin(t * 2.0)); _r("armR", 0.2 - 0.1 * sin(t * 2.0))
			_r("neck", -0.1 - neck_up * 0.8 + 0.04 * sin(t * 1.3), 0.05 * sin(t * 0.7))
			_r("head", head_pitch * 0.7 + 0.05 * sin(t * 1.1))
			_r("jaw", jaw)
			_r("tail1", tail_up * 0.5, 0.18 * sin(phase * 0.5 + t * 0.6) * (0.4 + _blend))
			_r("tail2", 0.0, 0.22 * sin(phase * 0.5 + t * 0.6 - 0.9) * (0.4 + _blend))
			_r("tail3", 0.0, 0.26 * sin(phase * 0.5 + t * 0.6 - 1.8) * (0.4 + _blend))
		"quad":
			_r("body", body_pitch + breathe)
			_bob("body", absf(sw) * 0.04 * _blend)
			_r("legFL", sw * a); _r("legBR", sw * a)
			_r("legFR", -sw * a); _r("legBL", -sw * a)
			var nn := int(piv.get("_nseg", 0)) if piv.has("_nseg") else 0
			for i in range(1, 6):
				_r("neck%d" % i, -neck_up * 0.35 + head_pitch * 0.25 * (1.0 if i >= 2 else 0.4) + 0.04 * sin(t * 1.1 + i * 0.5), 0.05 * sin(t * 0.6 + i))
			_r("head", head_pitch * 0.5)
			_r("jaw", jaw)
			_r("tail1", tail_up * 0.4, 0.16 * sin(phase * 0.5 + t * 0.5) * (0.4 + _blend))
			_r("tail2", 0.0, 0.2 * sin(phase * 0.5 + t * 0.5 - 1.0) * (0.4 + _blend))
			_r("tail3", 0.0, 0.24 * sin(phase * 0.5 + t * 0.5 - 2.0) * (0.4 + _blend))
		"bird":
			_r("body", body_pitch + breathe * 2.0)
			_bob("body", absf(sw) * 0.03 * _blend)
			_r("legL", sw * a * 1.4); _r("legR", -sw * a * 1.4)
			_r("neck", -neck_up * 0.5 + 0.12 * sin(t * 5.0) * (1.0 if st == "walk" or st == "run" else 0.2))
			_r("head", head_pitch * 0.9)
			_r("wingL", 0.0, 0.0, 0.1 + 0.5 * maxf(0.0, sin(t * 18.0)) * (1.0 if st == "run" else 0.0))
			_r("wingR", 0.0, 0.0, -0.1 - 0.5 * maxf(0.0, sin(t * 18.0)) * (1.0 if st == "run" else 0.0))
		"ptera":
			var flying := st == "fly"
			# rajadas de bater asa alternando com planeio (asas quase paradas)
			var burst := smoothstep(-0.2, 0.5, sin(t * 0.45)) if flying else 0.0
			var fl := sin(t * (7.0 if flying else 1.5)) * ((0.18 + 0.72 * burst) if flying else 0.12)
			# ao pousar/decolar o corpo se inclina para trás (freada com as asas)
			_r("body", body_pitch + (0.1 if flying else 0.0) - 0.45 * sin(clampf(wing_fold, 0.0, 1.0) * PI))
			wing_fold = move_toward(wing_fold, 0.0 if flying else 1.0, dt * 2.5)
			var wf := wing_fold
			_r("wingL", 0.0, 0.1 * fl + wf * 1.0, (0.15 + fl) * (1.0 - wf * 0.8))
			_r("wingR", 0.0, -0.1 * fl - wf * 1.0, -(0.15 + fl) * (1.0 - wf * 0.8))
			# ponta da asa dobra no pulso (atrasada em relação ao braço); pousado, dobra para trás junto ao corpo
			var ft := sin(t * (7.0 if flying else 1.5) - 0.9) * (0.7 if flying else 0.1)
			_r("tipL", 0.0, wf * 2.3, (0.2 + ft) * (1.0 - wf * 0.7))
			_r("tipR", 0.0, -wf * 2.3, -(0.2 + ft) * (1.0 - wf * 0.7))
			_r("neck", -neck_up * 0.4 + 0.05 * sin(t * 1.4))
			_r("head", head_pitch * 0.7 + 0.04 * sin(t * 2.0))
			_r("jaw", jaw)
			_r("legL", sw * a); _r("legR", -sw * a)
