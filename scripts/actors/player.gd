class_name Player
extends CharacterBody3D
## Jogador: corpo voxel, câmera (1ª/3ª pessoa), movimento, natação, animação procedural e montaria.

const GRAV := 26.0
var world: World
var rig: Node3D
var piv := {}
var cam_pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var held_node: Node3D
var held_att: Node3D
var held_model := ""
var yaw := 0.0
var pitch := -0.15
var active := false
var input_enabled := true
var first_person := true
var fp: Node3D
var fp_anim := {}
var fp_att: BoneAttachment3D
var fp_held: Node3D
var _outfit_t := 0.0
var fp_rig: Node3D = null   # braços novos em 1ª pessoa (GlbHuman.build_fp)
var fp_model := ""
const FP_BASE := Vector3(0.0, -0.06, -0.02)
const FP_ROT := {"tool_axe": Vector3(38, -90, 0), "tool_pick": Vector3(38, -90, 0), "tool_club": Vector3(45, 0, 0), "tool_spear": Vector3(68, 0, 0), "tool_luneta": Vector3(80, 0, 0), "tool_bow": Vector3(8, 90, 0), "tool_torch": Vector3(30, 0, 0)}
var torch_light: OmniLight3D
var fp_arms := {}
var fp_fing := {}
var _prev_yaw := 0.0
var _prev_pitch := 0.0
# entrada (preenchida por teclado ou controles de toque)
var move_in := Vector2.ZERO
var look_accum := Vector2.ZERO
var jump_req := false
var sprint_held := false
var crouch_held := false
var up_held := false
# estado
var speed_h := 0.0
var swimming := false
var submerged := false
var crouching := false
var sprinting := false
var action_t := 0.0
var action_kind := ""
var hurt_t := 0.0
var mount: Creature = null
var _mount_blend := 1.0     # 0..1: subindo no bicho
var _mount_from := Vector3.ZERO

## chamado quando o jogador SOBE num bicho: começa a animação de escalar até a sela
func begin_mount() -> void:
	_mount_blend = 0.0
	_mount_from = global_position
var _phase := 0.0
var _t := 0.0
var _body_rest := Vector3.ZERO

func setup(w: World) -> void:
	world = w
	collision_layer = 2
	collision_mask = 5
	floor_snap_length = 0.7
	floor_max_angle = deg_to_rad(58.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.72
	cs.shape = cap
	cs.position = Vector3(0, 0.86, 0)
	add_child(cs)
	rig = GlbHuman.build_or_old(0, bool(GameSession.settings.shadows))
	add_child(rig)
	piv = rig.get_meta("pivots")
	_body_rest = (rig.get_meta("rest") as Dictionary)["hips"]
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 1.6, 0)
	add_child(cam_pivot)
	cam_pivot.top_level = true
	arm = SpringArm3D.new()
	arm.spring_length = 4.4
	arm.collision_mask = 1
	arm.margin = 0.25
	arm.shape = SphereShape3D.new()
	(arm.shape as SphereShape3D).radius = 0.25
	cam_pivot.add_child(arm)
	cam = Camera3D.new()
	cam.fov = 72.0
	cam.near = 0.12
	cam.far = 900.0
	arm.add_child(cam)
	cam.make_current()
	_build_fp()
	apply_view()
	set_held("")

func _build_fp() -> void:
	fp = Node3D.new()
	cam.add_child(fp)
	var m: Node3D = null
	if GlbHuman.available():
		m = GlbHuman.build_fp(0)   # braços e mãos de verdade (mesmo corpo do personagem)
		if m != null:
			m.rotation.y = PI
			m.position = Vector3(0.0, -1.5955 * 0.8 - 0.02, -0.0654)
			m.scale = Vector3.ONE * 0.8
			fp_rig = m
	if m == null:
		m = VoxelModel.instantiate("fp_arms", false)
		m.rotation.y = PI
	fp.add_child(m)
	fp.position = FP_BASE
	for n in ["armR", "foreR", "armL", "foreL"]:
		fp_arms[n] = m.find_child(n, true, false)
	for sd in ["R", "L"]:
		var d := {"prox": [], "dist": [], "th": m.find_child("thumb" + sd, true, false), "thb": m.find_child("thumb" + sd + "b", true, false)}
		for i in 4:
			d.prox.append(m.find_child("fing%s%d" % [sd, i], true, false))
			d.dist.append(m.find_child("fing%s%db" % [sd, i], true, false))
		fp_fing[sd] = d
	fp.visible = first_person
	torch_light = OmniLight3D.new()
	torch_light.omni_range = 16.0
	torch_light.light_energy = 1.6
	torch_light.light_color = Color(1.0, 0.7, 0.35)
	torch_light.position = Vector3(0.25, -0.1, -0.5)
	torch_light.visible = false
	cam.add_child(torch_light)

func _grip(side: String, g: float) -> void:
	if not fp_fing.has(side):
		return
	var d: Dictionary = fp_fing[side]
	var sgn := 1.0 if side == "R" else -1.0
	for i in 4:
		var pr: Node3D = d.prox[i]
		var ds: Node3D = d.dist[i]
		if pr == null:
			return
		var w := sin(_t * 1.3 + float(i) * 0.9) * 0.05
		pr.rotation.x = clampf(g * 1.25 + w + float(i) * 0.04 * g, -0.2, 1.7)
		ds.rotation.x = clampf(g * 1.15 + w * 0.6, -0.1, 1.6)
	var th: Node3D = d.th
	var thb: Node3D = d.thb
	if th != null:
		th.rotation = Vector3(g * 0.55, sgn * g * 0.7, 0.0)
		thb.rotation.x = g * 0.7

func _fp_update(dt: float) -> void:
	if fp == null:
		return
	fp.visible = first_person and mount == null
	if not fp.visible or fp_arms["armR"] == null:
		return
	var aR: Node3D = fp_arms["armR"]
	var fR: Node3D = fp_arms["foreR"]
	var aL: Node3D = fp_arms["armL"]
	var fL: Node3D = fp_arms["foreL"]
	var sp := clampf(speed_h / 6.0, 0.0, 1.4)
	var bx := sin(_t * 7.5) * 0.02 * sp
	var by := absf(cos(_t * 7.5)) * 0.025 * sp + sin(_t * 1.6) * 0.004
	fp.position = FP_BASE + Vector3(bx, by - (0.05 if crouching else 0.0), 0.0)
	var holding := fp_held != null
	var hid: String = world.pd.held_id() if world != null else ""
	var bow := hid != "" and bool(Data.items[hid].get("ranged", false))
	var spy := hid != "" and bool(Data.items[hid].get("spy", false))
	var rx_R := 0.3
	var rx_L := 0.3
	var ry_R := -0.08
	var frx_R := -0.3 if not holding else -0.55
	var frx_L := -0.3
	if swimming:
		var st := sin(_t * 4.2)
		rx_R = -1.0 + st * 0.9
		rx_L = -1.0 - st * 0.9
		ry_R = -0.35
		frx_R = -0.2
		frx_L = -0.2
	elif not is_on_floor():
		rx_R = -0.5
		rx_L = -0.5
	elif sprint_held and speed_h > 5.0:
		# correndo em 1ª pessoa: braços ficam firmes no mesmo lugar (só um balanço leve), sem irem pra frente e pra trás
		rx_R = 0.3 + sin(_t * 11.0) * 0.07
		rx_L = 0.3 - sin(_t * 11.0) * 0.07
		frx_R = -0.35 if not holding else -0.55
		frx_L = -0.35
	if bow:
		rx_L = -0.35
		frx_L = -0.05
		rx_R = 0.0
		frx_R = -0.85
	elif spy:
		rx_R = -1.05
		frx_R = -1.2
		rx_L = -0.7
		frx_L = -1.0
	if action_t > 0.0:
		var ak := 1.0 - action_t / 0.45
		match action_kind:
			"gather":
				rx_R = 0.3 + 0.7 * sin(ak * PI)
				rx_L = 0.3 + 0.7 * sin(ak * PI)
				frx_R = -0.3 - 0.5 * sin(ak * PI)
				frx_L = -0.3 - 0.5 * sin(ak * PI)
			"build":
				rx_R = 0.0 - 0.8 * sin(ak * PI * 2.0)
				frx_R = -0.8
			"hit":
				if ak < 0.3:
					rx_R = lerpf(0.3, -0.7, ak / 0.3)
				elif ak < 0.55:
					rx_R = lerpf(-0.7, 1.15, (ak - 0.3) / 0.25)
				else:
					rx_R = lerpf(1.15, 0.3, (ak - 0.55) / 0.45)
				ry_R = -0.08 + 0.3 * sin(ak * PI)
			"eat":
				rx_R = 0.3 - 1.25 * sin(ak * PI)
				frx_R = -0.3 - 1.3 * sin(ak * PI)
			"use":
				var k := sin(ak * PI)
				if bow:
					rx_R = 0.15 + 0.9 * k
					frx_R = -0.85 - 0.6 * k
				else:
					rx_R = 0.3 - 0.75 * k
					rx_L = 0.3 - 0.75 * k
			_:
				var k := sin(ak * PI)
				rx_R = 0.3 - 0.75 * k
				rx_L = 0.3 - 0.75 * k
				frx_R -= 0.2 * k
				frx_L -= 0.2 * k
	var gR := 0.3
	var gL := 0.22
	if holding:
		gR = 0.92
	if bow:
		gL = 0.9
		gR = 0.55
	elif spy:
		gR = 0.8
		gL = 0.7
	if swimming:
		gR = 0.05
		gL = 0.05
	if action_t > 0.0:
		var ak2 := 1.0 - action_t / 0.45
		match action_kind:
			"hit":
				if not holding:
					gR = 1.0
			"gather":
				gR = 0.05 + 0.95 * smoothstep(0.3, 0.7, ak2)
				gL = gR
			"eat":
				gR = 0.65
			"build":
				gR = 0.95
			"use":
				if not bow and not holding:
					gR = 0.1 + 0.8 * smoothstep(0.35, 0.65, ak2)
	_grip("R", gR)
	_grip("L", gL)
	# balanço com a câmera: as mãos atrasam um pouco ao virar e inclinam ao andar de lado
	var dyaw := wrapf(yaw - _prev_yaw, -PI, PI)
	var dpit := pitch - _prev_pitch
	_prev_yaw = yaw
	_prev_pitch = pitch
	fp.rotation.y = lerpf(fp.rotation.y, clampf(-dyaw * 3.0, -0.14, 0.14), clampf(dt * 9.0, 0.0, 1.0))
	fp.rotation.x = lerpf(fp.rotation.x, clampf(dpit * 3.0, -0.1, 0.1) - (0.05 * sin((1.0 - action_t / 0.45) * PI) if action_t > 0.0 and action_kind == "hit" else 0.0), clampf(dt * 9.0, 0.0, 1.0))
	fp.rotation.z = lerpf(fp.rotation.z, -move_in.x * 0.06, clampf(dt * 7.0, 0.0, 1.0))
	aR.rotation = Vector3(rx_R, ry_R, 0.0)
	fR.rotation = Vector3(frx_R, 0.0, 0.0)
	aL.rotation = Vector3(rx_L, 0.08, 0.0)
	fL.rotation = Vector3(frx_L, 0.0, 0.0)

func set_held(model: String) -> void:
	if held_model == model and (held_node != null or model == ""):
		return
	held_model = model
	if held_node != null:
		held_node.queue_free()
		held_node = null
	if model != "":
		held_node = VoxelModel.instantiate(model, false)
		GlbHuman.hold(rig, held_node, model, model == "tool_bow")
	if fp_held != null:
		fp_held.queue_free()
		fp_held = null
	if torch_light != null:
		torch_light.visible = model == "tool_torch"
	if model != "" and fp_arms.has("foreR") and fp_arms["foreR"] != null:
		fp_held = VoxelModel.instantiate(model, false)
		if fp_rig != null:
			GlbHuman.hold_fp(fp_rig, fp_held, model, model == "tool_bow")
			fp_held.scale = Vector3.ONE * (0.75 if model == "tool_bow" else 0.9)
		else:
			var hand: Node3D = fp_arms["foreL"] if model == "tool_bow" else fp_arms["foreR"]
			hand.add_child(fp_held)
			fp_held.position = Vector3(0, 0.0, 0.34) if model == "tool_bow" else Vector3(0, -0.02, 0.33)
			var fr: Vector3 = FP_ROT.get(model, Vector3(45, 0, 0))
			fp_held.rotation = Vector3(deg_to_rad(fr.x), deg_to_rad(fr.y), deg_to_rad(fr.z))
			fp_held.scale = Vector3.ONE * 0.9

func apply_view() -> void:
	arm.spring_length = 0.02 if first_person else 4.4
	rig.visible = not first_person
	# 1ª pessoa: o braço fica a menos de 12 cm da câmera e era cortado (só a mão aparecia); plano de corte bem perto
	cam.near = 0.025 if first_person else 0.12
	if fp != null:
		fp.visible = first_person

func toggle_view() -> void:
	first_person = not first_person
	apply_view()

func _unhandled_input(ev: InputEvent) -> void:
	if not active or not input_enabled:
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_accum += (ev as InputEventMouseMotion).relative

func _read_keys() -> Vector2:
	var v := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
	if move_in.length() > 0.05:
		v = move_in
	return v.limit_length(1.0)

func _look(dt: float) -> void:
	var sens := float(GameSession.settings.sens)
	var d := look_accum * sens * 0.35
	look_accum = Vector2.ZERO
	var js := Vector2(Input.get_action_strength("look_right") - Input.get_action_strength("look_left"), Input.get_action_strength("look_down") - Input.get_action_strength("look_up"))
	d += js * 200.0 * dt * (sens / 0.3)
	yaw -= deg_to_rad(d.x)
	var inv_y := -1.0 if bool(GameSession.settings.invert_y) else 1.0
	pitch = clampf(pitch - deg_to_rad(d.y) * inv_y, deg_to_rad(-75), deg_to_rad(60))

func _physics_process(dt: float) -> void:
	_outfit_t -= dt
	if _outfit_t <= 0.0 and world != null and world.pd != null:
		_outfit_t = 0.4
		GlbHuman.set_outfit(rig, world.pd.armor)
	if not active:
		return
	_t += dt
	hurt_t = maxf(0.0, hurt_t - dt)
	action_t = maxf(0.0, action_t - dt)
	_look(dt)
	cam_pivot.rotation = Vector3(pitch, yaw, 0.0)
	var want_up := Input.is_action_pressed("jump") or jump_req
	if mount != null:
		_mounted(dt)
		return
	var pd := world.pd
	var v2 := _read_keys() if input_enabled else Vector2.ZERO
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var dir := (right * v2.x + fwd * v2.y)
	var ground := world.gen.smooth_height(global_position.x, global_position.z)
	var depth := WorldGen.WATER_Y - ground
	swimming = depth > 1.15 and global_position.y < WorldGen.WATER_Y + 0.35
	submerged = swimming and cam.global_position.y < WorldGen.WATER_Y
	crouching = (crouch_held or Input.is_action_pressed("crouch")) and not swimming
	sprinting = (sprint_held or Input.is_action_pressed("sprint")) and v2.length() > 0.3 and pd.stam > 4.0 and not crouching and not pd.encumbered()
	var spd := 4.6 * pd.speed_mul()
	if sprinting: spd *= 1.7
	if crouching: spd *= 0.5
	if swimming: spd *= 0.55
	elif depth > 0.35: spd *= 0.8
	if pd.encumbered(): spd *= 0.65
	var target := dir * spd
	var acc := 30.0 if is_on_floor() or swimming else 9.0
	velocity.x = move_toward(velocity.x, target.x, acc * dt)
	velocity.z = move_toward(velocity.z, target.z, acc * dt)
	if swimming:
		var ty := WorldGen.WATER_Y - 0.95
		var vy := (ty - global_position.y) * 4.0
		if want_up: vy = 3.0
		if crouching: vy = -2.5
		velocity.y = move_toward(velocity.y, vy, 20.0 * dt)
	else:
		if is_on_floor():
			if (want_up) and pd.stam >= 8.0 and input_enabled:
				velocity.y = 8.6
				world.player_jumped()
		velocity.y -= GRAV * dt
	jump_req = false
	if not world.terrain.has_collision_at(global_position):
		velocity = Vector3.ZERO
	move_and_slide()
	global_position.x = clampf(global_position.x, 2.0, WorldGen.WORLD - 2.0)
	global_position.z = clampf(global_position.z, 2.0, WorldGen.WORLD - 2.0)
	speed_h = Vector2(velocity.x, velocity.z).length()
	if v2.length() > 0.1 or speed_h > 0.5:
		var face := atan2(dir.x if dir.length() > 0.05 else velocity.x, dir.z if dir.length() > 0.05 else velocity.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, face, clampf(dt * 12.0, 0.0, 1.0))
	elif action_t > 0.0:
		rig.rotation.y = lerp_angle(rig.rotation.y, yaw + PI, clampf(dt * 14.0, 0.0, 1.0))
	# câmera acompanha
	cam_pivot.global_position = global_position + Vector3(0, 1.0 if crouching else 1.62, 0)
	_animate(dt)
	_fp_update(dt)

func _mounted(dt: float) -> void:
	var v2 := _read_keys() if input_enabled else Vector2.ZERO
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var dir := right * v2.x + fwd * v2.y
	var up := 0.0
	if Input.is_action_pressed("jump") or jump_req: up = 1.0
	if crouch_held or Input.is_action_pressed("crouch"): up = -1.0
	var sp := sprint_held or Input.is_action_pressed("sprint")
	mount.ride(dir, sp, up, dt)
	jump_req = false
	var seat := mount.seat_global()
	if _mount_blend < 1.0:
		# sobe em 2 tempos, do jeito deste bicho: primeiro escala o flanco até a altura do lombo, depois passa a perna para a sela
		var prof: Dictionary = mount.mount_profile()
		_mount_blend = minf(1.0, _mount_blend + dt / float(prof.dur))
		var b := _mount_blend
		var lat: Vector3 = mount.global_transform.basis.x.normalized()
		if lat.dot(_mount_from - mount.global_position) < 0.0:
			lat = -lat   # sobe pelo lado de onde veio
		var flank: Vector3 = Vector3(mount.global_position.x, seat.y - 0.35, mount.global_position.z) + lat * float(prof.side)
		if b < 0.65:
			var e1 := b / 0.65
			e1 = e1 * e1 * (3.0 - 2.0 * e1)
			global_position = _mount_from.lerp(flank, e1)
		else:
			var e2 := (b - 0.65) / 0.35
			e2 = e2 * e2 * (3.0 - 2.0 * e2)
			global_position = flank.lerp(seat, e2) + Vector3(0, sin(e2 * PI) * 0.25, 0)
	else:
		global_position = seat
	rig.rotation.y = mount.yaw
	speed_h = mount.speed
	swimming = false
	sprinting = false
	crouching = false
	cam_pivot.global_position = global_position + Vector3(0, 1.0, 0)
	_animate(dt)

func _animate(dt: float) -> void:
	var sp := speed_h
	var moving := sp > 0.3 and mount == null
	if moving:
		_phase += dt * sp * 1.8
	var a := clampf(sp / 6.5, 0.0, 1.0) * 0.8 + 0.2
	var sw := sin(_phase)
	var cw := cos(_phase)
	var air := not is_on_floor() and not swimming and mount == null
	var hips = piv["hips"]
	var torso = piv["torso"]
	var head = piv["head"]
	var armL = piv["armL"]
	var armR = piv["armR"]
	var foreL = piv["foreL"]
	var foreR = piv["foreR"]
	var legL = piv["legL"]
	var legR = piv["legR"]
	var shinL = piv["shinL"]
	var shinR = piv["shinR"]
	var crouch := 0.34 if crouching else 0.0
	var bob := 0.035 * absf(cw) * a if moving and not crouching else 0.0
	hips.position = _body_rest + Vector3(0, -crouch + bob, 0)
	hips.rotation = Vector3(0.0, sw * 0.07 * a if moving else 0.0, 0.0)
	torso.rotation = Vector3(0.08 + (0.28 if crouching else 0.0), -sw * 0.1 * a if moving else 0.0, 0.0)
	torso.scale = Vector3.ONE if moving else Vector3(1, 1.0 + 0.012 * sin(_t * 1.8), 1)
	if mount != null and _mount_blend < 1.0:
		# escalando: braços agarram, pernas sobem alternadas
		var cp := _mount_blend * TAU * (1.0 + float(mount.mount_profile().height) * 0.5)   # bicho mais alto = mais passadas na escalada
		hips.position = _body_rest + Vector3(0, -0.05, 0)
		torso.rotation = Vector3(0.3, 0, 0)
		armL.rotation = Vector3(-2.4 + 0.5 * sin(cp), 0, 0.15)
		armR.rotation = Vector3(-2.4 - 0.5 * sin(cp), 0, -0.15)
		foreL.rotation = Vector3(-0.5, 0, 0)
		foreR.rotation = Vector3(-0.5, 0, 0)
		legL.rotation = Vector3(-1.0 + 0.6 * sin(cp), 0, -0.2)
		legR.rotation = Vector3(-1.0 - 0.6 * sin(cp), 0, 0.2)
		shinL.rotation = Vector3(1.2 - 0.6 * sin(cp), 0, 0)
		shinR.rotation = Vector3(1.2 + 0.6 * sin(cp), 0, 0)
	elif mount != null:
		hips.position = _body_rest + Vector3(0, -0.12, 0)
		torso.rotation = Vector3(0.12 + minf(speed_h * 0.025, 0.3), 0.0, 0.0)   # inclina para a frente quando o bicho corre
		legL.rotation = Vector3(-1.15, 0, -0.35)
		legR.rotation = Vector3(-1.15, 0, 0.35)
		shinL.rotation = Vector3(1.0, 0, 0)
		shinR.rotation = Vector3(1.0, 0, 0)
		armL.rotation = Vector3(-0.2, 0, 0.08)   # no esqueleto novo o sinal é invertido: -0,8 levantava as mãos até o rosto
		armR.rotation = Vector3(-0.2, 0, -0.08)
		foreL.rotation = Vector3(0.05, 0, 0)
		foreR.rotation = Vector3(0.05, 0, 0)
	elif swimming:
		hips.position = _body_rest + Vector3(0, -0.4, 0)
		hips.rotation = Vector3(1.25, 0, 0)
		torso.rotation = Vector3.ZERO
		var st := sin(_t * 5.0)
		armL.rotation = Vector3(-2.3 + st * 0.9, 0, 0.2)
		armR.rotation = Vector3(-2.3 - st * 0.9, 0, -0.2)
		foreL.rotation = Vector3(-0.3, 0, 0)
		foreR.rotation = Vector3(-0.3, 0, 0)
		legL.rotation = Vector3(sin(_t * 8.0) * 0.35, 0, 0)
		legR.rotation = Vector3(-sin(_t * 8.0) * 0.35, 0, 0)
		shinL.rotation = Vector3(0.2, 0, 0)
		shinR.rotation = Vector3(0.2, 0, 0)
	elif air:
		armL.rotation = Vector3(-0.5, 0, 0.5)
		armR.rotation = Vector3(-0.5, 0, -0.5)
		foreL.rotation = Vector3(-0.4, 0, 0)
		foreR.rotation = Vector3(-0.4, 0, 0)
		legL.rotation = Vector3(-0.55, 0, 0)
		shinL.rotation = Vector3(0.9, 0, 0)
		legR.rotation = Vector3(0.3, 0, 0)
		shinR.rotation = Vector3(0.35, 0, 0)
	else:
		var cl := -0.85 if crouching else 0.0
		var cs := 1.25 if crouching else 0.0
		if moving:
			legL.rotation = Vector3(-sw * 0.7 * a + cl, 0, 0)
			legR.rotation = Vector3(sw * 0.7 * a + cl, 0, 0)
			shinL.rotation = Vector3(maxf(0.0, cw) * 0.95 * a + 0.05 + cs, 0, 0)
			shinR.rotation = Vector3(maxf(0.0, -cw) * 0.95 * a + 0.05 + cs, 0, 0)
			armL.rotation = Vector3(sw * 0.55 * a, 0, 0.04)
			armR.rotation = Vector3(-sw * 0.55 * a, 0, -0.04)
			foreL.rotation = Vector3(-0.25 - 0.3 * maxf(0.0, -sw) * a, 0, 0)
			foreR.rotation = Vector3(-0.25 - 0.3 * maxf(0.0, sw) * a, 0, 0)
		else:
			legL.rotation = Vector3(cl, 0, 0.02)
			legR.rotation = Vector3(cl, 0, -0.02)
			shinL.rotation = Vector3(cs, 0, 0)
			shinR.rotation = Vector3(cs, 0, 0)
			armL.rotation = Vector3(0.03 * sin(_t * 1.7), 0, 0.06)
			armR.rotation = Vector3(-0.03 * sin(_t * 1.7), 0, -0.06)
			foreL.rotation = Vector3(-0.12, 0, 0)
			foreR.rotation = Vector3(-0.12, 0, 0)
	var head_x := clampf(-pitch * 0.45, -0.5, 0.5)
	if action_t > 0.0 and mount == null:
		var k := 1.0 - action_t / 0.45
		match action_kind:
			"hit":
				armR.rotation = Vector3(-2.7 + 2.4 * sin(k * PI), 0, -0.1)
				foreR.rotation = Vector3(-0.5, 0, 0)
				torso.rotation = Vector3(0.15, 0.3 * sin(k * PI), 0)
			"eat":
				armR.rotation = Vector3(-1.9, 0, 0.1)
				foreR.rotation = Vector3(-1.7, 0, 0)
				head_x = 0.2
			"use":
				armR.rotation = Vector3(-1.4 * sin(k * PI), 0, 0)
	head.rotation = Vector3(head_x, 0, 0)
	if hurt_t > 0.0:
		torso.rotation = Vector3(torso.rotation.x - 0.3 * hurt_t / 0.35, torso.rotation.y, 0)

func do_action(kind: String) -> void:
	action_kind = kind
	action_t = 0.45

func hurt() -> void:
	hurt_t = 0.35
