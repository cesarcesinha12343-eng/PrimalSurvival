class_name Creature
extends Node3D
## Criatura voxel: IA por temperamento (ARK-like), caça, fuga de predadores, nocaute, doma, sela e montaria. LOD de modelo e de animação.

var hurt_t := 0.0
enum S { IDLE, WANDER, EAT, ALERT, FLEE, THREAT, CHASE, ATTACK, RECOVER, FOLLOW, STAY, KO, DEAD, MOUNTED, STUN }

var world: World
var rec: Dictionary = {}
var cid := 0
var sid := ""
var def := {}
var level := 1
var bonus := 0
var hp := 100.0
var hp_max := 100.0
var torpor := 0.0
var torpor_max := 100.0
var state: int = S.IDLE
var yaw := 0.0
var speed := 0.0
var home := Vector3.ZERO
var in_cave := false   # bicho de caverna: anda no chão da sala, não no terreno lá em cima
var cave_map: RefCounted = null
var dest := Vector3.ZERO
var timer := 1.0
var blocked := 0.0
var stun_t := 0.0        # tempo tonto depois de bater a cabeça numa parede
var _bonk_cd := 0.0
var ground_y := 0.0
var alt := 0.0
var atk_t := 0.0
var _group_flee := false
var _sniff := 0.0
var _sniff_cd := 6.0
var mount_t := 0.0
var mount_dur := 0.8   # duração da subida/descida (depende da altura da sela deste bicho)
var _shore_t := 0.0
var atk_done := false
var calm := 0.0
var pts := {"hp": 0, "stam": 0, "food": 0, "weight": 0, "melee": 0, "speed": 0}
var tamed := false
var cname := ""
var owner_id := -2
var mode_follow := true
var saddled := false
var tame_fed := 0
var tame_need := 5
var te := 1.0
var feed_cd := 0.0
var rider: Player = null
var visual: Node3D
var anim := VoxelAnimator.new()
var label: Label3D
var dead_t := 0.0
var mate_cd := 0.0
var _atk_pitch := 0.0
var mate_t := 0.0      # tempo de namoro com um parceiro do sexo oposto por perto
var grow := 0.0        # filhote: segundos que faltam para crescer (0 = adulto)
var _base_scale := Vector3.ZERO
var carcass := {}   # o que dá para tirar do corpo batendo (carne, couro...)
var carcass_total := {}
var prey: Creature = null
var hunt_cd := 0.0
var spit_cd := 0.0
var stolen := {}
var cat := "passive"
var _flying := false
var _label_dirty := true
var _anim_acc := 0.0
var _scan_t := 0.0

func setup(w: World, p_cid: int, p_sid: String, p_level: int, pos: Vector3, rng: RandomNumberGenerator) -> void:
	world = w
	cid = p_cid
	sid = p_sid
	def = Data.species[sid]
	level = p_level
	_flying = bool(def.flying)
	_build_col()
	match str(def.temper):
		"aggressive", "extreme", "night": cat = "aggr"
		"territorial", "hot": cat = "terr"
		"curious": cat = "curious"
		"wary", "skittish", "evasive": cat = "flee"
		_: cat = "passive"
	for i in maxi(0, level - 1):
		var k: String = ["hp", "hp", "stam", "food", "weight", "melee", "melee", "speed"][rng.randi() % 8]
		pts[k] += 1
	_recompute()
	hp = hp_max
	home = pos
	position = pos
	ground_y = pos.y
	yaw = rng.randf() * TAU
	tame_need = mini(70, 3 + int(level * 0.8 * (float(def.hp) / 150.0 + 0.4)))
	var model: String = def.model
	var near_m := model
	var far_m := ""
	var lod_d := 0.0
	match str(GameSession.settings.quality):
		"batata": near_m = model + "_p"
		"muito_leve":
			far_m = model + "_p"
			lod_d = 26.0
		"leve":
			far_m = model + "_p"
			lod_d = 40.0
		"medio":
			far_m = model + "_p"
			lod_d = 45.0
		"alto":
			far_m = model + "_p"
			lod_d = 70.0
	var glb_vis: Node3D = null
	var gid := str(def.get("base_id", def.id))
	if GlbModel.has(gid):
		glb_vis = GlbModel.build(gid, float(def.length) * float(def.get("scale", 1.0)), bool(GameSession.settings.shadows))
	if glb_vis != null:
		visual = glb_vis
		GlbModel.configure(glb_vis, def)
		palette = _pick_palette()
		_apply_palette(glb_vis, PALETTES[palette][1])
	elif str(def.kind) == "ptera" and SmoothFlyer.SP.has(str(def.id)):
		visual = SmoothFlyer.build(str(def.id), bool(GameSession.settings.shadows))
	else:
		visual = VoxelModel.instantiate_skinned(near_m, bool(GameSession.settings.shadows), far_m, lod_d, def.get("tint", Color.WHITE))
	if not visual.has_meta("glb"):
		visual.scale = Vector3.ONE * float(def.get("scale", 1.0))
	add_child(visual)
	# bicho escondido pela neblina não é desenhado (cada modelo tem ~20 mil triângulos)
	var far_end := clampf(float(GameSession.settings.view_dist), 60.0, 110.0) + float(def.length)
	for gm in visual.find_children("*", "GeometryInstance3D", true, false):
		if gm.visibility_range_end <= 0.0:
			gm.visibility_range_end = far_end
	anim.setup(visual, "theropod" if str(def.kind) == "thero" else str(def.kind), float(def.stride), float(def.run))
	timer = rng.randf_range(0.5, 4.0)
	refresh_saddle()

func _ensure_label(show: bool) -> void:
	show = show and tamed   # bicho selvagem NÃO mostra nome: reconhecer de longe pelo corpo (ou com a luneta)
	if show and label == null and str(GameSession.settings.quality) != "batata":
		label = Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.fixed_size = true       # nome com tamanho constante na tela (perto ficava enorme)
		label.pixel_size = 0.0011
		label.font_size = 48
		label.outline_size = 12
		label.position = Vector3(0, float(def.height) * float(def.get("scale", 1.0)) + 0.9, 0)
		add_child(label)
		_label_dirty = true
	if label != null and label.visible != show:
		label.visible = show

func _recompute() -> void:
	var sc := 1.0 + (level - 1) * 0.055
	var hp_r := hp / maxf(hp_max, 1.0) if hp_max > 0.0 else 1.0
	hp_max = float(def.hp) * sc * (1.0 + 0.03 * pts.hp)
	torpor_max = float(def.torpor) * (1.0 + (level - 1) * 0.04)
	hp = hp_max * hp_r if hp > 0.0 else hp_max

func dmg() -> float:
	return float(def.dmg) * (1.0 + (level - 1) * 0.03 + 0.017 * pts.melee)

func carry() -> float:
	return float(def.carry) * (1.0 + 0.02 * pts.weight)

func is_predator() -> bool:
	return cat == "aggr" and str(def.diet) != "H"

func is_female() -> bool:
	return (int(rec.get("id", cid)) % 2) == 0

func _apply_grow() -> void:
	if visual == null:
		return
	if _base_scale == Vector3.ZERO:
		_base_scale = visual.scale
	var k := 1.0 if grow <= 0.0 else lerpf(0.4, 1.0, 1.0 - clampf(grow / 600.0, 0.0, 1.0))
	visual.scale = _base_scale * k

func _update_label() -> void:
	if label == null:
		return
	var nm := cname if tamed and cname != "" else str(def.name)
	label.text = "%s  Nv %d%s%s%s" % [nm, level, " (+%d)" % bonus if bonus > 0 else "", ("  ♀" if is_female() else "  ♂") if tamed else "", "  (filhote)" if grow > 0.0 else ""]
	label.modulate = Color(0.55, 1.0, 0.55) if tamed else (Color(1.0, 0.55, 0.45) if is_predator() else Color(1, 1, 1))

func state_name() -> String:
	return ["Parado", "Passeando", "Comendo", "Alerta", "Fugindo", "Ameaçando", "Perseguindo", "Atacando", "Recuperando", "Seguindo", "Esperando", "Nocauteado", "Morto", "Montado"][state]

func _roar_fx() -> void:
	_fx_burst(Color(0.7, 0.65, 0.55, 1.0), 14, 4.5, 90.0, Vector3(0, 0.05, 1.0).rotated(Vector3.UP, rotation.y) * 0.0 + Vector3.UP * 0.1, 0.9, false, 0.12, -1.0)

func _to(s: int, t: float = 2.0) -> void:
	state = s
	timer = t
	atk_t = 0.0
	atk_done = false
	blocked = 0.0
	if s == S.THREAT and not tamed:
		_roar_fx()
	if s == S.CHASE and def.pack and not tamed:
		world.alert_pack(self)

# ------------------------------------------------------------------ ciclo
## Colisão do corpo (corpo + cabeça + cauda) para o JOGADOR não atravessar o dino selvagem. Camada 4; só liga perto, vivo e solto.
var _col: StaticBody3D = null

func _build_col() -> void:
	if _flying or float(def.length) < 1.4:
		return
	_col = StaticBody3D.new()
	_col.collision_layer = 0
	_col.collision_mask = 0
	var L := float(def.length)
	var H := float(def.height)
	var body := CapsuleShape3D.new()
	body.radius = clampf(H * 0.34, 0.25, 3.0)
	body.height = maxf(L * 0.55, body.radius * 2.2)
	_add_col_shape(body, Vector3(0, maxf(H * 0.45, body.radius), 0), true)
	if L >= 3.0:
		var head := SphereShape3D.new()
		head.radius = clampf(H * 0.17, 0.2, 1.4)
		_add_col_shape(head, Vector3(0, H * 0.7, L * 0.42), false)
		var tail := CapsuleShape3D.new()
		tail.radius = clampf(H * 0.11, 0.15, 1.0)
		tail.height = L * 0.38
		_add_col_shape(tail, Vector3(0, H * 0.38, -L * 0.42), true)
	add_child(_col)

func _add_col_shape(sh: Shape3D, pos: Vector3, along_z: bool) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = sh
	cs.position = pos
	if along_z:
		cs.rotation.x = PI * 0.5
	_col.add_child(cs)

func _sync_col(dp: float) -> void:
	if _col == null:
		return
	var want := dp < 40.0 and visible and not tamed and rider == null and state != S.KO and state != S.DEAD and state != S.MOUNTED
	var layer := 4 if want else 0
	if _col.collision_layer != layer:
		_col.collision_layer = layer

func tick(dt: float, pl: Player, dp: float) -> void:
	_sync_col(dp)
	if grow > 0.0:
		grow = maxf(0.0, grow - dt)
		if int(grow) % 20 == 0:
			_apply_grow()
		if grow <= 0.0:
			_label_dirty = true
	mate_cd = maxf(0.0, mate_cd - dt)
	feed_cd = maxf(0.0, feed_cd - dt)
	calm = maxf(0.0, calm - dt)
	hunt_cd = maxf(0.0, hunt_cd - dt)
	spit_cd = maxf(0.0, spit_cd - dt)
	_ensure_label(dp < 24.0 and state != S.DEAD)
	if _label_dirty and label != null:
		_update_label()
		_label_dirty = false
	match state:
		S.KO: _ko(dt)
		S.DEAD: dead_t += dt
		S.MOUNTED: pass
		S.STUN: _stun(dt, dp)
		_: _ai(dt, pl, dp)
	_ground(dt)
	_anim_acc += dt
	var step := 0.0 if dp < 32.0 else (0.05 if dp < 60.0 else (0.12 if dp < 100.0 else 0.3))
	if _anim_acc >= step:
		_animate(_anim_acc)
		_anim_acc = 0.0

func _ko(dt: float) -> void:
	speed = 0.0
	torpor -= dt * (0.5 + torpor_max * 0.004)
	if torpor <= 0.0:
		torpor = 0.0
		if not tamed:
			tame_fed = 0
			te = 1.0
			world.toast.emit("%s acordou! A domesticação foi reiniciada." % str(def.name), "bad")
		_to(S.IDLE, 2.0)
		if not tamed and (cat == "aggr" or cat == "terr"):
			_to(S.CHASE, 8.0)

func _ai(dt: float, pl: Player, dp: float) -> void:
	timer -= dt
	var pp := pl.global_position
	if tamed:
		_tamed_ai(dt, pl, dp)
		return
	_scan_t -= dt
	if state in [S.IDLE, S.WANDER, S.EAT, S.ALERT]:
		_perceive(pl, dp)
		if _scan_t <= 0.0:
			_scan_t = 1.2 + randf() * 0.6
			_scan_others()
	var walk := float(def.walk)
	var run := float(def.run)
	_head_goal = 0.0
	match state:
		S.IDLE:
			speed = move_toward(speed, 0.0, dt * 6.0)
			if timer <= 0.0:
				_next_idle()
		S.WANDER:
			if _walk_to(dest, walk, dt, 0.8):
				_to(S.IDLE, world.rng.randf_range(2.0, 6.0))
			elif timer <= 0.0:
				_to(S.IDLE, 2.0)
		S.EAT:
			speed = 0.0
			if timer <= 0.0:
				_to(S.IDLE, world.rng.randf_range(1.0, 3.0))
		S.ALERT:
			speed = 0.0
			_look_head(pp, dt)
			if timer <= 0.0:
				_to(S.IDLE, 2.0)
		S.FLEE:
			if _walk_to(dest, run, dt, 1.0) or timer <= 0.0:
				_to(S.IDLE, 3.0)
		S.THREAT:
			speed = 0.0
			_look_head(pp, dt)
			if timer <= 0.0:
				var near := dp < float(def.comfort) * 1.25
				_to(S.CHASE if near else S.IDLE, 8.0 if near else 2.0)
		S.CHASE:
			_chase(dt, pl, dp, run)
		S.ATTACK:
			speed = 0.0
			var tp := prey.position if prey != null and is_instance_valid(prey) else pp
			_face(tp, dt)
			atk_t += dt
			var atk2 := float(def.atk) + float(def.radius) * 0.7
			# dino com animação pronta: o dano sai na hora da mordida da animação e o ataque dura o tempo dela
			var a_len := 1.6
			var a_hit := 0.96
			if visual != null and visual.has_meta("glb_ap"):
				a_len = float(visual.get_meta("glb_atk_len", 1.6))
				a_hit = a_len * float(visual.get_meta("glb_atk_hit", 0.45))
			if not atk_done and atk_t >= a_hit:
				atk_done = true
				_attack_fx()
				if prey != null and is_instance_valid(prey):
					if position.distance_to(prey.position) < atk2 * 1.4:
						prey.on_hit(position, dmg() * 0.7, 0.0)
				elif dp < atk2 * 1.35:
					if bool(def.steals):
						world.steal_from_player(self)
						_flee(pp)
					else:
						world.hurt_player(dmg(), self)
			if atk_t >= a_len and state == S.ATTACK:
				_to(S.RECOVER, 1.0)
		S.RECOVER:
			speed = 0.0
			if timer <= 0.0:
				_to(S.CHASE if (prey == null or not is_instance_valid(prey)) else S.IDLE, 6.0)
				if prey != null and (not is_instance_valid(prey) or prey.state == S.DEAD):
					prey = null
					hunt_cd = 30.0
					_to(S.EAT, 6.0)

func _chase(dt: float, pl: Player, dp: float, run: float) -> void:
	var has_prey := prey != null and is_instance_valid(prey) and prey.state != S.DEAD
	var tpos := prey.position if has_prey else pl.global_position
	var d := Vector2(tpos.x - position.x, tpos.z - position.z).length()
	var atk := float(def.atk) + float(def.radius) * 0.7
	if has_prey and d > 40.0:
		prey = null
		_to(S.IDLE, 3.0)
		return
	if d < atk:
		_to(S.ATTACK, 1.0)
		return
	if bool(def.venom) and not has_prey and d > 4.0 and d < 14.0 and spit_cd <= 0.0:
		spit_cd = 6.0
		world.spit_at_player(self)
	if not has_prey and pl.swimming and not bool(def.swims) and not _flying and d > atk:
		# presa na água: o bicho de terra para na beira, olha e anda de um lado para o outro (como no ARK)
		speed = 0.0
		_face(tpos, dt)
		_shore_t += dt
		if _shore_t > 9.0:
			_shore_t = 0.0
			hunt_cd = 10.0
			_to(S.IDLE, 3.0)
		return
	_shore_t = 0.0
	_walk_to(Vector3(tpos.x, position.y, tpos.z), run, dt, atk * 0.8)
	if timer <= 0.0 or (not has_prey and dp > float(def.perception) * 2.2 and str(def.temper) != "extreme"):
		prey = null
		hunt_cd = 12.0
		_to(S.IDLE, 3.0)

func _perceive(pl: Player, dp: float) -> void:
	var pp := pl.global_position
	var noise := 0.2 if pl.speed_h < 0.5 else (0.38 if pl.crouching else (1.0 if pl.sprinting or pl.mount != null else 0.62))
	var r := float(def.perception) * noise
	if calm > 0.0 and cat != "aggr":
		r *= 0.45
	match cat:
		"aggr":
			if str(def.temper) == "night" and not world.sky.is_night():
				return
			if str(def.temper) == "extreme":
				r = maxf(r, float(def.perception) * 0.75)
			if dp < r and not (pl.crouching and dp > r * 0.5):
				_to(S.CHASE, 16.0 if str(def.temper) == "extreme" else 10.0)
		"terr":
			var cr := float(def.comfort) * (0.55 if pl.crouching else 1.0) * (0.5 if calm > 0.0 else 1.0)
			if dp < cr:
				if str(def.temper) == "hot":
					_to(S.CHASE, 9.0)
				else:
					_to(S.THREAT, 1.6)
			elif dp < r and state != S.ALERT:
				_to(S.ALERT, 2.0)
		"curious":
			if dp < r and dp > 3.5 and state != S.ALERT:
				dest = Vector3(pp.x, position.y, pp.z)
				_to(S.WANDER, 3.0)
			elif dp <= 3.5 and world.pack_size(self) >= 2:
				_to(S.CHASE, 8.0)
		_:
			if dp < 10.0 and state != S.ALERT and state != S.EAT:
				_to(S.ALERT, 2.0)

## Fuga de predadores (herbívoros "arisco") e caça de presas (predadores).
func _scan_others() -> void:
	if cat == "flee" or (cat == "passive" and not bool(def.fight)):
		var th := world.nearest_threat(self, float(def.perception) * 0.9)
		if th != null:
			_flee(th.position)
		return
	if is_predator() and hunt_cd <= 0.0 and prey == null and world.rng.randf() < 0.35:
		var pr := world.nearest_prey(self, float(def.perception) * 0.8)
		if pr != null:
			prey = pr
			_to(S.CHASE, 14.0)

func _flee(from: Vector3) -> void:
	var away := (position - from)
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3(sin(yaw), 0, cos(yaw))
	dest = position + away.normalized() * world.rng.randf_range(35.0, 60.0)
	dest.x = clampf(dest.x, 4.0, WorldGen.WORLD - 4.0)
	dest.z = clampf(dest.z, 4.0, WorldGen.WORLD - 4.0)
	_to(S.FLEE, 7.0)
	if not _group_flee and not tamed:
		_group_flee = true
		for id in world.creatures:
			var o: Creature = world.creatures[id]
			if o != self and o.sid == sid and not o.tamed and not o._group_flee and o.state in [S.IDLE, S.WANDER, S.EAT, S.ALERT] and o.position.distance_to(position) < 30.0:
				o._flee(from)
		_group_flee = false

func _next_idle() -> void:
	var r := world.rng.randf()
	if r < 0.5 or (_flying and r < 0.8):
		for k in 8:
			var a := world.rng.randf() * TAU
			var d := world.rng.randf_range(6.0, 26.0 if not _flying else 60.0)
			var p := home + Vector3(cos(a) * d, 0, sin(a) * d)
			if _water_ok(p.x, p.z) if bool(def.aquatic) else (world.gen.height_at(p.x, p.z) > 0.3 or _flying or bool(def.swims)):
				dest = p
				_to(S.WANDER, 16.0)
				return
		_to(S.IDLE, 3.0)
	elif r < 0.78 and str(def.diet) != "C":
		_to(S.EAT, world.rng.randf_range(3.0, 7.0))
	else:
		_to(S.IDLE, world.rng.randf_range(2.0, 6.0))

func _tamed_ai(dt: float, pl: Player, dp: float) -> void:
	if mode_follow and pl.mount == null and owner_id == -1:
		var stop := 3.5 + float(def.radius)
		if dp > stop + 1.5:
			var pp := pl.global_position
			var sp := float(def.run) if dp > 16.0 else float(def.walk) * 1.3
			_walk_to(Vector3(pp.x, position.y, pp.z), sp, dt, stop)
			if state != S.FOLLOW:
				state = S.FOLLOW
		else:
			speed = move_toward(speed, 0.0, dt * 6.0)
			state = S.IDLE
			if dp < stop:
				_face(pl.global_position, dt * 0.3)
	elif mode_follow and owner_id >= 0:
		var op := world.bot_pos(owner_id)
		var d2 := Vector2(op.x - position.x, op.z - position.z).length()
		if d2 > 6.0:
			_walk_to(Vector3(op.x, position.y, op.z), float(def.run) if d2 > 18.0 else float(def.walk) * 1.4, dt, 4.0)
			state = S.FOLLOW
		else:
			speed = move_toward(speed, 0.0, dt * 6.0)
			state = S.IDLE
	else:
		speed = move_toward(speed, 0.0, dt * 6.0)
		state = S.STAY

## Olha para o alvo girando só a CABEÇA/pescoço (até ~83 graus). O corpo só vira devagar se o alvo estiver muito para o lado ou para trás.
func _look_head(target: Vector3, dt: float) -> void:
	# só os domados e os que estão ameaçando olham para o jogador; o resto segue a vida sem te encarar
	if not tamed and state != S.THREAT:
		_head_goal = 0.0
		return
	var d := target - position
	var want := atan2(d.x, d.z)
	var rel := wrapf(want - yaw, -PI, PI)
	_head_goal = clampf(rel, -1.15, 1.15)
	if absf(rel) > 1.3:     # só gira o corpo quando a cabeça já não alcança
		yaw = lerp_angle(yaw, want, clampf(dt * 1.2, 0.0, 1.0))

func _face(target: Vector3, dt: float) -> void:
	var d := target - position
	yaw = lerp_angle(yaw, atan2(d.x, d.z), clampf(dt * 5.0, 0.0, 1.0))

func _walk_to(target: Vector3, spd: float, dt: float, stop: float) -> bool:
	var d := target - position
	d.y = 0.0
	var dist := d.length()
	if dist <= stop:
		speed = move_toward(speed, 0.0, dt * 8.0)
		return true
	var want := atan2(d.x, d.z)
	yaw = lerp_angle(yaw, want, clampf(dt * 5.0 / (1.0 + float(def.radius) * 0.25), 0.0, 1.0))
	speed = move_toward(speed, spd, dt * 5.0)
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var np := position + fwd * speed * dt
	if (state == S.CHASE or state == S.FLEE) and speed > 2.2 and not _flying and _hit_wall(fwd):
		return false
	if in_cave:
		# anda só pelo vazio do túnel; se bater na rocha, tenta contornar
		for a in [0.0, 0.7, -0.7, 1.5, -1.5]:
			var p2 := position + Vector3(sin(yaw + a), 0, cos(yaw + a)) * speed * dt
			if cave_map.open(p2.x, p2.z, 0.9):
				position.x = p2.x
				position.z = p2.z
				yaw += a * 0.3
				return false
		return false
	var nh := world.gen.height_at(np.x, np.z)
	var here := world.gen.height_at(position.x, position.z)
	var solid_blocked := not _flying and speed > 0.2 and _solid_ahead(fwd) != null
	var ok := _flying or ((nh > 0.3 or (nh > 0.0 and nh >= here - 0.02)) and nh - ground_y < 1.3) or (bool(def.swims) and nh - ground_y < 1.3)
	if bool(def.aquatic):
		ok = _water_ok(np.x, np.z)   # bicho de água só anda em água funda
	if np.x < 3.0 or np.z < 3.0 or np.x > WorldGen.WORLD - 3.0 or np.z > WorldGen.WORLD - 3.0 or solid_blocked:
		ok = false
	if not ok:
		# desvia em vez de parar: testa outras direções
		for a in [0.6, -0.6, 1.2, -1.2, 2.0, -2.0, 2.8]:
			var f2 := Vector3(sin(yaw + a), 0, cos(yaw + a))
			var p2 := position + f2 * maxf(speed, spd * 0.6) * dt
			var h2 := world.gen.height_at(p2.x, p2.z)
			if p2.x > 3.0 and p2.z > 3.0 and p2.x < WorldGen.WORLD - 3.0 and p2.z < WorldGen.WORLD - 3.0 and ((_water_ok(p2.x, p2.z)) if bool(def.aquatic) else ((h2 > 0.3 or (bool(def.swims) and h2 > -3.0)) and h2 - ground_y < 1.3)):
				position.x = p2.x
				position.z = p2.z
				yaw += a * 0.45
				speed = maxf(speed, spd * 0.6)
				blocked = 0.0
				return false
		blocked += dt
		speed = 0.0
		return blocked > 1.6
	blocked = 0.0
	position.x = np.x
	position.z = np.z
	return false

## Corre e bate a cabeça numa construção: fica tonto 3 a 5 segundos (parado e vulnerável).
## Paletas de cor (nome, multiplicador da cor do modelo). As 4 primeiras são comuns; as últimas 3 são RARAS.
const PALETTES := [
	["normal", Color(1.0, 1.0, 1.0)],
	["quente", Color(1.2, 0.92, 0.76)],
	["fria", Color(0.8, 0.93, 1.18)],
	["musgo", Color(0.88, 1.12, 0.8)],
	["escuro", Color(0.52, 0.52, 0.58)],
	["albino", Color(2.1, 2.1, 2.05)],
	["dourado", Color(1.7, 1.3, 0.45)],
]
var palette := 0

func _pick_palette() -> int:
	# sorteio fixo pelo número do registro do dino: o mesmo dino sempre nasce com a mesma cor
	var seed_id: int = int(rec.get("id", cid)) if rec is Dictionary else cid
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s_%d" % [str(def.id), seed_id])
	var x := r.randf()
	if x < 0.03:
		return 4       # escuro (3%)
	if x < 0.045:
		return 5       # albino (1,5%)
	if x < 0.06:
		return 6       # dourado (1,5%)
	return [0, 0, 0, 1, 2, 3][r.randi() % 6]

func _apply_palette(n: Node, tint: Color) -> void:
	if tint == Color(1, 1, 1):
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(s)
			if m is ShaderMaterial:
				var base = (m as ShaderMaterial).get_shader_parameter("albedo_color")
				var bc: Color = base if base is Color else Color.WHITE
				(m as ShaderMaterial).set_shader_parameter("albedo_color", Color(bc.r * tint.r, bc.g * tint.g, bc.b * tint.b, bc.a))
	for ch in n.get_children():
		_apply_palette(ch, tint)

var _ray_t := 0.0
var _prev_speed := 0.0
var skid_t := 0.0        # derrapando depois de frear forte
var skid_v := 0.0
var _look_t := 0.0       # olhar em volta quando parado
var _look_to := 0.0
var head_yaw := 0.0      # só a CABEÇA gira para olhar o jogador (shader de vértices), o corpo fica parado
var _head_goal := 0.0
var _ray_col: Node = null

## Raio curto na altura do peito: devolve o objeto sólido à frente (construção, árvore, pedra) ou null.
func _solid_ahead(fwd: Vector3) -> Node:
	if _ray_t > 0.0:
		return _ray_col
	_ray_t = 0.1
	_ray_col = null
	if not is_inside_tree():
		return null
	var h := maxf(0.8, float(def.height) * 0.6)
	var from := position + Vector3(0, h, 0)
	var to := from + fwd * (float(def.radius) + 0.7 + speed * 0.12)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit.collider is Node:
		var n := hit.collider as Node
		if n.has_meta("struct") or n.has_meta("solid"):
			_ray_col = n
	return _ray_col

## Corre e bate a cabeça numa construção: fica tonto 3 a 5 segundos (parado e vulnerável).
func _hit_wall(fwd: Vector3) -> bool:
	if _bonk_cd > 0.0:
		return false
	var col := _solid_ahead(fwd)
	if col == null or not col.has_meta("struct"):
		return false
	state = S.STUN
	stun_t = world.rng.randf_range(3.0, 5.0)
	_bonk_cd = 6.0
	var hard := clampf(speed / maxf(float(def.run), 1.0), 0.3, 1.0)
	position -= fwd * (0.25 + float(def.radius) * 0.25) * hard   # quica para trás
	speed = 0.0
	hurt_t = 0.35
	if world.has_signal("toast"):
		world.toast.emit("%s bateu a cabeça na parede!" % str(def.name), "info")
	return true

## Preso por boleadeira: fica tonto/imóvel por t segundos (voadores caem no chão).
func snare(t: float) -> void:
	if state == S.DEAD or state == S.KO:
		return
	state = S.STUN
	stun_t = t
	speed = 0.0
	prey = null

func _stun(dt: float, _dp: float) -> void:
	speed = move_toward(speed, 0.0, dt * 12.0)
	stun_t -= dt
	yaw += sin(stun_t * 2.6) * dt * 0.9    # cambaleia olhando para os lados
	if stun_t <= 0.0:
		prey = null
		_to(S.CHASE if _dp < float(def.perception) * 1.2 else S.IDLE, 8.0)

## água funda o bastante para um bicho de água (os rasos e a praia ficam livres para o jogador)
func _water_ok(x: float, z: float) -> bool:
	return x > 6.0 and z > 6.0 and x < WorldGen.WORLD - 6.0 and z < WorldGen.WORLD - 6.0 and world.gen.height_at(x, z) < WorldGen.WATER_Y - 2.2

func _ground(dt: float) -> void:
	if in_cave:
		ground_y = cave_map.floor_y(position.x, position.z)
		position.y = ground_y
		return
	var gh := maxf(world.gen.smooth_height(position.x, position.z), WorldGen.WATER_Y - 0.4 if bool(def.swims) else -99.0)
	if bool(def.aquatic):
		# flutua com o dorso para fora e balança devagar (mergulha um pouco ao fugir)
		gh = WorldGen.WATER_Y - float(def.height) * (0.55 if state != S.FLEE else 0.85) + sin(Time.get_ticks_msec() * 0.0012 + float(get_instance_id() % 97)) * 0.08
	if _flying:
		var target_alt := 0.0
		match state:
			S.FLEE: target_alt = 18.0
			S.WANDER: target_alt = 9.0
			S.CHASE, S.ATTACK: target_alt = clampf(world.player.global_position.y - gh + 1.5, 1.0, 12.0)
			S.MOUNTED: target_alt = alt
		alt = move_toward(alt, target_alt, dt * (8.0 if state != S.MOUNTED else 0.0))
	ground_y = lerpf(ground_y, maxf(gh, WorldGen.WATER_Y + 0.05) if _flying else gh, clampf(dt * 8.0, 0.0, 1.0))
	position.y = ground_y + alt

func _animate(dt: float) -> void:
	var st := "idle"
	match state:
		S.WANDER, S.FOLLOW: st = "walk"
		S.EAT: st = "eat"
		S.ALERT: st = "alert"
		S.FLEE, S.CHASE: st = "run"
		S.THREAT: st = "roar" if cat != "flee" else "alert"
		S.ATTACK: st = "attack"
		S.KO: st = "ko"
		S.DEAD: st = "dead"
		S.MOUNTED: st = "walk" if speed > 0.1 else "idle"
		S.STUN: st = "rest"
	if hurt_t > 0.0:
		hurt_t = maxf(0.0, hurt_t - dt)
		if st != "ko" and st != "dead" and st != "attack":
			st = "hurt"
	anim.hurt_t = hurt_t
	if state == S.IDLE and speed < 0.1 and not _flying and st == "idle" and not tamed:
		_sniff_cd -= dt
		if _sniff_cd <= 0.0:
			_sniff = 2.4
			_sniff_cd = world.rng.randf_range(9.0, 20.0)
	if _sniff > 0.0:
		_sniff -= dt
		if state == S.IDLE and st == "idle":
			st = "eat"   # cabeça baixa farejando o chão
	if state == S.IDLE and speed < 0.1 and not _flying and (world.tod < 5.5 or world.tod > 19.0):
		st = "sleep"
	if bool(def.swims) and not _flying and world.gen.smooth_height(position.x, position.z) < WorldGen.WATER_Y - 0.3 and st != "ko" and st != "dead":
		st = "swim"
	if _flying and alt > 1.0:
		st = "fly"
	elif speed > float(def.walk) * 1.4 and st == "walk":
		st = "run"
	anim.attack_t = atk_t if state == S.ATTACK else 0.0
	_atk_pitch = 0.0
	if state == S.ATTACK and visual != null and visual.has_meta("glb_ap"):
		# modelo com animação pronta: a animação faz tudo (abre a boca, mexe o pescoço). Nada de investida nem de esticar.
		visual.position.z = lerpf(visual.position.z, 0.0, clampf(dt * 10.0, 0.0, 1.0))
	elif state == S.ATTACK:
		# ataque com o CORPO TODO (rígido, sem esticar a malha): recua e levanta o focinho, investe para a frente baixando, volta devagar
		var ap := clampf(atk_t / 1.6, 0.0, 1.0)
		var wind := smoothstep(0.0, 0.5, ap) * (1.0 - smoothstep(0.5, 0.6, ap))
		var strike := smoothstep(0.48, 0.6, ap) * (1.0 - smoothstep(0.66, 1.0, ap))
		var reach := 0.5 + float(def.radius) * 0.9
		var goal_z := -wind * reach * 0.35 + strike * reach
		visual.position.z = lerpf(visual.position.z, goal_z, clampf(dt * 14.0, 0.0, 1.0))
		_atk_pitch = -wind * 0.22 + strike * 0.30
	else:
		visual.position.z = lerpf(visual.position.z, 0.0, clampf(dt * 8.0, 0.0, 1.0))
	anim.update(dt, st, speed)
	var hg := _head_goal
	if state == S.IDLE and speed < 0.1 and not _flying:
		hg = _look_to * 1.3
	head_yaw = lerpf(head_yaw, hg, clampf(dt * 6.0, 0.0, 1.0))
	if visual != null and visual.has_meta("glb"):
		visual.set_meta("glb_look", head_yaw)
		visual.set_meta("glb_atk", atk_t if state == S.ATTACK else 0.0)
		GlbModel.animate(visual, st, speed, anim.t, anim.phase * 0.5)
	rotation.y = yaw
	_bonk_cd = maxf(0.0, _bonk_cd - dt)
	_ray_t = maxf(0.0, _ray_t - dt)
	# derrapa ao frear forte (chegou na presa/parede): escorrega para a frente com o corpo inclinado para trás
	if _prev_speed > 4.5 and speed < _prev_speed * 0.45 and state != S.STUN and state != S.KO and state != S.DEAD:
		skid_t = 0.55
		skid_v = _prev_speed * 0.7
	_prev_speed = speed
	var skid_pitch := 0.0
	if skid_t > 0.0:
		skid_t = maxf(0.0, skid_t - dt)
		position += Vector3(sin(yaw), 0, cos(yaw)) * skid_v * (skid_t / 0.55) * dt
		skid_pitch = -0.14 * (skid_t / 0.55)
	# parado: olha em volta de vez em quando
	if state == S.IDLE and speed < 0.1 and not _flying:
		_look_t -= dt
		if _look_t <= 0.0:
			_look_t = world.rng.randf_range(2.0, 5.0)
			_look_to = world.rng.randf_range(-0.7, 0.7) if world.rng.randf() < 0.7 else 0.0
	else:
		_look_to = 0.0
	if state == S.STUN:
		visual.rotation = Vector3(0.05 * sin(anim.t * 3.1), 0.12 * sin(anim.t * 2.0), 0.10 * sin(anim.t * 4.3))
	else:
		var goal := Vector3(skid_pitch + _atk_pitch, 0.0, 0.0)
		visual.rotation = visual.rotation.lerp(goal, clampf(dt * (2.5 if skid_t <= 0.0 else 10.0), 0.0, 1.0))
	var lie := state == S.KO or state == S.DEAD
	rotation.z = lerp_angle(rotation.z, PI * 0.5 if lie else 0.0, clampf(dt * 3.0, 0.0, 1.0))
	visual.position.y = lerpf(visual.position.y, float(def.radius) * 0.55 if lie else 0.0, clampf(dt * 3.0, 0.0, 1.0))
	if mount_t > 0.0:
		# montar/desmontar: o bicho se abaixa, espera o jogador subir e se levanta
		mount_t = maxf(0.0, mount_t - dt)
		var k := sin((1.0 - mount_t / mount_dur) * PI)
		visual.position.y -= k * float(mount_profile().crouch)   # bicho alto se abaixa mais
		visual.rotation.x += k * float(mount_profile().tilt)

# ------------------------------------------------------------------ combate e doma
func on_hit(from: Vector3, damage: float, tor: float) -> void:
	if state == S.DEAD:
		return
	hurt_t = 0.35
	hp -= damage
	_blood(clampi(int(damage * 0.5) + 4, 4, 18), from)
	if state == S.KO and not tamed:
		te = maxf(0.0, te - 0.015)
	torpor = minf(torpor + tor, torpor_max)
	_label_dirty = true
	if hp <= 0.0:
		die()
		return
	if torpor >= torpor_max and state != S.KO:
		state = S.KO
		speed = 0.0
		world.toast.emit("%s foi nocauteado!" % str(def.name), "good")
		return
	if state == S.KO or state == S.MOUNTED or tamed:
		return
	if cat == "aggr" or cat == "terr" or bool(def.fight):
		_to(S.CHASE, 10.0)
	else:
		_flee(from)

## Efeitos de ataque: poeira no golpe (mais forte nos grandes), jato de fogo ou gelo nos dragões/wyverns.
func _fx_burst(col: Color, n: int, vel: float, spread: float, dir: Vector3, life: float, glow: bool, size: float, grav: float) -> void:
	if not visible:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = n
	p.lifetime = life
	p.explosiveness = 0.9 if not glow else 0.3
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel * 0.6
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, grav, 0)
	p.local_coords = false
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.radial_segments = 4
	m.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.5
	m.material = mat
	p.mesh = m
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	p.position = Vector3(0, 0.3, 0) + fwd * float(def.radius) * 1.1 if not glow else Vector3(0, float(def.height) * 0.7 + alt, 0) + fwd * float(def.radius)
	add_child(p)
	get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)

func _attack_fx() -> void:
	var big := float(def.length) > 6.0
	var id := str(def.get("base_id", def.id))
	_fx_burst(Color(0.55, 0.45, 0.32, 1.0), 16 if big else 8, 3.0 if big else 1.8, 80.0, Vector3.UP, 0.8, false, 0.18 if big else 0.1, -3.0)
	var fwd3 := Vector3(sin(rotation.y), 0.15, cos(rotation.y))
	if id.contains("fire") or id.contains("lava") or id.contains("vulcan"):
		_fx_burst(Color(1.0, 0.5, 0.1), 40, 9.0, 12.0, fwd3, 0.7, true, 0.16, 0.0)
	elif id.contains("ice") or id.contains("crystal") or id.contains("frost") or id.contains("cryo"):
		_fx_burst(Color(0.6, 0.9, 1.0), 40, 9.0, 12.0, fwd3, 0.7, true, 0.14, 0.0)

## Sangue: respingos ao tomar dano (poucas partículas, 1 só disparo; leve para o celular).
func _blood(n: int, from: Vector3) -> void:
	if not visible or n <= 0:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = n
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -12.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var m := SphereMesh.new()
	m.radius = 0.05
	m.height = 0.1
	m.radial_segments = 4
	m.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.02, 0.02)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	p.position = Vector3(0, float(def.height) * 0.55 + alt, 0)
	add_child(p)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

## Poça de sangue no chão debaixo do corpo (some junto com o corpo).
func _blood_pool() -> void:
	if not visible:
		return
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var r := clampf(float(def.radius) * 1.4, 0.6, 4.0)
	pm.size = Vector2(r * 2.0, r * 2.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.02, 0.02, 0.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.material = mat
	q.mesh = pm
	q.position = Vector3(0, 0.06, 0)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	var tw := q.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.8, 6.0)   # a poça vai se espalhando devagar

func die() -> void:
	if state == S.DEAD:
		return
	state = S.DEAD
	speed = 0.0
	hp = 0.0
	_blood(26, position + Vector3(0, 2, 0))
	_blood_pool()
	if rider != null:
		world.dismount()
	if label != null:
		label.visible = false
	world.creature_died(self)

var inv: Inventory = null   # inventário da criatura nocauteada (comida e narcobagas que o jogador coloca)
var ko_t := 0.0
var ko_eat_t := 0.0

func try_feed(item_id: String) -> Dictionary:
	if tamed:
		if def.food.has(item_id):
			hp = minf(hp_max, hp + hp_max * 0.15)
			return {"ok": true, "msg": "%s comeu e recuperou vida." % cname, "used": true}
		return {"ok": false, "msg": "Ela não come isso."}
	if state == S.KO:
		if Data.items.has(item_id) and Data.items[item_id].has("torpor") and not Data.items[item_id].has("arrow"):
			torpor = minf(torpor_max, torpor + float(Data.items[item_id].torpor))
			return {"ok": true, "msg": "Torpor aumentado (%d/%d)." % [torpor, torpor_max], "used": true}
		if not def.food.has(item_id):
			return {"ok": false, "msg": "%s não aceita isso." % str(def.name)}
		if feed_cd > 0.0:
			return {"ok": false, "msg": ""}
		tame_fed += 1
		te = maxf(0.0, te - 0.01)
		feed_cd = 0.8
		_label_dirty = true
		if tame_fed >= tame_need:
			return {"ok": true, "msg": "", "used": true, "done": true}
		return {"ok": true, "msg": "Alimentando... %d/%d" % [tame_fed, tame_need], "used": true}
	if not def.food.has(item_id):
		return {"ok": false, "msg": "%s não aceita isso." % str(def.name)}
	if not bool(def.passive):
		return {"ok": false, "msg": "Precisa estar nocauteada. Use uma clava para acumular torpor."}
	if state in [S.CHASE, S.ATTACK, S.THREAT]:
		return {"ok": false, "msg": "Ela está te atacando!"}
	if state == S.FLEE:
		return {"ok": false, "msg": "Ela fugiu. Alcance-a."}
	if feed_cd > 0.0:
		te = maxf(0.0, te - 0.02)
		return {"ok": false, "msg": "Ela ainda está mastigando."}
	tame_fed += 1
	te = maxf(0.0, te - 0.012)
	feed_cd = float(def.interval)
	calm = 30.0
	_to(S.EAT, 3.0)
	_label_dirty = true
	if tame_fed >= tame_need:
		return {"ok": true, "msg": "", "used": true, "done": true}
	return {"ok": true, "msg": "%s confia mais em você (%d/%d)." % [str(def.name), tame_fed, tame_need], "used": true}

func complete_tame(owner_name: String, p_owner: int = -1) -> void:
	tamed = true
	owner_id = p_owner
	bonus = int(level * te * 0.5)
	level += bonus
	pts.hp += bonus
	cname = str(def.name)
	_recompute()
	hp = hp_max
	mode_follow = true
	state = S.FOLLOW
	_label_dirty = true

func rename(n: String) -> void:
	cname = n.strip_edges().substr(0, 18)
	_label_dirty = true

func set_follow(f: bool) -> void:
	mode_follow = f
	if not f:
		state = S.STAY

## Estimativa (s) até concluir a doma, para a luneta.
func tame_time_left() -> float:
	var left := maxf(0.0, float(tame_need - tame_fed))
	if state == S.KO:
		return left * 0.8
	return left * float(def.interval)

# ------------------------------------------------------------------ montaria
func seat_global() -> Vector3:
	if visual != null and visual.has_meta("saddle_seat"):
		return visual.global_transform * (visual.get_meta("saddle_seat") as Vector3)   # o assento foi medido no espaço do MODELO (a sela é filha dele)
	return global_transform * ((def.seat as Vector3) * float(def.get("scale", 1.0)))

## Sela VISÍVEL que encaixa no lombo de cada bicho (medida no modelo; ver GlbModel.saddle_fit).
func refresh_saddle() -> void:
	if visual == null:
		return
	var old := visual.get_node_or_null("SaddleVis")
	if old != null:
		old.queue_free()
	visual.remove_meta("saddle_seat") if visual.has_meta("saddle_seat") else null
	if not saddled:
		return
	var fit: Dictionary = {}
	if visual.has_meta("glb"):
		fit = GlbModel.saddle_fit(visual, str(def.get("base_id", def.id)), str(def.kind) == "thero")
	if fit.is_empty():
		# bicho sem modelo .glb (voador de código etc.): sela genérica no ponto de montaria
		var sc := float(def.get("scale", 1.0))
		var seat: Vector3 = (def.seat as Vector3) * sc
		fit = {"pos": seat, "width": float(def.length) * sc * 0.16, "len": clampf(float(def.length) * sc * 0.18, 0.4, 1.4), "pitch": 0.0, "height": seat.y, "body_len": float(def.length) * sc}
	# animais com placas/espinhos: a medida pegava a ponta das placas; a sela deve ficar no lombo
	var seat_frac: float = float({"stegosaurus": 0.74, "kentrosaurus": 0.74, "spinosaurus": 0.6}.get(str(def.get("base_id", def.id)), 0.0))
	if seat_frac > 0.0 and visual.has_meta("glb_height") and fit.has("pos"):
		var fp: Vector3 = fit.pos
		fp.y = float(visual.get_meta("glb_height")) * seat_frac
		fit["pos"] = fp
	fit["width"] = clampf(float(fit.get("width", 0.6)) * 0.5, 0.28, 1.2)   # a largura medida incluía as pernas: a sela parecia uma mesa
	var node := GlbModel.make_saddle(fit, GlbModel.saddle_style(str(def.get("base_id", def.id)), float(def.length) * float(def.get("scale", 1.0))))
	visual.add_child(node)
	visual.set_meta("saddle_seat", (fit.pos as Vector3) + Vector3(0, 0.09 + float(node.get_meta("lift", 0.0)) - 0.83, 0))   # o assento é onde ficam os QUADRIS; o corpo do jogador tem 0,83 m dos pés aos quadris

func can_mount() -> bool:
	return tamed and bool(def.mount) and saddled and rider == null and state != S.KO and state != S.DEAD

## Cada bicho sobe de um jeito: depende da altura da sela e do tamanho do corpo (bicho alto: subida mais longa, se abaixa mais, jogador escala pelo flanco).
func mount_profile() -> Dictionary:
	var h: float = clampf(seat_global().y - global_position.y + 0.83, 0.8, 12.0)   # altura do lombo (pés do jogador na sela)
	var rad: float = float(def.radius) * float(def.get("scale", 1.0))
	var fly: bool = str(def.kind) == "flyer" or bool(def.get("flies", false))
	return {
		"height": h,
		"dur": clampf(0.7 + h * 0.3, 0.8, 2.4),
		"crouch": clampf(h * 0.11, 0.06, 0.5) * (0.6 if fly else 1.0),
		"tilt": 0.10 if h < 4.0 else 0.06,
		"side": clampf(rad * 0.9 + 0.35, 0.6, 5.0),   # onde ele sobe: ao lado do corpo
	}

func start_ride(p: Player) -> void:
	rider = p
	mount_dur = float(mount_profile().dur)
	mount_t = mount_dur
	state = S.MOUNTED
	speed = 0.0

func end_ride() -> void:
	rider = null
	mount_dur = float(mount_profile().dur) * 0.7
	mount_t = mount_dur
	state = S.STAY
	speed = 0.0
	mode_follow = false

func ride(dir: Vector3, sprint: bool, up: float, dt: float) -> void:
	var rs: Array = def.ride
	var spd: float = float(rs[1]) if sprint else float(rs[0])
	var moving := dir.length() > 0.1
	if moving:
		yaw = lerp_angle(yaw, atan2(dir.x, dir.z), clampf(dt * 4.5, 0.0, 1.0))
		speed = move_toward(speed, spd, dt * 6.0)
	else:
		speed = move_toward(speed, 0.0, dt * 8.0)
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var np := position + fwd * speed * dt
	var nh := world.gen.height_at(np.x, np.z)
	if _flying:
		alt = clampf(alt + up * dt * 9.0, 0.0, 70.0)
		if alt > 2.0 or sprint:
			speed = move_toward(speed, float(rs[1]) if moving else 0.0, dt * 4.0)
		position.x = clampf(np.x, 3.0, WorldGen.WORLD - 3.0)
		position.z = clampf(np.z, 3.0, WorldGen.WORLD - 3.0)
	elif (nh > 0.3 or bool(def.swims)) and nh - ground_y < 1.4:
		position.x = clampf(np.x, 3.0, WorldGen.WORLD - 3.0)
		position.z = clampf(np.z, 3.0, WorldGen.WORLD - 3.0)
	else:
		speed = 0.0

# ------------------------------------------------------------------ registro (rec)
func sync_rec() -> void:
	if rec.is_empty():
		return
	rec.pos = Vector3(position.x, position.y - alt, position.z)
	rec.hp = hp
	rec.tor = torpor
	rec.lvl = level
	rec.bonus = bonus
	rec.tamed = tamed
	rec.name = cname
	rec.owner = owner_id
	rec.follow = mode_follow
	rec.saddle = saddled
	rec.fed = tame_fed
	rec.te = te
	rec.pts = pts.duplicate()
	rec.yaw = yaw
	rec.ko = state == S.KO
	rec.home = home
	rec.grow = grow
	rec.mate_cd = mate_cd

func apply_rec(r: Dictionary) -> void:
	rec = r
	level = int(r.lvl)
	bonus = int(r.get("bonus", 0))
	yaw = float(r.get("yaw", yaw))
	for k in r.get("pts", {}):
		pts[k] = int(r.pts[k])
	_recompute()
	hp = float(r.get("hp", -1.0)) if float(r.get("hp", -1.0)) > 0.0 else hp_max
	torpor = float(r.get("tor", 0.0))
	tamed = bool(r.get("tamed", false))
	cname = str(r.get("name", ""))
	owner_id = int(r.get("owner", -2))
	mode_follow = bool(r.get("follow", true))
	saddled = bool(r.get("saddle", false))
	refresh_saddle()
	tame_fed = int(r.get("fed", 0))
	grow = float(r.get("grow", 0.0))
	mate_cd = float(r.get("mate_cd", 0.0))
	_apply_grow()
	te = float(r.get("te", 1.0))
	tame_need = mini(70, 3 + int(maxi(1, level - bonus) * 0.8 * (float(def.hp) / 150.0 + 0.4)))
	home = r.get("home", position)
	if bool(r.get("ko", false)) and torpor > 0.0:
		state = S.KO
	elif tamed:
		state = S.FOLLOW if mode_follow else S.STAY
	_label_dirty = true
